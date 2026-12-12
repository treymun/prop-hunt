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
