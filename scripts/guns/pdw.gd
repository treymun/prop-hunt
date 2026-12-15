extends RefCounted
## PDW: gun 13. Everything the game knows about it, in one place (1.31.2). What each entry means and which old
## table it fills: scripts/gun_book.gd. Not in here: the model (assets/guns/pdw.glb, tools/blender), the hand grips
## (HandPoses, written by tools/blender/write_poses.py), its sounds (Sfx.CATALOG) and the few moves written as code
## (search the scripts for Arsenal.PDW).

const ID := 13
const MODEL := "PDW"

const STATS := {
	"name": "PDW",
	"tag": "PDW",
	"sound": "pdw",
	"dmg": 19,
	"low": 12,
	"near": 10.0,
	"far": 24.0,
	"head": 1.45,
	"legs": 0.9,
	"cool": 0.062,
	"auto": true,
	"mag": 40,
	"spare": 160,
	"reload": 1.9,
	"hip": 1.2,
	"walk": 0.6,
	"air": 2.8,
	"aim": 0.26,
	"bloom": [0.12, 1.8, 8.5],
	"up": 0.26,
	"side": 0.22,
	"zoom": 0.84,
	"ads": 0.11,
	"move": 1.05,
	"sprint_out": 0.12,
	"pellets": 1,
	"power": 0.18,
	"pen": 0.62,
}
const LINE := "Forty rounds and quick feet"
const FORGED := "Buzz Saw"
const FOLEY := [[0.22, "mag_out", -2.0], [1.1, "mag_in", -1.0], [1.5, "smg_rack", -1.0, true]]

const MUZZLE := Vector3(0, 0.016, -0.354)
const HANDLE := [Vector3(0, 0.0374, 0.118), 0.05, 1, false]
const OPTIC := [Vector3(0, 0.0998, -0.0402), Vector2(0.037, 0.034), "holo"]

const VIEW := {
	"hip": Vector3(0.128, -0.144, -0.43),
	"hip_rot": Vector3(0.6, 3.6, -2.5),
	"aim": Vector3(0, -0.0998, -0.37),
	"aim_rot": Vector3(0, 0, 0),
	"low": Vector3(-0.028, -0.05, 0.035),
	"port": Vector3(0.019, 0.021, -0.047),
	"kick": [0.012, 0.001, 0.9, 0.45, 1.1],
	"kick_hz": 7.8,
	"kick_damp": 0.62,
	"punch": [0.09, 0.07, 0.13],
	"mag_lip": Vector3(0, -0.038, -0.008),
	"mag_tilt": 0.0,
	"mag_fall": Vector3(-0.002, -0.2, 0.07),
	"reload_more": [Vector3(-0.006, 0.022, 0), Vector3(1, 2, -3)],
	"wing": [],
}
const BODY := {
	"held_at": Vector3(0, -0.012, 0.08),
	"hold": "pdw",
	"mag_hold": "pdwmag_left",
	"shot_kick": 0.8,
}
const SHOT := {
	"loud": -12.5,
	"tracer": Color(1, 0.86, 0.48, 1),
}

const LISTS := {
	"slot": [2, 1],
	"primary": 12,
	"sidearm": -1,
	"rule": 17,
	"prop_hunt": -1,
	"custom": 5,
	"zombie_bots": -1,
}
const BUY := {
	"place": 4,
	"id": "pdw",
	"name": "PDW",
	"price": 1400,
	"shelf": 1,
	"line": "Forty rounds, quick feet. Pays double",
	"kill_pays": 600,
}
