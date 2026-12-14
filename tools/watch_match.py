"""Plays whole matches with practice bots on a dedicated server, to watch and measure them.

  python tools/watch_match.py OUT_DIR --map 5 --players 4 --seconds 300 [--windows 1] [--film 1.0]
      [--server "--night=1 --lobby-countdown=25"] [--client "--graphics=high"] [--size 1280x720] [--skill 1]
      [--countdown -1] [--ready]

Writes OUT_DIR/server.log, OUT_DIR/<name>.log, OUT_DIR/observe.jsonl (everybody, 4 times a second) and, for the windows,
a picture every --film seconds in OUT_DIR/<name>/ plus a "[PH] hitch" line for every frame over 45 ms.
Then: python tools/watch_report.py OUT_DIR
Keep it small: a window takes 2-5 GB, a headless bot about 0.5 GB. The player's own settings are never touched.
"""
import argparse, os, random, shlex, subprocess, time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GODOT = os.environ.get("GODOT", r"C:\Users\treym\OneDrive\Desktop\Tools\Godot_v4.7.2-stable_win64_console.exe")
NAMES = ["Ada", "Bix", "Cleo", "Dex", "Echo", "Fitz", "Gus", "Hana", "Ivo", "Juno", "Kit", "Lou"]

a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
a.add_argument("out")
a.add_argument("--map", type=int, default=5)
a.add_argument("--players", type=int, default=4)
a.add_argument("--seconds", type=int, default=300)
a.add_argument("--windows", type=int, default=0)
a.add_argument("--film", type=float, default=1.0, help="seconds between pictures, 0 = none")
a.add_argument("--server", default="")
a.add_argument("--client", default="--graphics=high")
a.add_argument("--size", default="1280x720")
a.add_argument("--skill", type=int, default=1)
a.add_argument("--countdown", type=int, default=4, help="s in the lobby before every round; -1 = the game's own (25, then 10)")
a.add_argument("--ready", action="store_true", help="every player presses the start key as soon as it counts")
o = a.parse_args()
out = os.path.abspath(o.out)
os.makedirs(out, exist_ok=True)
env = dict(os.environ)
if "PH_KEEP_APPDATA" not in env:  # a profile of its own, never the player's
    env["APPDATA"] = os.path.join(out, "appdata")
    os.makedirs(env["APPDATA"], exist_ok=True)
port = random.randint(30000, 45000)
running = []


def go(tag, args, engine):
    log = open(os.path.join(out, tag + ".log"), "w")
    running.append(subprocess.Popen([GODOT] + engine + ["--path", ROOT, "--"] + args, stdout=log, stderr=subprocess.STDOUT, env=env))


extra = shlex.split(o.server)
server = ["--dedicated", f"--port={port}", f"--map={o.map}", "--no-lan", f"--autostart={o.players}",
          "--observe=" + os.path.join(out, "observe.jsonl").replace("\\", "/"), f"--quit-after={o.seconds}"]
if o.countdown >= 0 and not any(x.startswith("--lobby-countdown") for x in extra):
    server.append(f"--lobby-countdown={o.countdown}")
go("server", server + extra, ["--headless"])
time.sleep(7)
for i in range(o.players):
    who = NAMES[i] if o.ready else "Bot_" + NAMES[i]  # (bots alone never start a round early, so these are no "Bots")
    args = ["--join=127.0.0.1", f"--port={port}", f"--name={who}", "--practice-bot", "--quit-on-disconnect",
            f"--bot-skill={o.skill}", "--bot-trace"]
    if o.ready:
        args.append("--bot-ready")
    engine = ["--headless"]
    if i < o.windows:
        args += ["--spikes"] + shlex.split(o.client)
        if o.film > 0:
            args.append(f"--film={out}/{NAMES[i]},{o.film}".replace("\\", "/"))
        engine = ["--audio-driver", "Dummy", "--resolution", o.size, "--position", "4000,4000"]
    go(NAMES[i], args, engine)
    time.sleep(0.7)
try:
    running[0].wait(timeout=o.seconds + 90)
except subprocess.TimeoutExpired:
    print("the server did not stop by itself")
time.sleep(4)
for p in running:
    if p.poll() is None:
        p.kill()
bad = 0
for f in sorted(os.listdir(out)):
    if f.endswith(".log"):
        for line in open(os.path.join(out, f), errors="replace"):
            if "SCRIPT ERROR" in line or "Parse Error" in line or "out of memory" in line.lower():
                bad += 1
                if bad < 12:
                    print(f, line.strip()[:200])
print(f"{out}: done, {bad} script errors")
