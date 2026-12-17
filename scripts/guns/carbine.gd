extends RefCounted
## Carbine: gun 5. Everything the game knows about it, in one place (1.31.2). What each entry means and which old
## table it fills: scripts/gun_book.gd. Not in here: the model (assets/guns/carbine.glb, tools/blender), the hand grips
## (HandPoses, written by tools/blender/write_poses.py), its sounds (Sfx.CATALOG) and the few moves written as code
## (search the scripts for Arsenal.CARBINE).

const ID := 5
const MODEL := "Carbine"

const STATS := {
	"name": "Carbine",
	"tag": "CARBINE",
	"sound": "carbine",
	"dmg": 23, # (1.32.0, was 24: five shots, smoother and longer than the AK)
	"low": 19,
	"near": 30.0,
	"far": 60.0,
	"head": 1.65,
	"legs": 0.9,
	"cool": 0.09,
	"auto": true,
	"mag": 30,
	"spare": 120,
	"reload": 1.85,
	"hip": 1.4,
	"walk": 1.4,
	"air": 3.8,
	"aim": 0.06,
	"bloom": [0.16, 1.9, 8.0],
	"up": 0.36,
	"side": 0.2,
	"zoom": 0.72,
	"ads": 0.16,
	"move": 0.97,
	"sprint_out": 0.18,
	"pellets": 1,
	"power": 0.25,
	"pen": 0.75,
}
const LINE := "Fast, calm and true a long way off"
const FORGED := "Storm Caller"
const FOLEY := [[0.22, "mag_out", -2.0], [1.1, "mag_in", -1.0], [1.46, "bolt_catch", -1.0, true]]

const MUZZLE := Vector3(0, 0.014, -0.66)
const HANDLE := []
const OPTIC := []

const VIEW := {
	"hip": Vector3(0.134, -0.14, -0.44),
	"hip_rot": Vector3(0.6, 3.5, -2.2),
	"aim": Vector3(0, -0.1073, -0.37),
	"aim_rot": Vector3(0, 0, 0),
	"low": Vector3(-0.03, -0.052, 0.035),
	"port": Vector3(0.022, 0.019, -0.075),
	"kick": [0.015, 0.0012, 1.15, 0.45, 1.3],
	"kick_hz": 7.0,
	"kick_damp": 0.62,
	"punch": [0.13, 0.08, 0.18],
	"mag_lip": Vector3(0, -0.029, -0.142),
	"mag_tilt": 0.08,
	"mag_fall": Vector3(-0.004, -0.2, 0.016),
	"reload_more": [Vector3(-0.004, 0.014, 0), Vector3(1, 2, -2)],
	"wing": [],
	"elbow_l": Vector3(-0.22, 0.16, 0.0),
}
const BODY := {
	"held_at": Vector3(0, -0.004, 0.02),
	"hold": "carbine",
	"mag_hold": "carbinemag_left",
	"shot_kick": 0.95,
}
const SHOT := {
	"loud": -6.5,
	"tracer": Color(1, 0.84, 0.45, 1),
}

const LISTS := {
	"slot": [1, 0],
	"primary": 1,
	"sidearm": -1,
	"rule": 7,
	"prop_hunt": -1,
	"custom": 2,
	"zombie_bots": -1,
}
const BUY := {
	"place": 9,
	"id": "carbine",
	"name": "Carbine",
	"price": 2900,
	"shelf": 2,
	"line": "Calm, true and quick",
}
