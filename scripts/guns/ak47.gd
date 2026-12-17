extends RefCounted
## AK-47: gun 0. Everything the game knows about it, in one place (1.31.2). What each entry means and which old
## table it fills: scripts/gun_book.gd. Not in here: the model (assets/guns/ak47.glb, tools/blender), the hand grips
## (HandPoses, written by tools/blender/write_poses.py), its sounds (Sfx.CATALOG) and the few moves written as code
## (search the scripts for Arsenal.AK).

const ID := 0
const MODEL := "AK47"

const STATS := {
	"name": "AK-47",
	"tag": "AK",
	"sound": "ak",
	"dmg": 30,
	"low": 22,
	"near": 24.0,
	"far": 48.0,
	"head": 3.5,
	"legs": 0.85,
	"cool": 0.11, # (1.32.0, was 0.12: it kills a little faster than the carbine up close)
	"auto": true,
	"mag": 30,
	"spare": 120,
	"reload": 1.95,
	"hip": 1.5,
	"walk": 1.6,
	"air": 4.0,
	"aim": 0.1,
	"bloom": [0.22, 2.2, 7.0],
	"up": 0.52,
	"side": 0.3,
	"zoom": 0.76,
	"ads": 0.17,
	"move": 0.95,
	"sprint_out": 0.19,
	"pellets": 1,
	"power": 0.3,
	"pen": 0.96,
}
const LINE := "Steady and strong at any range"
const FORGED := "Red Tempest"
const FOLEY := [[0.22, "mag_out", -2.0], [1.1, "mag_in", -1.0], [1.5, "bolt", -1.0, true]]

const MUZZLE := Vector3(0, 0.012, -0.745)
const HANDLE := [Vector3(0.057, 0.0256, -0.125), 0.07, 1, true]
const OPTIC := []

const VIEW := {
	"hip": Vector3(0.138, -0.143, -0.445),
	"hip_rot": Vector3(0.6, 3.4, -2),
	"aim": Vector3(0, -0.0885, -0.39),
	"aim_rot": Vector3(0, 0, 0),
	"low": Vector3(-0.03, -0.052, 0.035),
	"port": Vector3(0.026, 0.024, -0.045),
	"kick": [0.021, 0.0015, 1.5, 0.5, 1.5],
	"kick_hz": 6.4,
	"kick_damp": 0.62,
	"punch": [0.16, 0.1, 0.22],
	"mag_lip": Vector3(0, -0.036, -0.118),
	"mag_tilt": 0.5,
	"mag_fall": Vector3(-0.004, -0.085, 0.012),
	"reload_more": [Vector3(0, 0, 0), Vector3(0, 0, 0)],
	"wing": [],
	"elbow_l": Vector3(-0.22, 0.16, 0.0),
}
const BODY := {
	"held_at": Vector3(0, 0, 0),
	"hold": "ak",
	"mag_hold": "mag_left",
	"shot_kick": 1.1,
}
const SHOT := {
	"loud": -6.0,
	"tracer": Color(1, 0.8, 0.35, 1),
}

const LISTS := {
	"slot": [0, 0],
	"primary": 0,
	"sidearm": -1,
	"rule": 1,
	"prop_hunt": 0,
	"custom": 0,
	"zombie_bots": 0,
}
const BUY := {
	"place": 7,
	"id": "ak",
	"name": "AK-47",
	"price": 2700,
	"shelf": 2,
	"line": "One headshot does it",
}
