extends Node3D
class_name OtherworldSecondTest

signal passed

var player: CharacterBody3D
var prompt := ""
var correct_answer := ""
var simplified_prompt := ""
var simplified_answer := ""
var location := Vector3(0.0, 0.0, -6.0)
var attempts := 0
var support_level := 0
var _panel: PanelContainer
var _question_label: Label
var _feedback_label: Label
var _answer_input: LineEdit
var _submit_button: Button
var _shade: ColorRect
var _resolved := false

func configure(player_ref: CharacterBody3D, question: String, expected_answer: String, easier_question: String, easier_expected_answer: String, beacon_location: Vector3) -> void:
	player = player_ref
	prompt = question
	correct_answer = expected_answer
	simplified_prompt = easier_question
	simplified_answer = easier_expected_answer
	location = beacon_location

func _ready() -> void:
	_build_beacon()
	_build_ui()

func _build_beacon() -> void:
	var marker := Node3D.new()
	marker.name = "SecondTestBeacon"
	marker.position = location
	add_child(marker)
	var halo := MeshInstance3D.new()
	halo.name = "SearchLight"
	var halo_mesh := CylinderMesh.new()
	halo_mesh.top_radius = 0.95
	halo_mesh.bottom_radius = 0.95
	halo_mesh.height = 0.035
	halo.mesh = halo_mesh
	halo.position = Vector3(0.0, 0.06, 0.0)
	halo.material_override = _glow_material(Color("e6c56e"))
	marker.add_child(halo)
	var core := MeshInstance3D.new()
	core.name = "SecondTestCore"
	var core_mesh := SphereMesh.new()
	core_mesh.radius = 0.26
	core_mesh.height = 0.52
	core.mesh = core_mesh
	core.position = Vector3(0.0, 1.35, 0.0)
	core.material_override = _glow_material(Color("f0d992"))
	marker.add_child(core)
	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 1.4, 0.0)
	light.light_color = Color("edca79")
	light.light_energy = 0.9
	light.omni_range = 5.0
	marker.add_child(light)
	var label := Label3D.new()
	label.text = "裡世界第二題"
	label.position = Vector3(0.0, 2.05, 0.0)
	label.font_size = 26
	label.pixel_size = 0.009
	label.modulate = Color("fff1cf")
	label.outline_size = 5
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.add_child(label)
	var area := Area3D.new()
	area.name = "SecondTestTrigger"
	area.collision_layer = 0
	area.collision_mask = 2
	var shape_node := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 1.8
	shape_node.shape = shape
	shape_node.position.y = 0.9
	area.add_child(shape_node)
	area.body_entered.connect(_on_player_reached)
	marker.add_child(area)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "SecondTestUI"
	layer.layer = 24
	add_child(layer)
	_shade = ColorRect.new()
	_shade.color = Color(0.015, 0.02, 0.024, 0.72)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_shade.visible = false
	layer.add_child(_shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.add_child(center)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(650.0, 350.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("111a19")
	style.border_color = Color("d1bd7e")
	style.set_border_width_all(2)
	style.set_corner_radius_all(16)
	style.set_content_margin_all(22.0)
	_panel.add_theme_stylebox_override("panel", style)
	center.add_child(_panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 14)
	_panel.add_child(layout)
	var title := Label.new()
	title.text = "裡世界第二題"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	layout.add_child(title)
	_question_label = Label.new()
	_question_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_question_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_question_label.add_theme_font_size_override("font_size", 22)
	layout.add_child(_question_label)
	_answer_input = LineEdit.new()
	_answer_input.placeholder_text = "輸入數字答案"
	_answer_input.custom_minimum_size = Vector2(0, 58)
	_answer_input.add_theme_font_size_override("font_size", 23)
	_answer_input.text_submitted.connect(func(_text: String): _submit())
	layout.add_child(_answer_input)
	_submit_button = Button.new()
	_submit_button.text = "送出答案"
	_submit_button.custom_minimum_size = Vector2(0, 54)
	_submit_button.pressed.connect(_submit)
	layout.add_child(_submit_button)
	_feedback_label = Label.new()
	_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_label.add_theme_font_size_override("font_size", 18)
	layout.add_child(_feedback_label)
	_shade.gui_input.connect(_on_shade_input)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.visible = false

func _on_player_reached(body: Node3D) -> void:
	if body != player or _resolved:
		return
	player.set("is_solving_puzzle", true)
	_question_label.text = prompt
	_feedback_label.text = "請輸入答案；答錯會提供更明確的步驟提示。"
	_shade.visible = true
	_panel.visible = true
	_answer_input.clear()
	_answer_input.grab_focus()

func _submit() -> void:
	if _resolved or _answer_input.text.strip_edges().is_empty():
		return
	attempts += 1
	var expected_answer := correct_answer if support_level == 0 else simplified_answer
	if _numeric_answer(_answer_input.text) == _numeric_answer(expected_answer):
		_resolved = true
		_question_label.text = "答對了！第二題完成。"
		_feedback_label.text = "可以按 Esc 返回表世界。"
		_answer_input.editable = false
		_submit_button.disabled = true
		passed.emit()
		return
	if attempts >= 3 and support_level < 3:
		support_level += 1
		attempts = 0
		if support_level == 1:
			_question_label.text = simplified_prompt
			_feedback_label.text = "第一次下修：改用較簡單的數字練習，請重新計算。"
		elif support_level == 2:
			_feedback_label.text = "第二次下修：先列出已知數量，再依題意一步一步計算。"
		else:
			_feedback_label.text = "第三次下修：請查看提示，重新輸入計算結果。"
	else:
		_feedback_label.text = "還沒答對，再試一次。" if support_level == 0 else "依照提示再算一次；這裡不扣 SAN。"
	if support_level >= 3:
		attempts = 0
	else:
		_answer_input.clear()
		_answer_input.grab_focus()

func _numeric_answer(value: String) -> String:
	var matcher := RegEx.new()
	matcher.compile("[+-]?\\d+(?:\\.\\d+)?")
	var result := matcher.search(value.replace(",", ""))
	return result.get_string() if result != null else value.strip_edges().to_lower()

func _on_shade_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and not _resolved:
		_feedback_label.text = "請先完成裡世界第二題，答對後才能返回表世界。"
		get_viewport().set_input_as_handled()

func _glow_material(tint: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.emission_enabled = true
	material.emission = tint
	material.emission_energy_multiplier = 0.8
	material.roughness = 0.35
	return material
