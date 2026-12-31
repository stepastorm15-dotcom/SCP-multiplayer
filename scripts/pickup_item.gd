extends Area3D
class_name PickupItem

@export_enum("access_card", "armor", "helmet", "weapon", "medkit") var item_type: String = "access_card"
@export_range(0, 5) var access_level: int = 1
@export var item_id: String = "item"
@export var display_name: String = "Предмет"
@export var health_bonus: int = 0

var _taken := false
var _visual: MeshInstance3D
var _base_y := 0.0
var _animation_time := 0.0

func _ready() -> void:
	monitoring = true
	monitorable = true
	var shape_node := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.9
	shape_node.shape = shape
	add_child(shape_node)
	_visual = MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.45, 0.45, 0.45)
	_visual.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = _get_color()
	material.metallic = 0.25
	_visual.material_override = material
	add_child(_visual)
	_base_y = position.y
	_visual.rotation_degrees = Vector3(12.0, 0.0, 12.0)

func _process(delta: float) -> void:
	if _taken or not is_instance_valid(_visual):
		return
	_animation_time += delta
	_visual.position.y = sin(_animation_time * 2.2) * 0.10
	_visual.rotate_y(delta * 0.9)
	_visual.rotation.x = deg_to_rad(12.0) + sin(_animation_time * 1.4) * 0.06

func _get_color() -> Color:
	match item_type:
		"access_card": return Color(0.2, 0.65, 0.95)
		"armor": return Color(0.25, 0.35, 0.28)
		"helmet": return Color(0.55, 0.58, 0.62)
		"weapon": return Color(0.65, 0.25, 0.18)
		"medkit": return Color(0.85, 0.85, 0.85)
		_: return Color(0.8, 0.7, 0.25)

func interact(player: Node) -> String:
	if _taken:
		return "Предмет уже подобран."
	if player == null or not player.has_method("collect_pickup"):
		return "Этот предмет нельзя подобрать."
	var result: String = player.collect_pickup(item_type, item_id, access_level, health_bonus, display_name)
	if result.begins_with("Получено"):
		_taken = true
		monitoring = false
		monitorable = false
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(_visual, "scale", Vector3.ZERO, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tween.tween_property(_visual, "position:y", _visual.position.y + 0.35, 0.18)
		tween.chain().tween_callback(queue_free)
	return result
