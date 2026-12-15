extends RefCounted
## Hand cannon: gun 16. Everything the game knows about it, in one place (1.31.2). What each entry means and which old
## table it fills: scripts/gun_book.gd. Not in here: the model (assets/guns/cannon.glb, tools/blender), the hand grips
## (HandPoses, written by tools/blender/write_poses.py), its sounds (Sfx.CATALOG) and the few moves written as code
## (search the scripts for Arsenal.CANNON).

const ID := 16
const MODEL := "Cannon"

const STATS := {
	"name": "Hand cannon",
	"tag": "HAND CANNON",
	"sound": "cannon",
	"dmg": 58,
	"low": 40,
	"near": 14.0,
	"far": 36.0,
	"head": 1.8,
	"legs": 0.8,
	"cool": 0.34,
	"auto": false,
	"dead": 1.6,
	"mag": 7,
	"spare": 35,
	"reload": 1.9,
	"hip": 1.6,
	"walk": 1.4,
	"air": 4.2,
	"aim": 0.08,
	"bloom": [1.4, 3.6, 5.0],
	"up": 3.6,
	"side": 0.6,
	"zoom": 0.78,
	"ads": 0.14,
	"move": 1.02,
	"sprint_out": 0.13,
	"pellets": 1,
	"power": 0.75,
	"pen": 0.88,
}
const LINE := "Two to drop anyone. Hold on tight"
const FORGED := "Big Iron"
const FOLEY := [[0.22, "mag_out", -1.0], [1.1, "mag_in", 0.0], [1.48, "cannon_rack", -1.0, true]]

const MUZZLE := Vector3(0, 0.024, -0.2125)
const HANDLE := []
const OPTIC := []

const VIEW := {
	"hip": Vector3(0.114, -0.111, -0.45),
	"hip_rot": Vector3(1.4, 4.2, -3),
	"aim": Vector3(0, -0.075, -0.48),
	"aim_rot": Vector3(0, 0, 0),
	"low": Vector3(-0.02, -0.04, 0.06),
	"port": Vector3(0.016, 0.0425, -0.022),
	"kick": [0.055, 0.011, 12.0, 1.5, 4.0],
	"kick_hz": 3.6,
	"kick_damp": 0.6,
	"punch": [0.9, 0.3, 0.7],
	"mag_lip": Vector3(0, -0.021, 0.032),
	"mag_tilt": 0.0,
	"mag_fall": Vector3(-0.002, -0.17, 0.06),
	"reload_more": [Vector3(-0.028, 0.03, 0.075), Vector3(9, 5, 2)],
	"wing": [],
}
const BODY := {
	"held_at": Vector3(-0.075, 0.03, -0.17),
	"hold": "cannon",
	"mag_hold": "cannonmag_left",
	"shot_kick": 3.0,
}
const SHOT := {
	"loud": -2.5,
	"tracer": Color(1, 0.7, 0.3, 1),
}

const LISTS := {
	"slot": [8, 1],
	"primary": 14,
	"sidearm": 3,
	"rule": 20,
	"prop_hunt": -1,
	"custom": -1,
	"zombie_bots": -1,
}
const BUY := {
	"place": 2,
	"id": "cannon",
	"name": "Hand cannon",
	"price": 800,
	"shelf": 0,
	"line": "Two to drop anyone. Replaces the pistol",
}
