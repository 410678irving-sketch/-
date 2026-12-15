extends Control

const MENU_FONT := preload("res://assets/fonts/NotoSansTC.ttf")
const GAME_SCENE := "res://scenes/tutorial/tutorial.tscn"
var code_input: LineEdit
var message: Label

func _ready() -> void:
	var menu_theme := Theme.new()
	menu_theme.default_font = MENU_FONT
	theme = menu_theme
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# Keep menu time out of the play-time record.
	(get_node("/root/GameSession") as GameSessionState).finished = true
	resized.connect(queue_redraw)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(550, 0)
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("111c20")
	frame.border_color = Color("78968c")
	frame.set_border_width_all(1)
	frame.set_corner_radius_all(16)
	frame.content_margin_left = 36
	frame.content_margin_right = 36
	frame.content_margin_top = 30
	frame.content_margin_bottom = 30
	panel.add_theme_stylebox_override("panel", frame)
	center.add_child(panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 14)
	panel.add_child(layout)
	var eyebrow := Label.new()
	eyebrow.text = "零號封鎖區  /  玩家入口"
	eyebrow.add_theme_font_size_override("font_size", 16)
	eyebrow.modulate = Color("b4cabd")
	layout.add_child(eyebrow)
	var title := Label.new()
	title.text = "等式之外：零號封鎖區"
	title.add_theme_font_size_override("font_size", 32)
	title.modulate = Color("f0e8ce")
	layout.add_child(title)
	layout.add_child(HSeparator.new())
	var description := Label.new()
	description.text = "探索區域、解開生活問題，找出返回的方式。"
	description.add_theme_font_size_override("font_size", 17)
	description.modulate = Color("c2d0ca")
	layout.add_child(description)
	var label := Label.new()
	label.text = "玩家代碼"
	label.add_theme_font_size_override("font_size", 20)
	layout.add_child(label)
	code_input = LineEdit.new()
	code_input.placeholder_text = "例如 S001"
	code_input.max_length = 32
	code_input.custom_minimum_size.y = 48
	code_input.add_theme_font_size_override("font_size", 20)
	code_input.text_submitted.connect(func(_text: String): _start())
	layout.add_child(code_input)
	message = Label.new()
	message.text = "使用老師提供的代碼，可輸入英文字母、數字、_ 或 -。"
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.add_theme_font_size_override("font_size", 15)
	message.modulate = Color("b4cabd")
	layout.add_child(message)
	var start := Button.new()
	start.text = "開始遊戲"
	start.custom_minimum_size.y = 50
	start.add_theme_font_size_override("font_size", 21)
	var button_style := StyleBoxFlat.new()
	button_style.bg_color = Color("34584e")
	button_style.set_corner_radius_all(8)
	button_style.set_border_width_all(1)
	button_style.border_color = Color("83a99a")
	start.add_theme_stylebox_override("normal", button_style)
	start.pressed.connect(_start)
	layout.add_child(start)
	if OS.has_feature("web") and JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('gas_test')") == "1":
		var test_button := Button.new()
		test_button.text = "測試通關上傳"
		test_button.pressed.connect(_test_upload)
		layout.add_child(test_button)
	code_input.grab_focus()

func _start() -> void:
	var code := code_input.text.strip_edges()
	var pattern := RegEx.new()
	pattern.compile("^[A-Za-z0-9_-]{1,32}$")
	if pattern.search(code) == null:
		message.text = "請輸入 1 至 32 碼的英文字母、數字、_ 或 -。"
		message.modulate = Color("f2a78e")
		code_input.grab_focus()
		return
	var session := get_node("/root/GameSession") as GameSessionState
	session.start_new_session(code)
	var result := get_tree().change_scene_to_file(GAME_SCENE)
	if result != OK:
		session.finished = true
		message.text = "無法開啟遊戲，請重新嘗試。"
		message.modulate = Color("f2a78e")

func _draw() -> void:
	var steps := 48
	for i in range(steps):
		var t := float(i) / float(steps - 1)
		var color := Color("0d191e").lerp(Color("263a39"), t)
		draw_rect(Rect2(0, size.y * float(i) / steps, size.x, size.y / steps + 1), color)
	var grid_color := Color(0.65, 0.78, 0.72, 0.065)
	for x in range(-int(size.y), int(size.x) + 100, 72):
		draw_line(Vector2(x, 0), Vector2(x + size.y * 0.42, size.y), grid_color, 1.0)
	for y in range(0, int(size.y), 72):
		draw_line(Vector2(0, y), Vector2(size.x, y), grid_color, 1.0)

func _test_upload() -> void:
	var session := get_node("/root/GameSession") as GameSessionState
	var saves := get_node("/root/SaveSystem") as GameSaveSystem
	var telemetry := get_node("/root/GameTelemetry")
	session.start_new_session("TEST_GAME_WEB")
	session.elapsed_seconds = 120.0
	session.scaffold_uses = 3
	saves.revival_count = 2
	session.finish_run()
	if not telemetry.is_connected("upload_status_changed", _test_upload_status):
		telemetry.connect("upload_status_changed", _test_upload_status)
	telemetry.call("queue_completed_run", session, saves)

func _test_upload_status(_id: String, status: String) -> void:
	message.text = "測試上傳：" + status