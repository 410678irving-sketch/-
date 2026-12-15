extends SceneTree

func _initialize() -> void:
	call_deferred("_run_checks")

func _run_checks() -> void:
	var packed := load("res://scenes/world/supermarket.tscn") as PackedScene
	if packed == null:
		_fail("無法載入超市主場景")
		return
	var world := packed.instantiate()
	world.set("tutorial_mode", true)
	root.add_child(world)
	await process_frame
	await physics_frame
	await process_frame

	var player := world.get_node_or_null("Player") as CharacterBody3D
	var san_manager := root.get_node_or_null("SANManager") as SanManager
	var patrol_monster := world.get_node_or_null("ThreeBeanMonster") as MonsterAI
	if player == null or san_manager == null or patrol_monster == null:
		_fail("玩家、SAN 管理器或測試怪物沒有建立")
		return
	patrol_monster.activate_tutorial()
	if san_manager.current_san != 100 or san_manager.get_state_name() != "正常":
		_fail("初始 SAN 應為 100 且顯示正常")
		return
	if patrol_monster.current_state != MonsterAI.State.PATROL:
		_fail("怪物初始狀態不是巡邏")
		return
	if not patrol_monster.has_method("_get_chase_speed") or not is_equal_approx(patrol_monster.call("_get_chase_speed"), player.get("walk_speed") * 0.9):
		_fail("怪物追逐速度不是學生行走速度的 0.9 倍")
		return
	var monster_visuals := patrol_monster.get_node_or_null("FoodCreatureVisuals")
	if monster_visuals == null or monster_visuals.get_child_count() < 55:
		_fail("三色豆怪物缺少細節化造型")
		return
	for detail_name in ["CornKernel_00_00", "PeaDimpleLeft", "CarrotTaper", "EyeWhiteLeft", "VineArm"]:
		if monster_visuals.find_child(detail_name, true, false) == null:
			_fail("怪物缺少造型細節：" + detail_name)
			return

	for _frame in range(60):
		await physics_frame
	if patrol_monster.current_state != MonsterAI.State.PATROL or san_manager.current_san != 100:
		_fail("遊戲開場怪物追逐玩家，或 SAN 隨時間下降")
		return

	player.receive_monster_contact(20)
	player.receive_monster_contact(20)
	if san_manager.current_san != 80:
		_fail("怪物碰觸傷害未依冷卻限制為 20 點")
		return
	await create_timer(SanManager.CONTACT_COOLDOWN + 0.1).timeout
	if san_manager.current_san != 80:
		_fail("SAN 在沒有碰觸時隨時間下降")
		return
	player.receive_monster_contact(20)
	if san_manager.current_san != 60 or san_manager.get_state_name() != "輕度恐慌":
		_fail("冷卻結束後 SAN 或狀態沒有正確更新")
		return
	var san_label := player.get_node("GameplayHUD/SANStatus") as Label
	if san_label == null or not san_label.text.contains("輕度恐慌"):
		_fail("SAN HUD 沒有顯示理智值狀態")
		return
	if (player.get_node("GameplayHUD/SANVisualEffect") as ColorRect).color.a <= 0.0:
		_fail("低 SAN 狀態沒有畫面效果")
		return

	san_manager.reset_san(100)
	await create_timer(SanManager.CONTACT_COOLDOWN + 0.1).timeout
	var contact_monster := load("res://scenes/monsters/three_bean_monster.tscn").instantiate() as MonsterAI
	contact_monster.name = "ContactAndStateTestMonster"
	contact_monster.position = Vector3(12.0, 0.05, 0.0)
	contact_monster.patrol_points = [Vector3(12.0, 0.0, 0.0), Vector3(12.0, 0.0, 2.0)]
	contact_monster.alert_duration = 0.0
	contact_monster.search_duration = 0.4
	contact_monster.detection_range = 8.0
	world.add_child(contact_monster)
	player.global_position = Vector3(12.0, 0.05, 0.8)
	for _frame in range(12):
		await physics_frame
	if san_manager.current_san != 80:
		_fail("怪物實際碰觸玩家時沒有降低 SAN")
		return
	if float(player.get("contact_cooldown_left")) <= 0.0 or bool(contact_monster.call("_can_see_player")):
		_fail("碰觸後 3 秒無敵期間，怪物仍能偵測玩家")
		return
	if contact_monster.current_state == MonsterAI.State.CHASE:
		_fail("無敵期間怪物仍然追逐玩家")
		return
	player.set("contact_cooldown_left", 0.0)
	contact_monster.call("_change_state", MonsterAI.State.ALERT)
	await physics_frame
	if contact_monster.current_state != MonsterAI.State.CHASE:
		_fail("警戒後沒有進入追逐狀態：%s，計時 %.2f" % [contact_monster.state_name, contact_monster.state_timer])
		return
	player.set("is_hiding", true)
	await physics_frame
	await physics_frame
	await physics_frame
	if contact_monster.current_state != MonsterAI.State.SEARCH:
		_fail("失去被躲藏玩家視線後沒有轉為搜尋")
		return
	await create_timer(0.55).timeout
	if contact_monster.current_state != MonsterAI.State.RETURN and contact_monster.current_state != MonsterAI.State.PATROL:
		_fail("搜尋超時後沒有返回巡邏路線")
		return
	player.set("is_hiding", false)
	contact_monster.queue_free()
	player.global_position = Vector3(0.0, 0.05, 11.0)
	await physics_frame
	await physics_frame

	san_manager.apply_damage(80)
	var revival_before := int(root.get_node("SaveSystem").get("revival_count"))
	await create_timer(2.0).timeout
	if san_manager.current_san < 70 or bool(player.get("san_collapsed")):
		_fail("SAN 歸零後沒有返回 checkpoint 並恢復至 70")
		return
	var collapse_panel := player.get_node("GameplayHUD/SANCollapsePanel") as Control
	if collapse_panel == null or collapse_panel.visible:
		_fail("復活後崩潰訊息仍然顯示")
		return
	if int(root.get_node("SaveSystem").get("revival_count")) != revival_before + 1:
		_fail("SAN 歸零後沒有增加復活次數")
		return

	print("PASS: patrol/alert/chase/search/return AI, touch-only SAN loss, cooldown, HUD effects, checkpoint revival")
	quit(0)

func _fail(message: String) -> void:
	push_error("FAIL: " + message)
	quit(1)




