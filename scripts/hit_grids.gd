class_name HitGrids
extends Resource
## What each prop is solid in, for bullets: made by tools/hit_shape_build.gd, read by HitShape.
## prop name -> [nx, ny, nz, bits (x + nx * (z + nz * y)), where to aim (from the floor point under it)]

@export var grids := {}
