extends RefCounted
## SMG: gun 4. Everything the game knows about it, in one place (1.31.2). What each entry means and which old
## table it fills: scripts/gun_book.gd. Not in here: the model (assets/guns/smg.glb, tools/blender), the hand grips
## (HandPoses, written by tools/blender/write_poses.py), its sounds (Sfx.CATALOG) and the few moves written as code
## (search the scripts for Arsenal.SMG).

const ID := 4
const MODEL := "SMG"

const STATS := {
	"name": "SMG",
	"tag": "SMG",
	"sound": "smg",
	"dmg": 22,
	"low": 13,
	"near": 11.0,
	"far": 26.0,
	"head": 1.5,
	"legs": 0.9,
	"cool": 0.075,
	"auto": true,
	"mag": 32,
	"spare": 128,
	"reload": 1.7,
	"hip": 1.4,
	"walk": 0.8,
	"air": 3.0,
	"aim": 0.24,
	"bloom": [0.14, 1.9, 8.0],
	"up": 0.3,
	"side": 0.24,
	"zoom": 0.82,
	"ads": 0.13,
	"move": 1.03,
	"sprint_out": 0.14,
	"pellets": 1,
	"power": 0.2,
	"pen": 0.6,
}
const LINE := "Fast and light, best close by"
const FORGED := "Hornet Swarm"
const FOLEY := [[0.22, "mag_out", -2.0], [1.1, "mag_in", -1.0], [1.5, "smg_rack", -1.0, true]]

const MUZZLE := Vector3(0, 0.016, -0.53)
const HANDLE := [Vector3(-0.036, 0.052, -0.408), 0.062, 0, false]
const OPTIC := []

const VIEW := {
	"hip": Vector3(0.13, -0.146, -0.44),
	"hip_rot": Vector3(0.6, 3.6, -2.5),
	"aim": Vector3(0, -0.109, -0.37),
	"aim_rot": Vector3(2.1, 0.35, 0),
	"low": Vector3(-0.028, -0.05, 0.035),
	"port": Vector3(0.03, 0.045, -0.1),
	"kick": [0.013, 0.001, 0.95, 0.45, 1.2],
	"kick_hz": 7.6,
	"kick_damp": 0.62,
	"punch": [0.1, 0.07, 0.14],
	"mag_lip": Vector3(0, -0.045, -0.165),
	"mag_tilt": 0.1,
	"mag_fall": Vector3(-0.004, -0.215, 0.022),
	"reload_more": [Vector3(-0.006, 0.022, 0), Vector3(1, 2, -3)],
	"wing": [],
	"elbow_l": Vector3(-0.22, 0.16, 0.0),
}
const BODY := {
	"held_at": Vector3(0, -0.012, 0.045),
	"hold": "smg",
	"mag_hold": "smgmag_left",
	"shot_kick": 0.8,
}
const SHOT := {
	"loud": -7.0,
	"tracer": Color(1, 0.85, 0.45, 1),
}

const LISTS := {
	"slot": [2, 0],
	"primary": 2,
	"sidearm": -1,
	"rule": 2,
	"prop_hunt": -1,
	"custom": 4,
	"zombie_bots": 1,
}
const BUY := {
	"place": 3,
	"id": "smg",
	"name": "SMG",
	"price": 1250,
	"shelf": 1,
	"line": "Fast and light. Pays double for kills",
	"kill_pays": 600,
}
