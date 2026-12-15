extends Node3D
class_name OtherworldMathLesson

const SECOND_TEST_SCRIPT := preload("res://scripts/world/otherworld_second_test.gd")

signal return_requested(practice_passed: bool)

const HINTS := [
	"提示 1：想想物品只是換到另一邊，總數會不會因此增加或減少？",
	"提示 2：每次 A 增加 1 件時，B 會同時減少 1 件；也可以反方向移動。",
	"提示 3：一邊增加與另一邊減少相同數量，兩邊合計保持不變。"
]
const PRACTICE_QUESTION := "練習：A 籃有 4 件、B 籃有 3 件。從 B 籃移 1 件到 A 籃後，兩籃合計有幾件？"

var player: CharacterBody3D
var source_npc: Node
var phase := "observe"
var demo_a := 3
var demo_b := 5
var demo_total := 8
var transfer_count := 0
var practice_passed := false
var hint_level := 0
var audio_muted := false
var lesson_environment: Environment
var transition_tween: Tween
var transition_finished := false
var sound_player: AudioStreamPlayer
var canvas: CanvasLayer
var lesson_card: PanelContainer
var title_label: Label
var instruction_label: Label
var observation_label: Label
var hint_label: Label
var feedback_label: Label
var demo_controls: HBoxContainer
var practice_controls: HBoxContainer
var transfer_to_a_button: Button
var transfer_to_b_button: Button
var begin_practice_button: Button
var practice_input: LineEdit
var practice_submit: Button
var sound_button: Button
var return_button: Button
var demo_a_value: Label3D
var demo_b_value: Label3D
var demo_a_slots: Array[MeshInstance3D] = []
var demo_b_slots: Array[MeshInstance3D] = []
var transition_overlay: ColorRect
var transition_skip_button: Button
var practice_attempts := 0
var second_test: Node3D

func configure(player_ref: CharacterBody3D, npc_ref: Node) -> void:
	player = player_ref
	source_npc = npc_ref

func get_player_entry_position() -> Vector3:
	return Vector3(0.0, 0.05, 8.0)

func get_world_environment_resource() -> Environment:
	return lesson_environment

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_world()
	_build_ui()
	_play_transition()

func _input(event: InputEvent) -> void:
	var pause_menu := get_node_or_null("/root/PauseMenu")
	if is_instance_valid(pause_menu) and bool(pause_menu.get("is_open")):
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key := (event as InputEventKey).keycode
	if transition_overlay != null and transition_overlay.visible:
		if key == KEY_ESCAPE or key == KEY_ENTER or key == KEY_KP_ENTER or key == KEY_SPACE:
			_finish_transition_intro()
			get_viewport().set_input_as_handled()
		return
	match key:
		KEY_ESCAPE:
			if phase == "complete":
				return_to_surface()
			else:
				feedback_label.text = "請先完成補救題與裡世界第二題，才能返回表世界。"
		KEY_LEFT:
			if phase == "observe":
				move_from_a_to_b()
		KEY_RIGHT:
			if phase == "observe":
				move_from_b_to_a()
		KEY_H:
			show_next_hint()
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if phase == "observe":
				begin_practice()
			elif phase == "complete":
				return_to_surface()
		_:
			return
	get_viewport().set_input_as_handled()

func move_from_b_to_a() -> void:
	if phase != "observe" or demo_b <= 0:
		return
	demo_a += 1
	demo_b -= 1
	transfer_count += 1
	_update_demo_visuals()
	_update_ui()

func move_from_a_to_b() -> void:
	if phase != "observe" or demo_a <= 0:
		return
	demo_a -= 1
	demo_b += 1
	transfer_count += 1
	_update_demo_visuals()
	_update_ui()

func show_next_hint() -> void:
	hint_level = mini(hint_level + 1, HINTS.size())
	_update_ui()

func begin_practice() -> void:
	if phase != "observe" or transfer_count <= 0:
		return
	phase = "practice"
	feedback_label.text = ""
	_update_ui()

func submit_practice_answer(answer: String) -> void:
	if phase != "practice":
		return
	if _numeric_answer(answer) == "7":
		feedback_label.text = "答對了！4 件加 3 件共 7 件；移動 1 件只是改變分配，合計沒有改變。請尋找前方的金色光點，完成裡世界第二題。"
		_play_feedback_tone(true)
		_begin_second_test_search()
	else:
		practice_attempts += 1
		feedback_label.text = "再想想：物品只是從一個籃子移到另一個籃子。可以按 H 查看提示，不會扣 SAN。"
		if practice_attempts >= 3:
			practice_attempts = 0
			show_next_hint()
			feedback_label.text = "下修提示：先算 4 + 3；移動 1 件不會改變合計。請填入結果。"
		practice_input.clear()
		practice_input.grab_focus()
		_play_feedback_tone(false)
	_update_ui()

func _submit_practice() -> void:
	submit_practice_answer(practice_input.text)

func _numeric_answer(value: String) -> String:
	var matcher := RegEx.new()
	matcher.compile("[+-]?\\d+(?:\\.\\d+)?")
	var result := matcher.search(value.replace(",", ""))
	return result.get_string() if result != null else value.strip_edges()

func _begin_second_test_search() -> void:
	phase = "search"
	practice_passed = false
	demo_controls.visible = false
	begin_practice_button.visible = false
	practice_controls.visible = false
	return_button.visible = false
	if is_instance_valid(player):
		player.set("is_solving_puzzle", false)
	second_test = SECOND_TEST_SCRIPT.new() as Node3D
	second_test.name = "SumInvariantSecondTest"
	second_test.call("configure", player, "C 籃有 5 件、D 籃有 2 件。把 D 籃的 1 件移到 C 籃後，兩籃合計有幾件？", "7", "C 籃有 3 件、D 籃有 2 件。把一件移到 C 籃後，總數是多少？", "5", Vector3(0.0, 0.0, -6.0))
	second_test.connect("passed", _on_second_test_passed)
	add_child(second_test)
	instruction_label.text = "第一題完成。沿著通道尋找金色光點，抵達後回答裡世界第二題。"

func _on_second_test_passed() -> void:
	practice_passed = true
	phase = "complete"
	if is_instance_valid(player):
		player.set("is_solving_puzzle", true)
	feedback_label.text = "兩題都答對了！可以返回表世界。"
	return_button.visible = true
	_update_ui()

func return_to_surface() -> void:
	return_requested.emit(practice_passed)

func _build_world() -> void:
	lesson_environment = Environment.new()
	lesson_environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_style := ProceduralSkyMaterial.new()
	sky_style.sky_top_color = Color("111a36")
	sky_style.sky_horizon_color = Color("803d60")
	sky_style.ground_bottom_color = Color("101825")
	sky_style.ground_horizon_color = Color("743448")
	sky_style.energy_multiplier = 0.78
	sky.sky_material = sky_style
	lesson_environment.sky = sky
	lesson_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	lesson_environment.ambient_light_color = Color("495264")
	lesson_environment.ambient_light_energy = 0.3
	lesson_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	lesson_environment.fog_enabled = true
	lesson_environment.fog_light_color = Color("563849")
	lesson_environment.fog_density = 0.008
	lesson_environment.fog_sky_affect = 0.12

	var floor_material := _make_material(Color("192426"), 0.12, 0.28)
	_add_solid_box("OtherworldFloor", Vector3(0.0, -0.2, 0.0), Vector3(24.0, 0.35, 24.0), floor_material)
	_add_solid_box("RearWallLeft", Vector3(-9.3, 3.0, -11.7), Vector3(5.4, 6.0, 0.45), _make_material(Color("202b30"), 0.05, 0.84))
	_add_solid_box("RearWallRight", Vector3(9.3, 3.0, -11.7), Vector3(5.4, 6.0, 0.45), _make_material(Color("202b30"), 0.05, 0.84))
	_add_solid_box("RearWallHeader", Vector3(0.0, 5.8, -11.7), Vector3(13.2, 0.4, 0.45), _make_material(Color("202b30"), 0.05, 0.84))
	_add_solid_box("LeftWall", Vector3(-11.7, 3.0, 0.0), Vector3(0.45, 6.0, 24.0), _make_material(Color("20292d"), 0.02, 0.88))
	_add_solid_box("RightWall", Vector3(11.7, 3.0, 0.0), Vector3(0.45, 6.0, 24.0), _make_material(Color("182226"), 0.04, 0.84))
	_add_solid_box("FrontWallLeft", Vector3(-8.0, 3.0, 11.7), Vector3(8.0, 6.0, 0.45), _make_material(Color("182226"), 0.02, 0.88))
	_add_solid_box("FrontWallRight", Vector3(8.0, 3.0, 11.7), Vector3(8.0, 6.0, 0.45), _make_material(Color("182226"), 0.02, 0.88))

	var aisle_material := _make_material(Color("263235"), 0.08, 0.67)
	for side in [-1.0, 1.0]:
		for depth in [-5.5, -1.5, 2.5]:
			_add_solid_box("BentShelf", Vector3(side * 8.1, 1.15, depth), Vector3(2.7, 2.3, 0.5), aisle_material)
			_add_visual_box("ShelfEdge", Vector3(side * 6.72, 1.0, depth), Vector3(0.12, 0.12, 0.72), Color("667276"), 0.18, 0.48)
	_add_visual_box("FloorSeamRed", Vector3(0.0, 0.005, -3.7), Vector3(0.055, 0.012, 16.0), Color("743d43"), 0.1, 0.45, true)
	_add_visual_box("WallScar", Vector3(0.0, 4.1, -11.44), Vector3(0.08, 3.0, 0.025), Color("794348"), 0.0, 0.7, true)

	_build_rift_skyline()

	var directional := DirectionalLight3D.new()
	directional.rotation_degrees = Vector3(-44.0, -24.0, 0.0)
	directional.light_color = Color("8799a4")
	directional.light_energy = 0.34
	directional.shadow_enabled = true
	add_child(directional)
	var cold_light := OmniLight3D.new()
	cold_light.position = Vector3(0.0, 4.5, -2.0)
	cold_light.light_color = Color("7c9daf")
	cold_light.light_energy = 0.72
	cold_light.omni_range = 14.0
	cold_light.shadow_enabled = false
	add_child(cold_light)
	var anomaly_light := OmniLight3D.new()
	anomaly_light.name = "AnomalyRedLight"
	anomaly_light.position = Vector3(4.8, 2.3, -5.8)
	anomaly_light.light_color = Color("a54249")
	anomaly_light.light_energy = 0.6
	anomaly_light.omni_range = 8.0
	anomaly_light.shadow_enabled = false
	add_child(anomaly_light)
	var pulse := create_tween().set_loops()
	pulse.tween_property(anomaly_light, "light_energy", 0.95, 1.35)
	pulse.tween_property(anomaly_light, "light_energy", 0.45, 1.8)

	_build_demo_station("A", Vector3(-2.2, 0.0, -0.8), Color("9a6458"), demo_a_slots)
	_build_demo_station("B", Vector3(2.2, 0.0, -0.8), Color("607c80"), demo_b_slots)
	_update_demo_visuals()

func _build_rift_skyline() -> void:
	var portal_material := _make_material(Color("9c2449"), 0.16, 0.36, true)
	portal_material.emission = Color("d32451")
	portal_material.emission_energy_multiplier = 1.2
	for ring_index in range(3):
		var ring_mesh := TorusMesh.new()
		ring_mesh.inner_radius = 2.3 + float(ring_index) * 0.5
		ring_mesh.outer_radius = 2.65 + float(ring_index) * 0.5
		ring_mesh.rings = 48
		ring_mesh.ring_segments = 10
		var ring := MeshInstance3D.new()
		ring.name = "RiftRing_%d" % ring_index
		ring.mesh = ring_mesh
		ring.position = Vector3(0.0, 7.3, -15.5 - float(ring_index) * 0.12)
		ring.rotation_degrees = Vector3(90.0, 0.0, float(ring_index) * 9.0)
		ring.material_override = portal_material
		add_child(ring)
	var core := MeshInstance3D.new()
	core.name = "RiftCore"
	var core_mesh := SphereMesh.new()
	core_mesh.radius = 1.8
	core_mesh.height = 3.6
	core.mesh = core_mesh
	core.position = Vector3(0.0, 7.3, -15.3)
	core.scale = Vector3(1.25, 0.78, 0.25)
	core.material_override = _make_material(Color("8d2445"), 0.0, 0.22, true)
	add_child(core)
	var buildings := [
		Vector3(-16.0, 3.8, 2.6), Vector3(-11.0, 5.1, 3.1), Vector3(-6.4, 3.4, 2.5),
		Vector3(-2.3, 4.5, 2.2), Vector3(3.1, 3.7, 2.5), Vector3(7.2, 5.2, 3.0),
		Vector3(12.0, 3.3, 2.5), Vector3(16.2, 4.3, 2.8)
	]
	for index in range(buildings.size()):
		var building: Vector3 = buildings[index]
		_add_visual_box("DistantCommunityBuilding", Vector3(building.x, building.y * 0.5, -22.0), Vector3(building.z, building.y, 1.6), Color("283347"), 0.05, 0.88)
		var window_color := Color("ba5361") if index % 2 == 0 else Color("6986a3")
		for floor_index in range(1, 4):
			_add_visual_box("DistantWindow", Vector3(building.x, float(floor_index) * 0.74, -21.12), Vector3(0.28, 0.42, 0.035), window_color, 0.0, 0.45, true)
	for index in range(12):
		var shard := MeshInstance3D.new()
		shard.name = "FloatingRiftFragment"
		var shard_mesh := BoxMesh.new()
		shard_mesh.size = Vector3(0.25 + float(index % 3) * 0.16, 0.75 + float(index % 4) * 0.26, 0.1)
		shard.mesh = shard_mesh
		shard.position = Vector3(-8.0 + float((index * 7) % 16), 4.0 + float((index * 5) % 8), -14.8 - float(index % 3) * 0.5)
		shard.rotation_degrees = Vector3(float(index * 19), 0.0, float(index * 31))
		shard.material_override = _make_material(Color("4a2637") if index % 2 == 0 else Color("763145"), 0.08, 0.55, index % 4 == 0)
		add_child(shard)
	var rift_light := OmniLight3D.new()
	rift_light.position = Vector3(0.0, 6.5, -14.0)
	rift_light.light_color = Color("d33d64")
	rift_light.light_energy = 1.6
	rift_light.omni_range = 28.0
	rift_light.shadow_enabled = false
	add_child(rift_light)

func _build_demo_station(letter: String, location: Vector3, tint: Color, slots: Array[MeshInstance3D]) -> void:
	var station := Node3D.new()
	station.name = "QuantityStation" + letter
	station.position = location
	add_child(station)
	_add_visual_box("DisplayTable", Vector3(0.0, 0.64, 0.0), Vector3(2.75, 0.45, 1.6), Color("303a3c"), 0.12, 0.47, false, station)
	_add_visual_box("DisplayTop", Vector3(0.0, 0.9, 0.0), Vector3(2.78, 0.08, 1.62), Color("566569"), 0.08, 0.36, false, station)
	var letter_label := _make_3d_label(letter + " 架", Vector3(0.0, 2.65, -0.3), 64, tint)
	station.add_child(letter_label)
	var count_label := _make_3d_label("0", Vector3(0.0, 2.0, -0.22), 96, Color("ede6d6"))
	station.add_child(count_label)
	if letter == "A":
		demo_a_value = count_label
	else:
		demo_b_value = count_label
	for index in range(12):
		var cube := MeshInstance3D.new()
		cube.name = "ItemBlock_%02d" % index
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.3, 0.26, 0.32)
		cube.mesh = mesh
		cube.position = Vector3(-0.52 + float(index % 4) * 0.35, 1.09 + float(index / 4) * 0.28, 0.18 + float(index / 4) * 0.1)
		cube.material_override = _make_material(tint.darkened(0.22 + float(index % 3) * 0.07), 0.08, 0.52)
		station.add_child(cube)
		slots.append(cube)
	_add_visual_box("StationGlow", Vector3(0.0, 0.04, 0.0), Vector3(3.0, 0.025, 1.9), tint.darkened(0.35), 0.18, 0.45, true, station)


func _build_ui() -> void:
	canvas = CanvasLayer.new()
	canvas.name = "OtherworldLessonUI"
	canvas.layer = 30
	add_child(canvas)
	var shade := ColorRect.new()
	shade.name = "LessonShade"
	shade.color = Color(0.01, 0.025, 0.03, 0.46)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.add_child(center)
	lesson_card = PanelContainer.new()
	lesson_card.name = "LessonCard"
	lesson_card.custom_minimum_size = Vector2(850.0, 590.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.055, 0.06, 0.94)
	style.border_color = Color("879a93")
	style.set_border_width_all(2)
	style.set_corner_radius_all(16)
	style.set_content_margin_all(22.0)
	lesson_card.add_theme_stylebox_override("panel", style)
	center.add_child(lesson_card)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 11)
	lesson_card.add_child(layout)
	title_label = _make_label(27, Color("d9e1d1"))
	layout.add_child(title_label)
	instruction_label = _make_label(18, Color("e8e6dc"))
	instruction_label.custom_minimum_size.y = 54.0
	layout.add_child(instruction_label)
	observation_label = _make_label(19, Color("e0d5b4"))
	observation_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	observation_label.custom_minimum_size.y = 35.0
	layout.add_child(observation_label)
	hint_label = _make_label(17, Color("d5cca9"))
	hint_label.custom_minimum_size.y = 44.0
	layout.add_child(hint_label)

	demo_controls = HBoxContainer.new()
	demo_controls.add_theme_constant_override("separation", 12)
	layout.add_child(demo_controls)
	transfer_to_a_button = _make_button("B → A　移 1 件", 62)
	transfer_to_a_button.pressed.connect(move_from_b_to_a)
	demo_controls.add_child(transfer_to_a_button)
	transfer_to_b_button = _make_button("A → B　移 1 件", 62)
	transfer_to_b_button.pressed.connect(move_from_a_to_b)
	demo_controls.add_child(transfer_to_b_button)
	begin_practice_button = _make_button("開始基礎練習", 58)
	begin_practice_button.pressed.connect(begin_practice)
	layout.add_child(begin_practice_button)

	practice_controls = HBoxContainer.new()
	practice_controls.add_theme_constant_override("separation", 12)
	layout.add_child(practice_controls)
	practice_input = LineEdit.new()
	practice_input.placeholder_text = "輸入答案（件）"
	practice_input.custom_minimum_size = Vector2(250, 56)
	practice_input.add_theme_font_size_override("font_size", 22)
	practice_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	practice_input.text_submitted.connect(func(_text: String): _submit_practice())
	practice_controls.add_child(practice_input)
	practice_submit = _make_button("送出答案", 58)
	practice_submit.pressed.connect(_submit_practice)
	practice_controls.add_child(practice_submit)
	feedback_label = _make_label(17, Color("e7d8b2"))
	feedback_label.custom_minimum_size.y = 46.0
	layout.add_child(feedback_label)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	layout.add_child(footer)
	var hint_button := _make_button("下一層提示 H", 48)
	hint_button.pressed.connect(show_next_hint)
	footer.add_child(hint_button)
	sound_button = _make_button("音效：開", 48)
	sound_button.pressed.connect(_toggle_audio)
	footer.add_child(sound_button)
	return_button = _make_button("答對兩題後返回表世界（Esc）", 48)
	return_button.visible = false
	return_button.pressed.connect(return_to_surface)
	footer.add_child(return_button)
	_build_transition_overlay()
	_update_ui()

func _build_transition_overlay() -> void:
	transition_overlay = ColorRect.new()
	transition_overlay.name = "WorldTransitionFade"
	transition_overlay.color = Color(0.005, 0.012, 0.016, 1.0)
	transition_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	transition_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.add_child(transition_overlay)
	var title := _make_label(25, Color("d0d9d4"))
	title.text = "超市的燈光逐盞暗去，貨架在霧中錯位……"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.anchor_left = 0.1
	title.anchor_right = 0.9
	title.anchor_top = 0.42
	title.anchor_bottom = 0.52
	transition_overlay.add_child(title)
	transition_skip_button = _make_button("略過轉場", 46)
	transition_skip_button.anchor_left = 0.72
	transition_skip_button.anchor_right = 0.9
	transition_skip_button.anchor_top = 0.88
	transition_skip_button.anchor_bottom = 0.96
	transition_skip_button.pressed.connect(_finish_transition_intro)
	transition_overlay.add_child(transition_skip_button)
	lesson_card.visible = false

func _play_transition() -> void:
	sound_player = AudioStreamPlayer.new()
	sound_player.name = "OtherworldTransitionSound"
	sound_player.volume_db = -20.0
	sound_player.stream = _make_transition_sound()
	add_child(sound_player)
	if not audio_muted:
		sound_player.play()
	transition_tween = create_tween()
	transition_tween.tween_property(transition_overlay, "color:a", 0.78, 0.28)
	transition_tween.tween_interval(0.22)
	transition_tween.tween_property(transition_overlay, "color:a", 0.0, 1.1)
	transition_tween.finished.connect(_finish_transition_intro)

func _finish_transition_intro() -> void:
	if transition_finished:
		return
	transition_finished = true
	if transition_tween != null and transition_tween.is_running():
		transition_tween.kill()
	transition_overlay.visible = false
	lesson_card.visible = true

func _make_transition_sound() -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	wav.stereo = false
	var sample_count := int(wav.mix_rate * 1.05)
	var data := PackedByteArray()
	for index in range(sample_count):
		var time := float(index) / float(wav.mix_rate)
		var frequency := 62.0 + 18.0 * sin(time * 3.1)
		var envelope := clampf(minf(time / 0.08, (1.05 - time) / 0.18), 0.0, 1.0)
		var value := int(sin(TAU * frequency * time) * envelope * 4000.0)
		var encoded := value & 0xffff
		data.append(encoded & 0xff)
		data.append((encoded >> 8) & 0xff)
	wav.data = data
	return wav

func _play_feedback_tone(success: bool) -> void:
	if audio_muted or not is_instance_valid(sound_player):
		return
	if sound_player.playing:
		sound_player.stop()
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	wav.stereo = false
	var sample_count := int(wav.mix_rate * 0.18)
	var data := PackedByteArray()
	var frequency := 900.0 if success else 260.0
	for index in range(sample_count):
		var time := float(index) / float(wav.mix_rate)
		var envelope := clampf(minf(time / 0.01, (0.18 - time) / 0.06), 0.0, 1.0)
		var value := int(sin(TAU * frequency * time) * envelope * 1800.0)
		var encoded := value & 0xffff
		data.append(encoded & 0xff)
		data.append((encoded >> 8) & 0xff)
	wav.data = data
	sound_player.stream = wav
	sound_player.play()

func _toggle_audio() -> void:
	audio_muted = not audio_muted
	sound_button.text = "音效：關" if audio_muted else "音效：開"
	if audio_muted and is_instance_valid(sound_player):
		sound_player.stop()

func _update_ui() -> void:
	if not is_instance_valid(title_label):
		return
	match phase:
		"observe":
			title_label.text = "裡世界｜觀察數量移動"
			instruction_label.text = "物品在兩座架子間移動。請按按鈕，觀察 A、B 的數量與合計如何變化。鍵盤可用 ←／→ 移動，Enter 開始練習。"
			observation_label.text = "A 架 %d 件　＋　B 架 %d 件　＝　合計 %d 件（起始合計 %d）　｜　已移動 %d 次" % [demo_a, demo_b, demo_a + demo_b, demo_total, transfer_count]
			demo_controls.visible = true
			begin_practice_button.visible = true
			begin_practice_button.disabled = transfer_count <= 0
			practice_controls.visible = false
			feedback_label.text = "先實際移動至少 1 件，再開始基礎練習。" if feedback_label.text.is_empty() and transfer_count == 0 else feedback_label.text
			transfer_to_a_button.disabled = demo_b <= 0
			transfer_to_b_button.disabled = demo_a <= 0
		"practice":
			title_label.text = "基礎練習｜和不變"
			instruction_label.text = PRACTICE_QUESTION + "　請填入數字答案，答錯可以再試，不會扣 SAN。"
			observation_label.text = "練習題數量比超市員工的原始問題少，先用剛才的移動經驗來判斷。"
			demo_controls.visible = false
			begin_practice_button.visible = false
			practice_controls.visible = true
		"complete":
			title_label.text = "概念掌握｜可以回到表世界"
			instruction_label.text = "兩題都已答對。返回表世界後，繼續完成本區另一題。"
			observation_label.text = "裡世界補救題與搜尋後的第二題都已通過。"
			demo_controls.visible = false
			begin_practice_button.visible = false
			practice_controls.visible = false
		"search":
			title_label.text = "尋找第二題｜和不變"
			observation_label.text = "沿著通道尋找金色光點，走近後就會出現第二題。"
			demo_controls.visible = false
			begin_practice_button.visible = false
			practice_controls.visible = false
	if hint_level == 0:
		hint_label.text = "提示尚未使用。需要時按「下一層提示 H」，會依序顯示三層引導。"
	else:
		hint_label.text = HINTS[hint_level - 1]
	if is_instance_valid(return_button):
		return_button.visible = practice_passed and phase == "complete"


func _update_demo_visuals() -> void:
	if is_instance_valid(demo_a_value):
		demo_a_value.text = str(demo_a)
	if is_instance_valid(demo_b_value):
		demo_b_value.text = str(demo_b)
	for index in range(demo_a_slots.size()):
		demo_a_slots[index].visible = index < demo_a
	for index in range(demo_b_slots.size()):
		demo_b_slots[index].visible = index < demo_b

func _make_3d_label(caption: String, location: Vector3, size: int, tint: Color) -> Label3D:
	var label := Label3D.new()
	label.text = caption
	label.position = location
	label.font_size = size
	label.pixel_size = 0.009
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = tint
	label.outline_size = 6
	label.outline_modulate = Color("101719")
	return label

func _add_solid_box(node_name: String, location: Vector3, dimensions: Vector3, material: Material) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = location
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = dimensions
	shape.shape = box_shape
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = dimensions
	mesh.mesh = box_mesh
	mesh.material_override = material
	body.add_child(mesh)
	add_child(body)

func _add_visual_box(node_name: String, location: Vector3, dimensions: Vector3, tint: Color, metallic: float, roughness: float, emissive: bool = false, parent: Node3D = null) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = location
	instance.material_override = _make_material(tint, metallic, roughness, emissive)
	if parent == null:
		add_child(instance)
	else:
		parent.add_child(instance)
	return instance

func _make_material(tint: Color, metallic: float, roughness: float, emissive: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.metallic = metallic
	material.roughness = roughness
	if emissive:
		material.emission_enabled = true
		material.emission = tint
		material.emission_energy_multiplier = 0.34
	return material

func _make_label(size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func _make_button(caption: String, min_height: float) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0.0, min_height)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 18)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("31463f")
	normal.border_color = Color("93a399")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(9)
	normal.set_content_margin_all(8.0)
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("496157")
	button.add_theme_stylebox_override("hover", hover)
	return button



