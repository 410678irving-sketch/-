extends Node3D
class_name ResidentialOtherworldLesson

const SECOND_TEST_SCRIPT := preload("res://scripts/world/otherworld_second_test.gd")

signal return_requested(practice_passed: bool)

const HINTS := [
	"提示 1：年齡都增加後，兩人之間的距離會變長還是相同？",
	"提示 2：哥哥增加 2 歲時，妹妹也同時增加 2 歲。",
	"提示 3：(哥哥 + 同一數量) − (妹妹 + 同一數量)，差距不變。"
]
const DENTAL_MONSTER_SCENE := preload("res://scenes/monsters/dental_monster.tscn")

var player: CharacterBody3D
var source_npc: Node
var a_value := 12
var b_value := 8
var initial_difference := 4
var phase := "observe"
var hint_level := 0
var lesson_environment: Environment
var a_label: Label3D
var b_label: Label3D
var difference_label: Label
var instruction_label: Label
var hint_label: Label
var feedback_label: Label
var controls: VBoxContainer
var practice_input: LineEdit
var practice_submit: Button
var dentist: DentalMonster
var escape_started := false
var practice_attempts := 0
var second_test: Node3D

func configure(player_ref: CharacterBody3D, npc_ref: Node) -> void:
	player = player_ref
	source_npc = npc_ref

func get_player_entry_position() -> Vector3:
	return Vector3(0.0, 0.05, 6.5)

func get_world_environment_resource() -> Environment:
	return lesson_environment

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_world()
	_build_dentist()
	_build_ui()
	_update_numbers()

func increase_both() -> void:
	if phase != "observe":
		return
	a_value += 2
	b_value += 2
	_update_numbers()

func decrease_both() -> void:
	if phase != "observe" or mini(a_value, b_value) < 2:
		return
	a_value -= 2
	b_value -= 2
	_update_numbers()

func begin_practice() -> void:
	if phase != "observe":
		return
	phase = "practice"
	instruction_label.text = "練習：兩個數原本是 9 和 5，同時都增加 3 後，兩數差是多少？"
	controls.visible = false
	practice_input.visible = true
	practice_input.clear()
	practice_input.grab_focus()
	practice_submit.visible = true
	feedback_label.text = "選擇差距："

func show_hint() -> void:
	hint_level = mini(hint_level + 1, HINTS.size())
	hint_label.text = "\n".join(HINTS.slice(0, hint_level))

func submit_answer(answer: String) -> void:
	if phase != "practice":
		return
	if _numeric_answer(answer) == "4":
		feedback_label.text = "答對了！9 − 5 = 4；(9 + 3) − (5 + 3) 仍是 4。請沿通道找出裡世界第二題。"
		practice_input.visible = false
		practice_submit.visible = false
		_begin_second_test_search()
	else:
		practice_attempts += 1
		feedback_label.text = "再試一次；兩個數都加 3，彼此相差多少？可以點提示。"
		if practice_attempts >= 3:
			practice_attempts = 0
			show_hint()
			feedback_label.text = "下修提示：9 − 5 = 4；兩人都加 3 後距離仍是 4。照提示再答一次。"
		practice_input.clear()
		practice_input.grab_focus()

func _submit_practice() -> void:
	submit_answer(practice_input.text)

func _numeric_answer(value: String) -> String:
	var matcher := RegEx.new()
	matcher.compile("[+-]?\\d+(?:\\.\\d+)?")
	var result := matcher.search(value.replace(",", ""))
	return result.get_string() if result != null else value.strip_edges()

func _begin_second_test_search() -> void:
	phase = "search"
	controls.visible = false
	if is_instance_valid(player):
		player.set("is_solving_puzzle", false)
	second_test = SECOND_TEST_SCRIPT.new() as Node3D
	second_test.name = "DifferenceInvariantSecondTest"
	second_test.call("configure", player, "兩位志工的年齡原本相差 5 歲。3 年後兩人都增加 3 歲，年齡差是多少？", "5", "哥哥 12 歲、妹妹 8 歲。兩人都長大 2 歲後，年齡差是多少？", "4", Vector3(0.0, 0.0, -5.5))
	second_test.connect("passed", _on_second_test_passed)
	add_child(second_test)
	instruction_label.text = "第一題完成。沿著長廊尋找金色光點，抵達後回答裡世界第二題。"
	feedback_label.text = "往前探索，這裡不會扣 SAN。"

func _on_second_test_passed() -> void:
	phase = "complete"
	if is_instance_valid(player):
		player.set("is_solving_puzzle", true)
	instruction_label.text = "第二題完成：兩數同加 3，差仍是 5。"
	feedback_label.text = "裡世界兩題都答對了！可以返回表世界。"
	controls.visible = true
	for index in range(4):
		controls.get_child(index).visible = false
	controls.get_child(4).visible = true
	controls.get_child(5).visible = true

func return_to_surface() -> void:
	if phase == "complete":
		return_requested.emit(true)
	else:
		feedback_label.text = "請先完成補救題與裡世界第二題，才能返回表世界。"

func start_escape() -> void:
	if phase != "complete" or escape_started:
		return
	escape_started = true
	instruction_label.text = "牙醫怪從霧中靠近！沿著入口方向離開。"
	feedback_label.text = "逃離中……10 秒後返回住宅街，也可按 Esc 提早離開。"
	controls.get_child(4).visible = false
	if is_instance_valid(player):
		player.set("is_solving_puzzle", false)
	if is_instance_valid(dentist):
		dentist.visible = true
		dentist.position = Vector3(0.0, 0.05, -1.0)
		dentist.patrol_points = [Vector3(0.0, 0.05, -1.0), Vector3(2.0, 0.05, -1.0), Vector3(2.0, 0.05, 2.0)]
		dentist.activate_tutorial()
	await get_tree().create_timer(10.0).timeout
	if is_inside_tree() and escape_started:
		return_to_surface()

func _update_numbers() -> void:
	var current_difference := absi(a_value - b_value)
	a_label.text = str(a_value)
	b_label.text = str(b_value)
	difference_label.text = "目前差距：%d　（開始時 %d）" % [current_difference, initial_difference]

func _build_world() -> void:
	lesson_environment = Environment.new()
	lesson_environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("111b32")
	sky_material.sky_horizon_color = Color("714957")
	sky_material.ground_bottom_color = Color("141c25")
	sky_material.ground_horizon_color = Color("665347")
	sky.sky_material = sky_material
	lesson_environment.sky = sky
	lesson_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	lesson_environment.ambient_light_color = Color("788090")
	lesson_environment.ambient_light_energy = 0.32
	lesson_environment.fog_enabled = true
	lesson_environment.fog_light_color = Color("55434d")
	lesson_environment.fog_density = 0.009
	lesson_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC

	_add_block("OtherworldFloor", Vector3(0.0, -0.2, 0.0), Vector3(22.0, 0.4, 20.0), Color("252b31"))
	_add_block("MemoryWallLeft", Vector3(-10.8, 2.5, 0.0), Vector3(0.4, 5.0, 20.0), Color("35393b"))
	_add_block("MemoryWallRight", Vector3(10.8, 2.5, 0.0), Vector3(0.4, 5.0, 20.0), Color("35393b"))
	_add_block("MemoryWallBack", Vector3(0.0, 2.5, -9.8), Vector3(22.0, 5.0, 0.4), Color("35393b"))
	_add_block("AgeMarkerA", Vector3(-3.0, 0.85, -0.8), Vector3(2.5, 1.5, 2.0), Color("826b57"))
	_add_block("AgeMarkerB", Vector3(3.0, 0.85, -0.8), Vector3(2.5, 1.5, 2.0), Color("5d7482"))
	a_label = _add_value("OlderSibling", Vector3(-3.0, 2.0, -1.9), Color("f0c882"))
	b_label = _add_value("YoungerSibling", Vector3(3.0, 2.0, -1.9), Color("a6c3d4"))
	_add_world_label("OLDER", Vector3(-3.0, 1.5, -1.9))
	_add_world_label("YOUNGER", Vector3(3.0, 1.5, -1.9))
	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 4.2, -1.5)
	light.light_color = Color("c99686")
	light.light_energy = 1.2
	light.omni_range = 14.0
	add_child(light)

func _build_dentist() -> void:
	dentist = DENTAL_MONSTER_SCENE.instantiate() as DentalMonster
	dentist.name = "ResidentialOtherworldDentist"
	dentist.set("start_dormant", true)
	dentist.position = Vector3(0.0, 0.05, -7.0)
	dentist.patrol_points = [Vector3(0.0, 0.05, -7.0), Vector3(5.0, 0.05, -7.0), Vector3(5.0, 0.05, -3.0)]
	add_child(dentist)
	dentist.visible = false

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "DifferenceLessonHUD"
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var backdrop := ColorRect.new()
	backdrop.anchor_right = 1.0
	backdrop.anchor_bottom = 1.0
	backdrop.color = Color(0.015, 0.02, 0.03, 0.18)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(backdrop)
	var panel := PanelContainer.new()
	panel.name = "DifferenceLessonPanel"
	panel.anchor_left = 0.04
	panel.anchor_top = 0.04
	panel.anchor_right = 0.47
	panel.anchor_bottom = 0.50
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.045, 0.055, 0.96)
	style.border_color = Color("b58b72")
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", style)
	layer.add_child(panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	panel.add_child(layout)
	var title := Label.new()
	title.text = "裡世界｜差不變"
	title.add_theme_font_size_override("font_size", 23)
	title.add_theme_color_override("font_color", Color("efd7c5"))
	layout.add_child(title)
	instruction_label = _label("觀察：哥哥 12 歲、妹妹 8 歲。同步調整兩個年齡，留意差距。", 17)
	layout.add_child(instruction_label)
	difference_label = _label("", 18)
	layout.add_child(difference_label)
	hint_label = _label("", 15)
	hint_label.add_theme_color_override("font_color", Color("d6c9b1"))
	layout.add_child(hint_label)
	feedback_label = _label("", 17)
	layout.add_child(feedback_label)
	controls = VBoxContainer.new()
	layout.add_child(controls)
	_add_button(controls, "兩人都增加 2 歲　→", increase_both)
	_add_button(controls, "兩人都減少 2 歲　←", decrease_both)
	_add_button(controls, "給我提示 H", show_hint)
	_add_button(controls, "開始簡短練習", begin_practice)
	_add_button(controls, "開始逃離", start_escape)
	_add_button(controls, "返回住宅區 Esc", return_to_surface)
	controls.get_child(4).visible = false
	controls.get_child(5).visible = false
	practice_input = LineEdit.new()
	practice_input.placeholder_text = "輸入年齡差（歲）"
	practice_input.custom_minimum_size = Vector2(0, 48)
	practice_input.visible = false
	layout.add_child(practice_input)
	practice_input.text_submitted.connect(func(_text: String): _submit_practice())
	practice_submit = _add_button(layout, "送出答案", _submit_practice)
	practice_submit.visible = false

func _add_button(parent: Node, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0.0, 38.0)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _label(text_value: String, size: int) -> Label:
	var label := Label.new()
	label.text = text_value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color("f1eee6"))
	return label

func _add_block(node_name: String, position_value: Vector3, size: Vector3, tint: Color) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = position_value
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	visual.mesh = mesh
	visual.material_override = _material(tint)
	body.add_child(visual)
	add_child(body)

func _add_value(node_name: String, position_value: Vector3, tint: Color) -> Label3D:
	var label := Label3D.new()
	label.name = node_name
	label.text = "12"
	label.position = position_value
	label.font_size = 62
	label.pixel_size = 0.012
	label.modulate = tint
	label.outline_size = 6
	add_child(label)
	return label

func _add_world_label(text_value: String, position_value: Vector3) -> void:
	var label := Label3D.new()
	label.text = text_value
	label.position = position_value
	label.font_size = 25
	label.pixel_size = 0.009
	label.modulate = Color("e3dbca")
	label.outline_size = 4
	add_child(label)

func _material(tint: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.6
	return material
