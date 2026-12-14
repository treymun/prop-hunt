"""Gives the hips of the three people a real place on their texture (1.29.0).

Where an arm once touched the shirt, tools/mend_shoulders.py grew the surface again, but its triangles all lie on single points of
the texture: patches of plain colour with skin-coloured dots. Here every patch is laid flat on a free spot of the texture and
painted with the shirt round it. Little flaps that stand on their heads beside it are ironed flat, and what the arm left on the
good shirt (skin, a black outline) takes the colour of the clean shirt next to it. Faces, hair, hands, legs and the tie keep every
point of their picture (hands_off): the tool ends with an error if one changed.

    python tools/paint_hips.py in.glb out.glb        (once, after tools/mend_shoulders.py; before tools/bake_cloth.py)
"""
import io, os, sys
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fix_model_flicker import fetch, read, store, write
from mend_shoulders import put

GAP = 9 # texels kept clear round a patch
FAR_OFF = 22 # ... and between it and what hands_off() keeps: from a distance the GPU mixes what lies closer together


def picture(doc, data):
    prim = doc["meshes"][0]["primitives"][0]
    t = doc["materials"][prim["material"]]["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    return doc["images"][doc["textures"][t]["source"]]


def fill(tri, n):
    """Texels inside these triangles (their corners in texels)."""
    on = np.full((n, n), -1)
    for k, q in enumerate(tri):
        x0, y0 = np.maximum(np.floor(q.min(0)).astype(int) - 1, 0)
        x1, y1 = np.minimum(np.ceil(q.max(0)).astype(int) + 1, n - 1)
        if x1 < x0 or y1 < y0:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
        d = [(q[(c + 1) % 3, 0] - q[c, 0]) * (gy - q[c, 1]) - (q[(c + 1) % 3, 1] - q[c, 1]) * (gx - q[c, 0]) for c in range(3)]
        s = 1 if (q[1, 0] - q[0, 0]) * (q[2, 1] - q[0, 1]) - (q[1, 1] - q[0, 1]) * (q[2, 0] - q[0, 0]) > 0 else -1
        inside = np.all([s * v >= -0.35 for v in d], axis=0) # a little over the edge
        on[y0:y1 + 1, x0:x1 + 1][inside] = k
    return on


def smooth(w, t):
    """Corners inside the patch go between their neighbours until no triangle lies on its face."""
    ids, at = np.unique(t, return_inverse=True)
    at = at.reshape(-1, 3)
    p = np.zeros((len(ids), 2))
    p[at.reshape(-1)] = w.reshape(-1, 2)
    e = np.concatenate([at[:, [0, 1]], at[:, [1, 2]], at[:, [2, 0]]])
    u, k = np.unique(np.sort(e, 1), axis=0, return_counts=True)
    rim = np.zeros(len(ids), bool)
    rim[u[k == 1].reshape(-1)] = True
    deg = np.maximum(np.bincount(u.reshape(-1), minlength=len(ids)), 1)[:, None]
    for _ in range(300):
        c = p[at]
        s = (c[:, 1, 0] - c[:, 0, 0]) * (c[:, 2, 1] - c[:, 0, 1]) - (c[:, 1, 1] - c[:, 0, 1]) * (c[:, 2, 0] - c[:, 0, 0])
        if min((s > 0).sum(), (s < 0).sum()) < 2:
            break
        m = np.stack([np.bincount(u[:, 0], p[u[:, 1], d], len(ids)) + np.bincount(u[:, 1], p[u[:, 0], d], len(ids)) for d in (0, 1)], 1) / deg
        p = np.where(rim[:, None], p, p * 0.7 + m * 0.3)
    return p[at]


def place(w, taken, n):
    """A free spot for a patch, as big as it can be, turned if that helps. Marks it as taken."""
    far = np.fft.rfft2(taken)
    for size in (1.0, 0.85, 0.72, 0.6, 0.5):
        for turn in range(8):
            a = turn * np.pi / 4
            q = (w - w.mean((0, 1))) @ np.array([[np.cos(a), -np.sin(a)], [np.sin(a), np.cos(a)]]) * size
            q = q - q.min((0, 1)) + GAP
            on = fill(q, n) >= 0
            for _ in range(GAP - 1):
                on = on | np.roll(on, 1, 0) | np.roll(on, -1, 0) | np.roll(on, 1, 1) | np.roll(on, -1, 1)
            hit = np.fft.irfft2(far * np.conj(np.fft.rfft2(on)), (n, n))
            hi = (q.max((0, 1)) + GAP + 2).astype(int)
            hit = hit[: n - hi[1], : n - hi[0]]
            y, x = np.unravel_index(np.argmin(hit), hit.shape)
            if hit[y, x] < 0.5:
                taken |= np.roll(on, (y, x), (0, 1))
                print("    size %.2f, turned %d, at" % (size, turn * 45), x, y)
                return q + [x, y]
    raise SystemExit("no room")


def wider(on, by):
    """Grows a mask by so many texels, corners too."""
    for _ in range(by):
        for ax in (0, 1):
            on = on | np.roll(on, 1, ax) | np.roll(on, -1, ax)
    return on


def hands_off(img, q, pos, tri, bad, n, who):
    """Texels nobody may paint: all that is not the torso below the chest, and the tie."""
    mid = pos[tri].mean(1)
    keep = ~bad & ((mid[:, 1] > 1.36) | (mid[:, 1] < 0.93) | (np.abs(mid[:, 0]) > 0.3))
    if who == "tie":
        ks = np.nonzero(~bad & (mid[:, 1] > 0.93) & (np.abs(mid[:, 0]) < 0.16) & (mid[:, 2] < 0))[0]
        on = fill(q[ks], n)
        c = img[on >= 0]
        red = np.bincount(on[on >= 0], (c[:, 0] > 70) & (c[:, 1] < 0.4 * c[:, 0]), len(ks))
        keep[ks[red > 0]] = True
    return fill(q[keep], n) >= 0


def normals(p, t):
    f = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
    return f, np.stack([sum(np.bincount(t[:, k], f[:, c], len(p)) for k in range(3)) for c in range(3)], 1)


def iron(doc, data, at, pos, tri):
    """Flaps of shirt at the hips whose face looks into the body: pulled flat between their neighbours."""
    _, first, rep = np.unique(np.round(pos * 20000).astype(int), axis=0, return_index=True, return_inverse=True)
    rep = rep.reshape(-1)
    p, t = pos[first].copy(), rep[tri]
    whole = np.nonzero((t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 2] != t[:, 0]))[0]
    t = t[whole]
    old = p.copy()
    u = np.unique(np.sort(np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]), 1), axis=0)
    deg = np.maximum(np.bincount(u.reshape(-1), minlength=len(p)), 1)[:, None]
    wide = np.zeros(len(p), bool)
    for _ in range(4):
        f, _n = normals(p, t)
        c = p[t].mean(1)
        out = c * [1, 0, 1]
        wrong = ((f * out).sum(1) < -0.2 * np.linalg.norm(f, axis=1) * np.linalg.norm(out, axis=1)) & (c[:, 1] > 0.98) & (c[:, 1] < 1.2) \
            & (np.abs(c[:, 0]) > 0.1) & (np.abs(c[:, 0]) < 0.2) & (c[:, 2] > -0.16) & (np.linalg.norm(f, axis=1) > 1e-6)
        if not wrong.any():
            break
        soft = np.array([((c[wrong] - q) ** 2).sum(1).min() < 0.017 ** 2 for q in p])
        wide |= soft
        for _k in range(80):
            m = np.stack([np.bincount(u[:, 0], p[u[:, 1], d], len(p)) + np.bincount(u[:, 1], p[u[:, 0], d], len(p)) for d in range(3)], 1) / deg
            p = np.where(soft[:, None], m, p)
    # what is still folded over (a loop in the surface) lies flat now: turned round, it looks like the shirt above it
    f, nn = normals(p, np.where(wrong[:, None], t[:, ::-1], t))
    near = wide.copy()
    near[u[wide[u].any(1)].reshape(-1)] = True
    nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-12)
    print("    ironed", wide.sum(), "points, the farthest %.1f mm" % (np.linalg.norm(p - old, axis=1).max() * 1000), "left", wrong.sum())
    nor = fetch(doc, data, at["NORMAL"])
    pos, nor = np.where(wide[rep][:, None], p[rep], pos), np.where(near[rep][:, None], nn[rep], nor)
    tri[whole[wrong]] = tri[whole[wrong]][:, ::-1]
    i = doc["meshes"][0]["primitives"][0]["indices"]
    put(doc, data, i, tri.reshape(-1, 1).astype(fetch(doc, data, i).dtype))
    put(doc, data, at["POSITION"], pos.astype(np.float32))
    put(doc, data, at["NORMAL"], nor.astype(np.float32))
    return pos


def wash(img, q, pos, tri, nor, bad, n, who):
    """The torso below the chest: what is not the shirt's own colour takes that of the clean shirt next to it."""
    lim, low, top = {"tie": (9, 1.075, 1.34), "tee": (26, 1.0, 1.17), "last": (6, 0.95, 1.27)}[who]
    mid = pos[tri].mean(1)
    out = mid * [1, 0, 1]
    near = ~bad & (mid[:, 1] > low) & (mid[:, 1] < top) & (np.abs(mid[:, 0]) < 0.22) & (mid[:, 2] > -0.2) & ((nor[tri].mean(1) * out).sum(1) > 0)
    inside = np.clip((q.mean(1)).astype(int), 0, n - 1)
    near &= (mid[:, 1] < 1.2) | (img[inside[:, 1], inside[:, 0]].max(1) < 90) | (who == "tee") # not the bare elbow
    if who == "tie": # not the tie and its shadow
        near &= np.abs(mid[:, 0] - 0.01) > 0.07
    ks = np.nonzero(near)[0]
    on = fill(q[ks], n)
    yy, xx = np.nonzero(on >= 0)
    tr = ks[on[yy, xx]]
    c = img[yy, xx]
    usual = np.median(c, 0)
    count = np.maximum(np.bincount(tr, minlength=len(tri)), 1)
    col = np.stack([np.bincount(tr, c[:, d], len(tri)) for d in range(3)], 1) / count[:, None]
    worst = np.zeros(len(tri))
    np.maximum.at(worst, tr, np.abs(c - usual).max(1))
    good = ks[worst[ks] < lim]
    wrong = np.abs(c - usual).max(1) >= lim * 0.75
    if who == "tee":
        wrong &= c[:, 0] > c[:, 2] # the blue is trousers
    P = mid[tr[wrong]]
    new = np.empty((len(P), 3))
    for i in range(0, len(P), 4000):
        ww = 1 / (((P[i:i + 4000, None] - mid[good][None]) ** 2).sum(2) + 0.006 ** 2) ** 2
        new[i:i + 4000] = ww @ col[good] / ww.sum(1)[:, None]
    img[yy[wrong], xx[wrong]] = new
    print("    cleaned %.1f%% of the shirt" % (wrong.mean() * 100), "usual", np.round(usual))


def hem(img, ks, q, mid, area, c, n):
    """Red shirt over blue trousers: the edge went round whole triangles, like a saw. Now it runs smoothly."""
    ks = ks[(np.abs(mid[ks][:, 1] - 0.995) < 0.045) & (np.linalg.norm(mid[ks] - c, axis=1) < 0.15)]
    at = np.clip(q[ks].mean(1).astype(int), 0, n - 1)
    col = img[at[:, 1], at[:, 0]]
    red = col[:, 0] > col[:, 2]
    on = fill(q[ks], n)
    yy, xx = np.nonzero(on >= 0)
    k = on[yy, xx]
    a = q[ks][k]
    e, f, g = a[:, 1] - a[:, 0], a[:, 2] - a[:, 0], np.stack([xx + 0.5, yy + 0.5], 1) - a[:, 0]
    d = e[:, 0] * f[:, 1] - e[:, 1] * f[:, 0]
    d = np.where(np.abs(d) < 1e-6, 1e-6, d)
    b1, b2 = np.clip((g[:, 0] * f[:, 1] - g[:, 1] * f[:, 0]) / d, 0, 1), np.clip((e[:, 0] * g[:, 1] - e[:, 1] * g[:, 0]) / d, 0, 1)
    t = hem.pos[hem.tri[ks[k]]]
    p = t[:, 0] + (t[:, 1] - t[:, 0]) * b1[:, None] + (t[:, 2] - t[:, 0]) * b2[:, None]
    for i in range(0, len(p), 4000):
        dd = ((p[i:i + 4000, None] - mid[ks][None]) ** 2).sum(2)
        w = np.exp(-dd / (2 * 0.009 ** 2)) * area[ks]
        up = w @ red / np.maximum(w.sum(1), 1e-12) > 0.5
        for want, who in ((up, red), (~up, ~red)):
            now = img[yy[i:i + 4000], xx[i:i + 4000]]
            wrong = want & ((now[:, 0] > now[:, 2]) != bool(red[who][0]))
            ww = 1 / (dd[wrong][:, who] + 0.004 ** 2) ** 2
            img[yy[i:i + 4000][wrong], xx[i:i + 4000][wrong]] = ww @ col[who] / np.maximum(ww.sum(1), 1e-12)[:, None]


def main(src, dst):
    doc, data = read(src)
    who = "tie" if "tie" in os.path.basename(src) else ("tee" if "tee" in os.path.basename(src) else "last")
    at = doc["meshes"][0]["primitives"][0]["attributes"]
    pos, nor, uv = fetch(doc, data, at["POSITION"]).astype(float), fetch(doc, data, at["NORMAL"]), fetch(doc, data, at["TEXCOORD_0"])
    tri = fetch(doc, data, doc["meshes"][0]["primitives"][0]["indices"]).reshape(-1, 3).astype(int)
    pos = iron(doc, data, at, pos, tri)
    hem.pos, hem.tri = pos, tri
    nor = fetch(doc, data, at["NORMAL"])
    im = picture(doc, data)
    v = doc["bufferViews"][im["bufferView"]]
    img = np.asarray(Image.open(io.BytesIO(bytes(data[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]))).convert("RGB")).astype(float)
    n = img.shape[0]
    q = uv[tri] * n
    e, f = q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]
    flat = np.abs(e[:, 0] * f[:, 1] - e[:, 1] * f[:, 0]) / 2
    cr = np.cross(pos[tri[:, 1]] - pos[tri[:, 0]], pos[tri[:, 2]] - pos[tri[:, 0]])
    area = np.linalg.norm(cr, axis=1) / 2
    scale = np.sqrt(flat.sum() / area.sum()) # texels a metre
    bad = (flat < 1) & (area > 1e-6)
    _, rep = np.unique(np.round(pos * 5000).astype(int), axis=0, return_inverse=True)
    rep = rep.reshape(-1)
    root = {}

    def find(x):
        while root.setdefault(x, x) != x:
            x = root[x]
        return x

    for t in rep[tri[bad]]:
        root[find(t[0])] = find(t[1])
        root[find(t[1])] = find(t[2])
    patches = {}
    for k in np.nonzero(bad)[0]:
        patches.setdefault(find(rep[tri[k, 0]]), []).append(k)
    before, keep = img.copy(), hands_off(img, q, pos, tri, bad, n, who)
    taken = (fill(q[~bad], n) >= 0) | wider(keep, FAR_OFF - GAP)
    wash(img, q, pos, tri, nor, bad, n, who)
    good = np.nonzero(~bad)[0]
    mid = pos[tri].mean(1)
    col = img[np.clip((q.mean(1)[:, 1]).astype(int), 0, n - 1), np.clip((q.mean(1)[:, 0]).astype(int), 0, n - 1)]
    moved = uv.copy()
    for ks in patches.values():
        ks = np.array(ks)
        if len(ks) < 5:
            continue
        c = mid[ks].mean(0)
        # a piece of a cylinder, rolled flat
        p = pos[tri[ks]]
        r = np.hypot(c[0], c[2]) if abs(c[0]) > 0.05 else 0.15
        a = np.arctan2(p[..., 0], -p[..., 2])
        a0 = np.arctan2(c[0], -c[2])
        a = (a - a0 + np.pi) % (2 * np.pi) - np.pi
        w = np.stack([a * r, -p[..., 1]], 2) * scale
        w = smooth(w, rep[tri[ks]])
        e, f = w[:, 1] - w[:, 0], w[:, 2] - w[:, 0]
        s = e[:, 0] * f[:, 1] - e[:, 1] * f[:, 0]
        print(src, len(ks), "triangles, the wrong way round:", min((s > 0).sum(), (s < 0).sum()), "stretch", np.round(np.percentile(np.abs(s) / 2 / (area[ks] * scale ** 2), [2, 50, 98]), 2))
        w -= w.min((0, 1))
        w = place(w, taken, n)
        moved[tri[ks].reshape(-1)] = (w.reshape(-1, 2) / n)
        # paint it: the shirt round it, nearest first, without the bits of skin
        ring = good[(np.linalg.norm(mid[good] - c, axis=1) < 0.16) & (mid[good][:, 1] > p[..., 1].min() - 0.01) & ((nor[tri[good]].mean(1) @ [c[0], 0, c[2]]) > 0)]
        usual = np.median(col[ring], axis=0)
        off = np.abs(col[ring] - usual).max(1)
        clean = ring[off < 14]
        on = fill(w, n)
        yy, xx = np.nonzero(on >= 0)
        tr = ks[on[yy, xx]]
        # where each texel lies on the body
        A = w[on[yy, xx]]
        e, f, g = A[:, 1] - A[:, 0], A[:, 2] - A[:, 0], np.stack([xx + 0.5, yy + 0.5], 1) - A[:, 0]
        d = e[:, 0] * f[:, 1] - e[:, 1] * f[:, 0]
        d = np.where(np.abs(d) < 1e-6, 1e-6, d)
        b1, b2 = np.clip((g[:, 0] * f[:, 1] - g[:, 1] * f[:, 0]) / d, -.2, 1.2), np.clip((e[:, 0] * g[:, 1] - e[:, 1] * g[:, 0]) / d, -.2, 1.2)
        T = pos[tri[tr]]
        P = T[:, 0] + (T[:, 1] - T[:, 0]) * b1[:, None] + (T[:, 2] - T[:, 0]) * b2[:, None]
        out = np.empty((len(P), 3))
        for i in range(0, len(P), 4000):
            dd = ((P[i:i + 4000, None] - mid[clean][None]) ** 2).sum(2)
            ww = 1 / (dd + 0.004 ** 2) ** 2
            out[i:i + 4000] = ww @ col[clean] / ww.sum(1)[:, None]
        rough = np.random.RandomState(3).normal(size=(n, n))
        for _ in range(2):
            rough = (rough + np.roll(rough, 1, 0) + np.roll(rough, 1, 1) + np.roll(rough, -1, 0) + np.roll(rough, -1, 1)) / 5
        img[yy, xx] = out + rough[yy, xx][:, None] * 2.5
        for _ in range(GAP - 2): # run on past the edge
            on0 = on >= 0
            for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                o2 = np.roll(on, (dy, dx), (0, 1))
                new = (on < 0) & (o2 >= 0)
                img[new] = np.roll(img, (dy, dx), (0, 1))[new]
                on = np.where(new, o2, on)
        # dots of skin on the good triangles beside it
        spots = ring[(off >= 14) & (np.array([np.min(((pos[tri[ks]].reshape(-1, 3) - m) ** 2).sum(1)) for m in mid[ring]]) < 0.03 ** 2)]
        if len(spots):
            on = fill(q[spots], n)
            yy, xx = np.nonzero(on >= 0)
            P = mid[spots[on[yy, xx]]]
            now = img[yy, xx]
            wrong = np.abs(now - usual).max(1) > 12
            dd = ((P[wrong, None] - mid[clean][None]) ** 2).sum(2)
            ww = 1 / (dd + 0.004 ** 2) ** 2
            img[yy[wrong], xx[wrong]] = ww @ col[clean] / ww.sum(1)[:, None]
        print("    ring", len(ring), "clean", len(clean), "spots", len(spots), "usual", np.round(usual))
        if who == "tee" and len(ks) > 50:
            hem(img, np.concatenate([ks, good]), moved[tri] * n, mid, area, c, n)
    put(doc, data, at["TEXCOORD_0"], moved.astype(np.float32))
    edge = wider(keep, 3)
    edge &= fill(moved[tri] * n, n) < 0
    img[keep | edge] = before[keep | edge]
    blob = io.BytesIO()
    Image.fromarray(np.clip(img, 0, 255).round().astype(np.uint8)).save(blob, "JPEG", quality=95, subsampling=0)
    now = np.asarray(Image.open(blob).convert("RGB")).astype(float)
    blob = blob.getvalue()
    off = np.abs(now - before).max(2)[keep]
    print("    kept as it was: %d texels, the most one changed: %d of 255" % (keep.sum(), off.max()))
    if off.max() > 24: # (saving a JPEG moves them a little)
        raise SystemExit("%s: the face, the hair, the tie or the legs were painted over" % src)
    print("    picture", v["byteLength"], "->", len(blob))
    blob += b"\0" * (-len(blob) % 4)
    # the new picture goes where the old one was
    start = v.get("byteOffset", 0)
    end = start + v["byteLength"] + (-v["byteLength"] % 4)
    data[start:end] = blob
    for o in doc["bufferViews"]:
        if o.get("byteOffset", 0) > start:
            o["byteOffset"] += len(blob) - (end - start)
    v["byteLength"] = len(blob)
    write(dst, doc, data)


if __name__ == "__main__":
    main(*sys.argv[1:3])
