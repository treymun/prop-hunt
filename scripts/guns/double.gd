extends RefCounted
## Double barrel: gun 14. Everything the game knows about it, in one place (1.31.2). What each entry means and which old
## table it fills: scripts/gun_book.gd. Not in here: the model (assets/guns/double.glb, tools/blender), the hand grips
## (HandPoses, written by tools/blender/write_poses.py), its sounds (Sfx.CATALOG) and the few moves written as code
## (search the scripts for Arsenal.DOUBLE).

const ID := 14
const MODEL := "Double"

const STATS := {
	"name": "Double barrel",
	"tag": "DOUBLE BARREL",
	"sound": "double",
	"dmg": 16,
	"low": 3,
	"near": 7.0,
	"far": 20.0,
	"head": 1.25,
	"legs": 1.0,
	"cool": 0.22,
	"auto": false,
	"break": true,
	"mag": 2,
	"spare": 28,
	"reload": 2.3,
	"hip": 3.0,
	"walk": 0.0,
	"air": 0.0,
	"aim": 0.8,
	"bloom": [0.0, 0.0, 1.0],
	"up": 3.2,
	"side": 0.4,
	"zoom": 0.86,
	"ads": 0.16,
	"move": 0.98,
	"sprint_out": 0.2,
	"pellets": 10,
	"power": 1.0,
	"pen": 0.9,
}
const LINE := "Two barrels, two chances"
const FORGED := "Twin Fangs"
const FOLEY := [[0.14, "break_open", -1.0], [0.92, "break_load", -1.0]]

const MUZZLE := Vector3(0, 0.03, -0.885)
const HANDLE := []
const OPTIC := []

const VIEW := {
	"hip": Vector3(0.14, -0.163, -0.45),
	"hip_rot": Vector3(1.9, 3.4, -3),
	"aim": Vector3(0.004, -0.088, -0.28),
	"aim_rot": Vector3(2, 0, 0),
	"low": Vector3(-0.03, -0.052, 0.035),
	"port": Vector3(0, 0.032, -0.055),
	"kick": [0.07, 0.012, 10.0, 1.4, 3.6],
	"kick_hz": 3.0,
	"kick_damp": 0.6,
	"punch": [1.05, 0.4, 0.8],
	"mag_lip": Vector3(0, 0, 0),
	"mag_tilt": 0.0,
	"mag_fall": Vector3(0, 0, 0),
	"reload_more": [Vector3(0, 0, 0), Vector3(0, 0, 0)],
	"wing": [],
	"elbow_l": Vector3(-0.22, 0.16, 0.0),
}
const BODY := {
	"held_at": Vector3(0, -0.042, 0),
	"hold": "double",
	"mag_hold": "shell_left",
	"shot_kick": 3.2,
}
const SHOT := {
	"loud": -2.0,
	"tracer": Color(1, 0.75, 0.32, 1),
}

const LISTS := {
	"slot": [4, 1],
	"primary": 13,
	"sidearm": -1,
	"rule": 18,
	"prop_hunt": -1,
	"custom": 8,
	"zombie_bots": -1,
}
const BUY := {
	"place": 6,
	"id": "double",
	"name": "Double barrel",
	"price": 1300,
	"shelf": 1,
	"line": "Two blasts, then reload. Kills pay $900",
	"kill_pays": 900,
}
