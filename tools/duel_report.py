"""Adds up the Last Stands in server logs ("duel: over after ..." lines).

    python tools/duel_report.py LOG [LOG ...] [--list]

Many duels in a short time: a dedicated server with
    --duel=12,25,20,110 --hide-time=10 --hunt-time=150 --rounds=20
(all props but one are found 12 to 25 s into the hunt, the clock then has 20 to 110 s left) and practice bots.
Wanted: shots from both sides in nearly every duel, most of them 15 to 75 s long, no side far above 60 %.
"""
import re
import sys

LINE = re.compile(
    r"duel: over after ([\d.]+) s \(map (\d+), clock (\d+), (\d+) hunters\), sniper (\d+) shots (\d+) hits, "
    r"hunters (\d+) shots at the sniper of (\d+), second life (used|no), rifle (empty|loaded), winner (\w+): (.*)")


def read(files):
    duels = []
    for name in files:
        with open(name, encoding="utf-8", errors="replace") as f:
            for line in f:
                m = LINE.search(line)
                if m and m[11] in ("Hunter", "Prop"):  # (a void round says nothing)
                    duels.append({"secs": float(m[1]), "map": int(m[2]), "clock": int(m[3]), "hunters": int(m[4]),
                                  "rifle": int(m[5]), "hits": int(m[6]), "at": int(m[7]), "second": m[9] == "used",
                                  "empty": m[10] == "empty", "winner": m[11], "how": m[12].strip()})
    return duels


def report(duels):
    n = len(duels)
    if not n:
        print("no duels in there")
        return
    secs = sorted(d["secs"] for d in duels)
    share = lambda k: "%2d of %d (%.0f %%)" % (k, n, 100.0 * k / n)
    print("%d duels, %s hunter(s)" % (n, "/".join(str(h) for h in sorted({d["hunters"] for d in duels}))))
    print("  sniper wins      " + share(sum(d["winner"] == "Prop" for d in duels)))
    print("     by the clock  " + share(sum(d["winner"] == "Prop" and "took them all out" not in d["how"]
                                            and "hunters are down" not in d["how"] for d in duels)))
    print("  length           median %.0f s, %.0f to %.0f s" % (secs[n // 2], secs[0], secs[-1]))
    print("     15 to 75 s    " + share(sum(15 <= s <= 75 for s in secs)))
    print("     under 15 s    " + share(sum(s < 15 for s in secs)))
    print("     over 75 s     " + share(sum(s > 75 for s in secs)))
    print("  shots from both  " + share(sum(d["rifle"] > 0 and d["at"] > 0 for d in duels)))
    print("  no shot at all   " + share(sum(d["rifle"] == 0 and d["at"] == 0 for d in duels)))
    fired, hits = sum(d["rifle"] for d in duels), sum(d["hits"] for d in duels)
    print("  rifle            %.1f shots a duel, %.0f %% hit, empty in %d" % (
        fired / n, 100.0 * hits / max(fired, 1), sum(d["empty"] for d in duels)))
    print("  second life      " + share(sum(d["second"] for d in duels)))


if __name__ == "__main__":
    names = [a for a in sys.argv[1:] if not a.startswith("--")]
    if not names:
        sys.exit(__doc__)
    found = read(names)
    if "--list" in sys.argv:
        for d in found:
            print("%5.1f s  map %d  clock %3d  %d hunters  rifle %d/%d  hunters %3d  %s  %s" % (
                d["secs"], d["map"], d["clock"], d["hunters"], d["hits"], d["rifle"], d["at"], d["winner"], d["how"]))
    report(found)
