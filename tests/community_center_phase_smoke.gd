extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := load("res://scenes/world/community_center.tscn") as PackedScene
	var player_scene := load("res://scenes/player/player.tscn") as PackedScene
	if scene == null or player_scene == null:
		_fail("活動中心或玩家場景無法載入")
		return
	var region := scene.instantiate()
	root.add_child(region)
	var player := player_scene.instantiate() as CharacterBody3D
	root.add_child(player)
	player.global_position = Vector3(110.0, 0.05, 88.0)
	for _frame in range(3):
		await physics_frame
		await process_frame
	var clerk := region.get_node_or_null("StationeryWarehouse/CommunityCenterClerk")
	if clerk == null:
		clerk = region.find_child("CommunityCenterClerk", true, false)
	if clerk == null or clerk.get("problem_id") != "quotient_invariant_stationery":
		_fail("活動中心文具倉庫管理員或商不變生活題沒有建立")
		return
	if clerk.find_child("InteractionShape", false, false) == null:
		_fail("文具倉庫管理員缺少可互動碰撞範圍")
		return
	var choices: PackedStringArray = clerk.get("answer_options")
	if choices[int(clerk.get("correct_answer_index"))] != "72 支":
		_fail("活動中心生活題答案不正確")
		return
	if get_nodes_in_group("safe_rooms").size() < 2:
		_fail("活動中心應有至少兩間安全室")
		return
	if region.find_children("CommunityHidingSpot_*", "Node3D", true, false).size() < 8:
		_fail("活動中心躲藏點少於八個")
		return
	var gate := region.get_node_or_null("CentralShelterGate/CentralGateCollision") as CollisionShape3D
	if gate == null or gate.disabled:
		_fail("四區任務未完成前，中央避難所入口沒有封鎖")
		return
	var lesson_scene := load("res://scenes/world/community_otherworld.tscn") as PackedScene
	var lesson := lesson_scene.instantiate()
	lesson.call("configure", player, clerk)
	root.add_child(lesson)
	await process_frame
	var cockroach := lesson.get_node_or_null("CommunityOtherworldCockroach")
	if cockroach == null or cockroach.is_visible_in_tree() or cockroach.is_physics_processing():
		_fail("蟑螂怪必須在商不變教學完成前維持待命")
		return
	lesson.call("double_both_counts")
	if int(lesson.get("package_count")) != 6 or int(lesson.get("refill_count")) != 72:
		_fail("商不變探索按鈕沒有同步調整箱數與總支數")
		return
	lesson.call("begin_practice")
	lesson.call("submit_answer", 36)
	if lesson.get("phase") != "complete":
		_fail("活動中心商不變生活題練習答案未通過")
		return
	lesson.call("start_escape")
	await process_frame
	if not cockroach.is_visible_in_tree() or not cockroach.is_physics_processing():
		_fail("蟑螂怪沒有在逃跑教學階段才啟動")
		return
	lesson.call("return_to_surface")
	print("PASS: community center, quotient-invariant stationery task, safe rooms, hiding spots, locked central gate, and dormant-to-active cockroach lesson")
	quit(0)

func _fail(message: String) -> void:
	push_error("FAIL: " + message)
	quit(1)
