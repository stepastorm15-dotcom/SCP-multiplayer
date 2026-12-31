extends Node3D
## Lightweight local SCP encounter controller. All effects are non-graphic.

@export_enum("SCP-096", "SCP-173") var scp_id := "SCP-173"
@export var detection_range := 13.0
@export var move_speed := 3.2
@export var attack_range := 1.35
@export var gaze_required_seconds := 10.0

var target: Node3D
var gaze_seconds := 0.0
var active := true
var alert_label: Label3D
var body_mesh: MeshInstance3D
var initial_position := Vector3.ZERO
var contact_cooldown := 0.0

func _ready() -> void:
	initial_position = global_position
	add_to_group("scp_entities")
	_build_model()
	_build_label()

func _build_model() -> void:
	var material := StandardMaterial3D.new()
	material.roughness = 0.86
	if scp_id == "SCP-096":
		material.albedo_color = Color(0.78, 0.77, 0.72)
	else:
		material.albedo_color = Color(0.32, 0.34, 0.36)
	body_mesh = MeshInstance3D.new()
	var shape := CapsuleMesh.new()
	shape.radius = 0.38 if scp_id == "SCP-096" else 0.48
	shape.height = 1.75 if scp_id == "SCP-096" else 1.45
	shape.radial_segments = 8
	shape.rings = 4
	body_mesh.mesh = shape
	body_mesh.position.y = 0.9 if scp_id == "SCP-096" else 0.72
	body_mesh.material_override = material
	add_child(body_mesh)
	var head := MeshInstance3D.new()
	var head_shape := SphereMesh.new()
	head_shape.radius = 0.29
	head_shape.height = 0.58
	head_shape.radial_segments = 8
	head_shape.rings = 5
	head.mesh = head_shape
	head.position = Vector3(0, 1.9 if scp_id == "SCP-096" else 1.45, 0)
	head.material_override = material
	head.name = "HeadMarker"
	add_child(head)
	if scp_id == "SCP-173":
		var eye_material := StandardMaterial3D.new()
		eye_material.albedo_color = Color(0.75, 0.12, 0.08)
		for side in [-1.0, 1.0]:
			var eye := MeshInstance3D.new()
			var eye_shape := SphereMesh.new()
			eye_shape.radius = 0.055
			eye.mesh = eye_shape
			eye.position = Vector3(side * 0.11, 1.5, -0.24)
			eye.material_override = eye_material
			add_child(eye)

func _build_label() -> void:
	alert_label = Label3D.new()
	alert_label.position.y = 2.45
	alert_label.font_size = 30
	alert_label.pixel_size = 0.009
	alert_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	alert_label.text = scp_id
	add_child(alert_label)

func _process(delta: float) -> void:
	contact_cooldown = maxf(0.0, contact_cooldown - delta)
	if not active:
		return
	if not is_instance_valid(target):
		target = _find_player()
		if target == null:
			return
	var distance := global_position.distance_to(target.global_position)
	if distance > detection_range:
		return
	var seen := _player_is_looking_at_me()
	if scp_id == "SCP-096":
		_process_096(delta, seen)
	else:
		_process_173(delta, seen)

func _find_player() -> Node3D:
	var players := get_tree().get_nodes_in_group("players")
	if players.is_empty():
		return null
	return players[0] as Node3D

func _player_is_looking_at_me() -> bool:
	if not is_instance_valid(target):
		return false
	var camera := target.get_node_or_null("Head/Camera3D") as Camera3D
	if camera == null:
		return false
	var head_point := global_position + Vector3.UP * (1.45 if scp_id == "SCP-173" else 1.9)
	var to_head := head_point - camera.global_position
	if to_head.length() > detection_range:
		return false
	var direction := to_head.normalized()
	if (-camera.global_transform.basis.z).dot(direction) < 0.94:
		return false
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, head_point)
	query.exclude = [target]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.get("collider") == self

func _process_096(delta: float, seen: bool) -> void:
	if seen and gaze_seconds < gaze_required_seconds:
		gaze_seconds += delta
	elif not seen and gaze_seconds < gaze_required_seconds:
		gaze_seconds = maxf(0.0, gaze_seconds - delta * 0.5)
	if gaze_seconds >= gaze_required_seconds:
		alert_label.text = "SCP-096: АКТИВЕН"
		_move_toward_target(delta, move_speed * 1.8)
		_try_contact()
	elif seen:
		alert_label.text = "НЕ СМОТРИ!"
	else:
		alert_label.text = "SCP-096"

func _process_173(delta: float, seen: bool) -> void:
	if seen:
		alert_label.text = "SCP-173: ЗАФИКСИРОВАН"
		return
	alert_label.text = "SCP-173: ДВИЖЕТСЯ"
	_move_toward_target(delta, move_speed)
	_try_contact()

func _move_toward_target(delta: float, speed: float) -> void:
	var destination := target.global_position
	destination.y = global_position.y
	var offset := destination - global_position
	if offset.length() > 0.05:
		var start := global_position + Vector3.UP * 0.9
		var finish := destination + Vector3.UP * 0.9
		var query := PhysicsRayQueryParameters3D.create(start, finish)
		query.exclude = [target]
		var obstruction := get_world_3d().direct_space_state.intersect_ray(query)
		if not obstruction.is_empty():
			return
		var step := offset.normalized() * speed * delta
		global_position += Vector3(step.x, 0.0, step.z)
		look_at(Vector3(destination.x, global_position.y, destination.z), Vector3.UP)

func _try_contact() -> void:
	if contact_cooldown > 0.0:
		return
	if global_position.distance_to(target.global_position) <= attack_range and target.has_method("receive_scp_contact"):
		contact_cooldown = 4.0
		target.receive_scp_contact(scp_id)
		gaze_seconds = 0.0
		global_position = initial_position
