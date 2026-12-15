extends Node3D
class_name AmbientChatGroup

@export var dialogue_lines: PackedStringArray = []
@export var first_appearance_min := 4.0
@export var first_appearance_max := 10.0
@export var interval_min := 10.0
@export var interval_max := 18.0
@export var display_duration := 2.8

var _label: Label3D
var _rng := RandomNumberGenerator.new()
var _time_remaining := 0.0
var _display_remaining := 0.0
var _line_index := 0

func _ready() -> void:
	_rng.randomize()
	_label = get_node_or_null("FloatingAmbientText") as Label3D
	if is_instance_valid(_label):
		_label.visible = false
		_label.modulate.a = 1.0
	_time_remaining = _rng.randf_range(first_appearance_min, first_appearance_max)

func _process(delta: float) -> void:
	if not is_instance_valid(_label) or dialogue_lines.is_empty():
		return
	if _label.visible:
		_display_remaining -= delta
		if _display_remaining <= 0.0:
			_label.visible = false
			_time_remaining = _rng.randf_range(interval_min, interval_max)
		return
	_time_remaining -= delta
	if _time_remaining <= 0.0:
		_label.text = dialogue_lines[_line_index % dialogue_lines.size()]
		_line_index += 1
		_display_remaining = display_duration
		_label.visible = true
