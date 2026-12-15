extends Control
class_name InteractionCutscene

const DURATION := 3.0

var elapsed := 0.0
var kind := "door_unlock"
var title := "互動"
var tool_name := "工具"
var cinematic_view: SubViewportContainer
var scene_view: SubViewport
var door_scene: Node3D
var locker_scene: Node3D
var console_scene: Node3D
var door_leaf: Node3D
var key_rig: Node3D
var lock_core: Node3D
var door_handle: Node3D
var cinematic_camera: Camera3D
var locker_leaf: Node3D
var locker_person: Node3D
var locker_arm: Node3D
var typewriter_carriage: Node3D
var typewriter_typebar: Node3D
var typewriter_keys: Array[MeshInstance3D] = []
var typed_paper_lines: Array[MeshInstance3D] = []
var typewriter_cursor: MeshInstance3D
var candle_flame: MeshInstance3D
var candle_light: OmniLight3D

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(true)
	_build_cinematic_scene()
	resized.connect(_layout_cinematic_view)
	queue_redraw()

func configure(info: Dictionary) -> void:
	kind = String(info.get("kind", "door_unlock"))
	title = String(info.get("title", "互動"))
	tool_name = String(info.get("tool", "工具"))
	elapsed = 0.0
	if is_instance_valid(cinematic_view):
		cinematic_view.visible = kind in ["door_unlock", "door_open", "door_close", "locker_enter", "locker_exit", "operate_console"]
	_update_cinematic_scene()
	queue_redraw()

func _process(delta: float) -> void:
	elapsed = minf(elapsed + delta, DURATION)
	_update_cinematic_scene()
	queue_redraw()

func _draw() -> void:
	var view := get_viewport_rect().size
	if view.x <= 0.0 or view.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, view), Color(0.008, 0.013, 0.014, 0.94), true)
	draw_rect(Rect2(Vector2(0.0, 0.0), Vector2(view.x, view.y * 0.12)), Color(0.003, 0.006, 0.007, 0.98), true)
	draw_rect(Rect2(Vector2(0.0, view.y * 0.88), Vector2(view.x, view.y * 0.12)), Color(0.003, 0.006, 0.007, 0.98), true)
	var card_size := Vector2(minf(view.x * 0.78, 920.0), minf(view.y * 0.78, 570.0))
	var card := Rect2((view - card_size) * 0.5, card_size)
	draw_rect(card, Color(0.018, 0.028, 0.029, 0.99), true)
	draw_rect(card, Color("8b9a8c"), false, 2.0)
	var font := get_theme_default_font()
	if font == null:
		return
	draw_string(font, Vector2(card.position.x + 26.0, card.position.y + 38.0), "%s  /  %s" % [title, tool_name], HORIZONTAL_ALIGNMENT_LEFT, card.size.x - 52.0, 22, Color("d9ded2"))
	draw_line(Vector2(card.position.x + 26.0, card.position.y + 52.0), Vector2(card.end.x - 26.0, card.position.y + 52.0), Color("58645e"), 1.0)
	var instruction_y := card.end.y - 48.0
	draw_string(font, Vector2(card.position.x + 24.0, instruction_y), _instruction_text(), HORIZONTAL_ALIGNMENT_CENTER, card.size.x - 48.0, 18, Color("e0e4d9"))
	var progress_bar := Rect2(card.position.x + 26.0, card.end.y - 25.0, card.size.x - 52.0, 6.0)
	draw_rect(progress_bar, Color("1c2726"), true)
	draw_rect(Rect2(progress_bar.position, Vector2(progress_bar.size.x * clampf(elapsed / DURATION, 0.0, 1.0), progress_bar.size.y)), Color("b09a61"), true)

func _layout_cinematic_view() -> void:
	if not is_instance_valid(cinematic_view):
		return
	var view := get_viewport_rect().size
	var card_size := Vector2(minf(view.x * 0.78, 920.0), minf(view.y * 0.78, 570.0))
	var card_position := (view - card_size) * 0.5
	cinematic_view.position = card_position + Vector2(12.0, 62.0)
	cinematic_view.size = Vector2(card_size.x - 24.0, card_size.y - 130.0)
	if is_instance_valid(scene_view):
		# A non-stretching SubViewportContainer displays the viewport at its native
		# size. Keep both dimensions identical so the rendered scene stays inside
		# the framed cutscene area at every window size.
		scene_view.size = Vector2i(maxi(1, roundi(cinematic_view.size.x)), maxi(1, roundi(cinematic_view.size.y)))
	queue_redraw()

func _build_cinematic_scene() -> void:
	cinematic_view = SubViewportContainer.new()
	cinematic_view.name = "CinematicViewport"
	cinematic_view.stretch = false
	cinematic_view.clip_contents = true
	cinematic_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cinematic_view.visible = false
	add_child(cinematic_view)
	scene_view = SubViewport.new()
	scene_view.name = "Cinematic3D"
	scene_view.size = Vector2i(1024, 576)
	scene_view.own_world_3d = true
	scene_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	scene_view.msaa_3d = Viewport.MSAA_2X
	cinematic_view.add_child(scene_view)
	var scene_root := Node3D.new()
	scene_root.name = "CinematicScene"
	scene_view.add_child(scene_root)
	var environment_node := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("111816")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("64726d")
	environment.ambient_light_energy = 0.42
	environment_node.environment = environment
	scene_root.add_child(environment_node)
	cinematic_camera = Camera3D.new()
	cinematic_camera.position = Vector3(1.05, 0.18, 4.8)
	cinematic_camera.fov = 36.0
	cinematic_camera.current = true
	scene_root.add_child(cinematic_camera)
	cinematic_camera.look_at(Vector3(0.0, 0.05, 0.0), Vector3.UP)
	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-32.0, -28.0, -18.0)
	key_light.light_color = Color("c4c8aa")
	key_light.light_energy = 0.8
	key_light.shadow_enabled = true
	scene_root.add_child(key_light)
	var fill_light := OmniLight3D.new()
	fill_light.position = Vector3(-1.7, 1.25, 1.4)
	fill_light.light_color = Color("8eaa98")
	fill_light.light_energy = 1.1
	fill_light.omni_range = 5.0
	scene_root.add_child(fill_light)
	door_scene = Node3D.new()
	door_scene.name = "DoorCutaway"
	scene_root.add_child(door_scene)
	_build_door_scene(door_scene)
	locker_scene = Node3D.new()
	locker_scene.name = "LockerCutaway"
	scene_root.add_child(locker_scene)
	_build_locker_scene(locker_scene)
	console_scene = Node3D.new()
	console_scene.name = "ConsoleCutaway"
	scene_root.add_child(console_scene)
	_build_console_scene(console_scene)
	_layout_cinematic_view()

func _build_door_scene(parent: Node3D) -> void:
	var wall_mat := _material(Color("1c2826"), 0.0, 0.88)
	var door_mat := _material(Color("202725"), 0.05, 0.7)
	var edge_mat := _material(Color("090e0e"), 0.15, 0.52)
	var trim_mat := _material(Color("6f6851"), 0.72, 0.35)
	var plate_mat := _material(Color("111817"), 0.35, 0.5)
	var metal_mat := _material(Color("7d795f"), 0.82, 0.25)
	var green_mat := _material(Color("315c3d"), 0.42, 0.28)
	green_mat.emission_enabled = true
	green_mat.emission = Color("12351d")
	green_mat.emission_energy_multiplier = 0.25
	_add_box(parent, "DoorBackdrop", Vector3(4.6, 3.5, 0.3), Vector3(0.0, 0.0, -0.48), wall_mat)
	_add_box(parent, "DoorFrameLeft", Vector3(0.12, 3.35, 0.25), Vector3(-0.92, 0.0, -0.08), edge_mat)
	_add_box(parent, "DoorFrameRight", Vector3(0.12, 3.35, 0.25), Vector3(0.92, 0.0, -0.08), edge_mat)
	_add_box(parent, "DoorFrameTop", Vector3(1.96, 0.14, 0.25), Vector3(0.0, 1.67, -0.08), edge_mat)
	_add_box(parent, "DoorJambHighlight", Vector3(0.025, 3.18, 0.035), Vector3(-0.80, 0.0, 0.11), trim_mat)
	door_leaf = Node3D.new()
	door_leaf.name = "DoorLeafHinge"
	door_leaf.position = Vector3(-0.78, 0.0, 0.0)
	parent.add_child(door_leaf)
	_add_box(door_leaf, "ModernDarkDoor", Vector3(1.54, 3.08, 0.16), Vector3(0.78, 0.0, 0.0), door_mat)
	_add_box(door_leaf, "DoorInset", Vector3(1.36, 2.9, 0.025), Vector3(0.78, 0.0, 0.095), _material(Color("252c29"), 0.0, 0.78))
	_add_box(door_leaf, "HandleBackplate", Vector3(0.12, 0.36, 0.045), Vector3(1.39, -0.25, 0.13), trim_mat)
	door_handle = Node3D.new()
	door_handle.name = "LeverPivot"
	door_handle.position = Vector3(1.39, -0.24, 0.18)
	door_leaf.add_child(door_handle)
	_add_box(door_handle, "HandleLever", Vector3(0.38, 0.045, 0.055), Vector3(-0.17, 0.0, 0.0), metal_mat)
	_add_cylinder(door_handle, "HandlePivot", 0.055, 0.08, Vector3.ZERO, metal_mat, Vector3(PI * 0.5, 0.0, 0.0))
	_add_box(door_leaf, "LockPlate", Vector3(0.16, 0.4, 0.035), Vector3(1.39, -0.48, 0.14), plate_mat)
	_add_cylinder(door_leaf, "KeyholeRim", 0.055, 0.028, Vector3(1.39, -0.45, 0.17), trim_mat, Vector3(PI * 0.5, 0.0, 0.0))
	_add_cylinder(door_leaf, "Keyhole", 0.026, 0.03, Vector3(1.39, -0.45, 0.19), _material(Color("050808"), 0.0, 0.3), Vector3(PI * 0.5, 0.0, 0.0))
	_add_box(parent, "AccessReader", Vector3(0.13, 0.27, 0.06), Vector3(1.13, -0.05, 0.08), edge_mat)
	_add_box(parent, "AccessReaderScreen", Vector3(0.055, 0.11, 0.02), Vector3(1.13, 0.0, 0.122), _emissive_material(Color("4f8794")))
	_add_clover(door_leaf, Vector3(1.39, 0.02, 0.16), green_mat, 0.06)
	lock_core = Node3D.new()
	lock_core.position = Vector3(1.39, -0.45, 0.2)
	door_leaf.add_child(lock_core)
	_add_cylinder(lock_core, "RotatingLockPlug", 0.052, 0.035, Vector3(0.0, 0.0, 0.015), metal_mat, Vector3(PI * 0.5, 0.0, 0.0))
	_add_cylinder(lock_core, "RotatingKeySlot", 0.012, 0.04, Vector3(0.0, -0.005, 0.042), _material(Color("070a09"), 0.0, 0.32), Vector3(PI * 0.5, 0.0, 0.0))
	key_rig = Node3D.new()
	key_rig.name = "EmployeeKey"
	parent.add_child(key_rig)
	var key_mat := _material(Color("b7b7a0"), 0.88, 0.2)
	# The key points toward the viewer so its tip visibly enters the keyhole.
	_add_box(key_rig, "KeyShaft", Vector3(0.055, 0.055, 0.74), Vector3(0.0, 0.0, 0.40), key_mat)
	for tooth in range(3):
		_add_box(key_rig, "KeyTooth_%d" % tooth, Vector3(0.12, 0.045, 0.055), Vector3(0.045, -0.02, 0.08 + float(tooth) * 0.10), key_mat)
	_add_cylinder(key_rig, "KeyBowRing", 0.12, 0.045, Vector3(0.0, 0.0, 0.84), key_mat, Vector3(PI * 0.5, 0.0, 0.0))
	_add_clover(key_rig, Vector3(0.0, 0.0, 0.87), green_mat, 0.035)
	key_rig.position = Vector3(1.39, -0.45, 1.45)

func _build_locker_scene(parent: Node3D) -> void:
	var cabinet_mat := _material(Color("293a3a"), 0.18, 0.62)
	var trim_mat := _material(Color("586463"), 0.48, 0.44)
	var vent_mat := _material(Color("172322"), 0.16, 0.6)
	_add_box(parent, "LockerWall", Vector3(4.5, 3.5, 0.25), Vector3(0.0, 0.0, -0.7), _material(Color("111a19"), 0.0, 0.9))
	for column in range(3):
		var x := -0.92 + float(column) * 0.92
		if column == 1:
			# Open cavity replaces the duplicate static center door.
			var cavity := _material(Color("111a1b"), 0.08, 0.82)
			_add_box(parent, "LockerInteriorBack", Vector3(0.78, 2.70, 0.045), Vector3(x, 0.0, -0.57), cavity)
			_add_box(parent, "LockerInteriorLeft", Vector3(0.045, 2.72, 0.47), Vector3(x - 0.39, 0.0, -0.32), cabinet_mat)
			_add_box(parent, "LockerInteriorRight", Vector3(0.045, 2.72, 0.47), Vector3(x + 0.39, 0.0, -0.32), cabinet_mat)
			_add_box(parent, "LockerInteriorTop", Vector3(0.78, 0.045, 0.47), Vector3(x, 1.35, -0.32), cabinet_mat)
			_add_box(parent, "LockerInteriorFloor", Vector3(0.78, 0.045, 0.47), Vector3(x, -1.35, -0.32), cabinet_mat)
		else:
			_add_box(parent, "LockerBody_%d" % column, Vector3(0.88, 2.88, 0.48), Vector3(x, 0.0, -0.32), cabinet_mat)
			_add_box(parent, "LockerDoor_%d" % column, Vector3(0.82, 2.78, 0.08), Vector3(x, 0.0, -0.03), cabinet_mat)
			for vent in range(5):
				_add_box(parent, "Vent_%d_%d" % [column, vent], Vector3(0.18, 0.025, 0.018), Vector3(x, 0.88 - float(vent) * 0.09, 0.026), vent_mat)
	var active_door := _material(Color("34484a"), 0.25, 0.55)
	locker_leaf = Node3D.new()
	locker_leaf.name = "LockerDoorHinge"
	locker_leaf.position = Vector3(-0.41, 0.0, 0.04)
	parent.add_child(locker_leaf)
	_add_box(locker_leaf, "ActiveLockerDoor", Vector3(0.82, 2.78, 0.09), Vector3(0.41, 0.0, 0.0), active_door)
	_add_box(locker_leaf, "LockerHandle", Vector3(0.045, 0.31, 0.06), Vector3(0.73, -0.05, 0.08), _material(Color("7d897e"), 0.75, 0.32))
	for vent in range(5):
		_add_box(locker_leaf, "ActiveVent_%d" % vent, Vector3(0.2, 0.025, 0.018), Vector3(0.38, 0.9 - float(vent) * 0.09, 0.055), vent_mat)
	locker_person = Node3D.new()
	locker_person.name = "PlayerSilhouette"
	locker_person.position = Vector3(-1.1, -1.18, 0.6)
	parent.add_child(locker_person)
	var silhouette_mat := _material(Color("111919"), 0.0, 0.88)
	var uniform_mat := _material(Color("202d2b"), 0.0, 0.82)
	_add_sphere(locker_person, "Head", Vector3(0.0, 1.76, 0.0), Vector3(0.17, 0.22, 0.17), silhouette_mat)
	_add_sphere(locker_person, "Hair", Vector3(0.0, 1.88, -0.045), Vector3(0.19, 0.19, 0.18), silhouette_mat)
	_add_box(locker_person, "LongStraightHair", Vector3(0.34, 0.78, 0.13), Vector3(0.0, 1.20, 0.10), silhouette_mat)
	_add_box(locker_person, "Torso", Vector3(0.48, 0.75, 0.28), Vector3(0.0, 1.18, 0.0), uniform_mat)
	_add_box(locker_person, "LongSleeveLeft", Vector3(0.14, 0.62, 0.15), Vector3(-0.31, 1.20, 0.04), uniform_mat)
	_add_box(locker_person, "LongSleeveRight", Vector3(0.14, 0.62, 0.15), Vector3(0.31, 1.20, 0.04), uniform_mat)
	_add_box(locker_person, "UniformSkirt", Vector3(0.48, 0.54, 0.36), Vector3(0.0, 0.55, 0.0), uniform_mat)
	_add_box(locker_person, "LegLeft", Vector3(0.13, 0.49, 0.15), Vector3(-0.13, 0.13, 0.0), silhouette_mat)
	_add_box(locker_person, "LegRight", Vector3(0.13, 0.49, 0.15), Vector3(0.13, 0.13, 0.0), silhouette_mat)
	_add_box(locker_person, "Pack", Vector3(0.36, 0.52, 0.17), Vector3(-0.03, 1.22, -0.19), silhouette_mat)
	locker_arm = _add_box(locker_person, "ReachingArm", Vector3(0.13, 0.66, 0.14), Vector3(0.36, 1.24, 0.09), silhouette_mat)
	locker_arm.rotation.z = -0.5

func _build_console_scene(parent: Node3D) -> void:
	var stone := _material(Color("39352d"), 0.0, 0.98)
	var black_enamel := _material(Color("121514"), 0.38, 0.28)
	var brass := _material(Color("8a6940"), 0.82, 0.28)
	var key_cap := _material(Color("202321"), 0.48, 0.3)
	var paper := _material(Color("c7b995"), 0.0, 0.95)
	var ink := _material(Color("3c3024"), 0.0, 0.94)
	var cave_wall := _add_box(parent, "TypewriterCaveWall", Vector3(5.0, 3.5, 0.24), Vector3(0.0, 0.0, -0.86), stone)
	for rock_index in range(11):
		var rock_x := -2.1 + float((rock_index * 7) % 11) * 0.39
		var rock_y := -1.4 + float((rock_index * 5) % 7) * 0.43
		var rock := _add_box(parent, "WallRock_%02d" % rock_index, Vector3(0.28 + float(rock_index % 3) * 0.14, 0.18 + float(rock_index % 2) * 0.17, 0.09), Vector3(rock_x, rock_y, -0.70), stone)
		rock.rotation.z = float(rock_index % 4) * 0.11 - 0.16
	_add_box(parent, "StoneSavePlinth", Vector3(3.3, 0.34, 1.52), Vector3(0.0, -1.02, -0.02), _material(Color("4b4539"), 0.0, 0.92))
	_add_box(parent, "TypewriterBase", Vector3(1.82, 0.18, 1.04), Vector3(0.0, -0.77, 0.0), black_enamel)
	_add_box(parent, "TypewriterFrontHousing", Vector3(1.7, 0.42, 0.7), Vector3(0.0, -0.58, 0.19), black_enamel)
	_add_box(parent, "TypewriterGoldTrim", Vector3(1.73, 0.035, 0.72), Vector3(0.0, -0.35, 0.18), brass)
	_add_box(parent, "TypewriterFrontNameplate", Vector3(0.5, 0.095, 0.035), Vector3(0.0, -0.59, 0.55), brass)
	_add_box(parent, "KeyboardDeck", Vector3(1.56, 0.055, 0.64), Vector3(0.0, -0.34, 0.17), _material(Color("282925"), 0.35, 0.38))
	for row in range(4):
		var key_count := 9 if row < 3 else 7
		for column in range(key_count):
			var x := (float(column) - float(key_count - 1) * 0.5) * 0.165
			var z := 0.38 - float(row) * 0.145
			var key := _add_cylinder(parent, "TypeKey_%02d_%02d" % [row, column], 0.048, 0.065, Vector3(x, -0.285, z), key_cap)
			key.rotation.x = 0.0
			typewriter_keys.append(key)
			_add_cylinder(parent, "KeyLetter_%02d_%02d" % [row, column], 0.022, 0.012, Vector3(x, -0.247, z), brass)
	_add_cylinder(parent, "SpaceBar", 0.042, 0.82, Vector3(0.0, -0.245, -0.26), black_enamel, Vector3(0.0, 0.0, PI * 0.5))
	_add_cylinder(parent, "CarriageRoller", 0.075, 1.22, Vector3(0.0, -0.05, -0.38), black_enamel, Vector3(0.0, 0.0, PI * 0.5))
	_add_cylinder(parent, "CarriageBrassRail", 0.024, 1.38, Vector3(0.0, 0.03, -0.33), brass, Vector3(0.0, 0.0, PI * 0.5))
	typewriter_carriage = Node3D.new()
	typewriter_carriage.name = "MovingCarriage"
	typewriter_carriage.position = Vector3.ZERO
	parent.add_child(typewriter_carriage)
	_add_box(typewriter_carriage, "SavePaper", Vector3(0.98, 0.98, 0.025), Vector3(0.0, 0.48, -0.43), paper)
	_add_box(typewriter_carriage, "PaperTopEdge", Vector3(1.03, 0.025, 0.035), Vector3(0.0, 0.98, -0.40), paper)
	for line_index in range(7):
		var line_width := 0.53 if line_index % 3 == 0 else 0.68
		var line := _add_box(typewriter_carriage, "TypedRecordLine_%02d" % line_index, Vector3(line_width, 0.018, 0.009), Vector3(-0.035, 0.78 - float(line_index) * 0.095, -0.408), ink)
		line.visible = false
		typed_paper_lines.append(line)
	typewriter_cursor = _add_box(typewriter_carriage, "TypingCursor", Vector3(0.06, 0.024, 0.012), Vector3(-0.35, 0.78, -0.399), brass)
	typewriter_typebar = Node3D.new()
	typewriter_typebar.name = "Typebar"
	typewriter_typebar.position = Vector3(0.0, -0.14, -0.22)
	parent.add_child(typewriter_typebar)
	_add_box(typewriter_typebar, "TypebarArm", Vector3(0.54, 0.026, 0.026), Vector3(0.0, 0.0, 0.0), brass)
	_add_box(typewriter_typebar, "TypebarTip", Vector3(0.08, 0.08, 0.055), Vector3(0.0, 0.0, -0.26), brass)
	var candle_body := _add_cylinder(parent, "SaveCandle", 0.105, 0.39, Vector3(1.44, -0.67, 0.16), _material(Color("b39d71"), 0.0, 0.88))
	_add_cylinder(parent, "CandleWick", 0.012, 0.06, Vector3(1.44, -0.44, 0.16), black_enamel)
	candle_flame = _add_sphere(parent, "CandleFlame", Vector3(1.44, -0.35, 0.16), Vector3(0.045, 0.095, 0.04), _emissive_material(Color("ffb444")))
	candle_light = OmniLight3D.new()
	candle_light.name = "CandleGlow"
	candle_light.position = Vector3(1.42, -0.28, 0.2)
	candle_light.light_color = Color("ffb85c")
	candle_light.light_energy = 1.35
	candle_light.omni_range = 3.7
	parent.add_child(candle_light)
	var warm_light := OmniLight3D.new()
	warm_light.position = Vector3(-1.3, 1.2, 1.0)
	warm_light.light_color = Color("d1a875")
	warm_light.light_energy = 0.85
	warm_light.omni_range = 5.5
	parent.add_child(warm_light)

func _update_cinematic_scene() -> void:
	if not is_instance_valid(cinematic_view):
		return
	var phase := clampf(elapsed / DURATION, 0.0, 1.0)
	var is_door := kind in ["door_unlock", "door_open", "door_close"]
	var is_locker := kind in ["locker_enter", "locker_exit"]
	cinematic_view.visible = is_door or is_locker or kind == "operate_console"
	if is_instance_valid(door_scene):
		door_scene.visible = is_door
	if is_instance_valid(locker_scene):
		locker_scene.visible = is_locker
	if is_instance_valid(console_scene):
		console_scene.visible = kind == "operate_console"
	if is_instance_valid(cinematic_camera):
		match kind:
			"door_unlock", "door_open", "door_close":
				var detail := smoothstep(0.06, 0.20, phase) * (1.0 - smoothstep(0.60, 0.82, phase)) if kind == "door_unlock" else 0.0
				var wide_position := Vector3(1.05, 0.18, 4.8)
				var close_position := Vector3(1.42, -0.40, 2.65)
				cinematic_camera.position = wide_position.lerp(close_position, detail)
				var wide_target := Vector3(0.0, 0.05, 0.0)
				var lock_target := Vector3(1.30, -0.40, 0.08)
				cinematic_camera.look_at(wide_target.lerp(lock_target, detail), Vector3.UP)
			"locker_enter", "locker_exit":
				cinematic_camera.position = Vector3(0.32, 0.32, 3.75)
				cinematic_camera.look_at(Vector3(0.0, 0.0, 0.0), Vector3.UP)
			"operate_console":
				cinematic_camera.position = Vector3(1.2, 1.18, 4.65)
				cinematic_camera.look_at(Vector3(0.0, -0.27, 0.0), Vector3.UP)
	if is_instance_valid(door_leaf):
		door_leaf.visible = is_door
		var door_progress := smoothstep(0.80, 1.0, phase) if kind == "door_unlock" else smoothstep(0.38, 0.88, phase)
		door_leaf.rotation.y = lerpf(-0.32, 0.0, phase) if kind == "door_close" else lerpf(0.0, -0.38, door_progress)
	if is_instance_valid(door_handle):
		door_handle.rotation.z = -0.36 * smoothstep(0.70, 0.82, phase) if kind in ["door_unlock", "door_open"] else 0.0
	if is_instance_valid(key_rig):
		var insert := smoothstep(0.08, 0.40, phase)
		var retract := smoothstep(0.63, 0.76, phase)
		key_rig.visible = kind == "door_unlock" and phase < 0.80
		key_rig.position = Vector3(1.39, -0.45, lerpf(1.45, 0.23, insert) + retract * 0.85)
		key_rig.rotation.z = -1.12 * smoothstep(0.43, 0.62, phase)
	if is_instance_valid(lock_core):
		lock_core.rotation.z = 0.92 * smoothstep(0.45, 0.62, phase) if kind == "door_unlock" else 0.0
	if is_instance_valid(locker_leaf):
		locker_leaf.visible = is_locker
		var open_amount := smoothstep(0.08, 0.34, phase) * (1.0 - smoothstep(0.72, 0.96, phase))
		if kind == "locker_exit":
			open_amount = 1.0 - smoothstep(0.72, 0.98, phase)
		locker_leaf.rotation.y = -1.28 * open_amount
	if is_instance_valid(locker_person):
		locker_person.visible = is_locker
		var move_inside := smoothstep(0.37, 0.66, phase) if kind == "locker_enter" else 1.0 - smoothstep(0.23, 0.60, phase)
		# Enter through the single doorway; the center door closes after entry.
		locker_person.position.x = lerpf(0.0, -0.06, smoothstep(0.38, 0.66, phase))
		locker_person.position.z = lerpf(1.02, -0.03, move_inside)
	if is_instance_valid(locker_arm):
		locker_arm.rotation.z = lerpf(-0.5, -0.12, smoothstep(0.08, 0.35, phase))
	if is_instance_valid(typewriter_carriage):
		var typing_progress := phase
		typewriter_carriage.position.x = sin(elapsed * 12.0) * 0.035 * typing_progress
		for index in range(typed_paper_lines.size()):
			typed_paper_lines[index].visible = typing_progress >= (float(index) + 1.0) / 8.0
		if is_instance_valid(typewriter_cursor):
			var cursor_line := mini(typed_paper_lines.size() - 1, int(typing_progress * float(typed_paper_lines.size())))
			typewriter_cursor.position = Vector3(-0.36 + fmod(elapsed * 0.29, 0.63), 0.78 - float(cursor_line) * 0.095, -0.399)
			typewriter_cursor.visible = kind == "operate_console" and sin(elapsed * 10.0) > -0.35
		var key_index := int(elapsed * 13.0) % maxi(1, typewriter_keys.size())
		for index in range(typewriter_keys.size()):
			var key := typewriter_keys[index]
			key.position.y = -0.285 - (0.035 if kind == "operate_console" and index == key_index else 0.0)
		if is_instance_valid(typewriter_typebar):
			typewriter_typebar.rotation.x = sin(elapsed * 16.0) * 0.24 * typing_progress
		if is_instance_valid(candle_flame):
			candle_flame.scale.y = 0.09 + absf(sin(elapsed * 7.0)) * 0.035
		if is_instance_valid(candle_light):
			candle_light.light_energy = 1.2 + absf(sin(elapsed * 8.5)) * 0.28

func _instruction_text() -> String:
	var phase := elapsed / DURATION
	match kind:
		"door_unlock":
			return "對準鑰匙孔，將鑰匙推入鎖芯" if phase < 0.42 else "鑰匙轉動，鎖芯解除" if phase < 0.68 else "轉下門把，門扇緩緩開啟"
		"door_close":
			return "拉回厚重門扇" if phase < 0.72 else "門鎖扣合"
		"locker_enter":
			return "握住鐵灰櫃把手" if phase < 0.34 else "拉開櫃門，沿開口側身進入" if phase < 0.72 else "櫃門闔上，確認外面動靜"
		"locker_exit":
			return "推開櫃門" if phase < 0.4 else "確認走道後離開"
		"operate_console":
			return "將記錄紙送入打字機" if phase < 0.28 else "打字機正在輸入存檔記錄" if phase < 0.82 else "記錄已寫入，準備存檔"
	return "操作中…"

func _material(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.metallic = metallic
	result.roughness = roughness
	return result

func _emissive_material(color: Color) -> StandardMaterial3D:
	var result := _material(color, 0.15, 0.3)
	result.emission_enabled = true
	result.emission = color
	result.emission_energy_multiplier = 0.6
	return result

func _add_box(parent: Node3D, node_name: String, dimensions: Vector3, location: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = location
	instance.material_override = material
	parent.add_child(instance)
	return instance

func _add_sphere(parent: Node3D, node_name: String, location: Vector3, scale_value: Vector3, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = location
	instance.scale = scale_value
	instance.material_override = material
	parent.add_child(instance)
	return instance

func _add_cylinder(parent: Node3D, node_name: String, radius: float, depth: float, location: Vector3, material: Material, rotation_value: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = depth
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = location
	instance.rotation = rotation_value
	instance.material_override = material
	parent.add_child(instance)
	return instance

func _add_clover(parent: Node3D, center: Vector3, material: Material, size: float) -> void:
	_add_sphere(parent, "CloverLeafTop", center + Vector3(0.0, size * 1.25, 0.0), Vector3(size, size * 0.85, size * 0.38), material)
	_add_sphere(parent, "CloverLeafLeft", center + Vector3(-size * 0.8, size * 0.25, 0.0), Vector3(size * 0.86, size * 0.72, size * 0.38), material)
	_add_sphere(parent, "CloverLeafRight", center + Vector3(size * 0.8, size * 0.25, 0.0), Vector3(size * 0.86, size * 0.72, size * 0.38), material)
	_add_cylinder(parent, "CloverStem", size * 0.15, size * 1.35, center + Vector3(0.0, -size * 0.76, 0.0), material)
