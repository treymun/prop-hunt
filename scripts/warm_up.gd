class_name WarmUp
extends SubViewport
## Things that first come up in the middle of a fight, drawn once behind the loading card (1.29.0). The first time a PC
## sees a new kind of surface its graphics card has to be taught it, and the picture stands still meanwhile: 5 to 1800 ms,
## again after every update of the game or of the driver. `--spikes` names such stops ("new pipelines").
## A small picture of its own far below the map, with the settings of the real one: what is taught belongs to those.
## Something new that shows up in mid-play (another material, another shader, see-through for the first time) belongs in here.

const SIDE := 96 # pixels
const PICTURES := 4 # how many are drawn of it

static var _done := "" # the graphics settings and guns it was done for
static var _kinds := {} # what may go see-through: the kinds of surface seen so far

var _all := false
var _guns: Array = []
var _kit := {} # (1.33.0) a map made for Zombies: its zombies, presents and wonder weapon's effects come up in mid-play too
var _n := 0


## After a map was built: everything for new graphics settings, else only what this map has and no other had.
static func run(game: Node3D) -> void:
	if Fx.off() or Net.args.has("no-warm-up"):
		return
	var real := game.get_viewport()
	var guns: Array = game.fight.guns_about()
	Weapons.keep(guns)
	var key := str([Materials.quality(), real.msaa_3d, real.use_hdr_2d])
	if guns.size() > Arsenal.PROP_HUNT.size():
		key += " and all guns"
		Sfx.ready_for_guns()
	var w := WarmUp.new()
	w._guns = guns
	if game.fight.mode == PH.Mode.ZOMBIES or game.mode == PH.Mode.ZOMBIES: # (the map is built in the lobby: the next round's mode)
		w._kit = HordePlan.kit(game.map_id)
	w.name = "WarmUp"
	w._all = key != _done
	if w._all:
		_done = key
		_kinds.clear()
	w.size = Vector2i(SIDE, SIDE)
	w.msaa_3d = real.msaa_3d
	w.use_hdr_2d = real.use_hdr_2d
	w.use_debanding = real.use_debanding
	w.positional_shadow_atlas_size = 256
	w.gui_disable_input = true
	w.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	game.add_child(w)


func _ready() -> void:
	var t := Time.get_ticks_usec()
	var cam := Camera3D.new()
	cam.position = Vector3(0, -400, 0)
	add_child(cam)
	cam.current = true
	var stage := Node3D.new()
	add_child(stage)
	stage.position = cam.position + Vector3(0, -0.9, -3.0)
	if _all:
		_people_and_guns(cam, stage)
	if not _kit.is_empty():
		_horde(stage)
	var fresh := _glassy(stage)
	print("[PH] warm-up: %s%s%d kinds of things that go see-through, in %d ms" % ["people, guns, " if _all else "", "zombies, presents, " if not _kit.is_empty() else "",
		fresh, roundi((Time.get_ticks_usec() - t) / 1000.0)])
	if not _all and fresh == 0 and _kit.is_empty():
		queue_free()


func _people_and_guns(cam: Camera3D, stage: Node3D) -> void:
	# a fallen body fades away, and somebody half see-through is another surface than the person before
	for i in 3:
		var b := PropLibrary.make_lobby_visual(i)
		stage.add_child(b)
		b.position.x = i - 1
		b.mesh.transparency = 0.5
	# what people wear and hold: hats (cloth, and the one that glows), the guns as they come and painted
	for which: int in [1, Progress.HATS.size() - 1]:
		var hat := Hats.make(which)
		stage.add_child(hat)
		hat.position = Vector3(signf(which - 2) * 0.3, 1.7, 0.5)
	for which in 2:
		for g: Node3D in _guns.map(func(k: int) -> Node3D: return Weapons.make(k, true)):
			stage.add_child(g)
			g.position = Vector3(which - 0.5, 0.9, 0.5)
			Weapons.paint(g, which)
		# the guns in front of the eyes: the Last Stand rifle comes up in a moment that must not stutter
		var gun := ViewGun.new()
		cam.add_child(gun)
		gun.dress(which)
		for k: int in _guns:
			gun.have(k)
			gun.guns[k].visible = true
		if which == 0: # in everybody's hands
			for look: String in ["tee", "tie", "laststand"]:
				var arms := ViewArms.make_arms(look)
				gun.add_child(arms)
				ViewGun._own_layer(arms)
	# a prop that breaks, a shot, its case, a grenade
	var at := stage.global_position + Vector3(0, 1, 0.5)
	Fx.break_prop(stage, 0, stage.global_transform, Vector3.FORWARD)
	Fx.muzzle_flash(stage, at, Vector3.RIGHT, 0.3, true)
	Fx.tracer(stage, at, at + Vector3.RIGHT, Color(1.0, 0.9, 0.6), 0.02, 0.5)
	GunFx.casing(stage, at, Vector3.UP, Color(0.85, 0.66, 0.3))
	GunFx.casing(stage, at, Vector3.UP, Color(0.72, 0.16, 0.12), true)
	var grenade := GrenadeLook.make_model()
	stage.add_child(grenade)
	grenade.position = Vector3(0.3, 1, 0.5)
	Fx.explosion(stage, at)
	var smoke := SmokeCloud.new() # (1.32.0) Bomb's smoke grenade: its puffs are a surface of their own
	stage.add_child(smoke)
	smoke.position = Vector3(0, 0, 1.0)


## (1.33.0) A map made for Zombies: each of its zombies (one frozen, as the Cryo-Blaster leaves them), every present with its green
## glow (the --spikes run on the Manor stopped 286 ms when the first Tip jar came down), the whirlpool, the arc, the big light of Boom.
func _horde(stage: Node3D) -> void:
	var kinds: Array = (_kit.get("zombies", []) as Array).duplicate()
	for k: String in ["special", "boss"]:
		if _kit.has(k):
			kinds.append(int(_kit[k]))
	for i in kinds.size():
		var b := ZombieBody.make_zombie(int(kinds[i]), i)
		stage.add_child(b)
		b.position = Vector3(i * 0.4 - 1.0, 0, -0.5)
		if i == 0:
			b.freeze(1.0)
	for kind in HordeShop.GIFTS.size():
		var path := "res://assets/fps/%s.glb" % HordeShop.GIFTS[kind][1]
		if not ResourceLoader.exists(path):
			continue
		var m := (load(path) as PackedScene).instantiate() as Node3D
		stage.add_child(m)
		m.position = Vector3(kind * 0.3 - 1.0, 1.2, 0.3)
		for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			mi.material_overlay = HordeShop._glow_skin()
	var at := stage.global_position + Vector3(0, 1, 0.5)
	GunFx.vortex(stage, at, 0.4, 1.0, false)
	GunFx.bolt(stage, PackedVector3Array([at, at + Vector3(0.5, 0.2, 0)]), Arsenal.ray_color(Arsenal.COIL, false), 0.3)
	Fx.ring(stage, at, Color(0.6, 1.0, 0.4, 0.8), 1.0, 0.4, 0.14)
	Fx.light(stage, at + Vector3.UP, Color(1.0, 0.95, 0.8), 14.0, 45.0, 0.3)


## Things between a prop and its camera go see-through (PropView): one of every kind of surface among them, drawn that way.
func _glassy(stage: Node3D) -> int:
	var kind_of := {} # material -> its kind
	var before := _kinds.size()
	for group in ["decoy", "lookalike", "furniture"]:
		for body in get_tree().get_nodes_in_group(group):
			var parts: Array[GeometryInstance3D] = []
			PropView._meshes(body, parts)
			for part in parts:
				var mi := part as MeshInstance3D
				if mi == null or mi.mesh == null:
					continue
				var fresh := false
				for s in mi.mesh.get_surface_count():
					var m := mi.get_active_material(s)
					if not kind_of.has(m):
						kind_of[m] = _kind(m)
					var key := [kind_of[m], mi.mesh.surface_get_format(s) if mi.mesh is ArrayMesh else 0]
					fresh = fresh or not _kinds.has(key)
					_kinds[key] = true
				if fresh:
					var copy := MeshInstance3D.new()
					copy.mesh = mi.mesh
					copy.material_override = mi.material_override
					copy.material_overlay = mi.material_overlay
					for s in mi.mesh.get_surface_count():
						copy.set_surface_override_material(s, mi.get_surface_override_material(s))
					copy.transparency = 0.5
					stage.add_child(copy)
	return _kinds.size() - before


## Materials that differ only in colours, textures and amounts are one kind: the same program on the graphics card.
static func _kind(m: Material) -> String:
	if m is ShaderMaterial:
		return str((m as ShaderMaterial).shader)
	var out := ""
	if m != null:
		for p: Dictionary in m.get_property_list():
			if int(p["type"]) in [TYPE_BOOL, TYPE_INT] and p["name"] != "render_priority":
				out += "%d " % int(m.get(p["name"]))
	return out


func _process(_delta: float) -> void:
	_n += 1
	if _n == PICTURES:
		queue_free()
