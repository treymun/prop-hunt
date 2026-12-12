"""Builds assets/props/can_stack.glb (1.23.0): eleven tins, seven, three and one, 0.5 x 0.6 x 0.5 m.
The label is its own material called "label" whose picture holds six strips; the game moves it down by a sixth
for each other label (PropLibrary.set_label). blender -b -P tools/blender/make_tins.py"""
import math
import os

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
R, H, SIDES = 0.0833, 0.2, 28
# radius and height of each ring from the bottom up; label between rings 3 and 4
RINGS = [(0.0, 0.004), (0.074, 0.004), (0.0765, 0.0), (R, 0.0), (R, 0.006), (0.0805, 0.011), (0.0805, 0.189), (R, 0.194), (R, 0.2), (0.0765, 0.2), (0.0745, 0.1935), (0.0, 0.1935)]
LABEL = 5

bpy.ops.wm.read_factory_settings(use_empty=True)


def material(name, picture, rough, metal):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    t = m.node_tree.nodes.new("ShaderNodeTexImage")
    t.image = bpy.data.images.load(os.path.join(HERE, "tins", picture))
    m.node_tree.links.new(t.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    return m


label, tin = material("label", "labels.png", 0.5, 0.0), material("tin", "tin.png", 0.32, 0.6)
verts, faces, uvs, mats, smooth = [], [], [], [], []


def add(cx, cy, z, turn):
    for i in range(len(RINGS) - 1):
        (r0, h0), (r1, h1) = RINGS[i], RINGS[i + 1]
        if i == 0:
            continue  # the underside is never seen
        for s in range(SIDES):
            a0, a1 = [turn + math.tau * (s + k) / SIDES for k in (0, 1)]
            quad = [(r0, h0, a0, s), (r0, h0, a1, s + 1), (r1, h1, a1, s + 1), (r1, h1, a0, s)]
            if r1 == 0:
                quad = quad[:3]
            n = len(verts)
            for r, h, a, k in quad:
                verts.append((cx + math.cos(a) * r, cy + math.sin(a) * r, z + h))
                if i == LABEL:
                    v = (h - h0) / (h1 - h0)
                    uvs.append((k / SIDES, 1.0 - (1.0 - v) / 6.0 * 0.994 - 0.0005))
                elif i >= 8:  # lid, seen from above
                    uvs.append((0.5 + math.cos(a) * r / R * 0.5, 0.5 + math.sin(a) * r / R * 0.5))
                else:
                    uvs.append((0.5 + 0.44 * math.cos(a), 0.5 + 0.44 * math.sin(a)))
            faces.append(tuple(range(n, n + len(quad))))
            mats.append(0 if i == LABEL else 1)
            smooth.append(True)


D = 2 * R
spots = [(0.0, 0.0, 0)] + [(D * math.cos(math.radians(60 * k)), D * math.sin(math.radians(60 * k)), 0) for k in range(6)]
spots += [(D / math.sqrt(3) * math.cos(math.radians(30 + 120 * k)), D / math.sqrt(3) * math.sin(math.radians(30 + 120 * k)), 1) for k in range(3)]
spots += [(0.0, 0.0, 2)]
for i, (x, y, level) in enumerate(spots):  # (the rows stand 2 cm apart, so the stack is as deep as it is wide)
    # the front of each label looks out of the stack, a little off, as people put them down
    out = math.atan2(y, x) if x or y else -math.pi / 2
    add(x * 0.998, y * 1.155, level * H, out - math.tau * 0.25 + math.sin(i * 2.4) * 0.35)

me = bpy.data.meshes.new("can_stack")
me.from_pydata(verts, [], faces)
me.materials.append(label)
me.materials.append(tin)
me.uv_layers.new(name="UVMap")
for i, uv in enumerate(uvs):
    me.uv_layers[0].data[i].uv = uv
for p, m, s in zip(me.polygons, mats, smooth):
    p.material_index, p.use_smooth = m, s
ob = bpy.data.objects.new("can_stack", me)
bpy.context.collection.objects.link(ob)
bpy.context.view_layer.objects.active = ob
ob.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.remove_doubles(threshold=0.00001)
bpy.ops.object.mode_set(mode="OBJECT")
me.set_sharp_from_angle(angle=math.radians(40))
out = os.path.join(HERE, "..", "..", "assets", "props", "can_stack.glb")
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_yup=True, export_apply=True, export_image_format="AUTO")
print("TINS", len(me.polygons), "faces", [round(v, 3) for v in ob.dimensions], os.path.getsize(out) // 1024, "KB")
