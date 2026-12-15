"""Import options for assets/surfaces, assets/art, assets/guns, assets/hunters (cloth_*), assets/props and assets/maps: GPU compression, mipmaps, normal maps marked as such.
Run after Godot has created the .import files (godot --headless --path . --import), then import again."""
import glob
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
for p in glob.glob(os.path.join(ROOT, "assets", "surfaces", "*.import")) + glob.glob(os.path.join(ROOT, "assets", "art", "*.import")) \
        + glob.glob(os.path.join(ROOT, "assets", "guns", "*.jpg.import")) + glob.glob(os.path.join(ROOT, "assets", "hunters", "cloth_*.import")):
    if os.path.basename(p).startswith(("gun_", "site_")) and os.sep + "art" + os.sep in p:
        continue # (the HUD's gun pictures and the bomb site signs stay lossless: they are drawn flat, never in 3D)
    out = []
    for line in open(p, encoding="utf8").read().split("\n"):
        for key, val in {"compress/mode": "2", "compress/high_quality": "true", "mipmaps/generate": "true",
                         "compress/normal_map": "1" if "_n.png" in p or "_normal.jpg" in p else "2", "detect_3d/compress_to": "0",
                         # (the cloth's alpha is a measure like the others: nothing may be painted over where it is 0)
                         "process/fix_alpha_border": "false" if "cloth_" in p else "true",
                         # (1.31.0: the guns' bump maps at 3K, not 4K: with 17 guns the build passed GitHub's 2 GiB a file; their colours stay 4K)
                         "process/size_limit": "3072" if os.sep + "guns" + os.sep in p and "_normal.jpg" in p else "0"}.items():
            if line.startswith(key + "="):
                line = "%s=%s" % (key, val)
        out.append(line)
    open(p, "w", encoding="utf8", newline="\n").write("\n".join(out))
    print(os.path.basename(p))

# The props' pictures come out of their .glb files, and Godot imports such pictures uncompressed: 161 of them took 1.5 GB of every
# player's memory until 1.28.0. BC7 (high quality) looks the same close up (BC1 does not: dots and bands) and takes a quarter.
for p in glob.glob(os.path.join(ROOT, "assets", "props", "*.jpg.import")) + glob.glob(os.path.join(ROOT, "assets", "props", "*.png.import")):
    out = []
    for line in open(p, encoding="utf8").read().split("\n"):
        for key, val in {"compress/mode": "2", "compress/high_quality": "true", "mipmaps/generate": "true", "compress/normal_map": "2",
                         "detect_3d/compress_to": "0"}.items():
            if line.startswith(key + "="):
                line = "%s=%s" % (key, val)
        out.append(line)
    open(p, "w", encoding="utf8", newline="\n").write("\n".join(out))
    print(os.path.basename(p))

# Map photos are shown in the menus and cards only: small files, smooth when shrunk.
for p in glob.glob(os.path.join(ROOT, "assets", "maps", "*.import")):
    out = []
    for line in open(p, encoding="utf8").read().split("\n"):
        for key, val in {"compress/mode": "1", "compress/lossy_quality": "0.85", "mipmaps/generate": "true",
                         "detect_3d/compress_to": "0"}.items():
            if line.startswith(key + "="):
                line = "%s=%s" % (key, val)
        out.append(line)
    open(p, "w", encoding="utf8", newline="\n").write("\n".join(out))
    print(os.path.basename(p))
