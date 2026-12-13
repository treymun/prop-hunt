class_name PropFeel
extends RefCounted
## What a prop is made of and how it moves (1.22.0). Looks only: the pieces it breaks into, the bits a
## bullet knocks off and the way it walks. Keyed by name so PROPS stays append-only and untouched.
## A prop missing from a list falls back on its shape and size.

## material -> names. Anything else is "metal" when its first part says so, else "plastic".
const MATERIALS := {
	"wood": ["Crate", "Cabinet", "Wooden Chair", "Stool", "Bookshelf", "Bench", "Tree Stump", "Picnic Table",
		"School Desk", "Pallet Stack", "Coffee Table", "Flipchart", "Planter Box", "Art Easel", "Upright Piano",
		"Dining Table", "Wardrobe", "Nightstand", "School Chair", "Trophy Cabinet", "Workbench", "Toy Chest",
		"Guitar Stand", "Cable Spool", "Dresser", "Coat Rack", "Produce Crate", "Skateboard", "Picnic Basket"],
	"cloth": ["Couch", "Bed", "Rug", "Book Bag", "Gym Mat", "Armchair", "Sack Pile", "Teddy Bear", "Dog Bed",
		"Bean Bag", "Cushion", "Shoe Pair", "Towel Stack", "Sports Bag", "Stroller", "Umbrella Stand",
		"Office Chair", "Ironing Board"],
	"paper": ["Small Box", "Cereal Box", "Cardboard Box", "Archive Box", "Textbook Stack", "Book Pile", "Binders",
		"Pasta Boxes", "Toilet Paper", "Chip Bags"],
	"glass": ["Floor Mirror", "Vase", "Juice Bottles", "TV", "Computer Monitor", "Table Lamp", "Globe"],
	"ceramic": ["Bathtub", "Toilet", "Sink", "Flower Pot", "Potted Flower", "Garden Gnome", "Lawn Gnome",
		"Bird Bath", "Mug"],
	"plant": ["Potted Plant", "Watermelon", "Fruit Bowl", "Fruit Bin", "Bread Loaf"],
	"plastic": ["Traffic Cone", "Beach Ball", "Basketball", "Tire", "Trash Can", "Water Cooler", "Rubber Duck",
		"Sand Pail", "Cooler", "Lunch Tray", "Recycle Bin", "Road Barrier", "Milk Crates", "Shopping Basket",
		"Wet Floor Sign", "Detergent Jug", "Water Bottle", "Water Pack", "Lunchbox", "Pencil Case", "Pencil Cup",
		"Spring Rider", "Mop Bucket", "Soda Crate", "Laundry Basket", "Vacuum", "Printer", "Arcade Cabinet"],
}

## walk style -> names; the rest are picked by shape and size in `_guess_move`.
const MOVES := {
	"roll": ["Beach Ball", "Basketball", "Watermelon"],
	"wheels": ["Shopping Cart", "Office Chair", "Hand Truck", "Pallet Jack", "Tool Cart", "Projector Cart",
		"Tricycle", "Scooter", "Bicycle", "Stroller", "Skateboard", "Car", "Forklift", "Wheelbarrow", "Ball Cart",
		"Mop Bucket", "Vacuum", "Dumpster", "Bakery Rack"],
	"hop": ["Wooden Chair", "Folding Chair", "School Chair", "Stool", "Teddy Bear", "Rubber Duck", "Spring Rider",
		"Garden Gnome", "Lawn Gnome", "Step Ladder", "Wet Floor Sign", "Traffic Cone", "Shoe Pair"],
	"flop": ["Bean Bag", "Cushion", "Dog Bed", "Rug", "Towel Stack", "Sack Pile", "Sports Bag", "Book Bag",
		"Gym Mat", "Couch", "Armchair", "Bed"],
	"rattle": ["Juice Bottles", "Can Stack", "Soda Crate", "Water Pack", "Vase", "Milk Crates", "Water Bottle",
		"Pencil Cup", "Cooking Pot", "Kettle", "Toolbox", "Coffee Maker", "Detergent Jug", "Snare Drum",
		"Cash Register", "Gas Cylinder"],
}

## material -> [bit colour, bit style]; styles are the shared bit meshes in fx.gd.
const BITS := {
	"wood": [Color(0.62, 0.44, 0.25), "splinter"],
	"cloth": [Color(0.93, 0.9, 0.84), "fluff"],
	"paper": [Color(0.8, 0.68, 0.5), "scrap"],
	"glass": [Color(0.82, 0.92, 0.98), "shard"],
	"ceramic": [Color(0.93, 0.91, 0.87), "chip"],
	"plant": [Color(0.36, 0.55, 0.22), "scrap"],
	"plastic": [Color(0.75, 0.75, 0.78), "chip"],
	"metal": [Color(0.62, 0.64, 0.68), "chip"],
}

## Weight (1.27.0): kilos per cubic metre of the box around a thing, most of which is air, and the things that
## does not work for.
const PACKED := {"wood": 130.0, "cloth": 60.0, "paper": 130.0, "glass": 120.0, "ceramic": 350.0, "plant": 150.0,
	"plastic": 70.0, "metal": 110.0}
const KILOS := {"Beach Ball": 0.3, "Basketball": 0.6, "Rubber Duck": 1.0, "Teddy Bear": 1.5, "Table Lamp": 2.0,
	"Wet Floor Sign": 2.0, "Traffic Cone": 2.5, "Music Stand": 3.0, "Laundry Basket": 3.0,
	"Cardboard Box": 4.0, "Folding Chair": 4.0, "Stool": 4.0, "Globe": 4.0, "Computer Monitor": 5.0,
	"Scooter": 5.0, "Bean Bag": 5.0, "Wooden Chair": 5.0, "School Chair": 5.0, "Umbrella Stand": 5.0,
	"Cooler": 5.0, "Ironing Board": 6.0, "Floor Lamp": 6.0, "Small Box": 6.0, "Mop Bucket": 6.0,
	"Guitar Stand": 7.0, "Recycle Bin": 7.0, "Toolbox": 7.0, "Vacuum": 7.0, "Printer": 7.0, "Rug": 8.0,
	"Step Ladder": 8.0, "Tricycle": 8.0, "Hurdle": 8.0, "Art Easel": 8.0, "Trash Can": 8.0, "Shredder": 8.0,
	"Milk Crates": 8.0, "Hand Truck": 9.0, "Tire": 9.0, "Coat Rack": 9.0, "Stroller": 10.0,
	"Flipchart": 10.0, "Kitchen Sink": 10.0, "Floor Mirror": 12.0, "Traffic Sign": 12.0, "Watermelon": 12.0,
	"Garden Gnome": 12.0, "Lawn Gnome": 12.0, "Flower Pot": 12.0, "Can Stack": 12.0, "Bicycle": 13.0,
	"Office Chair": 13.0, "TV": 14.0, "Potted Flower": 14.0, "Nightstand": 14.0, "Gym Mat": 14.0,
	"Road Barrier": 14.0, "Coffee Table": 15.0, "School Desk": 16.0, "Wheelbarrow": 16.0,
	"Water Cooler": 18.0, "Potted Plant": 18.0, "Ball Cart": 20.0, "Shopping Cart": 22.0, "Sink": 22.0,
	"Barrel": 25.0, "Projector Cart": 25.0, "Toy Chest": 25.0, "Armchair": 28.0, "Spring Rider": 30.0,
	"Bike Rack": 30.0, "Water Fountain": 30.0, "Cable Spool": 30.0, "Toilet": 35.0, "Crate": 35.0,
	"Metal Crate": 35.0, "Tool Cart": 35.0, "Park Grill": 35.0, "Locker": 35.0, "Bench": 40.0,
	"Barbecue": 40.0, "Fruit Bin": 40.0, "Cabinet": 40.0, "Filing Cabinet": 40.0, "Gas Cylinder": 45.0,
	"Planter Box": 45.0, "Bookshelf": 50.0, "Couch": 55.0, "Dining Table": 55.0, "Dresser": 55.0,
	"Bed": 60.0, "Bird Bath": 60.0, "Picnic Table": 60.0, "Park Lamp": 60.0, "Pallet Jack": 60.0,
	"Hydrant": 60.0, "Pallet Stack": 70.0, "Tree Stump": 70.0, "Fridge": 75.0, "Sack Pile": 75.0,
	"Trophy Cabinet": 80.0, "Workbench": 80.0, "Copier": 90.0, "Wardrobe": 90.0, "Arcade Cabinet": 110.0,
	"Bathtub": 110.0, "Freezer": 120.0, "Upright Piano": 220.0, "Dumpster": 260.0, "Vending Machine": 280.0,
	"Car": 1100.0, "Forklift": 2500.0}

static var _kg := {}
static var _mat := {}
static var _move := {}


static func _lookup(table: Dictionary, prop: String) -> String:
	for k: String in table:
		if (table[k] as Array).has(prop):
			return k
	return ""


static func material(id: int) -> String:
	if not _mat.has(id):
		var m := _lookup(MATERIALS, PropLibrary.prop_name(id))
		if m == "":
			m = "metal"
		_mat[id] = m
	return _mat[id]


## What the thing weighs (kg).
static func kilos(id: int) -> float:
	if not _kg.has(id):
		var n := PropLibrary.prop_name(id)
		var s := PropLibrary.size(id)
		_kg[id] = float(KILOS[n]) if KILOS.has(n) else maxf(s.x * s.y * s.z * float(PACKED[material(id)]), 0.15)
	return _kg[id]


## The same for how it moves: 0 = a mug, 1 = a piano.
static func heft(id: int) -> float:
	return clampf(log(kilos(id) / 1.5) / log(100.0), 0.0, 1.0)


## Does it keep rolling?
static func coasts(id: int) -> bool:
	return move_style(id) in ["roll", "wheels"]


static func move_style(id: int) -> String:
	if not _move.has(id):
		var m := _lookup(MOVES, PropLibrary.prop_name(id))
		if m == "":
			m = _guess_move(PropLibrary.size(id))
		_move[id] = m
	return _move[id]


static func _guess_move(s: Vector3) -> String:
	if s.y > 1.25 and s.y > maxf(s.x, s.z) * 1.35:
		return "totter" # tall and thin: sways from side to side
	if maxf(s.x, maxf(s.y, s.z)) < 0.55:
		return "hop"
	return "shuffle" # boxes and furniture: one corner forward, then the other


## The colour of the pieces: the prop's own colour, pulled towards the material's inside.
static func bit_color(id: int) -> Color:
	var c: Color = PropLibrary.PROPS[id]["color"]
	return c.lerp(BITS[material(id)][0], 0.45)


static func bit_style(id: int) -> String:
	return BITS[material(id)][1]
