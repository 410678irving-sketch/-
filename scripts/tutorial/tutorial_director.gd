extends Node3D
class_name TutorialDirector

signal tutorial_step_completed(step_number: int, step_title: String)

const MONSTER_WARNING_DISTANCE := 8.5
const COUNTER_EXIT_X := -6.1
const COUNTER_EXIT_Z := 6.8
@export_range(0.0, 15.0, 0.5) var min_tutorial_step_interval := 3.0

const TUTORIAL_STEPS := [
	{"title": "行走、奔跑與切換視角", "instruction": "你在超市櫃台內。\n先按 W 鍵或推虛擬搖桿，向前走幾步。\n再按住 Shift 鍵或觸控「奔跑」，繼續前進。\n接著按 V 鍵或點選「前後視野」，切換視角後再切回。\n出口需要蹲下才能通過。", "event": "move_run_view", "checklist": ["向前走幾步", "按住 Shift 奔跑", "切換視角再切回"], "keys": ["（使用 W 鍵）", "（按住 Shift 鍵）", "（使用 V 鍵）"]},
	{"title": "蹲下離開櫃台", "instruction": "出口在櫃檯下方。\n按住 Ctrl 鍵或觸控「蹲下」，再向前穿過櫃檯出口。\n走到櫃檯外就算完成。", "event": "crouch_exit", "checklist": ["穿過櫃檯出口"], "keys": ["（按住 Ctrl＋W 鍵）"]},
	{"title":"拾取手電筒並放入背包","instruction":"走到手電筒旁。\n按 E 鍵拾取，背包會自動打開。\n使用方向鍵或螢幕箭頭移動手電筒，也可以點選格子決定放在哪裡。\n按 R 鍵或點選「旋轉 90°」調整方向。\n按 Enter 或點選「完成擺放」確認。","event":"inventory_flashlight","checklist":["拾取手電筒","調整位置並放入背包"],"keys":["（使用 E 鍵）","（方向鍵／R／Enter）"]},
	{"title": "取得並查看地圖", "instruction": "找到紙本地圖。\n靠近後按 E 鍵拾取，背包會自動打開。\n按 Tab 關閉背包，再按 M 鍵開啟地圖。\n確認玩家位置和黃色任務標記，再按 M 關閉地圖。", "event": "map", "checklist": ["拾取紙本地圖", "按 M 查看地圖", "關閉地圖"], "keys": ["（使用 E 鍵）", "（使用 M 鍵）", "（使用 M 鍵）"]},
	{"title":"取得並擺放鑰匙","instruction":"找地上的金色員工鑰匙。\n走近後按 E 鍵拾取，背包會自動打開。\n使用方向鍵選取並擺放鑰匙。\n按 Enter 完成，再按 Tab 或 Esc 關閉背包。","event":"key","checklist":["找到並拾取員工鑰匙","擺放鑰匙並關閉背包"],"keys":["（使用 E 鍵）","（方向鍵／Enter／Tab）"]},
	{"title": "開啟員工通道", "instruction": "走到標有「員工專用」的門前。\n面向門後按 E 鍵開門。", "event": "door", "checklist": ["走到員工通道門前", "使用鑰匙開門"], "keys": ["（使用 WASD）", "（使用 E 鍵）"]},
	{"title": "接近怪物", "instruction": "靠近貨架區靜止的三色豆怪（約 8.5 公尺內）。\n接近後牠才會開始活動，準備練習逃跑與躲藏。", "event": "approach_monster", "checklist": ["靠近靜止的三色豆怪"], "keys": ["（使用 WASD）"]},
	{"title": "躲避怪物", "instruction": "怪物開始追你。\n按住 Shift 鍵或觸控「奔跑」，拉開距離。\n也可以按住 Ctrl 蹲下，向前移動鑽進低矮遮蔽處；不用按互動鍵。\n怪物看不到也聽不到你時，任務完成。", "event": "escape_hide", "checklist": ["跑離或蹲下前進躲藏", "離開怪物偵測範圍"], "keys": ["（按住 Shift 鍵／按住 Ctrl 並向前）", "（使用 WASD）"]},
	{"title": "怪物碰觸與 SAN 示範", "instruction": "怪物碰到你會扣除 SAN；受傷後有 3 秒保護時間。\nSAN 歸零時會從安全室復活並恢復至 70。\n按下開始後會示範扣除 20 SAN，接著教你使用補給恢復。", "event": "san", "checklist": ["觀看 SAN 扣除示範"], "keys": ["（自動示範）"]},
	{"title": "取得並使用補給", "instruction": "SAN 降低後，到附近拾取一份零食並放進背包。\n使用方向鍵或螢幕箭頭完成擺放。\n按 Tab 打開背包，選取零食。\n按 Enter 使用，觀察 SAN 回升。", "event": "snack_use", "checklist": ["拾取一份補給", "打開背包查看補給", "使用補給並恢復 SAN"], "keys": ["（使用 E 鍵）", "（使用 Tab 鍵）", "（使用 Enter 鍵）"]},
	{"title": "手動存檔", "instruction": "先前往最近的安全室。\n怪物無法進入，SAN 會在裡面逐漸恢復。\n走近記錄設備後按 E 鍵操作。\n選擇「儲存目前進度」並按 Enter。\n進入安全室不會自動存檔。", "event": "save", "checklist": ["前往安全室", "操作記錄設備", "儲存目前進度"], "keys": ["（使用 WASD）", "（使用 E 鍵）", "（使用 Enter 鍵）"]}
]

var player: CharacterBody3D
var world: Node3D
var tutorial_monster: MonsterAI
var step_index := 0
var start_position := Vector3.ZERO
var hide_entered := false
var escape_sprinted := false
var monster_started := false
var monster_warning_active := false
var inventory_task_opened := false
var inventory_task_closed := false
var san_contact_confirmed := false
var map_opened_for_task := false
var monster_was_detecting_player := false
var tutorial_supply_picked_up := false
var tutorial_flashlight_placed := false
var movement_task_last_position := Vector3.ZERO
var movement_task_walk_distance := 0.0
var movement_task_sprint_distance := 0.0
var movement_task_view_toggle_count := 0
var completion_audio: AudioStreamPlayer
var monster_warning_panel: PanelContainer
var step_panel: PanelContainer
var step_title: Label
var step_instruction: Label
var navigation_hint: Label
var step_counter: Label
var task_list: VBoxContainer
var task_rows: Array[Label] = []
var task_key_hints: Array[Label] = []
var help_panel: PanelContainer
var help_backdrop: ColorRect
var tutorial_complete_panel: CenterContainer
var tutorial_intro_overlay: ColorRect
var tutorial_intro_title: Label
var tutorial_intro_text: Label
var begin_step_button: Button
var skip_tutorial_button: Button
var tutorial_transition_waiting := false
var tutorial_snack_inventory_opened := false
var tutorial_snack_initial_san := 100
var tutorial_save_panel_seen := false
var crouch_task_crossed_while_crouched := false

func _ready() -> void:
	(get_node("/root/SANManager") as SanManager).set_tutorial_protection(true)
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("tutorial_director")
	world = get_node("Supermarket")
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	player = world.get_node("Player") as CharacterBody3D
	tutorial_monster = world.get_node("ThreeBeanMonster") as MonsterAI
	player.global_position = Vector3(-11.5, 0.05, COUNTER_EXIT_Z)
	player.rotation.y = -PI * 0.5
	(player.get_node("CameraPivot") as Node3D).rotation = Vector3(-0.08, 0.0, 0.0)
	start_position = player.global_position
	get_node("/root/SaveSystem").call("register_tutorial_fallback_checkpoint", player, Vector3(15.2, 0.05, 9.6), PI)
	var map_state := get_node("/root/WorldMap") as MapProgress
	map_state.set_objective("蹲下穿過櫃台出口", Vector3(COUNTER_EXIT_X, 0.0, COUNTER_EXIT_Z))
	map_state.discover_location("safe_room_front", "前區安全室", Vector3(-15.4, 0.0, -10.2), "safe_room")
	map_state.discover_location("safe_room_back", "後區安全室", Vector3(15.2, 0.0, 9.6), "safe_room")
	player.gameplay_action.connect(_on_player_action)
	_build_tutorial_hud()
	_build_completion_audio()
	_show_step()

func _exit_tree() -> void:
	var manager := get_node_or_null("/root/SANManager") as SanManager
	if is_instance_valid(manager):
		manager.set_tutorial_protection(false)

func _unhandled_input(event: InputEvent) -> void:
	var pause_menu := get_node_or_null("/root/PauseMenu")
	if is_instance_valid(pause_menu) and bool(pause_menu.get("is_open")):
		return
	if is_instance_valid(tutorial_intro_overlay) and tutorial_intro_overlay.visible:
		if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE):
			_start_current_step()
			get_viewport().set_input_as_handled()
		return
	if not is_instance_valid(help_panel) or not help_panel.visible:
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_toggle_help()
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	var pause_menu := get_node_or_null("/root/PauseMenu")
	if is_instance_valid(pause_menu) and bool(pause_menu.get("is_open")):
		return
	if tutorial_transition_waiting:
		step_panel.visible = false
		return
	if is_instance_valid(tutorial_intro_overlay) and tutorial_intro_overlay.visible:
		step_panel.visible = false
		return
	step_panel.visible = not bool(player.get("inventory_open")) and not bool(player.get("map_open")) and not bool(player.get_node("GameplayHUD/SavePanel").visible) and not help_panel.visible
	if step_index >= TUTORIAL_STEPS.size():
		return
	var event_name := String(TUTORIAL_STEPS[step_index]["event"])
	_refresh_task_checklist()
	_update_navigation_hint()
	_update_monster_warning(event_name)
	var done := false
	match event_name:
		"move_run_view":
			var position_delta := player.global_position - movement_task_last_position
			var horizontal_distance := Vector2(position_delta.x, position_delta.z).length()
			if horizontal_distance > 0.0:
				if Input.is_action_pressed("sprint"):
					movement_task_sprint_distance += horizontal_distance
				else:
					movement_task_walk_distance += horizontal_distance
				movement_task_last_position = player.global_position
			done = movement_task_walk_distance >= 0.45 and movement_task_sprint_distance >= 0.45 and movement_task_view_toggle_count >= 2
		"crouch_exit":
			if player.global_position.x >= COUNTER_EXIT_X and absf(player.global_position.z - COUNTER_EXIT_Z) <= 0.7:
				crouch_task_crossed_while_crouched = true
			done = crouch_task_crossed_while_crouched
		"inventory_flashlight":
			var flashlight_inventory := player.get("inventory") as PlayerInventory
			done = tutorial_flashlight_placed and flashlight_inventory.has_item("flashlight") and not bool(player.get("inventory_open"))
		"key":
			done = (player.get("inventory") as PlayerInventory).has_item("staff_key") and not bool(player.get("inventory_open"))
		"door":
			var door := world.get_node_or_null("StaffPassageDoor") as LockedDoor
			done = door != null and door.is_open
		"approach_monster":
			done = is_instance_valid(tutorial_monster) and player.global_position.distance_to(tutorial_monster.global_position) <= MONSTER_WARNING_DISTANCE
		"escape_hide":
			if is_instance_valid(tutorial_monster):
				var detected := bool(tutorial_monster.call("_can_see_player")) or bool(tutorial_monster.call("_can_hear_player"))
				monster_was_detecting_player = monster_was_detecting_player or detected
				done = monster_was_detecting_player and not detected
		"san":
			done = san_contact_confirmed
		"snack_use":
			var inv := player.get("inventory") as PlayerInventory
			for snack_id in ["chocolate", "cookie", "riceball", "energy_bar"]:
				if inv.has_item(snack_id) and not bool(player.get("inventory_open")) and not tutorial_supply_picked_up:
					tutorial_supply_picked_up = true
					step_instruction.text = "已取得補給！打開背包，選取零食後按 Enter／「使用」按鈕，恢復 SAN。"
					break
		"map":
			done = false
		"save":
			var save_status := String(get_node("/root/SaveSystem").get("last_error"))
			tutorial_save_panel_seen = tutorial_save_panel_seen or bool(player.get_node("GameplayHUD/SavePanel").visible)
			done = save_status == "遊戲已儲存。"
	_refresh_task_checklist()
	if done:
		_advance()

func _on_player_action(action_name: String) -> void:
	if step_index >= TUTORIAL_STEPS.size() or tutorial_transition_waiting or (is_instance_valid(tutorial_intro_overlay) and tutorial_intro_overlay.visible):
		return
	var expected := String(TUTORIAL_STEPS[step_index]["event"])
	if action_name == "view_toggle" and expected == "move_run_view":
		movement_task_view_toggle_count += 1
	elif action_name == "sprint" and expected == "escape_hide":
		escape_sprinted = true
	elif action_name == "inventory_open" and expected == "inventory_flashlight":
		inventory_task_opened = true
		if not tutorial_flashlight_placed and (player.get("inventory") as PlayerInventory).has_item("flashlight") and String(player.get("arranging_inventory_item")).is_empty():
			player.call_deferred("_begin_inventory_arrangement", "flashlight")
	elif action_name == "inventory_close" and expected == "inventory_flashlight" and inventory_task_opened:
		inventory_task_closed = true
	elif action_name == "inventory_open" and expected == "snack_use" and tutorial_supply_picked_up:
		tutorial_snack_inventory_opened = true
	elif action_name == "hide_enter" and expected == "escape_hide" and escape_sprinted:
		hide_entered = true
	elif action_name == "inventory_placed:flashlight" and expected == "inventory_flashlight":
		tutorial_flashlight_placed = true
	elif action_name == "monster_contact" and expected == "san":
		san_contact_confirmed = true
		_advance()
	elif action_name == "snack_used" and expected == "snack_use" and tutorial_supply_picked_up:
		_advance()
	elif action_name == "map_open" and expected == "map":
		map_opened_for_task = true
	elif action_name == "map_close" and expected == "map" and map_opened_for_task:
		_advance()
	elif action_name == "save_completed" and expected == "save":
		_advance()

func _advance() -> void:
	if tutorial_transition_waiting:
		return
	if step_index < TUTORIAL_STEPS.size():
		var completed_title := String(TUTORIAL_STEPS[step_index]["title"])
		tutorial_step_completed.emit(step_index + 1, completed_title)
		if is_instance_valid(completion_audio):
			completion_audio.play()
	step_index += 1
	hide_entered = false
	escape_sprinted = false
	inventory_task_opened = false
	inventory_task_closed = false
	san_contact_confirmed = false
	map_opened_for_task = false
	monster_was_detecting_player = false
	tutorial_supply_picked_up = false
	tutorial_flashlight_placed = false
	if step_index >= TUTORIAL_STEPS.size():
		_show_step()
		return
	tutorial_transition_waiting = true
	tutorial_intro_overlay.visible = false
	step_panel.visible = false
	get_tree().paused = false
	if min_tutorial_step_interval > 0.0:
		await get_tree().create_timer(min_tutorial_step_interval, true).timeout
	if not is_inside_tree():
		return
	tutorial_transition_waiting = false
	_show_step()

func _update_monster_warning(event_name: String) -> void:
	if not is_instance_valid(monster_warning_panel):
		return
	var should_warn := false
	if event_name == "escape_hide" and monster_started and is_instance_valid(tutorial_monster):
		should_warn = player.global_position.distance_to(tutorial_monster.global_position) <= MONSTER_WARNING_DISTANCE
	monster_warning_panel.visible = should_warn
	monster_warning_active = should_warn

func _build_completion_audio() -> void:
	completion_audio = AudioStreamPlayer.new()
	completion_audio.name = "TaskCompleteSound"
	completion_audio.volume_db = -10.0
	var tone := AudioStreamWAV.new()
	tone.format = AudioStreamWAV.FORMAT_16_BITS
	tone.mix_rate = 22050
	tone.stereo = false
	var samples := PackedByteArray()
	var sample_count := 3308
	for index in range(sample_count):
		var time := float(index) / float(tone.mix_rate)
		var frequency := 660.0 if time < 0.075 else 880.0
		var envelope := minf(time / 0.012, 1.0) * clampf((0.15 - time) / 0.04, 0.0, 1.0)
		var value := int(sin(TAU * frequency * time) * envelope * 10000.0)
		var unsigned_value := value & 0xffff
		samples.append(unsigned_value & 0xff)
		samples.append((unsigned_value >> 8) & 0xff)
	tone.data = samples
	completion_audio.stream = tone
	add_child(completion_audio)

func _show_step() -> void:
	if step_index >= TUTORIAL_STEPS.size():
		get_tree().paused = false
		tutorial_intro_overlay.visible = false
		step_panel.visible = false
		tutorial_complete_panel.visible = true
		return
	var step: Dictionary = TUTORIAL_STEPS[step_index]
	var event_name := String(step["event"])
	if event_name == "move_run_view":
		movement_task_last_position = player.global_position
		movement_task_walk_distance = 0.0
		movement_task_sprint_distance = 0.0
		movement_task_view_toggle_count = 0
	if event_name == "crouch_exit":
		crouch_task_crossed_while_crouched = false
	if event_name == "inventory_flashlight":
		inventory_task_opened = false
		inventory_task_closed = false
	if event_name == "snack_use":
		tutorial_snack_inventory_opened = false
		tutorial_snack_initial_san = (get_node("/root/SANManager") as SanManager).current_san
	if event_name == "save":
		tutorial_save_panel_seen = false
	_set_tutorial_objective(event_name)
	step_title.text = String(step["title"])
	step_instruction.text = "完成一項就會打勾。"
	step_counter.text = "新手訓練  %02d / %02d" % [step_index + 1, TUTORIAL_STEPS.size()]
	_populate_task_checklist()
	_refresh_task_checklist()
	_update_navigation_hint()
	tutorial_intro_title.text = "新手訓練 %02d / %02d｜%s" % [step_index + 1, TUTORIAL_STEPS.size(), String(step["title"])]
	var instruction_text := String(step["instruction"])
	tutorial_intro_text.text = "情境說明\n%s" % instruction_text
	begin_step_button.visible = true
	skip_tutorial_button.visible = step_index == 0
	tutorial_intro_overlay.visible = true
	step_panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	if step["event"] == "san":
		san_contact_confirmed = false

func _refresh_task_checklist() -> void:
	if task_rows.is_empty():
		return
	if step_index >= TUTORIAL_STEPS.size():
		return
	var event_name := String(TUTORIAL_STEPS[step_index]["event"])
	var first_pending := -1
	for index in range(task_rows.size()):
		if not _checklist_item_complete(event_name, index):
			first_pending = index
			break
	for index in range(task_rows.size()):
		var row := task_rows[index]
		if _checklist_item_complete(event_name, index):
			row.text = "☑  " + String(TUTORIAL_STEPS[step_index]["checklist"][index])
			row.add_theme_color_override("font_color", Color("9fcea5"))
		elif index == first_pending:
			row.text = "◉  " + String(TUTORIAL_STEPS[step_index]["checklist"][index])
			row.add_theme_color_override("font_color", Color("f0d37c"))
		else:
			row.text = "□  " + String(TUTORIAL_STEPS[step_index]["checklist"][index])
			row.add_theme_color_override("font_color", Color("c7cbc3"))
		if index < task_key_hints.size():
			task_key_hints[index].text = String(TUTORIAL_STEPS[step_index]["keys"][index])

func _populate_task_checklist() -> void:
	if not is_instance_valid(task_list) or step_index >= TUTORIAL_STEPS.size():
		return
	for child in task_list.get_children():
		child.queue_free()
	task_rows.clear()
	task_key_hints.clear()
	for index in range(TUTORIAL_STEPS[step_index]["checklist"].size()):
		var row_container := HBoxContainer.new()
		row_container.name = "TutorialTaskRow_%02d" % (index + 1)
		row_container.custom_minimum_size = Vector2(0.0, 25.0)
		row_container.add_theme_constant_override("separation", 4)
		task_list.add_child(row_container)
		var row := Label.new()
		row.name = "TutorialTaskItem_%02d" % (index + 1)
		row.add_theme_font_size_override("font_size", 17)
		row.add_theme_color_override("font_color", Color("c7cbc3"))
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_container.add_child(row)
		task_rows.append(row)
		var key_hint := Label.new()
		key_hint.name = "TutorialTaskKeyHint_%02d" % (index + 1)
		key_hint.text = String(TUTORIAL_STEPS[step_index]["keys"][index])
		key_hint.custom_minimum_size = Vector2(100.0, 0.0)
		key_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		key_hint.add_theme_font_size_override("font_size", 13)
		key_hint.add_theme_color_override("font_color", Color("b7c9cb"))
		row_container.add_child(key_hint)
		task_key_hints.append(key_hint)

func _checklist_item_complete(event_name: String, index: int) -> bool:
	match event_name:
		"move_run_view":
			return [movement_task_walk_distance >= 0.45, movement_task_sprint_distance >= 0.45, movement_task_view_toggle_count >= 2][index]
		"crouch_exit":
			return crouch_task_crossed_while_crouched
		"inventory_flashlight":
			var inv := player.get("inventory") as PlayerInventory
			return inv.has_item("flashlight") if index == 0 else tutorial_flashlight_placed and not bool(player.get("inventory_open"))
		"key":
			var key_inv := player.get("inventory") as PlayerInventory
			return key_inv.has_item("staff_key") if index == 0 else key_inv.has_item("staff_key") and not bool(player.get("inventory_open"))
		"door":
			var door := world.get_node_or_null("StaffPassageDoor") as LockedDoor
			return player.global_position.distance_to(Vector3(-14.35, 0.0, 0.65)) <= 3.0 if index == 0 else door != null and door.is_open
		"approach_monster":
			return is_instance_valid(tutorial_monster) and player.global_position.distance_to(tutorial_monster.global_position) <= MONSTER_WARNING_DISTANCE
		"escape_hide":
			return escape_sprinted or hide_entered if index == 0 else monster_was_detecting_player and is_instance_valid(tutorial_monster) and not bool(tutorial_monster.call("_can_see_player")) and not bool(tutorial_monster.call("_can_hear_player"))
		"san":
			return san_contact_confirmed
		"snack_use":
			if index == 0:
				return tutorial_supply_picked_up
			if index == 1:
				return tutorial_snack_inventory_opened
			return tutorial_supply_picked_up and not bool(player.get("inventory_open")) and (get_node("/root/SANManager") as SanManager).current_san > tutorial_snack_initial_san
		"map":
			if index == 0:
				return (player.get("inventory") as PlayerInventory).has_item("paper_map")
			if index == 1:
				return map_opened_for_task
			return map_opened_for_task and not bool(player.get("map_open"))
		"save":
			if index == 0:
				return bool(player.get("is_in_safe_room"))
			if index == 1:
				return tutorial_save_panel_seen
			return String(get_node("/root/SaveSystem").get("last_error")) == "遊戲已儲存。"
	return false

func _set_tutorial_objective(event_name: String) -> void:
	var map_state := get_node_or_null("/root/WorldMap") as MapProgress
	if not is_instance_valid(map_state):
		return
	var target_name := ""
	var target_position := Vector3.ZERO
	var target_node: Node3D
	match event_name:
		"move_run_view", "crouch_exit":
			target_name = "櫃台出口"
			target_position = Vector3(COUNTER_EXIT_X, 0.0, COUNTER_EXIT_Z)
		"inventory_flashlight":
			target_name = "手電筒"
			target_node = world.get_node_or_null("FlashlightPickup") as Node3D
		"key":
			target_name = "員工鑰匙"
			target_node = world.get_node_or_null("StaffKeyPickup") as Node3D
		"door":
			target_name = "員工通道"
			target_node = world.get_node_or_null("StaffPassageDoor") as Node3D
		"approach_monster", "escape_hide", "san":
			target_name = "三色豆怪"
			target_node = tutorial_monster
		"snack_use":
			target_name = "SAN 補給"
			var closest_distance := INF
			for snack_id in ["chocolate_01", "cookie_01", "riceball_01", "energy_bar_01"]:
				var snack := world.get_node_or_null(snack_id) as Node3D
				if is_instance_valid(snack):
					var distance := player.global_position.distance_squared_to(snack.global_position)
					if distance < closest_distance:
						closest_distance = distance
						target_node = snack
		"map":
			target_name = "紙本地圖"
			target_node = world.get_node_or_null("PaperMapPickup") as Node3D
		"save":
			target_name = "安全室記錄設備"
			var front := Vector3(-15.4, 0.0, -10.2)
			var back := Vector3(15.2, 0.0, 9.6)
			target_position = front if player.global_position.distance_squared_to(front) < player.global_position.distance_squared_to(back) else back
	if is_instance_valid(target_node):
		target_position = target_node.global_position
	map_state.set_objective(target_name, target_position)

func _update_navigation_hint() -> void:
	if not is_instance_valid(navigation_hint) or not is_instance_valid(player):
		return
	var map_state := get_node_or_null("/root/WorldMap") as MapProgress
	if map_state == null or map_state.objective_name.is_empty():
		navigation_hint.text = "目的地：依任務文字前往指定物品或地點。"
		return
	var offset := map_state.objective_position - player.global_position
	var distance := Vector2(offset.x, offset.z).length()
	var bearing := rad_to_deg(atan2(offset.x, -offset.z))
	var directions := ["北", "東北", "東", "東南", "南", "西南", "西", "西北"]
	var direction_index := posmod(int(round(bearing / 45.0)), 8)
	navigation_hint.text = "目的地：%s　｜　%s方　%.0f 公尺\n地圖上的黃色標記就是目標。" % [map_state.objective_name, directions[direction_index], distance]

func _build_tutorial_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "TutorialHUD"
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	step_panel = PanelContainer.new()
	step_panel.name = "TutorialStep"
	step_panel.anchor_left = 0.02
	step_panel.anchor_top = 0.035
	step_panel.anchor_right = 0.37
	step_panel.anchor_bottom = 0.36
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.06, 0.055, 0.9)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(9.0)
	step_panel.add_theme_stylebox_override("panel", style)
	var layout := VBoxContainer.new()
	step_panel.add_child(layout)
	step_counter = Label.new()
	step_counter.add_theme_font_size_override("font_size", 13)
	step_counter.add_theme_color_override("font_color", Color("c4d4a9"))
	layout.add_child(step_counter)
	step_title = Label.new()
	step_title.text = "任務清單"
	step_title.add_theme_font_size_override("font_size", 18)
	layout.add_child(step_title)
	task_list = VBoxContainer.new()
	task_list.name = "TutorialTaskChecklist"
	task_list.custom_minimum_size = Vector2(0.0, 60.0)
	task_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	task_list.add_theme_constant_override("separation", 3)
	layout.add_child(task_list)
	task_rows.clear()
	task_key_hints.clear()
	step_instruction = Label.new()
	step_instruction.text = "同一任務的步驟會列在下方，完成後自動打勾。"
	step_instruction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	step_instruction.add_theme_font_size_override("font_size", 14)
	layout.add_child(step_instruction)
	navigation_hint = Label.new()
	navigation_hint.name = "NavigationHint"
	navigation_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	navigation_hint.add_theme_font_size_override("font_size", 13)
	navigation_hint.add_theme_color_override("font_color", Color("f1d78f"))
	layout.add_child(navigation_hint)
	var help_button := Button.new()
	help_button.name = "TutorialHelpButton"
	help_button.text = "操作說明"
	help_button.custom_minimum_size = Vector2(88.0, 30.0)
	help_button.add_theme_font_size_override("font_size", 13)
	help_button.pressed.connect(_toggle_help)
	layout.add_child(help_button)
	layer.add_child(step_panel)
	tutorial_intro_overlay = ColorRect.new()
	tutorial_intro_overlay.name = "TutorialInstructionOverlay"
	tutorial_intro_overlay.anchor_right = 1.0
	tutorial_intro_overlay.anchor_bottom = 1.0
	tutorial_intro_overlay.color = Color(0.012, 0.02, 0.023, 0.84)
	tutorial_intro_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(tutorial_intro_overlay)
	var intro_center := CenterContainer.new()
	intro_center.anchor_right = 1.0
	intro_center.anchor_bottom = 1.0
	tutorial_intro_overlay.add_child(intro_center)
	var intro_card := PanelContainer.new()
	intro_card.custom_minimum_size = Vector2(600.0, 350.0)
	var intro_style := StyleBoxFlat.new()
	intro_style.bg_color = Color(0.035, 0.06, 0.055, 0.98)
	intro_style.border_color = Color("c4d4a9")
	intro_style.set_border_width_all(2)
	intro_style.set_corner_radius_all(18)
	intro_style.set_content_margin_all(24.0)
	intro_card.add_theme_stylebox_override("panel", intro_style)
	var intro_layout := VBoxContainer.new()
	intro_layout.add_theme_constant_override("separation", 16)
	intro_card.add_child(intro_layout)
	tutorial_intro_title = Label.new()
	tutorial_intro_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tutorial_intro_title.add_theme_font_size_override("font_size", 25)
	tutorial_intro_title.add_theme_color_override("font_color", Color("e5edce"))
	intro_layout.add_child(tutorial_intro_title)
	tutorial_intro_text = Label.new()
	tutorial_intro_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tutorial_intro_text.custom_minimum_size = Vector2(500.0, 100.0)
	tutorial_intro_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tutorial_intro_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tutorial_intro_text.add_theme_font_size_override("font_size", 19)
	intro_layout.add_child(tutorial_intro_text)
	begin_step_button = Button.new()
	begin_step_button.name = "BeginTutorialStep"
	begin_step_button.text = "看完了，開始操作（Enter／點擊）"
	begin_step_button.custom_minimum_size = Vector2(0.0, 52.0)
	begin_step_button.add_theme_font_size_override("font_size", 18)
	begin_step_button.pressed.connect(_start_current_step)
	intro_layout.add_child(begin_step_button)
	skip_tutorial_button = Button.new()
	skip_tutorial_button.name = "SkipTutorialButton"
	skip_tutorial_button.text = "跳過教學，直接進入室外自由探索"
	skip_tutorial_button.custom_minimum_size = Vector2(0.0, 50.0)
	skip_tutorial_button.add_theme_font_size_override("font_size", 18)
	skip_tutorial_button.pressed.connect(_begin_free_exploration)
	intro_layout.add_child(skip_tutorial_button)
	intro_center.add_child(intro_card)
	tutorial_intro_overlay.gui_input.connect(_on_intro_overlay_input)
	monster_warning_panel = PanelContainer.new()
	monster_warning_panel.name = "MonsterApproachWarning"
	monster_warning_panel.anchor_left = 0.02
	monster_warning_panel.anchor_top = 0.62
	monster_warning_panel.anchor_right = 0.36
	monster_warning_panel.anchor_bottom = 0.74
	monster_warning_panel.visible = false
	monster_warning_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	monster_warning_panel.add_theme_stylebox_override("panel", _monster_warning_style())
	var monster_warning_label := Label.new()
	monster_warning_label.text = "⚠ 三色豆怪正在逼近！快跑並躲進置物櫃！"
	monster_warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	monster_warning_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	monster_warning_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	monster_warning_label.add_theme_font_size_override("font_size", 16)
	monster_warning_label.add_theme_color_override("font_color", Color("ffe9df"))
	monster_warning_panel.add_child(monster_warning_label)
	layer.add_child(monster_warning_panel)
	var controls_hint := Label.new()
	controls_hint.name = "CompactControlsHint"
	controls_hint.text = "WASD 移動　V 前後視野　E 互動　F 手電筒　Tab 背包　M 地圖"
	controls_hint.anchor_left = 0.25
	controls_hint.anchor_top = 0.925
	controls_hint.anchor_right = 0.75
	controls_hint.anchor_bottom = 0.975
	controls_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls_hint.add_theme_font_size_override("font_size", 15)
	controls_hint.add_theme_color_override("font_color", Color("f3f0e3"))
	controls_hint.add_theme_color_override("font_outline_color", Color("101715"))
	controls_hint.add_theme_constant_override("outline_size", 4)
	controls_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(controls_hint)

	help_backdrop = ColorRect.new()
	help_backdrop.name = "TutorialHelpBackdrop"
	help_backdrop.anchor_right = 1.0
	help_backdrop.anchor_bottom = 1.0
	help_backdrop.color = Color(0.015, 0.025, 0.03, 0.72)
	help_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	help_backdrop.visible = false
	help_backdrop.gui_input.connect(_on_help_backdrop_input)
	layer.add_child(help_backdrop)

	help_panel = PanelContainer.new()
	help_panel.name = "TutorialHelp"
	help_panel.anchor_left = 0.34
	help_panel.anchor_top = 0.28
	help_panel.anchor_right = 0.68
	help_panel.anchor_bottom = 0.72
	help_panel.visible = false
	var help_layout := VBoxContainer.new()
	help_panel.add_child(help_layout)
	var help_text := Label.new()
	help_text.text = "操作說明\n移動：WASD／方向鍵／左側搖桿\n切換前後方視野：V／觸控「前後視野 V」\n奔跑：Shift／奔跑按鈕（按住）\n蹲下：Ctrl／蹲下按鈕（按住）\n互動：E／互動按鈕\n背包：Tab　地圖：M　手電筒：F\n顯示／隱藏桌機觸控按鈕：T\n滑鼠游標可移出遊戲畫面\n關閉面板：Esc／觸控「關閉 Esc」"
	help_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help_text.add_theme_font_size_override("font_size", 19)
	help_layout.add_child(help_text)
	var help_close := Button.new()
	help_close.name = "CloseTutorialHelp"
	help_close.text = "點按這裡關閉操作說明"
	help_close.custom_minimum_size = Vector2(260.0, 54.0)
	help_close.add_theme_font_size_override("font_size", 19)
	help_close.pressed.connect(_toggle_help)
	help_layout.add_child(help_close)
	layer.add_child(help_panel)

	tutorial_complete_panel = CenterContainer.new()
	tutorial_complete_panel.name = "TutorialComplete"
	tutorial_complete_panel.anchor_right = 1.0
	tutorial_complete_panel.anchor_bottom = 1.0
	tutorial_complete_panel.visible = false
	var complete_card := PanelContainer.new()
	complete_card.custom_minimum_size = Vector2(560.0, 300.0)
	var complete_layout := VBoxContainer.new()
	complete_card.add_child(complete_layout)
	var complete_label := Label.new()
	complete_label.text = "新手訓練完成！\n接下來開始區域探索：先完成超市兩道生活問題，再依序前往其他區域。"
	complete_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	complete_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	complete_label.add_theme_font_size_override("font_size", 23)
	complete_layout.add_child(complete_label)
	var explore_button := Button.new()
	explore_button.text = "開始區域探索"
	explore_button.custom_minimum_size = Vector2(220.0, 58.0)
	explore_button.pressed.connect(_begin_free_exploration)
	complete_layout.add_child(explore_button)
	var skip_region_test_button := Button.new()
	skip_region_test_button.name = "TestSkipSupermarketRegion"
	skip_region_test_button.text = "測試用：跳過超市區域"
	skip_region_test_button.custom_minimum_size = Vector2(220.0, 48.0)
	skip_region_test_button.tooltip_text = "測試流程用：將超市區域視為已完成，再進入區域探索。"
	skip_region_test_button.pressed.connect(_skip_supermarket_region_for_test)
	complete_layout.add_child(skip_region_test_button)
	tutorial_complete_panel.add_child(complete_card)
	layer.add_child(tutorial_complete_panel)

func _start_current_step() -> void:
	if tutorial_transition_waiting or not is_instance_valid(tutorial_intro_overlay) or not tutorial_intro_overlay.visible:
		return
	tutorial_intro_overlay.visible = false
	step_panel.visible = true
	get_tree().paused = false
	if step_index < TUTORIAL_STEPS.size() and String(TUTORIAL_STEPS[step_index]["event"]) == "escape_hide" and not monster_started and is_instance_valid(tutorial_monster):
		monster_started = true
		tutorial_monster.call("activate_tutorial")
	elif step_index < TUTORIAL_STEPS.size() and String(TUTORIAL_STEPS[step_index]["event"]) == "san":
		# Demonstrate SAN loss directly so the student doesn't need to get hit again.
		player.set("contact_cooldown_left", 0.0)
		player.call("receive_monster_contact", 20)

func _on_intro_overlay_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_start_current_step()
		tutorial_intro_overlay.accept_event()

func _monster_warning_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.30, 0.035, 0.035, 0.94)
	style.border_color = Color("ff8b75")
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(8.0)
	return style

func _toggle_help() -> void:
	help_panel.visible = not help_panel.visible
	help_backdrop.visible = help_panel.visible

func _on_help_backdrop_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_toggle_help()
		help_backdrop.accept_event()
	elif event is InputEventScreenTouch and event.pressed:
		_toggle_help()
		help_backdrop.accept_event()

func _begin_free_exploration() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(tutorial_intro_overlay):
		tutorial_intro_overlay.visible = false
	if is_instance_valid(tutorial_complete_panel):
		tutorial_complete_panel.visible = false
	get_tree().change_scene_to_file("res://scenes/world/exploration_world.tscn")

func _skip_supermarket_region_for_test() -> void:
	var map_state := get_node_or_null("/root/WorldMap") as MapProgress
	if is_instance_valid(map_state):
		map_state.mark_region_completed("supermarket")
		map_state.set_objective("測試流程：離開超市，前往住宅區", Vector3(0.0, 0.0, 15.6))
	_begin_free_exploration()

