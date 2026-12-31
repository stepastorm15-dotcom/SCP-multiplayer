extends Node3D
## Spawns the first two contained SCP encounters in the local facility.

const SCP_SCRIPT := preload("res://scripts/scp_entity.gd")

func _ready() -> void:
	_spawn_scp("SCP-096", Vector3(25.5, 0.0, -3.2))
	_spawn_scp("SCP-173", Vector3(32.5, 0.0, 3.2))

func _spawn_scp(scp_id: String, spawn_position: Vector3) -> void:
	var entity := Node3D.new()
	entity.name = scp_id.replace("-", "_")
	entity.set_script(SCP_SCRIPT)
	entity.set("scp_id", scp_id)
	entity.position = spawn_position
	add_child(entity)
