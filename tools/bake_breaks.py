"""Cuts the props into the pieces they break into (1.29.0): all of them, or only those named. Needs Godot and Blender 5; takes about a minute.

  python tools/bake_breaks.py [Crate "Potted Plant" ...] [--work DIR]
  then look:  godot --path . --fixed-fps 60 --resolution 480x400 -s tools/break_preview.gd -- --out=C:/dir --only=Crate

A new prop: add it to PropLibrary.PROPS, give it a line in tools/blender/break_recipes.py (what it is made of and how it comes apart), run this,
look at it, commit assets/breaks/<name>.res. Until then it breaks with rougher pieces cut while the game runs (BreakFallback).
Steps: tools/break_mesh.gd writes the props, tools/blender/break_props.py cuts them, tools/break_pack.gd packs them, tools/break_check.gd checks.
"""
import argparse, json, os, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GODOT = os.environ.get("GODOT", r"C:\Users\treym\OneDrive\Desktop\Tools\Godot_v4.7.2-stable_win64_console.exe")
BLENDER = os.environ.get("BLENDER", "blender")
SHARES = 4 # Blenders at once when all of them are cut

a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
a.add_argument("names", nargs="*")
a.add_argument("--work", default=os.path.join(tempfile.gettempdir(), "prophunt_breaks"), help="where the files in between go")
o = a.parse_args()
work = os.path.abspath(o.work).replace("\\", "/")
os.makedirs(work, exist_ok=True)


def godot(script, *args):
    got = subprocess.run([GODOT, "--headless", "--path", ROOT, "-s", script, "--", *args], capture_output=True, text=True, encoding="utf-8", errors="replace")
    text = got.stdout + got.stderr
    print("\n".join(x for x in text.splitlines() if "[PH]" in x and "audio buses" not in x or "ERROR" in x))
    return got.returncode


if godot("tools/break_mesh.gd", "--out=" + work):
    sys.exit("the props could not be written")
ids = {p["name"]: p["id"] for p in json.load(open(work + "/props.json", encoding="utf-8"))}
wrong = [n for n in o.names if n not in ids]
if wrong:
    sys.exit("no such prop: " + ", ".join(wrong))
for n in o.names or ids: # (so that nothing old gets packed)
    if os.path.exists(f"{work}/{ids[n]}.brk"):
        os.remove(f"{work}/{ids[n]}.brk")
cut = [BLENDER, "-b", "--python-exit-code", "1", "--python", os.path.join(ROOT, "tools", "blender", "break_props.py"), "--", work]
jobs = [cut + o.names] if o.names else [cut + [f"--share={i + 1}/{SHARES}"] for i in range(SHARES)]
running = [subprocess.Popen(j, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding="utf-8", errors="replace", env={**os.environ, "PYTHONDONTWRITEBYTECODE": "1"}) for j in jobs]
failed = False
for p in running:
    out = p.communicate()[0]
    failed |= p.returncode != 0
    print("\n".join(x for x in out.splitlines() if x.startswith("[break]") and (o.names or "LOOK" in x or "FAILED" in x or "no room" in x) or "Error" in x))
if failed:
    sys.exit("some props could not be cut")
godot("tools/break_pack.gd", "--in=" + work, *(["--only=" + ",".join(str(ids[n]) for n in o.names)] if o.names else []))
sys.exit(godot("tools/break_check.gd", *(["--only=" + ",".join(o.names)] if o.names else [])))
