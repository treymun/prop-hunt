"""Part faces that lie on top of each other inside a prop model (z-fighting, 1.23.0).

Generated models often hold two sheets in one place: back to back on a double-sided material (the
glass door of the Mini Fridge, spoke fans on the Bicycle) or a label drawn in the same plane as the
box under it. The graphics card then picks one or the other per pixel and the surface flickers.
Every such triangle is moved out along its own normal by under a thousandth of the model's size, and
its neighbours come along at the corners they share, so no hairline crack opens beside it.

    python tools/fix_model_flicker.py [--dry] [name ...]      (names as in assets/props/NAME.glb)

Then `godot --headless --path . --import`. Running it twice changes nothing the second time.
"""
import glob, json, os, struct, sys
import numpy as np

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TYPES = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
NEAR = 1.0e-3  # of the model's size: closer than this counts as "in the same place"
PUSH = 8.0e-4
BARY = [(a / 8.0, b / 8.0) for a in range(1, 8) for b in range(1, 8 - a)]


def read(path):
    raw = open(path, "rb").read()
    n = struct.unpack("<I", raw[12:16])[0]
    return json.loads(raw[20:20 + n]), bytearray(raw[20 + n + 8:])


def write(path, doc, data):
    while len(data) % 4:
        data.append(0)
    doc["buffers"][0]["byteLength"] = len(data)
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(data)))
        f.write(struct.pack("<II", len(text), 0x4E4F534A) + text)
        f.write(struct.pack("<II", len(data), 0x004E4942) + bytes(data))


def fetch(doc, data, i):
    a = doc["accessors"][i]
    v = doc["bufferViews"][a["bufferView"]]
    t, c = TYPES[a["componentType"]], WIDTH[a["type"]]
    off, step = v.get("byteOffset", 0) + a.get("byteOffset", 0), v.get("byteStride", 0) or c * t().itemsize
    return np.stack([np.frombuffer(data, t, a["count"], off + k * t().itemsize) if step == t().itemsize else
        np.ndarray((a["count"],), t, data, off + k * t().itemsize, (step,)) for k in range(c)], 1).copy()


def store(doc, data, i, arr, target):
    """Put a longer array in place of accessor i."""
    while len(data) % 4:
        data.append(0)
    blob = arr.tobytes()
    doc["bufferViews"].append({"buffer": 0, "byteOffset": len(data), "byteLength": len(blob), "target": target})
    data.extend(blob)
    a = dict(doc["accessors"][i])
    a.update(bufferView=len(doc["bufferViews"]) - 1, byteOffset=0, count=len(arr))
    if "min" in a:
        a["min"], a["max"] = arr.min(0).tolist(), arr.max(0).tolist()
    doc["accessors"].append(a)
    return len(doc["accessors"]) - 1


def moves(pos, tri, two_sided):
    """How far each triangle has to move along its normal (in model sizes), and which ones have to stay: what a
    moved label lies on."""
    size = np.ptp(pos, axis=0).max()
    a = pos[tri] / size
    e1, e2 = a[:, 1] - a[:, 0], a[:, 2] - a[:, 0]
    cr = np.cross(e1, e2)
    area = np.linalg.norm(cr, axis=1)
    live = area > 1e-9
    n = cr / np.maximum(area, 1e-12)[:, None]
    d11, d12, d22 = (e1 * e1).sum(1), (e1 * e2).sum(1), (e2 * e2).sum(1)
    den = np.maximum(d11 * d22 - d12 ** 2, 1e-30)
    lo, hi = a.min(1) - NEAR, a.max(1) + NEAR
    out = np.zeros(len(tri))
    stay = np.zeros(len(tri), bool)
    for k in np.nonzero(live)[0]:
        c = live & (np.abs(n @ n[k]) > 0.995) & (lo <= hi[k]).all(1) & (hi >= lo[k]).all(1)
        c[k] = False
        idx = np.nonzero(c)[0]
        if not len(idx):
            continue
        for u, v in BARY:
            w = a[k, 0] + e1[k] * u + e2[k] * v - a[idx, 0]
            dist = (w * n[idx]).sum(1)
            w1, w2 = (w * e1[idx]).sum(1), (w * e2[idx]).sum(1)
            s, t = (d22[idx] * w1 - d12[idx] * w2) / den[idx], (d11[idx] * w2 - d12[idx] * w1) / den[idx]
            hit = (np.abs(dist) < NEAR) & (s > 0.01) & (t > 0.01) & (s + t < 0.99)
            for q in idx[hit]:
                if n[q] @ n[k] < 0:
                    if two_sided:
                        out[k] = max(out[k], PUSH)
                elif area[k] < area[q] or (area[k] == area[q] and k > q): # the smaller one is the label
                    out[k] = max(out[k], PUSH * 1.5)
                    stay[q] = True
    return out, stay & (out == 0), size, n, area


def offsets(pos, tri, push, stay, size, n, area):
    """Where the corners of the moving triangles and of their neighbours go: {triangle: 3 x 3 offsets}.
    Round each point the triangles that hang together edge by edge move as one; the sheet behind is not one of them."""
    _, spot = np.unique(np.round(pos / size * 8000).astype(np.int64), axis=0, return_inverse=True)
    spot = spot.reshape(-1)[tri]
    use = [k for k in np.nonzero((area > 1e-9) & ~stay)[0] if len(set(spot[k])) == 3]
    edges = {}
    for k in use:
        for c in range(3):
            edges.setdefault((spot[k, c], spot[k, (c + 1) % 3]), []).append((k, c))
    root = {}

    def find(x):
        while root.setdefault(x, x) != x:
            root[x] = root[root[x]]
            x = root[x]
        return x

    for (p, q), there in edges.items():
        back = edges.get((q, p), [])
        pairs = sorted(((-(n[k] @ n[j]), k, c, j, d) for k, c in there for j, d in back), key=lambda x: x[0])
        seen = set()
        for _, k, c, j, d in pairs: # the two that go on most smoothly into each other belong together
            if (k, 0) in seen or (j, 1) in seen:
                continue
            seen |= {(k, 0), (j, 1)}
            root[find((k, c))] = find((j, (d + 1) % 3))
            root[find((k, (c + 1) % 3))] = find((j, d))
    way, far = {}, {}
    for k in np.nonzero(push > 0)[0]:
        for c in range(3):
            r = find((k, c))
            way[r] = way.get(r, 0) + n[k] * push[k]
            far[r] = max(far.get(r, 0), push[k])
    out = {}
    total = area.sum()
    for k in use:
        move = np.zeros((3, 3))
        for c in range(3):
            r = find((k, c))
            if r in way and np.linalg.norm(way[r]) > 0.5 * far[r]:
                move[c] = way[r] / np.linalg.norm(way[r]) * far[r] * size
        moved = (move @ n[k] > 0).sum()
        if push[k] > 0 and (moved == 0 or (moved == 1 and area[k] > 0.0015 * total)): # a sheet with hardly a point inside
            move[:] = n[k] * push[k] * size
        if move.any():
            out[k] = move
    return out


def fix(path, dry):
    doc, data = read(path)
    if doc.get("asset", {}).get("extras", {}).get("parted"):
        return
    told = []
    for mesh in doc["meshes"]:
        for prim in mesh["primitives"]:
            pos = fetch(doc, data, prim["attributes"]["POSITION"]).astype(np.float64)
            tri = fetch(doc, data, prim["indices"]).reshape(-1, 3).astype(np.int64)
            mat = doc["materials"][prim["material"]] if "material" in prim else {}
            push, stay, size, n, area = moves(pos, tri, mat.get("doubleSided", False))
            bad = np.nonzero(push > 0)[0]
            share = area[bad].sum() / area.sum() * 100
            if share < 0.15:
                continue
            told.append("%d of %d faces, %.1f%% of the surface" % (len(bad), len(tri), share))
            # moved corners become points of their own, shared by all that move the same way
            corners, shift, known = [], [], {}
            base = len(pos)
            for k, move in offsets(pos, tri, push, stay, size, n, area).items():
                for c in range(3):
                    if not move[c].any():
                        continue
                    key = (tri[k, c], *np.round(move[c] / size * 1e6).astype(int))
                    if key not in known:
                        known[key] = base + len(corners)
                        corners.append(tri[k, c])
                        shift.append(move[c])
                    tri[k, c] = known[key]
            corners, shift = np.array(corners), np.array(shift)
            for name, acc in list(prim["attributes"].items()):
                arr = fetch(doc, data, acc)
                extra = arr[corners].copy()
                if name == "POSITION":
                    extra = (pos[corners] + shift).astype(arr.dtype)
                prim["attributes"][name] = store(doc, data, acc, np.concatenate([arr, extra]), 34962)
            kind = np.uint32 if base + len(corners) > 65535 else np.uint16
            new = store(doc, data, prim["indices"], tri.reshape(-1, 1).astype(kind), 34963)
            doc["accessors"][new]["componentType"] = 5125 if kind is np.uint32 else 5123
            prim["indices"] = new
    if told:
        print("%-20s %s" % (os.path.basename(path)[:-4], "; ".join(told)), flush=True)
        if not dry:
            doc["asset"].setdefault("extras", {})["parted"] = True
            write(path, doc, data)


if __name__ == "__main__":
    names = [x for x in sys.argv[1:] if not x.startswith("--")]
    for p in ([os.path.join(HERE, "assets/props", x + ".glb") for x in names] or sorted(glob.glob(os.path.join(HERE, "assets/props/*.glb")))):
        fix(p, "--dry" in sys.argv)
