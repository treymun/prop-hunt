"""Draws each map's signs, posters, murals, cloth and floor pictures (1.25.0): assets/art/flavor_<map>.png, and
scripts/flavor_sheet.gd with where each piece is on its sheet and how big it is in the game.
  python tools/flavor/bake_flavor.py [maps...]     (needs Chrome or Edge, which draws the SVG)
Then --import, python tools/fix_texture_imports.py, --import again. Where the pieces hang: scripts/flavor_lists.gd."""
import importlib
import json
import os
import re
import subprocess
import sys
import tempfile

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit  # noqa: E402

SIZE = 4096
PAD = 10  # empty pixels round each piece, filled with its edge colour so that nothing bleeds in from next door
BROWSERS = ["C:/Program Files/Google/Chrome/Application/chrome.exe", "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe"]
CACHE = os.path.join(tempfile.gettempdir(), "prophunt_flavor")


def pack(items, px_scale):
    """Shelves, tallest first. Returns the height used."""
    x = y = shelf = 0
    for it in sorted(items, key=lambda i: (-round(i.h * i.px), i.name)):
        it.pw, it.ph = max(8, round(it.w * it.px * px_scale / 4) * 4), max(8, round(it.h * it.px * px_scale / 4) * 4)
        w, h = it.pw + PAD * 2, it.ph + PAD * 2
        if x + w > SIZE:
            x, y, shelf = 0, y + shelf, 0
        it.x, it.y0 = x + PAD, y + PAD
        x += w
        shelf = max(shelf, h)
    return y + shelf


def bake(m):
    kit.SHEET.clear()
    importlib.import_module("m%d" % m).draw()
    items = list(kit.SHEET)
    names = [i.name for i in items]
    assert len(names) == len(set(names)), "two pieces of map %d share a name: %s" % (m, [n for n in names if names.count(n) > 1])
    k = 1.0
    while pack(items, k) > SIZE:
        k *= 0.97
    used = pack(items, k)
    faces = "".join("@font-face{font-family:'%s';src:url('file:///%s')}" % (n, p.replace("\\", "/")) for n, p in kit.FONTS.items())
    body = "".join('<svg style="position:absolute;left:%dpx;top:%dpx" width="%d" height="%d" viewBox="0 0 %s %s" preserveAspectRatio="none">%s</svg>' % (
        i.x, i.y0, i.pw, i.ph, i.w * 100, i.h * 100, i.body) for i in items)
    page = "<!doctype html><meta charset=utf8><style>%s*{margin:0}body{width:%dpx;height:%dpx;overflow:hidden;background:transparent}</style><svg width=0 height=0 style='position:absolute'>%s</svg>%s" % (
        faces, SIZE, SIZE, kit.DEFS, body)
    os.makedirs(CACHE, exist_ok=True)
    src, out = os.path.join(CACHE, "m%d.html" % m), os.path.join(CACHE, "m%d.png" % m)
    open(src, "w", encoding="utf8").write(page)
    if os.path.exists(out):
        os.remove(out)
    exe = next(b for b in BROWSERS if os.path.exists(b))
    subprocess.run([exe, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1", "--allow-file-access-from-files",
                    "--no-first-run", "--user-data-dir=" + os.path.join(CACHE, "profile"), "--default-background-color=00000000", "--virtual-time-budget=20000",
                    "--window-size=%d,%d" % (SIZE, SIZE), "--screenshot=" + out, "file:///" + src.replace("\\", "/")],
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=600)
    im = Image.open(out).convert("RGBA")
    assert im.size == (SIZE, SIZE), im.size
    for i in items:
        if i.alpha:
            continue
        x0, y0, x1, y1 = i.x, i.y0, i.x + i.pw, i.y0 + i.ph  # a solid piece: its edges run on into the gap
        im.paste(im.crop((x0, y0, x1, y1)).convert("RGB").convert("RGBA"), (x0, y0))
        im.paste(im.crop((x0, y0, x0 + 1, y1)).resize((PAD, i.ph)), (x0 - PAD, y0))
        im.paste(im.crop((x1 - 1, y0, x1, y1)).resize((PAD, i.ph)), (x1, y0))
        im.paste(im.crop((x0 - PAD, y0, x1 + PAD, y0 + 1)).resize((i.pw + PAD * 2, PAD)), (x0 - PAD, y0 - PAD))
        im.paste(im.crop((x0 - PAD, y1 - 1, x1 + PAD, y1)).resize((i.pw + PAD * 2, PAD)), (x0 - PAD, y1))
    im.save(os.path.join(kit.ROOT, "assets", "art", "flavor_%d.png" % m))
    print("map %d: %d pieces, %d of %d rows, drawn at %d%%" % (m, len(items), used, SIZE, k * 100))
    return {i.name: [i.x, i.y0, i.pw, i.ph, i.w, i.h, i.kind, round(i.y, 3), i.frame, i.glow, 1 if i.alpha else 0] for i in items}


def main():
    path = os.path.join(kit.ROOT, "scripts", "flavor_sheet.gd")
    table = {}
    if os.path.exists(path):
        for m, row in re.findall(r"^\t(\d): (\{.*\}),$", open(path, encoding="utf8").read(), re.M):
            table[int(m)] = json.loads(row)
    for m in [int(a) for a in sys.argv[1:]] or range(6):
        table[m] = bake(m)
    out = ["class_name FlavorSheet", "## Written by tools/flavor/bake_flavor.py: do not edit. Where each piece is on assets/art/flavor_<map>.png.",
           "## name: [x, y, width, height (pixels), width, height (metres), kind, middle height or 0, frame, glow, see-through?]",
           "const SIZE := %.1f" % SIZE, "const PIECES := {"]
    for m in sorted(table):
        out.append("\t%d: %s," % (m, json.dumps(table[m])))
    open(path, "w", encoding="utf8", newline="\n").write("\n".join(out + ["}", ""]))


if __name__ == "__main__":
    main()
