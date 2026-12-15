import sys, numpy as np
sys.path.insert(0, "tools")
import fix_model_flicker as f
for line in open("tools/_tmp/list.txt"):
    doc, data = f.read(line.strip())
    for m in doc["meshes"]:
        for p in m["primitives"]:
            pos = f.fetch(doc, data, p["attributes"]["POSITION"]).astype(float); tri = f.fetch(doc, data, p["indices"]).reshape(-1, 3).astype(int)
            near = f.NEAR; f.NEAR = 2.5e-4
            r = f.moves(pos, tri, True); f.NEAR = near
            bad = r[0] > 0
            print(line.strip()[13:], "still within 0.25 per mille: %d faces, %.2f%%" % (bad.sum(), r[4][bad].sum() / r[4].sum() * 100))
