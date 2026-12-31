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

func _ready() -> void:
	_build_appearance()
	_choose_target()

func _build_appearance() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.65
	var collision := CollisionShape3D.new()
	collision.shape = capsule
	add_child(collision)
	var visual := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.32
	mesh.height = 1.65
	visual.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = _role_color()
	visual.material_override = material
	add_child(visual)
	var label := Label3D.new()
	label.text = display_name
	label.position = Vector3(0, 1.15, 0)
	label.font_size = 24
	label.pixel_size = 0.008
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)

func _role_color() -> Color:
	match role_id:
		"scientist": return Color(0.78, 0.82, 0.88)
		"security": return Color(0.16, 0.30, 0.48)
		"swat": return Color(0.12, 0.15, 0.19)
		_: return Color(0.72, 0.38, 0.20)

func _choose_target() -> void:
	target_position = patrol_center + Vector3(randf_range(-patrol_half_extents.x, patrol_half_extents.x), 0.0, randf_range(-patrol_half_extents.y, patrol_half_extents.y))
	wait_timer = randf_range(0.5, 1.8)

func _physics_process(delta: float) -> void:
	if wait_timer > 0.0:
		wait_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, move_speed * 4.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * 4.0 * delta)
	else:
		var offset := target_position - global_position
		offset.y = 0.0
		if offset.length() < 0.45 or is_on_wall():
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
