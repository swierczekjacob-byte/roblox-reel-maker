#!/usr/bin/env python3
"""comfy_batch.py jobs.json workflow_api.json outdir [--host 127.0.0.1:8188] [--only s01,s02]
Runs on HomePC beside ComfyUI. Fills the API workflow's placeholders per job, queues it, waits, saves outdir/<id>.mp4.
Resumable: an existing outdir/<id>.mp4 is skipped. Logs seconds per job to outdir/times.json. Standard library only."""
import argparse, json, os, shutil, time, urllib.request, uuid
ap = argparse.ArgumentParser(); ap.add_argument("jobs"); ap.add_argument("workflow"); ap.add_argument("out")
ap.add_argument("--host", default="127.0.0.1:8188"); ap.add_argument("--only", default=""); ap.add_argument("--comfy-out", default="")
a = ap.parse_args(); os.makedirs(a.out, exist_ok=True)
H = f"http://{a.host}"
def post(path, data, ctype="application/json"):
    req = urllib.request.Request(H + path, data=data, headers={"Content-Type": ctype}); return json.loads(urllib.request.urlopen(req).read())
def get(path): return json.loads(urllib.request.urlopen(H + path).read())
def upload(p):
    b = "----v3" + uuid.uuid4().hex; name = os.path.basename(p); body = (f"--{b}\r\nContent-Disposition: form-data; name=\"image\"; "
        f"filename=\"{name}\"\r\nContent-Type: image/png\r\n\r\n").encode() + open(p, "rb").read() + f"\r\n--{b}\r\nContent-Disposition: form-data; name=\"overwrite\"\r\n\r\ntrue\r\n--{b}--\r\n".encode()
    return post("/upload/image", body, f"multipart/form-data; boundary={b}")["name"]
def fill(o, m):
    if isinstance(o, dict): return {k: fill(v, m) for k, v in o.items()}
    if isinstance(o, list): return [fill(v, m) for v in o]
    if isinstance(o, str) and o in m: return m[o]
    if isinstance(o, str):
        for k, v in m.items():
            if isinstance(v, str) and k in o: o = o.replace(k, v)
    return o
wf = json.load(open(a.workflow)); jobs = json.load(open(a.jobs))["jobs"]
only = set(x for x in a.only.split(",") if x); times = {}
tp = os.path.join(a.out, "times.json")
if os.path.exists(tp): times = json.load(open(tp))
for j in jobs:
    if only and j["id"] not in only: continue
    dst = os.path.join(a.out, j["id"] + ".mp4")
    if os.path.exists(dst): continue
    img = upload(j["still"]); t0 = time.time()
    g = fill(wf, {"__IMAGE__": img, "__PROMPT__": j["prompt"], "__NEG__": j["neg"], "__FRAMES__": j["frames"], "__SEED__": j["seed"],
                  "__W__": j["w"], "__H__": j["h"], "__PREFIX__": "v3/" + j["id"]})
    pid = post("/prompt", json.dumps({"prompt": g, "client_id": "v3"}).encode())["prompt_id"]
    while True:
        time.sleep(2); h = get(f"/history/{pid}")
        if pid in h and h[pid].get("status", {}).get("completed") is not None or (pid in h and h[pid].get("outputs")): break
    outs = h[pid].get("outputs", {}); found = None
    for node in outs.values():
        for key in ("gifs", "videos", "images"):
            for f in node.get(key, []):
                if f.get("filename", "").endswith((".mp4", ".webm")): found = f
    if not found: print(f"[v3] {j['id']}: no video output", h[pid].get("status")); continue
    src = os.path.join(a.comfy_out, found.get("subfolder", ""), found["filename"]) if a.comfy_out else None
    if src and os.path.exists(src): shutil.copy(src, dst)
    else:
        q = f"/view?filename={found['filename']}&subfolder={found.get('subfolder','')}&type={found.get('type','output')}"
        open(dst, "wb").write(urllib.request.urlopen(H + q).read())
    times[j["id"]] = round(time.time() - t0, 1); json.dump(times, open(tp, "w"), indent=1)
    print(f"[v3] {j['id']} {j['frames']}f {times[j['id']]} s")
print(f"[v3 batch] done: {len(times)} clips, mean {sum(times.values())/max(1,len(times)):.0f} s")
