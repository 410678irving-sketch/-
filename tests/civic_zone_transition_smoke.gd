extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var world_scene := load("res://scenes/world/exploration_world.tscn") as PackedScene
	var manager := world_scene.instantiate() as WorldZoneManager
	root.add_child(manager)
	if not await _wait_for_region(manager, "supermarket"):
		_fail("管理器開場超市沒有載入")
		return
	manager.call("_load_region", "school")
	if not await _wait_for_region(manager, "school"):
		_fail("學校區域沒有載入")
		return
	var player := manager.get("player") as CharacterBody3D
	if not await _cross(manager, player, "ZoneTransition_school_to_community_center", Vector3(71.5, 0.05, 88.0), Vector3.RIGHT, "community_center"):
		_fail("從學校往東沒有進入活動中心")
		return
	if Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(77.5, 88.0)) > 0.1 or not await _grounded(manager, player):
		_fail("進入活動中心後落點不在連續地面上")
		return
	var map_state := root.get_node("WorldMap") as MapProgress
	var community := (manager.get("loaded_regions") as Dictionary).get("community_center") as Node3D
	var gate := community.get_node("CentralShelterGate/CentralGateCollision") as CollisionShape3D
	if gate == null or gate.disabled:
		_fail("四區任務未完成前中央大門應保持關閉")
		return
	if not await _cross(manager, player, "ZoneTransition_school_to_community_center", Vector3(73.5, 0.05, 88.0), Vector3.LEFT, "school"):
		_fail("活動中心無法沿原路返回學校")
		return
	if not await _cross(manager, player, "ZoneTransition_school_to_community_center", Vector3(71.5, 0.05, 88.0), Vector3.RIGHT, "community_center"):
		_fail("再次進入活動中心失敗")
		return
	for region_id in ["supermarket", "residential", "school", "community_center"]:
		map_state.mark_region_completed(region_id)
	if not gate.disabled:
		_fail("四區任務完成後中央大門碰撞沒有解除")
		return
	if not await _cross(manager, player, "ZoneTransition_community_center_to_central_shelter", Vector3(104.0, 0.05, 120.4), Vector3(0.0, 0.0, 1.0), "central_shelter"):
		_fail("沿道路正向行走無法進入中央避難所")
		return
	if Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(104.0, 124.0)) > 0.1 or not await _grounded(manager, player):
		_fail("進入中央避難所後落點或地面接縫不安全")
		return
	if not await _cross(manager, player, "ZoneTransition_community_center_to_central_shelter", Vector3(104.0, 0.05, 120.4), Vector3(0.0, 0.0, -1.0), "community_center"):
		_fail("中央避難所無法返回社區道路")
		return
	print("PASS: school/community/central transitions, locked-then-open central gate, and continuous safe landing floors")
	quit(0)

func _grounded(manager: WorldZoneManager, player: CharacterBody3D) -> bool:
	for _frame in range(18):
		await physics_frame
	return player.is_on_floor() and player.global_position.y >= -0.05 and player.global_position.y <= 0.12

func _cross(manager: WorldZoneManager, player: CharacterBody3D, trigger_name: String, at: Vector3, velocity: Vector3, destination: String) -> bool:
	var region: Node3D = (manager.get("loaded_regions") as Dictionary).get(manager.get("current_region_id"))
	var trigger := region.get_node_or_null(trigger_name) as Area3D if region != null else null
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
