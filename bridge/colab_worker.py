import os, time, json, base64, subprocess, requests, uuid
from google.colab import userdata

OWNER = "Xagen26-prog"
REPO = "D333"
BRANCH = "colab-bridge"
TOKEN = userdata.get("GH_TOKEN")
if not TOKEN:
    raise RuntimeError("Add Colab Secret GH_TOKEN with repository Contents: Read and write.")

API = f"https://api.github.com/repos/{OWNER}/{REPO}/contents"
RAW = f"https://raw.githubusercontent.com/{OWNER}/{REPO}/{BRANCH}/bridge/inbox.json"
HEADERS = {"Authorization": f"Bearer {TOKEN}", "Accept": "application/vnd.github+json", "X-GitHub-Api-Version": "2022-11-28", "Cache-Control": "no-cache"}
WORK = "/content/ashen_blender_bridge"
EXPORTS = WORK + "/exports"
os.makedirs(EXPORTS, exist_ok=True)
REQUEST_FILE = WORK + "/request.json"
RESULT_FILE = WORK + "/result.json"
PID_FILE = WORK + "/blender.pid"
SERVER_FILE = WORK + "/blender_server.py"
LOG_FILE = WORK + "/blender.log"

SERVER_CODE = """import bpy, os, json, time, traceback
work = "/content/ashen_blender_bridge"
request_file = work + "/request.json"
result_file = work + "/result.json"
last_request = ""
print("ASHEN_PERSISTENT_BLENDER_READY_V2", flush=True)
while True:
    try:
        if os.path.exists(request_file):
            with open(request_file, "r") as f:
                request = json.load(f)
            request_id = str(request.get("request_id", ""))
            if request_id and request_id != last_request:
                action = request.get("action", "")
                try:
                    if action == "ping":
                        result = {"ok": True, "stdout": "ASHEN_BRIDGE_PONG\\nBLENDER_VERSION=" + bpy.app.version_string}
                    elif action == "scene_info":
                        objects = [{"name": o.name, "type": o.type} for o in bpy.data.objects]
                        result = {"ok": True, "stdout": "ASHEN_SCENE=" + json.dumps(objects)}
                    elif action == "execute":
                        script = request.get("script", "")
                        if not script:
                            raise ValueError("No Blender Python script supplied")
                        namespace = {"bpy": bpy, "os": os, "json": json, "work": work, "exports": work + "/exports"}
                        exec(compile(script, "ashen_job.py", "exec"), namespace, namespace)
                        result = {"ok": True, "stdout": str(namespace.get("result", "SCRIPT_COMPLETED"))}
                    else:
                        raise ValueError("Action not allowed: " + str(action))
                except Exception:
                    result = {"ok": False, "error": traceback.format_exc()}
                temp_file = result_file + ".tmp"
                with open(temp_file, "w") as f:
                    json.dump({"request_id": request_id, "result": result}, f)
                os.replace(temp_file, result_file)
                last_request = request_id
        time.sleep(0.15)
    except Exception as exc:
        print("ASHEN_SERVER_WARNING:", str(exc), flush=True)
"""

def github_put(path, content_bytes, message):
    url = f"{API}/{path}"
    old = requests.get(url, headers=HEADERS, params={"ref": BRANCH}, timeout=20)
    body = {"message": message, "branch": BRANCH, "content": base64.b64encode(content_bytes).decode()}
    if old.status_code == 200:
        body["sha"] = old.json()["sha"]
    elif old.status_code != 404:
        raise RuntimeError(f"GitHub read failed: {old.status_code} {old.text[:300]}")
    saved = requests.put(url, headers=HEADERS, json=body, timeout=60)
    if saved.status_code not in (200, 201):
        raise RuntimeError(f"GitHub write failed: {saved.status_code} {saved.text[:500]}")
    return saved.json().get("content", {}).get("html_url", "")

def publish_result(payload):
    data = json.dumps(payload, ensure_ascii=False, indent=2).encode()
    github_put("bridge/outbox/latest.json", data, "Ashen Bridge: publish Blender result")

def start_blender():
    if os.path.exists(PID_FILE):
        try:
            pid = int(open(PID_FILE).read().strip())
            os.kill(pid, 0)
            os.kill(pid, 9)
        except Exception:
            pass
    with open(SERVER_FILE, "w") as f:
        f.write(SERVER_CODE)
    log = open(LOG_FILE, "w")
    process = subprocess.Popen(["blender", "-b", "--python", SERVER_FILE], stdout=log, stderr=log, start_new_session=True)
    with open(PID_FILE, "w") as f:
        f.write(str(process.pid))
    time.sleep(3)
    if process.poll() is not None:
        raise RuntimeError("Blender server failed to start: " + open(LOG_FILE, errors="ignore").read()[-2000:])

def run_blender(command):
    action = command.get("action", "")
    if action not in ("ping", "scene_info", "execute"):
        return {"ok": False, "error": "Unsupported action"}
    request_id = uuid.uuid4().hex
    temp_file = REQUEST_FILE + ".tmp"
    request = {"request_id": request_id, "action": action, "script": command.get("script", "")}
    with open(temp_file, "w") as f:
        json.dump(request, f)
    os.replace(temp_file, REQUEST_FILE)
    deadline = time.time() + 180
    while time.time() < deadline:
        if os.path.exists(RESULT_FILE):
            try:
                data = json.load(open(RESULT_FILE))
                if data.get("request_id") == request_id:
                    return data["result"]
            except Exception:
                pass
        time.sleep(0.2)
    tail = open(LOG_FILE, errors="ignore").read()[-3000:] if os.path.exists(LOG_FILE) else ""
    return {"ok": False, "error": "Blender response timeout", "log": tail}

def upload_outputs(command):
    links = []
    for name in command.get("outputs", []):
        base = os.path.basename(name)
        if base != name or not base.lower().endswith((".blend", ".glb", ".gltf")):
            raise ValueError("Output must be a filename ending in .blend, .glb or .gltf")
        local = os.path.join(EXPORTS, base)
        if not os.path.isfile(local):
            raise FileNotFoundError("Blender did not create: " + base)
        size = os.path.getsize(local)
        if size > 45 * 1024 * 1024:
            raise ValueError("File exceeds the 45 MB GitHub upload limit for this bridge")
        url = github_put("Exports/" + base, open(local, "rb").read(), "Ashen Bridge: export " + base)
        links.append({"name": base, "size": size, "url": url})
    return links

print("ASHEN COLAB BRIDGE V2 RUNNING. Keep this cell active.")
start_blender()
print("Persistent Blender PID:", open(PID_FILE).read().strip())
last_id = None
while True:
    try:
        response = requests.get(RAW, params={"t": str(time.time())}, headers=HEADERS, timeout=10)
        response.raise_for_status()
        command = response.json()
        command_id = str(command.get("command_id", ""))
        action = command.get("action", "idle")
        if command_id and command_id != last_id and action != "idle":
            result = run_blender(command)
            files = upload_outputs(command) if result.get("ok") and command.get("outputs") else []
            publish_result({"command_id": command_id, "action": action, "result": result, "files": files, "completed_at": time.time()})
            last_id = command_id
            print("Completed:", command_id, action, result.get("ok"), "files:", len(files))
    except Exception as exc:
        print("Bridge warning:", str(exc)[:500])
    time.sleep(1)
