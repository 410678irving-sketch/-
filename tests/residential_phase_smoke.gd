extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := load("res://scenes/world/residential.tscn") as PackedScene
	if scene == null:
		_fail("住宅區場景無法載入")
		return
	var region := scene.instantiate()
	region.set("managed_zone", true)
	root.add_child(region)
	var player_scene := load("res://scenes/player/player.tscn") as PackedScene
	var player := player_scene.instantiate() as CharacterBody3D
	root.add_child(player)
	player.global_position = Vector3(0.0, 0.05, 80.0)
	for _frame in range(3):
		await physics_frame
		await process_frame
	if region.get_node_or_null("ResidentialRoad") == null or region.get_node_or_null("ResidentialDistrictSign") == null:
		_fail("住宅街道路或區域標示沒有建立")
		return
	if region.get_node_or_null("Sidewalk") is StaticBody3D or region.get_node_or_null("Curb") is StaticBody3D:
		_fail("住宅街人行道或路緣仍會阻擋玩家")
		return
	if region.find_children("ResidentialZebraCrossingStripe_*", "MeshInstance3D", true, false).size() < 30:
		_fail("住宅街缺少斑馬線標線")
		return
	if region.find_children("SchoolGateApproachCrosswalkStripe_*", "MeshInstance3D", true, false).size() < 10:
		_fail("學校入口方向缺少通往校門的行人穿越線")
		return
	var resident: Node = region.get_node_or_null("ResidentialNPC_Lin")
	var dentist: Node = region.get_node_or_null("DentalMonster")
	if resident == null or dentist != null:
		_fail("住宅區居民缺失，或違反表世界不出現怪物的設定")
		return
	var answer_options: PackedStringArray = resident.get("answer_options")
	var correct_answer_index: int = resident.get("correct_answer_index")
	if resident.get("region_id") != "residential" or resident.get("problem_id") != "difference_invariant_ages" or answer_options[correct_answer_index] != "4 歲":
		_fail("居民差不變年齡問題的答案或裡世界識別錯誤")
		return
	if region.get_tree().get_nodes_in_group("safe_rooms").size() < 2:
		_fail("住宅區安全室少於兩間")
		return
	var hiding_spots_found := 0
	for index in range(1, 4):
		if region.get_node_or_null("ResidentialHidingSpot_%02d" % index) != null:
			hiding_spots_found += 1
	if hiding_spots_found < 3:
		_fail("住宅區躲藏點少於三個")
		return
	var lesson_scene := load("res://scenes/world/residential_otherworld.tscn") as PackedScene
	var lesson: Node = lesson_scene.instantiate()
	lesson.call("configure", player, resident)
	root.add_child(lesson)
	await process_frame
	dentist = lesson.get_node_or_null("ResidentialOtherworldDentist")
	if dentist == null or dentist.is_physics_processing() or dentist.get_node_or_null("DentalCreatureVisuals") == null:
		_fail("牙醫怪應只在住宅裡世界出現並待命，且具備模型")
		return
	var sound_detection_range: float = dentist.get("sound_detection_range")
	if sound_detection_range < 12.0:
		_fail("牙醫怪缺少聲音偵測")
		return
	player.global_position = Vector3(1.0, 0.05, 6.5)
	player.velocity = Vector3(0.0, 0.0, 2.0)
	if not bool(dentist.call("_can_hear_player")):
		_fail("牙醫怪沒有偵測到範圍內的腳步聲")
		return
	if int(lesson.get("a_value")) - int(lesson.get("b_value")) != 4:
		_fail("裡世界練習開始差值不正確")
		return
	lesson.call("increase_both")
	if int(lesson.get("a_value")) - int(lesson.get("b_value")) != 4 or int(lesson.get("a_value")) != 14 or int(lesson.get("b_value")) != 10:
		_fail("同步增加數值後差沒有保持不變")
		return
	lesson.call("decrease_both")
	lesson.call("begin_practice")
	lesson.call("submit_answer", 6)
	if lesson.get("phase") != "practice":
		_fail("答錯後練習不能重試")
		return
	lesson.call("submit_answer", 4)
	if lesson.get("phase") != "complete":
		_fail("差不變基礎練習答案未通過")
		return
	var map_state: Node = root.get_node("WorldMap")
	map_state.call("mark_region_completed", "supermarket")
	if bool(map_state.call("is_central_shelter_unlocked")):
		_fail("四區任務未完成前就提前開放中央避難所")
		return
	for region_id in ["residential", "school", "community_center"]:
		map_state.call("mark_region_completed", region_id)
	if not bool(map_state.call("is_central_shelter_unlocked")):
		_fail("四區任務完成後中央避難所仍未開放")
		return
	print("PASS: residential district, difference-invariant NPC, dental appearance/sound sensing, 2 safe rooms, hiding spots, and retryable otherworld lesson")
	quit(0)

func _fail(message: String) -> void:
	push_error("FAIL: " + message)
	quit(1)
