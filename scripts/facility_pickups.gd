extends Node3D
## Places prototype pickups in the facility rooms.

const PICKUP_SCRIPT := preload("res://scripts/pickup_item.gd")

func _ready() -> void:
	_add_pickup(Vector3(-13, 0.8, -2), "access_card", 1, "D-карта", 0)
	_add_pickup(Vector3(2, 0.8, -9), "access_card", 2, "Карта учёного", 0)
	_add_pickup(Vector3(5, 0.8, 7), "armor", 0, "Бронежилет охраны", 20)
	_add_pickup(Vector3(7, 0.8, 8), "helmet", 0, "Шлем охраны", 20)
	_add_pickup(Vector3(19, 0.8, -2), "weapon", 0, "Учебное оружие спецназа", 0)

func _add_pickup(pos: Vector3, kind: String, level: int, title: String, bonus: int) -> void:
	var item := Area3D.new()
	item.set_script(PICKUP_SCRIPT)
	item.position = pos
	item.set("item_type", kind)
	item.set("access_level", level)
	item.set("item_id", title.to_lower().replace(" ", "_"))
	item.set("display_name", title)
	item.set("health_bonus", bonus)
	add_child(item)
