# Draws the guns from four sides, as the pictures Tripo builds the real models from (1.23.0).
#   blender -b --python tools/blender/gun_refs.py -- OUTDIR [ak47|shotgun|sniper|pistol|smg|carbine|marksman|lmg|magnum|autoshot|raygun|bullpup|battle|pdw|double|mpistol|cannon ...] [size=2048] [samples=96] [quick]
# Writes OUTDIR/<gun>_{front,back,left,right}.png ("front" = the gun's right side, muzzle to the right;
# "left" = looking at the muzzle, "right" = looking at the butt, the way Tripo names the sides of a thing that
# faces you) and OUTDIR/<gun>.blend with every part by name: fit_tripo_gun.py lines the Tripo model up with
# it and uses the part names to cut the magazine, the pump and the bolt loose.
#
# Everything is written in real millimetres: y = towards the muzzle, z = up, both from the bore line and the
# trigger; x = the shooter's right. GUNS gives each gun's scale into the game and the height of its bore there.
import bpy, sys, math, os
import numpy as np
from mathutils import Matrix, Vector

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = args[0].rstrip("/\\") + "/" if args else "./"
OPT = dict(a.split("=") for a in args[1:] if "=" in a)
QUICK = "quick" in args
GUNS = {"ak47": (1.41, 0.012), "shotgun": (1.257, 0.030), "sniper": (1.28, 0.045), "pistol": (1.30, 0.020), "smg": (1.32, 0.016),
	"carbine": (1.34, 0.014), "marksman": (1.28, 0.030), "lmg": (1.30, 0.016), "magnum": (1.34, 0.026), "autoshot": (1.28, 0.018), "raygun": (1.30, 0.020),
	"bullpup": (1.34, 0.016), "battle": (1.28, 0.016), "pdw": (1.34, 0.016), "double": (1.26, 0.030), "mpistol": (1.30, 0.020), "cannon": (1.32, 0.024),
	"coil": (1.30, 0.020), "cryo": (1.30, 0.020), "tide": (1.30, 0.020)} # scale, bore height in the game (1.33.0: the three wonder weapons, on the ray gun's grip)
WANT = [a for a in args[1:] if a in GUNS] or list(GUNS)
K = 0.001
MATS = {}


# ------------------------------------------------------------------ materials

def mat(key):
	if key in MATS:
		return MATS[key]
	m = bpy.data.materials.new(key)
	m.use_nodes = True
	nt = m.node_tree
	N, L = nt.nodes, nt.links
	b = next(n for n in N if n.type == "BSDF_PRINCIPLED")

	def node(t, **kw):
		n = N.new("ShaderNode" + t)
		for k, v in kw.items():
			if k in n.inputs:
				n.inputs[k].default_value = v
			else:
				setattr(n, k, v)
		return n

	def noise(scale, stretch=(1, 1, 1), detail=6.0, rough=0.55):
		tc = node("TexCoord")
		mp = node("Mapping")
		mp.inputs["Scale"].default_value = stretch
		L.new(tc.outputs["Object"], mp.inputs["Vector"])
		n = node("TexNoise", Scale=scale, Detail=detail, Roughness=rough)
		L.new(mp.outputs["Vector"], n.inputs["Vector"])
		return n

	def ramp(src, stops):
		r = node("ValToRGB")
		e = r.color_ramp.elements
		while len(e) < len(stops):
			e.new(0.5)
		for i, (p, c) in enumerate(stops):
			e[i].position = p
			e[i].color = (*c, 1) if len(c) == 3 else c
		L.new(src, r.inputs[0])
		return r

	def mix(f, a, c, kind="MIX"):
		x = node("MixRGB", blend_type=kind)
		for s, v in (("Fac", f), ("Color1", a), ("Color2", c)):
			if isinstance(v, (int, float)):
				x.inputs[s].default_value = v
			elif isinstance(v, tuple):
				x.inputs[s].default_value = (*v, 1)
			else:
				L.new(v, x.inputs[s])
		return x.outputs[0]

	def edges(radius, lo=0.02, hi=0.20):
		"""1 on worn edges, 0 on flat faces."""
		bv = node("Bevel", samples=8)
		bv.inputs["Radius"].default_value = radius * K
		g = node("NewGeometry")
		d = node("VectorMath", operation="DOT_PRODUCT")
		L.new(bv.outputs[0], d.inputs[0])
		L.new(g.outputs["Normal"], d.inputs[1])
		i = node("Math", operation="SUBTRACT")
		i.inputs[0].default_value = 1.0
		L.new(d.outputs["Value"], i.inputs[1])
		return ramp(i.outputs[0], [(lo, (0, 0, 0)), (hi, (1, 1, 1))]).outputs[0]

	def bump(src, strength, dist=0.4):
		u = node("Bump")
		u.inputs["Strength"].default_value = strength
		u.inputs["Distance"].default_value = dist * K
		L.new(src, u.inputs["Height"])
		L.new(u.outputs[0], b.inputs["Normal"])

	def paint(col, dirt=0.65, dist=7.0):
		"""Base colour, darker down in the creases."""
		ao = node("AmbientOcclusion", samples=8)
		ao.inputs["Distance"].default_value = dist * K
		k = ramp(ao.outputs["AO"], [(0.25, (1 - dirt,) * 3), (0.85, (1, 1, 1))]).outputs[0]
		L.new(mix(1.0, col, k, "MULTIPLY"), b.inputs["Base Color"])

	def steel(dark, worn, metallic, rough, wear=0.55):
		big = noise(26, (1, 0.6, 1))
		fine = noise(420, (1, 0.12, 1), 3)
		col = mix(ramp(big.outputs[0], [(0.35, (0, 0, 0)), (0.7, (1, 1, 1))]).outputs[0], dark, tuple(min(1, c * 1.5) for c in dark))
		e = mix(0.45, edges(1.6), noise(60).outputs[0], "MULTIPLY")
		e = mix(wear, (0, 0, 0), e)
		paint(mix(e, col, worn))
		b.inputs["Metallic"].default_value = metallic
		r = ramp(fine.outputs[0], [(0.3, (rough - 0.07,) * 3), (0.7, (rough + 0.07,) * 3)])
		L.new(r.outputs[0], b.inputs["Roughness"])

	def wood(dark, mid, light, gloss, check=None):
		grain = noise(34, (2.6, 0.16, 2.6), 9, 0.62)
		band = noise(9, (3.2, 0.22, 3.2), 3)
		pores = noise(520, (1.6, 0.035, 1.6), 2)
		c = ramp(grain.outputs[0], [(0.30, dark), (0.50, mid), (0.72, light)]).outputs[0]
		c = mix(0.35, c, ramp(band.outputs[0], [(0.35, tuple(v * 0.55 for v in mid)), (0.65, (1, 1, 1))]).outputs[0], "MULTIPLY")
		c = mix(0.30, c, ramp(pores.outputs[0], [(0.40, (0.25, 0.2, 0.18)), (0.52, (1, 1, 1))]).outputs[0], "MULTIPLY")
		b.inputs["Roughness"].default_value = gloss
		if not check:
			paint(c)
			bump(pores.outputs[0], 0.10)
			return
		# cut checkering where the hand goes: (y, z, half length, half height, tilt in degrees)
		tc = node("TexCoord")
		sep = node("SeparateXYZ")
		L.new(tc.outputs["Object"], sep.inputs[0])

		def math2(op, p, q=0.0, w=0.0):
			n = node("Math", operation=op)
			for i, v in enumerate((p, q, w)):
				if isinstance(v, (int, float)):
					n.inputs[i].default_value = v
				else:
					L.new(v, n.inputs[i])
			return n.outputs[0]
		y0, z0, hl, hh, tilt = check
		ca, sa = math.cos(math.radians(tilt)), math.sin(math.radians(tilt))
		dy, dz = math2("SUBTRACT", sep.outputs["Y"], y0 * K), math2("SUBTRACT", sep.outputs["Z"], z0 * K)
		u = math2("ADD", math2("MULTIPLY", dy, ca), math2("MULTIPLY", dz, sa))
		v = math2("SUBTRACT", math2("MULTIPLY", dz, ca), math2("MULTIPLY", dy, sa))
		# a pointed panel: |u|/hl + a little of |v| stays under 1
		au, av = math2("DIVIDE", math2("ABSOLUTE", u), hl * K), math2("DIVIDE", math2("ABSOLUTE", v), hh * K)
		far = math2("MAXIMUM", av, math2("ADD", math2("MULTIPLY", av, 0.35), au))
		inside = math2("LESS_THAN", far, 1.0)
		rim = math2("MULTIPLY", inside, math2("GREATER_THAN", far, 0.93))

		def wave(sign):
			t = math2("ADD", math2("MULTIPLY", v, sign * 1.8), u)
			return math2("ABSOLUTE", math2("COSINE", math2("MULTIPLY", t, math.pi / (3.6 * K))))
		diamonds = math2("MINIMUM", wave(1), wave(-1))
		groove = ramp(diamonds, [(0.0, (0.30, 0.27, 0.25)), (0.45, (0.95, 0.95, 0.95))]).outputs[0]
		c = mix(inside, c, mix(1.0, c, groove, "MULTIPLY"))
		c = mix(rim, c, tuple(v * 0.35 for v in dark))
		paint(c)
		h = math2("ADD", math2("MULTIPLY", inside, math2("SUBTRACT", math2("MINIMUM", diamonds, 0.7), 0.7)), math2("MULTIPLY", rim, -0.5))
		bump(h, 0.7, 0.9)

	if key == "blued": # dark gun-blued steel
		steel((0.088, 0.092, 0.102), (0.46, 0.47, 0.49), 0.85, 0.36, 0.75)
	elif key == "black": # black-finished small parts
		steel((0.050, 0.051, 0.055), (0.30, 0.30, 0.31), 0.6, 0.44, 0.6)
	elif key == "magsteel":
		steel((0.100, 0.101, 0.106), (0.46, 0.46, 0.47), 0.8, 0.40, 0.75)
	elif key == "steel": # bare bright steel
		steel((0.34, 0.35, 0.37), (0.62, 0.63, 0.65), 1.0, 0.28, 0.5)
	elif key == "wood": # oiled reddish-brown gun wood
		wood((0.085, 0.024, 0.008), (0.235, 0.078, 0.022), (0.40, 0.155, 0.045), 0.36)
	elif key == "walnut":
		wood((0.060, 0.026, 0.012), (0.170, 0.078, 0.032), (0.30, 0.150, 0.065), 0.38)
	elif key == "grip": # the AK's grip, checkered
		wood((0.085, 0.024, 0.008), (0.235, 0.078, 0.022), (0.40, 0.155, 0.045), 0.40, (-60.5, -93, 34, 12.5, 71))
	elif key == "pgrip": # the pistol's grip panels
		wood((0.060, 0.026, 0.012), (0.185, 0.082, 0.032), (0.32, 0.155, 0.065), 0.36, (-55, -75, 29, 14, 72))
	elif key == "poly": # moulded black plastic
		big = noise(16)
		c0 = (0.030, 0.031, 0.034)
		c = mix(ramp(big.outputs[0], [(0.35, (0, 0, 0)), (0.7, (1, 1, 1))]).outputs[0], c0, tuple(v * 1.3 for v in c0))
		c = mix(mix(0.35, (0, 0, 0), edges(1.6)), c, (0.16, 0.16, 0.17))
		paint(c, 0.5)
		b.inputs["Roughness"].default_value = 0.60
		bump(noise(900, detail=2).outputs[0], 0.2, 0.25)
	elif key == "rgrip": # the revolver's big walnut grips
		wood((0.060, 0.026, 0.012), (0.185, 0.082, 0.032), (0.32, 0.155, 0.065), 0.34, (-52, -78, 30, 13, 70))
	elif key == "park": # grey phosphated steel
		steel((0.135, 0.140, 0.142), (0.44, 0.45, 0.46), 0.75, 0.50, 0.65)
	elif key == "nickel": # polished
		steel((0.46, 0.47, 0.49), (0.70, 0.71, 0.73), 1.0, 0.20, 0.35)
	elif key == "copper":
		b.inputs["Base Color"].default_value = (0.62, 0.26, 0.13, 1)
		b.inputs["Metallic"].default_value = 1.0
		b.inputs["Roughness"].default_value = 0.30
	elif key in ("enamel_red", "enamel_cream", "green", "enamel_white", "enamel_blue", "verdigris"): # paint over metal, chipped at the edges
		c0 = {"enamel_red": (0.36, 0.018, 0.014), "enamel_cream": (0.70, 0.60, 0.40), "green": (0.070, 0.095, 0.045),
			"enamel_white": (0.74, 0.76, 0.78), "enamel_blue": (0.020, 0.075, 0.30), "verdigris": (0.13, 0.36, 0.30)}[key]
		big = noise(18)
		c = mix(ramp(big.outputs[0], [(0.35, (0, 0, 0)), (0.7, (1, 1, 1))]).outputs[0], c0, tuple(min(1, v * 1.25) for v in c0))
		chips = mix(0.8, edges(1.5), noise(70).outputs[0], "MULTIPLY")
		paint(mix(chips, c, (0.30, 0.28, 0.25)), 0.55)
		b.inputs["Roughness"].default_value = 0.24 if key not in ("green", "verdigris") else 0.52
	elif key in ("glow", "glow_blue", "glow_cyan", "glow_sea"): # lit from within
		n = noise(60, detail=4.0)
		lo, hi = {"glow": ((0.05, 0.42, 0.06), (0.35, 1.0, 0.22)), "glow_blue": ((0.06, 0.16, 0.85), (0.50, 0.70, 1.0)),
			"glow_cyan": ((0.10, 0.62, 0.85), (0.70, 1.0, 1.0)), "glow_sea": ((0.02, 0.36, 0.40), (0.30, 0.95, 0.82))}[key]
		g = ramp(n.outputs[0], [(0.35, lo), (0.65, hi)]).outputs[0]
		L.new(g, b.inputs["Base Color"])
		L.new(g, b.inputs["Emission Color"])
		b.inputs["Emission Strength"].default_value = 0.6
		b.inputs["Roughness"].default_value = 0.12
	elif key == "stock": # the shotgun's, checkered at the wrist
		wood((0.060, 0.026, 0.012), (0.170, 0.078, 0.032), (0.30, 0.150, 0.065), 0.38, (-99, -58, 27, 13, 47))
	elif key in ("olive", "olive_dark", "tan", "tan_dark"): # moulded plastic, very finely textured
		c0 = {"olive": (0.072, 0.086, 0.036), "olive_dark": (0.040, 0.048, 0.022), "tan": (0.250, 0.165, 0.085), "tan_dark": (0.150, 0.098, 0.050)}[key]
		big = noise(16)
		c = mix(ramp(big.outputs[0], [(0.35, (0, 0, 0)), (0.7, (1, 1, 1))]).outputs[0], c0, tuple(v * 1.22 for v in c0))
		c = mix(mix(0.35, (0, 0, 0), edges(1.8)), c, tuple(v * 2.1 for v in c0))
		paint(c, 0.5)
		b.inputs["Roughness"].default_value = 0.62
		bump(noise(900, detail=2).outputs[0], 0.18, 0.25)
	elif key == "rubber":
		b.inputs["Base Color"].default_value = (0.024, 0.024, 0.026, 1)
		b.inputs["Roughness"].default_value = 0.78
		bump(noise(700, detail=2).outputs[0], 0.15, 0.3)
	elif key == "scope": # matt black anodised
		c = mix(mix(0.4, (0, 0, 0), edges(1.2)), (0.028, 0.028, 0.031), (0.20, 0.20, 0.21))
		paint(c)
		b.inputs["Metallic"].default_value = 0.4
		b.inputs["Roughness"].default_value = 0.46
	elif key == "lens":
		b.inputs["Base Color"].default_value = (0.02, 0.07, 0.11, 1)
		b.inputs["Metallic"].default_value = 0.6
		b.inputs["Roughness"].default_value = 0.08
	elif key == "brass":
		b.inputs["Base Color"].default_value = (0.62, 0.40, 0.12, 1)
		b.inputs["Metallic"].default_value = 1.0
		b.inputs["Roughness"].default_value = 0.28
	elif key == "dark": # holes
		b.inputs["Base Color"].default_value = (0.004, 0.004, 0.004, 1)
		b.inputs["Roughness"].default_value = 0.9
	elif key == "white":
		b.inputs["Base Color"].default_value = (0.75, 0.75, 0.72, 1)
	elif key == "red":
		b.inputs["Base Color"].default_value = (0.5, 0.02, 0.015, 1)
	MATS[key] = m
	return m


# ------------------------------------------------------------------ shapes (millimetres)

def obj(name, V, F, m, bevel=0.0, seg=3, angle=32):
	me = bpy.data.meshes.new(name)
	me.from_pydata([tuple(c * K for c in v) for v in V], [], F)
	me.validate()
	ob = bpy.data.objects.new(name, me)
	bpy.context.scene.collection.objects.link(ob)
	import bmesh
	bm = bmesh.new()
	bm.from_mesh(me)
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
	bm.to_mesh(me)
	bm.free()
	if m:
		me.materials.append(mat(m))
	if bevel:
		md = ob.modifiers.new("bevel", "BEVEL")
		md.width = bevel * K
		md.segments = seg
		md.limit_method = "ANGLE"
		md.angle_limit = math.radians(28)
		md.harden_normals = False
	me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
	es = ob.modifiers.new("edges", "EDGE_SPLIT")
	es.split_angle = math.radians(angle)
	es.use_edge_sharp = False
	return ob


def rounded(pts, n=7):
	"""(y, z[, radius]) corners -> a polygon with those corners rounded."""
	out = []
	P = [np.array(p[:2], float) for p in pts]
	for i, p in enumerate(pts):
		r = p[2] if len(p) > 2 else 0
		a, c, d = P[i - 1], P[i], P[(i + 1) % len(P)]
		if not r:
			out.append(tuple(c))
			continue
		u, v = (a - c) / np.linalg.norm(a - c), (d - c) / np.linalg.norm(d - c)
		ang = math.acos(max(-1, min(1, float(u @ v))))
		if ang > 3.10:
			out.append(tuple(c))
			continue
		t = min(r / math.tan(ang / 2), 0.49 * np.linalg.norm(a - c), 0.49 * np.linalg.norm(d - c))
		rr = t * math.tan(ang / 2)
		m = (u + v) / np.linalg.norm(u + v)
		o = c + m * rr / math.sin(ang / 2)
		s, e = c + u * t - o, c + v * t - o
		a0, a1 = math.atan2(s[1], s[0]), math.atan2(e[1], e[0])
		da = (a1 - a0 + math.pi) % (2 * math.pi) - math.pi
		out += [tuple(o + rr * np.array((math.cos(a0 + da * k / n), math.sin(a0 + da * k / n)))) for k in range(n + 1)]
	return out


def plate(name, pts, w, m, bevel=0.8, x=0.0, seg=3):
	"""A side view (y, z[, corner radius]) cut out of a plate `w` thick, its middle at `x`."""
	p = rounded(pts)
	n = len(p)
	V = [(x - w / 2, *q) for q in p] + [(x + w / 2, *q) for q in p]
	F = [list(range(n)), list(range(2 * n - 1, n - 1, -1))] + [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)]
	return obj(name, V, F, m, bevel, seg)


def box(name, y0, y1, z0, z1, w, m, bevel=0.8, x=0.0):
	return plate(name, [(y0, z0), (y1, z0), (y1, z1), (y0, z1)], w, m, bevel, x)


def lathe(name, prof, m, z=0.0, x=0.0, n=64, axis="y", at=(0, 0, 0), angle=28):
	"""Turned part: [(along, radius), ...] round a line along y (or x / z through `at`)."""
	V, F = [], []
	for t, r in prof:
		for k in range(n):
			a = 2 * math.pi * k / n
			c, s = r * math.cos(a), r * math.sin(a)
			V.append((x + c, t, z + s) if axis == "y" else ((at[0] + t, at[1] + c, at[2] + s) if axis == "x" else (at[0] + c, at[1] + s, at[2] + t)))
	for i in range(len(prof) - 1):
		F += [[i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k] for k in range(n)]
	F += [list(range(n)), list(range(len(V) - n, len(V)))]
	return obj(name, V, F, m, 0, angle=angle)


def rod(name, a, b, r, m, n=32, r2=None):
	"""A round bar between two points."""
	a, b = Vector(a), Vector(b)
	d = (b - a).normalized()
	u = d.orthogonal().normalized()
	v = d.cross(u)
	V = []
	for c, rr in ((a, r), (b, r2 or r)):
		V += [tuple(c + (u * math.cos(2 * math.pi * k / n) + v * math.sin(2 * math.pi * k / n)) * rr) for k in range(n)]
	F = [[k, (k + 1) % n, n + (k + 1) % n, n + k] for k in range(n)] + [list(range(n)), list(range(n, 2 * n))]
	return obj(name, V, F, m, min(0.6, r * 0.25), 2)


def smooth(S, steps):
	"""Rows of numbers, given at a few places, run through smoothly (monotone cubic, so nothing overshoots)."""
	S = np.array(S, float)
	d = np.r_[0, np.cumsum(np.maximum(np.linalg.norm(np.diff(S[:, :2], axis=0), axis=1), 1e-6))]
	t = np.linspace(0, d[-1], steps)
	out = np.zeros((steps, S.shape[1]))
	h = np.diff(d)
	for c in range(S.shape[1]):
		y = S[:, c]
		dl = np.diff(y) / h
		m = np.zeros(len(y))
		m[0], m[-1] = dl[0], dl[-1]
		for i in range(1, len(y) - 1):
			if dl[i - 1] * dl[i] > 0:
				w1, w2 = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]
				m[i] = (w1 + w2) / (w1 / dl[i - 1] + w2 / dl[i])
		i = np.clip(np.searchsorted(d, t, "right") - 1, 0, len(h) - 1)
		u = (t - d[i]) / h[i]
		out[:, c] = (1 + 2 * u) * (1 - u) ** 2 * y[i] + u * (1 - u) ** 2 * h[i] * m[i] + u * u * (3 - 2 * u) * y[i + 1] + u * u * (u - 1) * h[i] * m[i + 1]
	return out


def loft(name, secs, m, steps=90, n=72, upright=False, round_end=0.0, warp=None):
	"""A shaped part along a path: rows of (y, z, half width, half depth, squareness 2..10)."""
	R = smooth(secs, steps)
	T = np.gradient(R[:, :2], axis=0)
	T /= np.linalg.norm(T, axis=1)[:, None]
	V, F = [], []
	for i, (y, z, hw, hd, e) in enumerate(R):
		if round_end:
			s = min(i, steps - 1 - i) / (steps - 1) * np.linalg.norm(R[-1, :2] - R[0, :2])
			if s < round_end:
				g = math.sqrt(max(0.0, 1 - (1 - s / round_end) ** 2))
				hw, hd = hw - round_end * (1 - g), hd - round_end * (1 - g)
		nx = (0.0, 1.0) if upright else (-T[i, 1], T[i, 0]) # in the (y, z) plane, square to the path
		if not upright and nx[1] < 0 and abs(nx[1]) > 0.5:
			nx = (-nx[0], -nx[1])
		for k in range(n):
			a = 2 * math.pi * k / n
			c, s = math.cos(a), math.sin(a)
			px = hw * math.copysign(abs(c) ** (2 / e), c)
			pd = hd * math.copysign(abs(s) ** (2 / e), s)
			if warp:
				px, pd = warp(i / (steps - 1), px, pd, hw, hd)
			V.append((px, y + nx[0] * pd, z + nx[1] * pd))
	for i in range(steps - 1):
		F += [[i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k] for k in range(n)]
	F += [list(range(n)), list(range(len(V) - n, len(V)))]
	return obj(name, V, F, m, 0.0, angle=40)


def cut(ob, *tools):
	"""Take shapes away from a part (before its bevel, so the new edges are rounded too)."""
	for t in tools:
		t.hide_render = True
		t.display_type = "WIRE"
		t.name = "_cut_" + t.name
		for md in list(t.modifiers):
			t.modifiers.remove(md)
		b = ob.modifiers.new("cut", "BOOLEAN")
		b.object = t
		b.solver = "EXACT"
		ob.modifiers.move(len(ob.modifiers) - 1, 0)
	return ob


def dome(name, at, r, m, side=1, flat=0.45):
	"""A rivet or pin head on a side of the gun."""
	p = [(0, r), (r * flat * 0.55, r * 0.92), (r * flat * 0.9, r * 0.6), (r * flat, r * 0.02)]
	return lathe(name, [(side * t, q) for t, q in p], m, axis="x", at=at, n=28)


def screw(name, at, r, m, side=1):
	h = lathe(name, [(0, r), (side * 0.9, r), (side * 1.3, r - 0.4)], m, axis="x", at=at, n=32)
	box(name + "_slot", at[1] - r * 0.8, at[1] + r * 0.8, at[2] - 0.5, at[2] + 0.5, 0.5, "dark", 0, at[0] + side * 1.25)
	return h


# ------------------------------------------------------------------ the AK-47 (AKM pattern)

def ak47():
	# receiver: pressed steel box with the magazine well, ejection port and rounded dust cover
	rec = plate("Receiver", [(-88, -44, 3), (112, -44, 2), (160, -40, 3), (160, 6), (112, 8), (-88, 8, 2)], 33, "blued", 1.2)
	cut(rec, box("well", 27, 94, -60, -30, 24, None, 0), box("port", 22, 96, -8, 12, 14, None, 0, 14))
	box("Receiver_rail_r", -84, 108, 3.5, 8.5, 35.5, "blued", 0.8)
	cover = loft("Receiver_cover", [(-84, 9, 15.5, 20, 3.0), (-70, 9, 16.2, 23.5, 2.7), (60, 9, 16.2, 24, 2.7), (106, 9, 16.0, 24, 2.7)], "blued", 60, upright=True)
	cut(cover, box("below", -200, 200, -60, 7, 80, None, 0), box("port2", 24, 98, 4, 23, 16, None, 0, 15))
	for y in (-52, -30, -8, 14): # pressed ribs across the cover
		loft("Receiver_rib%d" % y, [(y - 2.4, 9, 15.6, 23.2, 2.7), (y - 0.8, 9, 17.0, 24.9, 2.7), (y + 0.8, 9, 17.0, 24.9, 2.7), (y + 2.4, 9, 15.6, 23.2, 2.7)], "blued", 8, upright=True)
	box("Receiver_coverknob", -92, -84, 14, 23, 11, "blued", 1.5)
	box("Receiver_dimple_r", 48, 74, -32, -14, 1.6, "blued", 0.7, 16.9) # over the magazine well
	box("Receiver_dimple_l", 48, 74, -32, -14, 1.6, "blued", 0.7, -16.9)
	for s in (1, -1):
		for i, (y, z) in enumerate([(124, -32), (146, -32), (124, -10), (146, -14), (-74, -32), (-62, -14), (-76, -8), (22, -36)]):
			dome("Receiver_rivet%d_%d" % (i, s), (s * 16.4, y, z), 3.3, "blued", s)
		for i, (y, z) in enumerate([(0, -24), (-30, -24), (14, -14)]):
			dome("Receiver_pin%d_%d" % (i, s), (s * 16.4, y, z), 2.5, "steel", s, 0.3)
	# bolt carrier in the port, charging handle
	box("Receiver_carrier", 22, 97, -2, 20, 22, "steel", 1.4, 3)
	box("Receiver_boltgap", 26, 60, 2, 12, 1, "dark", 0, 14.2)
	loft("Receiver_handle", [(88, 8, 4.2, 5.4, 3), (88.01, 8, 4.2, 5.4, 3)], "steel", 2)
	rod("Receiver_handle1", (12, 86, 9), (36, 89, 9), 4.4, "steel")
	lathe("Receiver_handle2", [(0, 2), (1.2, 4.6), (5, 5.4), (11, 5.2), (13, 3.4), (13.6, 1)], "steel", axis="x", at=(31, 89, 9))
	# fire selector: the long pressed lever on the right
	plate("Receiver_selector", [(-44, -16, 6), (-30, -22, 4), (20, -17, 3), (62, -6, 3), (66, 2, 3), (58, 3, 2), (18, -5, 4), (-30, -6, 6)], 2.4, "blued", 0.7, 18.2)
	lathe("Receiver_selector_pivot", [(0, 7.2), (2.6, 7.2), (3.4, 6.2)], "blued", axis="x", at=(17, -36, -14))
	box("Receiver_selector_tab", 48, 60, -3, 1, 7, "blued", 0.9, 22)
	# rear sight block with its ladder
	plate("Receiver_sightblock", [(106, 0), (172, 0), (172, 26, 3), (160, 36, 4), (126, 36, 3), (112, 33, 3), (106, 28)], 27, "blued", 1.6)
	plate("Receiver_leaf", [(112, 36), (170, 36, 2), (170, 41, 2), (124, 46, 3), (108, 49, 1), (108, 42)], 12, "blued", 0.8)
	notch = box("Receiver_notch", 106, 112, 40, 52, 17, "blued", 0.7)
	cut(notch, box("v", 100, 120, 48.4, 60, 2.6, None, 0))
	box("Receiver_slider", 138, 147, 37, 46.5, 20, "blued", 1.2)
	rod("Receiver_gaslever", (12, 167, 14), (20, 167, 14), 5, "blued")
	plate("Receiver_gaslever2", [(162, 9, 3), (182, 10, 2.5), (182, 16, 2.5), (162, 19, 3)], 2.6, "blued", 0.7, 16)
	# barrel, gas tube, handguards
	lathe("Barrel", [(150, 9.6), (205, 9.2), (330, 7.8), (497, 7.4), (508, 7.4)], "blued")
	rod("Barrel_rod", (0, 296, -14), (0, 500, -14), 2.6, "steel")
	lathe("Barrel_rodtip", [(498, 2.6), (499, 3.8), (507, 3.8), (508.5, 2.4)], "steel", z=-14)
	lathe("Barrel_gastube", [(168, 11), (180, 11.5), (300, 11.5), (302, 10.4), (334, 10.4)], "blued", z=24)

	def swell(t, px, pd, hw, hd):
		return px, pd
	low = loft("Wood_lower", [(171, -19, 18.5, 19, 3.6), (176, -19, 21.5, 20.5, 3.2), (200, -19.5, 25.0, 21.5, 2.7), (226, -19.5, 25.4, 21.5, 2.6), (262, -18, 22.5, 19.5, 2.8), (292, -17, 20.0, 18, 3.2), (297, -17, 19.2, 17, 3.4)], "wood", 110, upright=True)
	cut(low, box("top", 160, 310, 3.5, 40, 60, None, 0))
	for s in (1, -1): # finger grooves along the sides
		g = loft("groove%d" % s, [(188, -9, 2.6, 3.0, 2), (200, -8, 3.4, 4.0, 2), (262, -7, 3.2, 3.8, 2), (284, -7.5, 2.0, 2.4, 2)], None, 50, upright=True)
		for v in g.data.vertices:
			v.co.x += s * 24.2 * K
		cut(low, g)
	up = loft("Wood_upper", [(177, 24, 16.2, 15.5, 2.6), (181, 24, 17.8, 17.0, 2.5), (230, 24, 18.2, 17.6, 2.4), (288, 24, 17.2, 16.4, 2.5), (292, 24, 16.0, 15.0, 2.6)], "wood", 80, upright=True)
	cut(up, box("under", 160, 310, -20, 8.0, 60, None, 0))
	box("Barrel_shade", 172, 296, 2, 10, 21, "black", 0)
	for i, y in enumerate((206, 228, 250, 272)): # vents
		for s in (1, -1):
			v = loft("vent%d_%d" % (i, s), [(y - 7, 27, 3, 2.2, 2), (y - 4, 27, 3, 3.0, 2), (y + 4, 27, 3, 3.0, 2), (y + 7, 27, 3, 2.2, 2)], None, 16, upright=True)
			for q in v.data.vertices:
				q.co.x += s * 18 * K
			cut(up, v)
	plate("Barrel_retainer", [(296, -35, 6), (306, -33, 5), (306, 6, 3), (296, 7, 3)], 38, "blued", 1.6)
	plate("Barrel_gasring", [(290, 9, 3), (299, 9, 3), (299, 42, 5), (290, 42, 5)], 35, "blued", 1.6)
	# gas block
	plate("Barrel_gasblock", [(326, -10, 3), (352, -10, 3), (356, 8, 4), (374, 14, 4), (374, 22, 3), (352, 37, 5), (326, 37, 4)], 20, "blued", 2.2)
	lathe("Barrel_gasblock_r", [(324, 10.5), (326, 11.4), (358, 11.4), (360, 10.6)], "blued")
	rod("Barrel_sling", (-10, 338, -15), (-13, 338, -15), 6.5, "blued")
	# front sight: base, two ears round a post
	lathe("Barrel_frontring", [(446, 10), (447, 11.2), (490, 11.2), (491, 10)], "blued")
	tower = plate("Barrel_fronttower", [(450, 4), (488, 4), (484, 22, 5), (480, 34, 3), (456, 34, 3), (452, 18, 6)], 14, "blued", 1.6)
	cut(tower, lathe("th", [(-20, 5.2), (20, 5.2)], None, axis="x", at=(0, 468, 17)))
	ears = plate("Barrel_ears", [(457, 30), (479, 30), (478, 52, 5), (473, 60, 4), (463, 60, 4), (458, 52, 5)], 23, "blued", 1.4)
	cut(ears, box("gap", 440, 500, 36.5, 80, 13.5, None, 0))
	rod("Barrel_post", (0, 468, 32), (0, 468, 51), 1.5, "blued")
	lathe("Barrel_postbase", [(0, 4), (4, 4), (5, 3)], "blued", axis="z", at=(0, 468, 33))
	# slanted muzzle nut
	nut = lathe("Barrel_nut", [(503, 9.4), (504, 10.6), (532, 10.6), (533, 9.8)], "blued")
	cut(nut, plate("slant", [(512, 20), (540, 20), (540, -20), (527, -12)], 40, None, 0), lathe("bore", [(506, 4.6), (560, 4.6)], None))
	lathe("Barrel_bore", [(505, 4.4), (508, 4.4)], "dark")
	# trigger group
	guard = plate("Trigger_guard", [(-44, -43), (-42, -47, 2), (-30, -71, 9), (14, -74, 9), (26, -56, 4), (34, -44), (34, -41), (-44, -41)], 11, "blued", 0.9)
	cut(guard, plate("gh", [(-36, -46.2, 2), (-27, -68, 7), (12, -71, 7), (22, -55, 4), (27, -46.2, 2)], 30, None, 0))
	plate("Trigger_blade", [(-6, -40), (5, -40), (4, -48, 8), (7, -58, 6), (12, -65, 2), (9, -67, 1.5), (1, -59, 8), (-3, -49, 8)], 6.5, "steel", 1.2)
	plate("Receiver_magcatch", [(20, -44), (27, -44), (27, -60, 3), (23, -70, 2), (18, -70, 2), (20, -56, 3)], 11, "blued", 1.2)
	# curved steel magazine with its pressed ribs
	path = [(60, -30), (61, -58), (65.5, -94), (74.5, -130), (88, -165), (106, -198), (112, -207.5)]
	mag = [(y, z, 12.6, 31.5, 9) for y, z in path]
	loft("Mag_body", mag, "magsteel", 90, 96)
	R = smooth([(y, z, 1) for y, z in path], 60)
	T = np.gradient(R[:, :2], axis=0)
	T /= np.linalg.norm(T, axis=1)[:, None]
	for s in (1, -1):
		for i, o in enumerate((-22, -11, 0, 11, 22)):
			rows = [(R[k, 0] + T[k, 1] * o, R[k, 1] - T[k, 0] * o, 1.9, 2.5, 2.4) for k in range(10 if abs(o) < 20 else 12, 57, 3)]
			r = loft("Mag_rib%d_%d" % (i, s), rows, "magsteel", 60, 20, round_end=1.8)
			for v in r.data.vertices:
				v.co.x += s * 12.4 * K
	for k in (14, 57):
		y, z, t = R[k, 0], R[k, 1], T[k]
		loft("Mag_band%d" % k, [(y - t[0] * 3, z - t[1] * 3, 13.6, 32.4, 9), (y + t[0] * 3, z + t[1] * 3, 13.6, 32.4, 9)], "magsteel", 4, 96)
	y, z, t = R[-1, 0], R[-1, 1], T[-1]
	loft("Mag_floor", [(y, z, 14.2, 34, 8), (y + t[0] * 5, z + t[1] * 5, 14.2, 34, 8)], "magsteel", 4, 96)
	box("Mag_lug", 88, 94, -50, -40, 12, "magsteel", 1)
	# wooden pistol grip and stock
	loft("Grip", [(-39, -34, 12.4, 25, 4.0), (-43, -44, 12.6, 23.5, 3.4), (-48.5, -57, 12.9, 20, 2.8), (-58, -84, 13.6, 19, 2.6), (-69, -116, 14.4, 20, 2.6), (-76, -137, 14.8, 21.4, 2.8), (-78, -142, 14.0, 20.5, 3.0)], "grip", 110, round_end=2.5)
	loft("Stock", [(-84, -18, 14.5, 20.5, 4.4), (-96, -19, 15.2, 20.5, 3.8), (-126, -23, 16.2, 21.0, 2.9), (-165, -30, 17.2, 25.5, 2.6), (-230, -44, 18.6, 38, 2.6), (-300, -60, 19.8, 51.5, 2.7), (-348, -71, 20.2, 60.5, 2.8)], "wood", 130, upright=True)
	loft("Stock_plate", [(-346, -70.6, 20.8, 61.2, 2.9), (-351, -71.6, 20.8, 61.6, 2.9), (-353.5, -72, 19.0, 59.6, 2.9)], "blued", 14, upright=True)
	plate("Receiver_tang", [(-120, -6, 2), (-86, -2), (-86, 3.6), (-120, -0.6, 2)], 12, "blued", 0.8)
	rod("Stock_swivel", (-19, -292, -104), (-23, -292, -104), 5, "blued")


# ------------------------------------------------------------------ the pump shotgun

def shotgun():
	rec = plate("Receiver", [(-52, -36, 8), (-30, -43, 5), (150, -43, 3), (166, -40, 3), (166, 17, 4), (6, 18, 22), (-40, 6, 16), (-56, -10, 6)], 35, "blued", 5.0, seg=5)
	cut(rec, box("port", 62, 138, -9, 11.5, 20, None, 0, 16), box("load", 40, 128, -60, -30, 23, None, 0))
	box("Receiver_bolt", 60, 140, -11, 12.5, 25, "steel", 2, 0.5)
	box("Receiver_bolt_line", 98, 100, -9, 11, 1, "dark", 0, 13.2)
	plate("Receiver_extractor", [(112, 3, 1), (137, 3, 1), (137, 7, 1), (112, 8, 1)], 1.4, "blued", 0.4, 13.4)
	box("Receiver_lifter", 44, 124, -41, -38, 20, "steel", 1)
	for s in (1, -1):
		for i, (y, z) in enumerate([(-12, -31), (40, -31)]):
			dome("Receiver_pin%d_%d" % (i, s), (s * 17.4, y, z), 3.6, "steel", s, 0.22)
		lathe("Receiver_screw%d" % s, [(0, 4.2), (s * 0.7, 4.2), (s * 1.1, 3.6)], "blued", axis="x", at=(s * 17.4, 148, -28), n=32)
	lathe("Receiver_safety", [(-20.5, 3.6), (-20, 4.2), (20, 4.2), (20.5, 3.6)], "steel", axis="x", at=(0, -28, -38))
	for i in range(9): # matted top
		box("Receiver_mat%d" % i, 12, 160, 17.3, 18.4, 0.9, "blued", 0.2, (i - 4) * 1.9)
	# barrel with a raised rib and a brass bead
	lathe("Barrel", [(150, 14.5), (186, 14.5), (196, 12.8), (330, 11.4), (596, 11.0), (600, 10.6)], "blued")
	lathe("Barrel_bore", [(599, 9.0), (600.4, 9.0)], "dark")
	box("Barrel_rib", 168, 594, 14.6, 17.6, 8.6, "blued", 0.6)
	for i in range(13):
		box("Barrel_ribpost%d" % i, 172 + i * 34.4, 181 + i * 34.4, 9, 15.5, 5, "blued", 0.5)
	for i in range(5):
		box("Barrel_ribline%d" % i, 170, 592, 17.4, 18.0, 0.6, "blued", 0.15, (i - 2) * 1.6)
	lathe("Barrel_bead", [(0, 1.6), (1.5, 1.6), (2.2, 2.6), (4.0, 2.9), (5.6, 2.2), (6.2, 0.6)], "brass", axis="z", at=(0, 586, 17.4), n=28)
	# magazine tube under it, cap, the clamp that holds both
	lathe("Tube", [(150, 12.6), (560, 12.6)], "blued", z=-27)
	lathe("Tube_cap", [(548, 13.4), (549, 14.6), (580, 14.6), (584, 13.2), (586, 9), (587, 4)], "blued", z=-27, angle=24)
	for k in range(20): # knurled
		a = 2 * math.pi * k / 20
		rod("Tube_knurl%d" % k, (14.2 * math.cos(a), 552, -27 + 14.2 * math.sin(a)), (14.2 * math.cos(a), 576, -27 + 14.2 * math.sin(a)), 1.1, "blued", 10)
	plate("Barrel_clamp", [(520, -42, 8), (538, -42, 8), (538, 13, 8), (520, 13, 8)], 33, "blued", 5, seg=5)
	rod("Barrel_clampscrew", (14, 529, -13), (19, 529, -13), 4, "steel")
	rod("Tube_swivel", (0, 560, -42), (0, 560, -47), 3, "blued")
	# wooden pump fore-end with finger rings, its steel ends and action bars
	def rings(t, px, pd, hw, hd):
		y = 228 + t * 162
		g = 0.0
		if 244 < y < 374:
			g = 1.5 * max(0.0, math.cos(2 * math.pi * (y - 244) / 13)) ** 3
		k = 1 - g / 26.0
		return px * k, pd * k
	loft("Pump", [(228, -25, 20.5, 20.0, 2.8), (234, -25, 23.5, 22.0, 2.7), (262, -25.5, 25.2, 23.4, 2.6), (310, -26, 25.8, 24.2, 2.5), (356, -25.5, 25.2, 23.4, 2.6), (384, -25, 23.2, 21.8, 2.7), (390, -25, 20.5, 20.0, 2.8)], "walnut", 240, 80, upright=True, warp=rings)
	lathe("Pump_front", [(388, 14), (389, 18.6), (395, 18.6), (397, 16)], "blued", z=-26)
	lathe("Pump_back", [(221, 16), (223, 18.6), (229, 18.6), (230, 14)], "blued", z=-26)
	for s in (1, -1):
		box("Pump_bar%d" % s, 120, 230, -32, -21, 3, "steel", 0.8, s * 15.2)
	# trigger guard and trigger
	guard = plate("Trigger_guard", [(-60, -40), (-52, -47, 6), (-38, -72, 14), (14, -75, 14), (30, -58, 7), (48, -44, 4), (48, -40)], 13, "blued", 1.6)
	cut(guard, plate("gh", [(-40, -47, 4), (-30, -67, 10), (10, -70, 10), (23, -56, 6), (28, -47, 3)], 30, None, 0))
	plate("Trigger_blade", [(-6, -42), (6, -42), (5, -50, 8), (8, -59, 6), (12, -66, 2), (9, -68, 1.5), (1, -60, 8), (-3, -50, 8)], 7, "steel", 1.4)
	# walnut stock: slim wrist, half pistol grip, recoil pad
	top = [(-46, 3.5), (-62, 0), (-84, -9), (-110, -19), (-134, -24.5), (-170, -27.5), (-230, -31), (-300, -34.5), (-372, -37)]
	low = [(-46, -39.5), (-62, -43.5), (-76, -52), (-88, -69), (-99, -86), (-112, -95), (-126, -97), (-142, -94), (-165, -92.5), (-205, -100), (-290, -126), (-372, -153)]
	wide = [(-46, 15.6), (-62, 16.2), (-84, 16.0), (-110, 16.6), (-140, 17.8), (-180, 19.4), (-230, 21.0), (-300, 22.6), (-372, 23.2)]
	ys = np.linspace(-46, -372, 90)

	def curve(c):
		q = smooth(c, 400)
		return np.interp(ys, q[::-1, 0], q[::-1, 1])
	t, l, w = curve(top), curve(low), curve(wide)
	loft("Stock", [(y, (a + b) / 2, h, (a - b) / 2, 2.35) for y, a, b, h in zip(ys, t, l, w)], "stock", 240, 96, upright=True)
	loft("Stock_spacer", [(-371, -95, 23.4, 58.8, 2.6), (-374, -95.5, 23.4, 59.0, 2.6)], "dark", 4, upright=True)
	loft("Stock_pad", [(-374, -95.5, 23.4, 59.0, 2.6), (-394, -99, 23.6, 60.0, 2.6), (-400, -100, 21.0, 57.0, 2.6)], "rubber", 30, upright=True)
	for i in range(3):
		loft("Stock_padline%d" % i, [(-380 - i * 5, -97, 23.9, 46, 3), (-382 - i * 5, -97, 23.9, 46, 3)], "dark", 3, upright=True)
	rod("Stock_swivel", (0, -318, -134), (0, -318, -141), 3.4, "blued")


# ------------------------------------------------------------------ the sniper rifle

def sniper():
	# one-piece olive stock
	loft("Stock_fore", [(566 - 190, -20, 17, 14, 3.4), (366, -20.5, 20, 17, 3.2), (330, -22, 22.0, 19.5, 3.2), (220, -23.5, 23.0, 21.5, 3.2), (120, -24.5, 23.6, 23.5, 3.2), (40, -25, 23.6, 24.0, 3.2), (-40, -25, 22.4, 24.0, 3.0), (-82, -27, 19.6, 22.5, 2.8)], "olive", 140, upright=True, round_end=3)
	for s in (1, -1): # long flutes down the fore-end
		g = loft("flute%d" % s, [(196, -17, 2.0, 3.0, 2), (210, -17, 4.0, 4.6, 2), (330, -16, 4.0, 4.4, 2), (346, -16, 2.0, 2.6, 2)], None, 40, upright=True)
		for v in g.data.vertices:
			v.co.x += s * 25.2 * K
		cut(bpy.data.objects["Stock_fore"], g)
	loft("Grip", [(-58, -22, 17.5, 33, 2.8), (-63, -34, 17.0, 30, 2.7), (-71, -52, 16.4, 24.5, 2.5), (-82, -78, 16.4, 22, 2.5), (-92, -106, 17.0, 22.5, 2.5), (-99, -126, 17.2, 24, 2.7), (-101, -132, 16.2, 23, 2.8)], "olive", 90, round_end=3)
	loft("Grip_tex", [(-76, -62, 16.7, 15, 3.6), (-84, -84, 17.2, 15.5, 3.4), (-92, -107, 17.8, 16.5, 3.4), (-95, -115, 17.9, 16.5, 3.6)], "olive_dark", 50, round_end=1.2)
	loft("Stock_wrist", [(-66, -25, 19.5, 22.5, 2.8), (-96, -29, 18.2, 19.5, 2.6), (-134, -35, 18.4, 19.5, 2.6), (-168, -40, 19.6, 22.5, 2.7), (-186, -43, 20.0, 27, 3.0), (-206, -46, 20.4, 29, 3.4)], "olive", 70, upright=True)
	butt = plate("Stock_butt", [(-172, -24, 14), (-196, -8, 12), (-398, -8, 4), (-398, -134, 6), (-330, -134, 14), (-262, -100, 22), (-210, -76, 26), (-172, -57, 14)], 42, "olive", 7, seg=6)
	cut(butt, plate("slot", [(-352, -58, 9), (-268, -58, 9), (-256, -72, 8), (-352, -88, 9)], 80, None, 0))
	plate("Stock_cheek", [(-208, -9, 3), (-212, 11, 8), (-354, 11, 8), (-358, -9, 3)], 37, "olive_dark", 5, seg=6)
	for s in (1, -1):
		lathe("Stock_knob%d" % s, [(s * 20, 7.5), (s * 24, 7.5), (s * 25.4, 6.4)], "black", axis="x", at=(0, -232, -28), n=40)
		lathe("Stock_knobb%d" % s, [(s * 20, 7.5), (s * 24, 7.5), (s * 25.4, 6.4)], "black", axis="x", at=(0, -330, -28), n=40)
		lathe("Stock_cup%d" % s, [(s * 22.8, 6), (s * 23.8, 6), (s * 24.2, 5.2)], "black", axis="x", at=(0, 24, -30), n=40)
		lathe("Stock_cup2%d" % s, [(s * 22.6, 6), (s * 23.6, 6), (s * 24.0, 5.2)], "black", axis="x", at=(0, 150, -30), n=40)
	plate("Stock_spacer", [(-397, -8, 4), (-403, -8, 4), (-403, -135, 6), (-397, -135, 6)], 41, "black", 5, seg=5)
	plate("Stock_pad", [(-402, -5, 6), (-417, -5, 8), (-419, -70, 60), (-415, -139, 8), (-402, -139, 6)], 43, "rubber", 6, seg=6)
	# round steel action, ejection port, recoil lug, rail
	act = lathe("Receiver", [(-84, 12), (-82, 15.5), (-60, 17.2), (132, 17.2), (134, 16.4)], "blued", z=0)
	cut(act, box("port", 22, 96, -7, 12.5, 24, None, 0, 14))
	box("Receiver_lug", 128, 134, -18, 18.5, 33, "blued", 1.6)
	lathe("Receiver_boltbody", [(-60, 10.2), (120, 10.2)], "steel")
	plate("Receiver_shroud", [(-112, -8, 5), (-78, -14, 4), (-78, 14, 4), (-106, 11, 7)], 24, "black", 6, seg=5)
	rail = box("Receiver_rail", -62, 130, 16, 27, 21, "black", 1.2)
	cut(rail, *[box("rs%d" % i, -56 + i * 13.4, -50 + i * 13.4, 22.6, 40, 60, None, 0) for i in range(14)])
	# bolt handle, swept back, round knob
	rod("Bolt_root", (13, -18, 0), (21, -20, -3), 6.2, "steel")
	rod("Bolt_arm", (18, -19, -2), (46, -32, -20), 4.2, "steel", r2=3.8)
	lathe("Bolt_collar", [(0, 4.6), (2.5, 4.6)], "steel", axis="x", at=(45, -32.5, -20.5))
	o = lathe("Bolt_knob", [(10.2 * math.cos(math.pi * (1 - i / 22)), max(0.2, 10.2 * math.sin(math.pi * i / 22))) for i in range(23)], "black", axis="x", at=(52, -36, -25), angle=60)
	# heavy barrel with flutes, muzzle brake
	brl = lathe("Barrel", [(130, 15.6), (170, 15.2), (230, 12.6), (600, 11.2), (606, 11.2)], "blued")
	for k in range(6):
		a = math.pi / 6 + k * math.pi / 3
		cut(brl, rod("fl%d" % k, (13.2 * math.cos(a), 285, 13.2 * math.sin(a)), (12.6 * math.cos(a), 560, 12.6 * math.sin(a)), 2.9, None, 16))
	brake = lathe("Barrel_brake", [(602, 12.2), (604, 14.2), (612, 15.6), (668, 15.6), (672, 14.4), (673, 12)], "black")
	cut(brake, *[plate("bp%d" % i, [(620 + i * 16, -7, 2.5), (628 + i * 16, -7, 2.5), (630 + i * 16, 7, 2.5), (622 + i * 16, 7, 2.5)], 60, None, 0) for i in range(3)], lathe("bb", [(606, 6), (700, 6)], None))
	lathe("Barrel_bore", [(606, 5.9), (607, 5.9)], "dark")
	# trigger, guard, magazine
	guard = plate("Trigger_guard", [(-52, -44), (-46, -50, 3), (-34, -74, 12), (14, -77, 12), (26, -60, 5), (32, -50, 3), (36, -44)], 13, "black", 1.4)
	cut(guard, plate("gh", [(-40, -50, 2), (-30, -70, 9), (11, -73, 9), (21, -59, 5), (24, -50, 2)], 30, None, 0))
	plate("Trigger_blade", [(-5, -44), (5, -44), (4, -51, 8), (7, -60, 6), (11, -67, 2), (8, -69, 1.5), (0, -61, 8), (-3, -51, 8)], 7, "steel", 1.4)
	plate("Clip", [(38, -44), (112, -44), (112, -84, 4), (40, -90, 4)], 27, "black", 2.2)
	for s in (1, -1):
		for i in range(3):
			plate("Clip_rib%d_%d" % (i, s), [(50 + i * 20, -52, 2), (56 + i * 20, -52, 2), (56 + i * 20, -82, 2), (50 + i * 20, -82, 2)], 1.6, "black", 0.5, s * 13.8)
	plate("Clip_floor", [(36, -83.5, 2), (115, -78, 2), (115, -86, 3), (37, -93, 3)], 30, "black", 1.6)
	# the scope on two rings
	Z = 62
	lathe("Scope", [(-168, 17.5), (-166, 21), (-150, 21.6), (-128, 21.6), (-120, 19.8), (-112, 15.4), (-100, 15.2), (112, 15.2), (124, 17.6), (162, 27.0), (170, 28.2), (232, 28.2), (235, 27.2), (236, 25.6)], "scope", z=Z, angle=20)
	for i in range(26): # zoom ring
		a = 2 * math.pi * i / 26
		rod("Scope_zoom%d" % i, (21.4 * math.cos(a), -147, Z + 21.4 * math.sin(a)), (21.4 * math.cos(a), -131, Z + 21.4 * math.sin(a)), 1.2, "scope", 10)
	lathe("Scope_eye", [(-172, 16), (-171, 21.5), (-160, 22.4), (-156, 22.0), (-154, 20)], "rubber", z=Z)
	lathe("Scope_glass0", [(-172.4, 15.6), (-171.6, 15.6)], "lens", z=Z)
	lathe("Scope_glass1", [(235.2, 25), (236.4, 25)], "lens", z=Z)
	lathe("Scope_saddle", [(-20, 15.4), (-16, 18.6), (28, 18.6), (32, 15.4)], "scope", z=Z)

	def turret(nm, axis, at):
		lathe("Scope_%s" % nm, [(15, 11.5), (19, 11.5), (20, 13.4), (33, 13.4), (34.4, 12.4), (35, 9)], "scope", axis=axis, at=at)
		for i in range(22):
			a = 2 * math.pi * i / 22
			c, s = 13.2 * math.cos(a), 13.2 * math.sin(a)
			p = (lambda t: (at[0] + t, at[1] + c, at[2] + s)) if axis == "x" else (lambda t: (at[0] + c, at[1] + s, at[2] + t))
			rod("Scope_%s_k%d" % (nm, i), p(24), p(32.5), 0.9, "scope", 8)
	turret("top", "z", (0, 6, Z))
	turret("side", "x", (0, 6, Z))
	for i, y in enumerate((-70, 76)):
		lathe("Scope_ring%d" % i, [(y - 11, 17.6), (y - 10, 18.8), (y + 10, 18.8), (y + 11, 17.6)], "black", z=Z)
		box("Scope_base%d" % i, y - 11, y + 11, 22, 52, 24, "black", 1.8)
		box("Scope_clamp%d" % i, y - 9, y + 9, 17, 30, 31, "black", 1.8)
		for s in (1, -1):
			box("Scope_ear%d_%d" % (i, s), y - 10.5, y + 10.5, Z - 5, Z + 5, 7, "black", 1.2, s * 19.6)
			for j in (-5.5, 5.5):
				lathe("Scope_bolt%d_%d_%d" % (i, s, j), [(0, 2.4), (2.2, 2.4), (2.6, 1.8)], "steel", axis="z", at=(s * 19.8, y + j, Z + 4.6), n=20)
		lathe("Scope_nut%d" % i, [(15, 5), (20, 5), (20.8, 4.2)], "steel", axis="x", at=(0, y, 23.5), n=6, angle=20)


# ------------------------------------------------------------------ the pistol: all steel, walnut grips (modes update)

def pistol():
	# slide: flat sides under a round top, the spring's tunnel under its front, grip grooves at the back
	sl = loft("Slide_body", [(-62, 2, 11.2, 10.4, 4.6), (-60, 2, 11.8, 11.2, 4.4), (124, 2, 11.8, 11.2, 4.4), (128, 2, 11.0, 10.4, 4.6)], "blued", 60, 96, upright=True)
	cut(sl, box("under", -80, 140, -30, -8.6, 60, None, 0), box("port", 18, 52, -1.5, 20, 16, None, 0, 10),
		lathe("bushing_hole", [(118, 9.2), (140, 9.2)], None), *[plate("sr%d_%d" % (i, s), [(y, -6.6), (y + 1.1, -6.6), (y + 2.9, 9.6), (y + 1.8, 9.6)], 1.7, None, 0, s * 12.0)
			for i, y in enumerate(np.arange(-57, -29, 2.5)) for s in (1, -1)])
	lobe = loft("Slide_tunnel", [(76, -14.5, 8.6, 8.2, 2.7), (79, -14.5, 9.6, 9.2, 2.6), (125, -14.5, 9.6, 9.2, 2.6), (128, -14.5, 8.8, 8.4, 2.6)], "blued", 30, 72, upright=True)
	lathe("Slide_plug", [(126, 6.6), (129.4, 6.6), (130.2, 5.6)], "steel", z=-14.5)
	lathe("Slide_plugrim", [(127, 7.4), (128.6, 7.4)], "dark", z=-14.5)
	lathe("Slide_bushing", [(120, 9.0), (130, 9.0), (131.4, 8.2)], "steel")
	plate("Slide_extractor", [(-56, 3, 1), (4, 3, 1), (4, 6.4, 1), (-56, 6.4, 1)], 1.2, "blued", 0.4, 11.9)
	plate("Slide_front", [(108, 12, 0.5), (122, 12, 0.5), (119.5, 17.6, 1), (115, 18.2, 1)], 3.4, "blued", 0.4)
	rs = plate("Slide_rear", [(-58, 11), (-40, 11), (-42, 15, 2), (-48, 19.4, 1), (-57, 19.4, 1)], 19, "blued", 0.9)
	cut(rs, box("notch", -70, -30, 15.6, 30, 3.6, None, 0))
	for s in (1, -1): # white dots
		lathe("Slide_dot%d" % s, [(-57.9, 1.1), (-57.2, 1.1)], "white", z=16.6, x=s * 5.4, n=20)
	lathe("Slide_dotf", [(110.6, 1.0), (112.4, 1.0)], "white", z=15.6, n=20)
	lathe("Slide_pin", [(-62.6, 3.2), (-61.2, 3.2)], "steel", z=3, n=28)
	# the barrel, seen in the port and at the front
	lathe("Barrel", [(-12, 7.6), (131.6, 7.6), (132.4, 6.8)], "steel")
	lathe("Barrel_hood", [(14, 9.3), (54, 9.3)], "steel", z=0.6)
	lathe("Barrel_bore", [(131, 5.7), (132.8, 5.7)], "dark")
	# frame with the grip, the tail over the hand
	fr = plate("Frame", [(-64, -8.4), (76, -8.4), (76, -22.6, 4), (-6, -23, 4), (-14, -36, 8), (-43, -121, 3), (-90, -121, 4), (-87, -101, 12), (-67, -44, 16), (-71, -29, 9), (-93, -19, 3.5), (-92.5, -13.5, 3), (-76, -11.5, 12), (-70, -8.4, 2)], 22.6, "blued", 2.6, seg=5)
	for s in (1, -1):
		plate("Grip_%d" % s, [(-21, -35, 5), (-40, -32, 8), (-62, -37, 8), (-70, -60, 30), (-87, -113, 4), (-46, -116, 4), (-28, -62, 40)], 6.6, "pgrip", 2.6, s * 13.6, seg=5)
		screw("Grip_screw%d" % s, (s * 16.8, -45, -42), 3.6, "steel", s)
		screw("Grip_screwb%d" % s, (s * 16.8, -68, -107), 3.6, "steel", s)
	# trigger group
	guard = plate("Trigger_guard", [(-14, -21), (-9, -32, 4), (-4, -49.5, 14), (39, -49.5, 20), (44, -21)], 10.5, "blued", 1.5)
	cut(guard, plate("gh", [(-5, -24.6, 2), (0, -45.2, 10), (34.6, -45.2, 16.5), (38.8, -24.6, 2)], 30, None, 0))
	tr = plate("Trigger_blade", [(0, -23), (9, -23), (8, -34, 8), (11, -43.6, 2), (6.5, -44.2, 2), (2.5, -34, 8)], 6.6, "steel", 1.2)
	# hammer, safety, slide stop, magazine catch
	hm = plate("Hammer", [(-60, -8), (-71, -10), (-76, 0, 5), (-88, 6.5, 2), (-86.4, 11, 2), (-75, 9.6, 5), (-62.6, 3.6, 3)], 7.4, "blued", 1.1)
	cut(hm, lathe("hh", [(-20, 2.5), (20, 2.5)], None, axis="x", at=(0, -72, 2.2)))
	plate("Frame_safety", [(-70, -12, 2), (-54, -12, 2), (-34, -15.4, 2), (-33, -19.4, 2), (-52, -20, 3), (-60, -23.6, 3), (-70, -21, 3)], 4.4, "blued", 1.0, -13.0)
	for i in range(5):
		box("Frame_safetyrib%d" % i, -49 + i * 3, -47.8 + i * 3, -19, -14.6, 1.2, "blued", 0.3, -15.4)
	plate("Frame_stop", [(-16, -11.4, 1.5), (26, -11, 2), (32, -15, 4), (26, -19.4, 4), (2, -17, 3), (-16, -18.6, 2)], 3.4, "blued", 0.9, -12.6)
	dome("Frame_stoppin", (11.2, 25, -15), 4.0, "steel", 1, 0.2)
	lathe("Frame_catch", [(0, 5.0), (-3.0, 5.0), (-3.8, 4.2)], "steel", axis="x", at=(-11, -19, -31), n=36)
	dome("Frame_pin", (11.2, -56, -17), 3.0, "steel", 1, 0.2)
	lathe("Frame_lanyard", [(-4, 2.4), (4, 2.4)], "steel", axis="x", at=(0, -89, -119), n=24)
	# magazine: its body stands in the grip, only the floor shows
	plate("Mag_body", [(-22, -30, 2), (-56, -30, 2), (-87, -121), (-48, -121)], 14.2, "magsteel", 1.0)
	plate("Mag_floor", [(-43.5, -120.6, 1), (-90.5, -120.6, 1), (-93, -127.4, 2), (-45.5, -128.4, 3)], 19, "magsteel", 1.6)


# ------------------------------------------------------------------ the submachine gun

def smg():
	# pressed steel receiver: a tube with flat flanks, its seams and end cap
	rec = loft("Receiver", [(-108, 8, 17.0, 23.0, 3.2), (-104, 8, 18.0, 24.4, 3.0), (126, 8, 18.0, 24.4, 3.0), (140, 10, 17.0, 22.0, 2.8), (150, 12, 16.4, 20.0, 2.6)], "blued", 90, 96, upright=True)
	cut(rec, box("port", 34, 84, -4, 14, 22, None, 0, 18))
	box("Receiver_bolt", 30, 88, -5, 15, 21, "steel", 1.6, 4)
	box("Receiver_boltline", 60, 61.6, -4, 14, 1, "dark", 0, 14.6)
	for s in (1, -1):
		plate("Receiver_flank%d" % s, [(-100, -8, 4), (112, -8, 4), (112, -13, 3), (-100, -13, 3)], 2.0, "blued", 0.8, s * 18.2)
		plate("Receiver_press%d" % s, [(-92, 14, 4), (14, 14, 4), (14, 20, 3), (-92, 20, 3)], 1.6, "blued", 0.7, s * 17.4)
		for i, (y, z) in enumerate([(-97, -2), (102, 2), (118, 14)]):
			dome("Receiver_rivet%d_%d" % (i, s), (s * 17.6, y, z), 2.8, "blued", s)
	for i in range(8): # claw rail ribs on the top
		box("Receiver_top%d" % i, -50 + i * 18, -42 + i * 18, 30.6, 34, 13, "blued", 0.9)
	# magazine well
	well = plate("Receiver_well", [(50, -10), (106, -10), (106, -34, 2), (102, -56, 3), (56, -52, 3), (50, -30, 4)], 29, "blued", 2.0)
	for s in (1, -1):
		plate("Receiver_wellrib%d" % s, [(60, -20, 3), (97, -20, 3), (95, -46, 3), (62, -43, 3)], 1.8, "blued", 0.8, s * 14.8)
	plate("Receiver_magcatch", [(42, -36, 2), (52, -36), (54, -58, 2), (46, -62, 3), (41, -50, 3)], 12, "blued", 1.4)
	# lower: polymer housing with the pistol grip
	plate("Lower", [(-106, -10), (52, -10), (52, -38, 3), (40, -44, 3), (-40, -44, 3), (-60, -36, 6), (-106, -30, 4)], 31, "poly", 3.0, seg=5)
	loft("Grip", [(-36, -36, 15.0, 27, 3.4), (-41, -50, 14.6, 23.5, 2.9), (-50, -74, 14.4, 20.5, 2.6), (-58, -100, 14.8, 20.5, 2.6), (-65, -126, 15.6, 23, 2.9), (-67, -132, 14.8, 22, 3.1)], "poly", 100, round_end=3)
	for s in (1, -1): # ribs where the fingers lie, thumb shelf
		for i in range(7):
			t = i / 6
			y, z = -46 - 15 * t, -62 - 52 * t
			loft("Grip_rib%d_%d" % (i, s), [(y - 14, z + 4, 0.9, 1.1, 2), (y - 4, z + 1, 1.5, 1.5, 2), (y + 8, z - 2.4, 1.5, 1.5, 2), (y + 15, z - 4.6, 0.9, 1.1, 2)], "poly", 14, 16)
			for v in bpy.data.objects["Grip_rib%d_%d" % (i, s)].data.vertices:
				v.co.x += s * 14.4 * K
		# fire selector with its marks
		lathe("Lower_pivot%d" % s, [(0, 7.0), (s * 2.6, 7.0), (s * 3.4, 6.0)], "poly", axis="x", at=(s * 15.4, -34, -24), n=40)
		plate("Lower_selector%d" % s, [(-38, -27, 3), (-30, -27, 3), (-8, -22.6, 2.4), (-8, -18.6, 2.4), (-32, -20, 4)], 3.2, "black", 0.9, s * 18.2)
		for i, (y, z, c) in enumerate([(-6, -14.6, "white"), (2, -21, "red"), (0, -29, "red")]):
			lathe("Lower_mark%d_%d" % (i, s), [(0, 1.5), (s * 0.5, 1.5)], c, axis="x", at=(s * 15.4, y, z), n=20)
		for i, (y, z) in enumerate([(-96, -22), (44, -30)]):
			dome("Lower_pin%d_%d" % (i, s), (s * 15.4, y, z), 3.6, "steel", s, 0.2)
	guard = plate("Trigger_guard", [(-30, -42), (-27, -48, 3), (-18, -74, 11), (18, -77, 13), (36, -58, 8), (42, -42)], 13, "poly", 2.0)
	cut(guard, plate("gh", [(-21, -46.6, 3), (-13, -69, 8), (16, -71.6, 10), (30, -56, 6), (34, -46.6, 3)], 30, None, 0))
	plate("Trigger_blade", [(-5, -42), (6, -42), (5, -50, 8), (8, -60, 6), (12, -67, 2), (9, -69, 1.5), (1, -61, 8), (-3, -50, 8)], 7, "steel", 1.3)
	# barrel, the cocking tube over it with the folded handle on the left, front sight in its ring
	lathe("Barrel", [(140, 10.4), (330, 9.2), (352, 8.6), (396, 8.6), (398, 7.8)], "blued")
	for y in (366, 384): # lugs
		for k in range(3):
			a = math.pi / 2 + k * math.tau / 3
			rod("Barrel_lug%d_%d" % (y, k), (9.4 * math.cos(a), y - 3, 9.4 * math.sin(a)), (9.4 * math.cos(a), y + 3, 9.4 * math.sin(a)), 2.6, "blued", 16)
	lathe("Barrel_bore", [(397, 5.0), (398.6, 5.0)], "dark")
	tube = lathe("Barrel_tube", [(138, 12.0), (141, 12.6), (344, 12.6), (347, 11.4), (349, 8)], "blued", z=27)
	cut(tube, plate("slot", [(196, 24, 3), (322, 24, 3), (322, 30, 3), (196, 30, 3)], 16, None, 0, -12))
	rod("Handle_arm", (-8, 306, 27), (-25, 308, 27), 4.2, "steel")
	lathe("Handle_knob", [(-10, 3.4), (-9, 5.4), (9, 6.2), (11, 4.6), (12, 1.6)], "black", axis="y", z=27, x=-27, n=40)
	for v in bpy.data.objects["Handle_knob"].data.vertices:
		v.co.y += 308 * K
	block = plate("Barrel_sightblock", [(330, -12, 4), (356, -12, 4), (356, 40, 4), (350, 46, 3), (336, 46, 3), (330, 40, 4)], 22, "blued", 2.4)
	ring = lathe("Barrel_hood", [(334, 11.4), (335, 12.6), (351, 12.6), (352, 11.4)], "blued", z=55)
	cut(ring, lathe("rh", [(300, 9.6), (380, 9.6)], None, z=55))
	plate("Barrel_post", [(341, 42), (345, 42), (344.4, 55.4), (341.6, 55.4)], 2.6, "blued", 0.3)
	# slim polymer handguard with finger grooves
	hg = loft("Guard", [(150, -8, 17.0, 20, 3.4), (154, -8, 20.0, 22.4, 3.0), (200, -9, 22.4, 23.6, 2.8), (262, -9, 22.6, 23.6, 2.8), (316, -7.5, 20.4, 21.6, 3.0), (326, -7, 19.0, 20, 3.2), (330, -7, 17.2, 18, 3.4)], "poly", 110, 96, upright=True)
	cut(hg, box("top", 140, 340, 12.5, 60, 60, None, 0))
	for s in (1, -1):
		for i in range(9):
			y = 176 + i * 16
			g = loft("g%d_%d" % (i, s), [(y - 4.4, -8, 1.6, 11, 2.4), (y, -8, 2.6, 13, 2.4), (y + 4.4, -8, 1.6, 11, 2.4)], None, 10, 24, upright=True)
			for v in g.data.vertices:
				v.co.x += s * 23.4 * K
			cut(hg, g)
	rod("Guard_pin", (-18, 322, -14), (18, 322, -14), 3.2, "steel")
	rod("Barrel_sling", (-12, 336, -4), (-16, 336, -4), 6.2, "blued")
	# drum rear sight
	plate("Receiver_rearbase", [(-94, 28), (-46, 28), (-52, 43, 5), (-88, 43, 5)], 24, "blued", 1.8)
	lathe("Receiver_drum", [(0, 10.6), (1, 12.0), (15, 12.0), (16, 10.6)], "blued", axis="z", at=(0, -70, 43), n=48)
	lathe("Receiver_drumscrew", [(0, 4.4), (1.6, 4.4), (2.2, 3.6)], "steel", axis="z", at=(0, -70, 59.5), n=28)
	cut(bpy.data.objects["Receiver_drum"], lathe("peep", [(-100, 2.4), (-40, 2.4)], None, z=55, n=24))
	for s in (1, -1):
		plate("Receiver_drumear%d" % s, [(-85, 36), (-55, 36), (-60, 56, 5), (-80, 56, 5)], 2.6, "blued", 0.9, s * 14.2)
	# fixed polymer stock
	plate("Stock_neck", [(-104, 26, 4), (-124, 26, 6), (-146, 12, 10), (-146, -36, 8), (-118, -36, 4), (-104, -30)], 33, "poly", 5, seg=5)
	butt = loft("Stock", [(-120, -5, 16.0, 29.0, 3.4), (-150, -9, 14.6, 26.0, 3.0), (-200, -18, 14.6, 31.0, 2.9), (-260, -31, 15.8, 45.0, 2.9), (-306, -41, 16.8, 57.0, 3.0), (-318, -43, 17.0, 60.0, 3.0)], "poly", 120, 88, upright=True)
	for s in (1, -1):
		g = loft("sg%d" % s, [(-160, -13, 1.6, 8, 2.6), (-176, -15, 3.2, 13, 2.6), (-262, -33, 3.4, 26, 2.6), (-282, -38, 1.6, 22, 2.6)], None, 40, 32, upright=True)
		for v in g.data.vertices:
			v.co.x += s * 16.6 * K
		cut(butt, g)
		dome("Stock_pin%d" % s, (s * 15.8, -112, -20), 4.0, "steel", s, 0.2)
	loft("Stock_pad", [(-317, -43, 17.6, 61, 3.0), (-328, -45, 17.8, 62, 3.0), (-334, -46, 15.6, 59, 3.0)], "rubber", 24, 88, upright=True)
	for i in range(4):
		loft("Stock_padline%d" % i, [(-320.5 - i * 2.8, -44, 18.2, 48, 3), (-321.6 - i * 2.8, -44, 18.2, 48, 3)], "dark", 3, upright=True)
	# curved magazine
	path = [(78, -24), (78.5, -60), (81, -98), (87, -136), (96, -172), (102, -192)]
	loft("Mag_body", [(y, z, 11.4, 18.6, 7) for y, z in path], "magsteel", 80, 80)
	R = smooth([(y, z, 1) for y, z in path], 60)
	T = np.gradient(R[:, :2], axis=0)
	T /= np.linalg.norm(T, axis=1)[:, None]
	for s in (1, -1):
		for i, o in enumerate((-9, 0, 9)):
			rows = [(R[k, 0] + T[k, 1] * o, R[k, 1] - T[k, 0] * o, 1.5, 2.0, 2.4) for k in range(14, 56, 3)]
			r = loft("Mag_rib%d_%d" % (i, s), rows, "magsteel", 50, 18, round_end=1.5)
			for v in r.data.vertices:
				v.co.x += s * 11.2 * K
	y, z, t = R[-1, 0], R[-1, 1], T[-1]
	loft("Mag_floor", [(y - t[0] * 2, z - t[1] * 2, 13.2, 21.4, 7), (y + t[0] * 6, z + t[1] * 6, 13.2, 21.4, 7)], "magsteel", 4, 80)


# ------------------------------------------------------------------ the guns of 1.31.0

def shift_x(ob, x):
	for v in ob.data.vertices:
		v.co.x += x * K
	return ob


def blade(name="Trigger_blade", z=-42, m="steel"):
	return plate(name, [(-5, z), (6, z), (5, z - 8, 8), (8, z - 18, 6), (12, z - 25, 2), (9, z - 27, 1.5), (1, z - 19, 8), (-3, z - 8, 8)], 7, m, 1.3)


def rail(name, y0, y1, z, m, w=21, step=10):
	box(name, y0, y1, z, z + 4.6, 15.6, m, 0.6)
	n = int((y1 - y0) // step)
	for i in range(n):
		y = y0 + (y1 - y0 - n * step) / 2 + i * step
		plate(name + "_t%d" % i, [(y + 0.6, z + 3.4), (y + 6.0, z + 3.4), (y + 6.0, z + 8.2, 0.8), (y + 0.6, z + 8.2, 0.8)], w, m, 0.8)


def cartridge(name, x, y, z, l=66, r=5.4):
	"""A bottle-necked round lying along the gun, its head at y."""
	p = [(0, r), (1.6, r), (1.8, r * 0.86), (3.2, r * 0.86), (3.6, r), (l * 0.66, r * 0.94), (l * 0.72, r * 0.62), (l * 0.80, r * 0.60)]
	lathe(name, [(y + t, q) for t, q in p], "brass", z=z, x=x, n=28)
	t = [(l * 0.79, r * 0.56), (l * 0.9, r * 0.44), (l * 0.97, r * 0.2), (l, 0.2)]
	lathe(name + "_tip", [(y + k, q) for k, q in t], "copper", z=z, x=x, n=28)


def grip_ribs(m, x, n=7, top=(-50, -62), run=(17, 54)):
	for s in (1, -1):
		for i in range(n):
			t = i / (n - 1)
			y, z = top[0] - run[0] * t, top[1] - run[1] * t
			shift_x(loft("Grip_rib%d_%d" % (i, s), [(y - 13, z + 4.6, 0.9, 1.0, 2), (y - 4, z + 1.4, 1.5, 1.5, 2), (y + 8, z - 2.8, 1.5, 1.5, 2), (y + 15, z - 5.4, 0.9, 1.0, 2)], m, 14, 16), s * x)


def curved_mag(path, hw, hd, ribs, rib_w, m, floor_m):
	loft("Mag_body", [(y, z, hw, hd, 8) for y, z in path], m, 80, 88)
	R = smooth([(y, z, 1) for y, z in path], 60)
	T = np.gradient(R[:, :2], axis=0)
	T /= np.linalg.norm(T, axis=1)[:, None]
	for s in (1, -1):
		for i, o in enumerate(ribs):
			rows = [(R[k, 0] + T[k, 1] * o, R[k, 1] - T[k, 0] * o, 1.3, rib_w, 2.4) for k in range(16, 57, 3)]
			shift_x(loft("Mag_rib%d_%d" % (i, s), rows, m, 50, 18, round_end=1.5), s * (hw - 0.2))
	y, z, t = R[-1, 0], R[-1, 1], T[-1]
	loft("Mag_floor", [(y - t[0] * 3, z - t[1] * 3, hw + 1.8, hd + 2.1, 8), (y + t[0] * 5, z + t[1] * 5, hw + 1.8, hd + 2.1, 8)], floor_m, 4, 88)


# ------------------------------------------------------------------ the carbine: black steel, sand-coloured furniture

def carbine():
	up = loft("Receiver", [(-62, 4, 12.8, 16.5, 2.7), (-58, 4, 14.0, 18.0, 2.6), (124, 4, 14.0, 18.0, 2.6), (129, 4, 13.2, 17.0, 2.7)], "black", 60, 96, upright=True)
	cut(up, box("port", 24, 88, -6, 13, 16, None, 0, 14))
	box("Receiver_carrier", 20, 92, -6, 14, 18, "steel", 1.4, 3)
	box("Receiver_carrierline", 56, 57.4, -5, 13, 1, "dark", 0, 12.4)
	plate("Receiver_cover", [(24, -8, 2), (88, -8, 2), (88, -21, 3), (24, -21, 3)], 2.4, "black", 0.8, 15.6)
	rod("Receiver_coverpin", (15, 20, -7.4), (15, 92, -7.4), 1.8, "steel", 18)
	plate("Receiver_deflector", [(6, -5, 2), (20, -5, 2), (19, 11, 3), (9, 8, 4)], 10, "black", 1.6, 16)
	rod("Receiver_assist", (13, -14, -1), (24, -36, 3), 6.6, "black")
	lathe("Receiver_assistcap", [(0, 7.6), (3.0, 7.6), (4.0, 6.4)], "black", axis="x", at=(22, -36, 3), n=36)
	plate("Receiver_flat", [(-60, 14), (126, 14), (126, 23, 2), (-60, 23, 2)], 19, "black", 1.4)
	rail("Rail", -58, 126, 22, "black")
	plate("Receiver_tee", [(-74, 12, 2), (-60, 12), (-60, 20), (-74, 20, 2)], 44, "black", 2.4) # the T of the charging handle
	box("Receiver_teelatch", -73, -62, 12.6, 19.4, 8, "steel", 1.2, -23)
	# lower half with the magazine well
	plate("Lower", [(-64, -11), (112, -11), (112, -24, 4), (104, -36, 4), (40, -40, 4), (-28, -42, 3), (-50, -40, 8), (-64, -26, 6)], 23, "black", 2.2, seg=4)
	well = plate("Lower_well", [(42, -14), (111, -14), (109, -58, 2), (43, -56, 2)], 29, "black", 2.4, seg=4)
	cut(well, box("wellhole", 47, 105, -90, -50, 23.5, None, 0))
	for s in (1, -1):
		plate("Lower_wellrim%d" % s, [(40.5, -52, 1.5), (110.5, -54, 1.5), (110, -59.5, 1.5), (41, -57.5, 1.5)], 3.4, "black", 1.0, s * 14.2)
		plate("Lower_wellpanel%d" % s, [(50, -22, 4), (102, -22, 4), (100, -46, 4), (51, -45, 4)], 1.6, "black", 0.7, s * 14.8)
		for i, (y, z) in enumerate([(102, -17), (-56, -19)]):
			lathe("Lower_takedown%d_%d" % (i, s), [(0, 5.0), (s * 1.8, 5.0), (s * 2.6, 4.0)], "steel", axis="x", at=(s * 11.4, y, z), n=32)
		for i, (y, z) in enumerate([(2, -24), (-24, -20)]):
			dome("Lower_pin%d_%d" % (i, s), (s * 11.4, y, z), 2.8, "steel", s, 0.25)
		lathe("Lower_pivot%d" % s, [(0, 6.4), (s * 2.0, 6.4), (s * 2.8, 5.6)], "black", axis="x", at=(s * 11.4, -42, -27), n=36)
		plate("Lower_selector%d" % s, [(-45, -30.5, 2), (-38, -30.5, 2), (-17, -27, 2), (-17, -23, 2), (-42, -23.6, 3)], 3, "black", 0.9, s * 14.8)
		for i, (y, z, c) in enumerate([(-10, -24, "white"), (-42, -37, "red")]):
			lathe("Lower_mark%d_%d" % (i, s), [(0, 1.4), (s * 0.5, 1.4)], c, axis="x", at=(s * 11.4, y, z), n=18)
	box("Lower_release", 30, 40, -31, -22, 5, "black", 1.6, 13) # magazine catch
	plate("Lower_fence", [(26, -18, 3), (44, -18, 3), (44, -35, 3), (26, -35, 3)], 3.4, "black", 1.0, 12.4)
	plate("Lower_boltcatch", [(34, -12, 2), (43, -12, 2), (43, -30, 2), (36, -36, 3), (31, -30, 3)], 4.4, "black", 1.2, -14)
	for i in range(4):
		box("Lower_boltcatchrib%d" % i, 35.5, 42, -17 - i * 2.4, -16 - i * 2.4, 1, "black", 0.3, -16.4)
	# trigger, guard and grip
	guard = plate("Trigger_guard", [(-30, -38), (-28, -62, 6), (-16, -72, 8), (30, -70, 10), (44, -54, 6), (44, -38)], 12, "black", 1.8)
	cut(guard, plate("gh", [(-22, -42, 3), (-21, -58, 6), (-12, -67, 6), (27, -65.4, 8), (39, -52, 5), (39, -42, 3)], 30, None, 0))
	blade(z=-40)
	loft("Grip", [(-40, -36, 14.6, 25, 3.2), (-44, -50, 14.2, 21.5, 2.8), (-53, -74, 14.2, 19.5, 2.5), (-63, -101, 14.6, 20.0, 2.5), (-72, -126, 15.2, 22, 2.8), (-74, -133, 14.4, 21, 3.1)], "tan", 110, round_end=3)
	grip_ribs("tan", 14.2, 8)
	# tube and sliding stock
	lathe("Stock_tube", [(-64, 14.6), (-238, 14.6), (-241, 13)], "black", z=3)
	nut = lathe("Stock_nut", [(-66, 17.4), (-78, 17.4), (-79, 16.4)], "black", z=3, n=72)
	cut(nut, *[rod("nt%d" % k, (math.cos(a) * 18.4, -90, 3 + math.sin(a) * 18.4), (math.cos(a) * 18.4, -60, 3 + math.sin(a) * 18.4), 2.0, None, 12) for k, a in enumerate(np.arange(8) * math.tau / 8)])
	plate("Stock_endplate", [(-66, 22, 5), (-62, 22), (-62, -24), (-66, -24, 5)], 27, "black", 1.0)
	st = plate("Stock", [(-146, 25, 8), (-150, -14, 10), (-196, -26, 18), (-252, -66, 18), (-294, -104, 5), (-322, -108, 5), (-326, 12, 8), (-314, 28, 10)], 36, "tan", 5.5, seg=6)
	cut(st, plate("sg", [(-244, -20, 8), (-298, -20, 8), (-298, -84, 8), (-282, -80, 10)], 60, None, 0))
	for s in (1, -1):
		shift_x(loft("Stock_bulge%d" % s, [(-156, 8, 9, 13, 2.8), (-170, 8, 11, 15, 2.8), (-290, 8, 11.5, 15.5, 2.8), (-312, 8, 10, 14, 2.8)], "tan", 40, 48, upright=True), s * 13)
		lathe("Stock_swivel%d" % s, [(0, 5.4), (s * 1.6, 5.4), (s * 2.2, 4.4)], "black", axis="x", at=(s * 24, -292, 8), n=32)
	plate("Stock_lever", [(-196, -24, 3), (-236, -50, 3), (-240, -45, 3), (-200, -17, 3)], 12, "tan_dark", 1.4)
	plate("Stock_pad", [(-322, -108, 4), (-326, 14, 6), (-338, 12, 6), (-334, -106, 6)], 38, "rubber", 3.2)
	for i in range(9):
		box("Stock_padline%d" % i, -340, -332, -96 + i * 12, -94 + i * 12, 34, "dark", 0.4)
	# round ribbed handguard in two halves, its rings
	lathe("Guard_ring", [(128, 18), (130, 22), (132, 26.5), (139, 26.5), (143, 23.5)], "black", n=72)
	loft("Guard", [(142, -1, 24.0, 25.0, 2.2), (146, -1, 26.4, 27.6, 2.2), (210, -1, 26.0, 27.2, 2.2), (300, -1, 23.6, 24.6, 2.2), (306, -1, 21.6, 22.6, 2.2)], "tan", 110, 96, upright=True)
	for i in range(13):
		y = 158 + i * 11
		r = 26.4 - i * 0.17
		loft("Guard_rib%d" % i, [(y - 3.4, -1, r - 0.6, r + 0.6, 2.2), (y - 1.2, -1, r + 1.1, r + 2.3, 2.2), (y + 1.2, -1, r + 1.1, r + 2.3, 2.2), (y + 3.4, -1, r - 0.6, r + 0.6, 2.2)], "tan", 10, 96, upright=True)
	for s in (1, -1):
		box("Guard_seam%d" % s, 143, 305, -1.5, -0.5, 1.2, "dark", 0, s * 27.0)
	for i in range(6):
		lathe("Guard_hole%d" % i, [(0, 4.0), (0.8, 4.0)], "dark", axis="z", at=(0, 168 + i * 22, 27.6 - i * 0.3), n=28)
	lathe("Guard_cap", [(304, 18), (306, 21.4), (310, 21.4), (311, 18)], "black", n=64)
	# barrel, front sight tower, flash hider
	lathe("Barrel", [(300, 9.4), (334, 9.4), (335, 8.2), (410, 8.2), (411, 9.0), (452, 9.0)], "black")
	tower = plate("Tower", [(316, -18, 3), (352, -18, 3), (352, 8, 2), (343, 40, 3), (340, 60, 2), (333, 60, 2), (322, 36, 4), (314, 10, 3)], 18, "black", 1.8)
	cut(tower, plate("th", [(325, 17, 2), (342, 17, 2), (338, 36, 2), (330, 34, 3)], 40, None, 0))
	lathe("Tower_front", [(314, 13), (354, 13)], "black", n=56)
	for s in (1, -1):
		plate("Tower_ear%d" % s, [(331, 56), (345, 56), (342, 74, 3), (335, 74, 3)], 2.8, "black", 0.8, s * 7.0)
	lathe("Tower_post", [(56, 1.5), (69, 1.5), (69.6, 1.1)], "black", axis="z", at=(0, 338.5, 0), n=20)
	rod("Barrel_sling", (-11, 330, -22), (11, 330, -22), 2.6, "steel", 20)
	box("Barrel_lug", 358, 378, -22, -8, 8, "black", 1.2)
	lathe("Barrel_hider", [(450, 9.6), (452, 11.0), (490, 11.2), (492, 10.0)], "black", n=64)
	for k in range(5):
		a = math.radians(-50 + 70 * k)
		rod("Barrel_slot%d" % k, (10.3 * math.cos(a), 461, 10.3 * math.sin(a)), (10.3 * math.cos(a), 484, 10.3 * math.sin(a)), 1.7, "dark", 14)
	lathe("Barrel_bore", [(491, 5.2), (492.8, 5.2)], "dark")
	# rear sight: a folding leaf with two ears and an open notch
	plate("Sight_base", [(-52, 30), (-24, 30), (-26, 39, 2), (-50, 39, 2)], 25, "black", 1.4)
	leaf = plate("Sight_leaf", [(-46, 38), (-36, 38), (-38, 70, 2), (-45, 70, 2)], 17, "black", 1.0)
	cut(leaf, box("notch", -70, -20, 63.4, 80, 5.4, None, 0))
	for s in (1, -1):
		plate("Sight_ear%d" % s, [(-50, 38), (-31, 38), (-35, 73, 5), (-46, 73, 5)], 2.6, "black", 0.8, s * 10.4)
		lathe("Sight_knob%d" % s, [(0, 5.0), (s * 4, 5.0), (s * 4.8, 4.2)], "black", axis="x", at=(s * 12, -41, 45), n=30)
	curved_mag([(76, -30), (76.5, -70), (79, -108), (85, -146), (94, -184), (98, -200)], 10.8, 29.5, (-18, -6, 6, 18), 2.2, "magsteel", "black")


# ------------------------------------------------------------------ the marksman rifle: walnut and grey steel, a box magazine

def marksman():
	st = loft("Stock", [(-344, -70, 17.0, 63, 3.2), (-330, -68, 19.0, 64, 3.0), (-260, -58, 18.6, 52, 2.8), (-180, -46, 17.6, 37, 2.6), (-120, -37, 17.0, 26.5, 2.4), (-84, -32, 17.6, 23.0, 2.5), (-50, -27, 20.6, 23.0, 2.9), (10, -24, 23.4, 23.0, 3.3), (140, -22, 23.8, 21.0, 3.3), (200, -19, 22.8, 19.0, 2.9), (330, -13, 21.0, 17.0, 2.6), (372, -11, 19.4, 15.4, 2.6)], "walnut", 170, 96, upright=True)
	cut(st, box("bed", -84, 400, -9, 60, 33, None, 0), box("wellcut", 44, 128, -80, 0, 27, None, 0))
	loft("Stock_hand", [(-58, -40, 15.6, 18, 2.6), (-70, -58, 15.8, 19.5, 2.4), (-84, -76, 15.2, 18.5, 2.4), (-92, -86, 13.0, 15.5, 2.5)], "walnut", 60, 72, round_end=4)
	loft("Stock_butt", [(-343, -70, 18.2, 64.6, 3.2), (-352, -71, 18.4, 65.6, 3.2), (-356, -72, 17.0, 64, 3.2)], "park", 16, 96, upright=True)
	plate("Stock_swivel", [(-262, -108, 2), (-236, -104, 2), (-240, -116, 5), (-258, -119, 5)], 4, "steel", 1.2)
	# receiver: milled steel with a rounded heel, open top, clip guide
	rec = plate("Receiver", [(-84, -12, 2), (128, -12, 2), (128, 11, 2), (-44, 11, 4), (-70, 9, 8), (-84, -2, 4)], 34, "park", 2.0, seg=4)
	cut(rec, box("top", 6, 92, -1, 30, 22, None, 0))
	loft("Receiver_bridge", [(-72, 4, 12, 9, 2.4), (-60, 6, 16, 14, 2.6), (-8, 6, 16.4, 15, 2.8), (4, 6, 16.4, 15, 2.8)], "park", 40, 72, upright=True)
	loft("Receiver_ring", [(92, 2, 16.0, 16.5, 2.5), (95, 2, 16.8, 17.5, 2.4), (126, 2, 16.8, 17.5, 2.4), (129, 2, 16, 16.5, 2.5)], "park", 24, 80, upright=True)
	lathe("Receiver_bolt", [(2, 9.6), (94, 9.6)], "steel", z=3)
	plate("Receiver_boltlug", [(58, 2, 3), (88, 2, 3), (88, 13, 3), (64, 13, 4)], 12, "steel", 1.6, 8)
	plate("Receiver_clip", [(-10, 16, 2), (5, 16, 2), (5, 27, 3), (-10, 25, 3)], 18, "park", 1.4)
	for s in (1, -1):
		box("Receiver_railside%d" % s, 4, 94, 4, 9.5, 3.2, "park", 0.8, s * 15.2)
		for i, (y, z) in enumerate([(-56, -4), (110, -4)]):
			dome("Receiver_pin%d_%d" % (i, s), (s * 17, y, z), 3.0, "steel", s, 0.3)
	# operating rod and its handle on the right
	plate("Handle_rod", [(76, -8, 2), (150, -8, 2), (150, 1, 2), (76, 1, 2)], 5, "steel", 1.2, 19.4)
	plate("Handle_hook", [(80, -2, 2), (98, -2, 2), (97, 12, 4), (83, 12, 4)], 9, "steel", 1.6, 20.6)
	rod("Handle_arm", (22, 89, 6), (38, 92, 6), 4.6, "steel")
	lathe("Handle_knob", [(0, 4.0), (1.4, 6.0), (6, 6.6), (12, 6.0), (14, 4.0), (14.8, 1)], "steel", axis="x", at=(34, 92, 6), n=40)
	rod("Barrel_oprod", (9, 140, -13), (6, 356, -15), 4.6, "park", 24)
	# rear sight: ears and an open notch, windage knobs
	plate("Sight_base", [(-64, 14), (-22, 14), (-26, 25, 4), (-60, 25, 4)], 27, "park", 1.8)
	leaf = plate("Sight_leaf", [(-48, 22), (-38, 22), (-39, 37, 2), (-47, 37, 2)], 13, "black", 1.0)
	cut(leaf, box("snotch", -80, 0, 31.6, 50, 4.6, None, 0))
	for s in (1, -1):
		plate("Sight_ear%d" % s, [(-58, 22), (-29, 22), (-33, 42, 7), (-54, 42, 7)], 3.2, "park", 0.9, s * 11)
		lathe("Sight_knob%d" % s, [(0, 8.4), (s * 7.5, 8.4), (s * 8.6, 7.4)], "black", axis="x", at=(s * 13.4, -44, 23), n=60)
	# barrel, slotted hand guard over it, gas block, front sight
	lathe("Barrel", [(124, 13.5), (150, 13.0), (200, 10.8), (400, 10.0), (470, 9.6), (548, 9.2)], "park")
	loft("Guard", [(134, 6, 17.0, 12.0, 2.4), (138, 6, 18.4, 13.8, 2.3), (330, 4, 16.6, 13.0, 2.3), (336, 4, 15.4, 11.8, 2.4)], "walnut", 60, 72, upright=True)
	for i in range(9):
		for s in (1, -1):
			shift_x(plate("Guard_slot%d_%d" % (i, s), [(154 + i * 19, 15.2 - i * 0.2), (166 + i * 19, 15.2 - i * 0.2), (166 + i * 19, 17.8 - i * 0.2), (154 + i * 19, 17.8 - i * 0.2)], 4.4, "dark", 0.5), s * 7.5)
	loft("Band", [(338, -6, 20.0, 20, 2.6), (340, -6, 21.0, 21, 2.5), (352, -6, 21.0, 21, 2.5), (354, -6, 20.0, 20, 2.6)], "park", 16, 72, upright=True)
	lathe("Gas_tube", [(352, 10.8), (354, 11.8), (430, 11.8), (432, 13.2), (446, 13.2), (448, 11.4)], "park", z=-19, n=56)
	lathe("Gas_plug", [(447, 8.4), (456, 8.4), (457, 7.4)], "steel", z=-19, n=6, angle=20)
	plate("Gas_block", [(408, -22, 2), (432, -22, 2), (432, 11, 4), (408, 11, 4)], 21, "park", 2.2)
	lathe("Gas_screw", [(0, 4.2), (2.0, 4.2), (2.8, 3.4)], "steel", axis="x", at=(10.4, 420, -14), n=28)
	lathe("Barrel_hider", [(524, 11.4), (528, 12.6), (548, 12.6), (550, 11.6), (616, 10.8), (620, 11.6), (626, 11.6), (628, 10.4)], "park", n=64)
	for k in range(5):
		a = math.radians(-54 + 72 * k)
		rod("Barrel_slot%d" % k, (10.4 * math.cos(a), 556, 10.4 * math.sin(a)), (10.0 * math.cos(a), 612, 10.0 * math.sin(a)), 1.7, "dark", 14)
	lathe("Barrel_bore", [(627, 5.6), (628.8, 5.6)], "dark")
	plate("Front_base", [(526, 8), (552, 8), (549, 22, 3), (530, 22, 3)], 12, "park", 1.4)
	plate("Front_post", [(537, 20), (541.5, 20), (541, 34.4), (537.5, 34.4)], 2.4, "black", 0.2)
	for s in (1, -1):
		plate("Front_ear%d" % s, [(531, 18), (548, 18), (545, 41, 4), (535, 41, 4)], 2.6, "park", 0.8, s * 7.4)
	plate("Barrel_lug", [(540, -24, 2), (566, -24, 2), (566, -8), (540, -8)], 7, "park", 1.2)
	# trigger housing
	plate("Trigger_floor", [(-58, -46, 2), (46, -46, 2), (46, -41), (-58, -41)], 24, "park", 1.4)
	guard = plate("Trigger_guard", [(-44, -44), (-36, -62, 8), (-20, -73, 12), (26, -73, 14), (42, -58, 8), (46, -44)], 12, "park", 1.6)
	cut(guard, plate("gh", [(-36, -47, 2), (-29, -60, 6), (-16, -68.6, 9), (23, -68.6, 11), (36, -56, 6), (40, -47, 2)], 30, None, 0))
	blade(z=-44)
	plate("Trigger_safety", [(34, -47, 2), (42, -47, 2), (43, -58, 3), (36, -58, 3)], 8, "steel", 1.2)
	plate("Receiver_catch", [(40, -42, 2), (48, -42, 2), (49, -60, 3), (43, -62, 3)], 13, "park", 1.4)
	# straight twenty-round box
	plate("Mag_body", [(50, -20), (123, -20), (125, -140, 3), (53, -134, 3)], 22, "magsteel", 1.6, seg=4)
	for s in (1, -1):
		for i, y in enumerate((66, 87, 108)):
			plate("Mag_rib%d_%d" % (i, s), [(y - 3, -50, 3), (y + 3, -50, 3), (y + 4.2, -128, 3), (y - 1.8, -128, 3)], 2.0, "magsteel", 0.9, s * 11.2)
	plate("Mag_floor", [(50.5, -133, 2), (127, -139, 2), (127, -146, 2), (51, -140, 2)], 25, "magsteel", 1.5)


# ------------------------------------------------------------------ the machine gun: a belt from a green box, carrying handle, bipod

def lmg():
	plate("Receiver", [(-108, -30, 4), (196, -30, 3), (196, 14, 4), (-100, 14, 6), (-108, 6, 5)], 38, "park", 2.2, seg=4)
	for s in (1, -1):
		plate("Receiver_flank%d" % s, [(-96, -8, 4), (186, -8, 4), (186, -13, 2), (-96, -13, 2)], 2.2, "park", 0.8, s * 19.4)
		for i, (y, z) in enumerate([(-92, -22), (-60, -22), (20, -22), (184, -22), (184, 4), (-92, 6), (150, -22), (-20, 6)]):
			dome("Receiver_rivet%d_%d" % (i, s), (s * 19, y, z), 3.4, "park", s)
	# hinged top cover with a rear sight on it
	loft("Cover", [(-84, 20, 16.0, 11, 3.6), (-80, 21, 18.6, 14, 3.4), (120, 21, 18.6, 14, 3.4), (150, 17, 17.6, 10, 3.4), (156, 15, 16, 7, 3.4)], "park", 80, 80, upright=True)
	for i in range(3):
		plate("Cover_rib%d" % i, [(-24 + i * 48, 33.6, 1), (12 + i * 48, 33.6, 1), (12 + i * 48, 36.4, 1), (-24 + i * 48, 36.4, 1)], 17, "park", 1.0)
	rod("Cover_hinge", (-21, 152, 14), (21, 152, 14), 5.0, "steel", 28)
	plate("Cover_latch", [(-96, 16, 2), (-82, 16, 2), (-80, 30, 3), (-93, 28, 4)], 24, "steel", 1.6)
	plate("Tray", [(54, 4, 2), (132, 4, 2), (132, 10, 2), (54, 10, 2)], 46, "park", 1.4, -10) # the belt goes in here
	# ejection opening on the right, cocking handle
	box("Receiver_port", 60, 118, -5, 6, 1.6, "dark", 0.4, 19)
	plate("Receiver_portlip", [(56, -9, 2), (122, -9, 2), (122, -5), (56, -5)], 4, "park", 0.8, 20)
	plate("Receiver_slot", [(-44, -3.6, 2), (50, -3.6, 2), (50, 3.6, 2), (-44, 3.6, 2)], 1.4, "dark", 0.3, 19)
	rod("Handle_arm", (17, 36, 0), (36, 39, 0), 4.8, "steel")
	lathe("Handle_knob", [(0, 4.4), (1.4, 6.6), (7, 7.2), (14, 6.6), (16, 4.4), (16.8, 1)], "black", axis="x", at=(31, 39, 0), n=40)
	# lower: trigger frame and grip
	plate("Lower", [(-96, -28), (50, -28), (48, -42, 4), (-30, -46, 4), (-60, -44, 6), (-96, -36, 5)], 27, "park", 2.2, seg=4)
	guard = plate("Trigger_guard", [(-30, -42), (-27, -60, 6), (-16, -75, 10), (28, -75, 12), (42, -58, 8), (46, -40)], 13, "park", 1.8)
	cut(guard, plate("gh", [(-22, -46, 3), (-20, -58, 5), (-11, -70, 8), (25, -70, 9), (36, -56, 6), (39, -46, 3)], 30, None, 0))
	blade(z=-43)
	loft("Grip", [(-38, -38, 15.6, 26, 3.2), (-43, -52, 15.0, 22.5, 2.8), (-52, -76, 15.0, 20.5, 2.5), (-62, -102, 15.4, 21, 2.5), (-70, -126, 16.0, 23, 2.8), (-72, -133, 15.0, 22, 3.1)], "poly", 110, round_end=3)
	grip_ribs("poly", 15.0)
	for s in (1, -1):
		lathe("Lower_safety%d" % s, [(0, 5.6), (s * 4.2, 5.6), (s * 5, 4.8)], "steel", axis="x", at=(s * 13, -14, -36), n=32)
	# stock: olive, with a strap across the shoulder
	plate("Stock_neck", [(-104, 10, 4), (-130, 12, 8), (-150, 8, 8), (-150, -30, 8), (-126, -34, 6), (-104, -28)], 32, "olive", 4.5, seg=5)
	st = loft("Stock", [(-128, -10, 15, 22, 3.4), (-160, -12, 15.5, 22, 3.2), (-220, -20, 17, 32, 3.0), (-290, -36, 18.6, 52, 3.0), (-334, -44, 19.4, 60, 3.0), (-342, -45, 19.0, 60, 3.0)], "olive", 120, 90, upright=True)
	for s in (1, -1):
		g = loft("sg%d" % s, [(-178, -14, 1.6, 8, 2.6), (-196, -17, 3.4, 12, 2.6), (-286, -38, 3.6, 26, 2.6), (-306, -42, 1.6, 22, 2.6)], None, 40, 32, upright=True)
		cut(st, shift_x(g, s * 18.4))
	loft("Stock_pad", [(-341, -45, 20.0, 61, 3.0), (-354, -47, 20.2, 62, 3.0), (-360, -48, 18, 59, 3.0)], "rubber", 24, 88, upright=True)
	plate("Stock_rest", [(-346, 14, 3), (-338, 14, 3), (-334, 22, 3), (-362, 24, 3), (-364, 17, 3)], 30, "park", 1.6)
	# handguard, barrel with cooling fins, heat shield, carrying handle
	hg = loft("Guard", [(196, -10, 21.0, 22, 3.2), (202, -10, 24.0, 25, 2.9), (280, -11, 24.6, 25.6, 2.8), (350, -10, 22.6, 23.4, 2.9), (358, -10, 20.6, 21.4, 3.1)], "olive", 90, 96, upright=True)
	for s in (1, -1):
		for i in range(7):
			y = 222 + i * 19
			g = loft("hgs%d_%d" % (i, s), [(y - 5, -10, 1.6, 12, 2.4), (y, -10, 2.8, 14, 2.4), (y + 5, -10, 1.6, 12, 2.4)], None, 10, 24, upright=True)
			cut(hg, shift_x(g, s * 25.4))
	lathe("Barrel", [(190, 14.2), (236, 14.2), (238, 12.2), (520, 11.2), (600, 10.2)], "park", z=4)
	for i in range(7):
		lathe("Barrel_fin%d" % i, [(370 + i * 9, 11), (371 + i * 9, 15.0), (374.6 + i * 9, 15.0), (375.6 + i * 9, 11)], "park", z=4)
	box("Barrel_heat", 208, 352, 15, 21, 20, "park", 1.4)
	for i in range(8):
		plate("Barrel_heathole%d" % i, [(214 + i * 17, 20.6), (225 + i * 17, 20.6), (225 + i * 17, 21.6), (214 + i * 17, 21.6)], 9, "dark", 0.2)
	plate("Carry_post", [(180, 14), (196, 14), (198, 52, 4), (186, 52, 4)], 9, "park", 1.6)
	loft("Carry", [(112, 58, 8.0, 8.0, 2.2), (120, 59, 10.4, 10.4, 2.2), (150, 59, 11.2, 11.4, 2.2), (184, 59, 10.8, 10.8, 2.2), (204, 58, 8.6, 8.6, 2.2)], "poly", 60, 56, upright=True)
	for i in range(7):
		lathe("Carry_rib%d" % i, [(126 + i * 10, 9), (127.4 + i * 10, 12.4), (130 + i * 10, 12.4), (131.4 + i * 10, 9)], "poly", z=59, n=48)
	for ob in [o for o in bpy.data.objects if o.name.startswith("Carry")]: # folded down to the right, clear of the sights
		ob.data.transform(Matrix.Translation((0, 0, 4 * K)) @ Matrix.Rotation(math.radians(76), 4, "Y") @ Matrix.Translation((0, 0, -4 * K)))
	# gas block, bipod folded back along the gun, front sight, muzzle
	plate("Gas_block", [(434, -26, 3), (462, -26, 3), (462, 18, 4), (434, 18, 4)], 25, "park", 2.4)
	lathe("Gas_tube", [(350, 8.4), (440, 8.4)], "park", z=-15)
	lathe("Gas_plug", [(460, 9.6), (472, 9.6), (474, 8.2)], "steel", z=-15, n=40)
	box("Bipod_hub", 440, 458, -38, -24, 30, "park", 2.0)
	for s in (1, -1):
		rod("Bipod_leg%d" % s, (s * 13, 450, -32), (s * 16, 262, -42), 4.8, "park", 24)
		rod("Bipod_inner%d" % s, (s * 16, 268, -41.6), (s * 16.6, 238, -43), 3.8, "steel", 20)
		plate("Bipod_foot%d" % s, [(240, -50, 2), (226, -52, 3), (224, -34, 3), (240, -36, 2)], 13, "park", 1.4, s * 16.6)
		dome("Bipod_bolt%d" % s, (s * 15, 449, -31), 5.0, "steel", s, 0.4)
	plate("Front_base", [(520, -8, 4), (548, -8, 4), (546, 26, 4), (526, 26, 4)], 22, "park", 2.2)
	plate("Front_post", [(533, 22), (538, 22), (537.4, 50), (533.8, 50)], 2.6, "black", 0.3)
	for s in (1, -1):
		plate("Front_ear%d" % s, [(526, 20), (546, 20), (543, 57, 5), (529, 57, 5)], 2.8, "park", 0.9, s * 8.4)
	lathe("Barrel_hider", [(590, 10), (594, 13.4), (640, 14.4), (643, 12.8)], "park", z=4, n=64)
	for k in range(6):
		a = math.tau * k / 6 + 0.3
		rod("Barrel_slot%d" % k, (13.0 * math.cos(a), 602, 4 + 13.0 * math.sin(a)), (13.5 * math.cos(a), 634, 4 + 13.5 * math.sin(a)), 2.1, "dark", 14)
	lathe("Barrel_bore", [(642, 6.4), (644, 6.4)], "dark", z=4)
	# rear sight: a notch between two ears on the cover
	plate("Sight_base", [(-74, 32), (-34, 32), (-38, 41, 3), (-70, 41, 3)], 25, "park", 1.6)
	leaf = plate("Sight_leaf", [(-60, 38), (-49, 38), (-50, 53.4, 1.5), (-59, 53.4, 1.5)], 16, "black", 1.0)
	cut(leaf, box("notch", -90, -10, 46.6, 70, 5.0, None, 0))
	for s in (1, -1):
		plate("Sight_ear%d" % s, [(-68, 38), (-41, 38), (-45, 57, 6), (-64, 57, 6)], 2.8, "park", 0.8, s * 10.6)
	# the box: pressed ribs, lid and strap, the belt climbing out of it
	plate("Receiver_hanger", [(52, -28), (136, -28), (134, -40, 2), (54, -40, 2)], 33, "park", 1.6)
	plate("Mag_box", [(44, -42, 4), (146, -42, 4), (146, -156, 7), (44, -156, 7)], 66, "green", 4.0, -6, seg=5)
	plate("Mag_lid", [(41, -40, 3), (149, -40, 3), (149, -54, 3), (41, -54, 3)], 70, "green", 2.0, -6)
	for s in (1, -1):
		for i in range(3):
			plate("Mag_press%d_%d" % (i, s), [(60 + i * 25, -66, 5), (70 + i * 25, -66, 5), (70 + i * 25, -142, 5), (60 + i * 25, -142, 5)], 3.0, "green", 1.3, -6 + s * 33)
		box("Mag_rim%d" % s, 43, 147, -158, -150, 4, "green", 1.4, -6 + s * 31.6)
	plate("Mag_clasp", [(146, -50, 2), (152, -50, 2), (152, -74, 2), (146, -74, 2)], 18, "steel", 1.2, -6)
	for i in range(6): # up the left side, the last one lies in the tray
		x, z = [(-33, -34), (-34, -23), (-34.6, -12), (-34, -1), (-31, 9.6), (-22, 16)][i]
		cartridge("Mag_round%d" % i, x, 60, z)
		plate("Mag_link%d" % i, [(72, z - 5.2, 1), (92, z - 5.2, 1), (92, z + 5.2, 1), (72, z + 5.2, 1)], 11.6, "black", 1.6, x)


# ------------------------------------------------------------------ the magnum: polished steel, walnut grips, a full lug under a ribbed barrel

def magnum():
	fr = plate("Frame", [(-58, -2, 4), (-46, 14, 10), (-28, 19, 4), (46, 19, 3), (46, -36, 3), (38, -40, 4), (-8, -42, 3), (-20, -52, 10), (-42, -104, 4), (-72, -108, 4), (-62, -50, 18), (-66, -26, 6), (-72, -16, 4)], 17, "nickel", 2.0, seg=4)
	cut(fr, plate("window", [(-12, -32, 2), (36, -32, 2), (36, 10.4, 2), (-12, 10.4, 2)], 60, None, 0))
	for s in (1, -1):
		shift_x(loft("Frame_shield%d" % s, [(-30, -11, 3.0, 12, 2.4), (-22, -11, 7.0, 17.0, 2.3), (-12.4, -11, 9.0, 19.0, 2.2)], "nickel", 20, 56, upright=True), s * 8)
		plate("Frame_side%d" % s, [(-52, -8, 8), (-16, -32, 4), (36, -34, 4), (36, -39, 2), (-8, -41, 3), (-50, -34, 10)], 2.0, "nickel", 0.8, s * 8.8)
		for i, (y, z) in enumerate([(-44, -22), (-2, -36), (30, -36.4)]):
			screw("Frame_screw%d_%d" % (i, s), (s * 9.6, y, z), 2.6, "steel", s)
	plate("Frame_latch", [(-46, -8, 3), (-30, -8, 3), (-28, -16, 3), (-44, -19, 3)], 5, "steel", 1.2, -11.4)
	# cylinder with six flutes on its crane
	cyl = lathe("Mag_cylinder", [(-10.6, 18.6), (-9.6, 19.8), (33, 19.8), (34.4, 18.6)], "nickel", z=-12, n=96)
	fl = []
	for k in range(6):
		a = math.tau * k / 6 + math.tau / 12
		c, s = math.cos(a) * 22.6, math.sin(a) * 22.6 - 12
		f = loft("fl%d" % k, [(4, 0, 1.2, 1.2, 2), (9, 0, 5.0, 5.0, 2), (40, 0, 5.8, 5.8, 2)], None, 24, 28, upright=True)
		for v in f.data.vertices:
			v.co.x += c * K
			v.co.z += s * K
		fl.append(f)
	cut(cyl, *fl)
	for k in range(6):
		a = math.tau * k / 6
		c, s = math.cos(a) * 12.0, math.sin(a) * 12.0 - 12
		lathe("Mag_hole%d" % k, [(34.0, 5.8), (34.9, 5.8)], "dark", z=s, x=c, n=28)
		lathe("Mag_head%d" % k, [(-11.4, 6.2), (-10.4, 6.2)], "brass", z=s, x=c, n=28)
		lathe("Mag_primer%d" % k, [(-11.8, 2.2), (-11.2, 2.2)], "copper", z=s, x=c, n=18)
		lathe("Mag_notch%d" % k, [(-6, 1.9), (-1.5, 1.9)], "dark", z=math.sin(a) * 19.0 - 12, x=math.cos(a) * 19.0, n=12)
	lathe("Mag_axis", [(-13, 3.2), (36, 3.2)], "steel", z=-12, n=24)
	lathe("Mag_star", [(-12, 7.0), (-10.4, 7.0)], "steel", z=-12, n=6)
	plate("Mag_crane", [(35, -4, 2), (44, -4, 2), (44, -36, 3), (35, -36, 3)], 10, "nickel", 1.6, -3)
	# barrel: heavy, a full lug underneath with the rod in it, a ventilated rib on top
	lathe("Barrel", [(36, 10.4), (44, 12.0), (194, 11.6), (196, 10.6)], "nickel")
	loft("Barrel_lug", [(46, -15, 7.4, 9, 2.6), (50, -15, 8.4, 10, 2.5), (186, -14, 8.2, 9.4, 2.5), (192, -12, 7.4, 7.6, 2.6)], "nickel", 60, 56, upright=True)
	plate("Barrel_web", [(46, -14), (190, -12), (190, 2), (46, 2)], 13.4, "nickel", 1.0)
	rib = plate("Barrel_rib", [(40, 8), (192, 8), (190, 19.5, 2), (40, 19.5, 1)], 7.6, "nickel", 0.7)
	cut(rib, *[plate("vent%d" % i, [(56 + i * 32, 12.4, 1.6), (76 + i * 32, 12.4, 1.6), (76 + i * 32, 15.8, 1.6), (56 + i * 32, 15.8, 1.6)], 40, None, 0) for i in range(4)])
	for i in range(30):
		box("Barrel_ribline%d" % i, 44 + i * 4.0, 44.9 + i * 4.0, 19.3, 19.9, 6, "dark", 0)
	plate("Front", [(160, 18), (190, 18), (186, 31.4, 1.5), (181, 32, 1)], 3.2, "black", 0.4)
	plate("Front_ramp", [(163, 19.8), (182.4, 31.4), (181, 31.9), (162, 20.6)], 3.4, "red", 0.1)
	lathe("Barrel_crown", [(194, 9.6), (196.6, 9.0), (197.4, 7.4)], "steel")
	lathe("Barrel_bore", [(197, 5.6), (198, 5.6)], "dark")
	# adjustable rear sight, hammer
	rs = plate("Sight", [(-34, 18), (-4, 18), (-8, 22, 1), (-26, 22.4, 1), (-27, 31.6, 1), (-33, 31.6, 1)], 15, "black", 0.8)
	cut(rs, box("notch", -60, 20, 26.0, 50, 3.4, None, 0))
	plate("Hammer", [(-34, 0), (-48, 8, 4), (-54, 22, 6), (-70, 27, 2), (-68, 32, 2), (-50, 30, 6), (-38, 18, 5), (-26, 4)], 7.6, "steel", 1.1)
	# trigger and guard
	guard = plate("Trigger_guard", [(-16, -40), (-12, -56, 10), (4, -72, 16), (30, -72, 16), (42, -56, 10), (44, -38)], 10.5, "nickel", 1.5)
	cut(guard, plate("gh", [(-11, -44, 3), (-7.4, -55, 8), (6, -67.8, 12), (28, -67.8, 12), (37.6, -54, 8), (38.6, -44, 3)], 30, None, 0))
	plate("Trigger_blade", [(0, -40), (9, -40), (7, -50, 8), (10, -60, 2), (5, -61.4, 2), (1, -52, 8)], 7.6, "steel", 1.3)
	# big walnut grips with finger grooves, steel medallion
	for s in (1, -1):
		plate("Grip_%d" % s, [(-24, -42, 10), (-50, -28, 12), (-64, -36, 10), (-66, -60, 26), (-82, -112, 8), (-78, -124, 5), (-40, -120, 8), (-32, -101, 12), (-34, -92, 8), (-25, -80, 12), (-28, -70, 8), (-18, -57, 12)], 13, "rgrip", 5.0, s * 9.5, seg=6)
		screw("Grip_screw%d" % s, (s * 16, -56, -86), 3.6, "steel", s)
		lathe("Grip_medal%d" % s, [(0, 5.6), (s * 0.9, 5.6), (s * 1.3, 4.6)], "brass", axis="x", at=(s * 15.8, -50, -46), n=40)


# ------------------------------------------------------------------ the automatic shotgun: a drum, a fat barrel, a rail to look along

def autoshot():
	plate("Receiver", [(-136, -34, 8), (150, -34, 4), (150, 20, 6), (-120, 20, 10), (-136, 8, 8)], 46, "black", 4.0, seg=5)
	for s in (1, -1):
		plate("Receiver_panel%d" % s, [(-112, -24, 6), (30, -24, 6), (30, 4, 6), (-112, 4, 6)], 2.2, "black", 0.9, s * 23.2)
		for i in range(5):
			plate("Receiver_groove%d_%d" % (i, s), [(-100 + i * 12, -18, 2), (-96 + i * 12, -18, 2), (-88 + i * 12, -2, 2), (-92 + i * 12, -2, 2)], 1.6, "dark", 0.3, s * 24.0)
		for i, (y, z) in enumerate([(-124, -24), (-124, 6), (138, -24), (138, 8), (44, 10)]):
			lathe("Receiver_bolt%d_%d" % (i, s), [(0, 4.4), (s * 1.8, 4.4), (s * 2.6, 3.4)], "steel", axis="x", at=(s * 23, y, z), n=6, angle=20)
	plate("Receiver_port", [(52, -8, 4), (124, -8, 4), (124, 12, 4), (52, 12, 4)], 1.8, "dark", 0.4, 22.8)
	plate("Receiver_portrim", [(48, -13, 2), (128, -13, 2), (128, -8, 2), (48, -8, 2)], 5, "black", 1.2, 23.6)
	box("Receiver_slug", 60, 120, -5, 9, 3, "steel", 1.0, 22.6)
	rail("Rib", -118, 148, 19, "black", 18, 12)
	plate("Sight_base", [(-100, 26), (-66, 26), (-70, 35, 3), (-96, 35, 3)], 24, "black", 1.4)
	leaf = plate("Sight_leaf", [(-88, 32), (-78, 32), (-79, 47, 1.5), (-87, 47, 1.5)], 18, "black", 1.0)
	cut(leaf, box("notch", -120, -40, 39.8, 70, 6.0, None, 0))
	for s in (1, -1):
		plate("Sight_ear%d" % s, [(-96, 32), (-70, 32), (-74, 51, 6), (-92, 51, 6)], 2.8, "black", 0.8, s * 11)
	# charging handle on the left
	plate("Receiver_slot", [(24, 8, 2), (132, 8, 2), (132, 14, 2), (24, 14, 2)], 1.4, "dark", 0.3, -23)
	rod("Handle_arm", (-20, 122, 11), (-40, 124, 11), 4.8, "steel")
	lathe("Handle_knob", [(112, 4.0), (113, 6.4), (134, 7.2), (136, 5.6), (137, 2)], "black", z=11, x=-42, n=40)
	# grip and trigger
	plate("Lower", [(-100, -32), (48, -32), (46, -44, 4), (-30, -48, 4), (-60, -46, 6), (-100, -38, 5)], 30, "poly", 2.6, seg=4)
	guard = plate("Trigger_guard", [(-30, -44), (-28, -62, 6), (-16, -78, 10), (30, -78, 12), (44, -60, 8), (47, -42)], 14, "poly", 2.0)
	cut(guard, plate("gh", [(-22, -48, 3), (-20, -60, 5), (-11, -72, 8), (27, -72, 9), (38, -58, 6), (40, -48, 3)], 30, None, 0))
	blade(z=-45, m="red")
	loft("Grip", [(-40, -40, 16.0, 26, 3.2), (-45, -54, 15.4, 22.5, 2.8), (-54, -78, 15.4, 20.5, 2.5), (-64, -104, 15.8, 21, 2.5), (-72, -128, 16.4, 23, 2.8), (-74, -135, 15.4, 22, 3.1)], "poly", 110, round_end=3)
	grip_ribs("poly", 15.4, top=(-51, -66))
	for s in (1, -1):
		lathe("Lower_safety%d" % s, [(0, 5.6), (s * 3.2, 5.6), (s * 4, 4.8)], "red" if s < 0 else "steel", axis="x", at=(s * 15, -36, -39), n=32)
	# stock
	st = plate("Stock", [(-128, 16, 6), (-136, -30, 8), (-200, -44, 16), (-300, -98, 14), (-330, -102, 8), (-334, 8, 10), (-320, 20, 12)], 38, "poly", 6.0, seg=6)
	cut(st, plate("sg", [(-226, -14, 10), (-300, -14, 10), (-300, -70, 14), (-240, -40, 12)], 80, None, 0))
	plate("Stock_pad", [(-330, -104, 5), (-334, 12, 6), (-350, 10, 8), (-346, -102, 8)], 41, "rubber", 4.0)
	for i in range(8):
		box("Stock_padline%d" % i, -352, -342, -92 + i * 13, -89 + i * 13, 37, "dark", 0.5)
	# square handguard with slots, fat barrel, choke
	hg = plate("Guard", [(150, -36, 5), (330, -30, 6), (330, 16, 6), (150, 19, 4)], 47, "poly", 5.0, seg=6)
	for s in (1, -1):
		cut(hg, *[plate("hs%d_%d" % (i, s), [(172 + i * 26, -16, 4), (186 + i * 26, -16, 4), (190 + i * 26, 6, 4), (176 + i * 26, 6, 4)], 10, None, 0, s * 24) for i in range(6)])
		for i in range(6):
			plate("Guard_dark%d_%d" % (i, s), [(172 + i * 26, -16, 4), (186 + i * 26, -16, 4), (190 + i * 26, 6, 4), (176 + i * 26, 6, 4)], 0.6, "dark", 0, s * 19.2)
	for i in range(9):
		loft("Guard_under%d" % i, [(166 + i * 17, -35 + i * 0.55, 15, 2.4, 3), (170 + i * 17, -36 + i * 0.55, 17, 3.2, 3), (175 + i * 17, -35.6 + i * 0.55, 15, 2.4, 3)], "poly", 8, 40, upright=True)
	lathe("Barrel", [(320, 15.4), (470, 15.0), (472, 14.2)], "black", n=72)
	for i in range(5):
		lathe("Barrel_ring%d" % i, [(346 + i * 12, 14), (347 + i * 12, 17.6), (352 + i * 12, 17.6), (353 + i * 12, 14)], "black", n=72)
	lathe("Barrel_choke", [(440, 15), (443, 18.8), (494, 18.8), (497, 17.2)], "park", n=72)
	for k in range(8):
		a = math.tau * k / 8 + 0.2
		rod("Barrel_port%d" % k, (17.8 * math.cos(a), 454, 17.8 * math.sin(a)), (17.8 * math.cos(a), 484, 17.8 * math.sin(a)), 2.5, "dark", 14)
	lathe("Barrel_bore", [(496, 11.0), (498, 11.0)], "dark", n=48)
	plate("Front_base", [(402, 13), (432, 13), (428, 27, 4), (408, 27, 4)], 16, "black", 1.8)
	plate("Front_post", [(416, 25), (421, 25), (420.4, 44), (416.8, 44)], 3.0, "brass", 0.4)
	for s in (1, -1):
		plate("Front_ear%d" % s, [(409, 24), (428, 24), (425, 50, 5), (412, 50, 5)], 2.8, "black", 0.8, s * 8.6)
	# the drum: ribs like a wheel on both faces, its neck goes up into the gun
	plate("Receiver_well", [(46, -30), (126, -30), (124, -48, 3), (48, -48, 3)], 40, "black", 2.0)
	plate("Mag_neck", [(54, -34), (118, -34), (118, -80), (54, -80)], 32, "magsteel", 1.6)
	c = (0, 86, -116)
	lathe("Mag_drum", [(-31, 50), (-29, 54.6), (-25, 56), (25, 56), (29, 54.6), (31, 50)], "magsteel", axis="x", at=c, n=120)
	lathe("Mag_band", [(-5, 57.4), (5, 57.4)], "magsteel", axis="x", at=c, n=120)
	for s in (1, -1):
		lathe("Mag_hub%d" % s, [(s * 30, 14), (s * 34, 14), (s * 36, 11)], "black", axis="x", at=c, n=56)
		lathe("Mag_hubscrew%d" % s, [(s * 35, 5), (s * 37, 5), (s * 37.8, 4)], "steel", axis="x", at=c, n=6, angle=20)
		for k in range(40):
			a0, a1 = math.tau * k / 40, math.tau * (k + 1) / 40
			rod("Mag_ring%d_%d" % (k, s), (s * 31.2, c[1] + 42 * math.cos(a0), c[2] + 42 * math.sin(a0)), (s * 31.2, c[1] + 42 * math.cos(a1), c[2] + 42 * math.sin(a1)), 2.6, "magsteel", 14)
		for k in range(10):
			a = math.tau * k / 10 + 0.31
			rod("Mag_spoke%d_%d" % (k, s), (s * 31.2, c[1] + 17 * math.cos(a), c[2] + 17 * math.sin(a)), (s * 31.2, c[1] + 40 * math.cos(a), c[2] + 40 * math.sin(a)), 2.8, "magsteel", 18)


# ------------------------------------------------------------------ the ray gun: red enamel, cream, brass and a green glow

def raygun():
	# body: a fat drop of enamel with a brass spine
	loft("Body", [(-70, 4, 4, 5, 2), (-64, 4, 13, 14, 2), (-44, 4, 20.5, 22, 2), (-10, 2, 24.0, 26, 2), (34, 1, 22.5, 24, 2), (66, 0, 17.5, 18.5, 2), (84, 0, 14.0, 14.5, 2)], "enamel_red", 110, 96, upright=True)
	for s in (1, -1): # cream flash along the side, a dial, rivets
		plate("Body_flash%d" % s, [(-8, 3, 3), (14, 10, 8), (44, 8, 10), (72, 1, 2), (40, -4, 10), (14, -5, 8)], 7.0, "enamel_cream", 1.6, s * 19.4)
		lathe("Body_dial%d" % s, [(0, 12.5), (s * 4.0, 12.5), (s * 5.0, 11.2)], "brass", axis="x", at=(s * 20.6, -24, 3), n=64)
		lathe("Body_dialface%d" % s, [(0, 9.6), (s * 5.4, 9.6)], "enamel_cream", axis="x", at=(s * 20.6, -24, 3), n=64)
		plate("Body_needle%d" % s, [(-25, 1), (-23.6, 1), (-18, 9), (-19, 9.4)], 1.0, "red", 0.1, s * 26.4)
		for i in range(3):
			dome("Body_rivet%d_%d" % (i, s), (s * (19.0 - i * 2.2), 28 + i * 15, -12 + i * 2), 3.0, "brass", s, 0.7)
	plate("Fin_top", [(-64, 14, 4), (-84, 44, 5), (-72, 46, 3), (-40, 33, 20), (22, 26, 4), (20, 18), (-40, 18)], 5.0, "brass", 1.4)
	for s in (1, -1):
		f = plate("Fin_%d" % s, [(-56, 0, 4), (-86, 14, 5), (-74, 17, 3), (-44, 9, 12), (-24, 2, 3)], 4.0, "brass", 1.2)
		for v in f.data.vertices: # they stand out to the sides
			x, z = v.co.x, v.co.z
			v.co.x = s * (14 * K + (z + 0.001) * 1.5) + x * 0.4
			v.co.z = -0.004 + z * 0.35 + x * 0.6 * s
	lathe("Body_tail", [(-74, 6), (-72, 9.4), (-64, 10.5), (-62, 9)], "brass", z=4, n=56)
	lathe("Body_tailknob", [(-84, 2), (-82, 5.4), (-76, 6.2), (-73, 4)], "brass", z=4, n=40)
	# the glass tube with what glows inside, held between two brass collars
	lathe("Tube_collar0", [(80, 15), (82, 18.6), (90, 18.6), (92, 16)], "brass", n=72)
	lathe("Tube_glass", [(90, 13.0), (92, 14.6), (142, 14.6), (144, 13.0)], "glow", n=72)
	for k in range(4): # brass bars outside the glass
		a = math.tau * k / 4 + math.pi / 4
		rod("Tube_bar%d" % k, (16.6 * math.cos(a), 86, 16.6 * math.sin(a)), (16.6 * math.cos(a), 148, 16.6 * math.sin(a)), 1.9, "brass", 18)
	lathe("Tube_collar1", [(142, 16), (144, 18.6), (152, 18.6), (154, 14)], "brass", n=72)
	# cooling rings that get smaller, then a small dish with a ball on a needle
	lathe("Barrel", [(150, 9.4), (222, 7.6)], "copper", n=56)
	for i in range(5):
		r = 21.0 - i * 2.5
		lathe("Barrel_ring%d" % i, [(160 + i * 12, r * 0.45), (161 + i * 12, r), (164.4 + i * 12, r), (165.4 + i * 12, r * 0.45)], "enamel_red" if i % 2 == 0 else "brass", n=80)
	lathe("Barrel_dish", [(214, 7), (222, 9), (232, 15.5), (238, 22), (240, 22.6), (239, 20.6), (233, 13.5), (226, 6)], "brass", n=88)
	lathe("Barrel_needle", [(222, 3.0), (244, 2.4), (246, 2.0)], "copper", n=24)
	lathe("Barrel_ball", [(243, 0.6), (244.4, 4.0), (247.6, 5.6), (250.8, 4.0), (252.2, 0.6)], "glow", n=40)
	# sights: a notch and a bead
	ns = plate("Sight", [(-4, 22), (12, 22), (9, 35, 1.5), (0, 35, 1.5)], 13, "brass", 0.9)
	cut(ns, box("notch", -50, 40, 29.6, 50, 4.2, None, 0))
	plate("Front_stem", [(145, 17), (150, 17), (149, 30), (146.4, 30)], 2.6, "brass", 0.4)
	lathe("Front_bead", [(30.0, 0.5), (30.8, 2.0), (32.4, 2.7), (34, 2.0), (34.8, 0.5)], "enamel_cream", axis="z", at=(0, 147.6, 0), n=24)
	# frame under the body, guard, grip with ivory panels
	plate("Frame", [(-54, -12), (70, -12), (72, -24, 4), (40, -32, 6), (-30, -34, 6), (-50, -30, 8)], 19, "brass", 2.2, seg=4)
	guard = plate("Trigger_guard", [(-22, -30), (-20, -46, 8), (-4, -68, 16), (26, -66, 16), (38, -46, 10), (38, -26)], 11, "brass", 1.8)
	cut(guard, plate("gh", [(-16, -36, 3), (-14.4, -45, 7), (-1, -62.6, 12), (24, -61, 12), (32.4, -45, 8), (32.6, -35, 3)], 30, None, 0))
	plate("Trigger_blade", [(-3, -32), (8, -32), (6, -42, 8), (10, -54, 3), (5, -57, 2), (0, -44, 8)], 8, "enamel_red", 1.6)
	plate("Grip_spine", [(-24, -32, 4), (-56, -20, 8), (-74, -16, 4), (-68, -44, 14), (-94, -122, 4), (-52, -126, 5), (-38, -70, 20)], 13, "brass", 2.6, seg=5)
	for s in (1, -1):
		plate("Grip_%d" % s, [(-28, -38, 6), (-58, -28, 10), (-66, -46, 14), (-88, -116, 6), (-56, -119, 6), (-42, -72, 20)], 10, "enamel_cream", 4.2, s * 9.4, seg=6)
		for i in range(5):
			t = i / 4
			y, z = -52 - 20 * t, -56 - 48 * t
			shift_x(loft("Grip_line%d_%d" % (i, s), [(y - 10, z + 3.6, 0.8, 1.0, 2), (y, z, 1.3, 1.4, 2), (y + 11, z - 4, 0.8, 1.0, 2)], "enamel_red", 12, 16), s * 14.2)
		lathe("Grip_medal%d" % s, [(0, 5.0), (s * 1.4, 5.0), (s * 1.9, 4.2)], "brass", axis="x", at=(s * 13.6, -46, -42), n=40)
	plate("Grip_foot", [(-96, -119, 3), (-50, -123, 3), (-50, -132, 5), (-98, -128, 5)], 22, "brass", 2.0)
	# the cell hangs in front of the guard: a jar of the same green, brass at both ends
	lathe("Frame_socket", [(-34, 15.4), (-24, 16.4), (-10, 16.4)], "brass", axis="z", at=(0, 60, 0), n=64)
	lathe("Mag_cap", [(-44, 13.4), (-42, 15.0), (-35, 15.0), (-30, 12)], "brass", axis="z", at=(0, 60, 0), n=64)
	lathe("Mag_jar", [(-92, 12.4), (-89, 13.8), (-46, 13.8), (-43, 12.6)], "glow", axis="z", at=(0, 60, 0), n=64)
	for k in range(3):
		a = math.tau * k / 3 + 0.52
		rod("Mag_bar%d" % k, (15.0 * math.cos(a), 60 + 15.0 * math.sin(a), -96), (15.0 * math.cos(a), 60 + 15.0 * math.sin(a), -38), 1.7, "brass", 18)
	lathe("Mag_base", [(-106, 9), (-104, 14.6), (-101, 16.4), (-94, 16.4), (-91, 14)], "brass", axis="z", at=(0, 60, 0), n=64)
	lathe("Mag_foot", [(-112, 3), (-110.6, 5.6), (-106, 6.4), (-103, 5)], "enamel_red", axis="z", at=(0, 60, 0), n=40)


# ------------------------------------------------------------------ the wonder weapons of 1.33.0 (Zombies only)
# Each keeps the ray gun's frame, guard, grip and cell exactly where they are (only their materials differ), so the ray gun's
# hand grips (HandPoses "raygun", "rayguncell_left") hold them; the body, the chamber and the barrel are their own.

def ray_lower(frame, guard, trigger, spine, panel, line, medal, foot):
	plate("Frame", [(-54, -12), (70, -12), (72, -24, 4), (40, -32, 6), (-30, -34, 6), (-50, -30, 8)], 19, frame, 2.2, seg=4)
	g = plate("Trigger_guard", [(-22, -30), (-20, -46, 8), (-4, -68, 16), (26, -66, 16), (38, -46, 10), (38, -26)], 11, guard, 1.8)
	cut(g, plate("gh", [(-16, -36, 3), (-14.4, -45, 7), (-1, -62.6, 12), (24, -61, 12), (32.4, -45, 8), (32.6, -35, 3)], 30, None, 0))
	plate("Trigger_blade", [(-3, -32), (8, -32), (6, -42, 8), (10, -54, 3), (5, -57, 2), (0, -44, 8)], 8, trigger, 1.6)
	plate("Grip_spine", [(-24, -32, 4), (-56, -20, 8), (-74, -16, 4), (-68, -44, 14), (-94, -122, 4), (-52, -126, 5), (-38, -70, 20)], 13, spine, 2.6, seg=5)
	for s in (1, -1):
		plate("Grip_%d" % s, [(-28, -38, 6), (-58, -28, 10), (-66, -46, 14), (-88, -116, 6), (-56, -119, 6), (-42, -72, 20)], 10, panel, 4.2, s * 9.4, seg=6)
		for i in range(5):
			t = i / 4
			y, z = -52 - 20 * t, -56 - 48 * t
			shift_x(loft("Grip_line%d_%d" % (i, s), [(y - 10, z + 3.6, 0.8, 1.0, 2), (y, z, 1.3, 1.4, 2), (y + 11, z - 4, 0.8, 1.0, 2)], line, 12, 16), s * 14.2)
		lathe("Grip_medal%d" % s, [(0, 5.0), (s * 1.4, 5.0), (s * 1.9, 4.2)], medal, axis="x", at=(s * 13.6, -46, -42), n=40)
	plate("Grip_foot", [(-96, -119, 3), (-50, -123, 3), (-50, -132, 5), (-98, -128, 5)], 22, foot, 2.0)
	lathe("Frame_socket", [(-34, 15.4), (-24, 16.4), (-10, 16.4)], frame, axis="z", at=(0, 60, 0), n=64)


def ray_cell(cap, glass, bar, base, tip):
	lathe("Mag_cap", [(-44, 13.4), (-42, 15.0), (-35, 15.0), (-30, 12)], cap, axis="z", at=(0, 60, 0), n=64)
	lathe("Mag_jar", [(-92, 12.4), (-89, 13.8), (-46, 13.8), (-43, 12.6)], glass, axis="z", at=(0, 60, 0), n=64)
	for k in range(3):
		a = math.tau * k / 3 + 0.52
		rod("Mag_bar%d" % k, (15.0 * math.cos(a), 60 + 15.0 * math.sin(a), -96), (15.0 * math.cos(a), 60 + 15.0 * math.sin(a), -38), 1.7, bar, 18)
	lathe("Mag_base", [(-106, 9), (-104, 14.6), (-101, 16.4), (-94, 16.4), (-91, 14)], base, axis="z", at=(0, 60, 0), n=64)
	lathe("Mag_foot", [(-112, 3), (-110.6, 5.6), (-106, 6.4), (-103, 5)], tip, axis="z", at=(0, 60, 0), n=40)


def ray_sights(m, bead):
	ns = plate("Sight", [(-4, 22), (12, 22), (9, 35, 1.5), (0, 35, 1.5)], 13, m, 0.9)
	cut(ns, box("notch", -50, 40, 29.6, 50, 4.2, None, 0))
	plate("Front_stem", [(145, 17), (150, 17), (149, 30), (146.4, 30)], 2.6, m, 0.4)
	lathe("Front_bead", [(30.0, 0.5), (30.8, 2.0), (32.4, 2.7), (34, 2.0), (34.8, 0.5)], bead, axis="z", at=(0, 147.6, 0), n=24)


def coil():
	"""Stormcaller Coil (Blackhollow Manor): wrought iron and walnut, copper windings round a blue core, a forked emitter."""
	loft("Body", [(-70, 4, 4, 5, 3), (-64, 4, 12.5, 13.5, 3), (-44, 4, 19.5, 21, 4), (-10, 3, 21.5, 24, 4), (36, 2, 20.5, 22.5, 4), (66, 1, 17, 18, 3), (84, 1, 14.4, 14.8, 3)], "blued", 110, 96, upright=True)
	for s in (1, -1):
		plate("Body_cheek%d" % s, [(-38, -6, 5), (-12, 12, 8), (40, 12, 8), (62, 4, 5), (58, -8, 4), (-34, -10, 4)], 4.4, "walnut", 1.4, s * 18.6)
		for i, y in enumerate((-30, -2, 26, 52)):
			dome("Body_rivet%d_%d" % (i, s), (s * 20.7, y, -12 if i % 2 == 0 else 14), 2.4, "brass", s, 0.7)
		lathe("Body_dial%d" % s, [(0, 10.5), (s * 3.6, 10.5), (s * 4.6, 9.2)], "brass", axis="x", at=(s * 20.4, -22, 3), n=64)
		lathe("Body_dialface%d" % s, [(0, 8.0), (s * 4.9, 8.0)], "enamel_cream", axis="x", at=(s * 20.4, -22, 3), n=64)
		plate("Body_needle%d" % s, [(-23, 1), (-21.8, 1), (-17, 8), (-18, 8.4)], 1.0, "blued", 0.1, s * 25.5)
	# a crest along the back like a church roof: three iron spires on a brass ridge
	plate("Fin_ridge", [(-66, 14, 3), (-8, 20, 3), (-8, 26, 2), (-66, 22, 3)], 6.0, "brass", 1.2)
	for i, (y, h) in enumerate(((-58, 40), (-42, 46), (-26, 38))):
		plate("Fin_spire%d" % i, [(y - 7, 20), (y + 7, 20), (y + 3, h - 8), (y, h), (y - 3, h - 8)], 4.0, "blued", 0.8)
		lathe("Fin_knob%d" % i, [(h - 1, 0.5), (h, 2.6), (h + 3, 3.2), (h + 6, 2.4), (h + 7, 0.5)], "brass", axis="z", at=(0, y, 0), n=28)
	lathe("Body_tail", [(-74, 6), (-72, 9.4), (-64, 10.5), (-62, 9)], "brass", z=4, n=56)
	lathe("Body_tailknob", [(-82, 2), (-80, 5.4), (-76, 6.2), (-73, 4)], "blued", z=4, n=40)
	# the coil: copper windings in four bands over a blue core, iron collars and bars
	lathe("Tube_collar0", [(80, 15), (82, 19.4), (90, 19.4), (92, 16)], "blued", n=72)
	lathe("Tube_core", [(90, 10.0), (144, 10.0)], "glow_blue", n=56)
	for b in range(4):
		for i in range(3):
			y = 93 + b * 13 + i * 3.2
			lathe("Tube_wind%d_%d" % (b, i), [(y, 11.0), (y + 0.5, 14.2), (y + 2.6, 14.2), (y + 3.1, 11.0)], "copper", n=64)
	for k in range(3):
		a = math.tau * k / 3 + math.pi / 2
		rod("Tube_bar%d" % k, (17.4 * math.cos(a), 86, 17.4 * math.sin(a)), (17.4 * math.cos(a), 148, 17.4 * math.sin(a)), 2.0, "blued", 18)
	lathe("Tube_collar1", [(142, 16), (144, 19.4), (152, 19.4), (154, 14)], "blued", n=72)
	# the emitter: a short iron neck, two brass rings, two copper prongs that open apart, a ball on each and the orb between
	lathe("Barrel", [(150, 10), (190, 8.2)], "blued", n=56)
	lathe("Barrel_ring0", [(160, 5), (161, 15.5), (166, 15.5), (167, 5)], "brass", n=72)
	lathe("Barrel_ring1", [(176, 5), (177, 13.5), (181, 13.5), (182, 5)], "brass", n=72)
	lathe("Barrel_fork", [(186, 7), (188, 12), (194, 12), (196, 8)], "brass", n=56)
	for s in (1, -1):
		rod("Barrel_prong%d" % s, (s * 6, 192, 0), (s * 15, 238, 1.5), 3.0, "copper", 24, 2.2)
		lathe("Barrel_tip%d" % s, [(234.6, 0.5), (236, 4.0), (240, 5.4), (244, 4.0), (245.4, 0.5)], "brass", x=s * 15, z=1.5, n=40)
	lathe("Barrel_orb", [(222, 0.6), (224, 6.4), (229, 8.6), (234, 6.4), (236, 0.6)], "glow_blue", n=48)
	lathe("Barrel_needle", [(194, 2.2), (224, 1.6)], "copper", n=20)
	ray_sights("brass", "enamel_cream")
	ray_lower("blued", "brass", "brass", "blued", "walnut", "brass", "brass", "blued")
	ray_cell("brass", "glow_blue", "copper", "blued", "brass")
	for i in range(5): # copper wire wound round the cell's glass
		lathe("Mag_wind%d" % i, [(-86 + i * 8, 13.9), (-85 + i * 8, 14.5), (-83 + i * 8, 14.5), (-82 + i * 8, 13.9)], "copper", axis="z", at=(0, 60, 0), n=64)


def cryo():
	"""Cryo-Blaster (Station 9 Metro): white enamel and blue, a side tank, a frosted chamber of cooling fins, a wide nozzle."""
	loft("Body", [(-70, 4, 4, 5, 4), (-64, 4, 12.5, 13.5, 5), (-44, 4, 19.5, 21, 6), (-10, 3, 21.5, 24, 6), (36, 2, 20.5, 22.5, 6), (66, 1, 17, 18, 5), (84, 1, 14.4, 14.8, 4)], "enamel_white", 110, 96, upright=True)
	for s in (1, -1):
		plate("Body_flash%d" % s, [(-30, 4, 2), (60, 4, 2), (70, -2, 2), (60, -8, 2), (-30, -8, 2)], 5.0, "enamel_blue", 1.0, s * 19.2)
		for i in range(4):
			box("Body_vent%d_%d" % (i, s), 20 + i * 9, 25 + i * 9, 8, 18, 3.0, "dark", 0.6, s * 19.8)
		lathe("Body_dial%d" % s, [(0, 10.5), (s * 3.6, 10.5), (s * 4.6, 9.2)], "steel", axis="x", at=(s * 20.4, -24, 4), n=64)
		lathe("Body_dialface%d" % s, [(0, 8.0), (s * 4.9, 8.0)], "glow_cyan", axis="x", at=(s * 20.4, -24, 4), n=64)
	# the coolant tank on the left, held by two straps, and its hose into the chamber
	lathe("Fin_tank", [(-50, 4), (-48, 7.6), (-44, 9.0), (18, 9.0), (22, 7.6), (24, 4)], "enamel_blue", x=-30, z=4, n=56)
	for y in (-36, 6):
		lathe("Fin_strap%d" % (0 if y < 0 else 1), [(y, 9.2), (y + 0.6, 10.0), (y + 5.4, 10.0), (y + 6, 9.2)], "steel", x=-30, z=4, n=56)
		box("Fin_clamp%d" % (0 if y < 0 else 1), y, y + 6, -1, 9, 12, "steel", 0.8, -22)
	lathe("Fin_valve", [(24, 3.2), (30, 3.2), (31, 5.6), (35, 5.6), (36, 2.4)], "steel", x=-30, z=4, n=32)
	rod("Fin_hose", (-30, 36, 4), (-17, 88, 2), 2.8, "rubber", 20)
	rod("Fin_pipe0", (10, -40, 24), (10, 84, 17), 2.2, "steel", 18)
	rod("Fin_pipe1", (-10, -40, 24), (-10, 84, 17), 2.2, "steel", 18)
	lathe("Body_tail", [(-74, 6), (-72, 9.4), (-64, 10.5), (-62, 9)], "steel", z=4, n=56)
	lathe("Body_tailknob", [(-82, 2), (-80, 5.4), (-76, 6.2), (-73, 4)], "enamel_blue", z=4, n=40)
	# the chamber: steel cooling fins over a glowing core
	lathe("Tube_collar0", [(80, 15), (82, 19.4), (90, 19.4), (92, 16)], "steel", n=72)
	lathe("Tube_core", [(90, 10.5), (144, 10.5)], "glow_cyan", n=56)
	for i in range(8):
		y = 94 + i * 6.2
		lathe("Tube_fin%d" % i, [(y, 10.6), (y + 0.4, 18.4), (y + 2.2, 18.4), (y + 2.6, 10.6)], "steel", n=72)
	lathe("Tube_collar1", [(142, 16), (144, 19.4), (152, 19.4), (154, 14)], "steel", n=72)
	# the nozzle opens like a bell, a lit ring inside
	lathe("Barrel", [(150, 10), (198, 9)], "park", n=56)
	for i in range(3):
		lathe("Barrel_ring%d" % i, [(160 + i * 11, 4), (161 + i * 11, 13.5), (166 + i * 11, 13.5), (167 + i * 11, 4)], "enamel_blue" if i == 1 else "steel", n=72)
	lathe("Barrel_bell", [(194, 9), (204, 11.5), (220, 17), (232, 21.5), (235, 21.8), (234, 19.6), (222, 14.6), (206, 9.6)], "enamel_white", n=88)
	lathe("Barrel_glow", [(222, 0.5), (223, 13.6), (225, 13.6), (226, 0.5)], "glow_cyan", n=64)
	ray_sights("steel", "glow_cyan")
	ray_lower("park", "steel", "enamel_blue", "park", "rubber", "steel", "enamel_blue", "steel")
	ray_cell("steel", "glow_cyan", "steel", "park", "enamel_blue")


def tide():
	"""Tidebreaker Cannon (Harborlight Pier): a brass diving-bell body with portholes, a valve wheel, a glass chamber of sea water,
	a short cannon mouth in green-patinated copper with barnacles, walnut grips."""
	loft("Body", [(-70, 4, 4, 5, 2), (-64, 4, 13.5, 14.5, 2), (-44, 4, 21, 22.5, 2), (-10, 2, 23.5, 25.5, 2), (34, 1, 22.5, 24, 2), (66, 0, 18, 19, 2), (84, 0, 15.4, 15.8, 2)], "brass", 110, 96, upright=True)
	for s in (1, -1):
		for j, y in enumerate((-22, 30)):
			lathe("Body_port%d_%d" % (j, s), [(-s * 3.0, 12.6), (s * 2.6, 12.6), (s * 3.4, 11.6), (s * 3.4, 8.0), (s * 2.6, 7.4)], "brass", axis="x", at=(s * 22.2, y, 2), n=64)
			lathe("Body_portglass%d_%d" % (j, s), [(-s * 3.0, 7.6), (s * 2.2, 7.6)], "glow_sea", axis="x", at=(s * 22.2, y, 2), n=64)
			for k in range(8):
				a = math.tau * k / 8
				dome("Body_bolt%d_%d_%d" % (j, k, s), (s * 25.6, y + 9.8 * math.cos(a), 2 + 9.8 * math.sin(a)), 1.4, "verdigris", s, 0.6)
	# the valve wheel on top: a ring of twelve bars on four spokes and a hub
	rod("Fin_stem", (0, -40, 22), (0, -40, 30), 2.6, "verdigris", 20)
	for k in range(12):
		a0, a1 = math.tau * k / 12, math.tau * (k + 1) / 12
		rod("Fin_rim%d" % k, (13 * math.cos(a0), -40 + 13 * math.sin(a0), 30), (13 * math.cos(a1), -40 + 13 * math.sin(a1), 30), 1.7, "brass", 14)
	for k in range(4):
		a = math.tau * k / 4 + math.pi / 4
		rod("Fin_spoke%d" % k, (0, -40, 30), (13 * math.cos(a), -40 + 13 * math.sin(a), 30), 1.3, "brass", 12)
	lathe("Fin_hub", [(28, 0.5), (29, 4.0), (32, 4.0), (33, 0.5)], "verdigris", axis="z", at=(0, -40, 0), n=32)
	lathe("Body_tail", [(-74, 6), (-72, 9.4), (-64, 10.5), (-62, 9)], "verdigris", z=4, n=56)
	lathe("Body_tailknob", [(-82, 2), (-80, 5.4), (-76, 6.2), (-73, 4)], "brass", z=4, n=40)
	# the chamber of sea water between brass collars bound with rope
	lathe("Tube_collar0", [(80, 16), (82, 20.0), (90, 20.0), (92, 17)], "brass", n=72)
	lathe("Tube_glass", [(90, 14.0), (92, 16.4), (142, 16.4), (144, 14.0)], "glow_sea", n=72)
	for k in range(4):
		a = math.tau * k / 4 + math.pi / 4
		rod("Tube_bar%d" % k, (18.4 * math.cos(a), 86, 18.4 * math.sin(a)), (18.4 * math.cos(a), 148, 18.4 * math.sin(a)), 2.0, "brass", 18)
	lathe("Tube_collar1", [(142, 17), (144, 20.0), (152, 20.0), (154, 15)], "brass", n=72)
	for y in (76, 156):
		for i in range(3):
			lathe("Tube_rope%d_%d" % (y, i), [(y + i * 2.4, 16.0), (y + 0.4 + i * 2.4, 17.6), (y + 2.0 + i * 2.4, 17.6), (y + 2.4 + i * 2.4, 16.0)], "tan", n=48)
	# the cannon's mouth: patinated copper with brass bands, barnacles on it
	lathe("Barrel", [(150, 13), (206, 12)], "verdigris", n=64)
	for i, y in enumerate((166, 186)):
		lathe("Barrel_band%d" % i, [(y, 11), (y + 1, 14.4), (y + 6, 14.4), (y + 7, 11)], "brass", n=72)
	lathe("Barrel_mouth", [(202, 12), (208, 15), (214, 20.5), (219, 23.0), (221, 22.6), (219, 19.8), (212, 14.4), (206, 10.6)], "brass", n=88)
	lathe("Barrel_bore", [(214, 0.5), (215, 10.4)], "dark", n=48)
	for k, (y, a) in enumerate(((158, 0.9), (172, 2.6), (194, 4.2), (180, 5.4), (200, 1.9))):
		at = (12.6 * math.cos(a), y, 12.6 * math.sin(a))
		lathe("Barrel_barnacle%d" % k, [(0, 3.2), (1.6, 2.8), (2.6, 1.6), (2.8, 0.6)], "enamel_cream", axis="x", at=at, n=16) if abs(math.cos(a)) > 0.5 else \
			lathe("Barrel_barnacle%d" % k, [(0, 3.2), (1.6, 2.8), (2.6, 1.6), (2.8, 0.6)], "enamel_cream", axis="z", at=at, n=16)
	ray_sights("brass", "enamel_cream")
	ray_lower("verdigris", "brass", "brass", "verdigris", "walnut", "brass", "brass", "brass")
	ray_cell("brass", "glow_sea", "brass", "verdigris", "brass")


# ------------------------------------------------------------------ the guns of 1.31.0 (custom classes)

def rail_under(name, y0, y1, z, m, w=21, step=10):
	box(name, y0, y1, z - 4.6, z, 15.6, m, 0.6)
	n = int((y1 - y0) // step)
	for i in range(n):
		y = y0 + (y1 - y0 - n * step) / 2 + i * step
		plate(name + "_t%d" % i, [(y + 0.6, z - 8.2, 0.8), (y + 6.0, z - 8.2, 0.8), (y + 6.0, z - 3.4), (y + 0.6, z - 3.4)], w, m, 0.8)


def prism(name, y0, y1, sec, m, bevel=0.8):
	"""A straight part along y with the cross-section sec [(x, z), ...]."""
	n = len(sec)
	V = [(x, y0, z) for x, z in sec] + [(x, y1, z) for x, z in sec]
	F = [list(range(n - 1, -1, -1)), list(range(n, 2 * n))] + [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)]
	return obj(name, V, F, m, bevel, 3)


def holo(y0, y1, z0, m="scope"):
	"""A holographic sight: a square tunnel to look through on a long body, the battery in front, buttons at the back.
	Open in the pictures: the game puts its own glass and reticle in."""
	box("Sight_base", y0, y1, z0, z0 + 12, 30, m, 1.8)
	box("Sight_clamp", y0 + 8, y0 + 26, z0 - 6, z0 + 4, 34, m, 1.2)
	lathe("Sight_knob", [(0, 5.4), (3.6, 5.4), (4.6, 4.2)], "black", axis="x", at=(17, y0 + 17, z0 - 1), n=30)
	hood = plate("Sight_hood", [(y0 + 14, z0 + 10), (y1, z0 + 10), (y1, z0 + 50, 5), (y0 + 14, z0 + 50, 5)], 38, m, 2.0)
	cut(hood, box("win", y0, y1 + 20, z0 + 17, z0 + 44, 30, None, 0))
	lathe("Sight_battery", [(0, 8.6), (6, 8.6), (7, 7.6)], m, axis="x", at=(19, y1 - 14, z0 + 6), n=40)
	for i in range(3):
		box("Sight_button%d" % i, y0 + 2, y0 + 11, z0 + 11, z0 + 16, 7, "rubber", 0.8, -9 + i * 9)


def reflex(y0, y1, z0, m="scope"):
	"""An open red-dot sight on a rail: a low base and a hood shaped like a window. Open in the pictures: the game
	puts its own glass and dot in."""
	box("Sight_base", y0, y1, z0, z0 + 8, 26, m, 1.6)
	box("Sight_clamp", y0 + 6, y0 + 22, z0 - 6, z0 + 4, 32, m, 1.2)
	lathe("Sight_knob", [(0, 5.0), (3.4, 5.0), (4.4, 4.0)], "black", axis="x", at=(16, y0 + 14, z0 - 1), n=30)
	hood = plate("Sight_hood", [(y1 - 22, z0 + 6), (y1, z0 + 6), (y1, z0 + 40, 6), (y1 - 22, z0 + 40, 6)], 34, m, 1.6)
	cut(hood, box("win", y1 - 40, y1 + 20, z0 + 12, z0 + 35, 25, None, 0))
	box("Sight_back", y0 + 2, y1 - 22, z0 + 6, z0 + 13, 22, m, 1.0)
	box("Sight_battery", y0 + 6, y0 + 26, z0 + 8, z0 + 18, 14, m, 1.2, 10)
	for s in (1, -1):
		lathe("Sight_button%d" % s, [(0, 3.2), (s * 1.4, 3.2)], "rubber", axis="x", at=(s * 17, y0 + 30, z0 + 10), n=20)


def bullpup():
	# one long olive shell: the stock, the action and the magazine well in one piece
	sh = plate("Body", [(-420, 22, 8), (-404, 30, 6), (96, 30, 8), (122, 14, 10), (122, -20, 6), (40, -28, 4), (-30, -30, 3), (-60, -36, 3),
		(-176, -40, 4), (-300, -44, 18), (-414, -100, 8), (-428, -98, 4), (-430, 16, 8)], 50, "olive", 4.6, seg=6)
	cut(sh, box("wellhole", -168, -98, -80, -28, 30, None, 0), box("port", -250, -186, -6, 16, 20, None, 0, 24))
	box("Body_bolt", -246, -190, -5, 15, 18, "steel", 1.4, 18)
	for s in (1, -1):
		shift_x(loft("Body_cheek%d" % s, [(-400, 14, 6, 12, 2.6), (-380, 18, 8, 15, 2.5), (-240, 18, 8, 15, 2.5), (-200, 14, 6, 12, 2.6)], "olive", 40, 48, upright=True), s * 24)
		plate("Body_panel%d" % s, [(-160, -26, 4), (-20, -24, 4), (-20, 18, 4), (-160, 20, 4)], 1.6, "olive_dark", 0.7, s * 25.4)
		for i, (y, z) in enumerate([(-130, 4), (-54, 4), (60, 4)]):
			dome("Body_pin%d_%d" % (i, s), (s * 25.6, y, z), 3.4, "steel", s, 0.22)
	plate("Body_pad", [(-428, -100, 4), (-430, 18, 6), (-442, 16, 6), (-440, -98, 6)], 50, "rubber", 3.0)
	for i in range(10):
		box("Body_padline%d" % i, -446, -436, -90 + i * 11, -88 + i * 11, 46, "dark", 0.4)
	box("Body_release", -96, -84, -50, -36, 32, "black", 1.6) # magazine catch, behind the well
	# the grip and its big guard, in front of the magazine
	loft("Grip", [(-40, -30, 14.6, 25, 3.2), (-44, -50, 14.2, 21.5, 2.8), (-53, -74, 14.2, 19.5, 2.5), (-63, -101, 14.6, 20.0, 2.5), (-72, -126, 15.2, 22, 2.8), (-74, -133, 14.4, 21, 3.1)], "olive", 110, round_end=3)
	grip_ribs("olive", 14.2, 8)
	guard = plate("Trigger_guard", [(-14, -30), (-12, -40, 4), (-40, -112, 8), (-50, -136, 10), (-30, -146, 10), (70, -140, 14), (96, -100, 18), (104, -24)], 14, "olive", 2.2)
	cut(guard, plate("gh", [(-2, -38, 6), (-30, -112, 8), (-34, -132, 8), (62, -132, 10), (86, -96, 14), (92, -36, 4)], 30, None, 0))
	blade(z=-30)
	rod("Body_safety", (-28, -8, -14), (28, -8, -14), 4.4, "black", 24) # the cross-bolt over the grip
	for s in (1, -1):
		lathe("Body_safetycap%d" % s, [(0, 5.6), (s * 2.0, 5.6)], "red" if s > 0 else "black", axis="x", at=(s * 28, -8, -14), n=24)
	# a rail along the top with the red-dot sight
	rail("Rail", -230, 104, 30, "black")
	reflex(-150, -84, 38)
	# barrel, its short handguard and the front grip
	lathe("Barrel", [(118, 10.6), (126, 10.6), (127, 9.0), (360, 9.0), (361, 9.8), (380, 9.8)], "blued")
	hg = loft("Guard", [(120, -2, 22, 26, 3.8), (124, -2, 24, 28, 3.6), (250, -2, 23, 27, 3.6), (256, -2, 20, 24, 3.8)], "olive_dark", 60, 72, upright=True)
	for s in (1, -1):
		for i in range(5):
			lathe("Guard_vent%d_%d" % (i, s), [(0, 4.4), (s * 0.8, 4.4)], "dark", axis="x", at=(s * 24.2, 146 + i * 22, 6), n=24)
	rail_under("Guard_rail", 132, 248, -28, "black")
	loft("Fore", [(196, -40, 13, 15, 3), (200, -70, 12, 14, 2.6), (204, -104, 13, 15, 2.6), (206, -112, 12, 14, 3)], "olive", 60, 48, round_end=3)
	box("Fore_clamp", 178, 222, -42, -28, 30, "black", 1.6)
	for i in range(5):
		lathe("Fore_ring%d" % i, [(-52 - i * 11, 14.6), (-55 - i * 11, 14.6)], "olive_dark", axis="z", at=(0, 202, 0), n=40)
	lathe("Barrel_hider", [(378, 10.4), (380, 11.6), (416, 11.6), (418, 10.4)], "black", n=64)
	for k in range(6):
		a = math.radians(30 + 60 * k)
		rod("Barrel_slot%d" % k, (10.8 * math.cos(a), 388, 10.8 * math.sin(a)), (10.8 * math.cos(a), 410, 10.8 * math.sin(a)), 1.8, "dark", 14)
	lathe("Barrel_bore", [(417, 5.2), (418.8, 5.2)], "dark")
	box("Barrel_block", 300, 330, -16, 12, 22, "blued", 2.0)
	# the charging handle on the left, the curved magazine behind the grip
	box("Handle_slot", 20, 100, 8, 16, 2, "dark", 0, -25.4)
	rod("Handle_arm", (-24, 90, 12), (-44, 90, 12), 4.0, "black")
	lathe("Handle_knob", [(-44, 6.4), (-52, 7.4), (-58, 6.4)], "black", axis="x", at=(0, 90, 12), n=32)
	curved_mag([(-133, -34), (-132, -70), (-128, -108), (-120, -146), (-108, -182), (-102, -196)], 10.6, 27.5, (-16, -5, 5, 16), 2.0, "poly", "black")


def battle():
	# grey steel receiver, its dust cover, a peep sight at the back
	rec = loft("Receiver", [(-96, 4, 13.5, 19.0, 2.8), (-92, 4, 14.4, 20.4, 2.6), (150, 4, 14.4, 20.4, 2.6), (156, 4, 13.6, 19.0, 2.8)], "park", 70, 96, upright=True)
	cut(rec, box("port", 20, 96, -4, 14, 16, None, 0, 14))
	box("Receiver_carrier", 18, 98, -4, 15, 18, "steel", 1.4, 4)
	plate("Receiver_cover", [(-92, 18, 2), (146, 18, 2), (146, 26, 4), (-86, 27, 6)], 24, "park", 1.4)
	for i in range(6):
		box("Receiver_coverrib%d" % i, -60 + i * 26, -50 + i * 26, 25, 28, 16, "park", 0.8)
	box("Receiver_stamp", -20, 40, -12, -4, 1, "dark", 0, 14.6)
	ps = plate("Sight_peep", [(-90, 26), (-62, 26), (-64, 54, 4), (-86, 54, 4)], 16, "black", 1.2)
	cut(ps, lathe("hole", [(-120, 3.0), (-40, 3.0)], None, z=46, n=28))
	for s in (1, -1):
		plate("Sight_peepear%d" % s, [(-92, 26), (-60, 26), (-64, 58, 5), (-88, 58, 5)], 2.6, "black", 0.8, s * 10.6)
	# the folding charging handle on the left, the selector
	box("Handle_slot", 60, 140, 4, 12, 2, "dark", 0, -14.8)
	rod("Handle_arm", (-15, 128, 8), (-32, 128, 8), 3.6, "steel")
	plate("Handle_knob", [(118, 2, 3), (140, 2, 3), (142, 16, 3), (118, 14, 3)], 7, "black", 1.4, -36)
	lathe("Lower_selector", [(0, 7.6), (-2.6, 7.6), (-3.4, 6.6)], "steel", axis="x", at=(-15, -36, -20), n=40)
	plate("Lower_selectorlever", [(-36, -20, 2), (-14, -12, 2), (-12, -16, 2), (-34, -26, 3)], 3.2, "steel", 0.8, -18.4)
	# lower half, the well, the grip
	plate("Lower", [(-94, -14), (120, -14), (120, -30, 4), (104, -40, 4), (-20, -42, 3), (-60, -38, 8), (-94, -26, 6)], 25, "park", 2.4, seg=4)
	well = plate("Lower_well", [(30, -16), (100, -16), (100, -54, 3), (32, -54, 3)], 30, "park", 2.4, seg=4)
	cut(well, box("wellhole", 36, 94, -90, -48, 24, None, 0))
	plate("Lower_catch", [(100, -30, 2), (112, -30, 2), (114, -56, 3), (104, -60, 3)], 14, "black", 1.4)
	guard = plate("Trigger_guard", [(-30, -38), (-28, -62, 6), (-16, -74, 8), (26, -72, 10), (36, -54, 6), (36, -38)], 12, "park", 1.8)
	cut(guard, plate("gh", [(-22, -42, 3), (-21, -58, 6), (-12, -68, 6), (22, -66.4, 8), (31, -52, 5), (31, -42, 3)], 30, None, 0))
	blade(z=-40)
	loft("Grip", [(-40, -36, 14.6, 25, 3.2), (-44, -50, 14.2, 21.5, 2.8), (-53, -74, 14.2, 19.5, 2.5), (-63, -101, 14.6, 20.0, 2.5), (-72, -126, 15.2, 22, 2.8), (-74, -133, 14.4, 21, 3.1)], "poly", 110, round_end=3)
	grip_ribs("poly", 14.2, 8)
	# a long fixed stock with a cheek rest, its rubber pad
	st = plate("Stock", [(-92, 20, 6), (-92, -30, 6), (-200, -50, 20), (-400, -92, 10), (-470, -100, 6), (-472, 30, 10), (-420, 34, 30), (-200, 30, 30)], 40, "poly", 6.0, seg=6)
	cut(st, plate("sg", [(-330, -26, 10), (-420, -26, 10), (-420, -76, 10), (-360, -70, 12)], 60, None, 0))
	for s in (1, -1):
		shift_x(loft("Stock_cheek%d" % s, [(-220, 20, 6, 10, 2.6), (-240, 24, 8, 13, 2.5), (-400, 26, 8, 13, 2.5), (-420, 22, 6, 10, 2.6)], "poly", 40, 48, upright=True), s * 15)
		lathe("Stock_swivel%d" % s, [(0, 5.4), (s * 1.6, 5.4), (s * 2.2, 4.4)], "steel", axis="x", at=(s * 20, -440, -80), n=32)
	plate("Stock_pad", [(-470, -100, 4), (-472, 32, 6), (-486, 30, 6), (-484, -98, 6)], 42, "rubber", 3.2)
	for i in range(10):
		box("Stock_padline%d" % i, -490, -480, -90 + i * 12, -88 + i * 12, 38, "dark", 0.4)
	# the handguard with long vents, the barrel, the gas block with its plug, the front sight and a long hider
	hg = loft("Guard", [(158, -2, 24.0, 26.0, 3.2), (164, -2, 26.4, 28.4, 3.0), (390, -2, 25.4, 27.6, 3.0), (400, -2, 23.0, 25.0, 3.2)], "poly", 110, 96, upright=True)
	for s in (1, -1):
		for i in range(6):
			g = loft("hv%d_%d" % (i, s), [(184 + i * 34, 4, 2.0, 3.0, 2.4), (188 + i * 34, 4, 3.4, 4.0, 2.4), (206 + i * 34, 4, 3.4, 4.0, 2.4), (210 + i * 34, 4, 2.0, 3.0, 2.4)], None, 14, 24, upright=True)
			for v in g.data.vertices:
				v.co.x += s * 26.6 * K
			cut(hg, g)
	lathe("Guard_cap", [(398, 18), (400, 22), (406, 22), (408, 18)], "park", n=64)
	lathe("Barrel", [(400, 10.4), (560, 9.6), (561, 10.4), (590, 10.4)], "blued")
	box("Barrel_gas", 420, 470, -14, 30, 26, "park", 2.4)
	lathe("Barrel_plug", [(470, 8.4), (486, 8.4), (488, 7.0)], "steel", z=18, n=40)
	lathe("Barrel_plugknob", [(0, 4.0), (-6, 4.0), (-7, 3.0)], "steel", axis="x", at=(-13, 478, 18), n=24)
	tw = plate("Tower", [(520, -14, 3), (548, -14, 3), (548, 30, 3), (542, 56, 3), (526, 56, 3), (520, 30, 3)], 16, "black", 1.6)
	cut(tw, plate("th", [(528, 28, 2), (540, 28, 2), (538, 52, 2), (530, 52, 2)], 40, None, 0))
	plate("Tower_post", [(532, 36), (536, 36), (535.4, 50), (532.6, 50)], 2.6, "black", 0.3)
	for s in (1, -1):
		plate("Tower_ear%d" % s, [(524, 40), (544, 40), (542, 60, 3), (526, 60, 3)], 2.6, "black", 0.8, s * 7.4)
	lathe("Barrel_hider", [(588, 11.2), (590, 12.6), (650, 12.6), (652, 11.4)], "black", n=64)
	for k in range(8):
		a = math.radians(22.5 + 45 * k)
		rod("Barrel_slot%d" % k, (12.0 * math.cos(a), 598, 12.0 * math.sin(a)), (12.0 * math.cos(a), 644, 12.0 * math.sin(a)), 1.9, "dark", 14)
	lathe("Barrel_bore", [(651, 5.8), (652.8, 5.8)], "dark")
	rod("Barrel_sling", (-12, 505, -16), (12, 505, -16), 2.6, "steel", 20)
	# the straight twenty-round magazine
	plate("Mag_body", [(40, -40, 2), (94, -40, 2), (100, -150, 3), (44, -152, 3)], 26, "magsteel", 2.0)
	for s in (1, -1):
		plate("Mag_rib%d" % s, [(52, -64, 3), (86, -64, 3), (90, -138, 3), (56, -138, 3)], 1.6, "magsteel", 0.8, s * 13.4)
	plate("Mag_floor", [(42, -150, 2), (102, -148, 2), (104, -158, 3), (40, -160, 3)], 30, "magsteel", 1.6)


def pdw():
	# a short upper with a rail all along the top, its T handle at the back
	up = loft("Receiver", [(-80, 6, 13.6, 18.0, 3.0), (-76, 6, 14.6, 19.4, 2.8), (150, 6, 14.6, 19.4, 2.8), (156, 6, 13.6, 18.0, 3.0)], "black", 60, 96, upright=True)
	cut(up, box("port", 10, 60, -6, 14, 16, None, 0, 14))
	box("Receiver_bolt", 8, 62, -6, 15, 18, "steel", 1.4, 4)
	rail("Rail", -78, 152, 24, "black")
	plate("Handle", [(-96, 12, 2), (-80, 12), (-80, 20), (-96, 20, 2)], 40, "black", 2.0)
	holo(-40, 40, 32)
	# the polymer lower: the grip holds the long magazine
	plate("Lower", [(-82, -12), (148, -12), (148, -24, 4), (120, -32, 6), (14, -34, 3), (-30, -30, 4), (-82, -26, 6)], 30, "poly", 2.8, seg=5)
	loft("Grip", [(-6, -30, 16.0, 26, 3.4), (-12, -46, 15.6, 23.5, 3.0), (-22, -74, 15.4, 21.5, 2.8), (-32, -102, 15.8, 22, 2.8), (-40, -124, 16.4, 23, 3.0), (-42, -130, 15.6, 22, 3.1)], "poly", 100, round_end=3)
	grip_ribs("poly", 15.4, 7, (-14, -44))
	guard = plate("Trigger_guard", [(-4, -32), (-2, -44, 4), (6, -66, 10), (52, -68, 14), (64, -50, 8), (64, -32)], 13, "poly", 2.0)
	cut(guard, plate("gh", [(4, -36, 3), (12, -60, 8), (48, -62, 10), (58, -48, 6), (58, -36, 3)], 30, None, 0))
	plate("Trigger_blade", [(22, -32), (32, -32), (31, -42, 6), (34, -54, 2), (29, -55, 2), (26, -44, 6)], 7, "steel", 1.2)
	for s in (1, -1):
		lathe("Lower_selector%d" % s, [(0, 7.0), (s * 2.6, 7.0), (s * 3.4, 6.0)], "black", axis="x", at=(s * 15.6, -22, -20), n=40)
		plate("Lower_selectorlever%d" % s, [(-24, -14, 2), (-6, -10, 2), (-6, -14, 2), (-24, -24, 2)], 3.2, "black", 0.8, s * 18.6)
		dome("Lower_pin%d" % s, (s * 15.4, 130, -22), 3.4, "steel", s, 0.2)
	plate("Mag_body", [(6, -40, 2), (-26, -40, 2), (-75, -178, 2), (-43, -178, 2)], 15, "magsteel", 1.0)
	plate("Mag_floor", [(-39, -176, 2), (-79, -176, 2), (-81, -186, 3), (-41, -186, 3)], 20, "magsteel", 1.6)
	box("Lower_catch", -6, 6, -48, -36, 31, "black", 1.4)
	# the folding front grip, a short barrel and its hider
	box("Fore_hinge", 96, 136, -40, -28, 24, "black", 1.6)
	loft("Fore", [(112, -36, 11.5, 13, 3), (114, -60, 11, 12.5, 2.6), (116, -90, 11.5, 13, 2.6), (117, -98, 11, 12, 3)], "poly", 60, 48, round_end=3)
	for i in range(4):
		lathe("Fore_ring%d" % i, [(-48 - i * 11, 13.1), (-51 - i * 11, 13.1)], "dark", axis="z", at=(0, 114.6, 0), n=36)
	lathe("Barrel", [(150, 9.0), (226, 9.0)], "blued")
	lathe("Barrel_hider", [(224, 10.4), (226, 12.4), (262, 12.4), (264, 10.6)], "black", n=64)
	for k in range(4):
		a = math.radians(45 + 90 * k)
		rod("Barrel_slot%d" % k, (11.6 * math.cos(a), 232, 11.6 * math.sin(a)), (11.6 * math.cos(a), 256, 11.6 * math.sin(a)), 2.0, "dark", 14)
	lathe("Barrel_bore", [(263, 4.8), (264.8, 4.8)], "dark")
	plate("Front", [(132, 24), (150, 24), (148, 36, 2), (134, 36, 2)], 12, "black", 1.0) # folded back-up sight
	# the sliding stock: two rods and a butt plate
	for s in (1, -1):
		rod("Stock_rod%d" % s, (s * 9, -80, -4), (s * 9, -230, -4), 4.4, "black", 24)
	plate("Stock", [(-226, 18, 6), (-240, 18, 6), (-244, -64, 6), (-226, -64, 6)], 40, "poly", 3.0)
	plate("Stock_pad", [(-240, 20, 4), (-252, 20, 4), (-254, -66, 4), (-240, -66, 4)], 42, "rubber", 2.4)
	box("Stock_latch", -100, -84, -16, 4, 26, "poly", 1.6)


def double():
	# two barrels side by side, a rib between them with a bead at the front, the lug underneath
	for s in (1, -1):
		lathe("Barrels_tube%d" % s, [(34, 12.8), (60, 12.6), (300, 11.0), (700, 10.4), (702, 9.8)], "blued", x=s * 12.0)
		lathe("Barrels_bore%d" % s, [(701, 8.6), (702.8, 8.6)], "dark", x=s * 12.0)
	rb = plate("Barrels_rib", [(40, 6), (700, 6), (700, 14.6, 1), (40, 15.6, 1)], 7, "blued", 0.5)
	for i in range(80):
		box("Barrels_ribline%d" % i, 60 + i * 8, 61 + i * 8, 14.4, 15.2, 5, "dark", 0)
	lathe("Barrels_bead", [(0, 1.8), (2.6, 1.8), (3.0, 1.0)], "brass", axis="z", at=(0, 690, 14.6), n=20)
	plate("Barrels_under", [(40, -6), (700, -6), (700, -12, 1), (40, -14, 1)], 7, "blued", 0.5)
	plate("Barrels_lug", [(34, -8, 2), (100, -8, 2), (96, -34, 6), (44, -36, 4)], 16, "blued", 1.6)
	plate("Barrels_breech", [(30, -16, 2), (44, -16, 2), (44, 18, 3), (30, 18, 3)], 46, "blued", 1.4)
	for s in (1, -1):
		lathe("Barrels_ejector%d" % s, [(29.4, 3.4), (30.4, 3.4)], "steel", x=s * 21, z=-9, n=20)
	# the walnut fore-end under the barrels, checkered, its latch
	fe = loft("Barrels_fore", [(110, -20, 18, 12, 3.0), (120, -22, 22, 15, 2.8), (300, -22, 22, 15, 2.8), (330, -20, 18, 12, 3.0)], "walnut", 80, 72, upright=True)
	for s in (1, -1):
		plate("Barrels_check%d" % s, [(150, -30, 4), (290, -30, 4), (290, -14, 4), (150, -14, 4)], 1.0, "stock", 0.4, s * 22.4)
	box("Barrels_latch", 200, 222, -38, -32, 8, "steel", 1.0)
	plate("Barrels_iron", [(100, -14, 3), (126, -14, 3), (126, -34, 3), (100, -30, 3)], 30, "nickel", 1.4)
	# the action: polished steel with an engraved side, the hinge, the top lever, the safety
	act = plate("Action", [(-70, 18, 4), (34, 18, 3), (34, -30, 4), (-10, -36, 6), (-60, -36, 10), (-80, -10, 8)], 48, "nickel", 2.4, seg=4)
	for s in (1, -1):
		plate("Action_panel%d" % s, [(-58, 10, 6), (24, 10, 4), (24, -24, 4), (-50, -28, 10)], 1.0, "steel", 0.5, s * 24.4)
		for i in range(5):
			box("Action_scroll%d_%d" % (i, s), -40 + i * 14, -32 + i * 14, -14 + (i % 2) * 6, -12 + (i % 2) * 6, 1.0, "dark", 0.2, s * 25.0)
	lathe("Action_hinge", [(-26, 6.4), (26, 6.4)], "steel", axis="x", at=(0, 40, -24), n=32)
	plate("Lever", [(-56, 18, 2), (-74, 20, 3), (-96, 28, 4), (-100, 36, 3), (-88, 36, 3), (-72, 26, 2), (-56, 26, 2)], 12, "nickel", 1.4)
	box("Action_safety", -118, -104, 24, 30, 8, "nickel", 1.0)
	plate("Action_tang", [(-70, 18, 2), (-130, 14, 6), (-128, 22, 4), (-70, 26, 2)], 16, "nickel", 1.0)
	# two triggers in one long guard
	guard = plate("Trigger_guard", [(-60, -32), (-58, -48, 6), (-44, -64, 12), (20, -64, 14), (34, -48, 8), (34, -32)], 10, "nickel", 1.5)
	cut(guard, plate("gh", [(-52, -36, 3), (-48, -52, 8), (-38, -59, 10), (16, -59, 10), (28, -46, 6), (28, -36, 3)], 30, None, 0))
	for i, y in enumerate((-22, 4)):
		plate("Trigger_blade%d" % i, [(y, -34), (y + 8, -34), (y + 7, -42, 6), (y + 10, -52, 2), (y + 5, -53, 2), (y + 2, -44, 6)], 6, "nickel", 1.2)
	# the walnut stock: a half pistol grip, checkered, a dark rubber pad
	st = plate("Stock", [(-72, 20, 4), (-150, 14, 20), (-440, -28, 10), (-452, -36, 4), (-452, -150, 6), (-430, -150, 10), (-200, -88, 30), (-150, -90, 24), (-122, -80, 20), (-96, -44, 16), (-70, -36, 4)], 44, "walnut", 7.0, seg=6)
	for s in (1, -1):
		plate("Stock_check%d" % s, [(-110, -42, 8), (-160, -40, 8), (-170, -80, 8), (-126, -78, 8)], 1.0, "stock", 0.4, s * 21.6)
	lathe("Stock_cap", [(0, 14), (-3, 14), (-4, 12)], "steel", axis="z", at=(0, -142, -90), n=36)
	plate("Stock_pad", [(-450, -34, 6), (-452, -152, 6), (-470, -150, 6), (-468, -32, 6)], 44, "rubber", 3.2)
	rod("Stock_swivel", (-4, -380, -141), (4, -380, -141), 5.2, "steel", 20)


def mpistol():
	# a steel slide with a compensator in front, a polymer frame, a long magazine far out of the grip
	sl = loft("Slide_body", [(-66, 3, 11.6, 11.4, 4.6), (-64, 3, 12.2, 12.2, 4.4), (108, 3, 12.2, 12.2, 4.4), (112, 3, 11.4, 11.4, 4.6)], "black", 60, 96, upright=True)
	cut(sl, box("under", -80, 130, -30, -8.6, 60, None, 0), box("port", 14, 46, -1.5, 22, 16, None, 0, 10),
		*[plate("sr%d_%d" % (i, s), [(y, -6.6), (y + 1.1, -6.6), (y + 2.9, 10.6), (y + 1.8, 10.6)], 1.7, None, 0, s * 12.4)
			for i, y in enumerate(np.arange(-61, -35, 2.6)) for s in (1, -1)])
	lathe("Barrel", [(-12, 7.6), (112, 7.6)], "steel")
	lathe("Barrel_hood", [(10, 9.3), (46, 9.3)], "steel", z=0.6)
	comp = plate("Comp", [(110, 15, 3), (152, 15, 4), (154, -20, 4), (110, -20, 3)], 24, "black", 2.0)
	cut(comp, *[box("cp%d" % i, 120 + i * 9, 125 + i * 9, 8, 40, 14, None, 0) for i in range(3)])
	lathe("Comp_bore", [(153, 5.0), (155, 5.0)], "dark")
	rs = plate("Slide_rear", [(-62, 12), (-44, 12), (-46, 16, 2), (-52, 20.4, 1), (-61, 20.4, 1)], 20, "black", 0.9)
	cut(rs, box("notch", -70, -30, 16.4, 30, 3.8, None, 0))
	for s in (1, -1):
		lathe("Slide_dot%d" % s, [(-61.9, 1.1), (-61.2, 1.1)], "white", z=17.4, x=s * 5.6, n=20)
	plate("Slide_front", [(92, 13), (106, 13), (104, 19.6, 1), (99, 20.2, 1)], 3.4, "black", 0.4)
	lathe("Slide_dotf", [(94.6, 1.0), (96.4, 1.0)], "white", z=17.6, n=20)
	plate("Slide_switch", [(-60, 8, 2), (-44, 8, 2), (-44, 15, 2), (-60, 15, 2)], 3, "red", 0.8, -13.6) # the fire selector
	fr = plate("Frame", [(-66, -8.4), (100, -8.4), (100, -22.6, 4), (-4, -23, 4), (-12, -36, 8), (-40, -121, 3), (-88, -121, 4), (-85, -101, 12), (-66, -44, 16), (-70, -29, 9), (-90, -19, 3.5), (-89, -13.5, 3), (-74, -11.5, 12), (-70, -8.4, 2)], 23.6, "poly", 2.6, seg=5)
	rail_under("Frame_rail", 44, 98, -22.6, "poly", 20)
	for s in (1, -1):
		plate("Grip_%d" % s, [(-21, -38, 5), (-40, -34, 8), (-62, -39, 8), (-68, -60, 30), (-85, -113, 4), (-44, -116, 4), (-26, -62, 40)], 2.0, "poly", 1.2, s * 12.4, seg=5)
		for i in range(5):
			box("Grip_stip%d_%d" % (i, s), -56 + i * 6, -52 + i * 6, -96, -52, 0.6, "dark", 0.2, s * 13.6)
	guard = plate("Trigger_guard", [(-12, -21), (-7, -32, 4), (-2, -49.5, 14), (41, -49.5, 20), (46, -21)], 10.5, "poly", 1.5)
	cut(guard, plate("gh", [(-3, -24.6, 2), (2, -45.2, 10), (36.6, -45.2, 16.5), (40.8, -24.6, 2)], 30, None, 0))
	plate("Trigger_blade", [(2, -23), (11, -23), (10, -34, 8), (13, -43.6, 2), (8.5, -44.2, 2), (4.5, -34, 8)], 6.6, "steel", 1.2)
	lathe("Frame_catch", [(0, 5.0), (-3.0, 5.0), (-3.8, 4.2)], "black", axis="x", at=(-11.4, -19, -31), n=36)
	plate("Frame_stop", [(-14, -11.4, 1.5), (24, -11, 2), (30, -15, 4), (24, -19.4, 4), (2, -17, 3), (-14, -18.6, 2)], 3.4, "black", 0.9, -12.6)
	# thirty-three rounds: the magazine hangs a hand's width out of the grip
	plate("Mag_body", [(-22, -30, 2), (-54, -30, 2), (-111, -202), (-79, -202)], 14.6, "magsteel", 1.0)
	for s in (1, -1):
		plate("Mag_window%d" % s, [(-70, -130, 2), (-82, -130, 2), (-98, -180, 2), (-86, -180, 2)], 1.0, "dark", 0.3, s * 7.6)
	plate("Mag_floor", [(-75, -200, 1), (-115, -198, 1), (-117, -208, 2), (-77, -210, 3)], 20, "poly", 1.6)


def cannon():
	# a golden slide and a heavy fixed barrel, three-sided on top, with a rail and a ported muzzle
	sl = loft("Slide_body", [(-92, 6, 14.0, 16.0, 3.6), (-88, 6, 15.0, 17.0, 3.4), (34, 6, 15.0, 17.0, 3.4), (38, 6, 14.0, 16.0, 3.6)], "brass", 50, 96, upright=True)
	cut(sl, box("port", 0, 34, 2, 26, 20, None, 0, 12),
		*[plate("sr%d_%d" % (i, s), [(y, -6), (y + 1.4, -6), (y + 3.4, 16), (y + 2.0, 16)], 1.9, None, 0, s * 15.0)
			for i, y in enumerate(np.arange(-86, -56, 3.2)) for s in (1, -1)])
	bl = loft("Barrel_block", [(34, 4, 13.6, 17.0, 2.6), (38, 4, 14.6, 18.4, 2.4), (156, 4, 14.6, 18.4, 2.4), (160, 4, 13.8, 17.4, 2.6)], "brass", 50, 96, upright=True)
	prism("Barrel_roof", 40, 156, [(-14.2, 14), (14.2, 14), (6.4, 25), (-6.4, 25)], "brass", 1.2) # three-sided on top
	for s in (1, -1):
		for i in range(3):
			box("Barrel_port%d_%d" % (i, s), 138 + i * 6, 141 + i * 6, 18, 23, 2, "dark", 0.3, s * 9.6)
	rail("Barrel_rail", 46, 150, 25, "black", 13, 9)
	lathe("Barrel_bore", [(159, 7.4), (161, 7.4)], "dark", z=0)
	lathe("Barrel_crown", [(157, 9.6), (160.6, 9.0)], "steel")
	plate("Front", [(149, 24), (158, 24), (157, 41.4, 1), (151, 42, 1)], 4.6, "black", 0.4)
	lathe("Front_dot", [(150.4, 1.2), (151.6, 1.2)], "white", z=38.6, n=20)
	rs = plate("Slide_rear", [(-90, 22), (-68, 22), (-70, 30, 2), (-76, 46, 1), (-89, 46, 1)], 26, "black", 0.9)
	cut(rs, box("notch", -100, -60, 41.6, 60, 4.4, None, 0))
	for s in (1, -1):
		lathe("Slide_dot%d" % s, [(-89.9, 1.2), (-89.2, 1.2)], "white", z=38.6, x=s * 7.2, n=20)
		plate("Slide_safety%d" % s, [(-84, 6, 2), (-70, 6, 2), (-70, 12, 2), (-84, 14, 2)], 3.4, "black", 0.8, s * 16.6)
	# a black frame, a wrap-around rubber grip, the exposed hammer
	fr = plate("Frame", [(-88, -10), (130, -10), (130, -22, 4), (-2, -26, 4), (-12, -40, 8), (-46, -132, 3), (-98, -132, 4), (-94, -110, 12), (-76, -50, 16), (-80, -32, 9), (-102, -22, 3.5), (-100, -14, 3), (-94, -10, 2)], 28, "black", 3.0, seg=5)
	for s in (1, -1):
		plate("Grip_%d" % s, [(-20, -42, 5), (-44, -38, 8), (-70, -44, 8), (-78, -66, 30), (-95, -124, 4), (-50, -128, 4), (-30, -66, 40)], 6.6, "rubber", 2.6, s * 16.4, seg=5)
		for i in range(6):
			box("Grip_line%d_%d" % (i, s), -76 + i * 6, -74 + i * 6, -116, -56, 0.8, "dark", 0.2, s * 19.8)
		screw("Frame_pin%d" % s, (s * 15, 100, -16), 2.6, "steel", s)
	plate("Hammer", [(-90, -6), (-100, -4), (-104, 8, 5), (-116, 16, 2), (-114, 21, 2), (-102, 18, 5), (-92, 8, 3)], 8, "black", 1.1)
	guard = plate("Trigger_guard", [(-12, -24), (-6, -36, 4), (0, -56, 14), (50, -56, 20), (56, -24)], 12, "black", 1.6)
	cut(guard, plate("gh", [(-3, -28, 2), (4, -51, 10), (44, -51, 16.5), (50, -28, 2)], 30, None, 0))
	plate("Trigger_blade", [(4, -26), (14, -26), (13, -38, 8), (16, -48, 2), (11, -49, 2), (7, -38, 8)], 7, "steel", 1.2)
	lathe("Frame_catch", [(0, 5.6), (-3.0, 5.6), (-3.8, 4.8)], "steel", axis="x", at=(-14.2, -18, -36), n=36)
	plate("Frame_stop", [(-20, -13, 1.5), (30, -12, 2), (36, -17, 4), (30, -21, 4), (-20, -20, 2)], 3.6, "black", 0.9, -14.6)
	plate("Mag_body", [(-24, -34, 2), (-62, -34, 2), (-96, -132), (-52, -132)], 17, "magsteel", 1.0)
	plate("Mag_floor", [(-48, -131, 1), (-100, -131, 1), (-102, -140, 2), (-50, -141, 3)], 24, "magsteel", 1.6)


# ------------------------------------------------------------------ pictures

def studio(size, samples):
	sc = bpy.context.scene
	sc.render.engine = "CYCLES"
	sc.cycles.samples = samples
	sc.cycles.use_denoising = True
	pr = bpy.context.preferences.addons["cycles"].preferences
	for t in ("OPTIX", "CUDA", "HIP", "ONEAPI"):
		try:
			pr.compute_device_type = t
			pr.get_devices()
			if any(d.type == t for d in pr.devices):
				for d in pr.devices:
					d.use = True
				sc.cycles.device = "GPU"
				break
		except TypeError:
			pass
	sc.render.resolution_x = sc.render.resolution_y = size
	sc.render.film_transparent = False
	sc.view_settings.view_transform = "Standard"
	w = bpy.data.worlds.new("w")
	sc.world = w
	w.use_nodes = True
	nt = w.node_tree
	nt.nodes.clear()
	o = nt.nodes.new("ShaderNodeOutputWorld")
	lp = nt.nodes.new("ShaderNodeLightPath")
	mx = nt.nodes.new("ShaderNodeMixShader")
	# the gun is lit by a soft bright room with a gradient; the camera sees plain white
	tc = nt.nodes.new("ShaderNodeTexCoord")
	sp = nt.nodes.new("ShaderNodeSeparateXYZ")
	rp = nt.nodes.new("ShaderNodeValToRGB")
	e = rp.color_ramp.elements
	e[0].position, e[0].color = 0.15, (0.20, 0.20, 0.21, 1)
	e[1].position, e[1].color = 0.85, (1.25, 1.25, 1.28, 1)
	mr = nt.nodes.new("ShaderNodeMapRange")
	mr.inputs["From Min"].default_value = -1
	a, b = nt.nodes.new("ShaderNodeBackground"), nt.nodes.new("ShaderNodeBackground")
	b.inputs[0].default_value = (1, 1, 1, 1)
	b.inputs[1].default_value = 1.0
	nt.links.new(tc.outputs["Generated"], sp.inputs[0])
	nt.links.new(sp.outputs["Z"], mr.inputs["Value"])
	nt.links.new(mr.outputs[0], rp.inputs[0])
	nt.links.new(rp.outputs[0], a.inputs[0])
	a.inputs[1].default_value = float(OPT.get("sky", 0.95))
	nt.links.new(lp.outputs["Is Camera Ray"], mx.inputs[0])
	nt.links.new(a.outputs[0], mx.inputs[1])
	nt.links.new(b.outputs[0], mx.inputs[2])
	nt.links.new(mx.outputs[0], o.inputs[0])


def light(d, at, size, power):
	l = bpy.data.lights.new("l", "AREA")
	l.shape = "RECTANGLE"
	l.size, l.size_y, l.energy = size[0], size[1], power
	ob = bpy.data.objects.new("l", l)
	bpy.context.scene.collection.objects.link(ob)
	ob.location = at
	ob.rotation_euler = Vector(d).to_track_quat("-Z", "Y").to_euler()


def shoot(name, size, samples):
	sc = bpy.context.scene
	dg = bpy.context.evaluated_depsgraph_get()
	lo, hi = Vector((9, 9, 9)), Vector((-9, -9, -9))
	for ob in sc.objects:
		if ob.type != "MESH" or ob.hide_render:
			continue
		me = ob.evaluated_get(dg).to_mesh()
		for v in me.vertices:
			for i in range(3):
				lo[i], hi[i] = min(lo[i], v.co[i]), max(hi[i], v.co[i])
	c = (lo + hi) / 2
	print(name, "mm from", [round(v / K) for v in lo], "to", [round(v / K) for v in hi])
	cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
	sc.collection.objects.link(cam)
	sc.camera = cam
	cam.data.type = "ORTHO"
	cam.data.ortho_scale = (hi.y - lo.y) * 1.06
	cam.data.clip_start = 0.01
	views = {"front": (1, 0, 0), "back": (-1, 0, 0), "left": (0, 1, 0), "right": (0, -1, 0)}
	if QUICK:
		views = {"front": (1, 0, 0), "back": (-1, 0, 0), "three": (1, 0.75, 0.45), "top": (0.75, -0.9, 0.9)}
	for v, d in views.items():
		d = Vector(d).normalized()
		cam.location = c + d * 2.5
		cam.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
		for ob in [o for o in sc.objects if o.type == "LIGHT"]:
			bpy.data.objects.remove(ob)
		side = Vector((0, 0, 1)).cross(d).normalized()
		light(-(d + Vector((0, 0, 1.6)) - side * 0.5), c + (d + Vector((0, 0, 1.6)) - side * 0.5) * 0.9, (1.6, 0.35), 13)
		light(-(d * 1.4 + side), c + (d * 1.4 + side) * 0.9, (0.4, 1.2), 5)
		if v in ("front", "back"):
			sc.render.resolution_y = size
		sc.render.filepath = OUT + "%s_%s.png" % (name, v)
		bpy.ops.render.render(write_still=True)


for g in WANT:
	bpy.ops.wm.read_factory_settings(use_empty=True)
	MATS.clear()
	globals()[g]()
	studio(int(OPT.get("size", 1100 if QUICK else 2048)), int(OPT.get("samples", 24 if QUICK else 128)))
	shoot(g, int(OPT.get("size", 1100 if QUICK else 2048)), 0)
	bpy.ops.wm.save_as_mainfile(filepath=OUT + g + ".blend")
