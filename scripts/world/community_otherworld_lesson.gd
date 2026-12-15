extends Node3D
class_name CommunityOtherworldLesson

const SECOND_TEST_SCRIPT := preload("res://scripts/world/otherworld_second_test.gd")

signal return_requested(practice_passed: bool)

const COCKROACH_SCENE := preload("res://scenes/monsters/cockroach_monster.tscn")
const HINTS := [
	"提示 1：先找每箱有幾支筆芯。",
	"提示 2：箱數和總支數都乘上 2，觀察兩個數的比例。",
	"提示 3：36 ÷ 3 = 12，72 ÷ 6 也 = 12；兩個數同乘一個數，商不變。"
]

var player: CharacterBody3D
var source_npc: Node
var package_count := 3
var refill_count := 36
var phase := "observe"
var hint_level := 0
var lesson_environment: Environment
var instruction_label: Label
var count_label: Label
var hint_label: Label
var feedback_label: Label
var controls: VBoxContainer
var practice_input: LineEdit
var practice_submit: Button
var cockroach: CockroachMonster
var escape_started := false
var practice_attempts := 0
var second_test: Node3D

func configure(player_ref: CharacterBody3D, npc_ref: Node) -> void:
	player = player_ref
	source_npc = npc_ref

func get_player_entry_position() -> Vector3:
	return Vector3(0.0, 0.05, 6.0)

func get_world_environment_resource() -> Environment:
	return lesson_environment

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_world()
	_build_cockroach()
	_build_ui()
	_update_counts()

func double_both_counts() -> void:
	if phase != "observe":
		return
	package_count *= 2
	refill_count *= 2
	_update_counts()

func halve_both_counts() -> void:
	if phase != "observe" or package_count % 2 != 0:
		return
	package_count = int(package_count / 2)
	refill_count = int(refill_count / 2)
	_update_counts()

func show_hint() -> void:
	hint_level = mini(hint_level + 1, HINTS.size())
	hint_label.text = "\n".join(HINTS.slice(0, hint_level))

func begin_practice() -> void:
	if phase != "observe":
		return
	phase = "practice"
	instruction_label.text = "練習：2 箱同規格筆芯共 18 支。箱數變成 4 箱，總支數會是多少？"
	controls.get_child(0).visible = false
	controls.get_child(1).visible = false
	controls.get_child(2).visible = false
	controls.get_child(3).visible = false
	phase = "practice"
	practice_input.visible = true
	practice_input.clear()
	practice_input.grab_focus()
	practice_submit.visible = true
	feedback_label.text = "請填入總支數："

func submit_answer(answer: String) -> void:
	if phase != "practice":
		return
	if _numeric_answer(answer) == "36":
		instruction_label.text = "答對了！18 ÷ 2 = 9，36 ÷ 4 也 = 9。請沿倉庫通道尋找裡世界第二題。"
		feedback_label.text = "第一題完成，接著尋找金色光點。"
		practice_input.visible = false
		practice_submit.visible = false
		_begin_second_test_search()
	else:
		practice_attempts += 1
		feedback_label.text = "再試一次：每箱 9 支，4 箱一共幾支？可以逐步查看提示。"
		if practice_attempts >= 3:
			practice_attempts = 0
			show_hint()
			feedback_label.text = "下修提示：每箱 9 支，4 箱就是 9 × 4。請輸入總數。"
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
	second_test.name = "ArtStudioQuotientSecondTest"
	second_test.call("configure", player, "畫室秤 12 疊同款宣紙共重 6 磅。取其中 4 疊，這 4 疊共重幾磅？", "2", "畫室秤 4 疊同款宣紙共重 2 磅。取其中 2 疊，這 2 疊共重幾磅？", "1", Vector3(0.0, 0.0, -5.5))
	second_test.connect("passed", _on_second_test_passed)
	add_child(second_test)
	instruction_label.text = "第一題完成。沿著倉庫通道尋找金色光點，抵達後回答第二題。"
	feedback_label.text = "到達光點後，依題目計算同款宣紙的總重量。"

func _on_second_test_passed() -> void:
	phase = "complete"
	if is_instance_valid(player):
		player.set("is_solving_puzzle", true)
	instruction_label.text = "第二題完成：12 疊取 4 疊是原來的 1/3，重量為 6 ÷ 3 = 2 磅。"
	feedback_label.text = "裡世界兩題都答對了！可以返回表世界。"
	controls.visible = true
	for index in range(4):
		controls.get_child(index).visible = false
	controls.get_child(4).visible = true
	controls.get_child(5).visible = true

func start_escape() -> void:
	if phase != "complete" or escape_started:
		return
	escape_started = true
	instruction_label.text = "倉庫深處傳來刮擦聲！沿地面標記跑回出口。"
	feedback_label.text = "蟑螂怪正在搜尋倉庫。跑向入口，或按 Esc 提早返回。"
	controls.get_child(4).visible = false
	if is_instance_valid(player):
		player.set("is_solving_puzzle", false)
	if is_instance_valid(cockroach):
		cockroach.position = Vector3(0.0, 0.05, -2.5)
		cockroach.patrol_points = [Vector3(0.0, 0.05, -2.5), Vector3(5.5, 0.05, -2.5), Vector3(5.5, 0.05, 1.0), Vector3(0.0, 0.05, 3.0)]
		cockroach.activate_warehouse_hunt()
	await get_tree().create_timer(12.0).timeout
	if is_inside_tree() and escape_started:
		return_to_surface()

func return_to_surface() -> void:
	if phase == "complete":
		return_requested.emit(true)
	else:
		feedback_label.text = "請先完成補救題與裡世界第二題，才能返回表世界。"

func _update_counts() -> void:
	count_label.text = "目前配置：%d 箱 × 每箱 %d 支　｜　總數 %d 支" % [package_count, int(float(refill_count) / float(package_count)), refill_count]

func _build_world() -> void:
	lesson_environment = Environment.new()
	lesson_environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("101723")
	sky_material.sky_horizon_color = Color("693747")
	sky_material.ground_bottom_color = Color("141a20")
	sky_material.ground_horizon_color = Color("4d3c43")
	sky.sky_material = sky_material
	lesson_environment.sky = sky
	lesson_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	lesson_environment.ambient_light_color = Color("85828a")
	lesson_environment.ambient_light_energy = 0.28
	lesson_environment.fog_enabled = true
	lesson_environment.fog_light_color = Color("523943")
	lesson_environment.fog_density = 0.012
	lesson_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_add_block("CommunityOtherworldFloor", Vector3(0.0, -0.2, 0.0), Vector3(24.0, 0.4, 20.0), Color("252a30"))
	_add_block("WarehouseWallLeft", Vector3(-11.8, 2.5, 0.0), Vector3(0.4, 5.0, 20.0), Color("36383a"))
	_add_block("WarehouseWallRight", Vector3(11.8, 2.5, 0.0), Vector3(0.4, 5.0, 20.0), Color("36383a"))
	_add_block("WarehouseWallBack", Vector3(0.0, 2.5, -9.8), Vector3(24.0, 5.0, 0.4), Color("36383a"))
	_add_block("WarehouseCeiling", Vector3(0.0, 4.8, 0.0), Vector3(24.0, 0.25, 20.0), Color("1c2026"))
	_add_block("RatioShelfA", Vector3(-3.5, 0.45, -0.8), Vector3(4.5, 0.9, 2.8), Color("5d5044"))
	_add_block("RatioShelfB", Vector3(3.5, 0.45, -0.8), Vector3(4.5, 0.9, 2.8), Color("4e5858"))
	var red_light := OmniLight3D.new()
	red_light.position = Vector3(0.0, 3.5, -2.0)
	red_light.light_color = Color("d04e62")
	red_light.light_energy = 0.75
	red_light.omni_range = 13.0
	add_child(red_light)
	var exit_light := OmniLight3D.new()
	exit_light.position = Vector3(0.0, 2.2, 7.0)
	exit_light.light_color = Color("e9b982")
	exit_light.light_energy = 0.7
	exit_light.omni_range = 7.0
	add_child(exit_light)

func _build_cockroach() -> void:
	cockroach = COCKROACH_SCENE.instantiate() as CockroachMonster
	cockroach.name = "CommunityOtherworldCockroach"
	cockroach.position = Vector3(0.0, 0.05, -8.0)
	cockroach.patrol_points = [Vector3(0.0, 0.05, -8.0), Vector3(6.0, 0.05, -8.0), Vector3(6.0, 0.05, -4.0)]
	add_child(cockroach)
	cockroach.visible = false

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "CommunityQuotientLessonHUD"
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var panel := PanelContainer.new()
	panel.name = "CommunityQuotientLessonPanel"
	panel.anchor_left = 0.035
	panel.anchor_top = 0.035
	panel.anchor_right = 0.50
	panel.anchor_bottom = 0.64
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.045, 0.055, 0.97)
	style.border_color = Color("a85f68")
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", style)
	layer.add_child(panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	panel.add_child(layout)
	var title := _label("裡世界｜同規格筆芯", 23)
	title.add_theme_color_override("font_color", Color("efd0c8"))
	layout.add_child(title)
	instruction_label = _label("觀察 3 箱、36 支的配置，嘗試讓箱數和總支數同時乘或除相同數。", 17)
	layout.add_child(instruction_label)
	count_label = _label("", 18)
	layout.add_child(count_label)
	hint_label = _label("", 15)
	layout.add_child(hint_label)
	feedback_label = _label("", 16)
	layout.add_child(feedback_label)
	controls = VBoxContainer.new()
	layout.add_child(controls)
	_add_button(controls, "箱數與總支數都加倍", double_both_counts)
	_add_button(controls, "箱數與總支數都減半", halve_both_counts)
	_add_button(controls, "逐步提示", show_hint)
	_add_button(controls, "開始簡短練習", begin_practice)
	_add_button(controls, "跑向出口", start_escape)
	_add_button(controls, "返回活動中心 Esc", return_to_surface)
	controls.get_child(4).visible = false
	controls.get_child(5).visible = false
	practice_input = LineEdit.new()
	practice_input.placeholder_text = "輸入總支數"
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
	button.custom_minimum_size = Vector2(0.0, 36.0)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _label(value: String, size: int) -> Label:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color("f1eee6"))
	return label

func _add_block(node_name: String, at: Vector3, dimensions: Vector3, tint: Color) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = at
	var shape := BoxShape3D.new()
	shape.size = dimensions
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	visual.mesh = mesh
	visual.material_override = _material(tint)
	body.add_child(visual)
	add_child(body)

func _material(tint: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.78
	return material
