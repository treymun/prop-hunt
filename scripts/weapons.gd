class_name Weapons
## Detailed gun models built from primitive parts (no imported assets).
## Guns point along -Z. Origin is at the trigger. Units are metres (real-life sizes).
## Each part: [shape, size, position, rotation_degrees, material]
##   shape "box": size = (x, y, z)
##   shape "cyl": size = (bottom diameter, length, top diameter); a cylinder stands along +Y,
##     so rotation (90, 0, 0) lays it along Z (its top end at +Z), (0, 0, 90) lays it along X.
## Every gun has a "Muzzle" Marker3D where shots and the muzzle flash come from.

const R90X := Vector3(90, 0, 0)
const R90Z := Vector3(0, 0, 90)

const AK47 := [
	# receiver + dust cover
	["box", Vector3(0.048, 0.07, 0.30), Vector3(0, 0, -0.02), Vector3.ZERO, "blued"],
	["cyl", Vector3(0.044, 0.27, 0.044), Vector3(0, 0.042, -0.015), R90X, "blued"],
	["box", Vector3(0.05, 0.012, 0.24), Vector3(0, 0.022, -0.015), Vector3.ZERO, "steel"],
	# rear sight block + leaf
	["box", Vector3(0.034, 0.03, 0.07), Vector3(0, 0.05, -0.19), Vector3.ZERO, "blued"],
	["box", Vector3(0.03, 0.006, 0.06), Vector3(0, 0.068, -0.19), Vector3(-4, 0, 0), "steel"],
	# gas tube + gas block, wooden upper handguard over the tube
	["cyl", Vector3(0.03, 0.27, 0.03), Vector3(0, 0.052, -0.315), R90X, "blued"],
	["box", Vector3(0.03, 0.05, 0.04), Vector3(0, 0.04, -0.46), Vector3.ZERO, "blued"],
	["cyl", Vector3(0.046, 0.17, 0.046), Vector3(0, 0.056, -0.265), R90X, "wood"],
	# lower handguard with finger grooves, retaining bands
	["box", Vector3(0.058, 0.055, 0.2), Vector3(0, 0.005, -0.27), Vector3.ZERO, "wood"],
	["box", Vector3(0.0595, 0.005, 0.16), Vector3(0, 0.0, -0.27), Vector3.ZERO, "wood_dark"],
	["box", Vector3(0.0595, 0.005, 0.16), Vector3(0, -0.013, -0.27), Vector3.ZERO, "wood_dark"],
	["box", Vector3(0.062, 0.068, 0.012), Vector3(0, 0.012, -0.166), Vector3.ZERO, "blued"],
	["box", Vector3(0.062, 0.068, 0.012), Vector3(0, 0.012, -0.374), Vector3.ZERO, "blued"],
	# barrel, cleaning rod, front sight, slant muzzle brake
	["cyl", Vector3(0.022, 0.52, 0.022), Vector3(0, 0.012, -0.43), R90X, "steel"],
	["cyl", Vector3(0.006, 0.42, 0.006), Vector3(0, -0.016, -0.48), R90X, "steel"],
	["box", Vector3(0.026, 0.06, 0.035), Vector3(0, 0.035, -0.64), Vector3.ZERO, "blued"],
	["box", Vector3(0.004, 0.03, 0.012), Vector3(0.011, 0.077, -0.64), Vector3.ZERO, "blued"],
	["box", Vector3(0.004, 0.03, 0.012), Vector3(-0.011, 0.077, -0.64), Vector3.ZERO, "blued"],
	["box", Vector3(0.003, 0.026, 0.004), Vector3(0, 0.074, -0.64), Vector3.ZERO, "steel"],
	["cyl", Vector3(0.027, 0.05, 0.027), Vector3(0, 0.012, -0.715), R90X, "blued"],
	["box", Vector3(0.02, 0.012, 0.03), Vector3(0, 0.03, -0.72), Vector3(-25, 0, 0), "blued"],
	# curved magazine (4 segments) + floor plate
	["box", Vector3(0.03, 0.082, 0.072), Vector3(0, -0.068, -0.075), Vector3(8, 0, 0), "mag"],
	["box", Vector3(0.03, 0.078, 0.07), Vector3(0, -0.135, -0.093), Vector3(20, 0, 0), "mag"],
	["box", Vector3(0.03, 0.076, 0.068), Vector3(0, -0.195, -0.12), Vector3(32, 0, 0), "mag"],
	["box", Vector3(0.03, 0.072, 0.066), Vector3(0, -0.248, -0.157), Vector3(44, 0, 0), "mag"],
	["box", Vector3(0.034, 0.012, 0.074), Vector3(0, -0.278, -0.19), Vector3(50, 0, 0), "mag"],
	["box", Vector3(0.0305, 0.004, 0.06), Vector3(0, -0.1, -0.08), Vector3(14, 0, 0), "blued"], # rib
	# pistol grip, trigger guard, trigger, selector, charging handle
	["box", Vector3(0.032, 0.105, 0.042), Vector3(0, -0.085, 0.075), Vector3(-18, 0, 0), "wood_dark"],
	["box", Vector3(0.008, 0.006, 0.08), Vector3(0, -0.072, 0.0), Vector3.ZERO, "blued"],
	["box", Vector3(0.008, 0.035, 0.006), Vector3(0, -0.055, -0.038), Vector3.ZERO, "blued"],
	["box", Vector3(0.006, 0.026, 0.006), Vector3(0, -0.05, 0.005), Vector3(12, 0, 0), "steel"],
	["box", Vector3(0.004, 0.012, 0.11), Vector3(0.026, 0.012, -0.02), Vector3.ZERO, "blued"],
	["cyl", Vector3(0.012, 0.035, 0.012), Vector3(0.036, 0.016, -0.1), R90Z, "steel"],
	# wooden stock, heel and butt plate
	["box", Vector3(0.042, 0.05, 0.35), Vector3(0, -0.02, 0.31), Vector3(7, 0, 0), "wood"], # comb (top line)
	["box", Vector3(0.042, 0.05, 0.35), Vector3(0, -0.075, 0.31), Vector3(19, 0, 0), "wood"], # belly (drops more)
	["box", Vector3(0.0425, 0.07, 0.12), Vector3(0, -0.075, 0.42), Vector3(8, 0, 0), "wood"], # fills the butt
	["box", Vector3(0.0415, 0.06, 0.22), Vector3(0, -0.05, 0.3), Vector3(13, 0, 0), "wood"], # fills the middle
	["box", Vector3(0.046, 0.135, 0.012), Vector3(0, -0.09, 0.488), Vector3(6, 0, 0), "blued"],
	["box", Vector3(0.0425, 0.03, 0.02), Vector3(0, 0.0, 0.142), Vector3.ZERO, "blued"], # stock tang
]
const AK47_MUZZLE := Vector3(0, 0.012, -0.745)

const SNIPER := [
	# polymer chassis + forend
	["box", Vector3(0.06, 0.07, 0.42), Vector3(0, 0, -0.02), Vector3.ZERO, "poly"],
	["box", Vector3(0.062, 0.06, 0.3), Vector3(0, 0.005, -0.37), Vector3.ZERO, "poly"],
	["box", Vector3(0.05, 0.02, 0.28), Vector3(0, -0.032, -0.36), Vector3.ZERO, "poly"],
	["box", Vector3(0.0625, 0.006, 0.24), Vector3(0, 0.016, -0.37), Vector3.ZERO, "poly_dark"], # groove
	# round receiver, bolt handle with knob
	["cyl", Vector3(0.05, 0.24, 0.05), Vector3(0, 0.045, 0.0), R90X, "blued"],
	["cyl", Vector3(0.012, 0.07, 0.012), Vector3(0.058, 0.045, 0.08), R90Z, "steel"],
	["box", Vector3(0.026, 0.026, 0.026), Vector3(0.095, 0.035, 0.08), Vector3(0, 0, 20), "rubber"],
	# long tapered barrel, muzzle brake with ports
	["cyl", Vector3(0.022, 0.66, 0.03), Vector3(0, 0.045, -0.45), R90X, "blued"],
	["cyl", Vector3(0.042, 0.09, 0.042), Vector3(0, 0.045, -0.82), R90X, "blued"],
	["box", Vector3(0.046, 0.012, 0.014), Vector3(0, 0.045, -0.805), Vector3.ZERO, "rubber"],
	["box", Vector3(0.046, 0.012, 0.014), Vector3(0, 0.045, -0.835), Vector3.ZERO, "rubber"],
	# thumbhole stock: upper beam, lower beam, rear block, cheek rest, recoil pad
	["box", Vector3(0.05, 0.04, 0.3), Vector3(0, 0.025, 0.33), Vector3.ZERO, "poly"],
	["box", Vector3(0.05, 0.035, 0.32), Vector3(0, -0.092, 0.345), Vector3.ZERO, "poly"],
	["box", Vector3(0.055, 0.165, 0.07), Vector3(0, -0.028, 0.47), Vector3.ZERO, "poly"],
	["box", Vector3(0.044, 0.03, 0.17), Vector3(0, 0.058, 0.36), Vector3.ZERO, "poly"],
	["box", Vector3(0.058, 0.175, 0.03), Vector3(0, -0.028, 0.52), Vector3.ZERO, "rubber"],
	["box", Vector3(0.045, 0.1, 0.045), Vector3(0, -0.06, 0.16), Vector3(-15, 0, 0), "poly"], # grip
	# trigger guard, trigger, magazine
	["box", Vector3(0.008, 0.006, 0.085), Vector3(0, -0.062, 0.07), Vector3.ZERO, "blued"],
	["box", Vector3(0.008, 0.03, 0.006), Vector3(0, -0.048, 0.025), Vector3.ZERO, "blued"],
	["box", Vector3(0.006, 0.026, 0.006), Vector3(0, -0.045, 0.075), Vector3(12, 0, 0), "steel"],
	["box", Vector3(0.034, 0.065, 0.095), Vector3(0, -0.062, -0.03), Vector3.ZERO, "rubber"],
	# scope: tube, rings + bases, turrets, objective and ocular bells, lenses
	["cyl", Vector3(0.034, 0.36, 0.034), Vector3(0, 0.125, 0.0), R90X, "scope"],
	["cyl", Vector3(0.042, 0.024, 0.042), Vector3(0, 0.125, -0.09), R90X, "blued"],
	["cyl", Vector3(0.042, 0.024, 0.042), Vector3(0, 0.125, 0.1), R90X, "blued"],
	["box", Vector3(0.022, 0.05, 0.026), Vector3(0, 0.088, -0.09), Vector3.ZERO, "blued"],
	["box", Vector3(0.022, 0.05, 0.026), Vector3(0, 0.088, 0.1), Vector3.ZERO, "blued"],
	["box", Vector3(0.03, 0.01, 0.3), Vector3(0, 0.07, 0.0), Vector3.ZERO, "blued"], # rail
	["cyl", Vector3(0.03, 0.04, 0.03), Vector3(0, 0.16, 0.0), Vector3.ZERO, "scope"],
	["cyl", Vector3(0.032, 0.012, 0.032), Vector3(0, 0.183, 0.0), Vector3.ZERO, "steel"],
	["cyl", Vector3(0.03, 0.04, 0.03), Vector3(0.036, 0.125, 0.0), R90Z, "scope"],
	["cyl", Vector3(0.058, 0.11, 0.034), Vector3(0, 0.125, -0.235), R90X, "scope"],
	["cyl", Vector3(0.052, 0.004, 0.052), Vector3(0, 0.125, -0.292), R90X, "lens"],
	["cyl", Vector3(0.034, 0.08, 0.046), Vector3(0, 0.125, 0.22), R90X, "scope"],
	["cyl", Vector3(0.05, 0.025, 0.05), Vector3(0, 0.125, 0.272), R90X, "rubber"],
	["cyl", Vector3(0.04, 0.004, 0.04), Vector3(0, 0.125, 0.286), R90X, "lens_rear"],
	# folded bipod
	["box", Vector3(0.05, 0.02, 0.03), Vector3(0, -0.037, -0.5), Vector3.ZERO, "blued"],
	["cyl", Vector3(0.012, 0.3, 0.012), Vector3(0.022, -0.05, -0.36), R90X, "blued"],
	["cyl", Vector3(0.012, 0.3, 0.012), Vector3(-0.022, -0.05, -0.36), R90X, "blued"],
	["box", Vector3(0.016, 0.01, 0.02), Vector3(0.022, -0.05, -0.215), Vector3.ZERO, "rubber"],
	["box", Vector3(0.016, 0.01, 0.02), Vector3(-0.022, -0.05, -0.215), Vector3.ZERO, "rubber"],
]
const SNIPER_MUZZLE := Vector3(0, 0.045, -0.87)

const SHOTGUN := [
	# receiver: body, bevel top, rear tang
	["box", Vector3(0.056, 0.07, 0.25), Vector3(0, 0.005, -0.035), Vector3.ZERO, "blued"],
	["box", Vector3(0.048, 0.008, 0.23), Vector3(0, 0.044, -0.035), Vector3.ZERO, "steel"],
	["box", Vector3(0.036, 0.014, 0.06), Vector3(0, 0.038, 0.075), Vector3.ZERO, "blued"],
	# ejection port with bolt + extractor
	["box", Vector3(0.004, 0.03, 0.1), Vector3(0.0285, 0.012, -0.055), Vector3.ZERO, "rubber"],
	["box", Vector3(0.005, 0.016, 0.06), Vector3(0.0295, 0.02, -0.05), Vector3.ZERO, "steel"],
	["box", Vector3(0.005, 0.005, 0.014), Vector3(0.0295, 0.012, -0.022), Vector3.ZERO, "steel"],
	["box", Vector3(0.005, 0.003, 0.1), Vector3(0.029, -0.004, -0.055), Vector3.ZERO, "steel"],
	# loading port + shell lifter underneath
	["box", Vector3(0.026, 0.004, 0.082), Vector3(0, -0.033, -0.03), Vector3.ZERO, "rubber"],
	["box", Vector3(0.016, 0.004, 0.05), Vector3(0, -0.035, -0.02), Vector3.ZERO, "steel"],
	# cross-bolt safety (steel button, red centre) + action pin
	["cyl", Vector3(0.008, 0.016, 0.008), Vector3(0.03, -0.024, 0.058), R90Z, "steel"],
	["cyl", Vector3(0.004, 0.003, 0.004), Vector3(0.039, -0.024, 0.058), R90Z, "shell"],
	["cyl", Vector3(0.006, 0.004, 0.006), Vector3(0.029, -0.005, 0.075), R90Z, "steel"],
	# barrel with chamber collar, vent rib with slots, brass bead, crowned muzzle
	["cyl", Vector3(0.03, 0.6, 0.03), Vector3(0, 0.03, -0.44), R90X, "blued"],
	["cyl", Vector3(0.04, 0.07, 0.04), Vector3(0, 0.03, -0.16), R90X, "blued"],
	["box", Vector3(0.012, 0.006, 0.56), Vector3(0, 0.049, -0.43), Vector3.ZERO, "steel"],
	["box", Vector3(0.014, 0.005, 0.012), Vector3(0, 0.052, -0.25), Vector3.ZERO, "rubber"],
	["box", Vector3(0.014, 0.005, 0.012), Vector3(0, 0.052, -0.33), Vector3.ZERO, "rubber"],
	["box", Vector3(0.014, 0.005, 0.012), Vector3(0, 0.052, -0.41), Vector3.ZERO, "rubber"],
	["box", Vector3(0.014, 0.005, 0.012), Vector3(0, 0.052, -0.49), Vector3.ZERO, "rubber"],
	["box", Vector3(0.014, 0.005, 0.012), Vector3(0, 0.052, -0.57), Vector3.ZERO, "rubber"],
	["box", Vector3(0.014, 0.005, 0.012), Vector3(0, 0.052, -0.65), Vector3.ZERO, "rubber"],
	["cyl", Vector3(0.005, 0.008, 0.005), Vector3(0, 0.0565, -0.715), Vector3.ZERO, "brass"],
	["cyl", Vector3(0.034, 0.012, 0.034), Vector3(0, 0.03, -0.745), R90X, "steel"],
	["cyl", Vector3(0.018, 0.003, 0.018), Vector3(0, 0.03, -0.752), R90X, "rubber"],
	# magazine tube, end cap, barrel clamp
	["cyl", Vector3(0.024, 0.5, 0.024), Vector3(0, 0, -0.42), R90X, "blued"],
	["cyl", Vector3(0.03, 0.04, 0.03), Vector3(0, 0, -0.675), R90X, "steel"],
	["box", Vector3(0.038, 0.044, 0.018), Vector3(0, 0.015, -0.62), Vector3.ZERO, "steel"],
	# ribbed wooden pump forend: body, five rings, steel end cap, rear band
	["box", Vector3(0.06, 0.058, 0.21), Vector3(0, -0.008, -0.3), Vector3.ZERO, "wood"],
	["box", Vector3(0.064, 0.062, 0.012), Vector3(0, -0.008, -0.21), Vector3.ZERO, "wood_dark"],
	["box", Vector3(0.064, 0.062, 0.012), Vector3(0, -0.008, -0.253), Vector3.ZERO, "wood_dark"],
	["box", Vector3(0.064, 0.062, 0.012), Vector3(0, -0.008, -0.296), Vector3.ZERO, "wood_dark"],
	["box", Vector3(0.064, 0.062, 0.012), Vector3(0, -0.008, -0.339), Vector3.ZERO, "wood_dark"],
	["box", Vector3(0.064, 0.062, 0.012), Vector3(0, -0.008, -0.382), Vector3.ZERO, "wood_dark"],
	["box", Vector3(0.062, 0.056, 0.012), Vector3(0, -0.008, -0.395), Vector3.ZERO, "steel"],
	["box", Vector3(0.062, 0.056, 0.008), Vector3(0, -0.008, -0.198), Vector3.ZERO, "steel"],
	# pump action bars sliding into the receiver
	["box", Vector3(0.006, 0.012, 0.2), Vector3(-0.028, -0.026, -0.19), Vector3.ZERO, "steel"],
	["box", Vector3(0.006, 0.012, 0.2), Vector3(0.028, -0.026, -0.19), Vector3.ZERO, "steel"],
	# trigger guard (front post, bottom bar, rear post) + trigger
	["box", Vector3(0.012, 0.024, 0.008), Vector3(0, -0.042, -0.008), Vector3.ZERO, "blued"],
	["box", Vector3(0.012, 0.006, 0.09), Vector3(0, -0.055, 0.026), Vector3.ZERO, "blued"],
	["box", Vector3(0.012, 0.024, 0.008), Vector3(0, -0.042, 0.062), Vector3.ZERO, "blued"],
	["box", Vector3(0.006, 0.028, 0.006), Vector3(0, -0.046, 0.024), Vector3(14, 0, 0), "steel"],
	# wooden buttstock: continuous comb, deep belly, semi-pistol grip, recoil pad
	["box", Vector3(0.047, 0.05, 0.385), Vector3(0, -0.025, 0.275), Vector3(12, 0, 0), "wood"],
	["box", Vector3(0.046, 0.08, 0.33), Vector3(0, -0.08, 0.305), Vector3(15, 0, 0), "wood"],
	["box", Vector3(0.0455, 0.05, 0.14), Vector3(0, -0.025, 0.13), Vector3(32, 0, 0), "wood"],
	["box", Vector3(0.05, 0.13, 0.024), Vector3(0, -0.1005, 0.478), Vector3(13, 0, 0), "rubber"],
	# sling swivel stud
	["cyl", Vector3(0.008, 0.018, 0.008), Vector3(0, -0.115, 0.37), Vector3.ZERO, "steel"],
	# side saddle on the left: polymer carrier + five red shells with brass heads
	["box", Vector3(0.012, 0.06, 0.17), Vector3(-0.034, 0.0, -0.045), Vector3.ZERO, "poly_dark"],
	["box", Vector3(0.01, 0.006, 0.16), Vector3(-0.043, -0.03, -0.045), Vector3.ZERO, "poly_dark"],
	["cyl", Vector3(0.013, 0.05, 0.013), Vector3(-0.047, -0.004, -0.115), Vector3.ZERO, "shell"],
	["cyl", Vector3(0.0145, 0.014, 0.0145), Vector3(-0.047, -0.036, -0.115), Vector3.ZERO, "brass"],
	["cyl", Vector3(0.0155, 0.003, 0.0155), Vector3(-0.047, -0.044, -0.115), Vector3.ZERO, "brass"],
	["cyl", Vector3(0.013, 0.05, 0.013), Vector3(-0.047, -0.004, -0.078), Vector3.ZERO, "shell"],
	["cyl", Vector3(0.0145, 0.014, 0.0145), Vector3(-0.047, -0.036, -0.078), Vector3.ZERO, "brass"],
	["cyl", Vector3(0.0155, 0.003, 0.0155), Vector3(-0.047, -0.044, -0.078), Vector3.ZERO, "brass"],
	["cyl", Vector3(0.013, 0.05, 0.013), Vector3(-0.047, -0.004, -0.041), Vector3.ZERO, "shell"],
	["cyl", Vector3(0.0145, 0.014, 0.0145), Vector3(-0.047, -0.036, -0.041), Vector3.ZERO, "brass"],
	["cyl", Vector3(0.0155, 0.003, 0.0155), Vector3(-0.047, -0.044, -0.041), Vector3.ZERO, "brass"],
	["cyl", Vector3(0.013, 0.05, 0.013), Vector3(-0.047, -0.004, -0.004), Vector3.ZERO, "shell"],
	["cyl", Vector3(0.0145, 0.014, 0.0145), Vector3(-0.047, -0.036, -0.004), Vector3.ZERO, "brass"],
	["cyl", Vector3(0.0155, 0.003, 0.0155), Vector3(-0.047, -0.044, -0.004), Vector3.ZERO, "brass"],
	["cyl", Vector3(0.013, 0.05, 0.013), Vector3(-0.047, -0.004, 0.033), Vector3.ZERO, "shell"],
	["cyl", Vector3(0.0145, 0.014, 0.0145), Vector3(-0.047, -0.036, 0.033), Vector3.ZERO, "brass"],
	["cyl", Vector3(0.0155, 0.003, 0.0155), Vector3(-0.047, -0.044, 0.033), Vector3.ZERO, "brass"],
]
const SHOTGUN_MUZZLE := Vector3(0, 0.03, -0.76)

static var _materials := {}


## Moving parts (1.22.0). The shotgun's wooden fore-end is cut out of the model once (the triangles inside
## this box) so it can slide; the rifle model has no bolt handle, so a small one is added.
const PUMP_TRAVEL := 0.075
const PUMP_BOX := AABB(Vector3(-0.2, -0.04, -0.46), Vector3(0.4, 0.085, 0.272))
const BOLT_TRAVEL := 0.075
static var _split := {} # model path -> [rest of the gun, moving part]


## Slide the pump or the bolt: `k` 0 = closed, 1 = all the way back.
static func work(gun: Node3D, k: float) -> void:
	var pump := gun.get_node_or_null("Pump") as Node3D
	if pump:
		pump.position.z = PUMP_TRAVEL * k
	var bolt := gun.get_node_or_null("Bolt") as Node3D
	if bolt: # turns up first, then comes back
		bolt.transform = bolt_at(k)


const BOLT_POS := Vector3(0.012, 0.035, 0.05)
const BOLT_KNOB := Vector3(0.062, -0.024, 0.03) # on the bolt: where the hand takes it


static func bolt_at(k: float) -> Transform3D:
	return Transform3D(Basis(Vector3.BACK, minf(k * 4.0, 1.0)), BOLT_POS + Vector3(0, 0, BOLT_TRAVEL * clampf((k - 0.2) / 0.8, 0.0, 1.0)))


static func _add_bolt(root: Node3D, world: bool) -> void:
	var bolt := Node3D.new()
	bolt.name = "Bolt"
	bolt.position = BOLT_POS
	for p: Array in [["cyl", Vector3(0.022, 0.09, 0.022), Vector3(0, 0, 0), Vector3(90, 0, 0)],
			["cyl", Vector3(0.011, 0.055, 0.011), Vector3(0.033, -0.012, 0.03), Vector3(0, 0, 68)],
			["sphere", Vector3(0.026, 0.026, 0.026), BOLT_KNOB, Vector3.ZERO]]:
		var mi := MeshInstance3D.new()
		mi.mesh = PropLibrary.part_mesh(p[0], p[1])
		mi.material_override = material("steel")
		mi.position = p[2]
		mi.rotation_degrees = p[3]
		if not world:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bolt.add_child(mi)
	root.add_child(bolt)


static func _cut_pump(root: Node3D, path: String, world: bool) -> void:
	var body := root.get_node_or_null("Body") as MeshInstance3D
	if body == null or body.transform != Transform3D.IDENTITY:
		return
	if not _split.has(path):
		var arr := body.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var rest := PackedInt32Array()
		var cut := PackedInt32Array()
		for t in range(0, idx.size(), 3):
			var c := (verts[idx[t]] + verts[idx[t + 1]] + verts[idx[t + 2]]) / 3.0
			if PUMP_BOX.has_point(c):
				cut.append_array([idx[t], idx[t + 1], idx[t + 2]])
			else:
				rest.append_array([idx[t], idx[t + 1], idx[t + 2]])
		var out := []
		for l: PackedInt32Array in [rest, cut]:
			var am := ArrayMesh.new()
			arr[Mesh.ARRAY_INDEX] = l
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			am.surface_set_material(0, body.mesh.surface_get_material(0))
			out.append(am)
		_split[path] = out
	body.mesh = _split[path][0]
	var pump := MeshInstance3D.new()
	pump.name = "Pump"
	pump.mesh = _split[path][1]
	pump.cast_shadow = body.cast_shadow
	root.add_child(pump)
	var tube := MeshInstance3D.new() # what the fore-end slides on
	tube.name = "Tube"
	tube.mesh = PropLibrary.part_mesh("cyl", Vector3(0.036, 0.28, 0.036))
	tube.material_override = material("blued")
	tube.position = Vector3(0, 0.008, -0.32)
	tube.rotation_degrees.x = 90
	tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(tube)


## A loose AK magazine for the first-person reload animation: the gun model's own one when there is one.
static func make_ak_mag() -> Node3D:
	var root := Node3D.new()
	root.name = "ReloadMag"
	var gun := make_ak47(false)
	var real := gun.get_node_or_null("Mag")
	if real is MeshInstance3D:
		gun.remove_child(real)
		root.add_child(real)
		gun.free()
		return root
	gun.free()
	for p: Array in AK47:
		if p[4] != "mag":
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = PropLibrary.part_mesh("box" if p[0] == "box" else "cyl", p[1])
		mi.material_override = material(p[4])
		mi.position = p[2]
		mi.rotation_degrees = p[3]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	return root


static func make_ak47(world: bool) -> Node3D:
	return _build("AK47", AK47, AK47_MUZZLE, world)


static func make_sniper(world: bool) -> Node3D:
	return _build("Sniper", SNIPER, SNIPER_MUZZLE, world)


static func make_shotgun(world: bool) -> Node3D:
	return _build("Shotgun", SHOTGUN, SHOTGUN_MUZZLE, world)


## Tripo gun models (fitted to this gun space by tools/blender/fit_gun.py) replace the primitive
## parts when present. `--no-gun-models` forces the primitive look (for comparison shots).
const GUN_MODEL_DIR := "res://assets/guns/"


## world = true: a copy other players see (casts shadows). false: first-person view model.
static func _build(gun_name: String, parts: Array, muzzle: Vector3, world: bool) -> Node3D:
	var root := Node3D.new()
	root.name = gun_name
	var path := GUN_MODEL_DIR + gun_name.to_lower() + ".glb"
	if not OS.get_cmdline_user_args().has("--no-gun-models") and ResourceLoader.exists(path):
		var scene := (load(path) as PackedScene).instantiate()
		for c in scene.get_children():
			for n in [c] + c.find_children("*", "", true, false):
				n.owner = null
			scene.remove_child(c)
			root.add_child(c)
			for mi in [c] + c.find_children("*", "MeshInstance3D"):
				if mi is MeshInstance3D and not world:
					(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		scene.free()
		if DisplayServer.get_name() != "headless":
			if gun_name == "Shotgun":
				_cut_pump(root, path, world)
			elif gun_name == "Sniper":
				_add_bolt(root, world)
		var mk := Marker3D.new()
		mk.name = "Muzzle"
		mk.position = muzzle
		root.add_child(mk)
		return root
	for p: Array in parts:
		var mi := MeshInstance3D.new()
		mi.mesh = PropLibrary.part_mesh("box" if p[0] == "box" else "cyl", p[1])
		mi.material_override = material(p[4])
		mi.position = p[2]
		mi.rotation_degrees = p[3]
		if not world:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var parent: Node3D = root
		if gun_name == "AK47" and p[4] == "mag": # the reload animation drops this group
			var mag := root.get_node_or_null("Mag") as Node3D
			if mag == null:
				mag = Node3D.new()
				mag.name = "Mag"
				root.add_child(mag)
			parent = mag
		parent.add_child(mi)
	var m := Marker3D.new()
	m.name = "Muzzle"
	m.position = muzzle
	root.add_child(m)
	return root


static func material(key: String) -> Material:
	if _materials.has(key):
		return _materials[key]
	var mat := StandardMaterial3D.new()
	match key:
		"steel": # bare worn metal
			mat.albedo_color = Color(0.36, 0.37, 0.39)
			mat.metallic = 0.9
			mat.roughness = 0.35
		"blued": # dark gun-blued metal
			mat.albedo_color = Color(0.13, 0.135, 0.15)
			mat.metallic = 0.75
			mat.roughness = 0.42
		"mag":
			mat.albedo_color = Color(0.17, 0.165, 0.16)
			mat.metallic = 0.6
			mat.roughness = 0.5
		"wood": # varnished warm wood
			mat.albedo_color = Color(0.5, 0.25, 0.1)
			mat.roughness = 0.45
			mat.clearcoat_enabled = true
			mat.clearcoat = 0.6
			mat.clearcoat_roughness = 0.3
		"wood_dark":
			mat.albedo_color = Color(0.26, 0.11, 0.05)
			mat.roughness = 0.5
		"poly": # olive polymer
			mat.albedo_color = Color(0.3, 0.36, 0.24)
			mat.roughness = 0.85
		"poly_dark":
			mat.albedo_color = Color(0.18, 0.22, 0.15)
			mat.roughness = 0.9
		"rubber":
			mat.albedo_color = Color(0.05, 0.05, 0.055)
			mat.roughness = 0.95
		"shell": # red shotgun shells
			mat.albedo_color = Color(0.65, 0.13, 0.09)
			mat.roughness = 0.55
		"brass": # shell heads and the front bead
			mat.albedo_color = Color(0.66, 0.49, 0.19)
			mat.metallic = 0.9
			mat.roughness = 0.3
		"scope": # matte black anodised
			mat.albedo_color = Color(0.07, 0.07, 0.08)
			mat.metallic = 0.5
			mat.roughness = 0.55
		"lens": # coated glass with a blue-green tint
			mat.albedo_color = Color(0.12, 0.3, 0.42)
			mat.metallic = 0.4
			mat.roughness = 0.05
			mat.emission_enabled = true
			mat.emission = Color(0.1, 0.35, 0.5)
			mat.emission_energy_multiplier = 0.4
		"lens_rear": # eyepiece: dark glass, no glow
			mat.albedo_color = Color(0.03, 0.05, 0.07)
			mat.metallic = 0.5
			mat.roughness = 0.05
		_:
			mat.albedo_color = Color.MAGENTA
	_materials[key] = mat
	return mat
