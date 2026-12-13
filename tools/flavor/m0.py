"""The Warehouse: STILLWELL STORAGE & FREIGHT. "It won't move. We promise." """
from kit import *

NAVY, ORANGE, CREAM, YEL = "#1f3552", "#ef7d23", "#f3ead4", "#f5b921"


def logo(x, y, k, ink=NAVY, acc=ORANGE, paint=False):
    """Crate with two eyes looking out, between the two lines of the name."""
    b = crate(0, 22, 62, "#d08f4c" if not paint else acc, face=True)
    return G(b, x, y, k)


def draw():
    # ------------------------------------------------ the company
    b = G(logo(105, 108, 2.55) + T(446, 72, "STILLWELL", 112, NAVY, "rock", ls=3, fit=440) + R(228, 128, 436, 9, ORANGE) + T(446, 166, "STORAGE & FREIGHT", 46, NAVY, "bc", ls=7.2, fit=424)
          + T(446, 208, "It won't move. We promise.", 34, ORANGE, "brush"), f="worn")
    item("logo_wall", 6.8, 2.4, b, kind="paint", y=2.35)
    b = G(logo(60, 62, 1.5) + T(212, 44, "STILLWELL", 50, NAVY, "rock", ls=1, fit=200) + T(212, 84, "STORAGE & FREIGHT", 24, ORANGE, "bc", ls=2.8, fit=198), f="worn")
    item("logo_small", 3.2, 1.2, b, kind="paint", y=2.2)
    b = R(0, 0, 150, 60, NAVY) + R(2, 2, 146, 56, "none", 1.5, "#e8dfc8", 0.8) + crate(24, 49, 38, face=True) + T(97, 23, "STILLWELL", 21, "#f4ecd8", "rock", ls=0.4, fit=96) + T(97, 41, "HIDING YOUR THINGS SINCE 1962", 8.2, ORANGE, "bc", ls=0.4, fit=96)
    item("plate", 1.5, 0.6, b, frame="board")
    item("banner_co", 1.0, 2.1, R(0, 0, 100, 210, NAVY) + R(0, 150, 100, 60, ORANGE) + poly([(0, 210), (50, 188), (100, 210)], "#000", o=1).replace('opacity="1"', 'opacity="0"') + crate(50, 92, 58, face=True) + T(50, 122, "STILLWELL", 17.5, CREAM, "rock", fit=88) + T(50, 168, "IT WON'T MOVE.", 13, NAVY, "bc") + T(50, 182, "WE PROMISE.", 13, NAVY, "bc"), kind="cloth", alpha=False)
    item("banner_safe", 1.0, 2.1, R(0, 0, 100, 210, YEL) + hazard(0, 0, 100, 14) + hazard(0, 196, 100, 14) + box(48, 96, 52, face=True) + lines(50, 118, ["LOOK", "TWICE."], 30, 29, "#1b1b1d", "imp") + T(50, 176, "It might look back.", 11, "#1b1b1d", "bc"), kind="cloth", alpha=False)

    # ------------------------------------------------ big paint on the walls
    for n in range(1, 5):
        b = G(R(0, 0, 130, 130, YEL if n % 2 else ORANGE, 8) + T(65, 60, str(n), 112, "#1b1b1d", "imp") + T(65, 115, "BAY", 20, "#1b1b1d", "bc", ls=6), f="worn")
        item("bay_%d" % n, 1.3, 1.3, b, kind="paint", y=2.45)
    b = G(hazard(0, 0, 520, 24), f="worn")
    item("stripe", 5.2, 0.24, b, kind="paint", y=1.14)
    b = G(T(230, 48, "FRAGILE", 84, "#b5352b", "sten", ls=6) + P("M18 108h424", "none", "#b5352b", 4) + T(230, 128, "THIS WAY UP. NO, THE OTHER ONE.", 24, "#b5352b", "sten", fit=420)
          + P("M30 92V20M12 42L30 18L48 42", "none", "#b5352b", 9, cap="square") + P("M430 92V20M412 42L430 18L448 42", "none", "#b5352b", 9, cap="square"), f="worn")
    item("fragile", 4.6, 1.5, b, kind="paint", y=2.2)
    b = G(R(6, 6, 468, 178, "none", s="#f1e3c4", sw=5) + T(240, 44, "HARTLEY & SONS", 46, "#f1e3c4", "rock", ls=3) + T(240, 92, "CHAIRS - CRATES - CURIOSITIES", 30, "#f1e3c4", "bc", ls=3, fit=430) + chair(70, 176, 66, "#e9d8b4") + T(240, 130, "EST. 1898", 24, "#f1e3c4", "geob", ls=3) + T(240, 160, "\"They never leave your side\"", 22, "#f1e3c4", "geoi") + chair(410, 176, 66, "#e9d8b4", flip=True), f="veryworn")
    item("ghost_sign", 4.8, 1.9, b, kind="paint", y=2.35)
    b = ""
    for i, (nm, art) in enumerate([("CHAIR", chair(0, 0, 46, "#22262e")), ("CRATE", crate(0, 0, 38, "#2c313b")), ("LAMP", lamp(0, 0, 48, "#22262e", False)), ("PLANT", plant(0, 0, 46, "#22262e", "#22262e")), ("SOFA", sofa(0, 0, 30, "#22262e")), ("STOOL", stool(0, 0, 36, "#22262e")), ("BEAR", teddy(0, 0, 42, "#22262e")), ("MUG", mug(0, 0, 24, "#22262e"))]):
        cx, cy = 45 + (i % 4) * 78, 88 + (i // 4) * 80
        b += G(art, cx, cy) + T(cx, cy + 9, nm, 8.5, "#22262e", "sten")
    b = R(0, 0, 324, 190, "#efe7cf") + R(3, 3, 318, 184, "none", s="#22262e", sw=1.2) + T(162, 17, "KNOW YOUR FURNITURE", 22, "#22262e", "sten", ls=1.5) + T(162, 33, "RECOGNITION CHART No. 7  -  IF IT IS NOT ON THIS CHART, IT IS STILL FURNITURE", 7.2, "#7a2a22", "bc", fit=300) + b
    item("chart", 2.2, 1.29, '<g transform="scale(0.679)">%s</g>' % b, frame="wood", y=1.75, px=420)

    # ------------------------------------------------ safety and staff notices
    safety("s_lift", "LIFT SAFELY", "Bend your knees. If the box bends its knees too, put it down and walk away.", box(22, 33, 24, face=True) + person(8, 33, 32, top="#ef7d23"))
    safety("s_blink", "IF IT BLINKS", "Do not argue with the stock. Report it to the shift office.", crate(22, 33, 31, face=True), c="#c8372c", headc="#fff")
    safety("s_hat", "HARD HATS", "Boxes fall. Some of them on purpose.", G(P("M-16 0C-16 -20 16 -20 16 0Z", "#f5b921") + R(-20, -1, 40, 4, "#d99a10", 2) + R(-3, -17, 6, 16, "#ffd75e", 2), 22, 30) + box(25, 13, 13), c="#2a6db0", headc="#fff")
    safety("s_fork", "FORKLIFT ZONE", "Dave is driving. Good luck, everybody.", G(R(0, -14, 22, 12, "#f5b921", 1) + R(4, -26, 2, 14, "#333") + R(18, -24, 2, 12, "#333") + R(3, -27, 18, 2.4, "#333") + C(5, -2, 4, "#222") + C(18, -2, 4, "#222") + R(23, -28, 2, 27, "#555") + R(25, -3, 12, 1.6, "#555"), 4, 33) + crate(35, 29, 15))
    safety("s_still", "STAND STILL", "Practice makes perfect furniture.", chair(22, 33.5, 33), c="#2f8a52", headc="#fff")
    b = R(0, 0, 120, 84, "#22543d") + R(1.5, 1.5, 117, 81, "none", 1, "#f2efe2", 0.9) + lines(60, 13, ["THIS SITE HAS WORKED"], 10.5, 10, "#f2efe2", "bc") + R(39, 22, 42, 32, "#f6f3e8", 1.5) + T(60, 38.5, "0", 34, "#b5352b", "imp") + L(60, 22, 60, 22, "#222", 0.4) + lines(60, 63, ["DAYS WITHOUT A FURNITURE", "INCIDENT"], 10, 10, "#f2efe2", "bc")
    b += tape(48, 23, 14, 4, -18) + T(99, 40, "again, Dave?!", 7, "#f6d25a", "pen", rot=-12, fit=32)
    item("days", 1.2, 0.84, b, frame="board", y=1.9)
    b = paper(48, 62, "#f8f4e8") + T(24, 8, "EMPLOYEE OF THE MONTH", 5.4, NAVY, "bc", fit=43) + R(7, 12.5, 34, 36, "#9fb9c9") + crate(24, 46, 26, face=True) + G(P("M-7 0C-7 -8 7 -8 7 0Z", "#f5b921") + R(-9, -0.6, 18, 1.8, "#d99a10"), 24, 20.5) + T(24, 53, "Crate 4117", 5.4, "#222", "brush") + T(24, 58.6, "has not moved once", 3.2, "#666", "geoi")
    item("employee", 0.48, 0.62, b, frame="gold")
    cert("cert_still", "CERTIFICATE OF STILLNESS", "Dave", "for standing in aisle 3 for a whole shift without being noticed by the manager, two auditors and a forklift")
    b = R(0, 0, 110, 70, "#f5f6f3") + R(0, 0, 110, 9, NAVY) + T(55, 4.8, "STAFF ROTA - THIS WEEK", 6, "#fff", "bc")
    for i, d in enumerate(["MON", "TUE", "WED", "THU", "FRI"]):
        b += T(34 + i * 17, 14, d, 5, "#333", "bc") + L(25.5 + i * 17, 10, 25.5 + i * 17, 69, "#9aa3ab", 0.25)
    for j, (n, row) in enumerate([("Dave", "DDDDD"), ("Priya", "NN-LL"), ("Ollie", "LLLLL"), ("Marge", "DD-DD"), ("Chair", "?????")]):
        b += T(13, 22 + j * 10, n, 5.4, "#222", "hand", fit=22) + L(0, 17 + j * 10, 110, 17 + j * 10, "#9aa3ab", 0.25)
        for i, ch in enumerate(row):
            b += R(27 + i * 17, 18.4 + j * 10, 14, 7.2, {"D": "#f3c755", "N": "#5c79a8", "L": "#86b77a", "-": "#e6e6e2", "?": "#d8766a"}[ch], 1) + T(34 + i * 17, 22.2 + j * 10, {"-": "off"}.get(ch, ch), 4.6, "#222", "bc")
    item("rota", 1.1, 0.7, b, frame="metal")
    b = R(0, 0, 90, 64, "#4e8fbf") + P("M0 12C14 6 20 20 34 14S60 4 90 14V0H0Z", "#7cb3d6") + P("M14 20C22 10 40 14 48 18C58 12 76 16 80 26C86 38 72 54 58 54C44 60 24 58 16 46C8 40 8 28 14 20Z", "#dfe3bd", "#a9ac84", 0.5)
    b += "".join(P(d, "none", c, 0.9) for d, c in [("M18 26C34 30 44 24 76 30", "#c9553f"), ("M30 16C34 34 30 46 40 56", "#c9553f"), ("M20 44C40 38 56 46 74 42", "#d99a3a"), ("M56 15C52 30 62 40 60 53", "#d99a3a")])
    for px, py, c in [(32, 28, "#d8372c"), (57, 27, "#d8372c"), (38, 47, "#2a6db0"), (64, 43, "#f0b429"), (72, 30, "#d8372c")]:
        b += pin(px, py, c, 1.3)
    b += P("M32 28L57 27L72 30L64 43L38 47", "none", "#b5352b", 0.5) + T(45, 60.5, "DAVE WENT HERE (he was sent to the other one)", 3.6, "#20313f", "hand", fit=82) + speech(66, 10, 34, 8, tail=-0.6) + T(66, 10, "chair seen here!", 4, "#222", "hand")
    item("road_map", 1.35, 0.96, '<g transform="scale(1.5)">%s</g>' % b, frame="wood")

    # ------------------------------------------------ the security office: somebody is onto something
    b = R(0, 0, 240, 130, "#b98a56") + '<g opacity="0.35">%s</g>' % "".join(C(random.Random(i).uniform(0, 240), random.Random(i + 99).uniform(0, 130), 0.8, "#7d5731") for i in range(220))
    spots = [(34, 34, "14:02", chair(20, 29, 24)), (92, 26, "14:05", chair(27, 29, 24)), (150, 34, "14:09", chair(12, 29, 24, flip=True)), (206, 28, "14:11", ""), (52, 92, "AISLE 3", crate(20, 29, 20)), (122, 84, "WHO?", hunter(16, 29, 25, beam=False)), (186, 92, "IT BLINKED", crate(20, 29, 20, face=True))]
    for x, y, cap, art in spots:
        b += photo(x, y, 42, 38, R(-20, 22, 80, 40, "#7c868c") + art, random.Random(x).uniform(-6, 6), cap, "#b5352b", "#9aa6ab")
    b += "".join(L(a[0], a[1] - 15, c[0], c[1] - 15, "#c4261d", 0.9) for a, c in [(spots[0], spots[1]), (spots[1], spots[2]), (spots[2], spots[3]), (spots[0], spots[4]), (spots[4], spots[5]), (spots[5], spots[6]), (spots[2], spots[5]), (spots[3], spots[6])])
    b += "".join(pin(s[0], s[1] - 15, "#e0a21c") for s in spots)
    b += G(R(-16, -8, 32, 16, "#ffe66b") + lines(0, -2.6, ["It was NOT there", "yesterday!!"], 4.6, 5.2, "#222", "hand"), 88, 60, 1, -5) + G(R(-15, -8, 30, 16, "#ffe66b") + lines(0, -2.6, ["who moves", "the chair?"], 5, 5.4, "#222", "hand"), 160, 118, 1, 4) + T(212, 60, "GONE!", 13, "#c4261d", "pen", rot=-9)
    item("evidence", 2.4, 1.3, b, frame="wood", y=1.75, px=420)
    b = "<defs>" + grad("sky0", "#16304a", "#5b8794") + "</defs>" + R(0, 0, 50, 70, "url(#sky0)") + P("M0 58L6 46L10 54L16 40L22 54L29 43L35 55L42 44L50 56V70H0Z", "#0d1c22") + poly([(17, 24), (33, 24), (42, 58), (8, 58)], "#fff6c4", o=0.25) + C(25, 20, 12, "#8e9aa0", ry=3.2) + C(25, 17.5, 6, "#c3d8de", ry=4) + chair(25, 47, 18) + T(25, 64.5, "I WANT TO BE SEATED", 5.4, "#f2efe2", "bc", fit=45)
    item("ufo", 0.5, 0.7, b, frame="tape")
    b = R(0, 0, 96, 72, "#15171a")
    for i in range(6):
        x, y = 3 + (i % 3) * 30.6, 3 + (i // 3) * 33.4
        art = [chair(14, 27, 17, "#9fb3a6"), crate(15, 27, 14, "#9fb3a6"), hunter(9, 27, 19, "#22302a"), plant(17, 27, 17, "#9fb3a6", "#8aa092"), sofa(14, 27, 11, "#9fb3a6"), cat(15, 27, 12, "#22302a")][i]
        b += R(x, y, 28.8, 31, "#5d7468") + R(x, y + 22, 28.8, 9, "#4a5e54") + G(art, x, y) + "".join(R(x, y + k * 1.6, 28.8, 0.5, "#24332c", o=0.35) for k in range(20)) + T(x + 2, y + 2.8, "CAM %d" % (i + 1), 3, "#d8f0e0", "mono", a="start")
    item("cctv", 0.96, 0.72, b, frame="black", glow=0.55)

    # ------------------------------------------------ tool crib, parts store, packing
    b = R(0, 0, 260, 130, "#d8b98a") + "".join(C(6 + (i % 33) * 7.75, 6 + (i // 33) * 7.75, 0.75, "#8d6d42") for i in range(33 * 16))
    W = "#fbf6ea"
    outl = [P("M0 0L26 26M20 -2C26 -8 36 -6 38 2L30 10Z", "none", W, 5), R(0, 0, 8, 46, "none", 3, W, 2.4) + R(-10, -8, 28, 12, "none", 2, W, 2.4), P("M0 0h44l10 22h-54z", "none", W, 2.4) + P("M2 4h-12v16h10", "none", W, 2.4), P("M0 0v40M-7 -12h14v12h-14z", "none", W, 2.6), P("M0 0C10 -12 22 -4 16 8L22 50H10L8 10C2 10 0 4 0 0Z", "none", W, 2.4), C(16, 16, 15, "none", W, 2.4) + C(16, 16, 4, "none", W, 2)]
    for i, (o, x, y) in enumerate(zip(outl, [16, 74, 106, 182, 208, 18], [28, 26, 20, 34, 18, 82])):
        b += G(o, x, y, 1)
    b += G(P("M0 0L40 10L42 6L4 -6Z", "#b9c0c6") + R(-18, -6, 20, 9, "#c8372c", 3), 80, 96) + G(R(0, 0, 5, 40, "#8a5a30", 1) + R(-9, -8, 23, 11, "#7b838a", 2), 144, 78) + G(C(0, 0, 11, "#2a6db0") + C(0, 0, 8, "#e9eef2") + L(0, 0, 5, -4, "#c8372c", 0.8), 180, 100) + G(R(0, 0, 34, 7, "#f5b921", 1) + R(13, 1.4, 8, 4, "#8fe08a", 1), 208, 84)
    b += "".join(T(x, y, t, 5.4, "#7a2a22", "pen", rot=r) for x, y, t, r in [(34, 66, "Dave has it", -6), (92, 66, "lost", 4), (134, 56, "Dave", -4), (232, 76, "ask Dave", 5)]) + R(96, 4, 68, 9, "#f7f5ee") + T(130, 8.6, "PUT IT BACK WHERE IT LIVES", 6, "#1b1b1d", "bc", fit=64)
    item("pegboard", 2.6, 1.3, b, frame="wood", y=1.75, px=380)
    b = paper(60, 80, "#e8eef2") + T(30, 7, "PALLET - EXPLODED VIEW", 6, NAVY, "bc", fit=54)
    for i in range(5):
        b += poly([(8, 22 + i * 4), (40, 14 + i * 4), (52, 18 + i * 4), (20, 26 + i * 4)], "#e6d2a8", NAVY, 0.35)
    for i in range(3):
        b += poly([(12 + i * 13, 50 - i * 3), (18 + i * 13, 48.5 - i * 3), (28 + i * 13, 52 - i * 3), (22 + i * 13, 53.6 - i * 3)], "#cfb27c", NAVY, 0.35) + L(17 + i * 13, 48 - i * 3, 17 + i * 13, 37 - i * 3, NAVY, 0.2, dash="1 1")
    b += lines(30, 62, ["A  Planks (9)", "B  Blocks (9)", "C  Regret (1)", "D  Splinters (all of them)"], 4, 4.4, NAVY, "bc")
    item("exploded", 0.6, 0.8, b, frame="tape")
    for nm, c, t1, t2, sx in [("pack1", "#2a6db0", "1. FOLD", "Along the line. Not that line.", box(22, 32, 24)), ("pack2", "#2f8a52", "2. FILL", "Check that it is asleep first.", box(22, 33, 25, face=True)), ("pack3", "#c8372c", "3. TAPE", "More tape. No. More.", box(22, 32, 24) + R(4, 18, 32, 4, "#e9d3a0", rot=-14) + R(6, 13, 30, 4, "#e9d3a0", rot=12) + R(18, 9, 4, 24, "#e9d3a0", rot=4))]:
        safety(nm, t1, t2, sx, c=c, headc="#fff", w=0.46, h=0.58)
    b = R(0, 0, 100, 34, "#f7f5ee") + R(0, 0, 100, 34, "none", s="#1b1b1d", sw=1) + T(50, 12, "POP RESPONSIBLY", 12.5, "#2a6db0", "imp", fit=92) + T(50, 25, "One bubble per person per break. This means you, Ollie.", 5.2, "#222", "bc", fit=92)
    item("bubble", 1.0, 0.34, b, frame="sheet")

    # ------------------------------------------------ breaks and fun
    b = R(0, 0, 90, 120, "#26302b") + '<g filter="url(#crayon)">' + T(45, 12, "CANTEEN", 13, "#f2efe2", "pen") + L(12, 20, 78, 20, "#f2c230", 0.8) + "".join(T(8, 30 + i * 12, a, 6.8, "#f2efe2", "hand", a="start", fit=60) + T(82, 30 + i * 12, p, 6.8, "#f2c230", "hand", a="end") for i, (a, p) in enumerate([("Soup of the day", "2.-"), ("Soup of yesterday", "1.-"), ("Toast", "1.-"), ("Toast (crate)", "free"), ("Tea", ".50"), ("Dave's sandwich", "NO")])) + T(45, 106, "Ask for the hidden menu", 6.6, "#e58f7b", "hand", fit=78) + "</g>"
    item("menu", 0.75, 1.0, '<g transform="scale(0.8333)">%s</g>' % b, frame="wood")
    b = R(0, 0, 70, 50, "#fff8e6") + T(35, 7, "HOW DO YOU LIKE YOUR TEA?", 5.6, "#5a3520", "bc", fit=64)
    for i, (c, t) in enumerate([("#f3ddb8", "Milk"), ("#e3b782", "Baby"), ("#c98a4e", "Proper"), ("#8f5426", "Builder"), ("#4b2812", "Dave")]):
        b += mug(9.5 + i * 12.8, 33, 15, c) + T(8.2 + i * 12.8, 40, t, 4, "#5a3520", "bc")
    item("tea", 0.7, 0.5, b, frame="tape")
    b = R(0, 0, 60, 24, "#fff") + T(30, 8, "YOUR MOTHER DOES NOT", 5.8, "#b5352b", "bc", fit=54) + T(30, 16, "WORK HERE. WASH YOUR MUG.", 5.8, "#b5352b", "bc", fit=54) + T(46, 21.4, "(mine does - Ollie)", 3, "#2a4d8f", "pen", rot=-3)
    item("wash_mug", 0.6, 0.24, b, frame="tape")
    b = "<defs>" + grad("gig", "#3a1247", "#e2543e") + "</defs>" + R(0, 0, 50, 70, "url(#gig)") + rays(25, 34, 60, 14, "#f6b53c", 0.22) + T(25, 9, "THE PALLETS", 11, "#fbe9c0", "show", fit=44) + R(15, 46, 20, 2, "#1b1014") + "".join(crate(13 + i * 12, 46, 12 + (i == 1) * 4, face=True) for i in range(3)) + T(25, 54, "WORLD TOUR", 6.4, "#fbe9c0", "imp", ls=0.5) + T(25, 60, "aisle 1 - aisle 2 - aisle 3", 3.8, "#fbe9c0", "bc") + T(25, 65.4, "SOLD OUT (there are 9 chairs)", 3.2, "#f6d25a", "bc")
    item("gig", 0.62, 0.868, '<g transform="scale(1.24)">%s</g>' % b, frame="tape")
    b = R(0, 0, 50, 70, "#f2c230") + R(0, 40, 50, 30, "#1b1b1d") + sofa(25, 46, 22, "#2f7f86", face=True) + T(25, 10, "OPEN MIC", 12, "#1b1b1d", "show", fit=44) + T(25, 18.5, "EVERY FRIDAY ON THE BIG PALLET", 3.6, "#1b1b1d", "bc") + lines(25, 54, ["Last week's winner:", "a couch"], 4.4, 5, "#f2efe2", "bc") + T(25, 65, "(13 minutes of silence)", 3.4, "#f2c230", "geoi")
    item("openmic", 0.5, 0.7, b, frame="tape")
    b = '<g filter="url(#glow)">' + P("M14 16V60M14 18C40 10 40 38 14 38L40 60", "none", "#ff5a7a", 4) + P("M82 18H56V58H82M56 38H78", "none", "#ffcf4a", 4) + P("M122 22C104 8 90 30 96 46C102 62 118 60 124 52", "none", "#58d7ff", 4) + T(196, 38, "ROOM", 50, "#ff6f91", "bauh", fit=104) + P("M140 62H242", "none", "#ffcf4a", 2.6) + "</g>"
    item("neon_rec", 2.0, 0.6, '<g transform="translate(0 -6) scale(0.8)">%s</g>' % b, kind="wall", alpha=True, glow=1.15, y=2.75, px=300)
    b = "<defs>" + grad("stg", "#271a4a", "#7a2f6b") + "</defs>" + R(0, 0, 420, 210, "url(#stg)") + "".join(poly([(x, 0), (x + 22, 0), (x * 0.9 + 70, 210), (x * 0.9 - 40, 210)], "#ffe9a8", o=0.12) for x in (40, 130, 250, 350)) + "".join(star(random.Random(i * 3).uniform(8, 412), random.Random(i * 7 + 1).uniform(8, 120), random.Random(i).uniform(1.5, 5), "#ffe9a8") for i in range(46))
    b += T(210, 62, "THE LOADING BAY", 52, "#ffd86b", "show", fit=380, stroke="#3a1247", sw=5) + T(210, 106, "LIVE", 46, "#ff7a6b", "show", stroke="#3a1247", sw=5) + "".join(R(i * 14, 196 - (i * 37 % 60) * 0.5, 12, 60, "#150d24") for i in range(31)) + C(210, 168, 26, "#e8e4f2", o=0.16)
    item("stage", 4.2, 2.1, b, kind="paint", alpha=False, y=2.2, px=200)
    b = "".join(R((i % 6) * 40, (i // 6) * 40, 40, 40, ["#e5484d", "#f2c230", "#3fb6c9", "#7a4fc0"][(i + i // 6) % 4]) + R((i % 6) * 40 + 2, (i // 6) * 40 + 2, 36, 36, "#fff", 3, o=0.16) for i in range(24))
    item("dancefloor", 2.4, 1.6, b, kind="floor", alpha=False, px=90)
    b = R(0, 0, 60, 80, "#16191d") + "".join(photo(15 + (i % 2) * 30, 15 + (i // 2) * 25, 26, 22, a, rr, c, "#222") for i, (a, rr, c) in enumerate([(person(12, 34, 30, top="#ef7d23") + crate(29, 30, 14), -4, "Dave + crate"), (person(14, 34, 30, "#a56b43", "#1d1512", "#2f8a52", style=1) + person(27, 34, 28, top="#2a6db0", style=3), 3, "Xmas '24"), (cat(20, 30, 24), 2, "Pallet (cat)"), (sofa(20, 30, 18), -3, "new couch!!"), (R(8, 14, 24, 14, "#f5b921") + person(20, 24, 24), 4, "he fell in"), (chair(20, 30, 26), -2, "who is this?")])) + T(30, 4, "THE WALL OF FAME", 4.6, "#f5b921", "bc")
    item("photos", 0.9, 1.2, '<g transform="scale(1.5)">%s</g>' % b, frame="wood")
    b = R(0, 0, 45, 64, "#dfe7ea") + R(0, 0, 45, 36, "#6e8fa8") + R(6, 16, 30, 14, "#c8372c", 2) + R(32, 19, 9, 11, "#c8372c", 1.5) + R(34, 20.5, 6, 4.5, "#dff1fa", 0.6) + C(13, 31, 3.2, "#222") + C(28, 31, 3.2, "#222") + C(36, 31, 2.8, "#222") + T(22.5, 41, "AUGUST", 6, "#1b1b1d", "bc") + "".join(T(6 + (i % 7) * 5.5, 45.6 + (i // 7) * 3.2, str(i + 1), 2.6, "#b5352b" if i % 7 == 6 else "#333", "bc") for i in range(31)) + C(22.5, 52, 1.9, "none", "#c4261d", 0.5) + T(22.5, 61.8, "LORRIES OF THE WORLD", 2.6, "#555", "bc")
    item("calendar", 0.45, 0.64, b, frame="pin")
    b = G(T(32, 14, "DAVE WOZ HERE", 11, "#1d3f8f", "pen", rot=-4, fit=60) + T(38, 30, "so was the chair", 8, "#b5352b", "pen", rot=3, fit=56) + chair(80, 44, 30, "#1b1b1d") + T(70, 52, "for a good time", 5, "#222", "pen") + T(70, 58, "sit still", 5, "#222", "pen") + P("M12 46c6 -8 12 -8 16 0c4 8 -8 14 -16 20c-8 -6 -18 -12 -14 -20c3 -8 10 -8 14 0", "none", "#c4261d", 1.2), k=0.9)
    item("graffiti_a", 0.9, 0.6, b, kind="paint", y=1.35)
    b = G(T(40, 12, "I have been in here since Tuesday", 7.4, "#222", "pen", fit=78, rot=-2) + T(36, 26, "are you a toilet?", 9, "#1d3f8f", "pen", rot=3) + T(58, 38, "YES", 11, "#b5352b", "pen", rot=-5) + toilet_roll(16, 54, 18) + T(54, 52, "no paper = no mercy", 6, "#2f8a52", "pen", fit=48))
    item("graffiti_b", 0.9, 0.58, b, kind="paint", y=1.4)
    safety("hands", "WASH YOUR HANDS", "Yes, you too, Dave.", G(P("M-14 6C-18 -8 -10 -18 0 -16C10 -18 18 -8 14 6Z", "#f0c3a0") + P("M-10 -14V-24M-3 -16V-28M4 -16V-27M11 -13V-22", "none", "#f0c3a0", 5.4) + "".join(C(x, y, r, "#bfe4f4", "#7db7d2", 0.5) for x, y, r in [(-16, 8, 4), (-6, 11, 5), (6, 10, 4.4), (16, 7, 3.6), (0, 4, 3)]), 22, 24), c="#2a6db0", headc="#fff", w=0.42, h=0.56)
    b = R(0, 0, 50, 70, "#fff") + T(27, 7.5, "FIRST AID FOR FURNITURE", 5, "#c8372c", "bc", fit=38) + "".join(R(3, 13 + i * 14, 44, 12.6, "#eef3f1", 1) + T(8, 19.4 + i * 14, str(i + 1), 8, "#c8372c", "imp") + wrap(31, 17.4 + i * 14, 28, t, 3.3, 3.8, "#333", "bc") for i, t in enumerate(["Ask the chair if it can hear you.", "If it answers, it is not a chair.", "Put it in the recovery position (upright).", "Tell the hunters nothing."])) + R(2, 6.5, 5, 1.8, "#c8372c") + R(3.6, 4.9, 1.8, 5, "#c8372c")
    item("firstaid", 0.5, 0.7, b, frame="sheet")
    b = R(0, 0, 60, 66, "#fff") + "".join(T(30, y, s, sz, "#1b1b1d", "black") for s, sz, y in [("S", 15, 10), ("T I", 11, 23), ("L L W", 8, 34), ("E L L S T", 5.6, 43), ("O R A G E A N D", 3.4, 50)]) + crate(48, 64, 8, face=True) + T(24, 61, "can you see it?", 3.4, "#b5352b", "geoi")
    item("eyechart", 0.6, 0.66, b, frame="sheet")
    b = R(0, 0, 70, 100, "#f2efe2") + T(35, 8, "DRESS FOR THE JOB", 8, "#1b1b1d", "imp", fit=64) + person(35, 88, 66, top="#f5b921", legs="#31507a") + G(P("M-9 0C-9 -10 9 -10 9 0Z", "#ffffff", "#999", 0.4) + R(-11, -0.6, 22, 2, "#e4e4e0"), 35, 27) + R(25.6, 44, 18.6, 2.6, "#f2efe2") + R(25.6, 51, 18.6, 2.6, "#f2efe2")
    b += "".join(L(x0, y0, x1, y1, "#b5352b", 0.5) + T(tx, y1, t, 4, "#b5352b", "bc", a=an) for x0, y0, x1, y1, tx, t, an in [(42, 24, 52, 20, 53, "hat", "start"), (43, 48, 53, 46, 54, "vest", "start"), (28, 59, 18, 60, 17, "gloves", "end"), (30, 87, 18, 84, 17, "boots", "end"), (30, 34, 18, 32, 17, "smile", "end")]) + T(35, 95, "No fancy dress. No box costumes. Marge.", 3.8, "#333", "bc", fit=62)
    item("ppe", 0.7, 1.0, b, frame="sheet")
    b = R(0, 0, 130, 80, "#fbfbf8") + T(65, 8, "WHO DOES WHAT", 8, "#1b1b1d", "pen")
    nodes = [(65, 22, "THE BOX"), (30, 42, "box"), (65, 42, "box"), (100, 42, "bigger box"), (30, 62, "Dave"), (65, 62, "chair (?)"), (100, 62, "small box")]
    b += "".join(L(nodes[a][0], nodes[a][1], nodes[c][0], nodes[c][1], "#1b1b1d", 0.7) for a, c in [(0, 1), (0, 2), (0, 3), (1, 4), (2, 5), (3, 6)]) + "".join(R(x - 14, y - 6, 28, 12, "#fff" if t != "chair (?)" else "#ffe66b", 1, "#2a4d8f", 0.8) + T(x, y, t, 6, "#2a4d8f", "pen", fit=25) for x, y, t in nodes) + P("M83 66C92 74 104 74 110 70", "none", "#c4261d", 0.7) + T(88, 76, "who let it into the meeting?", 4.6, "#c4261d", "pen", fit=62)
    item("orgchart", 1.3, 0.8, b, frame="metal")
    b = R(0, 0, 110, 74, "#fff") + T(48, 7, "BOXES THAT MOVED BY THEMSELVES", 6, NAVY, "bc", fit=84) + L(12, 62, 104, 62, "#333", 0.6) + L(12, 14, 12, 62, "#333", 0.6) + P("M14 58L28 56L42 57L56 48L70 44L84 26L98 15", "none", "#c8372c", 2) + "".join(T(21 + i * 13.4, 66.4, m, 3.8, "#555", "bc") for i, m in enumerate(["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL"])) + T(40, 32, "this is fine", 7, "#2a4d8f", "pen", rot=-8) + box(93, 13, 8, face=True)
    item("graph", 1.1, 0.74, b, frame="black")
    portrait("founder", suit(50, 74) + crate(50, 78, 46, "#c58d52", face=True) + P("M38 62C44 58 48 62 50 64C52 62 56 58 62 62C58 68 52 67 50 65C48 67 42 68 38 62Z", "#3a2415"), "Sir Crispin Stillwell, 1899-1962")
    b = R(0, 0, 120, 26, "#ffe9a8") + "".join(L(0, 3 + i * 4, 120, 3 + i * 4, "#e8c46a", 0.2) for i in range(6)) + "".join(L(i * 3, 26, i * 3, 26 - (9 if i % 10 == 0 else 6 if i % 5 == 0 else 3.4), "#222", 0.35) + (T(i * 3, 13, str(i * 10), 4.6, "#222", "bc") if i % 10 == 0 and 0 < i < 40 else "") for i in range(41))
    item("ruler", 1.2, 0.26, b, frame="sheet")

    # ------------------------------------------------ on the floor
    b = G(P("M20 60H190M150 18L200 60L150 102", "none", "#f2efe2", 15, cap="butt"), f="worn")
    item("arrow", 2.2, 1.2, b, kind="floor", px=110)
    b = G(R(0, 0, 150, 260, "none", s=YEL, sw=14) + person(75, 190, 130, YEL, YEL, YEL, YEL) + lines(75, 222, ["WALK HERE"], 24, 20, YEL, "bc", fit=110), f="worn")
    item("walkway", 1.5, 2.6, b, kind="floor", px=110)
    b = G(hazard(0, 0, 400, 12), f="worn")
    item("tape_line", 4.0, 0.12, b, kind="floor", px=110)
    b = G(hazard(0, 0, 220, 14) + hazard(0, 146, 220, 14) + T(110, 60, "KEEP", 46, YEL, "sten") + T(110, 106, "CLEAR", 46, YEL, "sten"), f="worn")
    item("keep_clear", 2.2, 1.6, b, kind="floor", px=110)
    b = "".join(G("".join(R(0, i * 5, 13, 3.2, "#17181a", 0.5, o=0.5 - 0.18 * math.sin(i * 0.21)) for i in range(64)), x, 0, f="worn") for x in (4, 63))
    item("tyres", 0.8, 3.2, b, kind="floor", px=150)
    stains("oil", 1.5, 1.2, "#17150f", 5, 0.5, 3)
    stains("paint_spill", 1.2, 1.0, "#2a6db0", 4, 0.9, 12)
    stains("coffee", 0.7, 0.6, "#5a3520", 3, 0.55, 5)
    r = random.Random(5)
    b = "".join(G(R(-4, -2.6, 8, 5.2, c, 0.3) + (L(-3, -1, 2, -1, "#555", 0.3) + L(-3, 0.6, 3, 0.6, "#555", 0.3)), r.uniform(10, 150), r.uniform(10, 110), r.uniform(0.8, 1.4), r.uniform(0, 360)) for c in ["#f7f5ee", "#f7f5ee", "#e9d3a0", "#f7f5ee", "#d98f5a", "#e9d3a0", "#f7f5ee"] * 3)
    item("scraps", 1.6, 1.2, b, kind="floor", px=240)
    b = G("".join(C(40 + 34 * math.cos(a), 40 + 34 * math.sin(a), 5, "#ffffff") for a in []) + C(40, 40, 37, "none", "#c8372c", 3) + C(40, 40, 26, "none", "#c8372c", 3) + C(40, 40, 14, "none", "#c8372c", 3) + C(40, 40, 4, "#c8372c"), f="worn")
    item("target", 0.8, 0.8, b, kind="paint", y=1.6)
    b = R(0, 0, 75, 100, "#efe7cf") + chair(37, 82, 66, "#22262e") + "".join(C(37, 46, r_, "none", "#b5352b", 0.6) for r_ in (8, 16, 24)) + T(37.5, 92, "10 POINTS", 7, "#b5352b", "sten") + "".join(C(x, y, 1.1, "#1b1b1b") + C(x, y, 1.7, "none", "#8c8570", 0.4) for x, y in [(12, 20), (60, 14), (66, 60), (20, 74), (57, 80), (9, 50)])
    item("range_chair", 0.75, 1.0, b, frame="sheet")
    b = R(0, 0, 75, 100, "#efe7cf") + lamp(37, 84, 72, "#22262e", False) + "".join(C(37, 32, r_, "none", "#b5352b", 0.6) for r_ in (8, 16, 24)) + T(37.5, 92, "5 POINTS", 7, "#b5352b", "sten") + "".join(C(x, y, 1.1, "#1b1b1b") + C(x, y, 1.7, "none", "#8c8570", 0.4) for x, y in [(36, 30), (41, 35), (33, 38), (45, 27), (30, 25)])
    item("range_lamp", 0.75, 1.0, b, frame="sheet")
    b = R(0, 0, 140, 92, "#1d2b24") + '<g filter="url(#crayon)">' + T(70, 11, "HUNTERS v FURNITURE", 12, "#f2efe2", "pen", fit=128) + L(70, 20, 70, 84, "#f2efe2", 1) + T(35, 28, "us", 10, "#f2c230", "pen") + T(105, 28, "chairs", 10, "#f2c230", "pen")
    b += "".join(L(18 + i * 5, 40, 18 + i * 5, 54, "#f2efe2", 1.2) for i in range(3)) + "".join("".join(L(80 + j * 26 + i * 5, 40 + k * 20, 80 + j * 26 + i * 5, 54 + k * 20, "#f2efe2", 1.2) for i in range(4)) + L(77 + j * 26, 53 + k * 20, 98 + j * 26, 41 + k * 20, "#f2efe2", 1.2) for j in range(2) for k in range(2)) + T(34, 72, "check the sofa!!", 7, "#e58f7b", "pen", rot=-6, fit=56) + "</g>"
    item("tally", 1.4, 0.92, b, frame="wood")

    # ------------------------------------------------ lines along the walls
    item("band_navy", 4.0, 0.3, G(R(-2, 0, 404, 18, NAVY) + R(-2, 23, 404, 7, ORANGE), f="worn"), kind="paint", px=90)
    item("band_safe", 4.0, 0.16, G(hazard(0, 0, 400, 16), f="worn"), kind="paint", px=100)
    item("band_red", 4.0, 0.22, G(R(-2, 0, 404, 12, "#a8322a") + R(-2, 16, 404, 6, "#f3ead4"), f="worn"), kind="paint", px=90)
    item("band_green", 4.0, 0.2, G(R(-2, 0, 404, 20, "#2f8a52"), f="worn"), kind="paint", px=80)
    b = G(C(190, 190, 184, "none", "#f3ead4", 9) + C(190, 190, 138, "none", "#f3ead4", 4) + "".join(T(190 + 161 * math.sin(a), 190 - 161 * math.cos(a), ch, 33, "#f3ead4", "bc", rot=math.degrees(a)) for a, ch in [((i - 15) * 2 * math.pi / 32, c) for i, c in enumerate("STILLWELL STORAGE & FREIGHT  *  ")])
          + crate(190, 268, 160, ORANGE, face=True), f="worn")
    item("floor_logo", 3.8, 3.8, b, kind="floor", px=100)
    b = G(C(190, 190, 180, "none", "#f3ead4", 8) + C(190, 190, 110, "none", "#f3ead4", 4) + P("M190 0V90M190 290V380M0 190H90M290 190H380", "none", "#f3ead4", 10) + "".join(T(190 + 145 * math.sin(a), 190 - 145 * math.cos(a), ch, 34, "#f5b921", "sten", rot=math.degrees(a)) for a, ch in [((i - 13) * 2 * math.pi / 30, c) for i, c in enumerate("TRUST NO CHAIR * TRUST NO CHAIR"[:29])])
          + chair(188, 256, 130, "#f3ead4"), f="worn")
    item("floor_hunt", 3.8, 3.8, b, kind="floor", px=100)

    # ------------------------------------------------ on the ends of the shelves
    def cap(name, bg, ink, head, art, foot, small=None):
        b = R(0, 0, 100, 190, bg) + R(4, 4, 92, 182, "none", 2, ink, 1.4) + lines(50, 24 if len(head) < 3 else 20, head, 23 if max(map(len, head)) < 8 else 18, 22, ink, "imp", fit=84) + art + lines(50, 158, foot, 11, 12, ink, "bc", fit=86)
        item(name, 1.0, 1.9, b, frame="sheet", px=230)
    cap("cap_load", YEL, "#1b1b1d", ["MAX", "LOAD"], G(C(0, -20, 24, "#8d98a3") + C(-26, -24, 13, "#a9b3bc") + C(26, -24, 13, "#a9b3bc") + R(-5, -14, 10, 30, "#8d98a3", 5) + R(-20, -4, 10, 16, "#7b8690", 2) + R(10, -4, 10, 16, "#7b8690", 2) + eyes(0, -24, 6), 50, 118), ["1 ELEPHANT", "or 2 small pianos"])
    cap("cap_look", NAVY, CREAM, ["LOOK", "BEHIND", "THE BOX"], crate(50, 142, 52, face=True), ["THEN BEHIND", "THE OTHER ONE"])
    cap("cap_count", "#2f8a52", "#f6f3e8", ["COUNT", "TWICE"], box(50, 92, 30) + box(32, 124, 30) + box(68, 124, 30, face=True), ["There were two", "here yesterday."])
    cap("cap_dave", "#c8372c", "#fff6e0", ["NOT", "A LADDER"], G(R(-22, -66, 4, 66, "#fff6e0") + R(18, -66, 4, 66, "#fff6e0") + "".join(R(-22, -14 - i * 14, 44, 3.4, "#fff6e0") for i in range(4)) + person(6, -6, 46, top="#ef7d23"), 50, 138), ["Dave. These are", "shelves, Dave."])
    cap("cap_quiet", CREAM, NAVY, ["QUIET", "PLEASE"], sofa(50, 132, 46, "#2f7f86", face=True), ["THE STOCK", "IS RESTING"])
    cap("cap_this", ORANGE, "#1b1b1d", ["THIS", "WAY UP"], P("M30 130V82M14 98L30 78L46 98M70 130V82M54 98L70 78L86 98", "none", "#1b1b1d", 9, cap="square"), ["Probably.", "Ask Dave."])
