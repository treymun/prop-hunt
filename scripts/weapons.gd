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
const SLIDE_TRAVEL := 0.046 # the pistol's slide
static var NAMES: Array = GunBook.column("MODEL") # by gun number (Arsenal)
static var MUZZLES: Array = GunBook.column("MUZZLE")
## Charging handles, by gun number: [the middle of the knob, how far it comes back, whose hand pulls it (1 = the right one), does it fly back with every shot].
static var HANDLES: Dictionary = GunBook.keyed("HANDLE")
## The magnum's cylinder swings out to the left about this line, so far (radians); and its middle.
const WHEEL_PIN := Vector3(-0.0121, -0.0196, 0.0)
const WHEEL_OUT := 1.66
const WHEEL_AXIS := Vector3(0.0, 0.0099, 0.0158) # where the rounds go in


## Optic sights, by gun number: [the middle of the window (gun space), its width and height, "dot" or "holo"]. The glass is
## drawn on the sight's line, so the dot sits in the middle of the screen whenever the gun is at the eye (ViewGun.AIM).
static var OPTICS: Dictionary = GunBook.keyed("OPTIC")
static var _reticles := {}


## The glass and the lit mark of an optic sight.
static func _reticle(kind: String) -> Texture2D:
	if _reticles.has(kind):
		return _reticles[kind]
	var n := 256
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c := Vector2(n, n) * 0.5
	for y in n:
		for x in n:
			var p := (Vector2(x + 0.5, y + 0.5) - c) / (n * 0.5) # -1..1
			var d := p.length()
			var a := 0.0 # the lit mark
			if kind == "holo": # a ring with a dot in it, four short ticks
				a = maxf(exp(-pow((d - 0.42) / 0.024, 2.0)), exp(-pow(d / 0.038, 2.0)))
				if (absf(p.x) < 0.02 and absf(p.y) > 0.50 and absf(p.y) < 0.64) or (absf(p.y) < 0.02 and absf(p.x) > 0.50 and absf(p.x) < 0.64):
					a = maxf(a, 0.9)
			else: # one dot, its glow round it
				a = maxf(exp(-pow(d / 0.05, 2.0)), 0.30 * exp(-pow(d / 0.12, 2.0)))
			var t := 0.07 + 0.10 * smoothstep(0.80, 1.0, maxf(absf(p.x), absf(p.y))) # the coated glass, darker at its edges
			var o := a + t * (1.0 - a)
			var lit := Color(1.0, 0.13, 0.08) if kind != "holo" else Color(1.0, 0.20, 0.14)
			var tint := Color(0.55, 0.80, 0.72)
			var rgb := (Color(lit.r * a, lit.g * a, lit.b * a) + Color(tint.r, tint.g, tint.b) * (t * (1.0 - a))) / maxf(o, 0.001)
			img.set_pixel(x, y, Color(rgb.r, rgb.g, rgb.b, o))
	var tex := ImageTexture.create_from_image(img)
	_reticles[kind] = tex
	return tex


static func add_optic(gun: Node3D, kind: int) -> void:
	if not OPTICS.has(kind) or gun.get_node_or_null("Optic") != null:
		return
	var o: Array = OPTICS[kind]
	var q := QuadMesh.new()
	q.size = o[1] as Vector2
	var mi := MeshInstance3D.new()
	mi.name = "Optic"
	mi.mesh = q
	mi.position = o[0]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = _reticle(str(o[2]))
	m.albedo_color = Color(1.6, 1.6, 1.6) # (the dot glows a little over its own colour)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.render_priority = 2
	mi.material_override = m
	gun.add_child(mi)


## Does this gun's handle fly back with every shot?
static func flies(kind: int) -> bool:
	return not HANDLES.has(kind) or bool(HANDLES[kind][3])


## Open the magnum: 0 = closed, 1 = the cylinder hangs out to the left.
static func wheel_at(open: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, WHEEL_PIN) * Transform3D(Basis(Vector3.BACK, WHEEL_OUT * open), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -WHEEL_PIN)


## The double barrel's barrels turn down about this line, so far (radians) (1.31.0).
const BREAK_PIN := Vector3(0.0, -0.0002, -0.0504)
const BREAK_OUT := 0.66
const CHAMBERS := [Vector3(-0.0151, 0.030, -0.072), Vector3(0.0151, 0.030, -0.072)] # a shell all the way in, in the barrels' space


static func break_at(open: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, BREAK_PIN) * Transform3D(Basis(Vector3.RIGHT, -BREAK_OUT * open), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -BREAK_PIN)


## ...and how far they are open `s` seconds into a reload (on the AK's clock, -1 = none).
static func break_open(s: float) -> float:
	return smoothstep(0.20, 0.30, s) * (1.0 - smoothstep(1.42, 1.50, s))


## Open the double barrel this far; `full`: shells in it, their brass to be seen while it is open.
static func hinge(gun: Node3D, open: float, full: bool) -> void:
	var b := gun.get_node_or_null("Barrels") as Node3D
	if b == null:
		return
	b.transform = break_at(open)
	var heads := b.get_node_or_null("Heads") as Node3D
	if heads == null:
		heads = Node3D.new()
		heads.name = "Heads"
		b.add_child(heads)
		for at: Vector3 in CHAMBERS:
			for part: Array in [[0.0122, 0.0016, 0.0367, "brass"], [0.0040, 0.0006, 0.0358, "copper"]]:
				var c := CylinderMesh.new()
				c.top_radius = part[0]
				c.bottom_radius = part[0]
				c.height = part[1]
				c.radial_segments = 24
				c.rings = 1
				var mi := MeshInstance3D.new()
				mi.mesh = c
				mi.position = Vector3(at.x, at.y, -float(part[2]))
				mi.rotation.x = PI * 0.5
				mi.material_override = material(part[3])
				heads.add_child(mi)
		if gun.get_parent() is ViewGun:
			ViewGun.join(heads)
	heads.visible = full and open > 0.02


## Two shells side by side, as the loading hand holds them (the first one's middle at the origin, the bullets... the shot towards +Y).
static func make_pair() -> Node3D:
	var root := Node3D.new()
	root.name = "Pair"
	for i in 2:
		var s := make_shell()
		s.position.x = 0.0302 * i
		root.add_child(s)
	return root


## ...and how far it is open `s` seconds into a reload (on the AK's clock, -1 = none).
static func wheel_open(s: float) -> float:
	return smoothstep(0.13, 0.27, s) * (1.0 - smoothstep(1.25, 1.39, s))


static func wheel(gun: Node3D, open: float, hollow := false) -> void:
	var m := gun.get_node_or_null("Mag") as Node3D
	if m == null:
		return
	m.transform = wheel_at(open)
	var holes := m.get_node_or_null("Holes") as Node3D
	if hollow and holes == null: # six dark holes where the brass was
		holes = Node3D.new()
		holes.name = "Holes"
		m.add_child(holes)
		for i in 6:
			var c := CylinderMesh.new()
			c.top_radius = 0.0086
			c.bottom_radius = 0.0086
			c.height = 0.0008
			c.radial_segments = 24
			c.rings = 1
			var mi := MeshInstance3D.new()
			mi.mesh = c
			mi.position = WHEEL_AXIS + Vector3(cos(TAU * i / 6.0), sin(TAU * i / 6.0), 0.0) * 0.0161 + Vector3(0, 0, 0.0006)
			mi.rotation.x = PI * 0.5
			mi.material_override = material("black")
			holes.add_child(mi)
		if gun.get_parent() is ViewGun:
			ViewGun.join(holes)
	if holes:
		holes.visible = hollow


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
		handle.position.z = float(gun.get_meta("rack", AK_RACK)) * k
	var slide := gun.get_node_or_null("Slide") as Node3D
	if slide:
		slide.position.z = float(gun.get_meta("slide", SLIDE_TRAVEL)) * k


static func bolt_at(k: float) -> Transform3D:
	var turn := Basis(Vector3.BACK, minf(k * 4.0, 1.0))
	return Transform3D(turn, BOLT_AXIS - turn * BOLT_AXIS + Vector3(0, 0, BOLT_TRAVEL * clampf((k - 0.2) / 0.8, 0.0, 1.0)))


## A loose AK magazine for the first-person reload animation: the gun model's own one when there is one.
static func make_ak_mag() -> Node3D:
	return make_mag(0)


static func make_mag(kind: int) -> Node3D:
	if kind == 8:
		return make_loader()
	if kind == 14:
		return make_pair()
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
	for p: Array in _parts(kind):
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


## Six rounds for the magnum in a ring, as the loading hand holds them: the bullets towards -Z, the ring's middle at the origin.
static func make_loader() -> Node3D:
	var root := Node3D.new()
	root.name = "Loader"
	var bits: Array = [[0.0205, 0.0205, 0.008, Vector3(0, 0, 0.0), "black"], [0.0085, 0.0100, 0.016, Vector3(0, 0, 0.012), "black"], [0.0105, 0.0085, 0.004, Vector3(0, 0, 0.021), "steel"]]
	for i in 6:
		var at := Vector3(cos(TAU * i / 6.0), sin(TAU * i / 6.0), 0.0) * 0.0161
		bits += [[0.0074, 0.0074, 0.040, at + Vector3(0, 0, -0.022), "brass"], [0.0042, 0.0072, 0.012, at + Vector3(0, 0, -0.048), "copper"]]
	for b: Array in bits:
		var c := CylinderMesh.new()
		c.top_radius = b[0]
		c.bottom_radius = b[1]
		c.height = b[2]
		c.radial_segments = 20
		c.rings = 1
		var mi := MeshInstance3D.new()
		mi.mesh = c
		mi.position = b[3]
		mi.rotation.x = -PI * 0.5
		mi.material_override = material(b[4])
		root.add_child(mi)
	return root


static func _parts(kind: int) -> Array:
	return [AK47, SHOTGUN, SNIPER, PISTOL, SMG][kind if kind < 5 else 0]


static func make(kind: int, world: bool) -> Node3D:
	var gun := _build(NAMES[kind], _parts(kind), MUZZLES[kind], world)
	if HANDLES.has(kind):
		gun.set_meta("rack", HANDLES[kind][1])
	if kind == 16:
		gun.set_meta("slide", 0.056)
	if not world:
		add_optic(gun, kind)
	return gun


static func make_ak47(world: bool) -> Node3D:
	return make(0, world)


static func make_sniper(world: bool) -> Node3D:
	return make(2, world)


static func make_shotgun(world: bool) -> Node3D:
	return make(1, world)


## Tripo gun models (fitted to this gun space by tools/blender/fit_tripo_gun.py) replace the primitive
## parts when present. `--no-gun-models` forces the primitive look (for comparison shots).
const GUN_MODEL_DIR := "res://assets/guns/"
static var _about: Array = []
static var _kept := {} # path -> its scene (null = on its way): the guns this mode needs (1.31.0)


## Have these guns at hand and let go of all others: eleven of them with their pictures are a lot to carry about for nothing.
## They come in the background; who needs one sooner waits for it.
static func keep(kinds: Array) -> void:
	_about = kinds
	if DisplayServer.get_name() == "headless":
		return
	var paths := kinds.map(func(k: int) -> String: return GUN_MODEL_DIR + str(NAMES[k]).to_lower() + ".glb")
	for path: String in _kept.keys():
		if not path in paths:
			_scene(path) # (a load that is still running has to be fetched, or it stays in memory)
			_kept.erase(path)
	for path: String in paths:
		if not _kept.has(path) and ResourceLoader.exists(path):
			_kept[path] = null
			ResourceLoader.load_threaded_request(path)


## May this gun turn up now? (ViewGun lets go of the others.)
static func about(kind: int) -> bool:
	return _about.is_empty() or _about.has(kind)


static func _scene(path: String) -> PackedScene:
	if not _kept.has(path):
		return load(path) as PackedScene
	if _kept[path] == null:
		_kept[path] = ResourceLoader.load_threaded_get(path)
		if _kept[path] == null:
			_kept[path] = load(path)
	return _kept[path]


## world = true: a copy other players see (casts shadows). false: first-person view model.
static func _build(gun_name: String, parts: Array, muzzle: Vector3, world: bool) -> Node3D:
	var root := Node3D.new()
	root.name = gun_name
	var path := GUN_MODEL_DIR + gun_name.to_lower() + ".glb"
	if not OS.get_cmdline_user_args().has("--no-gun-models") and ResourceLoader.exists(path):
		var scene := _scene(path).instantiate()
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
float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
vec3 hash3(vec3 p) { return fract(sin(vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)))) * 43758.5453); }
float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		s += a * noise(p);
		p = p * 2.03 + vec3(1.7, 9.2, 3.1);
		a *= 0.5;
	}
	return s / 0.9375;
}
vec2 cells(vec3 p) { // the nearest and the second nearest of scattered points
	vec3 i = floor(p);
	vec3 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			for (int z = -1; z <= 1; z++) {
				vec3 o = vec3(float(x), float(y), float(z));
				vec3 c = o + 0.5 + 0.4 * (hash3(i + o) - 0.5) * 2.0 - f;
				float d = dot(c, c);
				if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
			}
		}
	}
	return vec2(sqrt(d1), sqrt(d2));
}
float ridge(float n, float w) { return 1.0 - smoothstep(0.0, w, abs(n - 0.5)); }
vec4 facet(vec3 p) { // the nearest of scattered points: how far, how far the next one is, and which (a random direction)
	vec3 i = floor(p);
	vec3 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	vec3 best = vec3(0.0);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			for (int z = -1; z <= 1; z++) {
				vec3 o = vec3(float(x), float(y), float(z));
				vec3 h = hash3(i + o);
				vec3 c = o + 0.5 + 0.4 * (h - 0.5) * 2.0 - f;
				float d = dot(c, c);
				if (d < d1) { d2 = d1; d1 = d; best = h; } else if (d < d2) { d2 = d; }
			}
		}
	}
	return vec4(sqrt(d1), sqrt(d2), best.x, best.y);
}
float glints(vec3 q, float rate, float t) { // tiny sparks that come and go
	vec3 id = floor(q);
	float h = hash(id);
	return step(rate, h) * (1.0 - smoothstep(0.05, 0.42, length(fract(q) - 0.5))) * pow(0.5 + 0.5 * sin(t * 4.0 + hash(id + 3.0) * 70.0), 8.0);
}
void vertex() {
	at = VERTEX;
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
	float t = TIME;
	float fres = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float sweep = pow(1.0 - abs(fract(at.z * 0.9 + at.y * 0.7 - t * 0.22) * 2.0 - 1.0), 22.0); // a shine that runs down the gun now and then
	float n = noise(at * 24.0) * 0.65 + noise(at * 51.0 + 7.0) * 0.35;
	vec3 c = vec3(0.5);
	float metal = 0.1;
	float rough = 0.55;
	vec3 glow = vec3(0.0);
	if (kind == 1) { // Snow: white and grey-blue blotches with hard edges, frost that glitters
		float b = fbm(at * 7.0);
		c = mix(vec3(0.88, 0.91, 0.94), vec3(0.5, 0.58, 0.66), step(0.5, b));
		c = mix(c, vec3(0.22, 0.27, 0.33), step(0.63, b));
		c = mix(c, vec3(0.97, 0.98, 1.0), smoothstep(0.7, 0.75, fbm(at * 18.0 + 5.0)) * 0.6);
		glow = vec3(0.8, 0.9, 1.0) * glints(at * 140.0, 0.985, t) * 2.0;
		rough = 0.45;
	} else if (kind == 2) { // Jungle: four greens and browns in leafy layers
		float b = fbm(at * 6.0);
		float leaf = ridge(fbm(at * 14.0 + 3.0), 0.06);
		c = mix(vec3(0.22, 0.3, 0.11), vec3(0.45, 0.41, 0.22), step(0.48, b));
		c = mix(c, vec3(0.08, 0.13, 0.06), step(0.6, b));
		c = mix(c, vec3(0.24, 0.14, 0.07), step(fbm(at * 9.0 + 31.0), 0.32));
		c = mix(c, vec3(0.05, 0.08, 0.035), leaf * 0.7);
		rough = 0.7;
	} else if (kind == 3) { // Candy: glossy pink and white swirl with sprinkles
		float s = fract((at.z + at.y * 0.8 + fbm(at * 3.0) * 0.08) * 15.0);
		c = mix(vec3(0.95, 0.18, 0.5), vec3(0.98, 0.94, 0.96), smoothstep(0.46, 0.5, s) - smoothstep(0.94, 0.98, s));
		vec3 q = at * 90.0;
		float dot1 = step(0.93, hash(floor(q))) * (1.0 - smoothstep(0.15, 0.3, length(fract(q) - 0.5)));
		c = mix(c, mix(vec3(0.2, 0.75, 1.0), vec3(1.0, 0.85, 0.1), hash(floor(q) + 2.0)), dot1);
		glow = vec3(1.0, 0.8, 0.9) * sweep * 0.25;
		rough = 0.16;
	} else if (kind == 4) { // Tiger: orange, black stripes that taper, a lighter belly
		float w = fbm(at * 5.0);
		float s = abs(fract(at.z * 12.0 + (w - 0.5) * 2.2 + abs(at.y) * 3.0) - 0.5) * 2.0;
		c = mix(vec3(0.95, 0.47, 0.07), vec3(0.03, 0.025, 0.02), smoothstep(0.55, 0.62, s + n * 0.2 - smoothstep(0.0, -0.1, at.y) * 0.15));
		c = mix(c, vec3(0.98, 0.9, 0.78), smoothstep(-0.03, -0.09, at.y) * (1.0 - smoothstep(0.55, 0.62, s)) * 0.6);
		rough = 0.5;
	} else if (kind == 5) { // Carbon: a fine weave, red where the wood was, a clear coat that shines
		vec2 g = at.zy * 260.0;
		vec2 w = floor(g);
		float dir = mod(w.x + w.y, 2.0);
		float thread = 0.5 + 0.5 * sin((dir > 0.5 ? g.x : g.y) * 6.2831 * 3.0);
		c = mix(vec3(0.03), vec3(0.12), dir) * (0.8 + 0.2 * thread);
		c = mix(c, vec3(0.62, 0.03, 0.04), wood * 0.9);
		glow = vec3(0.8) * sweep * 0.18;
		metal = 0.5;
		rough = mix(0.18, 0.4, dir);
	} else if (kind == 6) { // Neon: black, lines of light that pulses run along to the muzzle
		float l1 = smoothstep(0.9, 0.97, abs(fract(at.z * 11.0 - at.y * 5.0) - 0.5) * 2.0);
		float l2 = smoothstep(0.93, 0.99, abs(fract(at.y * 21.0 + 0.3) - 0.5) * 2.0) * 0.7;
		float g = max(l1, l2);
		float run = pow(fract(-at.z * 2.2 - t * 0.9), 10.0);
		c = vec3(0.025, 0.025, 0.04);
		vec3 hue = mix(vec3(0.05, 0.95, 1.0), vec3(1.0, 0.1, 0.85), smoothstep(-0.45, 0.25, at.z));
		glow = hue * g * (1.4 + run * 4.0);
		c += hue * g * 0.4;
		rough = 0.3;
	} else if (kind == 7) { // Gold: polished, engraved scrolls, a shine running over it, glitter
		vec2 v = cells(at * 38.0);
		float engr = 1.0 - smoothstep(0.0, 0.06, v.y - v.x);
		c = mix(vec3(1.0, 0.72, 0.26), vec3(0.86, 0.5, 0.15), wood);
		c *= 1.0 - engr * 0.45;
		glow = vec3(1.0, 0.8, 0.4) * (sweep * 0.5 + glints(at * 120.0, 0.988, t) * 2.0);
		metal = 1.0;
		rough = 0.2 + engr * 0.2;
		worn = clamp(0.75 + light * 1.4, 0.7, 1.15);
	} else if (kind == 8) { // Damascus: folded steel, light and dark waves running the length of it
		float bend = fbm(at * 5.0) * 7.0 + fbm(at * 13.0 + 4.0) * 2.0;
		float w = sin(at.z * 260.0 + bend * 6.0 + at.y * 90.0) * 0.5 + 0.5;
		float fine = sin(at.z * 520.0 + bend * 9.0 - at.y * 60.0) * 0.5 + 0.5;
		float band = smoothstep(0.3, 0.7, w * 0.75 + fine * 0.25);
		c = mix(vec3(0.09, 0.095, 0.105), vec3(0.62, 0.64, 0.68), band);
		c = mix(c, c * vec3(0.55, 0.38, 0.22), wood * 0.7); // (the grip and the stock: the same steel, darker and warmer)
		glow = vec3(0.7, 0.75, 0.85) * sweep * 0.3 * band;
		metal = 0.95;
		rough = mix(0.36, 0.18, band);
	} else if (kind == 9) { // Marble: white stone, veins of gold
		float tur = fbm(at * 8.0 + fbm(at * 3.0) * 2.5);
		float vein = max(ridge(tur, 0.045), ridge(fbm(at * 5.0 + 17.0), 0.02) * 0.8);
		float soft = ridge(fbm(at * 14.0 + 9.0), 0.08) * 0.25;
		c = mix(vec3(0.93, 0.92, 0.9), vec3(0.72, 0.72, 0.74), soft + smoothstep(0.4, 0.8, tur) * 0.2);
		c = mix(c, vec3(1.0, 0.74, 0.28), vein);
		glow = vec3(1.0, 0.75, 0.3) * vein * (0.15 + sweep * 0.8);
		metal = vein;
		rough = mix(0.12, 0.22, vein);
	} else if (kind == 10) { // Frostbite: blue ice in crystals, frost that creeps and glitters
		vec2 v = cells(at * 30.0);
		float edge = 1.0 - smoothstep(0.0, 0.07, v.y - v.x);
		float creep = smoothstep(0.42, 0.58, fbm(at * 5.0 + vec3(0.0, 0.0, t * 0.08)));
		c = mix(vec3(0.12, 0.32, 0.55), vec3(0.55, 0.8, 0.95), v.x * 0.8);
		c = mix(c, vec3(0.9, 0.96, 1.0), creep * 0.75);
		glow = vec3(0.3, 0.75, 1.0) * edge * (0.5 + 0.5 * sin(t * 1.5 + v.x * 8.0)) * 0.6 + vec3(0.85, 0.95, 1.0) * glints(at * 150.0, 0.982, t) * 2.5
			+ vec3(0.4, 0.8, 1.0) * fres * 0.25;
		metal = 0.2;
		rough = 0.12 + creep * 0.3;
	} else if (kind == 11) { // Dragon scale: rows of scales, dark green into gold, a sheen that turns with the light
		vec2 g = vec2(at.z * 42.0, at.y * 42.0 + abs(at.x) * 20.0);
		g.x += step(1.0, mod(floor(g.y), 2.0)) * 0.5;
		vec2 f = fract(g) - vec2(0.5, 0.0);
		float d = length(f * vec2(1.0, 0.8));
		float scale = smoothstep(0.62, 0.5, d);
		float rim = smoothstep(0.38, 0.55, d) * scale;
		float irid = 0.5 + 0.5 * sin(fres * 9.0 + at.z * 10.0 - t * 0.6);
		c = mix(vec3(0.02, 0.12, 0.06), vec3(0.1, 0.4, 0.18), d * 1.4);
		c = mix(c, mix(vec3(0.85, 0.62, 0.15), vec3(0.2, 0.75, 0.55), irid), rim);
		glow = mix(vec3(0.9, 0.6, 0.1), vec3(0.1, 0.9, 0.6), irid) * rim * (0.12 + sweep * 0.8);
		metal = 0.6;
		rough = 0.25;
	} else if (kind == 12) { // Hologram: see-through blue, a hex grid, lines rolling over it, flicker
		vec2 h = at.zy * 38.0;
		vec2 r = vec2(1.0, 1.732);
		vec2 a = mod(h, r) - r * 0.5;
		vec2 b = mod(h - r * 0.5, r) - r * 0.5;
		vec2 gv = dot(a, a) < dot(b, b) ? a : b;
		float hex = smoothstep(0.44, 0.49, max(abs(gv.x) * 0.5 + abs(gv.y) * 0.866, abs(gv.x)));
		float scan = 0.6 + 0.4 * sin(at.y * 400.0 - t * 12.0);
		float roll = pow(fract(at.y * 3.0 - t * 0.5), 20.0);
		float flick = 0.85 + 0.15 * step(0.5, fract(sin(floor(t * 14.0)) * 43758.5));
		c = vec3(0.006, 0.02, 0.045);
		glow = vec3(0.12, 0.6, 1.0) * (hex * 0.6 + 0.04 * scan + roll * 1.2 + fres * 0.45) * flick;
		metal = 0.3;
		rough = 0.2;
	} else if (kind == 13) { // Aurora: a night sky with curtains of green and violet light drifting along it, stars
		vec3 w = vec3(at.z * 3.0 - t * 0.12, at.y * 6.0, at.x * 3.0);
		float band = fbm(w + vec3(fbm(w * 1.5 + t * 0.05) * 1.5, 0.0, 0.0));
		float curtain = smoothstep(0.45, 0.75, band) * (0.6 + 0.4 * sin(at.z * 60.0 + band * 10.0 - t * 1.5));
		vec3 col = mix(vec3(0.1, 1.0, 0.45), vec3(0.65, 0.25, 1.0), smoothstep(0.55, 0.85, band));
		c = mix(vec3(0.01, 0.02, 0.05), vec3(0.02, 0.06, 0.1), band);
		glow = col * curtain * 1.5 + vec3(1.0) * glints(at * 110.0, 0.988, t * 0.6) * 1.6;
		metal = 0.4;
		rough = 0.3;
	} else if (kind == 14) { // Thunderstorm: dark clouds rolling, lightning that strikes across them now and then
		vec3 w = at * 6.0 + vec3(0.0, 0.0, -t * 0.25);
		float cloud = fbm(w + fbm(w * 2.0) * 1.2);
		float strike = floor(t * 1.4);
		float on = step(0.4, hash(vec3(strike, 1.0, 2.0))) * (1.0 - fract(t * 1.4)) * step(0.35, fract(t * 11.0));
		float bolt = ridge(fbm(at * vec3(3.0, 9.0, 9.0) + hash(vec3(strike)) * 40.0), 0.025);
		float lit = smoothstep(0.35, 0.8, cloud);
		c = mix(vec3(0.02, 0.025, 0.04), vec3(0.2, 0.22, 0.27), lit);
		glow = vec3(0.6, 0.75, 1.0) * (bolt * on * 5.0 + lit * on * 0.15) + vec3(0.25, 0.3, 0.45) * pow(lit, 3.0) * 0.12;
		metal = 0.35;
		rough = 0.45;
	} else if (kind == 15) { // Diamond: cut facets that each catch the light their own way, fire in the sparkles
		vec4 v = facet(at * 22.0);
		vec3 tilt = normalize(vec3(v.z - 0.5, v.w - 0.5, 0.6)); // every facet is cut at its own angle...
		float lit = pow(0.5 + 0.5 * sin(v.z * 50.0 + t * 1.4 + dot(VIEW, tilt) * 9.0), 8.0); // ...and flashes as it turns to the light
		float edge = 1.0 - smoothstep(0.0, 0.045, v.y - v.x);
		vec3 fire = 0.5 + 0.5 * cos(6.2831 * (v.z * 2.0 + fres + vec3(0.0, 0.33, 0.67)));
		c = mix(vec3(0.78, 0.84, 0.92), vec3(1.0), v.w) * (1.0 - edge * 0.35);
		glow = vec3(0.9, 0.95, 1.0) * lit * 1.2 + fire * (glints(at * 130.0, 0.94, t) * 5.0 + lit * 0.7) + vec3(0.55, 0.65, 0.8) * (fres * 0.3 + 0.08);
		metal = 1.0;
		rough = 0.05;
	}
	ALBEDO = c * worn;
	METALLIC = metal;
	ROUGHNESS = clamp(rough + (texture(orm, UV).g - 0.5) * 0.25, 0.05, 1.0);
	EMISSION = glow + (kind == 7 ? c * 0.05 : vec3(0.0));
	NORMAL_MAP = texture(bumps, UV).rgb;
}"
## What the forge (HordeShop) does to a gun's looks (1.31.0): a skin that moves and glows, one for each map, as in the zombie
## games this mode plays like. Drawn the same on every quality level. The gun's own texture shows through as wear.
const SKINS := ["Molten core", "Overclock", "Ghost lantern", "Prism", "Acid bath", "Event horizon", "Blood moon", "Frostbite", "Abyss"] # (1.33.0: the three Zombies maps' own)
static var skin := 0 # the map's: HordeShop sets it when it builds the map
const FORGE_SHADER := "shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap, repeat_enable;
uniform int skin = 0;
uniform float fov_override = 0.0; // the first-person copy has its own lens (ViewGun)
uniform float z_clip_scale = 1.0;
varying vec3 at;
float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
vec3 hash3(vec3 p) { return fract(sin(vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)))) * 43758.5453); }
float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		s += a * noise(p);
		p = p * 2.03 + vec3(1.7, 9.2, 3.1);
		a *= 0.5;
	}
	return s / 0.9375;
}
vec2 cells(vec3 p, float t) { // the nearest and the second nearest of points that drift about
	vec3 i = floor(p);
	vec3 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			for (int z = -1; z <= 1; z++) {
				vec3 o = vec3(float(x), float(y), float(z));
				vec3 c = o + 0.5 + 0.38 * sin(t + 6.2831 * hash3(i + o)) - f;
				float d = dot(c, c);
				if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
			}
		}
	}
	return vec2(sqrt(d1), sqrt(d2));
}
vec3 rainbow(float h) { return 0.5 + 0.5 * cos(6.28318 * (h + vec3(0.0, 0.33, 0.67))); }
float ridge(float n, float w) { return 1.0 - smoothstep(0.0, w, abs(n - 0.5)); }
void vertex() {
	at = VERTEX;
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
	float worn = clamp(0.6 + light * 2.2, 0.55, 1.3); // dark corners and scratches of the real gun
	float t = TIME;
	vec3 p = at * 9.0;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	vec3 c = vec3(0.05);
	vec3 e = vec3(0.0);
	vec3 hue = vec3(1.0);
	float metal = 0.6;
	float rough = 0.3;
	if (skin == 1) { // Overclock: black glass, circuits with light racing along them to the muzzle
		vec3 q = p * 2.0;
		vec3 id = floor(q);
		vec3 f = fract(q);
		float hy = hash(vec3(id.x, id.y, floor(q.z * 0.5)));
		float hz = hash(vec3(id.x + 7.0, floor(q.y * 0.5), id.z));
		float hx = hash(vec3(id.x + 3.0, floor(q.y * 0.5) + 5.0, floor(q.z * 0.5)));
		float ly = (1.0 - smoothstep(0.05, 0.1, abs(f.y - 0.5))) * step(0.35, hy);
		float lz = (1.0 - smoothstep(0.05, 0.1, abs(f.z - 0.5))) * step(0.55, hz);
		float lx = (1.0 - smoothstep(0.05, 0.1, abs(f.x - 0.5))) * step(0.6, hx);
		float pad = (1.0 - smoothstep(0.12, 0.17, length(f.yz - 0.5))) * step(0.72, hash(id + 3.0));
		float lines = max(max(max(ly, lz), lx), pad);
		float run = pow(fract(-q.z * 0.12 - t * 0.8 + hy * 4.0), 12.0);
		float blink = step(0.5, fract(t * 1.3 + hash(id) * 9.0));
		hue = vec3(0.1, 0.7, 1.0);
		c = mix(vec3(0.008, 0.01, 0.016), vec3(0.03, 0.06, 0.08), lines);
		e = mix(vec3(0.02, 0.55, 1.0), vec3(1.0, 0.15, 0.85), step(0.86, hz)) * lines * (0.7 + run * 6.0) + vec3(0.3, 1.0, 1.0) * pad * blink * 1.2;
		metal = 0.75;
		rough = 0.22;
	} else if (skin == 2) { // Ghost lantern: green spirit smoke rising over dark metal
		vec3 w = p * 1.1 + vec3(0.0, -t * 0.55, t * 0.25);
		float n1 = fbm(w);
		float n2 = fbm(w * 1.8 + n1 * 2.8 + vec3(t * 0.2, 0.0, 0.0));
		float wisp = smoothstep(0.58, 0.8, n2);
		float flick = 0.8 + 0.2 * sin(t * 6.0 + n1 * 11.0);
		hue = vec3(0.2, 0.9, 0.6);
		c = mix(vec3(0.01, 0.02, 0.022), vec3(0.03, 0.07, 0.06), n1);
		e = mix(vec3(0.03, 0.6, 0.35), vec3(0.65, 1.0, 0.85), wisp * wisp) * wisp * 2.2 * flick + vec3(0.02, 0.16, 0.1) * smoothstep(0.45, 0.7, n2) * (0.6 + 0.4 * sin(t * 1.7));
		metal = 0.55;
		rough = 0.32;
	} else if (skin == 3) { // Prism: chrome with oil-slick colours that turn with the light, a shine running over it, glitter
		float fres = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float n = fbm(p * 0.7);
		vec3 rb = rainbow(fres * 1.6 + at.z * 1.8 + at.y * 1.2 - t * 0.12 + n * 0.8);
		float sweep = pow(1.0 - abs(fract(at.z * 1.2 + at.y * 0.8 - t * 0.35) * 2.0 - 1.0), 18.0);
		vec3 sq = at * 70.0;
		vec3 sid = floor(sq);
		float spark = step(0.975, hash(sid)) * (1.0 - smoothstep(0.1, 0.45, length(fract(sq) - 0.5))) * pow(0.5 + 0.5 * sin(t * 5.0 + hash(sid + 1.0) * 60.0), 6.0);
		hue = rb * 0.6;
		c = mix(vec3(0.42, 0.43, 0.48), rb, 0.2 + 0.5 * fres);
		e = rb * (0.07 + 0.12 * fres + sweep * 1.4) + vec3(1.0) * spark * 3.0;
		metal = 1.0;
		rough = 0.14;
	} else if (skin == 4) { // Acid bath: bubbling green cells
		vec2 v = cells(p * 1.5 + vec3(0.0, t * 0.35, 0.0), t * 1.3);
		float edge = 1.0 - smoothstep(0.02, 0.12, v.y - v.x);
		float blob = 1.0 - smoothstep(0.0, 0.55, v.x);
		float bub = 0.5 + 0.5 * sin(t * 3.0 + hash(floor(p * 1.5)) * 20.0);
		hue = vec3(0.45, 1.0, 0.1);
		c = mix(vec3(0.02, 0.04, 0.01), vec3(0.12, 0.2, 0.02), blob);
		e = vec3(0.35, 1.0, 0.06) * (edge * 1.1 + pow(blob, 5.0) * 0.9 * bub) + vec3(0.9, 1.0, 0.3) * pow(edge, 4.0) * 0.6;
		metal = 0.25;
		rough = 0.28;
	} else if (skin == 5) { // Event horizon: a purple night sky that drifts, stars that twinkle, streaks of light
		vec3 w = p * 0.6;
		float a = fbm(w + vec3(t * 0.06, 0.0, -t * 0.1));
		float b = fbm(w * 2.2 + a * 3.2 - vec3(0.0, t * 0.12, 0.0));
		vec3 neb = mix(vec3(0.02, 0.0, 0.06), vec3(0.32, 0.04, 0.55), smoothstep(0.35, 0.75, b));
		neb = mix(neb, vec3(0.06, 0.22, 0.8), smoothstep(0.58, 0.78, a) * 0.7);
		vec3 sq = at * 85.0;
		vec3 sid = floor(sq);
		float sh = hash(sid);
		float star = step(0.98, sh) * (1.0 - smoothstep(0.05, 0.4, length(fract(sq) - 0.5))) * max(0.45 + 0.55 * sin(t * 3.5 + sh * 90.0), 0.0);
		float streak = pow(ridge(fbm(w * 1.6 - vec3(0.0, 0.0, t * 0.45)), 0.03), 2.0);
		hue = vec3(0.5, 0.2, 1.0);
		c = neb * 0.35;
		e = neb * (0.2 + 0.7 * smoothstep(0.4, 0.8, b)) * 0.8 + vec3(1.0, 0.92, 1.0) * star * 6.0 + vec3(0.75, 0.3, 1.0) * streak * 1.4;
		metal = 0.7;
		rough = 0.25;
	} else if (skin == 6) { // Blood moon: black lacquer, crimson light breathing under it, gold filigree that pulses
		vec3 w = p * 1.6;
		float n1 = fbm(w + vec3(0.0, t * 0.08, 0.0));
		float fil = pow(ridge(fbm(w * 1.4 + n1 * 1.5), 0.04), 1.5);
		float pulse = 0.65 + 0.35 * sin(t * 2.4 - at.z * 6.0);
		hue = vec3(1.0, 0.08, 0.06);
		c = mix(vec3(0.03, 0.005, 0.008), vec3(0.18, 0.02, 0.03), n1 * 0.6);
		c = mix(c, vec3(0.6, 0.42, 0.14), fil * 0.8);
		e = vec3(0.9, 0.05, 0.03) * smoothstep(0.55, 0.85, n1) * pulse * 1.4 + vec3(1.0, 0.55, 0.2) * fil * pulse * 0.9;
		metal = 0.8;
		rough = 0.25;
	} else if (skin == 7) { // Frostbite: frosted steel, ice crystals in cells, a cold light creeping along to the muzzle
		vec2 v = cells(p * 2.2, t * 0.1);
		float edge = 1.0 - smoothstep(0.0, 0.06, v.y - v.x);
		float frost = fbm(p * 3.0 + vec3(0.0, -t * 0.05, 0.0));
		float creep = pow(fract(at.z * 0.8 - t * 0.25 + frost * 0.5), 8.0);
		hue = vec3(0.4, 0.8, 1.0);
		c = mix(vec3(0.3, 0.4, 0.5), vec3(0.8, 0.9, 1.0), smoothstep(0.4, 0.7, frost));
		e = vec3(0.3, 0.75, 1.0) * edge * (0.5 + creep * 3.0) + vec3(0.8, 0.95, 1.0) * creep * 0.4;
		metal = 0.5;
		rough = mix(0.15, 0.55, frost);
	} else if (skin == 8) { // Abyss: dark sea-green metal, light rippling over it as under water, specks that glow like deep-sea life
		vec2 v = cells(p * 1.2 + vec3(t * 0.15, 0.0, t * 0.1), t * 0.6);
		float caustic = pow(1.0 - smoothstep(0.0, 0.18, v.y - v.x), 2.0);
		vec3 sq = at * 60.0;
		vec3 sid = floor(sq);
		float speck = step(0.982, hash(sid)) * (1.0 - smoothstep(0.1, 0.45, length(fract(sq) - 0.5))) * (0.5 + 0.5 * sin(t * 2.0 + hash(sid + 2.0) * 40.0));
		hue = vec3(0.1, 0.9, 0.8);
		c = mix(vec3(0.01, 0.04, 0.05), vec3(0.03, 0.12, 0.12), fbm(p));
		e = vec3(0.1, 0.8, 0.75) * caustic * 0.9 + vec3(0.4, 1.0, 0.9) * speck * 4.0;
		metal = 0.65;
		rough = 0.3;
	} else { // Molten core: plates of black crust, lava glowing and running in the cracks between them
		vec3 warp = vec3(fbm(p * 1.3), fbm(p * 1.3 + 4.0), fbm(p * 1.3 + 8.0));
		vec2 v = cells(p * 1.4 + warp * 0.6, t * 0.15);
		float crack = 1.0 - smoothstep(0.0, 0.08, v.y - v.x);
		float flow = fbm(p * 2.5 - vec3(t * 0.2, t * 0.1, -t * 0.6));
		float heat = (0.55 + 0.45 * flow) * (0.85 + 0.15 * sin(t * 2.2 + v.x * 9.0));
		float ember = smoothstep(0.62, 0.8, fbm(p * 1.4 + vec3(0.0, t * 0.3, 0.0))) * 0.25;
		hue = vec3(1.0, 0.3, 0.04);
		c = mix(vec3(0.03, 0.025, 0.025), vec3(0.08, 0.05, 0.04), v.x) * (1.0 - crack);
		e = mix(vec3(0.8, 0.08, 0.0), vec3(1.0, 0.65, 0.15), crack * heat) * crack * 3.0 * heat + vec3(0.6, 0.12, 0.0) * ember;
		metal = 0.3;
		rough = 0.6;
	}
	ALBEDO = c * worn;
	METALLIC = metal;
	ROUGHNESS = clamp(rough + (texture(orm, UV).g - 0.5) * 0.25, 0.06, 1.0);
	EMISSION = e + hue * rim * 0.35;
	NORMAL_MAP = texture(bumps, UV).rgb;
}"
static var _paints := {} # [material, paint] -> ShaderMaterial


## forged >= 0: the forge's skin of that number instead of the locker's paint.
static func paint(gun: Node3D, which: int, forged := -1) -> void:
	if gun == null or DisplayServer.get_name() == "headless":
		return
	if forged >= 0:
		which = 100 + clampi(forged, 0, SKINS.size() - 1)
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
			m.shader = Fx.shader("gun_paint", PAINT_SHADER) if which < 100 else Fx.shader("gun_forged", FORGE_SHADER)
			m.set_shader_parameter("tex", src.albedo_texture)
			m.set_shader_parameter("orm", src.roughness_texture)
			m.set_shader_parameter("bumps", src.normal_texture)
			m.set_shader_parameter("kind", which)
			m.set_shader_parameter("skin", which - 100)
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
