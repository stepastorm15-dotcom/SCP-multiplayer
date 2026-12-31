extends Control

@onready var status_label: Label = $Center/Margin/Panel/Content/Status
@onready var code_input: LineEdit = $Center/Margin/Panel/Content/CodeInput
@onready var code_display: Label = $Center/Margin/Panel/Content/CodeDisplay
@onready var class_option: OptionButton = $Center/Margin/Panel/Content/ClassOption

const CLASS_IDS := ["d_class", "scientist", "security", "swat"]
const CLASS_NAMES := ["D-класс", "Учёный", "Охрана", "Спецназ"]

var current_room_code := ""
var selected_class := "d_class"

func _ready() -> void:
	status_label.text = "Выбери способ игры. Сейчас доступен локальный тестовый режим."
	code_display.text = "Код комнаты появится здесь."
	class_option.clear()
	for index in range(CLASS_NAMES.size()):
		class_option.add_item(CLASS_NAMES[index], index)
	class_option.select(0)
	_on_class_selected(0)

func _on_class_selected(index: int) -> void:
	if index >= 0 and index < CLASS_IDS.size():
		selected_class = CLASS_IDS[index]
		status_label.text = "Выбран класс: " + CLASS_NAMES[index] + ". Запусти локальный тест для начала игры."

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
	if not FileAccess.file_exists("user://scp_multiplayer_save.json"):
		status_label.text = "Сохранение пока не найдено. Сначала начни локальную игру."
		return
	get_tree().change_scene_to_file("res://scenes/facility_map.tscn")

func _on_start_test_pressed() -> void:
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
