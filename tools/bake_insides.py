"""What things look like inside (1.29.0): assets/breaks/insides.png, 4 x 4 pictures that each repeat without a seam. Colour, and in the alpha how rough it is.

    python tools/bake_insides.py     then: godot --headless --path . --import

The order is the one in tools/blender/break_props.py (WOOD = 1, BARE = 2 ...); picture 0 is empty (the prop's own skin). Most are multiplied by a
colour of the prop (plastic, china, rubber), so those are nearly white. Wood, cardboard and paper run along u.
"""
import os

import numpy as np
from PIL import Image

N = 256
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "breaks", "insides.png")
rng = np.random.default_rng(7)
V, U = np.meshgrid(np.arange(N) / N, np.arange(N) / N, indexing="ij")


def soft(fu, fv=None, sharp=2.0):
    """Noise that repeats, about -1..1: fu, fv = how many bumps along u and v."""
    fv = fv or fu
    w = np.fft.fft2(rng.normal(size=(N, N)))
    ku, kv = np.meshgrid(np.fft.fftfreq(N) * N, np.fft.fftfreq(N) * N)
    r = np.sqrt((ku / fu) ** 2 + (kv / fv) ** 2)
    out = np.fft.ifft2(w * np.exp(-np.abs(r - 1.0) ** sharp * 3.0)).real
    return out / (out.std() * 2.0)


def cells(count):
    """How far every place is from the nearest of `count` points, and from the second nearest (in cells)."""
    p = rng.random((count, 2))
    q = np.stack([U, V], -1).reshape(-1, 1, 2) - p
    q -= np.round(q)
    d = np.sort(np.sqrt((q ** 2).sum(-1)), axis=1) * np.sqrt(count)
    return d[:, 0].reshape(N, N), d[:, 1].reshape(N, N)


def mix(a, b, t):
    t = np.clip(t, 0, 1)[..., None]
    return np.array(a) * (1 - t) + np.array(b) * t


def wood():
    ring = V * 9 + 0.35 * soft(1, 3) + 0.06 * soft(2, 14)
    late = np.clip(1.0 - np.abs((ring % 1.0) - 0.82) * 7.0, 0, 1) ** 1.5
    fibre = soft(3, 70) * 0.5 + soft(2, 34) * 0.5
    c = mix([0.90, 0.75, 0.53], [0.70, 0.49, 0.28], late * 0.75 + 0.1 + fibre * 0.16)
    c *= (1 + 0.07 * soft(8, 90) + 0.05 * soft(3, 5))[..., None]
    pore = np.clip(soft(7, 80, 3) - 0.95, 0, 1) * 1.2
    return mix(c, [0.42, 0.27, 0.14], pore)[:, :], np.full((N, N), 0.86)


def mixpic(c, d, t):
    return c * (1 - np.clip(t, 0, 1)[..., None]) + np.array(d) * np.clip(t, 0, 1)[..., None]


def bare():
    s = soft(2, 90) * 0.6 + soft(1, 40) * 0.4
    v = 0.88 + 0.035 * s + 0.01 * soft(3) # (whole faces show it, not only edges: more than a faint brushing looks like stone)
    return np.stack([v * 0.99, v, v * 1.02], -1), 0.36 + 0.03 * s


def dull():
    """The inner side of sheet metal; its colour comes from the paint outside."""
    v = 0.93 + 0.018 * soft(2, 70) + 0.008 * soft(3)
    return np.stack([v, v, v * 1.01], -1), np.full((N, N), 0.46)


def foam():
    a, b = cells(2600)
    c, _ = cells(500)
    hole = np.clip(1.0 - a * 1.7, 0, 1) * 0.8 + np.clip(1.0 - c * 2.6, 0, 1) * 0.8
    v = 0.99 + 0.04 * soft(5) - 0.26 * np.clip(hole, 0, 1.1) + 0.05 * np.clip(b - a, 0, 1)
    return np.clip(v, 0, 1.05)[..., None] * np.array([0.97, 0.85, 0.55]), np.full((N, N), 0.96)


def fluff():
    s = np.abs(soft(9) + 0.5 * soft(20)) ** 0.7
    t = np.abs(soft(16, 30)) ** 0.8
    v = 0.98 - 0.2 * np.clip(0.75 - s, 0, 1) - 0.12 * np.clip(0.6 - t, 0, 1) + 0.02 * soft(80)
    return v[..., None] * np.array([1.0, 0.985, 0.95]), np.full((N, N), 1.0)


def china():
    v = 0.95 + 0.025 * soft(60) + 0.02 * soft(6)
    c = np.stack([v, v * 0.985, v * 0.955], -1)
    return mixpic(c, [0.6, 0.55, 0.48], np.clip(soft(70, 70, 4) - 1.25, 0, 1) * 0.8), np.full((N, N), 0.8)


def plastic():
    v = 0.93 + 0.03 * soft(3) + 0.02 * soft(50) + 0.05 * np.clip(soft(4, 18) - 0.5, 0, 1)
    return np.repeat(v[..., None], 3, 2), np.full((N, N), 0.52)


def card():
    wave = 0.5 + 0.5 * np.sin(V * 2 * np.pi * 14)
    v = 0.84 + 0.16 * wave + 0.06 * soft(30) + 0.04 * soft(4, 60)
    return np.clip(v, 0, 1.1)[..., None] * np.array([0.80, 0.62, 0.41]), np.full((N, N), 0.95)


def pages():
    line = rng.normal(size=N)
    line = np.repeat((line / 3)[:, None], N, 1)
    v = 0.92 + 0.09 * line + 0.05 * soft(2, 60) - 0.16 * (line < -0.42)
    return np.clip(v, 0, 1)[..., None] * np.array([1.0, 0.975, 0.91]), np.full((N, N), 0.95)


def soil():
    a, b = cells(420)
    lump = np.clip(1 - a * 1.2, 0, 1)
    v = 0.30 + 0.30 * lump + 0.07 * soft(50) + 0.05 * soft(6)
    c = v[..., None] * np.array([0.66, 0.46, 0.30])
    p = rng.random((26, 2))
    q = np.stack([U, V], -1)[:, :, None] - p
    q -= np.round(q)
    d = np.sqrt((q ** 2).sum(-1)).min(-1)
    return mixpic(c, [0.62, 0.58, 0.52], np.clip((0.013 - d) * 300, 0, 1)), np.full((N, N), 1.0)


def pulp():
    s = soft(26, 7) * 0.6 + soft(12) * 0.5
    v = 0.92 + 0.09 * s - 0.1 * np.clip(soft(34) - 0.9, 0, 1)
    return np.repeat(np.clip(v, 0, 1)[..., None], 3, 2), np.full((N, N), 0.38)


def crumb():
    a, _ = cells(1800)
    c, _ = cells(260)
    hole = np.clip(1.0 - a * 1.7, 0, 1) * 0.8 + np.clip(1.0 - c * 2.4, 0, 1)
    v = 0.99 - 0.17 * np.clip(hole, 0, 1.2) + 0.04 * soft(10)
    return np.clip(v, 0, 1)[..., None] * np.array([1.0, 0.95, 0.82]), np.full((N, N), 0.97)


def board():
    """A circuit board: lanes, pads, black chips, a few bright parts."""
    c = np.tile(np.array([0.05, 0.36, 0.17]), (N, N, 1)) * (1 + 0.06 * soft(30))[..., None]
    for _ in range(70):
        x, y, n = rng.integers(0, N, 3)
        n = 12 + n // 4
        col = np.array([0.16, 0.55, 0.28])
        for k in range(n):
            c[y % N:y % N + 2, (x + k) % N] = col
        for k in range(rng.integers(6, 40)):
            c[(y + k) % N, (x + n) % N] = col
    for _ in range(90):
        x, y = rng.integers(2, N - 4, 2)
        c[y:y + 3, x:x + 3] = [0.82, 0.72, 0.38]
    rough = np.full((N, N), 0.45)
    for _ in range(13):
        w, h = rng.integers(14, 48), rng.integers(12, 34)
        x, y = rng.integers(0, N - w), rng.integers(0, N - h)
        c[y - 2 if y > 2 else 0:y + h + 2, x:x + w:4] = [0.78, 0.78, 0.8]
        c[y:y + h, x:x + w] = [0.055, 0.055, 0.06]
        c[y + 2:y + 4, x + 3:x + w - 3] = [0.16, 0.16, 0.17]
    for _ in range(16):
        x, y = rng.integers(6, N - 14, 2)
        col = [[0.75, 0.16, 0.1], [0.9, 0.65, 0.12], [0.2, 0.35, 0.75], [0.82, 0.82, 0.84]][rng.integers(0, 4)]
        c[y:y + 5, x:x + 11] = col
    return c, rough


def rubber():
    v = 0.17 + 0.02 * soft(50) + 0.02 * soft(5) + 0.03 * np.clip(soft(60) - 0.9, 0, 1)
    return np.stack([v, v, v * 1.02], -1), np.full((N, N), 0.85)


def glass():
    v = 0.93 + 0.04 * soft(3, 12)
    return v[..., None] * np.array([0.80, 0.97, 0.92]), np.full((N, N), 0.08)


def main():
    sheet = np.zeros((N * 4, N * 4, 4))
    sheet[..., 3] = 1.0
    for i, f in enumerate([None, wood, bare, dull, foam, fluff, china, plastic, card, pages, soil, pulp, crumb, board, rubber, glass]):
        if f is None:
            continue
        c, r = f()
        y, x = i // 4 * N, i % 4 * N
        sheet[y:y + N, x:x + N, :3] = c
        sheet[y:y + N, x:x + N, 3] = r
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    Image.fromarray((np.clip(sheet, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(OUT, optimize=True)
    print("insides:", OUT, os.path.getsize(OUT) // 1024, "KB")


if __name__ == "__main__":
    main()
