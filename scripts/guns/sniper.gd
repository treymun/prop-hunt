extends RefCounted
## Sniper rifle: gun 2. Everything the game knows about it, in one place (1.31.2). What each entry means and which old
## table it fills: scripts/gun_book.gd. Not in here: the model (assets/guns/sniper.glb, tools/blender), the hand grips
## (HandPoses, written by tools/blender/write_poses.py), its sounds (Sfx.CATALOG) and the few moves written as code
## (search the scripts for Arsenal.SNIPER).

const ID := 2
const MODEL := "Sniper"

const STATS := {
	"name": "Sniper rifle",
	"tag": "SNIPER",
	"sound": "sniper",
	"dmg": 100,
	"low": 100,
	"near": 200.0,
	"far": 201.0,
	"head": 2.0,
	"legs": 0.75,
	"cool": 1.35,
	"auto": false,
	"act": "bolt",
	"scope": true,
	"mag": 5,
	"spare": 25,
	"reload": 2.7,
	"hip": 6.5,
	"walk": 3.0,
	"air": 6.0,
	"aim": 0.0,
	"bloom": [0.0, 0.0, 1.0],
	"up": 2.0,
	"side": 0.25,
	"zoom": 0.3,
	"ads": 0.24,
	"move": 0.9,
	"sprint_out": 0.25,
	"pellets": 1,
	"power": 1.0,
	"pen": 1.0,
}
const LINE := "One shot to the chest is enough"
const FORGED := "Long Goodbye"
const FOLEY := [[0.22, "mag_out", -2.0], [1.1, "mag_in", -1.0], [1.5, "rifle_bolt", -1.0, true]]

const MUZZLE := Vector3(0, 0.045, -0.87)
const HANDLE := []
const OPTIC := []

const VIEW := {
	"hip": Vector3(0.144, -0.19, -0.5),
	"hip_rot": Vector3(0.6, 3, -2),
	"aim": Vector3(0, -0.125, -0.3),
	"aim_rot": Vector3(0, 0, 0),
	"low": Vector3(-0.02, -0.045, 0.04),
	"port": Vector3(0.03, 0.048, 0),
	"kick": [0.075, 0.014, 10.0, 1.2, 3.6],
	"kick_hz": 2.9,
	"kick_damp": 0.66,
	"punch": [1.15, 0.4, 0.8],
	"mag_lip": Vector3(0, -0.02, -0.165),
	"mag_tilt": 0.28,
	"mag_fall": Vector3(-0.004, -0.085, 0),
	"reload_more": [Vector3(-0.01, 0.03, 0.03), Vector3(2, 4, -4)],
	"wing": [],
	"elbow_l": Vector3(-0.22, 0.16, 0.0),
}
const BODY := {
	"held_at": Vector3(0, -0.03, 0),
	"hold": "sniper",
	"mag_hold": "pistolmag_left",
	"shot_kick": 3.4,
}
const SHOT := {
	"loud": 0.0,
	"tracer": Color(1, 0.35, 0.25, 1),
}

const LISTS := {
	"slot": [7, 0],
	"primary": 7,
	"sidearm": -1,
	"rule": 4,
	"prop_hunt": 2,
	"custom": 11,
	"zombie_bots": -1,
}
const BUY := {
	"place": 14,
	"id": "sniper",
	"name": "Sniper rifle",
	"price": 4750,
	"shelf": 3,
	"line": "One shot. Kills pay $100",
	"kill_pays": 100,
}
