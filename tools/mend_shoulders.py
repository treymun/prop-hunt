"""Mends the torn shoulders and the torn left hip of the hunter models (1.23.0).

The characters were modelled with their arms down and bent into the aiming pose in one piece: the sleeve was
left as fans of stretched triangles, with spikes round the joint ("the shoulder looks cut open"). The surface is
closed, so the bad patch can be grown again: everything close to a stretched or folded triangle is let go and
gets the smoothest surface that carries on from the good shirt and the good sleeve around it (thin plate),
and the joint weights are blended over the patch in the same way, so it also bends smoothly.

    python tools/mend_shoulders.py in.glb out.glb [pull]        (once, after tools/blender/add_hands.py)

At the left hip, where the hand once touched the shirt, the same is done to one fan of triangles round a
single point, and its skin-coloured bits take the colour of the nearest clean shirt.

`pull` = how much the sound bits inside the patch still draw it to their old place: less is rounder, more
keeps the folds and the sleeve's hem. Used: hunter_tie 0.1, laststand 0.2, hunter_tee 0.25.
"""
import io, os, sys
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fix_model_flicker import fetch, read, store, write

LONG = 0.026 # metres: good shirt triangles are about half of this
REACH = 0.19 # only this close to a shoulder joint
SPREAD = 0.022 # the patch goes this far past the last bad triangle


def put(doc, data, i, arr):
    """Write changed numbers back over accessor i."""
    a = doc["accessors"][i]
    v = doc["bufferViews"][a["bufferView"]]
    off = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    assert v.get("byteStride", 0) in (0, arr.dtype.itemsize * arr.shape[1])
    data[off:off + arr.nbytes] = arr.tobytes()
    if "min" in a:
        a["min"], a["max"] = arr.min(0).tolist(), arr.max(0).tolist()


def main(src, dst, pull=0.1):
    doc, data = read(src)
    prim = doc["meshes"][0]["primitives"][0]
    at = prim["attributes"]
    pos, nor = fetch(doc, data, at["POSITION"]), fetch(doc, data, at["NORMAL"])
    jo, we = fetch(doc, data, at["JOINTS_0"]), fetch(doc, data, at["WEIGHTS_0"])
    tri = fetch(doc, data, prim["indices"]).reshape(-1, 3).astype(int)
    skin = doc["skins"][0]
    names = [doc["nodes"][n].get("name") for n in skin["joints"]]
    ibm = skin["inverseBindMatrices"]
    a = doc["accessors"][ibm]
    v = doc["bufferViews"][a["bufferView"]]
    mats = np.frombuffer(data, np.float32, a["count"] * 16, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, 4, 4).copy()
    joint = {n: np.linalg.inv(mats[k].T.astype(float))[:3, 3] for k, n in enumerate(names)}
    # one surface again: the file holds a vertex once per texture seam
    key = {}
    rep = np.array([key.setdefault(tuple(q), i) for i, q in enumerate(np.round(pos * 5000).astype(int).tolist())])
    t = rep[tri]
    t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]
    near = {}
    for x in t:
        for k in range(3):
            near.setdefault(x[k], set()).update((x[(k + 1) % 3], x[(k + 2) % 3]))
    p = pos.astype(float)
    scale = float(we.max()) if we.dtype != np.float32 else 1.0
    full = np.zeros((len(pos), len(names)))
    for k in range(4):
        np.add.at(full, (np.arange(len(pos)), jo[:, k]), we[:, k] / scale)
    changed = set()

    def grow(free, seeds, pull):
        """The smoothest surface (and joint weights) over `free` that carries on from everything round it."""
        ring = set(free)
        for _ in range(2):
            ring |= {j for i in ring for j in near[i]}
        allv = sorted(ring)
        col = {i: k for k, i in enumerate(allv)}
        inner = [i for i in allv if near[i] <= ring]
        lap = np.zeros((len(inner), len(allv)))
        for r, i in enumerate(inner):
            lap[r, col[i]] = 1.0
            for j in near[i]:
                lap[r, col[j]] -= 1.0 / len(near[i])
        isfree = np.zeros(len(allv), bool)
        isfree[[col[i] for i in free]] = True
        fixed = np.array(allv)[~isfree]
        A = lap[:, isfree]
        order = np.array(allv)[isfree]
        hold = np.diag([0.0 if i in seeds else pull for i in order])
        hold = hold[hold.any(1)]
        p[order] = np.linalg.lstsq(np.vstack([A, hold]), np.vstack([-lap[:, ~isfree] @ p[fixed], hold @ p[order]]), rcond=None)[0]
        w = np.linalg.lstsq(A, -lap[:, ~isfree] @ full[rep[fixed]], rcond=None)[0].clip(0.0)
        full[order] = w / w.sum(1, keepdims=True)

    for s in "LR":
        c = joint["UpperArm" + s]
        ours = np.linalg.norm(p[t].mean(1) - c, axis=1) < REACH
        tt = t[ours]
        e = np.stack([np.linalg.norm(p[tt[:, k]] - p[tt[:, (k + 1) % 3]], axis=1) for k in range(3)], 1)
        n = np.cross(p[tt[:, 1]] - p[tt[:, 0]], p[tt[:, 2]] - p[tt[:, 0]])
        area = np.linalg.norm(n, axis=1)
        thin = area / np.maximum(e.max(1) ** 2, 1e-12) < 0.12
        bad = (e.max(1) > LONG) | (thin & (e.max(1) > 0.018))
        # folds: neighbours that face nearly opposite ways
        n /= np.maximum(area[:, None], 1e-12)
        side = {}
        for i, x in enumerate(tt):
            for k in range(3):
                side.setdefault(tuple(sorted((x[k], x[(k + 1) % 3]))), []).append(i)
        for f in side.values():
            if len(f) == 2 and n[f[0]] @ n[f[1]] < -0.2:
                bad[f] = True
        seeds = set(tt[bad].ravel().tolist())
        dist = {i: 0.0 for i in seeds} # walking distance over the surface from the bad part
        todo = list(seeds)
        while todo:
            nxt = []
            for i in todo:
                for j in near[i]:
                    d = dist[i] + float(np.linalg.norm(p[i] - p[j]))
                    if d < SPREAD and d < dist.get(j, 9.0):
                        dist[j] = d
                        nxt.append(j)
            todo = nxt
        free = {i for i in dist if np.linalg.norm(p[i] - c) < REACH + 0.03}
        # islands of old surface inside the patch would stick up as corners: they only pull
        left = {i for i in set(t.ravel().tolist()) if i not in free and np.linalg.norm(p[i] - c) < REACH + 0.06}
        while left:
            isle, todo = set(), [left.pop()]
            while todo:
                i = todo.pop()
                isle.add(i)
                for j in near[i]:
                    if j in left:
                        left.discard(j)
                        todo.append(j)
            if len(isle) < 160 and not any(j not in isle and j not in free for i in isle for j in near[i]):
                free |= isle
        free = sorted(free)
        grow(free, seeds, pull)
        changed |= set(free)
        print(os.path.basename(src), s, "triangles", len(tt), "bad", int(bad.sum()), "patch", len(free), "vertices")
    # --- the hip
    waist = [i for i in near if 0.92 < p[i][1] < 1.2 and p[i][0] < -0.05]
    hub = max(waist, key=lambda i: len(near[i]))
    fan = {hub} | near[hub]
    # on some of them this cap was put in inside out: it has to face like the shirt it is sewn to
    own = (t == hub).any(1)
    way = {}
    for x in t[own]:
        for k in range(3):
            way[(x[k], x[(k + 1) % 3])] = True
    same = sum((x[k], x[(k + 1) % 3]) in way for x in t[~own] for k in range(3))
    if same > len(near[hub]) // 2: # sewn properly, two neighbours run along their shared edge in opposite ways
        flip = (rep[tri] == hub).any(1)
        tri[flip] = tri[flip][:, ::-1]
        print("   turned the cap round:", int(flip.sum()), "triangles")
    free = set(fan)
    for i in set(t.ravel().tolist()):
        if i not in free and min(np.linalg.norm(p[i] - p[j]) for j in fan) < 0.016 and near[i] & free:
            free.add(i)
    print(os.path.basename(src), "hip: a fan of", len(near[hub]), "at", np.round(p[hub], 3), "patch", len(free), "vertices")
    grow(sorted(free), fan, 0.1)
    # the middle of the fan would sit at the average of its rim, a dimple: put it on the curve through the rim
    cloud = p[sorted(free - {hub})] - p[hub]
    out = np.array([p[hub][0], 0.0, p[hub][2]])
    out /= np.linalg.norm(out)
    a1 = np.cross([0.0, 1.0, 0.0], out)
    x, y, z = cloud @ a1, cloud[:, 1], cloud @ out
    fit = np.linalg.lstsq(np.stack([x * x, x * y, y * y, x, y, np.ones_like(x)], 1), z, rcond=None)[0]
    p[hub] += out * np.clip(fit[5], -0.02, 0.02)
    changed |= free
    hip = np.isin(rep[tri], list(free)).sum(1) >= 2
    touched = np.isin(rep, list(changed))
    p = p[rep]
    full = full[rep]
    # normals: smooth over the patch and the ring that touches it
    nn = np.zeros_like(p)
    cr = np.cross(p[tri[:, 1]] - p[tri[:, 0]], p[tri[:, 2]] - p[tri[:, 0]])
    for k in range(3):
        np.add.at(nn, rep[tri[:, k]], cr)
    nn = nn[rep]
    nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-12)
    edge = set(changed)
    for i in changed:
        edge |= near[i]
    renew = np.isin(rep, list(edge))
    nor[renew] = nn[renew].astype(np.float32)
    pos[touched] = p[touched].astype(np.float32)
    best = np.argsort(-full, axis=1)[:, :4]
    val = np.take_along_axis(full, best, 1)
    val /= val.sum(1, keepdims=True)
    jo[touched] = best[touched].astype(jo.dtype)
    if we.dtype == np.float32:
        we[touched] = val[touched]
    else:
        q = np.round(val * scale).astype(int)
        q[:, 0] += int(scale) - q.sum(1)
        we[touched] = q[touched].astype(we.dtype)
    put(doc, data, at["POSITION"], pos)
    put(doc, data, at["NORMAL"], nor)
    put(doc, data, at["JOINTS_0"], jo)
    put(doc, data, at["WEIGHTS_0"], we)
    # the hip's colour: every mended triangle gets one point of the picture, from the nearest clean shirt
    uv, col = fetch(doc, data, at["TEXCOORD_0"]), fetch(doc, data, at["COLOR_0"])
    pic = doc["images"][doc["textures"][doc["materials"][prim["material"]]["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]]
    v = doc["bufferViews"][pic["bufferView"]]
    img = np.asarray(Image.open(io.BytesIO(data[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]])).convert("RGB")).astype(float)
    c = pos[rep[hub]]
    own = np.linalg.norm(pos - c, axis=1)
    around = np.where((own < 0.2) & (pos[:, 1] > c[1] - 0.01) & ~np.isin(rep, list(free)) & (col[:, 0] > 60000))[0]
    px = img[(uv[around, 1] % 1.0 * (img.shape[0] - 1)).astype(int), (uv[around, 0] % 1.0 * (img.shape[1] - 1)).astype(int)]
    good = around[np.abs(px - np.median(px, axis=0)).sum(1) < 36]
    print("   clean shirt points", len(good), "of", len(around), "colour", np.median(px, axis=0), "triangles", int(hip.sum()))
    which = np.where(hip)[0]
    take = tri[which].ravel()
    mid = pos[tri[which]].mean(1)
    from_ = np.repeat([good[np.argmin(np.linalg.norm(pos[good] - m, axis=1))] for m in mid], 3)
    fresh = {"POSITION": pos, "NORMAL": nor, "TEXCOORD_0": uv, "COLOR_0": col, "JOINTS_0": jo, "WEIGHTS_0": we}
    for k, arr in fresh.items():
        more = arr[from_] if k in ("TEXCOORD_0", "COLOR_0") else arr[take]
        at[k] = store(doc, data, at[k], np.concatenate([arr, more]).astype(arr.dtype), 34962)
    new = tri.copy()
    new[which] = len(pos) + np.arange(len(take)).reshape(-1, 3)
    idx = fetch(doc, data, prim["indices"])
    assert new.max() < 65535 or idx.dtype == np.uint32
    prim["indices"] = store(doc, data, prim["indices"], new.reshape(-1, 1).astype(idx.dtype), 34963)
    write(dst, doc, data)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2], *map(float, sys.argv[3:4]))
