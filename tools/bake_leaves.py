"""Draws the leaf sheet for the trees, bushes and hedges (1.23.0): assets/surfaces/leaves.png.

    python tools/bake_leaves.py, then --import, python tools/fix_texture_imports.py, --import

Four tiles, 512 px each, cut out with alpha:
    0 broad leaves (oak-like)   1 small pointed leaves on hanging twigs (birch)
    2 a fir branch, stem at the bottom edge   3 tiny round leaves (box: bushes and hedges)
The colour is only light and dark (the tree's own green is multiplied in, see Foliage); transparent
pixels carry the average leaf colour so nothing dark bleeds in at the edges when the picture shrinks.
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw

N = 512
K = 4  # drawn four times as large, then shrunk
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "surfaces", "leaves.png")


def tint(v, warm=0.0):
    """v = brightness 0..1.2; warm > 0 pushes towards yellow."""
    return (int(min(255, 205 * v * (1 + 0.16 * warm))), int(min(255, 214 * v)), int(min(255, 190 * v * (1 - 0.35 * warm))), 255)


def leaf(d, x, y, a, length, width, v, warm=0.0, lobes=0):
    """One leaf from its foot (x, y) in direction a: two halves, one a little lighter, and a pale rib."""
    ca, sa = math.cos(a), math.sin(a)

    def at(t, s):
        return (x + ca * t * length - sa * s * width, y + sa * t * length + ca * s * width)

    n = 18
    halves = []
    for side in (-1, 1):
        pts = [at(0, 0)]
        for i in range(1, n):
            t = i / n
            w = math.sin(math.pi * t ** 0.8) ** 0.8 * 0.5
            if lobes:
                w *= 0.78 + 0.22 * abs(math.cos(t * math.pi * lobes))
            pts.append(at(t, side * w))
        pts.append(at(1, 0))
        halves.append(pts)
    d.polygon(halves[0], fill=tint(v * 0.88, warm))
    d.polygon(halves[1], fill=tint(v * 1.06, warm))
    rib = max(1, int(width * 0.05))
    d.line([at(0, 0), at(0.92, 0)], fill=tint(v * 1.22, warm + 0.2), width=rib)
    for t in (0.25, 0.42, 0.58, 0.72):
        for side in (-1, 1):
            d.line([at(t, 0), at(t + 0.14, side * 0.3)], fill=tint(v * 1.12, warm), width=max(1, rib // 2))


def twig(d, p, q, w):
    d.line([p, q], fill=(120, 104, 84, 255), width=int(w))


def broad(r, size, count, lobes, shape, spread):
    """Leaves in layers, the back ones dark: a loose round bunch."""
    im = Image.new("RGBA", (N * K, N * K), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = N * K / 2
    for i in range(7):
        a = r.uniform(0, math.tau)
        twig(d, (c, c), (c + math.cos(a) * c * 0.7, c + math.sin(a) * c * 0.7), N * K * 0.008)
    for i in range(count):
        f = i / count  # 0 = at the back
        a = r.uniform(0, math.tau)
        far = math.sqrt(r.random()) * c * spread * (1.0 - 0.18 * f)
        x, y = c + math.cos(a) * far, c + math.sin(a) * far
        way = r.uniform(0, math.tau) if far < c * 0.4 else a + r.gauss(0, 0.8)
        s = size * K * r.uniform(0.78, 1.15)
        room = c * 0.985 - math.hypot(x + math.cos(way) * s - c, y + math.sin(way) * s - c)
        if room < 0:
            s = max(s + room, s * 0.45)
        leaf(d, x, y, way, s, s * shape, 0.5 + 0.5 * f ** 0.8 + r.uniform(-0.07, 0.07), r.uniform(-0.1, 0.5) * (0.4 + f), lobes)
    return im


def birch(r):
    im = Image.new("RGBA", (N * K, N * K), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    w = N * K
    for j in range(26):  # twigs that hang from the upper half
        f = j / 26
        x, y = w * r.uniform(0.16, 0.84), w * r.uniform(0.04, 0.46)
        a = math.pi / 2 + (x / w - 0.5) * -0.5 + r.gauss(0, 0.22)
        length = w * r.uniform(0.36, 0.58)
        bend = r.uniform(-0.25, 0.25)
        prev = (x, y)
        steps = 11
        for i in range(steps):
            t = i / steps
            q = (prev[0] + math.cos(a + bend * t) * length / steps, prev[1] + math.sin(a + bend * t) * length / steps)
            if not (w * 0.06 < q[0] < w * 0.94 and q[1] < w * 0.92):
                break
            twig(d, prev, q, w * 0.004)
            for side in (-1, 1):
                way = a + side * r.uniform(0.5, 1.0)
                s = w * r.uniform(0.05, 0.074)
                leaf(d, q[0], q[1], way, s, s * 0.74, 0.5 + 0.5 * f + r.uniform(-0.08, 0.08), r.uniform(0, 0.6), 0)
            prev = q
    return im


def fir(r):
    im = Image.new("RGBA", (N * K, N * K), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    w = N * K

    def spray(x, y, a, length, v):
        steps = int(length / (w * 0.0085))
        for i in range(steps):
            t = i / steps
            px, py = x + math.cos(a) * length * t, y + math.sin(a) * length * t
            for side in (-1, 1):
                way = a + side * r.uniform(0.6, 0.95)
                s = w * 0.05 * (1.0 - 0.45 * t) * r.uniform(0.8, 1.15)
                d.line([(px, py), (px + math.cos(way) * s, py + math.sin(way) * s)],
                       fill=tint(v * r.uniform(0.75, 1.15), 0.05), width=int(w * 0.0062))
        twig(d, (x, y), (x + math.cos(a) * length * 0.9, y + math.sin(a) * length * 0.9), w * 0.005)

    stem = [(w * 0.5, w * (0.99 - 0.93 * t / 16)) for t in range(17)]
    for layer in range(2):  # side sprays, the lower layer darker
        for i in range(1, 16):
            t = i / 16
            x, y = stem[i]
            for side in (-1, 1):
                reach = w * 0.5 * (1.02 - t) ** 0.72 * min(1.0, 0.35 + t * 3.2) * r.uniform(0.82, 1.0)
                a = -math.pi / 2 + side * r.uniform(0.82, 1.08)
                reach = min(reach, (w * 0.49) / abs(math.cos(a)) if abs(math.cos(a)) > 0.01 else reach, (y - w * 0.02) / max(0.01, -math.sin(a)))
                spray(x, y, a, reach, 0.62 if layer == 0 else 0.96)
    spray(w * 0.5, w * 0.99, -math.pi / 2, w * 0.93, 1.0)
    return im


def around(x):
    """Sum of every pixel's 3 x 3 neighbourhood."""
    p = np.pad(x, ((1, 1), (1, 1), (0, 0)))
    return sum(p[i:i + N, j:j + N] for i in range(3) for j in range(3))


def finish(im):
    im = im.resize((N, N), Image.LANCZOS)
    a = np.asarray(im).astype(np.float32)
    alpha = a[..., 3:] / 255.0
    solid = a[..., :3][alpha[..., 0] > 0.9]
    mean = solid.mean(0)
    rgb = a[..., :3]
    # spread the colours outwards a few pixels, then the average
    keep = alpha[..., 0] > 0.5
    fill = np.where(keep[..., None], rgb, 0.0)
    weight = keep.astype(np.float32)
    for _ in range(6):
        f, w = around(fill), around(weight[..., None])[..., 0]
        grow = (weight < 0.5) & (w > 0.01)
        fill[grow] = f[grow] / w[grow][:, None]
        weight[grow] = 1.0
    rgb = np.where(weight[..., None] > 0.5, fill, mean)
    print("   covered %.0f%%" % (100 * float((alpha > 0.5).mean())))
    return Image.fromarray(np.concatenate([rgb, alpha * 255.0], 2).clip(0, 255).astype(np.uint8), "RGBA")


def main():
    r = random.Random(5)
    tiles = [broad(r, 88, 250, 3, 0.56, 0.9), birch(r), fir(r), broad(r, 46, 640, 0, 0.66, 0.92)]
    sheet = Image.new("RGBA", (N * 2, N * 2))
    for i, t in enumerate(tiles):
        sheet.paste(finish(t), ((i % 2) * N, (i // 2) * N))
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    sheet.save(OUT, optimize=True)
    print("leaves.png", os.path.getsize(OUT) // 1024, "KB")


if __name__ == "__main__":
    main()
