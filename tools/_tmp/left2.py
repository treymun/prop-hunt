import sys, subprocess, numpy as np
sys.path.insert(0, "tools")
import fix_model_flicker as f
def left(path):
    doc, data = f.read(path); out = []
    for m in doc["meshes"]:
        for p in m["primitives"]:
            pos = f.fetch(doc, data, p["attributes"]["POSITION"]).astype(float); tri = f.fetch(doc, data, p["indices"]).reshape(-1, 3).astype(int)
            near = f.NEAR; f.NEAR = 2.5e-4; r = f.moves(pos, tri, True); f.NEAR = near
            out.append(r[4][r[0] > 0].sum() / r[4].sum() * 100)
    return sum(out)
for line in open("tools/_tmp/list.txt"):
    n = line.strip(); r = []
    for c in ("5a56de3~1", "HEAD"):
        open("tools/_tmp/old.glb", "wb").write(subprocess.run(["git", "show", c + ":" + n], capture_output=True).stdout); r.append(left("tools/_tmp/old.glb"))
    print("%-22s original %.2f%%  before %.2f%%  now %.2f%%" % (n[13:], r[0], r[1], left(n)))
