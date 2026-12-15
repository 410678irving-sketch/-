extends SceneTree

func _initialize() -> void:
	call_deferred("_run_checks")

func _run_checks() -> void:
	var packed := load("res://scenes/world/supermarket.tscn") as PackedScene
	var world := packed.instantiate() as Node3D
	root.add_child(world)
	await process_frame
	await physics_frame
	var player := world.get_node("Player") as CharacterBody3D
	var npc := world.get_node("SupermarketEmployeeNPC") as Node
	if world.get_node_or_null("ThreeBeanMonster") != null:
		_fail("自由探索表世界仍生成了怪物")
		return
	if npc == null or player == null:
		_fail("超市員工或玩家沒有建立")
		return
	var options: PackedStringArray = npc.get("answer_options")
	if options.size() != 4 or int(npc.get("correct_answer_index")) != 1 or not String(npc.get("question")).contains("移到 A 架"):
		_fail("和不變生活問題或選項設定錯誤")
		return
	var transition_events: Array[Array] = []
	var completed_tasks: Array[String] = []
	player.otherworld_transition_requested.connect(func(region: String, problem: String) -> void:
		transition_events.append([region, problem]))
	player.gameplay_action.connect(func(action_name: String) -> void:
		if action_name.begins_with("npc_task_completed:"):
			completed_tasks.append(action_name)
	)
	npc.call("interact", player)
	await process_frame
	var panel := player.get("active_npc_dialogue") as Control
	if panel == null or not bool(player.get("is_solving_puzzle")):
		_fail("E 互動沒有開啟 NPC 對話並暫停玩家控制")
		return
	panel.call("_show_question")
	panel.call("_submit_answer", 0)
	if transition_events.size() != 1 or transition_events[0] != ["supermarket", "sum_invariant_reallocation"]:
		_fail("答錯沒有觸發超市裡世界教學事件")
		return
	panel.call("_request_help")
	if transition_events.size() != 2:
		_fail("選擇我還不會沒有觸發裡世界教學事件")
		return
	panel.call("_submit_answer", 1)
	if not bool(npc.get("completed")) or completed_tasks.size() != 1:
		_fail("答對後沒有完成 NPC 任務")
		return
	panel.call("_close_panel")
	await process_frame
	if bool(player.get("is_solving_puzzle")) or player.get("active_npc_dialogue") != null:
		_fail("關閉對話後玩家狀態沒有恢復")
		return
	print("PASS: free-roam NPC dialogue, sum-invariant answers, task completion and otherworld trigger; no surface-world monster")
	quit(0)

func _fail(message: String) -> void:
	push_error("FAIL: " + message)
	quit(1)
