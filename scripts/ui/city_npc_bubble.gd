extends Control
class_name CityNPCBubble

signal closed
signal dialogue_completed(npc: Node)

var npc: Node3D
var turns: Array[Dictionary] = []
var turn_index := 0
var bubble: PanelContainer
var speaker_label: Label
var text_label: Label
var continue_button: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_bubble()

func configure(city_npc: Node) -> void:
	npc = city_npc as Node3D
	turns = city_npc.call("get_dialogue_turns")
	turn_index = 0
	_show_turn()

func _process(_delta: float) -> void:
	if not is_instance_valid(npc) or not is_instance_valid(bubble):
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var camera: Camera3D
	if player:
		camera = player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
	if camera == null or camera.is_position_behind(npc.global_position + Vector3(0.0, 2.7, 0.0)):
		return
	var point := camera.unproject_position(npc.global_position + Vector3(0.0, 2.7, 0.0))
	var viewport_size := get_viewport().get_visible_rect().size
	var panel_size := bubble.size
	bubble.position = Vector2(
		clampf(point.x - panel_size.x * 0.5, 8.0, maxf(8.0, viewport_size.x - panel_size.x - 8.0)),
		clampf(point.y - panel_size.y - 18.0, 8.0, maxf(8.0, viewport_size.y - panel_size.y - 8.0))
	)

func advance_dialogue() -> void:
	if turn_index + 1 < turns.size():
		turn_index += 1
		_show_turn()
		return
	dialogue_completed.emit(npc)
	closed.emit()

func _close_panel() -> void:
	closed.emit()

func _show_turn() -> void:
	if turns.is_empty() or not is_instance_valid(speaker_label):
		return
	var turn: Dictionary = turns[turn_index]
	speaker_label.text = String(turn.get("speaker", "街區居民"))
	text_label.text = String(turn.get("text", ""))
	continue_button.text = "E／點按繼續" if turn_index + 1 < turns.size() else "E／點按結束"

func _build_bubble() -> void:
	bubble = PanelContainer.new()
	bubble.name = "StreetDialogueBubble"
	bubble.custom_minimum_size = Vector2(430.0, 156.0)
	bubble.size = bubble.custom_minimum_size
	bubble.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.035, 0.03, 0.95)
	style.border_color = Color("d2d9b5")
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(13.0)
	bubble.add_theme_stylebox_override("panel", style)
	add_child(bubble)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 6)
	bubble.add_child(layout)
	speaker_label = Label.new()
	speaker_label.add_theme_font_size_override("font_size", 17)
	speaker_label.add_theme_color_override("font_color", Color("d9dfa9"))
	layout.add_child(speaker_label)
	text_label = Label.new()
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.custom_minimum_size = Vector2(390.0, 64.0)
	text_label.add_theme_font_size_override("font_size", 19)
	text_label.add_theme_color_override("font_color", Color("f1eee2"))
	layout.add_child(text_label)
	continue_button = Button.new()
	continue_button.text = "E／點按繼續"
	continue_button.custom_minimum_size = Vector2(0.0, 38.0)
	continue_button.focus_mode = Control.FOCUS_NONE
	continue_button.add_theme_font_size_override("font_size", 15)
	continue_button.pressed.connect(advance_dialogue)
	layout.add_child(continue_button)
