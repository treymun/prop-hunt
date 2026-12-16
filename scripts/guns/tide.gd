extends RefCounted
## Tidebreaker Cannon: gun 19, the wonder weapon of Harborlight Pier (1.33.0, Zombies only). A wave out of its mouth throws
## back everything in front (Horde.wonder). Built on the ray gun's frame, grip and cell (tools/blender/gun_refs.py tide): the ray gun's hand grips.
## Model assets/guns/tide.glb; what each entry means: scripts/gun_book.gd.

const ID := 19
const MODEL := "Tide"

const STATS := {
	"name": "Tidebreaker Cannon",
	"tag": "TIDEBREAKER",
	"sound": "tide",
	"dmg": 240,
	"low": 240,
	"near": 200.0,
	"far": 201.0,
	"head": 1.0,
	"legs": 1.0,
	"cool": 0.85,
	"auto": false,
	"dead": 1.0,
	"mag": 6,
	"spare": 42,
	"reload": 3.0,
	"hip": 1.2,
	"walk": 1.2,
	"air": 3.0,
	"aim": 0.1,
	"bloom": [0.5, 2.0, 6.0],
	"up": 1.0,
	"side": 0.3,
	"zoom": 0.8,
	"ads": 0.14,
	"move": 1.02,
	"sprint_out": 0.15,
	"pellets": 1,
	"power": 1.0,
	"pen": 1.0,
}
const LINE := "A wall of sea water: everything in front of it goes flying"
const FORGED := "Maelstrom"
const FOLEY := [[0.22, "cell_out", -2.0], [1.1, "cell_in", -1.0], [1.36, "ray_charge", -3.0]]

const MUZZLE := Vector3(0, 0.02, -0.286)
const HANDLE := []
const OPTIC := []

const VIEW := {
	"hip": Vector3(0.116, -0.105, -0.45),
	"hip_rot": Vector3(1.2, 4.6, -3.5),
	"aim": Vector3(0, -0.0621, -0.44),
	"aim_rot": Vector3(0, 0, 0),
	"low": Vector3(-0.02, -0.04, 0.06),
	"port": Vector3(0, 0, 0),
	"kick": [0.03, 0.006, 5.0, 0.7, 1.8],
	"kick_hz": 4.4,
	"kick_damp": 0.66,
	"punch": [0.36, 0.12, 0.3],
	"mag_lip": Vector3(0, -0.027, -0.078),
	"mag_tilt": 0.0,
	"mag_fall": Vector3(-0.002, -0.15, 0),
	"reload_more": [Vector3(-0.03, 0.034, 0.07), Vector3(8, 6, 0)],
	"wing": [],
}
const BODY := {
	"held_at": Vector3(-0.075, 0.03, -0.17),
	"hold": "raygun",
	"mag_hold": "rayguncell_left",
	"shot_kick": 1.7,
}
const SHOT := {
	"loud": -1.0,
	"tracer": Color(0.25, 0.9, 0.78, 1),
}

const LISTS := {
	"slot": [-1, 0],
	"primary": -1,
	"sidearm": -1,
	"rule": -1,
	"prop_hunt": -1,
	"custom": -1,
	"zombie_bots": -1,
}
const BUY := {}
