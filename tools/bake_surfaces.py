"""Bakes the surface textures in assets/surfaces (1.22.0). Run: python tools/bake_surfaces.py
Each kind gives <kind>.png (RGB = detail that multiplies the surface colour, A = roughness) and
<kind>_n.png (normal map). Everything tiles. Our own work: no outside images.
After changing one, run Godot once with --import then python tools/fix_texture_imports.py, then --import again."""
import os
import sys
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "surfaces")
rng = np.random.default_rng(1234)


def noise(n, beta=2.0, lo=1, hi=None, ax=1.0, ay=1.0):
    """Tiling noise, mean 0, std 1. beta = how soft, lo/hi = frequencies kept, ax/ay = stretch."""
    f = np.fft.fft2(rng.standard_normal((n, n)))
    fy = np.fft.fftfreq(n, 1.0 / n)[:, None] * ay
    fx = np.fft.fftfreq(n, 1.0 / n)[None, :] * ax
    r = np.sqrt(fx * fx + fy * fy)
    k = np.where(r >= lo, 1.0 / np.maximum(r, 1e-6) ** (beta / 2.0), 0.0)
    if hi:
        k *= np.exp(-(r / hi) ** 4)
    k[0, 0] = 0.0
    out = np.real(np.fft.ifft2(f * k))
    return (out - out.mean()) / (out.std() + 1e-9)


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def grid(n):
    c = (np.arange(n) + 0.5) / n
    return np.meshgrid(c, c)


def tone(v):
    return np.repeat(v[:, :, None], 3, axis=2)


def save(name, rgb, rough, height, bump):
    """height in texture widths x bump; normal from wrapped differences."""
    n = rough.shape[0]
    a = np.dstack([np.clip(rgb, 0, 1), np.clip(rough, 0.04, 1)])
    Image.fromarray((a * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(OUT, name + ".png"), optimize=True)
    if name == "checker":  # used as a multiply layer, where alpha must be solid
        Image.fromarray((np.clip(rgb, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB").save(os.path.join(OUT, name + "_rgb.png"), optimize=True)
    h = height * bump
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5
    nz = 1.0 / np.sqrt(dx * dx + dy * dy + 1.0)
    nm = np.dstack([-dx * nz, dy * nz, nz]) * 0.5 + 0.5
    Image.fromarray((nm * 255 + 0.5).astype(np.uint8), "RGB").save(os.path.join(OUT, name + "_n.png"), optimize=True)
    print(name, n, "mean %.2f rough %.2f" % (rgb.mean(), rough.mean()))


def cells(n, cols, rows, shift=0.0, gap=0.03, bevel=0.05):
    """Bricks or tiles: id grid, distance-to-edge mask (0 in the joint, 1 on the face), local coords."""
    u, v = grid(n)
    ry = v * rows
    iy = np.floor(ry).astype(int)
    rx = u * cols + (iy % 2) * shift
    ix = np.floor(rx).astype(int) % cols
    fx, fy = rx - np.floor(rx), ry - np.floor(ry)
    aspect = rows / cols  # joints equally wide both ways, measured in cell heights
    ex = np.minimum(fx, 1 - fx) * aspect
    ey = np.minimum(fy, 1 - fy)
    e = np.minimum(ex, ey)
    face = step(gap, gap + bevel, e)
    ident = iy * 977 + ix * 131
    return ident, face, fx, fy


def per(ident, salt, lo, hi):
    h = np.sin(ident * 12.9898 + salt * 78.233) * 43758.5453
    return lo + (h - np.floor(h)) * (hi - lo)


def concrete():
    n = 1024
    big = noise(n, 2.6, 1, 12)
    fine = noise(n, 1.2, 40)
    pores = step(2.3, 3.0, noise(n, 0.6, 60, 260))
    stain = step(0.4, 2.0, noise(n, 2.4, 2, 20))
    v = 0.84 + big * 0.02 + fine * 0.022 - pores * 0.22 - stain * 0.05
    save("concrete", tone(v) * (1 + np.dstack([big * 0.006, big * 0, big * -0.008])), 0.86 + fine * 0.04 - stain * 0.1, big * 0.6 + fine * 0.35 - pores * 2.5, 0.9)


def plaster():
    n = 1024
    peel = noise(n, 1.0, 45, 130)
    roll = noise(n, 2.4, 1, 10)
    trowel = noise(n, 1.8, 6, 60, 0.35, 1.0)
    v = 0.9 + roll * 0.016 + peel * 0.012 + trowel * 0.012
    save("plaster", tone(v), 0.9 + peel * 0.02, peel * 0.7 + trowel * 0.8, 0.75)


def ceiling():
    """Flat and matte, with the pinholes of ceiling board: nothing for a lamp to streak across."""
    n = 1024
    holes = step(2.5, 3.1, noise(n, 0.4, 90, 300))
    fine = noise(n, 1.0, 80, 350)
    val = 0.95 + noise(n, 2.6, 1, 6) * 0.004 + fine * 0.006 - holes * 0.1
    save("ceiling", tone(val), np.full((n, n), 0.97), fine * 0.12 - holes * 1.0, 0.6)


def planks(name, rows, n, gap, warm, gloss, vertical=False, flat=False):
    u, v = grid(n)
    ry = v * rows
    row = np.floor(ry).astype(int)
    fy = ry - row
    off = per(row, 3, 0, 1)
    lens = 2
    lx = (u + off) * lens
    ix = np.floor(lx).astype(int) % lens
    fx = lx - np.floor(lx)
    ident = row * 53 + ix * 7
    e = np.minimum(np.minimum(fy, 1 - fy), np.minimum(fx, 1 - fx) * rows / lens)
    if flat:
        e = np.minimum(fy, 1 - fy)
    seam = step(0.0, gap, e)
    # grain: noise stretched along the board, shifted per board so no two match
    g = noise(n, 1.5, 4, 300, 1.0, 0.06) * 0.6 + noise(n, 1.1, 30, 400, 1.0, 0.05) * 0.4
    sy = (per(ident, 9, 0, n)).astype(int)
    yy, xx = np.mgrid[0:n, 0:n]
    g = g[(yy + sy) % n, (xx + sy * 3) % n]
    wave = noise(n, 2.6, 2, 14, 1.0, 0.35)[(yy + sy) % n, (xx + sy * 5) % n]
    rings = np.sin((fy * 3.0 + wave * 0.9 + per(ident, 2, 0, 6)) * 6.283) * 0.5
    shade = per(ident, 5, 0.8, 0.98)
    val = shade + g * 0.035 + rings * 0.028
    hue = per(ident, 8, -1, 1)
    rgb = np.dstack([val * (1 + warm * 0.03 * hue), val, val * (1 - warm * 0.045 * hue)])
    rgb *= (0.36 + 0.64 * seam)[:, :, None]
    rough = np.where(seam > 0.5, gloss + g * 0.04 + per(ident, 4, -0.05, 0.05), 0.95)
    h = seam * 5.0 + g * 0.35 + per(ident, 6, 0, 0.6) * seam
    if vertical:
        rgb, rough, h = rgb.transpose(1, 0, 2), rough.T, h.T
    save(name, rgb, rough, h, 0.8)


def wood(name="wood"):
    n = 1024
    u, v = grid(n)
    g = noise(n, 1.7, 2, 200, 1.0, 0.025)  # long fibres: short ones read as leather
    fine = noise(n, 1.0, 12, 300, 1.0, 0.018)
    wave = noise(n, 2.8, 1, 8, 1.0, 0.4)
    rings = np.sin((v * 9 + wave * 1.1) * 6.283)
    val = 0.87 + g * 0.032 + fine * 0.018 + rings * 0.03
    rgb, rough, h = np.dstack([val * 1.01, val, val * (0.985 - rings * 0.01)]), 0.62 - rings * 0.04 + g * 0.02, g * 0.45 + fine * 0.3 + rings * 0.3
    if name == "wood_up":  # the same board stood on its end
        rgb, rough, h = rgb.transpose(1, 0, 2), rough.T, h.T
    save(name, rgb, rough, h, 0.8)


def tile(name, cols, rows, gloss, gap=0.018, tone_var=0.07, n=1024, shift=0.0, grout=0.5, dome=0.0):
    ident, face, fx, fy = cells(n, cols, rows, shift, gap, gap * 0.9)
    cloud = noise(n, 2.2, 3, 40)
    speck = noise(n, 0.5, 60)
    v = per(ident, 1, 0.95 - tone_var, 0.95 + tone_var * 0.4) + cloud * 0.012 + speck * 0.006
    g = grout + noise(n, 1.0, 20) * 0.03
    val = g * (1 - face) + v * face
    rough = 0.92 * (1 - face) + (gloss + cloud * 0.035) * face
    tilt = (fx - 0.5) * per(ident, 7, -1, 1) + (fy - 0.5) * per(ident, 8, -1, 1) # tiles are never laid dead flat
    wobble = noise(n, 2.4, 3, 16) * dome
    save(name, tone(val), rough, face * 5.0 + tilt * 1.4 * face + wobble + speck * 0.05, 0.9)


def vinyl():
    n = 1024
    ident, face, fx, fy = cells(n, 4, 4, 0, 0.006, 0.008)
    chips = noise(n, 0.7, 50, 200)
    c2 = noise(n, 0.7, 50, 200)
    v = 0.9 + per(ident, 1, -0.02, 0.02) + step(1.3, 1.5, chips) * 0.07 - step(1.4, 1.6, c2) * 0.13 + noise(n, 2.2, 2, 20) * 0.01
    wear = noise(n, 2.4, 1, 14)
    save("vinyl", tone(v * (0.72 + 0.28 * face)), 0.5 + wear * 0.06 + (1 - face) * 0.3, face * 2.0 + noise(n, 2.2, 3, 18) * 0.5, 0.7)


def carpet():
    n = 1024
    u, v = grid(n)
    k = 72
    loops = np.sin(u * k * 6.283) * np.sin(v * k * 6.283)
    warp = noise(n, 1.4, 20, 200)
    h = loops * 0.6 + warp * 0.7
    fleck = step(1.5, 1.9, noise(n, 0.7, 60, 180))
    val = 0.85 + h * 0.045 + noise(n, 2.4, 3, 20) * 0.007 + fleck * 0.08
    save("carpet", tone(val), np.full((n, n), 0.97), h * 1.6, 1.0)


def fabric():
    n = 512
    u, v = grid(n)
    k = 48
    a = np.sin(u * k * 6.283)
    b = np.sin(v * k * 6.283)
    over = np.where(np.sin(u * k * 3.1416) * np.sin(v * k * 3.1416) > 0, np.abs(a), np.abs(b))
    h = over + noise(n, 1.0, 30) * 0.3
    val = 0.86 + (over - 0.6) * 0.09 + noise(n, 2.0, 2, 12) * 0.02
    save("fabric", tone(val), np.full((n, n), 0.95), h * 1.3, 1.0)


def strokes(n, count, length, width, seed):
    """Random short blades, tiling: returns a height field."""
    r = np.random.default_rng(seed)
    out = np.zeros((n, n))
    for _ in range(count):
        x, y = r.uniform(0, n, 2)
        a = r.uniform(0, 6.283)
        lv = r.uniform(0.4, 1.0)
        m = int(length * r.uniform(0.6, 1.2))
        t = np.arange(m)
        bend = r.uniform(-0.015, 0.015)
        xs = x + np.cos(a + bend * t) * t
        ys = y + np.sin(a + bend * t) * t
        for w in range(width):
            px = (xs + w * -np.sin(a)).astype(int) % n
            py = (ys + w * np.cos(a)).astype(int) % n
            out[py, px] = np.maximum(out[py, px], lv * (0.5 + 0.5 * t / m))
    return out


def grass():
    n = 1024
    b = strokes(n, 60000, 16, 2, 5)
    patch = noise(n, 2.4, 1, 8)
    mid = noise(n, 1.8, 5, 50)
    val = 0.66 + b * 0.3 + patch * 0.035 + mid * 0.03
    dry = step(0.7, 2.2, patch + mid * 0.4)
    rgb = np.dstack([val * (1 + dry * 0.05), val, val * (0.95 - dry * 0.03)])
    save("grass", rgb, np.full((n, n), 0.97), b * 2.4 + mid * 0.4, 1.0)


def asphalt():
    n = 1024
    st = noise(n, 0.4, 70, 230)
    big = noise(n, 2.5, 1, 10)
    stones = step(0.7, 1.4, st)
    dark = step(0.9, 1.6, -st)
    crack = step(0.05, 0.0, np.abs(noise(n, 2.6, 2, 24))) * step(0.5, 1.4, noise(n, 2.4, 1, 6))
    val = 0.76 + stones * 0.13 - dark * 0.14 + big * 0.03 - crack * 0.3
    save("asphalt", tone(val), 0.9 - stones * 0.14 + crack * 0.05, stones * 1.3 - dark * 0.8 - crack * 3.0, 1.0)


def metal():
    n = 512
    br = noise(n, 0.9, 8, 200, 0.03, 1.0)
    cl = noise(n, 2.4, 1, 10)
    scr = step(2.6, 3.2, noise(n, 0.6, 20, 200, 0.06, 1.0))
    val = 0.88 + br * 0.03 + cl * 0.02 + scr * 0.08
    save("metal", tone(val), 0.34 + br * 0.05 + cl * 0.05 + scr * 0.1, br * 0.3 - scr * 0.6, 0.8)


def painted_metal():
    n = 512
    peel = noise(n, 1.2, 60, 160)
    cl = noise(n, 2.4, 1, 8) * 0.4
    scr = step(3.0, 3.5, noise(n, 0.7, 20, 200, 0.12, 1.0))
    save("painted_metal", tone(0.95 + cl * 0.012 - scr * 0.2), 0.42 + cl * 0.05 + scr * 0.25, peel * 0.5 - scr, 0.6)


def painted():
    n = 512
    br = noise(n, 1.4, 10, 160, 0.2, 1.0)
    cl = noise(n, 2.4, 1, 8)
    save("painted", tone(0.95 + cl * 0.012 + br * 0.008), 0.7 + cl * 0.015 + br * 0.02, br * 0.6, 0.6)


def dirt():
    n = 1024
    big = noise(n, 2.2, 2, 30)
    fine = noise(n, 1.0, 40)
    peb = step(1.7, 2.3, noise(n, 1.0, 24, 80))
    val = 0.8 + big * 0.05 + fine * 0.035 + peb * 0.1
    save("dirt", np.dstack([val * 1.01, val, val * 0.97]), 0.97 - peb * 0.12, big * 1.4 + fine * 0.6 + peb * 3.0, 1.0)


def brick():
    n = 1024
    ident, face, fx, fy = cells(n, 4, 12, 0.5, 0.055, 0.07)
    rough_n = noise(n, 1.4, 15, 260)
    pit = step(1.9, 2.6, noise(n, 0.9, 30, 120))
    v = per(ident, 1, 0.72, 1.0) + rough_n * 0.035 - pit * 0.12
    hue = per(ident, 4, -1, 1)
    b = np.dstack([v * (1 + 0.05 * hue), v * (1 - 0.02 * hue), v * (1 - 0.07 * hue)])
    m = 0.86 + noise(n, 1.0, 30) * 0.04
    mortar = np.dstack([m * 0.92, m * 1.0, m * 1.04])
    f = face[:, :, None]
    save("brick", mortar * (1 - f) + b * f, 0.93 - face * 0.05, face * 6.0 + rough_n * 0.7 * face - pit * 1.5 + noise(n, 1.0, 40) * 0.3, 0.9)


def block():
    n = 1024
    ident, face, fx, fy = cells(n, 3, 6, 0.5, 0.02, 0.045)
    pore = noise(n, 0.9, 40, 200)
    pits = step(1.6, 2.4, pore)
    v = 0.93 + per(ident, 1, -0.02, 0.02) - pits * 0.07 + noise(n, 2.4, 1, 10) * 0.012
    save("block", tone(v * (0.8 + 0.2 * face)), 0.66 + pits * 0.2, face * 6.0 - pits * 1.8 + pore * 0.25, 0.9)


def paper_stripe():
    n = 1024
    u, v = grid(n)
    s = u * 12
    f = s - np.floor(s)
    wide = step(0.0, 0.02, f) * step(0.56, 0.54, f)
    pin = step(0.74, 0.75, f) * step(0.80, 0.79, f)
    fib = noise(n, 1.0, 60, 300, 0.6, 1.0)
    val = 0.9 + wide * 0.08 - pin * 0.2 + fib * 0.006
    save("paper_stripe", np.dstack([val, val - pin * 0.02, val - wide * 0.012]), 0.78 - wide * 0.16 + fib * 0.02, fib * 0.3 + wide * 0.5, 0.5)


def paper_leaf():
    n = 1024
    u, v = grid(n)
    m = np.zeros((n, n))
    cols, rows = 4, 4
    for shift in (0, 1):  # half-drop repeat: a sprig in each cell and one between every four
        px = (u * cols + shift * 0.5) % 1.0 - 0.5
        py = (v * rows + shift * 0.5) % 1.0 - 0.5
        m = np.maximum(m, step(0.012, 0.006, np.abs(px)) * step(0.36, 0.34, np.abs(py + 0.02)))
        for i, y0 in enumerate([-0.2, -0.08, 0.04, 0.16]):
            for side in (-1, 1):
                c, s = np.cos(0.7 * side), np.sin(0.7 * side)
                qx = px - side * 0.095 * (1 - i * 0.12)
                qy = py - (y0 + 0.0)
                a = qx * c + qy * s
                b = -qx * s + qy * c
                r = (a / (0.085 - i * 0.008)) ** 2 + (b / (0.03 - i * 0.002)) ** 2
                m = np.maximum(m, step(1.0, 0.8, r) * (1 - 0.6 * step(0.004, 0.001, np.abs(b))))
        r = np.hypot(px, py + 0.36)
        m = np.maximum(m, step(0.04, 0.034, r) * 0.9)
    fib = noise(n, 1.0, 60, 300, 0.6, 1.0)
    val = 0.95 - m * 0.2 + fib * 0.006
    save("paper_leaf", np.dstack([val, val + m * 0.02, val - m * 0.01]), 0.8 - m * 0.2 + fib * 0.02, fib * 0.3 + m * 0.6, 0.5)


def grime():
    """Dirt along the foot of a wall: A = how dirty. Wraps sideways only (top = at the wall)."""
    n = 512
    u, v = grid(n)
    a = np.clip(1 - v * 1.05, 0, 1) ** 1.7
    blot = noise(n, 2.0, 3, 60) * 0.35 + noise(n, 1.2, 20) * 0.15
    streak = noise(n, 1.6, 4, 60, 1.0, 0.2) * 0.2
    al = np.clip(a * (0.62 + blot + streak), 0, 1) * step(1.0, 0.8, v)
    img = np.dstack([np.full((n, n), 0.16), np.full((n, n), 0.14), np.full((n, n), 0.11), al])
    Image.fromarray((img * 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, "grime.png"), optimize=True)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    jobs = {"concrete": concrete, "plaster": plaster, "wood_floor": lambda: planks("wood_floor", 14, 1024, 0.05, 0.55, 0.46),
            "boards": lambda: planks("boards", 10, 1024, 0.07, 0.5, 0.55, True, True), "wood": wood,
            "wood_up": lambda: wood("wood_up"), "ceiling": ceiling,
            "tile": lambda: tile("tile", 8, 8, 0.24, 0.022, 0.07, 1024, 0.0, 0.5, 0.6),
            "metro": lambda: tile("metro", 6, 12, 0.16, 0.035, 0.05, 1024, 0.5, 0.74, 1.4),
            "checker": lambda: tile("checker", 2, 2, 0.24, 0.016, 0.05, 512, 0.0, 0.5, 0.25),
            "vinyl": vinyl, "carpet": carpet, "fabric": fabric, "grass": grass, "asphalt": asphalt, "metal": metal,
            "painted_metal": painted_metal, "painted": painted, "dirt": dirt, "brick": brick, "block": block,
            "paper_stripe": paper_stripe, "paper_leaf": paper_leaf, "grime": grime}
    for k in (sys.argv[1:] or list(jobs)):
        rng = np.random.default_rng(1234 + sum(map(ord, k.removesuffix("_up"))))
        jobs[k]()
