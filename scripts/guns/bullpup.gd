extends RefCounted
## Bullpup rifle: gun 11. Everything the game knows about it, in one place (1.31.2). What each entry means and which old
## table it fills: scripts/gun_book.gd. Not in here: the model (assets/guns/bullpup.glb, tools/blender), the hand grips
## (HandPoses, written by tools/blender/write_poses.py), its sounds (Sfx.CATALOG) and the few moves written as code
## (search the scripts for Arsenal.BULLPUP).

const ID := 11
const MODEL := "Bullpup"

const STATS := {
	"name": "Bullpup rifle",
	"tag": "BULLPUP",
	"sound": "bullpup",
	"dmg": 22, # (1.32.0, was 25: five shots up close, not four)
	"low": 16,
	"near": 22.0,
	"far": 44.0,
	"head": 1.6,
	"legs": 0.88,
	"cool": 0.085,
	"auto": true,
	"mag": 30,
	"spare": 120,
	"reload": 2.1,
	"hip": 1.3,
	"walk": 1.3,
	"air": 3.8,
	"aim": 0.08,
	"bloom": [0.18, 2.0, 7.5],
	"up": 0.44,
	"side": 0.26,
	"zoom": 0.74,
	"ads": 0.145,
	"move": 0.97,
	"sprint_out": 0.17,
	"pellets": 1,
	"power": 0.25,
	"pen": 0.72,
}
const LINE := "Short, quick and hungry up close"
const FORGED := "Wasp Nest"
const FOLEY := [[0.22, "mag_out", -2.0], [1.1, "mag_in", -1.0], [1.5, "bolt", -1.0, true]]

const MUZZLE := Vector3(0, 0.016, -0.56)
const HANDLE := [Vector3(-0.0697, 0.0321, -0.1206), 0.094, 0, false]
const OPTIC := [Vector3(0, 0.0984, 0.1273), Vector2(0.03, 0.029), "dot"]

const VIEW := {
	"hip": Vector3(0.134, -0.138, -0.43),
	"hip_rot": Vector3(0.6, 3.5, -2.2),
	"aim": Vector3(0, -0.0984, -0.37),
	"aim_rot": Vector3(0, 0, 0),
	"low": Vector3(-0.03, -0.052, 0.035),
	"port": Vector3(0.032, 0.023, 0.29),
	"kick": [0.016, 0.0013, 1.25, 0.5, 1.4],
	"kick_hz": 6.8,
	"kick_damp": 0.62,
	"punch": [0.14, 0.09, 0.2],
	"mag_lip": Vector3(0, -0.03, 0.141),
	"mag_tilt": 0.1,
	"mag_fall": Vector3(-0.004, -0.2, 0.016),
	"reload_more": [Vector3(-0.004, 0.014, 0), Vector3(1, 2, -2)],
	"wing": [],
}
const BODY := {
	"held_at": Vector3(0, -0.004, 0.02),
	"hold": "bullpup",
	"mag_hold": "bullpupmag_left",
	"shot_kick": 0.95,
}
const SHOT := {
	"loud": -9.5,
	"tracer": Color(1, 0.82, 0.4, 1),
}

const LISTS := {
	"slot": [0, 1],
	"primary": 10,
	"sidearm": -1,
	"rule": 15,
	"prop_hunt": -1,
	"custom": 1,
	"zombie_bots": -1,
}
const BUY := {
	"place": 8,
	"id": "bullpup",
	"name": "Bullpup rifle",
	"price": 2850,
	"shelf": 2,
	"line": "Short and quick, best up close",
}
