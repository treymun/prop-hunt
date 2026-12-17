extends RefCounted
## Auto shotgun: gun 9. Everything the game knows about it, in one place (1.31.2). What each entry means and which old
## table it fills: scripts/gun_book.gd. Not in here: the model (assets/guns/autoshot.glb, tools/blender), the hand grips
## (HandPoses, written by tools/blender/write_poses.py), its sounds (Sfx.CATALOG) and the few moves written as code
## (search the scripts for Arsenal.AUTOSHOT).

const ID := 9
const MODEL := "AutoShot"

const STATS := {
	"name": "Auto shotgun",
	"tag": "AUTO SHOTGUN",
	"sound": "autoshot",
	"dmg": 10,
	"low": 2,
	"near": 5.5,
	"far": 16.0,
	"head": 1.25,
	"legs": 1.0,
	"cool": 0.235,
	"auto": true,
	"dead": 1.15,
	"mag": 16,
	"spare": 64,
	"reload": 2.7,
	"hip": 4.4,
	"walk": 0.0,
	"air": 0.0,
	"aim": 0.85,
	"bloom": [0.0, 0.0, 1.0],
	"up": 1.25,
	"side": 0.45,
	"zoom": 0.86,
	"ads": 0.18,
	"move": 0.91,
	"sprint_out": 0.24,
	"pellets": 8,
	"power": 0.6,
	"pen": 0.8,
}
const LINE := "As fast as you can pull it, up close"
const FORGED := "Meat Grinder"
const FOLEY := [[0.22, "drum_out", -1.0], [1.1, "drum_in", 0.0], [1.46, "shot_rack", -1.0, true]]

const MUZZLE := Vector3(0, 0.018, -0.637)
const HANDLE := [Vector3(-0.0538, 0.0321, -0.1587), 0.092, 0, false]
const OPTIC := []

const VIEW := {
	"hip": Vector3(0.142, -0.152, -0.45),
	"hip_rot": Vector3(1.4, 3.5, -3),
	"aim": Vector3(0.004, -0.09, -0.39),
	"aim_rot": Vector3(1.6, 0.6, -0.8),
	"low": Vector3(-0.03, -0.054, 0.035),
	"port": Vector3(0.032, 0.022, -0.113),
	"kick": [0.042, 0.007, 4.8, 1.3, 2.8],
	"kick_hz": 4.6,
	"kick_damp": 0.6,
	"punch": [0.55, 0.28, 0.55],
	"mag_lip": Vector3(0, -0.028, -0.151),
	"mag_tilt": 0.07,
	"mag_fall": Vector3(-0.004, -0.215, 0.014),
	"reload_more": [Vector3(-0.01, 0.036, 0), Vector3(2, 3, -6)],
	"wing": [],
	"elbow_l": Vector3(-0.22, 0.16, 0.0),
}
const BODY := {
	"held_at": Vector3(0, 0, 0.02),
	"hold": "autoshot",
	"mag_hold": "autoshotmag_left",
	"shot_kick": 2.1,
}
const SHOT := {
	"loud": -4.0,
	"tracer": Color(1, 0.75, 0.32, 1),
}

const LISTS := {
	"slot": [5, 0],
	"primary": 5,
	"sidearm": -1,
	"rule": 11,
	"prop_hunt": -1,
	"custom": 9,
	"zombie_bots": -1,
}
const BUY := {
	"place": 11,
	"id": "autoshot",
	"name": "Auto shotgun",
	"price": 1900,
	"shelf": 3,
	"line": "Shells as fast as you pull",
	"kill_pays": 900,
}
