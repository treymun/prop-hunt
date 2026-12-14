"""Cutting closed bodies into closed pieces, for break_props.py (1.29.0). Runs inside Blender (numpy + mathutils).

A Body is one closed skin: triangles whose corners point outwards counter-clockwise. split() cuts it along a surface that may be rough
(a plane plus a height over it) and closes both halves with the same cut face, so whatever goes in closed comes out closed. A hollow
thing is a skin with a second skin inside it, turned inside out (hollow()): its cut faces come out as walls with a thickness by themselves.
"""
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import delaunay_2d_cdt


def unit(v):
    v = np.asarray(v, float)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


class Body:
    """V corners (n,3) | T triangles (m,3) | per triangle corner: UV (m,3,2), N (m,3,3) | per triangle: K what it shows (0 the prop's own
    skin, else an inside), S which of the prop's surfaces, R which part of the recipe it belongs to, O which flat face it was before the
    saw came (tidy() puts the bits of one face together again)"""
    __slots__ = ("V", "T", "UV", "N", "K", "S", "R", "O")
    faces = 0 # faces numbered so far

    def __init__(self, V, T, UV, N, K, S, R, O=None):
        self.V, self.T, self.UV, self.N, self.K, self.S, self.R = V, T, UV, N, K, S, R
        if O is None: # all new faces
            O = np.arange(len(T)) + Body.faces
            Body.faces += len(T)
        self.O = O

    def pick(self, mask):
        used, t = np.unique(self.T[mask], return_inverse=True)
        return Body(self.V[used], t.reshape(-1, 3), self.UV[mask], self.N[mask], self.K[mask], self.S[mask], self.R[mask], self.O[mask])

    def copy(self):
        return Body(*[getattr(self, k).copy() for k in self.__slots__])

    def volume(self):
        a = self.V[self.T]
        return float(np.einsum("ij,ij->", a[:, 0], np.cross(a[:, 1], a[:, 2])) / 6.0)

    def turned(self):
        """Inside out."""
        return Body(self.V, self.T[:, ::-1], self.UV[:, ::-1], -self.N[:, ::-1], self.K, self.S, self.R, self.O)

    def area(self):
        a = self.V[self.T]
        return np.linalg.norm(np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0]), axis=1) * 0.5


def join(bodies):
    off, V, T = 0, [], []
    for b in bodies:
        V.append(b.V)
        T.append(b.T + off)
        off += len(b.V)
    return Body(np.concatenate(V), np.concatenate(T), *[np.concatenate([getattr(b, k) for b in bodies]) for k in ("UV", "N", "K", "S", "R", "O")])


def weld(v, tol=1e-5):
    """One number per place: corners that only differ in their texture are the same corner to the saw."""
    _, first, inv = np.unique(np.round(v / tol).astype(np.int64), axis=0, return_index=True, return_inverse=True)
    return v[first], inv.ravel()


def edges_of(T):
    return np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]])


def open_edges(T):
    """Directed edges that nobody walks the other way: (from, to)."""
    e = edges_of(T)
    n = int(T.max()) + 1 if len(T) else 1
    k, c = np.unique(np.minimum(e[:, 0], e[:, 1]) * n + np.maximum(e[:, 0], e[:, 1]), return_inverse=True)
    way = np.where(e[:, 0] < e[:, 1], 1, -1)
    total = np.bincount(c.ravel(), way, len(k))
    out = []
    for i in np.nonzero(total)[0]:
        a, b = int(k[i] // n), int(k[i] % n)
        out += [(a, b) if total[i] > 0 else (b, a)] * int(abs(total[i]))
    return np.array(out, int).reshape(-1, 2)


def label(T, n):
    """Which connected part every triangle belongs to."""
    lab = np.arange(n)
    while True:
        m = lab[T].min(1)
        new = lab.copy()
        for c in range(3):
            np.minimum.at(new, T[:, c], m)
        new = new[new]
        if (new == lab).all():
            return np.unique(lab[T[:, 0]], return_inverse=True)[1]
        lab = new


def parts(b):
    if not len(b.T):
        return []
    l = label(b.T, len(b.V))
    return [b.pick(l == i) for i in range(l.max() + 1)]


def tree(b):
    return BVHTree.FromPolygons([Vector(v) for v in b.V], [tuple(t) for t in b.T.tolist()])


def inside(b, points, bvh=None):
    """Is each point inside the skin? Counts how often a line to it goes in and out."""
    bvh = bvh or tree(b)
    out = np.zeros(len(points), bool)
    way = Vector((0.9127, 0.2913, 0.2866)).normalized()
    for i, p in enumerate(points):
        n, at = 0, Vector(p)
        for _ in range(64):
            hit, nrm, _, _ = bvh.ray_cast(at, way)
            if hit is None:
                break
            n += 1 if nrm.dot(way) > 0 else -1
            at = hit + way * 1e-5
        out[i] = n > 0
    return out


def settle(bodies):
    """Separate parts, with every hollow going to the part it lies in. Splinters of no size are dropped."""
    good, holes = [], []
    for b in bodies:
        for p in parts(b):
            (good if p.volume() > 0 else holes).append(p)
    good = [g for g in good if (g.volume() > 1e-10 or g.area().sum() > 1e-6) and ((g.K == 0).any() or not flat(g))]
    if holes:
        trees = [tree(g) for g in good]
        for h in holes:
            some = h.V[:: max(len(h.V) // 12, 1)] # (several: one line of sight alone may slip through between two triangles)
            in_ = [inside(g, some, trees[i]).mean() if trees[i] is not None and (h.V.min(0) >= g.V.min(0) - np.ptp(h.V, axis=0) * 0.1 - 1e-5).all() and (h.V.max(0) <= g.V.max(0) + np.ptp(h.V, axis=0) * 0.1 + 1e-5).all() else 0.0
                for i, g in enumerate(good)]
            if in_ and max(in_) > 0.4:
                i = int(np.argmax(in_))
                good[i] = join([good[i], h])
            else: # (a leaf or a label has no inside to speak of: it may come out a hair below nothing)
                if h.area().sum() > 1e-6 and ((h.K == 0).any() or not flat(h)):
                    good.append(h if flat(h) else h.turned()) # (a bit of the model that was inside out)
                    trees.append(None)
    return good


# ---------------------------------------------------------------- cut faces

class Cut:
    """A plane through `at` with normal `n`, and how far the real cut face lies over it (rough(u, w) in metres). `grain` = the cut's u axis."""

    def __init__(self, at, n, rough=None, u=None, step=0.0, fine=0.0):
        self.at, self.n = np.asarray(at, float), unit(n)
        if u is None:
            u = [0, 1, 0] if abs(self.n[1]) < 0.9 else [1, 0, 0]
        u = np.asarray(u, float)
        self.u = unit(u - self.n * u.dot(self.n))
        self.w = np.cross(self.n, self.u)
        self.rough, self.step, self.fine = rough, step, fine # step: corners this far apart inside the face; fine: edges along the cut at most this long

    def flat(self, p):
        q = p - self.at
        return np.stack([q @ self.u, q @ self.w], -1)

    def __call__(self, p):
        h = (p - self.at) @ self.n
        if self.rough is not None:
            q = self.flat(p)
            h = h - self.rough(q[:, 0], q[:, 1])
        return h

    def solid(self, q):
        h = self.rough(q[:, 0], q[:, 1]) if self.rough is not None else np.zeros(len(q))
        return self.at + q[:, :1] * self.u + q[:, 1:2] * self.w + h[:, None] * self.n


def refine(b, want, rounds=6):
    """Halves edges until want(a, b) is content; neighbours stay joined."""
    for _ in range(rounds):
        n = len(b.V)
        e = np.sort(edges_of(b.T), axis=1)
        k, inv = np.unique(e[:, 0] * n + e[:, 1], return_inverse=True)
        pa, pb = b.V[k // n], b.V[k % n]
        mark = want(pa, pb)
        if not mark.any():
            break
        new = np.full(len(k), -1)
        new[mark] = n + np.arange(mark.sum())
        m = len(b.T)
        mid = new[inv.ravel()].reshape(3, m).T # per triangle: the new corner on 01, 12, 20
        V = np.concatenate([b.V, (pa[mark] + pb[mark]) * 0.5])
        cnt = (mid >= 0).sum(1)
        T, SRC, BAR = [b.T[cnt == 0]], [np.nonzero(cnt == 0)[0]], [np.tile(np.eye(3), ((cnt == 0).sum(), 1, 1))]
        I = np.eye(3)
        H = np.array([(I[0] + I[1]) / 2, (I[1] + I[2]) / 2, (I[2] + I[0]) / 2])

        def put(idx, corners):
            T.append(np.stack([np.where(c[0] >= 0, b.T[idx, max(c[0], 0)], mid[idx, max(c[1], 0)]) for c in corners], 1))
            SRC.append(idx)
            BAR.append(np.tile(np.array([I[c[0]] if c[0] >= 0 else H[c[1]] for c in corners]), (len(idx), 1, 1)))

        O = lambda i: (i, -1)
        M = lambda i: (-1, i)
        for r in range(3): # r = the corner we start from
            a, c, d = r, (r + 1) % 3, (r + 2) % 3 # corners; their edges: a-c = a, c-d = c, d-a = d
            one = np.nonzero((cnt == 1) & (mid[:, a] >= 0))[0]
            put(one, [O(a), M(a), O(d)])
            put(one, [M(a), O(c), O(d)])
            two = np.nonzero((cnt == 2) & (mid[:, c] < 0))[0]
            put(two, [O(a), M(a), M(d)])
            put(two, [M(a), O(c), O(d)])
            put(two, [M(a), O(d), M(d)])
        three = np.nonzero(cnt == 3)[0]
        for c in ([O(0), M(0), M(2)], [M(0), O(1), M(1)], [M(2), M(1), O(2)], [M(0), M(1), M(2)]):
            put(three, c)
        src = np.concatenate(SRC)
        bar = np.concatenate(BAR)
        b = Body(V, np.concatenate(T), np.einsum("mij,mjk->mik", bar, b.UV[src]), np.einsum("mij,mjk->mik", bar, b.N[src]), b.K[src], b.S[src], b.R[src], b.O[src])
    return b


def _fill(pts, seg, cut, step):
    """Triangles between the directed lines `seg` (corner numbers into pts, (n,2)), wound counter-clockwise: (points, triangles, origin of each point)."""
    inner = np.zeros((0, 2))
    a, d = pts[seg[:, 0]], pts[seg[:, 1]] - pts[seg[:, 0]]

    def winds(q):
        out = np.zeros(len(q))
        for i in range(0, len(q), 4000):
            p = q[i:i + 4000]
            y0, y1 = a[None, :, 1] - p[:, None, 1], a[None, :, 1] + d[None, :, 1] - p[:, None, 1]
            up, down = (y0 <= 0) & (y1 > 0), (y0 > 0) & (y1 <= 0)
            t = -y0 / np.where(up | down, d[None, :, 1], 1.0)
            right = a[None, :, 0] + t * d[None, :, 0] > p[:, None, 0]
            out[i:i + 4000] = ((up & right).astype(int) - (down & right).astype(int)).sum(1)
        return out

    if step > 0:
        lo, hi = pts.min(0), pts.max(0)
        nx, ny = np.maximum(((hi - lo) / step).astype(int), 0) + 1
        if nx * ny < 4000:
            g = np.stack(np.meshgrid(np.arange(nx), np.arange(ny), indexing="ij"), -1).reshape(-1, 2).astype(float)
            g[:, 1] += 0.5 * (g[:, 0] % 2)
            g = lo + (g + 0.5) * step
            g += (np.random.default_rng(len(pts)).random(g.shape) - 0.5) * step * 0.45
            g = g[winds(g) > 0.5]
            if len(g):
                t = np.clip(((g[:, None] - a) * d).sum(-1) / np.maximum((d * d).sum(-1), 1e-18), 0, 1)
                near = np.linalg.norm(g[:, None] - (a + t[..., None] * d), axis=-1).min(1)
                inner = g[near > step * 0.42]
    allp = np.concatenate([pts, inner])
    size = max(float(np.ptp(allp, axis=0).max()), 1e-6)
    c = allp.mean(0)
    vo, _, fo, ov, _, _ = delaunay_2d_cdt([Vector(p) for p in ((allp - c) / size).tolist()], [tuple(s) for s in seg.tolist()], [], 0, 1e-7, True)
    if not len(fo):
        return None
    vo = np.array([tuple(v) for v in vo]) * size + c
    fo = np.array([f for f in fo if len(f) == 3], int).reshape(-1, 3)
    mid = vo[fo].mean(1)
    fo = fo[winds(mid) > 0.5]
    return vo, fo, ov


def split(b, cut, kind, region=None):
    """The two halves (behind, in front) of a closed body, both closed again with a face that shows `kind`."""
    if cut.fine > 0:
        def crossing(p, q):
            long_ = np.linalg.norm(p - q, axis=1) > cut.fine
            m = (p + q) * 0.5
            s = np.stack([cut(p), cut(m), cut(q), cut((p + m) * 0.5), cut((q + m) * 0.5)])
            bent = np.abs(np.stack([s[1] - (s[0] + s[2]) * 0.5, s[3] - s[0] * 0.75 - s[2] * 0.25, s[4] - s[0] * 0.25 - s[2] * 0.75])).max(0)
            return long_ & (s.min(0) < 0) & (s.max(0) > 0) & (bent > cut.fine * 0.06)
        b = refine(b, crossing, 7)
    f = cut(b.V)
    f = np.where(np.abs(f) < 1e-7, 1e-7, f)
    s = f > 0
    if s.all():
        return None, b
    if not s.any():
        return b, None
    ts = s[b.T]
    cnt = ts.sum(1)
    crossed = np.nonzero((cnt == 1) | (cnt == 2))[0]
    lone_up = cnt[crossed] == 1
    first = np.argmax(ts[crossed] == lone_up[:, None], axis=1)
    order = (first[:, None] + np.arange(3)) % 3
    row = crossed[:, None]
    t = b.T[row, order]
    n = len(b.V)

    def between(i, j):
        lo, hi = np.minimum(i, j), np.maximum(i, j)
        return lo * n + hi
    keys = np.stack([between(t[:, 0], t[:, 1]), between(t[:, 0], t[:, 2])], 1)
    uk, inv = np.unique(keys, return_inverse=True)
    inv = inv.reshape(-1, 2)
    lo, hi = uk // n, uk % n
    w = f[lo] / (f[lo] - f[hi])
    nv = b.V[lo] * (1 - w)[:, None] + b.V[hi] * w[:, None]
    V = np.concatenate([b.V, nv])
    ab, ac = n + inv[:, 0], n + inv[:, 1]
    wab = np.where(t[:, 0] < t[:, 1], w[inv[:, 0]], 1 - w[inv[:, 0]])[:, None] # how far from the lone corner
    wac = np.where(t[:, 0] < t[:, 2], w[inv[:, 1]], 1 - w[inv[:, 1]])[:, None]
    UV, N = b.UV[row, order], b.N[row, order]
    uab, uac = UV[:, 0] * (1 - wab) + UV[:, 1] * wab, UV[:, 0] * (1 - wac) + UV[:, 2] * wac
    nab, nac = unit(N[:, 0] * (1 - wab) + N[:, 1] * wab), unit(N[:, 0] * (1 - wac) + N[:, 2] * wac)
    tip = (np.stack([t[:, 0], ab, ac], 1), np.stack([UV[:, 0], uab, uac], 1), np.stack([N[:, 0], nab, nac], 1))
    q1 = (np.stack([ab, t[:, 1], t[:, 2]], 1), np.stack([uab, UV[:, 1], UV[:, 2]], 1), np.stack([nab, N[:, 1], N[:, 2]], 1))
    q2 = (np.stack([ab, t[:, 2], ac], 1), np.stack([uab, UV[:, 2], uac], 1), np.stack([nab, N[:, 2], nac], 1))
    # the cut line as the front half walks it
    seg = np.where(lone_up[:, None], np.stack([ab, ac], 1), np.stack([ac, ab], 1)) - n
    seg = seg[seg[:, 0] != seg[:, 1]]
    flat = cut.flat(nv)
    cap = _fill(flat, seg, cut, cut.step) if len(seg) > 2 else None
    region = region if region is not None else (np.bincount(b.R[crossed]).argmax() if len(crossed) else 0)
    out = []
    for up in (False, True):
        whole = cnt == (3 if up else 0)
        T, U, NN, SRC = [b.T[whole]], [b.UV[whole]], [b.N[whole]], [np.nonzero(whole)[0]]
        for tri, who in ((tip, lone_up == up), (q1, lone_up != up), (q2, lone_up != up)):
            T.append(tri[0][who])
            U.append(tri[1][who])
            NN.append(tri[2][who])
            SRC.append(crossed[who])
        src = np.concatenate(SRC)
        T, U, NN, K, S, R, O = np.concatenate(T), np.concatenate(U), np.concatenate(NN), b.K[src], b.S[src], b.R[src], b.O[src]
        W = V
        if cap is not None and len(cap[1]):
            vo, fo, ov = cap
            ids = np.empty(len(vo), int)
            extra = []
            for i, o in enumerate(ov):
                o = [x for x in o if x < len(nv)]
                if o:
                    ids[i] = n + o[0]
                else:
                    ids[i] = len(V) + len(extra)
                    extra.append(vo[i])
            if extra:
                W = np.concatenate([V, cut.solid(np.array(extra))])
            ft = ids[fo]
            ft = ft[(ft[:, 0] != ft[:, 1]) & (ft[:, 1] != ft[:, 2]) & (ft[:, 0] != ft[:, 2])]
            if up:
                ft = ft[:, ::-1] # (faces back, away from the front half)
            m = len(ft)
            T = np.concatenate([T, ft])
            U = np.concatenate([U, np.zeros((m, 3, 2))])
            NN = np.concatenate([NN, np.tile(cut.n * (-1.0 if up else 1.0), (m, 3, 1))])
            K = np.concatenate([K, np.full(m, kind)])
            S = np.concatenate([S, np.zeros(m, int)])
            R = np.concatenate([R, np.full(m, region)])
            O = np.concatenate([O, np.full(m, Body.faces)])
            Body.faces += 1
        good = (T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 0] != T[:, 2])
        if not good.any():
            out.append(None)
            continue
        half = Body(W, T[good], U[good], NN[good], K[good], S[good], R[good], O[good])
        out.append(close(half.pick(np.ones(len(half.T), bool)), kind)) # (where a rough cut folds over itself a hair stays open)
    return tuple(out)


def close(b, kind, look=False):
    """Closes what is open in a skin: every loop of open edges gets a lid. `look` = the lid shows the prop's own picture (leaves, cloth)."""
    for _ in range(4):
        e = open_edges(b.T)
        if not len(e):
            break
        # loops: walk from edge to edge
        after = {}
        for p, q in e.tolist():
            after.setdefault(q, []).append(p) # (the lid walks them the other way round)
        T = []
        while after:
            start = next(iter(after))
            loop, at = [start], start
            while at in after:
                nxt = after[at].pop()
                if not after[at]:
                    del after[at]
                if nxt in loop:
                    i = loop.index(nxt)
                    T += _lid(b, loop[i:])
                    loop = loop[:i + 1]
                    if nxt == start and nxt not in after:
                        break
                else:
                    loop.append(nxt)
                at = nxt
        T = [t for t in T if len(set(t)) == 3]
        if not T:
            break
        T = np.array(T, int)
        m = len(T)
        uvat = np.zeros((len(b.V), 2))
        uvat[b.T.ravel()] = b.UV.reshape(-1, 2)
        sat = np.zeros(len(b.V), int)
        sat[b.T.ravel()] = np.repeat(b.S, 3)
        a = b.V[T]
        nn = unit(np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0]))
        b = Body(b.V, np.concatenate([b.T, T]), np.concatenate([b.UV, uvat[T]]), np.concatenate([b.N, np.repeat(nn[:, None], 3, 1)]),
            np.concatenate([b.K, np.full(m, 0 if look else kind)]), np.concatenate([b.S, sat[T[:, 0]]]), np.concatenate([b.R, np.full(m, b.R[0])]), np.concatenate([b.O, Body.faces + np.arange(m)]))
        Body.faces += m
    return b


def flat(b):
    """Has it no inside at all: a cloth, a spoke, a picture made of one sheet (or of two, back to back)?"""
    return abs(b.volume()) < b.area().sum() * 0.0002


def wisp(b):
    """A hairline of inner wall, left where the sides of a box came off: nobody sees it in the whole prop, and flying it looks like a wire."""
    a = b.area()
    return a[b.K == 0].sum() < a.sum() * 0.02 and 2.0 * b.volume() < a.sum() * 0.0025


def thicken(b, h):
    """One open sheet becomes a thin board: the sheet `h` further out, the same turned round `h` further in, a rim between them."""
    _, first = np.unique(np.sort(b.T, axis=1), axis=0, return_index=True) # (two sheets back to back: one of them)
    b = b.pick(np.isin(np.arange(len(b.T)), first))
    a = b.V[b.T]
    fn = np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0])
    n = unit(np.stack([np.bincount(b.T.ravel(), np.repeat(fn[:, x], 3), len(b.V)) for x in range(3)], 1))
    m = len(b.V)
    e = open_edges(b.T)
    if not len(e): # (closed as it is, only too thin)
        return Body(b.V + n * h, b.T, b.UV, b.N, b.K, b.S, b.R, b.O)
    rim = np.concatenate([np.stack([e[:, 1], e[:, 0], e[:, 0] + m], 1), np.stack([e[:, 1], e[:, 0] + m, e[:, 1] + m], 1)])
    V = np.concatenate([b.V + n * h, b.V - n * h])
    uvat, sat = np.zeros((m, 2)), np.zeros(m, int)
    uvat[b.T.ravel()] = b.UV.reshape(-1, 2)
    sat[b.T.ravel()] = np.repeat(b.S, 3)
    a = V[rim]
    rn = np.repeat(unit(np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0]))[:, None], 3, 1)
    more = len(b.T) + len(rim)
    out = Body(V, np.concatenate([b.T, b.T[:, ::-1] + m, rim]), np.concatenate([b.UV, b.UV[:, ::-1], uvat[rim % m]]), np.concatenate([b.N, -b.N[:, ::-1], rn]),
        np.concatenate([b.K, b.K, np.zeros(len(rim), int)]), np.concatenate([b.S, b.S, sat[rim[:, 0] % m]]), np.full(len(b.T) + more, b.R[0]), np.concatenate([b.O, Body.faces + np.arange(more)]))
    Body.faces += more
    return out


def _lid(b, loop):
    """Triangles over a loop of corners: flat ones are filled properly, a crumpled one gets a fan."""
    if len(loop) < 3:
        return []
    fan = [(loop[0], loop[i], loop[i + 1]) for i in range(1, len(loop) - 1)]
    p = b.V[loop]
    n = np.cross(p, np.roll(p, -1, 0)).sum(0)
    if np.linalg.norm(n) < 1e-12 or len(loop) == 3:
        return fan
    c = Cut(p.mean(0), n)
    q = c.flat(p)
    k = np.arange(len(loop))
    got = _fill(q, np.stack([k, np.roll(k, -1)], 1), c, 0.0)
    if got is None:
        return fan
    vo, fo, ov = got
    ids = []
    for i, o in enumerate(ov):
        if not o: # two lines of the loop cross: the nearest corner will do
            o = [int(np.linalg.norm(q - vo[i], axis=1).argmin())]
        ids.append(loop[o[0]])
    lid = [t for t in (tuple(ids[x] for x in f) for f in fo.tolist()) if len(set(t)) == 3]
    want = sorted(zip(loop, loop[1:] + loop[:1]))
    return lid if lid and sorted(tuple(x) for x in open_edges(np.array(lid)).tolist()) == want else fan


def tidy(b):
    """The same skin with as few triangles as it needs: what the saw cut up inside one flat face becomes one face again."""
    import bmesh
    bm = bmesh.new()
    uv, nn, row, old = bm.loops.layers.uv.new(), bm.loops.layers.float_vector.new(), bm.faces.layers.int.new(), bm.verts.layers.int.new()
    vs = [bm.verts.new(p) for p in b.V.tolist()]
    for i, v in enumerate(vs):
        v[old] = i
    _, o = np.unique(b.O, return_inverse=True)
    for i, t in enumerate(b.T.tolist()):
        try:
            f = bm.faces.new([vs[x] for x in t])
        except ValueError: # two triangles on the same three corners: corners of its own for the second, put back below
            own = [bm.verts.new(b.V[x]) for x in t]
            for v, x in zip(own, t):
                v[old] = x
            f = bm.faces.new(own)
        f.material_index = int(o[i]) % 32000
        f[row] = i
        for c, l in enumerate(f.loops):
            l[uv].uv = b.UV[i, c]
            l[nn] = b.N[i, c]
    bm.normal_update()
    bmesh.ops.dissolve_limit(bm, angle_limit=0.02, verts=bm.verts, edges=bm.edges, delimit={"MATERIAL"})
    bmesh.ops.triangulate(bm, faces=bm.faces)
    T = np.array([[l.vert[old] for l in f.loops] for f in bm.faces], int).reshape(-1, 3)
    UV = np.array([[tuple(l[uv].uv) for l in f.loops] for f in bm.faces]).reshape(-1, 3, 2)
    N = np.array([[tuple(l[nn]) for l in f.loops] for f in bm.faces]).reshape(-1, 3, 3)
    src = np.array([f[row] for f in bm.faces], int)
    bm.free()
    out = Body(b.V, T, UV, N, b.K[src], b.S[src], b.R[src], b.O[src])
    out = out.pick(np.ones(len(T), bool))
    if len(open_edges(out.T)): # (a triangle that came out twice is thrown away in there)
        out = close(out, int(b.K.max()))
    return out if len(open_edges(out.T)) <= len(open_edges(b.T)) and abs(out.volume() - b.volume()) < abs(b.volume()) * 0.02 + 1e-9 else b


def lighter(V, T, most):
    """A closed skin with about `most` triangles."""
    import bpy
    me = bpy.data.meshes.new("lighter")
    me.from_pydata(V.tolist(), [], T.tolist())
    ob = bpy.data.objects.new("lighter", me)
    bpy.context.scene.collection.objects.link(ob)
    if len(T) > most:
        m = ob.modifiers.new("d", "DECIMATE")
        m.ratio = most / len(T)
        m.use_collapse_triangulate = True
    got = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
    me2 = got.to_mesh()
    me2.calc_loop_triangles()
    v = np.array([tuple(x.co) for x in me2.vertices])
    t = np.array([tuple(x.vertices) for x in me2.loop_triangles], int)
    got.to_mesh_clear()
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    return (V, T) if len(open_edges(t)) else (v, t)


# ---------------------------------------------------------------- hollow things

def hollow(b, wall, kind, cells=40, least=0.03):
    """The skin with a second one `wall` inside it, turned inside out, wherever the thing is thick enough; and that room as a body of its own
    (for soil, flesh, stuffing). (body, None) when there is no room in it."""
    lo, hi = b.V.min(0), b.V.max(0)
    cell = float((hi - lo).max()) / cells
    n = np.maximum(np.ceil((hi - lo) / cell).astype(int), 2) + 2
    lo = (lo + hi) * 0.5 - (n - 1) * cell * 0.5
    bvh = tree(b)
    votes = np.zeros(n, int) # is a corner of the grid inside? Asked along all three axes: lids that lie in each other fool one of them at times
    for ax in range(3):
        a, b_ = (ax + 1) % 3, (ax + 2) % 3
        way = Vector(np.eye(3)[ax])
        line = lo[ax] + np.arange(n[ax]) * cell
        for j in range(n[a]):
            for k in range(n[b_]):
                at = np.empty(3)
                at[ax], at[a], at[b_] = lo[ax] - 1.0, lo[a] + (j + 0.00137) * cell, lo[b_] + (k + 0.00211) * cell
                p, cross = Vector(at), []
                for _ in range(200):
                    hit, nrm, _, _ = bvh.ray_cast(p, way)
                    if hit is None:
                        break
                    cross.append((hit[ax], -1 if nrm[ax] > 0 else 1))
                    p = hit + way * 1e-6
                if cross:
                    c = np.array(cross)
                    count = np.cumsum(c[:, 1])[np.maximum(np.searchsorted(c[:, 0], line) - 1, 0)] * (line > c[0, 0])
                    ix = [None] * 3
                    ix[ax], ix[a], ix[b_] = slice(None), j, k
                    votes[tuple(ix)] += count > 0
    g = np.full(n, -wall)
    core = votes >= 2
    core[[0, -1]] = core[:, [0, -1]] = core[:, :, [0, -1]] = False
    for i in np.argwhere(core):
        g[tuple(i)] = bvh.find_nearest(Vector(lo + i * cell))[3] - wall
    V, T = _skin(g, lo, cell)
    if V is None:
        return b, None
    V, T = lighter(V, T, 100 + 9 * cells)
    for i, p in enumerate(V): # the coarse grid may poke through the skin in a narrow place: back inside
        hit, nrm, _, far = bvh.find_nearest(Vector(p))
        if far < wall * 0.4 or (Vector(p) - hit).dot(nrm) > 0:
            V[i] = np.array(hit - nrm * wall * 0.4)
    m = len(T)
    a = V[T]
    nn = np.repeat(unit(np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0]))[:, None], 3, 1)
    room = Body(V, T, np.zeros((m, 3, 2)), nn, np.full(m, kind), np.zeros(m, int), np.full(m, b.R[0]))
    if room.volume() < 0:
        room.T = room.T[:, ::-1]
        room.N = -room.N
    rooms = [r for r in parts(room) if r.volume() > least * abs(b.volume())]
    if not rooms:
        return b, None
    room = join(rooms)
    wall_ = Body(room.V.copy(), room.T[:, ::-1].copy(), room.UV.copy(), -room.N, room.K.copy(), room.S.copy(), room.R.copy())
    return join([b, wall_]), room


def _skin(g, lo, cell):
    """Surface nets: the closed skin round g > 0."""
    up = g > 0
    if not up.any():
        return None, None
    n = np.array(g.shape)
    c = [up[i:n[0] - 1 + i, j:n[1] - 1 + j, k:n[2] - 1 + k] for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    total = sum(x.astype(int) for x in c)
    mixed = (total > 0) & (total < 8)
    idx = np.argwhere(mixed)
    num = np.full(mixed.shape, -1)
    num[mixed] = np.arange(len(idx))
    acc, cnt = np.zeros((len(idx), 3)), np.zeros(len(idx))
    corners = np.array([(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)])
    for a in range(8):
        for ax in range(3):
            if corners[a, ax]:
                continue
            p, q = idx + corners[a], idx + corners[a]
            q = q.copy()
            q[:, ax] += 1
            ga, gb = g[tuple(p.T)], g[tuple(q.T)]
            x = (ga > 0) != (gb > 0)
            t = ga[x] / (ga[x] - gb[x])
            at = p[x].astype(float)
            at[:, ax] += t
            acc[x] += at
            cnt[x] += 1
    V = lo + acc / cnt[:, None] * cell
    T = []
    for ax in range(3):
        o1, o2 = (ax + 1) % 3, (ax + 2) % 3
        sl = [slice(None)] * 3
        a, b_ = list(sl), list(sl)
        a[ax], b_[ax] = slice(0, -1), slice(1, None)
        ua, ub = up[tuple(a)], up[tuple(b_)]
        for want, flip in ((ua & ~ub, False), (~ua & ub, True)):
            e = np.argwhere(want)
            quad = []
            for d1, d2 in ((0, 0), (-1, 0), (-1, -1), (0, -1)):
                p = e.copy()
                p[:, o1] += d1
                p[:, o2] += d2
                quad.append(num[tuple(p.T)])
            q = np.stack(quad, 1)
            if flip:
                q = q[:, ::-1]
            T += [q[:, [0, 1, 2]], q[:, [0, 2, 3]]]
    return V, np.concatenate(T)
