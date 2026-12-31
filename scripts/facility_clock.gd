extends Node
## Facility clock: daytime hours last 30 real seconds, nighttime hours last 5.
signal hour_changed(hour: int)
signal time_changed(hour: int, minute: int, is_night: bool)

const DAY_HOUR_SECONDS := 30.0
const NIGHT_HOUR_SECONDS := 5.0
const DAY_START := 6
const NIGHT_START := 18

@export_range(0, 23) var start_hour := 8
@export_range(0, 59) var start_minute := 0

var hour := 8
var minute := 0
var _minute_progress := 0.0
var _clock_label: Label

func _ready() -> void:
	hour = start_hour
	minute = start_minute
	_build_clock_display()
	var npc_manager := get_parent().get_node_or_null("FacilityNPCs")
	if npc_manager != null and npc_manager.has_method("set_night_lockdown"):
		time_changed.connect(npc_manager.set_night_lockdown)
	_emit_time()

func _process(delta: float) -> void:
	var seconds_per_hour := DAY_HOUR_SECONDS if _is_daytime() else NIGHT_HOUR_SECONDS
	_minute_progress += delta * 60.0 / seconds_per_hour
	while _minute_progress >= 1.0:
		_minute_progress -= 1.0
		minute += 1
		if minute >= 60:
			minute = 0
			hour = (hour + 1) % 24
			hour_changed.emit(hour)
		_emit_time()

func _is_daytime() -> bool:
	return hour >= DAY_START and hour < NIGHT_START

func _emit_time() -> void:
	var night := not _is_daytime()
	time_changed.emit(hour, minute, night)
	if is_instance_valid(_clock_label):
		_clock_label.text = "%02d:%02d  |  %s" % [hour, minute, "NIGHT" if night else "DAY"]

func _build_clock_display() -> void:
	var layer := CanvasLayer.new()
	layer.name = "ClockHUD"
	add_child(layer)
	_clock_label = Label.new()
	_clock_label.name = "FacilityTime"
	_clock_label.anchor_left = 1.0
	_clock_label.anchor_right = 1.0
	_clock_label.offset_left = -190.0
	_clock_label.offset_right = -18.0
	_clock_label.offset_top = 18.0
	_clock_label.offset_bottom = 48.0
	_clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_clock_label.add_theme_font_size_override("font_size", 20)
	_clock_label.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
	layer.add_child(_clock_label)
