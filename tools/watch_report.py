"""What happened in the matches of tools/watch_match.py: python tools/watch_report.py OUT_DIR [OUT_DIR ...]
Phase lengths, the wait between rounds, when props were found, how long they waited, every Last Stand, stutters."""
import glob, json, os, re, statistics as st, sys

PHASES = {0: "Lobby", 1: "Hiding", 2: "Hunting", 3: "Round over", 4: "Match over"}
waits, stands, gaps = [], [], []
for d in sys.argv[1:]:
    rows = [json.loads(l) for l in open(os.path.join(d, "observe.jsonl")) if l.strip().endswith("}")]
    log = open(os.path.join(d, "server.log"), errors="replace").read().splitlines()
    print("==", d)
    last, start, dead, was, over = None, 0.0, {}, {}, None
    for r in rows:
        t, key = r["ms"] / 1000, (r["round"], r["phase"])
        if key != last:
            if last:
                print("   round %d %-10s %6.1f s" % (last[0], PHASES.get(last[1], last[1]), t - start))
            if r["phase"] in (3, 4) and last and last[1] == 2:
                over = t
                waits += [t - x for x in dead.values()]
                dead = {}
            if r["phase"] == 1 and over:
                gaps.append(t - over)
                print("      from the end of the last round until props move: %.1f s" % (t - over))
                over = None
            if r["phase"] == 2:
                hunt = t
            last, start = key, t
        if r["phase"] == 2:
            for p in r["p"]:
                if p["team"] == 2 and not p["alive"] and was.get(p["id"]) == (2, True):
                    dead[p["id"]] = t
                    print("      %5.0f s into the hunt: %s found" % (t - hunt, p["n"]))
        was = {p["id"]: (p["team"], p["alive"]) for p in r["p"]}
    said, cur = [], None  # what the log says about each Last Stand
    for l in log:
        m = re.search(r"LAST STAND: (.+?) is armed", l)
        if m:
            cur = {"who": m[1], "shots": 0, "hits": 0, "end": "time ran out"}
            said.append(cur)
        elif cur:
            cur["shots"] += "sniper shot" in l
            cur["hits"] += "[sniper]" in l and "sniped" in l
            if "(a Last Stand sniper)" in l and "found" in l and "play of the round" not in l:
                cur["end"] = "sniper found"
            if "took them all out" in l:
                cur["end"] = "all hunters sniped"
            if "phase -> Lobby" in l:
                cur = None
    seen, c = [], None
    for r in rows:
        if r["phase"] == 2 and r["ls"]:
            if c is None:
                c = {"t0": r["ms"], "near": [], "clock": r["left"], "hunters": sum(p["team"] == 1 for p in r["p"])}
                seen.append(c)
            c["t1"] = r["ms"]
            c["near"] += [p["near"] for p in r["p"] if p["id"] == r["ls"] and "near" in p]
        else:
            c = None
    for a, b in zip(said, seen):
        n = (b["t1"] - b["t0"]) / 1000 + 0.25
        stands.append((n, a["shots"], a["end"], b["hunters"]))
        print("   LAST STAND %s: %.1f s (clock %.0f), %d hunters, %d shots, %d hits, %s, nearest hunter %.0f m (middle value)" % (
            a["who"], n, b["clock"], b["hunters"], a["shots"], a["hits"], a["end"], st.median(b["near"] or [0])))
    for f in glob.glob(os.path.join(d, "*.log")):
        h = [l for l in open(f, errors="replace") if "[PH] hitch" in l and "Hunting" in l]
        if h:
            print("   stutters while hunting, %s: %s" % (os.path.basename(f)[:-4], "; ".join(re.sub(r".*hitch ", "", x).strip() for x in h[:12])))
if gaps:
    print("wait until props move again: middle %.1f s of %d" % (st.median(gaps), len(gaps)))
if waits:
    print("found props waited: middle %.0f s, longest %.0f s, of %d" % (st.median(waits), max(waits), len(waits)))
if stands:
    print("%d Last Stands: middle %.0f s, %d under 12 s, %d over 80 s, %d with 0-1 shots; %s" % (len(stands), st.median(x[0] for x in stands),
        sum(x[0] < 12 for x in stands), sum(x[0] > 80 for x in stands), sum(x[1] < 2 for x in stands),
        ", ".join("%s %d" % (k, sum(x[2] == k for x in stands)) for k in ("sniper found", "all hunters sniped", "time ran out"))))
