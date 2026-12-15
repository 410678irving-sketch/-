extends CanvasLayer

const TITLE_SCENE := "res://scenes/menu/start_menu.tscn"
const GAME_SCENES := [
	"res://scenes/tutorial/tutorial.tscn",
	"res://scenes/world/exploration_world.tscn"
]

var is_open := false
var previous_paused := false
var previous_time_scale := 1.0
var previous_mouse_mode := Input.MOUSE_MODE_VISIBLE
var pause_button: Button
var backdrop: ColorRect
var options: VBoxContainer
var confirmation: VBoxContainer
var confirm_label: Label
var resume_button: Button
var confirm_button: Button
var pending_action := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	pause_button = Button.new()
	pause_button.text = "暫停（P）"
	pause_button.focus_mode = Control.FOCUS_NONE
	pause_button.anchor_left = 0.5
	pause_button.anchor_right = 0.5
	pause_button.offset_left = -66
	pause_button.offset_right = 66
	pause_button.offset_top = 64
	pause_button.offset_bottom = 104
	pause_button.add_theme_font_size_override("font_size", 17)
	pause_button.pressed.connect(open_pause)
	pause_button.visible = false
	add_child(pause_button)
	backdrop = ColorRect.new()
	backdrop.color = Color(0.015, 0.025, 0.03, 0.86)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.visible = false
	add_child(backdrop)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 440
	var style := StyleBoxFlat.new()
	style.bg_color = Color("142125")
	style.border_color = Color("829d90")
	style.set_border_width_all(1)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 14)
	panel.add_child(layout)
	var title := Label.new()
	title.text = "遊戲已暫停"
	title.add_theme_font_size_override("font_size", 28)
	title.modulate = Color("eee6cf")
	layout.add_child(title)
	options = VBoxContainer.new()
	options.add_theme_constant_override("separation", 10)
	layout.add_child(options)
	resume_button = _add_button(options, "繼續遊戲", resume_game)
	_add_button(options, "返回起始頁", func(): _ask("title"))
	if not OS.has_feature("web"):
		_add_button(options, "離開遊戲（Q）", func(): _ask("quit"))
	confirmation = VBoxContainer.new()
	confirmation.add_theme_constant_override("separation", 12)
	confirmation.visible = false
	layout.add_child(confirmation)
	confirm_label = Label.new()
	confirm_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	confirm_label.add_theme_font_size_override("font_size", 18)
	confirmation.add_child(confirm_label)
	confirm_button = _add_button(confirmation, "確認", _confirm)
	_add_button(confirmation, "取消", _cancel_ask)

func _add_button(parent: VBoxContainer, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 46
	button.add_theme_font_size_override("font_size", 19)
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _process(_delta: float) -> void:
	var scene := get_tree().current_scene
	var in_game := is_instance_valid(scene) and GAME_SCENES.has(scene.scene_file_path)
	pause_button.visible = in_game and not is_open

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if is_open:
		if event.keycode == KEY_Q and pending_action.is_empty() and not OS.has_feature("web"):
			_ask("quit")
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
			if not pending_action.is_empty():
				_cancel_ask()
			else:
				resume_game()
			get_viewport().set_input_as_handled()
		return
	if event.keycode != KEY_P:
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit:
		return
	var scene := get_tree().current_scene
	if is_instance_valid(scene) and GAME_SCENES.has(scene.scene_file_path):
		open_pause()
		get_viewport().set_input_as_handled()

func open_pause() -> void:
	if is_open:
		return
	var scene := get_tree().current_scene
	if not is_instance_valid(scene) or not GAME_SCENES.has(scene.scene_file_path):
		return
	previous_paused = get_tree().paused
	previous_time_scale = Engine.time_scale
	previous_mouse_mode = Input.mouse_mode
	is_open = true
	get_tree().paused = true
	# Some tutorial and cutscene timers run even when the tree is paused.
	Engine.time_scale = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	pending_action = ""
	options.visible = true
	confirmation.visible = false
	backdrop.visible = true
	pause_button.visible = false
	resume_button.grab_focus()

func resume_game() -> void:
	if not is_open:
		return
	backdrop.visible = false
	pending_action = ""
	Engine.time_scale = previous_time_scale
	get_tree().paused = previous_paused
	is_open = false
	Input.mouse_mode = previous_mouse_mode

func _ask(action: String) -> void:
	pending_action = action
	confirm_label.text = "確定返回起始頁？未儲存的進度將會遺失。" if action == "title" else "確定離開遊戲？未儲存的進度將會遺失。"
	confirm_button.text = "返回起始頁" if action == "title" else "離開遊戲"
	options.visible = false
	confirmation.visible = true
	confirm_button.grab_focus()

func _cancel_ask() -> void:
	pending_action = ""
	confirmation.visible = false
	options.visible = true
	resume_button.grab_focus()

func _confirm() -> void:
	var action := pending_action
	backdrop.visible = false
	pending_action = ""
	is_open = false
	Engine.time_scale = previous_time_scale
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if action == "title":
		var session := get_node_or_null("/root/GameSession") as GameSessionState
		if is_instance_valid(session):
			session.finish_run()
		get_tree().change_scene_to_file(TITLE_SCENE)
	elif action == "quit":
		get_tree().quit()
