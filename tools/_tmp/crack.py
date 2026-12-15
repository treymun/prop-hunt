import sys, numpy as np
sys.path.insert(0, "tools")
import fix_model_flicker as f
doc, data = f.read("assets/props/trash_can.glb")
p = doc["meshes"][0]["primitives"][0]
v = np.array(f.fetch(doc, data, p["attributes"]["POSITION"])).astype(float); i = np.array(f.fetch(doc, data, p["indices"])).reshape(-1, 3)
if v.max() > 50: v = v / 32767.0
print("verts", len(v), "tris", len(i), "box", v.min(0), v.max(0), "materials", doc["materials"])
key = {}; w = np.zeros(len(v), int); u = []
for k, q in enumerate(np.round(v / (np.ptp(v, 0).max()) * 20000).astype(int)):
    t = tuple(q)
    if t not in key: key[t] = len(u); u.append(v[k])
    w[k] = key[t]
u = np.array(u); t = w[i]; t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]
from collections import Counter
c = Counter()
for a, b, d in t:
    for e in ((a, b), (b, d), (d, a)): c[tuple(sorted(e))] += 1
edge = [e for e, n in c.items() if n == 1]
print("welded", len(u), "open edges", len(edge), "over 2", sum(n > 2 for n in c.values()))
top = [e for e in edge if u[e[0]][1] > v[:, 1].max() - 0.2 * np.ptp(v[:, 1])]
print("open in the lid", len(top)); 
for e in top[:30]: print(np.round(u[e[0]], 3), np.round(u[e[1]], 3))
