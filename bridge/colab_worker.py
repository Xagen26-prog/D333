import os, time, json, base64, subprocess, requests, uuid, signal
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
os.makedirs(WORK, exist_ok=True)
REQUEST_FILE = WORK + "/request.json"
RESULT_FILE = WORK + "/result.json"
PID_FILE = WORK + "/blender.pid"
SERVER_FILE = WORK + "/blender_server.py"
LOG_FILE = WORK + "/blender.log"

SERVER_CODE = """import bpy, os, json, time
work = "/content/ashen_blender_bridge"
request_file = work + "/request.json"
result_file = work + "/result.json"
last_request = ""
print("ASHEN_PERSISTENT_BLENDER_READY", flush=True)
while True:
    try:
        if os.path.exists(request_file):
            with open(request_file, "r") as f:
                request = json.load(f)
            request_id = str(request.get("request_id", ""))
            if request_id and request_id != last_request:
                action = request.get("action", "")
                if action == "ping":
                    result = {"ok": True, "returncode": 0, "stdout": "ASHEN_BRIDGE_PONG\\nBLENDER_VERSION=" + bpy.app.version_string, "stderr": ""}
                elif action == "scene_info":
                    objects = [{"name": o.name, "type": o.type} for o in bpy.data.objects]
                    result = {"ok": True, "returncode": 0, "stdout": "ASHEN_SCENE=" + json.dumps(objects), "stderr": ""}
                else:
                    result = {"ok": False, "error": "Action not allowed: " + action}
                temp_file = result_file + ".tmp"
                with open(temp_file, "w") as f:
                    json.dump({"request_id": request_id, "result": result}, f)
                os.replace(temp_file, result_file)
                last_request = request_id
    except Exception as exc:
        print("ASHEN_SERVER_WARNING:", str(exc), flush=True)
    time.sleep(0.15)
"""

def publish_result(payload):
    path = "bridge/outbox/latest.json"
    url = f"{API}/{path}"
    old = requests.get(url, headers=HEADERS, params={"ref": BRANCH}, timeout=15)
    body = {"message": "Colab Blender Bridge: publish result", "branch": BRANCH,
            "content": base64.b64encode(json.dumps(payload, ensure_ascii=False, indent=2).encode()).decode()}
    if old.status_code == 200:
        body["sha"] = old.json()["sha"]
    elif old.status_code != 404:
        raise RuntimeError(f"GitHub read failed: {old.status_code} {old.text[:300]}")
    saved = requests.put(url, headers=HEADERS, json=body, timeout=20)
    if saved.status_code not in (200, 201):
        raise RuntimeError(f"GitHub write failed: {saved.status_code} {saved.text[:500]}")

def blender_is_alive():
    if not os.path.exists(PID_FILE):
        return False
    try:
        pid = int(open(PID_FILE).read().strip())
        os.kill(pid, 0)
        return True
    except Exception:
        return False

def start_blender():
    if blender_is_alive():
        return
    with open(SERVER_FILE, "w") as f:
        f.write(SERVER_CODE)
    log = open(LOG_FILE, "a")
    process = subprocess.Popen(["blender", "-b", "--python", SERVER_FILE], stdout=log, stderr=log, start_new_session=True)
    with open(PID_FILE, "w") as f:
        f.write(str(process.pid))
    time.sleep(2)
    if process.poll() is not None:
        raise RuntimeError("Persistent Blender failed to start. Check " + LOG_FILE)

def run_blender(action):
    if action not in ("ping", "scene_info"):
        return {"ok": False, "error": "Action not allowed"}
    start_blender()
    request_id = uuid.uuid4().hex
    temp_file = REQUEST_FILE + ".tmp"
    with open(temp_file, "w") as f:
        json.dump({"request_id": request_id, "action": action}, f)
    os.replace(temp_file, REQUEST_FILE)
    deadline = time.time() + 60
    while time.time() < deadline:
        if os.path.exists(RESULT_FILE):
            try:
                data = json.load(open(RESULT_FILE))
                if data.get("request_id") == request_id:
                    return data["result"]
            except Exception:
                pass
        time.sleep(0.15)
    tail = open(LOG_FILE, errors="ignore").read()[-2000:] if os.path.exists(LOG_FILE) else ""
    return {"ok": False, "error": "Persistent Blender response timeout", "log": tail}

last_id = None
print("ASHEN COLAB BRIDGE RUNNING. Persistent Blender mode. Keep this cell active.")
start_blender()
print("Persistent Blender PID:", open(PID_FILE).read().strip())
while True:
    try:
        response = requests.get(RAW, params={"t": str(time.time())}, headers={"Cache-Control": "no-cache"}, timeout=10)
        response.raise_for_status()
        command = response.json()
        command_id = str(command.get("command_id", ""))
        action = command.get("action", "idle")
        if command_id and command_id != last_id and action != "idle":
            result = run_blender(action)
            publish_result({"command_id": command_id, "action": action, "result": result, "completed_at": time.time()})
            last_id = command_id
            print("Completed:", command_id, action, result.get("ok"))
    except Exception as exc:
        print("Bridge warning:", str(exc)[:500])
    time.sleep(1)
