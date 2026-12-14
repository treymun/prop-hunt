class_name PropLibrary
extends RefCounted
## Every object a prop player can turn into. Maps scatter these as "decoys";
## a prop's index in PROPS is its prop_id (synced over the network, so only
## APPEND new entries - never reorder or delete).
##
## Each entry:
##   name, shape ("box" | "cyl" | "cone" | "sphere"), size (full w/h/d in metres),
##   color            -> the COLLISION shape and the fallback look
##   parts (optional) -> what it LOOKS like: a list of pieces, each
##       {"s": "box"|"cyl"|"frustum"|"sphere", "size": Vector3, "pos": Vector3 (piece centre,
##        y up from the floor), "color": Color, "rot": Vector3 degrees (opt), "emit": bool (opt),
##        "mat": String (opt)}. "mat" picks a surface kind from scripts/materials.gd (wood,
##        metal, glass, fabric, ...); when omitted a light generic noise material is used.
##       "cyl" size = (diameter, height, diameter); "frustum" size = (bottom diameter, height, top diameter).
##   Keep the parts inside `size` so what you see matches what hunters can hit.

const WOOD := Color(0.6, 0.42, 0.22)
const DARK := Color(0.12, 0.12, 0.13)
const METAL := Color(0.55, 0.57, 0.6)
const WHITE := Color(0.92, 0.92, 0.94)

const PROPS := [
	{"name": "Crate", "shape": "box", "size": Vector3(1.0, 1.0, 1.0), "color": WOOD, "parts": [
		{"s": "box", "size": Vector3(0.96, 0.96, 0.96), "pos": Vector3(0, 0.5, 0), "color": WOOD, "mat": "wood"},
		{"s": "box", "size": Vector3(1.0, 0.1, 1.0), "pos": Vector3(0, 0.08, 0), "color": Color(0.42, 0.28, 0.14), "mat": "wood"},
		{"s": "box", "size": Vector3(1.0, 0.1, 1.0), "pos": Vector3(0, 0.92, 0), "color": Color(0.42, 0.28, 0.14), "mat": "wood"},
		{"s": "box", "size": Vector3(0.1, 0.96, 1.0), "pos": Vector3(-0.45, 0.5, 0), "color": Color(0.42, 0.28, 0.14), "mat": "wood"},
		{"s": "box", "size": Vector3(0.1, 0.96, 1.0), "pos": Vector3(0.45, 0.5, 0), "color": Color(0.42, 0.28, 0.14), "mat": "wood"},
	]},
	{"name": "Small Box", "shape": "box", "size": Vector3(0.6, 0.45, 0.6), "color": Color(0.78, 0.62, 0.4), "parts": [
		{"s": "box", "size": Vector3(0.6, 0.44, 0.6), "pos": Vector3(0, 0.22, 0), "color": Color(0.78, 0.62, 0.4)},
		{"s": "box", "size": Vector3(0.12, 0.01, 0.6), "pos": Vector3(0, 0.445, 0), "color": Color(0.9, 0.85, 0.7)},
	]},
	{"name": "Barrel", "shape": "cyl", "size": Vector3(0.8, 1.1, 0.8), "color": Color(0.2, 0.35, 0.6), "parts": [
		{"s": "cyl", "size": Vector3(0.76, 1.1, 0.76), "pos": Vector3(0, 0.55, 0), "color": Color(0.2, 0.35, 0.6), "mat": "painted_metal"},
		{"s": "cyl", "size": Vector3(0.8, 0.07, 0.8), "pos": Vector3(0, 0.25, 0), "color": DARK, "mat": "metal"},
		{"s": "cyl", "size": Vector3(0.8, 0.07, 0.8), "pos": Vector3(0, 0.85, 0), "color": DARK, "mat": "metal"},
		{"s": "cyl", "size": Vector3(0.12, 0.03, 0.12), "pos": Vector3(0.2, 1.1, 0.1), "color": DARK, "mat": "metal"},
	]},
	{"name": "Traffic Cone", "shape": "cone", "size": Vector3(0.5, 0.8, 0.5), "color": Color(1.0, 0.45, 0.1), "parts": [
		{"s": "box", "size": Vector3(0.5, 0.05, 0.5), "pos": Vector3(0, 0.025, 0), "color": DARK},
		{"s": "frustum", "size": Vector3(0.4, 0.75, 0.04), "pos": Vector3(0, 0.425, 0), "color": Color(1.0, 0.45, 0.1)},
		{"s": "frustum", "size": Vector3(0.235, 0.1, 0.19), "pos": Vector3(0, 0.47, 0), "color": WHITE},
	]},
	{"name": "Beach Ball", "model_rot": Vector3(0, 180, 0), "shape": "sphere", "size": Vector3(0.7, 0.7, 0.7), "color": Color(0.9, 0.2, 0.3), "parts": [
		{"s": "sphere", "size": Vector3(0.7, 0.7, 0.7), "pos": Vector3(0, 0.35, 0), "color": Color(0.9, 0.2, 0.3)},
		{"s": "cyl", "size": Vector3(0.705, 0.12, 0.705), "pos": Vector3(0, 0.35, 0), "color": WHITE},
		{"s": "cyl", "size": Vector3(0.705, 0.12, 0.705), "pos": Vector3(0, 0.35, 0), "color": Color(0.2, 0.5, 0.95), "rot": Vector3(90, 0, 0)},
	]},
	{"name": "Fridge", "shape": "box", "size": Vector3(0.9, 1.9, 0.8), "color": WHITE, "parts": [
		{"s": "box", "size": Vector3(0.9, 1.9, 0.76), "pos": Vector3(0, 0.95, -0.02), "color": WHITE, "mat": "painted_metal"},
		{"s": "box", "size": Vector3(0.88, 0.02, 0.02), "pos": Vector3(0, 1.3, 0.37), "color": DARK},
		{"s": "box", "size": Vector3(0.05, 0.3, 0.04), "pos": Vector3(0.36, 1.55, 0.38), "color": METAL, "mat": "metal"},
		{"s": "box", "size": Vector3(0.05, 0.5, 0.04), "pos": Vector3(0.36, 0.95, 0.38), "color": METAL, "mat": "metal"},
	]},
	{"name": "Trash Can", "shape": "cyl", "size": Vector3(0.6, 0.9, 0.6), "color": Color(0.35, 0.42, 0.35), "parts": [
		{"s": "frustum", "size": Vector3(0.5, 0.84, 0.58), "pos": Vector3(0, 0.42, 0), "color": Color(0.35, 0.42, 0.35)},
		{"s": "cyl", "size": Vector3(0.6, 0.06, 0.6), "pos": Vector3(0, 0.87, 0), "color": Color(0.25, 0.3, 0.25)},
		{"s": "box", "size": Vector3(0.2, 0.03, 0.04), "pos": Vector3(0, 0.89, 0), "color": DARK},
	]},
	{"name": "Cabinet", "model_rot": Vector3(0, 180, 0), "shape": "box", "size": Vector3(1.2, 0.9, 0.5), "color": Color(0.5, 0.3, 0.2), "parts": [
		{"s": "box", "size": Vector3(1.2, 0.9, 0.48), "pos": Vector3(0, 0.45, -0.01), "color": Color(0.5, 0.3, 0.2)},
		{"s": "box", "size": Vector3(0.02, 0.8, 0.02), "pos": Vector3(0, 0.45, 0.24), "color": DARK},
		{"s": "sphere", "size": Vector3(0.05, 0.05, 0.05), "pos": Vector3(-0.08, 0.6, 0.25), "color": METAL},
		{"s": "sphere", "size": Vector3(0.05, 0.05, 0.05), "pos": Vector3(0.08, 0.6, 0.25), "color": METAL},
	]},
	{"name": "Water Cooler", "model_rot": Vector3(0, 270, 0), "shape": "cyl", "size": Vector3(0.4, 1.3, 0.4), "color": Color(0.55, 0.78, 0.95), "parts": [
		{"s": "box", "size": Vector3(0.36, 0.95, 0.36), "pos": Vector3(0, 0.475, 0), "color": WHITE},
		{"s": "cyl", "size": Vector3(0.32, 0.35, 0.32), "pos": Vector3(0, 1.12, 0), "color": Color(0.45, 0.7, 1.0)},
		{"s": "box", "size": Vector3(0.06, 0.05, 0.04), "pos": Vector3(0, 0.75, 0.19), "color": Color(0.2, 0.4, 0.9)},
	]},
	{"name": "Tire", "model_rot": Vector3(0, 0, 90), "shape": "cyl", "size": Vector3(0.8, 0.3, 0.8), "color": DARK, "parts": [
		{"s": "cyl", "size": Vector3(0.8, 0.3, 0.8), "pos": Vector3(0, 0.15, 0), "color": DARK},
		{"s": "cyl", "size": Vector3(0.42, 0.31, 0.42), "pos": Vector3(0, 0.15, 0), "color": METAL},
	]},
	{"name": "Couch", "shape": "box", "size": Vector3(2.0, 0.8, 0.9), "color": Color(0.3, 0.48, 0.32), "parts": [
		{"s": "box", "size": Vector3(2.0, 0.4, 0.9), "pos": Vector3(0, 0.2, 0), "color": Color(0.3, 0.48, 0.32), "mat": "fabric"},
		{"s": "box", "size": Vector3(2.0, 0.4, 0.22), "pos": Vector3(0, 0.6, -0.34), "color": Color(0.27, 0.43, 0.29), "mat": "fabric"},
		{"s": "box", "size": Vector3(0.2, 0.25, 0.9), "pos": Vector3(-0.9, 0.52, 0), "color": Color(0.27, 0.43, 0.29), "mat": "fabric"},
		{"s": "box", "size": Vector3(0.2, 0.25, 0.9), "pos": Vector3(0.9, 0.52, 0), "color": Color(0.27, 0.43, 0.29), "mat": "fabric"},
		{"s": "box", "size": Vector3(0.76, 0.12, 0.62), "pos": Vector3(-0.4, 0.46, 0.1), "color": Color(0.36, 0.56, 0.38), "mat": "fabric"},
		{"s": "box", "size": Vector3(0.76, 0.12, 0.62), "pos": Vector3(0.4, 0.46, 0.1), "color": Color(0.36, 0.56, 0.38), "mat": "fabric"},
	]},
	{"name": "Floor Lamp", "shape": "cyl", "size": Vector3(0.35, 1.6, 0.35), "color": Color(0.95, 0.85, 0.5), "parts": [
		{"s": "cyl", "size": Vector3(0.3, 0.05, 0.3), "pos": Vector3(0, 0.025, 0), "color": DARK},
		{"s": "cyl", "size": Vector3(0.04, 1.3, 0.04), "pos": Vector3(0, 0.7, 0), "color": METAL},
		{"s": "frustum", "size": Vector3(0.35, 0.3, 0.2), "pos": Vector3(0, 1.45, 0), "color": Color(0.98, 0.9, 0.6), "emit": true},
	]},
	{"name": "Microwave", "model_rot": Vector3(0, 270, 0), "shape": "box", "size": Vector3(0.55, 0.35, 0.4), "color": Color(0.25, 0.25, 0.28), "parts": [
		{"s": "box", "size": Vector3(0.55, 0.35, 0.38), "pos": Vector3(0, 0.175, -0.01), "color": Color(0.25, 0.25, 0.28)},
		{"s": "box", "size": Vector3(0.32, 0.22, 0.02), "pos": Vector3(-0.08, 0.175, 0.19), "color": Color(0.1, 0.15, 0.2)},
		{"s": "box", "size": Vector3(0.1, 0.25, 0.02), "pos": Vector3(0.19, 0.175, 0.19), "color": METAL},
	]},
	{"name": "Paint Bucket", "shape": "cyl", "size": Vector3(0.35, 0.4, 0.35), "color": Color(0.95, 0.95, 0.3), "parts": [
		{"s": "cyl", "size": Vector3(0.34, 0.38, 0.34), "pos": Vector3(0, 0.19, 0), "color": Color(0.95, 0.95, 0.3)},
		{"s": "cyl", "size": Vector3(0.35, 0.12, 0.35), "pos": Vector3(0, 0.2, 0), "color": WHITE},
		{"s": "cyl", "size": Vector3(0.35, 0.03, 0.35), "pos": Vector3(0, 0.39, 0), "color": METAL},
	]},
	# --- added in 0.3 (office map) ---
	{"name": "Office Chair", "shape": "box", "size": Vector3(0.6, 1.0, 0.6), "color": DARK, "parts": [
		{"s": "cyl", "size": Vector3(0.58, 0.06, 0.58), "pos": Vector3(0, 0.05, 0), "color": DARK},
		{"s": "cyl", "size": Vector3(0.06, 0.36, 0.06), "pos": Vector3(0, 0.26, 0), "color": METAL},
		{"s": "box", "size": Vector3(0.5, 0.08, 0.5), "pos": Vector3(0, 0.46, 0), "color": Color(0.2, 0.22, 0.3)},
		{"s": "box", "size": Vector3(0.48, 0.5, 0.07), "pos": Vector3(0, 0.76, -0.24), "color": Color(0.2, 0.22, 0.3)},
	]},
	{"name": "Potted Plant", "shape": "cyl", "size": Vector3(0.6, 1.2, 0.6), "color": Color(0.25, 0.55, 0.25), "parts": [
		{"s": "frustum", "size": Vector3(0.36, 0.4, 0.46), "pos": Vector3(0, 0.2, 0), "color": Color(0.6, 0.35, 0.22)},
		{"s": "sphere", "size": Vector3(0.6, 0.6, 0.6), "pos": Vector3(0, 0.72, 0), "color": Color(0.25, 0.55, 0.25)},
		{"s": "sphere", "size": Vector3(0.4, 0.4, 0.4), "pos": Vector3(0.05, 1.0, 0.03), "color": Color(0.3, 0.62, 0.28)},
	]},
	{"name": "Printer", "model_rot": Vector3(0, 270, 0), "shape": "box", "size": Vector3(0.6, 0.4, 0.5), "color": Color(0.82, 0.82, 0.8), "parts": [
		{"s": "box", "size": Vector3(0.6, 0.36, 0.5), "pos": Vector3(0, 0.18, 0), "color": Color(0.82, 0.82, 0.8)},
		{"s": "box", "size": Vector3(0.4, 0.03, 0.25), "pos": Vector3(0, 0.38, 0.05), "color": WHITE},
		{"s": "box", "size": Vector3(0.15, 0.04, 0.02), "pos": Vector3(0.18, 0.3, 0.25), "color": Color(0.2, 0.6, 0.3)},
	]},
	{"name": "Filing Cabinet", "model_rot": Vector3(0, 270, 0), "shape": "box", "size": Vector3(0.5, 1.3, 0.6), "color": Color(0.5, 0.52, 0.55), "parts": [
		{"s": "box", "size": Vector3(0.5, 1.3, 0.58), "pos": Vector3(0, 0.65, -0.01), "color": Color(0.5, 0.52, 0.55)},
		{"s": "box", "size": Vector3(0.46, 0.02, 0.02), "pos": Vector3(0, 0.33, 0.29), "color": DARK},
		{"s": "box", "size": Vector3(0.46, 0.02, 0.02), "pos": Vector3(0, 0.65, 0.29), "color": DARK},
		{"s": "box", "size": Vector3(0.46, 0.02, 0.02), "pos": Vector3(0, 0.97, 0.29), "color": DARK},
		{"s": "box", "size": Vector3(0.14, 0.03, 0.03), "pos": Vector3(0, 1.15, 0.3), "color": METAL},
		{"s": "box", "size": Vector3(0.14, 0.03, 0.03), "pos": Vector3(0, 0.83, 0.3), "color": METAL},
		{"s": "box", "size": Vector3(0.14, 0.03, 0.03), "pos": Vector3(0, 0.51, 0.3), "color": METAL},
		{"s": "box", "size": Vector3(0.14, 0.03, 0.03), "pos": Vector3(0, 0.19, 0.3), "color": METAL},
	]},
	{"name": "Computer Monitor", "model_rot": Vector3(0, 180, 0), "shape": "box", "size": Vector3(0.55, 0.45, 0.2), "color": DARK, "parts": [
		{"s": "box", "size": Vector3(0.24, 0.02, 0.18), "pos": Vector3(0, 0.01, 0), "color": DARK},
		{"s": "box", "size": Vector3(0.05, 0.12, 0.03), "pos": Vector3(0, 0.08, -0.03), "color": DARK},
		{"s": "box", "size": Vector3(0.55, 0.32, 0.04), "pos": Vector3(0, 0.29, 0), "color": DARK},
		{"s": "box", "size": Vector3(0.5, 0.27, 0.01), "pos": Vector3(0, 0.29, 0.021), "color": Color(0.3, 0.55, 0.9), "emit": true},
	]},
	{"name": "Wooden Chair", "shape": "box", "size": Vector3(0.5, 0.95, 0.5), "color": WOOD, "parts": [
		{"s": "box", "size": Vector3(0.5, 0.06, 0.5), "pos": Vector3(0, 0.45, 0), "color": WOOD, "mat": "wood"},
		{"s": "box", "size": Vector3(0.05, 0.42, 0.05), "pos": Vector3(-0.21, 0.21, -0.21), "color": WOOD, "mat": "wood"},
		{"s": "box", "size": Vector3(0.05, 0.42, 0.05), "pos": Vector3(0.21, 0.21, -0.21), "color": WOOD, "mat": "wood"},
		{"s": "box", "size": Vector3(0.05, 0.42, 0.05), "pos": Vector3(-0.21, 0.21, 0.21), "color": WOOD, "mat": "wood"},
		{"s": "box", "size": Vector3(0.05, 0.42, 0.05), "pos": Vector3(0.21, 0.21, 0.21), "color": WOOD, "mat": "wood"},
		{"s": "box", "size": Vector3(0.5, 0.45, 0.05), "pos": Vector3(0, 0.71, -0.225), "color": WOOD, "mat": "wood"},
	]},
	{"name": "Stool", "shape": "cyl", "size": Vector3(0.4, 0.7, 0.4), "color": Color(0.7, 0.2, 0.2), "parts": [
		{"s": "cyl", "size": Vector3(0.4, 0.07, 0.4), "pos": Vector3(0, 0.665, 0), "color": Color(0.7, 0.2, 0.2), "mat": "fabric"},
		{"s": "cyl", "size": Vector3(0.05, 0.63, 0.05), "pos": Vector3(0, 0.32, 0), "color": METAL, "mat": "metal"},
		{"s": "cyl", "size": Vector3(0.34, 0.03, 0.34), "pos": Vector3(0, 0.015, 0), "color": METAL, "mat": "metal"},
		{"s": "cyl", "size": Vector3(0.3, 0.02, 0.3), "pos": Vector3(0, 0.25, 0), "color": METAL, "mat": "metal"},
	]},
	{"name": "Washing Machine", "model_rot": Vector3(0, 270, 0), "shape": "box", "size": Vector3(0.7, 0.9, 0.65), "color": WHITE, "parts": [
		{"s": "box", "size": Vector3(0.7, 0.9, 0.62), "pos": Vector3(0, 0.45, -0.015), "color": WHITE},
		{"s": "cyl", "size": Vector3(0.42, 0.03, 0.42), "pos": Vector3(0, 0.42, 0.31), "color": Color(0.2, 0.25, 0.3), "rot": Vector3(90, 0, 0)},
		{"s": "box", "size": Vector3(0.66, 0.1, 0.02), "pos": Vector3(0, 0.8, 0.31), "color": METAL},
	]},
	{"name": "Server Rack", "model_rot": Vector3(0, 270, 0), "shape": "box", "size": Vector3(0.7, 2.0, 0.8), "color": DARK, "parts": [
		{"s": "box", "size": Vector3(0.7, 2.0, 0.78), "pos": Vector3(0, 1.0, -0.01), "color": DARK},
		{"s": "box", "size": Vector3(0.6, 0.02, 0.02), "pos": Vector3(0, 1.6, 0.39), "color": Color(0.2, 0.9, 0.4), "emit": true},
		{"s": "box", "size": Vector3(0.6, 0.02, 0.02), "pos": Vector3(0, 1.2, 0.39), "color": Color(0.2, 0.9, 0.4), "emit": true},
		{"s": "box", "size": Vector3(0.6, 0.02, 0.02), "pos": Vector3(0, 0.8, 0.39), "color": Color(0.9, 0.6, 0.2), "emit": true},
		{"s": "box", "size": Vector3(0.6, 0.02, 0.02), "pos": Vector3(0, 0.4, 0.39), "color": Color(0.2, 0.9, 0.4), "emit": true},
	]},
	# --- added in 0.4 (house map) ---
	{"name": "Bed", "shape": "box", "size": Vector3(2.0, 0.75, 1.6), "color": WOOD, "parts": [
		{"s": "box", "size": Vector3(1.95, 0.24, 1.55), "pos": Vector3(0, 0.15, 0), "color": Color(0.45, 0.3, 0.18), "mat": "wood"},
		{"s": "box", "size": Vector3(1.85, 0.24, 1.45), "pos": Vector3(0, 0.39, 0), "color": WHITE, "mat": "fabric"},
		{"s": "box", "size": Vector3(1.85, 0.08, 1.0), "pos": Vector3(0, 0.55, 0.2), "color": Color(0.35, 0.5, 0.8), "mat": "fabric"},
		{"s": "box", "size": Vector3(0.62, 0.13, 0.35), "pos": Vector3(-0.52, 0.57, -0.5), "color": Color(0.95, 0.95, 0.9), "mat": "fabric"},
		{"s": "box", "size": Vector3(0.62, 0.13, 0.35), "pos": Vector3(0.52, 0.57, -0.5), "color": Color(0.95, 0.95, 0.9), "mat": "fabric"},
		{"s": "box", "size": Vector3(2.0, 0.5, 0.1), "pos": Vector3(0, 0.45, -0.75), "color": WOOD, "mat": "wood"},
		{"s": "box", "size": Vector3(0.08, 0.18, 0.08), "pos": Vector3(-0.9, 0.09, 0.65), "color": Color(0.35, 0.22, 0.12), "mat": "wood"},
		{"s": "box", "size": Vector3(0.08, 0.18, 0.08), "pos": Vector3(0.9, 0.09, 0.65), "color": Color(0.35, 0.22, 0.12), "mat": "wood"},
	]},
	{"name": "Bathtub", "shape": "box", "size": Vector3(1.7, 0.6, 0.8), "color": WHITE, "parts": [
		{"s": "box", "size": Vector3(1.7, 0.55, 0.8), "pos": Vector3(0, 0.275, 0), "color": WHITE},
		{"s": "box", "size": Vector3(1.5, 0.03, 0.6), "pos": Vector3(0, 0.54, 0), "color": Color(0.45, 0.7, 0.95)},
		{"s": "box", "size": Vector3(1.7, 0.06, 0.06), "pos": Vector3(0, 0.56, -0.37), "color": Color(0.9, 0.9, 0.9)},
		{"s": "box", "size": Vector3(1.7, 0.06, 0.06), "pos": Vector3(0, 0.56, 0.37), "color": Color(0.9, 0.9, 0.9)},
		{"s": "cyl", "size": Vector3(0.05, 0.16, 0.05), "pos": Vector3(0.7, 0.55, -0.2), "color": METAL},
		{"s": "cyl", "size": Vector3(0.1, 0.03, 0.1), "pos": Vector3(0.7, 0.63, -0.2), "color": METAL},
	]},
	{"name": "Toilet", "model_rot": Vector3(0, 180, 0), "shape": "box", "size": Vector3(0.55, 0.8, 0.7), "color": WHITE, "parts": [
		{"s": "box", "size": Vector3(0.38, 0.38, 0.48), "pos": Vector3(0, 0.19, 0.05), "color": WHITE},
		{"s": "box", "size": Vector3(0.5, 0.14, 0.6), "pos": Vector3(0, 0.42, 0.05), "color": WHITE},
		{"s": "box", "size": Vector3(0.52, 0.04, 0.62), "pos": Vector3(0, 0.51, 0.05), "color": Color(0.85, 0.85, 0.85)},
		{"s": "box", "size": Vector3(0.5, 0.36, 0.2), "pos": Vector3(0, 0.56, -0.25), "color": WHITE},
		{"s": "box", "size": Vector3(0.54, 0.04, 0.24), "pos": Vector3(0, 0.75, -0.25), "color": WHITE},
		{"s": "box", "size": Vector3(0.1, 0.02, 0.06), "pos": Vector3(0.14, 0.77, -0.25), "color": METAL},
	]},
	{"name": "Sink", "model_rot": Vector3(0, 180, 0), "shape": "box", "size": Vector3(0.6, 1.0, 0.5), "color": WHITE, "parts": [
		{"s": "box", "size": Vector3(0.22, 0.76, 0.22), "pos": Vector3(0, 0.38, 0), "color": WHITE},
		{"s": "box", "size": Vector3(0.6, 0.16, 0.5), "pos": Vector3(0, 0.84, 0), "color": WHITE},
		{"s": "box", "size": Vector3(0.5, 0.02, 0.4), "pos": Vector3(0, 0.91, 0), "color": Color(0.8, 0.9, 1.0)},
		{"s": "cyl", "size": Vector3(0.04, 0.1, 0.04), "pos": Vector3(0, 0.92, -0.15), "color": METAL},
		{"s": "box", "size": Vector3(0.04, 0.04, 0.12), "pos": Vector3(0, 0.96, -0.1), "color": METAL},
	]},
	{"name": "TV", "model_rot": Vector3(0, 180, 0), "shape": "box", "size": Vector3(1.2, 0.8, 0.3), "color": DARK, "parts": [
		{"s": "box", "size": Vector3(0.8, 0.05, 0.3), "pos": Vector3(0, 0.025, 0), "color": DARK},
		{"s": "box", "size": Vector3(0.16, 0.12, 0.12), "pos": Vector3(0, 0.11, 0), "color": DARK},
		{"s": "box", "size": Vector3(1.2, 0.68, 0.08), "pos": Vector3(0, 0.46, 0), "color": DARK},
		{"s": "box", "size": Vector3(1.1, 0.58, 0.01), "pos": Vector3(0, 0.46, 0.045), "color": Color(0.15, 0.3, 0.5), "emit": true, "mat": "glass"},
	]},
	{"name": "Bookshelf", "model_rot": Vector3(0, 180, 0), "shape": "box", "size": Vector3(1.0, 1.9, 0.35), "color": WOOD, "parts": [
		{"s": "box", "size": Vector3(1.0, 1.9, 0.06), "pos": Vector3(0, 0.95, -0.14), "color": Color(0.4, 0.26, 0.14), "mat": "wood"},
		{"s": "box", "size": Vector3(0.05, 1.9, 0.33), "pos": Vector3(-0.475, 0.95, 0), "color": WOOD, "mat": "wood"},
		{"s": "box", "size": Vector3(0.05, 1.9, 0.33), "pos": Vector3(0.475, 0.95, 0), "color": WOOD, "mat": "wood"},
		{"s": "box", "size": Vector3(0.9, 0.04, 0.3), "pos": Vector3(0, 0.2, 0), "color": WOOD, "mat": "wood"},
		{"s": "box", "size": Vector3(0.9, 0.04, 0.3), "pos": Vector3(0, 0.6, 0), "color": WOOD, "mat": "wood"},
		{"s": "box", "size": Vector3(0.9, 0.04, 0.3), "pos": Vector3(0, 1.0, 0), "color": WOOD, "mat": "wood"},
		{"s": "box", "size": Vector3(0.9, 0.04, 0.3), "pos": Vector3(0, 1.4, 0), "color": WOOD, "mat": "wood"},
		{"s": "box", "size": Vector3(0.9, 0.04, 0.3), "pos": Vector3(0, 1.78, 0), "color": WOOD, "mat": "wood"},
		{"s": "box", "size": Vector3(0.08, 0.3, 0.2), "pos": Vector3(-0.35, 0.38, 0.02), "color": Color(0.7, 0.2, 0.18)},
		{"s": "box", "size": Vector3(0.08, 0.32, 0.2), "pos": Vector3(-0.23, 0.39, 0.02), "color": Color(0.2, 0.4, 0.7)},
		{"s": "box", "size": Vector3(0.08, 0.28, 0.2), "pos": Vector3(-0.11, 0.37, 0.02), "color": Color(0.85, 0.75, 0.3)},
		{"s": "box", "size": Vector3(0.08, 0.3, 0.2), "pos": Vector3(0.3, 0.78, 0.02), "color": Color(0.25, 0.55, 0.3)},
		{"s": "box", "size": Vector3(0.08, 0.26, 0.2), "pos": Vector3(0.42, 0.76, 0.02), "color": Color(0.6, 0.3, 0.6)},
	]},
	{"name": "Table Lamp", "shape": "box", "size": Vector3(0.4, 0.75, 0.4), "color": Color(0.95, 0.85, 0.5), "parts": [
		{"s": "cyl", "size": Vector3(0.35, 0.05, 0.35), "pos": Vector3(0, 0.025, 0), "color": DARK},
		{"s": "cyl", "size": Vector3(0.05, 0.5, 0.05), "pos": Vector3(0, 0.3, 0), "color": METAL},
		{"s": "frustum", "size": Vector3(0.4, 0.25, 0.24), "pos": Vector3(0, 0.62, 0), "color": Color(0.98, 0.9, 0.6), "emit": true},
	]},
	{"name": "Rug", "shape": "box", "size": Vector3(2.0, 0.06, 1.4), "color": Color(0.55, 0.18, 0.2), "parts": [
		{"s": "box", "size": Vector3(2.0, 0.04, 1.4), "pos": Vector3(0, 0.02, 0), "color": Color(0.55, 0.18, 0.2), "mat": "fabric"},
		{"s": "box", "size": Vector3(1.4, 0.005, 0.9), "pos": Vector3(0, 0.045, 0), "color": Color(0.7, 0.3, 0.28), "mat": "fabric"},
		{"s": "box", "size": Vector3(2.0, 0.006, 0.08), "pos": Vector3(0, 0.047, -0.66), "color": Color(0.9, 0.75, 0.4), "mat": "fabric"},
		{"s": "box", "size": Vector3(2.0, 0.006, 0.08), "pos": Vector3(0, 0.047, 0.66), "color": Color(0.9, 0.75, 0.4), "mat": "fabric"},
		{"s": "box", "size": Vector3(0.08, 0.006, 1.3), "pos": Vector3(-0.92, 0.047, 0), "color": Color(0.9, 0.75, 0.4), "mat": "fabric"},
		{"s": "box", "size": Vector3(0.08, 0.006, 1.3), "pos": Vector3(0.92, 0.047, 0), "color": Color(0.9, 0.75, 0.4), "mat": "fabric"},
	]},
	# --- added in 0.5 (supermarket map) ---
	{"name": "Shopping Cart", "shape": "box", "size": Vector3(0.9, 1.0, 1.3), "color": METAL, "parts": [
		{"s": "box", "size": Vector3(0.9, 0.5, 1.1), "pos": Vector3(0, 0.65, 0), "color": METAL},
		{"s": "box", "size": Vector3(0.8, 0.4, 1.0), "pos": Vector3(0, 0.66, 0), "color": Color(0.72, 0.74, 0.78)},
		{"s": "box", "size": Vector3(0.9, 0.04, 1.1), "pos": Vector3(0, 0.42, 0), "color": METAL},
		{"s": "cyl", "size": Vector3(0.12, 0.06, 0.12), "pos": Vector3(-0.35, 0.06, 0.45), "rot": Vector3(0, 0, 90), "color": DARK},
		{"s": "cyl", "size": Vector3(0.12, 0.06, 0.12), "pos": Vector3(0.35, 0.06, 0.45), "rot": Vector3(0, 0, 90), "color": DARK},
		{"s": "cyl", "size": Vector3(0.12, 0.06, 0.12), "pos": Vector3(-0.35, 0.06, -0.45), "rot": Vector3(0, 0, 90), "color": DARK},
		{"s": "cyl", "size": Vector3(0.12, 0.06, 0.12), "pos": Vector3(0.35, 0.06, -0.45), "rot": Vector3(0, 0, 90), "color": DARK},
		{"s": "cyl", "size": Vector3(0.04, 0.9, 0.04), "pos": Vector3(-0.35, 0.55, 0.68), "color": METAL},
		{"s": "cyl", "size": Vector3(0.04, 0.9, 0.04), "pos": Vector3(0.35, 0.55, 0.68), "color": METAL},
		{"s": "box", "size": Vector3(0.8, 0.05, 0.05), "pos": Vector3(0, 0.98, 0.68), "color": DARK},
		{"s": "box", "size": Vector3(0.5, 0.04, 0.4), "pos": Vector3(0, 0.88, -0.1), "color": METAL},
	]},
	{"name": "Cereal Box", "shape": "box", "size": Vector3(0.35, 0.5, 0.14), "color": Color(0.9, 0.7, 0.2), "parts": [
		{"s": "box", "size": Vector3(0.35, 0.5, 0.14), "pos": Vector3(0, 0.25, 0), "color": Color(0.9, 0.7, 0.2)},
		{"s": "box", "size": Vector3(0.3, 0.26, 0.01), "pos": Vector3(0, 0.3, 0.075), "color": Color(0.7, 0.2, 0.2)},
		{"s": "box", "size": Vector3(0.24, 0.06, 0.01), "pos": Vector3(0, 0.42, 0.08), "color": WHITE},
		{"s": "box", "size": Vector3(0.3, 0.1, 0.01), "pos": Vector3(0, 0.12, 0.075), "color": Color(0.2, 0.4, 0.8)},
		{"s": "box", "size": Vector3(0.3, 0.02, 0.12), "pos": Vector3(0, 0.5, 0), "color": Color(0.75, 0.55, 0.15)},
	]},
	{"name": "Can Stack", "shape": "cyl", "size": Vector3(0.5, 0.6, 0.5), "color": Color(0.8, 0.2, 0.2), "parts": [
		{"s": "cyl", "size": Vector3(0.14, 0.2, 0.14), "pos": Vector3(-0.15, 0.1, 0), "color": Color(0.8, 0.2, 0.2)},
		{"s": "cyl", "size": Vector3(0.14, 0.2, 0.14), "pos": Vector3(0, 0.1, 0), "color": Color(0.2, 0.45, 0.8)},
		{"s": "cyl", "size": Vector3(0.14, 0.2, 0.14), "pos": Vector3(0.15, 0.1, 0), "color": Color(0.2, 0.6, 0.3)},
		{"s": "cyl", "size": Vector3(0.14, 0.2, 0.14), "pos": Vector3(-0.08, 0.3, 0), "color": Color(0.85, 0.75, 0.2)},
		{"s": "cyl", "size": Vector3(0.14, 0.2, 0.14), "pos": Vector3(0.08, 0.3, 0), "color": Color(0.8, 0.2, 0.2)},
		{"s": "cyl", "size": Vector3(0.14, 0.2, 0.14), "pos": Vector3(0, 0.5, 0), "color": Color(0.2, 0.45, 0.8)},
		{"s": "cyl", "size": Vector3(0.145, 0.04, 0.145), "pos": Vector3(-0.15, 0.16, 0), "color": WHITE},
		{"s": "cyl", "size": Vector3(0.145, 0.04, 0.145), "pos": Vector3(0.08, 0.36, 0), "color": WHITE},
	]},
	{"name": "Watermelon", "shape": "sphere", "size": Vector3(0.6, 0.6, 0.6), "color": Color(0.2, 0.5, 0.2), "parts": [
		{"s": "sphere", "size": Vector3(0.6, 0.6, 0.6), "pos": Vector3(0, 0.3, 0), "color": Color(0.2, 0.5, 0.2)},
		{"s": "box", "size": Vector3(0.54, 0.04, 0.16), "pos": Vector3(0, 0.3, 0), "color": Color(0.1, 0.32, 0.12)},
		{"s": "box", "size": Vector3(0.16, 0.04, 0.54), "pos": Vector3(0, 0.3, 0), "color": Color(0.1, 0.32, 0.12)},
		{"s": "cyl", "size": Vector3(0.05, 0.1, 0.05), "pos": Vector3(0, 0.62, 0), "color": Color(0.3, 0.55, 0.2)},
	]},
	{"name": "Freezer", "model_rot": Vector3(0, 180, 0), "shape": "box", "size": Vector3(1.6, 1.9, 0.8), "color": WHITE, "parts": [
		{"s": "box", "size": Vector3(1.6, 1.9, 0.78), "pos": Vector3(0, 0.95, 0), "color": WHITE},
		{"s": "box", "size": Vector3(1.4, 1.0, 0.02), "pos": Vector3(0, 1.2, 0.4), "color": Color(0.4, 0.7, 0.9), "emit": true},
		{"s": "box", "size": Vector3(0.06, 0.5, 0.05), "pos": Vector3(0.6, 1.2, 0.42), "color": METAL},
		{"s": "box", "size": Vector3(1.6, 0.1, 0.78), "pos": Vector3(0, 0.05, 0), "color": Color(0.3, 0.3, 0.32)},
		{"s": "box", "size": Vector3(1.44, 0.08, 0.02), "pos": Vector3(0, 1.76, 0.4), "color": Color(0.9, 0.9, 0.9)},
		{"s": "box", "size": Vector3(1.45, 0.06, 0.02), "pos": Vector3(0, 0.66, 0.4), "color": Color(0.9, 0.9, 0.9)},
	]},
	{"name": "Cash Register", "model_rot": Vector3(0, 270, 0), "shape": "box", "size": Vector3(0.6, 0.5, 0.5), "color": DARK, "parts": [
		{"s": "box", "size": Vector3(0.6, 0.16, 0.5), "pos": Vector3(0, 0.08, 0), "color": Color(0.25, 0.27, 0.3)},
		{"s": "box", "size": Vector3(0.4, 0.06, 0.26), "pos": Vector3(0, 0.19, 0.05), "color": Color(0.1, 0.1, 0.12)},
		{"s": "box", "size": Vector3(0.44, 0.22, 0.05), "pos": Vector3(0, 0.36, -0.12), "rot": Vector3(-15, 0, 0), "color": DARK},
		{"s": "box", "size": Vector3(0.36, 0.16, 0.01), "pos": Vector3(0, 0.36, -0.09), "rot": Vector3(-15, 0, 0), "color": Color(0.3, 0.8, 0.5), "emit": true},
		{"s": "box", "size": Vector3(0.3, 0.05, 0.04), "pos": Vector3(0, 0.28, 0.22), "color": METAL},
	]},
	# --- added in 0.6 (playground map) ---
	{"name": "Bench", "shape": "box", "size": Vector3(1.8, 0.9, 0.6), "color": WOOD, "parts": [
		{"s": "box", "size": Vector3(1.8, 0.08, 0.5), "pos": Vector3(0, 0.45, 0), "color": WOOD},
		{"s": "box", "size": Vector3(1.8, 0.4, 0.06), "pos": Vector3(0, 0.72, -0.24), "color": WOOD},
		{"s": "box", "size": Vector3(0.06, 0.45, 0.5), "pos": Vector3(-0.72, 0.225, 0), "color": DARK},
		{"s": "box", "size": Vector3(0.06, 0.45, 0.5), "pos": Vector3(0.72, 0.225, 0), "color": DARK},
		{"s": "box", "size": Vector3(1.8, 0.012, 0.02), "pos": Vector3(0, 0.5, 0.1), "color": Color(0.4, 0.26, 0.14)},
		{"s": "box", "size": Vector3(1.8, 0.012, 0.02), "pos": Vector3(0, 0.63, -0.2), "color": Color(0.4, 0.26, 0.14)},
	]},
	{"name": "Tree Stump", "shape": "cyl", "size": Vector3(0.8, 0.7, 0.8), "color": Color(0.45, 0.3, 0.16), "parts": [
		{"s": "cyl", "size": Vector3(0.75, 0.7, 0.7), "pos": Vector3(0, 0.35, 0), "color": Color(0.45, 0.3, 0.16)},
		{"s": "cyl", "size": Vector3(0.62, 0.03, 0.62), "pos": Vector3(0, 0.7, 0), "color": Color(0.7, 0.55, 0.3)},
		{"s": "box", "size": Vector3(0.4, 0.14, 0.22), "pos": Vector3(0.35, 0.07, 0.2), "color": Color(0.35, 0.22, 0.12)},
		{"s": "box", "size": Vector3(0.32, 0.12, 0.2), "pos": Vector3(-0.32, 0.06, -0.24), "color": Color(0.35, 0.22, 0.12)},
		{"s": "box", "size": Vector3(0.24, 0.1, 0.3), "pos": Vector3(-0.1, 0.05, 0.38), "color": Color(0.35, 0.22, 0.12)},
	]},
	{"name": "Picnic Table", "shape": "box", "size": Vector3(2.0, 0.9, 1.8), "color": WOOD, "parts": [
		{"s": "box", "size": Vector3(2.0, 0.08, 0.9), "pos": Vector3(0, 0.75, 0), "color": WOOD},
		{"s": "box", "size": Vector3(2.0, 0.06, 0.35), "pos": Vector3(0, 0.45, 0.7), "color": WOOD},
		{"s": "box", "size": Vector3(2.0, 0.06, 0.35), "pos": Vector3(0, 0.45, -0.7), "color": WOOD},
		{"s": "box", "size": Vector3(0.08, 0.75, 0.08), "pos": Vector3(-0.8, 0.375, 0.3), "color": Color(0.4, 0.26, 0.14)},
		{"s": "box", "size": Vector3(0.08, 0.75, 0.08), "pos": Vector3(0.8, 0.375, 0.3), "color": Color(0.4, 0.26, 0.14)},
		{"s": "box", "size": Vector3(0.08, 0.75, 0.08), "pos": Vector3(-0.8, 0.375, -0.3), "color": Color(0.4, 0.26, 0.14)},
		{"s": "box", "size": Vector3(0.08, 0.75, 0.08), "pos": Vector3(0.8, 0.375, -0.3), "color": Color(0.4, 0.26, 0.14)},
		{"s": "box", "size": Vector3(1.7, 0.06, 0.3), "pos": Vector3(0, 0.35, 0), "color": Color(0.4, 0.26, 0.14)},
	]},
	{"name": "Traffic Sign", "model_rot": Vector3(0, 180, 0), "shape": "box", "size": Vector3(0.6, 2.2, 0.15), "color": Color(0.85, 0.2, 0.18), "parts": [
		{"s": "cyl", "size": Vector3(0.07, 2.0, 0.07), "pos": Vector3(0, 1.0, 0), "color": METAL},
		{"s": "cyl", "size": Vector3(0.22, 0.06, 0.22), "pos": Vector3(0, 0.03, 0), "color": DARK},
		{"s": "box", "size": Vector3(0.52, 0.52, 0.05), "pos": Vector3(0, 1.9, 0), "rot": Vector3(0, 0, 45), "color": Color(0.85, 0.2, 0.18)},
		{"s": "box", "size": Vector3(0.32, 0.32, 0.01), "pos": Vector3(0, 1.9, 0.03), "rot": Vector3(0, 0, 45), "color": WHITE},
		{"s": "box", "size": Vector3(0.08, 0.2, 0.01), "pos": Vector3(0, 1.9, 0.04), "color": Color(0.2, 0.2, 0.2)},
	]},
	{"name": "Hydrant", "shape": "box", "size": Vector3(0.4, 0.8, 0.4), "color": Color(0.8, 0.15, 0.12), "parts": [
		{"s": "cyl", "size": Vector3(0.36, 0.08, 0.36), "pos": Vector3(0, 0.04, 0), "color": DARK},
		{"s": "cyl", "size": Vector3(0.3, 0.55, 0.3), "pos": Vector3(0, 0.32, 0), "color": Color(0.8, 0.15, 0.12)},
		{"s": "sphere", "size": Vector3(0.34, 0.34, 0.34), "pos": Vector3(0, 0.64, 0), "color": Color(0.8, 0.15, 0.12)},
		{"s": "cyl", "size": Vector3(0.12, 0.2, 0.12), "pos": Vector3(0.23, 0.45, 0), "rot": Vector3(0, 0, 90), "color": Color(0.8, 0.15, 0.12)},
		{"s": "cyl", "size": Vector3(0.12, 0.2, 0.12), "pos": Vector3(-0.23, 0.45, 0), "rot": Vector3(0, 0, 90), "color": Color(0.8, 0.15, 0.12)},
		{"s": "cyl", "size": Vector3(0.15, 0.06, 0.15), "pos": Vector3(0, 0.78, 0), "color": METAL},
		{"s": "cyl", "size": Vector3(0.31, 0.04, 0.31), "pos": Vector3(0, 0.5, 0), "color": Color(0.9, 0.85, 0.8)},
	]},
	# --- added in 0.7 (school map) ---
	{"name": "Locker", "model_rot": Vector3(0, 270, 0), "shape": "box", "size": Vector3(0.5, 1.8, 0.5), "color": Color(0.3, 0.45, 0.6), "parts": [
		{"s": "box", "size": Vector3(0.5, 1.8, 0.5), "pos": Vector3(0, 0.9, 0), "color": Color(0.3, 0.45, 0.6)},
		{"s": "box", "size": Vector3(0.44, 1.7, 0.02), "pos": Vector3(0, 0.9, 0.255), "color": Color(0.35, 0.5, 0.65)},
		{"s": "box", "size": Vector3(0.3, 0.02, 0.02), "pos": Vector3(0, 1.5, 0.27), "color": DARK},
		{"s": "box", "size": Vector3(0.3, 0.02, 0.02), "pos": Vector3(0, 1.42, 0.27), "color": DARK},
		{"s": "box", "size": Vector3(0.3, 0.02, 0.02), "pos": Vector3(0, 1.34, 0.27), "color": DARK},
		{"s": "box", "size": Vector3(0.06, 0.18, 0.04), "pos": Vector3(0.16, 0.95, 0.28), "color": METAL},
		{"s": "box", "size": Vector3(0.05, 0.05, 0.02), "pos": Vector3(0.16, 1.12, 0.28), "color": DARK},
	]},
	{"name": "School Desk", "shape": "box", "size": Vector3(1.2, 0.75, 0.6), "color": Color(0.72, 0.6, 0.4), "parts": [
		{"s": "box", "size": Vector3(1.2, 0.06, 0.6), "pos": Vector3(0, 0.72, 0), "color": Color(0.72, 0.6, 0.4)},
		{"s": "box", "size": Vector3(0.06, 0.7, 0.06), "pos": Vector3(-0.55, 0.35, 0.25), "color": METAL},
		{"s": "box", "size": Vector3(0.06, 0.7, 0.06), "pos": Vector3(0.55, 0.35, 0.25), "color": METAL},
		{"s": "box", "size": Vector3(0.06, 0.7, 0.06), "pos": Vector3(-0.55, 0.35, -0.25), "color": METAL},
		{"s": "box", "size": Vector3(0.06, 0.7, 0.06), "pos": Vector3(0.55, 0.35, -0.25), "color": METAL},
		{"s": "box", "size": Vector3(0.5, 0.06, 0.35), "pos": Vector3(0.1, 0.62, 0), "color": WHITE},
	]},
	{"name": "Globe", "shape": "box", "size": Vector3(0.5, 1.1, 0.5), "color": Color(0.3, 0.55, 0.75), "parts": [
		{"s": "cyl", "size": Vector3(0.4, 0.05, 0.4), "pos": Vector3(0, 0.025, 0), "color": DARK},
		{"s": "cyl", "size": Vector3(0.05, 0.5, 0.05), "pos": Vector3(0, 0.3, 0), "color": METAL},
		{"s": "sphere", "size": Vector3(0.5, 0.5, 0.5), "pos": Vector3(0, 0.75, 0), "color": Color(0.3, 0.55, 0.75)},
		{"s": "sphere", "size": Vector3(0.3, 0.32, 0.3), "pos": Vector3(-0.04, 0.78, 0.08), "color": Color(0.35, 0.65, 0.3)},
		{"s": "cyl", "size": Vector3(0.56, 0.02, 0.56), "pos": Vector3(0, 0.75, 0), "color": METAL},
	]},
	{"name": "Basketball", "shape": "sphere", "size": Vector3(0.5, 0.5, 0.5), "color": Color(0.85, 0.4, 0.15), "parts": [
		{"s": "sphere", "size": Vector3(0.5, 0.5, 0.5), "pos": Vector3(0, 0.25, 0), "color": Color(0.85, 0.4, 0.15)},
		{"s": "box", "size": Vector3(0.5, 0.02, 0.06), "pos": Vector3(0, 0.25, 0), "color": Color(0.1, 0.08, 0.06)},
		{"s": "box", "size": Vector3(0.06, 0.02, 0.5), "pos": Vector3(0, 0.25, 0), "color": Color(0.1, 0.08, 0.06)},
		{"s": "cyl", "size": Vector3(0.5, 0.02, 0.5), "pos": Vector3(0, 0.25, 0), "rot": Vector3(90, 0, 0), "color": Color(0.1, 0.08, 0.06)},
	]},
	{"name": "Lunch Tray", "shape": "box", "size": Vector3(0.55, 0.2, 0.4), "color": Color(0.75, 0.75, 0.72), "parts": [
		{"s": "box", "size": Vector3(0.55, 0.04, 0.4), "pos": Vector3(0, 0.03, 0), "color": Color(0.75, 0.75, 0.72)},
		{"s": "box", "size": Vector3(0.16, 0.08, 0.14), "pos": Vector3(-0.14, 0.09, 0.06), "color": Color(0.7, 0.35, 0.2)},
		{"s": "box", "size": Vector3(0.12, 0.06, 0.12), "pos": Vector3(0.08, 0.08, -0.06), "color": Color(0.35, 0.65, 0.3)},
		{"s": "cyl", "size": Vector3(0.08, 0.13, 0.08), "pos": Vector3(0.2, 0.1, 0.1), "color": Color(0.9, 0.9, 0.85)},
		{"s": "box", "size": Vector3(0.1, 0.02, 0.12), "pos": Vector3(0.12, 0.06, 0.04), "color": METAL},
	]},
	# --- added in 0.8 (warehouse map pass) ---
	{"name": "Cardboard Box", "shape": "box", "size": Vector3(0.7, 0.6, 0.7), "color": Color(0.7, 0.56, 0.36), "parts": [
		{"s": "box", "size": Vector3(0.7, 0.58, 0.7), "pos": Vector3(0, 0.29, 0), "color": Color(0.7, 0.56, 0.36)},
		{"s": "box", "size": Vector3(0.7, 0.02, 0.1), "pos": Vector3(0, 0.585, 0), "color": Color(0.87, 0.76, 0.55)},
		{"s": "box", "size": Vector3(0.1, 0.02, 0.7), "pos": Vector3(0, 0.59, 0), "color": Color(0.87, 0.76, 0.55)},
		{"s": "box", "size": Vector3(0.34, 0.14, 0.01), "pos": Vector3(-0.1, 0.36, 0.353), "color": Color(0.9, 0.87, 0.76)},
		{"s": "box", "size": Vector3(0.2, 0.02, 0.01), "pos": Vector3(-0.1, 0.32, 0.358), "color": Color(0.45, 0.42, 0.36)},
	]},
	{"name": "Pallet Stack", "shape": "box", "size": Vector3(1.2, 0.45, 1.0), "color": WOOD, "parts": [
		{"s": "box", "size": Vector3(1.2, 0.06, 1.0), "pos": Vector3(0, 0.03, 0), "color": WOOD},
		{"s": "box", "size": Vector3(1.2, 0.06, 1.0), "pos": Vector3(0, 0.19, 0), "color": Color(0.55, 0.39, 0.2)},
		{"s": "box", "size": Vector3(1.2, 0.06, 1.0), "pos": Vector3(0, 0.36, 0), "color": WOOD},
		{"s": "box", "size": Vector3(0.12, 0.1, 1.0), "pos": Vector3(-0.5, 0.11, 0), "color": Color(0.45, 0.3, 0.15)},
		{"s": "box", "size": Vector3(0.12, 0.1, 1.0), "pos": Vector3(0, 0.11, 0), "color": Color(0.45, 0.3, 0.15)},
		{"s": "box", "size": Vector3(0.12, 0.1, 1.0), "pos": Vector3(0.5, 0.11, 0), "color": Color(0.45, 0.3, 0.15)},
		{"s": "box", "size": Vector3(0.12, 0.11, 1.0), "pos": Vector3(-0.5, 0.285, 0), "color": Color(0.45, 0.3, 0.15)},
		{"s": "box", "size": Vector3(0.12, 0.11, 1.0), "pos": Vector3(0, 0.285, 0), "color": Color(0.45, 0.3, 0.15)},
		{"s": "box", "size": Vector3(0.12, 0.11, 1.0), "pos": Vector3(0.5, 0.285, 0), "color": Color(0.45, 0.3, 0.15)},
	]},
	{"name": "Metal Crate", "shape": "box", "size": Vector3(0.8, 0.8, 0.8), "color": Color(0.38, 0.42, 0.35), "parts": [
		{"s": "box", "size": Vector3(0.76, 0.76, 0.76), "pos": Vector3(0, 0.38, 0), "color": Color(0.38, 0.42, 0.35), "mat": "metal"},
		{"s": "box", "size": Vector3(0.8, 0.06, 0.8), "pos": Vector3(0, 0.76, 0), "color": Color(0.3, 0.34, 0.28), "mat": "metal"},
		{"s": "box", "size": Vector3(0.08, 0.76, 0.08), "pos": Vector3(-0.36, 0.38, -0.36), "color": Color(0.3, 0.34, 0.28), "mat": "metal"},
		{"s": "box", "size": Vector3(0.08, 0.76, 0.08), "pos": Vector3(0.36, 0.38, -0.36), "color": Color(0.3, 0.34, 0.28), "mat": "metal"},
		{"s": "box", "size": Vector3(0.08, 0.76, 0.08), "pos": Vector3(-0.36, 0.38, 0.36), "color": Color(0.3, 0.34, 0.28), "mat": "metal"},
		{"s": "box", "size": Vector3(0.08, 0.76, 0.08), "pos": Vector3(0.36, 0.38, 0.36), "color": Color(0.3, 0.34, 0.28), "mat": "metal"},
		{"s": "box", "size": Vector3(0.3, 0.12, 0.01), "pos": Vector3(0, 0.56, 0.383), "color": Color(0.82, 0.8, 0.7)},
		{"s": "box", "size": Vector3(0.16, 0.05, 0.02), "pos": Vector3(0, 0.68, 0.38), "color": DARK},
	]},
	{"name": "Toolbox", "shape": "box", "size": Vector3(0.6, 0.36, 0.36), "color": Color(0.72, 0.16, 0.14), "parts": [
		{"s": "box", "size": Vector3(0.6, 0.24, 0.36), "pos": Vector3(0, 0.12, 0), "color": Color(0.72, 0.16, 0.14)},
		{"s": "box", "size": Vector3(0.6, 0.05, 0.36), "pos": Vector3(0, 0.265, 0), "color": Color(0.62, 0.12, 0.1)},
		{"s": "box", "size": Vector3(0.28, 0.05, 0.05), "pos": Vector3(0, 0.31, 0), "color": DARK},
		{"s": "box", "size": Vector3(0.04, 0.1, 0.02), "pos": Vector3(-0.2, 0.31, 0.185), "color": METAL},
		{"s": "box", "size": Vector3(0.04, 0.1, 0.02), "pos": Vector3(0.2, 0.31, 0.185), "color": METAL},
		{"s": "box", "size": Vector3(0.34, 0.03, 0.01), "pos": Vector3(0, 0.2, 0.187), "color": Color(0.9, 0.85, 0.7)},
	]},
	{"name": "Arcade Cabinet", "model_rot": Vector3(0, 180, 0), "shape": "box", "size": Vector3(0.9, 1.8, 0.8), "color": Color(0.16, 0.14, 0.2), "parts": [
		{"s": "box", "size": Vector3(0.86, 1.76, 0.74), "pos": Vector3(0, 0.88, 0), "color": Color(0.16, 0.14, 0.2)},
		{"s": "box", "size": Vector3(0.04, 1.74, 0.76), "pos": Vector3(-0.44, 0.87, 0), "color": Color(0.42, 0.2, 0.6)},
		{"s": "box", "size": Vector3(0.04, 1.74, 0.76), "pos": Vector3(0.44, 0.87, 0), "color": Color(0.42, 0.2, 0.6)},
		{"s": "box", "size": Vector3(0.66, 0.56, 0.02), "pos": Vector3(0, 1.31, 0.38), "color": DARK},
		{"s": "box", "size": Vector3(0.58, 0.48, 0.01), "pos": Vector3(0, 1.31, 0.392), "color": Color(0.3, 0.7, 1.0), "emit": true},
		{"s": "box", "size": Vector3(0.7, 0.12, 0.24), "pos": Vector3(0, 1.02, 0.38), "color": Color(0.24, 0.22, 0.28)},
		{"s": "sphere", "size": Vector3(0.06, 0.06, 0.06), "pos": Vector3(-0.18, 1.09, 0.38), "color": Color(1.0, 0.3, 0.2), "emit": true},
		{"s": "sphere", "size": Vector3(0.06, 0.06, 0.06), "pos": Vector3(-0.04, 1.09, 0.38), "color": Color(1.0, 0.8, 0.2), "emit": true},
		{"s": "sphere", "size": Vector3(0.06, 0.06, 0.06), "pos": Vector3(0.1, 1.09, 0.38), "color": Color(0.2, 0.9, 1.0), "emit": true},
		{"s": "box", "size": Vector3(0.7, 0.18, 0.02), "pos": Vector3(0, 1.7, 0.39), "color": Color(0.85, 0.35, 0.9), "emit": true},
		{"s": "box", "size": Vector3(0.26, 0.22, 0.02), "pos": Vector3(-0.2, 0.45, 0.383), "color": Color(0.35, 0.32, 0.3)},
		{"s": "box", "size": Vector3(0.4, 0.06, 0.58), "pos": Vector3(0, 0.03, 0.04), "color": DARK},
	]},
	{"name": "Folding Chair", "shape": "box", "size": Vector3(0.5, 0.85, 0.5), "color": Color(0.25, 0.4, 0.6), "parts": [
		{"s": "box", "size": Vector3(0.46, 0.05, 0.42), "pos": Vector3(0, 0.45, 0), "color": Color(0.25, 0.4, 0.6)},
		{"s": "box", "size": Vector3(0.46, 0.34, 0.04), "pos": Vector3(0, 0.68, -0.21), "color": Color(0.25, 0.4, 0.6)},
		{"s": "box", "size": Vector3(0.04, 0.45, 0.04), "pos": Vector3(-0.22, 0.22, -0.2), "color": METAL},
		{"s": "box", "size": Vector3(0.04, 0.45, 0.04), "pos": Vector3(0.22, 0.22, -0.2), "color": METAL},
		{"s": "box", "size": Vector3(0.04, 0.45, 0.04), "pos": Vector3(-0.22, 0.22, 0.2), "color": METAL},
		{"s": "box", "size": Vector3(0.04, 0.45, 0.04), "pos": Vector3(0.22, 0.22, 0.2), "color": METAL},
		{"s": "box", "size": Vector3(0.48, 0.03, 0.03), "pos": Vector3(0, 0.24, 0.2), "color": METAL},
	]},
	{"name": "Coffee Maker", "shape": "box", "size": Vector3(0.36, 0.45, 0.34), "color": Color(0.16, 0.16, 0.18), "parts": [
		{"s": "box", "size": Vector3(0.34, 0.4, 0.3), "pos": Vector3(0, 0.2, 0), "color": Color(0.16, 0.16, 0.18)},
		{"s": "box", "size": Vector3(0.32, 0.05, 0.3), "pos": Vector3(0, 0.42, 0), "color": Color(0.25, 0.25, 0.27)},
		{"s": "cyl", "size": Vector3(0.18, 0.16, 0.18), "pos": Vector3(0.02, 0.12, 0.09), "color": Color(0.4, 0.2, 0.1)},
		{"s": "box", "size": Vector3(0.16, 0.16, 0.02), "pos": Vector3(0.05, 0.28, 0.15), "color": Color(0.55, 0.6, 0.62)},
		{"s": "box", "size": Vector3(0.05, 0.02, 0.01), "pos": Vector3(-0.1, 0.33, 0.153), "color": Color(0.3, 0.9, 0.4), "emit": true},
		{"s": "box", "size": Vector3(0.05, 0.02, 0.01), "pos": Vector3(-0.1, 0.28, 0.153), "color": Color(0.9, 0.3, 0.2), "emit": true},
	]},
	{"name": "Fire Extinguisher", "shape": "box", "size": Vector3(0.28, 0.62, 0.28), "color": Color(0.78, 0.12, 0.1), "parts": [
		{"s": "cyl", "size": Vector3(0.26, 0.05, 0.26), "pos": Vector3(0, 0.025, 0), "color": DARK},
		{"s": "cyl", "size": Vector3(0.24, 0.42, 0.24), "pos": Vector3(0, 0.26, 0), "color": Color(0.78, 0.12, 0.1)},
		{"s": "sphere", "size": Vector3(0.24, 0.18, 0.24), "pos": Vector3(0, 0.47, 0), "color": Color(0.78, 0.12, 0.1)},
		{"s": "cyl", "size": Vector3(0.07, 0.05, 0.07), "pos": Vector3(0, 0.56, 0), "color": DARK},
		{"s": "box", "size": Vector3(0.16, 0.04, 0.05), "pos": Vector3(0.02, 0.6, 0), "color": DARK},
		{"s": "box", "size": Vector3(0.05, 0.2, 0.05), "pos": Vector3(0.14, 0.38, 0.05), "color": DARK},
		{"s": "box", "size": Vector3(0.14, 0.08, 0.01), "pos": Vector3(0, 0.3, 0.121), "color": Color(0.9, 0.86, 0.7)},
	]},
	{"name": "Vending Machine", "model_rot": Vector3(0, 270, 0), "shape": "box", "size": Vector3(1.1, 1.9, 0.85), "color": Color(0.55, 0.12, 0.14), "parts": [
		{"s": "box", "size": Vector3(1.1, 1.9, 0.83), "pos": Vector3(0, 0.95, 0), "color": Color(0.55, 0.12, 0.14)},
		{"s": "box", "size": Vector3(0.8, 1.2, 0.03), "pos": Vector3(-0.1, 1.2, 0.4), "color": Color(0.14, 0.18, 0.22)},
		{"s": "box", "size": Vector3(0.72, 1.1, 0.01), "pos": Vector3(-0.1, 1.2, 0.41), "color": Color(0.55, 0.78, 0.9), "emit": true},
		{"s": "box", "size": Vector3(0.66, 0.03, 0.02), "pos": Vector3(-0.1, 1.55, 0.415), "color": METAL},
		{"s": "box", "size": Vector3(0.66, 0.03, 0.02), "pos": Vector3(-0.1, 1.2, 0.415), "color": METAL},
		{"s": "box", "size": Vector3(0.66, 0.03, 0.02), "pos": Vector3(-0.1, 0.85, 0.415), "color": METAL},
		{"s": "cyl", "size": Vector3(0.08, 0.12, 0.08), "pos": Vector3(-0.3, 1.62, 0.405), "color": Color(0.9, 0.3, 0.2)},
		{"s": "cyl", "size": Vector3(0.08, 0.12, 0.08), "pos": Vector3(-0.1, 1.62, 0.405), "color": Color(0.3, 0.7, 0.9)},
		{"s": "cyl", "size": Vector3(0.08, 0.12, 0.08), "pos": Vector3(0.1, 1.62, 0.405), "color": Color(0.9, 0.8, 0.3)},
		{"s": "box", "size": Vector3(0.16, 0.3, 0.03), "pos": Vector3(0.38, 0.75, 0.4), "color": Color(0.2, 0.2, 0.2)},
		{"s": "box", "size": Vector3(0.6, 0.14, 0.05), "pos": Vector3(-0.1, 0.32, 0.38), "color": DARK},
	]},
	# --- added in 0.9 (office quality pass) ---
	{"name": "Coffee Table", "shape": "box", "size": Vector3(1.1, 0.5, 0.65), "color": Color(0.52, 0.37, 0.24), "parts": [
		{"s": "box", "size": Vector3(1.1, 0.06, 0.65), "pos": Vector3(0, 0.42, 0), "color": Color(0.52, 0.37, 0.24)},
		{"s": "box", "size": Vector3(0.94, 0.04, 0.5), "pos": Vector3(0, 0.18, 0), "color": Color(0.42, 0.29, 0.19)},
		{"s": "box", "size": Vector3(0.06, 0.4, 0.06), "pos": Vector3(-0.49, 0.2, -0.27), "color": DARK},
		{"s": "box", "size": Vector3(0.06, 0.4, 0.06), "pos": Vector3(0.49, 0.2, -0.27), "color": DARK},
		{"s": "box", "size": Vector3(0.06, 0.4, 0.06), "pos": Vector3(-0.49, 0.2, 0.27), "color": DARK},
		{"s": "box", "size": Vector3(0.06, 0.4, 0.06), "pos": Vector3(0.49, 0.2, 0.27), "color": DARK},
		{"s": "box", "size": Vector3(0.34, 0.03, 0.24), "pos": Vector3(-0.18, 0.465, 0.05), "color": Color(0.72, 0.24, 0.22)},
		{"s": "box", "size": Vector3(0.28, 0.025, 0.2), "pos": Vector3(-0.16, 0.49, 0.05), "rot": Vector3(0, 14, 0), "color": Color(0.87, 0.84, 0.72)},
		{"s": "cyl", "size": Vector3(0.16, 0.06, 0.16), "pos": Vector3(0.3, 0.45, -0.12), "color": Color(0.2, 0.45, 0.55)},
	]},
	{"name": "Copier", "model_rot": Vector3(0, 180, 0), "shape": "box", "size": Vector3(1.0, 1.05, 0.72), "color": Color(0.8, 0.82, 0.84), "parts": [
		{"s": "box", "size": Vector3(0.9, 0.08, 0.62), "pos": Vector3(0, 0.04, 0), "color": DARK},
		{"s": "box", "size": Vector3(1.0, 0.72, 0.68), "pos": Vector3(0, 0.44, 0), "color": Color(0.8, 0.82, 0.84)},
		{"s": "box", "size": Vector3(0.72, 0.24, 0.02), "pos": Vector3(0, 0.28, 0.35), "color": Color(0.86, 0.88, 0.89)},
		{"s": "box", "size": Vector3(0.18, 0.03, 0.03), "pos": Vector3(0, 0.28, 0.365), "color": DARK},
		{"s": "box", "size": Vector3(0.96, 0.12, 0.66), "pos": Vector3(0, 0.86, 0), "color": Color(0.32, 0.35, 0.38)},
		{"s": "box", "size": Vector3(0.8, 0.08, 0.5), "pos": Vector3(0, 0.96, -0.02), "color": Color(0.86, 0.88, 0.89)},
		{"s": "box", "size": Vector3(0.6, 0.06, 0.28), "pos": Vector3(0, 0.76, 0.24), "color": Color(0.28, 0.3, 0.33)},
		{"s": "box", "size": Vector3(0.4, 0.02, 0.22), "pos": Vector3(0, 0.795, 0.25), "color": WHITE},
		{"s": "box", "size": Vector3(0.35, 0.18, 0.02), "pos": Vector3(0.27, 0.9, 0.35), "color": DARK},
		{"s": "box", "size": Vector3(0.12, 0.08, 0.01), "pos": Vector3(0.27, 0.91, 0.362), "color": Color(0.25, 0.9, 0.5), "emit": true},
		{"s": "box", "size": Vector3(0.02, 0.3, 0.38), "pos": Vector3(-0.49, 0.5, 0), "color": Color(0.6, 0.62, 0.64)},
	]},
	{"name": "Flipchart", "model_rot": Vector3(0, 180, 0), "shape": "box", "size": Vector3(0.85, 1.9, 0.7), "color": WHITE, "parts": [
		{"s": "box", "size": Vector3(0.05, 1.7, 0.05), "pos": Vector3(-0.32, 0.85, 0.18), "color": METAL},
		{"s": "box", "size": Vector3(0.05, 1.7, 0.05), "pos": Vector3(0.32, 0.85, 0.18), "color": METAL},
		{"s": "box", "size": Vector3(0.05, 1.5, 0.05), "pos": Vector3(0, 0.75, -0.28), "color": METAL},
		{"s": "box", "size": Vector3(0.85, 1.12, 0.04), "pos": Vector3(0, 1.33, 0.02), "color": Color(0.35, 0.37, 0.4)},
		{"s": "box", "size": Vector3(0.78, 1.0, 0.04), "pos": Vector3(0, 1.33, 0.045), "color": Color(0.93, 0.94, 0.91)},
		{"s": "box", "size": Vector3(0.7, 0.9, 0.008), "pos": Vector3(0, 1.33, 0.07), "color": WHITE},
		{"s": "box", "size": Vector3(0.12, 0.12, 0.005), "pos": Vector3(-0.18, 1.5, 0.078), "color": Color(0.95, 0.75, 0.2)},
		{"s": "box", "size": Vector3(0.14, 0.1, 0.005), "pos": Vector3(0.18, 1.18, 0.078), "color": Color(0.85, 0.3, 0.25)},
		{"s": "box", "size": Vector3(0.1, 0.14, 0.005), "pos": Vector3(0.01, 1.46, 0.078), "color": Color(0.25, 0.55, 0.85)},
		{"s": "box", "size": Vector3(0.8, 0.05, 0.14), "pos": Vector3(0, 0.8, 0.08), "color": DARK},
		{"s": "box", "size": Vector3(0.13, 0.03, 0.03), "pos": Vector3(-0.2, 0.84, 0.08), "color": Color(0.85, 0.2, 0.18)},
		{"s": "box", "size": Vector3(0.13, 0.03, 0.03), "pos": Vector3(0, 0.84, 0.08), "color": Color(0.2, 0.5, 0.85)},
		{"s": "box", "size": Vector3(0.3, 0.1, 0.08), "pos": Vector3(0, 1.86, 0.02), "color": DARK},
	]},
	{"name": "Archive Box", "shape": "box", "size": Vector3(0.5, 0.38, 0.4), "color": Color(0.72, 0.62, 0.44), "parts": [
		{"s": "box", "size": Vector3(0.5, 0.32, 0.4), "pos": Vector3(0, 0.16, 0), "color": Color(0.72, 0.62, 0.44)},
		{"s": "box", "size": Vector3(0.52, 0.055, 0.42), "pos": Vector3(0, 0.3475, 0), "color": Color(0.64, 0.54, 0.38)},
		{"s": "box", "size": Vector3(0.24, 0.12, 0.01), "pos": Vector3(0, 0.19, 0.203), "color": Color(0.92, 0.9, 0.81)},
		{"s": "box", "size": Vector3(0.16, 0.015, 0.005), "pos": Vector3(0, 0.215, 0.21), "color": Color(0.35, 0.33, 0.29)},
		{"s": "box", "size": Vector3(0.14, 0.035, 0.01), "pos": Vector3(0, 0.3, 0.203), "color": Color(0.3, 0.25, 0.2)},
		{"s": "box", "size": Vector3(0.02, 0.12, 0.12), "pos": Vector3(0.245, 0.2, 0), "color": Color(0.75, 0.25, 0.2)},
	]},
	# --- added in 1.0 (playground quality pass) ---
	{"name": "Park Grill", "shape": "box", "size": Vector3(1.0, 0.95, 0.6), "color": Color(0.22, 0.23, 0.25), "parts": [
		{"s": "box", "size": Vector3(0.06, 0.52, 0.06), "pos": Vector3(-0.32, 0.26, -0.2), "color": DARK},
		{"s": "box", "size": Vector3(0.06, 0.52, 0.06), "pos": Vector3(0.32, 0.26, -0.2), "color": DARK},
		{"s": "box", "size": Vector3(0.06, 0.52, 0.06), "pos": Vector3(-0.32, 0.26, 0.2), "color": DARK},
		{"s": "box", "size": Vector3(0.06, 0.52, 0.06), "pos": Vector3(0.32, 0.26, 0.2), "color": DARK},
		{"s": "box", "size": Vector3(0.82, 0.3, 0.5), "pos": Vector3(0, 0.65, 0), "color": Color(0.24, 0.25, 0.27)},
		{"s": "box", "size": Vector3(0.86, 0.12, 0.54), "pos": Vector3(0, 0.85, 0), "color": Color(0.32, 0.33, 0.35)},
		{"s": "box", "size": Vector3(0.62, 0.02, 0.34), "pos": Vector3(0, 0.8, 0.02), "color": DARK},
		{"s": "cyl", "size": Vector3(0.04, 0.4, 0.04), "pos": Vector3(0, 0.92, 0.17), "rot": Vector3(0, 0, 90), "color": METAL},
		{"s": "box", "size": Vector3(0.24, 0.03, 0.38), "pos": Vector3(-0.36, 0.78, 0), "color": METAL},
		{"s": "box", "size": Vector3(0.42, 0.03, 0.04), "pos": Vector3(0, 0.5, 0.29), "color": Color(0.65, 0.2, 0.15)},
	]},
	{"name": "Picnic Basket", "shape": "box", "size": Vector3(0.6, 0.42, 0.45), "color": Color(0.66, 0.48, 0.26), "parts": [
		{"s": "box", "size": Vector3(0.55, 0.24, 0.4), "pos": Vector3(0, 0.12, 0), "color": Color(0.66, 0.48, 0.26)},
		{"s": "box", "size": Vector3(0.57, 0.035, 0.42), "pos": Vector3(0, 0.07, 0), "color": Color(0.76, 0.58, 0.34)},
		{"s": "box", "size": Vector3(0.57, 0.035, 0.42), "pos": Vector3(0, 0.18, 0), "color": Color(0.76, 0.58, 0.34)},
		{"s": "box", "size": Vector3(0.58, 0.06, 0.43), "pos": Vector3(0, 0.27, 0), "color": Color(0.58, 0.41, 0.21)},
		{"s": "box", "size": Vector3(0.18, 0.02, 0.18), "pos": Vector3(0.05, 0.31, 0.05), "color": Color(0.88, 0.84, 0.72)},
		{"s": "box", "size": Vector3(0.03, 0.1, 0.03), "pos": Vector3(-0.19, 0.33, 0), "color": Color(0.5, 0.35, 0.18)},
		{"s": "box", "size": Vector3(0.03, 0.1, 0.03), "pos": Vector3(0.19, 0.33, 0), "color": Color(0.5, 0.35, 0.18)},
		{"s": "box", "size": Vector3(0.44, 0.035, 0.035), "pos": Vector3(0, 0.385, 0), "color": Color(0.5, 0.35, 0.18)},
	]},
	{"name": "Planter Box", "shape": "box", "size": Vector3(1.4, 0.9, 0.62), "color": Color(0.48, 0.33, 0.19), "parts": [
		{"s": "box", "size": Vector3(1.36, 0.5, 0.58), "pos": Vector3(0, 0.25, 0), "color": Color(0.48, 0.33, 0.19)},
		{"s": "box", "size": Vector3(1.4, 0.06, 0.62), "pos": Vector3(0, 0.53, 0), "color": Color(0.58, 0.42, 0.25)},
		{"s": "box", "size": Vector3(1.24, 0.04, 0.46), "pos": Vector3(0, 0.555, 0), "color": Color(0.24, 0.18, 0.12)},
		{"s": "box", "size": Vector3(0.2, 0.03, 0.3), "pos": Vector3(-0.4, 0.36, 0), "color": Color(0.4, 0.28, 0.16)},
		{"s": "box", "size": Vector3(0.2, 0.03, 0.3), "pos": Vector3(0.4, 0.36, 0), "color": Color(0.4, 0.28, 0.16)},
		{"s": "box", "size": Vector3(0.03, 0.22, 0.03), "pos": Vector3(-0.46, 0.67, -0.1), "color": Color(0.25, 0.45, 0.2)},
		{"s": "box", "size": Vector3(0.03, 0.2, 0.03), "pos": Vector3(-0.16, 0.66, 0.12), "color": Color(0.25, 0.45, 0.2)},
		{"s": "box", "size": Vector3(0.03, 0.24, 0.03), "pos": Vector3(0.18, 0.68, -0.08), "color": Color(0.25, 0.45, 0.2)},
		{"s": "box", "size": Vector3(0.03, 0.18, 0.03), "pos": Vector3(0.47, 0.65, 0.1), "color": Color(0.25, 0.45, 0.2)},
		{"s": "sphere", "size": Vector3(0.16, 0.16, 0.16), "pos": Vector3(-0.46, 0.8, -0.1), "color": Color(0.9, 0.25, 0.3)},
		{"s": "sphere", "size": Vector3(0.15, 0.15, 0.15), "pos": Vector3(-0.16, 0.78, 0.12), "color": Color(0.95, 0.8, 0.2)},
		{"s": "sphere", "size": Vector3(0.16, 0.16, 0.16), "pos": Vector3(0.18, 0.81, -0.08), "color": Color(0.75, 0.35, 0.85)},
		{"s": "sphere", "size": Vector3(0.14, 0.14, 0.14), "pos": Vector3(0.47, 0.75, 0.1), "color": Color(0.95, 0.5, 0.55)},
	]},
	{"name": "Bird Bath", "shape": "cyl", "size": Vector3(0.9, 1.05, 0.9), "color": Color(0.62, 0.63, 0.6), "parts": [
		{"s": "cyl", "size": Vector3(0.7, 0.1, 0.7), "pos": Vector3(0, 0.05, 0), "color": Color(0.5, 0.51, 0.48)},
		{"s": "frustum", "size": Vector3(0.34, 0.7, 0.24), "pos": Vector3(0, 0.45, 0), "color": Color(0.62, 0.63, 0.6)},
		{"s": "frustum", "size": Vector3(0.5, 0.18, 0.9), "pos": Vector3(0, 0.86, 0), "color": Color(0.68, 0.69, 0.66)},
		{"s": "cyl", "size": Vector3(0.9, 0.04, 0.9), "pos": Vector3(0, 0.96, 0), "color": Color(0.58, 0.59, 0.56)},
		{"s": "cyl", "size": Vector3(0.74, 0.02, 0.74), "pos": Vector3(0, 0.98, 0), "color": Color(0.35, 0.6, 0.75)},
		{"s": "sphere", "size": Vector3(0.12, 0.1, 0.12), "pos": Vector3(0.3, 0.98, 0.18), "color": Color(0.82, 0.72, 0.5)},
	]},
	{"name": "Garden Gnome", "model_rot": Vector3(0, 180, 0), "shape": "box", "size": Vector3(0.46, 0.95, 0.42), "color": Color(0.75, 0.2, 0.18), "parts": [
		{"s": "box", "size": Vector3(0.3, 0.08, 0.24), "pos": Vector3(0, 0.04, 0.02), "color": Color(0.22, 0.16, 0.12)},
		{"s": "frustum", "size": Vector3(0.34, 0.32, 0.22), "pos": Vector3(0, 0.28, 0), "color": Color(0.25, 0.4, 0.62)},
		{"s": "box", "size": Vector3(0.08, 0.2, 0.08), "pos": Vector3(-0.18, 0.42, 0.02), "color": Color(0.25, 0.4, 0.62)},
		{"s": "box", "size": Vector3(0.08, 0.2, 0.08), "pos": Vector3(0.18, 0.42, 0.02), "color": Color(0.25, 0.4, 0.62)},
		{"s": "sphere", "size": Vector3(0.24, 0.24, 0.24), "pos": Vector3(0, 0.56, 0.02), "color": Color(0.84, 0.66, 0.52)},
		{"s": "box", "size": Vector3(0.22, 0.16, 0.06), "pos": Vector3(0, 0.48, 0.14), "color": Color(0.92, 0.9, 0.86)},
		{"s": "sphere", "size": Vector3(0.06, 0.06, 0.06), "pos": Vector3(0, 0.57, 0.16), "color": Color(0.9, 0.6, 0.5)},
		{"s": "frustum", "size": Vector3(0.3, 0.28, 0.02), "pos": Vector3(0, 0.78, 0), "color": Color(0.75, 0.2, 0.18)},
		{"s": "box", "size": Vector3(0.04, 0.14, 0.04), "pos": Vector3(0.12, 0.42, 0.1), "color": Color(0.55, 0.42, 0.28)},
	]},
	{"name": "Flower Pot", "shape": "cyl", "size": Vector3(0.45, 0.65, 0.45), "color": Color(0.65, 0.36, 0.22), "parts": [
		{"s": "frustum", "size": Vector3(0.3, 0.34, 0.42), "pos": Vector3(0, 0.17, 0), "color": Color(0.65, 0.36, 0.22)},
		{"s": "cyl", "size": Vector3(0.45, 0.05, 0.45), "pos": Vector3(0, 0.36, 0), "color": Color(0.58, 0.31, 0.19)},
		{"s": "cyl", "size": Vector3(0.36, 0.02, 0.36), "pos": Vector3(0, 0.39, 0), "color": Color(0.24, 0.18, 0.12)},
		{"s": "box", "size": Vector3(0.03, 0.18, 0.03), "pos": Vector3(-0.08, 0.47, 0), "color": Color(0.25, 0.45, 0.2)},
		{"s": "box", "size": Vector3(0.03, 0.15, 0.03), "pos": Vector3(0.08, 0.45, 0.02), "color": Color(0.25, 0.45, 0.2)},
		{"s": "box", "size": Vector3(0.03, 0.12, 0.03), "pos": Vector3(0, 0.43, -0.08), "color": Color(0.25, 0.45, 0.2)},
		{"s": "sphere", "size": Vector3(0.14, 0.14, 0.14), "pos": Vector3(-0.08, 0.58, 0), "color": Color(0.9, 0.3, 0.35)},
		{"s": "sphere", "size": Vector3(0.13, 0.13, 0.13), "pos": Vector3(0.08, 0.55, 0.02), "color": Color(0.95, 0.8, 0.25)},
		{"s": "sphere", "size": Vector3(0.12, 0.12, 0.12), "pos": Vector3(0, 0.52, -0.08), "color": Color(0.75, 0.4, 0.85)},
	]},
	{"name": "Dumpster", "shape": "box", "size": Vector3(2.0, 1.4, 1.1), "color": Color(0.2, 0.36, 0.27), "parts": [
		{"s": "box", "size": Vector3(1.9, 1.0, 1.0), "pos": Vector3(0, 0.65, 0), "color": Color(0.2, 0.36, 0.27)},
		{"s": "box", "size": Vector3(1.98, 0.12, 1.06), "pos": Vector3(0, 1.22, -0.01), "color": Color(0.16, 0.3, 0.22)},
		{"s": "box", "size": Vector3(0.9, 0.06, 0.5), "pos": Vector3(-0.2, 1.29, 0), "color": Color(0.35, 0.52, 0.4)},
		{"s": "box", "size": Vector3(0.9, 0.4, 0.02), "pos": Vector3(-0.3, 0.55, 0.51), "color": Color(0.16, 0.3, 0.22)},
		{"s": "box", "size": Vector3(1.2, 0.05, 0.03), "pos": Vector3(-0.2, 0.78, 0.515), "color": Color(0.5, 0.52, 0.5)},
		{"s": "cyl", "size": Vector3(0.16, 0.08, 0.16), "pos": Vector3(-0.7, 0.08, 0.45), "rot": Vector3(0, 0, 90), "color": DARK},
		{"s": "cyl", "size": Vector3(0.16, 0.08, 0.16), "pos": Vector3(0.7, 0.08, 0.45), "rot": Vector3(0, 0, 90), "color": DARK},
		{"s": "cyl", "size": Vector3(0.16, 0.08, 0.16), "pos": Vector3(-0.7, 0.08, -0.45), "rot": Vector3(0, 0, 90), "color": DARK},
		{"s": "cyl", "size": Vector3(0.16, 0.08, 0.16), "pos": Vector3(0.7, 0.08, -0.45), "rot": Vector3(0, 0, 90), "color": DARK},
		{"s": "box", "size": Vector3(0.06, 0.3, 0.06), "pos": Vector3(-0.96, 0.7, 0.4), "color": Color(0.5, 0.52, 0.5)},
		{"s": "box", "size": Vector3(0.06, 0.3, 0.06), "pos": Vector3(-0.96, 0.7, -0.4), "color": Color(0.5, 0.52, 0.5)},
	]},
	{"name": "Spring Rider", "shape": "box", "size": Vector3(0.8, 1.0, 1.0), "color": Color(0.85, 0.45, 0.15), "parts": [
		{"s": "box", "size": Vector3(0.6, 0.08, 0.7), "pos": Vector3(0, 0.04, 0), "color": DARK},
		{"s": "cyl", "size": Vector3(0.16, 0.32, 0.16), "pos": Vector3(0, 0.26, 0), "color": METAL},
		{"s": "box", "size": Vector3(0.5, 0.3, 0.7), "pos": Vector3(0, 0.56, 0), "color": Color(0.85, 0.45, 0.15)},
		{"s": "sphere", "size": Vector3(0.26, 0.26, 0.26), "pos": Vector3(0, 0.78, 0.3), "color": Color(0.9, 0.5, 0.18)},
		{"s": "box", "size": Vector3(0.3, 0.06, 0.3), "pos": Vector3(0, 0.73, -0.16), "color": Color(0.25, 0.3, 0.4)},
		{"s": "cyl", "size": Vector3(0.04, 0.5, 0.04), "pos": Vector3(0, 0.84, 0.1), "rot": Vector3(0, 0, 90), "color": METAL},
		{"s": "box", "size": Vector3(0.12, 0.1, 0.06), "pos": Vector3(0, 0.88, 0.4), "color": DARK},
		{"s": "box", "size": Vector3(0.12, 0.1, 0.06), "pos": Vector3(0, 0.88, 0.2), "color": DARK},
	]},
	{"name": "Sand Pail", "shape": "cyl", "size": Vector3(0.4, 0.45, 0.4), "color": Color(0.85, 0.25, 0.25), "parts": [
		{"s": "frustum", "size": Vector3(0.26, 0.32, 0.38), "pos": Vector3(0, 0.16, 0), "color": Color(0.85, 0.25, 0.25)},
		{"s": "cyl", "size": Vector3(0.4, 0.04, 0.4), "pos": Vector3(0, 0.34, 0), "color": Color(0.92, 0.35, 0.32)},
		{"s": "cyl", "size": Vector3(0.3, 0.02, 0.3), "pos": Vector3(0, 0.35, 0), "color": Color(0.8, 0.7, 0.45)},
		{"s": "box", "size": Vector3(0.03, 0.06, 0.03), "pos": Vector3(-0.17, 0.38, 0), "color": METAL},
		{"s": "box", "size": Vector3(0.03, 0.06, 0.03), "pos": Vector3(0.17, 0.38, 0), "color": METAL},
		{"s": "box", "size": Vector3(0.36, 0.03, 0.03), "pos": Vector3(0, 0.415, 0), "color": METAL},
	]},
	{"name": "Cooler", "shape": "box", "size": Vector3(0.76, 0.5, 0.52), "color": Color(0.2, 0.38, 0.65), "parts": [
		{"s": "box", "size": Vector3(0.7, 0.3, 0.46), "pos": Vector3(0, 0.17, 0), "color": Color(0.2, 0.38, 0.65)},
		{"s": "box", "size": Vector3(0.74, 0.1, 0.5), "pos": Vector3(0, 0.37, 0), "color": Color(0.9, 0.9, 0.88)},
		{"s": "box", "size": Vector3(0.3, 0.04, 0.05), "pos": Vector3(0, 0.45, 0), "color": Color(0.25, 0.27, 0.3)},
		{"s": "box", "size": Vector3(0.08, 0.05, 0.02), "pos": Vector3(0, 0.3, 0.24), "color": Color(0.85, 0.85, 0.82)},
		{"s": "box", "size": Vector3(0.52, 0.02, 0.26), "pos": Vector3(0, 0.32, -0.06), "color": Color(0.16, 0.3, 0.52)},
	]},
	{"name": "Park Lamp", "shape": "cyl", "size": Vector3(0.54, 2.9, 0.54), "color": Color(0.22, 0.3, 0.25), "parts": [
		{"s": "cyl", "size": Vector3(0.42, 0.12, 0.42), "pos": Vector3(0, 0.06, 0), "color": Color(0.15, 0.17, 0.16)},
		{"s": "cyl", "size": Vector3(0.09, 2.4, 0.09), "pos": Vector3(0, 1.32, 0), "color": Color(0.22, 0.3, 0.25)},
		{"s": "frustum", "size": Vector3(0.28, 0.18, 0.5), "pos": Vector3(0, 2.54, 0), "color": Color(0.16, 0.22, 0.18)},
		{"s": "sphere", "size": Vector3(0.3, 0.36, 0.3), "pos": Vector3(0, 2.65, 0), "color": Color(1.0, 0.9, 0.6), "emit": true},
		{"s": "frustum", "size": Vector3(0.52, 0.08, 0.2), "pos": Vector3(0, 2.83, 0), "color": Color(0.16, 0.22, 0.18)},
	]},
	{"name": "Wheelbarrow", "shape": "box", "size": Vector3(1.3, 0.8, 0.65), "color": Color(0.25, 0.45, 0.28), "parts": [
		{"s": "frustum", "size": Vector3(0.55, 0.28, 0.82), "pos": Vector3(0, 0.55, 0), "color": Color(0.25, 0.45, 0.28)},
		{"s": "box", "size": Vector3(0.82, 0.04, 0.57), "pos": Vector3(0, 0.7, 0), "color": Color(0.3, 0.52, 0.32)},
		{"s": "cyl", "size": Vector3(0.38, 0.1, 0.38), "pos": Vector3(-0.55, 0.19, 0), "rot": Vector3(0, 0, 90), "color": DARK},
		{"s": "box", "size": Vector3(0.62, 0.04, 0.04), "pos": Vector3(-0.2, 0.3, 0.18), "color": METAL},
		{"s": "box", "size": Vector3(0.62, 0.04, 0.04), "pos": Vector3(-0.2, 0.3, -0.18), "color": METAL},
		{"s": "box", "size": Vector3(0.6, 0.04, 0.04), "pos": Vector3(0.35, 0.72, 0.18), "color": Color(0.55, 0.4, 0.24)},
		{"s": "box", "size": Vector3(0.6, 0.04, 0.04), "pos": Vector3(0.35, 0.72, -0.18), "color": Color(0.55, 0.4, 0.24)},
		{"s": "box", "size": Vector3(0.05, 0.4, 0.05), "pos": Vector3(0.5, 0.2, 0.18), "color": METAL},
		{"s": "box", "size": Vector3(0.05, 0.4, 0.05), "pos": Vector3(0.5, 0.2, -0.18), "color": METAL},
	]},
	{"name": "Rubber Duck", "shape": "box", "size": Vector3(0.45, 0.45, 0.7), "color": Color(0.95, 0.8, 0.2), "parts": [
		{"s": "sphere", "size": Vector3(0.4, 0.3, 0.42), "pos": Vector3(0, 0.15, 0), "color": Color(0.95, 0.8, 0.2)},
		{"s": "sphere", "size": Vector3(0.24, 0.24, 0.24), "pos": Vector3(0, 0.3, 0.12), "color": Color(0.95, 0.8, 0.2)},
		{"s": "box", "size": Vector3(0.1, 0.05, 0.12), "pos": Vector3(0, 0.29, 0.27), "color": Color(0.95, 0.45, 0.1)},
		{"s": "frustum", "size": Vector3(0.12, 0.12, 0.03), "pos": Vector3(0, 0.2, -0.2), "rot": Vector3(40, 0, 0), "color": Color(0.9, 0.75, 0.18)},
		{"s": "sphere", "size": Vector3(0.03, 0.03, 0.03), "pos": Vector3(-0.07, 0.33, 0.22), "color": DARK},
		{"s": "sphere", "size": Vector3(0.03, 0.03, 0.03), "pos": Vector3(0.07, 0.33, 0.22), "color": DARK},
	]},
	# --- added in 1.1 (school quality pass) ---
	{"name": "School Chair", "shape": "box", "size": Vector3(0.48, 0.9, 0.5), "color": Color(0.28, 0.5, 0.72), "parts": [
		{"s": "box", "size": Vector3(0.44, 0.06, 0.42), "pos": Vector3(0, 0.44, 0), "color": Color(0.28, 0.5, 0.72)},
		{"s": "box", "size": Vector3(0.42, 0.34, 0.05), "pos": Vector3(0, 0.71, -0.2), "color": Color(0.28, 0.5, 0.72)},
		{"s": "box", "size": Vector3(0.035, 0.42, 0.035), "pos": Vector3(-0.18, 0.21, -0.17), "color": METAL},
		{"s": "box", "size": Vector3(0.035, 0.42, 0.035), "pos": Vector3(0.18, 0.21, -0.17), "color": METAL},
		{"s": "box", "size": Vector3(0.035, 0.42, 0.035), "pos": Vector3(-0.18, 0.21, 0.17), "color": METAL},
		{"s": "box", "size": Vector3(0.035, 0.42, 0.035), "pos": Vector3(0.18, 0.21, 0.17), "color": METAL},
		{"s": "box", "size": Vector3(0.4, 0.035, 0.035), "pos": Vector3(0, 0.17, 0.17), "color": METAL},
		{"s": "box", "size": Vector3(0.4, 0.035, 0.035), "pos": Vector3(0, 0.36, -0.17), "color": METAL},
	]},
	{"name": "Textbook Stack", "shape": "box", "size": Vector3(0.4, 0.26, 0.32), "color": Color(0.72, 0.25, 0.22), "parts": [
		{"s": "box", "size": Vector3(0.38, 0.05, 0.3), "pos": Vector3(0, 0.025, 0), "color": Color(0.2, 0.4, 0.68)},
		{"s": "box", "size": Vector3(0.36, 0.05, 0.28), "pos": Vector3(0.01, 0.075, 0.01), "rot": Vector3(0, 8, 0), "color": Color(0.72, 0.25, 0.22)},
		{"s": "box", "size": Vector3(0.34, 0.05, 0.27), "pos": Vector3(-0.01, 0.125, -0.01), "rot": Vector3(0, -6, 0), "color": Color(0.86, 0.72, 0.24)},
		{"s": "box", "size": Vector3(0.32, 0.05, 0.26), "pos": Vector3(0.01, 0.175, 0.01), "rot": Vector3(0, 4, 0), "color": Color(0.25, 0.55, 0.3)},
		{"s": "box", "size": Vector3(0.3, 0.045, 0.24), "pos": Vector3(-0.01, 0.22, 0), "rot": Vector3(0, -3, 0), "color": Color(0.55, 0.32, 0.62)},
		{"s": "box", "size": Vector3(0.27, 0.02, 0.22), "pos": Vector3(-0.01, 0.235, 0), "rot": Vector3(0, -3, 0), "color": Color(0.93, 0.92, 0.86)},
		{"s": "box", "size": Vector3(0.03, 0.012, 0.17), "pos": Vector3(0.1, 0.253, 0.02), "rot": Vector3(0, 12, 0), "color": Color(0.95, 0.75, 0.2)},
	]},
	{"name": "Pencil Cup", "shape": "box", "size": Vector3(0.16, 0.24, 0.16), "color": Color(0.2, 0.45, 0.7), "parts": [
		{"s": "cyl", "size": Vector3(0.14, 0.17, 0.14), "pos": Vector3(0, 0.085, 0), "color": Color(0.2, 0.45, 0.7)},
		{"s": "cyl", "size": Vector3(0.15, 0.02, 0.15), "pos": Vector3(0, 0.17, 0), "color": Color(0.16, 0.36, 0.58)},
		{"s": "box", "size": Vector3(0.02, 0.18, 0.02), "pos": Vector3(-0.03, 0.19, 0.02), "rot": Vector3(8, 0, -9), "color": Color(0.92, 0.75, 0.18)},
		{"s": "box", "size": Vector3(0.02, 0.16, 0.02), "pos": Vector3(0.03, 0.18, -0.02), "rot": Vector3(-7, 0, 10), "color": Color(0.3, 0.55, 0.3)},
		{"s": "box", "size": Vector3(0.02, 0.15, 0.02), "pos": Vector3(0.01, 0.17, 0.04), "rot": Vector3(10, 0, 2), "color": Color(0.85, 0.32, 0.25)},
	]},
	{"name": "Book Bag", "shape": "box", "size": Vector3(0.44, 0.56, 0.32), "color": Color(0.58, 0.2, 0.2), "parts": [
		{"s": "box", "size": Vector3(0.4, 0.42, 0.28), "pos": Vector3(0, 0.24, 0), "color": Color(0.58, 0.2, 0.2)},
		{"s": "box", "size": Vector3(0.38, 0.12, 0.3), "pos": Vector3(0, 0.47, -0.01), "color": Color(0.5, 0.16, 0.16)},
		{"s": "box", "size": Vector3(0.32, 0.16, 0.02), "pos": Vector3(0, 0.3, 0.15), "color": Color(0.68, 0.28, 0.26)},
		{"s": "box", "size": Vector3(0.22, 0.025, 0.02), "pos": Vector3(0, 0.24, 0.16), "color": Color(0.9, 0.82, 0.6)},
		{"s": "box", "size": Vector3(0.05, 0.34, 0.03), "pos": Vector3(-0.14, 0.3, -0.16), "color": Color(0.32, 0.16, 0.14)},
		{"s": "box", "size": Vector3(0.05, 0.34, 0.03), "pos": Vector3(0.14, 0.3, -0.16), "color": Color(0.32, 0.16, 0.14)},
		{"s": "box", "size": Vector3(0.3, 0.04, 0.12), "pos": Vector3(0, 0.54, 0), "color": Color(0.32, 0.16, 0.14)},
	]},
	{"name": "Trophy Cabinet", "model_rot": Vector3(0, 180, 0), "shape": "box", "size": Vector3(1.3, 1.9, 0.48), "color": Color(0.4, 0.26, 0.16), "parts": [
		{"s": "box", "size": Vector3(1.3, 0.12, 0.48), "pos": Vector3(0, 0.06, 0), "color": Color(0.3, 0.19, 0.12)},
		{"s": "box", "size": Vector3(1.14, 1.68, 0.04), "pos": Vector3(0, 0.98, -0.2), "color": Color(0.42, 0.28, 0.17)},
		{"s": "box", "size": Vector3(0.08, 1.68, 0.44), "pos": Vector3(-0.61, 0.98, 0), "color": Color(0.36, 0.23, 0.14)},
		{"s": "box", "size": Vector3(0.08, 1.68, 0.44), "pos": Vector3(0.61, 0.98, 0), "color": Color(0.36, 0.23, 0.14)},
		{"s": "box", "size": Vector3(1.34, 0.08, 0.48), "pos": Vector3(0, 1.86, 0), "color": Color(0.3, 0.19, 0.12)},
		{"s": "box", "size": Vector3(1.14, 0.035, 0.38), "pos": Vector3(0, 0.5, 0.01), "color": Color(0.46, 0.31, 0.19)},
		{"s": "box", "size": Vector3(1.14, 0.035, 0.38), "pos": Vector3(0, 0.95, 0.01), "color": Color(0.46, 0.31, 0.19)},
		{"s": "box", "size": Vector3(1.14, 0.035, 0.38), "pos": Vector3(0, 1.4, 0.01), "color": Color(0.46, 0.31, 0.19)},
		{"s": "box", "size": Vector3(0.02, 1.6, 0.36), "pos": Vector3(-0.55, 0.98, 0.02), "color": Color(0.62, 0.78, 0.82)},
		{"s": "box", "size": Vector3(0.02, 1.6, 0.36), "pos": Vector3(0.55, 0.98, 0.02), "color": Color(0.62, 0.78, 0.82)},
		{"s": "box", "size": Vector3(0.18, 0.035, 0.18), "pos": Vector3(-0.36, 0.533, 0.04), "color": Color(0.86, 0.7, 0.24)},
		{"s": "cyl", "size": Vector3(0.05, 0.07, 0.05), "pos": Vector3(-0.36, 0.586, 0.04), "color": Color(0.86, 0.7, 0.24)},
		{"s": "frustum", "size": Vector3(0.1, 0.16, 0.24), "pos": Vector3(-0.36, 0.7, 0.04), "color": Color(0.86, 0.7, 0.24)},
		{"s": "box", "size": Vector3(0.18, 0.035, 0.18), "pos": Vector3(0.34, 0.983, 0.04), "color": Color(0.86, 0.7, 0.24)},
		{"s": "cyl", "size": Vector3(0.05, 0.07, 0.05), "pos": Vector3(0.34, 1.036, 0.04), "color": Color(0.86, 0.7, 0.24)},
		{"s": "frustum", "size": Vector3(0.1, 0.16, 0.24), "pos": Vector3(0.34, 1.15, 0.04), "color": Color(0.86, 0.7, 0.24)},
		{"s": "box", "size": Vector3(0.18, 0.035, 0.18), "pos": Vector3(-0.05, 1.433, 0.04), "color": Color(0.86, 0.7, 0.24)},
		{"s": "cyl", "size": Vector3(0.05, 0.07, 0.05), "pos": Vector3(-0.05, 1.486, 0.04), "color": Color(0.86, 0.7, 0.24)},
		{"s": "frustum", "size": Vector3(0.1, 0.16, 0.24), "pos": Vector3(-0.05, 1.6, 0.04), "color": Color(0.86, 0.7, 0.24)},
		{"s": "box", "size": Vector3(0.3, 0.2, 0.02), "pos": Vector3(0.3, 1.5, 0.2), "color": Color(0.27, 0.33, 0.4)},
		{"s": "box", "size": Vector3(0.22, 0.14, 0.005), "pos": Vector3(0.3, 1.5, 0.212), "color": Color(0.92, 0.9, 0.82)},
	]},
	{"name": "Gym Mat", "shape": "box", "size": Vector3(1.3, 0.55, 0.55), "color": Color(0.24, 0.45, 0.72), "parts": [
		{"s": "cyl", "size": Vector3(0.52, 1.22, 0.52), "pos": Vector3(0, 0.28, 0), "rot": Vector3(0, 0, 90), "color": Color(0.24, 0.45, 0.72), "mat": "fabric"},
		{"s": "cyl", "size": Vector3(0.4, 1.24, 0.4), "pos": Vector3(0, 0.28, 0), "rot": Vector3(0, 0, 90), "color": Color(0.32, 0.55, 0.8), "mat": "fabric"},
		{"s": "cyl", "size": Vector3(0.54, 0.06, 0.54), "pos": Vector3(-0.36, 0.28, 0), "rot": Vector3(0, 0, 90), "color": Color(0.75, 0.24, 0.2), "mat": "fabric"},
		{"s": "cyl", "size": Vector3(0.54, 0.06, 0.54), "pos": Vector3(0.36, 0.28, 0), "rot": Vector3(0, 0, 90), "color": Color(0.75, 0.24, 0.2), "mat": "fabric"},
		{"s": "box", "size": Vector3(0.1, 0.55, 0.2), "pos": Vector3(-0.36, 0.28, 0.19), "color": Color(0.2, 0.22, 0.26)},
		{"s": "box", "size": Vector3(0.1, 0.55, 0.2), "pos": Vector3(0.36, 0.28, 0.19), "color": Color(0.2, 0.22, 0.26)},
	]},
	{"name": "Hurdle", "shape": "box", "size": Vector3(0.9, 1.0, 0.45), "color": Color(0.88, 0.88, 0.84), "parts": [
		{"s": "box", "size": Vector3(0.06, 0.9, 0.06), "pos": Vector3(-0.42, 0.45, 0), "color": Color(0.82, 0.84, 0.8)},
		{"s": "box", "size": Vector3(0.06, 0.9, 0.06), "pos": Vector3(0.42, 0.45, 0), "color": Color(0.82, 0.84, 0.8)},
		{"s": "box", "size": Vector3(0.08, 0.05, 0.42), "pos": Vector3(-0.42, 0.025, 0), "color": Color(0.25, 0.27, 0.3)},
		{"s": "box", "size": Vector3(0.08, 0.05, 0.42), "pos": Vector3(0.42, 0.025, 0), "color": Color(0.25, 0.27, 0.3)},
		{"s": "box", "size": Vector3(0.86, 0.08, 0.06), "pos": Vector3(0, 0.88, 0), "color": Color(0.88, 0.88, 0.84)},
		{"s": "box", "size": Vector3(0.18, 0.085, 0.065), "pos": Vector3(-0.24, 0.88, 0), "color": Color(0.85, 0.22, 0.18)},
		{"s": "box", "size": Vector3(0.18, 0.085, 0.065), "pos": Vector3(0.24, 0.88, 0), "color": Color(0.85, 0.22, 0.18)},
		{"s": "box", "size": Vector3(0.4, 0.04, 0.3), "pos": Vector3(0, 0.4, 0), "color": Color(0.3, 0.32, 0.35)},
	]},
	{"name": "Water Fountain", "shape": "box", "size": Vector3(0.5, 1.05, 0.55), "color": Color(0.58, 0.62, 0.66), "parts": [
		{"s": "box", "size": Vector3(0.28, 0.72, 0.28), "pos": Vector3(0, 0.36, -0.04), "color": Color(0.55, 0.59, 0.63)},
		{"s": "box", "size": Vector3(0.5, 0.18, 0.5), "pos": Vector3(0, 0.82, 0.02), "color": Color(0.62, 0.66, 0.7)},
		{"s": "box", "size": Vector3(0.34, 0.03, 0.34), "pos": Vector3(0, 0.9, 0.03), "color": Color(0.45, 0.7, 0.9)},
		{"s": "box", "size": Vector3(0.05, 0.14, 0.05), "pos": Vector3(0, 0.97, -0.15), "color": METAL},
		{"s": "box", "size": Vector3(0.16, 0.03, 0.05), "pos": Vector3(0, 1.03, -0.1), "color": METAL},
		{"s": "box", "size": Vector3(0.06, 0.08, 0.03), "pos": Vector3(0, 0.97, -0.035), "color": Color(0.6, 0.85, 1.0)},
		{"s": "cyl", "size": Vector3(0.07, 0.04, 0.07), "pos": Vector3(0.2, 0.96, 0.15), "color": Color(0.3, 0.75, 0.9)},
		{"s": "box", "size": Vector3(0.2, 0.1, 0.02), "pos": Vector3(0, 0.55, 0.19), "color": Color(0.25, 0.32, 0.38)},
	]},
	{"name": "Art Easel", "model_rot": Vector3(0, 180, 0), "shape": "box", "size": Vector3(0.75, 1.7, 0.65), "color": Color(0.62, 0.46, 0.28), "parts": [
		{"s": "box", "size": Vector3(0.05, 1.55, 0.05), "pos": Vector3(-0.28, 0.78, 0.16), "color": Color(0.62, 0.46, 0.28)},
		{"s": "box", "size": Vector3(0.05, 1.55, 0.05), "pos": Vector3(0.28, 0.78, 0.16), "color": Color(0.62, 0.46, 0.28)},
		{"s": "box", "size": Vector3(0.05, 1.45, 0.05), "pos": Vector3(0, 0.73, -0.22), "color": Color(0.5, 0.37, 0.22)},
		{"s": "box", "size": Vector3(0.62, 0.86, 0.03), "pos": Vector3(0, 1.15, 0.08), "color": Color(0.93, 0.92, 0.86)},
		{"s": "box", "size": Vector3(0.57, 0.8, 0.02), "pos": Vector3(0, 1.15, 0.1), "color": Color(0.95, 0.94, 0.9)},
		{"s": "box", "size": Vector3(0.2, 0.18, 0.008), "pos": Vector3(-0.14, 1.28, 0.112), "color": Color(0.85, 0.32, 0.28)},
		{"s": "box", "size": Vector3(0.16, 0.22, 0.008), "pos": Vector3(0.12, 1.16, 0.112), "color": Color(0.3, 0.55, 0.8)},
		{"s": "box", "size": Vector3(0.24, 0.14, 0.008), "pos": Vector3(0.04, 0.92, 0.112), "color": Color(0.9, 0.75, 0.22)},
		{"s": "box", "size": Vector3(0.62, 0.04, 0.1), "pos": Vector3(0, 0.6, 0.18), "color": Color(0.5, 0.37, 0.22)},
		{"s": "cyl", "size": Vector3(0.07, 0.14, 0.07), "pos": Vector3(-0.2, 0.68, 0.19), "color": Color(0.25, 0.5, 0.75)},
		{"s": "cyl", "size": Vector3(0.07, 0.14, 0.07), "pos": Vector3(0.02, 0.68, 0.2), "color": Color(0.85, 0.3, 0.25)},
		{"s": "cyl", "size": Vector3(0.07, 0.14, 0.07), "pos": Vector3(0.22, 0.68, 0.19), "color": Color(0.9, 0.75, 0.2)},
		{"s": "box", "size": Vector3(0.32, 0.04, 0.18), "pos": Vector3(0, 1.58, 0.02), "color": Color(0.5, 0.37, 0.22)},
	]},
	{"name": "Upright Piano", "model_rot": Vector3(0, 180, 0), "shape": "box", "size": Vector3(1.5, 1.25, 0.8), "color": Color(0.24, 0.16, 0.12), "parts": [
		{"s": "box", "size": Vector3(1.5, 1.02, 0.55), "pos": Vector3(0, 0.56, -0.03), "color": Color(0.24, 0.16, 0.12), "mat": "wood"},
		{"s": "box", "size": Vector3(1.52, 0.08, 0.62), "pos": Vector3(0, 1.11, -0.01), "color": Color(0.18, 0.12, 0.1), "mat": "wood"},
		{"s": "box", "size": Vector3(1.38, 0.09, 0.2), "pos": Vector3(0, 0.72, 0.3), "color": Color(0.3, 0.2, 0.14), "mat": "wood"},
		{"s": "box", "size": Vector3(1.16, 0.025, 0.13), "pos": Vector3(0, 0.77, 0.32), "color": Color(0.93, 0.92, 0.86)},
		{"s": "box", "size": Vector3(0.05, 0.04, 0.09), "pos": Vector3(-0.42, 0.785, 0.31), "color": DARK},
		{"s": "box", "size": Vector3(0.05, 0.04, 0.09), "pos": Vector3(-0.24, 0.785, 0.31), "color": DARK},
		{"s": "box", "size": Vector3(0.05, 0.04, 0.09), "pos": Vector3(-0.06, 0.785, 0.31), "color": DARK},
		{"s": "box", "size": Vector3(0.05, 0.04, 0.09), "pos": Vector3(0.12, 0.785, 0.31), "color": DARK},
		{"s": "box", "size": Vector3(0.05, 0.04, 0.09), "pos": Vector3(0.3, 0.785, 0.31), "color": DARK},
		{"s": "box", "size": Vector3(0.9, 0.32, 0.03), "pos": Vector3(0, 0.98, 0.17), "rot": Vector3(-8, 0, 0), "color": Color(0.3, 0.2, 0.14)},
		{"s": "box", "size": Vector3(0.78, 0.22, 0.008), "pos": Vector3(0, 0.98, 0.19), "rot": Vector3(-8, 0, 0), "color": Color(0.93, 0.92, 0.86)},
		{"s": "box", "size": Vector3(0.06, 0.6, 0.05), "pos": Vector3(-0.66, 0.3, 0.27), "color": Color(0.2, 0.13, 0.1)},
		{"s": "box", "size": Vector3(0.06, 0.6, 0.05), "pos": Vector3(0.66, 0.3, 0.27), "color": Color(0.2, 0.13, 0.1)},
		{"s": "box", "size": Vector3(0.3, 0.06, 0.14), "pos": Vector3(0, 0.03, 0), "color": Color(0.14, 0.1, 0.08)},
		{"s": "box", "size": Vector3(0.1, 0.03, 0.05), "pos": Vector3(-0.12, 0.12, 0.32), "color": Color(0.7, 0.58, 0.28)},
		{"s": "box", "size": Vector3(0.1, 0.03, 0.05), "pos": Vector3(0, 0.12, 0.32), "color": Color(0.7, 0.58, 0.28)},
		{"s": "box", "size": Vector3(0.1, 0.03, 0.05), "pos": Vector3(0.12, 0.12, 0.32), "color": Color(0.7, 0.58, 0.28)},
	]},
	{"name": "Bike Rack", "shape": "box", "size": Vector3(1.5, 0.9, 0.45), "color": Color(0.52, 0.55, 0.58), "parts": [
		{"s": "box", "size": Vector3(1.4, 0.05, 0.06), "pos": Vector3(0, 0.03, -0.14), "color": Color(0.4, 0.43, 0.46)},
		{"s": "box", "size": Vector3(1.4, 0.05, 0.06), "pos": Vector3(0, 0.03, 0.14), "color": Color(0.4, 0.43, 0.46)},
		{"s": "box", "size": Vector3(0.05, 0.72, 0.05), "pos": Vector3(-0.48, 0.38, -0.14), "color": METAL},
		{"s": "box", "size": Vector3(0.05, 0.72, 0.05), "pos": Vector3(0.48, 0.38, -0.14), "color": METAL},
		{"s": "box", "size": Vector3(0.05, 0.05, 0.32), "pos": Vector3(-0.48, 0.74, 0), "color": METAL},
		{"s": "box", "size": Vector3(0.05, 0.72, 0.05), "pos": Vector3(-0.16, 0.38, 0.14), "color": METAL},
		{"s": "box", "size": Vector3(0.05, 0.72, 0.05), "pos": Vector3(0.16, 0.38, 0.14), "color": METAL},
		{"s": "box", "size": Vector3(0.05, 0.05, 0.32), "pos": Vector3(-0.16, 0.74, 0), "color": METAL},
		{"s": "box", "size": Vector3(0.05, 0.55, 0.05), "pos": Vector3(0.32, 0.28, -0.14), "color": METAL},
		{"s": "box", "size": Vector3(0.05, 0.55, 0.05), "pos": Vector3(0.32, 0.28, 0.14), "color": METAL},
		{"s": "box", "size": Vector3(0.05, 0.05, 0.32), "pos": Vector3(0.32, 0.55, 0), "color": METAL},
		{"s": "box", "size": Vector3(0.24, 0.16, 0.24), "pos": Vector3(0.6, 0.16, 0), "color": Color(0.45, 0.6, 0.72)},
	]},
	# --- added in 0.9 (house map pass) ---
	{"name": "Dining Table", "shape": "box", "size": Vector3(2.0, 0.80, 1.0), "color": WOOD, "parts": [
		{"s": "box", "size": Vector3(2.0, 0.08, 1.0), "pos": Vector3(0, 0.74, 0), "color": WOOD, "mat": "wood"},
		{"s": "box", "size": Vector3(1.86, 0.12, 0.08), "pos": Vector3(0, 0.64, 0.44), "color": Color(0.5, 0.35, 0.18), "mat": "wood"},
		{"s": "box", "size": Vector3(1.86, 0.12, 0.08), "pos": Vector3(0, 0.64, -0.44), "color": Color(0.5, 0.35, 0.18), "mat": "wood"},
		{"s": "box", "size": Vector3(0.08, 0.12, 0.8), "pos": Vector3(-0.9, 0.64, 0), "color": Color(0.5, 0.35, 0.18), "mat": "wood"},
		{"s": "box", "size": Vector3(0.08, 0.12, 0.8), "pos": Vector3(0.9, 0.64, 0), "color": Color(0.5, 0.35, 0.18), "mat": "wood"},
		{"s": "box", "size": Vector3(0.09, 0.62, 0.09), "pos": Vector3(-0.86, 0.33, -0.38), "color": Color(0.42, 0.28, 0.14), "mat": "wood"},
		{"s": "box", "size": Vector3(0.09, 0.62, 0.09), "pos": Vector3(0.86, 0.33, -0.38), "color": Color(0.42, 0.28, 0.14), "mat": "wood"},
		{"s": "box", "size": Vector3(0.09, 0.62, 0.09), "pos": Vector3(-0.86, 0.33, 0.38), "color": Color(0.42, 0.28, 0.14), "mat": "wood"},
		{"s": "box", "size": Vector3(0.09, 0.62, 0.09), "pos": Vector3(0.86, 0.33, 0.38), "color": Color(0.42, 0.28, 0.14), "mat": "wood"},
		{"s": "box", "size": Vector3(0.7, 0.012, 0.99), "pos": Vector3(0, 0.786, 0), "color": Color(0.88, 0.82, 0.68), "mat": "fabric"},
	]},
	{"name": "Wardrobe", "model_rot": Vector3(0, 180, 0), "shape": "box", "size": Vector3(1.34, 2.1, 0.65), "color": Color(0.53, 0.37, 0.22), "parts": [
		{"s": "box", "size": Vector3(1.28, 2.0, 0.6), "pos": Vector3(0, 1.0, 0), "color": Color(0.53, 0.37, 0.22), "mat": "wood"},
		{"s": "box", "size": Vector3(1.34, 0.08, 0.66), "pos": Vector3(0, 2.06, 0), "color": Color(0.44, 0.3, 0.18), "mat": "wood"},
		{"s": "box", "size": Vector3(1.24, 0.08, 0.58), "pos": Vector3(0, 0.06, 0), "color": Color(0.38, 0.26, 0.16), "mat": "wood"},
		{"s": "box", "size": Vector3(0.08, 0.12, 0.08), "pos": Vector3(-0.55, 0.06, 0.2), "color": DARK, "mat": "metal"},
		{"s": "box", "size": Vector3(0.08, 0.12, 0.08), "pos": Vector3(0.55, 0.06, 0.2), "color": DARK, "mat": "metal"},
		{"s": "box", "size": Vector3(0.6, 1.84, 0.02), "pos": Vector3(-0.31, 1.02, 0.31), "color": Color(0.6, 0.42, 0.26), "mat": "wood"},
		{"s": "box", "size": Vector3(0.6, 1.84, 0.02), "pos": Vector3(0.31, 1.02, 0.31), "color": Color(0.6, 0.42, 0.26), "mat": "wood"},
		{"s": "box", "size": Vector3(0.03, 0.2, 0.03), "pos": Vector3(-0.05, 1.02, 0.31), "color": METAL, "mat": "metal"},
		{"s": "box", "size": Vector3(0.03, 0.2, 0.03), "pos": Vector3(0.05, 1.02, 0.31), "color": METAL, "mat": "metal"},
		{"s": "box", "size": Vector3(0.48, 1.1, 0.01), "pos": Vector3(0.31, 1.25, 0.32), "color": Color(0.66, 0.78, 0.8), "mat": "painted_metal"},
	]},
	{"name": "Nightstand", "model_rot": Vector3(0, 180, 0), "shape": "box", "size": Vector3(0.55, 0.62, 0.48), "color": Color(0.53, 0.37, 0.22), "parts": [
		{"s": "box", "size": Vector3(0.5, 0.44, 0.4), "pos": Vector3(0, 0.36, 0), "color": Color(0.53, 0.37, 0.22), "mat": "wood"},
		{"s": "box", "size": Vector3(0.55, 0.05, 0.45), "pos": Vector3(0, 0.585, 0), "color": Color(0.44, 0.3, 0.18), "mat": "wood"},
		{"s": "box", "size": Vector3(0.05, 0.14, 0.05), "pos": Vector3(-0.21, 0.07, -0.16), "color": DARK, "mat": "wood"},
		{"s": "box", "size": Vector3(0.05, 0.14, 0.05), "pos": Vector3(0.21, 0.07, -0.16), "color": DARK, "mat": "wood"},
		{"s": "box", "size": Vector3(0.05, 0.14, 0.05), "pos": Vector3(-0.21, 0.07, 0.16), "color": DARK, "mat": "wood"},
		{"s": "box", "size": Vector3(0.05, 0.14, 0.05), "pos": Vector3(0.21, 0.07, 0.16), "color": DARK, "mat": "wood"},
		{"s": "box", "size": Vector3(0.44, 0.17, 0.02), "pos": Vector3(0, 0.4, 0.2), "color": Color(0.46, 0.31, 0.19), "mat": "wood"},
		{"s": "sphere", "size": Vector3(0.06, 0.06, 0.06), "pos": Vector3(0, 0.4, 0.21), "color": METAL, "mat": "metal"},
	]},
	{"name": "Armchair", "shape": "box", "size": Vector3(0.95, 0.95, 0.95), "color": Color(0.55, 0.38, 0.22), "parts": [
		{"s": "box", "size": Vector3(0.9, 0.38, 0.85), "pos": Vector3(0, 0.31, 0.03), "color": Color(0.55, 0.38, 0.22), "mat": "fabric"},
		{"s": "box", "size": Vector3(0.72, 0.14, 0.66), "pos": Vector3(0, 0.49, 0.08), "color": Color(0.62, 0.45, 0.28), "mat": "fabric"},
		{"s": "box", "size": Vector3(0.85, 0.56, 0.16), "pos": Vector3(0, 0.65, -0.38), "color": Color(0.5, 0.34, 0.2), "mat": "fabric"},
		{"s": "box", "size": Vector3(0.15, 0.28, 0.8), "pos": Vector3(-0.39, 0.48, 0.0), "color": Color(0.5, 0.34, 0.2), "mat": "fabric"},
		{"s": "box", "size": Vector3(0.15, 0.28, 0.8), "pos": Vector3(0.39, 0.48, 0.0), "color": Color(0.5, 0.34, 0.2), "mat": "fabric"},
		{"s": "box", "size": Vector3(0.06, 0.12, 0.06), "pos": Vector3(-0.34, 0.06, -0.32), "color": DARK, "mat": "wood"},
		{"s": "box", "size": Vector3(0.06, 0.12, 0.06), "pos": Vector3(0.34, 0.06, -0.32), "color": DARK, "mat": "wood"},
		{"s": "box", "size": Vector3(0.06, 0.12, 0.06), "pos": Vector3(-0.34, 0.06, 0.36), "color": DARK, "mat": "wood"},
		{"s": "box", "size": Vector3(0.06, 0.12, 0.06), "pos": Vector3(0.34, 0.06, 0.36), "color": DARK, "mat": "wood"},
	]},
	{"name": "Stove", "model_rot": Vector3(0, 180, 0), "shape": "box", "size": Vector3(0.78, 0.96, 0.72), "color": Color(0.78, 0.78, 0.76), "parts": [
		{"s": "box", "size": Vector3(0.76, 0.86, 0.62), "pos": Vector3(0, 0.47, 0), "color": Color(0.78, 0.78, 0.76)},
		{"s": "box", "size": Vector3(0.78, 0.03, 0.64), "pos": Vector3(0, 0.925, 0), "color": Color(0.22, 0.22, 0.24)},
		{"s": "cyl", "size": Vector3(0.15, 0.015, 0.15), "pos": Vector3(-0.19, 0.943, -0.15), "color": DARK},
		{"s": "cyl", "size": Vector3(0.15, 0.015, 0.15), "pos": Vector3(0.19, 0.943, -0.15), "color": DARK},
		{"s": "cyl", "size": Vector3(0.15, 0.015, 0.15), "pos": Vector3(-0.19, 0.943, 0.15), "color": DARK},
		{"s": "cyl", "size": Vector3(0.15, 0.015, 0.15), "pos": Vector3(0.19, 0.943, 0.15), "color": DARK},
		{"s": "box", "size": Vector3(0.62, 0.42, 0.02), "pos": Vector3(0, 0.43, 0.315), "color": Color(0.16, 0.16, 0.18)},
		{"s": "box", "size": Vector3(0.42, 0.24, 0.01), "pos": Vector3(0, 0.43, 0.327), "color": Color(0.95, 0.55, 0.2), "emit": true},
		{"s": "box", "size": Vector3(0.6, 0.04, 0.04), "pos": Vector3(0, 0.67, 0.34), "color": METAL},
		{"s": "cyl", "size": Vector3(0.05, 0.03, 0.05), "pos": Vector3(-0.24, 0.86, 0.32), "rot": Vector3(90, 0, 0), "color": DARK},
		{"s": "cyl", "size": Vector3(0.05, 0.03, 0.05), "pos": Vector3(-0.08, 0.86, 0.32), "rot": Vector3(90, 0, 0), "color": DARK},
		{"s": "cyl", "size": Vector3(0.05, 0.03, 0.05), "pos": Vector3(0.08, 0.86, 0.32), "rot": Vector3(90, 0, 0), "color": DARK},
		{"s": "cyl", "size": Vector3(0.05, 0.03, 0.05), "pos": Vector3(0.24, 0.86, 0.32), "rot": Vector3(90, 0, 0), "color": DARK},
	]},
	{"name": "Kitchen Sink", "shape": "box", "size": Vector3(0.8, 0.45, 0.55), "color": Color(0.72, 0.75, 0.76), "parts": [
		{"s": "box", "size": Vector3(0.8, 0.04, 0.55), "pos": Vector3(0, 0.27, 0), "color": Color(0.72, 0.75, 0.76)},
		{"s": "box", "size": Vector3(0.68, 0.2, 0.43), "pos": Vector3(0, 0.16, 0), "color": Color(0.55, 0.58, 0.6)},
		{"s": "box", "size": Vector3(0.58, 0.01, 0.33), "pos": Vector3(0, 0.285, 0), "color": Color(0.22, 0.27, 0.3)},
		{"s": "cyl", "size": Vector3(0.05, 0.18, 0.05), "pos": Vector3(0, 0.36, -0.2), "color": METAL},
		{"s": "box", "size": Vector3(0.04, 0.04, 0.2), "pos": Vector3(0, 0.44, -0.12), "color": METAL},
		{"s": "cyl", "size": Vector3(0.03, 0.04, 0.03), "pos": Vector3(0, 0.41, -0.03), "color": METAL},
	]},
	{"name": "Potted Flower", "shape": "cyl", "size": Vector3(0.5, 0.8, 0.5), "color": Color(0.62, 0.32, 0.2), "parts": [
		{"s": "frustum", "size": Vector3(0.36, 0.38, 0.48), "pos": Vector3(0, 0.19, 0), "color": Color(0.62, 0.32, 0.2)},
		{"s": "cyl", "size": Vector3(0.5, 0.05, 0.5), "pos": Vector3(0, 0.39, 0), "color": Color(0.7, 0.38, 0.24)},
		{"s": "sphere", "size": Vector3(0.44, 0.4, 0.44), "pos": Vector3(0, 0.56, 0), "color": Color(0.25, 0.5, 0.22)},
		{"s": "sphere", "size": Vector3(0.12, 0.12, 0.12), "pos": Vector3(-0.1, 0.73, 0.06), "color": Color(0.9, 0.35, 0.45)},
		{"s": "sphere", "size": Vector3(0.11, 0.11, 0.11), "pos": Vector3(0.09, 0.72, -0.05), "color": Color(0.95, 0.8, 0.3)},
		{"s": "sphere", "size": Vector3(0.1, 0.1, 0.1), "pos": Vector3(0.03, 0.7, 0.12), "color": Color(0.9, 0.9, 0.85)},
	]},
	{"name": "Lawn Gnome", "model_rot": Vector3(0, 180, 0), "shape": "box", "size": Vector3(0.5, 0.85, 0.4), "color": Color(0.25, 0.4, 0.7), "parts": [
		{"s": "box", "size": Vector3(0.12, 0.08, 0.16), "pos": Vector3(-0.08, 0.04, 0.02), "color": DARK},
		{"s": "box", "size": Vector3(0.12, 0.08, 0.16), "pos": Vector3(0.08, 0.04, 0.02), "color": DARK},
		{"s": "frustum", "size": Vector3(0.28, 0.38, 0.34), "pos": Vector3(0, 0.26, 0), "color": Color(0.25, 0.4, 0.7)},
		{"s": "box", "size": Vector3(0.12, 0.1, 0.1), "pos": Vector3(-0.19, 0.32, 0), "color": Color(0.25, 0.4, 0.7)},
		{"s": "box", "size": Vector3(0.12, 0.1, 0.1), "pos": Vector3(0.19, 0.32, 0), "color": Color(0.25, 0.4, 0.7)},
		{"s": "sphere", "size": Vector3(0.26, 0.26, 0.26), "pos": Vector3(0, 0.52, 0), "color": Color(0.85, 0.68, 0.55)},
		{"s": "frustum", "size": Vector3(0.22, 0.18, 0.24), "pos": Vector3(0, 0.42, 0.04), "color": Color(0.92, 0.92, 0.9)},
		{"s": "sphere", "size": Vector3(0.06, 0.06, 0.06), "pos": Vector3(0, 0.52, 0.13), "color": Color(0.85, 0.5, 0.4)},
		{"s": "frustum", "size": Vector3(0.34, 0.32, 0.03), "pos": Vector3(0, 0.69, 0), "color": Color(0.8, 0.15, 0.12)},
	]},
	{"name": "Barbecue", "shape": "box", "size": Vector3(1.4, 1.15, 0.75), "color": Color(0.2, 0.2, 0.22), "parts": [
		{"s": "cyl", "size": Vector3(0.7, 0.34, 0.7), "pos": Vector3(0, 0.7, 0), "color": Color(0.2, 0.2, 0.22)},
		{"s": "frustum", "size": Vector3(0.72, 0.22, 0.34), "pos": Vector3(0, 0.98, 0), "color": Color(0.26, 0.26, 0.28)},
		{"s": "cyl", "size": Vector3(0.6, 0.02, 0.6), "pos": Vector3(0, 0.88, 0), "color": METAL},
		{"s": "box", "size": Vector3(0.08, 0.06, 0.26), "pos": Vector3(0, 1.1, 0), "color": DARK},
		{"s": "box", "size": Vector3(0.28, 0.03, 0.5), "pos": Vector3(0.55, 0.78, 0), "color": Color(0.5, 0.3, 0.18)},
		{"s": "box", "size": Vector3(0.28, 0.05, 0.5), "pos": Vector3(0.55, 0.76, 0), "color": METAL},
		{"s": "box", "size": Vector3(0.05, 0.6, 0.05), "pos": Vector3(-0.2, 0.32, 0.22), "color": DARK},
		{"s": "box", "size": Vector3(0.05, 0.6, 0.05), "pos": Vector3(0.2, 0.32, 0.22), "color": DARK},
		{"s": "box", "size": Vector3(0.05, 0.6, 0.05), "pos": Vector3(0, 0.32, -0.25), "color": DARK},
		{"s": "cyl", "size": Vector3(0.3, 0.02, 0.3), "pos": Vector3(0, 0.86, 0), "color": Color(0.12, 0.12, 0.13)},
	]},
	{"name": "Car", "shape": "box", "size": Vector3(1.9, 1.55, 4.2), "color": Color(0.5, 0.62, 0.6), "parts": [
		{"s": "box", "size": Vector3(1.86, 0.55, 4.1), "pos": Vector3(0, 0.62, 0), "color": Color(0.5, 0.62, 0.6), "mat": "painted_metal"},
		{"s": "box", "size": Vector3(1.76, 0.16, 0.9), "pos": Vector3(0, 0.95, 1.55), "color": Color(0.5, 0.62, 0.6), "mat": "painted_metal"},
		{"s": "box", "size": Vector3(1.76, 0.14, 0.8), "pos": Vector3(0, 0.92, -1.6), "color": Color(0.5, 0.62, 0.6), "mat": "painted_metal"},
		{"s": "box", "size": Vector3(1.66, 0.55, 1.9), "pos": Vector3(0, 1.15, -0.25), "color": Color(0.5, 0.62, 0.6), "mat": "painted_metal"},
		{"s": "box", "size": Vector3(1.7, 0.06, 2.0), "pos": Vector3(0, 1.44, -0.25), "color": Color(0.45, 0.56, 0.54), "mat": "painted_metal"},
		{"s": "box", "size": Vector3(0.06, 0.06, 1.8), "pos": Vector3(-0.7, 1.5, -0.25), "color": METAL, "mat": "metal"},
		{"s": "box", "size": Vector3(0.06, 0.06, 1.8), "pos": Vector3(0.7, 1.5, -0.25), "color": METAL, "mat": "metal"},
		{"s": "box", "size": Vector3(0.01, 0.32, 1.45), "pos": Vector3(-0.84, 1.2, -0.25), "color": Color(0.12, 0.18, 0.22), "mat": "glass"},
		{"s": "box", "size": Vector3(0.01, 0.32, 1.45), "pos": Vector3(0.84, 1.2, -0.25), "color": Color(0.12, 0.18, 0.22), "mat": "glass"},
		{"s": "box", "size": Vector3(1.5, 0.34, 0.04), "pos": Vector3(0, 1.2, 0.72), "color": Color(0.12, 0.18, 0.22)},
		{"s": "box", "size": Vector3(1.5, 0.32, 0.04), "pos": Vector3(0, 1.2, -1.22), "color": Color(0.12, 0.18, 0.22)},
		{"s": "cyl", "size": Vector3(0.7, 0.28, 0.7), "pos": Vector3(-0.8, 0.38, 1.35), "rot": Vector3(0, 0, 90), "color": DARK},
		{"s": "cyl", "size": Vector3(0.7, 0.28, 0.7), "pos": Vector3(0.8, 0.38, 1.35), "rot": Vector3(0, 0, 90), "color": DARK},
		{"s": "cyl", "size": Vector3(0.7, 0.28, 0.7), "pos": Vector3(-0.8, 0.38, -1.35), "rot": Vector3(0, 0, 90), "color": DARK},
		{"s": "cyl", "size": Vector3(0.7, 0.28, 0.7), "pos": Vector3(0.8, 0.38, -1.35), "rot": Vector3(0, 0, 90), "color": DARK},
		{"s": "cyl", "size": Vector3(0.32, 0.3, 0.32), "pos": Vector3(-0.8, 0.38, 1.35), "rot": Vector3(0, 0, 90), "color": METAL},
		{"s": "cyl", "size": Vector3(0.32, 0.3, 0.32), "pos": Vector3(0.8, 0.38, 1.35), "rot": Vector3(0, 0, 90), "color": METAL},
		{"s": "cyl", "size": Vector3(0.32, 0.3, 0.32), "pos": Vector3(-0.8, 0.38, -1.35), "rot": Vector3(0, 0, 90), "color": METAL},
		{"s": "cyl", "size": Vector3(0.32, 0.3, 0.32), "pos": Vector3(0.8, 0.38, -1.35), "rot": Vector3(0, 0, 90), "color": METAL},
		{"s": "box", "size": Vector3(1.86, 0.14, 0.14), "pos": Vector3(0, 0.5, 2.03), "color": METAL},
		{"s": "box", "size": Vector3(1.86, 0.14, 0.14), "pos": Vector3(0, 0.5, -2.03), "color": METAL},
		{"s": "box", "size": Vector3(0.3, 0.16, 0.04), "pos": Vector3(-0.62, 0.78, 2.06), "color": Color(1.0, 0.95, 0.75), "emit": true},
		{"s": "box", "size": Vector3(0.3, 0.16, 0.04), "pos": Vector3(0.62, 0.78, 2.06), "color": Color(1.0, 0.95, 0.75), "emit": true},
		{"s": "box", "size": Vector3(0.7, 0.18, 0.04), "pos": Vector3(0, 0.78, 2.06), "color": DARK},
		{"s": "box", "size": Vector3(0.28, 0.16, 0.04), "pos": Vector3(-0.66, 0.78, -2.06), "color": Color(0.85, 0.12, 0.1), "emit": true},
		{"s": "box", "size": Vector3(0.28, 0.16, 0.04), "pos": Vector3(0.66, 0.78, -2.06), "color": Color(0.85, 0.12, 0.1), "emit": true},
		{"s": "box", "size": Vector3(0.012, 0.3, 2.3), "pos": Vector3(-0.935, 0.72, 0), "color": Color(0.5, 0.34, 0.2)},
		{"s": "box", "size": Vector3(0.012, 0.3, 2.3), "pos": Vector3(0.935, 0.72, 0), "color": Color(0.5, 0.34, 0.2)},
		{"s": "box", "size": Vector3(0.1, 0.08, 0.06), "pos": Vector3(-0.89, 1.12, 0.6), "color": DARK},
		{"s": "box", "size": Vector3(0.1, 0.08, 0.06), "pos": Vector3(0.89, 1.12, 0.6), "color": DARK},
		{"s": "box", "size": Vector3(0.4, 0.14, 0.02), "pos": Vector3(0, 0.5, 2.08), "color": WHITE},
	]},
	# --- added in 0.9 (supermarket quality pass; models are swappable per id)
	{"name": "Wet Floor Sign", "shape": "box", "size": Vector3(0.54, 0.95, 0.44), "color": Color(0.95, 0.78, 0.15), "parts": [
		{"s": "box", "size": Vector3(0.48, 0.06, 0.36), "pos": Vector3(0, 0.06, 0), "color": Color(0.83, 0.66, 0.1)},
		{"s": "box", "size": Vector3(0.46, 0.8, 0.03), "pos": Vector3(0, 0.46, 0.1), "rot": Vector3(-10, 0, 0), "color": Color(0.95, 0.78, 0.15)},
		{"s": "box", "size": Vector3(0.46, 0.8, 0.03), "pos": Vector3(0, 0.46, -0.1), "rot": Vector3(10, 0, 0), "color": Color(0.95, 0.78, 0.15)},
		{"s": "box", "size": Vector3(0.38, 0.1, 0.01), "pos": Vector3(0, 0.68, 0.125), "rot": Vector3(-10, 0, 0), "color": Color(0.12, 0.12, 0.13)},
		{"s": "box", "size": Vector3(0.38, 0.1, 0.01), "pos": Vector3(0, 0.68, -0.125), "rot": Vector3(10, 0, 0), "color": Color(0.12, 0.12, 0.13)},
		{"s": "box", "size": Vector3(0.06, 0.26, 0.01), "pos": Vector3(0, 0.42, 0.135), "rot": Vector3(-10, 0, 0), "color": Color(0.12, 0.12, 0.13)},
		{"s": "sphere", "size": Vector3(0.1, 0.1, 0.1), "pos": Vector3(0, 0.61, 0.145), "color": Color(0.12, 0.12, 0.13)},
	]},
	{"name": "Produce Crate", "shape": "box", "size": Vector3(0.66, 0.4, 0.5), "color": WOOD, "parts": [
		{"s": "box", "size": Vector3(0.66, 0.05, 0.5), "pos": Vector3(0, 0.06, 0), "color": Color(0.5, 0.36, 0.2)},
		{"s": "box", "size": Vector3(0.66, 0.22, 0.04), "pos": Vector3(0, 0.2, 0.23), "color": WOOD},
		{"s": "box", "size": Vector3(0.66, 0.22, 0.04), "pos": Vector3(0, 0.2, -0.23), "color": WOOD},
		{"s": "box", "size": Vector3(0.04, 0.22, 0.5), "pos": Vector3(-0.31, 0.2, 0), "color": WOOD},
		{"s": "box", "size": Vector3(0.04, 0.22, 0.5), "pos": Vector3(0.31, 0.2, 0), "color": WOOD},
		{"s": "sphere", "size": Vector3(0.22, 0.22, 0.22), "pos": Vector3(-0.18, 0.28, -0.06), "color": Color(0.55, 0.75, 0.2)},
		{"s": "sphere", "size": Vector3(0.2, 0.2, 0.2), "pos": Vector3(0.02, 0.28, 0.08), "color": Color(0.85, 0.28, 0.18)},
		{"s": "sphere", "size": Vector3(0.21, 0.21, 0.21), "pos": Vector3(0.2, 0.28, -0.05), "color": Color(0.9, 0.6, 0.15)},
		{"s": "sphere", "size": Vector3(0.18, 0.18, 0.18), "pos": Vector3(-0.02, 0.3, -0.13), "color": Color(0.35, 0.6, 0.2)},
	]},
	{"name": "Soda Crate", "shape": "box", "size": Vector3(0.55, 0.4, 0.4), "color": Color(0.75, 0.16, 0.14), "parts": [
		{"s": "box", "size": Vector3(0.55, 0.14, 0.4), "pos": Vector3(0, 0.1, 0), "color": Color(0.75, 0.16, 0.14)},
		{"s": "box", "size": Vector3(0.55, 0.16, 0.03), "pos": Vector3(0, 0.2, 0.185), "color": Color(0.65, 0.12, 0.1)},
		{"s": "box", "size": Vector3(0.55, 0.16, 0.03), "pos": Vector3(0, 0.2, -0.185), "color": Color(0.65, 0.12, 0.1)},
		{"s": "cyl", "size": Vector3(0.12, 0.24, 0.12), "pos": Vector3(-0.17, 0.28, -0.09), "color": Color(0.2, 0.55, 0.3)},
		{"s": "cyl", "size": Vector3(0.12, 0.24, 0.12), "pos": Vector3(0, 0.28, -0.09), "color": Color(0.2, 0.55, 0.3)},
		{"s": "cyl", "size": Vector3(0.12, 0.24, 0.12), "pos": Vector3(0.17, 0.28, -0.09), "color": Color(0.2, 0.55, 0.3)},
		{"s": "cyl", "size": Vector3(0.12, 0.24, 0.12), "pos": Vector3(-0.17, 0.28, 0.09), "color": Color(0.2, 0.55, 0.3)},
		{"s": "cyl", "size": Vector3(0.12, 0.24, 0.12), "pos": Vector3(0, 0.28, 0.09), "color": Color(0.2, 0.55, 0.3)},
		{"s": "cyl", "size": Vector3(0.12, 0.24, 0.12), "pos": Vector3(0.17, 0.28, 0.09), "color": Color(0.2, 0.55, 0.3)},
		{"s": "cyl", "size": Vector3(0.125, 0.02, 0.125), "pos": Vector3(-0.17, 0.39, -0.09), "color": Color(0.85, 0.85, 0.8)},
		{"s": "cyl", "size": Vector3(0.125, 0.02, 0.125), "pos": Vector3(0.17, 0.39, 0.09), "color": Color(0.85, 0.85, 0.8)},
	]},
	{"name": "Shopping Basket", "shape": "box", "size": Vector3(0.55, 0.35, 0.42), "color": METAL, "parts": [
		{"s": "box", "size": Vector3(0.52, 0.04, 0.36), "pos": Vector3(0, 0.03, 0), "color": Color(0.5, 0.52, 0.55)},
		{"s": "box", "size": Vector3(0.52, 0.16, 0.03), "pos": Vector3(0, 0.12, 0.165), "color": METAL},
		{"s": "box", "size": Vector3(0.52, 0.16, 0.03), "pos": Vector3(0, 0.12, -0.165), "color": METAL},
		{"s": "box", "size": Vector3(0.03, 0.16, 0.36), "pos": Vector3(-0.245, 0.12, 0), "color": METAL},
		{"s": "box", "size": Vector3(0.03, 0.16, 0.36), "pos": Vector3(0.245, 0.12, 0), "color": METAL},
		{"s": "box", "size": Vector3(0.42, 0.03, 0.03), "pos": Vector3(0, 0.31, 0), "color": Color(0.75, 0.2, 0.16)},
		{"s": "box", "size": Vector3(0.03, 0.12, 0.03), "pos": Vector3(-0.2, 0.25, 0), "color": Color(0.75, 0.2, 0.16)},
		{"s": "box", "size": Vector3(0.03, 0.12, 0.03), "pos": Vector3(0.2, 0.25, 0), "color": Color(0.75, 0.2, 0.16)},
	]},
	{"name": "Bakery Rack", "shape": "box", "size": Vector3(0.92, 1.85, 0.62), "color": Color(0.52, 0.54, 0.57), "parts": [
		{"s": "box", "size": Vector3(0.05, 1.82, 0.05), "pos": Vector3(-0.42, 0.91, -0.26), "color": METAL},
		{"s": "box", "size": Vector3(0.05, 1.82, 0.05), "pos": Vector3(0.42, 0.91, -0.26), "color": METAL},
		{"s": "box", "size": Vector3(0.05, 1.82, 0.05), "pos": Vector3(-0.42, 0.91, 0.26), "color": METAL},
		{"s": "box", "size": Vector3(0.05, 1.82, 0.05), "pos": Vector3(0.42, 0.91, 0.26), "color": METAL},
		{"s": "box", "size": Vector3(0.9, 0.04, 0.56), "pos": Vector3(0, 0.36, 0), "color": Color(0.62, 0.64, 0.66)},
		{"s": "box", "size": Vector3(0.9, 0.04, 0.56), "pos": Vector3(0, 0.78, 0), "color": Color(0.62, 0.64, 0.66)},
		{"s": "box", "size": Vector3(0.9, 0.04, 0.56), "pos": Vector3(0, 1.2, 0), "color": Color(0.62, 0.64, 0.66)},
		{"s": "box", "size": Vector3(0.9, 0.04, 0.56), "pos": Vector3(0, 1.62, 0), "color": Color(0.62, 0.64, 0.66)},
		{"s": "sphere", "size": Vector3(0.3, 0.17, 0.2), "pos": Vector3(-0.22, 0.47, 0), "color": Color(0.72, 0.48, 0.22)},
		{"s": "sphere", "size": Vector3(0.3, 0.17, 0.2), "pos": Vector3(0.2, 0.47, 0.03), "color": Color(0.78, 0.54, 0.26)},
		{"s": "sphere", "size": Vector3(0.3, 0.17, 0.2), "pos": Vector3(-0.1, 0.89, -0.02), "color": Color(0.72, 0.48, 0.22)},
		{"s": "sphere", "size": Vector3(0.3, 0.17, 0.2), "pos": Vector3(0.16, 1.31, 0.02), "color": Color(0.78, 0.54, 0.26)},
		{"s": "sphere", "size": Vector3(0.3, 0.17, 0.2), "pos": Vector3(-0.2, 1.73, 0), "color": Color(0.72, 0.48, 0.22)},
	]},
	{"name": "Mop Bucket", "shape": "box", "size": Vector3(0.52, 0.8, 0.46), "color": Color(0.92, 0.78, 0.12), "parts": [
		{"s": "cyl", "size": Vector3(0.14, 0.1, 0.14), "pos": Vector3(-0.15, 0.05, -0.1), "rot": Vector3(0, 0, 90), "color": DARK},
		{"s": "cyl", "size": Vector3(0.14, 0.1, 0.14), "pos": Vector3(0.15, 0.05, -0.1), "rot": Vector3(0, 0, 90), "color": DARK},
		{"s": "frustum", "size": Vector3(0.36, 0.48, 0.46), "pos": Vector3(0, 0.3, 0), "color": Color(0.92, 0.78, 0.12)},
		{"s": "box", "size": Vector3(0.34, 0.2, 0.26), "pos": Vector3(0, 0.64, -0.04), "color": Color(0.82, 0.68, 0.1)},
		{"s": "box", "size": Vector3(0.3, 0.04, 0.2), "pos": Vector3(0, 0.76, -0.04), "color": Color(0.5, 0.5, 0.5)},
		{"s": "cyl", "size": Vector3(0.04, 0.22, 0.04), "pos": Vector3(0.2, 0.68, 0.16), "color": Color(0.35, 0.55, 0.65)},
	]},
	{"name": "Produce Scale", "shape": "box", "size": Vector3(0.46, 0.46, 0.4), "color": Color(0.82, 0.82, 0.78), "parts": [
		{"s": "box", "size": Vector3(0.4, 0.06, 0.34), "pos": Vector3(0, 0.03, 0), "color": Color(0.55, 0.57, 0.6)},
		{"s": "box", "size": Vector3(0.08, 0.24, 0.08), "pos": Vector3(0, 0.18, -0.08), "color": Color(0.55, 0.57, 0.6)},
		{"s": "box", "size": Vector3(0.3, 0.16, 0.07), "pos": Vector3(0, 0.34, -0.08), "color": Color(0.82, 0.82, 0.78)},
		{"s": "box", "size": Vector3(0.22, 0.1, 0.01), "pos": Vector3(0, 0.34, -0.04), "color": Color(0.95, 0.95, 0.9)},
		{"s": "box", "size": Vector3(0.4, 0.03, 0.32), "pos": Vector3(0, 0.24, 0.06), "color": Color(0.35, 0.37, 0.4)},
		{"s": "sphere", "size": Vector3(0.16, 0.14, 0.16), "pos": Vector3(0.04, 0.29, 0.06), "color": Color(0.85, 0.28, 0.18)},
	]},
	{"name": "Bread Loaf", "shape": "box", "size": Vector3(0.38, 0.22, 0.24), "color": Color(0.74, 0.5, 0.24), "parts": [
		{"s": "sphere", "size": Vector3(0.36, 0.2, 0.23), "pos": Vector3(0, 0.1, 0), "color": Color(0.74, 0.5, 0.24)},
		{"s": "box", "size": Vector3(0.02, 0.2, 0.008), "pos": Vector3(-0.09, 0.12, 0), "rot": Vector3(0, 0, 35), "color": Color(0.58, 0.36, 0.16)},
		{"s": "box", "size": Vector3(0.02, 0.2, 0.008), "pos": Vector3(0, 0.13, 0), "rot": Vector3(0, 0, 35), "color": Color(0.58, 0.36, 0.16)},
		{"s": "box", "size": Vector3(0.02, 0.2, 0.008), "pos": Vector3(0.09, 0.12, 0), "rot": Vector3(0, 0, 35), "color": Color(0.58, 0.36, 0.16)},
	]},
	# Tripo props added in the map quality pass (models in assets/props; plain box fallback).
	{"name": "Hand Truck", "shape": "box", "size": Vector3(0.69, 1.3, 0.75), "color": Color(0.75, 0.15, 0.12)},
	{"name": "Step Ladder", "shape": "box", "size": Vector3(0.55, 1.4, 0.95), "color": Color(0.7, 0.72, 0.75)},
	{"name": "Gas Cylinder", "shape": "cyl", "size": Vector3(0.3, 1.35, 0.3), "color": Color(0.2, 0.45, 0.25)},
	{"name": "Workbench", "model_rot": Vector3(0, 180, 0), "shape": "box", "size": Vector3(1.6, 1.3, 0.75), "color": Color(0.55, 0.4, 0.25)},
	{"name": "Sack Pile", "shape": "box", "size": Vector3(0.68, 0.8, 0.47), "color": Color(0.7, 0.6, 0.42)},
	{"name": "Pallet Jack", "model_rot": Vector3(0, 180, 0), "shape": "box", "size": Vector3(0.9, 1.15, 1.5), "color": Color(0.9, 0.75, 0.1)},
	{"name": "Desk Fan", "model_rot": Vector3(0, 180, 0), "shape": "box", "size": Vector3(0.25, 0.45, 0.29), "color": Color(0.9, 0.9, 0.9)},
	{"name": "Coat Rack", "model_rot": Vector3(0, 180, 0), "shape": "box", "size": Vector3(0.8, 1.8, 0.5), "color": Color(0.35, 0.22, 0.14)},
	{"name": "Shredder", "model_rot": Vector3(0, 270, 0), "shape": "box", "size": Vector3(0.5, 0.65, 0.5), "color": Color(0.12, 0.12, 0.12)},
	{"name": "Recycle Bin", "model_rot": Vector3(0, 180, 0), "shape": "box", "size": Vector3(0.62, 0.75, 0.62), "color": Color(0.15, 0.35, 0.8)},
	{"name": "Laundry Basket", "shape": "box", "size": Vector3(0.52, 0.48, 0.52), "color": Color(0.95, 0.95, 0.95)},
	{"name": "Vacuum", "model_rot": Vector3(0, 180, 0), "shape": "box", "size": Vector3(0.6, 1.1, 0.35), "color": Color(0.5, 0.25, 0.6)},
	{"name": "Teddy Bear", "model_rot": Vector3(0, 270, 0), "shape": "box", "size": Vector3(0.5, 0.7, 0.52), "color": Color(0.55, 0.35, 0.2)},
	{"name": "Toy Chest", "model_rot": Vector3(0, 180, 0), "shape": "box", "size": Vector3(0.9, 0.62, 0.69), "color": Color(0.5, 0.7, 0.9)},
	{"name": "Guitar Stand", "model_rot": Vector3(0, 270, 0), "shape": "box", "size": Vector3(0.6, 1.1, 0.55), "color": Color(0.75, 0.5, 0.25)},
	{"name": "Dog Bed", "shape": "cyl", "size": Vector3(0.8, 0.2, 0.8), "color": Color(0.75, 0.6, 0.4)},
	{"name": "Tricycle", "shape": "box", "size": Vector3(0.65, 0.65, 0.6), "color": Color(0.85, 0.15, 0.12)},
	{"name": "Scooter", "shape": "box", "size": Vector3(0.79, 0.9, 0.49), "color": Color(0.2, 0.7, 0.25)},
	{"name": "Bean Bag", "shape": "box", "size": Vector3(0.85, 0.5, 0.85), "color": Color(0.95, 0.5, 0.15)},
	{"name": "Tool Cart", "model_rot": Vector3(0, -90, 0), "shape": "box", "size": Vector3(0.89, 0.95, 0.75), "color": Color(0.8, 0.12, 0.1)},
	{"name": "Milk Crates", "shape": "box", "size": Vector3(0.54, 0.9, 0.5), "color": Color(0.2, 0.35, 0.8)},
	{"name": "Fruit Bin", "shape": "box", "size": Vector3(0.9, 0.8, 0.88), "color": Color(0.95, 0.55, 0.1)},
	{"name": "Projector Cart", "shape": "box", "size": Vector3(0.91, 1.1, 0.84), "color": Color(0.5, 0.52, 0.55)},
	{"name": "Road Barrier", "model_rot": Vector3(0, 180, 0), "shape": "box", "size": Vector3(1.3, 0.83, 0.45), "color": Color(0.95, 0.45, 0.1)},
	{"name": "Ball Cart", "shape": "box", "size": Vector3(1.0, 0.76, 0.73), "color": Color(0.6, 0.6, 0.62)},
	{"name": "Skateboard", "shape": "box", "size": Vector3(0.8, 0.16, 0.26), "color": Color(0.3, 0.5, 0.8)},
	{"name": "Juice Bottles", "model_rot": Vector3(0, 90, 0), "shape": "box", "size": Vector3(0.43, 0.21, 0.22), "color": Color(0.95, 0.6, 0.2)},
	{"name": "Detergent Jug", "shape": "box", "size": Vector3(0.15, 0.36, 0.23), "color": Color(0.2, 0.45, 0.9)},
	{"name": "Chip Bags", "model_rot": Vector3(0, 90, 0), "shape": "box", "size": Vector3(0.62, 0.3, 0.14), "color": Color(0.95, 0.75, 0.15)},
	{"name": "Pasta Boxes", "model_rot": Vector3(0, 90, 0), "shape": "box", "size": Vector3(0.47, 0.35, 0.13), "color": Color(0.2, 0.35, 0.75)},
	{"name": "Toilet Paper", "shape": "box", "size": Vector3(0.34, 0.45, 0.32), "color": Color(0.95, 0.95, 0.97)},
	{"name": "Water Pack", "shape": "box", "size": Vector3(0.37, 0.37, 0.4), "color": Color(0.55, 0.75, 0.95)},
	{"name": "Forklift", "shape": "box", "size": Vector3(1.05, 2.2, 2.4), "color": Color(0.95, 0.7, 0.1)},
	{"name": "Cable Spool", "shape": "box", "size": Vector3(1.0, 1.0, 0.52), "color": Color(0.6, 0.45, 0.3)},
	{"name": "Mini Fridge", "shape": "box", "size": Vector3(0.5, 0.86, 0.5), "color": Color(0.85, 0.85, 0.87)},
	{"name": "Dresser", "model_rot": Vector3(0, 270, 0), "shape": "box", "size": Vector3(1.2, 0.92, 0.6), "color": Color(0.55, 0.36, 0.22)},
	{"name": "Floor Mirror", "shape": "box", "size": Vector3(0.55, 1.6, 0.36), "color": Color(0.8, 0.85, 0.9)},
	{"name": "Ironing Board", "model_rot": Vector3(0, 90, 0), "shape": "box", "size": Vector3(1.3, 0.9, 0.4), "color": Color(0.7, 0.75, 0.8)},
	{"name": "Microscope", "shape": "box", "size": Vector3(0.22, 0.4, 0.16), "color": Color(0.9, 0.9, 0.92)},
	{"name": "Sports Bag", "model_rot": Vector3(0, 90, 0), "shape": "box", "size": Vector3(0.65, 0.42, 0.4), "color": Color(0.2, 0.3, 0.6)},
	{"name": "Bicycle", "model_rot": Vector3(0, 90, 0), "shape": "box", "size": Vector3(1.7, 1.0, 0.6), "color": Color(0.8, 0.15, 0.15)},
	{"name": "Stroller", "shape": "box", "size": Vector3(0.5, 1.05, 0.9), "color": Color(0.25, 0.3, 0.4)},
	{"name": "Umbrella Stand", "shape": "box", "size": Vector3(0.33, 0.9, 0.48), "color": Color(0.3, 0.3, 0.32)},
	# Map prop rework (1.13): small everyday props (docs/MAP_PROP_REFERENCE.md section 5), Tripo models.
	{"name": "Lunchbox", "shape": "box", "size": Vector3(0.21, 0.24, 0.26), "color": Color(0.2, 0.45, 0.85)},
	{"name": "Pencil Case", "shape": "box", "size": Vector3(0.25, 0.08, 0.11), "color": Color(0.5, 0.3, 0.7)},
	{"name": "Water Bottle", "shape": "box", "size": Vector3(0.09, 0.27, 0.09), "color": Color(0.3, 0.7, 0.4)},
	{"name": "Binders", "shape": "box", "size": Vector3(0.16, 0.32, 0.26), "color": Color(0.75, 0.2, 0.2)},
	{"name": "Music Stand", "shape": "box", "size": Vector3(0.5, 1.25, 0.56), "color": Color(0.12, 0.12, 0.13)},
	{"name": "Snare Drum", "shape": "box", "size": Vector3(0.4, 0.3, 0.35), "color": Color(0.75, 0.15, 0.15)},
	# House small props (map prop rework, Tripo models in assets/props): ids 151-160.
	{"name": "Mug", "shape": "cyl", "size": Vector3(0.15, 0.13, 0.12), "color": Color(0.9, 0.86, 0.75)},
	{"name": "Book Pile", "shape": "box", "size": Vector3(0.32, 0.22, 0.26), "color": Color(0.6, 0.25, 0.2)},
	{"name": "Cushion", "shape": "box", "size": Vector3(0.5, 0.16, 0.5), "color": Color(0.85, 0.65, 0.2)},
	{"name": "Shoe Pair", "shape": "box", "size": Vector3(0.36, 0.14, 0.32), "color": Color(0.92, 0.92, 0.92)},
	{"name": "Towel Stack", "shape": "box", "size": Vector3(0.42, 0.3, 0.32), "color": Color(0.7, 0.85, 0.9)},
	{"name": "Toaster", "shape": "box", "size": Vector3(0.32, 0.22, 0.2), "color": Color(0.8, 0.2, 0.2)},
	{"name": "Kettle", "shape": "cyl", "size": Vector3(0.24, 0.28, 0.2), "color": Color(0.92, 0.9, 0.84)},
	{"name": "Cooking Pot", "shape": "cyl", "size": Vector3(0.36, 0.24, 0.28), "color": Color(0.72, 0.72, 0.74)},
	{"name": "Fruit Bowl", "shape": "cyl", "size": Vector3(0.36, 0.18, 0.36), "color": Color(0.6, 0.42, 0.25)},
	{"name": "Vase", "shape": "cyl", "size": Vector3(0.18, 0.48, 0.18), "color": Color(0.2, 0.6, 0.6)},
]

static var _meshes := {}
static var _shapes := {}


static func count() -> int:
	return PROPS.size()


## Look a prop up by its display name (maps reference props they add by name, so
## parallel map work never depends on an id). Only the lookup is by name - ids stay
## the synced/append-only index. Returns 0 and reports an error for an unknown name.
static func id_of(prop_name: String) -> int:
	for i in PROPS.size():
		if str(PROPS[i]["name"]) == prop_name:
			return i
	push_error("PropLibrary.id_of: unknown prop name '%s'" % prop_name)
	return 0


static func prop_name(id: int) -> String:
	return str(PROPS[id]["name"])



static func size(id: int) -> Vector3:
	return PROPS[id]["size"]


## Folder for real prop models (e.g. made in Tripo). A file named after the prop
## (lower case, spaces -> "_", e.g. "office_chair.glb") replaces the primitive `parts` look.
## The model is fitted to the prop's `size` box automatically (floor at y = 0, centred, each
## axis scaled to match), so collision, hiding spots and decoy layouts never change. Add an
## optional "model_rot" (Vector3 degrees, applied before fitting) to a PROPS entry if a model
## faces the wrong way or stands on the wrong side; the game's front is +Z. `--no-prop-models` forces the primitive looks (for comparison shots).
const PROP_MODEL_DIR := "res://assets/props/"
static var _model_scenes := {} # prop id -> PackedScene or null
static var _model_fit := {} # prop id -> Transform3D fitting the model into `size`


static func cached_model_count() -> int:
	var n := 0
	for id in _model_scenes:
		if _model_scenes[id] != null:
			n += 1
	return n


static func model_path(id: int) -> String:
	return PROP_MODEL_DIR + str(PROPS[id]["name"]).to_lower().replace(" ", "_") + ".glb"


static var _warm_requested: Dictionary = {} # path -> true once a background load was asked for
static var _warm_collected: Dictionary = {} # path -> true once load_threaded_get returned it


## Starts loading every prop model on background threads (called once at start-up). The first
## map build used to load them on the main thread inside the build: 3-4 s of a 4.5-6 s build
## (polish pass 1.15.0). Builds that run before the loads finish just wait for those files.
static func warm_models() -> void:
	if _bare_visuals() or OS.get_cmdline_user_args().has("--no-prop-models") or not _warm_requested.is_empty():
		return
	# Headless (dedicated servers, bots, smoke tests): threaded loads race the dummy renderer
	# ("Attempting to initialize the wrong RID"), and nobody waits on a loading card there.
	if DisplayServer.get_name() == "headless":
		return
	for id in PROPS.size():
		var path := model_path(id)
		if ResourceLoader.exists(path) and ResourceLoader.load_threaded_request(path, "PackedScene") == OK:
			_warm_requested[path] = true
	print("[PH] warming %d prop models in the background" % _warm_requested.size())


## Waits for background loads nobody collected yet (called before quitting: a load still
## running at exit leaks its objects).
static func finish_warm() -> void:
	# Every request must be collected, finished or not: an uncollected threaded load keeps its
	# resource alive past exit (about 250 "ObjectDB instances leaked").
	for path: String in _warm_requested.keys():
		if not _warm_collected.has(path):
			ResourceLoader.load_threaded_get(path)
			_warm_collected[path] = true


## Dedicated servers keep only the models the current map uses (game.gd calls these around each
## build). A server holding every map's models reached ~1.3 GB after a full map rotation and the
## 1.8 GB VPS killed it (1.17.0). Clients and listen servers keep everything (fast map changes).
static var _models_in_use := {} # prop id -> true: models asked for since the last begin_model_usage()


static var _map_models := {} # map id -> {prop id: true}: the models that map used when last built


## Before building `map_key`: drop every cached model that map is not known to use (all of them on
## its first visit), so the old map's models are gone before the new ones load and the server's
## memory peaks at about one map, not two. Then start recording what the build asks for.
static func begin_model_usage(map_key: int) -> int:
	var keep: Dictionary = _map_models.get(map_key, {})
	var freed := 0
	for id: int in _model_scenes.keys():
		if not keep.has(id):
			_model_scenes.erase(id)
			freed += 1
	_models_in_use = {}
	return freed


## After the build: remember what this map used, and drop anything else still cached. A model asked
## for later (a disguise or clone from another map) just loads again.
static func end_model_usage(map_key: int) -> int:
	_map_models[map_key] = _models_in_use.duplicate()
	var freed := 0
	for id: int in _model_scenes.keys():
		if not _models_in_use.has(id):
			_model_scenes.erase(id)
			freed += 1
	return freed


static func _model_scene(id: int) -> PackedScene:
	_models_in_use[id] = true
	if _model_scenes.has(id):
		return _model_scenes[id]
	var scene: PackedScene = null
	var path := model_path(id)
	if _warm_requested.has(path):
		scene = ResourceLoader.load_threaded_get(path) as PackedScene
		_warm_collected[path] = true
	elif not OS.get_cmdline_user_args().has("--no-prop-models") and ResourceLoader.exists(path):
		scene = load(path) as PackedScene
	_model_scenes[id] = scene
	return scene


static func _mesh_aabb(node: Node, xf: Transform3D, acc: Array) -> void:
	var here := xf * (node as Node3D).transform if node is Node3D else xf
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		var box: AABB = here * (node as MeshInstance3D).mesh.get_aabb()
		acc[0] = box if acc[0] == null else (acc[0] as AABB).merge(box)
	for c in node.get_children():
		_mesh_aabb(c, here, acc)


static func _ratio(a: float, b: float) -> float:
	return maxf(a, b) / maxf(minf(a, b), 0.001)


static func _make_model_visual(id: int, scene: PackedScene) -> Node3D:
	var model := scene.instantiate() as Node3D
	if not _model_fit.has(id):
		var r: Vector3 = PROPS[id].get("model_rot", Vector3.ZERO)
		var rot := Transform3D(Basis.from_euler(r * (PI / 180.0)), Vector3.ZERO)
		var acc: Array = [null]
		_mesh_aabb(model, rot * model.transform.affine_inverse(), acc)
		var box: AABB = acc[0] if acc[0] != null else AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE)
		var s: Vector3 = PROPS[id]["size"]
		# Long side along the wrong horizontal axis (e.g. a car generated sideways)? Turn it 90°.
		if _ratio(box.size.x, box.size.z) > 1.25 				and _ratio(s.x, s.z) > 1.25 and (box.size.x > box.size.z) != (s.x > s.z):
			rot = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO) * rot
			acc = [null]
			_mesh_aabb(model, rot * model.transform.affine_inverse(), acc)
			box = acc[0]
		var k := Vector3(s.x / maxf(box.size.x, 0.001), s.y / maxf(box.size.y, 0.001), s.z / maxf(box.size.z, 0.001))
		var centre := box.get_center()
		var fit := Transform3D(Basis.from_scale(k), Vector3(-centre.x * k.x, -box.position.y * k.y, -centre.z * k.z))
		_model_fit[id] = fit * rot * model.transform.affine_inverse()
		_finish_model(id, model, maxf(k.x, maxf(k.y, k.z)))
	var holder := Node3D.new()
	holder.name = "Visual"
	model.transform = _model_fit[id] * model.transform
	holder.add_child(model)
	if str(PROPS[id]["name"]) == "Floor Mirror" and DisplayServer.get_name() != "headless":
		var glass := Mirrors.pane(Vector2(0.238, 1.31)) # over the model's own pane, which leans a little
		glass.transform = Transform3D(Basis(Vector3.RIGHT, 0.1022), Vector3(0.0015, 0.9, 0.0875))
		holder.add_child(glass)
	return holder


## The finish depends on the graphics quality: work it out again for the next map.
static func refresh_graphics() -> void:
	_model_fit.clear()
	_label_mats.clear()


## material (PropFeel) -> [roughness, metallic, specular, bump texture, bumps per metre, bump strength]
const FINISH := {
	"wood": [0.66, 0.0, 0.3, "wood", 1.2, 0.3], "cloth": [0.95, 0.0, 0.2, "fabric", 3.0, 0.6],
	"paper": [0.88, 0.0, 0.2, "plaster", 1.5, 0.2], "glass": [0.3, 0.05, 0.55, "", 0.0, 0.0],
	"ceramic": [0.22, 0.0, 0.55, "", 0.0, 0.0], "plant": [0.8, 0.0, 0.3, "", 0.0, 0.0],
	"plastic": [0.42, 0.0, 0.45, "painted_metal", 1.6, 0.18], "metal": [0.4, 0.25, 0.55, "painted_metal", 1.2, 0.2],
}


## The models came with one flat finish (all equally dull). Give each the shine of what it is made of,
## and the bigger ones a fine grain or weave (1.22.0). The material is shared by every copy of the prop,
## so real and fake props always match.
static func _finish_model(id: int, model: Node, per_unit: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var f: Array = FINISH.get(PropFeel.material(id), FINISH["plastic"])
	var s: Vector3 = PROPS[id]["size"]
	var big := maxf(s.x, maxf(s.y, s.z)) > 0.5
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if m == null or m.emission_enabled or m.roughness_texture != null:
				continue
			m.roughness = f[0]
			m.metallic = f[1]
			m.metallic_specular = f[2]
			if m.resource_name == "label": # printed paper round a tin
				m.roughness = 0.55
				m.metallic = 0.0
				continue
			var bumpy: bool = big and f[3] != "" and Materials.quality() >= Materials.QUALITY_MEDIUM
			m.detail_enabled = bumpy
			if bumpy:
				m.normal_enabled = true
				m.normal_scale = float(f[5]) * (1.0 if Materials.quality() >= Materials.QUALITY_HIGH else 0.6)
				m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
				m.detail_normal = Materials._normal_texture(f[3])
				m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
				m.uv2_triplanar = true
				m.uv2_scale = Vector3.ONE * float(f[4]) * per_unit


const LABELLED := "Can Stack" # the prop that comes with one of LABELS labels (1.23.0: every tin was the same)
const LABELS := 6
static var _label_mats := {}


## Which label a fake or look-alike tin standing at `at` has. Mixed up, with no pattern along a shelf: a player
## disguised as a tin gets one by chance as well (player_label), so a label never tells who is who.
static func label_at(at: Vector3) -> int:
	return posmod(hash([roundi(at.x * 20.0), roundi(at.y * 20.0), roundi(at.z * 20.0)]), LABELS)


static func has_label(form: int) -> bool:
	return form >= 0 and str(PROPS[form]["name"]) == LABELLED


## The label a player's tin disguise has: another one each round, the same on every screen.
static func player_label(peer: int, round_no: int, form: int) -> int:
	if not has_label(form):
		return 0
	return posmod(hash([peer, round_no, "label"]), LABELS)


## Gives every "label" surface under `n` label number `label` (only tins have one).
static func set_label(n: Node, label: int) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if m == null or m.resource_name != "label":
				continue
			var key := [m, label]
			if not _label_mats.has(key):
				var other := m.duplicate() as StandardMaterial3D
				other.uv1_offset.y += float(label) / LABELS
				_label_mats[key] = other
			mi.set_surface_override_material(i, _label_mats[key])
	for c in n.get_children():
		set_label(c, label)


## The prop's look as a Node3D (origin at the floor, centred). Shared meshes/materials.
## `label` = which label a tin has (see label_at and player_label); other props have none.
static func make_visual(id: int, label := 0) -> Node3D:
	var vis := _visual(id)
	if label > 0 and has_label(id):
		set_label(vis, label)
	return vis


static func _visual(id: int) -> Node3D:
	if _bare_visuals(): # practice-bot process: nobody sees it, skip loading ~400 MB of models
		var bare := Node3D.new()
		bare.name = "Visual"
		return bare
	var d: Dictionary = PROPS[id]
	var scene := _model_scene(id)
	if scene != null:
		return _make_model_visual(id, scene)
	return make_parts_visual(id)


static var _bare := -1


static func _bare_visuals() -> bool:
	if _bare < 0:
		_bare = 1 if DisplayServer.get_name() == "headless" and OS.get_cmdline_user_args().has("--practice-bot") else 0
	return _bare == 1


## The primitive `parts` look, ignoring any model file (used as the fallback and for previews).
static func make_parts_visual(id: int) -> Node3D:
	var d: Dictionary = PROPS[id]
	var root := Node3D.new()
	root.name = "Visual"
	var parts: Array = d.get("parts", [])
	if parts.is_empty():
		var s: Vector3 = d["size"]
		var kind: String = "frustum" if d["shape"] == "cone" else str(d["shape"])
		var sz := Vector3(s.x, s.y, 0.03) if kind == "frustum" else s
		parts = [{"s": kind, "size": sz, "pos": Vector3(0, s.y * 0.5, 0), "color": d["color"]}]
	for part: Dictionary in parts:
		var mi := MeshInstance3D.new()
		mi.mesh = part_mesh(str(part["s"]), part["size"])
		mi.material_override = color_material(part["color"], bool(part.get("emit", false)), str(part.get("mat", "")))
		mi.position = part["pos"]
		if part.has("rot"):
			mi.rotation_degrees = part["rot"]
		root.add_child(mi)
	return root


static func part_mesh(kind: String, s: Vector3) -> Mesh:
	var key := "%s|%s" % [kind, s]
	if _meshes.has(key):
		return _meshes[key]
	var m: Mesh
	match kind:
		"box":
			var b := BoxMesh.new()
			b.size = s
			m = b
		"cyl", "frustum":
			var c := CylinderMesh.new()
			c.bottom_radius = s.x * 0.5
			c.top_radius = s.z * 0.5
			c.height = s.y
			c.radial_segments = 24
			m = c
		"sphere":
			var sp := SphereMesh.new()
			sp.radius = s.x * 0.5
			sp.height = s.y
			sp.radial_segments = 24
			sp.rings = 12
			m = sp
	_meshes[key] = m
	return m


## Collision shape (simple, matches `size`), origin at its centre.
static func shape(id: int) -> Shape3D:
	if _shapes.has(id):
		return _shapes[id]
	var d: Dictionary = PROPS[id]
	var s: Vector3 = d["size"]
	var out: Shape3D
	match d["shape"]:
		"box":
			var b := BoxShape3D.new()
			b.size = s
			out = b
		"cyl", "cone":
			var c := CylinderShape3D.new()
			c.radius = s.x * 0.5
			c.height = s.y
			out = c
		"sphere":
			var sp := SphereShape3D.new()
			sp.radius = s.x * 0.5
			out = sp
	_shapes[id] = out
	return out


static func color_material(color: Color, emit := false, mat := "") -> Material:
	var kind := mat if mat != "" else "painted"
	return Materials.surface(kind, color, false, 1.2 if emit else 0.0)


## Hunter character models (built by tools/blender/build_hunters.py). Each GLB has the same top-level
## layout as the box human below (Torso, Hips, Neck, Head, ArmL/ArmR/LegL/LegR pivots). Only append:
## the index is synced as player `look`.
const HUNTER_MODELS := [
	"res://assets/hunters/hunter_tie.glb",
	"res://assets/hunters/hunter_tee.glb",
]
static var _hunter_scenes := {}
## The Last Stand character the lone armed prop turns into (same node layout as the hunters).
const LASTSTAND_MODEL := "res://assets/hunters/laststand.glb"
static var _laststand_scene: PackedScene


## The character model for a hunter `look`; -1 = the Last Stand sniper.
static func character_scene(look: int) -> PackedScene:
	if look < 0:
		if _laststand_scene == null:
			_laststand_scene = load(LASTSTAND_MODEL)
		return _laststand_scene
	look = clampi(look % INFECTED_LOOK, 0, HUNTER_MODELS.size() - 1)
	if not _hunter_scenes.has(look):
		_hunter_scenes[look] = load(HUNTER_MODELS[look])
	return _hunter_scenes[look]


## The Last Stand sniper character, holding the rifle.
static func make_laststand_visual() -> HunterBody:
	return HunterBody.make(character_scene(-1), 2)


const INFECTED_LOOK := 100 # added to a hunter's look: it was a prop until it was infected (a sick green shirt)
const INFECTED_SHIRT := Color(0.42, 0.78, 0.12)


## A hunter with character model `look`. `gun`: 0 = AK-47, 1 = shotgun (so others see what it holds).
static func make_hunter_visual(look: int, gun := 0) -> HunterBody:
	var b := HunterBody.make(character_scene(maxi(look, 0)), gun)
	if look >= INFECTED_LOOK and DisplayServer.get_name() != "headless":
		b.tint(INFECTED_SHIRT)
	return b


## Shirt colours in the lobby, so friends can tell each other apart.
const SHIRTS := [Color(0.78, 0.16, 0.14), Color(0.13, 0.36, 0.75), Color(0.95, 0.72, 0.12), Color(0.16, 0.55, 0.28),
	Color(0.52, 0.24, 0.66), Color(0.93, 0.45, 0.12), Color(0.1, 0.6, 0.63), Color(0.88, 0.42, 0.6),
	Color(0.86, 0.86, 0.83), Color(0.4, 0.27, 0.18)]


## Someone waiting in the lobby: one of the same characters, empty hands, a dyed shirt.
static func make_lobby_visual(slot: int) -> HunterBody:
	var scenes := HUNTER_MODELS + [LASTSTAND_MODEL]
	var pick := slot % scenes.size()
	var b: HunterBody
	if pick < HUNTER_MODELS.size():
		b = make_hunter_visual(pick, -1)
	else:
		b = HunterBody.make(character_scene(-1), -1) # (making the rifle too and throwing it away took 36 ms)
	if DisplayServer.get_name() != "headless":
		b.tint(SHIRTS[slot % SHIRTS.size()])
	b.idle_style = slot % 3
	return b


static func human_shape() -> Shape3D:
	if not _shapes.has("human"):
		var c := CapsuleShape3D.new()
		c.radius = 0.4
		c.height = 1.8
		_shapes["human"] = c
	return _shapes["human"]


static func human_crouch_shape() -> Shape3D:
	if not _shapes.has("human_crouch"):
		var c := CapsuleShape3D.new()
		c.radius = 0.4
		c.height = 1.1
		_shapes["human_crouch"] = c
	return _shapes["human_crouch"]
