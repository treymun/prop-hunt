"""Cleans the textures inside the gun models (1.26.0), in place. Plain python with numpy and Pillow, no Blender:

    python tools/blender/gun_steel.py [ak47 shotgun sniper ...]

- Bare steel came out of the generator nearly white: it looked like paint blots on the rivets and round the
  sights. Bright grey is pressed down to light steel; wood and dark metal stay as they are.
- The gaps between the pieces of the texture were black, which bled through the seams as dotted dark lines.
  They are filled with the colour of what lies next to them (the same for the bumps and the roughness).
Run it once on a fresh model (a second run changes next to nothing), then open the project so Godot imports it.
"""
import io
import json
import os
import struct
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
GUNS = os.path.join(HERE, "..", "..", "assets", "guns")
SHINY = ("magnum", "raygun", "coil", "cryo", "tide")  # (1.33.0: the wonder weapons too: brass, and white enamel)  # nickel and brass are meant to be bright
KNEE, SLOPE = 0.38, 0.22  # brightness from which steel is pressed down, and how much of the rest is left


def fill(a, known):
    """Pixels that are not known take the colour of the known ones around them (pull up, push down)."""
    if min(known.shape) <= 1 or known.all():
        return a
    h, w = known.shape[0] // 2, known.shape[1] // 2
    k = known.astype(np.float32).reshape(h, 2, w, 2)
    n = k.sum((1, 3))
    small = (a.reshape(h, 2, w, 2, -1) * k[..., None]).sum((1, 3)) / np.maximum(n, 1.0)[..., None]
    small = fill(small.astype(np.float32), n > 0)
    big = small.repeat(2, 0).repeat(2, 1)
    return np.where(known[..., None], a, big)


def inner(m):
    """The mask without its outermost pixel (that one is already mixed with black)."""
    out = m.copy()
    out[1:] &= m[:-1]
    out[:-1] &= m[1:]
    out[:, 1:] &= m[:, :-1]
    out[:, :-1] &= m[:, 1:]
    return out


def steel(a):
    light = a @ np.array([0.30, 0.59, 0.11], np.float32)
    top = a.max(2)
    grey = np.clip((0.34 - (top - a.min(2)) / np.maximum(top, 0.01)) / 0.12, 0.0, 1.0)
    want = np.where(light > KNEE, KNEE + (light - KNEE) * SLOPE, light)
    k = 1.0 + (want / np.maximum(light, 0.01) - 1.0) * grey
    return a * k[..., None]


def clean(name):
    path = os.path.join(GUNS, name + ".glb")
    raw = open(path, "rb").read()
    n = struct.unpack("<I", raw[12:16])[0]
    doc = json.loads(raw[20:20 + n])
    blob = raw[28 + n:]
    views = [blob[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]] for v in doc["bufferViews"]]
    pics = {i["name"].rsplit("_", 1)[1]: i["bufferView"] for i in doc["images"]}
    load = lambda key: np.asarray(Image.open(io.BytesIO(views[pics[key]])).convert("RGB"), np.float32) / 255.0
    colour = load("basecolor")
    used = colour.max(2) > 0.05
    known = inner(used)
    for key in pics:
        a = colour if key == "basecolor" else load(key)
        step = used.shape[0] // a.shape[0]  # (the roughness picture is smaller)
        mine = known if step == 1 else used.reshape(a.shape[0], step, a.shape[1], step).all((1, 3))
        a = fill(steel(a) if key == "basecolor" and name not in SHINY else a, mine)
        out = io.BytesIO()
        Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)).save(out, "JPEG", quality=93, subsampling=0)
        views[pics[key]] = out.getvalue()
    blob = b""
    for v, data in zip(doc["bufferViews"], views):
        v["byteOffset"] = len(blob)
        v["byteLength"] = len(data)
        blob += data + b"\0" * (-len(data) % 4)
    doc["buffers"][0]["byteLength"] = len(blob)
    head = json.dumps(doc, separators=(",", ":")).encode()
    head += b" " * (-len(head) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(head) + len(blob)))
        f.write(struct.pack("<I4s", len(head), b"JSON") + head + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    print("%s: %.1f%% of the texture used, %.1f MB" % (name, used.mean() * 100, os.path.getsize(path) / 1e6))


for gun in sys.argv[1:] or ["ak47", "shotgun", "sniper"]:
    clean(gun)
