extends RefCounted
## Magnum: gun 8. Everything the game knows about it, in one place (1.31.2). What each entry means and which old
## table it fills: scripts/gun_book.gd. Not in here: the model (assets/guns/magnum.glb, tools/blender), the hand grips
## (HandPoses, written by tools/blender/write_poses.py), its sounds (Sfx.CATALOG) and the few moves written as code
## (search the scripts for Arsenal.MAGNUM).

const ID := 8
const MODEL := "Magnum"

const STATS := {
	"name": "Magnum",
	"tag": "MAGNUM",
	"sound": "magnum",
	"dmg": 70,
	"low": 46,
	"near": 13.0,
	"far": 38.0,
	"head": 1.6,
	"legs": 0.8,
	"cool": 0.4,
	"auto": false,
	"dead": 1.8,
	"mag": 6,
	"spare": 36,
	"reload": 2.45,
	"hip": 1.5,
	"walk": 1.3,
	"air": 4.0,
	"aim": 0.07,
	"bloom": [1.2, 3.2, 5.0],
	"up": 3.1,
	"side": 0.55,
	"zoom": 0.78,
	"ads": 0.14,
	"move": 1.03,
	"sprint_out": 0.14,
	"pellets": 1,
	"power": 0.7,
	"pen": 0.8,
}
const LINE := "Six shots, and every one counts"
const FORGED := "Hand of Doom"
const FOLEY := [[0.17, "wheel_open", -2.0], [0.4, "wheel_cases", -3.0], [1.04, "wheel_load", -2.0], [1.4, "wheel_close", -1.0]]

const MUZZLE := Vector3(0, 0.026, -0.265)
const HANDLE := []
const OPTIC := []

const VIEW := {
	"hip": Vector3(0.114, -0.111, -0.46),
	"hip_rot": Vector3(1.4, 4.2, -3),
	"aim": Vector3(0, -0.0686, -0.48),
	"aim_rot": Vector3(0, 0, 0),
	"low": Vector3(-0.02, -0.04, 0.06),
	"port": Vector3(-0.045, 0, 0.012),
	"kick": [0.05, 0.01, 11.0, 1.4, 3.8],
	"kick_hz": 3.8,
	"kick_damp": 0.6,
	"punch": [0.8, 0.28, 0.65],
	"mag_lip": Vector3(0, 0, 0),
	"mag_tilt": 0.0,
	"mag_fall": Vector3(0, 0, 0),
	"reload_more": [Vector3(0, 0, 0), Vector3(0, 0, 0)],
	"wing": [],
}
const BODY := {
	"held_at": Vector3(-0.075, 0.03, -0.17),
	"hold": "magnum",
	"mag_hold": "loader_left",
	"shot_kick": 2.9,
}
const SHOT := {
	"loud": -2.0,
	"tracer": Color(1, 0.85, 0.5, 1),
}

const LISTS := {
	"slot": [8, 0],
	"primary": 8,
	"sidearm": 1,
	"rule": 10,
	"prop_hunt": -1,
	"custom": -1,
	"zombie_bots": -1,
}
const BUY := {
	"place": 0,
	"id": "magnum",
	"name": "Magnum",
	"price": 700,
	"shelf": 0,
	"line": "Six heavy rounds. Replaces the pistol",
}
