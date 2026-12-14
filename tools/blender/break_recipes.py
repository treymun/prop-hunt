"""How every prop comes apart (1.29.0), for break_props.py. Add a prop to PropLibrary.PROPS -> add it here (without: DEFAULT by its material),
run tools/bake_breaks.py, look at it with tools/break_preview.gd.

RECIPES[name] = one of
  wood(n=14, ...)                 a leaf: what this region is made of (STUFF in break_props.py) and into how many pieces it goes. Options:
       grain="x|y|z|auto"         along which way wood splits, slabs lie (auto = along each piece)     board=0.2   how wide the boards are (m)
       panels="lrfbtd"            a box: these sides come off first (left right front back top down; front = +z)      lip=0.02  how deep they go      core=[("x", 0.5)]  the box that is left inside is cut here too
       staves=5                   a drum: comes apart round its upright middle        at=[("y", 0.5)]  cuts at these places first
       crumbs=0.1   parts smaller than this share of the prop stay on their neighbour (knobs)
       mix=[(colour, None), (colour, cloth())]   one body, several stuffs: where the skin has the second colour the inside is cloth      each=True   panels of every part
       deep=[(0, colour), (0.01, colour)]   the inside's colour by how far under the skin it lies      tint, through, edge, inner, bend, cut: see STUFF
  H(0.02, wood(...), fill=soil(...))   hollow with walls this thick (m), maybe filled with something
  cut("y", 0.4, below, above)     two regions, parted at this share of the prop's size (own=True: of this region's size)
  sort(rule, yes, no)             by the model's separate parts: rule(part, prop)
INSIDE[name] = [(thing, how many, options)]: what lies in its hollow and falls out.
"""
import numpy as np

WOOD, BARE, DULL, FOAM, FLUFF, CHINA, PLASTIC, CARD, PAGES, SOIL, PULP, CRUMB, BOARD, RUBBER, GLASS = range(1, 16)


def leaf(of):
    return lambda n=8, **k: dict(of=of, n=n, **k)


wood, sheet, bar, iron, plastic, rubber, china, clay, glass, card, paper, foam, fluff, soil, pulp, crumb, leaves, cloth = [leaf(s) for s in (
    "wood", "sheet", "bar", "iron", "plastic", "rubber", "china", "clay", "glass", "card", "paper", "foam", "fluff", "soil", "pulp", "crumb", "leaf", "cloth")]


def _of(node):
    return node["of"] if isinstance(node, dict) else next(_of(x) for x in node[1:] if isinstance(x, (dict, tuple)) and x and (isinstance(x, tuple) or "of" in x))


def H(wall, child, of=None, **k):
    return ("hollow", dict(of=of or _of(child), wall=wall, **k), child)


def cut(axis, share, low, high, **k):
    return ("cut", axis, share, low, high, k)


def sort(rule, yes, no):
    return ("sort", rule, yes, no)


def span(b, p):
    """Where a part lies in the prop, as shares: (low corner, high corner)."""
    s = p.hi - p.lo
    return (b.V.min(0) - p.lo) / s, (b.V.max(0) - p.lo) / s


def big(share):
    """Parts with more than this share of the whole skin."""
    return lambda b, p: b.area().sum() > share * p.skin


def inside(lo, hi):
    """Parts that lie between these corners (shares)."""
    return lambda b, p: (span(b, p)[0] >= np.array(lo) - 0.01).all() and (span(b, p)[1] <= np.array(hi) + 0.01).all()


def middle(axis, a, b_):
    """Parts whose middle lies between a and b along an axis."""
    i = "xyz".index(axis)
    return lambda b, p: a <= (span(b, p)[0][i] + span(b, p)[1][i]) * 0.5 <= b_


def tall(share):
    """Parts taller than this share of the prop."""
    return lambda b, p: span(b, p)[1][1] - span(b, p)[0][1] > share


def rounded(b, p):
    """Balls."""
    return 113.0 * abs(b.volume()) ** 2 > 0.72 * b.area().sum() ** 3 and b.area().sum() > 0.004


def both(f, g):
    return lambda b, p: f(b, p) and g(b, p)


DEFAULT = {
    "wood": wood(14),
    "cloth": foam(12),
    "paper": H(0.005, card(10, panels="lrfbtd")),
    "glass": H(0.008, glass(14)),
    "ceramic": H(0.013, china(14)),
    "plant": pulp(10),
    "plastic": H(0.006, plastic(12)),
    "metal": H(0.009, sheet(10)),
}

# ---------------------------------------------------------------- used more than once
BOX = H(0.006, card(11, panels="tlrfbd", lip=0.014))
PEEL = [(0, (0.95, 0.5, 0.08)), (0.006, (1.0, 0.86, 0.62)), (0.012, (1.0, 0.62, 0.12))] # an orange: skin, white, flesh
APPLE = [(0, (0.8, 0.12, 0.08)), (0.004, (1.0, 0.95, 0.72)), (0.05, (0.98, 0.93, 0.68))]
RED, BLUE, GREEN, YELLOW = (0.8, 0.1, 0.08), (0.1, 0.28, 0.8), (0.12, 0.55, 0.18), (0.98, 0.78, 0.08)
FRUIT = [((0.8, 0.58, 0.36), wood()), ((0.75, 0.14, 0.1), pulp(tint=(1.0, 0.92, 0.7))), ((0.92, 0.55, 0.12), pulp(tint=(1.0, 0.62, 0.14)))]
WHITE_FOAM = (0.98, 1.12, 1.6) # (over the yellow picture of foam: white)
SCREEN = lambda n: glass(n, inner=PLASTIC, tint=(0.35, 0.42, 0.45)) # dark glass, not a white sheet
GRILL = cut("y", 0.42, bar(7), sheet(9, bend=0.6))
HALF = [("y", 0.5)] # tall boxes: no side so long that it hides whoever falls out
GNOME = H(0.014, clay(13, through=0, tint=(1.0, 0.96, 0.9)))
FLOWERS = cut("y", 0.40, H(0.013, clay(9), fill=soil(7)), leaves(13))

RECIPES = {
    # wood
    "Crate": sort(big(0.22), wood(8), sort(big(0.1), H(0.015, wood(8, panels="lrfbtd")), wood(16, crumbs=0.2))),
    "Wooden Chair": wood(15, board=0.12),
    "Bench": cut("x", 0.10, iron(3), cut("x", 0.90, wood(14, grain="x", board=0.12), iron(3))),
    "Tree Stump": wood(13, grain="y", board=0.24, deep=[(0, (0.5, 0.33, 0.22)), (0.02, (0.72, 0.5, 0.32)), (0.035, (1, 0.95, 0.85))]),
    "Picnic Table": wood(20, board=0.16),
    "School Desk": cut("y", 0.64, bar(8), H(0.014, wood(8, grain="x"))),
    "Pallet Stack": wood(24, board=0.13, shortest=0.3),
    "Coffee Table": wood(16, board=0.16),
    "Picnic Basket": H(0.012, wood(13, cut="tear", bend=0.5, tint=(0.95, 0.8, 0.6))),
    "Planter Box": cut("y", 0.48, H(0.02, wood(9, panels="lrfb", lip=0.04, grain="x"), fill=soil(7)), leaves(13)),
    "Trophy Cabinet": H(0.018, cut("z", 0.42, wood(9, panels="lrtdb", lip=0.03, board=0.35), cut("z", 0.80, wood(9, board=0.3), wood(8, grain="y")))),
    "Art Easel": wood(13, board=0.16),
    "Upright Piano": H(0.02, wood(15, panels="tlrbfd", lip=0.04, board=0.3)),
    "Dining Table": wood(16, board=0.22),
    "Wardrobe": H(0.02, wood(23, panels="flrbtd", lip=0.04, board=0.3)),
    "Nightstand": H(0.016, wood(12, panels="flrbtd", lip=0.035, board=0.22)),
    "Produce Crate": cut("y", 0.52, H(0.011, wood(14, panels="lrfbd", lip=0.022, grain="auto", board=0.1, mix=[((0.8, 0.58, 0.36), None), FRUIT[1], FRUIT[2]])), pulp(7, through=0.95)),
    "Workbench": cut("y", 0.50, iron(6), wood(13, grain="x", board=0.16)),
    "Coat Rack": wood(14, board=0.1, mix=[((0.3, 0.13, 0.1), None), ((0.33, 0.3, 0.27), cloth()), ((0.12, 0.11, 0.11), cloth())]),
    "Toy Chest": sort(big(0.2), H(0.014, wood(12, panels="lrfb", lip=0.03, through=0)), plastic(5)),
    "Guitar Stand": sort(big(0.5), H(0.005, wood(13, cut="shard")), bar(12)),
    "Skateboard": sort(big(0.5), wood(7, grain="x", board=0.1), rubber(14)),
    "Cable Spool": sort(big(0.5), wood(17, board=0.16), rubber(10)),
    "Dresser": wood(27, board=0.2, crumbs=0.1),
    # metal
    "Barrel": H(0.008, cut("y", 0.06, sheet(1), cut("y", 0.94, sheet(12, staves=5), sheet(1)))),
    "Fridge": sort(big(0.5), H(0.02, sheet(18, at=HALF, panels="lfbtd", lip=0.045, edge=FOAM, core=[("z", 0.5), ("x", 0.45)]), inner=PLASTIC), sheet(6, edge=FOAM)),
    "Trash Can": sort(big(0.5), H(0.007, cut("y", 0.78, sheet(7, staves=4), sheet(3))), bar(12)),
    "Cabinet": H(0.009, sheet(16, at=[("x", 0.5)], panels="flrbtd")),
    "Floor Lamp": sort(big(0.5), cloth(7), cut("y", 0.05, iron(2), bar(5))),
    "Microwave": H(0.008, cut("z", 0.85, sheet(7, panels="lrtbd"), glass(7, edge=GLASS))),
    "Paint Bucket": H(0.006, cut("y", 0.80, sheet(6, staves=4), sheet(2)), fill=pulp(6, tint=(1.0, 0.8, 0.04))),
    "Filing Cabinet": H(0.008, cut("z", 0.93, sheet(13, at=HALF, panels="lrbtd"), sheet(5, at=[("y", 0.27), ("y", 0.5), ("y", 0.73)], straight=0.1))),
    "Stool": cut("y", 0.80, bar(8), foam(4)),
    "Washing Machine": H(0.009, cut("z", 0.93, sheet(8, panels="lrbtd"), sheet(4))),
    "Server Rack": sheet(17, at=HALF, panels="lrfbtd", lip=0.05),
    "Shopping Cart": bar(13, cut="tear"),
    "Can Stack": H(0.003, sheet(15, bend=0.6), cells=18),
    "Freezer": H(0.015, cut("z", 0.88, sheet(16, at=HALF, panels="lrbtd", lip=0.04, edge=FOAM, core=[("x", 0.35), ("x", 0.5)]), glass(9))),
    "Cash Register": H(0.006, plastic(13)),
    "Traffic Sign": cut("y", 0.70, bar(4), sheet(5)),
    "Hydrant": H(0.02, iron(12)),
    "Locker": H(0.008, sheet(18, at=HALF, panels="flrbtd")),
    "Metal Crate": H(0.010, sheet(12, panels="lrfbtd", lip=0.05)),
    "Toolbox": H(0.006, cut("y", 0.62, sheet(6, panels="lrfbd"), sheet(4))),
    "Folding Chair": cut("y", 0.40, bar(6), cut("y", 0.56, plastic(4), cut("y", 0.64, bar(2), plastic(4)))),
    "Coffee Maker": sort(big(0.5), H(0.005, cut("y", 0.5, plastic(6), plastic(6))), plastic(1)),
    "Fire Extinguisher": H(0.006, cut("y", 0.80, sheet(8), bar(2))),
    "Vending Machine": sort(big(0.5), H(0.012, cut("z", 0.86, sheet(14, at=HALF, panels="lrbtd", lip=0.05), sheet(6, at=HALF))), plastic(12)),
    "Copier": H(0.007, plastic(16, panels="tlrfb", lip=0.03)),
    "Park Grill": GRILL,
    "Barbecue": GRILL,
    "Dumpster": H(0.012, sheet(19, at=[("x", 0.5)], panels="lrfbt", lip=0.05)),
    "Park Lamp": cut("y", 0.83, iron(6), glass(9, edge=BARE)),
    "Wheelbarrow": cut("y", 0.42, bar(6), sheet(8)),
    "Hurdle": cut("y", 0.76, bar(6), plastic(5)),
    "Water Fountain": H(0.010, sheet(12)),
    "Bike Rack": bar(11),
    "Stove": H(0.010, sheet(13, panels="flrbtd", lip=0.04)),
    "Kitchen Sink": cut("y", 0.55, sheet(9), bar(2)),
    "Car": sort(big(0.5), H(0.035, sheet(21, bend=0.7)), rubber(4)),
    "Bakery Rack": cut("x", 0.10, bar(4), cut("x", 0.90, crumb(16, deep=[(0, (0.75, 0.46, 0.18)), (0.02, (1, 0.94, 0.8))]), bar(4))),
    "Produce Scale": cut("y", 0.42, H(0.006, plastic(8)), cut("y", 0.80, bar(1), sheet(4))),
    "Hand Truck": bar(11, cut="tear"),
    "Step Ladder": bar(12),
    "Gas Cylinder": H(0.009, sheet(9)),
    "Pallet Jack": bar(12, cut="tear"),
    "Desk Fan": sheet(11, bend=0.7),
    "Shredder": sort(big(0.5), H(0.005, plastic(10, one=True)), H(0.004, plastic(10, one=True))),
    "Tricycle": bar(19),
    "Scooter": bar(15),
    "Tool Cart": sort(big(0.5), H(0.008, sheet(8, panels="flrbd")), sort(big(0.1), sheet(3), bar(17))),
    "Projector Cart": sort(middle("y", 0.8, 1), H(0.006, plastic(10)), sort(big(0.1), sheet(6), bar(14))),
    "Ball Cart": sort(rounded, H(0.012, rubber(9, bend=0.8)), bar(21)),
    "Forklift": sort(big(0.2), H(0.012, sheet(9)), iron(22)),
    "Mini Fridge": sort(big(0.5), H(0.010, sheet(16, at=HALF, panels="lfbtd", edge=FOAM, core=[("z", 0.5), ("x", 0.5)]), inner=PLASTIC), sort(tall(0.5), glass(8, at=[("y", 0.355), ("y", 0.63)], straight=0.05), sort(big(0.02), sheet(3), sheet(1, crumbs=0.9)))),
    "Microscope": sort(big(0.3), H(0.004, plastic(5)), bar(20)),
    "Bicycle": bar(31),
    "Music Stand": cut("y", 0.72, bar(6), sheet(6)),
    "Snare Drum": sort(big(0.5), H(0.004, wood(11, staves=4, cut="shard")), wood(4)),
    "Toaster": H(0.004, sheet(9, panels="flrbt", lip=0.012)),
    "Kettle": sort(big(0.5), H(0.004, sheet(9)), plastic(1)),
    "Cooking Pot": sort(big(0.5), sheet(7), sheet(3)),
    # plastic, rubber
    "Traffic Cone": sort(big(0.5), rubber(8, edge=PLASTIC, through=0.95), rubber(5)),
    "Beach Ball": H(0.006, plastic(10, cut="tear", bend=0.9)),
    "Water Cooler": cut("y", 0.66, H(0.008, plastic(9, panels="lrfb", lip=0.03)), H(0.005, plastic(8))),
    "Tire": H(0.03, rubber(10, staves=6)),
    "Printer": H(0.006, plastic(13, panels="tlrfb", lip=0.03)),
    "Basketball": H(0.012, rubber(9, bend=0.8)),
    "Lunch Tray": cut("y", 0.28, plastic(6), pulp(10, through=0.95)),
    "Arcade Cabinet": H(0.016, wood(19, panels="lrbftd", lip=0.04, cut="grain", board=0.4)),
    "Spring Rider": cut("y", 0.34, bar(4), H(0.010, plastic(11))),
    "Sand Pail": cut("y", 0.60, H(0.006, plastic(8), fill=crumb(7, tint=(0.95, 0.8, 0.52))), plastic(4)),
    "Cooler": H(0.020, cut("y", 0.70, plastic(8, panels="lrfb", lip=0.04, edge=FOAM, through=0, tint=WHITE_FOAM, inner=PLASTIC), plastic(4, edge=FOAM, through=0, tint=WHITE_FOAM)), inner=PLASTIC),
    "Rubber Duck": H(0.010, plastic(11, cut="tear", bend=0.6)),
    "School Chair": cut("y", 0.42, bar(7), cut("y", 0.56, plastic(5), cut("y", 0.66, bar(2), plastic(4)))),
    "Pencil Cup": cut("y", 0.54, H(0.005, plastic(8)), wood(6, grain="y")),
    "Wet Floor Sign": plastic(9),
    "Soda Crate": cut("y", 0.56, H(0.007, plastic(9, panels="lrfb")), glass(16)),
    "Shopping Basket": plastic(12),
    "Mop Bucket": sort(big(0.5), H(0.006, plastic(13)), plastic(2)),
    "Recycle Bin": H(0.006, cut("y", 0.78, plastic(8), plastic(5))),
    "Laundry Basket": cut("y", 0.58, H(0.008, plastic(9, one=True)), cloth(9, cut="lump", bend=0)),
    "Vacuum": sort(big(0.5), H(0.006, plastic(10)), sort(big(0.15), bar(6), rubber(4))),
    "Milk Crates": sort(big(0.2), plastic(16), glass(10)),
    "Road Barrier": sort(big(0.5), H(0.008, plastic(9)), plastic(10)),
    "Detergent Jug": sort(big(0.5), H(0.004, plastic(9)), plastic(1)),
    "Water Pack": H(0.003, plastic(20, bend=0.8), cells=26),
    "Lunchbox": H(0.004, plastic(10)),
    "Pencil Case": H(0.003, cloth(7)),
    "Water Bottle": H(0.003, plastic(8)),
    # glass
    "Computer Monitor": cut("y", 0.22, plastic(4), H(0.004, cut("z", 0.5, plastic(5), SCREEN(12), own=True), of="plastic", inner=PLASTIC)),
    "TV": cut("y", 0.11, bar(3), H(0.005, cut("z", 0.5, plastic(6), SCREEN(14), own=True), of="plastic", inner=PLASTIC)),
    "Table Lamp": sort(big(0.5), cloth(6), H(0.010, china(10))),
    "Globe": cut("y", 0.17, iron(2), H(0.007, plastic(11))),
    "Juice Bottles": sort(both(big(0.2), middle("y", 0, 0.3)), card(5), H(0.004, glass(24), cells=26)),
    "Floor Mirror": sort(big(0.25), glass(12), wood(18, board=0.1)),
    "Vase": cut("y", 0.50, H(0.005, china(11)), leaves(9)),
    # china, stone
    "Bathtub": cut("y", 0.90, china(15), china(4)),
    "Toilet": H(0.016, china(18)),
    "Sink": cut("y", 0.88, H(0.014, china(15)), bar(2)),
    "Bird Bath": clay(15),
    "Garden Gnome": GNOME,
    "Lawn Gnome": GNOME,
    "Flower Pot": FLOWERS,
    "Potted Flower": FLOWERS,
    "Mug": china(10),
    # paper, cardboard
    "Small Box": BOX,
    "Cardboard Box": BOX,
    "Archive Box": BOX,
    "Cereal Box": card(12, panels="lrfbt", lip=0.012, core=[("y", 0.45), ("x", 0.5)]),
    "Flipchart": cut("y", 0.36, bar(6), paper(8)),
    "Textbook Stack": sort(big(0.5), paper(9, at=[("y", 0.22), ("y", 0.42), ("y", 0.62), ("y", 0.8)], straight=0.05), paper(5)),
    "Book Pile": paper(10, at=[("y", 0.16), ("y", 0.33), ("y", 0.5), ("y", 0.66), ("y", 0.82)], straight=0.05),
    "Binders": H(0.003, card(11, at=[("x", 0.26), ("x", 0.5), ("x", 0.74)], straight=0.05)),
    "Chip Bags": H(0.003, plastic(10, cut="tear", bend=1.0, inner=BARE), inner=BARE),
    "Pasta Boxes": sort(big(0.1), H(0.003, card(16, panels="flrb", lip=0.008, each=True)), card(4)),
    "Toilet Paper": sort(big(0.5), fluff(14, at=[("x", 0.5), ("y", 0.25), ("y", 0.5), ("y", 0.75)], straight=0.2), plastic(2)),
    # cloth, foam, stuffing
    "Couch": sort(middle("y", 0, 0.13), wood(4), foam(21)),
    "Office Chair": sort(big(0.2), foam(8), plastic(22)),
    "Bed": cut("x", 0.07, wood(5), cut("x", 0.93, cut("y", 0.36, wood(5, grain="x"), foam(12)), wood(5))),
    "Rug": cloth(12, bend=1.2),
    "Book Bag": H(0.007, cloth(11)),
    "Gym Mat": foam(13),
    "Armchair": cut("y", 0.07, wood(4), foam(14)),
    "Sack Pile": H(0.007, cloth(11, at=[("y", 0.36), ("y", 0.66)]), fill=crumb(8, tint=(1.0, 0.86, 0.6))),
    "Teddy Bear": sort(big(0.5), fluff(13), plastic(4)),
    "Dog Bed": sort(big(0.5), fluff(12), plastic(2)),
    "Bean Bag": H(0.008, cloth(9), fill=foam(8, tint=WHITE_FOAM)),
    "Ironing Board": sort(big(0.5), cloth(6, cut="tear", edge=FOAM, through=0), sort(middle("y", 0.8, 1), H(0.004, plastic(5)), bar(14))),
    "Sports Bag": sort(big(0.5), H(0.007, cloth(10)), cloth(14)),
    "Stroller": sort(big(0.1), cloth(11), bar(18)),
    "Umbrella Stand": sort(big(0.15), cloth(11), bar(18)),
    "Cushion": fluff(10),
    "Shoe Pair": rubber(8, through=0.9, edge=PLASTIC),
    "Towel Stack": cloth(12, at=[("y", 0.24), ("y", 0.5), ("y", 0.72)], straight=0.2, cut="lump", bend=0),
    # plants, food
    "Potted Plant": sort(inside((0.2, 0, 0.2), (0.8, 0.4, 0.8)), H(0.014, clay(9), fill=soil(7)), leaves(16)),
    "Watermelon": pulp(15, deep=[(0, (0.2, 0.42, 0.1)), (0.012, (0.88, 0.95, 0.72)), (0.028, (0.95, 0.8, 0.66)), (0.045, (0.88, 0.13, 0.12)), (1, (0.9, 0.16, 0.14))]),
    "Bread Loaf": crumb(11, grain="x", cut="slab", deep=[(0, (0.66, 0.4, 0.16)), (0.005, (0.9, 0.72, 0.45)), (0.011, (1.0, 0.97, 0.88))]),
    "Fruit Bin": sort(big(0.4), wood(13, board=0.12), pulp(19, deep=PEEL)),
    "Fruit Bowl": cut("y", 0.46, wood(7, cut="shard"), pulp(13, deep=APPLE)),
    "Bookshelf": cut("x", 0.06, wood(3), cut("x", 0.94, cut("y", 0.95, cut("z", 0.12, wood(3), paper(18, grain="x", cut="slab",
        at=[("y", 0.21), ("y", 0.37), ("y", 0.53), ("y", 0.69), ("y", 0.84)], straight=0.1)), wood(2)), wood(3))),
}

WHITE_PAPER = dict(tint=(1, 1, 1))
INSIDE = {
    "Archive Box": [("papers", 9)],
    "Car": [("engine", 1), ("wire", 3)],
    "Cardboard Box": [("crumpled", 6)],
    "Small Box": [("crumpled", 5)],
    "Fridge": [("can", 4), ("bottle", 3), ("carton", 2), ("cheese", 1)],
    "Mini Fridge": [("can", 3)],
    "Freezer": [("carton", 5), ("ice", 3)],
    "Trash Can": [("papers", 2), ("can", 3), ("crumpled", 4), ("bottle", 1)],
    "Recycle Bin": [("papers", 3), ("can", 3), ("crumpled", 3), ("bottle", 2)],
    "Dumpster": [("sack", 4), ("can", 3), ("crumpled", 3), ("carton", 2)],
    "Cabinet": [("book", 4), ("papers", 4)],
    "Filing Cabinet": [("papers", 8), ("folder", 4)],
    "Locker": [("book", 4), ("papers", 3), ("ball", 1)],
    "Wardrobe": [("clothes", 5), ("hanger", 3)],
    "Nightstand": [("book", 3), ("papers", 2)],
    "Water Cooler": [("board", 1), ("wire", 2), ("motor", 1)],
    "Microwave": [("board", 1), ("wire", 3), ("motor", 1)],
    "Printer": [("board", 2), ("wire", 3), ("papers", 3), ("rod", 2)],
    "Copier": [("board", 2), ("wire", 3), ("papers", 6), ("rod", 2)],
    "Cash Register": [("board", 1), ("wire", 2), ("coin", 10), ("money", 4)],
    "Computer Monitor": [("board", 1), ("wire", 2, dict(flat=True))],
    "TV": [("board", 2), ("wire", 3, dict(flat=True))],
    "Server Rack": [("board", 5), ("wire", 6)],
    "Arcade Cabinet": [("board", 2), ("wire", 4), ("coin", 6)],
    "Vending Machine": [("can", 6), ("board", 1), ("wire", 1), ("coin", 4)],
    "Washing Machine": [("drum", 4), ("motor", 1), ("wire", 2), ("clothes", 3), ("board", 1)],
    "Stove": [("wire", 3), ("board", 1), ("coil", 2)],
    "Coffee Maker": [("board", 1), ("wire", 2, dict(flat=True)), ("coil", 1)],
    "Toaster": [("toast", 2), ("wire", 2), ("coil", 2)],
    "Vacuum": [("motor", 1), ("wire", 2), ("dust", 5)],
    "Produce Scale": [("board", 1), ("wire", 2), ("coil", 1)],
    "Projector Cart": [("board", 1), ("wire", 2)],
    "Shredder": [("strip", 12)],
    "Toolbox": [("spanner", 4), ("driver", 4), ("coin", 3)],
    "Tool Cart": [("spanner", 3), ("driver", 3)],
    "Metal Crate": [("can", 5), ("straw", 8)],
    "Cereal Box": [("ring", 18)],
    "Pasta Boxes": [("spaghetti", 12)],
    "Can Stack": [("peas", 12)],
    "Chip Bags": [("chip", 16)],
    "Toilet Paper": [("tube", 4)],
    "Book Bag": [("book", 4), ("papers", 3), ("pencil", 3), ("apple", 1)],
    "Sports Bag": [("clothes", 4), ("bottle", 1), ("ball", 1)],
    "Lunchbox": [("sandwich", 2), ("apple", 1), ("carrot", 2)],
    "Pencil Case": [("pencil", 7)],
    "Picnic Basket": [("apple", 3), ("sandwich", 3), ("bottle", 1)],
    "Binders": [("page", 9, dict(x=0.19, z=0.25))],
    "Textbook Stack": [("page", 8, dict(x=0.15, z=0.2))],
    "Book Pile": [("page", 8, dict(x=0.11, z=0.16))],
    "Couch": [("coil", 6)],
    "Armchair": [("coil", 6)],
    "Bed": [("coil", 5)],
    "Cooler": [("ice", 8), ("can", 4)],
    "Toy Chest": [("block", 8), ("ball", 2)],
    "Fire Extinguisher": [("powder", 6)],
    "Upright Piano": [("string", 8), ("key", 10)],
    "Water Fountain": [("rod", 3)],
    "Produce Crate": [("orange", 6), ("apple", 5)],
    "Kettle": [("coil", 1)],
    "Trophy Cabinet": [("trophy", 5, dict(size=0.75))],
    "Laundry Basket": [("clothes", 5)],
}

# ---------------------------------------------------------------- the things inside: small shapes of their own


def turned(rng, stand=False):
    """Any way round, or only round the upright axis."""
    a = rng.uniform(0, 6.2832)
    if stand:
        return np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
    q = rng.normal(size=4)
    w, x, y, z = q / np.linalg.norm(q)
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
        [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def block(x, y, z, at=(0, 0, 0)):
    v = np.array([(i, j, k) for i in (-0.5, 0.5) for j in (-0.5, 0.5) for k in (-0.5, 0.5)]) * (x, y, z) + at
    q = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    return v, np.array([t for a, b, c, d in q for t in ((a, b, c), (a, c, d))])


def lathe(rings, seg=10, at=(0, 0, 0)):
    """A body turned round y: rings = [(radius, height)] from below to above."""
    a = np.arange(seg) * 6.2832 / seg
    v, t = [(0, rings[0][1], 0)], []
    for r, y in rings:
        v += [(r * np.cos(x), y, r * np.sin(x)) for x in a]
    v.append((0, rings[-1][1], 0))
    n = len(rings)
    for i in range(seg):
        j = (i + 1) % seg
        t.append((0, 1 + i, 1 + j))
        for k in range(n - 1):
            p, q = 1 + k * seg, 1 + (k + 1) * seg
            t += [(p + i, q + i, q + j), (p + i, q + j, p + j)]
        t.append((len(v) - 1, 1 + (n - 1) * seg + j, 1 + (n - 1) * seg + i))
    return np.array(v, float) + at, np.array(t)


def ball(r, squash=1.0, seg=10):
    k = np.linspace(-1.45, 1.45, 6)
    return lathe([(r * np.cos(a), r * np.sin(a) * squash) for a in k], seg)


def tube(path, r, seg=5):
    """A round wire along a path."""
    p = np.array(path, float)
    d = np.gradient(p, axis=0)
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    up = np.array([0.0, 1, 0]) if abs(d[0][1]) < 0.9 else np.array([1.0, 0, 0])
    v, t = [p[0]], []
    for q, w in zip(p, d):
        x = np.cross(up, w)
        x /= np.linalg.norm(x)
        y = np.cross(w, x)
        up = y
        v += [q + r * (x * np.cos(a) + y * np.sin(a)) for a in np.arange(seg) * 6.2832 / seg]
    v.append(p[-1])
    n = len(p)
    for i in range(seg):
        j = (i + 1) % seg
        t.append((0, 1 + j, 1 + i))
        for k in range(n - 1):
            a, b = 1 + k * seg, 1 + (k + 1) * seg
            t += [(a + i, b + j, b + i), (a + i, a + j, b + j)]
        t.append((len(v) - 1, 1 + (n - 1) * seg + i, 1 + (n - 1) * seg + j))
    return np.array(v), np.array(t)


def lump(rng, r, stretch=(1, 1, 1), rough=0.25):
    v, t = ball(r, seg=8)
    way = rng.normal(size=(5, 3))
    f = 1 + rough * np.sin(v / r @ way.T * 1.6 + rng.uniform(0, 6.28, 5)).mean(1) * 1.6
    return v * f[:, None] * stretch, t


def curl(rng, x, z, thick, bend):
    """A thin sheet with a wave in it."""
    n = 6
    u = np.linspace(-0.5, 0.5, n)
    h = bend * x * (np.cos(u * 3.0 + rng.uniform(-0.5, 0.5)) - 0.8)
    v, t = [], []
    for i in range(n):
        for dy in (-0.5, 0.5):
            for k in (-0.5, 0.5):
                v.append((u[i] * x, h[i] + dy * thick, k * z))
    for i in range(n - 1):
        a, b = i * 4, i * 4 + 4
        for p, q in ((0, 1), (3, 2), (1, 3), (2, 0)):
            t += [(a + p, b + p, b + q), (a + p, b + q, a + q)]
    t += [(0, 1, 3), (0, 3, 2), (4 * n - 4, 4 * n - 1, 4 * n - 3), (4 * n - 4, 4 * n - 2, 4 * n - 1)]
    v, t = np.array(v), np.array(t)
    tri = v[t]
    return v, t if np.einsum("ij,ij->", tri[:, 0], np.cross(tri[:, 1], tri[:, 2])) > 0 else t[:, ::-1]


CUP = [(0.02, 0.0302), (0.008, 0.05), (0.01, 0.075), (0.04, 0.1), (0.045, 0.15)]
def rag(rng, x, z, thick, n=9):
    """A piece of cloth dropped anyhow: a sheet with folds both ways."""
    u, w = np.meshgrid(np.linspace(-0.5, 0.5, n), np.linspace(-0.5, 0.5, n), indexing="ij")
    f = rng.uniform(0, 6.28, 6)
    h = 0.030 * np.sin(u * 9 + w * 4 + f[0]) + 0.022 * np.sin(w * 11 - u * 5 + f[1]) + 0.012 * np.sin(u * 17 + f[2])
    px = u * x * (0.8 + 0.12 * np.sin(w * 7 + f[3])) + 0.02 * np.sin(w * 8 + f[4])
    pz = w * z * (0.85 + 0.12 * np.sin(u * 6 + f[5]))
    top = np.stack([px, h + thick / 2, pz], -1).reshape(-1, 3)
    v = np.concatenate([top, top - (0, thick, 0)])
    t, m = [], n * n
    for i in range(n - 1):
        for j in range(n - 1):
            a, b, c, d = i * n + j, (i + 1) * n + j, (i + 1) * n + j + 1, i * n + j + 1
            t += [(a, c, b), (a, d, c), (m + a, m + b, m + c), (m + a, m + c, m + d)]
    rim = [i * n for i in range(n)] + [(n - 1) * n + j for j in range(1, n)] + [i * n + n - 1 for i in range(n - 2, -1, -1)] + list(range(n - 2, 0, -1))
    for a, b in zip(rim, rim[1:] + rim[:1]):
        t += [(a, b, m + b), (a, m + b, m + a)]
    return v, np.array(t)


COLOURS = [RED, BLUE, YELLOW, GREEN, (0.9, 0.42, 0.08), (0.5, 0.16, 0.6), (0.1, 0.6, 0.65), (0.92, 0.9, 0.86)]


def thing(what, rng, i, **k):
    """One thing: of = [(corners, triangles, which inside it shows, colour)], stuff = how it flies, stand = upright on the floor of the hollow."""
    c = COLOURS[(i * 3 + int(rng.integers(0, 2))) % len(COLOURS)]
    grey = (0.75, 0.76, 0.78)
    if what == "papers":
        return dict(stuff="paper", of=[(*curl(rng, 0.21, 0.297, 0.0016, 0.18), PLASTIC, (1, 1, 0.98))] if k.get("big", True) else [])
    if what == "page":
        return dict(stuff="paper", lie=True, of=[(*block(k["x"], 0.0012, k["z"]), PLASTIC, (1, 1, 0.97))], opt=dict(bend=0.9))
    if what == "money":
        return dict(stuff="paper", of=[(*curl(rng, 0.15, 0.065, 0.0016, 0.2), PLASTIC, (0.5, 0.68, 0.45))])
    if what == "strip":
        return dict(stuff="paper", of=[(*curl(rng, 0.2, 0.012, 0.0016, rng.uniform(0.1, 0.4)), PLASTIC, (0.97, 0.97, 0.95))])
    if what == "straw":
        return dict(stuff="paper", of=[(*curl(rng, 0.16, 0.02, 0.003, rng.uniform(0.1, 0.4)), WOOD, (1.05, 0.95, 0.75))])
    if what == "folder":
        return dict(stuff="card", of=[(*curl(rng, 0.23, 0.31, 0.004, 0.06), PLASTIC, (0.82, 0.66, 0.4))])
    if what == "crumpled":
        return dict(stuff="paper", of=[(*lump(rng, 0.04, rough=0.5), CARD if i % 2 else PLASTIC, (1.1, 1.05, 1.0) if i % 2 else (0.95, 0.95, 0.93))])
    if what == "sack":
        return dict(stuff="cloth", of=[(*lump(rng, 0.2, (1, 0.85, 1), 0.3), PLASTIC, (0.07, 0.07, 0.08))])
    if what == "powder":
        return dict(stuff="fluff", of=[(*lump(rng, 0.032, rough=0.4), FLUFF, (1, 1, 1))])
    if what == "dust":
        return dict(stuff="fluff", of=[(*lump(rng, 0.03, (1.3, 0.8, 1), 0.5), FLUFF, (0.5, 0.48, 0.46))])
    if what == "clothes":
        return dict(stuff="cloth", of=[(*rag(rng, 0.3, 0.24, 0.009), PLASTIC, c)], opt=dict(bend=0.8))
    if what == "can":
        return dict(stuff="sheet", stand=True, of=[(*lathe([(0.026, 0), (0.032, 0.006), (0.032, 0.108), (0.027, 0.118)], 12), PLASTIC, c), (*lathe([(0.024, 0.1185), (0.024, 0.1195)], 10), BARE, (1, 1, 1))], opt=dict(bend=0.5))
    if what == "bottle":
        tint = [(0.25, 0.6, 0.25), (0.85, 0.5, 0.15), (0.9, 0.9, 0.92)][i % 3]
        return dict(stuff="plastic", stand=True, of=[(*lathe([(0.03, 0), (0.034, 0.01), (0.034, 0.13), (0.013, 0.19), (0.013, 0.21)], 12), GLASS, tint), (*lathe([(0.015, 0.2102), (0.015, 0.226)], 10), PLASTIC, c)], opt=dict(bend=0))
    if what == "carton":
        return dict(stuff="card", stand=True, of=[(*block(0.07, 0.17, 0.07, (0, 0.085, 0)), PLASTIC, c), (*block(0.0702, 0.05, 0.0702, (0, 0.09, 0)), PLASTIC, (0.95, 0.95, 0.95))], opt=dict(bend=0.4))
    if what == "cheese":
        return dict(stuff="pulp", stand=True, of=[(*block(0.13, 0.06, 0.08, (0, 0.03, 0)), CRUMB, (1.0, 0.82, 0.25))])
    if what == "ice":
        return dict(stuff="glass", of=[(*lump(rng, 0.026, rough=0.2), GLASS, (1.1, 1.0, 1.06))])
    if what == "book":
        x, y, z = rng.uniform(0.14, 0.18), rng.uniform(0.02, 0.04), rng.uniform(0.2, 0.24)
        return dict(stuff="paper", of=[(*block(x * 0.95, y, z * 0.95, (0.003, 0, 0)), PAGES, (1, 1, 1)), (*block(x, 0.004, z, (0, y / 2 + 0.0021, 0)), PLASTIC, c), (*block(x, 0.004, z, (0, -y / 2 - 0.0021, 0)), PLASTIC, c),
            (*block(0.004, y + 0.008, z, (-x / 2, 0, 0)), PLASTIC, c)], opt=dict(bend=0))
    if what == "board":
        x, z = rng.uniform(0.14, 0.2), rng.uniform(0.1, 0.15)
        s = k.get("size", 1.0)
        return dict(stuff="plastic", grain="x", of=[(*block(x * s, 0.003, z * s), BOARD, (1, 1, 1)), (*block(x * 0.2 * s, 0.016, z * 0.3 * s, (x * 0.2 * s, 0.0096, 0)), PLASTIC, (0.08, 0.08, 0.09)),
            (*lathe([(0.008, 0.002), (0.008, 0.022)], 8, (-x * 0.25 * s, 0, z * 0.2 * s)), PLASTIC, (0.15, 0.2, 0.5))], opt=dict(bend=0.15))
    if what == "wire":
        n, l = 9, rng.uniform(0.12, 0.22)
        u = np.linspace(0, 1, n)
        a, b = rng.uniform(0, 6.28, 2)
        path = np.stack([u * l, (0.008 if k.get("flat") else 0.03) * np.sin(u * 5 + a), 0.03 * np.sin(u * 7 + b)], 1)
        return dict(stuff="rubber", of=[(*tube(path, 0.0035), PLASTIC, [RED, (0.08, 0.08, 0.09), YELLOW, BLUE, GREEN][i % 5]), (*tube([path[-1], path[-1] + (0.012, 0, 0.002)], 0.0018, 4), BARE, (1.0, 0.62, 0.35))], opt=dict(bend=0))
    if what == "coil": # a spring
        u = np.linspace(0, 1, 33)
        r, h = k.get("r", 0.028), k.get("h", 0.11)
        path = np.stack([r * np.cos(u * 31.4), u * h, r * np.sin(u * 31.4)], 1)
        return dict(stuff="bar", of=[(*tube(path, 0.003, 4), BARE, (0.95, 0.95, 1.0))], opt=dict(bend=0.25))
    if what == "rod":
        return dict(stuff="bar", grain="x", of=[(*tube([(0, 0, 0), (0.1, 0, 0), (0.28, 0, 0)], 0.011, 8), BARE, (1, 1, 1)), (*tube([(0.04, 0, 0), (0.14, 0, 0), (0.24, 0, 0)], 0.016, 8), RUBBER, (1, 1, 1))], opt=dict(bend=0))
    if what == "motor":
        return dict(stuff="iron", of=[(*lathe([(0.045, 0), (0.05, 0.008), (0.05, 0.085), (0.04, 0.1)], 12), DULL, (0.5, 0.51, 0.53)), (*lathe([(0.008, 0.1), (0.008, 0.14)], 8), BARE, (1, 1, 1)), (*lathe([(0.052, 0.03), (0.052, 0.06)], 12), BARE, (1.0, 0.6, 0.32))])
    if what == "engine":
        return dict(stuff="iron", where=(0.2, 0.8, 0.2, 0.6, 0.6, 1.0), of=[(*block(0.5, 0.3, 0.42), DULL, (0.4, 0.41, 0.43)), (*block(0.34, 0.1, 0.4, (0, 0.2, 0)), PLASTIC, (0.5, 0.1, 0.08)), (*lathe([(0.09, 0), (0.09, 0.05)], 12, (0.12, -0.02, 0.22)), BARE, (1, 1, 1)),
            (*tube([(-0.2, 0.22, -0.15), (-0.3, 0.26, 0), (-0.24, 0.2, 0.2)], 0.03, 8), RUBBER, (1, 1, 1))], opt=dict(bend=0))
    if what == "drum": # a quarter of the drum of a washing machine
        n = 9
        a = np.linspace(0, 1.5, n)
        v, t = [], []
        for x in a:
            for r in (0.2, 0.206):
                for y in (-0.13, 0.13):
                    v.append((r * np.cos(x) - 0.16, y, r * np.sin(x) - 0.13))
        for j in range(n - 1):
            p, q = j * 4, j * 4 + 4
            for x, y in ((0, 1), (3, 2), (1, 3), (2, 0)):
                t += [(p + x, q + x, q + y), (p + x, q + y, p + y)]
        t += [(0, 1, 3), (0, 3, 2), (4 * n - 4, 4 * n - 1, 4 * n - 3), (4 * n - 4, 4 * n - 2, 4 * n - 1)]
        v, t = np.array(v), np.array(t)
        tri = v[t]
        return dict(stuff="sheet", of=[(v, t if np.einsum("ij,ij->", tri[:, 0], np.cross(tri[:, 1], tri[:, 2])) > 0 else t[:, ::-1], BARE, (1.05, 1.05, 1.08))], opt=dict(bend=0.5))
    if what == "coin":
        return dict(stuff="bar", of=[(*lathe([(0.011, 0), (0.011, 0.003)], 10), BARE, (1.0, 0.78, 0.3) if i % 3 else (0.95, 0.95, 0.97))], opt=dict(bend=0))
    if what == "toast":
        return dict(stuff="crumb", of=[(*block(0.1, 0.1, 0.013), CRUMB, (1.0, 0.8, 0.5)), (*block(0.104, 0.104, 0.009), CRUMB, (0.62, 0.38, 0.16))])
    if what == "sandwich":
        return dict(stuff="crumb", of=[(*block(0.085, 0.013, 0.085, (0, 0.012, 0)), CRUMB, (1, 0.97, 0.88)), (*block(0.09, 0.005, 0.09, (0, 0.0025, 0)), PULP, (0.35, 0.72, 0.18)), (*block(0.084, 0.005, 0.084, (0, -0.0028, 0)), PULP, (0.95, 0.5, 0.45)),
            (*block(0.085, 0.013, 0.085, (0, -0.012, 0)), CRUMB, (1, 0.97, 0.88))])
    if what == "apple":
        return dict(stuff="pulp", of=[(*lathe([(0.012, -0.027), (0.03, -0.02), (0.036, 0.004), (0.028, 0.026), (0.008, 0.021)], 12), PULP, (0.85, 0.12, 0.1) if i % 2 == 0 else (0.5, 0.75, 0.15)), (*tube([(0, 0.021, 0), (0.002, 0.03, 0), (0.005, 0.038, 0)], 0.0018, 4), WOOD, (0.5, 0.4, 0.3))])
    if what == "orange":
        return dict(stuff="pulp", of=[(*ball(0.036, 0.96, 12), PULP, (1.0, 0.55, 0.08))])
    if what == "peas":
        at = rng.normal(size=(5, 3))
        return dict(stuff="pulp", of=[(v + a, t, PULP, (0.35 + 0.08 * j, 0.78, 0.2)) for j, a in enumerate(at / np.linalg.norm(at, axis=1)[:, None] * 0.013) for v, t in [ball(0.0085, seg=6)]])
    if what == "carrot":
        return dict(stuff="pulp", of=[(*tube([(0, 0, 0), (0.03, 0, 0), (0.08, 0.003, 0)], 0.009, 7), PULP, (1.0, 0.5, 0.08))])
    if what == "pencil":
        c = [YELLOW, RED, BLUE, GREEN][i % 4]
        return dict(stuff="wood", of=[(*tube([(0, 0, 0), (0.05, 0, 0), (0.13, 0, 0)], 0.0042, 6), PLASTIC, c), (*lathe([(0.0042, 0), (0.0008, 0.014)], 6), WOOD, (1, 1, 1))][:1] + [(*tube([(0.13, 0, 0), (0.136, 0, 0), (0.142, 0, 0)], 0.0026, 6), WOOD, (1, 1, 1))])
    if what == "chip":
        return dict(stuff="leaf", of=[(*curl(rng, 0.045, 0.038, 0.002, 0.35), CRUMB, (1.0, 0.82, 0.36))], opt=dict(bend=0))
    if what == "ring": # a cereal ring
        a = np.linspace(0, 6.2832, 11)[:-1]
        v = np.array([(0.011 * np.cos(x) * (1 + 0.42 * np.cos(y)), 0.0046 * np.sin(y), 0.011 * np.sin(x) * (1 + 0.42 * np.cos(y))) for x in a for y in np.arange(5) * 1.2566])
        t = []
        for p in range(10):
            for q in range(5):
                w, x, y, z = p * 5 + q, p * 5 + (q + 1) % 5, ((p + 1) % 10) * 5 + (q + 1) % 5, ((p + 1) % 10) * 5 + q
                t += [(w, x, y), (w, y, z)]
        return dict(stuff="crumb", of=[(v * 1.5, np.array(t), CRUMB, [(0.95, 0.65, 0.25), (0.9, 0.3, 0.25), (0.95, 0.8, 0.3)][i % 3])])
    if what == "spaghetti":
        return dict(stuff="wood", of=[(*tube([(0, 0, 0), (0.1, 0.001, 0), (0.22, 0, 0)], 0.0016, 4), PLASTIC, (0.95, 0.78, 0.38))], opt=dict(bend=0))
    if what == "tube":
        return dict(stuff="card", of=[(*lathe([(0.02, 0), (0.02, 0.095)], 12), CARD, (1, 1, 1))], opt=dict(bend=0.3))
    if what == "spanner":
        return dict(stuff="iron", grain="x", of=[(*block(0.13, 0.006, 0.014), BARE, (0.95, 0.95, 1)), (*block(0.026, 0.008, 0.036, (0.07, 0, 0)), BARE, (0.95, 0.95, 1)), (*block(0.022, 0.008, 0.03, (-0.07, 0, 0)), BARE, (0.95, 0.95, 1))])
    if what == "driver":
        return dict(stuff="iron", of=[(*tube([(0, 0, 0), (0.04, 0, 0), (0.085, 0, 0)], 0.013, 7), PLASTIC, c), (*tube([(0.085, 0, 0), (0.12, 0, 0), (0.18, 0, 0)], 0.004, 5), BARE, (1, 1, 1))])
    if what == "block":
        s = 0.05
        return dict(stuff="wood", of=[(*block(s, s, s), PLASTIC, c)])
    if what == "ball":
        return dict(stuff="rubber", of=[(*ball(k.get("r", 0.05)), PLASTIC, c)], opt=dict(bend=0))
    if what == "hanger":
        return dict(stuff="bar", of=[(*tube([(-0.2, 0, 0), (-0.1, 0.05, 0), (0, 0.1, 0), (0.1, 0.05, 0), (0.2, 0, 0)], 0.005, 5), WOOD, (0.9, 0.8, 0.7)), (*tube([(0, 0.1, 0), (0, 0.14, 0), (0.02, 0.165, 0), (0.035, 0.15, 0)], 0.0025, 4), BARE, (1, 1, 1))], opt=dict(bend=0.1))
    if what == "string":
        return dict(stuff="bar", of=[(*tube(np.stack([np.linspace(0, 0.5, 9), 0.02 * np.sin(np.linspace(0, 5, 9) + i), 0.02 * np.cos(np.linspace(0, 4, 9) + i)], 1), 0.0022, 4), BARE, (1.0, 0.85, 0.55))], opt=dict(bend=0.3))
    if what == "key":
        return dict(stuff="wood", of=[(*block(0.14, 0.014, 0.022), WOOD, (1, 1, 1)), (*block(0.1, 0.003, 0.0225, (0.02, 0.0086, 0)), PLASTIC, (1.0, 0.99, 0.94) if i % 3 else (0.06, 0.06, 0.07))])
    if what == "trophy":
        z = k.get("size", 1.0)
        return dict(stuff="bar", stand=True, of=[(lathe([(0.035, 0), (0.035, 0.03)], 8)[0] * z, lathe([(0.035, 0), (0.035, 0.03)], 8)[1], PLASTIC, (0.1, 0.07, 0.05)),
            (lathe(CUP, 12)[0] * z, lathe(CUP, 12)[1], BARE, (1.0, 0.75, 0.22))], opt=dict(bend=0.2))
    raise ValueError("what is a %s?" % what)
