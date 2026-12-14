"""Cuts every prop into the pieces it breaks into (1.29.0): clean cuts, closed, with the right stuff inside. Nothing here is random from run to run.

    godot --headless --path . -s tools/break_mesh.gd -- --out=C:/work              the props as the game shows them
    blender -b --python tools/blender/break_props.py -- C:/work [Name or id ...]   cuts them: C:/work/<id>.brk
    godot --headless --path . -s tools/break_pack.gd -- --in=C:/work               -> assets/breaks/<name>.res, and checks them
  or all of it: python tools/bake_breaks.py [Name ...]      then look: tools/break_preview.gd

How a prop breaks is written in break_recipes.py; break_geo.py does the cutting. A prop without a recipe goes by PropFeel.MATERIALS.
"""
import json
import os
import struct
import sys
import time
import zlib

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True # (no __pycache__ in the project)
import break_geo as geo
from break_geo import Body, Cut, unit
import break_recipes as book

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

# what an inside looks like: the layers of assets/breaks/insides.png (tools/bake_insides.py), 0 = the prop's own picture
SKIN, WOOD, BARE, DULL, FOAM, FLUFF, CHINA, PLASTIC, CARD, PAGES, SOIL, PULP, CRUMB, BOARD, RUBBER, GLASS = range(16)

# stuff -> edge: what a cut shows | wall: what the inner side of a hollow thing shows | through: coloured all through like its skin (how bright) |
#          coat: the inner side is painted like the outside, darker | cut: how it parts | bend: how far pieces buckle | heavy: kg per litre of the solid part (looks only) | tint: colour over the inside's picture
STUFF = {
    "wood": dict(edge=WOOD, wall=WOOD, cut="grain", heavy=0.6),
    "sheet": dict(edge=BARE, wall=DULL, coat=True, cut="tear", bend=1.0, heavy=2.5, tint=(0.82, 0.83, 0.86)),
    "bar": dict(edge=BARE, wall=DULL, cut="snap", bend=0.5, heavy=3.0, tint=(0.6, 0.61, 0.64)), # (a whole face of it: bright, not white)
    "iron": dict(edge=BARE, wall=DULL, cut="shard", heavy=4.0, tint=(0.6, 0.61, 0.64)),
    "plastic": dict(edge=PLASTIC, wall=PLASTIC, through=1.0, cut="shard", bend=0.22, heavy=0.8),
    "rubber": dict(edge=RUBBER, wall=RUBBER, cut="tear", bend=0.5, heavy=0.9),
    "china": dict(edge=CHINA, wall=CHINA, cut="shard", heavy=1.8),
    "clay": dict(edge=CHINA, wall=CHINA, through=1.08, cut="shard", heavy=1.6),
    "glass": dict(edge=GLASS, wall=GLASS, cut="shard", heavy=2.0),
    "card": dict(edge=CARD, wall=CARD, cut="tear", bend=0.9, heavy=0.25),
    "paper": dict(edge=PAGES, wall=PAGES, cut="tear", bend=0.5, heavy=0.4),
    "foam": dict(edge=FOAM, wall=FOAM, cut="lump", heavy=0.12),
    "fluff": dict(edge=FLUFF, wall=FLUFF, cut="lump", heavy=0.1),
    "soil": dict(edge=SOIL, wall=SOIL, cut="lump", heavy=1.2),
    "pulp": dict(edge=PULP, wall=PULP, cut="lump", heavy=0.9),
    "crumb": dict(edge=CRUMB, wall=CRUMB, cut="lump", heavy=0.25),
    "leaf": dict(edge=PLASTIC, wall=PLASTIC, through=0.9, cut="tear", bend=0.5, heavy=0.2),
    "cloth": dict(edge=PLASTIC, wall=PLASTIC, through=0.85, cut="tear", bend=0.8, heavy=0.3),
}
STUFFS = list(STUFF)
# metres a picture of each inside covers
TILE = [1.0, 0.5, 0.35, 0.5, 0.3, 0.3, 0.3, 0.3, 0.2, 0.12, 0.3, 0.2, 0.16, 0.25, 0.3, 0.3]
MOST = 32 # pieces a prop may come apart into (PropBreak.MOST)
POINTS = 8 # corners a piece touches the floor with


FRAMES = {"x": np.array([[1, 0, 0], [0, 1, 0], [0, 0, 1]], float), "y": np.array([[0, 1, 0], [1, 0, 0], [0, 0, 1]], float), "z": np.array([[0, 0, 1], [1, 0, 0], [0, 1, 0]], float)}


class Part:
    """One leaf of a recipe: what a region is made of."""

    def __init__(self, stuff, opt):
        self.stuff, self.opt = stuff, opt
        self.rule = {**STUFF[stuff], **{k: v for k, v in opt.items() if k in ("edge", "inner", "through", "cut", "bend", "heavy")}}
        if "inner" in opt:
            self.rule["wall"] = opt["inner"]
        self.grain = opt.get("grain", "auto")
        self.tint = np.array(opt.get("tint", STUFF[stuff].get("tint", (1.0, 1.0, 1.0))), float)

    def frame(self, V):
        """Along the grain, and the two ways across it. "auto" = along the piece itself (chair legs, rails)."""
        return FRAMES[self.grain if self.grain != "auto" else "xyz"[int(np.ptp(V, axis=0).argmax())]]


class Prop:
    def __init__(self, info, work):
        self.id, self.name, self.size = info["id"], info["name"], np.array(info["size"])
        self.info = info
        self.rng = np.random.default_rng(zlib.crc32(self.name.encode()))
        self.parts = []
        self.pieces = [] # [Body, Part]
        self.rooms = [] # the hollows, where things can hide (break_recipes.INSIDE)
        self.lined = [] # bodies that have an inner skin of their own
        raw = open(os.path.join(work, "%d.prop" % self.id), "rb").read()
        at, off, V, T, UV, N, S = 0, 0, [], [], [], [], []
        for s in range(len(info["surfaces"])):
            n, m = (int(x) for x in np.frombuffer(raw, "<u4", 2, at))
            at += 8
            v = np.frombuffer(raw, "<f4", n * 3, at).reshape(-1, 3).astype(float)
            at += 12 * n
            nn = np.frombuffer(raw, "<f4", n * 3, at).reshape(-1, 3).astype(float)
            at += 12 * n
            uv = np.frombuffer(raw, "<f4", n * 2, at).reshape(-1, 2).astype(float)
            at += 8 * n
            ix = np.frombuffer(raw, "<i4", m, at).reshape(-1, 3)
            at += 4 * m
            if not info["surfaces"][s]["flipped"]:
                ix = ix[:, ::-1] # Godot's front is clockwise
            V.append(v)
            T.append(ix + off)
            UV.append(uv[ix])
            N.append(nn[ix])
            S.append(np.full(len(ix), s))
            off += n
        V, inv = geo.weld(np.concatenate(V), 2e-5)
        T = inv[np.concatenate(T)]
        good = (T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 0] != T[:, 2])
        z = np.zeros(good.sum(), int)
        self.whole = Body(V, T[good], np.concatenate(UV)[good], np.concatenate(N)[good], z, np.concatenate(S)[good], z.copy())
        self.bvh = geo.tree(self.whole)
        self.lo, self.hi = V.min(0), V.max(0)
        self.pictures = [load_picture(s["picture"]) if s["picture"] else None for s in info["surfaces"]]

    # ------------------------------------------------------------ the recipe

    def bodies(self):
        """The model's own separate parts, each closed. One that lies turned inside out in another is the inner side of its walls."""
        good, holes = [], []
        for p in geo.parts(self.whole):
            q = geo.close(p, PLASTIC, True)
            if geo.flat(q) or q.area().sum() > p.area().sum() * 2.3: # a sheet: a leaf, a flap. (A lid far bigger than itself would fill a whole plant)
                t = geo.thicken(p, 0.0005)
                q = t if not len(geo.open_edges(t.T)) else q
            (good if q.volume() >= 0 else holes).append(q)
        trees = [geo.tree(g) for g in good]
        for a in sorted(good, key=lambda g: g.volume())[-4:-1]: # a second skin just under the first (nobody ever saw it) is the inner side of its wall
            b = next((b for b in good if b is not a and b.volume() > a.volume() > b.volume() * 0.5 and geo.inside(b, a.V[:: max(len(a.V) // 60, 1)]).mean() > 0.9), None)
            if b is not None:
                i, j = next(i for i, g in enumerate(good) if g is a), next(j for j, g in enumerate(good) if g is b)
                self.rooms.append(a)
                lining = Body(a.V, a.T[:, ::-1], a.UV[:, ::-1], -a.N[:, ::-1], np.full(len(a.T), -1), a.S, a.R, a.O)
                good[j] = geo.join([b, lining])
                self.lined.append(good[j])
                del good[i], trees[i]
        for h in holes:
            some = h.V[:: max(len(h.V) // 24, 1)]
            home = next((i for i, g in enumerate(good) if (h.V.min(0) >= g.V.min(0) - 1e-4).all() and (h.V.max(0) <= g.V.max(0) + 1e-4).all()
                and geo.inside(g, some, trees[i]).mean() > 0.8), None)
            if home is None:
                good.append(h.turned())
                trees.append(None)
            else:
                good[home] = geo.join([good[home], h])
                self.rooms.append(h.turned())
        self.skin = sum(float(b.area()[b.K == 0].sum()) for b in good)
        return good

    def plane(self, axis, share, lean=(0, 0, 0), bodies=None):
        """The plane across an axis at `share` of the whole prop (or of `bodies`), tilted by `lean`."""
        i = "xyz".index(axis)
        lo, hi = (self.lo, self.hi) if bodies is None else self.box(bodies)
        at = (lo + hi) * 0.5
        at[i] = lo[i] + (hi[i] - lo[i]) * share
        return at, unit(np.eye(3)[i] + np.array(lean, float))

    @staticmethod
    def box(bodies):
        return np.min([b.V.min(0) for b in bodies], 0), np.max([b.V.max(0) for b in bodies], 0)

    def follow(self, node, bodies):
        """Works through a recipe, see the head of break_recipes.py."""
        if not bodies:
            return
        if isinstance(node, dict):
            self.leaf(node, bodies)
        elif node[0] == "cut":
            _, axis, share, low, high, opt = node
            of = opt.get("of") or first_leaf(low)["of"]
            at, n = self.plane(axis, share, opt.get("lean", (0, 0, 0)), bodies if opt.get("own") else None)
            back, front = self.cut_all(bodies, Cut(at, n), STUFF[of]["edge"])
            self.follow(low, back)
            self.follow(high, front)
        elif node[0] == "hollow":
            _, opt, child = node
            kind = opt.get("inner", STUFF[opt["of"]]["wall"])
            new, fill = [], []
            for b in bodies:
                room = None
                if min(np.ptp(b.V, axis=0)) > opt["wall"] * 3.0 and not any(b is x for x in self.lined):
                    b, room = geo.hollow(b, opt["wall"], kind, opt.get("cells", 40))
                new.append(b)
                if room is not None:
                    fill.append(room)
            self.follow(child, new)
            if opt.get("fill"):
                for b in fill:
                    b.K[:] = STUFF[opt["fill"]["of"]]["edge"]
                self.follow(opt["fill"], fill)
            else:
                self.rooms += fill
        else: # the model's separate parts: rule(part, prop) -> bool
            _, rule, yes, no = node
            got = [bool(rule(b, self)) for b in bodies]
            self.follow(yes, [b for b, g in zip(bodies, got) if g])
            self.follow(no, [b for b, g in zip(bodies, got) if not g])

    def cut_all(self, bodies, cut, edge):
        back, front = [], []
        for b in bodies:
            p, q = geo.split(b, cut, edge)
            back += [p] if p is not None else []
            front += [q] if q is not None else []
        return geo.settle(back), geo.settle(front)

    def leaf(self, opt, bodies):
        part = Part(opt["of"], opt)
        number = len(self.parts)
        self.parts.append(part)
        for b in bodies:
            b.R[:] = number
            b.K[b.K < 0] = part.rule["wall"]
        got = list(bodies)
        for axis, share, *more in opt.get("at", []): # cuts at fixed places first: (axis, share of the size[, lean])
            at, n = self.plane(axis, share, *more)
            back, front = self.cut_all(got, self.rough(part, at, n, self.reach(got), opt.get("straight", 0.5)), part.rule["edge"])
            got = back + front
        if opt.get("panels"):
            got = [g for b in ([[b] for b in got] if opt.get("each") else [got]) for g in self.panels(b, part, opt)]
        if opt.get("staves"):
            got = self.staves(got, part, opt)
        got = self.break_up(got, part, opt.get("n", 8))
        self.pieces += [[g, part] for g in got]

    @staticmethod
    def reach(bodies):
        return float(np.ptp(Prop.box(bodies), axis=0).max()) if bodies else 1.0

    def panels(self, bodies, part, opt):
        """A box comes apart into its sides. opt["panels"] = which, in this order: l r (x), f b (front is +z), t d (y)."""
        if not bodies:
            return []
        out, rest = [], bodies
        lo, hi = self.box(rest)
        for side in opt["panels"]:
            ax, up = {"l": (0, 0), "r": (0, 1), "d": (1, 0), "t": (1, 1), "b": (2, 0), "f": (2, 1)}[side]
            n = np.eye(3)[ax] * (1.0 if up else -1.0)
            lip = self.depth(rest, n, hi[ax] if up else -lo[ax], float(hi[ax] - lo[ax])) + opt.get("lip", 0.02)
            at = (lo + hi) * 0.5
            at[ax] = hi[ax] - lip if up else lo[ax] + lip
            rest, side_ = self.cut_all(rest, self.rough(part, at, n, float((hi - lo).max()), 0.35), part.rule["edge"])
            out += side_
        for axis, share in opt.get("core", []): # what is left is a box in the box
            if rest:
                at, n = self.plane(axis, share, (0.12, 0.12, 0.12), rest)
                back, front = self.cut_all(rest, self.rough(part, at, n, self.reach(rest), 0.5), part.rule["edge"])
                rest = back + front
        return out + rest

    @staticmethod
    def depth(bodies, n, top, size):
        """How deep under the outermost corner a side lies: a panel sunk into its frame comes off too."""
        deep, area = [], []
        for b in bodies:
            a = b.V[b.T]
            c = np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0]) * 0.5
            face = (c @ n > 0.75 * np.linalg.norm(c, axis=1)) & (b.K == 0)
            deep.append(top - a[face].mean(1) @ n)
            area.append((c @ n)[face])
        deep, area = np.concatenate(deep), np.concatenate(area)
        near = deep < size * 0.22
        if not near.any():
            return 0.0
        deep, area = deep[near], area[near]
        o = np.argsort(deep)
        return float(deep[o][np.searchsorted(np.cumsum(area[o]), area.sum() * 0.85)])

    def staves(self, bodies, part, opt):
        """A drum comes apart round its upright middle: opt["staves"] = into how many."""
        if not bodies:
            return []
        lo, hi = self.box(bodies)
        mid, size, n = (lo + hi) * 0.5, float((hi - lo).max()), opt["staves"]
        a = np.arange(1, n) * 6.2832 / n + self.rng.uniform(-0.2, 0.2, n - 1) * 6.28 / n
        turn = self.rng.uniform(0, 6.28)

        def way(t):
            return np.array([-np.sin(t + turn), 0, np.cos(t + turn)])
        back, front = self.cut_all(bodies, self.rough(part, mid, way(0.0), size), part.rule["edge"])
        out = []
        for half, angles in ((front, a[a < 2.9]), (back, a[a > 3.4])): # slice after slice off each half
            for t in angles:
                p, half = self.cut_all(half, self.rough(part, mid, way(t), size), part.rule["edge"])
                out += p
            out += half
        return out

    # ------------------------------------------------------------ how things part

    def rough(self, part, at, n, size, much=1.0, u=None):
        """A cut through `at` with the face this stuff gets. size = how big the thing is."""
        how, rng = part.rule["cut"], self.rng
        if how == "lump":
            s = float(np.clip(size * 0.16, 0.02, 0.12))
            return Cut(at, n, waves(rng, 6.28 / (s * 2.6), s * 0.34 * much, 7), u, step=float(np.clip(size * 0.095, 0.015, 0.075)), fine=float(np.clip(size * 0.105, 0.017, 0.09)))
        if how == "slab":
            return Cut(at, n, waves(rng, 6.28 / max(size * 0.5, 0.02), min(size * 0.006, 0.004), 3), u, fine=size * 0.15)
        if how == "tear":
            a = float(np.clip(size * 0.022, 0.002, 0.03)) * much
            return Cut(at, n, jag(rng, size, max(a * 2.2, size * 0.05), a), u, fine=float(np.clip(size * 0.06, 0.006, 0.07)))
        if how == "shard" and part.rule.get("bend"): # plastic: no straight lines
            return Cut(at, n, waves(rng, 6.28 / (size * 0.5), size * 0.022 * much, 4), u, fine=size * 0.07)
        return Cut(at, n, None, u)

    def break_up(self, pieces, part, n):
        """Cuts the biggest piece in two until there are n."""
        done = []
        pieces = geo.settle(pieces)
        least = part.opt.get("least", 0.16)

        def big(b):
            return float(b.area().sum())
        tiny = part.opt.get("crumbs", 0.0) * float(self.size.max()) # knobs and wheels ride along (gather) and do not count
        few = sum(1 for b in pieces if np.ptp(b.V, axis=0).max() < tiny)
        while pieces and len(pieces) + len(done) - few < n:
            pieces.sort(key=big)
            p = pieces.pop()
            size, ok = big(p), None
            for go in range(7):
                cut = self.next_cut(p, part, go)
                if cut is None:
                    break
                a, b = geo.split(p, cut, part.rule["edge"])
                if a is None or b is None:
                    continue
                new = geo.settle([a, b])
                got = sorted((big(x) for x in new), reverse=True)
                if len(got) >= 2 and got[1] >= size * least * (1.0 - go * 0.1):
                    ok = new
                    break
            if ok is None:
                done.append(p)
            else:
                pieces += ok
        return pieces + done

    def next_cut(self, p, part, go):
        rng, opt, how = self.rng, part.opt, part.rule["cut"]
        area = p.area()
        mid = p.V[p.T].mean(1)
        ext = np.ptp(p.V, axis=0)
        c = (mid * area[:, None]).sum(0) / area.sum()
        if how == "slab": # books, slices: straight across one way
            g = part.frame(p.V)[0]
            long_ = float(np.ptp(p.V @ g))
            return self.rough(part, c + g * ((p.V @ g).min() + long_ * rng.uniform(0.36, 0.64) - c @ g), unit(g + rng.normal(size=3) * 0.02), float(ext.max()))
        if how == "grain":
            g, a, b = part.frame(p.V)
            e = np.array([np.ptp(p.V @ x) for x in (g, a, b)])
            cross, wide = (a, e[1]) if e[1] > e[2] else (b, e[2])
            board = opt.get("board", 0.2)
            if wide > board * 1.45 and go < 4:
                k = max(round(wide / board), 2)
                share = rng.integers(1, k) / k + rng.uniform(-0.04, 0.04)
                at = c + cross * ((p.V @ cross).min() + wide * share - c @ cross)
                return Cut(at, unit(cross + rng.uniform(-0.05, 0.05) * g), waves(rng, 6.28 / max(e[0] * 0.7, 0.05), min(wide, board) * 0.05, 3), g, fine=max(e[0] * 0.1, 0.03))
            if e[0] < opt.get("shortest", 0.22) * float(self.size.max()):
                return None
            at = c + g * ((p.V @ g).min() + e[0] * rng.uniform(0.3, 0.7) - c @ g)
            deep = float(np.clip(wide * 0.55, 0.02, opt.get("splinter", 0.16))) * min(1.0, e[0] / 0.5)
            strip = float(np.clip(wide / 5.0, 0.008, 0.045))
            return Cut(at, g, splinters(rng, wide * 1.5, strip, deep), cross, fine=strip * 0.6)
        w = mid - c
        val, vec = np.linalg.eigh((w * area[:, None]).T @ w)
        l, m, t = vec[:, 2], vec[:, 1], vec[:, 0] # long, middle, thin
        size = float(np.ptp(p.V @ l))
        if how == "snap":
            at = c + l * size * rng.uniform(-0.2, 0.2)
            return Cut(at, unit(l + 0.25 * rng.normal(size=3)), waves(rng, 60.0 / max(size, 0.05), size * 0.004, 4), fine=size * 0.02)
        lean = {"tear": 0.45, "lump": 0.5, "shard": 1.0}[how]
        x = rng.uniform(-lean, lean) * (np.sqrt(max(val[1], 0) / val[2]) * 0.6 + 0.4)
        n = unit(l + m * x + t * rng.uniform(-0.15, 0.15))
        return self.rough(part, c + l * size * rng.uniform(-0.16, 0.16), n, size)

    # ------------------------------------------------------------ the finish

    def sliver(self, piece):
        """A strip along an edge, thinner than 8 mm, of something that has no rods: flying about it looks like a wire."""
        b, part = piece
        long_ = float(np.linalg.norm(np.ptp(b.V, axis=0)))
        if abs(b.volume()) < b.area().sum() * 0.0001 and b.area().sum() < self.skin * 0.01:
            return True
        return part.stuff in ("rubber", "plastic", "sheet", "pulp", "foam", "fluff", "cloth", "china") and long_ > 0.2 * float(self.size.max()) and long_ > 0.15 and abs(b.volume()) < long_ * 6e-5

    def gather(self):
        """Crumbs ride along on the nearest real piece; at most MOST pieces."""
        self.pieces = [p for p in self.pieces if not geo.wisp(p[0]) and not (self.sliver(p) and p[0].area()[p[0].K == 0].sum() < self.skin * 0.0015)]
        size = [float(np.linalg.norm(np.ptp(p[0].V, axis=0))) for p in self.pieces]
        big = max(size)
        order = sorted(range(len(size)), key=lambda i: -size[i])
        keep = [i for i in order if size[i] > big * 0.03 and size[i] > 0.006 and not self.sliver(self.pieces[i]) and not (geo.flat(self.pieces[i][0]) and size[i] < big * 0.3) and size[i] > self.pieces[i][1].opt.get("crumbs", 0.0) * float(self.size.max())][:MOST - len(self.hidden)]
        out = [[[self.pieces[i][0]], self.pieces[i][1]] for i in keep]
        kept = set(keep)
        for i in order:
            if i in kept:
                continue
            c = self.pieces[i][0].V.mean(0)
            near = min(range(len(out)), key=lambda j: float(((out[j][0][0].V - c) ** 2).sum(1).min()))
            out[near][0].append(self.pieces[i][0])
        self.pieces = [[geo.join(b) if len(b) > 1 else b[0], part] for b, part in out] + self.hidden

    def hide(self):
        """The things inside (break_recipes.INSIDE): put somewhere in a hollow where nothing of them sticks out."""
        self.hidden = []
        rooms = sorted(self.rooms or [b for b, _ in self.pieces], key=lambda b: -abs(b.volume()))
        rooms = [(b, geo.tree(b)) for b in rooms[:6]]
        for what, count, *opt in book.INSIDE.get(self.name, []):
            for i in range(count):
                made = book.thing(what, self.rng, i, **(opt[0] if opt else {}))
                where = made.get("where", (0, 1, 0, 1, 0, 1)) # shares of the prop it may lie between
                if not any(self.put(made, b, t, where) for b, t in rooms):
                    print("[break]     no room for a %s in the %s" % (what, self.name))

    def put(self, made, room, bvh, where):
        lo, hi = room.V.min(0), room.V.max(0)
        a, b = np.array(where[0::2]), np.array(where[1::2])
        lo, hi = np.maximum(lo, self.lo + (self.hi - self.lo) * a), np.minimum(hi, self.lo + (self.hi - self.lo) * b)
        stand = made.get("stand", False)
        ext = np.ptp(np.concatenate([v for v, *_ in made["of"]]), axis=0)
        for go in range(80):
            k = 1.0 if go < 60 else 0.75
            turn = book.turned(self.rng, stand)
            if go >= 30 and not stand or made.get("lie"): # longest side along the longest side of the room
                way = np.zeros((3, 3))
                way[np.argsort(hi - lo, kind="stable"), np.argsort(ext, kind="stable")] = 1.0
                if np.linalg.det(way) < 0:
                    way[:, int(ext.argmin())] *= -1.0
                a = self.rng.uniform(-0.06, 0.06)
                turn = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]]) @ way
            at = lo + (hi - lo) * self.rng.random(3)
            if stand: # on the floor of the hollow
                at[1] = lo[1] + (self.rng.random() if go > 10 else 0.0) * (hi[1] - lo[1]) * 0.8
            V = [(v * k) @ turn.T for v, *_ in made["of"]]
            low = min(v[:, 1].min() for v in V)
            V = [v + at - ([0, low, 0] if stand else 0) for v in V]
            every = np.concatenate(V)
            if (every < lo).any() or (every > hi).any() or not geo.inside(room, every[:: max(len(every) // 40, 1)], bvh).all():
                continue
            bodies = []
            for v, (_, t, layer, tint) in zip(V, made["of"]):
                part = Part(made["stuff"], {"through": 0, "tint": tint, "grain": made.get("grain", "auto"), **made.get("opt", {})})
                m = len(t)
                tri = v[t]
                n = np.repeat(unit(np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]))[:, None], 3, 1)
                bodies.append(Body(v, t, np.zeros((m, 3, 2)), n, np.full(m, layer), np.zeros(m, int), np.full(m, len(self.parts))))
                self.parts.append(part)
            part.opt["round"] = True # (small turned things: smooth even where their corners are coarse)
            self.hidden.append([geo.join(bodies), part])
            return True
        return False

    def mix(self, b):
        """One body, several stuffs (a coat on its rack, apples in a crate): each bit of a cut face is of the stuff whose colour the skin has there."""
        for r in np.unique(b.R):
            kinds = self.parts[r].opt.get("mix")
            if not kinds:
                continue
            tone = np.array([t for t, _ in kinds])

            def which(p):
                return np.linalg.norm(self.skin_colour(p)[:, None] - tone, axis=2).argmin(1)

            def coarse(p, q):
                out = np.linalg.norm(p - q, axis=1) > 0.02
                out[out] = which(p[out]) != which(q[out])
                return out
            b = geo.refine(b, coarse, 3)
            here = np.nonzero((b.R == r) & (b.K > 0))[0]
            got = which(b.V[b.T[here]].mean(1))
            for i, (_, node) in enumerate(kinds):
                if node is not None and (got == i).any():
                    other = Part(node["of"], node)
                    b.R[here[got == i]] = len(self.parts)
                    b.K[here[got == i]] = other.rule["edge"]
                    self.parts.append(other)
        return b

    def tints(self, b):
        """The colour of every inside corner."""
        out = np.ones((len(b.T), 3, 3))
        for r in np.unique(b.R):
            part = self.parts[r]
            here = np.nonzero((b.R == r) & (b.K > 0))[0]
            if not len(here):
                continue
            col = np.tile(part.tint, (len(here), 3, 1))
            if STUFF[part.stuff].get("coat") and (b.K[here] == DULL).any():
                col[b.K[here] == DULL] = self.coat(r) * 0.55 + (0.13, 0.133, 0.14)
            deep = part.opt.get("deep")
            if deep: # the colour changes with how deep under the skin it lies: crust and crumb, rind and flesh
                vid, inv = np.unique(b.T[here], return_inverse=True)
                d = self.under(b.V[vid])
                at, way = [x[0] for x in deep], np.array([x[1] for x in deep], float)
                near = np.stack([np.interp(d, at, way[:, i]) for i in range(3)], 1)
                out[here] = near[inv.reshape(-1, 3)]
                continue
            thr = part.rule.get("through", 0)
            if thr:
                vid, inv = np.unique(b.T[here], return_inverse=True)
                near = self.skin_colour(b.V[vid])
                if part.opt.get("one"): # one colour for all of it
                    near = np.tile(np.median(near, 0), (len(near), 1))
                col = col * np.clip(near * thr, 0, 1)[inv.reshape(-1, 3)]
            out[here] = col
        return out

    def coat(self, r):
        """The paint on the inner side of metal: what most of the outside of part `r` looks like."""
        if not hasattr(self.parts[r], "paint"):
            at = [b.V[b.T[(b.R == r) & (b.K == 0)]].mean(1) for b, _ in self.pieces]
            at = np.concatenate(at)
            self.parts[r].paint = np.median(self.skin_colour(at[:: max(len(at) // 300, 1)]), 0) if len(at) else np.full(3, 0.6)
        return self.parts[r].paint

    def deepen(self, b, deep):
        """Corners where the colour changes with the depth."""
        at, way = [x[0] for x in deep], np.array([x[1] for x in deep], float)

        def look(p):
            d = self.under(p)
            return np.stack([np.interp(d, at, way[:, i]) for i in range(3)], 1)

        def coarse(p, q):
            m = (p + q) * 0.5
            out = np.zeros(len(p), bool)
            long_ = np.linalg.norm(p - q, axis=1) > max(0.012, float(self.size.max()) * 0.032)
            if long_.any():
                out[long_] = np.abs(look(m[long_]) - (look(p[long_]) + look(q[long_])) * 0.5).max(1) > 0.09
            return out
        return geo.refine(b, coarse, 4)

    def under(self, pts):
        from mathutils import Vector
        return np.array([self.bvh.find_nearest(Vector(p))[3] for p in pts])

    def skin_colour(self, pts):
        from mathutils import Vector
        if not hasattr(self, "_small"):
            self._small = [None if im is None else shrink(im, 128) for im in self.pictures]
        out = np.full((len(pts), 3), 0.7)
        for i, p in enumerate(pts):
            hit, _, f, _ = self.bvh.find_nearest(Vector(p))
            if f is None or self._small[self.whole.S[f]] is None:
                continue
            a, b, c = self.whole.V[self.whole.T[f]]
            v0, v1, v2 = b - a, c - a, np.array(hit) - a
            d00, d01, d11, d20, d21 = v0 @ v0, v0 @ v1, v1 @ v1, v2 @ v0, v2 @ v1
            den = max(d00 * d11 - d01 * d01, 1e-18)
            s, t = (d11 * d20 - d01 * d21) / den, (d00 * d21 - d01 * d20) / den
            uv = self.whole.UV[f]
            u = uv[0] * (1 - s - t) + uv[1] * s + uv[2] * t
            im = self._small[self.whole.S[f]]
            h, w = im.shape[:2]
            out[i] = im[int(u[1] % 1.0 * h) % h, int(u[0] % 1.0 * w) % w]
        return out

    def tone(self, b):
        """The colour a piece has on the whole, for the crumbs round it."""
        own = np.nonzero(b.K == 0)[0]
        if not len(own):
            return self.tints(b).mean((0, 1)).clip(0, 1)
        area = b.area()[own]
        some = own[np.searchsorted(np.cumsum(area), (np.arange(40) + 0.5) / 40 * area.sum()).clip(0, len(own) - 1)]
        return self.skin_colour(b.V[b.T[some]].mean(1)).mean(0)

    def write(self, path):
        surf = [[] for _ in self.info["surfaces"]]
        table = []
        self.tris = 0
        for k, (b, part) in enumerate(self.pieces):
            b = geo.tidy(b)
            centre, mass, gyr = weigh(b, part.rule["heavy"])
            bow = Bow(b, centre, part.rule.get("bend", 0.0), self.rng)
            b = bow.refine(b)
            if part.opt.get("deep"):
                b = self.deepen(b, part.opt["deep"])
            self.tris += len(b.T)
            N = inside_normals(b, 0.55 if part.opt.get("round") or part.rule["cut"] == "lump" else 0.75)
            reach = float(np.linalg.norm(b.V - centre, axis=1).max())
            table.append((centre, reach, mass, gyr, STUFFS.index(part.stuff), self.tone(b), bow.turn, bow.shape, corners(bow(b.V) + centre, centre)))
            uv = np.where((b.K == 0)[:, None, None], b.UV, inside_uv(b, self.parts))
            col = (np.clip(self.tints(b) * 255, 0, 255) / 8.0).round() * 8
            s = np.where(b.K == 0, b.S, 0)
            for i in np.unique(s):
                w = s == i
                t = b.T[w]
                surf[i].append(dict(at=(b.V[t] - centre).reshape(-1, 3), n=N[w].reshape(-1, 3), uv=uv[w].reshape(-1, 2), col=np.clip(col[w], 0, 255).astype(np.uint8).reshape(-1, 3),
                    k=np.repeat(b.K[w], 3), piece=np.full(len(t) * 3, k)))
        with open(path, "wb") as f:
            f.write(struct.pack("<III", 0x334b5242, len(table), len(surf)))
            for centre, reach, mass, gyr, kind, tone, turn, shape, pts in table:
                f.write(struct.pack("<3f3fI3f4f4f", *centre, reach, mass, gyr, kind, *tone, *turn, *shape))
                f.write(pts.astype("<f4").tobytes())
            for rows in surf:
                if not rows:
                    f.write(struct.pack("<II", 0, 0))
                    continue
                d = {k: np.concatenate([r[k] for r in rows]) for k in rows[0]}
                key = np.concatenate([np.round(d["at"] * 2e4), np.round(d["n"] * 40), np.round(d["uv"] * 4096), d["col"], d["k"][:, None], d["piece"][:, None]], 1).astype(np.int32)
                _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
                ix = inv.reshape(-1, 3)
                ix = ix[(ix[:, 0] != ix[:, 1]) & (ix[:, 1] != ix[:, 2]) & (ix[:, 0] != ix[:, 2])][:, ::-1] # (clockwise for Godot)
                used, at, ix = np.unique(ix.ravel(), return_index=True, return_inverse=True) # corners in the order they are used: packs better
                order = np.argsort(at)
                first = first[used[order]]
                ix = np.argsort(order)[ix]
                f.write(struct.pack("<II", len(first), ix.size))
                for k in ("at", "n", "uv"):
                    f.write(d[k][first].astype("<f4").tobytes())
                f.write(np.concatenate([d["col"][first], d["k"][first][:, None].astype(np.uint8)], 1).astype(np.uint8).tobytes())
                f.write(d["piece"][first].astype("<u4").tobytes())
                f.write(ix.astype("<u4").tobytes())

    def run(self):
        recipe = book.RECIPES.get(self.name) or book.DEFAULT[self.info["material"]]
        self.follow(recipe, self.bodies())
        self.pieces = [[self.mix(b), part] for b, part in self.pieces]
        self.hide()
        self.gather()

    def report(self):
        """What the checks want to know: how many pieces are not closed, how much of the skin is there."""
        bad, self.thin = 0, [] # (thin: no thicker than a picture, or inside out)
        for i, (b, _) in enumerate(self.pieces):
            for p in geo.parts(b):
                e = geo.open_edges(p.T)
                if len(e) and np.linalg.norm(p.V[e[:, 0]] - p.V[e[:, 1]], axis=1).sum() > 0.02 * np.sqrt(p.area().sum()):
                    bad += 1
            if b.volume() < b.area().sum() * 0.0001:
                self.thin.append(i)
        skin = sum(float(b.area()[b.K == 0].sum()) for b, _ in self.pieces)
        return bad, skin / self.skin


# ---------------------------------------------------------------- small helpers

def first_leaf(node):
    return node if isinstance(node, dict) else first_leaf(next(x for x in node[1:] if isinstance(x, dict) and "of" in x or isinstance(x, tuple) and x and isinstance(x[0], str)))


def waves(rng, k, a, count=5):
    """Soft unevenness over a cut face."""
    w = rng.uniform(0.6, 1.6, count) * k
    t, f = rng.uniform(0, 6.28, count), rng.uniform(0, 6.28, count)
    s = a / np.sqrt(count * 0.5)
    return lambda u, v: s * np.sin(u[:, None] * w * np.cos(t) + v[:, None] * w * np.sin(t) + f).sum(1)


def jag(rng, size, strip, deep):
    """A torn edge: uneven teeth along u, a slow wave under them."""
    n = int(min(size * 3.0 / strip, 400)) + 4
    x = np.cumsum(rng.uniform(0.5, 1.6, n)) * strip
    x -= x[-1] * 0.5
    y = rng.uniform(-1, 1, n) * deep * rng.choice([0.35, 1.0], n)
    slow = waves(rng, 6.28 / max(size * 0.6, 0.02), deep * 1.3, 3)
    tilt = rng.uniform(-0.4, 0.4)
    return lambda u, v: np.interp(u + v * tilt, x, y) + slow(u, v)


def splinters(rng, width, strip, deep):
    """Broken wood: long sharp teeth across the board."""
    n = int(width * 2.0 / strip) + 6
    x = np.cumsum(rng.uniform(0.35, 1.5, n)) * strip
    x -= x[-1] * 0.5
    y = np.where(np.arange(n) % 2 == 0, 1.0, -1.0) * rng.uniform(0.15, 1.0, n) * deep * 0.5
    return lambda u, v: np.interp(u, x, y) + v * 0.3


def weigh(b, heavy):
    """(middle, kilos, how far out its weight sits)"""
    a = b.V[b.T]
    d = np.einsum("ij,ij->i", a[:, 0], np.cross(a[:, 1], a[:, 2])) / 6.0
    vol = float(d.sum())
    lo, hi = b.V.min(0), b.V.max(0)
    c = (a.sum(1) / 4.0 * d[:, None]).sum(0) / vol if vol > 1e-9 else (lo + hi) * 0.5
    if (c < lo).any() or (c > hi).any():
        c = (lo + hi) * 0.5
    area = b.area()
    gyr = float(np.sqrt((area * ((a.mean(1) - c) ** 2).sum(1)).sum() / area.sum()))
    return c, max(vol, float(area.sum()) * 0.0004) * 1000.0 * heavy, gyr


_k = np.arange(96)
_y = 1.0 - (2.0 * _k + 1.0) / 96.0
WAYS = np.stack([np.cos(_k * 2.4) * np.sqrt(1.0 - _y ** 2), _y, np.sin(_k * 2.4) * np.sqrt(1.0 - _y ** 2)], 1) # all round


def corners(v, c):
    """The eight corners a piece stands and lands on: those without which it would sink into the floor the deepest, whichever way it lies."""
    q = v - c
    far = q @ WAYS.T
    got = [int((q ** 2).sum(1).argmax())]
    while len(got) < POINTS:
        got.append(int(far[:, (far.max(0) - far[got].max(0)).argmax()].argmax()))
    return q[got]


def inside_normals(b, crease=0.8):
    """The prop's own skin keeps its shading; cut faces are smooth where they roll and hard where they meet."""
    N = b.N.copy()
    here = np.nonzero(b.K > 0)[0]
    if not len(here):
        return N
    a = b.V[b.T[here]]
    fn = np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0])
    un = unit(fn)
    cid = b.T[here].ravel()
    tri = np.repeat(np.arange(len(here)), 3)
    order = np.argsort(cid, kind="stable")
    cs, ts = cid[order], tri[order]
    start = np.searchsorted(cs, cs, "left")
    count = np.searchsorted(cs, cs, "right") - start
    i = np.repeat(np.arange(len(cs)), count)
    j = np.arange(len(i)) - np.repeat(np.cumsum(count) - count, count) + np.repeat(start, count)
    ok = (un[ts[i]] * un[ts[j]]).sum(1) > crease
    out = np.stack([np.bincount(i[ok], fn[ts[j[ok]], x], len(cs)) for x in range(3)], 1)
    back = np.empty_like(out)
    back[order] = unit(out)
    N[here] = back.reshape(-1, 3, 3)
    return N


def inside_uv(b, parts):
    a = b.V[b.T]
    fn = unit(np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0]))
    uv = np.zeros((len(b.T), 3, 2))
    for r in np.unique(b.R):
        here = b.R == r
        g, x, y = parts[r].frame(a[here].reshape(-1, 3))
        pg, px, py = a[here] @ g, a[here] @ x, a[here] @ y
        dg, dx, dy = np.abs(fn[here] @ g), np.abs(fn[here] @ x), np.abs(fn[here] @ y)
        ends = ((dg > dx) & (dg > dy))[:, None]
        u = np.where(ends, px, pg)
        v = np.where(ends, py, np.where((dx > dy)[:, None], py, px))
        uv[here] = np.stack([u, v], -1)
    uv /= np.array(TILE)[b.K][:, None, None]
    for k in np.unique(b.K): # near 0 and an eighth of it: the numbers are stored with few digits (the shader multiplies by 8)
        uv[b.K == k] -= np.floor(uv[b.K == k].min((0, 1)))
    return uv / 8.0


class Bow:
    """How a piece is bent once it has come loose: a height over its own flat side. The same sum as bow() in PropBreak.SHADER: only its turn
    (along, across, up as a quaternion) and shape (half its length, half its width, how much, a number to vary it) go into the file."""

    def __init__(self, b, centre, much, rng):
        self.centre = centre
        q = b.V - centre
        area = b.area()
        mid = b.V[b.T].mean(1) - centre
        _, vec = np.linalg.eigh((mid * area[:, None]).T @ mid)
        l, m = vec[:, 2], vec[:, 1]
        self.l, self.m, self.t = l, m, np.cross(l, m)
        self.L = max(float(np.ptp(q @ l)) * 0.5, 1e-3)
        self.M = max(float(np.ptp(q @ m)) * 0.5, 1e-3)
        self.much = much
        self.seed = int(rng.integers(1, 1024)) / 1024.0
        from mathutils import Matrix
        o = Matrix(np.stack([self.l, self.m, self.t], 1).tolist()).to_quaternion()
        self.turn = (o.x, o.y, o.z, o.w)
        self.shape = (self.L, self.M, much, self.seed)

    def height(self, x, y):
        def h(k):
            return self.seed * k % 1.0
        L, M = self.L, self.M
        u, v, r = x / L, y / M, min(L, M * 1.6)
        a = (h(127.1) - 0.5) * 0.5 if M < L * 0.45 else h(127.1) * 3.1416 # long things bend along their length
        s = u * np.cos(a) + v * (M / L) * np.sin(a)
        out = L * (0.1 + 0.1 * h(311.7)) * (1.0 if h(74.7) > 0.5 else -1.0) * (s * s - 0.33) + M * (h(269.5) - 0.5) * 0.24 * u * v
        for i in range(3):
            k = float(i)
            px, py = u - (h(183.3 + 31.7 * k) * 1.8 - 0.9), v - (h(246.1 + 57.3 * k) * 1.8 - 0.9)
            w = (0.16 + 0.18 * h(113.5 + 43.1 * k)) * r
            deep = (0.03 + 0.05 * h(371.9 + 71.9 * k)) * r * (1.0 if h(419.2 + 23.3 * k) > 0.5 else -1.0)
            out = out + deep * np.exp(-(px * px * L * L + py * py * M * M) / (w * w))
            out = out + 0.012 * r * np.sin(x / L * (8.0 + 7.0 * h(91.3 + 37.9 * k)) + y / L * (14.0 * h(153.7 + 61.1 * k) - 7.0) + 6.28 * h(203.9 + 19.7 * k))
        return out * self.much

    def refine(self, b):
        """Corners where the bend needs them."""
        if not self.much:
            return b
        fine = min(self.L, self.M * 2.0) * 0.035 * max(self.much, 0.5) # off by less than this nobody sees
        ax = np.stack([self.l, self.m], 1)

        def coarse(p, o):
            a, c = (p - self.centre) @ ax, (o - self.centre) @ ax
            ha, hc = self.height(a[:, 0], a[:, 1]), self.height(c[:, 0], c[:, 1])
            off = np.zeros(len(a))
            for k in (0.25, 0.5, 0.75):
                z = a + (c - a) * k
                off = np.maximum(off, np.abs(self.height(z[:, 0], z[:, 1]) - ha - (hc - ha) * k))
            return off > fine
        return geo.refine(b, coarse, 3)

    def __call__(self, V):
        """Corners round the middle of the piece, bent."""
        q = V - self.centre
        return q + self.height(q @ self.l, q @ self.m)[:, None] * self.t


_pictures = {}


def load_picture(path):
    """The prop's picture as rgb 0..1, top row first."""
    if path not in _pictures:
        import bpy
        im = bpy.data.images.load(os.path.join(ROOT, path.replace("res://", "")))
        im.colorspace_settings.name = "Non-Color"
        w, h = im.size
        px = np.empty(w * h * 4, np.float32)
        im.pixels.foreach_get(px)
        _pictures[path] = px.reshape(h, w, 4)[::-1, :, :3]
        bpy.data.images.remove(im)
    return _pictures[path]


def shrink(im, n):
    h, w = im.shape[:2]
    a, b = h // n, w // n
    if a < 2 or b < 2:
        return im
    return im[:a * n, :b * n].reshape(n, a, n, b, 3).mean((1, 3))


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    work, want = argv[0], argv[1:]
    share = next(([int(x) for x in a[8:].split("/")] for a in want if a.startswith("--share=")), None) # 2/6 = the second of six
    want = [a for a in want if not a.startswith("--")]
    bad = 0
    for info in json.load(open(os.path.join(work, "props.json"))):
        if want and str(info["id"]) not in want and info["name"] not in want:
            continue
        if share and info["id"] % share[1] != share[0] % share[1]:
            continue
        t0 = time.time()
        try:
            p = Prop(info, work)
            p.run()
            leaks, skin = p.report()
            p.write(os.path.join(work, "%d.brk" % p.id))
            word = "" if not leaks and not p.thin and 0.985 < skin < 1.03 else "   <-- LOOK"
            print("[break] %3d %-18s %2d pieces %5d triangles, skin %.3f, open %d, thin %s, %.1f s%s" % (p.id, p.name, len(p.pieces), p.tris, skin, leaks, p.thin or 0, time.time() - t0, word), flush=True)
        except Exception:
            import traceback
            traceback.print_exc()
            print("[break] %3d %-18s FAILED" % (info["id"], info["name"]), flush=True)
            bad += 1
    if bad:
        sys.exit(1)


if __name__ == "__main__":
    main()
