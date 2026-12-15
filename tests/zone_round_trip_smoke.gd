extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := load("res://scenes/world/exploration_world.tscn") as PackedScene
	if scene == null:
		_fail("探索世界場景無法載入")
		return
	var manager := scene.instantiate() as WorldZoneManager
	root.add_child(manager)
	if not await _wait_for_region(manager, "supermarket"):
		_fail("初始超市沒有載入")
		return
	var player := manager.get("player") as CharacterBody3D
	if not await _settle_on_ground(player):
		_fail("超市開場時玩家沒有穩定站在地板上")
		return
	if not await _cross(manager, player, "ZoneTransition_supermarket_to_outdoor", Vector3(0.0, 0.05, 13.6), Vector3(0.0, 0.0, 1.0), "outdoor"):
		_fail("超市出口沒有進入戶外街道")
		return
	if not _player_is_at_safe_entry(manager, player, Vector3(0.0, 0.05, 17.0)) or not await _settle_on_ground(player):
		_fail("離開超市後玩家沒有落在戶外地面上")
		return
	if not _has_ground_below(manager, player, Vector2(0.0, 17.0), "NeighborhoodGround"):
		_fail("超市出口與戶外街道銜接處缺少連續地面碰撞")
		return
	if not _ray_is_blocked(manager, Vector3(10.0, 2.5, 13.0), Vector3(10.0, 2.5, 14.5)):
		_fail("超市出口南側可繞過封牆進入未開放區域")
		return
	if not _ray_is_blocked(manager, Vector3(30.0, 2.5, 35.0), Vector3(23.8, 2.5, 35.0)):
		_fail("戶外東側邊界沒有封住未開放區域")
		return
	if not _has_ground_below(manager, player, Vector2(0.0, 13.8), "NeighborhoodGround"):
		_fail("超市與戶外交界的道路地板有縫")
		return
	for edge_x in [-23.0, -12.0, 0.0, 12.0, 23.0]:
		for seam_z in [13.2, 13.8, 14.2]:
			if not _has_ground_below(manager, player, Vector2(edge_x, seam_z), "NeighborhoodGround"):
				_fail("超市出口地面接縫抽查失敗：x=%.1f z=%.1f" % [edge_x, seam_z])
				return
	if _ray_is_blocked(manager, Vector3(0.0, 2.5, 13.0), Vector3(0.0, 2.5, 14.5)):
		_fail("超市正門中央出口被邊界牆封住")
		return
	if _ray_is_blocked(manager, Vector3(0.0, 2.5, 79.0), Vector3(0.0, 2.5, 77.0)):
		_fail("通往住宅區的道路中央被邊界牆封住")
		return
	if not await _cross(manager, player, "ZoneTransition_outdoor_to_residential", Vector3(0.0, 0.05, 78.0), Vector3(0.0, 0.0, 1.0), "residential"):
		_fail("戶外街道沒有進入住宅區")
		return
	if not _player_is_at_safe_entry(manager, player, Vector3(0.0, 0.05, 78.0)):
		_fail("進入住宅區後玩家沒有落在地面上")
		return
	if manager.get("shared_world_environment").environment != manager.get("afternoon_environment"):
		_fail("住宅區沒有切換成午後日光")
		return
	var residential: Node = (manager.get("loaded_regions") as Dictionary).get("residential")
	if residential.get_node_or_null("ZoneTransition_residential_to_outdoor") != null:
		_fail("住宅區北端錯誤連到無地面的戶外座標")
		return
	if residential.get_node_or_null("ResidentialNorthBoundaryBody") == null:
		_fail("住宅區北端未封閉，玩家可能離開地面")
		return
	var approach_sign := residential.get_node_or_null("SchoolApproachSign") as Label3D
	if approach_sign == null or not is_equal_approx(approach_sign.rotation.y, -PI * 0.5):
		_fail("住宅區內沒有朝向道路的學校入口招牌")
		return
	if _ray_is_blocked(manager, Vector3(4.5, 1.4, 88.0), Vector3(13.0, 1.4, 88.0)):
		_fail("住宅房屋或校門模型仍擋住通往學校入口的道路")
		return
	var north_edge_query := PhysicsRayQueryParameters3D.create(Vector3(0.0, 1.0, 119.0), Vector3(0.0, 1.0, 120.6))
	if manager.get_world_3d().direct_space_state.intersect_ray(north_edge_query).is_empty():
		_fail("住宅區北邊界缺少實體阻擋")
		return
	var road_query := PhysicsRayQueryParameters3D.create(Vector3(0.0, 1.0, 54.0), Vector3(0.0, 1.0, 57.0))
	if not manager.get_world_3d().direct_space_state.intersect_ray(road_query).is_empty():
		_fail("住宅區南端的道路出口仍被邊界牆封住")
		return
	if not await _cross(manager, player, "ZoneTransition_outdoor_to_residential", Vector3(0.0, 0.05, 60.0), Vector3(0.0, 0.0, -1.0), "outdoor"):
		_fail("住宅區無法沿南端道路返回戶外")
		return
	if not await _cross(manager, player, "ZoneTransition_supermarket_to_outdoor", Vector3(0.0, 0.05, 13.6), Vector3(0.0, 0.0, -1.0), "supermarket"):
		_fail("戶外街道沒有返回超市的入口")
		return
	if not _player_is_at_safe_entry(manager, player, Vector3(0.0, 0.05, 9.5)) or not await _settle_on_ground(player):
		_fail("返回超市後實際物理模擬仍使玩家下墜")
		return
	if not _has_ground_below(manager, player, Vector2(0.0, 9.5), "StoreFloor"):
		_fail("返回超市的落點下方沒有店內地板碰撞")
		return
	if manager.get("shared_world_environment").environment != manager.get("surface_environment"):
		_fail("返回超市後室內光照沒有恢復")
		return
	if not await _cross(manager, player, "ZoneTransition_supermarket_to_outdoor", Vector3(0.0, 0.05, 13.6), Vector3(0.0, 0.0, 1.0), "outdoor"):
		_fail("重返戶外街道失敗")
		return
	if not _player_is_at_safe_entry(manager, player, Vector3(0.0, 0.05, 17.0)) or not await _settle_on_ground(player) or not _has_ground_below(manager, player, Vector2(0.0, 17.0), "NeighborhoodGround"):
		_fail("再次離開超市時地面接縫或安全落點失效")
		return
	if manager.get("shared_world_environment").environment != manager.get("outdoor_environment"):
		_fail("超市外沒有切換成明亮早晨光線")
		return
	if not await _cross(manager, player, "ZoneTransition_outdoor_to_residential", Vector3(0.0, 0.05, 78.0), Vector3(0.0, 0.0, 1.0), "residential"):
		_fail("無法再次進入住宅區")
		return
	if not await _cross(manager, player, "ZoneTransition_residential_to_school", Vector3(14.0, 0.05, 88.0), Vector3.RIGHT, "school"):
		_fail("住宅區沒有通往學校的路線")
		return
	if Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(18.5, 88.0)) > 0.05 or player.global_position.y < -0.05 or player.global_position.y > 0.1 or player.velocity.length() > 0.01:
		_fail("進入學校後沒有停在校門內安全地面，或仍保留跨區速度")
		return
	var school_floor_query := PhysicsRayQueryParameters3D.create(Vector3(30.0, 3.0, 88.0), Vector3(30.0, -2.0, 88.0))
	school_floor_query.exclude = [player.get_rid()]
	var school_floor_hit: Dictionary = manager.get_world_3d().direct_space_state.intersect_ray(school_floor_query)
	if school_floor_hit.is_empty() or not String(school_floor_hit.collider.name).begins_with("SchoolGround"):
		_fail("校門內安全落點下方沒有學校地板碰撞體")
		return
	for _frame in range(12):
		await physics_frame
	if String(manager.get("current_region_id")) != "school" or Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(18.5, 88.0)) > 0.05 or player.global_position.y < -0.05 or player.global_position.y > 0.1:
		_fail("校門邊界重疊觸發器使區域反覆切換或把玩家推離安全地面")
		return
	for gate_side_point in [Vector3(13.0, 0.05, 81.8), Vector3(13.0, 0.05, 84.5), Vector3(16.5, 0.05, 83.2), Vector3(16.5, 0.05, 92.8), Vector3(13.0, 0.05, 95.5)]:
		player.global_position = gate_side_point
		player.velocity = Vector3.ZERO
		for _frame in range(18):
			await physics_frame
		if not player.is_on_floor() or player.global_position.y < -0.05 or player.global_position.y > 0.12:
			_fail("繞過校門柱時掉落：測試點=%s 實際位置=%s" % [gate_side_point, player.global_position])
			return
	player.global_position = Vector3(29.5, 0.05, 87.3)
	for _frame in range(3):
		await physics_frame
		await process_frame
	player.call("attempt_interaction")
	if not is_instance_valid(player.get("active_npc_dialogue")):
		_fail("靠近自然教室陳老師並互動時沒有開啟對話")
		return
	player.get("active_npc_dialogue").call("_close_panel")
	if not get_nodes_in_group("monsters").is_empty():
		_fail("進入學校表世界時仍有怪物生成並攻擊玩家")
		return
	if not await _cross(manager, player, "ZoneTransition_residential_to_school", Vector3(14.0, 0.05, 88.0), Vector3.LEFT, "residential"):
		_fail("學校無法沿原路返回住宅區")
		return
	var return_residential: Node = (manager.get("loaded_regions") as Dictionary).get("residential")
	if Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(4.5, 88.0)) > 0.05 or player.velocity.length() > 0.01 or not await _remain_grounded(player):
		_fail("返回住宅區後沒有停在穩定路面：pos=%s velocity=%s on_floor=%s" % [player.global_position, player.velocity, player.is_on_floor()])
		return
	if not _has_ground_below(manager, player, Vector2(4.5, 88.0), "ResidentialGroundBody"):
		_fail("返回住宅區的安全落點缺少地面碰撞")
		return
	if not _has_ground_below(manager, player, Vector2(16.0, 88.0), "SchoolTransitionSafetyGround"):
		_fail("學校與住宅區交界的持續安全地面沒有建立")
		return
	if not await _cross(manager, player, "ZoneTransition_outdoor_to_residential", Vector3(0.0, 0.05, 60.0), Vector3(0.0, 0.0, -1.0), "outdoor"):
		_fail("離開學校後無法從住宅區回到戶外")
		return
	if not await _cross(manager, player, "ZoneTransition_supermarket_to_outdoor", Vector3(0.0, 0.05, 13.6), Vector3(0.0, 0.0, -1.0), "supermarket"):
		_fail("由學校返回住宅區後仍無法回到超市")
		return
	if not _player_is_at_safe_entry(manager, player, Vector3(0.0, 0.05, 9.5)) or not await _settle_on_ground(player):
		_fail("返回超市後玩家未落在店內地面")
		return
	print("PASS: supermarket, morning street, afternoon residential, and school are connected in both directions")
	quit(0)

func _player_is_at_safe_entry(manager: WorldZoneManager, player: CharacterBody3D, expected: Vector3) -> bool:
	return Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(expected.x, expected.z)) <= 0.05 and player.global_position.y >= -0.05 and player.global_position.y <= 0.12 and player.velocity.length() <= 0.01

func _has_ground_below(manager: WorldZoneManager, player: CharacterBody3D, xz: Vector2, expected_body_name: String) -> bool:
	return _ground_name_at(manager, player, xz) == expected_body_name or (expected_body_name == "NeighborhoodGround" and _ground_name_at(manager, player, xz) == "NeighborhoodGroundSeam")

func _ground_name_at(manager: WorldZoneManager, player: CharacterBody3D, xz: Vector2) -> String:
	var query := PhysicsRayQueryParameters3D.create(Vector3(xz.x, 2.0, xz.y), Vector3(xz.x, -2.0, xz.y))
	query.exclude = [player.get_rid()]
	var hit: Dictionary = manager.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return ""
	var hit_name := String(hit.collider.name)
	return hit_name

func _ray_is_blocked(manager: WorldZoneManager, from_point: Vector3, to_point: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from_point, to_point)
	return not manager.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _settle_on_ground(player: CharacterBody3D) -> bool:
	for _frame in range(30):
		await physics_frame
	return player.is_on_floor() and player.global_position.y >= -0.05 and player.global_position.y <= 0.12

func _remain_grounded(player: CharacterBody3D) -> bool:
	for _frame in range(30):
		await physics_frame
	if not player.is_on_floor():
		return false
	var settled_y := player.global_position.y
	for _frame in range(30):
		await physics_frame
	return player.is_on_floor() and absf(player.global_position.y - settled_y) < 0.02 and absf(player.velocity.y) < 0.02

func _cross(manager: WorldZoneManager, player: CharacterBody3D, trigger_name: String, at: Vector3, velocity: Vector3, destination: String) -> bool:
	var region: Node = (manager.get("loaded_regions") as Dictionary).get(manager.get("current_region_id"))
	if region == null:
		return false
	var trigger := region.get_node_or_null(trigger_name) as Area3D
	if trigger == null:
		return false
	player.global_position = at
	player.velocity = velocity
	trigger.call("_on_body_entered", player)
	return await _wait_for_region(manager, destination)

func _wait_for_region(manager: WorldZoneManager, destination: String) -> bool:
	for _frame in range(900):
		await process_frame
		if String(manager.get("current_region_id")) == destination and not bool(manager.get("transition_in_progress")):
			return true
	return false

func _fail(message: String) -> void:
	push_error("FAIL: " + message)
	quit(1)
