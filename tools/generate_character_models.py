# SCP Multiplayer — procedural rounded character generator
# Run with Blender 4.x:
#   blender --background --python tools/generate_character_models.py
# Exports one GLB per role into res://assets/models/generated (relative to this script's project root).

import bpy
import math
import os
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT_DIR = os.path.join(ROOT, "assets", "models", "generated")
os.makedirs(OUT_DIR, exist_ok=True)

def mat(name, color, roughness=0.78, metallic=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1.0)
    m.use_nodes = True
    bs = m.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value = (*color, 1.0)
    bs.inputs["Roughness"].default_value = roughness
    bs.inputs["Metallic"].default_value = metallic
    return m

MATS = {
    "orange": mat("Uniform — D-class orange", (0.78, 0.19, 0.045)),
    "orange_light": mat("Uniform — orange highlights", (0.98, 0.36, 0.09)),
    "skin": mat("Skin", (0.55, 0.32, 0.20)),
    "hair": mat("Hair", (0.055, 0.035, 0.025)),
    "black": mat("Boots and dark details", (0.025, 0.032, 0.042), 0.55),
    "eyes": mat("Eyes", (0.012, 0.014, 0.018), 0.3),
    "white": mat("Eye highlights", (0.92, 0.88, 0.78), 0.35),
    "metal": mat("Brushed metal", (0.22, 0.25, 0.28), 0.35, 0.65),
    "patch": mat("Identification patch", (0.12, 0.16, 0.19)),
    "gold": mat("Patch lettering", (0.95, 0.68, 0.20), 0.45, 0.25),
    "navy": mat("Security navy", (0.035, 0.075, 0.13)),
    "lab": mat("Lab coat", (0.78, 0.84, 0.86)),
    "green": mat("Rebel olive", (0.18, 0.23, 0.12)),
    "red": mat("Rebel red trim", (0.45, 0.055, 0.045)),
    "suit": mat("Foundation director suit", (0.018, 0.022, 0.03), 0.52),
    "shirt": mat("Director shirt", (0.78, 0.81, 0.84)),
    "tie": mat("Director tie", (0.035, 0.045, 0.06)),
    "scarf": mat("Rebel leader scarf", (0.055, 0.06, 0.065)),
}

def rounded_box(name, loc, scale, material, bevel=0.07, segments=3):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    o = bpy.context.object
    o.name = name
    o.dimensions = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.materials.append(material)
    if bevel > 0:
        mod = o.modifiers.new("Soft rounded edges", "BEVEL")
        mod.width = bevel
        mod.segments = segments
        mod.limit_method = "ANGLE"
        mod2 = o.modifiers.new("Weighted corner normals", "WEIGHTED_NORMAL")
    return o

def sphere(name, loc, scale, material):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, location=loc)
    o = bpy.context.object
    o.name = name
    o.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.materials.append(material)
    for p in o.data.polygons:
        p.use_smooth = True
    return o

def build_character(role):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)

    if role == "D-Class":
        uniform, trim = MATS["orange"], MATS["orange_light"]
        shirt = MATS["orange"]
    elif role == "Scientist":
        uniform, trim, shirt = MATS["lab"], MATS["navy"], MATS["lab"]
    elif role == "Security":
        uniform, trim, shirt = MATS["navy"], MATS["gold"], MATS["navy"]
    elif role == "SWAT":
        uniform, trim, shirt = MATS["black"], MATS["navy"], MATS["black"]
    elif role == "Foundation Head":
        uniform, trim, shirt = MATS["suit"], MATS["gold"], MATS["suit"]
    elif role == "Rebel Head":
        uniform, trim, shirt = MATS["green"], MATS["red"], MATS["green"]
    else:
        uniform, trim, shirt = MATS["green"], MATS["red"], MATS["green"]

    # Shared proportions: 2.05 m tall, broad readable silhouette, softly rounded block forms.
    rounded_box("Torso", (0, 0, 1.28), (0.78, 0.43, 0.78), shirt, 0.12, 5)
    rounded_box("Pelvis", (0, 0, 0.86), (0.66, 0.40, 0.28), uniform, 0.09, 4)
    sphere("Neck", (0, 0, 1.72), (0.15, 0.15, 0.16), MATS["skin"])
    rounded_box("Head", (0, -0.005, 1.91), (0.52, 0.48, 0.53), MATS["skin"], 0.13, 6)

    # Face on the -Y side.
    for x in (-0.115, 0.115):
        sphere("Eye", (x, -0.249, 1.965), (0.035, 0.018, 0.043), MATS["eyes"])
        sphere("Eye glint", (x - 0.008, -0.266, 1.979), (0.009, 0.006, 0.011), MATS["white"])
    rounded_box("Nose", (0, -0.265, 1.89), (0.065, 0.045, 0.075), MATS["skin"], 0.025, 3)
    rounded_box("Mouth", (0, -0.255, 1.825), (0.105, 0.018, 0.018), MATS["hair"], 0.008, 2)

    # Hair cap and role-specific leader hairstyles.
    if role == "Foundation Head":
        sphere("Director swept hair", (0, 0.02, 2.14), (0.28, 0.25, 0.14), MATS["hair"])
        rounded_box("Director side hair", (0, 0.0, 2.07), (0.54, 0.43, 0.16), MATS["hair"], 0.06, 4)
    elif role == "Rebel Head":
        sphere("Rebel leader hair", (0, 0.02, 2.14), (0.29, 0.25, 0.16), MATS["hair"])
        for x in (-0.24, 0.24):
            rounded_box("Messy hair lock", (x, -0.02, 2.10), (0.12, 0.40, 0.23), MATS["hair"], 0.055, 4)
    else:
        rounded_box("Hair cap", (0, 0.015, 2.16), (0.55, 0.49, 0.12), MATS["hair"], 0.07, 4)
        for x in (-0.25, 0.25):
            rounded_box("Side hair", (x, 0.005, 2.045), (0.07, 0.43, 0.20), MATS["hair"], 0.035, 3)

    # Arms, articulated-looking sleeves, cuffs and hands.
    for side in (-1, 1):
        x = side * 0.52
        arm = rounded_box("Sleeve", (x, 0, 1.30), (0.27, 0.40, 0.62), uniform, 0.105, 5)
        rounded_box("Cuff", (x, -0.005, 0.985), (0.25, 0.37, 0.09), trim, 0.035, 3)
        sphere("Hand", (x, -0.005, 0.89), (0.12, 0.115, 0.13), MATS["skin"])

    # Legs and boots.
    for side in (-1, 1):
        x = side * 0.19
        rounded_box("Trouser leg", (x, 0, 0.48), (0.29, 0.37, 0.68), uniform, 0.075, 4)
        rounded_box("Boot", (x, -0.065, 0.12), (0.32, 0.48, 0.22), MATS["black"], 0.055, 4)
        rounded_box("Boot sole", (x, -0.065, 0.035), (0.33, 0.49, 0.055), MATS["metal"], 0.018, 2)

    # Uniform details: chest pockets, seams, belt, ID patch.
    rounded_box("Belt", (0, -0.222, 0.91), (0.68, 0.045, 0.085), MATS["black"], 0.02, 2)
    rounded_box("Belt buckle", (0, -0.253, 0.91), (0.11, 0.025, 0.075), MATS["metal"], 0.015, 2)
    for x in (-0.20, 0.20):
        rounded_box("Chest pocket", (x, -0.225, 1.42), (0.18, 0.045, 0.17), uniform, 0.025, 3)
        rounded_box("Pocket flap", (x, -0.253, 1.50), (0.19, 0.025, 0.045), trim, 0.012, 2)
    rounded_box("ID patch", (-0.27, -0.235, 1.55), (0.15, 0.035, 0.11), MATS["patch"], 0.018, 2)
    rounded_box("Patch bar", (-0.27, -0.257, 1.55), (0.09, 0.012, 0.018), MATS["gold"], 0.005, 2)

    if role in ("Security", "SWAT"):
        rounded_box("Tactical vest", (0, -0.245, 1.27), (0.58, 0.12, 0.48), MATS["black"], 0.055, 4)
        for x in (-0.19, 0, 0.19):
            rounded_box("Vest pouch", (x, -0.315, 1.20), (0.13, 0.07, 0.14), trim, 0.02, 2)
        rounded_box("Radio", (0.31, -0.23, 1.43), (0.10, 0.10, 0.18), MATS["metal"], 0.02, 2)
        if role == "SWAT":
            rounded_box("Helmet", (0, 0.01, 2.19), (0.59, 0.54, 0.20), MATS["black"], 0.09, 5)
            rounded_box("Visor", (0, -0.27, 2.08), (0.40, 0.045, 0.10), MATS["navy"], 0.025, 3)
        else:
            rounded_box("Cap", (0, 0, 2.18), (0.58, 0.52, 0.12), MATS["navy"], 0.06, 4)
    elif role == "Scientist":
        rounded_box("Coat front panel", (0, -0.235, 1.25), (0.30, 0.035, 0.58), MATS["lab"], 0.025, 3)
        rounded_box("Tie", (0, -0.265, 1.52), (0.055, 0.025, 0.25), MATS["navy"], 0.012, 2)
    elif role == "Rebel":
        rounded_box("Shoulder strap", (0.05, -0.245, 1.35), (0.10, 0.035, 0.58), MATS["red"], 0.02, 3)
    elif role == "Foundation Head":
        rounded_box("White dress shirt", (0, -0.247, 1.34), (0.27, 0.035, 0.52), MATS["shirt"], 0.025, 3)
        rounded_box("Black tie", (0, -0.275, 1.43), (0.065, 0.025, 0.34), MATS["tie"], 0.012, 2)
        rounded_box("Suit lapel left", (-0.16, -0.267, 1.42), (0.12, 0.035, 0.40), MATS["suit"], 0.02, 3)
        rounded_box("Suit lapel right", (0.16, -0.267, 1.42), (0.12, 0.035, 0.40), MATS["suit"], 0.02, 3)
        rounded_box("Foundation insignia", (-0.23, -0.30, 1.48), (0.11, 0.018, 0.11), MATS["gold"], 0.025, 3)
    elif role == "Rebel Head":
        rounded_box("Rebel scarf", (0, -0.01, 1.72), (0.56, 0.48, 0.16), MATS["scarf"], 0.07, 4)
        rounded_box("Red rebel armband", (0.55, -0.01, 1.32), (0.035, 0.38, 0.15), MATS["red"], 0.012, 2)
        rounded_box("Cross chest strap", (0.08, -0.29, 1.30), (0.10, 0.035, 0.58), MATS["black"], 0.02, 3)
        rounded_box("Rebel emblem", (-0.20, -0.30, 1.48), (0.14, 0.02, 0.13), MATS["red"], 0.025, 3)

    # Apply modifiers for clean export and join all meshes into one named mesh per character.
    bpy.ops.object.select_all(action="SELECT")
    for obj in bpy.context.selected_objects:
        if obj.type == "MESH":
            bpy.context.view_layer.objects.active = obj
            for mod in list(obj.modifiers):
                bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
    bpy.ops.object.join()
    character = bpy.context.object
    character.name = role.replace("-", "_") + "_Character"
    character.location = (0, 0, 0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR", center="MEDIAN")

    # Export an independently usable GLB.
    bpy.ops.object.select_all(action="DESELECT")
    character.select_set(True)
    bpy.context.view_layer.objects.active = character
    safe = role.lower().replace("-", "_").replace(" ", "_")
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(OUT_DIR, safe + ".glb"),
        export_format="GLB",
        use_selection=True,
        export_apply=True,
    )

for role_name in ("D-Class", "Scientist", "Security", "SWAT", "Rebel", "Foundation Head", "Rebel Head"):
    build_character(role_name)

print("Exported seven SCP Multiplayer character GLBs to:", OUT_DIR)
