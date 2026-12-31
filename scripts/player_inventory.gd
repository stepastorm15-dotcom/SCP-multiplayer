extends Node
class_name PlayerInventory

signal inventory_changed
signal item_message(message: String)

var items: Dictionary = {}
var access_level: int = 0

const ACCESS_NAMES := {
	0: "Нет карты",
	1: "Карта D-класса",
	2: "Карта учёного",
	3: "Карта охраны",
	4: "Карта спецназа",
	5: "Карта руководителя"
}

func add_item(item_id: String, amount: int = 1) -> void:
	if item_id.is_empty() or amount <= 0:
		return
	items[item_id] = int(items.get(item_id, 0)) + amount
	inventory_changed.emit()

func remove_item(item_id: String, amount: int = 1) -> bool:
	if amount <= 0 or int(items.get(item_id, 0)) < amount:
		return false
	items[item_id] = int(items[item_id]) - amount
	if items[item_id] <= 0:
		items.erase(item_id)
	inventory_changed.emit()
	return true

func has_item(item_id: String) -> bool:
	return int(items.get(item_id, 0)) > 0

func set_access_level(level: int) -> void:
	access_level = clampi(level, 0, 5)
	inventory_changed.emit()
	item_message.emit("Уровень доступа: " + ACCESS_NAMES[access_level])

func get_access_name() -> String:
	return ACCESS_NAMES.get(access_level, "Неизвестный доступ")

func get_item_count(item_id: String) -> int:
	return int(items.get(item_id, 0))
