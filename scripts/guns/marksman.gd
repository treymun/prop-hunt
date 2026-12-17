extends RefCounted
## Marksman rifle: gun 6. Everything the game knows about it, in one place (1.31.2). What each entry means and which old
## table it fills: scripts/gun_book.gd. Not in here: the model (assets/guns/marksman.glb, tools/blender), the hand grips
## (HandPoses, written by tools/blender/write_poses.py), its sounds (Sfx.CATALOG) and the few moves written as code
## (search the scripts for Arsenal.MARKSMAN).

const ID := 6
const MODEL := "Marksman"

const STATS := {
	"name": "Marksman rifle",
	"tag": "MARKSMAN",
	"sound": "marksman",
	"dmg": 50, # (1.32.0, was 54; head 1.8, was 2.0: no one-shot head, the sniper keeps that)
	"low": 46,
	"near": 40.0,
	"far": 80.0,
	"head": 1.8,
	"legs": 0.85,
	"cool": 0.3,
	"auto": false,
	"dead": 1.5,
	"mag": 15,
	"spare": 60,
	"reload": 2.2,
	"hip": 3.2,
	"walk": 2.2,
	"air": 5.0,
	"aim": 0.02,
	"bloom": [0.9, 3.0, 6.0],
	"up": 1.25,
	"side": 0.28,
	"zoom": 0.58,
	"ads": 0.21,
	"move": 0.93,
	"sprint_out": 0.22,
	"pellets": 1,
	"power": 0.55,
	"pen": 0.95,
}
const LINE := "Two to the chest, one to the head"
const FORGED := "Judge and Jury"
const FOLEY := [[0.22, "mag_out", -1.0], [1.1, "mag_in", 0.0], [1.46, "dmr_rack", -1.0, true]]

const MUZZLE := Vector3(0, 0.03, -0.805)
const HANDLE := [Vector3(0.052, 0.0377, -0.1178), 0.07, 1, true]
const OPTIC := []

const VIEW := {
	"hip": Vector3(0.138, -0.148, -0.49),
	"hip_rot": Vector3(0.6, 3.1, -2),
	"aim": Vector3(0, -0.074, -0.47),
	"aim_rot": Vector3(0, 0, 0),
	"low": Vector3(-0.022, -0.046, 0.04),
	"port": Vector3(0.02, 0.048, -0.062),
	"kick": [0.04, 0.006, 4.4, 0.8, 2.2],
	"kick_hz": 4.2,
	"kick_damp": 0.62,
	"punch": [0.5, 0.2, 0.45],
	"mag_lip": Vector3(0, 0.004, -0.157),
	"mag_tilt": 0.42,
	"mag_fall": Vector3(-0.004, -0.1, 0.01),
	"reload_more": [Vector3(-0.004, 0.014, 0.02), Vector3(1, 2, -3)],
	"wing": Vector3(0.7, -0.3, 0.1),
	"elbow_l": Vector3(-0.22, 0.16, 0.0),
}
const BODY := {
	"held_at": Vector3(0, -0.018, 0),
	"hold": "marksman",
	"mag_hold": "marksmanmag_left",
	"shot_kick": 2.2,
}
const SHOT := {
	"loud": -2.5,
	"tracer": Color(1, 0.62, 0.3, 1),
}

const LISTS := {
	"slot": [6, 0],
	"primary": 6,
	"sidearm": -1,
	"rule": 8,
	"prop_hunt": -1,
	"custom": 10,
	"zombie_bots": -1,
}
const BUY := {
	"place": 13,
	"id": "marksman",
	"name": "Marksman rifle",
	"price": 3300,
	"shelf": 3,
	"line": "Two to the chest",
}
