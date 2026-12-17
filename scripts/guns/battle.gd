extends RefCounted
## Battle rifle: gun 12. Everything the game knows about it, in one place (1.31.2). What each entry means and which old
## table it fills: scripts/gun_book.gd. Not in here: the model (assets/guns/battle.glb, tools/blender), the hand grips
## (HandPoses, written by tools/blender/write_poses.py), its sounds (Sfx.CATALOG) and the few moves written as code
## (search the scripts for Arsenal.BATTLE).

const ID := 12
const MODEL := "Battle"

const STATS := {
	"name": "Battle rifle",
	"tag": "BATTLE RIFLE",
	"sound": "battle",
	"dmg": 40,
	"low": 34,
	"near": 34.0,
	"far": 70.0,
	"head": 1.6,
	"legs": 0.85,
	"cool": 0.15,
	"auto": true,
	"dead": 1.2,
	"mag": 20,
	"spare": 80,
	"reload": 2.35,
	"hip": 2.2,
	"walk": 2.0,
	"air": 4.6,
	"aim": 0.06,
	"bloom": [0.35, 2.6, 6.5],
	"up": 0.95,
	"side": 0.42,
	"zoom": 0.7,
	"ads": 0.2,
	"move": 0.92,
	"sprint_out": 0.22,
	"pellets": 1,
	"power": 0.45,
	"pen": 0.86,
}
const LINE := "Three to the chest, if you can hold it down"
const FORGED := "Thunderclap"
const FOLEY := [[0.22, "mag_out", -1.0], [1.1, "mag_in", 0.0], [1.46, "battle_rack", -1.0, true]]

const MUZZLE := Vector3(0, 0.016, -0.835)
const HANDLE := [Vector3(-0.046, 0.0275, -0.164), 0.087, 0, false]
const OPTIC := []

const VIEW := {
	"hip": Vector3(0.138, -0.146, -0.48),
	"hip_rot": Vector3(0.6, 3.1, -2),
	"aim": Vector3(0, -0.0774, -0.33),
	"aim_rot": Vector3(0, 0, 0),
	"low": Vector3(-0.022, -0.046, 0.04),
	"port": Vector3(0.018, 0.022, -0.074),
	"kick": [0.032, 0.004, 3.2, 0.9, 2.2],
	"kick_hz": 4.8,
	"kick_damp": 0.62,
	"punch": [0.38, 0.18, 0.36],
	"mag_lip": Vector3(0, -0.035, -0.12),
	"mag_tilt": 0.08,
	"mag_fall": Vector3(-0.004, -0.2, 0.016),
	"reload_more": [Vector3(-0.004, 0.014, 0.02), Vector3(1, 2, -3)],
	"wing": [],
	"elbow_l": Vector3(-0.22, 0.16, 0.0),
}
const BODY := {
	"held_at": Vector3(0, -0.004, 0.02),
	"hold": "battle",
	"mag_hold": "battlemag_left",
	"shot_kick": 2.0,
}
const SHOT := {
	"loud": -3.5,
	"tracer": Color(1, 0.66, 0.3, 1),
}

const LISTS := {
	"slot": [1, 1],
	"primary": 11,
	"sidearm": -1,
	"rule": 16,
	"prop_hunt": -1,
	"custom": 3,
	"zombie_bots": -1,
}
const BUY := {
	"place": 10,
	"id": "battle",
	"name": "Battle rifle",
	"price": 3500,
	"shelf": 2,
	"line": "Three to the chest, heavy kick",
}
