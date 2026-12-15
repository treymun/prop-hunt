extends RefCounted
## Machine pistol: gun 15. Everything the game knows about it, in one place (1.31.2). What each entry means and which old
## table it fills: scripts/gun_book.gd. Not in here: the model (assets/guns/mpistol.glb, tools/blender), the hand grips
## (HandPoses, written by tools/blender/write_poses.py), its sounds (Sfx.CATALOG) and the few moves written as code
## (search the scripts for Arsenal.MPISTOL).

const ID := 15
const MODEL := "MPistol"

const STATS := {
	"name": "Machine pistol",
	"tag": "MACHINE PISTOL",
	"sound": "mpistol",
	"dmg": 15, # (1.32.0, was 18: a sidearm, a little behind the SMGs)
	"low": 10,
	"near": 9.0,
	"far": 22.0,
	"head": 1.5,
	"legs": 0.9,
	"cool": 0.058,
	"auto": true,
	"mag": 20,
	"spare": 80,
	"reload": 1.6,
	"hip": 1.4,
	"walk": 1.0,
	"air": 3.2,
	"aim": 0.22,
	"bloom": [0.2, 2.4, 9.0],
	"up": 0.38,
	"side": 0.34,
	"zoom": 0.84,
	"ads": 0.11,
	"move": 1.05,
	"sprint_out": 0.11,
	"pellets": 1,
	"power": 0.2,
	"pen": 0.5,
}
const LINE := "A sidearm that never stops"
const FORGED := "Spitfire"
const FOLEY := [[0.22, "mag_out", -2.0], [1.1, "mag_in", -1.0], [1.5, "slide", -1.0, true]]

const MUZZLE := Vector3(0, 0.02, -0.2)
const HANDLE := []
const OPTIC := []

const VIEW := {
	"hip": Vector3(0.112, -0.107, -0.46),
	"hip_rot": Vector3(1.2, 4.2, -3),
	"aim": Vector3(0, -0.0445, -0.46),
	"aim_rot": Vector3(0, 0, 0),
	"low": Vector3(-0.02, -0.04, 0.06),
	"port": Vector3(0.013, 0.033, -0.039),
	"kick": [0.022, 0.003, 3.0, 1.0, 2.0],
	"kick_hz": 6.6,
	"kick_damp": 0.62,
	"punch": [0.18, 0.12, 0.22],
	"mag_lip": Vector3(0, -0.019, 0.029),
	"mag_tilt": 0.0,
	"mag_fall": Vector3(-0.002, -0.21, 0.07),
	"reload_more": [Vector3(-0.028, 0.03, 0.075), Vector3(9, 5, 2)],
	"wing": [],
}
const BODY := {
	"held_at": Vector3(-0.075, 0.035, -0.17),
	"hold": "mpistol",
	"mag_hold": "mpistolmag_left",
	"shot_kick": 1.4,
}
const SHOT := {
	"loud": -11.0,
	"tracer": Color(1, 0.85, 0.5, 1),
}

const LISTS := {
	"slot": [8, 2],
	"primary": 15,
	"sidearm": 2,
	"rule": 19,
	"prop_hunt": -1,
	"custom": -1,
	"zombie_bots": -1,
}
const BUY := {
	"place": 1,
	"id": "mpistol",
	"name": "Machine pistol",
	"price": 500,
	"shelf": 0,
	"line": "Full auto in one hand. Replaces the pistol",
}
