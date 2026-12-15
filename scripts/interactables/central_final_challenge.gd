extends GameInteractable
class_name CentralFinalChallenge

const STATION_SCRIPT := preload("res://scripts/interactables/final_test_station.gd")
const PICKUP_SCENE := preload("res://scenes/items/inventory_pickup.tscn")
const MONSTERS := [
	preload("res://scenes/monsters/three_bean_monster.tscn"),
	preload("res://scenes/monsters/dental_monster.tscn"),
	preload("res://scenes/monsters/spider_monster.tscn"),
	preload("res://scenes/monsters/cockroach_monster.tscn")
]
const STATIONS := [
	{"region": "supermarket", "position": Vector3(-6, 0, 1)},
	{"region": "supermarket", "position": Vector3(16, 0, -8)},
	{"region": "residential", "position": Vector3(3, 0, 82)},
	{"region": "residential", "position": Vector3(-3, 0, 101)},
	{"region": "school", "position": Vector3(23, 0, 90)},
	{"region": "school", "position": Vector3(29, 0, 115)},
	{"region": "community_center", "position": Vector3(115, 0, 88.5)},
	{"region": "community_center", "position": Vector3(121, 0, 96)}
]
const SPAWNS := {
	"supermarket": [Vector3(-10, 0.05, 7), Vector3(10, 0.05, 8), Vector3(-8, 0.05, -10), Vector3(9, 0.05, -12)],
	"outdoor": [Vector3(-2, 0.05, 24), Vector3(2, 0.05, 35), Vector3(-2, 0.05, 47), Vector3(2, 0.05, 56)],
	"residential": [Vector3(-2, 0.05, 70), Vector3(2, 0.05, 80), Vector3(-2, 0.05, 100), Vector3(2, 0.05, 113)],
	"school": [Vector3(20, 0.05, 88), Vector3(28, 0.05, 100), Vector3(49, 0.05, 88), Vector3(64, 0.05, 88)],
	"community_center": [Vector3(82, 0.05, 88), Vector3(95, 0.05, 88), Vector3(104, 0.05, 100), Vector3(104, 0.05, 112)],
	"central_shelter": [Vector3(79, 0.05, 132), Vector3(130, 0.05, 135), Vector3(78, 0.05, 158), Vector3(129, 0.05, 170)]
}
const SUPPLIES := {
	"supermarket": [Vector3(-10, 0.08, 9), Vector3(10, 0.08, 9)],
	"outdoor": [Vector3(-2, 0.08, 28), Vector3(2, 0.08, 52)],
	"residential": [Vector3(2, 0.08, 74), Vector3(-2, 0.08, 109)],
	"school": [Vector3(22, 0.08, 88), Vector3(59, 0.08, 88)],
	"community_center": [Vector3(90, 0.08, 88), Vector3(104, 0.08, 109)],
	"central_shelter": [Vector3(88, 0.08, 129), Vector3(120, 0.08, 130)]
}
const REGION_NAMES := {"supermarket": "超市", "outdoor": "社區街道", "residential": "住宅區", "school": "學校", "community_center": "畫室", "central_shelter": "中央"}
const QUESTIONS := [
	["A 架有 28 本、B 架有 16 本。重新分放後 A 架有 19 本，B 架有幾本？", "25"],
	["兩籃共有的蘋果原本分別是 24 顆和 18 顆。調整後第二籃有 27 顆，第一籃有幾顆？", "15"],
	["哥哥 17 歲、妹妹 11 歲。某年妹妹 15 歲，年齡差不變，哥哥幾歲？", "21"],
	["姊姊 20 歲、弟弟 13 歲。某年姊姊 26 歲，年齡差不變，弟弟幾歲？", "19"],
	["花圃原長 9 公尺、寬 8 公尺。長改為 12 公尺，面積不變，寬幾公尺？", "6"],
	["場地原長 15 公尺、寬 8 公尺。寬改為 6 公尺，面積不變，長幾公尺？", "20"],
	["8 盒同款筆芯共 56 支。每盒支數相同，91 支可以裝幾盒？", "13"],
	["5 疊同款紙共重 20 磅。每疊重量相同，8 疊共重幾磅？", "32"]
]
var stage := "idle"
var order: Array = []
var completed_count := 0
var monster_target := 4
var spawned_count := 0
var arena: Node3D
var arena_region := ""
var station: Area3D
var panel_layer: CanvasLayer
var entry: LineEdit
var feedback: Label
var active_actor: Node
var finishing := false
var upload_status_label: Label
var retry_upload_button: Button
var telemetry: Node

func _ready() -> void:
	super._ready()
	add_to_group("central_final_controller")
	telemetry = get_node_or_null("/root/GameTelemetry")
	if is_instance_valid(telemetry):
		telemetry.connect("upload_status_changed", _on_upload_status_changed)
	interaction_range = 2.3
	var system := get_node_or_null("/root/SaveSystem") as GameSaveSystem
	if is_instance_valid(system) and bool(system.completed_puzzles.get("central_final_challenge", false)):
		stage = "complete"

func set_region_available(available: bool) -> void:
	visible = available
	collision_layer = 4 if available else 0
	var map_state := get_node_or_null("/root/WorldMap") as MapProgress
	if available:
		if not is_in_group("game_interactables"):
			add_to_group("game_interactables")
		if is_instance_valid(map_state):
			map_state.register_interactive_marker(map_marker_id, get_map_marker_label(), global_position, get_map_marker_kind())
	else:
		if is_in_group("game_interactables"):
			remove_from_group("game_interactables")
		if is_instance_valid(map_state):
			map_state.unregister_interactive_marker(map_marker_id)

func is_run_active() -> bool:
	return stage == "search" or stage == "return"

func get_interaction_prompt(_actor: Node) -> String:
	match stage:
		"idle": return "E 啟動中央大逃殺"
		"return": return "E 提交測驗紀錄"
		"complete": return "E 查看通關結果"
		_: return "測驗進行中"

func get_map_marker_label() -> String:
	return "中央提交終端"

func get_map_marker_kind() -> String:
	return "npc"

func interact(actor: Node) -> void:
	if finishing:
		return
	match stage:
		"idle": _start(actor)
		"return": _finish(actor)
		"complete": _show_results(actor)
		"search":
			if actor.has_method("show_notice"):
				actor.call("show_notice", "請依地圖前往測驗點，完成後再回此終端提交。")

func _start(actor: Node) -> void:
	var map_state := get_node_or_null("/root/WorldMap") as MapProgress
	if not is_instance_valid(map_state) or not map_state.is_central_shelter_unlocked():
		if actor.has_method("show_notice"):
			actor.call("show_notice", "請先完成四區生活問題。")
		return
	order = range(QUESTIONS.size())
	order.shuffle()
	# Keep both questions of each type while avoiding the original category order.
	if order == range(QUESTIONS.size()):
		order.reverse()
	completed_count = 0
	monster_target = 4
	stage = "search"
	_set_world(true)
	on_final_region_changed(_current_region())
	if actor.has_method("show_notice"):
		actor.call("show_notice", "中央空間已轉入裡世界。依光點完成八道測驗，再回終端提交。")

func _set_world(enabled: bool) -> void:
	var manager := get_tree().get_first_node_in_group("world_zone_manager")
	if is_instance_valid(manager) and manager.has_method("set_central_final_world"):
		manager.call("set_central_final_world", enabled)

func _current_region() -> String:
	var manager := get_tree().get_first_node_in_group("world_zone_manager")
	return String(manager.get("current_region_id")) if is_instance_valid(manager) else ""

func get_final_target_region() -> String:
	if stage == "search" and completed_count < order.size():
		return String(STATIONS[int(order[completed_count])]["region"])
	return "central_shelter"

func on_final_region_changed(region_id: String) -> void:
	if not is_run_active():
		return
	if arena_region != region_id or not is_instance_valid(arena):
		_clear_arena()
		_build_arena(region_id)
	_place_station()

func _clear_arena() -> void:
	_clear_station()
	if is_instance_valid(arena):
		arena.visible = false
		arena.process_mode = Node.PROCESS_MODE_DISABLED
		arena.queue_free()
	arena = null
	arena_region = ""
	spawned_count = 0

func _build_arena(region_id: String) -> void:
	if is_instance_valid(arena):
		return
	if not SPAWNS.has(region_id):
		return
	arena_region = region_id
	arena = Node3D.new()
	arena.name = "FinalOtherworldObjects"
	arena.top_level = true
	add_child(arena)
	arena.global_position = Vector3.ZERO
	spawned_count = 0
	var supply_positions: Array = SUPPLIES[region_id]
	for i in range(supply_positions.size()):
		var pickup := PICKUP_SCENE.instantiate() as InventoryPickup
		pickup.name = "FinalSupply_%d" % i
		pickup.pickup_id = "final_supply_%s_%d" % [region_id, i]
		pickup.item_id = "cookie"
		pickup.item_name = "餅乾"
		pickup.item_color = Color("bb8754")
		pickup.snack_san_restore = 20
		pickup.position = supply_positions[i]
		arena.add_child(pickup)
	_spawn_batch(4)

func _process(_delta: float) -> void:
	if is_run_active() and is_instance_valid(arena) and spawned_count < monster_target:
		_spawn_batch(2)

func _input(event: InputEvent) -> void:
	if is_instance_valid(panel_layer) and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_close_station()
		get_viewport().set_input_as_handled()

func refresh_final_objective() -> void:
	if stage == "search":
		_set_objective("前往測驗點 %d／8" % (completed_count + 1), STATIONS[completed_count])
	elif stage == "return":
		_set_objective("八題完成，返回中央終端提交", global_position)

func _spawn_batch(limit: int) -> void:
	if not is_instance_valid(arena):
		return
	for _i in range(mini(limit, monster_target - spawned_count)):
		var index := spawned_count
		var spawns: Array = SPAWNS[arena_region]
		var at: Vector3 = spawns[index % spawns.size()]
		var offset := float((index / spawns.size()) % 4) * 0.7
		at += Vector3(offset, 0.0, offset)
		var monster := MONSTERS[index % MONSTERS.size()].instantiate() as MonsterAI
		monster.name = "FinalMonster_%d" % index
		monster.start_dormant = false
		monster.full_3d_movement = false
		monster.patrol_points = [at, at + Vector3(2, 0, 0), at + Vector3(2, 0, 2), at + Vector3(0, 0, 2)]
		monster.position = at
		monster.scale = Vector3.ONE * 2.0
		arena.add_child(monster)
		monster.add_otherworld_presence()
		# These species normally wait for an ambush trigger in their home region.
		if monster.has_method("activate_ambush"):
			monster.call("activate_ambush")
			monster.full_3d_movement = false
			monster.position.y = 0.8
		elif monster.has_method("activate_warehouse_hunt"):
			monster.call("activate_warehouse_hunt")
		spawned_count += 1

func _clear_station() -> void:
	if is_instance_valid(station):
		station.remove_from_group("game_interactables")
		station.visible = false
		station.queue_free()
	station = null

func _place_station() -> void:
	_clear_station()
	if stage == "search" and completed_count < STATIONS.size():
		var destination: Dictionary = STATIONS[int(order[completed_count])]
		var region_id := String(destination["region"])
		var at: Vector3 = destination["position"]
		_set_objective("前往%s測驗點 %d／8" % [REGION_NAMES[region_id], completed_count + 1], at)
		if region_id != _current_region() or not is_instance_valid(arena):
			return
		station = STATION_SCRIPT.new()
		station.name = "FinalTestStation"
		station.set("controller", self)
		station.position = at
		arena.add_child(station)
	elif stage == "return":
		_set_objective("八題完成，返回中央終端提交", global_position)

func _set_objective(label: String, at: Vector3) -> void:
	var map_state := get_node_or_null("/root/WorldMap") as MapProgress
	if is_instance_valid(map_state):
		map_state.set_objective(label, at)

func open_station(actor: Node) -> void:
	if stage != "search" or is_instance_valid(panel_layer):
		return
	active_actor = actor
	actor.set("is_solving_puzzle", true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	panel_layer = CanvasLayer.new()
	panel_layer.layer = 35
	add_child(panel_layer)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.025, 0.035, 0.88)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel_layer.add_child(shade)
	var card := PanelContainer.new()
	card.anchor_left = 0.20
	card.anchor_right = 0.80
	card.anchor_top = 0.22
	card.anchor_bottom = 0.78
	panel_layer.add_child(card)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 14)
	card.add_child(layout)
	var title := Label.new()
	title.text = "中央逃殺｜純測驗 %d／8" % (completed_count + 1)
	title.add_theme_font_size_override("font_size", 26)
	layout.add_child(title)
	var prompt := Label.new()
	prompt.text = String(QUESTIONS[int(order[completed_count])][0])
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt.add_theme_font_size_override("font_size", 22)
	layout.add_child(prompt)
	entry = LineEdit.new()
	entry.placeholder_text = "輸入整數答案"
	entry.max_length = 8
	layout.add_child(entry)
	var submit := Button.new()
	submit.text = "送出答案"
	submit.pressed.connect(_submit)
	layout.add_child(submit)
	entry.text_submitted.connect(func(_value: String): _submit())
	feedback = Label.new()
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(feedback)
	var close := Button.new()
	close.text = "離開測驗"
	close.pressed.connect(_close_station)
	layout.add_child(close)
	entry.grab_focus()

func _submit() -> void:
	if not is_instance_valid(entry) or stage != "search":
		return
	var value := entry.text.strip_edges()
	if value.is_empty():
		return
	if value != String(QUESTIONS[int(order[completed_count])][1]):
		monster_target += ceili(float(monster_target) * 0.5)
		feedback.text = "答錯。遊蕩怪物增加 50%%，目前共 %d 隻。請重新作答。" % monster_target
		entry.clear()
		entry.grab_focus()
		return
	completed_count += 1
	if completed_count == QUESTIONS.size():
		stage = "return"
	_close_station()
	_place_station()
	if is_instance_valid(active_actor) and active_actor.has_method("show_notice"):
		active_actor.call("show_notice", "八題已完成，請返回中央終端提交。" if stage == "return" else "測驗完成，下一個光點已顯示。")

func _close_station() -> void:
	if is_instance_valid(panel_layer):
		panel_layer.queue_free()
	panel_layer = null
	entry = null
	if is_instance_valid(active_actor):
		active_actor.set("is_solving_puzzle", false)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _finish(actor: Node) -> void:
	if finishing:
		return
	finishing = true
	actor.set("is_solving_puzzle", true)
	stage = "complete"
	_set_world(false)
	_clear_arena()
	var session := get_node_or_null("/root/GameSession") as GameSessionState
	if is_instance_valid(session):
		session.has_world_key = true
		session.finish_run()
	var system := get_node_or_null("/root/SaveSystem") as GameSaveSystem
	if is_instance_valid(system):
		system.completed_puzzles["central_final_challenge"] = true
	if is_instance_valid(session) and is_instance_valid(system) and is_instance_valid(telemetry):
		telemetry.call("queue_completed_run", session, system)
	var inv := actor.get("inventory") as PlayerInventory
	if is_instance_valid(inv):
		inv.add_item("world_key", "解鎖世界的鑰匙")
	_set_objective("中央挑戰完成｜已取得解鎖世界的鑰匙", global_position)
	# A short reveal marks the return of the surface world.
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	var flash := ColorRect.new()
	flash.color = Color(0.03, 0.04, 0.055, 0.0)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(flash)
	var caption := Label.new()
	caption.text = "封鎖解除\n解鎖世界的鑰匙已取得"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caption.offset_top = 110.0
	caption.modulate.a = 0.0
	caption.add_theme_font_size_override("font_size", 34)
	layer.add_child(caption)
	var key := _make_key_emblem()
	key.position = get_viewport().get_visible_rect().size * 0.5 - Vector2(0, 65)
	key.scale = Vector2.ONE * 0.3
	key.rotation = -0.7
	layer.add_child(key)
	var tween := create_tween()
	tween.tween_property(flash, "color:a", 0.94, 0.9)
	tween.parallel().tween_property(caption, "modulate:a", 1.0, 0.9)
	tween.parallel().tween_property(key, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(key, "rotation", 0.0, 0.9)
	tween.tween_interval(1.6)
	tween.tween_property(flash, "color:a", 0.0, 0.7)
	tween.parallel().tween_property(caption, "modulate:a", 0.0, 0.7)
	tween.parallel().tween_property(key, "modulate:a", 0.0, 0.7)
	tween.tween_callback(func():
		layer.queue_free()
		finishing = false
		if is_instance_valid(actor):
			_show_results(actor)
	)

func _make_key_emblem() -> Node2D:
	var key := Node2D.new()
	var gold := Color("f3d586")
	var ring := Line2D.new()
	ring.width = 7.0
	ring.default_color = gold
	for i in range(33):
		var angle := TAU * float(i) / 32.0
		ring.add_point(Vector2(cos(angle), sin(angle)) * 22.0 + Vector2(-29, 0))
	key.add_child(ring)
	var shaft := Line2D.new()
	shaft.width = 8.0
	shaft.default_color = gold
	shaft.points = PackedVector2Array([Vector2(-7, 0), Vector2(46, 0), Vector2(46, 17)])
	key.add_child(shaft)
	var teeth := Line2D.new()
	teeth.width = 7.0
	teeth.default_color = gold
	teeth.points = PackedVector2Array([Vector2(25, 0), Vector2(25, 13)])
	key.add_child(teeth)
	return key

func _show_results(actor: Node) -> void:
	if is_instance_valid(panel_layer):
		panel_layer.queue_free()
	panel_layer = CanvasLayer.new()
	panel_layer.layer = 35
	add_child(panel_layer)
	actor.set("is_solving_puzzle", true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	active_actor = actor
	var card := PanelContainer.new()
	card.anchor_left = 0.25
	card.anchor_right = 0.75
	card.anchor_top = 0.24
	card.anchor_bottom = 0.76
	panel_layer.add_child(card)
	var layout := VBoxContainer.new()
	card.add_child(layout)
	var session := get_node_or_null("/root/GameSession") as GameSessionState
	var system := get_node_or_null("/root/SaveSystem") as GameSaveSystem
	var label := Label.new()
	label.text = "通關紀錄\n遊戲時長：%s\n復活次數：%d\n使用下修次數：%d\n獲得：解鎖世界的鑰匙" % [session.get_formatted_duration() if session else "--:--:--", system.revival_count if system else 0, session.scaffold_uses if session else 0]
	label.add_theme_font_size_override("font_size", 24)
	layout.add_child(label)
	var run_id := session.ensure_run_id() if is_instance_valid(session) else ""
	upload_status_label = Label.new()
	upload_status_label.text = "上傳狀態：缺少玩家代碼"
	if is_instance_valid(session) and not session.player_code.is_empty():
		upload_status_label.text = "上傳狀態：" + String(telemetry.call("get_status", run_id)) if is_instance_valid(telemetry) else "上傳狀態：服務未啟用"
	layout.add_child(upload_status_label)
	retry_upload_button = Button.new()
	retry_upload_button.text = "重試上傳"
	retry_upload_button.visible = (is_instance_valid(telemetry) and bool(telemetry.call("can_retry", run_id)))
	retry_upload_button.pressed.connect(func():
		if is_instance_valid(telemetry):
			telemetry.call("retry_now")
	)
	layout.add_child(retry_upload_button)
	var close := Button.new()
	close.text = "關閉紀錄"
	close.pressed.connect(_close_station)
	layout.add_child(close)

func get_run_state() -> Dictionary:
	return {"stage": stage, "order": order.duplicate(), "completed_count": completed_count, "monster_target": monster_target}

func restore_run_state(data: Dictionary) -> void:
	_close_station()
	_clear_arena()
	stage = String(data.get("stage", "idle"))
	order = (data.get("order", []) as Array).duplicate()
	completed_count = clampi(int(data.get("completed_count", 0)), 0, QUESTIONS.size())
	monster_target = maxi(4, int(data.get("monster_target", 4)))
	if is_run_active() and order.size() == QUESTIONS.size():
		_set_world(true)
		on_final_region_changed(_current_region())
	elif is_run_active():
		stage = "idle"
	else:
		_set_world(false)


func _on_upload_status_changed(id: String, status: String) -> void:
	var session := get_node_or_null("/root/GameSession") as GameSessionState
	if not is_instance_valid(session) or session.run_id != id:
		return
	if is_instance_valid(upload_status_label):
		upload_status_label.text = "上傳狀態：" + status
	if is_instance_valid(retry_upload_button):
		retry_upload_button.visible = (is_instance_valid(telemetry) and bool(telemetry.call("can_retry", id)))
