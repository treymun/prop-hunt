class_name BreakData
extends Resource
## The pieces one prop breaks into (1.29.0): cut beforehand by tools/blender/break_props.py, packed by tools/break_pack.gd, flown by PropBreak.
## Every piece is closed and lies round its own middle; the mesh holds all of them, one surface per look of the prop.
##   COLOR: rgb = tint of an inside, a = which inside (0 = the prop's own picture, else a layer of assets/breaks/insides.png, with UV / 8)
##   CUSTOM0: x = which piece

const DIR := "res://assets/breaks/"
const POINTS := 8 # corners of each piece that touch the floor

@export var mesh: ArrayMesh
@export var centre := PackedVector3Array() # where each piece sits in the whole prop (origin on the floor)
@export var reach := PackedFloat32Array() # how far its furthest corner is
@export var mass := PackedFloat32Array()
@export var spread := PackedFloat32Array() # how far out its weight sits (radius of gyration)
@export var stuff := PackedByteArray() # what it is made of: a row of PropBreak.STUFF
@export var tone := PackedColorArray() # its colour on the whole, for the crumbs
@export var points := PackedVector3Array() # POINTS per piece, around its middle
@export var bow_turn := PackedVector4Array() # how metal, cardboard ... buckle once they are loose: along, across and up of each piece (a quaternion)
@export var bow_shape := PackedVector4Array() # half its length, half its width, how much, a number to vary it: see bow() in PropBreak.SHADER


static func path(id: int) -> String:
	return DIR + PropLibrary.prop_name(id).to_lower().replace(" ", "_") + ".res"


static func surface(at: PackedVector3Array, normal: PackedVector3Array, uv: PackedVector2Array, color: PackedColorArray, piece: PackedInt32Array, index: PackedInt32Array) -> Array:
	var c0 := PackedByteArray()
	c0.resize(at.size() * 4)
	for i in at.size():
		c0[i * 4] = piece[i]
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = at
	a[Mesh.ARRAY_NORMAL] = normal
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_COLOR] = color
	a[Mesh.ARRAY_CUSTOM0] = c0
	a[Mesh.ARRAY_INDEX] = index
	return a


static func add_surface(m: ArrayMesh, arrays: Array) -> void:
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT))
