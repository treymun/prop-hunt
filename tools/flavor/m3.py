"""The Supermarket: SHELF LIFE, "Food that stays put." Its mascot is Captain Can. Some of the stock has been there for years.
Some of the stock was not there yesterday."""
from kit import *

TEAL, RED, SUN, CREAM, LEAF, INK = "#14585f", "#d8342b", "#ffc531", "#fbf4e2", "#4f9a45", "#17232b"


def captain(x, y, h, flip=False, arm=True):
    """Captain Can: a tin with a cape."""
    k = h / 100.0
    b = P("M-16 -70C-52 -62 -58 -30 -46 -6C-34 -14 -24 -12 -12 -18Z", "#2a6db0") + P("M-16 -70C-40 -58 -42 -34 -36 -12", "none", "#1f5288", 2)
    b += R(-13, -16, 8, 14, "#f2f2ee", 2) + R(5, -16, 8, 14, "#f2f2ee", 2) + C(-11, -2, 7.5, "#2a6db0", ry=4) + C(11, -2, 7.5, "#2a6db0", ry=4)
    b += R(-24, -76, 48, 60, "#c9ced2") + C(0, -16, 24, "#b4babf", ry=6) + R(-24, -66, 48, 42, RED) + C(0, -24, 24, RED, ry=6) + C(0, -66, 24, "#c9ced2", ry=6) + R(-24, -76, 48, 10, "#c9ced2") + C(0, -76, 24, "#e4e8ea", ry=6) + C(0, -76, 18, "#c2c8cc", ry=4)
    b += R(14, -70, 6, 48, "#fff", 3, o=0.25) + C(0, -32, 11, SUN, ry=8) + T(0, -32, "CC", 10, INK, "imp")
    b += eyes(0, -52, 7.4, 2.4) + P("M-8 -41Q0 -35 8 -41", "none", INK, 2)
    b += (P("M24 -54C36 -58 40 -70 38 -82", "none", "#f2c9a0", 7) + C(38, -86, 6.4, "#fff") if arm else P("M24 -52C34 -48 36 -38 28 -32", "none", "#f2c9a0", 7) + C(26, -31, 6, "#fff")) + P("M-24 -52C-34 -48 -36 -38 -28 -32", "none", "#f2c9a0", 7) + C(-26, -31, 6, "#fff")
    return G(b, x, y, k, flip=flip)


def melon(x, y, r, face=True):
    b = C(0, 0, 10, "#3f8a3a") + "".join(P("M%d -9.4C%d -4 %d 4 %d 9.4" % (q * 0.4, q * 1.5, q * 1.5, q * 0.4), "none", "#245a24", 1.6) for q in (-5, -2, 2, 5)) + (eyes(0, -1.5, 2.5) + P("M-3 4Q0 6 3 4", "none", "#16330f", 0.9) if face else "") + P("M0 -10Q1 -13 4 -13", "none", "#6b4a2d", 1.2)
    return G(b, x, y, r / 10.0)


def cow(x, y, h, flip=False):
    k = h / 60.0
    b = R(-34, -46, 56, 28, "#fff", 10) + C(-14, -38, 9, "#222", ry=7) + C(6, -28, 7, "#222", ry=6) + "".join(R(q, -22, 6, 22, "#fff") + R(q, -5, 6, 5, "#333") for q in (-31, -21, 6, 15)) + C(-6, -18, 6, "#f3b3b8", ry=4)
    b += P("M18 -54C18 -62 40 -62 40 -52L38 -34C36 -28 24 -28 22 -34Z", "#fff") + C(30, -34, 8.6, "#f3b3b8", ry=6) + C(27, -34, 1.2, "#a5666c") + C(33, -34, 1.2, "#a5666c") + C(25, -49, 2, "#111") + C(35, -49, 2, "#111") + P("M18 -54L10 -58M40 -54L48 -58", "none", "#222", 4) + P("M-34 -40C-42 -36 -42 -24 -40 -18", "none", "#fff", 2.6) + C(-40, -17, 2.8, "#222")
    return G(b, x, y, k, flip=flip)


def penguin(x, y, h, c="#1f2a36"):
    k = h / 50.0
    return G(C(0, -22, 13, c, ry=20) + C(0, -19, 9, "#fff", ry=15) + C(0, -40, 9, c) + C(-3, -41, 2.2, "#fff") + C(3, -41, 2.2, "#fff") + C(-2.6, -41, 1, "#111") + C(3.4, -41, 1, "#111") + poly([(-2.6, -38), (2.6, -38), (0, -34)], "#f0992a") + P("M-12 -30C-19 -22 -19 -14 -16 -10M12 -30C19 -22 19 -14 16 -10", "none", c, 4) + C(-6, -1.5, 5, "#f0992a", ry=2.2) + C(6, -1.5, 5, "#f0992a", ry=2.2), x, y, k)


def loaf(x, y, w, face=False):
    k = w / 40.0
    return G(P("M-20 0C-24 -8 -20 -17 -12 -17H12C20 -17 24 -8 20 0Z", "#c98038") + "".join(P("M%d -15C%d -11 %d -8 %d -6" % (q, q + 3, q + 3, q + 1), "none", "#f0c078", 2.4) for q in (-11, -2, 7)) + (eyes(0, -6, 2.8) if face else ""), x, y, k)


def draw():
    # ------------------------------------------------ the shop
    b = captain(66, 148, 138) + T(140, 62, "SHELF LIFE", 84, CREAM, "imp", a="start", fit=410, stroke=TEAL, sw=7) + T(140, 62, "SHELF LIFE", 84, CREAM, "imp", a="start", fit=410) + R(140, 106, 410, 34, RED, 4) + T(345, 124, "Food that stays put.", 25, CREAM, "cg", fit=380)
    item("logo", 5.6, 1.55, b, kind="paint", y=2.5)
    b = C(150, 150, 145, TEAL) + C(150, 150, 132, "none", SUN, 5) + captain(150, 232, 150) + T(150, 60, "SHELF LIFE", 40, CREAM, "imp", fit=170) + T(150, 258, "Food that stays put.", 15, SUN, "cg", fit=130)
    item("floor_logo", 3.0, 3.0, G(b, f="worn"), kind="floor", px=130)

    def flag(name, a, title, sub, art, c, tc="#fff"):
        b = R(0, 0, 110, 240, a) + R(0, 150, 110, 90, c) + poly([(0, 150), (110, 128), (110, 152), (0, 152)], c) + art + lines(55, 180, title, 23, 23, tc, "imp", fit=98) + T(55, 180 + 23 * len(title), sub, 9.6, tc, "bc", fit=98)
        item(name, 1.1, 2.4, b, kind="cloth", alpha=False)
    flag("cl_fresh", "#dff0c8", ["FRESH", "TODAY"], "(it walked in this morning)", melon(55, 80, 42), LEAF)
    flag("cl_dairy", "#cfe8f4", ["DAIRY"], "ask about our quiet cows", cow(52, 118, 78), "#2a6db0")
    flag("cl_bread", "#f9e3b8", ["BREAD"], "it loafs about all day", loaf(55, 74, 82, True) + loaf(55, 120, 70), "#a8562a")
    flag("cl_deal", SUN, ["BIG", "DEAL"], "well, medium", captain(55, 128, 112), RED)
    flag("cl_still", "#f6efe0", ["STILL", "HERE"], "since 1986. so is the soup", "".join(R(22 + i * 22, 84 - (i % 2) * 22, 22, 28, [RED, "#2a6db0", LEAF][i % 3], 3, "#fff", 1) for i in range(3)) + eyes(55, 78, 6), TEAL)
    b = R(0, 0, 420, 80, RED) + R(6, 6, 408, 68, "none", 0, SUN, 3) + T(228, 30, "GRAND RE-OPENING", 36, CREAM, "imp", fit=330) + T(228, 59, "(we never closed, we just could not find the door)", 14, SUN, "bc", fit=340) + captain(34, 74, 64)
    item("cl_grand", 4.2, 0.8, b, kind="cloth", alpha=False)

    # ------------------------------------------------ the ends of the shelves (104 x 115)
    def cap(name, a, art, rows, sub, tc=CREAM, sc=None):
        b = R(0, 0, 104, 115, a) + art + lines(52, 74, rows, 19, 18, tc, "imp", fit=94) + T(52, 108, sub, 7.4, sc or tc, "bc", fit=94)
        item("cap_" + name, 1.04, 1.15, b, frame="white")

    def flash(x, y, t, c=SUN, tc=RED, r=24):
        return star(x, y, r, c, 14, 0.8) + T(x, y, t, r * 0.62, tc, "imp", fit=r * 1.45)
    cap("two", TEAL, "".join(R(26 + i * 28, 18, 22, 34, RED, 3) + C(37 + i * 28, 18, 11, "#e4e8ea", ry=3) for i in range(2)) + eyes(65, 34, 4) + flash(86, 22, "2 FOR 1", r=16), ["TWO FOR ONE"], "One of them is not a tin.")
    cap("find", RED, C(46, 34, 20, "none", CREAM, 6) + L(60, 48, 78, 64, CREAM, 8) + G(eyes(0, 0, 5.5), 46, 34), ["BUY ONE", "FIND ONE"], "Somewhere in aisle two.")
    cap("beans", SUN, "".join(C(20 + i * 13, 42 - (i % 2) * 12, 8.4, "#d8662b", ry=6) for i in range(6)) + eyes(59, 30, 3.4), ["NEW! SAME BEANS"], "They have been here a while. They know things.", INK)
    cap("move", "#2a3f6b", crate(52, 60, 48, "#d99a52", True) + flash(88, 18, "-10%", r=15), ["10% OFF", "ANYTHING THAT MOVES"], "Staff will not chase it.")
    cap("soup", "#a8562a", P("M22 34H82C82 54 68 60 52 60C36 60 22 54 22 34Z", CREAM) + C(52, 34, 30, "#e0782f", ry=6) + "".join(P("M%d 24C%d 18 %d 14 %d 8" % (q, q - 4, q + 4, q), "none", CREAM, 2) for q in (38, 52, 66)), ["SOUP OF THE DAY"], "It is still yesterday's. It is doing fine.")
    cap("tin", CREAM, R(37, 12, 30, 42, "#8f9a9f", 2) + R(37, 20, 30, 26, "#dfe4e6") + T(52, 33, "?", 24, INK, "imp"), ["HAVE YOU SEEN", "THIS TIN?"], "It was on this shelf. It had no label. It waved.", RED, INK)
    cap("stack", "#5b3f86", "".join(R(22 + i * 15 + j * 7.5, 46 - j * 13, 14, 12, [RED, SUN, "#57b7d8"][(i + j) % 3], 1) for j in range(4) for i in range(4 - j)) + captain(88, 62, 34), ["STACK NEATLY"], "Captain Can is watching. He has no eyelids.")
    cap("mystery", INK, T(52, 36, "???", 44, "#8ff0a0", "imp"), ["MYSTERY FLAVOUR"], "Might be chicken. Might be Colin.", "#8ff0a0", CREAM)

    # ------------------------------------------------ advertisements
    def ad(name, title, sub, art, a, c, tc=CREAM):
        b = "<defs>" + grad("ad" + name, a, c) + "</defs>" + R(0, 0, 70, 100, "url(#ad%s)" % name) + art + lines(35, 68, title, 13, 12.5, tc, "imp", fit=62) + T(35, 94, sub, 4.6, tc, "geoi", fit=62)
        item("ad_" + name, 0.7, 1.0, b, frame="white")
    ad("milk", ["MILK. NOW", "10% WETTER"], "No cow was surprised.", P("M24 56V24L30 12H40L46 24V56Z", "#fff") + R(24, 32, 22, 14, "#2a6db0") + T(35, 39, "MILK", 7, "#fff", "imp") + R(30, 8, 10, 5, "#2a6db0", 1), "#57a5d8", "#1f4f8f")
    ad("cheese", ["MATURE", "CHEDDAR"], "It does not laugh at your jokes.", poly([(10, 54), (60, 54), (60, 28)], SUN) + poly([(10, 54), (60, 28), (48, 18)], "#ffe08a") + eyes(44, 42, 4) + L(40, 50, 49, 50, INK, 1.2) + C(28, 49, 2.4, "#dba01c") + C(55, 48, 1.8, "#dba01c"), "#e0782f", "#9c3a22")
    ad("water", ["WATER: NOW WITH", "MORE WATER"], "Best before: the sea.", P("M29 58V28C29 22 32 20 32 14H38C38 20 41 22 41 28V58Z", "#bfe9f7") + R(29, 34, 12, 13, "#fff") + R(32, 10, 6, 4, "#2a6db0"), "#2fa3b5", "#14585f")
    ad("eggs", ["SIX EGGS"], "Five of them are eggs.", "".join(C(17 + (i % 3) * 18, 34 + (i // 3) * 18, 7, "#f6e3c8", ry=9) for i in range(6)) + eyes(53, 50, 2.6) + R(7, 44, 56, 4, "#8f9a9f"), "#8fbf5a", "#3f7a3a")
    ad("fish", ["FISH FINGERS"], "Please stop asking about the hands.", G(C(0, 0, 18, "#f0992a", ry=10) + poly([(-16, 0), (-28, -9), (-28, 9)], "#f0992a") + C(9, -3, 3, "#fff") + C(10, -3, 1.5, "#111"), 38, 36) + "".join(C(62, 24 - i * 7, 2 - i * 0.4, "none", CREAM, 0.7) for i in range(3)), "#1f6f9a", "#12324a")
    ad("roll", ["LOO ROLL", "IS BACK"], "It will not say where it has been.", toilet_roll(35, 56, 42) + eyes(35, 36, 3.6), "#e98aa0", "#a33c62")
    b = R(0, 0, 160, 90, "#f6efe0") + T(80, 10, "EMPLOYEE OF THE MONTH", 11, TEAL, "imp", ls=0.8)
    for i, (m, n, art) in enumerate([("OCTOBER", "Melon", melon(20, 25, 15)), ("NOVEMBER", "Melon", melon(20, 25, 15) + P("M8 14C12 4 28 4 32 14Z", RED)), ("DECEMBER", "A different melon", melon(20, 25, 15) + L(13, 18, 27, 18, INK, 1.4) + C(15, 20, 4, "none", INK, 1) + C(25, 20, 4, "none", INK, 1))]):
        x = 10 + i * 48
        b += R(x, 20, 44, 46, "#c9a24a") + inset(x + 2.5, 22.5, 39, 41, 40, 42, R(0, 0, 40, 42, "#cfe3ea") + G(art, 0, 6)) + T(x + 22, 72, m, 5.4, RED, "bc", ls=0.5) + T(x + 22, 80, n, 5.4, INK, "hand", fit=42)
    item("employees", 1.6, 0.9, b, frame="wood")
    cert("cert_shelf", "Best Kept Shelf 2019", "Aisle Two", "Runner up 2020 to 2025, when nobody could say for sure which shelf it was")
    portrait("founder", suit(50, 74, "#24414a", "#d8342b") + R(34, 26, 32, 5, "#8f9a9f") + R(34, 40, 32, 5, "#8f9a9f") + R(34, 54, 32, 5, "#8f9a9f") + R(33, 22, 3, 44, "#6f7a80") + R(64, 22, 3, 44, "#6f7a80") + eyes(50, 34.5, 3.4) + "".join(R(38 + i * 8, 47, 6, 7, [RED, SUN, LEAF][i], 0.8) for i in range(3)) + P("M42 62Q50 66 58 62", "none", "#5a3a22", 2.4), "Sir Reginald Shelf, founder")
    motiv("m_stock", "STOCK", "Take stock. If it takes you back, leave.", "".join(R(8 + i * 8.6, 46 - j * 9, 8, 8.4, [RED, SUN, "#57b7d8"][(i + j) % 3], 0.6) for j in range(3) for i in range(4)) + person(44, 46, 22, smile=False), ("#23404a", "#e0a05a"))
    motiv("m_queue", "PATIENCE", "The other queue is always faster. The other queue knows.", "".join(person(8 + i * 8.6, 46, 22, top=[RED, SUN, LEAF, "#57b7d8"][i], style=i % 4) for i in range(4)) + plant(43, 46, 20), ("#3b2f5c", "#c86a7a"))

    # ------------------------------------------------ notices
    def sign(name, rows, w, h, a, c, sub=None, art="", frame="sheet", f="bc", size=None):
        W, H = w * 100, h * 100
        n = len(rows)
        size = size or H * 0.62 / n
        top = H * (0.44 if sub else 0.5) - (n - 1) * size * 0.5
        b = R(0, 0, W, H, a) + R(1.2, 1.2, W - 2.4, H - 2.4, "none", 1, c, 0.8) + art + "".join(T(W / 2, top + i * size, t, size * 0.96, c, f, fit=W - 8) for i, t in enumerate(rows)) + (T(W / 2, H - H * 0.14, sub, H * 0.13, c, "bc", fit=W - 8) if sub else "")
        item(name, w, h, b, frame=frame)
    sign("ten", ["10 ITEMS OR FEWER"], 1.2, 0.36, TEAL, CREAM, "We count. We have counted you.")
    sign("trolley", ["PLEASE RETURN", "YOUR TROLLEY"], 1.0, 0.6, SUN, INK, "The last three left on their own.")
    sign("refunds", ["REFUNDS"], 1.0, 0.5, CREAM, RED, "Goods must be unopened, unused and not looking at us.", size=26)
    sign("number", ["NOW SERVING", "8"], 0.8, 0.6, "#15181c", "#ff7a3a", "You are number 941.", size=20)
    sign("fridge", ["THIS IS NOT A FRIDGE"], 0.9, 0.3, "#fff", RED, "It was never a fridge. Step away.")
    sign("wet", ["FLOOR IS LAVA"], 0.8, 0.36, SUN, INK, "(it is just wet. but be careful)")
    sign("yoghurt", ["NOT YOUR", "YOGHURT"], 0.6, 0.46, "#fff", RED, "You know who you are, Colin.", frame="tape", f="pen")
    sign("melons", ["DAYS SINCE THE", "MELONS MOVED:", "0"], 0.9, 0.8, LEAF, CREAM, "Previous record: 2")
    sign("locker", ["LOCKER 3 IS", "NOT A LOCKER"], 0.7, 0.4, CREAM, INK, frame="tape", f="pen")
    sign("bins", ["SHUT THE LID"], 0.9, 0.46, "#2f4a3a", CREAM, "People are sleeping in there.")
    sign("goods", ["GOODS IN"], 1.4, 0.46, TEAL, SUN, "Ring once. Ring twice if the goods rang first.")
    b = R(0, 0, 70, 100, "#fff") + R(0, 0, 70, 20, RED) + T(35, 10.5, "PRODUCT RECALL", 10, "#fff", "imp", fit=62) + G(R(-16, -20, 32, 18, "#aab2b7", 3) + R(-10, -24, 8, 6, "#e8b878", 1) + R(2, -24, 8, 6, "#e8b878", 1) + eyes(0, -12, 3), 35, 54) + T(35, 64, "ONE TOASTER", 9, INK, "imp") + lines(35, 74, ["Do not plug it in.", "Do not name it.", "It knows what it did."], 5.6, 7, INK, "bc")
    item("recall", 0.7, 1.0, b, frame="tape")
    b = R(0, 0, 110, 80, "#fff") + T(55, 9, "PLEASE DO NOT SERVE", 10, RED, "imp", fit=100)
    for i, (n, w, art) in enumerate([("The Duck", "pays in bread", duck(20, 28, 22)), ("Ottoman", "ate aisle four", G(C(0, -10, 10, "#a9713f") + C(6, -8, 6, "#c98f5a", ry=4.6) + C(10, -9, 2, "#111") + C(1, -13, 1.5, "#111") + P("M-8 -16C-16 -14 -14 -2 -10 0Z", "#7c4f28"), 18, 28)), ("Man in coat", "is four cans", G(P("M-10 0L-7 -18H7L10 0Z", "#8a7a5a") + R(-5, -25, 10, 8, RED, 1) + C(0, -25, 5, "#e4e8ea", ry=1.4) + eyes(0, -21, 1.7), 20, 29))]):
        b += photo(20 + i * 35, 40, 30, 38, art, [-3, 2, -2][i], n, INK, "#cfd8dc") + T(20 + i * 35, 67, w, 4.8, INK, "hand", fit=32)
    item("banned", 1.1, 0.8, b, frame="metal")
    b = R(0, 0, 90, 70, "#f9f6ec") + T(45, 8, "BEANS SOLD", 8, TEAL, "imp") + L(10, 60, 84, 60, INK, 0.8) + L(10, 14, 10, 60, INK, 0.8) + P("M12 56L24 50L36 52L48 38L58 42L70 22L82 16", "none", RED, 1.8) + C(82, 16, 2.4, RED) + T(68, 34, "who is buying", 4.6, INK, "hand") + T(68, 39, "all the beans", 4.6, INK, "hand")
    item("beans_chart", 0.9, 0.7, b, frame="black")
    b = R(0, 0, 100, 70, "#fdfdfa") + T(50, 8, "ROTA", 9, TEAL, "pen") + "".join(L(8, 16 + i * 9, 94, 16 + i * 9, "#9aa5ab", 0.5) + (T(10, 21 + i * 9, n, 5.4, INK, "pen", a="start") if n else "") + "".join(T(40 + j * 12, 21 + i * 9, t, 5, c, "pen", fit=11) for j, (t, c) in enumerate(row)) for i, (n, row) in enumerate([("", [(d, TEAL) for d in ("Mo", "Tu", "We", "Th", "Fr")]), ("Priya", [("tills", INK)] * 5), ("Colin", [("bread", INK), ("bread", INK), ("hiding", RED), ("hiding", RED), ("bread", INK)]), ("Marta", [("milk", INK)] * 4 + [("nap", "#2a6db0")]), ("Melon", [("shelf", LEAF)] * 5)]))
    item("rota", 1.0, 0.7, b, frame="metal")
    b = R(0, 0, 60, 80, "#f7f3e6") + T(30, 9, "LOST", 13, RED, "imp") + lines(30, 22, ["One shopping list."], 5.4, 7, INK, "bc") + G(R(-15, 0, 30, 36, "#fff", 0, "#bbb", 0.4) + "".join(T(-12, 5 + i * 6, t, 4.2, "#2a4d8f", "hand", a="start") for i, t in enumerate(["bread", "milk", "lamp food", "more tape", "apologise"])), 30, 28, 1, -3) + T(30, 73, "If found, please do not judge.", 4, INK, "geoi")
    item("lostlist", 0.6, 0.8, b, frame="tape")
    safety("s_stack", "STACK SAFELY", "If the stack leans, you lean the other way.", "".join(R(12 + (j % 2) * 2 + j * 0.8, 26 - j * 7, 18, 6.4, [RED, SUN, "#57b7d8"][j % 3], 0.6) for j in range(4)) + person(36, 33, 24, smile=False, top=TEAL), c=SUN)
    safety("s_cold", "KEEP IT SHUT", "The penguins pay the heating bill.", R(10, 2, 24, 31, "#dbe9ef", 2) + R(12, 4, 20, 27, "#9fc7da") + penguin(19, 31, 18) + penguin(27, 31, 14), c="#2a6db0", headc="#fff")
    safety("hands", "WASH YOUR HANDS", "Then wash the fruit. Then the fruit washes you.", G(melon(0, 0, 11), 22, 18) + "".join(C(x, y, r, "#cfeefa", "#7db7d2", 0.5) for x, y, r in [(8, 22, 4), (36, 20, 5), (12, 10, 3), (33, 8, 3)]), c=LEAF, headc="#fff", w=0.42, h=0.56)

    # ------------------------------------------------ borders high on the walls, and pictures on them
    item("band_veg", 4.0, 0.4, "".join(G(a, 20 + i * 40, 33) for i, a in enumerate([melon(0, -13, 13, False), G(P("M-4 0L0 -26L4 0Z", "#ef8a2f") + P("M0 -26C-6 -34 -2 -34 0 -30C2 -34 6 -34 0 -26Z", LEAF), 0, 0, 0.95), C(0, -12, 11, "#d8342b") + P("M0 -22Q2 -28 6 -28", "none", "#5a3a22", 1.6) + C(6, -25, 4, LEAF, ry=2), G(C(0, -8, 9, "#f2c230") + C(0, -20, 7, "#f2c230"), 0, 0), C(0, -13, 12, "#6f4a9a") + P("M-6 -24L0 -20L6 -24L3 -28H-3Z", LEAF), melon(0, -13, 13, True), G(P("M-4 0L0 -26L4 0Z", "#ef8a2f") + P("M0 -26C-6 -34 -2 -34 0 -30C2 -34 6 -34 0 -26Z", LEAF), 0, 0, 0.95, 20), C(0, -11, 10, "#8fbf4a") + P("M0 -20Q1 -25 4 -25", "none", "#5a3a22", 1.4), C(0, -12, 11, "#f0992a") + C(2, -22, 3, LEAF, ry=1.6), C(-6, -8, 6, "#d8342b") + C(6, -8, 6, "#d8342b") + P("M-6 -14Q0 -28 6 -28M6 -14Q6 -22 6 -28", "none", LEAF, 1.2)])), kind="paint", px=170)
    item("band_cow", 4.0, 0.6, P("M0 46C50 30 110 44 170 40C240 30 320 46 400 36V60H0Z", "#6fb35a") + cow(60, 50, 32) + cow(180, 48, 28, True) + cow(318, 50, 34) + "".join(L(i * 20 + 6, 60, i * 20 + 6, 45, "#fff", 2.4) for i in range(20)) + L(0, 50, 400, 50, "#fff", 2.4), kind="paint", px=150)
    item("band_ice", 4.0, 0.6, P("M0 46C40 40 60 50 110 44C170 38 210 50 260 45C320 40 350 50 400 44V60H0Z", "#e6f5fb") + "".join(penguin(x, 52, h, c) for x, h, c in [(40, 34, "#1f2a36"), (62, 28, "#1f2a36"), (150, 32, "#1f2a36"), (236, 34, "#1f2a36"), (256, 24, "#33506b"), (340, 32, "#1f2a36")]) + G(chair(0, 0, 26, "#1f2a36"), 182, 52) + "".join(T(i * 40 + 18, 12 + (i % 3) * 6, "*", 20, "#bfe6f5", "imp") for i in range(10)), kind="paint", px=150)
    item("band_loaf", 4.0, 0.4, "".join(G(loaf(0, 0, 34, i == 3) if i % 2 else G(P("M0 0V-22", "none", "#c9963a", 1.6) + "".join(C(s * 3.4, -8 - j * 5, 3.6, "#e3b457", ry=2) for j in range(4) for s in (-1, 1)), 0, 0), 20 + i * 40, 32) for i in range(10)), kind="paint", px=150)
    item("band", 4.0, 0.3, R(-2, 0, 404, 20, TEAL) + R(-2, 23, 404, 7, SUN), kind="paint", px=80)
    b = R(0, 0, 300, 130, "#bfe3f0") + C(252, 28, 15, "#fff3c0") + P("M0 78C60 50 120 72 180 64C230 54 270 70 300 60V130H0Z", "#9ccf7a") + P("M0 96C60 80 130 98 190 88C240 80 280 92 300 88V130H0Z", "#6fb35a") + cow(70, 112, 48) + cow(150, 100, 30, True) + G(cow(0, 0, 44), 226, 114) + sofa(184, 120, 16, "#222") + speech(112, 46, 62, 18, "#fff", -0.6) + T(112, 46, "Is that cow a sofa?", 7, INK, "hand", fit=56)
    item("mural_cow", 3.0, 1.3, b, kind="paint", alpha=False, px=190, y=2.6)
    b = "".join(C(16 + (i % 9) * 33 + (i // 9) * 12, 98 - (i // 9) * 24, 13, c) for i, c in enumerate([RED, "#f0992a", LEAF, RED, "#8fbf4a", "#f0992a", RED, "#8fbf4a", RED] * 3)) + melon(150, 62, 30) + G(P("M0 0C-6 -20 6 -44 24 -50C16 -34 18 -12 8 2Z", "#f6d23a"), 226, 86) + T(150, 16, "EAT YOUR GREENS", 22, TEAL, "show", fit=240)
    item("mural_veg", 3.2, 1.3, b, kind="paint", y=2.6, px=190)

    # ------------------------------------------------ outside: painted on the bricks
    b = "<defs>" + grad("sa", "#ff5f7a", "#ffb347", False) + "</defs>" + '<g filter="url(#rough)">' + C(120, 120, 88, "url(#sa)") + C(330, 90, 60, "#37c6d0") + P("M20 200C120 170 260 220 420 180", "none", "#1b1b24", 10) + "</g>" + chameleon(232, 206, 168, "#47c26a", "#ffd83a") + P("M300 96C352 70 372 108 404 92", "none", "#ff3f6c", 7) + G(mug(0, 0, 34, "#f6efe0"), 408, 110) + "".join(P("M%d %dv%d" % (x, 204, ln), "none", c, 4) for x, ln, c in [(90, 22, "#ff5f7a"), (180, 14, "#47c26a"), (250, 26, "#47c26a"), (340, 18, "#37c6d0")]) + T(60, 30, "BLEND IN", 34, "#1b1b24", "show", rot=-6, fit=116) + T(394, 222, "by NOBODY", 12, "#1b1b24", "pen")
    item("street", 4.4, 2.35, b, kind="paint", y=1.95, px=200)
    b = G(G(P("M0 0H34L30 18H6Z", "none", "#15151a", 3) + C(10, 25, 3.6, "#15151a") + C(26, 25, 3.6, "#15151a") + P("M0 0L-8 -12H-16", "none", "#15151a", 3), 72, 66) + P("M30 92C20 70 26 52 42 48C52 46 58 54 56 64C62 70 58 88 50 92Z", "#15151a") + C(52, 44, 10, "#15151a") + C(46, 34, 5, "#15151a") + P("M30 90C12 92 6 80 12 70", "none", "#15151a", 3) + C(56, 42, 1.6, "#fff") + poly([(60, 44), (68, 47), (60, 50)], "#15151a") + T(60, 108, "I ONLY CAME FOR CHEESE", 11, RED, "sten", fit=112), f="worn")
    item("stencil", 1.2, 1.16, b, kind="paint", y=1.3)
    b = '<g filter="url(#rough)">' + T(100, 38, "STILL LIFE CREW", 40, "#57d0ff", "show", fit=186, stroke="#15151a", sw=5) + T(100, 38, "STILL LIFE CREW", 40, "#57d0ff", "show", fit=186) + T(104, 74, "we were never here", 14, "#ff5f7a", "pen") + "</g>"
    item("tag", 2.0, 0.86, b, kind="paint", y=1.6)
    b = "".join(G(R(0, 0, 50, 70, c) + a, x, y, 1, rr) for x, y, c, rr, a in [(6, 6, SUN, -2, T(25, 14, "CIRCUS", 12, RED, "show", fit=44) + chair(25, 58, 34, INK) + T(25, 64, "ONE CHAIR. ONE NIGHT.", 4, INK, "bc")), (60, 10, "#37506b", 1.5, T(25, 12, "GHOST TOUR", 8, CREAM, "imp") + P("M12 56C10 26 40 26 38 56L32 51L25 56L18 51Z", CREAM) + eyes(25, 38, 3) + T(25, 64, "of this exact bin", 4.6, CREAM, "geoi")), (112, 5, RED, -1, T(25, 14, "VOTE", 14, CREAM, "imp") + melon(25, 38, 14) + T(25, 62, "MELON FOR MAYOR", 5.6, CREAM, "bc", fit=44))])
    item("bills", 1.7, 0.86, b, kind="paint", y=1.6, px=300)

    # ------------------------------------------------ floors
    b = G(P("M20 100L70 100M70 100M0 0", "none") + poly([(50, 6), (92, 52), (66, 52), (66, 190), (34, 190), (34, 52), (8, 52)], SUN), f="worn")
    item("arrow", 1.0, 2.0, b, kind="floor", px=80)
    b = G(C(50, 50, 47, TEAL) + C(50, 50, 41, "none", CREAM, 2.4) + G(C(-9, 4, 6, CREAM, ry=11) + C(-9, 20, 4.6, CREAM, ry=5) + C(9, -2, 6, CREAM, ry=11) + C(9, 14, 4.6, CREAM, ry=5), 50, 34) + T(50, 70, "WAIT HERE", 12, SUN, "imp") + T(50, 81, "like a lamp", 7, CREAM, "bc"), f="worn")
    item("wait", 0.9, 0.9, b, kind="floor", px=240)
    b = G(C(60, 60, 57, "#2a6db0") + C(60, 60, 50, "none", "#fff", 2) + penguin(60, 78, 56) + T(60, 92, "MIND THE ICE", 11, "#fff", "imp") + T(60, 102, "so do we", 7, "#fff", "bc"), f="worn")
    item("ice", 1.2, 1.2, b, kind="floor", px=220)
    b = G(C(60, 60, 57, LEAF) + C(60, 60, 50, "none", CREAM, 2) + melon(60, 48, 24) + T(60, 84, "5 A DAY", 15, CREAM, "imp") + T(60, 97, "6 if one escapes", 7.4, CREAM, "bc"), f="worn")
    item("five", 1.2, 1.2, b, kind="floor", px=220)
    stains("milk", 1.0, 0.8, "#f4f2ea", 3, 0.7, 14)
    stains("jam", 0.7, 0.6, "#7c1f2a", 3, 0.6, 3)
    stains("oil", 1.1, 0.9, "#14110e", 3, 0.6, 12)
    r = random.Random(5)
    item("steps", 0.9, 2.8, "".join(G(C(0, 0, 5, "#1c1c1f", ry=8, o=0.5) + C(0, 12.5, 4, "#1c1c1f", ry=4.4, o=0.5), 26 if i % 2 else 60, 24 + i * 34, 1, r.uniform(-12, 12)) for i in range(8)), kind="floor", px=110)
    def bay(name, big, small, art=""):
        item(name, 1.8, 1.5, G(T(90, 44 if not art else 22, big, 60 if not art else 30, "#f2efe4", "sten", fit=168) + art + T(90, 130 if art else 96, small, 17, "#f2efe4", "sten", fit=168), f="worn"), kind="floor", px=110)
    bay("bay_7", "7", "FREE SINCE 2019")
    bay("bay_melon", "MELON", "RESERVED: STAFF", melon(90, 76, 30, False))
    bay("bay_small", "VERY", "SMALL CARS", G(P("M-26 8C-26 -2 -18 -4 -10 -5L-4 -14H10L18 -5C26 -4 28 0 28 8Z", "#f2efe4") + C(-14, 9, 5, "#f2efe4") + C(16, 9, 5, "#f2efe4"), 90, 70))
    bay("bay_sleigh", "SLEIGHS", "ONLY IN DECEMBER", G(P("M-30 10H24C34 10 36 0 30 -4M-24 10V2H16V10M-24 2C-30 -12 -18 -16 -14 -4H14L22 2", "none", "#f2efe4", 5), 90, 72))
