"""Folds, seams and cloth for the three people (1.29.0): assets/hunters/cloth_<who>_n.png, cloth_<who>.png and cloth_weave.png.

The folds are not drawn. The clothes are cut a few per cent longer than the body (more where a limb bends, hangs or piles up) and
let go: a small cloth solver finds how they buckle, the body keeps them from sinking in. Seams, hems, stitches and the pressed
crease follow the limbs, hair follows the strands of the picture. Everything ends up as a direction per texel in the same axes the
game's shader has there (tools/people_mesh.gd hands over the meshes as the game has them after import).

    godot --headless --path . -s tools/people_mesh.gd -- --out=C:/work
    python tools/bake_cloth.py C:/work [hunter_tie hunter_tee laststand] [--again]   (5 minutes each; --again: the folds too)
    godot --headless --path . --import ; python tools/fix_texture_imports.py ; import again

cloth_<who>_n.png  which way the surface faces (normal map)
cloth_<who>.png    red roughness, green how open it lies (dark = down in a fold), blue what it is (KIND: how many short fibres it has,
                   and only the shirt is over 0.5), alpha weave: 0 none, 0.5 all of the shirt's, 1 the trousers' twill
Between the patches both maps carry on with what is nearest, all the way: from a distance the GPU averages whole blocks of them,
and empty space in there once ate black holes into the dyed shirts.
cloth_weave.png    the threads, a tile of 25 mm, as slopes: red + green shirt, blue + alpha trousers
The order when a body is made anew: tools/mend_shoulders.py, tools/paint_hips.py, then this.
"""
import io, os, sys, time
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fix_model_flicker import fetch, read

HERE = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "hunters")
PEOPLE = ["hunter_tie", "hunter_tee", "laststand"]
N = 2048 # texels of the work map (the picture on the body has as many)
FOLDS, STUFF = 1536, 1024 # texels of the maps in the game
SKIN, HAIR, SHIRT, TIE, BELT, TROUSERS, SHOE, SOLE, PLASTIC = range(9)
DEEPER = dict(hunter_tie=1.0, hunter_tee=1.1, laststand=1.35) # a thin T-shirt barely buckles, but the eye wants to see it
ROUGH = dict( # skin, hair, shirt, tie, belt, trousers, shoe, sole, plastic
    hunter_tie=[0.78, 0.80, 0.80, 0.58, 0.55, 0.76, 0.62, 0.74, 0.62],
    hunter_tee=[0.78, 0.80, 0.88, 0.50, 0.50, 0.88, 0.82, 0.72, 0.55],
    laststand=[0.78, 0.78, 0.86, 0.50, 0.50, 0.84, 0.72, 0.72, 0.66])
# how many short fibres: the shader takes 1.9 times this, at most 1, as sheen, and over 0.7 for a shirt to dye
KIND = dict(
    hunter_tie=[0, 0, 1, 0.26, 0, 0.45, 0, 0, 0],
    hunter_tee=[0, 0, 1, 0.26, 0, 0.45, 0.21, 0, 0],
    laststand=[0, 0, 1, 0.26, 0, 0.45, 0.21, 0, 0])
# sewn lines: depth mm, width mm, stitches this far beside it mm, how much the thread pulls the cloth together mm
SEWN = dict(hem=(0, 1, 0, 0.22), cuff=(0.25, 1.2, 3, 0.22), collar=(0.55, 1.3, 0, 0.1), yoke=(0.5, 1.2, 2.6, 0.15),
    armhole=(0.6, 1.4, 2.8, 0.30), side=(0.5, 1.2, 0, 0.25), outside=(0.6, 1.2, 0, 0.22), inside=(0.45, 1.2, 0, 0.2),
    crease=(-1.1, 2.6, 0, 0), seat=(0.7, 1.4, 3, 0.2), leg_hem=(0.12, 1.1, 0, 0.2), belt=(0.3, 0.9, 0, 0),
    tie=(0.25, 0.9, 0, 0), welt=(0.6, 1.2, 0, 0))


# ---------------------------------------------------------------- small helpers

def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def bell(d, w):
    return np.exp(-(d / w) ** 2)


def noise(p, size, seed, waves=14):
    """Soft unevenness in space, about -2..2."""
    r = np.random.RandomState(seed)
    d = unit(r.normal(size=(waves, 3)))
    f = 2 * np.pi / (size * r.uniform(0.7, 1.6, waves))
    return np.sin(p @ (d * f[:, None]).T + r.uniform(0, 6.28, waves)).sum(1) / np.sqrt(waves / 2)


def normals(p, t):
    f = np.cross(p[t[:, 2]] - p[t[:, 0]], p[t[:, 1]] - p[t[:, 0]]) # (the game winds its triangles clockwise)
    n = np.stack([sum(np.bincount(t[:, k], f[:, c], len(p)) for k in range(3)) for c in range(3)], 1)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)


def spread(v, e, times):
    """Mean of a point and its neighbours, so many times."""
    n = len(v)
    many = np.bincount(e[:, 0], minlength=n) + np.bincount(e[:, 1], minlength=n)
    v = v.reshape(n, -1).astype(np.float64)
    for _ in range(times):
        s = v + np.stack([np.bincount(e[:, 0], v[e[:, 1], c], n) + np.bincount(e[:, 1], v[e[:, 0], c], n) for c in range(v.shape[1])], 1)
        v = s / (many + 1)[:, None]
    return v if v.shape[1] > 1 else v[:, 0]


def along(b, seed, far, allow=None):
    """Distance in metres over the surface from the seed points, up to `far` (9 = farther)."""
    e = b.e
    d = np.where(seed, 0.0, 9.0)
    length = np.linalg.norm(b.p[e[:, 0]] - b.p[e[:, 1]], axis=1)
    while True:
        old = d.copy()
        for i, j in ((0, 1), (1, 0)):
            c = d[e[:, i]] + length
            if allow is not None:
                c = np.where(allow[e[:, j]], c, 9.0)
            np.minimum.at(d, e[:, j], c)
        if (old - d).max() < 1e-5 or (d[d < 9].max() > far and not ((d < far) & (old >= far)).any()):
            return d


# ---------------------------------------------------------------- the body

def weld(p):
    _, first, at = np.unique(np.round(p * 20000).astype(np.int64), axis=0, return_index=True, return_inverse=True)
    return first, at.reshape(-1)


def edges(t):
    return np.unique(np.sort(np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]), 1), axis=0)


def cut(p, t):
    """Every triangle into four: the edges that get a point in the middle, and the new triangles."""
    e = np.sort(np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]), 1)
    u, at = np.unique(e, axis=0, return_inverse=True)
    ab, bc, ca = len(p) + at.reshape(3, -1)
    return u, np.concatenate([np.stack(q, 1) for q in ((t[:, 0], ab, ca), (ab, t[:, 1], bc), (ca, bc, t[:, 2]), (ab, bc, ca))])


class Body:
    """The body as one closed surface (the game's is cut open along the texture's seams), `levels` times finer."""

    def __init__(self, work, who, levels):
        raw = open(os.path.join(work, who + ".mesh"), "rb").read()
        n, m = np.frombuffer(raw, np.uint32, 2)
        off, part = 8, []
        for c in (3, 3, 4, 2, 4):
            part.append(np.frombuffer(raw, np.float32, n * c, off).reshape(n, c).astype(np.float64))
            off += n * c * 4
        corner, self.normal, self.tangent, self.uv, colour = part # (as in the game, per corner)
        self.corner = corner
        self.index = np.frombuffer(raw, np.int32, m, off).reshape(-1, 3).astype(np.int64)
        first, at = weld(corner)
        p, t = corner[first], at[self.index]
        doc, data = read(os.path.join(HERE, who + ".glb"))
        prim = doc["meshes"][0]["primitives"][0]
        mat = doc["materials"][prim["material"]]["pbrMetallicRoughness"]["baseColorTexture"]["index"]
        view = doc["bufferViews"][doc["images"][doc["textures"][mat]["source"]]["bufferView"]]
        jpg = bytes(data[view.get("byteOffset", 0):view.get("byteOffset", 0) + view["byteLength"]])
        self.picture = np.asarray(Image.open(io.BytesIO(jpg)).convert("RGB")).astype(np.float64) / 255
        skin = doc["skins"][0]
        self.bones = [doc["nodes"][k]["name"] for k in skin["joints"]]
        rest = fetch(doc, data, skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
        self.joint = {k: np.linalg.inv(rest[i])[:3, 3] for i, k in enumerate(self.bones)}
        gp, gj, gw = [fetch(doc, data, prim["attributes"][k]) for k in ("POSITION", "JOINTS_0", "WEIGHTS_0")]
        if gw.dtype != np.float32:
            gw = gw / np.iinfo(gw.dtype).max
        all_w = np.zeros((len(gp), len(self.bones)))
        np.add.at(all_w, (np.arange(len(gp))[:, None], gj.astype(int)), gw.astype(np.float64))
        place = {tuple(k): i for i, k in enumerate(np.round(gp.astype(np.float64) * 20000).astype(np.int64))}
        w = all_w[[place[tuple(k)] for k in np.round(p * 20000).astype(np.int64)]]
        mask = colour[first] # red: shirt that takes the lobby's colour, green: face
        good = (t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 2] != t[:, 0])
        self.whole = np.where(good, np.cumsum(good) - 1, 0) # a triangle of the game -> its place here
        self.many = int(good.sum())
        t, cuv = t[good], self.uv[self.index][good]
        nn = normals(p, t)
        for _ in range(levels):
            u, t = cut(p, t)
            a, b, na, nb = p[u[:, 0]], p[u[:, 1]], nn[u[:, 0]], nn[u[:, 1]]
            d = b - a # (the new points bulge out a little, so that the body is rounder)
            mid = (a + b) / 2 + (na * (d * na).sum(1, keepdims=True) - nb * (d * nb).sum(1, keepdims=True)) * 0.125
            p, nn = np.concatenate([p, mid]), np.concatenate([nn, unit(na + nb)])
            w, mask = [np.concatenate([v, (v[u[:, 0]] + v[u[:, 1]]) / 2]) for v in (w, mask)]
            c0, c1, c2 = cuv[:, 0], cuv[:, 1], cuv[:, 2]
            ab, bc, ca = (c0 + c1) / 2, (c1 + c2) / 2, (c2 + c0) / 2
            cuv = np.concatenate([np.stack(q, 1) for q in ((c0, ab, ca), (ab, c1, bc), (ca, bc, c2), (ab, bc, ca))])
        self.p, self.t, self.w, self.mask, self.e = p, t, w, mask, edges(t)
        where = np.zeros((len(p), 2))
        where[t.reshape(-1)] = cuv.reshape(-1, 2)
        size = self.picture.shape[0]
        xy = np.clip((where * size).astype(int), 0, size - 1)
        self.rgb = self.picture[xy[:, 1], xy[:, 0]]
        self.arm = self.of("Arm", "Hand", "Twist")
        self.part = wears(who, self)

    def of(self, *names):
        """How much of every point hangs on these bones."""
        return sum(self.w[:, i] for i, k in enumerate(self.bones) if any(n in k for n in names))

    def leg(self, s):
        return sum(self.w[:, self.bones.index(k + s)] for k in ("UpperLeg", "LowerLeg", "Foot"))


def all_round(b, at, bins=72):
    """A height for every direction round the waist (NaN where nothing was found) -> an even line, for every point of the body."""
    ok = ~np.isnan(at)
    at = np.interp(np.arange(bins), np.nonzero(ok)[0], at[ok], period=bins)
    at = np.array([np.median(at[[(k + d) % bins for d in range(-3, 4)]]) for k in range(bins)])
    at = (np.roll(at, 1) + 2 * at + np.roll(at, -1)) / 4
    f = (bearing(b, bins) - 0.5) % bins
    i = f.astype(int)
    return at[i % bins] * (1 - (f - i)) + at[(i + 1) % bins] * (f - i)


def bearing(b, bins=72):
    return (np.arctan2(b.p[:, 0], -b.p[:, 2]) / np.pi + 1) / 2 * bins


def wears(who, b):
    """What every point is made of, told by its colour and where it is."""
    rgb, p, arm = b.rgb * 255, b.p, b.arm
    r, g, u = rgb.T
    light, y, z = rgb @ [0.3, 0.59, 0.11], p[:, 1], p[:, 2]
    near = lambda v, k: spread(v.astype(float), b.e, k)
    dyed, face = near(b.mask[:, 0], 2), b.mask[:, 1] > 0.02
    c = np.full(len(p), TROUSERS)
    if who == "hunter_tie":
        # the belt is a little darker than the trousers, and the shirt hangs over it
        tie = near((r > 90) & (g < 60) & (y > 0.98) & (y < 1.53), 2) > 0.5
        box, down, under, over = bearing(b).astype(int) % 72, normals(p, b.t)[:, 1], np.full(72, np.nan), np.full(72, np.nan)
        for k in range(72):
            q = np.nonzero((box == k) & (y > 0.96) & (y < 1.075) & (arm < 0.2) & ~tie & (r < 60))[0]
            q = q[np.argsort(y[q])]
            if len(q) < 30:
                continue
            many, total = np.arange(1, len(q)), np.cumsum(light[q])
            step = (total[:-1] / many - (total[-1] - total[:-1]) / (len(q) - many)) * np.sqrt(many * (len(q) - many))
            under[k] = y[q[np.argmax(step)]]
            lip = y[q][(down[q] < -0.35) & (y[q] > under[k] + 0.012)]
            over[k] = np.percentile(lip, 15) if len(lip) > 2 else np.nan
        under, over = all_round(b, under), all_round(b, over)
        c[y > under] = BELT
        c[(y > over) | ((arm > 0.2) & (y > 0.9))] = SHIRT
        c[tie] = TIE
        shoe = near(np.clip(u / np.maximum(r, 1), 0.2, 0.6), 16) < 0.365
        c[(shoe & (y < 0.092 + 0.05 * np.clip(-(z + 0.02) / 0.06, 0, 1))) | (y < 0.06)] = SHOE
        c[y < 0.012] = SOLE
        c[(near((light > 95) & ~tie, 2) > 0.5) & (y > 1.45)] = SKIN
        c[(y > 1.555) & ~((near(light < 50, 2) > 0.5) & (y < 1.595) & ~face)] = SKIN # (not the collar)
        hair = near((light < 112) & (y > 1.56), 3) > 0.5
        c[(hair & (y > 1.585) & ~face) | (hair & face & (y > 1.70))] = HAIR
    elif who == "hunter_tee":
        c[near((r > 110) & (y > 0.9) & (y < 1.6), 2) > 0.5] = SHIRT
        c[(y > 1.02) & (c == TROUSERS)] = SHIRT
        c[(near((light > 120) & (g > 0.55 * r), 3) > 0.5) & (arm > 0.5) & (y > 1.1)] = SKIN
        shoe = (near(np.clip(u / np.maximum(r, 1), 1, 3), 10) < 1.95) & (y < 0.16)
        c[shoe | (y < 0.075)] = SHOE
        c[(near((light > 120) & (y < 0.07), 2) > 0.5) | (y < 0.015)] = SOLE
        c[near((light > 120) & (g > 0.55 * r) & (y > 1.45) & (arm < 0.4), 3) > 0.5] = SKIN
        c[y > 1.57] = SKIN
        c[((y > 1.6) & ~face & (near(b.mask[:, 1] < 0.02, 2) > 0.5)) | (y > 1.72)] = HAIR
    else:
        c[near(dyed > 0.5, 1) > 0.5] = SHIRT
        # black on black: the hem is the lip that looks down, all the way round
        box, down, lip = bearing(b).astype(int) % 72, normals(p, b.t)[:, 1], np.full(72, np.nan)
        for k in range(72):
            q = (box == k) & (y > 0.85) & (y < 0.96) & (arm < 0.2) & (down < -0.45)
            if q.sum() > 2:
                lip[k] = np.median(y[q])
        hem = all_round(b, lip)
        low = (arm < 0.2) & (y < 1.02)
        c[low] = np.where(y[low] > hem[low], SHIRT, TROUSERS)
        c[(y >= 1.02) & (c == TROUSERS)] = SHIRT
        c[(near(light > 95, 3) > 0.5) & (arm > 0.5) & (y > 1.1)] = SKIN
        shoe = (y < 0.104 + 0.06 * np.clip(-(z - 0.03) / 0.1, 0, 1)) & (near(light > 30, 10) > 0.3)
        c[shoe | (y < 0.07)] = SHOE
        c[(near((light > 95) & (y < 0.055), 3) > 0.5) | (y < 0.015)] = SOLE
        c[(near(light > 95, 3) > 0.5) & (y > 1.44) & (arm < 0.4)] = SKIN
        c[y > 1.565] = SKIN
        brown = near(r - u, 2) >= 13 # his hair; the headphones are grey
        c[(y > 1.58) & (light < 95) & brown] = HAIR
        c[((y > 1.56) & (light < 95) & ~brown) | (y > 1.79)] = PLASTIC
    return c


# ---------------------------------------------------------------- the folds

def grain(b, n):
    """Along the limb and round it, at every point."""
    a = np.zeros_like(b.p)
    for i, k in enumerate(b.bones):
        s, j = k[-1], b.joint
        d = np.array([0, -1.0, 0])
        if k.startswith(("UpperArm", "TwistA")):
            d = unit(j["LowerArm" + s] - j[k])
        elif k.startswith(("LowerArm", "TwistB")):
            d = unit(j["Hand" + s] - j[k])
        elif k.startswith("Hand"):
            d = unit(j[k] - j["LowerArm" + s])
        elif k.startswith("UpperLeg"):
            d = unit(j["LowerLeg" + s] - j[k])
        elif k.startswith("LowerLeg"):
            d = unit(j["Foot" + s] - j[k])
        a += b.w[:, i:i + 1] * d
    a = spread(unit(a), b.e, 12)
    a = unit(a - n * (a * n).sum(1, keepdims=True))
    return a, np.cross(n, a)


def longer(who, b):
    """How much longer the cloth is than the body: along the limb, round it, and askew (pulled slantwise)."""
    p, j, arm = b.p, b.joint, b.arm
    y, z = p[:, 1], p[:, 2]
    shirt, trousers, knit = b.part == SHIRT, b.part == TROUSERS, who != "hunter_tie"
    uneven = lambda size, seed: np.clip(0.75 + 0.5 * noise(p, size, seed), 0.1, 1.9)
    m1, m2, m3 = uneven(0.11, 1), uneven(0.16, 2), uneven(0.2, 3)
    ea, ec, sh = np.zeros(len(p)), np.zeros(len(p)), np.zeros(len(p))
    for s, side in (("L", -1), ("R", 1)):
        top, elbow, hand = j["UpperArm" + s], j["LowerArm" + s], j["Hand" + s]
        d, bend = np.linalg.norm(p - elbow, axis=1), unit(top - elbow) + unit(hand - elbow)
        inner = np.clip((unit(p - elbow) * unit(bend)).sum(1) * 0.7 + 0.5, 0, 1) if np.linalg.norm(bend) > 0.15 else 0.6
        sleeve = arm * (0.5 if knit else 1.0)
        ea += sleeve * (0.15 * bell(d, 0.085) * (0.25 + 0.75 * inner) + 0.085 * bell(np.linalg.norm(p - hand, axis=1) - 0.02, 0.06) + 0.03) * m1
        sh += sleeve * 0.10 * bell(d - 0.10, 0.09) * side * m2
        pit = np.linalg.norm(p - top - np.array([-0.02 * side, -0.085, 0]), axis=1) # pulls folds out of the chest and the back
        ec += (0.06 if knit else 0.075) * bell(pit - 0.03, 0.085) * m2
    hem = dict(hunter_tie=1.04, hunter_tee=0.985, laststand=0.935)[who]
    body, back = np.clip(1 - arm, 0, 1), np.clip(z / 0.08, 0, 1)
    hang = bell(y - hem - 0.06, 0.075)
    ea += np.where(shirt, body * ((0.07 if knit else 0.085) * hang * m1 + 0.016 + 0.022 * bell(y - 1.2, 0.09) * m3), 0)
    ec += np.where(shirt, body * (0.03 * back * bell(y - 1.24, 0.12) * m3 + 0.010 + 0.03 * hang * m3), 0)
    sh += np.where(shirt, body * 0.075 * bell(y - 1.14, 0.13) * uneven(0.2, 7), 0)
    crotch = np.linalg.norm((p - np.array([0, 0.80, 0.02])) * np.array([1, 0.9, 0.6]), axis=1)
    for s, side in (("L", -1), ("R", 1)):
        leg, knee = b.leg(s), j["LowerLeg" + s]
        behind = np.clip((z - knee[2]) / 0.05 * 0.5 + 0.5, 0, 1)
        ea += np.where(trousers, leg * (0.03 + 0.095 * behind) * bell(y - knee[1], 0.08) * m1, 0)
        ea += np.where(trousers, leg * ((0.12 if who == "hunter_tee" else 0.15) * bell(y - 0.115, 0.07) + 0.05 * bell(y - 0.23, 0.07)) * m2, 0)
        sh += np.where(trousers, leg * 0.07 * side * bell(y - 0.36, 0.12) * m3, 0)
        ea += np.where(trousers, leg * 0.06 * bell(crotch - 0.06, 0.075) * m2, 0)
        sh += np.where(trousers, leg * 0.08 * side * bell(crotch - 0.08, 0.08) * m1, 0)
    ea += np.where(trousers, 0.07 * np.clip(z / 0.06, 0, 1) * bell(y - 0.80, 0.06) * m1 + 0.012, 0)
    ec += np.where(trousers, 0.006, 0)
    k = np.where(shirt, 0.78, 0.85) if knit else 1.0
    return ea * k, ec * k, sh * k


def buckle(who, b, times, start=None, stiff=1):
    """Where the points of that cloth come to rest."""
    p, n = b.p, normals(b.p, b.t)
    out, (a, c), many = unit(spread(n, b.e, 6)), grain(b, n), len(p)
    cloth = ((b.part == SHIRT) | (b.part == TROUSERS)).astype(float)
    ea, ec, sh = [spread(v * cloth, b.e, 4) for v in longer(who, b)]
    free = np.clip(along(b, cloth < 0.5, 0.03) / 0.014, 0, 1) * cloth # held at collar, cuffs, belt and hem
    free = (spread(free, b.e, 2) * (cloth > 0))[:, None]
    i, j = b.e[:, 0], b.e[:, 1]
    e, am, cm = p[j] - p[i], (a[i] + a[j]) / 2, (c[i] + c[j]) / 2
    xa, xc = (e * am).sum(1)[:, None], (e * cm).sum(1)[:, None]
    la, lc, ls = [((v[i] + v[j]) / 2)[:, None] for v in (ea, ec, sh)]
    want = np.linalg.norm(e + la * xa * am + lc * xc * cm + ls * xa * cm, axis=1)
    deg = np.maximum(np.bincount(i, minlength=many) + np.bincount(j, minlength=many), 1).astype(float)[:, None]
    push = lambda v: np.stack([np.bincount(i, v[:, k], many) - np.bincount(j, v[:, k], many) for k in range(3)], 1)
    uneven = lambda d: np.stack([np.bincount(i, d[j, k], many) + np.bincount(j, d[i, k], many) for k in range(3)], 1) / deg - d
    bump = spread(np.random.RandomState(5).normal(size=many), b.e, 8 if start is None else 5)
    x = p + n * (bump / bump.std() * (0.0012 if start is None else 0.0003) * cloth)[:, None]
    if start is not None:
        x = x + start
    soft = (0.35 + 0.65 * np.clip(0.5 + 0.45 * noise(p, 0.13, 16), 0, 1))[:, None] # stiffer here, softer there: no two folds alike
    sink = 0.0015 + 0.0045 * np.clip((ea + ec + np.abs(sh)) / 0.1, 0, 1) # how far it can go in before it lies on the body
    t0 = time.time()
    for step in range(times):
        for _ in range(3):
            d = x[j] - x[i]
            l = np.linalg.norm(d, axis=1)
            x = x + push(((l - want) / np.maximum(l, 1e-9) * np.where(l < want, 0.75, 1.0))[:, None] * d * 0.5) / deg * 2.6
        d = x - p
        for _ in range(stiff): # cloth does not like short folds
            d = d - uneven(uneven(d)) * free * 0.33 * soft
        up = (d * out).sum(1)
        flat = (d - out * up[:, None]) * 0.985
        up = np.minimum(np.maximum(up * 0.9985, -sink), 0.016)
        x = p + (flat + out * up[:, None]) * free
        if step % 70 == 0:
            print("  %d, %.0f s, folds mm (half, 9 of 10, 99 of 100) %s" % (step, time.time() - t0,
                np.round(np.percentile(np.abs(up[cloth > 0]) * 1000, [50, 90, 99]), 2)), flush=True)
    return x


def folds(work, who, b, again):
    """The big folds on a coarse body, the small ones on a fine one."""
    f = os.path.join(work, "folds_%s.npy" % who)
    if again or not os.path.exists(f):
        rough = Body(work, who, 1)
        d = buckle(who, rough, 500, stiff=3) - rough.p
        u, _ = cut(rough.p, rough.t)
        np.save(f, buckle(who, b, 240, np.concatenate([d, (d[u[:, 0]] + d[u[:, 1]]) / 2])).astype(np.float32))
    return np.load(f).astype(np.float64)


# ---------------------------------------------------------------- what is sewn

def sewn(who, b):
    """Distance (m) of every point to each kind of sewn line, 9 = none near."""
    p, j, part, arm = b.p, b.joint, b.part, b.arm
    x, y, z = p.T
    shirt, trousers, skin = part == SHIRT, part == TROUSERS, part == SKIN

    def away(seed, allow):
        d = along(b, seed, 0.06, allow)
        return np.where((d < 0.06) & (d > 0.002), spread(np.minimum(d, 0.06), b.e, 5), np.where(d < 0.06, d, 9))

    out = {}
    tops = (j["UpperArmL"] + j["UpperArmR"]) / 2
    across = unit((j["UpperArmR"] - j["UpperArmL"]) * np.array([1, 0, 1]))
    if who == "hunter_tie":
        hand = np.minimum(*[np.linalg.norm(p - j["Hand" + s], axis=1) for s in "LR"])
        out["cuff"] = np.where(shirt & (arm > 0.5), np.abs(hand - 0.075), 9)
        back = np.cross([0, 1.0, 0], across)
        back = back if back[2] > 0 else -back
        out["yoke"] = np.where(shirt & ((p - tops) @ back > -0.005) & (arm < 0.35), np.abs(y - 1.395 - 0.02 * np.cos(x * 9)), 9)
    else:
        out["hem"] = np.abs(away(trousers & (y > 0.8), shirt | trousers) - 0.020)
        out["cuff"] = np.abs(away(skin & (arm > 0.4), shirt | skin) - 0.018)
        out["collar"] = np.abs(away(skin & (arm < 0.3) & (y > 1.4), shirt | skin) - 0.017)
        for k in out:
            out[k][~shirt] = 9
    # where the sleeves are set in: as far as the arm bone takes over
    a = spread(arm, b.e, 6)
    i, k = b.e.T
    steep = (np.abs(a[k] - a[i]) / np.maximum(np.linalg.norm(p[k] - p[i], axis=1), 1e-5)) ** 2
    many = np.bincount(i, minlength=len(p)) + np.bincount(k, minlength=len(p))
    steep = np.sqrt(2 * (np.bincount(i, steep, len(p)) + np.bincount(k, steep, len(p))) / np.maximum(many, 1))
    out["armhole"] = np.where(shirt & (y > 1.22), np.abs(a - 0.42) / np.maximum(steep, 2.0), 9)
    # down both sides of the shirt: the chest is turned to the right, the hips are not
    t = np.clip((y - 1.02) / 0.32, 0, 1)[:, None]
    right = unit(np.array([1.0, 0, 0]) * (1 - t) + across * t)
    off = p - tops * t - np.array([j["Hips"][0], 0, 0.0]) * (1 - t)
    faces = np.abs((normals(p, b.t) * right).sum(1))
    out["side"] = np.where(shirt & (arm < 0.3) & (faces > 0.5), np.abs((off * np.cross(right, [0, 1.0, 0])).sum(1)) / np.maximum(faces, 0.5), 9)
    for s, side in (("L", -1), ("R", 1)):
        hip, knee, foot, leg = j["UpperLeg" + s], j["LowerLeg" + s], j["Foot" + s], b.leg(s)
        axis = np.where((y > knee[1])[:, None], knee + (hip - knee) * ((y - knee[1]) / (hip[1] - knee[1]))[:, None],
            foot + (knee - foot) * ((y - foot[1]) / (knee[1] - foot[1]))[:, None])
        q, mine = p - axis, trousers & (leg > 0.5)
        out["outside" + s] = np.where(mine & (q[:, 0] * side > 0.02), np.abs(q[:, 2] + 0.004), 9)
        out["inside" + s] = np.where(mine & (q[:, 0] * side < -0.02) & (y < 0.80), np.abs(q[:, 2] - 0.004), 9)
        if who == "hunter_tie": # pressed
            out["crease" + s] = np.where(trousers & (q[:, 2] < -0.02) & (y < 0.86) & (leg > 0.4), np.abs(q[:, 0] + 0.004 * side), 9)
    out["seat"] = np.where(trousers & (y > 0.80), np.abs(x - j["Hips"][0] * 0.6), 9)
    shoe = (part == SHOE) | (part == SOLE)
    out["leg_hem"] = np.where(trousers, np.abs(away(shoe, trousers | shoe) - (0.04 if who == "hunter_tee" else 0.028)), 9)
    if who == "hunter_tie":
        out["belt"] = np.where(part == BELT, np.abs(away(part != BELT, None) - 0.0035), 9)
        out["tie"] = np.where(part == TIE, np.abs(away(part != TIE, None) - 0.004), 9)
    out["welt"] = np.where(part == SHOE, np.abs(away(part == SOLE, None) - 0.003), 9)
    return out


# ---------------------------------------------------------------- onto the texture

def atlas(work, who, b):
    """Which triangle of the game lies on every texel, and where in it."""
    f = os.path.join(work, "texels_%s.npz" % who)
    if not os.path.exists(f) or os.path.getmtime(f) < os.path.getmtime(os.path.join(work, who + ".mesh")):
        on, at = np.full((N, N), -1, np.int32), np.zeros((N, N, 3), np.float32)
        q = b.uv * N - 0.5
        for k, (a, c, d) in enumerate(b.index):
            pa, pb, pc = q[a], q[c], q[d]
            lo = np.maximum(np.floor(np.minimum(np.minimum(pa, pb), pc) - 0.5).astype(int), 0)
            hi = np.minimum(np.ceil(np.maximum(np.maximum(pa, pb), pc) + 0.5).astype(int), N - 1)
            area = (pb[0] - pa[0]) * (pc[1] - pa[1]) - (pc[0] - pa[0]) * (pb[1] - pa[1])
            if (hi < lo).any() or abs(area) < 1e-9:
                continue
            x, y = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1))
            w1 = ((x - pa[0]) * (pc[1] - pa[1]) - (pc[0] - pa[0]) * (y - pa[1])) / area
            w2 = ((pb[0] - pa[0]) * (y - pa[1]) - (x - pa[0]) * (pb[1] - pa[1])) / area
            w = np.stack([1 - w1 - w2, w1, w2], 2)
            m = (w >= -1e-4).all(2)
            on[lo[1]:hi[1] + 1, lo[0]:hi[0] + 1][m] = k
            at[lo[1]:hi[1] + 1, lo[0]:hi[0] + 1][m] = w[m]
        np.savez_compressed(f, on=on, at=at)
    z = np.load(f)
    return z["on"], z["at"]


def finer(t, w, many, levels=2):
    """Triangle and place in it -> the same on the body that was cut finer (cut() numbers them in this order)."""
    t, w = t.copy(), w.copy()
    for _ in range(levels):
        k = np.full(len(t), 3)
        for c in range(3):
            k[w[:, c] >= 0.5] = c
        n = np.empty_like(w)
        for c in range(3):
            q, o = k == c, [v for v in range(3) if v != c]
            n[q, c] = w[q, c] - w[q, o[0]] - w[q, o[1]]
            for v in o:
                n[q, v] = 2 * w[q, v]
        q = k == 3
        n[q] = np.stack([1 - 2 * w[q, 2], 1 - 2 * w[q, 0], 1 - 2 * w[q, 1]], 1)
        t, w, many = t + k * many, np.clip(n, 0, 1), many * 4
    return t, w / w.sum(1, keepdims=True)


def blur(v, r):
    for ax in (0, 1):
        c = np.cumsum(np.pad(v, [(r + 1, r) if q == ax else (0, 0) for q in (0, 1)], mode="edge"), axis=ax)
        v = (np.take(c, range(2 * r + 1, c.shape[ax]), axis=ax) - np.take(c, range(0, c.shape[ax] - 2 * r - 1), axis=ax)) / (2 * r + 1)
    return v


def carry_on(sheet, m):
    """Every empty texel takes after the nearest one that is not."""
    n = len(m)
    yx = np.where(m[..., None], np.stack(np.mgrid[:n, :n], 2), -9 * n).astype(np.int32)
    y, x = np.mgrid[:n, :n]
    best = np.where(m, 0, 1 << 30)
    step = n // 2
    while step:
        for dy, dx in ((-1, -1), (-1, 0), (-1, 1), (0, -1), (0, 1), (1, -1), (1, 0), (1, 1)):
            c = np.roll(yx, (dy * step, dx * step), (0, 1))
            d = np.where(c[..., 0] < 0, 1 << 30, (c[..., 0] - y) ** 2 + (c[..., 1] - x) ** 2)
            new = d < best
            best[new], yx[new] = d[new], c[new]
        step //= 2
    return sheet[yx[..., 0], yx[..., 1]]


def bake(work, who, again):
    b = Body(work, who, 2)
    x = b.p + DEEPER[who] * (folds(work, who, b, again) - b.p)
    part = np.eye(9)[b.part]
    cloth = spread(part[:, SHIRT] + part[:, TROUSERS], b.e, 2)[:, None]
    x = x * (1 - cloth) + spread(x, b.e, 2 if who == "hunter_tie" else 4) * cloth # rounds the corners of the triangles
    leather = spread(part[:, SHOE], b.e, 2)[:, None] * (who == "hunter_tie")
    x = x * (1 - leather) + spread(x, b.e, 8) * leather
    meets = np.bincount(b.t.reshape(-1), minlength=len(b.p))
    k = np.zeros(len(b.p))
    for q in b.p[(meets > 13) & (b.p[:, 1] > 0.95) & (b.p[:, 1] < 1.5)]: # (mend_shoulders.py lets many triangles meet in one point)
        k = np.maximum(k, bell(np.linalg.norm(b.p - q, axis=1), 0.05) * 1.3)
    k = spread(np.clip(k, 0, 1) * cloth[:, 0], b.e, 4)[:, None]
    x = x * (1 - k) + spread(x, b.e, 30) * k
    faces = normals(x, b.t)
    low = spread(((spread(x, b.e, 14) - x) * faces).sum(1), b.e, 1) # how much lower than the cloth round it

    on, at = atlas(work, who, b)
    m = on >= 0
    tri, w = b.index[on[m]], at[m][:, :, None]
    game = lambda v: (v[tri] * w).sum(1)
    small, sw = finer(b.whole[on[m]], at[m].astype(np.float64), b.many)
    st = b.t[small]
    fine = lambda v: (v[st] * (sw[..., None] if v.ndim > 1 else sw)).sum(1)
    p, nn, made, low, face = fine(b.p), unit(fine(faces)), fine(spread(part, b.e, 1)), fine(low), fine(spread((b.mask[:, 1] > 0.02).astype(float), b.e, 3))
    print("  %s: %d texels, worst mismatch %.2f mm" % (who, len(p), np.abs(p - game(b.corner)).max() * 1000))
    cloth, slope = made[:, SHIRT] + made[:, TROUSERS], np.zeros_like(p)

    # sewn lines: in a small triangle the distance to the line grows evenly, so its direction is the triangle's own
    e1, e2 = b.p[st[:, 1]] - b.p[st[:, 0]], b.p[st[:, 2]] - b.p[st[:, 0]]
    nt = np.cross(e1, e2)
    area = np.maximum((nt * nt).sum(1), 1e-16)[:, None]
    g1, g2, dark = np.cross(e2, nt) / area, np.cross(nt, e1) / area, np.zeros(len(p))
    for k, d in sewn(who, b).items():
        deep, wide, beside, pull = SEWN[k.rstrip("LR")]
        c = d[st]
        t = (c * sw).sum(1)
        here = (c < 0.05).all(1) & (t < 0.02)
        if not here.any():
            continue
        g = g1 * (c[:, 1] - c[:, 0])[:, None] + g2 * (c[:, 2] - c[:, 0])[:, None]
        g = g / np.maximum(np.linalg.norm(g, axis=1), 0.5)[:, None]
        fade = np.ones(len(p))
        if k.startswith("crease"): # (worn away at the knee, the top and the ankle)
            fade = bell(np.maximum(0.30 - p[:, 1], 0), 0.12) * np.clip((0.9 - p[:, 1]) / 0.1, 0, 1) * (1 - 0.6 * bell(p[:, 1] - 0.49, 0.08))

        def height(t):
            v = -deep * 1e-3 * np.exp(-(t / (wide * 1e-3)) ** 2)
            if beside:
                v = v + 0.28e-3 * np.exp(-((t - beside * 1e-3) / 0.8e-3) ** 2)
            return v - 0.25e-3 * np.exp(-((t - 0.0022) / 0.8e-3) ** 2) if k == "hem" else v

        t0, t1 = np.maximum(t - 2e-4, 0), t + 2e-4
        slope += np.where(here, (height(t1) - height(t0)) / (t1 - t0) * fade, 0)[:, None] * g
        if pull:
            way = unit(np.cross(g, nn))
            s = (p * way).sum(1)
            slope += np.where(here, pull * 1e-3 * np.exp(-(t / 0.006) ** 2) * (2 * np.pi / 0.011) * np.cos(2 * np.pi * s / 0.011 + noise(p, 0.06, 3) * 1.2)
                * (0.6 + 0.4 * np.sin(s * 130)), 0)[:, None] * way
        if deep > 0:
            dark = np.maximum(dark, np.where(here, np.exp(-(t / 0.0012) ** 2) * fade, 0))

    # nothing is perfectly smooth: cloth a little uneven, leather grained
    def rough_up(size, high, seed, waves=14):
        e = np.eye(3) * 0.0005
        return np.stack([(noise(p + v, size, seed, waves) - noise(p - v, size, seed, waves)) * high / 0.001 for v in e], 1)

    slope += (rough_up(0.030, 0.00011, 21) + rough_up(0.014, 0.000035, 22)) * (cloth + 0.3 * made[:, TIE])[:, None]
    slope += rough_up(0.006, 0.000018, 23, 20) * (made[:, SHOE] + made[:, BELT])[:, None]
    if who == "hunter_tie":
        for s, out in (("L", -0.35), ("R", -0.05)): # leather creases where the shoe bends
            q, way = p - b.joint["Foot" + s], unit(np.array([out, 0, -1.0]))
            u = (q * way).sum(1)
            near = bell(u - 0.115, 0.022) * (np.linalg.norm(q * [1, 0, 1], axis=1) < 0.22) * made[:, SHOE]
            slope += way * (near * 0.06 * np.cos(2 * np.pi * u / 0.011 + noise(p, 0.03, 31) * 1.3))[:, None]
        ribs = unit(np.array([1.0, 1.0, 0])) # silk
        slope += ribs * (made[:, TIE] * 0.10 * np.cos(2 * np.pi * (p @ ribs) / 0.0034))[:, None]
    faces = unit(nn - slope + nn * (slope * nn).sum(1, keepdims=True))

    # into the axes the shader has at this texel
    gn, gt = b.normal, b.tangent
    flat = unit(gt[:, :3] - gn * (gt[:, :3] * gn).sum(1, keepdims=True))
    ax = np.stack([unit(game(flat)), unit(game(np.cross(gn, flat) * gt[:, 3:4])), unit(game(gn))], 2)
    bad = np.abs(np.linalg.det(ax)) <= 0.05
    ax[bad] = np.eye(3)
    v = np.linalg.solve(ax, faces[:, :, None])[:, :, 0]
    v[bad] = [0, 0, 1]
    v[:, 2] = np.maximum(v[:, 2], 0.12)
    v = unit(v)
    # hair: the strands of the picture itself
    grey = b.picture @ [0.3, 0.59, 0.11]
    if len(grey) != N:
        grey = np.asarray(Image.fromarray((grey * 255).astype(np.uint8)).resize((N, N), Image.BILINEAR)) / 255.0
    have = m.astype(float)
    strand = blur(grey * have, 1) / np.maximum(blur(have, 1), 0.2) - blur(grey * have, 7) / np.maximum(blur(have, 7), 0.2)
    gy, gx = [np.where(blur(have, 1) > 0.99, g, 0)[m] for g in np.gradient(strand)]
    hair = made[:, HAIR]
    # faces stay as they are, arms and necks nearly; the lumps of the model make hair look melted and headphones crumpled
    keep = np.clip(np.maximum(face * 1.6, made[:, SKIN] * (p[:, 1] > 1.5)), 0, 1) * (1 - hair)
    keep = np.maximum(np.maximum(keep, made[:, SKIN] * 0.55), hair * 0.55 + made[:, PLASTIC] * 0.85)[:, None]
    v = unit(v * (1 - keep) + np.array([0, 0, 1.0]) * keep)
    v[:, 0] -= np.clip(gx * 26, -0.5, 0.5) * hair * 0.45
    v[:, 1] += np.clip(gy * 26, -0.5, 0.5) * hair * 0.45
    v = unit(v)
    print("  cloth tilts (half, 9 of 10, 99 of 100): %.1f, %.1f, %.1f degrees" % tuple(np.degrees(np.arccos(np.percentile(v[cloth > 0.5, 2], [50, 10, 1])))))

    rough = made @ np.array(ROUGH[who]) + cloth * 0.035 * noise(p, 0.05, 41) + (made[:, SHOE] + made[:, BELT]) * 0.05 * noise(p, 0.02, 42)
    rough -= cloth * 0.05 * np.clip(-low / 0.002, 0, 1) # the tops of the folds are rubbed smoother
    lies = (1 - np.clip(low / 0.0022, 0, 1) * 0.55 * (cloth + 0.5 * made[:, TIE] + 0.5 * made[:, SHOE])) * (1 - 0.35 * dark)
    tie = who == "hunter_tie"
    fibres = made @ np.array(KIND[who], float)
    weave = made @ np.array([0, 0, 0.3 if tie else 0.5, 0, 0, 1.0, dict(hunter_tie=0, hunter_tee=0.5, laststand=0.3)[who], 0, 0])
    sheet = np.zeros((N, N, 7), np.float32)
    sheet[m] = np.concatenate([v * 0.5 + 0.5, np.stack([rough, np.where(face > 0.05, 1, lies), fibres, weave], 1)], 1)
    sheet = carry_on(sheet, m)
    shrink = lambda v, size: np.stack([np.asarray(Image.fromarray(v[..., k]).resize((size, size), Image.LANCZOS)) for k in range(v.shape[2])], 2)
    save(unit(shrink(sheet[..., :3] * 2 - 1, FOLDS)) * 0.5 + 0.5, "cloth_%s_n.png" % who)
    save(shrink(sheet[..., 3:], STUFF), "cloth_%s.png" % who)


def save(v, name):
    Image.fromarray((np.clip(v, 0, 1) * 255 + 0.5).astype(np.uint8)).save(os.path.join(HERE, name))


def weave(n=256):
    """The threads: a fine knit and a twill, one tile that repeats."""
    rnd = np.random.RandomState(4)
    y, x = np.meshgrid((np.arange(n) + 0.5) / n, (np.arange(n) + 0.5) / n, indexing="ij")
    f = np.fft.fftfreq(n) * n

    def soft(size, high):
        v = np.fft.ifft2(np.fft.fft2(rnd.normal(size=(n, n))) * np.exp(-(np.hypot(f[:, None], f[None]) * size) ** 2 / 2)).real
        return high * v / v.std()

    wobble = soft(0.02, 0.0012)
    u = (x + wobble) * 16 # upright columns of little v's
    c = u - np.floor(u) - 0.5
    knit = (1 - (np.abs(c) * 2) ** 2.2) * (0.72 + 0.28 * np.cos(2 * np.pi * (y * 20 + np.abs(c) * 1.1))) + soft(0.006, 0.10)
    t = (x * 2 + y) * 10 + wobble * 40 # ribs at 63 degrees, broken up by the threads
    twill = np.sin(np.pi * (t - np.floor(t))) ** 0.8 * (0.8 + 0.2 * np.cos(2 * np.pi * (y * 40 + np.floor(t) * 0.5))) + soft(0.005, 0.08)
    out = []
    for h in (knit, twill):
        gx, gy = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / 2, (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / 2
        s = np.percentile(np.hypot(gx, gy), 98)
        out += [-gx / s, gy / s]
    save(np.stack(out, 2) * 0.5 + 0.5, "cloth_weave.png")


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    for who in args[1:] or PEOPLE:
        bake(args[0], who, "--again" in sys.argv)
    weave()
