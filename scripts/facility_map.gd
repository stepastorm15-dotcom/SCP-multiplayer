extends Node3D
## Procedural greybox layout for the first SCP facility sector.

const WALL_HEIGHT := 3.6
const WALL_THICKNESS := 0.3
const FLOOR_THICKNESS := 0.25

var wall_material: StandardMaterial3D
var floor_material: StandardMaterial3D
var accent_material: StandardMaterial3D

func _ready() -> void:
	_make_materials()
	_build_floor(Vector3(0, -0.15, 0), Vector3(44, FLOOR_THICKNESS, 34))
	_build_room(Vector3(-13, 0, 0), Vector2(14, 14), "D BLOCK", "D-CLASS HOUSING")
	_build_room(Vector3(5, 0, -9), Vector2(14, 10), "LAB", "RESEARCH LABORATORY")
	_build_room(Vector3(5, 0, 8), Vector2(14, 10), "SECURITY", "SECURITY CONTROL")
	_build_room(Vector3(19, 0, 0), Vector2(8, 14), "SWAT", "RESPONSE UNIT")
	_build_corridor(Vector3(-1, 0, 0), Vector2(14, 4), "CENTRAL CORRIDOR")
	_build_corridor(Vector3(5, 0, -2.5), Vector2(4, 9), "")
	_build_corridor(Vector3(5, 0, 2.5), Vector2(4, 9), "")
	_build_scp_doors()

func _make_materials() -> void:
	wall_material = StandardMaterial3D.new()
	wall_material.albedo_color = Color(0.28, 0.31, 0.35)
	wall_material.roughness = 0.92
	floor_material = StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.16, 0.18, 0.21)
	floor_material.roughness = 0.95
	accent_material = StandardMaterial3D.new()
	accent_material.albedo_color = Color(0.55, 0.12, 0.1)
	accent_material.emission_enabled = true
	accent_material.emission = Color(0.25, 0.025, 0.02)

func _build_room(center: Vector3, size: Vector2, sign_text: String, subtitle: String) -> void:
	_build_floor(Vector3(center.x, -0.12, center.z), Vector3(size.x, FLOOR_THICKNESS, size.y))
	_add_wall(Vector3(center.x, WALL_HEIGHT / 2.0, center.z - size.y / 2.0), Vector3(size.x, WALL_HEIGHT, WALL_THICKNESS))
	_add_wall(Vector3(center.x, WALL_HEIGHT / 2.0, center.z + size.y / 2.0), Vector3(size.x, WALL_HEIGHT, WALL_THICKNESS))
	_add_wall(Vector3(center.x - size.x / 2.0, WALL_HEIGHT / 2.0, center.z), Vector3(WALL_THICKNESS, WALL_HEIGHT, size.y))
	_add_wall(Vector3(center.x + size.x / 2.0, WALL_HEIGHT / 2.0, center.z), Vector3(WALL_THICKNESS, WALL_HEIGHT, size.y))
	if not sign_text.is_empty():
		_add_sign(Vector3(center.x, 2.8, center.z - size.y / 2.0 + 0.22), sign_text, subtitle)

func _build_corridor(center: Vector3, size: Vector2, sign_text: String) -> void:
	_build_floor(Vector3(center.x, -0.12, center.z), Vector3(size.x, FLOOR_THICKNESS, size.y))
	if size.x >= size.y:
		_add_wall(Vector3(center.x, WALL_HEIGHT / 2.0, center.z - size.y / 2.0), Vector3(size.x, WALL_HEIGHT, WALL_THICKNESS))
		_add_wall(Vector3(center.x, WALL_HEIGHT / 2.0, center.z + size.y / 2.0), Vector3(size.x, WALL_HEIGHT, WALL_THICKNESS))
	else:
		_add_wall(Vector3(center.x - size.x / 2.0, WALL_HEIGHT / 2.0, center.z), Vector3(WALL_THICKNESS, WALL_HEIGHT, size.y))
		_add_wall(Vector3(center.x + size.x / 2.0, WALL_HEIGHT / 2.0, center.z), Vector3(WALL_THICKNESS, WALL_HEIGHT, size.y))
	if not sign_text.is_empty():
		_add_sign(Vector3(center.x, 2.7, center.z), sign_text, "SECTOR A")

func _build_floor(pos: Vector3, dimensions: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	add_child(body)
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = floor_material
	body.add_child(visual)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	body.add_child(collision)

func _add_wall(pos: Vector3, dimensions: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	add_child(body)
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = wall_material
	body.add_child(visual)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	body.add_child(collision)

func _add_sign(pos: Vector3, heading: String, detail: String) -> void:
	var sign := Label3D.new()
	sign.position = pos
	sign.text = heading + "\n" + detail
	sign.font_size = 42
	sign.pixel_size = 0.012
	sign.modulate = Color(0.8, 0.86, 0.92)
	sign.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	add_child(sign)

func _build_scp_doors() -> void:
	for index in range(3):
		var door := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.22, 2.8, 2.2)
		door.mesh = mesh
		door.material_override = accent_material
		door.position = Vector3(-1.0 + index * 3.0, 1.4, -5.2)
		add_child(door)
