class_name FlavorThings
extends MapDetail.Batch
## The small built things of MapFlavor (1.25.0): hand dryers, hooks with vests on them, dart boards, bells, bird boxes,
## flags and lights on strings. Looks only. All of one map go into one mesh per surface. Nothing here may look like
## something a prop can turn into, or hunters would shoot at scenery; and what rings when it is hit is in MapSounds.

## On a wall: width, height, middle height, how far it stands out (metres).
const ON_WALLS := {
	"dryer": [0.3, 0.34, 1.3, 0.2], "soap": [0.12, 0.2, 1.22, 0.11], "towels": [0.3, 0.38, 1.4, 0.13], "mirror": [0.56, 0.8, 1.6, 0.05],
	"mirror_wide": [1.5, 0.8, 1.6, 0.05], "phone": [0.2, 0.34, 1.5, 0.13], "alarm": [0.22, 0.22, 2.4, 0.1], "bell": [0.3, 0.34, 2.6, 0.14],
	"horn": [0.3, 0.3, 3.0, 0.34], "fuses": [0.5, 0.66, 1.6, 0.14], "pipes": [0.5, 2.3, 1.3, 0.14], "darts": [0.9, 0.9, 1.73, 0.06],
	"vests": [1.1, 0.8, 1.5, 0.14], "helmets": [1.2, 0.3, 1.85, 0.26], "keys": [0.6, 0.5, 1.55, 0.09], "hose": [0.62, 0.62, 1.3, 0.2],
	"exit": [0.46, 0.2, 2.6, 0.05], "camera": [0.16, 0.2, 2.9, 0.3], "fish": [0.7, 0.36, 1.75, 0.13], "cuckoo": [0.34, 0.6, 1.9, 0.18],
	"plates": [1.1, 0.34, 1.9, 0.04], "utensils": [0.9, 0.4, 1.6, 0.08], "towel_rail": [0.7, 0.7, 1.4, 0.1], "cups": [1.0, 0.36, 1.95, 0.2],
	"birdbox": [0.22, 0.36, 2.2, 0.2], "fairy_door": [0.24, 0.34, 0.2, 0.06], "bugs": [0.6, 0.8, 1.4, 0.14], "ring": [0.7, 0.7, 1.5, 0.12],
	"sconce": [0.18, 0.34, 2.05, 0.16], "gong": [0.7, 0.8, 1.6, 0.14], "rackets": [0.7, 0.7, 1.8, 0.05], "hats": [1.1, 0.26, 1.85, 0.22],
	"oar": [2.2, 0.5, 2.3, 0.05], "valve": [0.5, 0.5, 1.2, 0.2], "paper_roll": [0.16, 0.14, 0.75, 0.13], "baffles": [2.0, 1.0, 1.7, 0.06],
	"letterboxes": [1.2, 0.9, 1.5, 0.16], "shield": [0.5, 0.6, 2.0, 0.07], "globes": [0.3, 0.3, 1.9, 0.2],
}
const WHITE := Color(0.92, 0.92, 0.9)
const STEEL := Color(0.7, 0.72, 0.75)
const INK := Color(0.1, 0.1, 0.11)
const FLAGS := [Color(0.86, 0.25, 0.22), Color(0.95, 0.76, 0.2), Color(0.2, 0.55, 0.72), Color(0.35, 0.66, 0.36), Color(0.93, 0.5, 0.2)]
## A shiny ball shows a plain room that moves as you walk past: a floor, walls with doorways, a ceiling. (Flat
## mirrors are Mirrors.pane: the nearest one shows the real room.)
const MIRROR := """
shader_type spatial;
render_mode diffuse_burley;
void fragment() {
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float h = r.y / max(0.2, length(r.xz));
	float turn = abs(fract(atan(r.x, r.z) * 0.9549 + 0.2) - 0.5);
	vec3 wall = vec3(0.60, 0.62, 0.61) * (0.9 + 0.2 * turn);
	wall = mix(wall, vec3(0.2, 0.22, 0.24), smoothstep(0.375, 0.39, turn) * smoothstep(0.31, 0.29, h));
	vec3 c = mix(vec3(0.30, 0.29, 0.28), wall, smoothstep(-0.44, -0.40, h));
	c = mix(c, vec3(0.84, 0.84, 0.82), smoothstep(0.50, 0.54, h));
	ALBEDO = c * vec3(0.92, 0.99, 1.0);
	ROUGHNESS = 0.06;
	SPECULAR = 0.8;
	METALLIC = 0.25;
}
"""

const LIT := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
void fragment() { ALBEDO = pow(COLOR.rgb, vec3(2.2)) * 1.7; }
"""

var panes: Array = [] # [place, size] of flat mirrors
var _o := Vector3.ZERO
var _b := Basis.IDENTITY


# ---------------------------------------------------------------- shapes; places are measured from the thing's middle

func _st(kind: String) -> SurfaceTool:
	var st: SurfaceTool = tools.get(kind)
	if st == null:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		tools[kind] = st
	return st


func _p(v: Vector3) -> Vector3:
	return _o + _b * v


func tri(kind: String, col: Color, a: Vector3, b: Vector3, c: Vector3, na := Vector3.ZERO, nb := Vector3.ZERO, nc := Vector3.ZERO) -> void:
	var st := _st(kind)
	var flat := (b - a).cross(c - a).normalized()
	st.set_color(col)
	for v: Array in [[a, na], [c, nc], [b, nb]]:
		var n: Vector3 = v[1]
		st.set_normal(flat if n == Vector3.ZERO else n)
		st.add_vertex(v[0])


## Four corners in a ring, anti-clockwise seen from the front.
func sheet(kind: String, col: Color, a: Vector3, b: Vector3, c: Vector3, e: Vector3, both := false) -> void:
	tri(kind, col, a, b, c)
	tri(kind, col, a, c, e)
	if both:
		tri(kind, col, a, c, b)
		tri(kind, col, a, e, c)


func cube(c: Vector3, s: Vector3, col: Color, kind := "painted", turn := Basis.IDENTITY) -> void:
	var h := s * 0.5
	for f: Array in [[Vector3.RIGHT, Vector3.FORWARD, Vector3.UP], [Vector3.LEFT, Vector3.BACK, Vector3.UP], [Vector3.UP, Vector3.RIGHT, Vector3.FORWARD],
			[Vector3.DOWN, Vector3.RIGHT, Vector3.BACK], [Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.LEFT, Vector3.UP]]:
		var m: Vector3 = (f[0] as Vector3) * h
		var a: Vector3 = (f[1] as Vector3) * h
		var b: Vector3 = (f[2] as Vector3) * h
		sheet(kind, col, _p(c + turn * (m - a - b)), _p(c + turn * (m + a - b)), _p(c + turn * (m + a + b)), _p(c + turn * (m - a + b)))


## A round bar or cone between two places (world space), with ends.
func bar(a: Vector3, b: Vector3, ra: float, rb: float, col: Color, kind := "painted", seg := 10, ends := true) -> void:
	var way := (b - a).normalized()
	var side := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
	var up := way.cross(side)
	for i in seg:
		var a0 := TAU * float(i) / float(seg)
		var a1 := TAU * float(i + 1) / float(seg)
		var d0 := side * cos(a0) + up * sin(a0)
		var d1 := side * cos(a1) + up * sin(a1)
		tri(kind, col, a + d0 * ra, b + d1 * rb, b + d0 * rb, d0, d1, d0)
		tri(kind, col, a + d0 * ra, a + d1 * ra, b + d1 * rb, d0, d1, d1)
		if ends and ra > 0.0:
			tri(kind, col, a, a + d1 * ra, a + d0 * ra)
		if ends and rb > 0.0:
			tri(kind, col, b, b + d0 * rb, b + d1 * rb)


func tube(a: Vector3, b: Vector3, r: float, col: Color, kind := "painted", seg := 10) -> void:
	bar(_p(a), _p(b), r, r, col, kind, seg)


func cone(a: Vector3, b: Vector3, ra: float, rb: float, col: Color, kind := "painted", seg := 12) -> void:
	bar(_p(a), _p(b), ra, rb, col, kind, seg)


func rod(a: Vector3, b: Vector3, r: float, col := Color(0.2, 0.2, 0.22)) -> void:
	bar(a, b, r, r, col, "metal", 6, false)


func ball(c: Vector3, r: Vector3, col: Color, kind := "painted", seg := 10) -> void: # (world space)
	var rows := maxi(4, seg / 2 + 1)
	for j in rows:
		for i in seg:
			var v: Array[Vector3] = []
			for k: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				var t := PI * float(k.y) / float(rows)
				var p := TAU * float(k.x) / float(seg)
				v.append(Vector3(sin(t) * cos(p), cos(t), sin(t) * sin(p)))
			var n: Array[Vector3] = []
			for q in v:
				n.append((q / r).normalized())
			if j > 0:
				tri(kind, col, c + v[0] * r, c + v[1] * r, c + v[2] * r, n[0], n[1], n[2])
			if j < rows - 1:
				tri(kind, col, c + v[0] * r, c + v[2] * r, c + v[3] * r, n[0], n[2], n[3])


func orb(c: Vector3, r: float, col: Color, kind := "painted", seg := 10) -> void:
	ball(_p(c), Vector3.ONE * r * _b.get_scale().x, col, kind, seg)


## A ring facing outwards.
func hoop(c: Vector3, r: float, thick: float, col: Color, kind := "painted", seg := 18, from := 0.0, to := TAU) -> void:
	for i in seg:
		var a := from + (to - from) * float(i) / float(seg)
		var b := from + (to - from) * float(i + 1) / float(seg)
		tube(c + Vector3(cos(a), sin(a), 0) * r, c + Vector3(cos(b), sin(b), 0) * r, thick, col, kind, 6)


func disc(c: Vector3, r: float, col: Color, kind := "painted", seg := 20) -> void:
	for i in seg:
		var a := TAU * float(i) / float(seg)
		var b := TAU * float(i + 1) / float(seg)
		tri(kind, col, _p(c), _p(c + Vector3(cos(a), sin(a), 0) * r), _p(c + Vector3(cos(b), sin(b), 0) * r))


## A strip of tape: middle, its way along the wall, the wall's way out.
func slip(c: Vector3, right: Vector3, n: Vector3, w: float, h: float, turn: float, col: Color) -> void:
	var r := right.rotated(n, turn) * w * 0.5
	var u := n.cross(right).normalized().rotated(n, turn) * h * 0.5
	sheet("painted", col, c - r - u, c + r - u, c + r + u, c - r + u)


# ---------------------------------------------------------------- the things

func make(what: String, at: Vector3, basis: Basis) -> void:
	_o = at
	_b = basis
	if not has_method("_" + what):
		push_warning("[PH] flavor: nothing is called %s" % what)
		return
	call("_" + what)
	count += 1


func _dryer() -> void:
	cube(Vector3(0, 0, 0.09), Vector3(0.27, 0.24, 0.18), WHITE, "painted_metal")
	cube(Vector3(0, 0.125, 0.08), Vector3(0.25, 0.02, 0.15), STEEL, "metal")
	cone(Vector3(0, -0.08, 0.1), Vector3(0, -0.18, 0.13), 0.04, 0.035, STEEL, "metal")
	disc(Vector3(0, 0.02, 0.184), 0.035, STEEL, "metal", 14)
	cube(Vector3(0.09, 0.08, 0.183), Vector3(0.02, 0.02, 0.006), Color(0.85, 0.2, 0.15))


func _soap() -> void:
	cube(Vector3(0, 0.02, 0.05), Vector3(0.1, 0.16, 0.09), WHITE, "painted")
	cube(Vector3(0, 0.03, 0.098), Vector3(0.05, 0.09, 0.006), Color(0.55, 0.8, 0.72))
	cube(Vector3(0, -0.075, 0.075), Vector3(0.06, 0.03, 0.06), STEEL, "metal")


func _towels() -> void:
	cube(Vector3(0, 0.02, 0.06), Vector3(0.28, 0.32, 0.12), STEEL, "metal")
	cube(Vector3(0, -0.15, 0.062), Vector3(0.2, 0.06, 0.004), Color(0.96, 0.95, 0.92), "fabric", Basis(Vector3.RIGHT, 0.2))
	cube(Vector3(0, 0.1, 0.123), Vector3(0.06, 0.02, 0.006), INK)


func _mirror(w := 0.56) -> void:
	cube(Vector3(0, 0, 0.012), Vector3(w, 0.8, 0.024), STEEL, "metal")
	panes.append([Transform3D(_b, _p(Vector3(0, 0, 0.027))), Vector2(w - 0.04, 0.76)])


func _mirror_wide() -> void:
	_mirror(1.5)


func _phone() -> void:
	var red := Color(0.72, 0.16, 0.13)
	cube(Vector3(0, 0, 0.035), Vector3(0.17, 0.26, 0.07), red)
	cube(Vector3(0, 0.15, 0.085), Vector3(0.2, 0.05, 0.05), red)
	for s: float in [-1.0, 1.0]:
		cube(Vector3(s * 0.08, 0.135, 0.085), Vector3(0.05, 0.05, 0.065), red)
	for r in 4:
		for c in 3:
			cube(Vector3(-0.04 + c * 0.04, 0.05 - r * 0.035, 0.073), Vector3(0.025, 0.022, 0.01), WHITE)
	var last := Vector3(-0.07, -0.1, 0.05)
	for i in 14: # the coiled cord
		var t := float(i + 1) / 14.0
		var p := Vector3(-0.07 + 0.012 * sin(i * 2.4), -0.1 - 0.16 * sin(t * PI), 0.05 + 0.012 * cos(i * 2.4) + t * 0.03)
		tube(last, p, 0.004, INK, "painted", 5)
		last = p
	MapSounds.toys.append(["phone", _p(Vector3(0, 0.02, 0.06))])


func _alarm() -> void:
	cone(Vector3(0, 0, 0.0), Vector3(0, 0, 0.05), 0.1, 0.095, Color(0.78, 0.12, 0.1), "painted_metal", 20)
	cone(Vector3(0, 0, 0.05), Vector3(0, 0, 0.08), 0.095, 0.02, Color(0.78, 0.12, 0.1), "painted_metal", 20)
	MapSounds.toys.append(["alarm", _p(Vector3(0, 0, 0.05))])


func _bell() -> void: # an old brass bell on a bracket, with a cord
	var brass := Color(0.78, 0.58, 0.22)
	cube(Vector3(0, 0.12, 0.01), Vector3(0.08, 0.1, 0.02), INK, "metal")
	tube(Vector3(0, 0.15, 0.0), Vector3(0, 0.15, 0.14), 0.01, INK, "metal", 8)
	cone(Vector3(0, 0.13, 0.12), Vector3(0, 0.06, 0.12), 0.02, 0.06, brass, "metal", 18)
	cone(Vector3(0, 0.06, 0.12), Vector3(0, -0.02, 0.12), 0.06, 0.075, brass, "metal", 18)
	cone(Vector3(0, -0.02, 0.12), Vector3(0, -0.045, 0.12), 0.075, 0.11, brass, "metal", 18)
	orb(Vector3(0, -0.05, 0.12), 0.02, INK, "metal", 8)
	tube(Vector3(0, -0.06, 0.12), Vector3(0, -0.26, 0.12), 0.005, Color(0.8, 0.75, 0.6), "fabric", 5)
	orb(Vector3(0, -0.27, 0.12), 0.015, Color(0.75, 0.2, 0.15), "painted", 8)
	MapSounds.toys.append(["bell", _p(Vector3(0, 0.03, 0.12))])


func _horn() -> void: # a tannoy
	cube(Vector3(0, 0, 0.02), Vector3(0.08, 0.12, 0.04), STEEL, "metal")
	tube(Vector3(0, 0, 0.04), Vector3(0, -0.02, 0.12), 0.03, Color(0.8, 0.8, 0.76), "painted_metal")
	cone(Vector3(0, -0.02, 0.1), Vector3(0, -0.06, 0.32), 0.035, 0.14, Color(0.86, 0.86, 0.82), "painted_metal", 18)
	disc(Vector3(0, -0.05, 0.24), 0.06, INK, "painted", 12)
	MapSounds.toys.append(["horn", _p(Vector3(0, -0.04, 0.2))])


func _fuses() -> void:
	cube(Vector3(0, 0, 0.06), Vector3(0.44, 0.6, 0.12), Color(0.62, 0.64, 0.6), "painted_metal")
	cube(Vector3(0, 0, 0.124), Vector3(0.38, 0.54, 0.008), Color(0.7, 0.72, 0.68), "painted_metal")
	cube(Vector3(0.15, 0, 0.134), Vector3(0.02, 0.07, 0.014), INK, "metal")
	for i in 3: # the lightning sign
		cube(Vector3(-0.05 + i * 0.02, 0.16 - i * 0.045, 0.13), Vector3(0.018, 0.06, 0.004), Color(0.95, 0.76, 0.1), "painted", Basis(Vector3.BACK, 0.5 if i != 1 else -0.9))


func _pipes() -> void:
	var cols := [Color(0.72, 0.2, 0.16), Color(0.24, 0.42, 0.62), Color(0.62, 0.64, 0.62)]
	for i in 3:
		var x := -0.16 + i * 0.16
		var r := 0.035 - i * 0.006
		tube(Vector3(x, -1.12, 0.07), Vector3(x, 1.12, 0.07), r, cols[i], "painted_metal", 10)
		for y: float in [-0.8, 0.1, 0.85]:
			tube(Vector3(x, y - 0.02, 0.07), Vector3(x, y + 0.02, 0.07), r + 0.012, STEEL, "metal", 10)
			cube(Vector3(x, y, 0.02), Vector3(0.03, 0.025, 0.05), STEEL, "metal")
	hoop(Vector3(-0.16, -0.25, 0.14), 0.07, 0.008, Color(0.8, 0.16, 0.12), "painted_metal", 14)
	tube(Vector3(-0.16, -0.25, 0.07), Vector3(-0.16, -0.25, 0.145), 0.01, STEEL, "metal", 6)
	for a in 3:
		var v := Vector3(cos(a * PI / 3.0), sin(a * PI / 3.0), 0) * 0.07
		tube(Vector3(-0.16, -0.25, 0.14) - v, Vector3(-0.16, -0.25, 0.14) + v, 0.005, Color(0.8, 0.16, 0.12), "painted_metal", 5)


func _valve() -> void:
	var red := Color(0.8, 0.16, 0.12)
	tube(Vector3(-0.25, 0, 0.07), Vector3(0.25, 0, 0.07), 0.045, Color(0.3, 0.46, 0.36), "painted_metal")
	hoop(Vector3(0, 0, 0.18), 0.14, 0.013, red, "painted_metal")
	for a in 3:
		var v := Vector3(cos(a * PI / 3.0), sin(a * PI / 3.0), 0) * 0.14
		tube(Vector3(0, 0, 0.18) - v, Vector3(0, 0, 0.18) + v, 0.008, red, "painted_metal", 5)
	tube(Vector3(0, 0, 0.07), Vector3(0, 0, 0.19), 0.018, STEEL, "metal", 8)


func _darts() -> void:
	cone(Vector3(0, 0, 0), Vector3(0, 0, 0.02), 0.44, 0.44, Color(0.2, 0.14, 0.1), "wood", 28)
	cone(Vector3(0, 0, 0.02), Vector3(0, 0, 0.05), 0.235, 0.23, INK, "painted", 28)
	var light := Color(0.9, 0.84, 0.68)
	for i in 20:
		var a := TAU * (float(i) - 0.5) / 20.0
		var b := TAU * (float(i) + 0.5) / 20.0
		var rings := [[0.0, 0.1, light if i % 2 else INK], [0.1, 0.112, Color(0.16, 0.5, 0.26) if i % 2 else Color(0.75, 0.15, 0.12)],
			[0.112, 0.165, light if i % 2 else INK], [0.165, 0.177, Color(0.16, 0.5, 0.26) if i % 2 else Color(0.75, 0.15, 0.12)]]
		for r: Array in rings:
			var q := [Vector3(cos(a), sin(a), 0), Vector3(cos(b), sin(b), 0)]
			sheet("painted", r[2], _p(q[0] * r[0] + Vector3(0, 0, 0.052)), _p(q[0] * r[1] + Vector3(0, 0, 0.052)), _p(q[1] * r[1] + Vector3(0, 0, 0.052)), _p(q[1] * r[0] + Vector3(0, 0, 0.052)))
	disc(Vector3(0, 0, 0.054), 0.017, Color(0.16, 0.5, 0.26), "painted", 12)
	disc(Vector3(0, 0, 0.056), 0.008, Color(0.75, 0.15, 0.12), "painted", 8)
	for d: Array in [[Vector3(0.05, 0.08, 0.052), FLAGS[0]], [Vector3(-0.13, -0.05, 0.052), FLAGS[0]], [Vector3(0.36, -0.2, 0.022), FLAGS[2]]]: # (the last one missed)
		var tip: Vector3 = d[0]
		var back := tip + Vector3(0.02, 0.03, 0.12)
		tube(tip, tip.lerp(back, 0.35), 0.002, STEEL, "metal", 4)
		tube(tip.lerp(back, 0.35), tip.lerp(back, 0.7), 0.005, Color(0.75, 0.6, 0.25), "metal", 5)
		for k in 2:
			var s := Vector3(0.016, 0.012, 0) if k else Vector3(-0.012, 0.016, 0)
			sheet("painted", d[1], _p(tip.lerp(back, 0.7) - s), _p(back - s), _p(back + s), _p(tip.lerp(back, 0.7) + s), true)


func _peg_rail(w: float, y: float, n: int) -> void:
	cube(Vector3(0, y, 0.011), Vector3(w, 0.08, 0.022), Color(0.45, 0.31, 0.19), "wood")
	for i in n:
		var x := w * ((float(i) + 0.5) / float(n) - 0.5)
		tube(Vector3(x, y, 0.02), Vector3(x, y + 0.015, 0.09), 0.009, STEEL, "metal", 6)


func _vests() -> void:
	_peg_rail(1.1, 0.34, 3)
	var cols := [Color(0.95, 0.55, 0.1), Color(0.8, 0.9, 0.15), Color(0.95, 0.55, 0.1)]
	for i in 3:
		var x := 1.1 * ((float(i) + 0.5) / 3.0 - 0.5)
		for s: float in [-1.0, 1.0]: # two fronts of a sleeveless vest, hanging a little open
			var a := Vector3(x + s * 0.02, 0.33, 0.085)
			var b := Vector3(x + s * 0.13, 0.28, 0.06)
			var c := Vector3(x + s * 0.16, -0.36 - i * 0.02, 0.07)
			var e := Vector3(x + s * 0.015, -0.38 + i * 0.015, 0.1)
			sheet("fabric", cols[i], _p(a), _p(b), _p(c), _p(e), true)
			for y: float in [0.42, 0.7]:
				var l := a.lerp(e, y) + Vector3(0, 0, 0.004)
				var r := b.lerp(c, y) + Vector3(0, 0, 0.004)
				var l2 := a.lerp(e, y + 0.075) + Vector3(0, 0, 0.004)
				var r2 := b.lerp(c, y + 0.075) + Vector3(0, 0, 0.004)
				sheet("painted", Color(0.86, 0.88, 0.86), _p(l), _p(r), _p(r2), _p(l2), true)


func _helmets() -> void:
	_peg_rail(1.2, 0.04, 4)
	for i in 4:
		var x := 1.2 * ((float(i) + 0.5) / 4.0 - 0.5)
		var col: Color = [Color(0.95, 0.75, 0.1), Color(0.95, 0.95, 0.92), Color(0.95, 0.75, 0.1), Color(0.2, 0.45, 0.75)][i]
		ball(_p(Vector3(x, 0.0, 0.14)), Vector3(0.11, 0.1, 0.11) * _b.get_scale().x, col, "painted", 14)
		cone(Vector3(x, -0.02, 0.14), Vector3(x, -0.035, 0.14), 0.13, 0.135, col, "painted", 16)


func _hats() -> void:
	_peg_rail(1.1, 0.04, 4)
	for i in 4:
		var x := 1.1 * ((float(i) + 0.5) / 4.0 - 0.5)
		var col: Color = [Color(0.8, 0.68, 0.45), Color(0.25, 0.28, 0.34), Color(0.72, 0.22, 0.2), Color(0.3, 0.42, 0.3)][i]
		if i % 2 == 0: # a straw hat or a sun hat, its crown towards the room
			cone(Vector3(x, -0.02, 0.05), Vector3(x, -0.02, 0.06), 0.15, 0.14, col, "fabric", 18)
			cone(Vector3(x, -0.02, 0.06), Vector3(x, -0.02, 0.14), 0.085, 0.07, col, "fabric", 16)
			cone(Vector3(x, -0.02, 0.06), Vector3(x, -0.02, 0.08), 0.088, 0.087, Color(0.5, 0.16, 0.14), "fabric", 16)
		else: # a cap
			ball(_p(Vector3(x, 0.0, 0.08)), Vector3(0.09, 0.07, 0.09) * _b.get_scale().x, col, "fabric", 12)
			cube(Vector3(x, -0.03, 0.17), Vector3(0.12, 0.012, 0.09), col.darkened(0.2), "fabric", Basis(Vector3.RIGHT, 0.25))


func _keys() -> void:
	cube(Vector3(0, 0, 0.012), Vector3(0.6, 0.5, 0.024), Color(0.4, 0.27, 0.16), "wood")
	for r in 3:
		for c in 5:
			if (r * 5 + c) % 7 == 3:
				continue # somebody has it
			var x := -0.22 + c * 0.11
			var y := 0.16 - r * 0.16
			tube(Vector3(x, y, 0.02), Vector3(x, y, 0.05), 0.004, STEEL, "metal", 5)
			hoop(Vector3(x, y - 0.015, 0.04), 0.014, 0.002, STEEL, "metal", 8)
			cube(Vector3(x, y - 0.055, 0.04), Vector3(0.012, 0.05, 0.003), Color(0.75, 0.6, 0.3), "metal", Basis(Vector3.BACK, 0.1 * float(c - 2)))
			cube(Vector3(x + 0.012, y - 0.05, 0.036), Vector3(0.02, 0.03, 0.003), FLAGS[(r + c) % 5])


func _hose() -> void:
	var red := Color(0.78, 0.13, 0.1)
	cone(Vector3(0, 0, 0.03), Vector3(0, 0, 0.045), 0.29, 0.29, red, "painted_metal", 24)
	cone(Vector3(0, 0, 0.14), Vector3(0, 0, 0.155), 0.29, 0.29, red, "painted_metal", 24)
	for i in 4:
		hoop(Vector3(0, 0, 0.06 + 0.024 * float(i)), 0.23, 0.016, INK, "painted", 20)
	tube(Vector3(0, 0, 0), Vector3(0, 0, 0.18), 0.05, STEEL, "metal")
	tube(Vector3(0.22, -0.1, 0.1), Vector3(0.26, -0.34, 0.1), 0.016, INK)
	cone(Vector3(0.26, -0.34, 0.1), Vector3(0.265, -0.44, 0.1), 0.022, 0.01, Color(0.75, 0.6, 0.25), "metal")


func _exit() -> void:
	cube(Vector3(0, 0, 0.02), Vector3(0.46, 0.2, 0.04), Color(0.1, 0.42, 0.22))
	var g := Color(0.75, 1.0, 0.8)
	cube(Vector3(0.14, 0, 0.042), Vector3(0.09, 0.14, 0.004), g, "lit")
	cube(Vector3(-0.05, 0.0, 0.042), Vector3(0.14, 0.025, 0.004), g, "lit")
	for s: float in [-1.0, 1.0]:
		cube(Vector3(0.0, s * 0.022, 0.042), Vector3(0.075, 0.022, 0.004), g, "lit", Basis(Vector3.BACK, -s * 0.75))
	orb(Vector3(-0.17, 0.045, 0.042), 0.018, g, "lit", 8)
	cube(Vector3(-0.17, -0.02, 0.042), Vector3(0.02, 0.09, 0.004), g, "lit", Basis(Vector3.BACK, 0.35))


func _camera() -> void:
	cube(Vector3(0, 0.06, 0.02), Vector3(0.08, 0.08, 0.04), WHITE, "painted_metal")
	tube(Vector3(0, 0.06, 0.03), Vector3(0, 0.02, 0.14), 0.012, WHITE, "painted_metal", 8)
	cube(Vector3(0, -0.01, 0.2), Vector3(0.08, 0.075, 0.2), WHITE, "painted_metal", Basis(Vector3.RIGHT, 0.3))
	cone(Vector3(0, -0.035, 0.29), Vector3(0, -0.042, 0.315), 0.032, 0.03, INK, "painted", 12)
	orb(Vector3(0.025, 0.0, 0.3), 0.006, Color(1.0, 0.2, 0.15), "lit", 6)


func _fish() -> void: # "he was this big"
	cube(Vector3(0, 0, 0.012), Vector3(0.7, 0.3, 0.024), Color(0.36, 0.22, 0.12), "wood")
	var g := Color(0.35, 0.5, 0.42)
	var s := _b.get_scale().x
	ball(_p(Vector3(0.02, 0, 0.07)), (Vector3(0.22, 0.075, 0.045) if absf(_b.x.x) > 0.5 else Vector3(0.045, 0.075, 0.22)) * s, g, "painted_metal", 14)
	ball(_p(Vector3(0.04, -0.02, 0.075)), (Vector3(0.17, 0.05, 0.042) if absf(_b.x.x) > 0.5 else Vector3(0.042, 0.05, 0.17)) * s, Color(0.82, 0.8, 0.66), "painted_metal", 12)
	sheet("painted", g, _p(Vector3(-0.17, 0, 0.07)), _p(Vector3(-0.31, -0.1, 0.07)), _p(Vector3(-0.27, 0, 0.07)), _p(Vector3(-0.31, 0.1, 0.07)), true)
	sheet("painted", g, _p(Vector3(-0.06, 0.06, 0.07)), _p(Vector3(0.1, 0.06, 0.07)), _p(Vector3(0.0, 0.14, 0.07)), _p(Vector3(-0.08, 0.12, 0.07)), true)
	orb(Vector3(0.18, 0.02, 0.11), 0.014, Color.WHITE, "painted", 8)
	orb(Vector3(0.183, 0.02, 0.12), 0.008, INK, "painted", 8)
	cube(Vector3(0, -0.12, 0.028), Vector3(0.2, 0.035, 0.008), Color(0.78, 0.6, 0.25), "metal")
	MapSounds.toys.append(["fish", _p(Vector3(0, 0, 0.08))])


func _cuckoo() -> void:
	var wood := Color(0.42, 0.26, 0.14)
	cube(Vector3(0, 0.05, 0.07), Vector3(0.24, 0.28, 0.14), wood, "wood")
	for s: float in [-1.0, 1.0]:
		cube(Vector3(s * 0.085, 0.225, 0.08), Vector3(0.24, 0.025, 0.19), wood.darkened(0.3), "wood", Basis(Vector3.BACK, -s * 0.7))
	disc(Vector3(0, 0.02, 0.143), 0.085, Color(0.9, 0.85, 0.7), "painted", 20)
	for i in 12:
		var a := TAU * float(i) / 12.0
		cube(Vector3(cos(a) * 0.07, 0.02 + sin(a) * 0.07, 0.146), Vector3(0.008, 0.012, 0.003), wood.darkened(0.4), "painted", Basis(Vector3.BACK, a + PI * 0.5))
	cube(Vector3(0.015, 0.045, 0.148), Vector3(0.008, 0.05, 0.003), INK, "painted", Basis(Vector3.BACK, -0.5))
	cube(Vector3(-0.02, 0.0, 0.15), Vector3(0.006, 0.065, 0.003), INK, "painted", Basis(Vector3.BACK, 2.2))
	cube(Vector3(0, 0.145, 0.142), Vector3(0.06, 0.065, 0.006), Color(0.6, 0.2, 0.14))
	orb(Vector3(0.015, 0.145, 0.148), 0.006, Color(0.8, 0.65, 0.3), "metal", 6)
	for s: float in [-1.0, 1.0]: # the weights
		tube(Vector3(s * 0.05, -0.09, 0.08), Vector3(s * 0.05, -0.2 - s * 0.03, 0.08), 0.002, STEEL, "metal", 4)
		cone(Vector3(s * 0.05, -0.2 - s * 0.03, 0.08), Vector3(s * 0.05, -0.28 - s * 0.03, 0.08), 0.012, 0.022, Color(0.3, 0.2, 0.12), "wood", 8)
	MapSounds.toys.append(["cuckoo", _p(Vector3(0, 0.05, 0.1))])


func _plates() -> void:
	for i in 4:
		var x := -0.4 + i * 0.27
		var y: float = [0.03, -0.03, 0.04, -0.02][i]
		var c: Color = [Color(0.25, 0.42, 0.66), Color(0.75, 0.3, 0.25), Color(0.35, 0.55, 0.4), Color(0.85, 0.62, 0.25)][i]
		cone(Vector3(x, y, 0.004), Vector3(x, y, 0.028), 0.07, 0.115, WHITE, "painted", 20)
		for r: float in [0.104, 0.062]:
			hoop(Vector3(x, y, 0.029), r, 0.003, c, "painted", 20)
		for k in 6:
			var a := TAU * float(k) / 6.0
			disc(Vector3(x + cos(a) * 0.03, y + sin(a) * 0.03, 0.031), 0.012, c, "painted", 8)


func _utensils() -> void:
	tube(Vector3(-0.45, 0.16, 0.05), Vector3(0.45, 0.16, 0.05), 0.008, STEEL, "metal", 8)
	for s: float in [-1.0, 1.0]:
		tube(Vector3(s * 0.43, 0.16, 0), Vector3(s * 0.43, 0.16, 0.05), 0.01, STEEL, "metal", 8)
	for i in 6:
		var x := -0.35 + i * 0.14
		var grip := Color(0.4, 0.26, 0.15) if i % 2 else INK
		hoop(Vector3(x, 0.15, 0.05), 0.012, 0.002, STEEL, "metal", 8)
		tube(Vector3(x, 0.135, 0.05), Vector3(x, 0.04, 0.05), 0.008, grip, "wood", 6)
		tube(Vector3(x, 0.04, 0.05), Vector3(x, -0.07, 0.05), 0.004, STEEL, "metal", 5)
		match i % 3:
			0: cube(Vector3(x, -0.12, 0.05), Vector3(0.07, 0.1, 0.004), STEEL, "metal")
			1: ball(_p(Vector3(x, -0.1, 0.05)), Vector3(0.035, 0.045, 0.035) * _b.get_scale().x, STEEL, "metal", 10)
			2: hoop(Vector3(x, -0.115, 0.05), 0.035, 0.003, STEEL, "metal", 12)


func _towel_rail() -> void:
	tube(Vector3(-0.33, 0.3, 0.07), Vector3(0.33, 0.3, 0.07), 0.01, STEEL, "metal", 8)
	for s: float in [-1.0, 1.0]:
		tube(Vector3(s * 0.32, 0.3, 0), Vector3(s * 0.32, 0.3, 0.07), 0.012, STEEL, "metal", 8)
	for t: Array in [[-0.14, 0.26, -0.28, Color(0.85, 0.45, 0.4)], [0.16, 0.24, -0.16, Color(0.95, 0.92, 0.84)]]:
		cube(Vector3(t[0], (0.315 + float(t[2])) * 0.5, 0.085), Vector3(t[1], 0.315 - float(t[2]), 0.012), t[3], "fabric")
		cube(Vector3(t[0], (0.315 + float(t[2]) + 0.1) * 0.5, 0.055), Vector3(t[1], 0.215 - float(t[2]), 0.012), t[3], "fabric")
		cube(Vector3(t[0], float(t[2]) + 0.06, 0.0925), Vector3(t[1], 0.03, 0.004), (t[3] as Color).darkened(0.25), "fabric")


func _cups() -> void: # a shelf with prize cups
	cube(Vector3(0, -0.15, 0.1), Vector3(1.0, 0.03, 0.2), Color(0.4, 0.27, 0.16), "wood")
	for s: float in [-1.0, 1.0]:
		cube(Vector3(s * 0.4, -0.2, 0.06), Vector3(0.03, 0.08, 0.12), Color(0.36, 0.24, 0.14), "wood")
	for i in 4:
		var x := -0.36 + i * 0.24
		var k: float = [1.0, 0.75, 1.15, 0.65][i]
		var c := Color(0.82, 0.64, 0.24) if i % 2 == 0 else Color(0.75, 0.77, 0.8)
		cube(Vector3(x, -0.135 + 0.02 * k, 0.1), Vector3(0.07, 0.04, 0.07) * k, INK)
		cone(Vector3(x, -0.135 + 0.04 * k, 0.1), Vector3(x, -0.135 + 0.1 * k, 0.1), 0.012 * k, 0.018 * k, c, "metal")
		cone(Vector3(x, -0.135 + 0.1 * k, 0.1), Vector3(x, -0.135 + 0.2 * k, 0.1), 0.018 * k, 0.05 * k, c, "metal")
		for s: float in [-1.0, 1.0]:
			tube(Vector3(x + s * 0.045 * k, -0.135 + 0.19 * k, 0.1), Vector3(x + s * 0.075 * k, -0.135 + 0.16 * k, 0.1), 0.004 * k, c, "metal", 5)
			tube(Vector3(x + s * 0.075 * k, -0.135 + 0.16 * k, 0.1), Vector3(x + s * 0.03 * k, -0.135 + 0.12 * k, 0.1), 0.004 * k, c, "metal", 5)


func _birdbox() -> void:
	var wood := Color(0.55, 0.4, 0.25)
	cube(Vector3(0, 0, 0.08), Vector3(0.18, 0.24, 0.16), wood, "wood")
	for s: float in [-1.0, 1.0]:
		cube(Vector3(s * 0.06, 0.145, 0.09), Vector3(0.17, 0.02, 0.22), Color(0.62, 0.25, 0.2), "wood", Basis(Vector3.BACK, -s * 0.6))
	disc(Vector3(0, 0.03, 0.162), 0.03, INK, "painted", 14)
	tube(Vector3(0, -0.03, 0.16), Vector3(0, -0.03, 0.21), 0.007, wood.darkened(0.3), "wood", 6)


func _fairy_door() -> void:
	var c: Color = FLAGS[absi(int(_o.x * 3.0 + _o.z * 5.0)) % 5]
	cube(Vector3(0, -0.02, 0.012), Vector3(0.15, 0.24, 0.024), c, "wood")
	cone(Vector3(0, 0.1, 0), Vector3(0, 0.1, 0.024), 0.075, 0.075, c, "wood", 18)
	hoop(Vector3(0, 0.1, 0.02), 0.082, 0.014, Color(0.5, 0.5, 0.46), "concrete", 10, 0.0, PI)
	for s: float in [-1.0, 1.0]:
		cube(Vector3(s * 0.082, -0.02, 0.02), Vector3(0.028, 0.24, 0.04), Color(0.5, 0.5, 0.46), "concrete")
	orb(Vector3(0.045, -0.03, 0.03), 0.008, Color(0.82, 0.65, 0.25), "metal", 8)
	disc(Vector3(0, 0.09, 0.0255), 0.022, Color(1.0, 0.85, 0.5), "lit", 12)
	cube(Vector3(0, -0.15, 0.04), Vector3(0.2, 0.03, 0.08), Color(0.5, 0.5, 0.46), "concrete")


func _bugs() -> void: # a hotel for insects
	var wood := Color(0.5, 0.36, 0.22)
	cube(Vector3(0, -0.06, 0.01), Vector3(0.56, 0.62, 0.02), wood.darkened(0.35), "wood")
	for s: float in [-1.0, 1.0]:
		cube(Vector3(s * 0.28, -0.06, 0.07), Vector3(0.025, 0.64, 0.14), wood, "wood")
		cube(Vector3(s * 0.16, 0.31, 0.075), Vector3(0.38, 0.025, 0.18), Color(0.35, 0.4, 0.32), "wood", Basis(Vector3.BACK, -s * 0.45))
	for r in 4:
		cube(Vector3(0, -0.37 + r * 0.205, 0.07), Vector3(0.56, 0.02, 0.14), wood, "wood")
	for c in 9: # canes, sticks, cones
		for r in 3:
			var p := Vector3(-0.23 + c * 0.0575, -0.32 + r * 0.06, 0.02)
			tube(p, p + Vector3(0, 0, 0.1 + 0.01 * float((c + r) % 3)), 0.024, Color(0.75, 0.62, 0.36), "wood", 8)
			disc(p + Vector3(0, 0, 0.1015 + 0.01 * float((c + r) % 3)), 0.012, INK, "painted", 8)
	for i in 16:
		tube(Vector3(-0.24 + (i % 8) * 0.066, -0.13 + (i / 8) * 0.07, 0.07), Vector3(-0.2 + (i % 8) * 0.066, -0.12 + (i / 8) * 0.07, 0.12), 0.026, Color(0.4, 0.28, 0.17).lightened(0.1 * (i % 3)), "wood", 7)
	for i in 6:
		orb(Vector3(-0.21 + i * 0.084, 0.11, 0.08), 0.042, Color(0.42, 0.28, 0.16), "wood", 8)


func _ring() -> void: # a life belt
	for i in 8:
		hoop(Vector3(0, 0, 0.06), 0.27, 0.055, Color(0.85, 0.2, 0.15) if i % 2 == 0 else WHITE, "painted", 4, TAU * float(i) / 8.0, TAU * float(i + 1) / 8.0)
	hoop(Vector3(0, 0, 0.075), 0.34, 0.007, Color(0.85, 0.8, 0.68), "fabric", 22)


func _sconce() -> void:
	cube(Vector3(0, -0.06, 0.01), Vector3(0.08, 0.16, 0.02), Color(0.6, 0.46, 0.2), "metal")
	tube(Vector3(0, -0.08, 0.02), Vector3(0, -0.06, 0.1), 0.01, Color(0.6, 0.46, 0.2), "metal", 8)
	cone(Vector3(0, -0.04, 0.1), Vector3(0, 0.13, 0.1), 0.085, 0.055, Color(1.0, 0.82, 0.52), "lit", 16)


func _gong() -> void:
	var brass := Color(0.75, 0.55, 0.2)
	for s: float in [-1.0, 1.0]:
		tube(Vector3(s * 0.2, 0.38, 0), Vector3(s * 0.2, 0.38, 0.08), 0.012, INK, "metal", 6)
		tube(Vector3(s * 0.2, 0.38, 0.08), Vector3(s * 0.16, 0.22, 0.08), 0.005, Color(0.8, 0.75, 0.6), "fabric", 5)
	cone(Vector3(0, -0.05, 0.065), Vector3(0, -0.05, 0.09), 0.31, 0.3, brass, "metal", 30)
	cone(Vector3(0, -0.05, 0.09), Vector3(0, -0.05, 0.11), 0.1, 0.05, brass.lightened(0.15), "metal", 20)
	hoop(Vector3(0, -0.05, 0.092), 0.23, 0.006, brass.darkened(0.3), "metal", 30)
	MapSounds.toys.append(["gong", _p(Vector3(0, -0.05, 0.09))])


func _rackets() -> void:
	for s: float in [-1.0, 1.0]:
		var way := Vector3(s * 0.62, 0.78, 0).normalized()
		var head := way * 0.2
		hoop(head + Vector3(0, 0, 0.02 + 0.016 * s), 0.12, 0.009, Color(0.7, 0.2, 0.16) if s > 0 else Color(0.2, 0.36, 0.58), "wood", 18)
		for i in 5:
			var o := (float(i) - 2.0) * 0.04
			var l := sqrt(maxf(0.0, 0.0144 - o * o))
			tube(head + Vector3(o, -l, 0.02 + 0.016 * s), head + Vector3(o, l, 0.02 + 0.016 * s), 0.001, WHITE, "painted", 3)
			tube(head + Vector3(-l, o, 0.02 + 0.016 * s), head + Vector3(l, o, 0.02 + 0.016 * s), 0.001, WHITE, "painted", 3)
		tube(way * 0.08 + Vector3(0, 0, 0.02 + 0.016 * s), way * -0.32 + Vector3(0, 0, 0.02 + 0.016 * s), 0.013, Color(0.62, 0.45, 0.28), "wood", 8)


func _oar() -> void:
	for s: float in [-1.0, 1.0]:
		var way := Vector3(1.0, s * 0.16, 0).normalized()
		var z := 0.02 + 0.016 * (s + 1.0)
		tube(way * -1.0 + Vector3(0, 0, z), way * 0.7 + Vector3(0, 0, z), 0.016, Color(0.66, 0.48, 0.3), "wood", 8)
		cube(way * 0.88 + Vector3(0, 0, z), Vector3(0.42, 0.13, 0.012), FLAGS[0] if s > 0 else FLAGS[2], "painted", Basis(Vector3.BACK, s * 0.16))


func _paper_roll() -> void:
	tube(Vector3(-0.08, 0.03, 0.07), Vector3(0.08, 0.03, 0.07), 0.006, STEEL, "metal", 6)
	tube(Vector3(0.08, 0.03, 0), Vector3(0.08, 0.03, 0.075), 0.006, STEEL, "metal", 6)
	tube(Vector3(-0.05, 0.02, 0.07), Vector3(0.05, 0.02, 0.07), 0.05, WHITE, "fabric", 14)
	cube(Vector3(0, -0.05, 0.12), Vector3(0.1, 0.12, 0.002), WHITE, "fabric")


func _baffles() -> void: # soft panels that swallow the sound
	var cols := [Color(0.24, 0.42, 0.5), Color(0.85, 0.6, 0.3), Color(0.55, 0.62, 0.6), Color(0.3, 0.5, 0.45)]
	for r in 2:
		for c in 4:
			cube(Vector3(-0.75 + c * 0.5, -0.25 + r * 0.5, 0.022), Vector3(0.47, 0.47, 0.044), cols[(c + r * 2 + c / 2) % 4], "fabric")


func _letterboxes() -> void:
	cube(Vector3(0, 0, 0.07), Vector3(1.2, 0.9, 0.14), Color(0.35, 0.4, 0.46), "painted_metal")
	for r in 4:
		for c in 4:
			var p := Vector3(-0.44 + c * 0.293, 0.33 - r * 0.22, 0.143)
			cube(p, Vector3(0.27, 0.2, 0.008), Color(0.62, 0.66, 0.7), "painted_metal")
			cube(p + Vector3(0, 0.05, 0.005), Vector3(0.16, 0.018, 0.004), INK)
			cube(p + Vector3(0, -0.04, 0.005), Vector3(0.08, 0.03, 0.004), Color(0.95, 0.94, 0.88))
			if (r * 3 + c) % 5 == 1:
				cube(p + Vector3(0.01, 0.06, 0.03), Vector3(0.14, 0.004, 0.07), Color(0.95, 0.93, 0.86), "painted", Basis(Vector3.RIGHT, 0.3))


func _shield() -> void:
	var c := Color(0.16, 0.3, 0.48)
	var prev := Vector3(-0.22, 0.26, 0.02)
	for i in 16:
		var t := float(i + 1) / 16.0
		var x := lerpf(-0.22, 0.22, t)
		var low := 0.02 - 0.32 * sqrt(maxf(0.0, 1.0 - pow(absf(x) / 0.23, 1.7)))
		var here := Vector3(x, 0.26, 0.02)
		var plow := 0.02 - 0.32 * sqrt(maxf(0.0, 1.0 - pow(absf(prev.x) / 0.23, 1.7)))
		sheet("painted", c if x < 0.01 else Color(0.8, 0.6, 0.2), _p(Vector3(prev.x, plow, 0.03)), _p(Vector3(x, low, 0.03)), _p(Vector3(x, 0.26, 0.03)), _p(Vector3(prev.x, 0.26, 0.03)))
		tube(Vector3(prev.x, plow, 0.025), Vector3(x, low, 0.025), 0.012, Color(0.8, 0.64, 0.25), "metal", 6)
		prev = here
	tube(Vector3(-0.22, 0.26, 0.025), Vector3(0.22, 0.26, 0.025), 0.012, Color(0.8, 0.64, 0.25), "metal", 6)


func _globes() -> void:
	_sconce()


# ---------------------------------------------------------------- things that hang from above or stand free

func _disco() -> void:
	rod(_p(Vector3(0, 0.22, 0)), _p(Vector3(0, 0.7, 0)), 0.006)
	orb(Vector3.ZERO, 0.22, Color(0.82, 0.85, 0.92), "mirror", 18)
	orb(Vector3(0, 0.22, 0), 0.03, STEEL, "metal", 8)


func _balloons() -> void: # on strings from one knot
	for i in 5:
		var a := TAU * float(i) / 5.0 + 0.4
		var p := Vector3(cos(a) * 0.2, 1.0 + 0.14 * float(i % 3), sin(a) * 0.2)
		rod(_p(Vector3.ZERO), _p(p - Vector3(0, 0.15, 0)), 0.0015, WHITE)
		ball(_p(p), Vector3(0.125, 0.155, 0.125), FLAGS[i], "painted", 14)
		cone(p - Vector3(0, 0.15, 0), p - Vector3(0, 0.175, 0), 0.006, 0.016, FLAGS[i], "painted", 6)


func _mobile() -> void: # over a cot: moon, stars and clouds
	for i in 2:
		var d := Vector3(0.28, 0, 0) if i else Vector3(0, 0, 0.28)
		rod(_p(-d), _p(d), 0.006, Color(0.8, 0.68, 0.48))
	rod(_p(Vector3.ZERO), _p(Vector3(0, 0.5, 0)), 0.003)
	for i in 4:
		var d: Vector3 = [Vector3(0.28, 0, 0), Vector3(0, 0, 0.28), Vector3(-0.28, 0, 0), Vector3(0, 0, -0.28)][i]
		var low := d - Vector3(0, 0.22 + 0.06 * float(i % 2), 0)
		rod(_p(d), _p(low), 0.0015, WHITE)
		var c: Color = [Color(0.98, 0.85, 0.4), Color(0.75, 0.86, 0.95), Color(0.96, 0.7, 0.72), Color(0.72, 0.9, 0.78)][i]
		ball(_p(low), Vector3(0.06, 0.045, 0.06), c, "fabric", 10)
		ball(_p(low + Vector3(0.04, -0.012, 0.01)), Vector3(0.04, 0.032, 0.04), c, "fabric", 8)


func _planets() -> void: # the sun and its family
	var ps := [[0.0, 0.17, Color(1.0, 0.76, 0.2)], [0.3, 0.035, Color(0.65, 0.6, 0.55)], [0.44, 0.06, Color(0.9, 0.75, 0.5)], [0.6, 0.065, Color(0.25, 0.5, 0.8)],
		[0.77, 0.045, Color(0.8, 0.36, 0.22)], [1.0, 0.13, Color(0.83, 0.66, 0.48)], [1.28, 0.105, Color(0.88, 0.78, 0.55)], [1.52, 0.08, Color(0.55, 0.8, 0.85)], [1.72, 0.078, Color(0.3, 0.42, 0.85)]]
	for i in ps.size():
		var a := float(i) * 2.2
		var p := Vector3(cos(a) * float(ps[i][0]), -0.05 * float(i % 3), sin(a) * float(ps[i][0]))
		ball(_p(p), Vector3.ONE * float(ps[i][1]), ps[i][2], "painted" if i else "lit", 16)
		rod(_p(p), _p(Vector3(p.x, 0.9, p.z)), 0.0018, WHITE)
		if i == 6: # Saturn's ring
			for k in 20:
				var b0 := TAU * float(k) / 20.0
				var b1 := TAU * float(k + 1) / 20.0
				var t := Basis(Vector3.RIGHT, 0.4)
				sheet("painted", Color(0.8, 0.7, 0.5), _p(p + t * Vector3(cos(b0) * 0.14, 0, sin(b0) * 0.14)), _p(p + t * Vector3(cos(b1) * 0.14, 0, sin(b1) * 0.14)), _p(p + t * Vector3(cos(b1) * 0.2, 0, sin(b1) * 0.2)), _p(p + t * Vector3(cos(b0) * 0.2, 0, sin(b0) * 0.2)), true)


func _kite() -> void: # stuck, as kites are
	var cols := [FLAGS[0], FLAGS[1], FLAGS[2], FLAGS[3]]
	var pts := [Vector3(0, 0.42, 0), Vector3(0.3, 0.08, 0), Vector3(0, -0.5, 0), Vector3(-0.3, 0.08, 0)]
	for i in 4:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[(i + 1) % 4]
		tri("fabric", cols[i], _p(Vector3(0, 0.08, 0.03)), _p(b), _p(a))
		tri("fabric", cols[i], _p(Vector3(0, 0.08, 0.03)), _p(a), _p(b))
	rod(_p(pts[0]), _p(pts[2]), 0.006, Color(0.7, 0.55, 0.35))
	rod(_p(pts[1]), _p(pts[3]), 0.006, Color(0.7, 0.55, 0.35))
	var last := Vector3(0, -0.5, 0)
	for i in 12:
		var p := Vector3(0.1 * sin(i * 0.8), -0.5 - 0.13 * float(i + 1), 0.06 * cos(i * 0.9))
		rod(_p(last), _p(p), 0.003, WHITE)
		if i % 2 == 0:
			for s: float in [-1.0, 1.0]:
				tri("fabric", FLAGS[i / 2 % 5], _p(p), _p(p + Vector3(s * 0.07, 0.03, 0)), _p(p + Vector3(s * 0.07, -0.03, 0)))
				tri("fabric", FLAGS[i / 2 % 5], _p(p), _p(p + Vector3(s * 0.07, -0.03, 0)), _p(p + Vector3(s * 0.07, 0.03, 0)))
		last = p


func _lantern() -> void: # a paper lantern on a cord
	rod(_p(Vector3(0, 0.2, 0)), _p(Vector3(0, 0.8, 0)), 0.003)
	var c: Color = [Color(1.0, 0.9, 0.72), Color(1.0, 0.72, 0.55), Color(0.78, 0.9, 1.0)][absi(int(_o.x * 7.0 + _o.z * 3.0)) % 3]
	ball(_p(Vector3.ZERO), Vector3(0.2, 0.18, 0.2), c * 0.75, "lit", 16)
	for i in 5:
		var y := -0.12 + 0.06 * float(i)
		var r := 0.2 * sqrt(maxf(0.0, 1.0 - pow(y / 0.18, 2.0))) + 0.002
		for k in 16:
			var a := TAU * float(k) / 16.0
			var b := TAU * float(k + 1) / 16.0
			rod(_p(Vector3(cos(a) * r, y, sin(a) * r)), _p(Vector3(cos(b) * r, y, sin(b) * r)), 0.0022, Color(0.5, 0.4, 0.28))


func _chime() -> void: # wind chimes
	cone(Vector3(0, 0, 0), Vector3(0, 0.015, 0), 0.08, 0.08, Color(0.5, 0.35, 0.2), "wood", 16)
	rod(_p(Vector3(0, 0.015, 0)), _p(Vector3(0, 0.25, 0)), 0.002)
	for i in 6:
		var a := TAU * float(i) / 6.0
		var p := Vector3(cos(a) * 0.065, -0.05, sin(a) * 0.065)
		rod(_p(p + Vector3(0, 0.05, 0)), _p(p), 0.001, WHITE)
		tube(p, p - Vector3(0, 0.2 + 0.03 * float(i), 0), 0.009, Color(0.8, 0.82, 0.86), "metal", 8)
	rod(_p(Vector3.ZERO), _p(Vector3(0, -0.4, 0)), 0.001, WHITE)
	cone(Vector3(0, -0.15, 0), Vector3(0, -0.165, 0), 0.03, 0.03, Color(0.5, 0.35, 0.2), "wood", 12)
	cube(Vector3(0, -0.43, 0), Vector3(0.06, 0.08, 0.004), FLAGS[2])
	MapSounds.toys.append(["chime", _p(Vector3(0, -0.15, 0))])


func _duct() -> void: # 4 m of round air duct under the ceiling, along its own x
	tube(Vector3(-2, 0, 0), Vector3(2, 0, 0), 0.17, STEEL, "metal", 18)
	for i in 5:
		tube(Vector3(-2 + i, 0, 0) - Vector3(0.015, 0, 0), Vector3(-2 + i, 0, 0) + Vector3(0.015, 0, 0), 0.183, STEEL.darkened(0.15), "metal", 18)
	for s: float in [-1.0, 1.0]:
		rod(_p(Vector3(s * 1.5, 0.17, 0)), _p(Vector3(s * 1.5, 0.6, 0)), 0.006)
	cone(Vector3(0.5, -0.15, 0), Vector3(0.5, -0.27, 0), 0.09, 0.15, STEEL, "metal", 14)


# ---------------------------------------------------------------- on a line

func line(kind: String, a: Vector3, b: Vector3, sag: float, cols: Array) -> void:
	_o = Vector3.ZERO
	_b = Basis.IDENTITY
	var run := a.distance_to(b)
	var n := maxi(4, int(run / 0.3))
	var pts: Array[Vector3] = []
	for i in n + 1:
		var t := float(i) / float(n)
		pts.append(a.lerp(b, t) - Vector3.UP * sag * 4.0 * t * (1.0 - t))
	for i in n:
		rod(pts[i], pts[i + 1], 0.0045 if kind == "bulbs" else 0.003, INK if kind == "bulbs" else Color(0.92, 0.9, 0.84))
	var tint := cols if not cols.is_empty() else (FLAGS if kind == "flags" else [Color(1.0, 0.82, 0.5)])
	var out := (b - a).cross(Vector3.UP).normalized()
	for i in n:
		var p := pts[i].lerp(pts[i + 1], 0.5)
		var c: Color = tint[i % tint.size()]
		if kind == "flags":
			var l := pts[i].lerp(pts[i + 1], 0.14)
			var r := pts[i].lerp(pts[i + 1], 0.86)
			var tip := p - Vector3.UP * 0.25 + out * 0.035 * sin(float(i) * 2.1)
			tri("fabric", c, l, r, tip)
			tri("fabric", c, l, tip, r)
		elif kind == "bulbs" and (n < 8 or i % 2 == 0 or run < 4.0):
			bar(p, p - Vector3.UP * 0.035, 0.012, 0.012, INK, "painted", 6)
			ball(p - Vector3.UP * 0.06, Vector3(0.024, 0.032, 0.024), c, "lit", 8)
	count += 1


func commit(parent: Node3D, label: String, shadows := false) -> void:
	if tools.is_empty():
		return
	var root := Node3D.new()
	root.name = label
	parent.add_child(root)
	if DisplayServer.get_name() != "headless":
		for p: Array in panes:
			var g := Mirrors.pane(p[1])
			g.transform = p[0]
			root.add_child(g)
	for kind: String in tools:
		var mi := MeshInstance3D.new()
		mi.name = kind if kind != "" else "plain"
		mi.mesh = (tools[kind] as SurfaceTool).commit()
		match kind:
			"lit":
				var m := ShaderMaterial.new()
				m.shader = Fx.shader("flavor_lit", LIT)
				mi.material_override = m
			"mirror":
				var m := ShaderMaterial.new()
				m.resource_name = "mat_glass"
				m.shader = Fx.shader("flavor_mirror", MIRROR)
				mi.material_override = m
			_:
				mi.material_override = MapDetail.vertex_material(kind)
		if not shadows:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
