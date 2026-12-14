class_name HordeShop
extends Node3D
## Everything one spends points on in the zombie mode (1.30.0): boarded-up ways, guns on the walls, the weapon crate, the workbench
## that makes a gun better and the drink machines; and the presents the dead drop now and then. The server sells, every screen
## builds the same things from HordePlan and the baked floor. A child of Horde.

const ROLL := 3.3 # s the crate takes to choose...
const WAITS := 9.0 # ...and how long the gun waits to be taken
const REACH := 1.95
const BOON := 25.0 # s a present works
const LIES := 26.0 # s it lies there
const CHANCE := 0.035 # that one of them drops something
const MOST_DROPS := 4 # in one wave

enum {DOOR, GUN, BOX, BENCH, DRINK}
enum Gift {AMMO, SKULL, MONEY, NUKE, KIT}
const GIFTS := [["Full ammo", "ammo", "vo_z_ammo", 0.78], ["One shot kills", "skull", "vo_z_kill", 1.15], ["Double points", "money", "vo_z_points", 1.1], ["Boom", "bomb", "vo_z_nuke", 1.1], ["All well again", "kit", "vo_z_fix", 1.1]]
const WOODS := [Color(0.56, 0.42, 0.27), Color(0.46, 0.34, 0.22), Color(0.62, 0.50, 0.35)]

var horde: Horde
var open := 0 # synced, bits: the ways that are free
var insta := 0 # synced: s one shot is enough
var twice := 0 # synced: s points count double
var box := PackedInt32Array() # synced: the crate is open: [whose it is, which gun, better, may be taken]

# server
var _insta_t := 0.0
var _twice_t := 0.0
var _box_t := 0.0
var _gifts := {} # id -> [kind, place, s left]
var _gift_ids := 0
var _made := 0 # in this wave
var _link_made := 0
# every screen
var _built_for: Node = null
var _doors: Array = [] # one for each way: {"body", "look", "planks"} ({} = open)
var _links: Array = []
var _things: Array = [] # [[what, place, yaw]] as baked
var _nodes: Array = [] # their nodes
var _flying: Array = [] # planks on their way: [node, velocity, spin, s]
var _shown := {} # gift id -> [node, kind, place, s]
var _lid: Node3D
var _lid_angle := 0.0
var _box_guns: Array = []
var _box_t_here := 0.0
var _box_light: OmniLight3D
var _t := 0.0
var _looked := false


func _plan() -> Array:
	return HordePlan.DOORS[clampi(horde.fight.game.map_id, 0, HordePlan.DOORS.size() - 1)]


func is_open(i: int) -> bool:
	return open & (1 << i) != 0


# ------------------------------------------------------------------ server

func begin() -> void:
	open = int(Net.args.get("doors", (1 << _plan().size()) - 1 if bool(horde.fight.game.rule("doors")) else 0)) # test hook: --doors=255 starts with the ways free
	insta = 0
	twice = 0
	_insta_t = 0.0
	_twice_t = 0.0
	box = PackedInt32Array()
	_gifts.clear()
	_made = 0
	_build()


func stop() -> void:
	open = 0
	insta = 0
	twice = 0
	box = PackedInt32Array()
	_gifts.clear()
	_clear()


func wave_begins() -> void:
	_made = 0


func tick(delta: float) -> void:
	if _insta_t > 0.0 or insta > 0:
		_insta_t = maxf(_insta_t - delta, 0.0)
		insta = ceili(_insta_t)
	if _twice_t > 0.0 or twice > 0:
		_twice_t = maxf(_twice_t - delta, 0.0)
		twice = ceili(_twice_t)
	if not box.is_empty():
		_box_t += delta
		if box[3] == 0 and _box_t >= ROLL:
			box = PackedInt32Array([box[0], box[1], box[2], 1])
		elif _box_t >= ROLL + WAITS or horde.fight.game.get_player(box[0]) == null:
			box = PackedInt32Array()
	for id: int in _gifts.keys():
		var g: Array = _gifts[id]
		g[2] = float(g[2]) - delta
		if float(g[2]) <= 0.0:
			_gifts.erase(id)
			_took.rpc(id, 0)
			continue
		for p in horde.standing():
			var d: Vector3 = p.global_position - (g[1] as Vector3)
			if Vector2(d.x, d.z).length() < 1.25 and absf(d.y) < 1.7:
				_gifts.erase(id)
				_took.rpc(id, p.peer_id)
				_unwrap(g[0], p)
				break


## The areas one can walk to, from the start through the free ways.
func open_areas() -> Dictionary:
	var out := {0: true}
	var nm := HordePlan.floor_of(horde.fight.game.map_id)
	if nm == null:
		return out
	var doors: Array = nm.get_meta("doors")
	var more := true
	while more:
		more = false
		for i in doors.size():
			if is_open(i) and out.has(doors[i][0]) != out.has(doors[i][1]):
				out[doors[i][0]] = true
				out[doors[i][1]] = true
				more = true
	return out


func at_gap(at: Vector3) -> bool:
	if open == 0:
		return false
	var plan := _plan()
	for i in plan.size():
		if not is_open(i):
			continue
		var d: Array = plan[i]
		var off: Vector3 = at - (d[0] as Vector3)
		var along := off.x if str(d[2]) == "x" else off.z
		var through := off.z if str(d[2]) == "x" else off.x
		if absf(through) < 0.85 and absf(along) < float(d[1]) * 0.5 + 0.6 and absf(off.y) < 1.6:
			return true
	return false


## What a thing costs this player, and what they read: [price, words, can it be had at all].
func _offer(p: Node, kind: int, i: int) -> Array:
	match kind:
		DOOR:
			var d: Array = _plan()[i]
			return [int(d[3]), "Open the way to %s" % d[4], not is_open(i)]
		GUN:
			var gun: int = _things[i][0]
			var price: int = HordePlan.PRICES[gun]
			if p.slot_of(gun) >= 0:
				var full: bool = p.spare_of(gun) >= Arsenal.spare(gun, p.is_better(gun))
				return [roundi(price * (0.5 if not p.is_better(gun) else 1.5)), "Rounds for the %s" % Arsenal.gun_name(gun) if not full else "Your pockets are full", not full]
			return [price, Arsenal.gun_name(gun), true]
		BOX:
			if not box.is_empty():
				if box[3] == 0:
					return [0, "", false]
				if box[0] != p.peer_id:
					var who: Node = horde.fight.game.get_player(box[0])
					return [0, "%s may take this" % (who.display_name if who != null else "Somebody else"), false]
				return [0, "Take the %s%s" % [Arsenal.gun_name(box[1]), " (improved)" if box[2] == 1 else ""], true]
			return [HordePlan.PRICES[HordePlan.CRATE], "A gun from the crate, whatever comes", true]
		BENCH:
			var gun: int = p.weapon
			if p.is_better(gun):
				return [0, "Your %s is as good as it gets" % Arsenal.gun_name(gun), false]
			return [HordePlan.PRICES[HordePlan.BENCH], "Improve your %s: twice the damage" % Arsenal.gun_name(gun), true]
		DRINK:
			var n: int = int(_things[i][0]) - HordePlan.DRINK
			if Perks.has(p.perks, n):
				return [0, "You have had a %s" % Perks.title(n), false]
			return [int(Perks.LIST[n][2]), "%s: %s" % [Perks.title(n), str(Perks.LIST[n][1]).to_lower()], true]
	return [0, "", false]


## What this player stands in front of: [kind, number] or [].
func near(p: Node, slack := 0.0) -> Array:
	var at: Vector3 = p.global_position
	var fwd: Vector3 = -(p.head as Node3D).global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var best := []
	var worth := INF
	var plan := _plan()
	for i in plan.size():
		if is_open(i) or absf((plan[i][0] as Vector3).y - at.y) > 1.6:
			continue
		var d: Array = plan[i]
		var along := Vector3(1, 0, 0) if str(d[2]) == "x" else Vector3(0, 0, 1)
		var half := float(d[1]) * 0.5
		var spot: Vector3 = (d[0] as Vector3) + along * clampf((at - (d[0] as Vector3)).dot(along), -half, half)
		var to := (spot - at).slide(Vector3.UP)
		var far := to.length()
		if far < 1.75 + slack and far < worth and (slack > 0.0 or far < 0.5 or to.normalized().dot(fwd) > 0.25):
			worth = far
			best = [DOOR, i]
	for i in _things.size():
		var t: Array = _things[i]
		var spot: Vector3 = t[1]
		if absf(spot.y - at.y - (1.45 if int(t[0]) < HordePlan.CRATE else 0.0)) > 1.5:
			continue
		var to := (spot - at).slide(Vector3.UP)
		var far := to.length()
		if far < REACH + slack and far < worth and (slack > 0.0 or to.normalized().dot(fwd) > 0.35):
			worth = far
			best = [_kind_of(t[0]), i]
	return best


static func _kind_of(what: int) -> int:
	if what < HordePlan.CRATE:
		return GUN
	if what == HordePlan.CRATE:
		return BOX
	return BENCH if what == HordePlan.BENCH else DRINK


func prompt(me: Node) -> Array:
	var n := near(me)
	if n.is_empty():
		return []
	var o := _offer(me, n[0], n[1])
	if o[1] == "":
		return []
	if not o[2]:
		return ["", o[1], 0.0, true]
	var price := int(o[0])
	return [Net.key_text("use"), o[1] + ("  ·  %d" % price if price > 0 else ""), 0.0, me.cash >= price]


## Owner: the use key.
func use_pressed(p: Node) -> void:
	var n := near(p)
	if n.is_empty():
		return
	var o := _offer(p, n[0], n[1])
	if not o[2] or int(o[0]) > p.cash:
		Sfx.play_ui(horde.fight.game, "denied", -6.0)
		return
	_buy.rpc_id(1, n[0], n[1])


@rpc("any_peer", "call_local", "reliable")
func _buy(kind: int, i: int) -> void:
	if not multiplayer.is_server() or not horde._on() or not horde.fight.live():
		return
	var p: Node = horde.fight.game.get_player(multiplayer.get_remote_sender_id())
	if p == null or not p.alive or p.down or p.team != PH.Team.HUNTER or kind < DOOR or kind > DRINK or i < 0 or i >= (_plan().size() if kind == DOOR else _things.size()):
		return
	if kind != DOOR and _kind_of(_things[i][0]) != kind:
		return
	var at: Vector3 = _plan()[i][0] if kind == DOOR else _things[i][1]
	var wide: float = float(_plan()[i][1]) * 0.5 if kind == DOOR else 0.0
	var o := _offer(p, kind, i)
	if at.distance_to(p.global_position + Vector3.UP * (1.45 if kind == GUN else 0.0)) > REACH + wide + 1.3 or not o[2] or p.cash < int(o[0]):
		return
	p.cash -= int(o[0])
	match kind:
		DOOR:
			_free_way(i)
			horde.fight.game._feed.rpc("%s opened the way to %s" % [p.display_name, _plan()[i][4]])
			print("[PH] horde: %s opens the way to %s" % [p.display_name, _plan()[i][4]])
		GUN:
			give_gun(p, _things[i][0], false)
		BOX:
			if box.is_empty():
				_roll(p)
			else:
				give_gun(p, box[1], box[2] == 1)
				box = PackedInt32Array()
		BENCH:
			give_gun(p, p.weapon, true)
		DRINK:
			var n: int = int(_things[i][0]) - HordePlan.DRINK
			p.perks = Perks.with(p.perks, n)
			if n == Perks.TOUGH:
				p.max_health = int(horde.fight.game.rule("health")) * 2
				p.health = p.max_health
	if kind != DOOR:
		print("[PH] horde: %s buys %s" % [p.display_name, o[1]])
	_sold.rpc(kind, i)


func _free_way(i: int) -> void:
	open |= 1 << i
	var areas := open_areas()
	var nm := HordePlan.floor_of(horde.fight.game.map_id)
	var doors: Array = nm.get_meta("doors")
	for k in doors.size(): # (the other boards between the same two places come down as well)
		if not is_open(k) and areas.has(doors[k][0]) and areas.has(doors[k][1]):
			open |= 1 << k


func _roll(p: Node) -> void:
	var may := []
	for g: int in Arsenal.PRIMARY:
		if p.slot_of(g) < 0:
			may.append(g)
	_box_t = 0.0
	box = PackedInt32Array([p.peer_id, may[randi() % may.size()], int(randf() < 0.28), 0])


## A gun into somebody's hands (full). Somebody who has it already gets it better or filled up.
func give_gun(p: Node, gun: int, better: bool) -> void:
	var fight := horde.fight
	fight.cancel_reload(p)
	if p.slot_of(gun) < 0:
		if p.gun_a < 0:
			p.gun_a = gun
		elif p.gun_b < 0:
			p.gun_b = gun
		else:
			var old: int = p.weapon
			p.better &= ~(1 << maxi(old, 0))
			if p.slot_of(old) == 1:
				p.gun_b = gun
			else:
				p.gun_a = gun
	if better:
		p.better |= 1 << gun
	p.set_rounds(gun, Arsenal.mag(gun, p.is_better(gun)), Arsenal.spare(gun, p.is_better(gun)))
	p.weapon = gun
	p.take_guns.rpc_id(p.peer_id, p.gun_a, p.gun_b, gun)


# ------------------------------------------------------------------ server: presents

func maybe_drop(at: Vector3, sure: bool) -> void:
	var want := sure or (Net.args.has("gifts") and randf() < 0.5) # test hook: --gifts
	var luck: float = MatchRules.GIFT_LUCK[int(horde.fight.game.rule("gifts"))]
	if luck <= 0.0 or (not want and (_made >= roundi(MOST_DROPS * luck) or randf() > CHANCE * luck)):
		return
	_made += 1
	_gift_ids += 1
	var kind := randi() % GIFTS.size()
	if kind == Gift.NUKE and (sure or horde.beasts.size() < 4):
		kind = Gift.AMMO
	_gifts[_gift_ids] = [kind, at, LIES]
	_left_behind.rpc(_gift_ids, kind, at)
	print("[PH] horde: a present: %s" % GIFTS[kind][0])


func _unwrap(kind: int, by: Node) -> void:
	print("[PH] horde: %s picks up: %s" % [by.display_name, GIFTS[kind][0]])
	var all: Array = horde._folks().filter(func(p: Node) -> bool: return p.alive)
	match kind:
		Gift.AMMO:
			for p in all:
				for g: int in [p.gun_a, p.gun_b]:
					if g >= 0:
						p.set_rounds(g, maxi(p.mag_of(g), Arsenal.mag(g, p.is_better(g))) if not p.reloading else p.mag_of(g), Arsenal.spare(g, p.is_better(g)))
				p.grenades_left = maxi(p.grenades_left, 3)
		Gift.SKULL:
			_insta_t = BOON
			insta = int(BOON)
		Gift.MONEY:
			_twice_t = BOON
			twice = int(BOON)
		Gift.NUKE:
			for z: Horde.Beast in horde.beasts.values():
				if z.kind == ZombieBody.K.BRUTE:
					z.hp = maxi(z.hp - roundi(z.most * 0.3), 1)
					horde.boss = ceili(100.0 * z.hp / z.most)
				else:
					var made := _made
					_made = MOST_DROPS
					horde.kill(z, null, false, (z.at - (by as Node3D).global_position).slide(Vector3.UP).normalized(), 1.0, Firefight.BY_GRENADE)
					_made = made
			for p in all:
				horde.fight._medal.rpc_id(p.peer_id, "", horde._pay(p, 400))
		Gift.KIT:
			horde.all_up()
			for p in all:
				p.health = p.max_health


@rpc("authority", "call_local", "reliable")
func _left_behind(id: int, kind: int, at: Vector3) -> void:
	if Fx.off(): # (practice bots want to know about it too)
		_shown[id] = [null, kind, at, 0.0]
		return
	var n := Node3D.new()
	add_child(n)
	n.global_position = at + Vector3.UP * 0.85
	var path := "res://assets/fps/%s.glb" % GIFTS[kind][1]
	if ResourceLoader.exists(path):
		var m := (load(path) as PackedScene).instantiate() as Node3D
		var k: float = GIFTS[kind][3]
		m.scale = Vector3.ONE * k
		m.position.y = -0.2 * k
		n.add_child(m)
		for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			mi.material_overlay = _glow_skin()
	var l := OmniLight3D.new()
	l.light_color = Color(0.55, 1.0, 0.35)
	l.light_energy = 1.1
	l.omni_range = 2.8
	n.add_child(l)
	_shown[id] = [n, kind, at, 0.0]
	Sfx.play_at(horde.fight.game, "objective", at + Vector3.UP, -2.0, 8.0)


static var _glow_mat: ShaderMaterial


## Presents shine green round the edges.
static func _glow_skin() -> ShaderMaterial:
	if _glow_mat == null:
		_glow_mat = ShaderMaterial.new()
		_glow_mat.shader = Fx.shader("present", """shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled;
void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	ALBEDO = vec3(0.42, 1.0, 0.22) * (edge * (1.0 + 0.35 * sin(TIME * 4.0)) + 0.03);
}""")
	return _glow_mat


## Picked up by `who`, or gone by itself (0).
@rpc("authority", "call_local", "reliable")
func _took(id: int, who: int) -> void:
	if not _shown.has(id):
		return
	var s: Array = _shown[id]
	_shown.erase(id)
	var at: Vector3 = s[2]
	if s[0] == null:
		return
	(s[0] as Node).queue_free()
	if who == 0:
		return
	var game: Node = horde.fight.game
	var kind: int = s[1]
	Sfx.play_ui(game, "powerup", -3.0)
	Sfx.play_voice(game, GIFTS[kind][2], 0.35)
	Fx.ring(game, at + Vector3.UP * 0.4, Color(0.6, 1.0, 0.4, 0.8), 2.6, 0.4, 0.14)
	if game.hud and kind != Gift.NUKE:
		game.hud.fight.banner(GIFTS[kind][0], Color.WHITE)
	if kind == Gift.NUKE:
		Sfx.play_at(game, "blast", at, 2.0, 60.0, false)
		Fx.light(game, at + Vector3.UP * 1.6, Color(1.0, 0.95, 0.8), 14.0, 45.0, 0.9)
		var me: Node = game.local_player()
		if me != null and me.camera != null:
			me.add_camera_shake(5.0, 0.7)


@rpc("authority", "call_local", "reliable")
func _sold(kind: int, i: int) -> void:
	var game: Node = horde.fight.game
	var at: Vector3 = (_plan()[i][0] as Vector3) + Vector3.UP if kind == DOOR else (_things[i][1] as Vector3) + Vector3.UP * (1.0 if kind != GUN else 0.0)
	match kind:
		DOOR:
			Sfx.play_at(game, "buy", at, -4.0)
		GUN:
			Sfx.play_at(game, "buy", at, -2.0)
		BOX:
			if not box.is_empty() and box[3] == 0 or _box_t_here <= 0.0:
				Sfx.play_at(game, "chest", at, 0.0, 8.0)
			Sfx.play_at(game, "buy", at, -5.0)
		BENCH:
			Sfx.play_at(game, "upgrade", at, 0.0, 8.0)
			if not Fx.off():
				for k in 4:
					get_tree().create_timer(0.15 + k * 0.45).timeout.connect(func() -> void:
						Fx.emit(game, at + Vector3(randf_range(-0.4, 0.4), 0.0, randf_range(-0.15, 0.15)), Fx.bit_mesh("chip"), {"amount": 14, "life": 0.5, "dir": Vector3.UP, "spread": 70.0,
							"vel": Vector2(1.5, 5.0), "scale": Vector2(0.3, 0.7), "ramp": [Color(3.0, 2.2, 0.9), Color(1.6, 0.6, 0.1, 0.0)]}))
		DRINK:
			Sfx.play_at(game, "drink", at, 0.0, 6.0)


# ------------------------------------------------------------------ every screen: building it

func _clear() -> void:
	for c in get_children():
		c.queue_free()
	_built_for = null
	_doors.clear()
	_links.clear()
	_things.clear()
	_nodes.clear()
	_flying.clear()
	_shown.clear()
	_box_guns.clear()
	_lid = null
	_box_light = null
	_box_t_here = 0.0


func _build() -> void:
	var game: Node = horde.fight.game
	if game._map == null or _built_for == game._map:
		return
	_clear()
	_built_for = game._map
	horde._lay_floor()
	var nm := HordePlan.floor_of(game.map_id)
	if nm == null:
		return
	var plan := _plan()
	for i in plan.size():
		_doors.append(_boards(i, plan[i]) if not is_open(i) else {})
		_links.append(false)
	for g: Array in HordePlan.GAPS[game.map_id]:
		var l := NavigationLink3D.new()
		l.start_position = g[0]
		l.end_position = g[1]
		add_child(l)
	_things = nm.get_meta("things")
	for t: Array in _things:
		_nodes.append(_stand(t))


func _process(delta: float) -> void:
	if not horde._on():
		if _built_for != null:
			_clear()
		return
	_build()
	if _built_for == null:
		return
	_t += delta
	for i in _doors.size():
		if not is_open(i):
			continue
		if not (_doors[i] as Dictionary).is_empty():
			_tear_down(i)
		if not _links[i]:
			_links[i] = true
			_link(i)
	if Fx.off():
		return
	if not _looked and Net.args.has("horde-look"):
		_looked = true
		_look_at_all(str(Net.args["horde-look"]))
	for f: Array in _flying.duplicate():
		var n: Node3D = f[0]
		f[3] = float(f[3]) + delta
		f[1] = (f[1] as Vector3) + Vector3.DOWN * 11.0 * delta
		n.global_position += (f[1] as Vector3) * delta
		var spin: Vector3 = f[2]
		if spin.length() > 0.01:
			n.quaternion = (Quaternion(spin.normalized(), spin.length() * delta) * n.quaternion).normalized()
		if n.global_position.y < float(f[4]) and (f[1] as Vector3).y < 0.0:
			n.global_position.y = float(f[4])
			f[1] = Vector3((f[1] as Vector3).x * 0.45, -(f[1] as Vector3).y * 0.25, (f[1] as Vector3).z * 0.45)
			f[2] = (f[2] as Vector3) * 0.3
		if float(f[3]) > 2.4:
			n.scale = Vector3.ONE * maxf(1.0 - (float(f[3]) - 2.4) / 0.5, 0.02)
		if float(f[3]) > 2.9:
			n.queue_free()
			_flying.erase(f)
	for id: int in _shown:
		var s: Array = _shown[id]
		s[3] = float(s[3]) + delta
		var n: Node3D = s[0]
		n.rotation.y = _t * 2.0
		n.position.y = (s[2] as Vector3).y + 0.85 + sin(_t * 2.6 + id) * 0.07
		n.scale = Vector3.ONE * minf(float(s[3]) * 4.0, 1.0)
		n.visible = float(s[3]) < LIES - 6.0 or fmod(float(s[3]), 0.5 if float(s[3]) < LIES - 2.5 else 0.24) > 0.1
	_run_box(delta)


func _link(i: int) -> void:
	var d: Array = _plan()[i]
	var along := Vector3(1, 0, 0) if str(d[2]) == "x" else Vector3(0, 0, 1)
	var n := maxi(floori(float(d[1]) / 1.3), 1)
	for k in n:
		var off := along * ((k + 0.5) / n - 0.5) * maxf(float(d[1]) - 0.8, 0.0) if n > 1 else Vector3.ZERO
		var two := HordePlan.sides(d, 0.62)
		var l := NavigationLink3D.new()
		l.start_position = (two[0] as Vector3) + off
		l.end_position = (two[1] as Vector3) + off
		add_child(l)


# ------------------------------------------------------------------ the boards

func _boards(i: int, d: Array) -> Dictionary:
	var c: Vector3 = d[0]
	var w: float = d[1]
	var turn := 0.0 if str(d[2]) == "x" else PI * 0.5
	var space := get_world_3d().direct_space_state
	var high := 2.3
	var lintel := space.intersect_ray(PhysicsRayQueryParameters3D.create(c + Vector3.UP * 0.5, c + Vector3.UP * 3.2, PH.LAYER_WORLD))
	if not lintel.is_empty():
		high = clampf((lintel["position"] as Vector3).y - c.y, 1.7, 2.6)
	var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(c + Vector3.UP * 0.5, c + Vector3.DOWN * 0.7, PH.LAYER_WORLD))
	if not ground.is_empty():
		c.y = (ground["position"] as Vector3).y
	var xf := Transform3D(Basis(Vector3.UP, turn), c)
	var body := StaticBody3D.new()
	body.collision_layer = PH.LAYER_WORLD
	body.collision_mask = 0
	body.name = "Boards%d" % i
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(w + 0.1, high, 0.16)
	shape.shape = b
	shape.position.y = high * 0.5
	body.add_child(shape)
	add_child(body)
	body.global_transform = xf
	if Fx.off():
		return {"body": body, "look": null, "planks": [], "at": c}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([horde.fight.game.map_id, i])
	var planks := [] # [transform in the world, size, wood]
	var posts := ceili(w / 1.7) if w > 2.6 else 1
	for k in posts - 1: # (something to nail them to)
		var x := (float(k + 1) / posts - 0.5) * w
		planks.append([xf * Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.02, 0.02)), Vector3(x, high * 0.5, 0.0)), Vector3(0.12, high, 0.09), 1])
	for k in posts:
		var mid := ((k + 0.5) / posts - 0.5) * w
		var part := w / posts
		var y := 0.14
		while y < high - 0.08:
			var tall := rng.randf_range(0.17, 0.235)
			var front := 1.0 if rng.randf() < 0.65 else -1.0
			var lean := rng.randf_range(-0.055, 0.055) / maxf(part / 1.8, 1.0)
			planks.append([xf * Transform3D(Basis(Vector3.BACK, lean), Vector3(mid + rng.randf_range(-0.03, 0.03), y + tall * 0.5, front * rng.randf_range(0.055, 0.075))),
				Vector3(part + rng.randf_range(0.02, 0.2), tall, rng.randf_range(0.024, 0.034)), rng.randi() % 3])
			y += tall + rng.randf_range(0.015, 0.075)
		for side: float in [-1.0, 1.0]: # one across the others on either side
			var slope := atan2(high * 0.62, part) * (1.0 if rng.randf() < 0.5 else -1.0)
			planks.append([xf * Transform3D(Basis(Vector3.BACK, slope), Vector3(mid, high * 0.48, side * 0.105)), Vector3(Vector2(part, high * 0.62).length() * 0.94, 0.17, 0.028), rng.randi() % 3])
	var look := Node3D.new()
	add_child(look)
	for wood in 3:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var any := false
		for p: Array in planks:
			if int(p[2]) != wood:
				continue
			var m := BoxMesh.new()
			m.size = p[1]
			st.append_from(m, 0, p[0])
			any = true
		if not any:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = Materials.surface("wood", WOODS[wood])
		look.add_child(mi)
	var st := SurfaceTool.new() # the nails
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nail := CylinderMesh.new()
	nail.top_radius = 0.009
	nail.bottom_radius = 0.009
	nail.height = 0.008
	nail.radial_segments = 6
	nail.rings = 0
	for p: Array in planks:
		var s: Vector3 = p[1]
		if s.y > s.x:
			continue
		for e: float in [-1.0, 1.0]:
			for q: float in [-0.25, 0.25]:
				for face: float in [-1.0, 1.0]:
					st.append_from(nail, 0, (p[0] as Transform3D) * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(e * (s.x * 0.5 - 0.08), q * s.y, face * (s.z * 0.5 + 0.002))))
	var nails := MeshInstance3D.new()
	nails.mesh = st.commit()
	nails.material_override = Materials.surface("metal", Color(0.22, 0.21, 0.2))
	nails.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nails.visibility_range_end = 14.0
	look.add_child(nails)
	for side: float in [-1.0, 1.0]:
		var face := xf * Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI) * Basis(Vector3.BACK, rng.randf_range(-0.07, 0.07)), Vector3(rng.randf_range(-0.15, 0.15), minf(1.5, high - 0.35), side * 0.135))
		look.add_child(_cardboard(face, "%d" % int(d[3]), "to " + str(d[4]), 0.62))
	return {"body": body, "look": look, "planks": planks, "at": c}


## A torn piece of cardboard with a price on it. Its front looks along +Z of `at`.
func _cardboard(at: Transform3D, big: String, small: String, wide: float) -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(wide, wide * 0.52, 0.008)
	mi.mesh = m
	mi.material_override = Materials.surface("painted", Color(0.74, 0.58, 0.38))
	n.add_child(mi)
	for row: Array in [[big, wide * 0.085, 88, UiTheme.INK, true], [small, -wide * 0.15, 30, UiTheme.INK_SOFT, false]]:
		var l := Label3D.new()
		l.text = row[0]
		l.font = UiTheme.marker() if row[4] else UiTheme.body()
		l.font_size = row[2]
		l.outline_size = 0
		l.pixel_size = wide / 290.0 * minf(1.0, 250.0 / maxf((l.font as Font).get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, row[2]).x, 1.0))
		l.modulate = row[3]
		l.shaded = true
		l.double_sided = false
		l.position = Vector3(0, row[1], 0.006)
		l.visibility_range_end = 22.0
		n.add_child(l)
	n.transform = at
	return n


func _tear_down(i: int) -> void:
	var d: Dictionary = _doors[i]
	_doors[i] = {}
	(d["body"] as Node).queue_free()
	var at: Vector3 = d["at"]
	Sfx.play_at(horde.fight.game, "planks", at + Vector3.UP, 2.0, 10.0, false)
	if d["look"] == null:
		return
	(d["look"] as Node).queue_free()
	for p: Array in d["planks"]:
		var mi := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = p[1]
		mi.mesh = m
		mi.material_override = Materials.surface("wood", WOODS[p[2]], false)
		add_child(mi)
		mi.global_transform = p[0]
		var out: Vector3 = (p[0] as Transform3D).basis.z * (1.0 if randf() < 0.5 else -1.0)
		_flying.append([mi, out * randf_range(1.2, 3.4) + Vector3(randf_range(-0.8, 0.8), randf_range(0.5, 2.6), randf_range(-0.8, 0.8)), Vector3(randf_range(-5, 5), randf_range(-3, 3), randf_range(-5, 5)), randf() * 0.4, at.y + 0.03])
	for k in 3:
		Fx.floor_dust(horde.fight.game, at + Vector3(randf_range(-0.6, 0.6), 0.1, randf_range(-0.6, 0.6)), 0.9, 1.4)
	Fx.emit(horde.fight.game, at + Vector3.UP, Fx.bit_mesh("chip"), {"amount": 30, "life": 0.9, "dir": Vector3.UP, "spread": 80.0, "vel": Vector2(1.5, 5.0), "radius": 0.7, "ramp": [WOODS[2], Color(WOODS[2], 0.0)]})


# ------------------------------------------------------------------ the things at the walls

func _stand(t: Array) -> Node3D:
	var what: int = t[0]
	var n := Node3D.new()
	add_child(n)
	n.global_transform = Transform3D(Basis(Vector3.UP, float(t[2])), t[1]) # (its front looks along -Z)
	if what >= HordePlan.CRATE:
		var body := StaticBody3D.new()
		body.collision_layer = PH.LAYER_WORLD
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = HordePlan.size_of(what) if what != HordePlan.CRATE else Vector3(1.35, 0.7, 0.76)
		shape.shape = b
		shape.position.y = b.size.y * 0.5
		body.add_child(shape)
		n.add_child(body)
	if Fx.off():
		return n
	if what < HordePlan.CRATE:
		_hang_gun(n, what)
	elif what == HordePlan.CRATE:
		_set_crate(n)
	elif what == HordePlan.BENCH:
		n.add_child(_model("bench"))
		n.add_child(_lamp(Vector3(0, 1.7, -0.5), Color(1.0, 0.72, 0.35), 1.1, 3.4))
		n.add_child(_cardboard(Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 2.06, 0.1)), str(HordePlan.PRICES[what]), "make your gun better", 0.62))
	else:
		_set_machine(n, what - HordePlan.DRINK)
	return n


func _model(file: String) -> Node3D:
	return (load("res://assets/fps/%s.glb" % file) as PackedScene).instantiate() as Node3D


func _lamp(at: Vector3, c: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = energy
	l.omni_range = reach
	l.position = at
	l.distance_fade_enabled = true
	l.distance_fade_begin = 26.0
	l.distance_fade_length = 6.0
	return l


static func _box_of(root: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if not m.visible or m.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var n: Node = m
		while n != root and n is Node3D:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var b := xf * m.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out


## The gun itself on a plank, with a chalk line around it.
func _hang_gun(n: Node3D, gun: int) -> void:
	var g := Weapons.make(gun, true)
	var b := _box_of(g)
	var long := b.size.z
	var board := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(maxf(long + 0.26, 0.62), b.size.y + 0.20, 0.11) # (as deep as the picture frames it is nailed over)
	board.mesh = bm
	board.material_override = Materials.surface("wood", Color(0.30, 0.22, 0.15), false)
	board.position = Vector3(0, 0, 0.033)
	n.add_child(board)
	var hold := Node3D.new()
	hold.add_child(g)
	g.position = -b.get_center()
	hold.rotation.y = PI * 0.5
	hold.position = Vector3(0, 0, -0.030 - b.size.x * 0.5)
	n.add_child(hold)
	var chalk := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(long * 1.07, b.size.y * 1.16)
	chalk.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/art/gun_%d_w.png" % gun)
	m.uv1_scale = Vector3(-1, 1, 1) # (the drawing looks the other way)
	m.albedo_color = Color(0.92, 0.95, 1.0, 0.7)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = Color(0.6, 0.75, 1.0)
	m.emission_energy_multiplier = 0.35
	chalk.material_override = m
	chalk.rotation.y = PI
	chalk.position = Vector3(0, 0, -0.026)
	n.add_child(chalk)
	n.add_child(_cardboard(Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.BACK, 0.05), Vector3(0.0, -bm.size.y * 0.5 - 0.14, -0.004)), str(HordePlan.PRICES[gun]), Arsenal.gun_name(gun), 0.40))
	n.add_child(_lamp(Vector3(0, 0.35, -0.7), Color(0.85, 0.92, 1.0), 0.7, 2.2))


func _set_crate(n: Node3D) -> void:
	var m := _model("crate")
	n.add_child(m)
	_lid = m.find_child("Lid*", true, false) as Node3D
	_box_light = _lamp(Vector3(0, 1.05, -0.55), Color(0.45, 0.8, 1.0), 1.1, 4.0)
	n.add_child(_box_light)
	for g: int in Arsenal.PRIMARY:
		var hold := Node3D.new()
		var gun := Weapons.make(g, true)
		var b := _box_of(gun)
		hold.add_child(gun)
		gun.position = -b.get_center()
		hold.rotation.y = PI * 0.5
		hold.visible = false
		n.add_child(hold)
		_box_guns.append([g, hold])
	n.add_child(_cardboard(Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.BACK, -0.06), Vector3(0.0, 0.33, -0.405)), str(HordePlan.PRICES[HordePlan.CRATE]), "a gun, whatever comes", 0.46))


func _run_box(delta: float) -> void:
	if _lid == null:
		return
	var on := not box.is_empty()
	_box_t_here = _box_t_here + delta if on else 0.0
	_lid_angle = move_toward(_lid_angle, 1.85 if on else 0.0, delta * (4.2 if on else 5.5))
	_lid.rotation.x = -_lid_angle * _lid_way()
	_box_light.light_energy = lerpf(1.9, 3.4, clampf(_lid_angle / 1.8, 0.0, 1.0))
	var show := -1
	if on:
		show = box[1]
		if box[3] == 0: # they roll by, slower and slower
			var k := clampf(_box_t_here / ROLL, 0.0, 1.0)
			show = Arsenal.PRIMARY[floori(22.0 * (1.0 - pow(1.0 - k, 2.2))) % Arsenal.PRIMARY.size()] if k < 0.96 else box[1]
	for g: Array in _box_guns:
		var h: Node3D = g[1]
		h.visible = int(g[0]) == show
		if h.visible:
			var up := smoothstep(0.0, ROLL * 0.85, _box_t_here) if box[3] == 0 else 1.0 - clampf((_box_t_here - ROLL - 1.5) / WAITS, 0.0, 1.0) * 0.45
			h.position = Vector3(0, 0.35 + 0.95 * up + sin(_t * 2.2) * 0.02, 0)
	if on and box[3] == 1:
		_box_light.light_color = Color(1.0, 0.62, 0.2) if box[2] == 1 else Color(0.45, 0.8, 1.0)
	elif not on:
		_box_light.light_color = Color(0.45, 0.8, 1.0)


## Which way the lid opens: its free edge is at the front.
func _lid_way() -> float:
	return 1.0


static var _tins := {}


func _set_machine(n: Node3D, which: int) -> void:
	var c: Color = Perks.LIST[which][3]
	var m := _model("machine")
	n.add_child(m)
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if not _tins.has(which):
			var mat := (mi.mesh.surface_get_material(0) as BaseMaterial3D).duplicate() as BaseMaterial3D
			mat.albedo_color = c.lerp(Color.WHITE, 0.12)
			_tins[which] = mat
		mi.material_override = _tins[which]
	n.add_child(_lamp(Vector3(0, 1.25, -0.85), c.lightened(0.25), 1.3, 3.2))
	var title := Label3D.new()
	title.text = Perks.title(which)
	title.font = UiTheme.marker()
	title.font_size = 80
	title.pixel_size = 0.86 / maxf(UiTheme.marker().get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 80).x, 1.0)
	title.outline_size = 18
	title.modulate = Color(1.0, 0.97, 0.88)
	title.outline_modulate = c.darkened(0.55)
	title.rotation.y = PI
	title.position = Vector3(0, 2.03, -0.3)
	title.visibility_range_end = 30.0
	n.add_child(title)
	n.add_child(_cardboard(Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.BACK, 0.04), Vector3(0.0, 0.42, -0.50)), str(Perks.LIST[which][2]), str(Perks.LIST[which][1]).to_lower() if which != Perks.FRIEND else "quick revives", 0.44))


func signs() -> Array:
	return []


# ------------------------------------------------------------------ pictures

## --horde-look=DIR: a close picture of everything in the shop, the ways and the presents, then quits (a window, joined or hosting).
func _look_at_all(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await get_tree().create_timer(4.0).timeout
	var cam := Camera3D.new()
	cam.fov = 62.0
	add_child(cam)
	var game: Node = horde.fight.game
	if game.hud:
		game.hud.visible = false
	var spots: Array = []
	for i in _things.size():
		var t: Array = _things[i]
		var out := Basis(Vector3.UP, float(t[2])) * Vector3(0.45, 0.0, -1.0)
		spots.append(["%d_thing%d" % [i, t[0]], (t[1] as Vector3) + out * (1.5 if int(t[0]) < HordePlan.CRATE else 2.5) + Vector3.UP * (0.15 if int(t[0]) < HordePlan.CRATE else 1.65), (t[1] as Vector3) + Vector3.UP * (0.0 if int(t[0]) < HordePlan.CRATE else 0.9)])
	for i in _doors.size():
		if not (_doors[i] as Dictionary).is_empty():
			var x: Transform3D = ((_doors[i]["planks"] as Array)[0] as Array)[0]
			for s: float in [1.0]:
				spots.append(["door%d" % i, x.origin * Vector3(1, 0, 1) + Vector3.UP * (x.origin.y - 0.2 if x.origin.y > 1.0 else 1.3) + x.basis.z.normalized() * 2.4 * s, x.origin])
	for q: Array in spots:
		cam.look_at_from_position(q[1], q[2])
		cam.make_current()
		for k in 12:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [dir, q[0]], 0.9)
	var at: Vector3 = game.local_player().global_position
	for k in GIFTS.size():
		_left_behind(900 + k, k, at + Vector3(k * 0.9 - 1.8, 0, 0))
	for k in 2:
		cam.look_at_from_position(at + Vector3(0, 1.5, 3.4), at + Vector3(0, 0.8, 0))
		cam.make_current()
		await get_tree().create_timer(0.7).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/z_gifts%d.jpg" % [dir, k], 0.9)
	get_tree().quit()
