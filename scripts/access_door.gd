extends StaticBody3D
class_name AccessDoor

@export_range(0, 5) var required_access_level: int = 1
@export var door_label: String = "SECURITY DOOR"
@export var open_angle_degrees: float = 95.0

var is_open := false
var _closed_rotation := 0.0
var _mesh: MeshInstance3D
var _collision: CollisionShape3D

func _ready() -> void:
	_closed_rotation = rotation.y
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.24, 0.29, 0.34)
	material.metallic = 0.72
	material.roughness = 0.38
	_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.22, 2.8, 3.2)
	_mesh.mesh = box
	_mesh.material_override = material
	add_child(_mesh)
	_collision = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box.size
	_collision.shape = shape
	add_child(_collision)

func interact(access_level: int) -> String:
	if access_level < required_access_level:
		return "Доступ запрещён: " + door_label + ". Требуется уровень %d." % required_access_level
	is_open = not is_open
	_collision.set_deferred("disabled", is_open)
	var target := _closed_rotation + (deg_to_rad(open_angle_degrees) if is_open else 0.0)
	var tween := create_tween()
	tween.tween_property(self, "rotation:y", target, 0.45)
	return "Дверь открыта: " + door_label if is_open else "Дверь закрыта: " + door_label
