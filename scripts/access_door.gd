extends StaticBody3D
class_name AccessDoor

@export_range(0, 5) var required_access_level: int = 1
@export var door_label: String = "SECURITY DOOR"
@export var open_angle_degrees: float = 95.0
@export var door_size: Vector3 = Vector3(0.22, 2.8, 3.2)

var is_open := false
var _closed_rotation := 0.0
var _mesh: MeshInstance3D
var _collision: CollisionShape3D
var _status_light: MeshInstance3D
var _door_material: StandardMaterial3D

func _ready() -> void:
	_closed_rotation = rotation.y
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.24, 0.29, 0.34)
	_door_material = material
	material.metallic = 0.72
	material.roughness = 0.38
	_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = door_size
	_mesh.mesh = box
	_mesh.material_override = material
	add_child(_mesh)
	_collision = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box.size
	_collision.shape = shape
	add_child(_collision)
	_status_light = MeshInstance3D.new()
	var light_mesh := BoxMesh.new()
	light_mesh.size = Vector3(0.07, 0.12, 0.035)
	_status_light.mesh = light_mesh
	_status_light.position = Vector3(0.0, 1.12, -0.13)
	var light_material := StandardMaterial3D.new()
	light_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light_material.albedo_color = Color(0.9, 0.18, 0.12)
	light_material.emission_enabled = true
	light_material.emission = Color(0.9, 0.08, 0.04)
	_status_light.material_override = light_material
	add_child(_status_light)

func interact(access_level: int) -> String:
	if access_level < required_access_level:
		return "Доступ запрещён: " + door_label + ". Требуется уровень %d." % required_access_level
	is_open = not is_open
	_collision.set_deferred("disabled", is_open)
	var target := _closed_rotation + (deg_to_rad(open_angle_degrees) if is_open else 0.0)
	var light_material := _status_light.material_override as StandardMaterial3D
	light_material.albedo_color = Color(0.15, 0.85, 0.3) if is_open else Color(0.9, 0.18, 0.12)
	light_material.emission = Color(0.08, 0.8, 0.2) if is_open else Color(0.9, 0.08, 0.04)
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "rotation:y", target, 0.65)
	return "Дверь открыта: " + door_label if is_open else "Дверь закрыта: " + door_label
