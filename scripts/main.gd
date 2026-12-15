extends Node3D
## Original, non-gory 3D finance escape game. Procedural scenery keeps the
## Godot project self-contained; Blender source is provided alongside it.

const SAVE_PATH := "user://finance_castle.cfg"
const QUESTIONS := [
	["西翼大廳", "收入與支出", "小安每週有 500 元。交通 120、午餐 220，想存 100 元，最多還能花多少？", ["60元", "100元", "160元", "280元"], 2, "先分配必要支出，再安排儲蓄與想要的消費。", false],
	["餐廳牢房", "需要與想要", "校外教學帶 300 元。午餐 120、車資 80、玩具 150。怎麼做才能安全回家？", ["先買玩具", "先留午餐和車資，剩下才買玩具", "借錢全買", "拿車資抽獎"], 1, "需要優先於想要；消費前先確認預算。", false],
	["藏書室", "儲蓄目標", "1,200 元配件六週後要買，平均每週至少存多少？", ["100元", "150元", "200元", "300元"], 2, "把大目標拆成每週的小步驟。", false],
	["安全房・檔案室", "緊急備用金", "眼鏡突然損壞，需要修理。哪一筆錢適合先用？", ["緊急備用金", "午餐費", "高利貸", "玩具基金"], 0, "保留應急資金，避免突發支出打亂必要生活。", true],
	["地下金庫", "簡單利息", "存入 1,000 元，一年簡單利息 5%。一年後本利和是多少？", ["1,005元", "1,050元", "1,500元", "2,000元"], 1, "利息依本金、利率和時間計算。", false],
	["鐘樓走廊", "購買力與物價", "存款仍有 100 元，點心從 100 元漲到 110 元。現在能買到的比以前？", ["更多", "一樣多", "更少", "免費"], 2, "物價上漲會降低固定金額能買到的數量。", false],
	["畫廊暗室", "風險與報酬", "有人保證一週翻倍、完全沒風險。第一步是？", ["交出零用錢", "查證並和可信任的大人討論", "借錢加入", "傳密碼"], 1, "對保證暴利保持警覺；報酬不會沒有風險。", false],
	["溫室安全房", "分散風險", "想降低單一公司出問題的影響，哪個做法較好？", ["全押同一家公司", "分散不同類型資產", "只聽網紅", "追高買同一檔"], 1, "分散可降低集中風險，但無法消除所有風險。", true],
	["地下檔案室", "辨認詐騙", "陌生訊息要你先付手續費並提供銀行驗證碼。你應該？", ["傳出驗證碼", "匯小額試試", "不提供資料，查官方管道並告訴大人", "請他保管密碼"], 2, "遇到可疑訊息先停、查、問；保護驗證碼。", false],
	["古堡大門", "完成理財計畫", "有 2,000 元，三個月後要付 1,200 元營隊費。哪個計畫較合理？", ["全押高波動商品", "先按月存足費用、保留備用金，剩下再討論", "借錢投機", "刷卡不管利息"], 1, "依目標期限安排預算和儲蓄，理解風險並求助。", false]
]

var level := 0
var hp := 100
var score := 0
var time_total := 0.0
var level_time := 0.0
var mistakes := 0
var level_mistakes := 0
var hits := 0
var keys_collected := 0
var crowbar_owned := false
var crowbar_used := false
var crouching := false
var tutorial_done := false
var puzzle_open := false
var lock_open := false
var has_key := false
var has_handle := false
var dial := 0
var dial_target := 0
var zombie_stun := 0.0
var hit_cooldown := 0.0
var herbs: Array[String] = []
var history: Array[Dictionary] = []
var checkpoint: Dictionary = {}
var room: Node3D
var player: CharacterBody3D
var zombie: Node3D
var gate: Node3D
var key_prop: Node3D
var ui: CanvasLayer
var question_label: Label
var feedback: Label
var hp_label: Label
var score_label: Label
var clock_label: Label
var inventory_label: Label
var dial_panel: HBoxContainer
var choice_box: VBoxContainer
var camera: Camera3D
var save_button: Button

func _ready() -> void:
	_build_world()
	_build_ui()
	_load_checkpoint()
	if checkpoint.is_empty(): _set_checkpoint()
	_refresh_ui()

func _process(delta: float) -> void:
	if hp <= 0 or level >= QUESTIONS.size(): return
	time_total += delta
	level_time += delta
	hit_cooldown = maxf(0.0, hit_cooldown - delta)
	zombie_stun = maxf(0.0, zombie_stun - delta)
	_move_player(delta)
	_move_zombie(delta)
	_pick_herbs()
	_update_camera()
	_refresh_ui()

func _physics_process(_delta: float) -> void:
	if player == null: return
	if not player.is_on_floor(): player.velocity.y -= 22.0 * get_physics_process_delta_time()
	if Input.is_key_pressed(KEY_SPACE) and player.is_on_floor() and not crouching:
		player.velocity.y = 7.0
	player.move_and_slide()

func _move_player(delta: float) -> void:
	var axis := Vector2.ZERO
	axis.x = float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	axis.y = float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	if Input.is_key_pressed(KEY_C): crouching = true
	else: crouching = false
	var speed := 3.0 if crouching else 5.0
	player.velocity.x = axis.x * speed
	player.velocity.z = axis.y * speed
	player.position.x = clampf(player.position.x, -5.2, 5.2)
	player.position.z = clampf(player.position.z, -5.5, 5.7)
	player.scale.y = 0.65 if crouching else 1.0
	if Input.is_key_pressed(KEY_E):
		if not _e_was_down: _interact()
		_e_was_down = true
	else: _e_was_down = false
	if Input.is_key_pressed(KEY_H) and not _h_was_down: _use_herb()
	_h_was_down = Input.is_key_pressed(KEY_H)

var _e_was_down := false
var _h_was_down := false

func _move_zombie(delta: float) -> void:
	if QUESTIONS[level][6] or zombie_stun > 0 or _is_hidden() or puzzle_open: return
	var toward := player.global_position - zombie.global_position
	if toward.length() > 5.0:
		zombie.position.x = 1.5 + sin(time_total * 0.55) * 1.7
		zombie.position.z = -1.5 + cos(time_total * 0.35) * 1.2
	elif toward.length() > 0.9:
		zombie.global_position += toward.normalized() * delta * (2.4 if toward.length() < 2.4 else 1.6)
	if toward.length() < 1.0 and hit_cooldown <= 0:
		hp = maxi(0, hp - 20)
		hits += 1
		hit_cooldown = 1.8
		feedback.text = "殭屍碰到你！HP -20；蹲進暗處或按 H 使用藥草。"
		if hp == 0: _show_death()

func _is_hidden() -> bool:
	return crouching and player.position.x < -3.8 and absf(player.position.z) < 2.0

func _pick_herbs() -> void:
	for herb in room.get_children():
		if herb.is_in_group("herb") and player.global_position.distance_to(herb.global_position) < 1.2:
			herbs.append(herb.get_meta("herb_kind"))
			herb.queue_free()
			feedback.text = "撿到藥草！按 H 使用。"

func _use_herb() -> void:
	if herbs.is_empty(): return
	var kind: String = herbs.pop_front()
	hp = mini(100, hp + (40 if kind == "綠" else 25 if kind == "紅" else 10))
	if kind == "藍": zombie_stun = 6.0
	feedback.text = "%s草生效，生命恢復。" % kind

func _interact() -> void:
	if hp <= 0: return
	if level == 0 and not tutorial_done:
		if _is_hidden():
			tutorial_done = true
			feedback.text = "蹲下躲藏教學完成！靠近機械鎖開始理財謎題。"
		else: feedback.text = "按住 Shift 蹲下，走進左側陰影再按 E。"
		return
	if not crowbar_owned and player.global_position.distance_to(Vector3(3.8, 0.6, 3.0)) < 1.4:
		crowbar_owned = true
		for prop in room.get_children():
			if prop.name == "CrowbarPickup": prop.queue_free()
		feedback.text = "撿到撬棍！開鎖取得鑰匙後，用撬棍鬆開卡住的把手。"
		_refresh_ui()
		return
	if QUESTIONS[level][6] and player.position.distance_to(Vector3(0, 1, -1)) < 3.0:
		hp = 100
		feedback.text = "安全房：生命恢復。已可儲存進度。"
		_set_checkpoint()
		return
	if puzzle_open:
		return
	if not lock_open and player.position.distance_to(Vector3(0, 1, -5)) < 3.8:
		_open_puzzle()
	elif has_key and player.position.distance_to(Vector3(0, 1, -5)) < 4.4:
		has_key = false
		keys_collected += 1
		if key_prop: key_prop.queue_free()
		has_handle = true
		feedback.text = "鑰匙取得！按 E 拉動把手，開啟匣門。"
	elif has_handle:
		if not crowbar_used:
			if not crowbar_owned:
				feedback.text = "把手卡住了！先去右側角落撿撬棍。"
			else:
				crowbar_used = true
				feedback.text = "撬棍鬆開卡榫！再按 E 拉下把手開門。"
			return
		_open_gate()
	else: feedback.text = "向前靠近牢門互動；暗處可避開殭屍。"

func _answer(index: int) -> void:
	if index != QUESTIONS[level][4]:
		level_mistakes += 1
		mistakes += 1
		feedback.text = "鎖芯卡住，殭屍聽見聲音！提示：%s" % QUESTIONS[level][5]
		return
	puzzle_open = true
	dial_target = (index + level) % 4
	dial = 0
	feedback.text = "答對！轉動機械鎖，讓指針對準 %s。" % "ABCD"[dial_target]
	_show_dial()

func _turn_dial(step: int) -> void:
	dial = posmod(dial + step, 4)
	feedback.text = "鎖盤：%s" % "ABCD"[dial]

func _confirm_dial() -> void:
	if dial != dial_target:
		level_mistakes += 1
		mistakes += 1
		feedback.text = "刻度不合，殭屍循聲靠近！再試一次。"
		return
	puzzle_open = false
	lock_open = true
	has_key = true
	var q: Array = QUESTIONS[level]
	var earned := maxi(0, 100 - level_mistakes * 10)
	score += earned
	history.append({"n": level + 1, "topic": q[1], "tries": level_mistakes + 1, "score": earned, "time": int(level_time), "lesson": q[5]})
	key_prop = _make_key()
	feedback.text = "轉鎖成功！取得鑰匙後拉動把手，打開匣門。"
	dial_panel.hide()
	choice_box.hide()
	_refresh_ui()

func _open_puzzle() -> void:
	puzzle_open = true
	var q: Array = QUESTIONS[level]
	question_label.text = "第 %d／10 關・%s\n%s" % [level + 1, q[1], q[2]]
	for child in choice_box.get_children(): child.queue_free()
	for i in range(4):
		var button := Button.new()
		button.text = "%s. %s" % ["ABCD"[i], q[3][i]]
		button.custom_minimum_size = Vector2(350, 42)
		button.pressed.connect(_answer.bind(i))
		choice_box.add_child(button)
	choice_box.show()

func _show_dial() -> void:
	dial_panel.show()
	_refresh_dial()

func _refresh_dial() -> void:
	if dial_panel.get_child_count() >= 3:
		dial_panel.get_child(1).text = "　%s　" % "ABCD"[dial]

func _open_gate() -> void:
	has_handle = false
	var tween := create_tween()
	tween.tween_property(gate, "rotation:y", deg_to_rad(-95), 0.65)
	feedback.text = "把手轉動，匣門開啟……"
	await tween.finished
	level += 1
	if level >= QUESTIONS.size():
		_show_ending()
		return
	level_time = 0
	crowbar_used = false
	level_mistakes = 0
	puzzle_open = false
	lock_open = false
	player.position = Vector3(0, 0, 4.5)
	_build_room()
	if QUESTIONS[level][6]:
		hp = 100
		_set_checkpoint()
	_refresh_ui()

func _set_checkpoint() -> void:
	checkpoint = {"level": level, "score": score, "time": time_total, "mistakes": mistakes, "keys": keys_collected, "crowbar": crowbar_owned, "history": history.duplicate(true)}
	var cfg := ConfigFile.new()
	cfg.set_value("save", "checkpoint", checkpoint)
	cfg.save(SAVE_PATH)
	if feedback: feedback.text = "存檔完成。"

func _load_checkpoint() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK: return
	checkpoint = cfg.get_value("save", "checkpoint", {})
	if checkpoint.is_empty(): return
	level = int(checkpoint.get("level", 0))
	score = int(checkpoint.get("score", 0))
	time_total = float(checkpoint.get("time", 0))
	mistakes = int(checkpoint.get("mistakes", 0))
	keys_collected = int(checkpoint.get("keys", 0))
	crowbar_owned = bool(checkpoint.get("crowbar", false))
	history = checkpoint.get("history", []).duplicate(true)
	player.position = Vector3(0, 0, 4.5)
	_build_room()

func _restore_checkpoint() -> void:
	if checkpoint.is_empty():
		get_tree().reload_current_scene()
		return
	level = checkpoint.level
	score = checkpoint.score
	time_total = checkpoint.time
	mistakes = checkpoint.mistakes
	keys_collected = checkpoint.get("keys", 0)
	crowbar_owned = checkpoint.get("crowbar", false)
	crowbar_used = false
	history = checkpoint.history.duplicate(true)
	hp = 100
	level_mistakes = 0
	level_time = 0
	puzzle_open = false
	lock_open = false
	has_key = false
	has_handle = false
	player.position = Vector3(0, 0, 4.5)
	_build_room()
	_refresh_ui()

func _restart_game() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	get_tree().reload_current_scene()

func _show_death() -> void:
	var panel := _make_modal("生命值歸零", "回到最近的安全房存檔點？")
	var resume := Button.new()
	resume.text = "↶ 回上一個存檔點"
	resume.pressed.connect(func(): panel.get_parent().queue_free(); _restore_checkpoint())
	panel.add_child(resume)
	var restart := Button.new()
	restart.text = "重新開始"
	restart.pressed.connect(_restart_game)
	panel.add_child(restart)

func _show_ending() -> void:
	var advice := "十題都一次答對！和家人分享你的預算與風險判斷。"
	for row in history:
		if row.tries > 1: advice = "建議複習：%s。先停、查、問，做好預算並保留備用金。" % row.lesson
	var report := "逃出古堡大門！\n總分：%d／1000　總時間：%s\n鑰匙：10／10　殭屍碰觸：%d 次\n\n解謎紀錄\n" % [score, _clock(time_total), hits]
	for row in history: report += "第%d關 %s・%d次・%s・%d分\n" % [row.n, row.topic, row.tries, _clock(row.time), row.score]
	_make_modal("成功逃出古堡！", report + "\n學習建議：" + advice)

func _make_modal(title_text: String, body_text: String) -> VBoxContainer:
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.035, 0.04, 0.94)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.z_index = 20
	ui.add_child(shade)
	var panel := VBoxContainer.new()
	panel.position = Vector2(260, 130)
	panel.custom_minimum_size = Vector2(720, 500)
	shade.add_child(panel)
	var title := Label.new()
	title.text = title_text
	title.add_theme_font_size_override("font_size", 30)
	panel.add_child(title)
	var body := Label.new()
	body.text = body_text
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(body)
	return panel

func _clock(seconds: float) -> String:
	return "%02d:%02d" % [int(seconds) / 60, int(seconds) % 60]

func _refresh_ui() -> void:
	if level >= QUESTIONS.size(): return
	var q: Array = QUESTIONS[level]
	hp_label.text = "生命 HP：%d" % hp
	score_label.text = "本關得分：%d" % (0 if history.is_empty() or history.back().n != level + 1 else history.back().score)
	clock_label.text = "時間：%s" % _clock(time_total)
	inventory_label.text = "鑰匙 %d／10　撬棍 %s　藥草 %d（H 使用）" % [keys_collected, "已取得" if crowbar_owned else "未取得", herbs.size()]
	if not puzzle_open and not lock_open:
		question_label.text = "第 %d／10 關・%s\n靠近牢門按 E 開啟理財謎題。" % [level + 1, q[0]]
	if q[6] and feedback.text.is_empty(): feedback.text = "安全房：無殭屍、生命恢復並可儲存。"
	if _is_hidden(): feedback.text = "躲藏成功！殭屍看不見你。"
	if save_button: save_button.visible = q[6]

func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(root)
	var head := HBoxContainer.new()
	head.position = Vector2(18, 12)
	root.add_child(head)
	hp_label = Label.new()
	score_label = Label.new()
	clock_label = Label.new()
	inventory_label = Label.new()
	for label in [hp_label, score_label, clock_label, inventory_label]:
		label.add_theme_font_size_override("font_size", 18)
		head.add_child(label)
	var side := VBoxContainer.new()
	side.position = Vector2(20, 65)
	side.custom_minimum_size = Vector2(430, 560)
	root.add_child(side)
	question_label = Label.new()
	question_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	question_label.custom_minimum_size = Vector2(420, 105)
	question_label.add_theme_font_size_override("font_size", 20)
	side.add_child(question_label)
	choice_box = VBoxContainer.new()
	side.add_child(choice_box)
	dial_panel = HBoxContainer.new()
	dial_panel.hide()
	var left := Button.new()
	left.text = "↺ 轉左"
	left.pressed.connect(func(): _turn_dial(-1); _refresh_dial())
	dial_panel.add_child(left)
	var dial_label := Label.new()
	dial_label.text = "　A　"
	dial_label.add_theme_font_size_override("font_size", 25)
	dial_panel.add_child(dial_label)
	var right := Button.new()
	right.text = "轉右 ↻"
	right.pressed.connect(func(): _turn_dial(1); _refresh_dial())
	dial_panel.add_child(right)
	var confirm := Button.new()
	confirm.text = "確認"
	confirm.pressed.connect(_confirm_dial)
	dial_panel.add_child(confirm)
	side.add_child(dial_panel)
	feedback = Label.new()
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback.custom_minimum_size = Vector2(420, 90)
	side.add_child(feedback)
	var hint := Label.new()
	hint.text = "WASD/方向鍵移動・Space 跳・按住 Shift 蹲・E 互動・H 藥草"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(hint)
	save_button = Button.new()
	save_button.text = "💾 儲存目前進度"
	save_button.pressed.connect(_set_checkpoint)
	side.add_child(save_button)
	var theme := Theme.new()
	theme.default_font_size = 16
	root.theme = theme
	_refresh_ui()

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var world_env := Environment.new()
	world_env.background_mode = Environment.BG_COLOR
	world_env.background_color = Color("11191c")
	world_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world_env.ambient_light_color = Color("596166")
	world_env.ambient_light_energy = 0.45
	env.environment = world_env
	add_child(env)
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = Vector3(-48, -25, 0)
	lamp.light_color = Color("a9a992")
	lamp.light_energy = 0.55
	add_child(lamp)
	player = CharacterBody3D.new()
	player.name = "Explorer"
	var collider := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.38
	shape.height = 1.8
	collider.shape = shape
	collider.position.y = 0.9
	player.add_child(collider)
	var torso := _mesh_box(Vector3(0.6, 0.85, 0.35), Color("68736e"))
	torso.position.y = 0.9
	player.add_child(torso)
	var head := _mesh_sphere(0.48, Color("b5a58a"))
	head.position.y = 1.7
	player.add_child(head)
	add_child(player)
	player.position = Vector3(0, 0, 4.5)
	camera = Camera3D.new()
	camera.position = Vector3(0, 5.8, 8)
	camera.current = true
	add_child(camera)
	_build_room()

func _build_room() -> void:
	if room: room.queue_free()
	room = Node3D.new()
	room.name = "CastleRoom_%02d" % (level + 1)
	add_child(room)
	var stone := Color("343b3d")
	var floor_body := _box(room, "stone_floor", Vector3(0, -0.35, 0), Vector3(13, 0.7, 16), Color("242b2c"))
	_box(room, "left_wall", Vector3(-6.3, 2, 0), Vector3(0.4, 4, 16), stone)
	_box(room, "right_wall", Vector3(6.3, 2, 0), Vector3(0.4, 4, 16), stone)
	_box(room, "back_wall", Vector3(0, 2, 7.8), Vector3(13, 4, 0.4), stone)
	_box(room, "lintel", Vector3(0, 3.8, -7.8), Vector3(13, 0.4, 0.4), stone)
	_box(room, "left_pier", Vector3(-5.2, 2, -7.8), Vector3(2.6, 4, 0.5), stone)
	_box(room, "right_pier", Vector3(5.2, 2, -7.8), Vector3(2.6, 4, 0.5), stone)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 3.2, 0)
	glow.light_color = Color("d0a761") if QUESTIONS[level][6] else Color("8b918d")
	glow.light_energy = 1.4 if QUESTIONS[level][6] else 0.65
	glow.omni_range = 10
	room.add_child(glow)
	gate = Node3D.new()
	gate.position = Vector3(0, 0, -6.9)
	room.add_child(gate)
	_box(gate, "door", Vector3(0, 1.9, 0), Vector3(3.4, 3.6, 0.25), Color("332d29"))
	for x in range(-2, 3):
		_box(gate, "iron_bar", Vector3(x * 0.68, 1.8, -0.2), Vector3(0.09, 3.5, 0.12), Color("717674"))
	var dial_mesh := _mesh_cylinder(0.56, 0.16, Color("bf9a54"))
	dial_mesh.position = Vector3(0, 1.7, -0.25)
	gate.add_child(dial_mesh)
	var handle_mesh := _mesh_box(Vector3(0.12, 0.62, 0.14), Color("bd985c"))
	handle_mesh.position = Vector3(0.95, 1.3, -0.34)
	gate.add_child(handle_mesh)
	var shadow := _box(room, "hiding_alcove", Vector3(-5.3, 1.45, 0), Vector3(1.35, 2.8, 3.4), Color("111719"))
	for herb_kind in ["綠", "紅", "藍"]:
		var herb := _make_herb(herb_kind)
		herb.position = Vector3(-2.5 if herb_kind == "綠" else 2.8 if herb_kind == "紅" else 0, 0.6, 1.5 if herb_kind != "藍" else -2.4)
		room.add_child(herb)
	if not crowbar_owned:
		var crowbar := Node3D.new()
		crowbar.name = "CrowbarPickup"
		crowbar.position = Vector3(3.8, 0.55, 3.0)
		crowbar.rotation.z = deg_to_rad(-28)
		crowbar.add_child(_mesh_box(Vector3(0.12, 1.5, 0.12), Color("87918d")))
		var crowbar_tip := _mesh_box(Vector3(0.38, 0.12, 0.12), Color("87918d"))
		crowbar_tip.position = Vector3(0.14, 0.72, 0)
		crowbar.add_child(crowbar_tip)
		room.add_child(crowbar)
	var spare_handle := _mesh_cylinder(0.08, 0.8, Color("8c6541"))
	spare_handle.position = Vector3(-3.8, 0.6, 3.1)
	spare_handle.rotation.z = deg_to_rad(70)
	room.add_child(spare_handle)
	if QUESTIONS[level][6]:
		var sign_mesh := _mesh_box(Vector3(1.7, 0.1, 0.1), Color("e2c988"))
		sign_mesh.position = Vector3(0, 2.8, 0)
		room.add_child(sign_mesh)
	zombie = Node3D.new()
	zombie.name = "FriendlyShadowZombie"
	zombie.position = Vector3(0, 0, -1.7)
	var body := _mesh_capsule(0.65, 1.5, Color("252d2c"))
	body.position.y = 1.0
	zombie.add_child(body)
	var zombie_head := _mesh_sphere(0.62, Color("394342"))
	zombie_head.position.y = 2.0
	zombie.add_child(zombie_head)
	for eye_x in [-0.19, 0.19]:
		var eye := _mesh_sphere(0.12, Color("e5a45f"))
		eye.position = Vector3(eye_x, 2.08, -0.48)
		zombie.add_child(eye)
	room.add_child(zombie)
	if QUESTIONS[level][6]: zombie.hide()

func _box(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	var mesh := _mesh_box(size, color)
	body.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)
	return body

func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.82
	return mat

func _mesh_box(size: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = _material(color)
	return node

func _mesh_sphere(radius: float, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2
	node.mesh = mesh
	node.material_override = _material(color)
	return node

func _mesh_capsule(radius: float, height: float, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	node.mesh = mesh
	node.material_override = _material(color)
	return node

func _mesh_cylinder(radius: float, height: float, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	node.mesh = mesh
	node.material_override = _material(color)
	return node

func _make_key() -> Node3D:
	var key := Node3D.new()
	key.name = "FinanceKey"
	var bow := _mesh_cylinder(0.3, 0.08, Color("e5c071"))
	key.add_child(bow)
	var shaft := _mesh_box(Vector3(0.8, 0.09, 0.09), Color("d5ac5d"))
	shaft.position.x = 0.55
	key.add_child(shaft)
	var tooth := _mesh_box(Vector3(0.12, 0.25, 0.09), Color("d5ac5d"))
	tooth.position = Vector3(0.8, -0.1, 0)
	key.add_child(tooth)
	key.position = Vector3(0, 1.0, -5.1)
	room.add_child(key)
	return key

func _make_herb(kind: String) -> Node3D:
	var herb := Node3D.new()
	herb.add_to_group("herb")
	herb.set_meta("herb_kind", kind)
	var tint := Color("83b674") if kind == "綠" else Color("c76c5d") if kind == "紅" else Color("7ba9ce")
	var leaf := _mesh_sphere(0.3, tint)
	leaf.scale = Vector3(0.6, 1.2, 0.45)
	herb.add_child(leaf)
	return herb

func _update_camera() -> void:
	var target := player.global_position + Vector3(0, 1.1, 0)
	camera.global_position = target + Vector3(0, 5.8, 8.3)
	camera.look_at(target, Vector3.UP)



