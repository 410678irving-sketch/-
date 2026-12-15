extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var region_scene := load("res://scenes/world/school.tscn") as PackedScene
	var lesson_scene := load("res://scenes/world/school_otherworld.tscn") as PackedScene
	var player_scene := load("res://scenes/player/player.tscn") as PackedScene
	if region_scene == null or lesson_scene == null or player_scene == null:
		_fail("學校、裡世界或玩家場景無法載入")
		return
	var region := region_scene.instantiate()
	root.add_child(region)
	var player := player_scene.instantiate() as CharacterBody3D
	root.add_child(player)
	player.global_position = Vector3(16, 0.05, 88)
	for _frame in range(3):
		await physics_frame
		await process_frame
	var teacher: Node = region.get_node_or_null("SchoolNPC_TeacherChen")
	if teacher == null or teacher.get("region_id") != "school" or teacher.get("problem_id") != "product_invariant_area":
		_fail("陳老師 NPC 或積不變問題識別設定錯誤")
		return
	var options: PackedStringArray = teacher.get("answer_options")
	if options[teacher.get("correct_answer_index")] != "24 平方公尺":
		_fail("學校生活題答案不是 24 平方公尺")
		return
	if region.get_tree().get_nodes_in_group("safe_rooms").size() < 2:
		_fail("學校區需要至少兩間安全室")
		return
	if region.get_node_or_null("CampusNaturalTree_00/NaturalTreeTrunk") == null or region.get_node_or_null("CampusNaturalTree_00/LeafCanopy_00") == null:
		_fail("校園自然樹木的樹幹或葉片模型沒有建立")
		return
	for landmark in ["EcologyPondWater", "PlaygroundSurface", "SchoolFrontWallWest", "SchoolMainGateSign", "KitchenLabel", "PairedRollingBins_01"]:
		if region.find_child(landmark, true, false) == null:
			_fail("校園缺少地標：" + landmark)
			return
	var gate_sign := region.get_node("SchoolMainGateSign") as Label3D
	if not is_equal_approx(gate_sign.rotation.y, -PI * 0.5):
		_fail("校門招牌沒有朝向西側連接道路")
		return
	if region.get_node_or_null("SchoolGateStudents/UniformStudent_01/LongHairCap") == null or region.get_node_or_null("SchoolGateStudents/UniformStudent_02/UniformJacket") == null:
		_fail("校門附近缺少穿主角同款校服的學生 NPC")
		return
	if region.get_node_or_null("SchoolGateStudents/FloatingAmbientText") == null:
		_fail("校門學生沒有設定間歇出現的空中聊天文字")
		return
	var waste_cart: Node3D = region.get_node("PairedRollingBins_01")
	var wheel_count := 0
	for wheel in waste_cart.get_children():
		if wheel is MeshInstance3D and String(wheel.name).begins_with("RollingBinWheel_"):
			wheel_count += 1
			if absf((wheel as Node3D).rotation.z) < 1.4:
				_fail("子母車輪子沒有轉到正確的輪軸方向")
				return
	if wheel_count != 4:
		_fail("子母車應有四個露出的車輪，實際找到 %d 個；子節點：%s" % [wheel_count, str(waste_cart.get_children().map(func(child: Node) -> String: return child.name))])
		return
	var chat_groups := ["SchoolAmbientChat_Pond", "SchoolAmbientChat_Courtyard", "SchoolAmbientChat_Playground"]
	for group_name in chat_groups:
		var group: Node = region.get_node_or_null(group_name)
		var floating_text := group.find_child("FloatingAmbientText", true, false) as Label3D if group != null else null
		if group == null or floating_text == null:
			_fail("非互動學生群組缺少空中聊天文字：" + group_name)
			return
		if floating_text.visible or float(group.get("interval_min")) < 8.0:
			_fail("學生閒聊文字應間歇出現，不應一直顯示：" + group_name)
			return
		if group.find_child("Area3D", true, false) != null or group.is_in_group("interactables"):
			_fail("閒聊學生不應可互動：" + group_name)
			return
	var entrance_query := PhysicsRayQueryParameters3D.create(Vector3(54.0, 1.0, 86.0), Vector3(54.0, 1.0, 90.0))
	var entrance_hit: Dictionary = region.get_world_3d().direct_space_state.intersect_ray(entrance_query)
	if not entrance_hit.is_empty():
		_fail("校舍正門入口被碰撞牆封住")
		return
	var gate_query := PhysicsRayQueryParameters3D.create(Vector3(13.0, 1.0, 88.0), Vector3(15.2, 1.0, 88.0))
	if not region.get_world_3d().direct_space_state.intersect_ray(gate_query).is_empty():
		_fail("校門入口沒有保持可通行")
		return
	var lesson := lesson_scene.instantiate()
	lesson.call("configure", player, teacher)
	root.add_child(lesson)
	await process_frame
	var spider: Node = lesson.get_node_or_null("SchoolOtherworldSpider")
	if spider == null or not spider.get("full_3d_movement") or spider.is_physics_processing():
		_fail("蜘蛛怪應在裡世界待命，且支援完整 3D 移動")
		return
	lesson.call("increase_length_halve_width")
	if int(lesson.get("length_value")) != 12 or int(lesson.get("width_value")) != 2 or int(lesson.get("length_value")) * int(lesson.get("width_value")) != 24:
		_fail("長加倍、寬減半時面積沒有保持 24")
		return
	lesson.call("halve_length_double_width")
	lesson.call("begin_practice")
	lesson.call("submit_answer", 25)
	if lesson.get("phase") != "practice":
		_fail("答錯練習沒有允許重試")
		return
	lesson.call("submit_answer", 20)
	if lesson.get("phase") != "complete":
		_fail("積不變練習正確答案未通過")
		return
	lesson.call("start_escape")
	await process_frame
	if not spider.is_physics_processing() or bool(player.get("is_solving_puzzle")):
		_fail("數學結束後逃離階段沒有啟動蜘蛛或解除玩家凍結")
		return
	lesson.call("return_to_surface")
	print("PASS: school campus landmarks, real open gate and doorway, two safe rooms, teacher puzzle, timed ambient chats, natural trees, and dormant-to-active otherworld spider lesson")
	quit(0)

func _fail(message: String) -> void:
	push_error("FAIL: " + message)
	quit(1)
