extends Control

@onready var status_label: Label = $CenterContainer/Panel/Margin/VBox/StatusLabel

func _ready() -> void:
	status_label.text = "Локальный прототип готов. Сетевые комнаты появятся на следующем этапе."

func _on_play_pressed() -> void:
	status_label.text = "Выбери режим игры: публичная комната, вход по коду или создание комнаты."

func _on_shop_pressed() -> void:
	status_label.text = "Магазин будет добавлен на следующем этапе разработки."

func _on_settings_pressed() -> void:
	status_label.text = "Настройки управления и графики будут добавлены позже."

func _on_exit_pressed() -> void:
	get_tree().quit()
