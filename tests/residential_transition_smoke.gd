extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var manager_scene := load("res://scenes/world/exploration_world.tscn") as PackedScene
	if manager_scene == null:
		_fail("探索世界場景無法載入")
		return
	var manager: Node = manager_scene.instantiate()
	root.add_child(manager)
	var player: Node
	for _frame in range(900):
		await process_frame
		if String(manager.get("current_region_id")) == "supermarket":
			player = manager.get("player")
			break
	if player == null:
		_fail("探索世界未完成超市初始載入")
		return
	manager.call("request_zone_transition", "residential")
	for _frame in range(900):
		await process_frame
		if String(manager.get("current_region_id")) == "residential" and not bool(manager.get("transition_in_progress")):
			break
	if String(manager.get("current_region_id")) != "residential":
		_fail("住宅區無法透過區域管理器載入")
		return
	var regions: Dictionary = manager.get("loaded_regions")
	var region: Node = regions.get("residential")
	if manager.get("shared_world_environment").environment != manager.get("afternoon_environment"):
		_fail("住宅區沒有使用午後日照環境")
		return
	var resident: Node = region.get_node_or_null("ResidentialNPC_Lin")
	if resident == null:
		_fail("住宅區載入後找不到居民")
		return
	player.call("open_npc_dialogue", resident)
	var dialogue: Node = player.get("active_npc_dialogue")
	if dialogue == null:
		_fail("住宅區 NPC 無法開啟對話")
		return
	dialogue.call("_request_help")
	await process_frame
	var lesson: Node = manager.get("active_otherworld")
	if lesson == null or lesson.name != "ResidentialOtherworldLesson":
		_fail("居民求助沒有進入差不變裡世界")
		return
	lesson.call("begin_practice")
	lesson.call("submit_answer", 4)
	if lesson.get("phase") != "complete":
		_fail("居民求助流程未能完成裡世界練習")
		return
	lesson.emit_signal("return_requested", true)
	await process_frame
	await process_frame
	if manager.get("active_otherworld") != null or String(manager.get("current_region_id")) != "residential":
		_fail("裡世界結束後未返回住宅區表世界")
		return
	if not is_instance_valid(player.get("active_npc_dialogue")):
		_fail("通過練習後未重新開啟居民原題")
		return
	print("PASS: async residential region load, resident help, difference lesson, surface return, and original question reopen")
	manager.queue_free()
	await process_frame
	quit(0)

func _fail(message: String) -> void:
	push_error("FAIL: " + message)
	quit(1)
