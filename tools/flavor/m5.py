"""The School: HIDEWELL SCHOOL, home of the Chameleons. Motto: SEMPER IMMOBILIS (always still).
Four houses: Chair, Lamp, Barrel and Cactus."""
from kit import *

NAVY, GOLD, CREAM, GREEN, RED, SKY, INK = "#1f3358", "#f2bf3c", "#f8f3e2", "#3f9a55", "#c8402f", "#57b0d8", "#1c222c"


def barrel(x, y, h, c="#a8642f"):
    k = h / 44.0
    return G(P("M-14 0C-19 -14 -19 -28 -14 -42H14C19 -28 19 -14 14 0Z", c) + "".join(P("M%d -42C%d -28 %d -14 %d 0" % (q, q * 1.35, q * 1.35, q), "none", shade(c, 0.72), 1.2) for q in (-8, 0, 8)) + R(-16.6, -13, 33.2, 4, "#59606a") + R(-16.6, -33, 33.2, 4, "#59606a"), x, y, k)


def cactus(x, y, h, face=False):
    k = h / 50.0
    return G(R(-9, -12, 18, 12, "#c8683a", 1) + R(-11, -14, 22, 4, "#d97c4c", 1) + P("M-6 -14V-40C-6 -50 6 -50 6 -40V-14Z", "#3f8f4e") + P("M-6 -24H-13V-34M6 -20H14V-31", "none", "#3f8f4e", 6) + "".join(L(q, -20 - i * 8, q + 2, -22 - i * 8, "#cfe8c8", 0.8) for i in range(3) for q in (-3, 2)) + (eyes(0, -36, 3) if face else ""), x, y, k)


def shield(x, y, k=1.0, word=True):
    """The school's arms: a chair, a lamp, a barrel and a cactus, with a chameleon across the top."""
    b = P("M-50 -56H50V8C50 40 22 58 0 70C-22 58 -50 40 -50 8Z", GOLD) + P("M-46 -52H46V8C46 37 20 54 0 65C-20 54 -46 37 -46 8Z", NAVY) + P("M0 -20H46V8C46 37 20 54 0 65Z", RED) + P("M-46 -20H0V22H-46Z", GREEN) + P("M0 -20H46V22H0Z", NAVY) + P("M-46 22H0V65C-18 55 -42 42 -46 22Z", "#8a5a34") + P("M0 22H46C42 42 18 55 0 65Z", RED)
    b += P("M-46 -20H46M0 -20V65M-46 22H46", "none", GOLD, 2.4) + chair(-22, 18, 30, CREAM) + lamp(22, 18, 32, CREAM, True) + barrel(-18, 51, 24, "#d9a35c") + cactus(17, 50, 26) + chameleon(0, -24, 25, GREEN, GOLD)
    if word:
        b += P("M-66 66L66 66L58 76L66 86H-66L-58 76Z", CREAM, GOLD, 1) + T(0, 76.6, "SEMPER IMMOBILIS", 10.4, NAVY, "rock", fit=104)
    return G(b, x, y, k)


def flask(x, y, h, c="#7fe0a0"):
    k = h / 40.0
    return G(P("M-4 -38H4V-24L14 -3C15 -1 14 0 12 0H-12C-14 0 -15 -1 -14 -3L-4 -24Z", "#eaf4f6", "#8fa8b0", 1) + P("M-8.6 -13H8.6L13 -3.6C13.6 -2 13 -1 12 -1H-12C-13 -1 -13.6 -2 -13 -3.6Z", c) + C(-3, -7, 1.6, "#fff", o=0.7) + C(4, -10, 1.2, "#fff", o=0.7) + R(-5.4, -40, 10.8, 3, "#8fa8b0", 1), x, y, k)


def draw():
    # ------------------------------------------------ the school's own things
    item("crest", 1.5, 1.6, shield(75, 66, 1.02), kind="paint", y=2.5, px=300)
    b = C(160, 160, 156, NAVY) + C(160, 160, 146, "none", GOLD, 5) + C(160, 160, 112, CREAM) + shield(160, 154, 1.2, False) + "".join(G(T(0, 0, ch, 24, GOLD, "rock"), 160 + math.sin(a) * 129, 160 - math.cos(a) * 129, 1, math.degrees(a)) for ch, a in [(ch, (i - 6.5) * 0.17) for i, ch in enumerate("HIDEWELL SCHOOL")]) + "".join(G(T(0, 0, ch, 19, CREAM, "rock"), 160 + math.sin(a) * 129, 160 + math.cos(a) * 129, 1, -math.degrees(a)) for ch, a in [(ch, (i - 7) * 0.145) for i, ch in enumerate("ALWAYS STILL 1931")])
    item("floor_crest", 3.2, 3.2, G(b, f="worn"), kind="floor", px=180)
    b = chameleon(128, 240, 156, GREEN, GOLD) + P("M14 246H540", "none", NAVY, 10) + T(380, 60, "HOME OF THE", 30, NAVY, "bc", a="middle", fit=240) + T(390, 112, "CHAMELEONS", 62, GOLD, "imp", stroke=NAVY, sw=9, fit=290) + T(390, 112, "CHAMELEONS", 62, GOLD, "imp", fit=290) + T(404, 164, "You will not see us coming.", 19, NAVY, "cg", fit=240) + T(404, 190, "You will not see us leaving.", 19, NAVY, "cg", fit=240)
    item("gym", 5.6, 2.6, b, kind="paint", y=2.6, px=170)
    item("court", 3.4, 3.4, G(C(170, 170, 164, "none", NAVY, 7) + C(170, 170, 148, GOLD, o=0.9) + chameleon(160, 236, 170, GREEN, NAVY) + T(170, 284, "STAY STILL", 28, NAVY, "imp"), f="worn"), kind="floor", px=130)
    for nm, word, c, c2, art, mot in [("chair", "CHAIR", GREEN, "#2c6f3c", chair(45, 96, 60, CREAM), "We support you"), ("lamp", "LAMP", "#2f62a8", "#1f4379", lamp(45, 98, 64, CREAM, True), "Often bright"), ("barrel", "BARREL", "#9a5a2c", "#6e3d1b", barrel(45, 96, 56, "#d9a35c"), "Hard to move"), ("cactus", "CACTUS", RED, "#8f2a1f", cactus(45, 98, 62, True), "Please do not hug")]:
        b = R(0, 0, 90, 200, c) + P("M0 130L45 152L90 130V200H0Z", c2) + P("M0 126L45 148L90 126", "none", GOLD, 3) + C(45, 66, 37, c2) + C(45, 66, 37, "none", GOLD, 2) + art + T(45, 170, word, 18, GOLD, "imp", fit=76) + T(45, 186, mot, 8.4, CREAM, "geoi", fit=78) + T(45, 18, "HOUSE", 9, CREAM, "bc", ls=3)
        item("h_" + nm, 0.9, 2.0, b, kind="cloth", alpha=False, px=190)
    for nm, yr, what, c in [("a", "1974", "REGIONAL HIDE & SEEK", NAVY), ("b", "1988", "STANDING STILL (TEAM)", RED), ("c", "2019", "NOBODY FOUND US", GREEN)]:
        b = poly([(0, 0), (120, 0), (120, 130), (60, 160), (0, 130)], c) + P("M6 0V126L60 153L114 126V0", "none", GOLD, 2.4) + T(60, 26, "CHAMPIONS", 17, GOLD, "imp", fit=100) + T(60, 66, yr, 42, CREAM, "imp") + lines(60, 104, [what], 11, 11, CREAM, "bc", fit=100) + star(60, 126, 9, GOLD)
        item("champ_" + nm, 1.2, 1.6, b, kind="cloth", px=170)

    # ------------------------------------------------ class photographs, portraits, honours
    r = random.Random(31)
    for nm, title, extra in [("photo_a", "CLASS 3B, 1987 (two are missing. look again)", [(5, 1, lambda x, y: lamp(x, y, 30, "#e6c65a", False)), (2, 0, lambda x, y: plant(x, y, 24))]), ("photo_b", "STAFF, 2004 (the chair is the deputy head)", [(4, 0, lambda x, y: G(chair(0, 0, 26, "#8a4b2a") + eyes(0, -12, 2.4), x, y))]), ("photo_c", "HIDE & SEEK FIRST TEAM (not pictured)", None)]:
        b = R(0, 0, 130, 86, "#1b1611") + R(6, 6, 118, 66, "#b9c8cf") + R(6, 46, 118, 26, "#8fa486") + R(6, 12, 118, 22, "#a8624a") + "".join(R(12 + i * 24, 16, 14, 14, "#cfe3ea") for i in range(5))
        if extra is None:
            b += R(30, 62, 70, 4, "#7a5432") + R(34, 58, 62, 4, "#8a6440") + G(R(-9, -6, 18, 6, CREAM) + T(0, -3, "1st XI", 4.6, INK, "bc"), 65, 58)
        else:
            for row in (1, 0):
                for i in range(9):
                    x, y = 14 + i * 12.8 + (3 if row else 0), 70 - row * 12
                    sub = [f for q, rw, f in extra if q == i and rw == row]
                    b += sub[0](x, y) if sub else person(x, y, 28 + r.uniform(-2, 3), r.choice(["#f2c9a0", "#c98f63", "#8f5f3e", "#e7b48d"]), r.choice(["#3a2618", "#7a4a26", "#1d1a18", "#c98b3a"]), NAVY if nm == "photo_a" else r.choice(["#59606a", "#7a3f4a", "#4a6a52", "#8a7a52"]), "#39404a", i % 3, r.random() > 0.3)
        b += T(65, 79, title, 5.2, "#d9cdae", "geoi", fit=118)
        item(nm, 1.3, 0.86, b, frame="black", px=330)
    portrait("founder", suit(50, 76, "#3a2f28", NAVY) + cactus(50, 66, 50, True) + P("M40 34Q50 41 60 34", "none", "#2a1a12", 3), "Dame Prudence Spine, head 1931 to 1968")
    portrait("head", suit(50, 76, "#23304a", GOLD) + R(36, 24, 28, 40, "#8a9aa4", 2) + "".join(R(38.5, 27 + i * 12, 23, 10, "#a9b7bf", 1) + R(47, 31 + i * 12, 6, 2, "#59666e") for i in range(3)) + eyes(50, 32, 3.4), "Mr Cabinet, head since 2011")
    b = R(0, 0, 130, 160, "#5a3620") + R(5, 5, 120, 150, "#6b4228") + T(65, 17, "ROLL OF HONOUR", 12, GOLD, "rock", fit=106) + T(65, 28, "Longest time standing still", 6, CREAM, "geoi") + L(16, 34, 114, 34, GOLD, 0.8) + "".join(T(14, 43 + i * 10.4, a, 6.2, GOLD, "geo", a="start") + T(40, 43 + i * 10.4, n, 6.2, CREAM, "geo", a="start", fit=52) + T(116, 43 + i * 10.4, t, 6.2, GOLD, "geo", a="end") for i, (a, n, t) in enumerate([("1952", "E. Cupboard", "2 h"), ("1961", "P. Stand", "3 h"), ("1974", "T. Barrel", "9 h"), ("1983", "The lamp", "1 yr"), ("1996", "S. Still", "4 h"), ("2003", "N. Body", "?"), ("2012", "A. Cone", "6 h"), ("2018", "Gnome (visitor)", "ongoing"), ("2024", "T. Barrel Jnr", "10 h")])) + T(65, 146, "Absent: marked as present", 6, CREAM, "geoi")
    item("honours", 1.3, 1.6, b, frame="gold", px=330)
    cert("cert_attend", "Perfect Attendance", "The Skeleton", "Never late, never absent, never asked to leave since 1949")
    b = R(0, 0, 120, 80, CREAM) + R(0, 0, 120, 13, NAVY) + T(60, 7, "HEAD'S WALL OF SORRY", 8, GOLD, "imp", fit=104) + "".join(G(R(-16, -11, 32, 22, c, 0, "#c9c2ac", 0.4) + lines(0, -5.4, t, 4.4, 5.2, INK, "hand", fit=29), 21 + (i % 3) * 39, 28 + (i // 3) * 26, 1, rr) for i, (t, c, rr) in enumerate([(["I will not be", "a lamp in", "assembly"], "#fff", -3), (["Sorry about", "the gym. All", "of the gym"], "#fff3b0", 2), (["The duck was", "not mine"], "#e3f2e1", -1), (["I hid too", "well. Sorry", "Monday"], "#ffe1e1", 2), (["We were a", "sofa. We", "are sorry"], "#fff", -2), (["I did not eat", "the globe"], "#dcecff", 3)]))
    item("sorry", 1.2, 0.8, b, frame="wood")

    # ------------------------------------------------ election posters
    def vote(nm, name, sub, art, a, c):
        b = R(0, 0, 64, 90, a) + rays(32, 38, 70, 14, "#ffffff", 0.22) + art + R(0, 58, 64, 32, c) + T(32, 67, "VOTE " + name, 13, CREAM, "imp", fit=58) + T(32, 80, sub, 5.4, CREAM, "bc", fit=58)
        item("v_" + nm, 0.64, 0.9, b, frame="tape")
    vote("chair", "CHAIR", "He will stand for you. He has to.", chair(32, 54, 40, "#8a4b2a") + eyes(32, 36, 3.6), SKY, NAVY)
    vote("lamp", "LAMP", "A bright idea. Just the one.", lamp(32, 55, 46, "#e6c65a", True) + eyes(32, 20, 3.2), "#f4a64a", "#8a3f1c")
    vote("cone", "CONE", "Has a point.", G(poly([(-14, 0), (14, 0), (4, -38), (-4, -38)], "#f07a2a") + poly([(-10.6, -13), (10.6, -13), (8, -23), (-8, -23)], "#fff") + R(-18, -3, 36, 4, "#d9661c", 1) + eyes(0, -29, 3), 32, 54), "#8fcf9a", GREEN)

    # ------------------------------------------------ teaching
    def wallchart(nm, w, h, title, body, a="#fffdf4", c=NAVY, frame="board", px=None):
        W, H = w * 100, h * 100
        item(nm, w, h, R(0, 0, W, H, a) + T(W / 2, 8.6, title, 10, c, "imp", fit=W - 12) + body, frame=frame, **({"px": px} if px else {}))
    al = [("A", "ARMCHAIR"), ("B", "BARREL"), ("C", "CONE"), ("D", "DUCK"), ("E", "EASEL"), ("F", "FERN"), ("G", "GNOME"), ("H", "HAT"), ("I", "ICE BOX"), ("J", "JAR"), ("K", "KETTLE"), ("L", "LAMP"), ("M", "MUG")]
    al2 = [("N", "NOTHING"), ("O", "OTTOMAN"), ("P", "PLANT"), ("Q", "QUIET"), ("R", "ROBOT"), ("S", "STOOL"), ("T", "TEDDY"), ("U", "URN"), ("V", "VASE"), ("W", "WATCHING"), ("X", "XYLOPHONE"), ("Y", "YOU?"), ("Z", "ZZZ")]
    arts = {"A": sofa(0, 0, 13, "#c8502e"), "B": barrel(0, 0, 17), "C": G(poly([(-6, 0), (6, 0), (1.6, -16), (-1.6, -16)], "#f07a2a") + poly([(-4.4, -6), (4.4, -6), (3.3, -10), (-3.3, -10)], "#fff"), 0, 0), "D": duck(0, 0, 14), "E": P("M-6 0L0 -18L6 0M0 -18V-1", "none", "#8a5a34", 1.6) + R(-5, -14, 10, 8, "#fff", 0, "#8a5a34", 0.6), "F": plant(0, 0, 17), "G": gnome(0, 0, 18), "H": C(0, -2, 9, "#2a2f3a", ry=2) + R(-5, -13, 10, 11, "#2a2f3a", 1) + R(-5, -6, 10, 2.4, RED), "I": R(-9, -10, 18, 10, SKY, 1) + R(-9.6, -13, 19.2, 4, "#fff", 1, "#9ab", 0.4), "J": R(-5, -13, 10, 13, "#cfe8ef", 2, "#8fb0ba", 0.5) + R(-5.4, -16, 10.8, 3, RED), "K": P("M-7 0C-9 -12 9 -12 7 0Z", "#b9c4c8") + P("M-5 -9C-5 -17 5 -17 5 -9", "none", "#59606a", 1.4) + P("M7 -4L12 -9", "none", "#b9c4c8", 2.4), "L": lamp(0, 0, 18), "M": mug(0, 0, 13, "#3f8fae"), "N": "", "O": R(-9, -9, 18, 7, "#7c4f9f", 2) + R(-7, -2, 2, 2, "#4a2a1a") + R(5, -2, 2, 2, "#4a2a1a"), "P": cactus(0, 0, 18), "Q": eyes(0, -9, 4) + P("M-3 -2H3", "none", INK, 1), "R": R(-6, -14, 12, 12, "#9fb0b8", 1) + eyes(0, -9, 2.6) + L(0, -14, 0, -18, "#59606a", 1) + C(0, -18, 1.2, RED), "S": stool(0, 0, 16), "T": teddy(0, 0, 17), "U": P("M-5 0H5C9 -8 4 -10 5 -15H-5C-4 -10 -9 -8 -5 0Z", "#59606a"), "V": P("M-4 0H4C8 -7 2 -10 3 -14H-3C-2 -10 -8 -7 -4 0Z", SKY), "W": eyes(0, -8, 5.6), "X": "".join(R(-9 + i * 4.6, -13 + i, 3.8, 12 - i * 2, [RED, GOLD, GREEN, SKY][i], 0.8) for i in range(4)), "Y": C(0, -8, 8, "#dfe8ec", "#8a9aa0", 1.4) + T(0, -7.6, "?", 11, INK, "imp"), "Z": T(0, -8, "zzz", 11, SKY, "kid")}
    for nm, part in (("abc_1", al), ("abc_2", al2)):
        b = ""
        for i, (ch, word) in enumerate(part):
            c = [RED, SKY, GOLD, GREEN, "#8a5fb0"][i % 5]
            b += R(2 + i * 30.6, 2, 28.6, 40, "#fffdf4", 1, c, 1.4) + T(10 + i * 30.6, 12, ch, 14, c, "kid") + G(arts[ch], 19 + i * 30.6, 33) + T(16.3 + i * 30.6, 38, word, 4.4, INK, "kid", fit=26)
        item(nm, 4.0, 0.44, b, frame="", y=3.0, px=260, alpha=True)
    bone = "#f2ecd8"
    sk = P("M0 -96V-58", "none", bone, 3.4) + C(0, -108, 11, bone) + C(-4, -109, 2.6, INK) + C(4, -109, 2.6, INK) + P("M-4 -101H4", "none", INK, 1.2) + "".join(P("M-%d %dQ0 %d %d %d" % (w, y, y + 7, w, y), "none", bone, 2.4) for w, y in [(13, -92), (14, -85), (13, -78), (11, -71)]) + P("M-9 -56Q0 -48 9 -56L6 -48H-6Z", bone) + P("M-13 -92L-22 -70L-30 -50M13 -92L22 -70L34 -62", "none", bone, 3, cap="round") + P("M-6 -50L-10 -26L-9 0H-15M6 -50L10 -26L9 0H15", "none", bone, 3.4)
    b = G(sk, 34, 138, 0.96) + G(P("M-16 0V-52H-12M16 0V-30M-16 -30H16M-12 -52L-14 -30", "none", bone, 3.4) + C(-14, -30, 3.2, bone) + C(16, -30, 3.2, bone) + C(-14, -54, 4.4, bone) + C(-15.4, -54.6, 1, INK) + C(-12.6, -54.6, 1, INK), 88, 138) + T(34, 144, "HUMAN", 7, GOLD, "bc") + T(88, 144, "CHAIR", 7, GOLD, "bc") + "".join(T(x, y, t, 4.6, CREAM, "hand", a="start") + L(x - 1.5, y, x1, y1, CREAM, 0.4) for x, y, t, x1, y1 in [(56, 34, "thinking part", 42, 34), (56, 52, "ribs (12)", 46, 54), (92, 84, "back bone", 76, 92), (92, 100, "sitting bone", 98, 108), (52, 122, "leg", 45, 124), (104, 126, "also leg", 103, 122)])
    wallchart("bones", 1.2, 1.5, "BONES: A COMPARISON", b, "#26435a", GOLD, px=300)
    b = ""
    for i, (nm, art) in enumerate([("Seedling", P("M0 0V-10", "none", GREEN, 2) + C(-3, -11, 3, GREEN, ry=1.8) + C(3, -11, 3, GREEN, ry=1.8)), ("Sapling", plant(0, 0, 20)), ("Tree", G(R(-2, -14, 4, 14, "#7a5432") + C(0, -20, 10, GREEN), 0, 0, 0.74)), ("Plank", R(-14, -5, 28, 5, "#b5824a")), ("Chair", chair(0, 0, 20, "#8a4b2a")), ("Freedom", chair(0, 0, 20, "#8a4b2a") + P("M-6 -12C-18 -22 -16 -6 -7 -8M6 -12C18 -22 16 -6 7 -8", "#fff", "#8fb0ba", 0.8))]):
        a = math.radians(-90 + i * 60)
        x, y = 80 + math.cos(a) * 50, 60 + math.sin(a) * 36
        b += G(art, x, y + 8) + T(x, y + 13, nm, 6, INK, "kid") + G(P("M-5 0H4M1 -3L5 0L1 3", "none", RED, 1.6), 80 + math.cos(a + 0.52) * 50, 62 + math.sin(a + 0.52) * 38, 1, math.degrees(a) + 120)
    wallchart("life", 1.6, 1.2, "THE LIFE CYCLE OF A CHAIR", b)
    b = ""
    names = [("Ch", "Chair", "4 legs"), ("La", "Lamp", "40 W"), ("Ba", "Barrel", "heavy"), ("Du", "Duck", "quacks"), ("Co", "Cone", "noble"), ("Pl", "Plant", "shy"), ("Bo", "Box", "inert"), ("St", "Stool", "3 legs"), ("Te", "Teddy", "soft"), ("Gn", "Gnome", "unstable"), ("Bi", "Bin", "reactive"), ("Mu", "Mug", "1 ear"), ("Ot", "Ottoman", "lost"), ("Ki", "Kettle", "boils"), ("Va", "Vase", "brittle"), ("So", "Sofa", "dense"), ("Pi", "Pillow", "light"), ("?", "Unknown", "hiding")]
    for i, (s, n, w) in enumerate(names):
        col, row = i % 7, i // 7
        if row == 2:
            col += 1.5
        c = [RED, "#e58a3a", GOLD, GREEN, SKY, "#8a5fb0", "#c85f8f"][i % 7]
        x, y = 8 + col * 23.6, 18 + row * 27
        b += R(x, y, 22, 25, c, 1) + T(x + 2, y + 4, str(i + 1), 3.6, "#fff", "bc", a="start") + T(x + 11, y + 11, s, 11, "#fff", "imp") + T(x + 11, y + 18, n, 4, "#fff", "bc", fit=20) + T(x + 11, y + 22.4, w, 3.2, "#fff", "geoi", fit=20)
    wallchart("elements", 1.8, 1.05, "PERIODIC TABLE OF OBJECTS", b, "#20303c", CREAM, px=330)
    b = R(8, 16, 124, 78, "#a9d3e6") + "".join(P(d, c, "#5f7a52", 0.6) for d, c in [("M20 30C34 20 54 26 56 40C50 52 40 48 36 62C24 58 14 44 20 30Z", "#9cc47a"), ("M70 26C88 18 116 24 122 38C118 50 100 46 96 56C84 54 70 42 70 26Z", "#d9b45c"), ("M82 64C94 60 106 66 104 78C94 88 82 82 82 64Z", "#c98a5a"), ("M40 72C48 68 58 72 56 82C48 88 40 82 40 72Z", "#b98fc0")]) + T(36, 38, "LIVING ROOM", 4.6, INK, "geo") + T(96, 34, "THE GREAT KITCHEN", 4.6, INK, "geo", fit=42) + T(93, 75, "GARAGE", 4.4, INK, "geo") + T(48, 78, "LOO", 4.4, INK, "geo") + T(66, 60, "Sea of Carpet", 5, "#3f6f8a", "geoi", rot=-12) + T(118, 88, "here be ducks", 4.4, RED, "hand") + duck(112, 84, 8)
    wallchart("map", 1.4, 1.0, "MAP OF THE KNOWN HOUSE", b)
    b = "".join(T(10, 24 + i * 12.5, t, 8, CREAM, "kid", a="start", fit=100) for i, t in enumerate(["1 chair + 1 chair = 2 chairs", "2 chairs - 1 chair = 1 chair", "1 chair + 0 chairs = 2 chairs??", "3 lamps x 2 = bright", "7 ducks / 2 = angry", "show your working. then hide it"]))
    item("maths", 1.2, 1.0, R(0, 0, 120, 100, "#2f4a3c") + T(60, 10, "SUMS", 11, GOLD, "kid") + b, frame="wood")
    b = "".join(R(8 + i * 22.6, 18, 20.6, 60, c, 1) + T(18.3 + i * 22.6, 26, d, 6.6, "#fff", "bc") + lines(18.3 + i * 22.6, 38, rows, 5, 8, "#fff", "kid", fit=18) for i, (d, c, rows) in enumerate([("MON", RED, ["Maths", "Hiding", "Lunch", "Art", "Hiding"]), ("TUE", "#e58a3a", ["Music", "Hiding", "Lunch", "PE", "Nap"]), ("WED", GREEN, ["Science", "Boom", "Lunch", "Mop", "Hiding"]), ("THU", SKY, ["History", "Seeking", "Lunch", "Maths", "Hiding"]), ("FRI", "#8a5fb0", ["Art", "Hiding", "Lunch", "Home", "(maybe)"])]))
    wallchart("timetable", 1.22, 0.86, "TIMETABLE", b)
    def rules(nm, head, rows, a=CREAM, c=NAVY, w=0.8, h=1.0):
        b = R(0, 0, w * 100, h * 100, a) + R(0, 0, w * 100, 15, c) + T(w * 50, 8, head, 9.6, "#fff", "imp", fit=w * 100 - 10) + "".join(T(7, 25 + i * ((h * 100 - 35) / max(1, len(rows) - 1)), "%d. %s" % (i + 1, t), 5.8, INK, "bc", a="start", fit=w * 100 - 13) for i, t in enumerate(rows))
        item(nm, w, h, b, frame="metal")
    rules("r_class", "CLASSROOM RULES", ["Hands up before speaking", "Chairs stay on the floor", "So do you", "If a desk sneezes, say bless you", "No running, unless found", "The plant is not on the register"])
    rules("r_lab", "SCIENCE ROOM", ["Wear your goggles", "Do not drink the blue one", "Do not drink the other blue one", "Count the stools going out", "Count them coming in", "If it smokes, tell Mr Flask", "If Mr Flask smokes, run"], c="#2f6f4a")
    rules("r_gym", "GYM RULES", ["Indoor shoes only", "Balls go back in the cage", "Some balls are not balls", "No climbing the hunters", "The mat needs a rest too"], c=RED)
    rules("r_library", "LIBRARY", ["Shhh", "Books back where you found them", "Beanbags: check before sitting", "Shhh means you too, Keith"], c="#6a4a8f", h=0.8)
    rules("r_it", "COMPUTER LAB", ["Your password is not password", "Yes it is. Change it", "Do not feed the mouse", "Turn it off and on again", "Then say sorry to it"], c="#2a3a5c")
    b = "".join(G(R(-9, -12, 18, 24, c, 1) + R(-9, -12, 3, 24, shade(c, 0.7)) + T(1.6, -2, t, 3.6, "#fff", "geob", fit=12), x, y, 1, rr) for x, y, c, rr, t in [(18, 34, RED, -6, "Moby Desk"), (42, 36, GREEN, 4, "Of Mice and Mugs"), (66, 33, "#8a5fb0", -3, "War and Piece"), (90, 36, "#e58a3a", 5, "Lamp of the Flies")]) + T(54, 60, "BOOKS OF THE MONTH", 8, NAVY, "imp") + T(54, 70, "all of them are about furniture", 5.6, INK, "hand")
    item("books", 1.08, 0.78, R(0, 0, 108, 78, "#fff3d0") + b, frame="board")
    b = P("M60 150C56 120 64 110 60 78M60 112C44 104 36 92 34 76M60 100C76 92 86 82 88 66M60 84C54 70 58 60 60 48", "none", "#7a5432", 9) + "".join(C(x, y, rr, c) for x, y, rr, c in [(34, 66, 24, GREEN), (88, 56, 25, "#57ad62"), (60, 38, 28, "#4aa35a"), (44, 48, 18, "#6cbc72")]) + "".join(G(R(-9, -6, 18, 12, c, 1) + T(0, 0, t, 4.2, "#fff", "kid", fit=16), x, y, 1, rr) for x, y, c, rr, t in [(32, 60, RED, -8, "READ"), (88, 48, GOLD, 8, "LOOK"), (60, 30, SKY, -4, "SHHH"), (52, 56, "#8a5fb0", 10, "AGAIN"), (94, 66, RED, -6, "HIDE")]) + owl(60, 70)
    item("readtree", 1.24, 1.5, b, kind="paint", y=2.1, px=200)

    # ------------------------------------------------ the children's own work
    def drawing(art, name, x, y, rr, bg="#fffdf6"):
        return G(R(-17, -21, 34, 42, "#fff", 0, "#d6d0c0", 0.5) + R(-15, -19, 30, 32, bg) + G(art, 0, 11, f="crayon") + T(0, 17, name, 4.6, INK, "kid", fit=28), x, y, 1, rr)
    b = R(0, 0, 200, 110, "#d9b98a") + R(0, 0, 200, 14, RED) + T(100, 7.6, "MY SELF PORTRAIT", 10, "#fff", "kid") + "".join(drawing(a, n, 23 + (i % 5) * 38.5, 39 + (i // 5) * 46, rr) for i, (a, n, rr) in enumerate([(person(0, 0, 26, "#f2c9a0", "#7a4a26", RED), "Mia", -2), (person(0, 0, 25, "#8f5f3e", "#1d1a18", GOLD), "Tom", 2), (lamp(0, 0, 26, GOLD, True), "Definitely Sam", -1), (person(0, 0, 26, "#e7b48d", "#c98b3a", GREEN, style=1), "Ana", 2), (cactus(0, 0, 26, True), "Ouch", -3), (person(0, 0, 25, "#c98f63", "#3a2618", SKY, style=2), "Priya", 1), (G(chair(0, 0, 24, "#8a4b2a"), 0, 0), "Not Here", -2), (person(0, 0, 25, "#f2c9a0", "#d9572a", "#8a5fb0", style=1), "Finn", 3), (R(-11, -13, 22, 13, "#c99a5a") + eyes(0, -7, 3), "Box Boy", -2), (person(0, 0, 25, "#8f5f3e", "#1d1a18", "#fff"), "Leo", 1)]))
    item("selves", 2.0, 1.1, b, frame="wood", px=330)
    b = R(0, 0, 160, 110, "#2f6f8f") + T(80, 9, "WHAT I DID ON MY HOLIDAY", 9, "#fff", "kid", fit=140) + "".join(drawing(a, n, 24 + i * 37.4, 42, rr, bg) + wrap(24 + i * 37.4, 70, 34, t, 4.6, 6, "#fff", "kid") for i, (a, n, rr, t, bg) in enumerate([(crayon_house(0, 0, 0.36), "Mia", -2, "I stayed in my house. I was a chair.", "#d8efff"), (P("M-15 0q4 -3 8 0t8 0t8 0t6 0V3H-15Z", SKY) + duck(0, -2, 16), "Tom", 2, "We went to the pond. Gerald bit dad.", "#fff3c9"), (C(0, -12, 9, GOLD) + rays(0, -12, 14, 10, GOLD), "Ana", -1, "It was hot so I was an ice box.", "#d8efff"), (R(-14, -20, 28, 20, "#1c222c") + eyes(0, -10, 3), "Sam", 2, "I hid in August. They found me in October.", "#fff")]))
    item("holiday", 1.6, 1.1, b, frame="wood", px=330)
    b = R(0, 0, 200, 60, "#f2d7a8") + "".join(G(P("M0 14C-10 6 -13 -6 -11 -12M0 14V-18M0 14C10 6 13 -6 11 -12M0 14C-5 2 -7 -12 -6 -18M0 14C5 2 7 -12 6 -18", "none", c, 5.4) + C(0, 10, 8, c), 18 + i * 23.6, 34, 1, rr, f="rough") for i, (c, rr) in enumerate([(RED, -12), (SKY, 8), (GOLD, -4), (GREEN, 14), ("#8a5fb0", -9), ("#e58a3a", 5), ("#c85f8f", -14), ("#3f8fae", 9)])) + T(100, 56, "HANDS UP IF YOU ARE HIDING", 6.6, INK, "kid")
    item("prints", 2.0, 0.6, b, frame="", px=260)
    px_art = ["...gggg....", "..gggggg...", ".ggyggwkg..", "gggyggggggr", "gggyggggg..", "g.gyggggg..", "g..gg.gg...", ".g.gg.gg...", "..bbbbbbbbb"]
    pc = {"g": GREEN, "y": GOLD, "w": "#fff", "k": INK, "r": RED, "b": "#7a5432"}
    b = "".join(R(4 + c * 17, 4 + rw * 17, 16, 16, pc[ch]) for rw, line in enumerate(px_art) for c, ch in enumerate(line) if ch in pc)
    item("pixel", 1.95, 1.6, b, kind="paint", y=2.5, px=80)
    b = R(0, 0, 130, 90, CREAM) + R(0, 0, 130, 14, "#8a5fb0") + T(65, 7.6, "SCHOOL PLAY: THE THREE LITTLE CHAIRS", 8, "#fff", "show", fit=120) + chair(26, 74, 26, "#c98f3a") + chair(62, 74, 38, "#a8642f") + chair(102, 74, 50, RED) + eyes(26, 62, 2.4) + eyes(62, 56, 3) + eyes(102, 50, 3.6) + T(65, 83, "Friday at 7. Bring something to sit on that agrees.", 5.6, INK, "bc", fit=118)
    item("play", 1.3, 0.9, b, frame="board")

    # ------------------------------------------------ music
    b = "".join(P("M0 %dC60 %d 120 %d 200 %dS340 %d 420 %d" % (30 + i * 11, 14 + i * 11, 48 + i * 11, 30 + i * 11, 12 + i * 11, 30 + i * 11), "none", NAVY, 2.2) for i in range(5)) + "".join(G(C(0, 0, 8, NAVY, ry=6) + L(7, 0, 7, -34, NAVY, 2.6) + (P("M7 -34C18 -28 18 -20 14 -14", "none", NAVY, 3) if i % 2 else "") + (eyes(0, 0, 3) if i in (2, 5) else ""), x, y, 1, -8) for i, (x, y) in enumerate([(60, 60), (116, 48), (170, 66), (226, 44), (286, 56), (342, 40), (388, 58)])) + T(22, 48, "𝄞", 60, NAVY, "geo")
    item("stave", 4.2, 1.0, b, kind="paint", y=2.75, px=130)
    b = R(0, 0, 80, 110, "#2a2036") + G(P("M-9 -14C-16 -14 -16 -2 -11 0C-18 4 -18 22 0 22C18 22 18 4 11 0C16 -2 16 -14 9 -14C4 -14 4 -8 0 -8C-4 -8 -4 -14 -9 -14Z", "#b5652a") + C(0, 6, 5, "#2a1a12") + R(-1.8, -44, 3.6, 46, "#4a2d18") + R(-3.4, -52, 6.8, 9, "#4a2d18"), 40, 60) + T(40, 94, "SCHOOL BAND", 12, GOLD, "show", fit=68) + T(40, 104, "Four triangles and a man called Steve", 4.8, CREAM, "bc", fit=72)
    item("gig", 0.8, 1.1, b, frame="pin")
    b = R(0, 0, 90, 60, CREAM) + T(45, 9, "QUIET PLEASE", 10, RED, "imp") + lines(45, 24, ["The double bass is", "trying to be a wardrobe", "and needs to", "concentrate."], 6, 8, INK, "geo")
    item("n_bass", 0.9, 0.6, b, frame="metal")

    # ------------------------------------------------ cafeteria and kitchen
    b = R(0, 0, 130, 100, "#2c3a34") + T(65, 11, "TODAY'S LUNCH", 12, GOLD, "rock") + "".join(T(10, 28 + i * 12, a, 7.4, CREAM, "hand", a="start") + T(120, 28 + i * 12, c, 6, c2, "hand", a="end") for i, (a, c, c2) in enumerate([("Mon: Pasta", "normal", CREAM), ("Tue: Pasta, again", "brave", CREAM), ("Wed: Surprise pie", "it blinked", "#ff9d7a"), ("Thu: Soup (from pie)", "quiet", CREAM), ("Fri: Chips", "YES", GOLD)])) + T(65, 92, "V = vegetable. H = hiding.", 5.6, "#9fd0a8", "bc")
    item("lunch", 1.3, 1.0, b, frame="wood", px=330)
    def food(nm, title, sub, art, a):
        b = R(0, 0, 80, 100, a) + rays(40, 42, 80, 16, "#ffffff", 0.2) + art + T(40, 78, title, 13, "#fff", "kid", fit=72, stroke=INK, sw=3) + T(40, 78, title, 13, "#fff", "kid", fit=72) + T(40, 91, sub, 6, "#fff", "kid", fit=72)
        item(nm, 0.8, 1.0, b, frame="board")
    food("f_carrot", "SEE IN THE DARK", "(so can the hunters)", G(P("M-11 20L0 -30L11 20Z", "#f0862a") + "".join(L(-6 + i * 3, 10 - i * 12, 2 + i * 2, 10 - i * 12, "#c9661c", 1.4) for i in range(3)) + P("M0 26C-10 40 -4 42 0 34C4 42 10 40 0 26Z", GREEN) + eyes(0, 2, 4.6), 40, 38, 1, 180), "#3f8f6f")
    food("f_broc", "EAT A SMALL TREE", "they never see you coming", C(28, 34, 13, "#3f9a45") + C(52, 34, 13, "#3f9a45") + C(40, 26, 15, "#57b05a") + R(34, 40, 12, 24, "#9ccf7a", 3) + eyes(40, 34, 5), "#e58a3a")
    food("f_water", "DRINK WATER", "be a fountain", G(R(-11, -40, 22, 40, "#d5f0fa", 3, "#8fb0ba", 1) + R(-10, -28, 20, 27, SKY, 2) + eyes(0, -16, 4.6), 40, 62), "#7c5fb0")
    b = R(0, 0, 140, 70, CREAM) + T(70, 9, "WHO ATE THE GLOBE?", 11, RED, "imp") + "".join(photo(24 + i * 46, 37, 36, 40, a, [-3, 2, -2][i], n, INK, "#cfdbe0") for i, (a, n) in enumerate([(duck(20, 28, 20), "denies it"), (gnome(20, 28, 26), "said nothing"), (G(C(0, -10, 10, "#a9713f") + eyes(0, -11, 3) + P("M-4 -5H4", "none", INK, 1), 20, 28), "very round")])) + T(70, 65, "Reward: one globe", 6, INK, "hand")
    item("globe", 1.4, 0.7, b, frame="board")
    def sgn(nm, rows, sub, w, h, a, c, frame="metal", f="bc"):
        W, H = w * 100, h * 100
        n = len(rows)
        size = H * 0.56 / n
        b = R(0, 0, W, H, a) + R(1.2, 1.2, W - 2.4, H - 2.4, "none", 1, c, 0.8) + "".join(T(W / 2, H * 0.42 - (n - 1) * size * 0.5 + i * size, t, size * 0.96, c, f, fit=W - 8) for i, t in enumerate(rows)) + T(W / 2, H * 0.85, sub, H * 0.13, c, "bc", fit=W - 8)
        item(nm, w, h, b, frame=frame)
    sgn("n_run", ["NO RUNNING"], "Unless you have been seen.", 0.9, 0.4, GOLD, INK)
    sgn("n_mop", ["THE MOP IS", "NOT A FRIEND"], "It is a colleague.", 0.8, 0.46, CREAM, NAVY)
    sgn("n_yours", ["IS THIS YOURS?"], "Is it looking at you? Then no.", 1.0, 0.4, SKY, "#fff")
    sgn("n_staff", ["STAFF ONLY"], "And the plant. The plant has a key.", 0.9, 0.42, NAVY, CREAM)
    sgn("n_coffee", ["COFFEE IS", "NOT A MEAL"], "It is three meals.", 0.8, 0.46, "#7a4a2a", CREAM)
    sgn("n_copy", ["PAPER JAM?"], "Tell it you are proud of it.", 0.9, 0.4, "#fff", RED)
    sgn("n_lost", ["LOST PROPERTY"], "If it is yours it will follow you home.", 1.3, 0.46, GOLD, NAVY)
    sgn("n_wet", ["KEEP IT TIDY"], "Somebody lives in cupboard two.", 0.9, 0.42, GREEN, CREAM)
    safety("wash", "WASH YOUR HANDS", "All of them.", "".join(G(P("M0 10C-8 4 -9 -4 -8 -8M0 10V-12M0 10C8 4 9 -4 8 -8", "none", "#f2c9a0", 4) + C(0, 8, 6, "#f2c9a0"), x, 18, 0.9, rr) for x, rr in [(12, -10), (32, 10)]) + "".join(C(x, y, rr, "#cfeefa", "#7db7d2", 0.5) for x, y, rr in [(22, 8, 4), (20, 24, 3), (27, 28, 2.4)]), c=SKY, headc="#fff", w=0.42, h=0.56)
    b = R(0, 0, 70, 100, "#fff") + T(35, 9, "EYE TEST", 9, NAVY, "imp") + "".join(T(35, y, t, s, INK, "bc", ls=2) for y, t, s in [(24, "E", 20), (40, "H I D", 13), (53, "I N G I", 10), (64, "N T H E C", 8), (73, "U P B O A R", 6), (80, "D S E N D H E L", 4.4)]) + T(35, 92, "Cover one eye. Now nobody can see you.", 4.2, RED, "geoi", fit=62)
    item("eyes", 0.7, 1.0, b, frame="metal")
    b = R(0, 0, 80, 100, "#e9f5f2") + R(0, 0, 80, 15, "#2f8f7a") + T(40, 8, "FEELING UNWELL?", 8.6, "#fff", "imp", fit=70) + "".join(T(9, 27 + i * 15, a, 6.4, INK, "bc", a="start") + T(9, 34 + i * 15, "- " + c, 5.4, "#2f8f7a", "geoi", a="start") for i, (a, c) in enumerate([("Headache", "sit down"), ("Wobbly legs", "you may be a table"), ("Cannot move", "well done, keep going"), ("Leaves", "more sunlight"), ("Spinning", "are you the globe?")]))
    item("nurse", 0.8, 1.0, b, frame="metal")
    b = R(0, 0, 110, 74, "#f7f1de") + T(55, 9, "LOCKER 12", 11, RED, "pen") + lines(55, 25, ["Please stop knocking.", "He says he is fine.", "He says he is winning."], 7, 11, INK, "pen", fit=98) + T(55, 64, "- the caretaker", 6, NAVY, "hand")
    item("locker", 1.1, 0.74, b, frame="tape")
    item("gr_a", 0.5, 0.3, T(25, 10, "the 3rd cubicle", 5, INK, "ink") + T(25, 17, "is a trap", 6, INK, "ink") + T(25, 25, "confirmed", 4.4, RED, "pen"), kind="paint", px=520)
    item("gr_b", 0.5, 0.36, G(lamp(0, 0, 18), 25, 22, f="rough") + T(25, 30, "LAMP WOZ ERE", 5, NAVY, "pen"), kind="paint", px=520)
    item("gr_c", 0.54, 0.3, T(27, 9, "roses are red", 4.8, "#2a4d8f", "pen") + T(27, 16, "violets are blue", 4.8, "#2a4d8f", "pen") + T(27, 23, "I am a toilet", 4.8, "#2a4d8f", "pen"), kind="paint", px=520)

    # ------------------------------------------------ borders
    item("band", 4.0, 0.3, R(-2, 4, 404, 14, NAVY) + R(-2, 21, 404, 5, GOLD), kind="paint", px=80)
    item("band_hop", 4.0, 0.5, "".join(G(f(0, 0), 25 + i * 50, 44) for i, f in enumerate([lambda x, y: chair(x, y, 34, GREEN), lambda x, y: lamp(x, y, 36, "#2f62a8", False), lambda x, y: barrel(x, y, 32), lambda x, y: cactus(x, y, 38, True), lambda x, y: chair(x, y, 34, RED), lambda x, y: lamp(x, y, 36, GOLD, False), lambda x, y: barrel(x, y, 32, "#6e8f4a"), lambda x, y: cactus(x, y, 38)])) + L(0, 46, 400, 46, NAVY, 2.4), kind="paint", px=140)

    # ------------------------------------------------ floors and playground paint
    ck = "#f4efe0"
    b = ""
    y = 400
    for i, row in enumerate([["1"], ["2"], ["3", "4"], ["5"], ["6", "7"], ["8"]]):
        y -= 56
        for j, n in enumerate(row):
            x = 55 - len(row) * 25 + j * 50
            b += R(x + 2, y, 46, 52, [SKY, GOLD, RED, GREEN][(i + j) % 4], 0, ck, 3, o=0.95) + T(x + 25, y + 27, n, 30, ck, "imp")
    b += C(55, 34, 26, NAVY, ck, 3) + T(55, 35, "HIDE", 14, GOLD, "imp")
    item("hop", 1.1, 4.0, G(b, f="worn"), kind="floor", px=110)
    b = ""
    a = 0.0
    for i in range(21):
        rr = 26 + a * 15.5
        x, yy = 150 + math.cos(a) * rr, 150 + math.sin(a) * rr
        a += 37 / rr
        b += C(x, yy, 16, [GREEN, GOLD][i % 2], ck, 2) + (T(x, yy, str(i), 14, ck if i % 2 == 0 else INK, "imp") if i else eyes(x, yy, 6))
    item("snake", 3.0, 3.0, G(b, f="worn"), kind="floor", px=110)
    b = C(120, 120, 116, NAVY, ck, 4) + "".join(T(120 + math.sin(h * math.pi / 6) * 92, 120 - math.cos(h * math.pi / 6) * 92, str(h), 26, GOLD, "imp") for h in range(1, 13)) + L(120, 120, 120, 62, ck, 7) + L(120, 120, 160, 144, ck, 9) + C(120, 120, 8, RED) + T(120, 170, "TIME TO HIDE", 13, ck, "bc")
    item("clock", 2.4, 2.4, G(b, f="worn"), kind="floor", px=110)
    b = G("".join(G(C(0, 0, 5, NAVY, ry=8) + C(0, 12.5, 4, NAVY, ry=4.4), x, yy) for x, yy in [(30, 30), (54, 30)]), 0, 0) + T(42, 62, "STAND HERE", 11, NAVY, "imp") + T(42, 74, "and say nothing", 8, NAVY, "bc") + C(42, 42, 40, "none", NAVY, 3)
    item("stand", 0.84, 0.84, G(b, f="worn"), kind="floor", px=220)
    r = random.Random(3)
    item("paint", 1.6, 1.2, "".join(C(80 + r.gauss(0, 34), 60 + r.gauss(0, 24), abs(r.gauss(0, 5)) + 1.4, r.choice([RED, SKY, GOLD, GREEN, "#8a5fb0", "#e58a3a"]), ry=None, o=0.9) for _ in range(46)), kind="floor", px=170)
    stains("puddle", 1.2, 0.9, "#8fa8b0", 3, 0.5, 4)
    stains("spill", 0.9, 0.7, "#5fbf7a", 3, 0.6, 6)
    item("leaves", 1.8, 1.4, "".join(G(P("M0 0C6 -6 12 -4 16 0C12 5 6 6 0 0Z", r.choice(["#c9772a", "#d9a03a", "#8f5a26", "#a8b04a"])) + L(0, 0, 16, 0, "#6b4520", 0.7), 90 + r.gauss(0, 34), 70 + r.gauss(0, 26), r.uniform(0.6, 1.1), r.uniform(0, 360)) for _ in range(36)), kind="floor", px=130)
    b = '<g filter="url(#rough)">' + P("M10 120C60 60 120 150 190 84S330 60 400 110", "none", SKY, 26) + P("M10 150C70 100 130 180 200 120S330 96 400 146", "none", GOLD, 22) + "</g>" + hunter(66, 192, 120, RED) + chameleon(250, 182, 124, GREEN, GOLD) + chair(384, 196, 54, "#8a5fb0") + eyes(384, 164, 5) + T(205, 28, "LOOK TWICE", 38, NAVY, "show", fit=250) + T(402, 210, "Class of 2025", 10, NAVY, "pen", a="end")
    item("yard", 4.1, 2.2, b, kind="paint", y=1.9, px=190)


def owl(x, y, k=0.5):
    return G(C(0, 0, 14, "#8a5a34", ry=17) + C(0, 4, 9, "#d9b98a", ry=11) + eyes(0, -7, 5.4) + poly([(-2.4, -2), (2.4, -2), (0, 3)], GOLD) + poly([(-13, -13), (-6, -16), (-13, -21)], "#8a5a34") + poly([(13, -13), (6, -16), (13, -21)], "#8a5a34"), x, y, k)
