"""The House: the Underwoods at No. 12. Olive, Rowan, Fern, Ash, Granny Hazel, a cat called Sofa, a dog called Ottoman,
and a chair that turns up in every family photo. Nobody remembers buying it."""
from kit import *

SKINS = "#e7b48d"
BROWN, SAGE, CREAM, BRICK, NAVY, GOLD = "#5b3a24", "#7f9a78", "#f6efdf", "#b5493a", "#2b4560", "#d9a441"


def olive(x, y, h):
    return person(x, y, h, "#e3ab84", "#6a3b22", "#c8664a", "#394a63", 1)


def rowan(x, y, h):
    return person(x, y, h, "#eabd98", "#4a3a2c", "#4d7a5a", "#4a4036", 3)


def fern(x, y, h):
    return person(x, y, h, "#e7b48d", "#8a4a24", "#e0b441", "#7a4f8a", 2)


def ash(x, y, h):
    return person(x, y, h, "#e7b48d", "#5a3a22", "#4d8fc0", "#3d4a3a", 0)


def hazel(x, y, h):
    return person(x, y, h, "#ecc6a8", "#d9d6cf", "#7d6aa5", "#5d5560", 2)


def dog(x, y, h, c="#a9713f"):
    d = shade(c, 0.75)
    b = P("M-24 -22C-36 -30 -36 -42 -30 -46", "none", c, 5) + R(-25, -30, 46, 18, c, 9) + "".join(R(q, -16, 7, 16, d if i % 2 else c, 3) for i, q in enumerate((-23, -13, 5, 14)))
    b += C(24, -38, 13, c, ry=12) + C(34, -34, 8, shade(c, 1.2), ry=6) + C(40, -36, 2.6, "#1b1b1b") + C(25, -41, 1.9, "#1b1b1b") + P("M16 -48C8 -48 6 -30 13 -26C18 -30 20 -42 16 -48Z", d)
    return G(b, x, y, h / 52.0)


def draw():
    # ------------------------------------------------ the family wall
    def fam(name, w, h, cap, art, sky, frame="wood"):
        W, H = w * 100, h * 100
        b = "<defs>" + grad("f" + name, sky[0], sky[1]) + "</defs>" + R(0, 0, W, H, "#fbf8f0") + R(W * 0.07, H * 0.08, W * 0.86, H * 0.72, "url(#f%s)" % name)
        b += inset(W * 0.07, H * 0.08, W * 0.86, H * 0.72, 100, 64, art) + T(W / 2, H * 0.9, cap, H * 0.062, BROWN, "hand", fit=W * 0.84)
        item(name, w, h, b, frame=frame)
    fam("fam_beach", 0.8, 0.62, "Cornwall. The chair drove.", R(0, 44, 100, 20, "#ecd4a0") + R(0, 34, 100, 10, "#4f9ab8") + C(82, 12, 7, "#fff3c0") + olive(24, 58, 34) + rowan(40, 58, 36) + fern(54, 59, 25) + ash(66, 59, 22) + chair(84, 59, 24, "#b5703a", True) + R(6, 56, 8, 6, "#d8483a", 1), ("#8ecbe6", "#dff1f2"))
    fam("fam_xmas", 0.8, 0.62, "Christmas. Who invited the stool?", poly([(80, 6), (96, 52), (64, 52)], "#2f6b46") + "".join(C(x, y, 1.8, c) for x, y, c in [(78, 22, "#e2543e"), (84, 30, GOLD), (74, 36, "#4d8fc0"), (86, 43, "#e2543e"), (71, 47, GOLD)]) + star(80, 7, 4, GOLD) + R(0, 56, 100, 10, "#8a4a34") + hazel(12, 60, 34) + olive(28, 60, 36) + rowan(43, 60, 38) + fern(55, 60, 26) + stool(67, 61, 16, "#c23b2e") + C(67, 45, 3.6, "#fff") + poly([(62, 43.5), (72, 43.5), (68, 35)], "#c8322a"), ("#7a3b3b", "#c98a5a"))
    fam("fam_bday", 0.8, 0.62, "Ash is 7! The lamp is 41.", R(0, 52, 100, 14, "#c9a272") + R(24, 40, 46, 4, "#8d5a34") + R(28, 44, 3, 16, "#8d5a34") + R(63, 44, 3, 16, "#8d5a34") + ash(46, 47, 30) + fern(30, 47, 32) + R(40, 34, 13, 6, "#f3c6d2", 1) + "".join(R(42 + i * 3, 30, 1, 4, "#4d8fc0") + C(42.5 + i * 3, 29.4, 0.9, "#ffcf4a") for i in range(4)) + lamp(86, 60, 46, "#e8c86a") + poly([(80, 15), (92, 15), (86, 4)], "#e2543e") + "".join(C(8 + i * 5, 10 + (i % 2) * 5, 4.4, c, ry=5.2) for i, c in enumerate(["#e2543e", "#4d8fc0", "#e0b441"])), ("#f0d6a6", "#f6e9cf"))
    fam("fam_wedding", 0.62, 0.8, "Olive & Rowan & Chair", C(50, 34, 26, "none", "#7aa062", 5) + "".join(C(50 + 26 * math.cos(i), 34 + 26 * math.sin(i), 3, ["#f3c6d2", "#fff", "#f0a08a"][i % 3]) for i in range(13)) + person(40, 60, 44, "#e3ab84", "#6a3b22", "#ffffff", "#ffffff", 1) + P("M26 60L34 40H46L54 60Z", "#fff") + person(58, 60, 46, "#eabd98", "#4a3a2c", "#26303f", "#26303f", 3) + chair(80, 60, 26, "#b5703a", True) + poly([(77, 31), (83, 31), (80, 33.5)], "#9c2f2a"), ("#cfe0c2", "#eef3df"), "gold")
    fam("fam_gran", 0.62, 0.8, "Granny Hazel, hide & seek, 1961", R(0, 48, 100, 18, "#9c9484") + G(R(-14, -40, 28, 40, "#6f6a60", 1) + R(-12, -38, 11, 36, "#8a8478") + R(1, -38, 11, 36, "#8a8478"), 66, 58) + C(62, 46, 2.2, "#ddd6c6") + plant(28, 58, 34, "#8a8a80", "#5d574c") + eyes(28, 44, 2.2), ("#b8b0a0", "#d9d2c2"), "black")
    b = R(0, 0, 150, 100, "#efe6d2")
    for x, y, w, h_, art, rr, cap in [(27, 27, 44, 42, cat(20, 27, 25, "#8d8a88"), -3, "Sofa"), (77, 25, 42, 38, dog(19, 27, 20), 2, "Ottoman"), (124, 28, 42, 44, crayon_house(20, 27, 0.8), 3, "by Fern (4)"), (26, 73, 40, 40, G(sofa(0, 0, 12, "#b8412f"), 20, 26) + cat(20, 17, 12, "#8d8a88"), 3, "Sofa on sofa"), (75, 73, 46, 42, rowan(13, 29, 24) + G(R(-9, -4, 18, 4, "#8d5a34") + chair(0, 14, 16, "#b5703a"), 28, 13), -2, "Dad fixed it"), (124, 74, 42, 40, chair(20, 28, 24, "#b5703a", True), 2, "???")]:
        b += photo(x, y, w, h_, art, rr, cap, BROWN, ["#b9cbd6", "#cfe0c2", "#f6efdf", "#f0d6a6", "#d6d0ea", "#e8c9b0"][int(x + y) % 6])
    item("fam_board", 1.5, 1.0, b, frame="wood")
    portrait("pet_sofa", suit(50, 78, "#3a2a44", "#d9a441") + G(cat(0, 0, 60, "#8d8a88"), 50, 74, 1.15), "SOFA (a cat)")
    portrait("pet_ottoman", suit(50, 78, "#2c3a2e", "#b5352b") + G(dog(-22, 40, 58), 46, 44, 1.25), "OTTOMAN (a dog)")
    portrait("aunt", G(sofa(50, 96, 48, "#7d3548", True) + P("M28 46C32 34 68 34 72 46L66 50H34Z", "#2b2230") + C(50, 37, 4, GOLD) + C(50, 62, 3, "#fff", "#c9a24a", 0.8)), "Great Aunt Chesterfield")
    portrait("uncle", suit(50, 76, "#3b4552", "#5d7d4a") + stool(50, 74, 34, "#9a5a34") + R(38, 22, 24, 16, "#1c1c20", 1) + R(32, 36, 36, 3.4, "#1c1c20", 1) + eyes(50, 44, 4), "Great Uncle Three-Legs")
    b = "<defs>" + grad("still", "#3a2b20", "#1a120d") + "</defs>" + R(0, 0, 110, 80, "#2a1e16") + '<g filter="url(#oil)">' + R(-9, -9, 128, 98, "url(#still)") + R(-9, 56, 128, 34, "#6b3f25") + P("M30 56C32 70 72 70 76 56Z", "#3d6a8a") + C(42, 48, 10, "#b5352b") + C(58, 46, 10.5, "#d98a32") + C(69, 51, 8, "#8aa042") + C(52, 39, 8.5, "#a53a2c") + "".join(C(80 + (i % 3) * 5, 60 + (i // 3) * 4.4, 3.2, "#4d2f5c") for i in range(8)) + R(88, 24, 9, 34, "#25402f", 3) + R(90.4, 13, 4.2, 13, "#25402f", 1) + eyes(58, 45, 2.6) + "</g>"
    item("still", 1.1, 0.8, b, frame="gold")
    b = "<defs>" + grad("ls1", "#8fb6c9", "#f3d9a8") + "</defs>" + R(0, 0, 210, 90, "#7d9a86") + '<g filter="url(#oil)">' + R(-9, -9, 228, 108, "url(#ls1)") + C(160, 30, 9, "#fff1c4") + P("M0 52C30 34 60 40 84 50C110 30 150 32 210 54H222V99H-9V52Z", "#7d9a86") + P("M0 66C50 50 96 62 130 64C160 58 190 62 210 68H222V99H-9V66Z", "#557a52") + P("M96 90C104 78 88 72 108 64", "none", "#d9c08a", 4) + "".join(poly([(x, y), (x - 5, y + 17), (x + 5, y + 17)], "#2f5a3e") for x, y in [(22, 46), (31, 50), (40, 47), (182, 48), (192, 52)]) + chair(124, 74, 11, "#7a4624") + "</g>"
    item("landscape", 2.1, 0.9, b, frame="gold")
    b = R(0, 0, 60, 180, "#f7f1e2") + T(30, 9, "HOW TALL?", 10, BRICK, "hand", fit=54)
    for i in range(16):
        b += L(0, 172 - i * 10, 9 if i % 5 == 0 else 5, 172 - i * 10, "#555", 0.6)
    for yy, t, c in [(150, "Ash, 3", "#4d8fc0"), (139, "Ash, 5", "#4d8fc0"), (126, "Fern, 7", "#c98a12"), (118, "Ash, 7", "#4d8fc0"), (104, "Fern, 9", "#c98a12"), (92, "the lamp", "#7d6aa5"), (80, "the lamp??", "#7d6aa5"), (52, "Mum", BRICK), (40, "Dad (hair)", "#4d7a5a"), (28, "the lamp. stop it.", "#7d6aa5")]:
        b += L(10, yy, 24, yy, c, 0.9) + T(26, yy, t, 5.4, c, "hand", a="start", fit=32)
    item("heights", 0.6, 1.8, b, y=1.35)

    # ------------------------------------------------ words to live by
    def stitch(name, rows, art, w=0.5, h=0.5):
        W, H = w * 100, h * 100
        b = R(0, 0, W, H, "#f3ecd9") + "".join(L(0, i, W, i, "#e2d8bf", 0.25) for i in range(0, int(H), 2)) + "".join(L(i, 0, i, H, "#e2d8bf", 0.25) for i in range(0, int(W), 2))
        b += "".join(P("M%.1f %.1fl2 2m0 -2l-2 2" % (x, y), "none", c, 0.7) for x, y, c in [(4 + i * 4, yy, "#b5493a" if i % 2 else "#7f9a78") for i in range(int(W / 4) - 1) for yy in (3, H - 5)])
        b += "".join(T(W / 2, 12 + i * 7.6, t, 7.4, "#7c2f2a", "geob", fit=W - 12) for i, t in enumerate(rows)) + art
        item(name, w, h, b, frame="wood")
    stitch("st_hide", ["HOME", "SWEET", "HIDE"], crayon_house(25, 44, 0.46))
    stitch("st_mess", ["BLESS THIS MESS", "(some of it moved)"], C(25, 35, 6, "#4f8a4f") + C(17, 36, 4, "#d98aa0") + C(33, 36, 4, "#d98aa0"))
    stitch("st_chair", ["LOVE THE CHAIR", "YOU ARE WITH"], chair(25, 43, 18, "#9a5a34"))
    b = R(0, 0, 60, 80, "#2d3a33") + T(30, 10, "TONIGHT", 10, "#f6efdf", "pen") + "".join(T(8, 23 + i * 9, t, 6, c, "pen", a="start", fit=46) for i, (t, c) in enumerate([("Pie", "#ffe08a"), ("More pie", "#ffe08a"), ("Peas (hidden in pie)", "#bfe6b0")])) + L(8, 50, 52, 50, "#f6efdf", 0.6, dash="2 2") + T(30, 58, "NOT ON THE MENU", 5, "#f0a08a", "pen", fit=46) + lines(30, 66, ["the fruit bowl.", "it has asked nicely."], 4.8, 6, "#f6efdf", "pen", fit=48)
    item("tonight", 0.6, 0.8, G(b, f="none") if False else b, frame="wood")
    b = R(0, 0, 60, 86, "#fff") + inset(0, 0, 60, 34, 60, 34, R(0, 0, 60, 34, "#cfe0c2") + cat(30, 33, 28, "#8d8a88")) + T(30, 41, "DECEMBER", 8, BRICK, "cg") + "".join(R(4 + (i % 7) * 7.5, 47 + (i // 7) * 7.2, 7, 6.6, "#f6f1e4") + T(5 + (i % 7) * 7.5, 49.4 + (i // 7) * 7.2, str(i + 1), 2.6, "#777", "bc", a="start") for i in range(31)) + "".join(T(7.6 + (d % 7) * 7.5, 51.6 + (d // 7) * 7.2, t, 2.5, c, "hand", fit=6.6) for d, t, c in [(2, "bins", "#2a6db0"), (8, "dentist", BRICK), (12, "bins?", "#2a6db0"), (16, "find lamp", "#7d6aa5"), (19, "Gran", "#4d7a5a"), (24, "PIE", BRICK), (28, "found it", "#7d6aa5")])
    item("calendar", 0.6, 0.86, b, frame="pin")
    b = paper(50, 64, "#fbf3df") + T(25, 8, "Granny Hazel's Stew", 6, BRICK, "brush", fit=44) + lines(25, 18, ["1 onion", "2 carrots (if they let you)", "3 potatoes", "Something from the garden", "that was not there", "yesterday", "", "Cook until it stops moving."], 4, 5.4, BROWN, "hand", fit=44)
    item("recipe", 0.5, 0.64, b, frame="tape")
    b = R(0, 0, 90, 120, "#f4efe0") + T(45, 9, "HERBS OF THE GARDEN", 6.6, "#39543a", "geob", fit=78)
    for i, (t, sub, c) in enumerate([("Thyme", "always late", "#5c8a5a"), ("Sage", "gives advice", "#8aa58a"), ("Mint", "everywhere now", "#3f9a5a"), ("Hide", "you saw nothing", "#c9c2a8")]):
        x, y = 24 + (i % 2) * 42, 50 + (i // 2) * 50
        b += P("M%d %dV%d" % (x, y, y - 28), "none", shade(c, 0.7), 1.2) + "".join(G(C(0, 0, 5, shade(c, 0.85 + 0.1 * (j % 3)), ry=2.2), x + (5 if j % 2 else -5), y - 5 - j * 4.4, 1, -28 if j % 2 else 208) for j in range(6)) + T(x, y + 7, t, 6, "#39543a", "geoi") + T(x, y + 12, sub, 3.2, "#8a8570", "geoi")
    item("herbs", 0.9, 1.2, b, frame="wood")
    b = R(0, 0, 100, 76, "#7c2f2a") + T(50, 9, "CHEESES OF THE WORLD", 7, "#f6e3b0", "geob", fit=90)
    for i, (t, c) in enumerate([("Brie", "#f6ecd0"), ("Blue", "#dfe3e6"), ("Gouda", "#f0b94a"), ("Cheddar", "#e8963a"), ("Not cheese", "#e2c04a"), ("Feta", "#fbfbf6")]):
        x, y = 20 + (i % 3) * 30, 32 + (i // 3) * 27
        b += poly([(x - 10, y + 5), (x + 10, y + 5), (x + 10, y - 3)], c) + poly([(x - 10, y + 5), (x + 10, y - 3), (x + 4, y - 7)], shade(c, 1.12)) + (eyes(x + 5, y + 1.5, 1.9) if t == "Not cheese" else C(x + 4, y + 3, 1.4, shade(c, 0.86)) + C(x + 8, y + 1, 1, shade(c, 0.86))) + T(x, y + 11, t, 5, "#f6e3b0", "geoi")
    item("cheese", 1.0, 0.76, b, frame="black")
    b = R(0, 0, 60, 80, "#26424a") + lines(30, 18, ["SIT DOWN.", "STAY DOWN."], 11, 13, CREAM, "cg", fit=52) + sofa(30, 60, 18, "#c8664a") + cat(22, 49, 10, "#8d8a88") + T(30, 71, "It is raining anyway.", 4.6, "#e8c86a", "geoi")
    item("sitdown", 0.6, 0.8, b, frame="white")
    b = R(0, 0, 60, 80, CREAM) + T(30, 9, "BISCUITS", 9, BRICK, "cg") + "".join(T(6, 20 + i * 8.6, t, 5, BROWN, "hand", a="start", fit=48) for i, t in enumerate(["Mon  12 left", "Tue  11 left (Dad)", "Wed   9 left (Fern)", "Thu   9 left", "Fri   4 left ???", "Sat   the jar is gone"])) + T(30, 74, "I KNOW IT WAS THE STOOL", 4, BRICK, "pen", fit=52)
    item("biscuits", 0.6, 0.8, b, frame="tape")
    b = R(0, 0, 70, 50, "#e9f0ee") + T(35, 9, "TOWELS: 12", 8, NAVY, "cg") + T(35, 20, "SHEETS: 9", 8, NAVY, "cg") + T(35, 31, "GHOSTS: 1", 8, BRICK, "cg") + P("M29 47C28 36 42 36 41 47L38 45L35 47L32 45Z", "#fff", "#555", 0.5) + C(33, 41, 0.8, "#222") + C(37, 41, 0.8, "#222")
    item("linen", 0.7, 0.5, b, frame="tape")
    b = R(0, 0, 80, 60, "#f7f3ea") + T(40, 8, "WASH. DRY. FOLD. HIDE.", 7, NAVY, "bc", fit=70) + "".join(G(P(d, "none", NAVY, 1.2) + (T(0, 1, t, 4.6, NAVY, "bc") if t else ""), 13 + i * 18, 26) + T(13 + i * 18, 40, s, 3.4, NAVY, "bc") for i, (d, t, s) in enumerate([("M-7 -5L-5 6H5L7 -5M-7 -5C-4 -2 -2 -8 0 -5C2 -2 4 -8 7 -5", "40", "warm"), ("M-6 -6H6V6H-6ZM-4 0A4 4 0 1 0 4 0A4 4 0 1 0 -4 0", "", "tumble"), ("M-7 5H7L5 -3H-2C-5 -3 -7 0 -7 5Z", "", "iron"), ("M-6 -6L6 6M6 -6L-6 6", "", "not the cat")])) + T(40, 52, "Lost socks this year: 43.  Lost jumpers: one walked.", 3.6, BRICK, "hand", fit=72)
    item("laundry", 0.8, 0.6, b, frame="white")
    safety("hands", "WASH HANDS", "Then the taps. Then the rubber duck. It knows why.", duck(22, 30, 28), c="#5aa0b5", headc="#fff", w=0.42, h=0.56)
    b = R(0, 0, 60, 80, "#dfeff2") + T(30, 9, "BATH RULES", 9, "#2b6a7d", "cg") + lines(30, 22, ["1. No running.", "2. No diving.", "3. Ducks go first.", "4. If the mat moves,", "    let it."], 5.2, 7.2, "#2b6a7d", "bc") + P("M8 66H52C52 76 46 77 42 77H18C14 77 8 76 8 66Z", "#fff", "#8fb7c2", 0.8) + duck(24, 67, 11) + "".join(C(36 + i * 4, 64 - (i % 2) * 2, 3, "#fff", "#b5d5dd", 0.4) for i in range(4))
    item("bathrules", 0.6, 0.8, b, frame="white")
    b = R(0, 0, 100, 60, "#eef5f4") + "".join(duck(17 + i * 22, 46, 20, c, flip=i == 2) for i, c in enumerate(["#f6c92f", "#f6c92f", "#f6c92f", "#4a4a4c"])) + T(50, 54, "One of these is a detective.", 4.4, "#2b6a7d", "geoi")
    item("ducks", 1.0, 0.6, b, frame="white")

    # ------------------------------------------------ the pictures (home cinema)
    def film(name, title, tag, art, a, c, tc="#fff", w=0.68, h=1.0):
        b = "<defs>" + grad("m" + name, a, c) + "</defs>" + R(0, 0, 68, 100, "url(#m%s)" % name) + art + "".join(T(34, 64 + i * 10.5, t, 10.4, tc, "imp", fit=60) for i, t in enumerate(title)) + T(34, 64 + len(title) * 10.5 - 1.5, tag, 3.5, tc, "geoi", fit=58) + T(34, 95, "AN UNDERWOOD HOME PICTURE   CERT. PG (Possibly Gran)", 2.5, tc, "bc", o=0.75)
        item(name, w, h, b, frame="black")
    film("film_thing", ["THE THING IN THE", "LIVING ROOM"], "It was always there. Was it always there?", R(22, 10, 24, 45, "#0b0f16") + R(24, 12, 20, 43, "#f3c25a", o=0.9) + chair(34, 55, 34, "#0b0f16") + P("M34 55L10 62H58Z", "#0b0f16", o=0.5) + eyes(34, 34, 2.6), "#0d1b2c", "#4b2238")
    film("film_stool", ["ATTACK OF THE", "50 FOOT STOOL"], "She only wanted somebody to sit down.", "".join(R(2 + i * 8, 46 - (i * 13) % 17, 7, 20 + (i * 13) % 17, "#3a2f52") for i in range(9)) + stool(34, 56, 50, "#d8483a") + "".join(person(9 + i * 17, 59, 8, smile=False, top="#222") for i in range(4)), "#f2a33a", "#c8462f", "#fff6d8")
    film("film_hide", ["THE BIG HIDE"], "One house. Forty rooms. Zero footprints.", C(34, 30, 20, "#f6e6b0") + hunter(26, 56, 34, "#1a1d24") + plant(52, 56, 26, "#1a1d24", "#1a1d24") + eyes(52, 46, 1.8), "#27455e", "#7fa6a0")
    film("film_sofa", ["SOFA, SO GOOD"], "A romantic comedy in three cushions.", C(34, 34, 22, "#fbd9dd") + sofa(34, 52, 24, "#c8445e") + P("M34 26C30 18 20 22 24 30C26 34 34 38 34 38C34 38 42 34 44 30C48 22 38 18 34 26Z", "#e2543e"), "#f3a6b4", "#b5486a")
    film("film_lamp", ["THE LAMP", "KNOWS"], "Turn it off. I dare you.", lamp(34, 58, 54, "#e9dca0") + eyes(34, 13, 3.4), "#101418", "#3d3a22", "#f6e6a0")
    b = R(0, 0, 220, 70, "#17171a") + R(3, 3, 214, 64, "#f7f0da", 2) + "".join(C(6 + i * 8, yy, 1.8, "#ffd46a") for i in range(27) for yy in (5.4, 64.6)) + T(110, 20, "NOW SHOWING", 17, "#c8322a", "imp", ls=2) + T(110, 43, "THE STILL LIFE", 22, "#1b1b1d", "bahn", fit=190) + T(110, 57, "5 HOURS  -  NOTHING MOVES", 8, "#1b1b1d", "bc", ls=1)
    item("marquee", 2.2, 0.7, b, frame="black", glow=0.45, y=2.35)
    b = R(0, 0, 90, 60, "#b5302a") + T(45, 10, "SNACK BAR", 11, "#ffe9a8", "show") + "".join(T(8, 22 + i * 8.4, a, 5.6, "#fff", "bc", a="start") + T(82, 22 + i * 8.4, p, 5.6, "#ffe9a8", "bc", a="end") for i, (a, p) in enumerate([("Popcorn", "20p"), ("Popcorn from last time", "free"), ("Sitting on Gran's chair", "never"), ("Asking who that is", "1 pound")]))
    item("snacks", 0.9, 0.6, b, frame="black")

    # ------------------------------------------------ teenagers
    def gig(name, a, b1, art, c1, c2, w=0.6, h=0.84):
        b = "<defs>" + grad("gg" + name, c1, c2) + "</defs>" + R(0, 0, 60, 84, "url(#gg%s)" % name) + art + T(30, 10, a, 12, "#fff", "show", fit=54) + T(30, 76, b1, 4.6, "#fff", "imp", fit=52, ls=0.4)
        item(name, w, h, b, frame="tape")
    gig("gig_ward", "THE WARDROBES", "LIVE. VERY LIVE. DO NOT OPEN.", rays(30, 42, 70, 12, "#fff", 0.16) + "".join(G(R(-8, -36, 16, 36, "#2b1a12", 1) + R(-7, -35, 6.6, 33, "#5a3520") + R(0.4, -35, 6.6, 33, "#5a3520") + eyes(0, -27, 1.8), 14 + i * 16, 66) for i in range(3)), "#e2543e", "#3a1247")
    gig("gig_loud", "LOUD FURNITURE", "THE CREAK TOUR - ONE NIGHT - THE ATTIC", C(30, 42, 21, "#f2c230") + chair(30, 64, 44, "#15151a") + "".join(P("M%d %dl5 -7l2 5l5 -7" % (x, y), "none", "#15151a", 1.6) for x, y in [(4, 34), (46, 30), (3, 56), (47, 54)]), "#1d8a8a", "#12324a")
    b = R(0, 0, 70, 50, "#f2c230") + hazard(0, 0, 70, 7) + hazard(0, 43, 70, 7) + T(35, 19, "KEEP OUT", 15, "#1b1b1d", "sten", fit=62) + T(35, 33, "THIS MEANS YOU, ASH", 6, "#1b1b1d", "bc", fit=60) + T(35, 39, "(and the lamp)", 4, "#1b1b1d", "pen")
    item("keepout", 0.7, 0.5, b, frame="tape")
    b = '<g filter="url(#glow)">' + T(70, 30, "NOPE", 46, "#4ce0ff", "bauh", fit=122) + P("M14 54H126", "none", "#ff5fa8", 3) + "</g>"
    item("neon_nope", 1.4, 0.62, b, kind="wall", alpha=True, glow=0.8, y=2.2, px=300)
    b = R(0, 0, 90, 60, "#11151f") + "".join(C(random.Random(i).uniform(2, 88), random.Random(i + 99).uniform(2, 58), random.Random(i + 5).uniform(0.15, 0.6), "#fff") for i in range(70)) + G(C(0, 0, 11, "#e8a85a") + C(0, 0, 18, "none", "#f3d6a0", 1.6, ry=4), 30, 28, 1, -18) + G(chair(0, 0, 16, "#c9cdd2"), 64, 34, 1, 22) + T(45, 53, "SPACE: PLENTY OF PLACES TO HIDE", 4.4, "#fff", "bc", fit=80)
    item("space", 0.9, 0.6, b, frame="tape")

    # ------------------------------------------------ the small ones
    b = "<defs>" + grad("nur", "#b7dcea", "#f6eedb") + "</defs>" + R(0, 0, 320, 160, "url(#nur)") + C(270, 34, 18, "#fff4c4") + "".join(G(C(0, 0, 13, "#fff") + C(13, 3, 10, "#fff") + C(-13, 4, 9, "#fff"), x, y, k, o=0.92) for x, y, k in [(52, 30, 1), (146, 20, 0.8), (214, 56, 1.1)])
    b += P("M0 118C50 92 90 112 140 108C200 92 250 118 320 100V160H0Z", "#a8cf9a") + P("M0 136C60 120 110 138 170 130C230 120 270 138 320 128V160H0Z", "#7fb57a")
    for x, y, c in [(98, 46, "#e98a7a"), (186, 36, "#8fa8d8")]:
        b += C(x, y, 17, c, ry=19) + P("M%d %dC%d %d %d %d %d %d" % (x - 6, y - 18, x - 10, y, x - 8, y + 10, x - 4, y + 18), "none", "#fff", 3, 0.7) + P("M%d %dC%d %d %d %d %d %d" % (x + 6, y - 18, x + 10, y, x + 8, y + 10, x + 4, y + 18), "none", "#fff", 3, 0.7) + L(x - 7, y + 17, x - 5, y + 27, "#7d5a3a", 0.8) + L(x + 7, y + 17, x + 5, y + 27, "#7d5a3a", 0.8) + R(x - 6, y + 27, 12, 8, "#b5803f", 1.5)
    b += teddy(98, 80, 15) + "".join(duck(40 + i * 26, 140, 22 - i * 3) for i in range(4)) + teddy(232, 134, 34) + chair(276, 134, 30, "#d98a6a", True)
    item("mural_nursery", 3.2, 1.6, b, kind="paint", alpha=False, y=1.95, px=180)
    b = "".join(G(R(-17, -13, 34, 26, c, 4) + T(-6, 0, ch, 19, "#fff", "kid") + art, 20 + i * 40, 15) for i, (ch, c, art) in enumerate([("A", "#e2745f", chair(8, 10, 18, "#fff")), ("B", "#5a9fc4", G(teddy(0, 0, 18), 8, 10)), ("C", "#e0b441", cat(8, 10, 18)), ("D", "#6fae6a", duck(8, 8, 13)), ("E", "#a584c4", eyes(8, 0, 3.4)), ("F", "#e08a4a", plant(8, 11, 20)), ("G", "#5ab0a5", gnome(8, 11, 22)), ("H", "#d9748f", crayon_house(8, 10, 0.6)), ("I", "#7a94d6", T(8, 1, "?", 14, "#fff", "kid")), ("J", "#98b84e", R(3, -7, 10, 16, "#fff", 2))]))
    item("band_abc", 4.0, 0.3, b, kind="paint", px=150)
    b = "".join(star(14 + i * 28.6, 15, 9 if i % 2 else 6, ["#f2c230", "#8fa8d8", "#e98a7a"][i % 3]) for i in range(14))
    item("band_stars", 4.0, 0.3, b, kind="paint", px=110)
    b = P("M0 14" + "".join("q12.5 -14 25 0t25 0" for _ in range(8)) + "V26H0Z", "#5aa0b5") + P("M0 20" + "".join("q12.5 -10 25 0t25 0" for _ in range(8)) + "V26H0Z", "#2f7f96") + duck(120, 13, 12) + duck(290, 13, 9)
    item("band_waves", 4.0, 0.26, b, kind="paint", px=130)
    b = "".join(L(0, 5 + i * 5, 400, 5 + i * 5, "#3a2b20", 0.8) for i in range(5)) + T(14, 15, "&#119070;", 1, "#3a2b20") if False else "".join(L(0, 5 + i * 5, 400, 5 + i * 5, "#3a2b20", 0.8) for i in range(5)) + "".join(G(C(0, 0, 3.2, "#3a2b20", ry=2.5) + L(2.8, 0, 2.8, -14, "#3a2b20", 0.9) + (P("M2.8 -14C6 -11 8 -10 7 -5", "none", "#3a2b20", 1.2) if i % 3 == 0 else ""), 20 + i * 24, 12.5 + [0, 5, 2.5, 7.5, 10, 5, 0, 2.5][i % 8]) for i in range(16))
    item("band_stave", 4.0, 0.3, b, kind="paint", px=150)
    b = "".join(G(P("M0 0C8 -10 18 -10 26 0C18 8 8 8 0 0Z", c), 8 + i * 25, 13, 1, -24 if i % 2 else 24) for i, c in enumerate(["#7f9a78", "#a8bf94", "#5f8260", "#8fae88"] * 4)) + P("M0 13H400", "none", "#5f8260", 1)
    item("band_leaf", 4.0, 0.26, b, kind="paint", px=110)
    b = "<defs>" + grad("jun", "#f2d98a", "#8ec07a") + "</defs>" + R(0, 0, 320, 170, "url(#jun)") + C(60, 36, 20, "#fff2b8") + "".join(P("M%d 170C%d 90 %d 60 %d 30" % (x, x - 6, x + 8, x + t), "none", "#6b4a2d", 9) + "".join(G(P("M0 0C18 -16 42 -14 56 4C38 0 18 4 0 0Z", ["#3f8a4a", "#57a05a"][j % 2]), x + t, 32, 1, a) for j, a in enumerate((-150, -95, -35, 20, 60, 140))) for x, t in [(38, 4), (286, -8)])
    b += P("M0 140C60 118 120 146 190 132C240 120 290 142 320 132V170H0Z", "#4f9a52") + G(P("M0 0C-6 -44 20 -74 46 -70C40 -56 46 -50 60 -48C56 -40 44 -38 38 -38C48 -22 78 -18 104 -2L66 0L62 14H52L50 0H24L20 14H10Z", "#5f9a6a") + C(44, -61, 3, "#fff") + C(45, -61, 1.4, "#111") + "".join(poly([(6 + i * 10, -38 + i * 1.5), (12 + i * 10, -50 + i * 5), (17 + i * 10, -34 + i * 2)], "#e0934a") for i in range(0)), 70, 136) + chameleon(236, 92, 30) + G(stool(0, 0, 34, "#d8483a") + eyes(0, -31, 2.6), 206, 142) + T(160, 160, "ROAR (quietly)", 13, "#fff6d8", "kid")
    item("mural_dino", 3.2, 1.7, b, kind="paint", alpha=False, y=1.95, px=170)
    b = R(0, 0, 120, 90, "#ecd9ab") + '<g filter="url(#rough)">' + R(4, 4, 112, 82, "none", 2, "#8a5a2c", 1.2) + T(60, 13, "SECRET MAP OF THE HOUSE", 8, "#7c2f2a", "geob", fit=96) + R(22, 24, 70, 46, "none", 0, "#5a3a1c", 1.4) + L(52, 24, 52, 70, "#5a3a1c", 1) + L(22, 46, 92, 46, "#5a3a1c", 1) + L(72, 46, 72, 70, "#5a3a1c", 1) + P("M100 78C90 60 80 82 66 60C58 50 46 62 36 36", "none", "#b5352b", 1.6, dash="3 2.6") + P("M30 30L42 42M42 30L30 42", "none", "#b5352b", 2.6) + "</g>" + T(37, 60, "Mum's chair", 4.4, "#5a3a1c", "hand") + T(72, 35, "here be spiders", 4.4, "#5a3a1c", "hand") + T(36, 50, "(treasure)", 4, "#b5352b", "hand") + T(82, 58, "the cold room", 3.8, "#5a3a1c", "hand") + T(60, 80, "by Fern and Ash. Not for grown ups.", 4.4, "#7c2f2a", "hand")
    item("secret_map", 1.2, 0.9, b, frame="wood")
    def kid(name, art, cap, c="#fffdf6"):
        item(name, 0.42, 0.32, R(0, 0, 42, 32, c) + '<g filter="url(#crayon)">' + art + T(21, 29, cap, 3.6, "#4a4a6a", "kid", fit=38) + "</g>", frame="tape")
    kid("kid_house", C(36, 5, 3.6, "#f2c230") + R(0, 23, 42, 2, "#6fae6a") + crayon_house(17, 24, 0.72) + G(cat(0, 0, 9, "#8d8a88"), 34, 24), "our house + Sofa")
    kid("kid_family", "".join(G(L(0, 0, 0, -9, c, 1.2) + L(-4, -6, 4, -6, c, 1) + L(0, 0, -3, 6, c, 1) + L(0, 0, 3, 6, c, 1) + C(0, -12, 3, "#f6d9bd", c, 0.7), 6 + i * 7, 18, 1 if i < 2 else 0.75) for i, c in enumerate(["#c8664a", "#4d7a5a", "#c98a12", "#4d8fc0"])) + G(chair(0, 0, 15, "#b5703a"), 36, 23), "mum dad me ash chair")
    kid("kid_monster", P("M11 24C7 6 34 4 32 24L28 20L25 24L21 20L17 24L14 20Z", "#a584c4", "#5a3a7a", 0.8) + C(17, 13, 3, "#fff", "#333", 0.5) + C(26, 13, 3.6, "#fff", "#333", 0.5) + C(17, 13, 1.2, "#111") + C(26, 13, 1.4, "#111") + P("M15 19Q21 22 28 18", "none", "#333", 0.8), "the thing under the stairs")
    kid("kid_dog", G(dog(0, 0, 17), 20, 24) + T(33, 8, "woof", 5, "#b5493a", "kid", rot=-10), "Ottoman is a good boy")
    b = R(0, 0, 170, 130, "#5f7f66", 5) + P("M18 24H128C150 24 152 44 152 60V92C152 108 140 110 126 110H44C24 110 18 100 18 84Z", "none", "#3d4248", 22) + P("M86 24V110", "none", "#3d4248", 20) + P("M18 24H128C150 24 152 44 152 60V92C152 108 140 110 126 110H44C24 110 18 100 18 84Z", "none", "#f4f1e0", 1.4, dash="6 6") + P("M86 30V104", "none", "#f4f1e0", 1.4, dash="6 6")
    b += "".join(crayon_house(x, y, 0.8) for x, y in [(48, 74), (118, 72)]) + C(58, 90, 6, "#3f7a4a") + C(112, 90, 6, "#3f7a4a") + C(48, 48, 5, "#3f7a4a") + P("M104 48C112 40 130 44 128 52C120 60 106 58 104 48Z", "#6fb7d6") + duck(116, 54, 8)
    item("road_mat", 1.7, 1.3, b, kind="floor", px=170)

    # ------------------------------------------------ study, library, work
    b = R(0, 0, 130, 100, "#1f4e79") + "".join(L(i * 5, 0, i * 5, 100, "#3d6c98", 0.2) for i in range(27)) + "".join(L(0, i * 5, 130, i * 5, "#3d6c98", 0.2) for i in range(21)) + G(P("M0 -62V0M0 -62H6V0M6 -32H40V0H34V-26H6M0 -32L-8 -24M40 -32L32 -24H-8V8M32 -24V8", "none", "#dbe9f5", 0.9), 34, 76) + G(P("M0 0H36V-5H0ZM2 0V34M34 0V34M2 14H34", "none", "#dbe9f5", 0.8), 82, 38) + L(24, 88, 74, 88, "#dbe9f5", 0.4) + T(49, 92, "0.45 m (it breathes in)", 3.6, "#dbe9f5", "bc") + T(65, 9, "CHAIR, MARK IV", 7, "#dbe9f5", "bahn") + T(106, 94, "R. Underwood, shed", 3.8, "#dbe9f5", "hand") + T(100, 80, "four legs is a LOT", 4.4, "#ffe08a", "hand", rot=-4)
    item("blueprint", 1.3, 1.0, b, frame="wood")
    cert("cert_uph", "Doctor of Upholstery", "Olive Underwood", "for her essay 'Is Anybody In There? Listening to Cushions, 1200 to today'")
    cert("cert_snooker", "Underwood Open", "Granny Hazel", "Snooker champion nine years running, and once while asleep")
    b = R(0, 0, 130, 160, "#f2e9d2") + P("M65 158C62 130 68 110 64 84", "none", "#6b4a2d", 11) + P("M64 112C40 100 34 84 28 62M65 104C92 94 98 80 104 58M64 88C58 66 46 52 48 30M65 88C72 64 82 52 80 28", "none", "#6b4a2d", 5.4) + "".join(C(x, y, rr, c, o=0.85) for x, y, rr, c in [(28, 50, 22, "#7fa06a"), (52, 26, 20, "#8fb07a"), (82, 22, 21, "#7fa06a"), (106, 48, 22, "#8fb07a"), (66, 54, 22, "#6f9260")])
    b += "".join(C(x, y, 8.4, "#fbf6e6", "#8a5a2c", 0.8) + G(a, x, y + 6.4) + T(x, y + 12.4, t, 3.8, "#4a3220", "hand", fit=24) for x, y, t, a in [(50, 24, "Hazel", G(hazel(0, 0, 12), 0, 0)), (84, 22, "Wilf", G(rowan(0, 0, 12), 0, 0)), (26, 54, "Olive", G(olive(0, 0, 12), 0, 0)), (66, 52, "Rowan", G(rowan(0, 0, 12), 0, 0)), (106, 54, "Chair (by marriage)", G(chair(0, 0, 11.4), 0, 0)), (42, 88, "Fern", G(fern(0, 0, 11.4), 0, 0)), (88, 88, "Ash", G(ash(0, 0, 11.4), 0, 0))])
    b += R(24, 138, 82, 14, "#fbf6e6", 2, "#8a5a2c", 0.8) + T(65, 145, "THE UNDERWOOD TREE", 7, "#4a3220", "geob", fit=74)
    item("tree", 1.3, 1.6, b, frame="gold", y=1.75)
    b = R(0, 0, 220, 150, "#d9c08f") + '<g filter="url(#rough)">' + "".join(P(d, "#b89455", "#7a5426", 1.2) for d in ["M22 44C40 24 70 30 78 46C74 62 58 60 60 78C52 96 40 92 38 76C26 70 16 58 22 44Z", "M98 34C124 22 168 24 196 40C206 58 180 66 162 62C150 80 124 74 112 60C100 58 92 46 98 34Z", "M104 78C122 72 136 84 130 102C122 120 112 116 108 100Z", "M168 92C186 84 204 94 198 108C186 116 170 110 168 92Z"]) + P("M14 110C44 98 70 128 96 116S150 120 160 130", "none", "#7c2f2a", 1.4, dash="4 3") + "</g>"
    b += R(4, 4, 212, 142, "none", 1, "#7a5426", 1.4) + T(110, 14, "THE WORLD, AS WILF REMEMBERED IT", 8, "#5a3a1c", "geob", fit=180) + T(48, 46, "Biscuits", 7, "#5a3a1c", "geoi") + T(146, 46, "Big bit", 8, "#5a3a1c", "geoi") + T(118, 96, "Hot", 6, "#5a3a1c", "geoi") + T(184, 102, "Upside down", 5, "#5a3a1c", "geoi") + T(70, 134, "Here be sofas", 7, "#7c2f2a", "geoi") + G(sofa(0, 0, 12, "#7c2f2a"), 112, 138) + G(star(0, 0, 11, "#7a5426", 4, 0.3) + T(0, -14, "N", 6, "#5a3a1c", "geob"), 24, 126)
    item("world", 2.2, 1.5, b, frame="gold", y=1.95)
    b = R(0, 0, 60, 80, "#2b4560") + T(30, 12, "SHHH", 15, "#f6e3b0", "geob") + "".join(R(10 + i * 4.6, 56 - h_, 4.2, h_, c) for i, (h_, c) in enumerate([(26, "#b5493a"), (30, "#7f9a78"), (24, "#d9a441"), (31, "#8a6aa0"), (27, "#f6efdf"), (30, "#b5493a"), (25, "#5aa0b5"), (29, "#d9a441")])) + R(7, 56, 46, 2.6, "#8d5a34") + lines(30, 66, ["Somebody on this shelf", "is not a book."], 4.4, 5.6, "#f6e3b0", "geoi", fit=52)
    item("shhh", 0.6, 0.8, b, frame="gold")
    b = R(0, 0, 120, 80, "#fbfbf8") + T(60, 9, "PLAN FOR WORKING FROM HOME", 7, NAVY, "pen", fit=104) + "".join(C(14, 22 + i * 12, 4, "none", NAVY, 1) + T(22, 22 + i * 12, t, 6.2, c, "pen", a="start", fit=90) for i, (t, c) in enumerate([("Sit on chair", NAVY), ("Check it IS a chair", BRICK), ("Coffee", NAVY), ("Nap (brainstorm)", NAVY), ("Tell Gran the printer is fine", "#4d7a5a")]))
    item("plan", 1.2, 0.8, b, frame="metal")

    # ------------------------------------------------ craft, music, games, wardrobe
    b = R(0, 0, 90, 70, "#f6efe2") + T(45, 10, "SEW WHAT?", 13, BRICK, "show") + "".join(C(16 + i * 14.6, 34, 5.6, c) + C(16 + i * 14.6, 34, 1.8, "#f6efe2") + P("M%.1f 39.6C%.1f 48 %.1f 50 %.1f 60" % (16 + i * 14.6, 10 + i * 14.6, 22 + i * 14.6, 14 + i * 15), "none", c, 0.8) for i, c in enumerate(["#e2543e", "#e0b441", "#6fae6a", "#4d8fc0", "#a584c4"])) + T(45, 64, "Buttons sorted: 0", 4.4, BROWN, "hand")
    item("sewwhat", 0.9, 0.7, b, frame="wood")
    b = C(45, 45, 42, "#fff") + "".join(P("M45 45L%.2f %.2fA40 40 0 0 1 %.2f %.2fZ" % (45 + 40 * math.cos(a), 45 + 40 * math.sin(a), 45 + 40 * math.cos(a + math.pi / 6), 45 + 40 * math.sin(a + math.pi / 6)), c) for a, c in [(i * math.pi / 6, k) for i, k in enumerate(["#e23b2e", "#ee6a2a", "#f59a23", "#f9c22e", "#f4e23a", "#a9cf3f", "#3fa54b", "#1f9a8f", "#2a7fc0", "#3a4fa5", "#7a3f9a", "#b5326f"])]) + C(45, 45, 12, "#f6efe2")
    item("wheel", 0.9, 1.05, R(0, 0, 90, 105, "#f6efe2") + b + T(45, 96, "BEIGE IS NOT ON HERE, DAD", 5.4, BROWN, "bc", fit=80), frame="white")
    for i, (nm, t, s) in enumerate([("gold1", "FOOTSTEPS IN THE HALL", "The Underwoods"), ("gold2", "WHO TURNED THAT ON", "feat. The Lamp")]):
        b = R(0, 0, 50, 66, "#141416") + C(25, 25, 20, "#d9a93a") + "".join(C(25, 25, rr, "none", "#b5852a", 0.4) for rr in (18, 16, 14, 12, 10)) + C(25, 25, 6.4, ["#b5352b", "#2b6a7d"][i]) + C(25, 25, 1, "#141416") + poly([(12, 14), (22, 22), (18, 10)], "#fff", o=0.25) + R(9, 50, 32, 11, "#c9a24a", 0.6) + T(25, 53.6, t, 2.9, "#2a1d08", "bc", fit=29) + T(25, 58, s, 2.6, "#2a1d08", "geoi")
        item(nm, 0.5, 0.66, b, frame="black")
    b = R(0, 0, 60, 84, "#f0dcb4") + T(30, 10, "PIANO", 13, "#1b1b1d", "geob") + T(30, 19, "for people with neighbours", 4.4, "#7c2f2a", "geoi", fit=52) + "".join(R(6 + i * 6, 28, 5.6, 30, "#fffdf6", 0.6, "#333", 0.4) for i in range(8)) + "".join(R(10.2 + i * 6, 28, 3.4, 18, "#1b1b1d", 0.5) for i in (0, 1, 3, 4, 5)) + lines(30, 67, ["Lesson 1: softly.", "Lesson 2: softer.", "Lesson 3: stop."], 4.4, 5.4, "#1b1b1d", "geoi")
    item("piano", 0.6, 0.84, b, frame="black")
    b = R(0, 0, 80, 100, "#16352b") + T(40, 10, "HOUSE RULES", 10, "#f6e3b0", "show", fit=70) + lines(40, 26, ["1. The house wins.", "2. The house has been", "    moving things.", "3. No feet on the table.", "4. No TABLE on the table.", "5. Granny goes first."], 5.4, 8, "#f6efdf", "bc") + "".join(G(R(-6, -8.4, 12, 16.8, "#fff", 1) + T(0, 0, s, 8, c, "geob"), 18 + i * 14.6, 84, 1, (i - 1.5) * 9) for i, (s, c) in enumerate([("A", "#c8322a"), ("K", "#1b1b1d"), ("Q", "#c8322a"), ("?", "#1b1b1d")]))
    item("houserules", 0.8, 1.0, b, frame="wood")
    b = R(0, 0, 100, 76, "#2d3a33") + T(50, 9, "GAME NIGHT", 10, "#ffe08a", "pen") + "".join(T(8, 22 + i * 10, n, 6.4, "#f6efdf", "pen", a="start") + "".join(L(52 + j * 3.4 + (j // 5) * 3, 18.6 + i * 10, 52 + j * 3.4 + (j // 5) * 3, 25.4 + i * 10, "#f6efdf", 0.9) for j in range(s)) for i, (n, s) in enumerate([("Olive", 4), ("Rowan", 1), ("Fern", 6), ("Ash", 5), ("Coffee table", 11)]))
    item("gamenight", 1.0, 0.76, b, frame="wood")
    b = R(0, 0, 70, 100, "#efe0d0") + T(35, 9, "THIS SEASON", 8, "#1b1b1d", "geo", ls=1.2) + T(35, 92, "BEIGE", 11, "#b58a5a", "geo", ls=3) + G(olive(0, 0, 62), 22, 84) + G(lamp(0, 0, 60, "#c9a272", False), 50, 84)
    item("fashion", 0.7, 1.0, b, frame="white")
    b = R(0, 0, 80, 60, "#c9a06a") + "".join(R(5 + (i % 3) * 24, 14 + (i // 3) * 22, 22, 19, c, 1) + wrap(16 + (i % 3) * 24, 18.6 + (i // 3) * 22, 20, t, 3.5, 4.2, "#222", "hand") for i, (c, t) in enumerate([("#fff", "Box 1: cables"), ("#ffe66b", "Box 2: other cables"), ("#fff", "Box 3: do not shake"), ("#f9c6cf", "Box 4: Gran's hats"), ("#fff", "Box 5: hello"), ("#bfe6f2", "Box 6: was here yesterday")])) + T(40, 8, "WHAT IS IN THE BOXES", 5.4, "#fff8e6", "bc")
    item("boxes", 0.8, 0.6, b, frame="wood")

    # ------------------------------------------------ garage, garden, front door
    for nm, t, sub, a, c in [("plate1", "CHA 1R", "GREAT BRITTLE", "#f2c230", "#1b1b1d"), ("plate2", "H1 DDEN", "HOME OF NOTHING TO SEE", "#fff", "#1d3f8f"), ("plate3", "S0 FA 55", "THE CUSHION STATE", "#cfe6d8", "#1c6b4a"), ("plate4", "4 LEGS", "NEW UPHOLSTERY", "#f6efdf", "#a5322a")]:
        item(nm, 0.5, 0.17, R(0, 0, 50, 17, a) + R(0.8, 0.8, 48.4, 15.4, "none", 1.2, c, 0.5) + T(25, 7.4, t, 10, c, "bahn", fit=43, ls=0.6) + T(25, 14.3, sub, 2.3, c, "bc", ls=0.4), frame="sheet", y=2.35)
    b = R(0, 0, 160, 100, "#b58a56") + "".join(C(4 + (i % 32) * 5, 4 + (i // 32) * 5, 0.5, "#6b4a2a") for i in range(32 * 20)) + "".join(G(P(d, "none", "#f3e6c8", 2, dash="0.1 3"), x, y) for d, x, y in [("M0 0V34M-9 0H9V-8H-9Z", 24, 34), ("M0 0L0 40M-6 -8L0 0L6 -8", 48, 36), ("M-10 0H24L30 12H-10ZM-10 0V16H-18V0Z", 80, 30), ("M0 0V26M-4 26H4V40H-4Z", 124, 26), ("M0 0A9 9 0 1 1 0.1 0M0 18V40", 144, 22)]) + T(80, 72, "EVERY TOOL HAS ITS PLACE", 9, "#fff6dc", "sten", fit=140) + T(80, 87, "(this is the place. where are the tools, Rowan)", 6, "#7c2f2a", "hand", fit=140)
    item("toolboard", 1.6, 1.0, b, frame="wood")
    b = R(0, 0, 90, 60, "#d8442f") + T(45, 13, "DAD'S GARAGE", 12, "#fff", "show", fit=82) + "".join(T(6, 26 + i * 8, a, 5.4, "#fff", "bc", a="start") + T(84, 26 + i * 8, p, 5.4, "#ffe08a", "bc", a="end") for i, (a, p) in enumerate([("Repairs", "10 pounds"), ("Repairs if you watch", "20 pounds"), ("Repairs if you help", "50 pounds"), ("Chairs", "NO MORE CHAIRS")]))
    item("dadgarage", 0.9, 0.6, b, frame="sheet")
    b = "<defs>" + grad("car", "#f3d08a", "#e88a5a") + "</defs>" + R(0, 0, 100, 70, "url(#car)") + R(0, 50, 100, 20, "#5d5a60") + C(76, 22, 10, "#fff2c8") + P("M14 50C14 40 20 38 28 37L38 25H62L74 37C86 38 90 42 90 50Z", "#2b7f86") + P("M40 28H49V37H32ZM52 28H60L68 37H52Z", "#d6eef0") + "".join(C(x, 51, 7, "#1b1b1d") + C(x, 51, 3, "#c9cdd0") for x in (30, 74)) + T(50, 64, "THE PROJECT - SINCE 1998", 6, "#fff", "bc", ls=0.6)
    item("carposter", 1.0, 0.7, b, frame="tape")
    stains("oil", 1.1, 0.9, "#1a1612", 4, 0.75, 6)
    b = G(R(2, 2, 216, 6, "#f2c230") + T(110, 34, "MUM'S CAR", 30, "#f4f1e0", "sten", fit=150) + T(110, 62, "(not a shelf)", 14, "#f4f1e0", "sten"), f="worn")
    item("parkline", 2.2, 0.74, b, kind="floor", px=110)
    b = R(0, 0, 100, 60, "#6b4a2d", 3) + '<g filter="url(#worn)">' + T(50, 24, "OH NO,", 18, "#f6e3b0", "cg") + T(50, 44, "NOT YOU AGAIN", 12.4, "#f6e3b0", "cg", fit=86) + "</g>"
    item("doormat", 1.0, 0.6, b, kind="floor", px=220, alpha=True)
    b = C(40, 26, 38, "#24425e", "#e9dcb8", 1.6, ry=24) + T(40, 15, "No.", 8, "#e9dcb8", "geoi") + T(40, 28, "12", 20, "#e9dcb8", "geob") + T(40, 42, "THE UNDERWOODS", 4.6, "#e9dcb8", "bc", ls=0.5)
    item("number", 0.8, 0.52, b, kind="wall", alpha=True, y=1.75)
    b = R(0, 0, 70, 50, "#fff") + T(35, 11, "BEWARE", 14, "#c8322a", "imp", ls=1) + T(35, 22, "OF THE CHAIR", 8, "#1b1b1d", "imp") + chair(35, 47, 22, "#1b1b1d", True)
    item("beware", 0.7, 0.5, b, frame="sheet")
    b = paper(50, 68, "#fffdf4") + T(25, 9, "LOST CAT", 11, "#c8322a", "imp") + R(9, 16, 32, 26, "#cfe0c2") + G(cat(0, 0, 22, "#8d8a88"), 25, 41) + lines(25, 49, ["Answers to: Sofa", "Does not answer."], 4.4, 5.4, "#222", "bc") + T(25, 62, "FOUND! was on the sofa", 4.4, "#2f7f46", "pen", rot=-3, fit=44)
    item("lostcat", 0.5, 0.68, b, frame="tape")
    b = R(0, 0, 50, 70, "#2f6b46") + T(25, 10, "GARDEN", 9, CREAM, "cg") + T(25, 19, "OPEN DAY", 9, CREAM, "cg") + "".join(L(10 + i * 10, 56, 10 + i * 10, 42 - (i % 2) * 5, "#8fbf6a", 1) + "".join(C(10 + i * 10 + 3.4 * math.cos(a), 40 - (i % 2) * 5 + 3.4 * math.sin(a), 2.2, c) for a in [j * 1.257 for j in range(5)]) + C(10 + i * 10, 40 - (i % 2) * 5, 1.7, "#f6d25a") for i, c in enumerate(["#e98a7a", "#f6efdf", "#e98a7a", "#f6efdf"])) + T(25, 63, "Meet the gnomes. Count them.", 3.5, CREAM, "geoi", fit=44)
    item("openday", 0.5, 0.7, b, frame="sheet")
    r = random.Random(3)
    b = '<g filter="url(#chalk)">' + "".join(R(60 - (26 if n in (4, 7) else 13) if k == 0 else 60, 340 - i * 38, 26, 36, "none", 0, c, 3) + T((47 if k == 0 else 73) if n in (4, 7) else 60, 358 - i * 38, str(n + k), 22, c, "kid") for i, (n, c, ks) in enumerate([(1, "#ffffff", 1), (2, "#f9c6cf", 1), (3, "#bfe6f2", 1), (4, "#ffe66b", 2), (6, "#ffffff", 1), (7, "#c8ecc0", 2), (9, "#f9c6cf", 1)]) for k in range(ks)) + "</g>"
    b = '<g filter="url(#chalk)">'
    y = 336
    for nums, c in [((1,), "#ffffff"), ((2,), "#f9c6cf"), ((3,), "#bfe6f2"), ((4, 5), "#ffe66b"), ((6,), "#ffffff"), ((7, 8), "#c8ecc0"), ((9,), "#f9c6cf"), ((10,), "#bfe6f2")]:
        for j, n in enumerate(nums):
            x = 60 - 17 * len(nums) + 34 * j
            b += R(x + 1, y, 32, 38, "none", 0, c, 3) + T(x + 17, y + 20, str(n), 22, c, "kid")
        y -= 41
    item("hopscotch", 1.2, 3.8, b + "</g>", kind="floor", px=130)
    b = '<g filter="url(#chalk)">' + C(40, 40, 18, "none", "#ffe66b", 4) + "".join(L(40 + 23 * math.cos(a), 40 + 23 * math.sin(a), 40 + 34 * math.cos(a), 40 + 34 * math.sin(a), "#ffe66b", 4) for a in [i * math.pi / 5 for i in range(10)]) + G(cat(0, 0, 66, "#cfe6f2"), 120, 92, 1) + P("M160 96C166 60 174 60 178 96M152 72L170 84L188 70", "none", "#f9c6cf", 4) + C(170, 46, 11, "none", "#f9c6cf", 4) + T(104, 118, "ASH WOZ ERE", 15, "#ffffff", "kid") + "</g>"
    item("chalk", 2.1, 1.3, b, kind="floor", px=170)
