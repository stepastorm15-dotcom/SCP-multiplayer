extends Node
## Local autosave prototype. Cloud sync will be added with the account backend later.

const AUTOSAVE_INTERVAL := 1.0
const SLOT_CONFIG_PATH := "user://scp_save_slots.cfg"
const SLOT_COUNT := 3

var current_slot := 1
var _autosave_timer := 0.0
var _loaded_player_ids: Dictionary = {}

func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(SLOT_CONFIG_PATH) == OK:
		current_slot = clampi(int(config.get_value("save", "selected_slot", 1)), 1, SLOT_COUNT)
	var legacy_path := "user://scp_multiplayer_save.json"
	if not has_save(1) and FileAccess.file_exists(legacy_path):
		var legacy := FileAccess.open(legacy_path, FileAccess.READ)
		if legacy != null:
			var migrated := FileAccess.open(_slot_path(1), FileAccess.WRITE)
			if migrated != null:
				migrated.store_string(legacy.get_as_text())
				migrated.close()
			legacy.close()

func select_slot(slot: int) -> void:
	current_slot = clampi(slot, 1, SLOT_COUNT)
	var config := ConfigFile.new()
	config.set_value("save", "selected_slot", current_slot)
	config.save(SLOT_CONFIG_PATH)

func has_save(slot: int) -> bool:
	return FileAccess.file_exists(_slot_path(slot))

func get_slot_name(slot: int) -> String:
	var config := ConfigFile.new()
	if config.load(SLOT_CONFIG_PATH) == OK:
		return str(config.get_value("names", str(clampi(slot, 1, SLOT_COUNT)), "Слот %d" % slot))
	return "Слот %d" % slot

func rename_slot(slot: int, new_name: String) -> bool:
	var clean_name := new_name.strip_edges()
	if clean_name.is_empty():
		return false
	var config := ConfigFile.new()
	config.load(SLOT_CONFIG_PATH)
	config.set_value("names", str(clampi(slot, 1, SLOT_COUNT)), clean_name.substr(0, 24))
	return config.save(SLOT_CONFIG_PATH) == OK

func delete_slot(slot: int) -> bool:
	var path := _slot_path(slot)
	if not FileAccess.file_exists(path):
		return true
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK

func _slot_path(slot: int) -> String:
	return "user://scp_multiplayer_slot_%d.json" % clampi(slot, 1, SLOT_COUNT)

func _process(delta: float) -> void:
	_autosave_timer += delta
	if _autosave_timer < AUTOSAVE_INTERVAL:
		return
	_autosave_timer = 0.0
	var players := get_tree().get_nodes_in_group("players")
	if players.is_empty():
		return
	var player := players[0]
	if not is_instance_valid(player):
		return
	if not _loaded_player_ids.has(player.get_instance_id()):
		_restore_player(player)
		_loaded_player_ids[player.get_instance_id()] = true
	_save_player(player)

func _save_player(player: Node3D) -> void:
	var data: Dictionary = {
		"version": 1,
		"class_id": str(player.get("player_class_id")),
		"position": [player.global_position.x, player.global_position.y, player.global_position.z],
		"rotation_y": player.rotation.y,
		"health": int(player.get("current_health"))
	}
	var inventory = player.get("inventory")
	if inventory != null:
		data["access_level"] = int(inventory.get("access_level"))
		var items = inventory.get("items")
		if items is Array:
			data["items"] = items
	var file := FileAccess.open(_slot_path(current_slot), FileAccess.WRITE)
	if file == null:
		push_warning("Не удалось открыть файл локального сохранения: " + str(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(data))
	file.close()

func _restore_player(player: Node3D) -> void:
	if not has_save(current_slot):
		return
	var file := FileAccess.open(_slot_path(current_slot), FileAccess.READ)
	if file == null:
		push_warning("Не удалось прочитать локальное сохранение.")
		return
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary or int(parsed.get("version", 0)) != 1:
		push_warning("Файл сохранения повреждён или имеет неподдерживаемую версию.")
		return
	var class_id := str(parsed.get("class_id", "d_class"))
	if player.has_method("apply_class"):
		player.apply_class(class_id)
	var saved_position = parsed.get("position", [])
	if saved_position is Array and saved_position.size() == 3:
		player.global_position = Vector3(float(saved_position[0]), float(saved_position[1]), float(saved_position[2]))
	player.rotation.y = float(parsed.get("rotation_y", player.rotation.y))
	player.set("current_health", clampi(int(parsed.get("health", 100)), 1, int(player.get("max_health"))))
	var inventory = player.get("inventory")
	if inventory != null:
		inventory.set("access_level", int(parsed.get("access_level", inventory.get("access_level"))))
		var saved_items = parsed.get("items", [])
		if saved_items is Array:
			inventory.set("items", saved_items.duplicate())
	if player.has_method("_refresh_inventory"):
		player._refresh_inventory()
