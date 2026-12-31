extends Node
## Local autosave prototype. Cloud sync will be added with the account backend later.

const AUTOSAVE_INTERVAL := 1.0
const SLOT_CONFIG_PATH := "user://scp_save_slots.cfg"
const SLOT_COUNT := 3

signal wallet_changed(coins: int)
signal reward_earned(amount: int)

var current_slot := 1
var coins := 0
var play_seconds := 0.0
var purchased_classes: Array[String] = []
var owned_cosmetics: Array[String] = ["standard"]
var equipped_cosmetic := "standard"
var owned_accessories: Array[String] = ["none"]
var equipped_accessory := "none"
var _autosave_timer := 0.0
var _loaded_player_ids: Dictionary = {}

func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(SLOT_CONFIG_PATH) == OK:
		current_slot = clampi(int(config.get_value("save", "selected_slot", 1)), 1, SLOT_COUNT)
	_load_wallet_state()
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
	_load_wallet_state()

func get_accessory_price(accessory_id: String) -> int:
	match accessory_id:
		"radio_pack": return 350
		"visor": return 500
		"foundation_badge": return 750
	return -1

func owns_accessory(accessory_id: String) -> bool:
	return accessory_id in owned_accessories

func purchase_accessory(accessory_id: String) -> bool:
	var price := get_accessory_price(accessory_id)
	if price < 0 or owns_accessory(accessory_id) or coins < price:
		return false
	coins -= price
	owned_accessories.append(accessory_id)
	_persist_wallet_state()
	wallet_changed.emit(coins)
	return true

func equip_accessory(accessory_id: String) -> bool:
	if not owns_accessory(accessory_id):
		return false
	equipped_accessory = accessory_id
	_persist_wallet_state()
	return true

func get_cosmetic_price(cosmetic_id: String) -> int:
	match cosmetic_id:
		"blue_uniform": return 250
		"forest_uniform": return 400
		"gold_trim": return 600
	return -1

func owns_cosmetic(cosmetic_id: String) -> bool:
	return cosmetic_id in owned_cosmetics

func purchase_cosmetic(cosmetic_id: String) -> bool:
	var price := get_cosmetic_price(cosmetic_id)
	if price < 0 or owns_cosmetic(cosmetic_id) or coins < price:
		return false
	coins -= price
	owned_cosmetics.append(cosmetic_id)
	_persist_wallet_state()
	wallet_changed.emit(coins)
	return true

func equip_cosmetic(cosmetic_id: String) -> bool:
	if not owns_cosmetic(cosmetic_id):
		return false
	equipped_cosmetic = cosmetic_id
	_persist_wallet_state()
	return true

func get_class_price(class_id: String) -> int:
	match class_id:
		"foundation_head":
			return 10000
		"rebel_head":
			return 5000
	return -1

func owns_class(class_id: String) -> bool:
	return class_id in purchased_classes

func purchase_class(class_id: String) -> bool:
	var price := get_class_price(class_id)
	if price < 0 or owns_class(class_id) or coins < price:
		return false
	coins -= price
	purchased_classes.append(class_id)
	_persist_wallet_state()
	wallet_changed.emit(coins)
	return true

func _load_wallet_state() -> void:
	var config := ConfigFile.new()
	if config.load(SLOT_CONFIG_PATH) != OK:
		coins = 0
		play_seconds = 0.0
		purchased_classes.clear()
		owned_cosmetics = ["standard"]
		equipped_cosmetic = "standard"
		owned_accessories = ["none"]
		equipped_accessory = "none"
		return
	var key := str(current_slot)
	coins = maxi(0, int(config.get_value("wallet", key, 0)))
	play_seconds = clampf(float(config.get_value("play_seconds", key, 0.0)), 0.0, 59.99)
	purchased_classes.clear()
	owned_cosmetics.clear()
	owned_accessories.clear()
	var saved_accessories = config.get_value("owned_accessories", key, ["none"])
	if saved_accessories is Array:
		for accessory_id in saved_accessories:
			if str(accessory_id) in ["none", "radio_pack", "visor", "foundation_badge"] and str(accessory_id) not in owned_accessories:
				owned_accessories.append(str(accessory_id))
	if "none" not in owned_accessories:
		owned_accessories.append("none")
	equipped_accessory = str(config.get_value("equipped_accessory", key, "none"))
	if equipped_accessory not in owned_accessories:
		equipped_accessory = "none"
	var saved_cosmetics = config.get_value("owned_cosmetics", key, ["standard"])
	if saved_cosmetics is Array:
		for cosmetic_id in saved_cosmetics:
			if str(cosmetic_id) in ["standard", "blue_uniform", "forest_uniform", "gold_trim"] and str(cosmetic_id) not in owned_cosmetics:
				owned_cosmetics.append(str(cosmetic_id))
	if "standard" not in owned_cosmetics:
		owned_cosmetics.append("standard")
	equipped_cosmetic = str(config.get_value("equipped_cosmetic", key, "standard"))
	if equipped_cosmetic not in owned_cosmetics:
		equipped_cosmetic = "standard"
	var saved = config.get_value("owned_classes", key, [])
	if saved is Array:
		for class_id in saved:
			if str(class_id) in ["foundation_head", "rebel_head"] and str(class_id) not in purchased_classes:
				purchased_classes.append(str(class_id))
	wallet_changed.emit(coins)

func _persist_wallet_state() -> void:
	var config := ConfigFile.new()
	config.load(SLOT_CONFIG_PATH)
	var key := str(current_slot)
	config.set_value("wallet", key, coins)
	config.set_value("play_seconds", key, play_seconds)
	config.set_value("owned_classes", key, purchased_classes)
	config.set_value("owned_cosmetics", key, owned_cosmetics)
	config.set_value("equipped_cosmetic", key, equipped_cosmetic)
	config.set_value("owned_accessories", key, owned_accessories)
	config.set_value("equipped_accessory", key, equipped_accessory)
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
	var safe_slot := clampi(slot, 1, SLOT_COUNT)
	var path := _slot_path(safe_slot)
	if FileAccess.file_exists(path):
		var remove_error := DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		if remove_error != OK:
			return false
	var config := ConfigFile.new()
	config.load(SLOT_CONFIG_PATH)
	var key := str(safe_slot)
	config.erase_section_key("wallet", key)
	config.erase_section_key("play_seconds", key)
	config.erase_section_key("owned_classes", key)
	config.erase_section_key("owned_cosmetics", key)
	config.erase_section_key("equipped_cosmetic", key)
	config.erase_section_key("owned_accessories", key)
	config.erase_section_key("equipped_accessory", key)
	if config.save(SLOT_CONFIG_PATH) != OK:
		return false
	if safe_slot == current_slot:
		coins = 0
		play_seconds = 0.0
		purchased_classes.clear()
		owned_cosmetics = ["standard"]
		equipped_cosmetic = "standard"
		wallet_changed.emit(coins)
	return true

func _slot_path(slot: int) -> String:
	return "user://scp_multiplayer_slot_%d.json" % clampi(slot, 1, SLOT_COUNT)

func _process(delta: float) -> void:
	_autosave_timer += delta
	if _autosave_timer < AUTOSAVE_INTERVAL:
		return
	_autosave_timer -= AUTOSAVE_INTERVAL
	var players := get_tree().get_nodes_in_group("players")
	if players.is_empty():
		return
	var player := players[0]
	if not is_instance_valid(player):
		return
	play_seconds += 1.0
	if play_seconds >= 60.0:
		var minutes := int(play_seconds / 60.0)
		play_seconds -= float(minutes * 60)
		coins += minutes * 10
		_persist_wallet_state()
		wallet_changed.emit(coins)
		reward_earned.emit(minutes * 10)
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
		"health": int(player.get("current_health")),
		"coins": coins,
		"play_seconds": play_seconds,
		"purchased_classes": purchased_classes
	}
	var inventory = player.get("inventory")
	if inventory != null:
		data["access_level"] = int(inventory.get("access_level"))
		var items = inventory.get("items")
		if items is Dictionary:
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
	coins = maxi(0, int(parsed.get("coins", coins)))
	play_seconds = clampf(float(parsed.get("play_seconds", play_seconds)), 0.0, 59.99)
	purchased_classes.clear()
	var saved_classes = parsed.get("purchased_classes", [])
	if saved_classes is Array:
		for owned_class in saved_classes:
			if str(owned_class) in ["foundation_head", "rebel_head"] and str(owned_class) not in purchased_classes:
				purchased_classes.append(str(owned_class))
	_persist_wallet_state()
	wallet_changed.emit(coins)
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
		var saved_items = parsed.get("items", {})
		if saved_items is Dictionary:
			inventory.set("items", saved_items.duplicate(true))
	if player.has_method("_refresh_inventory"):
		player._refresh_inventory()
