import os, time, json, base64, subprocess, tempfile, requests
from google.colab import userdata

OWNER = "Xagen26-prog"
REPO = "D333"
BRANCH = "colab-bridge"
TOKEN = userdata.get("GH_TOKEN")
if not TOKEN:
    raise RuntimeError("Add a Colab Secret named GH_TOKEN with a fine-grained GitHub token limited to this repository, Contents: Read and write.")

API = f"https://api.github.com/repos/{OWNER}/{REPO}/contents"
RAW = f"https://raw.githubusercontent.com/{OWNER}/{REPO}/{BRANCH}/bridge/inbox.json"
HEADERS = {"Authorization": f"Bearer {TOKEN}", "Accept": "application/vnd.github+json", "X-GitHub-Api-Version": "2022-11-28", "Cache-Control": "no-cache"}

def publish_result(payload):
    path = "bridge/outbox/latest.json"
    url = f"{API}/{path}"
    old = requests.get(url, headers=HEADERS, params={"ref": BRANCH}, timeout=30)
    body = {"message": "Colab Blender Bridge: publish result", "branch": BRANCH,
            "content": base64.b64encode(json.dumps(payload, ensure_ascii=False, indent=2).encode()).decode()}
    if old.status_code == 200:
        body["sha"] = old.json()["sha"]
    elif old.status_code != 404:
        raise RuntimeError(f"GitHub read failed: {old.status_code} {old.text[:300]}")
    saved = requests.put(url, headers=HEADERS, json=body, timeout=30)
    if saved.status_code not in (200, 201):
        raise RuntimeError(f"GitHub write failed: {saved.status_code} {saved.text[:500]}")

def run_blender(action):
    if action == "ping":
        code = "import bpy; print('ASHEN_BRIDGE_PONG'); print('BLENDER_VERSION=' + bpy.app.version_string)"
    elif action == "scene_info":
        code = "import bpy, json; print('ASHEN_SCENE=' + json.dumps([{'name':o.name,'type':o.type} for o in bpy.data.objects]))"
    else:
        return {"ok": False, "error": "Action not allowed"}
    result = subprocess.run(["blender", "-b", "--python-expr", code], capture_output=True, text=True, timeout=180)
    return {"ok": result.returncode == 0, "returncode": result.returncode, "stdout": result.stdout[-8000:], "stderr": result.stderr[-3000:]}

last_id = None
print("ASHEN COLAB BRIDGE RUNNING. Keep this cell active.")
while True:
    try:
        response = requests.get(RAW, params={"t": str(time.time())}, timeout=10)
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
