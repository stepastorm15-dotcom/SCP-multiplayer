extends CharacterBody3D
## Lightweight local NPC patrol prototype with collision-aware steering.

@export var role_id := "d_class"
@export var display_name := "NPC"
@export var patrol_center := Vector3.ZERO
@export var patrol_half_extents := Vector2(4.0, 3.0)
@export var move_speed := 2.0

var target_position := Vector3.ZERO
var wait_timer := 0.0
var gravity := 18.0
var speech_timer := 0.0
var speech_label: Label3D
var perception_timer := 0.0
var alert_cooldown := 0.0
var player_in_range := false
var forced_destination := false
var escort_target: Node3D
@export var max_health := 100
var current_health := 100
var defeated := false
var security_call_cooldown := 0.0
var security_call_cooldown := 0.0

func _ready() -> void:
	current_health = max_health
	_build_appearance()
	_choose_target()

func _build_appearance() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.65
	var collision := CollisionShape3D.new()
	collision.shape = capsule
	add_child(collision)
	var appearance_script = load("res://scripts/character_appearance.gd")
	var appearance = appearance_script.new()
	appearance.role_id = role_id
	add_child(appearance)
	var label := Label3D.new()
	label.text = display_name
	label.position = Vector3(0, 1.15, 0)
	label.font_size = 24
	label.pixel_size = 0.008
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)
	speech_label = Label3D.new()
	speech_label.position = Vector3(0, 1.65, 0)
	speech_label.font_size = 22
	speech_label.pixel_size = 0.007
	speech_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	speech_label.modulate = Color(1.0, 0.95, 0.72)
	speech_label.visible = false
	add_child(speech_label)

func receive_hit(attacker: Node3D, damage: int) -> void:
	if defeated:
		return
	if security_call_cooldown <= 0.0 and role_id != "security" and role_id != "swat":
		var manager := get_parent()
		if manager != null and manager.has_method("alert_security"):
			manager.alert_security(self, attacker.global_position if is_instance_valid(attacker) else global_position)
			security_call_cooldown = 8.0
	current_health = maxi(0, current_health - maxi(0, damage))
	if current_health == 0:
		defeated = true
		show_dialogue("Персонаж выбыл из раунда.", 2.0)
		set_physics_process(false)
		velocity = Vector3.ZERO
		await get_tree().create_timer(1.0).timeout
		queue_free()
	else:
		show_dialogue("Эй! Прекрати! Осталось здоровья: %d" % current_health, 2.5)

func respond_to_alert(target: Vector3) -> void:
	if role_id != "security" and role_id != "swat":
		return
	target_position = target
	forced_destination = true
	wait_timer = 0.0

func start_player_escort(target: Node3D) -> void:
	if role_id != "security" and role_id != "swat":
		return
	escort_target = target
	forced_destination = true
	show_dialogue("Иду рядом. Следуй к камере блока D.", 4.0)

func stop_player_escort() -> void:
	escort_target = null
	forced_destination = false
	_choose_target()

func return_to_d_block(destination: Vector3) -> void:
	if role_id != "d_class":
		return
	target_position = destination
	forced_destination = true
	wait_timer = 0.0
	show_dialogue("Ночное время. Возвращаюсь в блок D.", 4.0)

func show_dialogue(line: String, duration: float = 3.5) -> void:
	if not is_instance_valid(speech_label):
		return
	speech_label.text = line
	speech_label.visible = true
	speech_timer = duration

func _role_color() -> Color:
	match role_id:
		"scientist": return Color(0.78, 0.82, 0.88)
		"security": return Color(0.16, 0.30, 0.48)
		"swat": return Color(0.12, 0.15, 0.19)
		_: return Color(0.72, 0.38, 0.20)

func _choose_target() -> void:
	target_position = patrol_center + Vector3(randf_range(-patrol_half_extents.x, patrol_half_extents.x), 0.0, randf_range(-patrol_half_extents.y, patrol_half_extents.y))
	wait_timer = randf_range(0.5, 1.8)

## Called by the local chat system when a nearby player sends a message.
## Returns the line shown above this NPC; this is a local prototype, not network chat.
func react_to_chat(message: String) -> String:
	var normalized := message.to_lower()
	var line := "Я тебя не расслышал. Повтори, пожалуйста."
	if normalized.contains("привет") or normalized.contains("здравств"):
		line = "Привет. Ты здесь недавно?"
	elif normalized.contains("scp") or normalized.contains("объект"):
		line = "Лучше держаться подальше от камер содержания."
	elif normalized.contains("помоги") or normalized.contains("помощ"):
		match role_id:
			"scientist":
				line = "Мне нужна помощь охраны!"
				var manager := get_parent()
				if manager != null and manager.has_method("alert_security"):
					manager.alert_security(self)
			"security", "swat": line = "Не отходи далеко от безопасной зоны."
			_: line = "Сам пытаюсь найти выход отсюда."
	elif normalized.contains("кто") or normalized.contains("что"):
		match role_id:
			"scientist": line = "Я сотрудник лаборатории. Сейчас занят исследованиями."
			"security": line = "Служба безопасности. Соблюдай правила объекта."
			"swat": line = "Группа быстрого реагирования на месте."
			_: line = "Я тоже пытаюсь разобраться, что происходит."
	elif role_id == "scientist":
		line = "Сейчас не могу отвлекаться, у меня работа в лаборатории."
	elif role_id == "security" or role_id == "swat":
		line = "Продолжай движение и не мешай патрулю."
	show_dialogue(line)
	return line


func _check_nearby_player() -> void:
	var nearest: Node3D = null
	var nearest_distance := 6.0
	for candidate in get_tree().get_nodes_in_group("players"):
		if not candidate is Node3D:
			continue
		var distance := global_position.distance_to(candidate.global_position)
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	if nearest == null:
		player_in_range = false
		return
	if player_in_range or alert_cooldown > 0.0:
		return
	player_in_range = true
	alert_cooldown = 7.0
	match role_id:
		"security":
			show_dialogue("Стойте. Назовите цель пребывания в секторе.", 3.0)
		"swat":
			show_dialogue("Внимание. Не приближайтесь без разрешения.", 3.0)
		"scientist":
			show_dialogue("Пожалуйста, соблюдайте порядок в лабораторном секторе.", 3.0)
		_:
			show_dialogue("Кажется, кто-то подошёл.", 3.0)

func _physics_process(delta: float) -> void:
	if is_instance_valid(escort_target):
		var follow_offset := escort_target.global_position - global_position
		follow_offset.y = 0.0
		if follow_offset.length() > 1.5:
			target_position = escort_target.global_position + Vector3(1.2, 0.0, 0.8)
			wait_timer = 0.0
		else:
			wait_timer = 0.15
	security_call_cooldown = maxf(0.0, security_call_cooldown - delta)
	security_call_cooldown = maxf(0.0, security_call_cooldown - delta)
	perception_timer -= delta
	alert_cooldown = maxf(0.0, alert_cooldown - delta)
	if perception_timer <= 0.0:
		perception_timer = 0.5
		_check_nearby_player()
	if speech_timer > 0.0:
		speech_timer -= delta
		if speech_timer <= 0.0 and is_instance_valid(speech_label):
			speech_label.visible = false
	if wait_timer > 0.0:
		wait_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, move_speed * 4.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * 4.0 * delta)
	else:
		var offset := target_position - global_position
		offset.y = 0.0
		if offset.length() < 0.45 or is_on_wall():
			if forced_destination:
				forced_destination = false
				_choose_target()
			else:
				_choose_target()
		else:
			var direction := offset.normalized()
			velocity.x = direction.x * move_speed
			velocity.z = direction.z * move_speed
			look_at(global_position + direction, Vector3.UP)
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0
	move_and_slide()
