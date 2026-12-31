extends RefCounted
class_name PlayerClassData
## Local prototype class definitions. Online ownership and purchases are added later.

const CLASSES := {
	"d_class": {
		"title": "D-класс", "health": 100, "access": 0,
		"items": ["fists"], "description": "Начинает без оружия."
	},
	"scientist": {
		"title": "Учёный", "health": 100, "access": 2,
		"items": ["tablet", "radio"], "description": "Планшет и рация."
	},
	"security": {
		"title": "Охрана", "health": 100, "access": 3,
		"items": ["baton", "pistol"], "description": "Дубинка и пистолет."
	},
	"swat": {
		"title": "Спецназ", "health": 100, "access": 4,
		"items": ["rifle", "pistol", "taser"], "description": "Снаряжение спецназа."
	},
	"rebel": {
		"title": "Повстанец", "health": 120, "access": 1,
		"items": ["baton", "pistol"], "description": "D-класс, подобравший оружие."
	},
	"foundation_head": {
		"title": "Глава Фонда", "health": 150, "access": 5,
		"items": ["admin_toolkit"], "description": "Особый игровой класс."
	},
	"rebel_head": {
		"title": "Глава повстанцев", "health": 170, "access": 5,
		"items": ["rifle", "pistol", "rebel_armor"], "description": "Особый игровой класс."
	}
}

static func get_data(class_id: String) -> Dictionary:
	return CLASSES.get(class_id, CLASSES["d_class"]).duplicate(true)

static func get_title(class_id: String) -> String:
	return str(get_data(class_id).get("title", "D-класс"))
