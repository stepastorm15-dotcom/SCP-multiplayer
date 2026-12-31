extends Control

@onready var coins_label: Label = $Center/Panel/Content/CoinsLabel
@onready var status_label: Label = $Center/Panel/Content/StatusLabel

func _ready() -> void:
	LocalSaveManager.wallet_changed.connect(_on_wallet_changed)
	_refresh_wallet()
	status_label.text = "Получай 10 монет за каждую полную минуту игры."

func _exit_tree() -> void:
	if LocalSaveManager.wallet_changed.is_connected(_on_wallet_changed):
		LocalSaveManager.wallet_changed.disconnect(_on_wallet_changed)

func _on_wallet_changed(_coins: int) -> void:
	_refresh_wallet()

func _refresh_wallet() -> void:
	coins_label.text = "Баланс: %d монет" % LocalSaveManager.coins

func _buy_class(class_id: String, class_title: String) -> void:
	if LocalSaveManager.owns_class(class_id):
		status_label.text = "Класс «%s» уже куплен." % class_title
		return
	var price := LocalSaveManager.get_class_price(class_id)
	if LocalSaveManager.coins < price:
		status_label.text = "Не хватает монет. Нужно ещё %d." % (price - LocalSaveManager.coins)
		return
	if LocalSaveManager.purchase_class(class_id):
		status_label.text = "Класс «%s» приобретён! Выбрать его можно перед началом игры." % class_title
	else:
		status_label.text = "Покупка не выполнена."

func _on_foundation_pressed() -> void:
	_buy_class("foundation_head", "Глава Фонда")

func _on_rebel_pressed() -> void:
	_buy_class("rebel_head", "Глава повстанцев")

func _buy_or_equip_cosmetic(cosmetic_id: String, title: String) -> void:
	if LocalSaveManager.owns_cosmetic(cosmetic_id):
		LocalSaveManager.equip_cosmetic(cosmetic_id)
		status_label.text = "Стиль «%s» надет. Он применится при следующем запуске игры." % title
		return
	var price := LocalSaveManager.get_cosmetic_price(cosmetic_id)
	if LocalSaveManager.coins < price:
		status_label.text = "Не хватает %d монет для стиля «%s»." % [price - LocalSaveManager.coins, title]
		return
	if LocalSaveManager.purchase_cosmetic(cosmetic_id):
		LocalSaveManager.equip_cosmetic(cosmetic_id)
		status_label.text = "Стиль «%s» куплен и выбран." % title
	else:
		status_label.text = "Не удалось купить стиль."

func _on_blue_pressed() -> void:
	_buy_or_equip_cosmetic("blue_uniform", "Синяя форма")

func _on_forest_pressed() -> void:
	_buy_or_equip_cosmetic("forest_uniform", "Лесная форма")

func _on_gold_pressed() -> void:
	_buy_or_equip_cosmetic("gold_trim", "Золотая отделка")

func _buy_or_equip_accessory(accessory_id: String, title: String) -> void:
	if LocalSaveManager.owns_accessory(accessory_id):
		LocalSaveManager.equip_accessory(accessory_id)
		status_label.text = "Аксессуар «%s» выбран. Он появится при следующем запуске игровой сцены." % title
		return
	var price := LocalSaveManager.get_accessory_price(accessory_id)
	if LocalSaveManager.coins < price:
		status_label.text = "Не хватает %d монет для аксессуара «%s»." % [price - LocalSaveManager.coins, title]
		return
	if LocalSaveManager.purchase_accessory(accessory_id):
		LocalSaveManager.equip_accessory(accessory_id)
		status_label.text = "Аксессуар «%s» куплен и выбран." % title
	else:
		status_label.text = "Не удалось купить аксессуар."

func _on_radio_pressed() -> void:
	_buy_or_equip_accessory("radio_pack", "Радиорюкзак")

func _on_visor_pressed() -> void:
	_buy_or_equip_accessory("visor", "Визор")

func _on_badge_pressed() -> void:
	_buy_or_equip_accessory("foundation_badge", "Знак Фонда")

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
