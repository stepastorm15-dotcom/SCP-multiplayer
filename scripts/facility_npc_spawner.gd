extends Node3D
## Creates a small local population for the first facility blockout.

const NPC_SCRIPT := preload("res://scripts/facility_npc.gd")

@export var enabled := true
@export_range(0, 8) var per_role := 2

var night_lockdown_active := false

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

## Local prototype: scientists can call nearby security NPCs for assistance.
func alert_security(source_npc: Node3D, incident_position: Vector3 = Vector3.ZERO) -> void:
	var response_position := incident_position if incident_position != Vector3.ZERO else source_npc.global_position
	var responders := 0
	for child in get_children():
		if child == source_npc or not child.has_method("show_dialogue"):
			continue
		var role := str(child.get("role_id"))
		if role == "security" or role == "swat":
			child.show_dialogue("Получен вызов! Проверяю ситуацию.", 4.0)
			if child.has_method("respond_to_alert"):
				child.respond_to_alert(response_position)
			responders += 1
	if responders == 0:
		source_npc.show_dialogue("Вызов отправлен, но охрана пока недоступна.", 4.0)


## Local night routine: D-class NPCs are directed back into their block.
func set_night_lockdown(hour: int, minute: int, is_night: bool) -> void:
	var should_lock := is_night and hour >= 0 and hour < 6
	if should_lock == night_lockdown_active:
		return
	night_lockdown_active = should_lock
	for door in get_tree().get_nodes_in_group("d_class_cell_doors"):
		if door.has_method("set_locked"):
			door.set_locked(night_lockdown_active)
	if not night_lockdown_active:
		for child in get_children():
			if child.has_method("stop_player_escort"):
				child.stop_player_escort()
			if child.has_method("show_dialogue") and str(child.get("role_id")) == "d_class":
				child.show_dialogue("Утро. Ночное ограничение снято.", 3.0)
		return
	for player in get_tree().get_nodes_in_group("players"):
		if not player is Node3D:
			continue
		if str(player.get("player_class_id")) == "d_class" or str(player.get("player_class_id")) == "rebel":
			var cell_z_values := [-4.5, 0.0, 4.5]
			var nearest_z: float = cell_z_values[0]
			for cell_z in cell_z_values:
				if absf(player.global_position.z - float(cell_z)) < absf(player.global_position.z - nearest_z):
					nearest_z = float(cell_z)
			if player.has_method("begin_night_escort"):
				player.begin_night_escort(Vector3(-18.0, player.global_position.y, nearest_z))
			for guard in get_children():
				if str(guard.get("role_id")) == "security" and guard.has_method("start_player_escort"):
					guard.start_player_escort(player)
					break
	for child in get_children():
		if not child.has_method("show_dialogue"):
			continue
		var role := str(child.get("role_id"))
		if role == "d_class":
			child.return_to_d_block(Vector3(-18.0, 0.9, [-4.5, 0.0, 4.5][randi_range(0, 2)]))
		elif role == "security" or role == "swat":
			child.show_dialogue("Ночное ограничение активировано. Проверяю блок D.", 4.0)
	for child in get_children():
		if child.has_method("show_dialogue") and str(child.get("role_id")) == "security":
			child.show_dialogue("Проверяю блок D и сопровождаю нарушителей.", 4.0)
			if not is_instance_valid(child.get("escort_target")):
				child.respond_to_alert(Vector3(-16.0, 0.9, 0.0))
