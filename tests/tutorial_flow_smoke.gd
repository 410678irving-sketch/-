extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load("res://scenes/tutorial/tutorial.tscn") as PackedScene
	var tutorial := packed.instantiate() as Node3D
	tutorial.set("min_tutorial_step_interval", 0.0)
	root.add_child(tutorial)
	await process_frame
	await physics_frame
	var navigation_hint := tutorial.find_child("NavigationHint", true, false) as Label
	if navigation_hint == null or not navigation_hint.text.contains("目的地：") or not navigation_hint.text.contains("公尺"):
		_fail("左上任務框沒有目的地、方位與距離提示")
		return
	var world := tutorial.get_node("Supermarket")
	var player := world.get_node("Player") as CharacterBody3D
	var flip_board := world.get_node("TutorialCounterFlipBoard") as StaticBody3D
	var flip_shape: BoxShape3D
	for child in flip_board.get_children():
		if child is CollisionShape3D:
			flip_shape = (child as CollisionShape3D).shape as BoxShape3D
	if flip_shape == null or flip_shape.size.y >= flip_shape.size.x or flip_shape.size.y >= flip_shape.size.z:
		_fail("翻板應為水平檯板")
		return
	var san := root.get_node("SANManager") as SanManager
	var inventory := player.get("inventory") as PlayerInventory
	var save_system := root.get_node("SaveSystem") as GameSaveSystem
	var save_path := ProjectSettings.globalize_path("C:/Users/user/OneDrive/game2/Final game/tutorial_flow_smoke.json")
	save_system.set("save_path_override", save_path)

	_begin(tutorial)
	player.global_position += Vector3(0.55, 0.0, 0.0)
	tutorial.call("_process", 0.016)
	if int(tutorial.get("step_index")) != 0:
		_fail("只走路時不應完成行走、奔跑與視角合併教學")
		return
	player.call("touch_switch_view")
	tutorial.call("_process", 0.016)
	player.call("touch_switch_view")
	tutorial.call("_process", 0.016)
	if int(tutorial.get("step_index")) != 0:
		_fail("走路、奔跑與視角切換尚未全部完成前不應跳關")
		return
	player.call("set_touch_action", "sprint", true)
	player.global_position += Vector3(0.55, 0.0, 0.0)
	tutorial.call("_process", 0.016)
	player.call("set_touch_action", "sprint", false)
	if int(tutorial.get("step_index")) != 1:
		_fail("行走、奔跑與切換視角合併教學沒有進度")
		return
	await process_frame
	_begin(tutorial)
	var start: Vector3 = player.global_position
	player.global_position = Vector3(-7.35, start.y, 6.8)
	if bool(player.call("_can_stand")):
		_fail("櫃台出口站立碰撞測試沒有阻擋玩家")
		return
	player.global_position = start
	player.call("set_touch_action", "crouch", true)
	player.call("set_touch_action", "move_forward", true)
	var exited_counter := false
	for _frame in range(240):
		await physics_frame
		await process_frame
		if bool(player.get("is_crouching")) and player.get_node("BodyVisual").position.y > 0.60:
			_fail("蹲下時角色模型位置過高，腳部離開地面")
			return
		if player.global_position.x >= -6.1 and bool(player.get("is_crouching")):
			exited_counter = true
			break
	player.call("set_touch_action", "move_forward", false)
	player.call("set_touch_action", "crouch", false)
	tutorial.call("_process", 0.016)
	if not exited_counter or int(tutorial.get("step_index")) != 2:
		_fail("玩家沒有蹲下穿過櫃台低矮出口")
		return
	await process_frame
	_begin(tutorial)
	player.call("touch_inventory")
	player.call("touch_inventory")
	if int(tutorial.get("step_index")) != 2 or inventory.has_item("chocolate"):
		_fail("怪物介紹前不應顯示或要求拾取補給")
		return
	(world.get_node("FlashlightPickup") as InventoryPickup).interact(player)
	player.call("_finish_inventory_arrangement")
	tutorial.call("_process", 0.016)
	if int(tutorial.get("step_index")) != 3 or not inventory.has_item("flashlight"):
		_fail("查看背包與收納手電筒的合併任務沒有完成")
		return
	await process_frame
	_begin(tutorial)
	(world.get_node("StaffKeyPickup") as InventoryPickup).interact(player)
	player.call("_finish_inventory_arrangement")
	tutorial.call("_process", 0.016)
	await process_frame
	_begin(tutorial)
	var door := world.get_node("StaffPassageDoor") as LockedDoor
	door.interact(player)
	tutorial.call("_process", 0.016)
	if not door.is_open or inventory.has_item("staff_key") or int(tutorial.get("step_index")) != 5:
		_fail("鑰匙沒有開啟員工通道教學流程")
		return

	var monster := world.get_node("ThreeBeanMonster") as MonsterAI
	if monster.is_physics_processing():
		_fail("新手訓練開始時怪物應保持待命")
		return
	_begin(tutorial)
	player.global_position = Vector3(-1.0, 0.05, -2.0)
	tutorial.call("_process", 0.016)
	if int(tutorial.get("step_index")) != 6:
		_fail("接近怪物後沒有進入逃跑躲藏教學")
		return
	_begin(tutorial)
	if not monster.is_physics_processing():
		_fail("開始逃跑躲藏任務時怪物沒有啟動")
		return
	monster.global_position = player.global_position + Vector3(0.4, 0.0, 0.0)
	tutorial.call("_process", 0.016)
	if not bool(tutorial.get("monster_was_detecting_player")):
		_fail("逃跑任務沒有先確認怪物已偵測到玩家")
		return
	player.global_position = Vector3(12.0, 0.05, 12.0)
	tutorial.call("_process", 0.016)
	if int(tutorial.get("step_index")) != 7 or bool(player.get("is_hiding")):
		_fail("脫離怪物偵測後未完成逃避任務，或仍要求躲進置物櫃")
		return
	player.set("contact_cooldown_left", 2.0)
	_begin(tutorial)
	if san.current_san != 80 or bool(player.get("san_collapsed")):
		_fail("SAN 示範任務沒有自動扣除 20 SAN")
		return
	var san_popup := _latest_san_delta_popup(player)
	if san_popup == null or san_popup.text != "−20 SAN":
		_fail("SAN 扣除沒有顯示 −20 的飛出提示")
		return
	if int(tutorial.get("step_index")) != 8:
		_fail("SAN 教學後沒有進入取得並使用補給任務")
		return
	_begin(tutorial)
	(world.get_node("chocolate_01") as InventoryPickup).interact(player)
	player.call("_finish_inventory_arrangement")
	tutorial.call("_process", 0.016)
	if not inventory.has_item("chocolate") or not bool(tutorial.get("tutorial_supply_picked_up")) or int(tutorial.get("step_index")) != 8:
		_fail("補給合併任務沒有先拾取並更新使用提示")
		return
	player.call("_use_snack", "chocolate", 10)
	if san.current_san != 90 or int(tutorial.get("step_index")) != 9:
		_fail("SAN 扣除後無法立即使用補給")
		return
	san_popup = _latest_san_delta_popup(player)
	if san_popup == null or san_popup.text != "+10 SAN":
		_fail("SAN 回復沒有顯示 +10 的飛出提示")
		return
	_begin(tutorial)
	var mini_map := player.get_node("GameplayHUD/MiniMap") as Control
	if mini_map.visible:
		_fail("取得紙本地圖前右上小地圖不應顯示")
		return
	(world.get_node("PaperMapPickup") as InventoryPickup).interact(player)
	player.call("_finish_inventory_arrangement")
	tutorial.call("_process", 0.016)
	if not mini_map.visible:
		_fail("取得紙本地圖後右上小地圖沒有顯示")
		return
	_begin(tutorial)
	player.call("touch_map")
	player.call("touch_map")
	if not inventory.has_item("paper_map") or int(tutorial.get("step_index")) != 10:
		_fail("取得並查看地圖的合併教學沒有完成")
		return
	_begin(tutorial)
	player.global_position = Vector3(-15.4, 0.05, -10.2)
	for _frame in range(6):
		await physics_frame
	await process_frame
	if not bool(player.get("is_in_safe_room")):
		_fail("存檔任務沒有辨識安全室")
		return
	var device := world.get_node("SaveDevice_safe_room_front") as SaveDevice
	device.interact(player)
	player.call("_save_action", false)
	if int(tutorial.get("step_index")) != 11 or not tutorial.get_node("TutorialHUD/TutorialComplete").visible:
		_fail("存檔後未完成新手訓練：step=%d save=%s" % [int(tutorial.get("step_index")), String(save_system.get("last_error"))])
		return
	for suffix in ["", ".bak", ".tmp"]:
		var path: String = save_path + String(suffix)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("PASS: 11-step tutorial, move/run/view merge, crouch counter exit, inventory/flashlight merge, consumable key, supply pickup/use, and map pickup/view merge")
	quit(0)

func _begin(tutorial: Node) -> void:
	tutorial.call("_start_current_step")

func _latest_san_delta_popup(player: Node) -> Label:
	var hud := player.get_node("GameplayHUD")
	var latest: Label
	for child in hud.get_children():
		if child is Label and String(child.name).begins_with("SANDeltaPopup_"):
			latest = child as Label
	return latest

func _fail(message: String) -> void:
	push_error("FAIL: " + message)
	quit(1)
