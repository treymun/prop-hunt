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

const PISTOL := [
	["box", Vector3(0.036, 0.042, 0.252), Vector3(0, 0.017, -0.044), Vector3.ZERO, "steel"], # slide
	["cyl", Vector3(0.018, 0.02, 0.018), Vector3(0, 0.020, -0.168), R90X, "blued"],
	["box", Vector3(0.034, 0.028, 0.21), Vector3(0, -0.018, -0.03), Vector3.ZERO, "blued"],
	["box", Vector3(0.034, 0.13, 0.062), Vector3(0, -0.085, 0.066), Vector3(-14, 0, 0), "wood_dark"],
	["box", Vector3(0.028, 0.012, 0.062), Vector3(0, -0.155, 0.086), Vector3.ZERO, "mag"],
	["box", Vector3(0.008, 0.006, 0.07), Vector3(0, -0.062, -0.02), Vector3.ZERO, "blued"],
	["box", Vector3(0.006, 0.026, 0.008), Vector3(0, -0.044, -0.006), Vector3.ZERO, "steel"],
	["box", Vector3(0.006, 0.01, 0.014), Vector3(0, 0.042, -0.15), Vector3.ZERO, "blued"],
	["box", Vector3(0.026, 0.01, 0.016), Vector3(0, 0.042, 0.064), Vector3.ZERO, "blued"],
]
const PISTOL_MUZZLE := Vector3(0, 0.020, -0.176)

const SMG := [
	["box", Vector3(0.05, 0.07, 0.36), Vector3(0, 0.0, -0.06), Vector3.ZERO, "poly"], # receiver
	["box", Vector3(0.058, 0.058, 0.24), Vector3(0, -0.01, -0.32), Vector3.ZERO, "poly_dark"], # handguard
	["cyl", Vector3(0.024, 0.12, 0.024), Vector3(0, 0.016, -0.47), R90X, "blued"],
	["cyl", Vector3(0.03, 0.28, 0.03), Vector3(0, 0.038, -0.32), R90X, "blued"],
	["box", Vector3(0.03, 0.2, 0.06), Vector3(0, -0.13, -0.12), Vector3(8, 0, 0), "mag"],
	["box", Vector3(0.036, 0.12, 0.052), Vector3(0, -0.09, 0.062), Vector3(-14, 0, 0), "poly"],
	["box", Vector3(0.008, 0.006, 0.08), Vector3(0, -0.085, -0.01), Vector3.ZERO, "poly"],
	["box", Vector3(0.03, 0.05, 0.27), Vector3(0, -0.01, 0.28), Vector3.ZERO, "poly"],
	["box", Vector3(0.036, 0.13, 0.03), Vector3(0, -0.04, 0.425), Vector3.ZERO, "rubber"],
	["cyl", Vector3(0.036, 0.016, 0.036), Vector3(0, 0.072, -0.45), R90X, "blued"],
	["cyl", Vector3(0.036, 0.02, 0.036), Vector3(0, 0.072, 0.09), R90X, "blued"],
]
const SMG_MUZZLE := Vector3(0, 0.016, -0.53)

static var _materials := {}


## Moving parts: the gun models have their own "Pump", "Bolt", "Handle" (the AK's charging handle) and "Mag"
## nodes, each with its origin at the gun's (tools/blender/fit_tripo_gun.py cuts them loose).
const PUMP_TRAVEL := 0.075
const BOLT_TRAVEL := 0.075
const BOLT_AXIS := Vector3(0, 0.045, 0) # the bolt turns about the middle of the bore
const BOLT_KNOB := Vector3(0.065, 0.0095, 0.034) # the middle of the knob, bolt closed
const AK_HANDLE := Vector3(0.057, 0.0256, -0.125) # the middle of the AK's charging handle
const AK_RACK := 0.07 # how far it comes back
const SMG_HANDLE := Vector3(-0.036, 0.052, -0.408) # the submachine gun's, up front on the left
const SMG_RACK := 0.062
const SLIDE_TRAVEL := 0.046 # the pistol's slide
const NAMES := ["AK47", "Shotgun", "Sniper", "Pistol", "SMG"] # by gun number (Arsenal)


## Slide the pump, the bolt or the charging handle: `k` 0 = closed, 1 = all the way back.
static func work(gun: Node3D, k: float) -> void:
	var pump := gun.get_node_or_null("Pump") as Node3D
	if pump:
		pump.position.z = PUMP_TRAVEL * k
	var bolt := gun.get_node_or_null("Bolt") as Node3D
	if bolt: # turns up first, then comes back
		bolt.transform = bolt_at(k)
	var handle := gun.get_node_or_null("Handle") as Node3D
	if handle:
		handle.position.z = (SMG_RACK if gun.name.begins_with("SMG") else AK_RACK) * k
	var slide := gun.get_node_or_null("Slide") as Node3D
	if slide:
		slide.position.z = SLIDE_TRAVEL * k


static func bolt_at(k: float) -> Transform3D:
	var turn := Basis(Vector3.BACK, minf(k * 4.0, 1.0))
	return Transform3D(turn, BOLT_AXIS - turn * BOLT_AXIS + Vector3(0, 0, BOLT_TRAVEL * clampf((k - 0.2) / 0.8, 0.0, 1.0)))


## A loose AK magazine for the first-person reload animation: the gun model's own one when there is one.
static func make_ak_mag() -> Node3D:
	return make_mag(0)


static func make_mag(kind: int) -> Node3D:
	var root := Node3D.new()
	root.name = "ReloadMag"
	var gun := make(kind, false)
	var real := gun.get_node_or_null("Mag")
	if real is MeshInstance3D:
		gun.remove_child(real)
		root.add_child(real)
		gun.free()
		return root
	gun.free()
	for p: Array in [AK47, SHOTGUN, SNIPER, PISTOL, SMG][kind]:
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


## A shotgun shell as the loading hand holds it: standing on its brass head, its middle at the origin.
static func make_shell() -> Node3D:
	var root := Node3D.new()
	root.name = "Shell"
	for part: Array in [[0.0105, 0.0105, 0.050, 0.010, "shell"], [0.0094, 0.0105, 0.005, 0.0375, "shell"], [0.0108, 0.0108, 0.016, -0.023, "brass"], [0.0122, 0.0122, 0.003, -0.0325, "brass"]]:
		var c := CylinderMesh.new()
		c.top_radius = part[0]
		c.bottom_radius = part[1]
		c.height = part[2]
		c.radial_segments = 20
		c.rings = 1
		var mi := MeshInstance3D.new()
		mi.mesh = c
		mi.position.y = part[3]
		mi.material_override = material(part[4])
		root.add_child(mi)
	return root


static func make(kind: int, world: bool) -> Node3D:
	match kind:
		1: return make_shotgun(world)
		2: return make_sniper(world)
		3: return make_pistol(world)
		4: return make_smg(world)
	return make_ak47(world)


static func make_pistol(world: bool) -> Node3D:
	return _build("Pistol", PISTOL, PISTOL_MUZZLE, world)


static func make_smg(world: bool) -> Node3D:
	return _build("SMG", SMG, SMG_MUZZLE, world)


static func make_ak47(world: bool) -> Node3D:
	return _build("AK47", AK47, AK47_MUZZLE, world)


static func make_sniper(world: bool) -> Node3D:
	return _build("Sniper", SNIPER, SNIPER_MUZZLE, world)


static func make_shotgun(world: bool) -> Node3D:
	return _build("Shotgun", SHOTGUN, SHOTGUN_MUZZLE, world)


## Tripo gun models (fitted to this gun space by tools/blender/fit_tripo_gun.py) replace the primitive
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
		if p[4] == "mag": # the reload animation drops this group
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


## Gun paint from the locker (Progress.PAINTS): looks only. The gun's own texture stays visible underneath.
const PAINT_SHADER := "shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap, repeat_enable;
uniform int kind = 1;
uniform float fov_override = 0.0; // the first-person copy has its own lens (ViewGun)
uniform float z_clip_scale = 1.0;
varying vec3 at;
varying vec3 side;
float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	at = VERTEX;
	side = NORMAL;
	if (fov_override > 0.0) {
		float aspect = PROJECTION_MATRIX[1][1] / PROJECTION_MATRIX[0][0];
		float f = sign(PROJECTION_MATRIX[1][1]) / tan(fov_override * PI / 360.0);
		PROJECTION_MATRIX[0][0] = f / aspect;
		PROJECTION_MATRIX[1][1] = f;
	}
	Z_CLIP_SCALE = z_clip_scale;
}
void fragment() {
	vec3 own = texture(tex, UV).rgb;
	float light = dot(own, vec3(0.3, 0.59, 0.11));
	float worn = clamp(0.55 + light * 2.6, 0.5, 1.35); // dark corners and scratches of the real gun
	float wood = smoothstep(0.35, 0.6, (max(own.r, max(own.g, own.b)) - min(own.r, min(own.g, own.b))) / max(max(own.r, max(own.g, own.b)), 0.02));
	float n = noise(at * 24.0) * 0.65 + noise(at * 51.0 + 7.0) * 0.35;
	vec3 c = vec3(0.5);
	float metal = 0.1;
	float rough = 0.55;
	vec3 glow = vec3(0.0);
	if (kind == 1) { // snow: white with grey-blue patches
		c = mix(vec3(0.86, 0.89, 0.92), vec3(0.42, 0.5, 0.58), step(0.54, n));
		c = mix(c, vec3(0.2, 0.25, 0.31), step(0.67, n));
	} else if (kind == 2) { // jungle
		c = mix(vec3(0.2, 0.27, 0.1), vec3(0.42, 0.38, 0.2), step(0.5, n));
		c = mix(c, vec3(0.07, 0.11, 0.05), step(0.62, n));
		c = mix(c, vec3(0.2, 0.12, 0.06), step(noise(at * 30.0 + 31.0), 0.3));
	} else if (kind == 3) { // candy: pink and white barber stripes
		float s = fract((at.z + at.y * 0.8) * 17.0);
		c = mix(vec3(0.95, 0.2, 0.5), vec3(0.97, 0.93, 0.95), smoothstep(0.48, 0.52, s) - smoothstep(0.96, 1.0, s));
		rough = 0.22;
	} else if (kind == 4) { // tiger
		float s = abs(fract(at.z * 13.0 + (n - 0.5) * 1.5 + abs(at.y) * 3.0) - 0.5) * 2.0;
		c = mix(vec3(0.95, 0.45, 0.06), vec3(0.04, 0.03, 0.03), smoothstep(0.52, 0.6, s + n * 0.25));
	} else if (kind == 5) { // carbon: a fine weave with red trim where the wood was
		vec2 w = floor(at.zy * 260.0);
		c = mix(vec3(0.035), vec3(0.11), mod(w.x + w.y, 2.0));
		c = mix(c, vec3(0.6, 0.03, 0.03), wood * 0.9);
		metal = 0.5;
		rough = 0.3;
	} else if (kind == 6) { // neon: black with glowing lines
		float g = max(smoothstep(0.9, 0.97, abs(fract(at.z * 11.0 - at.y * 5.0) - 0.5) * 2.0), smoothstep(0.93, 0.99, abs(fract(at.y * 21.0 + 0.3) - 0.5) * 2.0) * 0.7);
		c = vec3(0.03, 0.03, 0.05);
		vec3 hue = mix(vec3(0.05, 0.95, 1.0), vec3(1.0, 0.1, 0.85), smoothstep(-0.45, 0.25, at.z));
		glow = hue * g * 1.8;
		c += hue * g * 0.5;
		rough = 0.35;
	} else { // gold
		c = mix(vec3(1.0, 0.7, 0.24), vec3(0.85, 0.48, 0.14), wood);
		metal = 1.0;
		rough = 0.26;
		worn = clamp(0.75 + light * 1.4, 0.7, 1.15);
	}
	ALBEDO = c * worn;
	METALLIC = metal;
	ROUGHNESS = clamp(rough + (texture(orm, UV).g - 0.5) * 0.25, 0.08, 1.0);
	EMISSION = glow + (kind == 7 ? c * 0.05 : vec3(0.0));
	NORMAL_MAP = texture(bumps, UV).rgb;
}"
static var _paints := {} # [material, paint] -> ShaderMaterial


static func paint(gun: Node3D, which: int) -> void:
	if gun == null or DisplayServer.get_name() == "headless":
		return
	for mi: MeshInstance3D in gun.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.mesh.get_surface_count() == 0:
			continue
		var src := mi.mesh.surface_get_material(0) as BaseMaterial3D
		if src == null or src.albedo_texture == null: # (the plain gun without its model)
			continue
		if which <= 0:
			mi.material_override = null
			continue
		var key := [src, which]
		if not _paints.has(key):
			var m := ShaderMaterial.new()
			m.shader = Fx.shader("gun_paint", PAINT_SHADER)
			m.set_shader_parameter("tex", src.albedo_texture)
			m.set_shader_parameter("orm", src.roughness_texture)
			m.set_shader_parameter("bumps", src.normal_texture)
			m.set_shader_parameter("kind", which)
			_paints[key] = m
		mi.material_override = _paints[key]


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
