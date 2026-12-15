extends Node3D
class_name SchoolOtherworldLesson

const SECOND_TEST_SCRIPT := preload("res://scripts/world/otherworld_second_test.gd")

signal return_requested(practice_passed: bool)

const HINTS := [
	"提示 1：面積 = 長 × 寬。先算 6 × 4。",
	"提示 2：長從 6 變成 12，是原來的 2 倍；寬從 4 變成 2，是原來的一半。",
	"提示 3：6 × 4 = 24；12 × 2 也 = 24，兩個因數一乘一除同一數，乘積不變。"
]
const SPIDER_SCENE := preload("res://scenes/monsters/spider_monster.tscn")

var player: CharacterBody3D
var source_npc: Node
var phase := "observe"
var hint_level := 0
var lesson_environment: Environment
var instruction_label: Label
var hint_label: Label
var feedback_label: Label
var dimensions_label: Label
var controls: VBoxContainer
var practice_input: LineEdit
var practice_submit: Button
var length_value := 6
var width_value := 4
var spider: SpiderMonster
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
	_build_ui()
	_update_dimensions()

func increase_length_halve_width() -> void:
	if phase != "observe" or width_value < 2:
		return
	length_value *= 2
	width_value /= 2
	_update_dimensions()

func halve_length_double_width() -> void:
	if phase != "observe" or length_value < 2:
		return
	length_value /= 2
	width_value *= 2
	_update_dimensions()

func begin_practice() -> void:
	if phase != "observe":
		return
	phase = "practice"
	instruction_label.text = "練習：花圃長 5 公尺、寬 4 公尺。長變成 10 公尺、寬變成 2 公尺，面積是多少？"
	controls.get_child(0).visible = false
	controls.get_child(1).visible = false
	controls.get_child(2).visible = false
	controls.get_child(3).visible = false
	practice_input.visible = true
	practice_input.clear()
	practice_input.grab_focus()
	practice_submit.visible = true
	feedback_label.text = "選擇面積："

func show_hint() -> void:
	hint_level = mini(hint_level + 1, HINTS.size())
	hint_label.text = "\n".join(HINTS.slice(0, hint_level))

func submit_answer(answer: String) -> void:
	if phase != "practice":
		return
	if _numeric_answer(answer) == "20":
		instruction_label.text = "答對了！長乘 2、寬除以 2，面積不變。請沿教室走道尋找金色光點，回答裡世界第二題。"
		practice_input.visible = false
		practice_submit.visible = false
		_begin_second_test_search()
	else:
		practice_attempts += 1
		feedback_label.text = "再試一次：10 × 2 是多少？可以逐步查看提示。"
		if practice_attempts >= 3:
			practice_attempts = 0
			show_hint()
			feedback_label.text = "下修提示：5 × 4 = 20；10 × 2 也等於 20。照提示再答一次。"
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
	for index in range(controls.get_child_count()):
		controls.get_child(index).visible = false
	if is_instance_valid(player):
		player.set("is_solving_puzzle", false)
	second_test = SECOND_TEST_SCRIPT.new() as Node3D
	second_test.name = "ProductInvariantSecondTest"
	second_test.call("configure", player, "球場長方形練習區長 6 公尺、寬 3 公尺。長變成 12 公尺、寬變成 1.5 公尺後，面積是多少？", "18", "小花圃長 4 公尺、寬 3 公尺。長變成 8 公尺、寬變成 1.5 公尺後，面積是多少？", "12", Vector3(0.0, 0.0, -5.5))
	second_test.connect("passed", _on_second_test_passed)
	add_child(second_test)
	instruction_label.text = "第一題完成。沿教室走道尋找金色光點，抵達後回答裡世界第二題。"
	feedback_label.text = "往前探索，這裡不會扣 SAN。"

func _on_second_test_passed() -> void:
	phase = "complete"
	if is_instance_valid(player):
		player.set("is_solving_puzzle", true)
	instruction_label.text = "第二題完成：長乘 2、寬除以 2，面積維持 18 平方公尺。"
	feedback_label.text = "裡世界兩題都答對了！可以返回表世界。"
	controls.get_child(4).visible = true
	controls.get_child(5).visible = true

func start_escape() -> void:
	if phase != "complete" or escape_started:
		return
	escape_started = true
	instruction_label.text = "蜘蛛從天花板落下！沿著紅色光痕跑向入口。"
	feedback_label.text = "逃離中……10 秒後可安全返回；也可按 Esc 立即返回。"
	controls.get_child(4).visible = false
	if is_instance_valid(player):
		player.set("is_solving_puzzle", false)
	if is_instance_valid(spider):
		spider.position = Vector3(0, 3.4, -1.0)
		spider.patrol_points = [Vector3(0, 3.4, -1.0), Vector3(5.0, 3.4, -1.0), Vector3(8.8, 2.3, 0.5), Vector3(3.0, 0.2, 5.5)]
		spider.activate_ambush()
	await get_tree().create_timer(10.0).timeout
	if is_inside_tree() and escape_started:
		return_to_surface()

func return_to_surface() -> void:
	if phase == "complete":
		return_requested.emit(true)
	else:
		feedback_label.text = "請先完成補救題與裡世界第二題，才能返回表世界。"

func _update_dimensions() -> void:
	dimensions_label.text = "花圃尺寸：%d m × %d m　｜　面積：%d m²" % [length_value, width_value, length_value * width_value]

func _build_world() -> void:
	lesson_environment = Environment.new()
	lesson_environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("111628")
	sky_material.sky_horizon_color = Color("733344")
	sky_material.ground_bottom_color = Color("141a20")
	sky_material.ground_horizon_color = Color("54383c")
	sky.sky_material = sky_material
	lesson_environment.sky = sky
	lesson_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	lesson_environment.ambient_light_color = Color("788090")
	lesson_environment.ambient_light_energy = 0.28
	lesson_environment.fog_enabled = true
	lesson_environment.fog_light_color = Color("49363f")
	lesson_environment.fog_density = 0.012
	lesson_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_add_block("SchoolOtherworldFloor", Vector3(0, -0.2, 0), Vector3(24, 0.4, 20), Color("242a30"))
	_add_block("ClassroomWallLeft", Vector3(-11.8, 2.5, 0), Vector3(0.4, 5, 20), Color("34383e"))
	_add_block("ClassroomWallRight", Vector3(11.8, 2.5, 0), Vector3(0.4, 5, 20), Color("34383e"))
	_add_block("ClassroomWallBack", Vector3(0, 2.5, -9.8), Vector3(24, 5, 0.4), Color("34383e"))
	_add_block("Ceiling", Vector3(0, 4.8, 0), Vector3(24, 0.25, 20), Color("1b2028"))
	_add_block("RectangleBed", Vector3(0, 0.18, -1.0), Vector3(7.2, 0.36, 4.8), Color("493f38"))
	_add_block("RectangleBedSurface", Vector3(0, 0.38, -1.0), Vector3(6.8, 0.08, 4.4), Color("594741"))
	for index in range(24):
		var column := index % 6
		var row := index / 6
		var tile := Color("687b55") if (row + column) % 2 == 0 else Color("81905e")
		_add_block("EqualAreaTile_%02d" % index, Vector3(-2.7 + column * 1.08, 0.46, -2.65 + row * 1.08), Vector3(1.0, 0.08, 1.0), tile)
	var red_light := OmniLight3D.new()
	red_light.position = Vector3(0, 3.5, -1)
	red_light.light_color = Color("d04e62")
	red_light.light_energy = 0.75
	red_light.omni_range = 13
	add_child(red_light)
	var entrance_light := OmniLight3D.new()
	entrance_light.position = Vector3(0, 2.4, 7.0)
	entrance_light.light_color = Color("e9b982")
	entrance_light.light_energy = 0.65
	entrance_light.omni_range = 7
	add_child(entrance_light)
	spider = SPIDER_SCENE.instantiate() as SpiderMonster
	spider.name = "SchoolOtherworldSpider"
	spider.position = Vector3(0, 3.4, -7.0)
	spider.patrol_points = [Vector3(0, 3.4, -7.0), Vector3(8.8, 3.4, -7.0), Vector3(10.8, 1.8, -4.0), Vector3(10.8, 1.1, 1.5)]
	add_child(spider)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "SchoolProductLessonHUD"
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var panel := PanelContainer.new()
	panel.anchor_left = 0.035
	panel.anchor_top = 0.035
	panel.anchor_right = 0.49
	panel.anchor_bottom = 0.64
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.045, 0.055, 0.97)
	style.border_color = Color("b6505b")
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", style)
	layer.add_child(panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 7)
	panel.add_child(layout)
	var title := _label("裡世界｜積不變：長 × 寬", 23)
	title.add_theme_color_override("font_color", Color("efc4bb"))
	layout.add_child(title)
	instruction_label = _label("觀察 6 × 4 的花圃，嘗試將長加倍、寬減半。", 17)
	layout.add_child(instruction_label)
	dimensions_label = _label("", 18)
	layout.add_child(dimensions_label)
	hint_label = _label("", 15)
	layout.add_child(hint_label)
	feedback_label = _label("", 16)
	layout.add_child(feedback_label)
	controls = VBoxContainer.new()
	layout.add_child(controls)
	_add_button(controls, "長加倍、寬減半", increase_length_halve_width)
	_add_button(controls, "長減半、寬加倍", halve_length_double_width)
	_add_button(controls, "提示", show_hint)
	_add_button(controls, "開始練習", begin_practice)
	_add_button(controls, "開始逃離", start_escape)
	_add_button(controls, "返回學校 Esc", return_to_surface)
	controls.get_child(4).visible = false
	controls.get_child(5).visible = false
	practice_input = LineEdit.new()
	practice_input.placeholder_text = "輸入面積（平方公尺）"
	practice_input.custom_minimum_size = Vector2(0, 48)
	practice_input.visible = false
	layout.add_child(practice_input)
	practice_input.text_submitted.connect(func(_text: String): _submit_practice())
	practice_submit = _add_button(layout, "送出答案", _submit_practice)
	practice_submit.visible = false

func _unhandled_input(event: InputEvent) -> void:
	var pause_menu := get_node_or_null("/root/PauseMenu")
	if is_instance_valid(pause_menu) and bool(pause_menu.get("is_open")):
		return
	if event.is_action_pressed("ui_cancel"):
		return_to_surface()

func _add_button(parent: Node, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0, 34)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _label(value: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("f1eee6"))
	return label

func _add_block(node_name: String, at: Vector3, size: Vector3, tint: Color) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = at
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	var mesh := BoxMesh.new()
	mesh.size = size
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = _material(tint)
	body.add_child(visual)
	add_child(body)

func _material(tint: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.76
	return material
