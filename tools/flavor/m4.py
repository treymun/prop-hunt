"""The Playground: Stillwater Park, est. 1908. Run by the council on paper and by the ducks in practice."""
from kit import *

PINE, LEAF, CREAM, SUN, POND, RUST, INK = "#24503a", "#5fa04e", "#f8f2df", "#ffc83d", "#3f8fae", "#c8502e", "#1d2a26"


def tree(x, y, h, c=LEAF, k2="#7dbb62"):
    k = h / 40.0
    return G(R(-2.4, -16, 4.8, 16, "#7a5432") + C(0, -24, 12, c, ry=11) + C(-7, -20, 8, c) + C(7, -20, 8, c) + C(-4, -28, 6, k2, o=0.8) + C(5, -24, 4.4, k2, o=0.7), x, y, k)


def goose(x, y, h, flip=False):
    k = h / 50.0
    return G(P("M-20 -14C-22 -28 -4 -30 6 -24L22 -30C20 -16 8 -6 -6 -7C-14 -7 -19 -9 -20 -14Z", "#f4f4ee", "#c9ccc4", 0.8) + P("M-14 -18C-17 -30 -12 -40 -13 -46", "none", "#f4f4ee", 6, cap="round") + C(-14, -47, 4.6, "#f4f4ee") + poly([(-18, -48.6), (-26, -46), (-18, -44.6)], "#f0992a") + C(-15, -48.4, 1, "#111") + L(-16, -51, -12.4, -49.6, "#111", 0.9) + L(-4, -8, -4, 0, "#f0992a", 1.8) + L(3, -8, 3, 0, "#f0992a", 1.8), x, y, k, flip=flip)


def bin_(x, y, h, c="#6f7f86"):
    k = h / 44.0
    return G(P("M-13 -32H13L11 0H-11Z", c) + "".join(L(q, -30, q * 0.86, -2, "#4d5a60", 1.2) for q in (-8, -3, 3, 8)) + R(-15, -37, 30, 6, "#8a9aa0", 2) + P("M-5 -37C-5 -42 5 -42 5 -37", "none", "#8a9aa0", 2) + eyes(0, -22, 4.2), x, y, k)


def draw():
    # ------------------------------------------------ the boards that were blank until now
    b = R(0, 0, 190, 96, "#cfe3b4") + P("M88 0H102V96H88ZM0 42H190V54H0Z", "#e6dcc0") + P("M102 80H146V86H102Z", "#e6dcc0")
    b += R(106, 56, 34, 22, "#b58a5c", 2) + R(146, 56, 22, 22, "#59656c", 2) + P("M148 82H180V94H148Z", POND) + R(128, 8, 22, 18, "#e8eef0", 1) + R(156, 4, 22, 34, "#b9b9ac", 2) + R(14, 8, 56, 30, "#a8cf8c", 2) + R(6, 60, 30, 32, "#98c07c", 2) + R(44, 58, 38, 22, "#b4d795", 2)
    b += "".join(tree(x, y, 12) for x, y in [(8, 30), (76, 20), (80, 92), (40, 56), (112, 30), (120, 40), (182, 52), (4, 58), (54, 92)]) + G(chair(0, 0, 12, "#7a4a2a"), 24, 30) + duck(156, 92, 9) + duck(168, 93, 7) + duck(176, 88, 6, flip=True)
    for x, y, t in [(123, 68, "PLAYGROUND"), (157, 68, "COURT"), (139, 17, "TOILETS"), (167, 22, "YARD"), (42, 24, "PICNIC LAWN"), (21, 76, "GARDEN"), (63, 69, "FAMILIES"), (164, 88, "")]:
        b += R(x - len(t) * 1.75 - 1.5, y - 3.2, len(t) * 3.5 + 3, 6.4, CREAM, 1.4, o=0.9) + T(x, y, t, 5, INK, "bc") if t else ""
    b += C(95, 88, 5, RUST) + T(95, 88.2, "X", 7, "#fff", "imp") + T(95, 76, "YOU ARE HERE", 5.4, RUST, "imp") + T(95, 71, "(probably)", 4.4, RUST, "hand") + T(95, 5.6, "STILLWATER PARK", 8, PINE, "rock", fit=80) + T(145, 92, "ducks not to scale", 3.8, INK, "hand", a="end")
    item("map", 1.9, 0.96, b, frame="board", px=520)
    b = R(0, 0, 210, 112, "#e9f2ee") + R(0, 0, 210, 18, PINE) + T(105, 9.6, "DUCKS OF THE POND", 12, CREAM, "rock", fit=180)
    for i, (n, s, art) in enumerate([("Gerald", "Founder. Bites.", duck(0, 0, 24)), ("Susan", "Runs the cafe", duck(0, 0, 24) + P("M-6 -22L6 -22L4 -29H-4Z", "#fff")), ("Not a Duck", "We have asked", goose(2, 0, 30)), ("Keith", "Plastic. Nobody tell him", G(duck(0, 0, 24), o=0.96) + T(-2, -7, "MADE IN", 2.6, INK, "bc") + T(-2, -4, "HULL", 2.6, INK, "bc")), ("?", "Was here yesterday", G(duck(0, 0, 24), f="", o=0.16))]):
        x = 23 + i * 41
        b += R(x - 18, 25, 36, 48, "#fff", 2, "#b9cdc4", 0.8) + R(x - 16, 27, 32, 36, "#a9d6e6", 1) + P("M%g 56q8 -3 16 0t16 0V63h-32Z" % (x - 16), POND) + G(art, x, 59) + T(x, 81, n, 8, PINE, "geob", fit=38) + T(x, 90, s, 5.2, INK, "geoi", fit=39)
    b += T(105, 104, "Please do not feed them. They have accounts at the kiosk.", 6.2, RUST, "bc", fit=196)
    item("ducks", 2.1, 1.12, b, frame="board", px=420)
    b = R(0, 0, 130, 82, "#2f6f8f") + "".join(L(47 + i * 18, 14, 47 + i * 18, 68, CREAM, 2) + L(29, 32 + i * 18, 83, 32 + i * 18, CREAM, 2) for i in range(2))
    for i, c in enumerate("XODOXDODX"):
        x, y = 38 + (i % 3) * 18, 23 + (i // 3) * 18
        b += (L(x - 5, y - 5, x + 5, y + 5, SUN, 3) + L(x + 5, y - 5, x - 5, y + 5, SUN, 3)) if c == "X" else C(x, y, 5.4, "none", "#ff8a6a", 3) if c == "O" else duck(x, y + 6, 11)
    b += T(106, 30, "NOBODY", 8, CREAM, "kid") + T(106, 41, "WINS", 8, CREAM, "kid") + T(106, 54, "(the duck)", 6, SUN, "kid")
    item("ttt", 1.3, 0.82, b, frame="", px=330)
    b = R(0, 0, 130, 82, "#57b7d8") + rays(65, 92, 120, 16, "#8fd3ea") + C(65, 50, 25, SUN) + eyes(65, 44, 7) + P("M53 58Q65 70 77 58", "none", RUST, 3) + T(65, 12, "PEEKABOO", 13, CREAM, "kid", stroke=PINE, sw=3) + T(65, 12, "PEEKABOO", 13, CREAM, "kid")
    item("peek", 1.3, 0.82, b, frame="", px=330)
    b = R(0, 0, 212, 112, "#26374a") + R(4, 4, 204, 104, "none", 2, SUN, 1.6) + G(R(-16, -5, 32, 5, "#b9c4c8") + R(-13, -10, 26, 5, "#cfd8db") + person(0, -10, 44, "#b9c4c8", "#9aa7ad", "#b9c4c8", "#a9b5ba", 0) + C(15, -34, 6, "#d8752e"), 36, 98) + T(134, 30, "HOME OF THE", 12, CREAM, "bc") + T(134, 54, "STILLWATER STATUES", 24, SUN, "imp", fit=142) + T(134, 78, "Undefeated since 1962.", 10, CREAM, "bc") + T(134, 91, "Also unmoved since 1962.", 10, CREAM, "bc")
    item("statues", 2.12, 1.12, b, frame="metal", px=330)
    b = R(0, 0, 170, 112, "#dceef2") + P("M0 74q21 -8 42 0t42 0t42 0t44 0V112H0Z", POND) + duck(48, 86, 40) + duck(96, 90, 30) + duck(132, 92, 40, flip=True) + T(85, 15, "WE ARE WATCHING YOU", 14, RUST, "imp", fit=152) + T(85, 29, "- the management", 9, INK, "hand")
    item("watch", 1.7, 1.12, b, frame="", px=260)
    b = R(0, 0, 180, 80, "#2c3a34") + T(12, 11, "TO DO", 11, SUN, "kid", a="start") + "".join(T(12, 25 + i * 9.6, t, 6.6, CREAM, "kid", a="start", fit=156) for i, t in enumerate(["1. Cut the grass", "2. Ask the gnomes to help", "3. Gnomes did not help", "4. Count gnomes: 6", "5. Count gnomes again: 7", "6. Lock the shed"]))
    item("todo", 1.8, 0.8, b, frame="wood", px=300)

    # ------------------------------------------------ painted on the toilet block
    b = "<defs>" + grad("sk", "#8fd0ea", "#f7e6b8") + "</defs>" + R(0, 0, 420, 130, "url(#sk)") + C(346, 34, 18, "#fff1b8") + P("M0 50C60 32 120 44 190 36C260 28 330 46 420 34V130H0Z", "#86b86a") + "".join(tree(x, y, h) for x, y, h in [(26, 58, 46), (92, 52, 34), (256, 50, 38), (396, 54, 48), (316, 52, 30)]) + P("M0 62C80 52 160 66 240 58C310 52 370 64 420 56V130H0Z", POND) + "".join(P("M%d %dh%d" % (x, y, w), "none", "#8fcbe0", 2.4, o=0.7) for x, y, w in [(40, 78, 40), (150, 84, 60), (290, 74, 50), (350, 104, 44), (90, 116, 70), (230, 120, 40)])
    b += duck(112, 112, 60) + duck(184, 102, 42) + duck(230, 108, 34) + duck(268, 112, 28) + stool(318, 100, 32, "#8a5a34") + goose(52, 124, 44) + "".join(P("M%d 130C%d 106 %d 90 %d 78" % (x, x, x + 4, x + 8), "none", "#4c7a3c", 4) + R(x + 5, 68, 5, 16, "#7a4a2a", 2.5) for x in (6, 22, 378, 396, 410))
    b += T(210, 15, "EVERYBODY WAIT THEIR TURN", 17, "#fff", "kid", stroke=PINE, sw=4, fit=270) + T(210, 15, "EVERYBODY WAIT THEIR TURN", 17, "#fff", "kid", fit=270) + T(372, 125, "painted by Class 4, and Gerald", 7, "#fff", "hand", a="end")
    item("mural", 4.2, 1.3, b, kind="paint", alpha=False, px=230)
    b = '<g filter="url(#rough)">' + C(140, 90, 74, "#ffb347") + C(140, 90, 58, "#ff6f5e") + "</g>" + bin_(140, 172, 128) + T(140, 24, "THE BIN SAW", 30, INK, "show", rot=-3, fit=220) + T(142, 188, "EVERYTHING", 32, INK, "show", rot=2, fit=220)
    item("binart", 2.8, 2.0, b, kind="paint", px=210)

    # ------------------------------------------------ posters and notices
    def poster(name, a, c, title, rows, art, tc=CREAM, w=0.7, h=1.0):
        b = R(0, 0, 70, 100, a) + R(0, 62, 70, 38, c) + art + lines(35, 73, title, 11.4, 11, tc, "show", fit=62) + lines(35, 74 + 11 * len(title) - 2, rows, 5, 6.2, tc, "bc", fit=62)
        item(name, w, h, b, frame="pin")
    poster("ev_fete", "#f4c95a", RUST, ["SUMMER FETE"], ["Cakes. Games. A very big marrow.", "Find it first and it is yours."], G(P("M-22 0C-26 -14 24 -20 26 -6C26 6 -18 10 -22 0Z", "#5fa04e") + P("M-18 -2C-6 -10 12 -12 22 -8", "none", "#8cc46d", 2.4) + eyes(4, -5, 4), 34, 44) + "".join(poly([(6 + i * 12, 6), (16 + i * 12, 6), (11 + i * 12, 16)], [RUST, PINE, POND][i % 3]) for i in range(5)) + L(2, 6, 68, 6, INK, 0.8))
    poster("ev_yoga", "#bfe0d2", PINE, ["PARK YOGA"], ["Be a tree.", "Last week one of you was a very good tree."], tree(50, 60, 46) + person(22, 60, 34, top=RUST) + L(22, 36, 14, 24, "#f2c9a0", 2.4) + L(22, 36, 30, 24, "#f2c9a0", 2.4))
    poster("ev_band", "#26374a", "#7c2f4f", ["BRASS BAND"], ["Sundays at 3. Bring your own chair.", "Check that it is a chair."], G(P("M-16 -4H2C10 -4 12 -12 22 -16V14C12 10 10 2 2 2H-16Z", SUN) + C(-16, -1, 3, "#c98f1f"), 34, 38, 1.3) + "".join(T(x, y, "♪", 12, CREAM, "geo") for x, y in [(12, 16), (56, 14), (60, 54)]))
    poster("ev_hide", PINE, "#152f22", ["HIDE & SEEK", "FINAL 1974"], ["STILL GOING"], "".join(tree(x, 60, h) for x, h in [(12, 34), (36, 48), (60, 38)]) + eyes(36, 36, 4.2) + eyes(13, 42, 2.6), w=0.7)
    b = R(0, 0, 60, 80, "#fff8e6") + T(30, 9, "LOST KITE", 12, RUST, "kid", fit=52) + G(poly([(0, -18), (13, 0), (0, 20), (-13, 0)], "#e4573d") + L(0, -18, 0, 20, INK, 0.8) + L(-13, 0, 13, 0, INK, 0.8) + P("M0 20C8 26 -6 30 4 36", "none", INK, 0.9), 30, 38, 0.9, 12) + T(30, 70, "it is in the tree. we can see it.", 4.4, INK, "kid", fit=54) + T(30, 75.6, "we just cannot have it", 4.4, INK, "kid", fit=54)
    item("lostkite", 0.6, 0.8, b, frame="tape")
    def notice(name, head, rows, art="", c=PINE, w=0.62, h=0.46):
        W, H = w * 100, h * 100
        b = R(0, 0, W, H, c) + R(1.4, 1.4, W - 2.8, H - 2.8, "none", 1, CREAM, 0.7) + art + T(W / 2, 10 if not art else 10, head, 8, CREAM, "rock", fit=W - 8) + lines(W / 2, H - 4 - 6 * len(rows) + 3, rows, 4.8, 6, CREAM, "geo", fit=W - 8)
        item(name, w, h, b, frame="metal")
    notice("n_grass", "KEEP OFF THE GRASS", ["The grass would like", "you to keep off it."], G("".join(P("M%d 0C%d -6 %d -10 %d -12" % (q, q, q + 1, q + 3), "none", "#8cc46d", 1.6) for q in range(-20, 22, 5)) + eyes(0, -3, 2.6), 31, 28))
    notice("n_ducks", "DO NOT FEED THE DUCKS", ["They have had enough", "from you, Brian."], duck(31, 30, 15))
    notice("n_statue", "PLEASE DO NOT POSE", ["The real statues are", "losing confidence."], G(R(-6, -3, 12, 3, "#b9c4c8") + person(0, -3, 14, "#b9c4c8", "#9aa7ad", "#b9c4c8", "#a9b5ba"), 31, 30))
    notice("n_dogs", "DOGS WELCOME", ["Cats by appointment.", "Geese: no."], G(C(0, -5, 6, "#b5783f") + C(-6, -6, 2.6, "#7c4f28", ry=4.4) + C(6, -6, 2.6, "#7c4f28", ry=4.4) + C(0, -3, 1.4, "#111") + eyes(0, -7, 1.8), 31, 30))
    notice("n_flush", "PLEASE FLUSH", ["Unless somebody is", "being the toilet."], G(R(-7, -13, 14, 6, "#eef3f5", 1) + P("M-8 -7H8C8 -1 4 0 3 3H-3C-4 0 -8 -1 -8 -7Z", "#eef3f5") + eyes(0, -10, 1.8), 31, 28), POND)
    notice("n_wash", "WASH YOUR HANDS", ["The soap is the pink one.", "The other pink one is Dave."], G(R(-5, -12, 10, 12, "#e88fb0", 2) + R(-2, -16, 4, 4, "#e88fb0") + eyes(0, -6, 2), 31, 30), POND)
    item("gr_a", 0.5, 0.3, T(25, 10, "I hid in here for", 5, INK, "ink") + T(25, 17, "40 minutes.", 5, INK, "ink") + T(25, 25, "it was just closed", 4, "#2a4d8f", "pen"), kind="paint", px=520)
    item("gr_b", 0.46, 0.34, G(duck(0, 0, 16), 23, 20, f="rough") + T(23, 28, "Gerald woz ere", 5, RUST, "pen"), kind="paint", px=520)
    item("gr_c", 0.5, 0.3, T(25, 9, "door 2 is", 6, "#2f6f3f", "pen") + T(25, 17, "NOT A DOOR", 7, "#2f6f3f", "pen") + T(25, 25, "(it is)", 4, INK, "ink"), kind="paint", px=520)
    item("band_duck", 4.0, 0.24, P("M0 18q10 -5 20 0t20 0t20 0t20 0t20 0t20 0t20 0t20 0t20 0t20 0t20 0t20 0t20 0t20 0t20 0t20 0t20 0t20 0t20 0t20 0V24H0Z", POND) + "".join(duck(26 + i * 50, 20, 15 if i % 3 else 18, flip=i == 5) for i in range(8)), kind="paint", px=160)

    # ------------------------------------------------ cloth
    def post(name, a, c, rows, sub, art):
        b = R(0, 0, 60, 150, a) + art + P("M0 96Q30 88 60 96V150H0Z", c) + lines(30, 110, rows, 13, 13, CREAM, "rock", fit=52) + T(30, 111 + 13 * len(rows), sub, 6, SUN, "bc", fit=52)
        item(name, 0.6, 1.5, b, kind="cloth", alpha=False, px=200)
    post("post_a", "#a9d6e6", PINE, ["STILLWATER", "PARK"], "EST. 1908", P("M0 74q10 -4 20 0t20 0t20 0V100H0Z", POND) + duck(30, 80, 44))
    post("post_b", SUN, RUST, ["SUMMER", "FETE"], "be there. stay there.", "".join(poly([(2 + i * 12, 4), (12 + i * 12, 4), (7 + i * 12, 16)], [RUST, PINE, POND][i % 3]) for i in range(5)) + gnome(30, 86, 60))
    post("post_c", "#d9ebc4", "#4c7a3c", ["PLEASE", "BE STILL"], "you will see more", tree(30, 88, 66) + eyes(30, 46, 5))
    b = R(0, 0, 360, 60, RUST) + R(4, 4, 352, 52, "none", 0, SUN, 2) + T(180, 24, "HIDE AND SEEK FETE TODAY", 26, CREAM, "rock", fit=246) + T(180, 45, "Ready or not. Mostly not.", 12, SUN, "bc") + duck(28, 48, 34) + duck(332, 48, 34, flip=True)
    item("gate", 3.6, 0.6, b, kind="cloth", alpha=False, px=200)

    # ------------------------------------------------ chalk on the paths
    ck = "#fbfaf2"

    def chalk(name, w, h, body, px=110):
        item(name, w, h, G(body, f="chalk"), kind="floor", px=px)
    b = ""
    y = 400
    for i, row in enumerate([["1"], ["2"], ["3", "4"], ["5"], ["6", "7"], ["8"]]):
        y -= 56
        for j, n in enumerate(row):
            x = 55 - len(row) * 25 + j * 50
            b += R(x + 2, y, 46, 52, "none", 0, [ck, "#ffd2e0", "#bfe8ff", "#fff0a8"][i % 4], 3) + T(x + 25, y + 27, n, 30, ck, "kid")
    b += C(55, 34, 24, "none", "#fff0a8", 3) + T(55, 30, "HOME", 12, ck, "kid") + T(55, 42, "stay here", 8, ck, "kid")
    chalk("c_hop", 1.1, 4.0, b)
    chalk("c_sun", 1.7, 1.7, C(85, 85, 36, "none", "#fff0a8", 5) + "".join(L(85 + math.cos(a) * 46, 85 + math.sin(a) * 46, 85 + math.cos(a) * 72, 85 + math.sin(a) * 72, "#fff0a8", 5) for a in [i * math.pi / 5 for i in range(10)]) + C(73, 78, 4, ck) + C(97, 78, 4, ck) + P("M68 94Q85 112 102 94", "none", "#ffd2e0", 4))
    chalk("c_duck", 1.9, 1.5, P("M30 92C30 70 60 66 74 74C70 40 112 30 122 58L146 62L124 74C124 84 118 88 116 92C112 122 40 124 30 92Z", "none", "#fff0a8", 5) + C(104, 54, 4, ck) + P("M50 92C64 104 86 100 92 88", "none", "#fff0a8", 4) + T(95, 138, "Gerald", 16, ck, "kid"))
    chalk("c_outline", 1.9, 1.7, P("M50 20H84L80 78H116L122 88L120 138H110L108 98H62L58 138H48L52 84Z", "none", ck, 5) + T(138, 40, "it was", 12, "#ffd2e0", "kid") + T(138, 54, "right here", 12, "#ffd2e0", "kid") + T(84, 158, "chair, 3:15 pm", 12, ck, "kid"))
    chalk("c_snail", 2.1, 1.5, P("M22 118H168C186 118 188 92 178 84M66 116C30 96 40 40 92 42C138 44 140 108 96 108C64 108 64 66 94 66C116 66 116 92 96 92", "none", "#bfe8ff", 5) + L(176, 84, 170, 62, "#bfe8ff", 4) + L(184, 86, 190, 64, "#bfe8ff", 4) + C(170, 60, 4, ck) + C(190, 62, 4, ck) + P("M176 108Q182 112 186 106", "none", "#ffd2e0", 3) + T(105, 138, "fastest in the park", 12, ck, "kid"))
    chalk("c_start", 4.4, 0.9, L(4, 20, 436, 20, ck, 7) + L(4, 32, 436, 32, ck, 3) + T(120, 62, "START", 38, "#fff0a8", "kid") + T(320, 62, "(or don't)", 24, ck, "kid"))
    chalk("c_ducks", 2.2, 0.8, T(84, 40, "DUCKS", 40, "#fff0a8", "kid", fit=140) + P("M166 40H206M190 24L208 40L190 56", "none", ck, 6))
    chalk("c_count", 1.6, 1.4, T(80, 24, "I COUNTED", 18, ck, "kid") + "".join(G("".join(L(q * 8, 0, q * 8, 26, "#bfe8ff", 3) for q in range(4)) + L(-5, 22, 30, 4, "#ffd2e0", 3), 18 + (i % 3) * 46, 44 + (i // 3) * 38) for i in range(6)) + T(80, 128, "nobody came", 14, ck, "kid"))
    chalk("c_worm", 3.0, 0.7, P("M14 44C34 4 54 4 74 40S114 70 134 36S174 2 194 36S234 66 262 34", "none", "#ffd2e0", 9) + C(270, 30, 10, "none", "#ffd2e0", 5) + C(268, 28, 2.4, ck) + C(275, 28, 2.4, ck), 90)
    chalk("c_flower", 1.2, 1.2, "".join(C(60 + math.cos(i * math.pi / 3) * 27, 60 + math.sin(i * math.pi / 3) * 27, 16, "none", "#ffd2e0", 4) for i in range(6)) + C(60, 60, 14, "none", "#fff0a8", 5))
    ring = C(150, 150, 146, PINE) + C(150, 150, 134, "none", SUN, 4) + C(150, 150, 96, "#a9d6e6") + P("M55 164q16 -7 32 0t32 0t32 0t32 0t32 0t30 0A96 96 0 0 1 55 164Z", POND) + duck(150, 182, 96) + T(150, 40, "STILLWATER", 26, CREAM, "rock", fit=150) + T(150, 266, "PLEASE REMAIN", 18, CREAM, "rock", fit=130) + T(34, 154, "19", 24, SUN, "rock") + T(266, 154, "08", 24, SUN, "rock")
    item("crest", 3.0, 3.0, G(ring, f="worn"), kind="floor", px=150)
    item("court", 2.6, 2.6, G(C(130, 130, 126, "none", "#e8e4d4", 5) + person(130, 214, 150, "#e8e4d4", "#e8e4d4", "#e8e4d4", "#e8e4d4", smile=False) + R(92, 214, 76, 12, "#e8e4d4") + T(130, 40, "STATUES", 26, SUN, "imp", fit=130), f="veryworn"), kind="floor", px=120)
    steps = ""
    for i in range(9):
        steps += G(P("M0 0L-7 -14M0 0L0 -17M0 0L7 -14M-7 -14Q-3 -10 0 -17Q3 -10 7 -14", "none", "#3c3a30", 2.6, o=0.65), 24 if i % 2 else 46, 290 - i * 32, 1, -8 if i % 2 else 8)
    item("ducksteps", 0.7, 3.0, steps, kind="floor", px=120)
    r = random.Random(8)
    item("leaves", 1.8, 1.4, "".join(G(P("M0 0C6 -6 12 -4 16 0C12 5 6 6 0 0Z", r.choice(["#c9772a", "#d9a03a", "#8f5a26", "#a8b04a"])) + L(0, 0, 16, 0, "#6b4520", 0.7), 90 + r.gauss(0, 34), 70 + r.gauss(0, 26), r.uniform(0.6, 1.1), r.uniform(0, 360)) for _ in range(40)), kind="floor", px=130)
    item("petals", 1.6, 1.2, "".join(C(80 + r.gauss(0, 32), 60 + r.gauss(0, 24), 2.4, r.choice(["#e98aa0", "#f6c7d2", "#f2a7b8"]), ry=1.7) for _ in range(60)), kind="floor", px=130)
    stains("burnt", 1.2, 1.0, "#1b1714", 3, 0.5, 5)
    stains("puddle", 1.6, 1.1, "#2d3a40", 3, 0.55, 9)
