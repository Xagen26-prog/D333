import os, json, time, base64, subprocess, requests, traceback
from google.colab import userdata

OWNER = "Xagen26-prog"
REPO = "D333"
BRANCH = "colab-bridge"
TOKEN = userdata.get("GH_TOKEN")
if not TOKEN:
    raise RuntimeError("Colab Secret GH_TOKEN is missing.")
API = f"https://api.github.com/repos/{OWNER}/{REPO}/contents"
INBOX = f"https://raw.githubusercontent.com/{OWNER}/{REPO}/{BRANCH}/bridge/inbox.json"
HEADERS = {"Authorization": f"Bearer {TOKEN}", "Accept": "application/vnd.github+json", "X-GitHub-Api-Version": "2022-11-28"}
WORK = "/content/ashen_blender_bridge"
EXPORTS = os.path.join(WORK, "exports")
os.makedirs(EXPORTS, exist_ok=True)

# Stop any leftover persistent Blender process from the previous bridge version.
old_pid_file = os.path.join(WORK, "blender.pid")
if os.path.exists(old_pid_file):
    try:
        old_pid = int(open(old_pid_file).read().strip())
        os.kill(old_pid, 9)
        print("Stopped leftover Blender server:", old_pid)
    except Exception:
        pass
    try:
        os.remove(old_pid_file)
    except Exception:
        pass

def gh_write(path, data, message):
    url = API + "/" + path
    old = requests.get(url, headers=HEADERS, params={"ref": BRANCH}, timeout=30)
    body = {"message": message, "branch": BRANCH, "content": base64.b64encode(data).decode("ascii")}
    if old.status_code == 200:
        body["sha"] = old.json()["sha"]
    elif old.status_code != 404:
        raise RuntimeError("GitHub read failed: " + str(old.status_code) + " " + old.text[:400])
    saved = requests.put(url, headers=HEADERS, json=body, timeout=90)
    if saved.status_code not in (200, 201):
        raise RuntimeError("GitHub write failed: " + str(saved.status_code) + " " + saved.text[:500])
    return saved.json().get("content", {}).get("html_url", "")

def run_one(command):
    action = command.get("action", "idle")
    if action not in ("ping", "scene_info", "execute"):
        return {"ok": False, "error": "Unsupported action: " + str(action)}
    result_path = os.path.join(WORK, "result.json")
    script_path = os.path.join(WORK, "job.py")
    log_path = os.path.join(WORK, "blender_job.log")
    if os.path.exists(result_path):
        os.remove(result_path)
    user_script = command.get("script", "") if action == "execute" else ""
    if action == "ping":
        job = "import bpy\nresult = 'ASHEN_BRIDGE_PONG; Blender ' + bpy.app.version_string\n"
    elif action == "scene_info":
        job = "import bpy, json\nresult = json.dumps([{'name': o.name, 'type': o.type} for o in bpy.data.objects])\n"
    else:
        job = "import bpy, os, json, traceback\nexports = " + repr(EXPORTS) + "\nos.makedirs(exports, exist_ok=True)\n"
        job += user_script + "\n"
        job += "result = str(globals().get('result', 'SCRIPT_COMPLETED'))\n"
    wrapper = "import json, traceback, os\np=" + repr(result_path) + "\n"
    wrapper += "try:\n    exec(compile(" + repr(job) + ", 'ashen_job.py', 'exec'), globals(), globals())\n    payload={'ok': True, 'result': str(globals().get('result', 'COMPLETED'))}\n"
    wrapper += "except Exception:\n    payload={'ok': False, 'error': traceback.format_exc()}\n"
    wrapper += "open(p,'w').write(json.dumps(payload))\n"
    open(script_path, "w").write(wrapper)
    proc = subprocess.run(["blender", "-b", "--python", script_path], capture_output=True, text=True, timeout=240)
    open(log_path, "w").write((proc.stdout or "") + "\n" + (proc.stderr or ""))
    if not os.path.exists(result_path):
        return {"ok": False, "error": "Blender did not return a result. Exit code: " + str(proc.returncode), "log": open(log_path, errors="ignore").read()[-4000:]}
    result = json.load(open(result_path))
    result["blender_exit_code"] = proc.returncode
    if proc.returncode != 0 and result.get("ok"):
        result["ok"] = False
        result["error"] = "Blender exited with code " + str(proc.returncode)
    return result

def upload_outputs(command):
    uploaded = []
    for name in command.get("outputs", []):
        base = os.path.basename(name)
        if base != name or not base.lower().endswith((".blend", ".glb", ".gltf")):
            raise ValueError("Invalid output filename: " + str(name))
        path = os.path.join(EXPORTS, base)
        if not os.path.isfile(path):
            raise FileNotFoundError("Output not created: " + base)
        size = os.path.getsize(path)
        if size > 45 * 1024 * 1024:
            raise ValueError(base + " exceeds 45 MB")
        url = gh_write("Exports/" + base, open(path, "rb").read(), "Ashen Bridge export: " + base)
        uploaded.append({"name": base, "size": size, "url": url})
    return uploaded

print("ASHEN COLAB BRIDGE V3 — one-shot mode")
try:
    inbox_api = API + "/bridge/inbox.json"
    response = requests.get(inbox_api, headers=HEADERS, params={"ref": BRANCH, "cache_bust": str(time.time())}, timeout=30)
    response.raise_for_status()
    inbox_data = response.json()
    command = json.loads(base64.b64decode(inbox_data["content"]).decode("utf-8"))
    command_id = str(command.get("command_id", ""))
    action = command.get("action", "idle")
    if not command_id or action == "idle":
        print("No pending command. Worker stopped.")
    else:
        print("Running:", command_id, action)
        result = run_one(command)
        files = upload_outputs(command) if result.get("ok") and command.get("outputs") else []
        report = {"command_id": command_id, "action": action, "result": result, "files": files, "completed_at": time.time()}
        gh_write("bridge/outbox/latest.json", json.dumps(report, ensure_ascii=False, indent=2).encode(), "Ashen Bridge V3 result: " + command_id)
        print("Completed:", command_id, "OK:", result.get("ok"), "Files:", len(files))
        print(json.dumps(report, ensure_ascii=False, indent=2))
except Exception as exc:
    print("WORKER ERROR:", str(exc))
    raise
