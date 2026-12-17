extends RefCounted
## Shotgun: gun 1. Everything the game knows about it, in one place (1.31.2). What each entry means and which old
## table it fills: scripts/gun_book.gd. Not in here: the model (assets/guns/shotgun.glb, tools/blender), the hand grips
## (HandPoses, written by tools/blender/write_poses.py), its sounds (Sfx.CATALOG) and the few moves written as code
## (search the scripts for Arsenal.SHOTGUN).

const ID := 1
const MODEL := "Shotgun"

const STATS := {
	"name": "Shotgun",
	"tag": "SHOTGUN",
	"sound": "shotgun",
	"dmg": 15,
	"low": 3,
	"near": 6.0,
	"far": 18.0,
	"head": 1.25,
	"legs": 1.0,
	"cool": 0.82,
	"auto": false,
	"act": "pump",
	"shells": true,
	"mag": 6,
	"spare": 30,
	"reload": 0.48,
	"hip": 3.4,
	"walk": 0.0,
	"air": 0.0,
	"aim": 0.85,
	"bloom": [0.0, 0.0, 1.0],
	"up": 2.2,
	"side": 0.25,
	"zoom": 0.86,
	"ads": 0.15,
	"move": 0.97,
	"sprint_out": 0.2,
	"pellets": 9,
	"power": 0.8,
	"pen": 0.9,
}
const LINE := "One blast up close, nothing far away"
const FORGED := "Grave Digger"
const FOLEY := []

const MUZZLE := Vector3(0, 0.03, -0.76)
const HANDLE := []
const OPTIC := []

const VIEW := {
	"hip": Vector3(0.14, -0.167, -0.46),
	"hip_rot": Vector3(1.9, 3.4, -3),
	"aim": Vector3(0.01, -0.112, -0.265),
	"aim_rot": Vector3(2.6, 1.2, -1.5),
	"low": Vector3(-0.03, -0.052, 0.035),
	"port": Vector3(0.031, 0.013, -0.055),
	"kick": [0.06, 0.01, 8.5, 1.2, 3.2],
	"kick_hz": 3.3,
	"kick_damp": 0.6,
	"punch": [0.9, 0.35, 0.7],
	"mag_lip": Vector3(0, 0, 0),
	"mag_tilt": 0.0,
	"mag_fall": Vector3(0, 0, 0),
	"reload_more": [Vector3(0, 0, 0), Vector3(0, 0, 0)],
	"wing": [],
	"elbow_l": Vector3(-0.22, 0.16, 0.0),
}
const BODY := {
	"held_at": Vector3(0, -0.042, 0),
	"hold": "shotgun",
	"mag_hold": "shell_left",
	"shot_kick": 3.0,
}
const SHOT := {
	"loud": -3.0,
	"tracer": Color(1, 0.75, 0.32, 1),
}

const LISTS := {
	"slot": [4, 0],
	"primary": 4,
	"sidearm": -1,
	"rule": 3,
	"prop_hunt": 1,
	"custom": 7,
	"zombie_bots": 2,
}
const BUY := {
	"place": 5,
	"id": "shotgun",
	"name": "Shotgun",
	"price": 1100,
	"shelf": 1,
	"line": "One pump, one body. Kills pay $900",
	"kill_pays": 900,
}
