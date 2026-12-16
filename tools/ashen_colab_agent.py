import os, sys, json, time, subprocess, urllib.request, urllib.error, hashlib

REPO = "Xagen26-prog/D333"
BRANCH = "main"
API = "https://api.github.com/repos/" + REPO + "/contents/"
RAW = "https://raw.githubusercontent.com/" + REPO + "/" + BRANCH + "/"
WORK = "/content/ashen_blender_bridge"
SERVER = WORK + "/blender_server.py"
TOKEN = os.environ.get("ASHEN_GITHUB_TOKEN", "")
if not TOKEN:
    raise SystemExit("ASHEN_GITHUB_TOKEN is missing")
if not os.path.exists(SERVER):
    raise SystemExit("Existing blender_server.py not found in " + WORK)

def request(url, data=None, method=None):
    headers = {"User-Agent":"Ashen-Colab-Agent","Accept":"application/vnd.github+json"}
    if TOKEN:
        headers["Authorization"] = "Bearer " + TOKEN
    body = None if data is None else json.dumps(data).encode()
    req = urllib.request.Request(url, data=body, headers=headers, method=method)
    with urllib.request.urlopen(req, timeout=30) as r:
        return r.read().decode()

def publish_result(payload):
    path = "ashen_bridge/result.json"
    url = API + path
    try:
        old = json.loads(request(url))
        sha = old.get("sha")
    except Exception:
        sha = None
    content = json.dumps(payload, ensure_ascii=False, indent=2)
    import base64
    body = {"message":"Ashen Colab: Blender result","content":base64.b64encode(content.encode()).decode(),"branch":BRANCH}
    if sha:
        body["sha"] = sha
    request(url, body, "PUT")

blender_log = open(WORK + "/agent_blender.log","a", buffering=1)
blender = subprocess.Popen(
    ["/usr/bin/blender","--background","--python",SERVER],
    stdin=subprocess.PIPE, stdout=blender_log, stderr=subprocess.STDOUT,
    text=True, bufsize=1
)
print("ASHEN_AGENT_STARTED", flush=True)
print("BLENDER_PID=" + str(blender.pid), flush=True)

last_id = ""
while blender.poll() is None:
    try:
        raw = request(RAW + "ashen_bridge/command.json?nocache=" + str(time.time_ns()))
        cmd = json.loads(raw)
        rid = str(cmd.get("request_id",""))
        if rid and rid != last_id and cmd.get("action") == "execute":
            local_result = WORK + "/result.json"
            if os.path.exists(local_result):
                os.remove(local_result)
            blender.stdin.write(json.dumps(cmd) + "\n")
            blender.stdin.flush()
            answer = None
            for _ in range(600):
                if os.path.exists(local_result):
                    try:
                        with open(local_result) as f:
                            answer = json.load(f)
                        break
                    except Exception:
                        pass
                if blender.poll() is not None:
                    break
                time.sleep(0.5)
            if answer is None:
                answer = {"ok":False,"error":"Blender response timeout or process stopped"}
            publish_result({"request_id":rid,"result":answer,"completed_at":time.time()})
            last_id = rid
            print("COMPLETED " + rid + " " + str(answer.get("ok")), flush=True)
    except Exception as e:
        print("AGENT_WARNING " + repr(e), flush=True)
    time.sleep(3)
print("BLENDER_STOPPED", flush=True)
