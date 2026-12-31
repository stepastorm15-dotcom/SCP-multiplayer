extends CharacterBody3D

@export var move_speed := 5.0
@export var mouse_sensitivity := 0.002
@export var gravity := 18.0
@export var max_health := 100
@export_enum("D-класс:d_class", "Учёный:scientist", "Охрана:security", "Спецназ:swat", "Повстанец:rebel", "Глава Фонда:foundation_head", "Глава повстанцев:rebel_head") var starting_class := "d_class"
@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D

const CLASS_DATA := preload("res://scripts/player_classes.gd")
const SPAWN_POINTS := {
	"d_class": Vector3(-13, 1.1, 3),
	"scientist": Vector3(5, 1.1, -9),
	"security": Vector3(5, 1.1, 8),
	"swat": Vector3(19, 1.1, 0),
	"rebel": Vector3(-13, 1.1, 3)
}

var look_enabled := true
var inventory: PlayerInventory
var status_label: Label
var inventory_label: Label
var wallet_label: Label
var current_health := 100
var armor_bonus := 0
var player_class_id := "d_class"
var camera_rest_position := Vector3.ZERO
var camera_rest_rotation := Vector3.ZERO
var interaction_tween: Tween
var night_escort_active := false
var night_escort_destination := Vector3.ZERO
var mobile_move := Vector2.ZERO
var mobile_jump_pressed := false
var mobile_controls_enabled := false
var mobile_look_finger := -1
var attack_cooldown := 0.0

func _ready() -> void:
	add_to_group("players")
	var profile := ConfigFile.new()
	if profile.load("user://player_profile.cfg") == OK:
		starting_class = str(profile.get_value("player", "class_id", starting_class))
	if not SPAWN_POINTS.has(starting_class):
		starting_class = "d_class"
	var appearance_script = load("res://scripts/character_appearance.gd")
	var appearance = appearance_script.new()
	appearance.role_id = starting_class
	appearance.cosmetic_style = LocalSaveManager.equipped_cosmetic
	appearance.equipped_accessory = LocalSaveManager.equipped_accessory
	add_child(appearance)
	position = SPAWN_POINTS[starting_class]
	camera_rest_position = camera.position
	camera_rest_rotation = camera.rotation
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	inventory = PlayerInventory.new()
	add_child(inventory)
	inventory.item_message.connect(_show_status)
	apply_class(starting_class)
	_build_hud()
	_build_mobile_controls()

func apply_class(class_id: String) -> void:
	var data: Dictionary = CLASS_DATA.get_data(class_id)
	player_class_id = class_id if CLASS_DATA.CLASSES.has(class_id) else "d_class"
	max_health = int(data.get("health", 100))
	current_health = max_health
	armor_bonus = max(0, max_health - 100)
	inventory.items.clear()
	inventory.access_level = int(data.get("access", 0))
	for item_id in data.get("items", []):
		inventory.add_item(str(item_id))
	_refresh_inventory()
	if status_label != null:
		_show_status("Класс: " + str(data.get("title", "D-класс")))

func _build_hud() -> void:
	var hud := CanvasLayer.new()
	add_child(hud)
	status_label = Label.new()
	status_label.position = Vector2(18, 18)
	status_label.add_theme_font_size_override("font_size", 18)
	hud.add_child(status_label)
	inventory_label = Label.new()
	inventory_label.position = Vector2(18, 48)
	inventory_label.add_theme_font_size_override("font_size", 16)
	hud.add_child(inventory_label)
	wallet_label = Label.new()
	wallet_label.position = Vector2(18, 78)
	wallet_label.add_theme_font_size_override("font_size", 16)
	hud.add_child(wallet_label)
	LocalSaveManager.wallet_changed.connect(_on_wallet_changed)
	_on_wallet_changed(LocalSaveManager.coins)
	_refresh_inventory()
	_show_status("Класс: " + CLASS_DATA.get_title(player_class_id))

func _build_mobile_controls() -> void:
	mobile_controls_enabled = OS.has_feature("mobile")
	if not mobile_controls_enabled:
		return
	var hud := CanvasLayer.new()
	hud.name = "MobileControls"
	add_child(hud)
	var directions := [
		{"text": "↑", "pos": Vector2(112, -174), "value": Vector2(0, 1)},
		{"text": "↓", "pos": Vector2(112, -70), "value": Vector2(0, -1)},
		{"text": "←", "pos": Vector2(60, -122), "value": Vector2(-1, 0)},
		{"text": "→", "pos": Vector2(164, -122), "value": Vector2(1, 0)}
	]
	for entry in directions:
		var button := Button.new()
		button.text = entry.text
		button.custom_minimum_size = Vector2(48, 48)
		button.anchor_left = 0.0
		button.anchor_top = 1.0
		button.anchor_right = 0.0
		button.anchor_bottom = 1.0
		button.offset_left = entry.pos.x
		button.offset_top = entry.pos.y
		button.offset_right = entry.pos.x + 48.0
		button.offset_bottom = entry.pos.y + 48.0
		button.modulate = Color(0.82, 0.88, 0.96, 0.82)
		button.button_down.connect(_set_mobile_direction.bind(entry.value, true))
		button.button_up.connect(_set_mobile_direction.bind(entry.value, false))
		hud.add_child(button)
	var jump_button := Button.new()
	jump_button.text = "ПРЫЖОК"
	jump_button.anchor_left = 1.0
	jump_button.anchor_top = 1.0
	jump_button.anchor_right = 1.0
	jump_button.anchor_bottom = 1.0
	jump_button.offset_left = -202.0
	jump_button.offset_top = -76.0
	jump_button.offset_right = -110.0
	jump_button.offset_bottom = -28.0
	jump_button.button_down.connect(func(): mobile_jump_pressed = true)
	jump_button.button_up.connect(func(): mobile_jump_pressed = false)
	hud.add_child(jump_button)
	var interact_button := Button.new()
	interact_button.text = "ИСПОЛЬЗОВАТЬ"
	interact_button.anchor_left = 1.0
	interact_button.anchor_top = 1.0
	interact_button.anchor_right = 1.0
	interact_button.anchor_bottom = 1.0
	interact_button.offset_left = -122.0
	interact_button.offset_top = -138.0
	interact_button.offset_right = -10.0
	interact_button.offset_bottom = -90.0
	interact_button.pressed.connect(_interact)
	hud.add_child(interact_button)
	var attack_button := Button.new()
	attack_button.text = "УДАР"
	attack_button.anchor_left = 1.0
	attack_button.anchor_top = 1.0
	attack_button.anchor_right = 1.0
	attack_button.anchor_bottom = 1.0
	attack_button.offset_left = -122.0
	attack_button.offset_top = -202.0
	attack_button.offset_right = -10.0
	attack_button.offset_bottom = -154.0
	attack_button.pressed.connect(_attack)
	hud.add_child(attack_button)

func _set_mobile_direction(direction: Vector2, pressed: bool) -> void:
	if pressed:
		mobile_move += direction
	else:
		mobile_move -= direction
	mobile_move = mobile_move.clamp(Vector2(-1, -1), Vector2(1, 1))

func _on_wallet_changed(coins: int) -> void:
	if wallet_label != null:
		wallet_label.text = "Монеты: %d" % coins

func _show_status(message: String) -> void:
	if status_label != null:
		status_label.text = message

func _refresh_inventory() -> void:
	if inventory_label != null and inventory != null:
		inventory_label.text = "%s | Здоровье: %d | Броня: +%d | %s" % [CLASS_DATA.get_title(player_class_id), current_health, armor_bonus, inventory.get_access_name()]

func give_access_card(level: int) -> void:
	inventory.set_access_level(level)
	_refresh_inventory()

func collect_pickup(kind: String, item_key: String, level: int, bonus: int, label_text: String) -> String:
	match kind:
		"access_card":
			if level <= inventory.access_level:
				return "У тебя уже есть карта такого или более высокого уровня."
			inventory.set_access_level(level)
		"armor", "helmet":
			armor_bonus += max(0, bonus)
			max_health += max(0, bonus)
			current_health += max(0, bonus)
		"weapon":
			inventory.add_item(item_key)
			if player_class_id == "d_class":
				apply_class("rebel")
				return "Ты подобрал оружие и стал повстанцем!"
		"medkit":
			inventory.add_item(item_key)
		_:
			return "Неизвестный предмет."
	_refresh_inventory()
	return "Получено: " + label_text

func begin_night_escort(destination: Vector3) -> void:
	if player_class_id != "d_class" and player_class_id != "rebel":
		return
	night_escort_destination = destination
	night_escort_active = true
	_show_status("Ночное ограничение: охрана сопровождает тебя обратно в блок D.")

func receive_scp_contact(scp_id: String) -> void:
	current_health = 0
	_refresh_inventory()
	_show_status(scp_id + " настиг тебя. Медперсонал доставил тебя в лабораторию.")
	await get_tree().create_timer(1.0).timeout
	global_position = Vector3(5.0, 1.1, -9.0)
	velocity = Vector3.ZERO
	current_health = max_health
	_refresh_inventory()
	_show_status("Мы дали тебе волшебные таблеточки, теперь ты выживешь.")

func _play_interaction_motion() -> void:
	if is_instance_valid(interaction_tween):
		interaction_tween.kill()
	camera.position = camera_rest_position
	camera.rotation = camera_rest_rotation
	interaction_tween = create_tween()
	interaction_tween.tween_property(camera, "position", camera_rest_position + Vector3(0.0, -0.09, -0.13), 0.11).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	interaction_tween.parallel().tween_property(camera, "rotation:x", camera_rest_rotation.x + deg_to_rad(5.0), 0.11)
	interaction_tween.tween_property(camera, "position", camera_rest_position, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	interaction_tween.parallel().tween_property(camera, "rotation:x", camera_rest_rotation.x, 0.16)

func _attack() -> void:
	if attack_cooldown > 0.0:
		return
	attack_cooldown = 0.55
	_play_interaction_motion()
	var origin := camera.global_position
	var endpoint := origin + (-camera.global_transform.basis.z * 1.8)
	var query := PhysicsRayQueryParameters3D.create(origin, endpoint)
	query.exclude = [self]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		_show_status("Удар не достиг цели.")
		return
	var target: Object = hit.get("collider")
	if target != null and target.has_method("receive_hit"):
		target.receive_hit(self, 20)
		_show_status("Удар нанесён: 20 урона.")
	else:
		_show_status("Этот объект нельзя атаковать.")

func _interact() -> void:
	_play_interaction_motion()
	var origin := camera.global_position
	var endpoint := origin + (-camera.global_transform.basis.z * 3.2)
	var query := PhysicsRayQueryParameters3D.create(origin, endpoint)
	query.exclude = [self]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		_show_status("Рядом нет объекта для взаимодействия.")
		return
	var target: Object = hit.get("collider")
	if target is PickupItem:
		_show_status(target.interact(self))
	elif target != null and target.has_method("interact"):
		_show_status(target.interact(inventory.access_level))
	else:
		_show_status("Этот объект нельзя использовать.")

func _input(event: InputEvent) -> void:
	if not mobile_controls_enabled:
		return
	if event is InputEventScreenTouch:
		if event.pressed and event.position.x > get_viewport().get_visible_rect().size.x * 0.42 and event.position.y < get_viewport().get_visible_rect().size.y - 150.0:
			mobile_look_finger = event.index
		elif not event.pressed and event.index == mobile_look_finger:
			mobile_look_finger = -1
	elif event is InputEventScreenDrag and event.index == mobile_look_finger:
		rotate_y(-event.relative.x * mouse_sensitivity * 1.8)
		head.rotate_x(-event.relative.y * mouse_sensitivity * 1.8)
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-80), deg_to_rad(80))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			look_enabled = not look_enabled
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if look_enabled else Input.MOUSE_MODE_VISIBLE
		elif event.keycode == KEY_E:
			_interact()
		elif event.keycode == KEY_F:
			_attack()
	elif event is InputEventMouseButton and event.pressed:
		look_enabled = true
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and look_enabled:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-80), deg_to_rad(80))

func _physics_process(delta: float) -> void:
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	if night_escort_active:
		var escort_offset := night_escort_destination - global_position
		escort_offset.y = 0.0
		if escort_offset.length() <= 0.8:
			night_escort_active = false
			velocity.x = 0.0
			velocity.z = 0.0
			_show_status("Ты доставлен в блок D. Ограничение действует до 06:00.")
		else:
			var escort_direction := escort_offset.normalized()
			velocity.x = escort_direction.x * move_speed * 0.72
			velocity.z = escort_direction.z * move_speed * 0.72
			look_at(global_position + escort_direction, Vector3.UP)
		if not is_on_floor():
			velocity.y -= gravity * delta
		else:
			velocity.y = 0.0
		move_and_slide()
		return
	var input_vector := mobile_move
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_vector.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_vector.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_vector.y += 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_vector.y -= 1.0
	var direction := (transform.basis * Vector3(input_vector.x, 0.0, -input_vector.y)).normalized()
	velocity.x = direction.x * move_speed
	velocity.z = direction.z * move_speed
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_key_pressed(KEY_SPACE) or mobile_jump_pressed:
		velocity.y = 5.0
	move_and_slide()
