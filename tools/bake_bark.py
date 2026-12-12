"""Draws the bark of the trees (1.23.0): assets/surfaces/bark.png, 512 x 1024, repeats both ways.

    python tools/bake_bark.py, then --import, python tools/fix_texture_imports.py, --import

Red = furrowed bark (broad-leaved trees and firs): ridges light, cracks dark. Green = birch: pale, with
thin dark lines lying across the stem and a few black scars. Blue = blotches (moss, weathering).
The tree's own colour is multiplied in (Foliage.TRUNK); the same two pictures are also how deep it is.
"""
import os

import numpy as np
from PIL import Image

W, H = 512, 1024
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "surfaces", "bark.png")
rng = np.random.default_rng(11)


def noise(nx, ny, octaves=4, fall=0.5):
    """Smooth noise 0..1 that repeats; nx, ny = waves across and down."""
    out = np.zeros((H, W))
    amp, total = 1.0, 0.0
    for o in range(octaves):
        gx, gy = nx << o, ny << o
        g = rng.random((gy, gx))
        x = np.arange(W) / W * gx
        y = np.arange(H) / H * gy
        x0, y0 = x.astype(int), y.astype(int)
        fx, fy = x - x0, y - y0
        fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
        a = g[np.ix_(y0 % gy, x0 % gx)]
        b = g[np.ix_(y0 % gy, (x0 + 1) % gx)]
        c = g[np.ix_((y0 + 1) % gy, x0 % gx)]
        d = g[np.ix_((y0 + 1) % gy, (x0 + 1) % gx)]
        fx, fy = fx[None, :], fy[:, None]
        out += amp * ((a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy)
        total += amp
        amp *= fall
    out /= total
    return (out - out.min()) / (out.max() - out.min())


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


yy, xx = np.mgrid[0:H, 0:W].astype(float)

# ---- furrowed: long plates, the cracks between them are where two plates are equally near
plates = 62
px, py = rng.random(plates) * W, rng.random(plates) * H
wx = xx + (noise(5, 8) - 0.5) * 70 + (noise(16, 30, 3) - 0.5) * 22
wy = yy + (noise(4, 6) - 0.5) * 120
near = np.full((H, W), 1e9)
second = np.full((H, W), 1e9)
own = np.zeros((H, W))
for k in range(plates):
    dx = np.abs((wx - px[k] + W / 2) % W - W / 2)
    dy = np.abs((wy - py[k] + H / 2) % H - H / 2)
    d = np.hypot(dx, dy * 0.2)
    closer = d < near
    second = np.where(closer, near, np.minimum(second, d))
    near = np.where(closer, d, near)
    own = np.where(closer, k * 0.37 % 1.0, own)
ridge = step(0.5, 13.0, second - near)
grain = noise(48, 9, 3)
oak = 0.16 + ridge * (0.48 + 0.2 * grain + 0.16 * own + 0.12 * (noise(60, 90, 2) - 0.5))
oak *= 0.86 + 0.28 * noise(3, 5)

# ---- birch
birch = 0.84 + 0.12 * noise(3, 7) + 0.05 * (noise(6, 170, 2) - 0.5) + 0.05 * (noise(90, 60, 2) - 0.5)
edge = (noise(30, 60, 3) - 0.5)
for k in range(150):  # breathing pores: thin dark lines across the stem
    cx, cy = rng.random() * W, rng.random() * H
    long, thick = rng.uniform(10, 62), rng.uniform(1.6, 4.2)
    dx = np.abs((xx - cx + W / 2) % W - W / 2) / long
    dy = np.abs((yy - cy + H / 2) % H - H / 2) / thick
    d = np.sqrt(dx ** 2 + dy ** 2) + edge * 0.7
    birch -= (1 - step(0.75, 1.15, d)) * rng.uniform(0.3, 0.62)
for k in range(5):  # scars where a branch was
    cx, cy = rng.random() * W, (k + rng.random() * 0.7) / 5 * H
    w, h = rng.uniform(40, 78), rng.uniform(9, 19)
    dx = np.abs((xx - cx + W / 2) % W - W / 2) / w
    dy = ((yy - cy + H / 2) % H - H / 2) / h
    d = dx + np.abs(dy + dx * 0.9) + edge * 1.1
    birch -= (1 - step(0.8, 1.1, d)) * 0.78
peel = noise(4, 44, 3)
birch -= 0.16 * step(0.62, 0.8, peel)
birch = np.clip(birch, 0.07, 1.0)

blot = noise(5, 9, 5, 0.6)
img = np.stack([np.clip(oak, 0, 1), birch, blot], -1)
Image.fromarray((img * 255).astype(np.uint8), "RGB").save(OUT)
print("bark.png", os.path.getsize(OUT) // 1024, "KB")
