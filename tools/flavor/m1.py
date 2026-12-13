"""The Office: ORDINARY OBJECTS LTD. "There's nothing to see here." Everybody is far too calm about the furniture. """
from kit import *

NAVY, TEAL, CREAM, CORAL, SAND = "#1d3b52", "#2f8f8a", "#f4efe2", "#e8654f", "#e6c98f"


def mark(x, y, r, ring=TEAL, fill=CREAM, c=NAVY):
    return C(x, y, r, fill, ring, r * 0.12) + chair(x, y + r * 0.62, r * 1.2, c)


def draw():
    # ------------------------------------------------ the company
    b = mark(95, 95, 84) + T(205, 66, "ORDINARY OBJECTS", 66, NAVY, "cg", a="start", ls=1.5, fit=530) + R(207, 100, 526, 5, CORAL) + T(205, 138, "There's nothing to see here.", 38, TEAL, "geoi", a="start", fit=520)
    item("logo_wall", 7.5, 1.9, b, kind="paint", y=2.45)
    b = R(0, 0, 150, 50, NAVY) + mark(25, 25, 19) + T(54, 19, "ORDINARY OBJECTS", 14, CREAM, "cg", a="start", fit=90) + T(54, 35, "There's nothing to see here.", 8, SAND, "geoi", a="start", fit=88)
    item("plate", 1.5, 0.5, b, frame="board")
    item("banner_co", 1.0, 2.2, R(0, 0, 100, 220, TEAL) + R(0, 170, 100, 50, NAVY) + mark(50, 66, 36) + lines(50, 124, ["ORDINARY", "OBJECTS"], 19, 20, CREAM, "cg", fit=84) + lines(50, 188, ["WE BLEND IN", "SO YOU CAN TOO"], 10, 13, SAND, "bc", fit=84), kind="cloth", alpha=False)
    item("banner_now", 1.0, 2.2, R(0, 0, 100, 220, CORAL) + lines(50, 34, ["NEW", "THIS", "YEAR"], 32, 31, CREAM, "imp", fit=84) + stool(50, 168, 48, NAVY) + lines(50, 188, ["THE SAME STOOL", "AS LAST YEAR"], 10.5, 13, CREAM, "bc", fit=86), kind="cloth", alpha=False)
    b = C(160, 160, 154, "none", NAVY, 7) + C(160, 160, 112, "none", TEAL, 4) + "".join(T(160 + 133 * math.sin(a), 160 - 133 * math.cos(a), ch, 27, NAVY, "cg", rot=math.degrees(a)) for a, ch in [((i - 14) * 2 * math.pi / 32, c) for i, c in enumerate("ORDINARY OBJECTS LTD * EST 1974 ")]) + chair(160, 236, 152, NAVY)
    item("floor_logo", 3.2, 3.2, G(b, f="worn"), kind="floor", px=110)

    # products: portraits of the plainest things in the world, lit like cars
    def product(name, title, code, art, a, c):
        b = "<defs>" + grad("g" + name, a, c) + "</defs>" + R(0, 0, 70, 100, "url(#g%s)" % name) + C(35, 70, 26, "#fff", ry=5, o=0.35) + art + T(35, 82, title, 8.4, "#fff", "cg", fit=60) + T(35, 89, code, 3.6, "#fff", "bc", ls=0.5) + T(35, 95, "ORDINARY OBJECTS LTD", 2.8, "#fff", "bc", ls=0.5, o=0.8)
        item(name, 0.7, 1.0, b, frame="black")
    product("p_chair", "The Chair", "MODEL 1. IT HAS FOUR LEGS.", chair(35, 70, 46, "#f4efe2"), "#1d3b52", "#2f8f8a")
    product("p_lamp", "The Lamp", "ON. OFF. THAT IS ALL.", lamp(35, 70, 52, "#f6dc9a"), "#3a2b52", "#b05a78")
    product("p_mug", "The Mug", "HOLDS ONE MUG OF THINGS", mug(33, 68, 34, "#f4efe2", mark="O", mc=CORAL), "#b4472f", "#eba25c")
    product("p_plant", "The Plant", "REAL. WE THINK.", plant(35, 70, 48), "#245244", "#8fb56b")
    product("p_sofa", "The Sofa", "SOME SAY IT BREATHES", sofa(35, 69, 26, CORAL, face=True), "#24323f", "#708a94")

    motiv("m_still", "STILLNESS", "The chair that does not move gets the promotion.", chair(25, 46, 32, "#151a20"), ("#20385a", "#f0a35e"))
    motiv("m_patience", "PATIENCE", "Somebody will sit down in the end.", stool(25, 46, 24, "#151a20") + C(39, 12, 4, "#fdf1cf"), ("#0f2338", "#4f7d94"))
    motiv("m_blend", "BLENDING IN", "Be the pot plant you want to see in the world.", plant(12, 46, 22) + plant(25, 46, 24) + G(plant(0, 0, 23) + eyes(0, -5, 1.6), 38, 46), ("#275a48", "#cfe0a0"))
    motiv("m_team", "TEAMWORK", "It takes four legs to make a chair.", "".join(person(8 + i * 11.4, 46, 25, top=c, style=i) for i, c in enumerate([CORAL, TEAL, SAND, "#7a5ea8"])), ("#36506e", "#e9b98a"))
    motiv("m_exit", "KNOW YOUR EXITS", "There are two. A cupboard is not one.", R(17, 12, 16, 34, "#1b2128") + R(18.5, 13.5, 13, 32.5, "#f6dc9a") + person(25, 46, 24, top="#1b2128", legs="#1b2128", hair="#1b2128", skin="#1b2128", smile=False), ("#2b2440", "#8b4a62"))

    # founders, in oil
    portrait("f_chair", suit(50, 74) + chair(50, 66, 40, "#a8693a", face=True), "A. Stool, founder 1974-1991")
    portrait("f_lamp", suit(50, 74, "#3a2431", "#d9a441") + lamp(50, 70, 48, "#e8c86a"), "Dame Ivy Lampwick, chair 1991-2008")
    portrait("f_cabinet", suit(50, 74, "#2c3a2e", "#3f6fa0") + R(34, 22, 32, 44, "#8d969c", 1) + "".join(R(36, 24 + i * 14, 28, 12, "#a7b0b5", 0.6) + R(46, 29 + i * 14, 8, 1.6, "#5d656a") for i in range(3)) + eyes(50, 32, 3), "F. Cabinet, keeper of secrets")
    b = R(0, 0, 60, 80, "#f8f4ea") + T(30, 8, "EMPLOYEE OF THE MONTH", 5.8, NAVY, "bc", fit=54) + R(8, 14, 44, 46, "#b9d0d2") + chair(30, 58, 38, "#4b5a66", face=True) + T(30, 66.5, "Office Chair, 3rd floor", 4.6, NAVY, "geob", fit=52) + T(30, 73, "for the 41st month in a row", 3.6, "#777", "geoi")
    item("employee", 0.6, 0.8, b, frame="gold")

    # company history along a corridor
    b = R(0, 60, 640, 6, NAVY)
    for i, (yr, t, art) in enumerate([("1974", ["We sell", "one chair."], chair(0, 0, 36, NAVY)), ("1983", ["We sell a", "second chair."], chair(-12, 0, 34, NAVY) + chair(14, 0, 34, NAVY)), ("1991", ["A lamp is", "promoted."], lamp(0, 0, 40, CORAL)), ("2004", ["The copier", "learns to wait."], R(-16, -24, 32, 24, "#8d969c", 2) + R(-18, -28, 36, 6, "#a7b0b5", 1) + eyes(0, -14, 3)), ("2015", ["Nobody is sure", "who hired the plant."], plant(0, 0, 38)), ("2026", ["Everything", "is fine."], crate(0, 0, 32, "#c98b4b", face=True))]):
        x = 60 + i * 104
        b += C(x, 63, 8, CREAM, CORAL, 4) + G(art, x, 48) + T(x, 88, yr, 22, CORAL, "imp") + lines(x, 106, t, 12, 14, NAVY, "bc", fit=98)
    item("timeline", 6.4, 1.3, b, kind="paint", y=1.95)

    # ------------------------------------------------ notices
    safety("s_posture", "SIT PROPERLY", "Back straight. Feet flat. Check that the chair is a chair.", person(15, 33, 30, top=TEAL) + chair(31, 33, 24, "#4b5a66"), c=TEAL, headc="#fff")
    safety("s_print", "PRINTER RULES", "It can smell fear. And cheap paper.", R(8, 12, 28, 18, "#8d969c", 2) + R(12, 4, 20, 10, "#f6f3ea") + R(12, 26, 20, 6, "#f6f3ea") + eyes(22, 18, 2.8), c=NAVY, headc="#fff")
    safety("s_fridge", "THE FRIDGE", "Label your food. Label your fridge. One of them walked off.", R(13, 2, 18, 31, "#e7ecee", 2) + L(13, 13, 31, 13, "#aab4b8", 0.7) + R(28, 5, 1.2, 6, "#8b959a") + R(28, 16, 1.2, 9, "#8b959a") + eyes(21, 8, 2.2), c=CORAL, headc="#fff")
    safety("s_badge", "WEAR YOUR BADGE", "If a plant shows you one, it is fake. Probably.", R(13, 6, 18, 25, "#fff", 2, "#9aa5ab", 0.6) + R(15, 11, 14, 11, "#b9d0d2") + plant(22, 22, 10) + T(22, 26.5, "VISITOR", 3.6, CORAL, "bc"), c=NAVY, headc="#fff")
    safety("hands", "WASH YOUR HANDS", "20 seconds. Sing the company song.", G(P("M-14 6C-18 -8 -10 -18 0 -16C10 -18 18 -8 14 6Z", "#e0ac84") + P("M-10 -14V-24M-3 -16V-28M4 -16V-27M11 -13V-22", "none", "#e0ac84", 5.4) + "".join(C(x, y, r, "#bfe4f4", "#7db7d2", 0.5) for x, y, r in [(-16, 8, 4), (-6, 11, 5), (6, 10, 4.4), (16, 7, 3.6)]), 22, 24, 0.74), c=TEAL, headc="#fff", w=0.42, h=0.56)
    b = R(0, 0, 130, 90, "#fdfdfa") + T(65, 9, "IS IT BROKEN?", 10, NAVY, "bc")
    def node(x, y, t, c, w=30):
        return R(x - w / 2, y - 6, w, 12, c, 2, NAVY, 0.7) + T(x, y, t, 5.6, NAVY, "bc", fit=w - 4)
    b += "".join(L(*p, NAVY, 0.8) for p in [(65, 27, 32, 42), (65, 27, 98, 42), (32, 50, 32, 60), (98, 50, 98, 60), (98, 72, 98, 78), (32, 72, 32, 78)]) + node(65, 22, "Does it turn on?", "#d8ece6", 42) + node(32, 46, "Yes: leave it", "#d8ece6") + node(98, 46, "No: is it a monitor?", "#f7e3b5", 46) + node(32, 66, "Why are you here?", "#f3c9bd", 40) + node(98, 66, "Is it breathing?", "#f3c9bd", 40) + T(32, 83, "(go for a walk)", 5, "#777", "geoi") + T(98, 83, "CALL THE HUNTERS", 6.4, CORAL, "bc")
    item("flow", 1.3, 0.9, b, frame="metal")
    b = R(0, 0, 90, 60, "#14212b") + T(45, 20, "404", 30, "#6fe0c8", "mono", ls=2) + T(45, 38, "DESK NOT FOUND", 8, "#f4efe2", "bc") + T(45, 47, "It was here this morning.", 5, "#8fb0b5", "geoi") + T(45, 55, "IT HELPDESK - NOW SERVING: NOBODY", 3.6, "#6fe0c8", "mono")
    item("n404", 1.1, 0.733, '<g transform="scale(1.2222)">%s</g>' % b, frame="black", glow=0.5)
    b = R(0, 0, 70, 100, CREAM) + T(35, 9, "THE ORDINARY TIMES", 7, "#222", "geob", fit=62) + L(4, 14, 66, 14, "#222", 0.5) + lines(35, 21, ["LOCAL CHAIR", "DENIES EVERYTHING"], 7.6, 8, "#222", "geob", fit=62) + R(5, 34, 60, 30, "#c9c4b5") + G(chair(0, 0, 26, "#4a4a48", face=True), 35, 63) + "".join(L(5 + (i % 2) * 32, 69 + (i // 2) * 4, 33 + (i % 2) * 32, 69 + (i // 2) * 4, "#8f8a7c", 1.1) for i in range(14))
    item("news", 0.7, 1.0, b, frame="black")
    b = R(0, 0, 110, 70, "#fff") + T(55, 7, "QUARTERLY CALM", 6.5, NAVY, "bc") + L(10, 60, 104, 60, "#333", 0.6) + L(10, 12, 10, 60, "#333", 0.6) + "".join(R(16 + i * 15, 60 - h_, 10, h_, [TEAL, NAVY, SAND][i % 3]) for i, h_ in enumerate([30, 31, 30, 30, 31, 46])) + T(96, 9.5, "(a lamp fell over)", 4, CORAL, "pen", rot=-4, fit=30)
    item("chart_calm", 1.1, 0.7, b, frame="black")
    b = "<defs>" + grad("ink", "#faf7ee", "#efe9da") + "</defs>" + R(0, 0, 60, 80, "url(#ink)") + "".join(G(P("M0 4C5 2 8 8 14 6C20 4 18 14 23 18C18 24 24 30 16 32C18 40 12 44 14 52C8 58 4 52 0 56Z", "#2a2d33") + C(19, 44, 2.4, "#2a2d33") + C(8, 60, 1.6, "#2a2d33"), 30, 10, 1, 0, flip=f) for f in (False, True)) + T(30, 75, "What do you see?  (It is a chair.)", 3.6, "#777", "geoi", fit=54)
    item("inkblot", 0.6, 0.8, b, frame="black")
    b = "<defs>" + grad("ink2", "#faf7ee", "#efe9da") + "</defs>" + R(0, 0, 60, 80, "url(#ink2)") + "".join(G(P("M0 14C6 4 16 8 18 16C26 18 22 28 16 28C20 36 10 38 12 46C20 50 14 60 6 58L0 62Z", "#7c3131", o=0.9) + P("M4 18C10 16 12 22 8 26C4 28 2 22 4 18Z", "#faf7ee") + C(22, 52, 2, "#7c3131"), 30, 4, 1, 0, flip=f) for f in (False, True)) + T(30, 75, "Also a chair.", 3.6, "#777", "geoi")
    item("inkblot2", 0.6, 0.8, b, frame="black")
    cert("cert_calm", "AWARD FOR CALM", "Room 3", "for holding a four hour meeting in which not one thing happened")
    cert("cert_iso", "ISO 9001 CHAIRS", "this office", "All chairs have been counted. We counted again. We got a different number.")
    b = R(0, 0, 120, 80, "#e9eef0") + T(60, 8, "YOU ARE HERE (PROBABLY)", 7, NAVY, "bc")
    rooms = [(6, 16, 26, 18, "HR"), (34, 16, 34, 18, "RECEPTION"), (70, 16, 20, 18, "BOSS"), (92, 16, 22, 18, "IT"), (6, 36, 18, 38, "STUFF"), (26, 36, 60, 24, "CUBICLES"), (26, 62, 28, 12, "LOUNGE"), (56, 62, 30, 12, "BOOKS"), (88, 36, 26, 18, "MEETING"), (88, 56, 26, 18, "SERVERS")]
    b += "".join(R(x, y, w, h_, c, 0.6, NAVY, 0.8) + T(x + w / 2, y + h_ / 2, t, 5, NAVY, "bc", fit=w - 3) for (x, y, w, h_, t), c in zip(rooms, ["#f3c9bd", "#f7e3b5", "#d8ece6", "#cfe0ee", "#e6dcc8", "#fff", "#d8ece6", "#f7e3b5", "#f3c9bd", "#cfe0ee"])) + C(42, 55, 2, CORAL) + C(42, 55, 3.8, "none", CORAL, 0.8) + T(48, 55.4, "a chair", 4.6, CORAL, "pen", a="start")
    item("floor_plan", 1.2, 0.8, b, frame="metal")
    b = R(0, 0, 80, 60, "#b98a56") + "".join(G(R(-11, -8, 22, 16, c) + wrap(0, -4.2, 20, t, 3.1, 3.5, "#222", "hand"), x, y, 1, rr) for x, y, c, t, rr in [(15, 14, "#ffe66b", "Who took my stapler?", -5), (42, 13, "#bfe6f2", "It was the plant.", 4), (67, 16, "#f9c6cf", "Yoga at 12. Bring your own mat.", -3), (16, 40, "#c8ecc0", "Lost: one desk. Brown. Shy.", 3), (43, 41, "#ffe66b", "The stool by the lift is new??", -4), (67, 44, "#fff", "Please stop feeding the copier.", 5)]) + "".join(pin(x, y, c) for x, y, c in [(15, 7, "#d8372c"), (42, 6, "#2a6db0"), (67, 9, "#f0b429"), (16, 33, "#d8372c"), (43, 34, "#2f8a52"), (67, 37, "#d8372c")])
    item("notes", 1.2, 0.9, '<g transform="scale(1.5)">%s</g>' % b, frame="wood")
    b = R(0, 0, 60, 84, "#f5f1e6") + T(30, 8, "DESK YOGA", 9, TEAL, "cg") + "".join(R(5 + (i % 2) * 26, 14 + (i // 2) * 33, 24, 30, "#e3efe9", 1.5) + G(a, 17 + (i % 2) * 26, 38 + (i // 2) * 33) + T(17 + (i % 2) * 26, 41.4 + (i // 2) * 33, t, 3.5, NAVY, "bc", fit=22) for i, (a, t) in enumerate([(chair(0, 0, 18, NAVY), "The Chair"), (G(chair(0, 0, 18, NAVY), 0, -18, 1, 180), "Downward Chair"), (lamp(0, 0, 21, CORAL), "The Tall Lamp"), (G(sofa(0, 0, 10, TEAL), 0, 0), "The Couch (advanced)")]))
    item("yoga", 0.75, 1.05, '<g transform="scale(1.25)">%s</g>' % b, frame="tape")
    b = "<defs>" + grad("zen", "#cfe3dd", "#f5e9d2") + "</defs>" + R(0, 0, 300, 160, "url(#zen)") + C(226, 52, 28, "#f3c98e") + P("M0 118C40 92 70 100 104 84C150 62 170 96 204 92C244 88 268 104 300 92V160H0Z", "#8fb3a4") + P("M0 134C50 112 90 124 140 112C200 100 240 124 300 114V160H0Z", "#5d8a7c") + G("".join(C(0, -i * 9, 22 - i * 5, c, ry=6) for i, c in enumerate(["#6d7478", "#858d90", "#9fa6a8", "#b9bfc0"])), 84, 134) + chair(196, 138, 34, "#2c4a43")
    item("zen", 3.0, 1.6, b, kind="paint", alpha=False, y=1.95, px=180)
    b = C(40, 40, 37, "#fff", "#c8372c", 0.8) + "".join(P("M40 40L%.1f %.1fA34 34 0 0 1 %.1f %.1fZ" % (40 + 34 * math.cos(a), 40 + 34 * math.sin(a), 40 + 34 * math.cos(a + math.pi / 4), 40 + 34 * math.sin(a + math.pi / 4)), c) for a, c in [(i * math.pi / 4, k) for i, k in enumerate(["#e8654f", "#f2c94c", "#2f8f8a", "#1d3b52"] * 2)]) + "".join(T(40 + 22 * math.cos(a), 40 + 22 * math.sin(a), t, 4.6, "#fff", "bc", rot=math.degrees(a)) for a, t in [((i + 0.5) * math.pi / 4, k) for i, k in enumerate(["NOT ME", "DAVE?", "THE CAT", "MONDAY", "NOT ME", "HR", "IT", "THE CHAIR"])]) + C(40, 40, 4, "#222")
    item("wheel", 0.8, 0.8, R(0, 0, 80, 80, "#f4efe2") + b, frame="wood")

    # ------------------------------------------------ rooms with a job of their own
    b = '<g filter="url(#glow)">' + T(150, 48, "GAME ON", 62, "#ff5fc4", "bauh", fit=276) + P("M16 82H284", "none", "#38cfff", 4) + "</g>"
    item("neon_game", 2.1, 0.7, '<g transform="scale(0.7)">%s</g>' % b, kind="wall", alpha=True, glow=1.15, y=2.65, px=260)
    b = R(0, 0, 280, 130, "#16152b") + "".join(R(x * 10, y * 10, 10, 10, c) for y, row in enumerate(["............................", "..gg....................yy..", ".gggg......rrr.........yyyy.", ".gwgw.....rrrrr........ywyw.", ".gggg.....rwrwr........yyyy.", ".g..g.....rrrrr.........yy..", "..........r.r.r.............", "....b.b.b.b.b.b.b.b.b.b.....", "............................", "............cc..............", "...........cccc.............", "..........cccccc............", "............................"]) for x, ch in enumerate(row) for c in [{"g": "#6fe06a", "r": "#ff5d6c", "y": "#ffd84a", "w": "#fff", "b": "#f2c9a0", "c": "#57c8ff"}.get(ch)] if c) + T(140, 122, "INSERT CHAIR TO CONTINUE", 9, "#fff", "mono")
    item("pixel", 2.8, 1.3, b, kind="paint", alpha=False, y=2.0, px=140)
    b = R(0, 0, 60, 84, "#222a35") + T(30, 10, "PHONE BOOTH", 8, "#f4efe2", "bc", ls=0.6) + R(14, 18, 32, 46, CORAL, 4) + R(18, 22, 24, 11, "#1b1b1d", 2) + "".join(C(22 + (i % 3) * 8, 39 + (i // 3) * 7, 2.3, "#f4efe2") for i in range(12)) + T(30, 71, "Please speak up.", 5, "#f4efe2", "geoi") + T(30, 77.4, "The chair is hard of hearing.", 3.8, SAND, "geoi")
    item("booth", 0.6, 0.84, b, frame="black")
    b = G(T(50, 10, "ring ring", 9, NAVY, "pen", rot=-6) + P("M10 26c10 -10 22 6 12 14s-18 -8 -4 -16s30 2 24 14", "none", CORAL, 1.4) + chair(74, 46, 26, TEAL) + T(38, 52, "on hold since 10:15", 6.6, "#555", "pen", fit=62) + "".join(L(14 + i * 4, 58, 14 + i * 4, 66, NAVY, 1) for i in range(4)) + L(12, 66, 30, 58, NAVY, 1) + star(60, 64, 5, "#f2c230") + T(88, 62, "press 1", 6, NAVY, "pen"))
    item("doodle", 1.0, 0.72, b, kind="paint", y=1.5)
    b = R(0, 0, 70, 100, "#f2e8cf") + T(35, 9, "MAIL GOES WHERE?", 7, NAVY, "bc", fit=62) + "".join(R(6, 15 + i * 13, 58, 11, c, 1.5) + T(10, 20.6 + i * 13, t, 5, "#fff", "bc", a="start", fit=50) for i, (t, c) in enumerate([("Bills: the plant", NAVY), ("Love letters: the copier", CORAL), ("Parcels that tick: outside", "#3f7f52"), ("Parcels that breathe: feed them", TEAL), ("Post for Dave: wrong building", "#7a5ea8")])) + R(20, 82, 30, 13, "#fff", 1, NAVY, 0.6) + P("M20 82L35 90L50 82", "none", NAVY, 0.6)
    item("mail", 0.7, 1.0, b, frame="sheet")
    b = R(0, 0, 60, 80, "#2f3d46") + T(30, 8, "SERVER ROOM", 7, "#7cf0c0", "mono", fit=52) + lines(30, 20, ["Do not touch.", "Do not whisper.", "Do not unplug to", "charge your phone."], 5.6, 7.4, "#f4efe2", "bc") + R(14, 50, 32, 20, "#10161a", 1.5) + "".join(C(19 + (i % 5) * 5.4, 55 + (i // 5) * 5, 1, ["#7cf0c0", "#ffcf4a", "#7cf0c0", "#ff6a5a"][i % 4]) for i in range(15)) + T(30, 75.4, "It knows your name.", 4, "#9fb3ba", "geoi")
    item("server", 0.6, 0.8, b, frame="sheet")
    b = G(C(40, 78, 30, "none", "#f4f2ea", 8) + C(140, 78, 30, "none", "#f4f2ea", 8) + P("M40 78L70 30H116L88 78H40M70 30L88 78M116 30L140 78M110 18H126M62 24H78", "none", "#f4f2ea", 8) + P("M76 138L90 122L104 138M76 156L90 140L104 156", "none", "#f4f2ea", 8), f="worn")
    item("bike", 1.8, 1.7, b, kind="floor", px=120)
    b = R(0, 0, 70, 90, "#fff") + T(35, 8, "HOW TO LOCK A BIKE", 6.6, NAVY, "bc", fit=62) + G(C(0, 0, 9, "none", NAVY, 1.6) + C(26, 0, 9, "none", NAVY, 1.6) + P("M0 0L9 -15H20L10 0H0M9 -15L10 0M20 -15L26 0", "none", CORAL, 1.8), 22, 40) + lines(35, 60, ["1. Lock the wheel.", "2. Lock the frame.", "3. Make sure it is not", "   somebody hiding."], 5.2, 6.8, NAVY, "bc")
    item("bike_rules", 0.7, 0.9, b, frame="sheet")
    b = R(0, 0, 66, 100, "#22313b") + T(33, 10, "QUIET PLEASE", 8, SAND, "geob", fit=56) + "".join(R(8 + i * 5.4, 60 - h_, 4.8, h_, c) for i, (h_, c) in enumerate([(30, CORAL), (34, TEAL), (28, SAND), (36, "#7a5ea8"), (31, "#f4efe2"), (35, CORAL), (29, "#6f9a5a"), (33, SAND), (30, TEAL)])) + R(6, 60, 54, 3, "#7d5a3a") + lines(33, 74, ["The books are", "pretending to sleep."], 5.6, 7.4, "#f4efe2", "geoi")
    item("quiet", 0.66, 1.0, b, frame="black")
    b = R(0, 0, 66, 100, "#f2d9b0") + lines(33, 14, ["A SHORT", "HISTORY", "OF SHELVES"], 10, 11, "#5a2f20", "geob", fit=56) + R(12, 48, 42, 3, "#5a2f20") + R(12, 62, 42, 3, "#5a2f20") + R(12, 76, 42, 3, "#5a2f20") + T(33, 90, "Book club reads it every year.", 4, "#5a2f20", "geoi", fit=58)
    item("shelves", 0.66, 1.0, b, frame="wood")
    b = R(0, 0, 90, 60, "#fffdf3") + T(45, 8, "HOW ARE WE FEELING TODAY?", 6, NAVY, "bc", fit=82)
    for i, (t, m) in enumerate([("Calm", "M-5 3C-2 6 2 6 5 3"), ("Very calm", "M-5 4H5"), ("Furniture", ""), ("Hunted", "M-4 6C-2 2 2 2 4 6")]):
        b += C(14 + i * 20.6, 28, 8.6, ["#f6d25a", "#a9dcc8", "#c98b4b", "#f0a08a"][i]) + G(C(-3, -2, 1.1, "#222") + C(3, -2, 1.1, "#222") + (P(m, "none", "#222", 0.9) if m else ""), 14 + i * 20.6, 28) + T(14 + i * 20.6, 42, t, 4.6, NAVY, "bc") + R(11.5 + i * 20.6, 47, 5, 5, "#fff", 0.6, NAVY, 0.5)
    b += P("M53.6 49L55.4 51.4L59.4 45", "none", CORAL, 1.2)
    item("mood", 0.9, 0.6, b, frame="tape")
    b = R(0, 0, 60, 80, "#fff") + "".join(T(30, y, s, sz, "#1b1b1d", "black") for s, sz, y in [("O", 17, 12), ("R D", 12, 27), ("I N A", 9, 40), ("R Y S T", 6.6, 50), ("O O L S A R E", 4.2, 58)]) + T(30, 66, "W A T C H I N G", 2.8, "#1b1b1d", "black") + T(30, 75, "Please cover one eye.", 3.6, CORAL, "geoi")
    item("eyechart", 0.6, 0.8, b, frame="sheet")
    b = R(0, 0, 100, 60, CREAM) + T(50, 9, "COFFEE SITUATION", 8, "#5a3520", "cg") + "".join(mug(14 + i * 18, 40, 19, ["#f3ddb8", "#e3b782", "#c98a4e", "#8f5426", "#2c1609"][i]) + T(12.5 + i * 18, 48, t, 4.4, "#5a3520", "bc") for i, t in enumerate(["Hopeful", "Fine", "Monday", "Audit", "Help"]))
    item("coffee", 1.0, 0.6, b, frame="tape")
    b = G(T(42, 12, "this stall is a listening partner", 6, "#333", "pen", rot=-2, fit=80) + T(40, 27, "REGIONAL MANAGER", 7.6, "#1d3f8f", "pen", fit=76) + T(46, 36, "of this toilet", 6.4, "#1d3f8f", "pen") + T(34, 50, "synergy", 10, CORAL, "pen", rot=-8) + chair(72, 58, 20, "#333"))
    item("graffiti", 0.9, 0.6, b, kind="paint", y=1.4)
    b = R(0, 0, 70, 50, "#f9f6ee") + T(35, 8, "LOCKER 14", 8, NAVY, "bc") + lines(35, 20, ["Whoever is in there:", "you have been in there", "for three days.", "We can hear the crisps."], 5.2, 7, "#333", "hand", fit=62)
    item("locker", 0.7, 0.5, b, frame="tape")
    b = R(0, 0, 60, 74, "#fff") + T(30, 8, "RECORDS", 9, NAVY, "bc", ls=1) + "".join(R(6, 15 + i * 11, 48, 9.4, "#eef0ea", 1) + T(9, 19.8 + i * 11, t, 4.4, NAVY, "bc", a="start", fit=42) for i, t in enumerate(["A-F  Awkward", "G-L  Gone", "M-R  Moved by itself", "S-Z  See under chair", "?      Do not open"]))
    item("records", 0.6, 0.74, b, frame="sheet")
    b = R(0, 0, 100, 34, NAVY) + T(50, 12, "MEETING IN PROGRESS", 10.5, CREAM, "bc", fit=90) + T(50, 25, "since 2019", 8, SAND, "geoi")
    item("progress", 1.0, 0.34, b, frame="sheet")
    b = R(0, 0, 110, 80, "#fbfbf8") + T(55, 10, "INTERVIEW QUESTIONS", 8, NAVY, "pen", fit=96) + "".join(T(6, 24 + i * 11, t, 6.2, c, "pen", a="start", fit=98) for i, (t, c) in enumerate([("1. Where do you see yourself?", "#2a4d8f"), ("2. Where do WE see you?", "#2a4d8f"), ("3. How long can you stand still?", "#2a4d8f"), ("4. Are you, or have you been, a lamp?", "#c4261d"), ("5. Can you start Monday?", "#2a4d8f")]))
    item("questions", 1.1, 0.8, b, frame="metal")

    # ------------------------------------------------ floor, lines
    item("band", 4.0, 0.26, R(-2, 0, 404, 18, TEAL) + R(-2, 21, 404, 5, CORAL), kind="paint", px=80)
    item("band_dots", 4.0, 0.3, "".join(C(10 + i * 20, 15, 5.5 if i % 2 else 8.5, [TEAL, CORAL, SAND, NAVY][i % 4]) for i in range(20)), kind="paint", px=110)
    stains("coffee_ring", 0.6, 0.5, "#5a3520", 2, 0.5, 8)
    r = random.Random(11)
    b = "".join(G(R(-9, -6.4, 18, 12.8, "#f8f6ef", 0.3) + "".join(L(-7, -4 + j * 2.4, 5 + (j * 37 % 4), -4 + j * 2.4, "#8f9499", 0.5) for j in range(4)), r.uniform(18, 142), r.uniform(16, 104), 1, r.uniform(0, 360)) for _ in range(9))
    item("papers", 1.6, 1.2, b, kind="floor", px=260)
    b = G("".join(G(C(0, 0, 7, "#f4f2ea", ry=11) + C(0, 17, 5, "#f4f2ea", ry=6), x, y, 1, 0) for x, y in [(20, 30), (48, 66), (20, 104), (48, 140), (20, 178), (48, 214)]), f="worn")
    item("steps", 0.7, 2.4, b, kind="floor", px=120)
    b = G(R(4, 4, 192, 92, "none", 10, "#f4f2ea", 6) + T(100, 50, "QUEUE HERE", 34, "#f4f2ea", "bc", fit=170), f="worn")
    item("queue", 2.0, 1.0, b, kind="floor", px=130)

    # ------------------------------------------------ the big plain panels
    b = T(200, 62, "TAKE A SEAT", 78, CREAM, "cg", fit=372) + R(20, 108, 360, 3, SAND) + T(200, 136, "(ask it first)", 40, SAND, "geoi")
    item("seat_big", 4.0, 1.75, b, alpha=True)
    b = "".join(G(a, 32 + i * 52, 118 + (i % 2) * 18) for i, a in enumerate([chair(0, 0, 66, CREAM), stool(0, 0, 50, SAND), lamp(0, 0, 84, CORAL), sofa(0, 0, 30, TEAL), plant(0, 0, 70)]))
    item("seat_row", 2.7, 1.6, b, alpha=True)
    b = T(150, 22, "HIGH SCORES", 30, "#ffd84a", "imp", ls=2) + "".join(T(20 + (i % 2) * 150, 48 + (i // 2) * 16, t, 12, c, "mono", a="start", fit=130) for i, (t, c) in enumerate([("1 LAMP ..... 999999", "#ff8ad4"), ("2 DAVE ...... 4100", "#7fe3ff"), ("3 LAMP ..... 999998", "#ff8ad4"), ("4 THE FERN ... 3950", "#8ef08a")]))
    item("hiscore", 3.0, 0.72, b, alpha=True)
    r = random.Random(40)
    rows = ["> scan --all-furniture", "chair_014 ............ ok", "chair_015 ............ ok", "chair_016 ............ ok", "chair_017 ............ who is that", "lamp_003 ............. ok", "lamp_004 ............. breathing", "plant_001 ............ refuses to answer", "> run", "  run: command not found", "> run faster_"]
    b = "".join(T(10, 9 + i * 12.6, t, 10.4, "#ffcf4a" if "who" in t or "breath" in t or "refuses" in t else "#59e6a0", "mono", a="start", fit=230) for i, t in enumerate(rows)) + "".join(R(262 + i * 18, 134 - h_, 12, h_, "#59e6a0", o=0.75) for i, h_ in enumerate([r.uniform(20, 120) for _ in range(16)]))
    item("terminal", 5.6, 1.42, b, kind="wall", glow=0.7, alpha=True)
    b = T(300, 30, "Fifty years of not being noticed.", 46, CREAM, "geoi", fit=580)
    item("slogan", 6.0, 0.62, b, alpha=True)
