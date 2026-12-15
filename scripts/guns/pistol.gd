extends RefCounted
## Pistol: gun 3. Everything the game knows about it, in one place (1.31.2). What each entry means and which old
## table it fills: scripts/gun_book.gd. Not in here: the model (assets/guns/pistol.glb, tools/blender), the hand grips
## (HandPoses, written by tools/blender/write_poses.py), its sounds (Sfx.CATALOG) and the few moves written as code
## (search the scripts for Arsenal.PISTOL).

const ID := 3
const MODEL := "Pistol"

const STATS := {
	"name": "Pistol",
	"tag": "PISTOL",
	"sound": "pistol",
	"dmg": 34,
	"low": 22,
	"near": 14.0,
	"far": 34.0,
	"head": 1.7,
	"legs": 0.85,
	"cool": 0.155,
	"auto": false,
	"mag": 12,
	"spare": 48,
	"reload": 1.5,
	"hip": 1.1,
	"walk": 1.1,
	"air": 3.4,
	"aim": 0.14,
	"bloom": [0.55, 2.6, 8.0],
	"up": 1.1,
	"side": 0.3,
	"zoom": 0.82,
	"ads": 0.12,
	"move": 1.04,
	"sprint_out": 0.12,
	"pellets": 1,
	"power": 0.3,
	"pen": 0.55,
}
const LINE := "Quick to draw when the rest is empty"
const FORGED := "Last Word"
const FOLEY := [[0.22, "mag_out", -2.0], [1.1, "mag_in", -1.0], [1.5, "slide", -1.0, true]]

const MUZZLE := Vector3(0, 0.02, -0.176)
const HANDLE := []
const OPTIC := []

const VIEW := {
	"hip": Vector3(0.11, -0.105, -0.47),
	"hip_rot": Vector3(1.2, 4.2, -3),
	"aim": Vector3(0, -0.0448, -0.5),
	"aim_rot": Vector3(0, 0, 0),
	"low": Vector3(-0.02, -0.04, 0.06),
	"port": Vector3(0.014, 0.036, -0.03),
	"kick": [0.03, 0.005, 5.2, 0.9, 2.2],
	"kick_hz": 5.4,
	"kick_damp": 0.62,
	"punch": [0.34, 0.14, 0.3],
	"mag_lip": Vector3(0, -0.02, 0.03),
	"mag_tilt": 0.0,
	"mag_fall": Vector3(-0.002, -0.17, 0.052),
	"reload_more": [Vector3(-0.028, 0.03, 0.075), Vector3(9, 5, 2)],
	"wing": [],
}
const BODY := {
	"held_at": Vector3(-0.075, 0.035, -0.17),
	"hold": "pistol",
	"mag_hold": "pistolmag_left",
	"shot_kick": 1.9,
}
const SHOT := {
	"loud": -5.0,
	"tracer": Color(1, 0.85, 0.5, 1),
}

const LISTS := {
	"slot": [-1, -1],
	"primary": -1,
	"sidearm": 0,
	"rule": 5,
	"prop_hunt": -1,
	"custom": -1,
	"zombie_bots": -1,
}
const BUY := {}
