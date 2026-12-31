extends Control

@onready var status_label: Label = $Center/Margin/Panel/Content/Status
@onready var code_input: LineEdit = $Center/Margin/Panel/Content/CodeInput
@onready var code_display: Label = $Center/Margin/Panel/Content/CodeDisplay
@onready var class_option: OptionButton = $Center/Margin/Panel/Content/ClassOption
@onready var save_slot_option: OptionButton = $Center/Margin/Panel/Content/SaveSlotOption
@onready var save_name_input: LineEdit = $Center/Margin/Panel/Content/SaveNameInput

const CLASS_IDS := ["d_class", "scientist", "security", "swat"]
const CLASS_NAMES := ["D-класс", "Учёный", "Охрана", "Спецназ"]

var current_room_code := ""
var selected_class := "d_class"
var available_class_ids: Array[String] = ["d_class", "scientist", "security", "swat"]
var available_class_names: Array[String] = ["D-класс", "Учёный", "Охрана", "Спецназ"]

func _ready() -> void:
	status_label.text = "Выбери способ игры. Сейчас доступен локальный тестовый режим."
	code_display.text = "Код комнаты появится здесь."
	class_option.clear()
	for index in range(CLASS_NAMES.size()):
		class_option.add_item(CLASS_NAMES[index], index)
	if LocalSaveManager.owns_class("foundation_head"):
		available_class_ids.append("foundation_head")
		available_class_names.append("Глава Фонда")
		class_option.add_item("Глава Фонда", available_class_ids.size() - 1)
	if LocalSaveManager.owns_class("rebel_head"):
		available_class_ids.append("rebel_head")
		available_class_names.append("Глава повстанцев")
		class_option.add_item("Глава повстанцев", available_class_ids.size() - 1)
	class_option.select(0)
	_on_class_selected(0)
	save_slot_option.clear()
	for slot in range(1, 4):
		save_slot_option.add_item(LocalSaveManager.get_slot_name(slot), slot)
	var active_slot: int = LocalSaveManager.current_slot
	save_slot_option.select(active_slot - 1)
	_update_save_slot_status()

func _on_class_selected(index: int) -> void:
	if index >= 0 and index < available_class_ids.size():
		selected_class = available_class_ids[index]
		status_label.text = "Выбран класс: " + available_class_names[index] + ". Запусти локальный тест для начала игры."

func _on_save_slot_selected(index: int) -> void:
	var slot := index + 1
	LocalSaveManager.select_slot(slot)
	_update_save_slot_status()

func _on_rename_save_pressed() -> void:
	var slot := save_slot_option.selected + 1
	var new_name := save_name_input.text.strip_edges()
	if new_name.is_empty():
		status_label.text = "Введи название сохранения."
		return
	if not LocalSaveManager.rename_slot(slot, new_name):
		status_label.text = "Не удалось переименовать слот."
		return
	save_slot_option.set_item_text(save_slot_option.selected, LocalSaveManager.get_slot_name(slot))
	save_name_input.clear()
	_update_save_slot_status()

func _on_delete_save_pressed() -> void:
	var slot := save_slot_option.selected + 1
	if not LocalSaveManager.has_save(slot):
		status_label.text = "В этом слоте нет сохранения."
		return
	if not LocalSaveManager.delete_slot(slot):
		status_label.text = "Не удалось удалить сохранение."
		return
	_update_save_slot_status()

func _update_save_slot_status() -> void:
	var slot := save_slot_option.selected + 1
	var state := "есть сохранение" if LocalSaveManager.has_save(slot) else "пустой"
	status_label.text = "%s: %s." % [LocalSaveManager.get_slot_name(slot), state]

func _on_public_pressed() -> void:
	status_label.text = "Публичный онлайн-поиск пока недоступен. Можно запустить локальный тест ниже."

func _on_create_pressed() -> void:
	current_room_code = _generate_room_code()
	code_display.text = "Код твоей комнаты: " + current_room_code
	status_label.text = "Локальная тестовая комната создана. Онлайн-подключение появится позже."
	_save_last_room_code(current_room_code)

func _on_join_pressed() -> void:
	var entered_code := code_input.text.strip_edges().to_upper()
	if entered_code.length() != 6:
		status_label.text = "Введи шестизначный код комнаты."
		return
	status_label.text = "Код проверен по формату. Поиск комнаты по сети пока не подключён."

func _on_continue_save_pressed() -> void:
	var slot := save_slot_option.selected + 1
	LocalSaveManager.select_slot(slot)
	if not LocalSaveManager.has_save(slot):
		status_label.text = "В слоте %d пока нет сохранения. Начни новую игру в этом слоте." % slot
		return
	get_tree().change_scene_to_file("res://scenes/facility_map.tscn")

func _on_start_test_pressed() -> void:
	LocalSaveManager.select_slot(save_slot_option.selected + 1)
	var config := ConfigFile.new()
	config.set_value("player", "class_id", selected_class)
	var save_error := config.save("user://player_profile.cfg")
	if save_error != OK:
		status_label.text = "Не удалось сохранить выбранный класс."
		return
	get_tree().change_scene_to_file("res://scenes/facility_map.tscn")

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _generate_room_code() -> String:
	var alphabet := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	var result := ""
	for index in range(6):
		result += alphabet[randi() % alphabet.length()]
	return result

func _save_last_room_code(code: String) -> void:
	var config := ConfigFile.new()
	config.set_value("room", "last_code", code)
	config.save("user://last_room.cfg")
