# SCP Multiplayer — six SCP entity model generator
# Requires Blender 4.x with glTF 2.0 export enabled.
# Run from the repository root:
#   blender --background --python tools/generate_scp_models.py
# Output: assets/models/scp/*.glb
#
# These are original, stylized rounded game meshes. They are static GLBs for the
# first integration pass; armatures and animation clips can be added afterward.

import bpy
import math
import os
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT_DIR = os.path.join(ROOT, "assets", "models", "scp")
os.makedirs(OUT_DIR, exist_ok=True)

def material(name, color, roughness=0.78, metallic=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    m.use_nodes = True
    bs = m.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value = (*color, 1)
    bs.inputs["Roughness"].default_value = roughness
    bs.inputs["Metallic"].default_value = metallic
    return m

M = {
    "skin": material("SCP skin — warm bronze", (0.34, 0.19, 0.12)),
    "pale": material("SCP-096 pale skin", (0.78, 0.77, 0.73)),
    "stone": material("SCP-173 warm concrete", (0.48, 0.39, 0.27)),
    "black": material("Deep charcoal cloth", (0.018, 0.022, 0.028), 0.88),
    "robe": material("Plague doctor robe", (0.035, 0.039, 0.045), 0.9),
    "metal": material("Cain brushed metal prosthetics", (0.28, 0.32, 0.35), 0.32, 0.82),
    "darkmetal": material("Dark metal joints", (0.075, 0.09, 0.10), 0.38, 0.7),
    "red": material("Painted crimson markings", (0.34, 0.025, 0.022), 0.75),
    "green": material("Statue dark green markings", (0.07, 0.12, 0.075), 0.82),
    "white": material("Mask porcelain", (0.86, 0.84, 0.77), 0.42),
    "eye": material("Eyes and recesses", (0.008, 0.009, 0.012), 0.3),
    "blue": material("Cain blue eyes", (0.045, 0.24, 0.52), 0.3),
    "orange": material("SCP-999 orange gel", (1.0, 0.27, 0.015), 0.28),
    "orange_hi": material("SCP-999 gel highlights", (1.0, 0.48, 0.045), 0.24),
    "belt": material("Dark leather", (0.045, 0.035, 0.028), 0.82),
}

def rounded_box(name, loc, scale, mat, bevel=0.07, seg=4):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    o = bpy.context.object
    o.name = name
    o.dimensions = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.materials.append(mat)
    if bevel:
        b = o.modifiers.new("Soft rounded edges", "BEVEL")
        b.width = bevel
        b.segments = seg
        b.limit_method = "ANGLE"
        o.modifiers.new("Weighted corner normals", "WEIGHTED_NORMAL")
    return o

def uv(name, loc, scale, mat, segments=24, rings=16):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, location=loc)
    o = bpy.context.object
    o.name = name
    o.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.materials.append(mat)
    for p in o.data.polygons:
        p.use_smooth = True
    return o

def cylinder(name, loc, radius, depth, mat, rotation=(0, 0, 0), vertices=20):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth,
                                        location=loc, rotation=rotation)
    o = bpy.context.object
    o.name = name
    o.data.materials.append(mat)
    bevel = o.modifiers.new("Rounded cylinder rims", "BEVEL")
    bevel.width = min(radius * 0.18, depth * 0.12)
    bevel.segments = 3
    o.modifiers.new("Weighted normals", "WEIGHTED_NORMAL")
    return o

def cone(name, loc, radius1, radius2, depth, mat, rotation=(0, 0, 0)):
    bpy.ops.mesh.primitive_cone_add(vertices=24, radius1=radius1, radius2=radius2,
                                    depth=depth, location=loc, rotation=rotation)
    o = bpy.context.object
    o.name = name
    o.data.materials.append(mat)
    bevel = o.modifiers.new("Soft cone edges", "BEVEL")
    bevel.width = 0.025
    bevel.segments = 3
    o.modifiers.new("Weighted normals", "WEIGHTED_NORMAL")
    return o

def curve_line(name, points, radius, mat):
    cu = bpy.data.curves.new(name, "CURVE")
    cu.dimensions = "3D"
    cu.bevel_depth = radius
    cu.bevel_resolution = 3
    spl = cu.splines.new("POLY")
    spl.points.add(len(points) - 1)
    for p, co in zip(spl.points, points):
        p.co = (*co, 1)
    obj = bpy.data.objects.new(name, cu)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj

def face_eyes(z=1.75, y=-0.245, mat=None, spacing=0.105, size=0.035):
    mat = mat or M["eye"]
    for x in (-spacing, spacing):
        uv("Eye", (x, y, z), (size, 0.018, size * 1.18), mat, 16, 10)

def begin():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)

def export_model(filename):
    bpy.ops.object.select_all(action="SELECT")
    meshes = [o for o in bpy.context.selected_objects if o.type == "MESH"]
    for o in meshes:
        bpy.context.view_layer.objects.active = o
        for mod in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
    bpy.ops.object.join()
    root = bpy.context.object
    root.name = os.path.splitext(filename)[0]
    root.location = (0, 0, 0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR", center="MEDIAN")
    bpy.ops.object.select_all(action="DESELECT")
    root.select_set(True)
    bpy.context.view_layer.objects.active = root
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT_DIR, filename),
                              export_format="GLB", use_selection=True, export_apply=True)

def build_096():
    begin()
    # Tall, very thin pale humanoid with long forearms and a distressed face.
    rounded_box("Narrow torso", (0, 0, 1.30), (0.48, 0.30, 0.70), M["pale"], 0.11, 5)
    rounded_box("Pelvis", (0, 0, 0.88), (0.42, 0.29, 0.24), M["pale"], 0.07, 4)
    rounded_box("Long neck", (0, 0, 1.72), (0.16, 0.16, 0.20), M["pale"], 0.05, 3)
    rounded_box("Head", (0, -0.01, 1.91), (0.40, 0.36, 0.48), M["pale"], 0.11, 5)
    for side in (-1, 1):
        x = side * 0.34
        rounded_box("Thin upper arm", (x, 0, 1.35), (0.19, 0.23, 0.48), M["pale"], 0.075, 4)
        rounded_box("Long forearm", (side * 0.39, -0.015, 0.94), (0.17, 0.20, 0.43), M["pale"], 0.065, 4)
        uv("Long hand", (side * 0.39, -0.02, 0.70), (0.10, 0.09, 0.17), M["pale"])
        rounded_box("Leg", (side * 0.13, 0, 0.46), (0.19, 0.23, 0.68), M["pale"], 0.06, 4)
        rounded_box("Foot", (side * 0.13, -0.06, 0.10), (0.22, 0.34, 0.16), M["black"], 0.045, 3)
    face_eyes(1.97, -0.195, M["red"], 0.105, 0.035)
    rounded_box("Dark open mouth", (0, -0.198, 1.83), (0.17, 0.025, 0.22), M["eye"], 0.025, 3)
    # Restrained red staining, represented as painted patches rather than gore.
    for z, w in ((1.55, 0.18), (1.38, 0.13), (1.20, 0.08)):
        rounded_box("Crimson chest stain", (0, -0.158, z), (w, 0.012, 0.10), M["red"], 0.018, 3)
    export_model("scp_096.glb")

def build_173():
    begin()
    # Compact concrete statue with its recognizable painted face.
    rounded_box("Statue body", (0, 0, 1.02), (0.48, 0.38, 1.15), M["stone"], 0.14, 6)
    uv("Rounded statue head", (0, -0.005, 1.78), (0.31, 0.29, 0.37), M["stone"])
    for side in (-1, 1):
        rounded_box("Stubby arm", (side * 0.34, 0, 1.30), (0.23, 0.31, 0.25), M["stone"], 0.09, 4)
        rounded_box("Short leg", (side * 0.14, 0, 0.32), (0.20, 0.31, 0.58), M["stone"], 0.07, 4)
    # Face paint on the front plane.
    rounded_box("Vertical red stripe", (0, -0.286, 1.79), (0.10, 0.018, 0.52), M["red"], 0.025, 3)
    for x in (-0.13, 0.13):
        uv("Black eye paint", (x, -0.286, 1.84), (0.075, 0.018, 0.09), M["eye"])
        rounded_box("Green cheek marking", (x, -0.29, 1.65), (0.09, 0.015, 0.055), M["green"], 0.018, 3)
    rounded_box("Dark nose marking", (0, -0.30, 1.68), (0.09, 0.018, 0.12), M["eye"], 0.02, 3)
    export_model("scp_173.glb")

def build_049():
    begin()
    # Hooded plague doctor, long coat, hat, and pale beaked mask.
    rounded_box("Long robe torso", (0, 0, 1.13), (0.78, 0.48, 1.20), M["robe"], 0.15, 6)
    rounded_box("Shoulder mantle", (0, 0, 1.65), (0.92, 0.52, 0.30), M["black"], 0.12, 5)
    rounded_box("Lower robe", (0, 0, 0.48), (0.76, 0.47, 0.38), M["robe"], 0.12, 5)
    for side in (-1, 1):
        rounded_box("Sleeve", (side * 0.53, 0, 1.30), (0.27, 0.43, 0.70), M["robe"], 0.11, 5)
        rounded_box("Glove", (side * 0.55, -0.02, 0.88), (0.22, 0.34, 0.22), M["black"], 0.07, 4)
        rounded_box("Boot", (side * 0.20, -0.04, 0.12), (0.27, 0.42, 0.20), M["black"], 0.06, 4)
    uv("Mask head", (0, -0.005, 1.93), (0.28, 0.27, 0.34), M["black"])
    uv("Pale beak mask", (0, -0.24, 1.91), (0.20, 0.10, 0.22), M["white"])
    cone("Long beak", (0, -0.40, 1.83), 0.12, 0.025, 0.36, M["white"], (math.pi / 2, 0, 0))
    face_eyes(2.00, -0.275, M["eye"], 0.12, 0.035)
    cylinder("Wide flat hat brim", (0, 0, 2.22), 0.48, 0.055, M["black"])
    cylinder("Hat crown", (0, 0, 2.34), 0.29, 0.22, M["black"])
    rounded_box("Robe belt", (0, -0.25, 0.82), (0.70, 0.06, 0.10), M["belt"], 0.025, 3)
    export_model("scp_049.glb")

def build_035():
    begin()
    # The mask is the entire entity: no head, body, or mannequin.
    uv("Porcelain mask shell", (0, 0, 1.35), (0.43, 0.16, 0.57), M["white"], 32, 20)
    # Raised brow and cheek contours.
    for side in (-1, 1):
        rounded_box("Eye socket shadow", (side * 0.16, -0.145, 1.48), (0.15, 0.035, 0.085), M["eye"], 0.035, 4)
        uv("Raised cheek", (side * 0.24, -0.105, 1.22), (0.13, 0.07, 0.13), M["white"])
    # Stylized smiling mouth opening.
    rounded_box("Smile opening", (0, -0.16, 1.17), (0.28, 0.035, 0.12), M["eye"], 0.055, 5)
    curve_line("Smile lower edge", [(-0.15, -0.19, 1.19), (-0.08, -0.20, 1.12),
                                    (0, -0.20, 1.10), (0.08, -0.20, 1.12),
                                    (0.15, -0.19, 1.19)], 0.018, M["white"])
    # Back straps and a small display stand are not part of the mask mesh; omit stand.
    export_model("scp_035_mask.glb")

def build_073():
    begin()
    # Cain: short dark hair, bronze skin, blue eyes, forehead rune, dark simple tunic,
    # and visibly mechanical forearms/hands and lower legs/feet.
    rounded_box("Cain tunic torso", (0, 0, 1.28), (0.70, 0.40, 0.76), M["black"], 0.11, 5)
    rounded_box("Tunic lower hem", (0, 0, 0.91), (0.72, 0.42, 0.18), M["black"], 0.06, 4)
    rounded_box("Neck", (0, 0, 1.70), (0.17, 0.16, 0.16), M["skin"], 0.04, 3)
    rounded_box("Cain head", (0, -0.005, 1.91), (0.48, 0.43, 0.52), M["skin"], 0.12, 6)
    # Short, close-cropped hair cap and side locks.
    uv("Short black hair", (0, 0.015, 2.14), (0.27, 0.23, 0.12), M["black"])
    for side in (-1, 1):
        rounded_box("Short side hair", (side * 0.235, 0, 2.06), (0.07, 0.32, 0.17), M["black"], 0.025, 3)
    face_eyes(1.96, -0.224, M["blue"], 0.11, 0.034)
    rounded_box("Forehead rune base", (0, -0.233, 2.055), (0.095, 0.018, 0.10), M["metal"], 0.015, 3)
    # Ancient rune etched as three dark strokes.
    curve_line("Rune vertical", [(0, -0.249, 2.02), (0, -0.251, 2.09)], 0.009, M["darkmetal"])
    curve_line("Rune upper bar", [(-0.035, -0.25, 2.075), (0.035, -0.25, 2.075)], 0.009, M["darkmetal"])
    curve_line("Rune lower branches", [(-0.03, -0.25, 2.035), (0, -0.25, 2.055),
                                       (0.03, -0.25, 2.035)], 0.008, M["darkmetal"])
    # Mechanical arms: upper sleeves transition into articulated metal forearms.
    for side in (-1, 1):
        x = side * 0.48
        rounded_box("Dark upper sleeve", (x, 0, 1.37), (0.23, 0.34, 0.43), M["black"], 0.07, 4)
        cylinder("Metal elbow joint", (side * 0.50, 0, 1.12), 0.105, 0.22, M["darkmetal"],
                 (0, 0, math.pi / 2))
        rounded_box("Metal forearm", (side * 0.51, -0.01, 0.94), (0.19, 0.25, 0.34), M["metal"], 0.045, 3)
        uv("Mechanical palm", (side * 0.51, -0.03, 0.76), (0.105, 0.075, 0.10), M["metal"])
        for f in range(4):
            rounded_box("Metal finger", (side * (0.44 + f * 0.045), -0.09, 0.67),
                        (0.035, 0.045, 0.13), M["metal"], 0.012, 2)
        rounded_box("Upper trouser", (side * 0.17, 0, 0.58), (0.27, 0.34, 0.43), M["black"], 0.07, 4)
        cylinder("Mechanical knee joint", (side * 0.17, 0, 0.34), 0.11, 0.25, M["darkmetal"],
                 (0, 0, math.pi / 2))
        rounded_box("Metal shin", (side * 0.17, 0, 0.20), (0.22, 0.28, 0.28), M["metal"], 0.04, 3)
        rounded_box("Metal foot", (side * 0.17, -0.08, 0.075), (0.25, 0.37, 0.12), M["darkmetal"], 0.035, 3)
    # Simple diagonal tunic sash and waist belt.
    curve_line("Cain diagonal sash", [(-0.25, -0.22, 1.55), (-0.10, -0.23, 1.36),
                                      (0.08, -0.23, 1.15), (0.22, -0.22, 1.02)],
               0.035, M["belt"])
    rounded_box("Cain belt", (0, -0.22, 0.95), (0.65, 0.05, 0.08), M["belt"], 0.02, 2)
    export_model("scp_073_cain.glb")

def build_999():
    begin()
    # Friendly orange gel creature: smooth asymmetrical blob with small arms and a face.
    uv("Main gel body", (0, 0, 0.67), (0.72, 0.46, 0.58), M["orange"], 32, 20)
    uv("Raised rounded top", (0, 0.015, 0.98), (0.52, 0.43, 0.43), M["orange"], 32, 20)
    for side in (-1, 1):
        uv("Gel arm", (side * 0.56, -0.01, 0.58), (0.25, 0.27, 0.22), M["orange_hi"])
    # Face at front (-Y).
    for x in (-0.17, 0.17):
        rounded_box("Square happy eye", (x, -0.414, 1.04), (0.085, 0.035, 0.11), M["eye"], 0.018, 3)
    curve_line("Happy smile", [(-0.16, -0.43, 0.88), (-0.08, -0.45, 0.82),
                               (0, -0.455, 0.80), (0.08, -0.45, 0.82),
                               (0.16, -0.43, 0.88)], 0.025, M["eye"])
    export_model("scp_999.glb")

BUILDERS = (build_096, build_173, build_049, build_035, build_073, build_999)
for build in BUILDERS:
    build()
print("Exported six SCP GLB models to:", OUT_DIR)
