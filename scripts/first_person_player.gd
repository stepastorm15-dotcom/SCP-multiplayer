extends CharacterBody3D

@export var move_speed := 5.0
@export var mouse_sensitivity := 0.002
@export var gravity := 18.0
@export_range(0, 5) var access_level: int = 0
@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D

var look_enabled := true
var status_label: Label

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	status_label = Label.new()
	status_label.text = "E — взаимодействовать"
	status_label.position = Vector2(18, 18)
	status_label.add_theme_font_size_override("font_size", 18)
	var hud := CanvasLayer.new()
	add_child(hud)
	hud.add_child(status_label)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			look_enabled = not look_enabled
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if look_enabled else Input.MOUSE_MODE_VISIBLE
		elif event.keycode == KEY_E:
			_interact()
	elif event is InputEventMouseButton and event.pressed:
		look_enabled = true
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and look_enabled:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-80), deg_to_rad(80))

func _interact() -> void:
	var origin := camera.global_position
	var endpoint := origin + (-camera.global_transform.basis.z * 3.2)
	var query := PhysicsRayQueryParameters3D.create(origin, endpoint)
	query.exclude = [self]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		status_label.text = "Рядом нет объекта для взаимодействия."
		return
	var target: Object = hit.get("collider")
	if target != null and target.has_method("interact"):
		status_label.text = target.interact(access_level)
	else:
		status_label.text = "Этот объект нельзя открыть."

func _physics_process(delta: float) -> void:
	var input_vector := Vector2.ZERO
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
	elif Input.is_key_pressed(KEY_SPACE):
		velocity.y = 5.0
	move_and_slide()
