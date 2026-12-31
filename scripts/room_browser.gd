extends Control

@onready var status_label: Label = $Center/Margin/Panel/Content/Status
@onready var code_input: LineEdit = $Center/Margin/Panel/Content/CodeInput
@onready var code_display: Label = $Center/Margin/Panel/Content/CodeDisplay

var current_room_code := ""

func _ready() -> void:
	status_label.text = "Выбери способ игры. Сейчас доступен локальный тестовый режим."
	code_display.text = "Код комнаты появится здесь."

func _on_public_pressed() -> void:
	status_label.text = "Публичный поиск пока работает как локальная демонстрация. Онлайн-подбор появится после подключения сетевой службы."

func _on_create_pressed() -> void:
	current_room_code = _generate_room_code()
	code_display.text = "Код твоей комнаты: " + current_room_code
	status_label.text = "Локальная комната создана. Передай код другу; сетевое подключение будет добавлено позже."
	_save_last_room_code(current_room_code)

func _on_join_pressed() -> void:
	var entered_code := code_input.text.strip_edges().to_upper()
	if entered_code.length() != 6:
		status_label.text = "Введи шестизначный код комнаты."
		return
	status_label.text = "Код " + entered_code + " принят для локального теста. Поиск настоящей сетевой комнаты будет добавлен позже."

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
