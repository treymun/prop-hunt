extends RefCounted
## Ray gun: gun 10. Everything the game knows about it, in one place (1.31.2). What each entry means and which old
## table it fills: scripts/gun_book.gd. Not in here: the model (assets/guns/raygun.glb, tools/blender), the hand grips
## (HandPoses, written by tools/blender/write_poses.py), its sounds (Sfx.CATALOG) and the few moves written as code
## (search the scripts for Arsenal.RAYGUN).

const ID := 10
const MODEL := "RayGun"

const STATS := {
	"name": "Ray gun",
	"tag": "RAY GUN",
	"sound": "raygun",
	"dmg": 42,
	"low": 42,
	"near": 200.0,
	"far": 201.0,
	"head": 1.0,
	"legs": 1.0,
	"cool": 0.3,
	"auto": false,
	"burst": [2.6, 34, 8],
	"dead": 20.0,
	"mag": 20,
	"spare": 100,
	"reload": 2.3,
	"hip": 1.2,
	"walk": 1.2,
	"air": 3.0,
	"aim": 0.1,
	"bloom": [0.5, 2.0, 6.0],
	"up": 1.0,
	"side": 0.3,
	"zoom": 0.8,
	"ads": 0.14,
	"move": 1.02,
	"sprint_out": 0.15,
	"pellets": 1,
	"power": 0.9,
	"pen": 1.0,
}
const LINE := "Goes off where it lands. Mind yourself"
const FORGED := "Star Breaker"
const FOLEY := [[0.22, "cell_out", -2.0], [1.1, "cell_in", -1.0], [1.36, "ray_charge", -3.0]]

const MUZZLE := Vector3(0, 0.02, -0.328)
const HANDLE := []
const OPTIC := []

const VIEW := {
	"hip": Vector3(0.116, -0.105, -0.45),
	"hip_rot": Vector3(1.2, 4.6, -3.5),
	"aim": Vector3(0, -0.0621, -0.44),
	"aim_rot": Vector3(0, 0, 0),
	"low": Vector3(-0.02, -0.04, 0.06),
	"port": Vector3(0, 0, 0),
	"kick": [0.03, 0.006, 5.0, 0.7, 1.8],
	"kick_hz": 4.4,
	"kick_damp": 0.66,
	"punch": [0.36, 0.12, 0.3],
	"mag_lip": Vector3(0, -0.027, -0.078),
	"mag_tilt": 0.0,
	"mag_fall": Vector3(-0.002, -0.15, 0),
	"reload_more": [Vector3(-0.03, 0.034, 0.07), Vector3(8, 6, 0)],
	"wing": [],
}
const BODY := {
	"held_at": Vector3(-0.075, 0.03, -0.17),
	"hold": "raygun",
	"mag_hold": "rayguncell_left",
	"shot_kick": 1.7,
}
const SHOT := {
	"loud": -4.0,
	"tracer": Color(0.35, 1, 0.45, 1),
}

const LISTS := {
	"slot": [9, 0],
	"primary": 9,
	"sidearm": -1,
	"rule": 12,
	"prop_hunt": -1,
	"custom": -1,
	"zombie_bots": -1,
}
const BUY := {}
