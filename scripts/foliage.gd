class_name Foliage
extends RefCounted
## Procedural trees and bushes (quality pass 5). Replaces the old stacks of smooth spheres:
## a tapered, slightly leaning trunk with branches, and a crown of lumpy leaf clumps whose
## vertex colours carry the shading (lighter on top, darker underneath and inside). Every tree
## and bush on a map goes into one Builder, so a whole map's foliage is a few meshes instead of
## four nodes per tree. Shapes come from the position, so they are the same on every peer and
## every run. Collision is unchanged (MapBuilder keeps the trunk cylinder).
## 1.23.0: the clumps are only the dark inside now. They are covered with pictures of leaves
## (assets/surfaces/leaves.png, tools/bake_leaves.py) that make the outline leafy, and there are
## three kinds of tree: broad-leaved, birch and fir. Crowns keep their old size and height, and
## Low draws half as many, larger leaves with the same outline, so nobody sees more than others.
## The stems have bark of their own (assets/surfaces/bark.png, tools/bake_bark.py).

const BARK := Color(0.6, 0.47, 0.35)
const LEAF_TONES: Array[Color] = [Color(0.24, 0.45, 0.22), Color(0.29, 0.5, 0.24), Color(0.2, 0.4, 0.21),
	Color(0.34, 0.5, 0.22), Color(0.23, 0.43, 0.27), Color(0.3, 0.46, 0.19)]
const BIRCH_TONES: Array[Color] = [Color(0.38, 0.54, 0.22), Color(0.43, 0.56, 0.24), Color(0.35, 0.53, 0.27)]
const FIR_TONES: Array[Color] = [Color(0.17, 0.35, 0.24), Color(0.16, 0.33, 0.2), Color(0.2, 0.38, 0.28)]
const BIRCH_BARK := Color(0.9, 0.87, 0.81)
enum { OAK, BIRCH, FIR, BOX } # the tile of the leaf sheet
const BARK_TILE := Vector2(0.62, 1.24) # m: one bark picture
const CHUNK := 22.0 # m: leaves are built in pieces this wide, so those out of view are not drawn

const CARDS := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D tex : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform float snow = 0.0;
uniform float fill = 0.0; // sky light of its own close by: the corner shading (SSAO) turns what is near the camera black
varying vec3 wn;
%s
void vertex() {
	wn = NORMAL;
	VERTEX += wind(VERTEX, 0.085 * COLOR.a);
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
}
void fragment() {
	vec4 t = texture(tex, UV);
	vec2 px = UV * vec2(textureSize(tex, 0));
	float lod = max(0.0, 0.5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px)))));
	ALPHA = t.a * (1.0 + lod * 0.22); // small pictures of it would lose their thin leaves
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	float white = snow * smoothstep(0.2, 0.62, normalize(wn).y + (t.g - 0.45) * 0.7);
	ALBEDO = mix(COLOR.rgb * t.rgb * 2.1, vec3(0.86, 0.9, 0.95), white);
	ROUGHNESS = 0.8; SPECULAR = 0.2;
	ALBEDO *= 1.0 + 1.3 * smoothstep(0.1, 0.8, -(INV_VIEW_MATRIX * vec4(VIEW, 0.0)).y); // from below the light comes through
	EMISSION = ALBEDO * fill * smoothstep(5.0, 0.8, -VERTEX.z);
	BACKLIGHT = COLOR.rgb * t.rgb * 1.7 * (1.0 - white); // sun through the leaves
	if (!FRONT_FACING) { NORMAL = -NORMAL; } // both sides are lit as a part of the round crown
}
"""

const TRUNK := """
shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D tex : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float deep = 1.0; // 0 = no bumps (Low)
uniform float snow = 0.0;
uniform float fill = 0.0; // as in CARDS
varying float up;
void vertex() {
	up = (MODEL_MATRIX * vec4(NORMAL, 0.0)).y;
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
}
void fragment() { // COLOR.a: 1 = furrowed bark, 0 = birch
	vec4 t = texture(tex, UV);
	float h = mix(t.g, t.r, COLOR.a);
	if (deep > 0.0) {
		vec2 e = 1.5 / vec2(textureSize(tex, 0));
		vec4 tx = texture(tex, UV + vec2(e.x, 0.0)); vec4 ty = texture(tex, UV + vec2(0.0, e.y));
		vec2 d = vec2(mix(tx.g, tx.r, COLOR.a), mix(ty.g, ty.r, COLOR.a)) - h;
		NORMAL_MAP = vec3(0.5 - d.x * 1.6, 0.5 + d.y * 1.6, 1.0);
		NORMAL_MAP_DEPTH = mix(0.45, 1.5, COLOR.a);
	}
	vec3 c = COLOR.rgb * mix(h * h, h * 1.15, COLOR.a);
	float foot = smoothstep(1.1, 0.0, UV.y * 1.24 + (t.b - 0.5) * 1.5); // UV.y = how high up the tree
	c = mix(c, vec3(0.09, 0.13, 0.04) * (0.4 + h), foot * 0.6 * smoothstep(0.35, 0.65, t.b)); // moss near the ground
	c *= 0.82 + 0.36 * t.b;
	float white = snow * smoothstep(0.3, 0.6, up + (h - 0.5) * 0.3);
	ALBEDO = mix(c, vec3(0.86, 0.9, 0.95), white);
	EMISSION = ALBEDO * fill * 0.6 * smoothstep(2.5, 0.6, -VERTEX.z);
	ROUGHNESS = mix(0.7, 0.95, COLOR.a); SPECULAR = 0.2;
}
"""

const FALLING := """
shader_type spatial;
render_mode cull_disabled, world_vertex_coords, shadows_disabled, diffuse_burley;
// One leaf that comes loose now and then, sails down, lies a while and is gone. No script moves it.
uniform float snow = 0.0;
varying vec3 tone;
void vertex() {
	float period = INSTANCE_CUSTOM.y * 60.0;
	float drop = INSTANCE_CUSTOM.z * 16.0; // m to the ground
	float t = fract(TIME / period + INSTANCE_CUSTOM.x) * period;
	float air = drop / 0.95; // s
	float k = clamp(t / air, 0.0, 1.0);
	float swing = sin(t * 2.3 + INSTANCE_CUSTOM.w * 40.0);
	float live = step(t, air + 9.0) * (1.0 - smoothstep(air + 7.5, air + 9.0, t)) * (1.0 - step(0.5, snow)) * smoothstep(0.0, 0.3, t);
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 v = (VERTEX - o) * live;
	float a = swing * 0.9 * (1.0 - step(1.0, k));
	float b = t * 1.6 * (1.0 - step(1.0, k)) + INSTANCE_CUSTOM.w * 6.28;
	v = vec3(v.x, v.y * cos(a) - v.z * sin(a), v.y * sin(a) + v.z * cos(a));
	v = vec3(v.x * cos(b) + v.z * sin(b), v.y, v.z * cos(b) - v.x * sin(b));
	float still = min(t, air);
	VERTEX = o + v + vec3(still * 0.12 + sin(still * 2.3 + INSTANCE_CUSTOM.w * 40.0) * 0.16, -drop * k, still * 0.07 + cos(still * 1.7) * 0.12);
	NORMAL = normalize(vec3(sin(a) * 0.5, 1.0, 0.0));
	tone = pow(COLOR.rgb, vec3(2.2));
}
void fragment() { ALBEDO = tone; ROUGHNESS = 0.85; SPECULAR = 0.15; BACKLIGHT = tone * 0.7; if (!FRONT_FACING) { NORMAL = -NORMAL; } }
"""

static var _ico_verts: PackedVector3Array = PackedVector3Array()
static var _ico_tris: PackedInt32Array = PackedInt32Array()


## The leaves of one piece of the map.
class Chunk:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()


class Builder:
	var bark := SurfaceTool.new()
	var leaf := SurfaceTool.new()
	var noise := FastNoiseLite.new()
	var trees := 0
	var bushes := 0
	var cards := 0
	var chunks := {} # Vector2i -> Chunk
	var falling: Array = [] # [where a leaf comes loose, m to the ground, colour]
	var low := Materials.quality() < Materials.QUALITY_MEDIUM

	func _init() -> void:
		bark.begin(Mesh.PRIMITIVE_TRIANGLES)
		leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.frequency = 1.6
		noise.seed = 4242

	func chunk(at: Vector3) -> Chunk:
		var key := Vector2i(floori(at.x / Foliage.CHUNK), floori(at.z / Foliage.CHUNK))
		if not chunks.has(key):
			chunks[key] = Chunk.new()
		return chunks[key]

	## A yard tree `height` metres tall standing at `base` (the old crowns reached ~height + 0.75).
	func tree(base: Vector3, height: float) -> void:
		trees += 1
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(Vector3i(roundi(base.x * 10.0), roundi(base.y * 10.0), roundi(base.z * 10.0)))
		var s := clampf(height / 6.0, 0.75, 1.7)
		var pick := absi(hash(Vector3i(roundi(base.x * 7.0), 31, roundi(base.z * 7.0)))) % 100
		var kind := Foliage.OAK if pick < 50 else (Foliage.BIRCH if pick < 78 else Foliage.FIR)
		if kind == Foliage.FIR:
			_fir(base, height, s, rng)
			return
		var tones: Array[Color] = Foliage.BIRCH_TONES if kind == Foliage.BIRCH else Foliage.LEAF_TONES
		var tone: Color = tones[rng.randi() % tones.size()]
		var lean := Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12)) * s
		var top := base + Vector3(0, height * 0.66, 0) + lean
		var bark_col: Color = (Foliage.BIRCH_BARK if kind == Foliage.BIRCH else Foliage.BARK) * rng.randf_range(0.85, 1.1)
		var rough := 0.0 if kind == Foliage.BIRCH else 1.0
		# trunk: a short flare at the foot, then the tapering stem
		Foliage._limb(bark, base + Vector3(0, -0.05, 0), base + Vector3(0, 0.45, 0) + lean * 0.1, 0.27 * s, 0.2 * s, bark_col, rough, base.y)
		Foliage._limb(bark, base + Vector3(0, 0.4, 0) + lean * 0.1, top, 0.2 * s, 0.1 * s, bark_col, rough, base.y)
		var crown := base + Vector3(0, height * 0.8, 0) + lean * 1.2
		var clumps: Array = [] # [centre, radius]
		var n := rng.randi_range(3, 5)
		var a0 := rng.randf() * TAU
		for i in n:
			var a := a0 + TAU * float(i) / float(n) + rng.randf_range(-0.35, 0.35)
			var from := base + Vector3(0, height * rng.randf_range(0.45, 0.6), 0) + lean * 0.8
			var dir := Vector3(cos(a), rng.randf_range(0.75, 1.25), sin(a)).normalized()
			var to := from + dir * height * rng.randf_range(0.26, 0.34)
			Foliage._limb(bark, from, to, 0.075 * s, 0.035 * s, bark_col, rough, base.y)
			clumps.append([to + Vector3(0, 0.25 * s, 0), rng.randf_range(0.85, 1.05) * s])
		clumps.append([top + Vector3(0, 0.55 * s, 0), 1.05 * s])
		clumps.append([crown + Vector3(rng.randf_range(-0.3, 0.3), 0.75 * s, rng.randf_range(-0.3, 0.3)), 0.85 * s])
		for i in 4:
			var a := rng.randf() * TAU
			clumps.append([crown + Vector3(cos(a) * 0.7 * s, rng.randf_range(-0.2, 0.3) * s, sin(a) * 0.7 * s),
				rng.randf_range(0.7, 0.9) * s])
		_leaves(kind, clumps, Vector3(1.0, 0.86, 1.0), tone, crown, height * 0.5, base.y + 1.2, rng, 1.0)
		for i in 2 if low else 4:
			var c: Array = clumps[rng.randi() % clumps.size()]
			var at: Vector3 = (c[0] as Vector3) + Vector3(rng.randf_range(-0.8, 0.8), -0.4, rng.randf_range(-0.8, 0.8)) * float(c[1])
			falling.append([at, at.y - base.y - 0.07, tone.lerp(Color(0.72, 0.6, 0.2), rng.randf_range(0.1, 0.7))])

	## The dark inside of a crown or bush, and the leaves all over it.
	func _leaves(kind: int, clumps: Array, squash: Vector3, tone: Color, crown: Vector3, crown_r: float, floor_y: float,
			rng: RandomNumberGenerator, sway: float) -> void:
		var birch := kind == Foliage.BIRCH
		for c: Array in clumps:
			Foliage._clump(leaf, noise, c[0], float(c[1]) * (0.62 if birch else 0.8), squash, tone * (0.5 if birch else 0.56),
				crown, crown_r, rng.randi(), sway)
		var ch := chunk(crown)
		for c: Array in clumps:
			var at: Vector3 = c[0]
			var r: float = c[1]
			var size := clampf(r * (0.8 if kind == Foliage.BOX else 0.92), 0.22, 0.5 if kind == Foliage.BOX else (1.0 if birch else 0.86))
			size = maxf(size, r * 0.34) # the big round woods on the horizon: larger pictures, not thousands of them
			var count := int(4.0 * PI * r * r * (2.5 if birch else 2.9) / (size * size))
			if low:
				count = count * 5 / 10
				size *= 1.28
			var shade := rng.randf_range(0.9, 1.1)
			for i in count:
				var y := 1.0 - 2.0 * (float(i) + 0.5) / float(count)
				var a := float(i) * 2.39996 + rng.randf_range(-0.3, 0.3)
				var flat := sqrt(1.0 - y * y)
				var d := Vector3(cos(a) * flat, y, sin(a) * flat)
				var p := at + d * r * (rng.randf_range(0.74, 0.98) if kind != Foliage.OAK else rng.randf_range(0.72, 1.06)) * squash
				if p.y < floor_y or _inside(p, at, clumps, squash):
					continue
				var radial := (p - crown).normalized()
				var loose := 0.95 if kind == Foliage.OAK else 0.6 # turned every way: the edge of the crown gets ragged
				var face := (d * 0.8 + radial * 0.35 + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * loose).normalized()
				var up: Vector3
				if birch: # twigs hang straight down
					face.y *= 0.2
					face = face.normalized()
					up = (Vector3.UP + face * rng.randf_range(-0.25, 0.05)).normalized()
					p.y -= size * 0.18
				else:
					up = face.cross(Vector3.UP if absf(face.y) < 0.9 else Vector3.RIGHT).normalized().rotated(face, rng.randf() * TAU)
				var light := (0.74 + 0.34 * (d.y * 0.5 + 0.5)) * (0.82 + 0.2 * clampf((p - crown).length() / maxf(crown_r, 0.1), 0.0, 1.0)) \
					* shade * rng.randf_range(0.86, 1.14)
				var col := tone.lerp(Color(0.5, 0.52, 0.16), rng.randf_range(0.0, 0.2))
				_card(ch, kind, p, face, up, size * rng.randf_range(0.82, 1.15), size, crown,
					Color(col.r * light, col.g * light, col.b * light, sway * (0.45 + 0.55 * (d.y * 0.5 + 0.5))))

	## Deep inside another clump: nobody would see it.
	func _inside(p: Vector3, own: Vector3, clumps: Array, squash: Vector3) -> bool:
		for c: Array in clumps:
			if c[0] != own and ((p - (c[0] as Vector3)) / squash).length() < float(c[1]) * 0.74:
				return true
		return false

	## One picture of leaves: a square `size` wide round `at` (a birch one is a little longer).
	func _card(ch: Chunk, kind: int, at: Vector3, face: Vector3, up: Vector3, size: float, _room: float, crown: Vector3, col: Color) -> void:
		var side := up.cross(face).normalized() * size * 0.5
		var along := up * size * (0.62 if kind == Foliage.BIRCH else 0.5)
		var first := ch.v.size()
		var tile := Vector2(kind % 2, kind / 2) * 0.5
		for k in 4:
			var sx := -1.0 if k == 0 or k == 3 else 1.0
			var sy := 1.0 if k < 2 else -1.0
			var p := at + side * sx + along * sy
			ch.v.append(p)
			ch.n.append(((p - crown).normalized() * 0.75 + face * (0.35 if face.dot(p - crown) > 0.0 else -0.35)).normalized())
			ch.uv.append(tile + Vector2(0.25 + 0.246 * sx, 0.25 - 0.246 * sy))
			ch.c.append(col)
		ch.i.append_array(PackedInt32Array([first, first + 1, first + 2, first, first + 2, first + 3]))
		cards += 1

	## A fir of the same height: skirts of drooping branches round a straight stem. They start above head height.
	func _fir(base: Vector3, height: float, s: float, rng: RandomNumberGenerator) -> void:
		var tone: Color = Foliage.FIR_TONES[rng.randi() % Foliage.FIR_TONES.size()]
		var bark_col := Foliage.BARK * rng.randf_range(0.7, 0.85)
		var tip := base + Vector3(rng.randf_range(-0.08, 0.08), height + 0.55 * s, rng.randf_range(-0.08, 0.08))
		Foliage._limb(bark, base + Vector3(0, -0.05, 0), base + Vector3(0, 0.45, 0), 0.26 * s, 0.19 * s, bark_col, 1.0, base.y)
		Foliage._limb(bark, base + Vector3(0, 0.4, 0), tip, 0.19 * s, 0.02, bark_col, 1.0, base.y)
		var y0 := maxf(height * 0.36, 2.1)
		var y1 := height + 0.5 * s
		var wide := 0.3 * height + 0.15
		var crown := base + Vector3(0, y0 + (y1 - y0) * 0.35, 0)
		# the dark inside: two stacked cones
		for k in 2:
			var f0 := 0.06 + 0.42 * k
			var foot := base + Vector3(0, lerpf(y0, y1, f0), 0)
			Foliage._limb(leaf, foot, foot + (tip - foot) * (0.72 if k == 0 else 0.94), wide * 0.56 * (1.0 - f0), 0.04, tone * 0.7, 0.25)
		var ch := chunk(crown)
		var step := (0.62 if low else 0.44) * s
		var layers := int((y1 - y0) / step)
		for l in layers:
			var t := float(l) / float(layers)
			var reach := wide * pow(1.0 - t, 0.8) + 0.16
			var count := maxi(5, int(TAU * reach / ((0.95 if low else 0.62) * s)))
			var a0 := rng.randf() * TAU
			for b in count:
				var a := a0 + TAU * (float(b) + rng.randf_range(-0.22, 0.22)) / float(count)
				var out := Vector3(cos(a), 0, sin(a))
				var length := reach * rng.randf_range(0.86, 1.08)
				var from := base + Vector3(0, y0 + t * (y1 - y0) + rng.randf_range(-0.1, 0.1) * s, 0)
				var light := lerpf(0.8, 1.12, t) * rng.randf_range(0.85, 1.12)
				var col := Color(tone.r * light, tone.g * light, tone.b * light, 0.25 + 0.5 * t)
				_branch(ch, from, out, length, -0.1 - 0.34 * (1.0 - t) + 0.5 * maxf(t - 0.75, 0.0), crown, col,
					rng.randf_range(-0.5, 0.5), length * 0.36 + 0.16 * s)

	## One fir branch: a strip in two halves, the outer one drooping more.
	func _branch(ch: Chunk, from: Vector3, out: Vector3, length: float, drop: float, crown: Vector3, col: Color, roll: float,
			half: float) -> void:
		var d0 := (out + Vector3(0, drop + 0.18, 0)).normalized()
		var d1 := (out + Vector3(0, drop - 0.3, 0)).normalized()
		var pts := [from + d0 * length * 0.06, from + d0 * length * 0.5, from + d0 * length * 0.5 + d1 * length * 0.5]
		var side := (Vector3(-out.z, 0, out.x) + Vector3(0, roll, 0)).normalized() * half
		var first := ch.v.size()
		for k in 3:
			for sx: float in [-1.0, 1.0]:
				var p: Vector3 = (pts[k] as Vector3) + side * sx - Vector3(0, half * 0.22, 0)
				ch.v.append(p)
				ch.n.append((Vector3.UP * 0.75 + (p - crown).normalized() * 0.7 + out * 0.2).normalized())
				ch.uv.append(Vector2(0.25 + 0.246 * sx, 0.996 - 0.246 * k))
				var lit := 0.72 + 0.16 * k # darker near the stem
				ch.c.append(Color(col.r * lit, col.g * lit, col.b * lit, col.a))
		for k in 2:
			var q := first + k * 2
			ch.i.append_array(PackedInt32Array([q, q + 2, q + 1, q + 1, q + 2, q + 3]))
		cards += 1

	## A garden shrub of radius `radius` sitting on `base`.
	func bush(base: Vector3, radius: float) -> void:
		bushes += 1
		var r := maxf(radius, 0.2)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(Vector3i(roundi(base.x * 10.0), 7, roundi(base.z * 10.0)))
		var tone: Color = Foliage.LEAF_TONES[rng.randi() % Foliage.LEAF_TONES.size()] * 0.95
		var centre := base + Vector3(0, r * 0.7, 0)
		var clumps: Array = [[base + Vector3(0, r * 0.78, 0), r]]
		var n := rng.randi_range(2, 4)
		for i in n:
			var a := rng.randf() * TAU
			var rr := r * rng.randf_range(0.55, 0.72)
			var p := base + Vector3(cos(a) * r * 0.55, rr * 0.75, sin(a) * r * 0.55)
			clumps.append([p, rr])
		_leaves(Foliage.BOX, clumps, Vector3(1.0, 0.82, 1.0), tone, centre, r * 1.2, base.y + 0.04, rng, 0.4)

	func commit(parent: Node3D) -> void:
		if trees + bushes == 0:
			return
		var root := Node3D.new()
		root.name = "Foliage"
		parent.add_child(root)
		if trees > 0:
			var bm := MeshInstance3D.new()
			bm.name = "Bark"
			bark.generate_tangents()
			bm.mesh = bark.commit()
			bm.material_override = Foliage.bark_material()
			root.add_child(bm)
		var lm := MeshInstance3D.new()
		lm.name = "Leaves"
		lm.mesh = leaf.commit()
		lm.material_override = MapLife.leaf_material() # sways in the wind
		lm.layers = MapLight.SWAYING
		root.add_child(lm)
		var mat := Foliage.card_material()
		for key: Vector2i in chunks:
			var ch: Chunk = chunks[key]
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = ch.v
			arrays[Mesh.ARRAY_NORMAL] = ch.n
			arrays[Mesh.ARRAY_TEX_UV] = ch.uv
			arrays[Mesh.ARRAY_COLOR] = ch.c
			arrays[Mesh.ARRAY_INDEX] = ch.i
			var am := ArrayMesh.new()
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			var ci := MeshInstance3D.new()
			ci.name = "LeafCards_%d_%d" % [key.x, key.y]
			ci.mesh = am
			ci.material_override = mat
			ci.layers = MapLight.SWAYING
			ci.extra_cull_margin = 0.3
			root.add_child(ci)
		_fall(root)
		print("[PH] foliage: %d trees, %d bushes, %d leaf cards" % [trees, bushes, cards])

	func _fall(root: Node3D) -> void:
		if falling.is_empty():
			return
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v: Vector3 in [Vector3(0, 0, -0.075), Vector3(0.04, 0.008, 0.005), Vector3(0, 0, 0.075), Vector3(0, 0, -0.075), Vector3(0, 0, 0.075), Vector3(-0.04, 0.008, 0.005)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = st.commit()
		mm.instance_count = falling.size()
		var rng := RandomNumberGenerator.new()
		rng.seed = 77
		for i in falling.size():
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.8, 1.2)), falling[i][0]))
			mm.set_instance_color(i, falling[i][2])
			mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf_range(0.5, 1.0), clampf(float(falling[i][1]) / 16.0, 0.0, 1.0), rng.randf()))
		var mi := MultiMeshInstance3D.new()
		mi.name = "FallingLeaves"
		mi.multimesh = mm
		var m := ShaderMaterial.new()
		m.shader = Fx.shader("falling_leaf", Foliage.FALLING)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 16.0
		root.add_child(mi)


static func card_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Fx.shader("leaf_cards", CARDS % MapLife.WIND)
	m.set_shader_parameter("tex", Materials._surface_texture("leaves"))
	return m


static func bark_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Fx.shader("bark", TRUNK)
	m.set_shader_parameter("tex", Materials._surface_texture("bark"))
	m.set_shader_parameter("deep", 0.0 if Materials.quality() < Materials.QUALITY_MEDIUM else 1.0)
	return m


## Tapered 8-sided limb from a (radius r0) to b (radius r1), with a cap on top. `ground` = where the tree
## stands: the bark picture runs up from there without a seam.
static func _limb(st: SurfaceTool, a: Vector3, b: Vector3, r0: float, r1: float, col: Color, sway := 1.0, ground := 0.0) -> void:
	var axis := (b - a).normalized()
	var side := axis.cross(Vector3.FORWARD if absf(axis.y) > 0.9 else Vector3.UP)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized()
	var up2 := side.cross(axis).normalized()
	var segs := 8
	var around := maxf(1.0, roundf(TAU * (r0 + r1) * 0.5 / BARK_TILE.x)) / segs # whole pictures, so they meet
	var v0 := (a.y - ground) / BARK_TILE.y
	var v1 := v0 + a.distance_to(b) / BARK_TILE.y
	for i in segs:
		var t0 := TAU * float(i) / float(segs)
		var t1 := TAU * float(i + 1) / float(segs)
		var d0 := side * cos(t0) + up2 * sin(t0)
		var d1 := side * cos(t1) + up2 * sin(t1)
		var shade := 0.85 + 0.15 * (0.5 + 0.5 * d0.dot(Vector3(0.4, 0.3, 0.86).normalized()))
		var c := Color(col.r * shade, col.g * shade, col.b * shade, sway)
		var p00 := a + d0 * r0
		var p01 := a + d1 * r0
		var p10 := b + d0 * r1
		var p11 := b + d1 * r1
		var u0 := i * around
		var u1 := (i + 1) * around
		for v: Array in [[p00, d0, u0, v0], [p10, d0, u0, v1], [p11, d1, u1, v1], [p00, d0, u0, v0], [p11, d1, u1, v1], [p01, d1, u1, v0]]:
			st.set_color(c)
			st.set_normal(v[1])
			st.set_uv(Vector2(v[2], v[3]))
			st.add_vertex(v[0])
		for v: Vector3 in [b, b + d1 * r1, b + d0 * r1]: # cap
			st.set_color(c)
			st.set_normal(axis)
			st.set_uv(Vector2((v - b).dot(side), (v - b).dot(up2)) + Vector2(0, v1))
			st.add_vertex(v)


## One lumpy leaf clump: a noise-displaced icosphere. Normals stay radial from the crown
## centre (soft, rounded light like a real canopy instead of faceted rock); colour darkens
## underneath and towards the inside of the crown.
static func _clump(st: SurfaceTool, noise: FastNoiseLite, c: Vector3, r: float, squash: Vector3, tone: Color,
		crown: Vector3, crown_r: float, salt: int, sway := 1.0) -> void:
	_ensure_ico()
	var off := Vector3(float(salt % 97), float(salt % 53), float(salt % 31)) * 3.1
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var cols := PackedColorArray()
	pts.resize(_ico_verts.size())
	nrm.resize(_ico_verts.size())
	cols.resize(_ico_verts.size())
	for i in _ico_verts.size():
		var d: Vector3 = _ico_verts[i]
		var bump := noise.get_noise_3dv(d * 1.3 + off) * 0.22 + noise.get_noise_3dv(d * 3.4 + off) * 0.08
		var p := c + d * r * (1.0 + bump) * squash
		pts[i] = p
		var radial := (p - crown).normalized()
		nrm[i] = (radial * 0.55 + d * 0.45).normalized()
		var height_t := clampf(d.y * 0.5 + 0.5, 0.0, 1.0)
		var inner := clampf((p - crown).length() / maxf(crown_r, 0.1), 0.0, 1.0)
		var k := (0.72 + 0.34 * height_t) * (0.84 + 0.18 * inner) * (0.94 + bump * 0.5)
		cols[i] = Color(tone.r * k, tone.g * k, tone.b * k, sway * (0.35 + 0.65 * height_t)) # a = how far the wind moves it
	for t in range(0, _ico_tris.size(), 3):
		for j in 3:
			var vi := _ico_tris[t + j]
			st.set_color(cols[vi])
			st.set_normal(nrm[vi])
			st.set_uv(Vector2.ZERO)
			st.add_vertex(pts[vi])


## Unit icosphere, subdivided twice (162 vertices, 320 triangles), built once.
static func _ensure_ico() -> void:
	if not _ico_verts.is_empty():
		return
	var t := (1.0 + sqrt(5.0)) / 2.0
	var verts: Array[Vector3] = []
	for v: Vector3 in [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
			Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
			Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]:
		verts.append(v.normalized())
	var tris: Array = [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2,
		10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10,
		8, 6, 7, 9, 8, 1]
	for _level in 2:
		var mids := {}
		var out: Array = []
		for i in range(0, tris.size(), 3):
			var a: int = tris[i]
			var b: int = tris[i + 1]
			var c: int = tris[i + 2]
			var ab := _mid(verts, mids, a, b)
			var bc := _mid(verts, mids, b, c)
			var ca := _mid(verts, mids, c, a)
			out.append_array([a, ab, ca, b, bc, ab, c, ca, bc, ab, bc, ca])
		tris = out
	_ico_verts = PackedVector3Array(verts)
	_ico_tris = PackedInt32Array(tris)


static func _mid(verts: Array[Vector3], mids: Dictionary, a: int, b: int) -> int:
	var key := Vector2i(mini(a, b), maxi(a, b))
	if mids.has(key):
		return mids[key]
	verts.append(((verts[a] + verts[b]) * 0.5).normalized())
	mids[key] = verts.size() - 1
	return verts.size() - 1
