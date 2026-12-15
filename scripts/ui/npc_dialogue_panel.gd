extends Control
class_name NPCDialoguePanel

signal closed
signal otherworld_requested(region_id: String, problem_id: String)
signal task_completed(task_id: String)

var npc: Node
var title_label: Label
var introduction_label: Label
var question_label: Label
var hint_label: Label
var feedback_label: Label
var answer_input: LineEdit
var submit_button: Button
var start_button: Button
var hint_button: Button
var help_button: Button
var close_button: Button
var question_visible := false
var resolved := false
var advance_pending := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()

func configure(employee: Node) -> void:
	npc = employee
	if not is_instance_valid(title_label):
		return
	title_label.text = String(npc.get("npc_name"))
	introduction_label.text = String(npc.get("introduction"))
	question_label.text = String(npc.get("question"))
	if bool(npc.get("completed")):
		feedback_label.text = "這個生活問題已完成。"
		resolved = true
	else:
		feedback_label.text = ""
	answer_input.visible = false
	submit_button.visible = false
	hint_label.visible = false
	start_button.visible = not bool(npc.get("completed"))
	_refresh_help_button()

func _build_ui() -> void:
	var shade := ColorRect.new()
	shade.name = "DialogueBackdrop"
	shade.color = Color(0.005, 0.012, 0.013, 0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	var center := CenterContainer.new()
	center.name = "DialogueCenter"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var card := PanelContainer.new()
	card.name = "DialogueCard"
	card.custom_minimum_size = Vector2(760.0, 550.0)
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color("111a19")
	card_style.border_color = Color("a7b59a")
	card_style.set_border_width_all(2)
	card_style.set_corner_radius_all(18)
	card_style.set_content_margin_all(24.0)
	card.add_theme_stylebox_override("panel", card_style)
	center.add_child(card)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 14)
	card.add_child(layout)
	title_label = Label.new()
	title_label.add_theme_font_size_override("font_size", 27)
	title_label.add_theme_color_override("font_color", Color("e4dfc9"))
	layout.add_child(title_label)
	introduction_label = _make_text_label(21)
	layout.add_child(introduction_label)
	question_label = _make_text_label(22)
	question_label.visible = false
	layout.add_child(question_label)
	var answer_row := HBoxContainer.new()
	answer_row.add_theme_constant_override("separation", 10)
	layout.add_child(answer_row)
	answer_input = LineEdit.new()
	answer_input.name = "FillInAnswer"
	answer_input.placeholder_text = "在此輸入數字答案"
	answer_input.custom_minimum_size = Vector2(0, 54)
	answer_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	answer_input.add_theme_font_size_override("font_size", 22)
	answer_input.visible = false
	answer_row.add_child(answer_input)
	submit_button = _make_button("送出答案", 54)
	submit_button.visible = false
	submit_button.pressed.connect(_submit_typed_answer)
	answer_row.add_child(submit_button)
	answer_input.text_submitted.connect(func(_text: String): _submit_typed_answer())
	hint_label = _make_text_label(17)
	hint_label.add_theme_color_override("font_color", Color("d6cfad"))
	hint_label.visible = false
	layout.add_child(hint_label)
	feedback_label = _make_text_label(18)
	feedback_label.add_theme_color_override("font_color", Color("e9dca9"))
	layout.add_child(feedback_label)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	layout.add_child(actions)
	start_button = _make_button("聽取問題", 52)
	start_button.pressed.connect(_start_or_advance_question)
	actions.add_child(start_button)
	hint_button = _make_button("給我提示", 52)
	hint_button.visible = false
	hint_button.pressed.connect(_toggle_hint)
	actions.add_child(hint_button)
	_add_help_button(actions)
	_refresh_help_button()
	close_button = _make_button("離開對話", 52)
	close_button.pressed.connect(_close_panel)
	actions.add_child(close_button)

func _make_text_label(font_size: int) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("f0efe7"))
	return label

func _make_button(caption: String, height: float) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(140.0, height)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 18)
	button.focus_mode = Control.FOCUS_ALL
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("3b5148")
	normal.border_color = Color("a7b59a")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(10)
	normal.set_content_margin_all(8.0)
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("536e61")
	button.add_theme_stylebox_override("hover", hover)
	return button

func _show_question() -> void:
	if npc == null:
		return
	question_visible = true
	question_label.visible = true
	answer_input.visible = true
	submit_button.visible = true
	answer_input.clear()
	answer_input.editable = true
	submit_button.disabled = false
	answer_input.grab_focus()
	start_button.visible = false
	hint_button.visible = true
	_refresh_help_button()

func _start_or_advance_question() -> void:
	if advance_pending and is_instance_valid(npc) and npc.has_method("advance_question"):
		if not bool(npc.call("advance_question")):
			return
		advance_pending = false
		resolved = false
		question_visible = false
		introduction_label.text = "第一題已完成，接著挑戰本區第二題。"
		question_label.text = String(npc.get("question"))
		start_button.text = "開始第二題"
		feedback_label.text = "準備好後開始作答。"
		_show_question()
		return
	_show_question()

func _submit_typed_answer() -> void:
	_submit_answer(answer_input.text)

func _submit_answer(answer_text: String) -> void:
	if resolved or npc == null or answer_text.strip_edges().is_empty():
		return
	var result: Dictionary = npc.call("submit_answer", answer_text.strip_edges())
	feedback_label.text = String(result.get("feedback", ""))
	if bool(result.get("correct", false)):
		resolved = true
		task_completed.emit(String(npc.get("problem_id")))
		answer_input.visible = false
		submit_button.visible = false
		hint_button.visible = false
		help_button.visible = false
		advance_pending = bool(result.get("more_questions", false))
		if advance_pending:
			start_button.text = "繼續第二題"
			start_button.visible = true
			close_button.text = "稍後再答"
		else:
			close_button.text = "完成對話"
	else:
		answer_input.editable = false
		submit_button.disabled = true
		npc.call("request_otherworld")
		otherworld_requested.emit(String(npc.get("region_id")), String(npc.get("problem_id")))
		feedback_label.text += "\n將前往裡世界進行補救。"

func _toggle_hint() -> void:
	if npc == null:
		return
	hint_label.text = String(npc.get("hint"))
	hint_label.visible = not hint_label.visible
	hint_button.text = "收起提示" if hint_label.visible else "給我提示"

func _request_help() -> void:
	if npc == null:
		return
	npc.call("request_otherworld")
	otherworld_requested.emit(String(npc.get("region_id")), String(npc.get("problem_id")))
	feedback_label.text = "已提出需要基礎概念教學。"
	start_button.visible = false
	_refresh_help_button()

func _add_help_button(parent: HBoxContainer) -> void:
	help_button = _make_button("我還不會", 52)
	help_button.visible = false
	help_button.pressed.connect(_request_help)
	parent.add_child(help_button)

func _refresh_help_button() -> void:
	if not is_instance_valid(help_button):
		return
	help_button.visible = not resolved and (not question_visible or answer_input.visible)

func _close_panel() -> void:
	closed.emit()
