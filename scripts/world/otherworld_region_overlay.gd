extends Node3D
class_name OtherworldRegionOverlay

signal return_requested(practice_passed: bool)

const MONSTER_SCENES := {
	"supermarket": preload("res://scenes/monsters/three_bean_monster.tscn"),
	"residential": preload("res://scenes/monsters/dental_monster.tscn"),
	"school": preload("res://scenes/monsters/spider_monster.tscn"),
	"community_center": preload("res://scenes/monsters/cockroach_monster.tscn")
}
const SCAFFOLD_DIAGRAM := preload("res://scripts/world/scaffold_diagram.gd")
const HIDING_SPOT_SCENE := preload("res://scenes/interactables/hiding_spot.tscn")
const EASY_REMEDIAL := {
	"supermarket": ["A 架有 12 盒、B 架有 8 盒。移動部分商品後 A 架有 14 盒，B 架剩幾盒？", "6"],
	"residential": ["哥哥 12 歲、妹妹 8 歲。某年哥哥 15 歲，年齡差不變，妹妹幾歲？", "11"],
	"school": ["花圃原本長 6 公尺、寬 4 公尺。長改成 8 公尺，維持原面積時寬是幾公尺？", "3"],
	"community_center": ["3 盒同款筆芯共 24 支。每盒支數相同，6 盒共有幾支？", "48"]
}
const CALENDAR_QUESTIONS := [
	["社區活動中心在民國 110 年整修完工，是西元幾年？", "2021", "民國年加 1911，110 + 1911 = 2021。"],
	["社區公園的落成牌寫著西元 2018 年，是民國幾年？", "107", "西元年減 1911，2018 − 1911 = 107。"],
	["住戶的社區會議紀錄寫民國 108 年，是西元幾年？", "2019", "108 + 1911 = 2019。"],
	["社區圖書室於西元 2025 年開放，是民國幾年？", "114", "2025 − 1911 = 114。"]
]
const WORKER_QUESTIONS := [
	["王老師一人搬器材要 60 分鐘。每人速度相同，若要 10 分鐘搬完，還需找幾位學生？", "5", "60÷10=6 人，扣掉王老師還需 5 位學生。"],
	["搬運一批球具，一人需 48 分鐘。若每人速度相同，要 12 分鐘搬完，已有一位老師，還需幾位學生？", "3", "48÷12=4 人，扣掉老師需 3 人。"],
	["一人整理器材需 36 分鐘。每人效率相同，若老師要在 9 分鐘內整理完，還需找幾位學生？", "3", "36÷9=4 人，扣掉老師需 3 人。"],
	["王老師一人搬球箱要 40 分鐘。每人速度相同，若希望 8 分鐘搬完，還需幾位學生？", "4", "40÷8=5 人，扣掉王老師需 4 人。"]
]
const REFILL_QUESTIONS := [
	["3 盒同款筆芯共 36 支。每盒支數相同，6 盒共有幾支？", "72", "36÷3×6＝72 支。"],
	["4 盒同款筆芯共 20 支。每盒支數相同，7 盒共有幾支？", "35", "20÷4×7＝35 支。"],
	["5 盒同款筆芯共 30 支。每盒支數相同，8 盒共有幾支？", "48", "30÷5×8＝48 支。"],
	["6 盒同款筆芯共 48 支。每盒支數相同，9 盒共有幾支？", "72", "48÷6×9＝72 支。"]
]
const QUESTION_BANK := {
	"supermarket": [
		["A 架有 15 瓶飲料、B 架有 9 瓶。移動後 A 架有 18 瓶，B 架有幾瓶？", "6", "總數 15＋9＝24，B 架有 24－18＝6 瓶。"],
		["餅乾上層有 18 包、下層有 12 包。調整後下層有 17 包，上層有幾包？", "13", "總數 30，上層有 30－17＝13 包。"],
		["貨架有 12 盒牛奶、冷藏櫃有 8 盒。移動後冷藏櫃有 13 盒，貨架剩幾盒？", "7", "總數 20，貨架有 20－13＝7 盒。"],
		["水果籃 A 有 17 顆、B 有 11 顆。重新分放後 B 有 14 顆，A 有幾顆？", "14", "總數 28，A 有 28－14＝14 顆。"]
	],
	"residential": [
		["姊姊 15 歲、弟弟 10 歲。幾年後姊姊 19 歲，弟弟幾歲？", "14", "年齡差為 15－10＝5，弟弟是 19－5＝14 歲。"],
		["哥哥 14 歲、妹妹 9 歲。某年妹妹 12 歲，哥哥幾歲？", "17", "年齡差 14－9＝5，哥哥是 12＋5＝17 歲。"],
		["兩位志工現在分別 32 歲和 25 歲。年長者 38 歲時，另一位幾歲？", "31", "年齡差 7 歲，38－7＝31。"],
		["姊姊 18 歲、弟弟 12 歲。弟弟到了 16 歲時，姊姊幾歲？", "22", "年齡差 6 歲，16＋6＝22。"]
	],
	"school": [
		["花圃原本長 6 公尺、寬 4 公尺。長改為 12 公尺，維持原面積時寬應為幾公尺？", "2", "原面積 6×4=24，再用 24÷12=2 公尺。"],
		["花圃原本長 8 公尺、寬 6 公尺。長改為 4 公尺，維持原面積時寬應為幾公尺？", "12", "原面積 8×6=48，再用 48÷4=12 公尺。"],
		["花圃原本長 6 公尺、寬 4 公尺。長改為 8 公尺，維持原面積時寬應為幾公尺？", "3", "原面積 6×4=24，再用 24÷8=3 公尺。"],
		["花圃維持 24 平方公尺的面積，若長改成 6 公尺，寬要幾公尺？", "4", "用面積 24÷長 6，得到寬 4 公尺。"]
	],
	"community_center": [
		["書局秤 250 張同款畫紙共重 10 磅。350 張共重幾磅？", "14", "10÷250×350＝14 磅。"],
		["12 張同款畫紙共重 3 磅。20 張共重幾磅？", "5", "3÷12×20＝5 磅。"],
		["20 張卡紙共重 5 磅。36 張同款卡紙共重幾磅？", "9", "5÷20×36＝9 磅。"],
		["8 張宣紙共重 4 磅。14 張同款宣紙共重幾磅？", "7", "4÷8×14＝7 磅。"]

	]
}

var player: CharacterBody3D
var npc: Node
var region_id := "supermarket"
var problem_id := ""
var answer_key := ""
var hint_text := ""
var phase := "remedial"
var attempts := 0
var support_level := 0
var completed_correct := 0
var second_attempts := 0
var section_index := 0
var question_index := 0
var current_question: Array = []
var current_phone: RotaryQuestionPhone
var phone_call_open := false
var forced_answer_pending := false
var question_label: Label
var feedback_label: Label
var answer_input: LineEdit
var submit_button: Button
var return_button: Button
var skip_stage_button: Button
var reveal_answer_button: Button
var hud: CanvasLayer
var shade: ColorRect
var panel: PanelContainer
var progress_notice: Label
var beacon: Node3D
var roaming_monsters: Array[MonsterAI] = []
var phone_booths: Array[Node3D] = []
var scaffold_lines: Array[String] = []
var scaffold_area: VBoxContainer
var scaffold_board: Control
var scaffold_actions: HFlowContainer
var scaffold_label: Label

func configure(player_ref: CharacterBody3D, npc_ref: Node, district_id: String, active_problem_id: String) -> void:
	player = player_ref
	npc = npc_ref
	region_id = district_id
	problem_id = active_problem_id
	answer_key = String(npc.get("correct_answer")) if is_instance_valid(npc) else ""
	hint_text = String(npc.get("hint")) if is_instance_valid(npc) else ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_build_roaming_monsters()
	_spawn_question_phone(_question_phone_position())
	question_label.text = "霧中出現一具轉盤電話。\n走近後按 E 接聽，題目會顯示在畫面上。"
	feedback_label.text = "接起電話後，畫面會顯示題目與作答欄。"
	shade.visible = false
	panel.visible = false
	progress_notice.visible = true
	progress_notice.text = "紅色指示燈在霧中閃爍……找到轉盤電話並按 E 接聽。"
	_set_phone_objective()
	_activate_monsters()
	_set_player_locked(false)

func receive_phone_call(phone: RotaryQuestionPhone) -> void:
	if phone_call_open or phase == "complete" or not is_instance_valid(phone):
		return
	current_phone = phone
	if phase == "search":
		phase = "second_test"
	phone_call_open = true
	_set_player_locked(true)
	_show_current_question()

func _show_current_question() -> void:
	if phase == "remedial":
		var remedial: Array = ["一人搬器材需 30 分鐘。每人速度相同，若要 10 分鐘搬完，已有一位老師，還需幾位學生？", "2"] if _is_workers() else (["社區紀念館在民國 100 年啟用，是西元幾年？", "2011"] if _is_calendar() else EASY_REMEDIAL.get(region_id, EASY_REMEDIAL["supermarket"]))
		current_question = [String(remedial[0]), String(remedial[1]), "先讀出題目中的數量關係，列式後再計算。"]
		question_label.text = "接起轉盤電話｜補救題\n" + String(current_question[0])
	else:
		var bank: Array = WORKER_QUESTIONS if _is_workers() else (CALENDAR_QUESTIONS if _is_calendar() else (REFILL_QUESTIONS if region_id == "community_center" and problem_id.begins_with("quotient_invariant_refills") else QUESTION_BANK.get(region_id, QUESTION_BANK["supermarket"])))
		question_index = posmod(question_index, bank.size())
		current_question = bank[question_index]
		question_label.text = "接起轉盤電話｜裡世界新題 %d\n%s" % [completed_correct + 1, String(current_question[0])]
	feedback_label.text = "接聽後題目會顯示在畫面上。連續答對兩道新題才能驅散裡世界。\n紅色指示燈忽明忽暗；遠處有東西正在靠近。"
	_prepare_scaffold()
	_update_scaffold_feedback()
	_show_question_dialog()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	skip_stage_button.visible = true
	reveal_answer_button.visible = support_level >= 3
	answer_input.clear()
	answer_input.visible = true
	submit_button.visible = true
	submit_button.disabled = false
	answer_input.grab_focus()

func _question_phone_position() -> Vector3:
	if region_id == "supermarket" and problem_id.begins_with("sum_invariant_reallocation_drinks"):
		return Vector3(10.8, 0.06, -10.0)
	var problem_source := npc as Node3D
	if is_instance_valid(problem_source):
		var toward_player: Vector3 = player.global_position - problem_source.global_position
		toward_player.y = 0.0
		if toward_player.length() > 0.1:
			return problem_source.global_position - toward_player.normalized() * 4.5
		return problem_source.global_position + Vector3(4.5, 0.0, 0.0)
	var forward := -player.global_basis.z
	forward.y = 0.0
	return player.global_position + forward.normalized() * 5.0

func _spawn_question_phone(at: Vector3) -> void:
	var phone := RotaryQuestionPhone.new()
	phone.name = "OtherworldRotaryQuestionPhone"
	phone.overlay = self
	phone.position = at
	add_child(phone)
	current_phone = phone
	var lamp := OmniLight3D.new()
	lamp.name = "TelephoneRingLight"
	lamp.position = Vector3(0.0, 1.0, 0.0)
	lamp.light_color = Color("b54b50")
	lamp.omni_range = 3.5
	phone.add_child(lamp)
	var tween := create_tween().set_loops()
	tween.tween_property(lamp, "light_energy", 1.25, 0.42)
	tween.tween_property(lamp, "light_energy", 0.0, 0.58)

func _show_remedial_question() -> void:
	phase = "remedial"
	_show_current_question()

func _submit_answer() -> void:
	if answer_input.text.strip_edges().is_empty() or phase == "complete":
		return
	var entered := _numeric_answer(answer_input.text)
	if phase == "remedial":
		if entered == _numeric_answer(String(current_question[1])):
			_remedial_passed()
			return
		_register_wrong_answer()
	else:
		_submit_new_question(entered)
	answer_input.clear()
	answer_input.grab_focus()

func _submit_new_question(entered: String) -> void:
	if entered == _numeric_answer(String(current_question[1])):
		completed_correct += 1
		attempts = 0
		support_level = 0
		scaffold_lines.clear()
		question_index += 1
		phone_call_open = false
		if completed_correct >= 2:
			_finish_region_test()
		else:
			phase = "search"
			if region_id == "supermarket" and is_instance_valid(current_phone):
				var cold_position := Vector3(10.8, 0.06, -10.0)
				var next_position := Vector3(6.0, 0.06, 1.0) if current_phone.global_position.distance_to(cold_position) < 1.0 else cold_position
				var map_state := get_node_or_null("/root/WorldMap") as MapProgress
				if is_instance_valid(map_state):
					map_state.unregister_interactive_marker(current_phone.map_marker_id)
				current_phone.global_position = next_position
				if is_instance_valid(map_state):
					map_state.register_interactive_marker(current_phone.map_marker_id, current_phone.get_map_marker_label(), next_position, current_phone.get_map_marker_kind())
			_hide_question_dialog("第一道新題答對。電話指示燈再次閃爍，接聽下一題。")
			_set_phone_objective()
			skip_stage_button.visible = false
			_set_player_locked(false)
			_set_phone_objective()
		return
	completed_correct = 0
	_register_wrong_answer()

func _register_wrong_answer() -> void:
	if support_level >= 3:
		reveal_answer_button.visible = true
		feedback_label.text = "三層下修提示後仍未解出。可消耗 50 SAN，查看答案與完整詳解。"
		return
	attempts += 1
	if attempts >= 3:
		attempts = 0
		if support_level < 3:
			support_level += 1
			var session := get_node_or_null("/root/GameSession") as GameSessionState
			if is_instance_valid(session):
				session.scaffold_uses += 1
			var scaffold := _scaffold_for_level(support_level)
			if not scaffold.is_empty():
				scaffold_lines.append("下修提示 %d｜%s" % [support_level, scaffold])
			feedback_label.text = "再想想。新增一層提示，但答案仍要由你推算。"
	_update_scaffold_feedback()

func _reveal_answer_or_continue() -> void:
	if not forced_answer_pending:
		var san_manager := get_node_or_null("/root/SANManager") as SanManager
		if san_manager == null:
			feedback_label.text = "SAN 系統目前無法使用。"
			return
		san_manager.apply_damage(50)
		forced_answer_pending = true
		reveal_answer_button.text = "我知道了，繼續"
		answer_input.editable = false
		submit_button.disabled = true
		question_label.text += "\n\n答案：%s" % String(current_question[1])
		feedback_label.text = "詳解：%s\n已消耗 50 SAN。" % String(current_question[2])
		return
	forced_answer_pending = false
	reveal_answer_button.visible = false
	answer_input.editable = true
	submit_button.disabled = false
	if phase == "remedial":
		_remedial_passed()
	else:
		question_index += 1
		completed_correct = 0
		attempts = 0
		support_level = 0
		scaffold_lines.clear()
		forced_answer_pending = false
		phase = "search"
		phone_call_open = false
		_hide_question_dialog("電話指示燈再次閃爍，接聽下一題。")
		_set_player_locked(false)
		_set_phone_objective()

func _remedial_passed() -> void:
	phone_call_open = false
	attempts = 0
	support_level = 0
	scaffold_lines.clear()
	forced_answer_pending = false
	phase = "search"
	skip_stage_button.visible = false
	_set_player_locked(false)
	_activate_monsters()
	_hide_question_dialog("補救題完成。電話指示燈再次閃爍，接聽新題。")
	_set_phone_objective()

func _set_phone_objective() -> void:
	var map_state := get_node_or_null("/root/WorldMap") as MapProgress
	if is_instance_valid(map_state) and is_instance_valid(current_phone):
		map_state.set_objective("尋找轉盤電話並按 E 接聽", current_phone.global_position)

func _finish_region_test() -> void:
	phase = "complete"
	_hide_question_dialog("連續答對兩道新題。霧正在散去……")
	shade.visible = true
	shade.color = Color(0.12, 0.015, 0.04, 0.68)
	skip_stage_button.visible = false
	reveal_answer_button.visible = false
	_set_player_locked(false)
	var pulse := create_tween()
	pulse.tween_property(shade, "color:a", 0.0, 1.3)
	pulse.tween_callback(func():
		shade.visible = false
		return_requested.emit(true)
	)

func _hide_question_dialog(notice: String) -> void:
	shade.visible = false
	panel.visible = false
	progress_notice.text = notice
	progress_notice.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _show_question_dialog() -> void:
	shade.visible = true
	panel.visible = true
	progress_notice.visible = false
	return_button.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _skip_current_stage() -> void:
	if phase == "remedial":
		_remedial_passed()
	elif phase == "second_test" or phase == "search":
		completed_correct += 1
		if completed_correct >= 2:
			_finish_region_test()
		else:
			question_index += 1
			phase = "search"
			attempts = 0
			support_level = 0
			scaffold_lines.clear()
			forced_answer_pending = false
			_hide_question_dialog("測試略過本題。電話指示燈再次閃爍，接聽下一題。")
			_set_player_locked(false)
			_set_phone_objective()

func _is_workers() -> bool:
	return region_id == "school" and problem_id.begins_with("product_invariant_workers")

func _is_calendar() -> bool:
	return region_id == "residential" and problem_id.begins_with("difference_invariant_calendar")

func _scaffold_for_level(level: int) -> String:
	if _is_workers():
		match level:
			1: return "先想想總共需要幾個人，再扣掉已經在搬的王老師。"
			2: return "看看工作量圖，把總工作量分成每人目標時間一份。"
			3: return "調整圖中的人數，觀察每人所需時間如何改變。"

	if _is_calendar():
		match level:
			1: return "在時間軸上找民國元年與西元 1912 年的對應。"
			2: return "比較兩種紀年的固定差距，判斷題目要加還是減。"
			3: return "西元年＝民國年＋1911；反向換算則減 1911。"
	match region_id:
		"supermarket":
			match level:
				1: return "把前後兩種擺法的總數分開記錄，觀察題目改變的是位置還是總量。"
				2: return "先寫出移動前的總量，再寫出移動後各處的數量；不要把同一物品重複計算。"
				3: return "用「原本總數＝移走後剩餘＋移到另一處」列式，逐項代入題目數字。"
		"residential":
			match level:
				1: return "把兩人的年齡各自寫下，標出相差的部分。"
				2: return "寫出「較大年齡－較小年齡」；再把相同增加量加到兩邊。"
				3: return "比較增加前後的兩個算式，逐步消去兩邊相同的增加量。"
		"school":
			match level:
				1: return "先標出原本的長、寬與調整後的長。"
				2: return "原面積＝原長×原寬，調整後的寬還是未知數。"
				3: return "用原面積÷新長求新寬，再用新長×新寬檢查面積。"
		"community_center":
			match level:
				1: return "先找每一份的數量，記下總量和份數。"
				2: return "用「總量÷份數」表示每份數量，比較變化前後。"
				3: return "先建立每份數量相等的等式，再用新的份數求總量。"
	return "圈出題目中的已知量與未知量，寫出它們之間的關係式，再逐步求值。"

func _prepare_scaffold() -> void:
	if not is_instance_valid(scaffold_board):
		return
	var models := {
		"supermarket": [[12, 8], [15, 9], [18, 12], [12, 8], [17, 11]],
		"residential": [[12, 8, 3, false], [15, 10, 4, false], [14, 9, 3, false], [32, 25, 6, false], [18, 12, 4, false]],
		"school": [[6, 4, 1, 18, 12], [6, 4, 1, 18, 12], [8, 6, 1, 18, 12], [6, 4, 1, 18, 12], [6, 1, 1, 18, 12]],
		"community_center": [[3, 24, 6, "盒", "支"], [250, 10, 350, "張", "磅"], [12, 3, 20, "張", "磅"], [20, 5, 36, "張", "磅"], [8, 4, 14, "張", "磅"]]
	}
	var kinds := {"supermarket": "items", "residential": "age", "school": "area", "community_center": "paper"}
	var index := 0 if phase == "remedial" else posmod(question_index, 4) + 1
	var options: Array = models.get(region_id, models["supermarket"])
	var kind := String(kinds.get(region_id, "items"))
	if _is_workers():
		kind = "workers"
		var worker_models := [[30, 10], [60, 10], [48, 12], [36, 9], [40, 8]]
		scaffold_board.call("configure", kind, [worker_models[index][0], worker_models[index][1], support_level])
	elif region_id == "community_center" and problem_id.begins_with("quotient_invariant_refills") and phase != "remedial":
		kind = "paper"
		var refill_models := [[3, 24, 6, "盒", "支"], [3, 36, 6, "盒", "支"], [4, 20, 7, "盒", "支"], [5, 30, 8, "盒", "支"], [6, 48, 9, "盒", "支"]]
		scaffold_board.call("configure", kind, refill_models[index])
	elif _is_calendar():
		kind = "calendar"
		var calendar_models := [[100, true], [110, true], [2018, false], [108, true], [2025, false]]
		scaffold_board.call("configure", kind, calendar_models[index])
	else:
		scaffold_board.call("configure", kind, options[index])
	for child in scaffold_actions.get_children():
		scaffold_actions.remove_child(child)
		child.queue_free()
	var actions: Array = []
	match kind:
		"items": actions = [["選下一個圖示", "next"], ["移到另一區", "move"]]
		"age": actions = [["少一年", "minus"], ["多一年", "plus"]]
		"area": actions = [["長 −", "width_minus"], ["長 ＋", "width_plus"], ["寬 −", "height_minus"], ["寬 ＋", "height_plus"]]
		"paper": actions = [["每組減少", "minus"], ["每組增加", "plus"]]
		"workers":
			if support_level >= 3:
				actions = [["少一人", "minus"], ["多一人", "plus"]]
		"calendar": actions = [["候選年 −10", "minus10"], ["候選年 −1", "minus"], ["候選年 ＋1", "plus"], ["候選年 ＋10", "plus10"]]
	for action in actions:
		var button := Button.new()
		button.text = String(action[0])
		button.custom_minimum_size = Vector2(95, 38)
		button.pressed.connect(func(): scaffold_board.call("act", String(action[1])))
		scaffold_actions.add_child(button)

func _update_scaffold_feedback() -> void:
	if not is_instance_valid(scaffold_area):
		return
	scaffold_area.visible = support_level > 0 and not forced_answer_pending
	scaffold_label.text = "
".join(scaffold_lines)
	scaffold_label.visible = not scaffold_lines.is_empty()

func _create_beacon(distance: float) -> void:
	if is_instance_valid(beacon):
		beacon.queue_free()
	beacon = Node3D.new()
	beacon.name = "OtherworldNextQuestionBeacon"
	var forward := -player.global_transform.basis.z
	forward.y = 0.0
	beacon.global_position = player.global_position + forward.normalized() * distance
	add_child(beacon)
	var map_state := get_node_or_null("/root/WorldMap") as MapProgress
	if is_instance_valid(map_state):
		map_state.set_objective("沿著裡世界光點前往下一題", beacon.global_position)
	var mesh := MeshInstance3D.new()
	var orb := SphereMesh.new()
	orb.radius = 0.20
	orb.height = 0.4
	mesh.mesh = orb
	mesh.position.y = 1.35
	mesh.material_override = _glow_material(Color("cfb876"))
	beacon.add_child(mesh)
	var light := OmniLight3D.new()
	light.position.y = 1.35
	light.light_color = Color("e6c986")
	light.light_energy = 1.2
	light.omni_range = 9.0
	beacon.add_child(light)
	var trigger := Area3D.new()
	trigger.collision_layer = 0
	trigger.collision_mask = 2
	var shape_node := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.8
	shape_node.shape = sphere
	shape_node.position.y = 0.9
	trigger.add_child(shape_node)
	trigger.body_entered.connect(_on_beacon_reached)
	beacon.add_child(trigger)

func _on_beacon_reached(body: Node3D) -> void:
	if body != player or phase != "search":
		return
	if is_instance_valid(current_phone):
		current_phone.queue_free()
	var phone_position := beacon.global_position + Vector3(0.0, 0.0, 0.6)
	_spawn_question_phone(phone_position)
	if is_instance_valid(beacon):
		beacon.queue_free()
		beacon = null
	progress_notice.text = "轉盤電話就在附近。按 E 接聽新題。"
	progress_notice.visible = true

func _build_roaming_monsters() -> void:
	var packed_scene: PackedScene = MONSTER_SCENES.get(region_id, MONSTER_SCENES["supermarket"])
	var offsets: Array[Vector3] = [Vector3(11.0, 0.05, -4.0), Vector3(-12.0, 0.05, 7.0), Vector3(2.0, 0.05, 19.0)]
	var street_anchor := _otherworld_street_anchor()
	for index in range(offsets.size()):
		var monster := packed_scene.instantiate() as MonsterAI
		if monster == null:
			continue
		monster.name = "OtherworldStreetMonster_%d" % index
		monster.start_dormant = true
		var offset: Vector3 = offsets[index]
		monster.position = street_anchor + offset
		monster.detection_range = 15.0
		# Scale the body and its contact area together.
		monster.scale = Vector3.ONE * 2.0
		if monster is SpiderMonster:
			monster.position.y = 0.8
		add_child(monster)
		if monster is SpiderMonster:
			monster.full_3d_movement = false
		var side := -1.0 if index == 1 else 1.0
		var origin := monster.global_position
		monster.patrol_points = [origin, origin + Vector3(6.0 * side, 0.0, 0.0), origin + Vector3(6.0 * side, 0.0, 9.0), origin + Vector3(0.0, 0.0, 9.0)]
		monster.add_otherworld_presence()
		roaming_monsters.append(monster)
	_build_street_crawl_shelters()

func _build_street_crawl_shelters() -> void:
	var street_anchor := _otherworld_street_anchor()
	var shelter_offsets: Array[Vector3] = [Vector3(-6.0, 0.0, 6.0), Vector3(7.0, 0.0, -6.0)]
	for index in range(shelter_offsets.size()):
		var shelter := HIDING_SPOT_SCENE.instantiate() as HidingSpot
		if shelter == null:
			continue
		shelter.name = "OtherworldStreetCulvert_%02d" % (index + 1)
		shelter.spot_id = "otherworld_culvert_%s_%02d" % [region_id, index + 1]
		shelter.display_name = "街道涵管" if index == 0 else "排水涵洞"
		shelter.crawl_shelter = true
		shelter.monster_can_find_player = false
		shelter.position = street_anchor + shelter_offsets[index]
		add_child(shelter)
		_add_culvert_appearance(shelter)

func _otherworld_street_anchor() -> Vector3:
	match region_id:
		"supermarket": return Vector3(0.0, 0.0, 27.0)
		"residential": return Vector3(0.0, 0.0, 88.0)
		"school": return Vector3(14.0, 0.0, 88.0)
		"community_center": return Vector3(104.0, 0.0, 88.0)
		_: return player.global_position if is_instance_valid(player) else Vector3.ZERO

func _add_culvert_appearance(shelter: HidingSpot) -> void:
	var visuals := shelter.get_node_or_null("Visuals") as Node3D
	if not is_instance_valid(visuals):
		return
	for existing in visuals.get_children():
		if existing is Node3D:
			(existing as Node3D).visible = false
	var concrete := StandardMaterial3D.new()
	concrete.albedo_color = Color("626867")
	concrete.roughness = 0.94
	var dark_inner := StandardMaterial3D.new()
	dark_inner.albedo_color = Color("172023")
	dark_inner.roughness = 1.0
	var outer_pipe := MeshInstance3D.new()
	outer_pipe.name = "ConcreteCulvert"
	var pipe_mesh := CylinderMesh.new()
	pipe_mesh.top_radius = 0.76
	pipe_mesh.bottom_radius = 0.76
	pipe_mesh.height = 1.7
	pipe_mesh.radial_segments = 16
	outer_pipe.mesh = pipe_mesh
	outer_pipe.rotation.x = PI * 0.5
	outer_pipe.position = Vector3(0.0, 0.66, -0.12)
	outer_pipe.material_override = concrete
	visuals.add_child(outer_pipe)
	var interior := MeshInstance3D.new()
	interior.name = "CulvertShadow"
	var interior_mesh := CylinderMesh.new()
	interior_mesh.top_radius = 0.57
	interior_mesh.bottom_radius = 0.57
	interior_mesh.height = 0.035
	interior_mesh.radial_segments = 16
	interior.mesh = interior_mesh
	interior.rotation.x = PI * 0.5
	interior.position = Vector3(0.0, 0.52, 0.39)
	interior.material_override = dark_inner
	visuals.add_child(interior)
	var rim := MeshInstance3D.new()
	rim.name = "CulvertRim"
	var rim_mesh := TorusMesh.new()
	rim_mesh.inner_radius = 0.54
	rim_mesh.outer_radius = 0.72
	rim_mesh.rings = 8
	rim_mesh.ring_segments = 18
	rim.mesh = rim_mesh
	rim.rotation.x = PI * 0.5
	rim.position = Vector3(0.0, 0.66, 0.47)
	rim.material_override = concrete
	visuals.add_child(rim)

func _activate_monsters() -> void:
	for monster in roaming_monsters:
		if not is_instance_valid(monster):
			continue
		monster.start_dormant = false
		monster.set_physics_process(true)
		monster.set_process(true)
		if monster.has_method("activate_ambush"):
			monster.call("activate_ambush")
		elif monster.has_method("activate_warehouse_hunt"):
			monster.call("activate_warehouse_hunt")
		elif monster.has_method("activate_tutorial"):
			monster.call("activate_tutorial")
		else:
			monster.set_physics_process(true)
			monster.set_process(true)
		monster.visible = true

func _build_ui() -> void:
	hud = CanvasLayer.new()
	hud.layer = 28
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hud)
	shade = ColorRect.new()
	shade.color = Color(0.015, 0.02, 0.025, 0.70)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(shade)
	panel = PanelContainer.new()
	panel.anchor_left = 0.10
	panel.anchor_top = 0.07
	panel.anchor_right = 0.90
	panel.anchor_bottom = 0.93
	var style := StyleBoxFlat.new()
	style.bg_color = Color("101817")
	style.border_color = Color("bf7773")
	style.set_border_width_all(2)
	style.set_content_margin_all(24)
	style.set_corner_radius_all(14)
	panel.add_theme_stylebox_override("panel", style)
	hud.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var layout := VBoxContainer.new()
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation", 12)
	scroll.add_child(layout)
	question_label = Label.new()
	question_label.add_theme_font_size_override("font_size", 23)
	question_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(question_label)
	scaffold_area = VBoxContainer.new()
	scaffold_area.visible = false
	layout.add_child(scaffold_area)
	scaffold_label = Label.new()
	scaffold_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scaffold_label.add_theme_font_size_override("font_size", 17)
	scaffold_area.add_child(scaffold_label)
	scaffold_board = SCAFFOLD_DIAGRAM.new() as Control
	scaffold_board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scaffold_area.add_child(scaffold_board)
	scaffold_actions = HFlowContainer.new()
	scaffold_area.add_child(scaffold_actions)
	answer_input = LineEdit.new()
	answer_input.placeholder_text = "輸入數字答案"
	answer_input.custom_minimum_size = Vector2(0, 56)
	answer_input.add_theme_font_size_override("font_size", 22)
	answer_input.text_submitted.connect(func(_text: String): _submit_answer())
	layout.add_child(answer_input)
	submit_button = Button.new()
	submit_button.text = "送出答案"
	submit_button.custom_minimum_size = Vector2(0, 52)
	submit_button.pressed.connect(_submit_answer)
	layout.add_child(submit_button)
	feedback_label = Label.new()
	feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback_label.add_theme_font_size_override("font_size", 18)
	layout.add_child(feedback_label)
	reveal_answer_button = Button.new()
	reveal_answer_button.text = "SAN -50｜查看答案與詳解"
	reveal_answer_button.visible = false
	reveal_answer_button.custom_minimum_size = Vector2(0, 48)
	reveal_answer_button.pressed.connect(_reveal_answer_or_continue)
	layout.add_child(reveal_answer_button)
	skip_stage_button = Button.new()
	skip_stage_button.text = "測試用：跳過本階段"
	skip_stage_button.tooltip_text = "測試流程用：略過目前題目階段"
	skip_stage_button.pressed.connect(_skip_current_stage)
	layout.add_child(skip_stage_button)
	return_button = Button.new()
	return_button.text = "返回表世界"
	return_button.visible = false
	return_button.pressed.connect(func(): return_requested.emit(true))
	hud.add_child(return_button)
	return_button.anchor_left = 0.5
	return_button.anchor_right = 0.5
	return_button.anchor_top = 0.90
	return_button.anchor_bottom = 0.90
	return_button.offset_left = -120.0
	return_button.offset_right = 120.0
	return_button.offset_top = -30.0
	return_button.offset_bottom = 30.0
	progress_notice = Label.new()
	progress_notice.anchor_left = 0.2
	progress_notice.anchor_top = 0.035
	progress_notice.anchor_right = 0.8
	progress_notice.anchor_bottom = 0.12
	progress_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	progress_notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	progress_notice.add_theme_font_size_override("font_size", 21)
	progress_notice.add_theme_color_override("font_color", Color("fff0b2"))
	progress_notice.add_theme_color_override("font_outline_color", Color("101313"))
	progress_notice.add_theme_constant_override("outline_size", 5)
	progress_notice.visible = false
	hud.add_child(progress_notice)

func _set_player_locked(locked: bool) -> void:
	if is_instance_valid(player):
		player.set("is_solving_puzzle", locked)
		if locked:
			player.velocity = Vector3.ZERO

func _numeric_answer(value: String) -> String:
	var matcher := RegEx.new()
	matcher.compile("[+-]?\\d+(?:\\.\\d+)?")
	var result := matcher.search(value.replace(",", ""))
	return result.get_string() if result != null else value.strip_edges().to_lower()

func _glow_material(tint: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.emission_enabled = true
	material.emission = tint
	material.emission_energy_multiplier = 0.8
	material.roughness = 0.35
	return material
