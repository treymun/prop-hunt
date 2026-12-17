extends RefCounted
## Machine gun: gun 7. Everything the game knows about it, in one place (1.31.2). What each entry means and which old
## table it fills: scripts/gun_book.gd. Not in here: the model (assets/guns/lmg.glb, tools/blender), the hand grips
## (HandPoses, written by tools/blender/write_poses.py), its sounds (Sfx.CATALOG) and the few moves written as code
## (search the scripts for Arsenal.LMG).

const ID := 7
const MODEL := "LMG"

const STATS := {
	"name": "Machine gun",
	"tag": "MG",
	"sound": "lmg",
	"dmg": 27,
	"low": 22,
	"near": 26.0,
	"far": 54.0,
	"head": 1.5,
	"legs": 0.9,
	"cool": 0.098,
	"auto": true,
	"dead": 1.15,
	"mag": 100,
	"spare": 200,
	"reload": 4.3,
	"hip": 2.5,
	"walk": 2.3,
	"air": 5.0,
	"aim": 0.15,
	"bloom": [0.13, 2.2, 6.0],
	"up": 0.42,
	"side": 0.36,
	"zoom": 0.8,
	"ads": 0.29,
	"move": 0.84,
	"sprint_out": 0.31,
	"pellets": 1,
	"power": 0.35,
	"pen": 0.8,
}
const LINE := "A hundred rounds and slow feet"
const FORGED := "Iron Monsoon"
const FOLEY := [[0.2, "box_out", -1.0], [1.08, "box_in", 0.0], [1.46, "lmg_rack", -1.0]]

const MUZZLE := Vector3(0, 0.021, -0.837)
const HANDLE := [Vector3(0.0507, 0.016, -0.0507), 0.082, 1, false]
const OPTIC := []

const VIEW := {
	"hip": Vector3(0.146, -0.16, -0.44),
	"hip_rot": Vector3(0.4, 3.4, -3),
	"aim": Vector3(0, -0.081, -0.39),
	"aim_rot": Vector3(0, 0, 0),
	"low": Vector3(-0.032, -0.058, 0.04),
	"port": Vector3(0.027, 0.017, -0.116),
	"kick": [0.02, 0.0016, 1.3, 0.85, 1.7],
	"kick_hz": 5.8,
	"kick_damp": 0.6,
	"punch": [0.17, 0.13, 0.24],
	"mag_lip": Vector3(0, -0.036, -0.19),
	"mag_tilt": 0.1,
	"mag_fall": Vector3(-0.06, -0.14, 0),
	"reload_more": [Vector3(-0.016, 0.04, 0.015), Vector3(3, 5, -10)],
	"wing": [],
	"elbow_l": Vector3(-0.22, 0.16, 0.0),
}
const BODY := {
	"held_at": Vector3(0, 0, 0.01),
	"hold": "lmg",
	"mag_hold": "lmgmag_left",
	"shot_kick": 1.0,
}
const SHOT := {
	"loud": -5.0,
	"tracer": Color(1, 0.72, 0.28, 1),
}

const LISTS := {
	"slot": [3, 0],
	"primary": 3,
	"sidearm": -1,
	"rule": 9,
	"prop_hunt": -1,
	"custom": 6,
	"zombie_bots": -1,
}
const BUY := {
	"place": 12,
	"id": "lmg",
	"name": "Machine gun",
	"price": 5000,
	"shelf": 3,
	"line": "A hundred rounds, slow legs",
}
