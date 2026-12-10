# Tripo exports GLBs with EXT_meshopt_compression, which Godot cannot import. Re-save them plain:
# blender -b --python tools/blender/decompress_glb.py -- in.glb assets/props/<prop_name>.glb
import bpy, sys, os
src, dst = sys.argv[sys.argv.index("--")+1:][:2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
print("OBJECTS", [(o.name, o.type) for o in bpy.context.scene.objects])
bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', export_draco_mesh_compression_enable=False)
