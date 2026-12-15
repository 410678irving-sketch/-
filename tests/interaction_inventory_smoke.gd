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
	current_scene = world
	await process_frame
	await physics_frame
	await process_frame

	var player := world.get_node_or_null("Player") as CharacterBody3D
	if player == null:
		_fail("超市中沒有玩家")
		return
	var inventory := player.get("inventory") as PlayerInventory
	var camera := player.get_node("CameraPivot/SpringArm3D/Camera3D") as Camera3D
	if inventory == null:
		_fail("玩家沒有背包")
		return
	if not InputMap.has_action("interact") or not InputMap.has_action("inventory"):
		_fail("E 互動或 Tab 背包輸入未註冊")
		return

	_press_key(player, KEY_TAB)
	if not bool(player.get("inventory_open")):
		_fail("Tab 背包介面無法開啟")
		return
	_press_key(player, KEY_TAB)

	var door := world.get_node_or_null("StaffPassageDoor") as LockedDoor
	if door == null:
		_fail("超市缺少員工通道門")
		return
	player.global_position = Vector3(-15.5, 0.05, 0.65)
	camera.look_at(door.global_position + Vector3(0.0, 1.8, 0.0))
	await physics_frame
	_press_key(player, KEY_E)
	await process_frame
	if door.is_open or inventory.has_item("staff_key"):
		_fail("沒有鑰匙時員工門不應開啟")
		return

	var flashlight_pickup := world.get_node_or_null("FlashlightPickup") as InventoryPickup
	if flashlight_pickup == null:
		_fail("超市缺少手電筒拾取物")
		return
	player.global_position = Vector3(-1.0, 0.05, 10.0)
	camera.look_at(flashlight_pickup.global_position)
	await physics_frame
	_press_key(player, KEY_E)
	await process_frame
	if not inventory.has_item("flashlight") or not bool(player.get("has_flashlight")):
		_fail("E 射線沒有拾取手電筒")
		return
	if bool(player.get("inventory_open")):
		player.call("_toggle_inventory")
	var flashlight_slot: Vector2i = inventory.item_positions.get("flashlight", Vector2i(-1, -1))
	_press_key(player, KEY_F)
	var flashlight := player.get_node("CameraPivot/SpringArm3D/Camera3D/Flashlight") as SpotLight3D
	if not flashlight.visible:
		_fail("取得手電筒後無法開啟光源")
		return
	if inventory.has_item("flashlight"):
		_fail("手電筒取出使用後仍留在背包")
		return
	if inventory.get_used_cell_count() != 0:
		_fail("取出使用的手電筒仍占用背包格")
		return
	if not inventory.add_item("cookie", "餅乾") or inventory.item_positions.get("cookie") != flashlight_slot:
		_fail("取出手電筒後原本空出的格位不能放新物品")
		return
	_press_key(player, KEY_F)
	if flashlight.visible or not inventory.has_item("flashlight"):
		_fail("關閉手電筒後沒有收回背包")
		return
	if inventory.is_item_withdrawn("flashlight") or inventory.item_positions.get("flashlight", Vector2i(-1, -1)) != Vector2i(1, 0):
		_fail("原位被新物品占用時，手電筒沒有放到旁邊空格")
		return
	if not inventory.add_item("future_tool", "未來工具"):
		_fail("取回手電筒後沒有空格收納其他物品")
		return
	var future_tool_slot: Vector2i = inventory.item_positions["future_tool"]
	if not inventory.take_out_item("future_tool"):
		_fail("通用物品無法從背包取出使用")
		return
	if inventory.has_item("future_tool") or not inventory.put_away_item("future_tool") or not inventory.has_item("future_tool") or inventory.item_positions.get("future_tool") != future_tool_slot:
		_fail("通用物品無法收回背包")
		return
	player.call("_toggle_inventory")
	var grid_view: Control = player.get("inventory_grid_view")
	grid_view.set("selected_item_id", "cookie")
	(player.get("inventory_discard_button") as Button).emit_signal("pressed")
	if inventory.has_item("cookie"):
		_fail("背包丟棄按鈕沒有移除選取物品")
		return
	var dropped_cookie: InventoryPickup
	for child in world.get_children():
		if child is InventoryPickup and String(child.get("item_id")) == "cookie":
			dropped_cookie = child as InventoryPickup
	if dropped_cookie == null:
		_fail("丟棄物品後沒有在玩家前方生成可拾取物")
		return
	player.call("_toggle_inventory")

	var key_pickup := world.get_node_or_null("StaffKeyPickup") as InventoryPickup
	if key_pickup == null:
		_fail("超市缺少員工鑰匙")
		return
	player.global_position = Vector3(-11.2, 0.05, 3.0)
	camera.look_at(key_pickup.global_position)
	await physics_frame
	_press_key(player, KEY_E)
	await process_frame
	if not inventory.has_item("staff_key"):
		_fail("E 射線沒有拾取員工鑰匙")
		return
	if bool(player.get("inventory_open")):
		player.call("_toggle_inventory")

	player.global_position = Vector3(-15.5, 0.05, 0.65)
	camera.look_at(door.global_position + Vector3(0.0, 1.8, 0.0))
	await physics_frame
	_press_key(player, KEY_E)
	await create_timer(4.2).timeout
	if not door.is_open:
		_fail("持有員工鑰匙時 E 射線仍無法開門")
		return
	if inventory.has_item("staff_key"):
		_fail("員工鑰匙解鎖使用後仍留在背包")
		return
	if not door.is_unlocked:
		_fail("員工鑰匙使用後門沒有記錄為已解鎖")
		return
	_press_key(player, KEY_F)
	var save_system := root.get_node("SaveSystem") as GameSaveSystem
	var snapshot := save_system.call("_build_snapshot", player) as Dictionary
	var saved_counts: Dictionary = snapshot.get("inventory", {}).get("item_counts", {})
	var saved_world: Dictionary = snapshot.get("world", {})
	if int(saved_counts.get("flashlight", 0)) != 1 or not bool(saved_world.get("staff_door_unlocked", false)):
		_fail("存檔未保留取出中的手電筒或門鎖解鎖狀態")
		return
	if saved_counts.has("staff_key"):
		_fail("存檔中仍殘留已用過的鑰匙")
		return
	_press_key(player, KEY_F)
	if bool(door.get_node("DoorHinge/DoorBody/CollisionShape3D").get("disabled")) or absf(rad_to_deg(door.get_node("DoorHinge").rotation.y) + 88.0) > 3.0:
		_fail("開門動畫沒有讓門扇旋開並保留門體碰撞")
		return
	player.global_position = Vector3(-12.5, 0.05, 0.65)
	camera.look_at(door.global_position + Vector3(0.0, 1.8, 0.0))
	await physics_frame
	_press_key(player, KEY_E)
	await create_timer(4.2).timeout
	if door.is_open or bool(door.get_node("DoorHinge/DoorBody/CollisionShape3D").get("disabled")) or absf(door.get_node("DoorHinge").rotation.y) > 0.03:
		_fail("員工門無法關閉並恢復碰撞")
		return

	print("PASS: freed slots, original/nearby item return, discard button world drop, inventory UI, pickups, flashlight, and key-gated doors")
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


