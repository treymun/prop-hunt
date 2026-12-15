import sys, subprocess, numpy as np, os
sys.path.insert(0, "tools")
import fix_model_flicker as f
from collections import Counter
def opened(path):
    doc, data = f.read(path); n = 0
    for m in doc["meshes"]:
        for p in m["primitives"]:
            v = np.array(f.fetch(doc, data, p["attributes"]["POSITION"])).astype(float); i = np.array(f.fetch(doc, data, p["indices"])).reshape(-1, 3)
            s = np.ptp(v, 0).max()
            _, w = np.unique(np.round(v / s * 10000).astype(int), axis=0, return_inverse=True)
            t = w.reshape(-1)[i]; c = Counter()
            for a, b, d in t:
                for e in ((a, b), (b, d), (d, a)):
                    if e[0] != e[1]: c[tuple(sorted(e))] += 1
            n += sum(k == 1 for k in c.values())
    return n
names = subprocess.run(["git", "show", "--name-only", "--format=", "5a56de3"], capture_output=True, text=True).stdout.split()
for n in names:
    if n.startswith("assets/props/") and n.endswith(".glb"):
        open("tools/_tmp/old.glb", "wb").write(subprocess.run(["git", "show", "5a56de3~1:" + n], capture_output=True).stdout)
        print(n[13:], opened("tools/_tmp/old.glb"), "->", opened(n))
