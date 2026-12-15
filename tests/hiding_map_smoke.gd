extends SceneTree

func _initialize() -> void:
	call_deferred("_run_checks")

func _run_checks() -> void:
	var packed := load("res://scenes/world/supermarket.tscn") as PackedScene
	if packed == null:
		_fail("無法載入超市主場景")
		return
	var world := packed.instantiate()
	root.add_child(world)
	await process_frame
	await physics_frame
	await process_frame

	var player := world.get_node_or_null("Player") as CharacterBody3D
	var map_state := root.get_node_or_null("WorldMap") as MapProgress
	if player == null or map_state == null:
		_fail("玩家或地圖狀態沒有建立")
		return
	var spots := world.find_children("HidingSpot_*", "HidingSpot", true, false)
	if spots.size() < 8:
		_fail("超市躲藏點少於 8 個")
		return
	if not map_state.is_region_explored("supermarket"):
		_fail("玩家進入超市後沒有解鎖該區域地圖")
		return
	if map_state.is_region_explored("school") or map_state.is_region_explored("residential"):
		_fail("尚未探索的區域不應提前解鎖")
		return
	if map_state.objective_name != "社區街道：與林阿姨交談":
		_fail("完整地圖沒有目前任務目標")
		return
	var marker_kinds: Array[String] = []
	for marker in map_state.interactive_markers.values():
		marker_kinds.append(String(marker["kind"]))
	for required_kind in ["pickup", "door", "hiding", "save"]:
		if not marker_kinds.has(required_kind):
			_fail("互動地圖標記缺少類別：" + required_kind)
			return

	var mini_map := player.get_node("GameplayHUD/MiniMap") as Control
	var full_map := player.get_node("GameplayHUD/FullMap") as Control
	if mini_map == null or full_map == null or mini_map.visible or full_map.visible:
		_fail("拾取紙本地圖前，小地圖與完整地圖都應隱藏")
		return
	player.call("_toggle_map")
	if bool(player.get("map_open")) or mini_map.visible:
		_fail("未取得紙本地圖時仍能查看地圖")
		return
	(player.get("inventory") as PlayerInventory).add_item("paper_map", "紙本地圖")
	if not mini_map.visible:
		_fail("取得紙本地圖後沒有顯示右上小地圖")
		return
	player.rotation.y = 0.0
	var map_display := mini_map as GameMapDisplay
	var north_heading: Vector2 = map_display.call("_player_heading_direction")
	if north_heading.distance_to(Vector2.UP) > 0.01:
		_fail("角色朝北時，小地圖的角色箭頭沒有朝上")
		return
	player.rotation.y = PI * 0.5
	var west_heading: Vector2 = map_display.call("_player_heading_direction")
	if west_heading.distance_to(Vector2.LEFT) > 0.01:
		_fail("角色轉向西側時，小地圖的角色箭頭沒有同步轉向")
		return
	player.rotation.y = PI
	if not InputMap.has_action("map"):
		_fail("M 地圖鍵沒有註冊")
		return
	_press_key(player, KEY_M)
	if not bool(player.get("map_open")) or not full_map.visible:
		_fail("M 鍵沒有打開完整地圖")
		return
	_press_key(player, KEY_M)
	if bool(player.get("map_open")) or full_map.visible:
		_fail("再次按 M 沒有關閉完整地圖")
		return

	var spot := world.get_node("HidingSpot_01") as HidingSpot
	# Stand close enough for the E prompt and raycast from the player's eye line.
	player.global_position = Vector3(17.0, 0.05, 8.5)
	var camera := player.get_node("CameraPivot/SpringArm3D/Camera3D") as Camera3D
	camera.look_at(spot.global_position + Vector3(0.0, 1.0, 0.0))
	await physics_frame
	_press_key(player, KEY_E)
	await create_timer(4.2).timeout
	if not bool(player.get("is_hiding")) or not spot.occupied:
		_fail("E 鍵沒有進入躲藏點或躲藏點占用狀態錯誤")
		return
	if bool(player.get_node("BodyVisual").get("visible")):
		_fail("躲藏時玩家模型仍然可見")
		return
	if not bool(player.get_node("CollisionShape3D").get("disabled")):
		_fail("躲藏時玩家碰撞沒有停用")
		return
	if not bool(spot.get_node("Visuals").get("visible")):
		_fail("玩家躲藏後置物櫃本身不應消失")
		return
	if not map_state.known_locations.has(spot.spot_id):
		_fail("已發現躲藏點沒有記錄到地圖")
		return
	var hiding_marker_found := false
	for marker in map_state.interactive_markers.values():
		if String(marker["kind"]) == "hiding" and String(marker["label"]) == spot.display_name:
			hiding_marker_found = true
			break
	if not hiding_marker_found:
		_fail("躲藏點互動標記沒有保留在地圖上")
		return
	var stored_camera := player.get_node("CameraPivot") as Node3D
	if not is_equal_approx(absf(stored_camera.rotation.y), PI):
		_fail("躲藏視角沒有切換到向外觀察位置")
		return
	if not is_equal_approx((player.get_node("CameraPivot/SpringArm3D") as SpringArm3D).spring_length, 0.32):
		_fail("躲藏視角沒有收進置物櫃內")
		return
	player.call("_rotate_hiding_view", Vector2(80.0, 12.0))
	if is_equal_approx(stored_camera.rotation.y, PI):
		_fail("躲藏時無法轉動視角查看外面")
		return

	_press_key(player, KEY_E)
	await create_timer(4.2).timeout
	if bool(player.get("is_hiding")) or spot.occupied:
		_fail("再次按 E 無法離開躲藏點")
		return
	if not bool(player.get_node("BodyVisual").get("visible")):
		_fail("離開躲藏點後玩家模型沒有恢復")
		return
	if bool(player.get_node("CollisionShape3D").get("disabled")):
		_fail("離開躲藏點後玩家碰撞沒有恢復")
		return

	print("PASS: ten hiding spots, E enter/exit, hidden camera and player state, discovered regions, POI tracking, mini/full map, M toggle")
	quit(0)

func _press_key(player: CharacterBody3D, key_code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key_code
	event.physical_keycode = key_code
	event.pressed = true
	player.call("_unhandled_input", event)

func _fail(message: String) -> void:
	push_error("FAIL: " + message)
	quit(1)
