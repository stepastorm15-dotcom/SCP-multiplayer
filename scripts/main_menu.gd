extends Control

@onready var status_label: Label = $CenterContainer/Panel/Margin/VBox/StatusLabel

func _ready() -> void:
	status_label.text = "Локальный прототип готов. Выбери действие."

func _on_play_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/room_browser.tscn")

func _on_shop_pressed() -> void:
	status_label.text = "Магазин будет добавлен на следующем этапе разработки."

func _on_settings_pressed() -> void:
	status_label.text = "Настройки управления и графики будут добавлены позже."

func _on_exit_pressed() -> void:
	get_tree().quit()
