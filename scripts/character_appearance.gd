extends Node3D
## Procedural low-poly character model shared by NPCs and the player.

@export var role_id := "d_class"
@export var cosmetic_style := "standard"
@export var equipped_accessory := "none"

var materials: Dictionary = {}
var animated_arms: Array[MeshInstance3D] = []
var animated_legs: Array[MeshInstance3D] = []
var animation_clock := 0.0
var gait_phase := 0.0
var movement_blend := 0.0
var breathing_clock := 0.0
var torso_mesh: MeshInstance3D
var head_mesh: MeshInstance3D
var previous_yaw := 0.0
var turn_velocity := 0.0

func _ready() -> void:
	build(role_id)

func build(role: String) -> void:
	role_id = role
	for child in get_children():
		child.queue_free()
	materials.clear()
	animated_arms.clear()
	animated_legs.clear()
	var cloth := _mat(_uniform_color())
	var dark := _mat(Color(0.055, 0.065, 0.08))
	var skin := _mat(Color(0.72, 0.48, 0.34))
	var trim := _mat(_trim_color())
	var metal := _mat(Color(0.35, 0.39, 0.43), 0.7)
	var white := _mat(Color(0.82, 0.86, 0.9))
	var rubber := _mat(Color(0.025, 0.03, 0.04))
	var glass := _mat(Color(0.12, 0.32, 0.42), 0.45)
	torso_mesh = _capsule(0.29, 0.72, Vector3(0, -0.02, 0), cloth)
	head_mesh = _sphere(Vector3(0, 0.57, 0), Vector3(0.23, 0.27, 0.22), skin)
	_capsule(0.105, 0.2, Vector3(0, 0.34, 0), skin)
	# Hair / helmet / cap
	match role_id:
		"security", "swat":
			_sphere(Vector3(0, 0.79, 0), Vector3(0.245, 0.15, 0.235), dark)
			_box(Vector3(0, 0.73, -0.205), Vector3(0.31, 0.07, 0.12), dark)
			if role_id == "swat":
				_box(Vector3(0, 0.62, -0.22), Vector3(0.35, 0.09, 0.035), glass)
		"scientist":
			_sphere(Vector3(0, 0.79, 0), Vector3(0.235, 0.12, 0.22), white)
		"foundation_head":
			_sphere(Vector3(0, 0.79, 0), Vector3(0.235, 0.12, 0.22), dark)
			_box(Vector3(0, 0.73, -0.205), Vector3(0.31, 0.07, 0.12), dark)
			_box(Vector3(0, 0.76, -0.23), Vector3(0.28, 0.06, 0.04), trim)
		"rebel_head":
			_sphere(Vector3(0, 0.79, 0), Vector3(0.245, 0.15, 0.235), dark)
			_box(Vector3(0, 0.70, -0.19), Vector3(0.34, 0.12, 0.13), dark)
		_:
			_sphere(Vector3(0, 0.79, 0), Vector3(0.235, 0.105, 0.22), dark)
	# Face details
	_box(Vector3(-0.075, 0.59, -0.195), Vector3(0.045, 0.035, 0.025), dark)
	_box(Vector3(0.075, 0.59, -0.195), Vector3(0.045, 0.035, 0.025), dark)
	_box(Vector3(0, 0.49, -0.205), Vector3(0.09, 0.025, 0.018), dark)
	# Arms and hands
	for side in [-1.0, 1.0]:
		var arm := _capsule(0.085, 0.43, Vector3(side * 0.36, 0.0, 0), cloth)
		animated_arms.append(arm)
		_sphere(Vector3(side * 0.36, -0.27, -0.01), Vector3(0.09, 0.09, 0.09), skin)
		# Cuffs and small glove panels
		_box(Vector3(side * 0.36, -0.205, -0.01), Vector3(0.18, 0.055, 0.16), dark if role_id in ["security", "swat", "rebel_head"] else trim)
		# Side seam on trousers
		_box(Vector3(side * 0.245, -0.55, -0.105), Vector3(0.025, 0.34, 0.025), trim)
		# Boot sole
		_box(Vector3(side * 0.14, -0.895, -0.045), Vector3(0.24, 0.035, 0.35), rubber)
		# Legs and boots
		var leg := _capsule(0.115, 0.48, Vector3(side * 0.14, -0.53, 0), dark if role_id in ["security", "swat", "rebel_head"] else cloth)
		animated_legs.append(leg)
		_box(Vector3(side * 0.14, -0.82, -0.045), Vector3(0.23, 0.13, 0.34), dark)
	# Role-specific uniform details
	if role_id == "scientist":
		_box(Vector3(0, -0.01, -0.151), Vector3(0.42, 0.56, 0.035), white)
		_box(Vector3(0, 0.13, -0.177), Vector3(0.055, 0.28, 0.025), trim)
		_box(Vector3(0.19, 0.08, -0.17), Vector3(0.11, 0.13, 0.04), white)
		# Coat lapels, buttons and ID badge
		_box(Vector3(-0.09, 0.18, -0.19), Vector3(0.12, 0.24, 0.025), white)
		for button_y in [0.13, 0.02, -0.09]:
			_sphere(Vector3(0.035, button_y, -0.2), Vector3(0.018, 0.018, 0.012), metal)
		_box(Vector3(0.2, 0.24, -0.2), Vector3(0.09, 0.12, 0.025), trim)
	elif role_id in ["security", "swat"]:
		_box(Vector3(0, 0.03, -0.17), Vector3(0.5, 0.43, 0.09), dark)
		_box(Vector3(0, 0.09, -0.225), Vector3(0.15, 0.1, 0.025), trim)
		_box(Vector3(0, -0.27, -0.17), Vector3(0.52, 0.09, 0.1), dark)
		for side in [-1.0, 1.0]:
			_box(Vector3(side * 0.23, 0.0, -0.12), Vector3(0.12, 0.2, 0.13), dark)
			_box(Vector3(side * 0.23, -0.02, -0.19), Vector3(0.1, 0.11, 0.035), trim)
		# Shoulder straps, radio and utility pouches
		_box(Vector3(-0.13, 0.12, -0.225), Vector3(0.075, 0.42, 0.035), trim)
		_box(Vector3(0.22, 0.13, -0.23), Vector3(0.1, 0.18, 0.07), dark)
		_box(Vector3(0.22, 0.17, -0.27), Vector3(0.055, 0.035, 0.015), metal)
		_box(Vector3(-0.2, -0.25, -0.23), Vector3(0.14, 0.13, 0.07), dark)
		_box(Vector3(0.2, -0.25, -0.23), Vector3(0.14, 0.13, 0.07), dark)
		# Knee pads
		for side in [-1.0, 1.0]:
			_box(Vector3(side * 0.14, -0.59, -0.12), Vector3(0.19, 0.14, 0.07), dark)
	elif role_id == "foundation_head":
		_box(Vector3(0, -0.01, -0.19), Vector3(0.24, 0.56, 0.045), white)
		_box(Vector3(0, 0.10, -0.22), Vector3(0.055, 0.30, 0.025), dark)
		for button_y in [0.13, 0.02, -0.09]:
			_sphere(Vector3(0.035, button_y, -0.245), Vector3(0.014, 0.014, 0.01), metal)
		_box(Vector3(-0.15, 0.13, -0.22), Vector3(0.12, 0.34, 0.025), cloth)
		_box(Vector3(0.15, 0.13, -0.22), Vector3(0.12, 0.34, 0.025), cloth)
		_box(Vector3(-0.23, 0.18, -0.20), Vector3(0.10, 0.11, 0.025), trim)
	elif role_id == "rebel_head":
		_box(Vector3(0, -0.30, -0.17), Vector3(0.46, 0.10, 0.08), dark)
		_box(Vector3(0, -0.23, -0.22), Vector3(0.16, 0.10, 0.035), trim)
		_box(Vector3(0.0, 0.34, -0.12), Vector3(0.50, 0.15, 0.12), dark)
		_box(Vector3(0.24, 0.03, -0.18), Vector3(0.06, 0.35, 0.04), trim)
		_box(Vector3(-0.22, 0.17, -0.20), Vector3(0.12, 0.12, 0.04), trim)
	else:
		_box(Vector3(0, -0.28, -0.17), Vector3(0.45, 0.08, 0.07), trim)
		_box(Vector3(0.19, 0.12, -0.17), Vector3(0.12, 0.16, 0.04), dark)
		# D-class number patch and simple trouser pockets
		_box(Vector3(-0.2, 0.13, -0.18), Vector3(0.12, 0.14, 0.035), trim)
		_box(Vector3(-0.15, -0.22, -0.16), Vector3(0.13, 0.14, 0.035), cloth)
		_box(Vector3(0.15, -0.22, -0.16), Vector3(0.13, 0.14, 0.035), cloth)
	# Shoulder patches / insignia
	_box(Vector3(-0.31, 0.13, -0.02), Vector3(0.1, 0.11, 0.12), trim)
	_box(Vector3(0.31, 0.13, -0.02), Vector3(0.1, 0.11, 0.12), trim)
	# Belt buckle
	_box(Vector3(0, -0.28, -0.22), Vector3(0.11, 0.07, 0.035), metal)
	# Small belt loops and a back collar detail
	for side in [-1.0, 1.0]:
		_box(Vector3(side * 0.2, -0.27, -0.17), Vector3(0.045, 0.11, 0.04), trim)
	_box(Vector3(0, 0.29, 0.16), Vector3(0.22, 0.12, 0.08), dark)
	_add_accessory()

func _add_accessory() -> void:
	var accessory_root := Node3D.new()
	accessory_root.name = "EquippedAccessory"
	add_child(accessory_root)
	var accent := _mat(Color(0.16, 0.48, 0.58), 0.35)
	var gold := _mat(Color(0.95, 0.72, 0.24), 0.55)
	match equipped_accessory:
		"radio_pack":
			var pack := MeshInstance3D.new()
			var pack_mesh := BoxMesh.new()
			pack_mesh.size = Vector3(0.28, 0.34, 0.13)
			pack.mesh = pack_mesh
			pack.position = Vector3(0.0, -0.01, 0.19)
			pack.material_override = _mat(Color(0.08, 0.12, 0.15))
			accessory_root.add_child(pack)
			var antenna := MeshInstance3D.new()
			var antenna_mesh := BoxMesh.new()
			antenna_mesh.size = Vector3(0.025, 0.19, 0.025)
			antenna.mesh = antenna_mesh
			antenna.position = Vector3(0.1, 0.22, 0.19)
			antenna.material_override = metal_accessory_material()
			accessory_root.add_child(antenna)
		"visor":
			var visor := MeshInstance3D.new()
			var visor_mesh := BoxMesh.new()
			visor_mesh.size = Vector3(0.37, 0.075, 0.055)
			visor.mesh = visor_mesh
			visor.position = Vector3(0.0, 0.63, -0.235)
			visor.material_override = accent
			accessory_root.add_child(visor)
		"foundation_badge":
			var badge := MeshInstance3D.new()
			var badge_mesh := BoxMesh.new()
			badge_mesh.size = Vector3(0.12, 0.15, 0.035)
			badge.mesh = badge_mesh
			badge.position = Vector3(0.19, 0.16, -0.205)
			badge.material_override = gold
			accessory_root.add_child(badge)

func metal_accessory_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.42, 0.48, 0.53)
	material.metallic = 0.7
	return material

func _process(delta: float) -> void:
	var speed_ratio := 0.0
	var actor := get_parent()
	var moving_backwards := false
	if actor is CharacterBody3D:
		var horizontal_velocity := Vector2(actor.velocity.x, actor.velocity.z)
		speed_ratio = clampf(horizontal_velocity.length() / 5.0, 0.0, 1.0)
		if horizontal_velocity.length() > 0.15:
			var facing := -actor.global_transform.basis.z
			moving_backwards = facing.dot(Vector3(actor.velocity.x, 0.0, actor.velocity.z)) < 0.0
		var yaw_delta := wrapf(actor.rotation.y - previous_yaw, -PI, PI)
		turn_velocity = lerpf(turn_velocity, clampf(yaw_delta / maxf(delta, 0.001), -3.0, 3.0), minf(delta * 8.0, 1.0))
		previous_yaw = actor.rotation.y

	# Smoothly blend between idle, walking and running instead of snapping poses.
	movement_blend = move_toward(movement_blend, speed_ratio, delta * 3.5)
	var is_running := speed_ratio > 0.72
	var gait_rate := 5.8 if not is_running else 9.2
	var gait_amplitude := 0.34 if not is_running else 0.62
	var direction := -1.0 if moving_backwards else 1.0
	if movement_blend > 0.025:
		gait_phase += delta * gait_rate * lerpf(0.55, 1.0, speed_ratio)
	var swing := sin(gait_phase) * gait_amplitude * movement_blend * direction
	for index in range(animated_arms.size()):
		var side := -1.0 if index == 0 else 1.0
		animated_arms[index].rotation.x = swing * side
	for index in range(animated_legs.size()):
		var side := -1.0 if index == 0 else 1.0
		animated_legs[index].rotation.x = -swing * side

	breathing_clock += delta * 1.7
	var idle_amount := 1.0 - movement_blend
	var idle_sway := sin(breathing_clock) * 0.018 * idle_amount
	for arm in animated_arms:
		arm.rotation.z = idle_sway
	# Running has a stronger bounce and forward lean; idle uses a subtle breathing motion.
	var bounce_amount := 0.018 if not is_running else 0.055
	position.y = absf(sin(gait_phase * 2.0)) * bounce_amount * movement_blend
	if torso_mesh:
		torso_mesh.rotation.z = clampf(-turn_velocity * 0.035, -0.12, 0.12) + sin(gait_phase) * 0.018 * movement_blend
		torso_mesh.rotation.x = (-0.035 if is_running else 0.0) * movement_blend + sin(breathing_clock) * 0.008 * idle_amount
	if head_mesh:
		head_mesh.rotation.y = clampf(-turn_velocity * 0.025, -0.1, 0.1)
		head_mesh.rotation.x = sin(breathing_clock * 0.5) * 0.012 * idle_amount

func _uniform_color() -> Color:
	match cosmetic_style:
		"blue_uniform": return Color(0.12, 0.30, 0.52)
		"forest_uniform": return Color(0.16, 0.29, 0.19)
	match role_id:
		"scientist": return Color(0.68, 0.73, 0.8)
		"security": return Color(0.12, 0.22, 0.34)
		"swat": return Color(0.09, 0.11, 0.14)
		"rebel", "rebel_head": return Color(0.28, 0.34, 0.24)
		"foundation_head": return Color(0.025, 0.03, 0.045)
		_: return Color(0.68, 0.31, 0.16)

func _trim_color() -> Color:
	if cosmetic_style == "gold_trim":
		return Color(0.95, 0.72, 0.24)
	match role_id:
		"scientist": return Color(0.2, 0.42, 0.72)
		"security": return Color(0.85, 0.72, 0.28)
		"swat": return Color(0.75, 0.12, 0.1)
		"rebel", "rebel_head": return Color(0.72, 0.2, 0.13)
		"foundation_head": return Color(0.86, 0.68, 0.28)
		_: return Color(0.9, 0.68, 0.3)

func _mat(color: Color, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.78
	return material

func _box(pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = pos
	node.material_override = material
	add_child(node)
	return node

func _sphere(pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 12
	mesh.rings = 8
	node.mesh = mesh
	node.position = pos
	node.scale = size * 2.0
	node.material_override = material
	add_child(node)
	return node

func _capsule(radius: float, height: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 4
	node.mesh = mesh
	node.position = pos
	node.material_override = material
	add_child(node)
	return node
