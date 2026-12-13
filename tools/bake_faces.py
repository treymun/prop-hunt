"""Faces that move (1.27.0): draws each person's blink, grin and shocked face from the model's own colours.
   python tools/bake_faces.py [--look=DIR]        (numpy and Pillow; then Godot --import)
The three people (assets/hunters/*.glb) are one skin with the face painted on: no eyelids, no jaw, no face bones.
So every face is laid out flat, seen straight on, and pulled about like a photograph: mouth corners up, jaw down,
brows up, lids shut; teeth, tongue and wide eyes are painted in. HunterBody's shader lays the pictures over the face.
Writes assets/hunters/face_NAME.png, 2x2 pictures of 512: blink | grin / shock | where paint may go (not on glasses);
and puts two things into the glb: TEXCOORD_1 = where a point lies on that flat picture, COLOR_0 green = it is face.
Run it again after rig_hunters.py or add_hands.py. --look=DIR also saves the four pictures over the calm face."""
import io, json, struct, sys
import numpy as np
from PIL import Image

N = 512      # pixels of one picture
SIZE = 0.17  # metres it covers
U = 700.0    # the measures below are in 1/700 of it

# yaw, pitch, roll = the way the head looks in the model; at = middle of the picture.  eyes = [x, y, half width, half height]
# mouth = [x, y, half width]; brow = height of the brows; lid = how far a lid travels; glass = the eyes are behind glasses
WHO = {
    "hunter_tie": dict(turn=(-17, 0, 10.5), at=(0.029, 1.648, -0.03), move=(115, 86), eyes=[[207, 206, 47, 24], [485, 206, 47, 24]],
        mouth=[355, 492, 108], brow=135, lid=30, iris=(92, 66, 46), glass=None),
    "hunter_tee": dict(turn=(-16, 0, 11.7), at=(0.028, 1.645, -0.03), move=(136, 86), eyes=[[204, 192, 46, 25], [482, 192, 46, 25]],
        mouth=[347, 466, 116], brow=150, lid=28, iris=(98, 122, 142), glass=124),
    "laststand": dict(turn=(-20, 0, 12.0), at=(0.029, 1.645, -0.03), move=(105, 86), eyes=[[212, 211, 45, 25], [484, 208, 45, 25]],
        mouth=[352, 505, 104], brow=118, lid=30, iris=(88, 78, 72), glass=62),
}


def load(f):
    d = open(f, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    return json.loads(d[20:20 + n]), bytearray(d[20 + n + 8:])


def view(j, b, i):
    a = j["accessors"][i]
    v = j["bufferViews"][a["bufferView"]]
    t = {5126: np.float32, 5123: np.uint16, 5121: np.uint8, 5125: np.uint32}[a["componentType"]]
    c = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    assert v.get("byteStride", c * np.dtype(t).itemsize) == c * np.dtype(t).itemsize
    start = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    return np.frombuffer(bytes(b[start:start + a["count"] * c * np.dtype(t).itemsize]), t).reshape(-1, c)


def axes(yaw, pitch, roll):
    y, p, r = np.radians([yaw, pitch, roll])
    f = np.array([np.sin(y) * np.cos(p), np.sin(p), -np.cos(y) * np.cos(p)])
    right = np.cross([0, 1.0, 0], f)
    right /= np.linalg.norm(right)
    up = np.cross(f, right)
    return right * np.cos(r) + up * np.sin(r), up * np.cos(r) - right * np.sin(r), f


def flat_face(P, UV, I, T, r, u, f, at):
    """The face's own colours, seen straight on."""
    q = P - at
    px, py, Z = (q @ r / SIZE + 0.5) * N, (0.5 - q @ u / SIZE) * N, q @ f
    img, zb = np.zeros((N, N, 3), np.float32), np.full((N, N), -9.0)
    h, w, _ = T.shape
    for t in I:
        x, y = px[t], py[t]
        if x.max() < 0 or x.min() > N or y.max() < 0 or y.min() > N or Z[t].max() < -0.05:
            continue
        d = (x[1] - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (y[1] - y[0])
        if abs(d) < 1e-9:
            continue
        x0, x1, y0, y1 = max(int(x.min()), 0), min(int(x.max()) + 1, N - 1), max(int(y.min()), 0), min(int(y.max()) + 1, N - 1)
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + .5, np.arange(y0, y1 + 1) + .5)
        b1 = ((gx - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (gy - y[0])) / d
        b2 = ((x[1] - x[0]) * (gy - y[0]) - (gx - x[0]) * (y[1] - y[0])) / d
        b0 = 1 - b1 - b2
        z = b0 * Z[t[0]] + b1 * Z[t[1]] + b2 * Z[t[2]]
        part = zb[y0:y1 + 1, x0:x1 + 1]
        m = (b0 >= -1e-4) & (b1 >= -1e-4) & (b2 >= -1e-4) & (z > part)
        if not m.any():
            continue
        part[m] = z[m]
        uv = b0[..., None] * UV[t[0]] + b1[..., None] * UV[t[1]] + b2[..., None] * UV[t[2]]
        c = pick(T, (uv[..., 0] % 1) * w - .5, (uv[..., 1] % 1) * h - .5)
        img[y0:y1 + 1, x0:x1 + 1][m] = c[m]
    return img, zb


def pick(T, fx, fy):
    h, w = T.shape[:2]
    fx, fy = np.clip(fx, 0, w - 1.001), np.clip(fy, 0, h - 1.001)
    ix, iy = fx.astype(int), fy.astype(int)
    ax, ay = fx - ix, fy - iy
    if T.ndim == 3:
        ax, ay = ax[..., None], ay[..., None]
    return (T[iy, ix] * (1 - ax) + T[iy, ix + 1] * ax) * (1 - ay) + (T[iy + 1, ix] * (1 - ax) + T[iy + 1, ix + 1] * ax) * ay


# ---------------------------------------------------------------- drawing, in 1/700 of the picture

Y, X = (np.mgrid[0:N, 0:N] + 0.5) * U / N


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def blur(a, r):
    r = max(int(round(r * N / U)), 1)
    k = np.exp(-np.linspace(-2, 2, 2 * r + 1) ** 2)
    k /= k.sum()
    for ax in (0, 1):
        p = np.pad(a, [(r, r) if i == ax else (0, 0) for i in range(a.ndim)], "edge")
        a = sum(k[i] * np.take(p, np.arange(i, i + N), ax) for i in range(2 * r + 1))
    return a


def grab(B, x, y):
    return pick(B, x * N / U - .5, y * N / U - .5)


def lay(img, color, a):
    return img + (np.asarray(color, np.float32) - img) * a[..., None]


def dim(img, by, a):
    return img * (1 - (1 - np.asarray(by, np.float32)) * a[..., None])


def mouth(B, m, wide, lift, up, down, reach_up, reach_down):
    """Pulls the lips: corners `wide` (share of the old width) apart and `lift` higher, opened `up` and `down`."""
    cx, y0, w0 = m
    w1 = w0 * wide
    s = np.clip((X - cx) / w1, -1, 1)
    arch = np.clip(1 - s * s, 0, 1) ** 0.62
    base = y0 - lift * s * s
    top, low = base - up * arch, base + down * arch
    side = 1 - smooth(0, 85, np.abs(X - cx) - w1)
    out_x, out_y = X.copy(), Y.copy()
    for above in (True, False):
        edge, reach = (top, reach_up) if above else (low, reach_down)
        d = (edge - Y) if above else (Y - edge)
        k = np.where(d >= 0, 1 - smooth(14, reach, d), 0) * side
        out_y += (y0 - edge) * k
        out_x += (cx + (X - cx) * w0 / w1 - X) * k * (np.abs(X - cx) < w1 + 85)
    inside = smooth(-1.1, 1.1, Y - top) * smooth(-1.1, 1.1, low - Y) * (np.abs(X - cx) < w1)
    return grab(B, out_x, out_y), inside, top, low, s


def teeth(img, inside, edge, s, w, cx, tall, sign, shade):
    """A row of teeth hanging from `edge` (sign 1) or standing on it (sign -1)."""
    d = (Y - edge) * sign
    x = np.abs(X - cx)
    ends = np.cumsum([0, 21, 17, 18, 16, 15, 14, 13]) * w / 108.0
    gap, round_ = np.ones_like(X) * 99, np.zeros_like(X)
    for a, b in zip(ends[:-1], ends[1:]):
        on = (x >= a) & (x < b)
        t = (x - a) / (b - a)
        gap = np.where(on, np.minimum(x - a, b - x), gap)
        round_ = np.where(on, (2 * t - 1) ** 4 * 4.5, round_)
    hang = tall * np.clip(1 - s * s, 0, 1) ** 0.3 - round_
    a = inside * smooth(-1, 1, hang - d) * (x < ends[-1])
    white = np.array([238, 230, 214], np.float32) * shade
    c = white[None, None] * (0.62 + 0.38 * smooth(0, 13, d))[..., None] * (1 - 0.5 * np.abs(s) ** 2.4)[..., None]
    c = c * (0.8 + 0.2 * smooth(0, 2.6, gap))[..., None]
    return img + (c - img) * a[..., None]


def cave(img, inside, s, top, low):
    deep = smooth(0, 1, np.minimum(Y - top, low - Y) / 26.0)
    c = np.array([92, 32, 34], np.float32) * (1 - deep)[..., None] + np.array([30, 9, 12], np.float32) * deep[..., None]
    return img + (c - img) * inside[..., None]


def wide_eye(img, e, iris, soft):
    ex, ey, hw, hh = e
    x, y = (X - ex) / hw, (Y - ey)
    body = np.clip(1 - np.abs(x) ** 2.3, 0, 1) ** 0.6
    top, low = -hh * 1.12 * body, hh * 0.88 * body
    a = smooth(-1.2, 1.2, y - top) * smooth(-1.2, 1.2, low - y) * (np.abs(x) < 1)
    new = img.copy()
    # the rims of the lids: dark lashes on top, a thin pink edge below, a fold over it
    new = lay(new, (52, 33, 28), (np.exp(-((y - top + 1.5) / 4.2) ** 2) * (np.abs(x) < 1.06) * 0.88))
    new = lay(new, (150, 92, 84), (np.exp(-((y - low - 1) / 2.6) ** 2) * (np.abs(x) < 0.97) * 0.6))
    new = dim(new, (0.74, 0.62, 0.58), np.exp(-((y - top + 13) / 3.4) ** 2) * np.clip(1 - x * x, 0, 1) * 0.6)
    ball = np.array([236, 231, 226], np.float32)[None, None] * (0.66 + 0.34 * smooth(0, 15, y - top))[..., None] * (1 - 0.22 * np.abs(x) ** 3)[..., None]
    r = np.hypot(X - ex, y + hh * 0.05)
    R = hh * 0.66
    ring = np.asarray(iris, np.float32)[None, None] * (0.6 + 0.65 * smooth(R * 0.95, R * 0.35, r))[..., None] * (0.8 + 0.35 * smooth(-R, R, y))[..., None]
    ball = ball + (ring - ball) * smooth(R + 1.2, R - 1.2, r)[..., None]
    ball = lay(ball, (14, 10, 10), smooth(R * 0.42 + 1.2, R * 0.42 - 1.2, r))
    ball = lay(ball, (250, 250, 252), smooth(4.6, 2.6, np.hypot(X - ex + R * 0.36, y + hh * 0.05 + R * 0.4)))
    new = new + (ball - new) * a[..., None]
    return img + (new - img) * soft


def shut_eye(img, B, e, soft):
    ex, ey, hw, hh = e
    x = (X - ex) / (hw * 1.2)
    up = blur(B, 9)
    hi, lo = grab(up, X, np.full_like(Y, ey - hh * 1.15)), grab(up, X, np.full_like(Y, ey + hh * 1.2))
    t = smooth(ey - hh * 1.15, ey + hh * 1.2, Y)
    skin = hi * (1 - t)[..., None] + lo * t[..., None]
    skin *= (1 + 0.07 * np.exp(-((X - ex) / hw) ** 2 * 1.6 - ((Y - ey + 3) / (hh * 0.7)) ** 2))[..., None] # the ball under the lid
    a = smooth(1, 0.72, np.abs(x)) * smooth(hh * 1.2, hh * 0.95, np.abs(Y - ey))
    new = img + (skin - img) * a[..., None]
    s = (X - ex) / hw
    line = ey + hh * 0.2 + hh * 0.42 * np.clip(1 - s * s, 0, 1)
    thick = 1.6 + 2.5 * np.clip(1 - s * s, 0, 1)
    new = lay(new, (54, 34, 29), np.exp(-((Y - line) / thick) ** 2) * smooth(1.08, 0.85, np.abs(s)) * 0.9 * soft)
    return dim(new, (0.82, 0.72, 0.69), np.exp(-((Y - line + hh * 1.0) / 3.5) ** 2) * np.clip(1 - s * s, 0, 1) * 0.5)


def lift_at(y, middle, reach, by):
    """Source height for skin moved up `by` around the height `middle`."""
    return Y + by * (1 - smooth(0.25, 1, np.abs(y - middle) / reach))


def stroke(points, wide):
    """How near each pixel is to a bent line through three points."""
    p = [np.array(q, float) for q in points]
    best = np.full_like(X, 1e9)
    for t in np.linspace(0, 1, 40):
        c = (1 - t) ** 2 * p[0] + 2 * t * (1 - t) * p[1] + t * t * p[2]
        best = np.minimum(best, (np.hypot(X - c[0], Y - c[1]) / (wide * (0.35 + np.sin(t * np.pi)))) ** 2)
    return np.exp(-best)


def frame_of(B, dark):
    """The glasses: the largest dark thing in the eye band (the pupils are islands of their own)."""
    d = (B.max(2) < dark) & (Y > 100) & (Y < 380) & (B.max(2) > 0)
    lab = np.where(d, np.arange(N * N).reshape(N, N) + 1, 0)
    for _ in range(1500):
        new = lab.copy()
        for ax, by in ((0, 1), (0, -1), (1, 1), (1, -1)):
            new = np.maximum(new, np.roll(lab, by, ax))
        new = np.where(d, new, 0)
        if (new == lab).all():
            break
        lab = new
    ids, n = np.unique(lab[lab > 0], return_counts=True)
    return lab == ids[n.argmax()]


def grow(m, r):
    return blur(m.astype(np.float32), r) > 0.06


def patch(B, hole):
    """Skin where the glasses were, flowing in from the sides, so pulling the skin never drags the frame along."""
    out, known = B.copy(), ~hole
    for _ in range(400):
        if known.all():
            break
        s, n = np.zeros_like(out), np.zeros((N, N), np.float32)
        for ax, by in ((0, 1), (0, -1), (1, 1), (1, -1)):
            k = np.roll(known, by, ax)
            s += np.roll(out, by, ax) * k[..., None]
            n += k
        new = ~known & (n > 0)
        out[new] = s[new] / n[new][:, None]
        known = known | new
    for k in (16, 16, 12, 12, 9, 9, 6, 6, 4):
        out = np.where(hole[..., None], blur(out, k), out)
    return out


def faces(B, w):
    keep = np.ones((N, N), np.float32)
    skin = B
    if w["glass"]:
        rim = grow(frame_of(B, w["glass"]), 6)
        keep = 1 - blur(rim.astype(np.float32), 3)
        keep = np.clip(keep * 1.6 - 0.6, 0, 1)
        skin = patch(B, rim)
    cx, y0, w0 = w["mouth"]
    soft = 0.82 if w["glass"] else 1.0
    # --- shut eyes
    blink = skin.copy()
    for e in w["eyes"]:
        blink = shut_eye(blink, skin, e, soft)
    # --- a grin
    img = skin
    grin, inside, top, low, s = mouth(img, w["mouth"], 1.24, 30, 3, 37, 120, 105)
    grin = cave(grin, inside, s, top, low)
    grin = teeth(grin, inside, top, s, w0 * 1.24, cx, 31, 1, 1.0)
    for sg in (-1, 1):
        x1 = cx + sg * w0 * 1.24
        fold = blur(stroke([(cx + sg * 70, y0 - 100), (cx + sg * 118, y0 - 78), (x1 + sg * 17, y0 - 22)], 9), 4)
        grin = dim(grin, (0.76, 0.62, 0.59), fold * (1 - inside) * 0.5)
        grin = dim(grin, (0.5, 0.36, 0.34), np.exp(-(np.hypot(X - x1 - sg * 2, Y - y0 + 30) / 8) ** 2) * 0.55)
        cheek = np.exp(-(((X - x1 - sg * 30) / 52) ** 2 + ((Y - y0 + 92) / 34) ** 2))
        grin = np.clip(grin * (1 + 0.08 * cheek)[..., None], 0, 255)
    for e in w["eyes"]: # the cheeks push the lower lids up
        near = np.exp(-((X - e[0]) / (e[2] * 1.2)) ** 2)
        k = near * smooth(0, 6, Y - e[1]) * (1 - smooth(12, 46, Y - e[1]))
        eyes = grab(skin, X, Y + 8 * k)
        grin = np.where((k > 0.01)[..., None], eyes, grin)
        grin = dim(grin, (0.78, 0.66, 0.62), np.exp(-((Y - e[1] - e[3] * 0.95 + 5 * (1 - ((X - e[0]) / e[2]) ** 2)) / 3.2) ** 2) * near * 0.2)
    # --- shocked
    brow_by = 26 if not w["glass"] else 20
    src = lift_at(Y, w["brow"], 78, brow_by)
    shock = grab(skin, X, src)
    base = np.where((Y < y0 - 150)[..., None], shock, skin)
    shock, inside, top, low, s = mouth(base, w["mouth"], 0.66, -8, 17, 74, 75, 150)
    shock = cave(shock, inside, s, top, low)
    tongue = np.exp(-(((X - cx) / (w0 * 0.42)) ** 4 + ((Y - low + 2) / 30) ** 4))
    shock = lay(shock, (172, 84, 84), tongue * inside * 0.85)
    shock = dim(shock, (0.6, 0.5, 0.5), np.exp(-((X - cx) / 4) ** 2) * tongue * inside * 0.5)
    shock = teeth(shock, inside, top, s, w0 * 0.72, cx, 15, 1, 0.94)
    for k, y in enumerate((w["brow"] - 62, w["brow"] - 84)): # lines on the forehead
        if y > 20:
            shock = dim(shock, (0.8, 0.7, 0.67), np.exp(-((Y - y + 6 * np.cos((X - cx) / 42.0)) / 2.8) ** 2) * np.exp(-((X - cx) / 100) ** 4) * 0.4)
    for e in w["eyes"]:
        shock = wide_eye(shock, e, w["iris"], soft)
    out = []
    for img in (blink, grin, shock):
        a = np.abs(img - B).max(2) > 3.0
        a = blur(grow(a, 5).astype(np.float32), 5) * keep
        edge = smooth(0, 26, np.minimum.reduce([X, Y, U - X, U - Y]))
        out.append(np.dstack([img, 255 * np.clip(a * edge, 0, 1)]))
    out.append(np.dstack([B, 255 * keep]))
    return out


def write(f, j, b, P, NRM, r, u, f_, at):
    p = j["meshes"][0]["primitives"][0]
    a = p["attributes"]
    names = [j["nodes"][i]["name"] for i in j["skins"][0]["joints"]]
    J, W = view(j, b, a["JOINTS_0"]), view(j, b, a["WEIGHTS_0"]).astype(float)
    head = (W * (J == names.index("Head"))).sum(1) / W.sum(1)
    q = P - at
    uv = np.stack([q @ r / SIZE + 0.5, 0.5 - q @ u / SIZE], 1)
    is_face = smooth(0.3, 0.7, head) * smooth(-0.05, 0.3, NRM @ f_) * (q @ f_ > -0.07)
    col = view(j, b, a["COLOR_0"])
    start = j["bufferViews"][j["accessors"][a["COLOR_0"]]["bufferView"]].get("byteOffset", 0) + j["accessors"][a["COLOR_0"]].get("byteOffset", 0)
    new = col.copy()
    new[:, 1] = np.round(is_face * 65535)
    b[start:start + new.nbytes] = new.tobytes()
    data = np.clip(uv, -2, 3).astype(np.float32).tobytes()
    if "TEXCOORD_1" in a:
        v = j["bufferViews"][j["accessors"][a["TEXCOORD_1"]]["bufferView"]]
        b[v["byteOffset"]:v["byteOffset"] + len(data)] = data
    else:
        while len(b) % 4:
            b.append(0)
        j["bufferViews"].append({"buffer": 0, "byteOffset": len(b), "byteLength": len(data), "target": 34962})
        j["accessors"].append({"bufferView": len(j["bufferViews"]) - 1, "componentType": 5126, "count": len(P), "type": "VEC2"})
        a["TEXCOORD_1"] = len(j["accessors"]) - 1
        b.extend(data)
    while len(b) % 4:
        b.append(0)
    j["buffers"][0]["byteLength"] = len(b)
    t = json.dumps(j, separators=(",", ":")).encode()
    t += b" " * (-len(t) % 4)
    with open(f, "wb") as o:
        o.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(t) + 8 + len(b)) + struct.pack("<II", len(t), 0x4E4F534A) + t + struct.pack("<II", len(b), 0x004E4942) + bytes(b))


def main():
    look = next((a[7:] for a in sys.argv[1:] if a.startswith("--look=")), "")
    rows = []
    for name, w in WHO.items():
        f = "assets/hunters/%s.glb" % name
        j, b = load(f)
        p = j["meshes"][0]["primitives"][0]
        a = p["attributes"]
        r, u, way = axes(*w["turn"])
        at = np.array(w["at"]) + r * w["move"][0] / U * SIZE - u * w["move"][1] / U * SIZE
        v = j["bufferViews"][j["images"][0]["bufferView"]]
        T = np.asarray(Image.open(io.BytesIO(bytes(b[v["byteOffset"]:v["byteOffset"] + v["byteLength"]]))).convert("RGB")).astype(np.float32)
        P, NRM = view(j, b, a["POSITION"]).copy(), view(j, b, a["NORMAL"]).copy()
        B, _ = flat_face(P, view(j, b, a["TEXCOORD_0"]), view(j, b, p["indices"]).reshape(-1, 3).astype(int), T, r, u, way, at)
        cells = faces(B, w)
        sheet = np.vstack([np.hstack(cells[:2]), np.hstack(cells[2:])]).clip(0, 255).astype(np.uint8)
        Image.fromarray(sheet, "RGBA").save("assets/hunters/face_%s.png" % name, optimize=True)
        write(f, j, b, P, NRM, r, u, way, at)
        print(name, "done")
        rows.append(np.hstack([B] + [B + (c[..., :3] - B) * c[..., 3:] / 255 for c in cells[:3]]))
    if look:
        Image.fromarray(np.vstack(rows).clip(0, 255).astype(np.uint8)).save(look + "/faces.png")


main()
