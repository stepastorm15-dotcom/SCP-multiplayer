extends Node3D
## Creates a small local population for the first facility blockout.

const NPC_SCRIPT := preload("res://scripts/facility_npc.gd")

@export var enabled := true
@export_range(0, 8) var per_role := 2

func _ready() -> void:
	if not enabled:
		return
	_spawn_group("d_class", "D-класс", Vector3(-13, 0.9, 0), Vector2(5.0, 4.5))
	_spawn_group("scientist", "Учёный", Vector3(5, 0.9, -9), Vector2(4.5, 2.8))
	_spawn_group("security", "Охрана", Vector3(5, 0.9, 8), Vector2(4.5, 2.8))
	_spawn_group("swat", "Спецназ", Vector3(19, 0.9, 0), Vector2(2.5, 5.0))

func _spawn_group(role_id: String, role_title: String, center: Vector3, extents: Vector2) -> void:
	for index in range(per_role):
		var npc := CharacterBody3D.new()
		npc.set_script(NPC_SCRIPT)
		npc.name = "%s_%d" % [role_id, index + 1]
		npc.position = center + Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0))
		npc.set("role_id", role_id)
		npc.set("display_name", role_title + " " + str(index + 1))
		npc.set("patrol_center", center)
		npc.set("patrol_half_extents", extents)
		npc.set("move_speed", 1.7 if role_id == "d_class" else 2.0)
		add_child(npc)
