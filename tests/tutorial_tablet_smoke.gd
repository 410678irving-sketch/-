extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var main_scene_path := String(ProjectSettings.get_setting("application/run/main_scene"))
	if main_scene_path != "res://scenes/tutorial/tutorial.tscn":
		_fail("專案啟動場景不是新手教學")
		return
	var tutorial_scene := load(main_scene_path) as PackedScene
	var tutorial := tutorial_scene.instantiate() as Node3D
	tutorial.set("min_tutorial_step_interval", 0.0)
	root.add_child(tutorial)
	var completed_steps: Array[int] = []
	tutorial.tutorial_step_completed.connect(func(number: int, _title: String): completed_steps.append(number))
	await process_frame
	await physics_frame
	await process_frame
	var player := tutorial.get_node("Supermarket/Player") as CharacterBody3D
	if player == null or int(tutorial.get("step_index")) != 0:
		_fail("教學導引或玩家未建立")
		return
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		_fail("遊戲啟動時滑鼠游標沒有保持可見")
		return
	player.call("_notification", NOTIFICATION_APPLICATION_FOCUS_OUT)
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		_fail("滑鼠離開遊戲視窗時被鎖住")
		return
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		_fail("滑鼠游標沒有保持可自由移動")
		return
	var task_panel := tutorial.get_node("TutorialHUD/TutorialStep") as Control
	var map_panel := player.get_node("GameplayHUD/MiniMap") as Control
	var key_hint := tutorial.get_node("TutorialHUD/CompactControlsHint") as Label
	if task_panel.anchor_right >= map_panel.anchor_left or key_hint.get_theme_font_size("font_size") < 14:
		_fail("任務卡與地圖重疊，或按鍵提示過小")
		return
	var touch := player.get_node("GameplayHUD/TouchControls") as Control
	if touch == null:
		_fail("觸控操作介面未建立")
		return
	var help_button := tutorial.find_child("TutorialHelpButton", true, false) as Button
	help_button.pressed.emit()
	if not tutorial.get_node("TutorialHUD/TutorialHelp").visible:
		_fail("操作說明按鈕沒有開啟說明面板")
		return
	var help_close := tutorial.find_child("CloseTutorialHelp", true, false) as Button
	help_close.pressed.emit()
	if tutorial.get_node("TutorialHUD/TutorialHelp").visible:
		_fail("點按操作說明關閉按鈕後面板仍開啟")
		return
	touch.call("_set_controls_visible", true)
	print("touch children=", touch.get_children().map(func(child): return child.name))
	var button_panel := touch.get_node_or_null("TouchActionButtons")
	if button_panel == null:
		_fail("觸控操作按鈕面板沒有建立")
		return
	var grid := button_panel.get_child(0) as GridContainer
	var required_buttons := ["互動 E", "奔跑", "蹲下", "背包 Tab", "地圖 M", "手電筒 F", "關閉 Esc"]
	for label in required_buttons:
		var found := false
		for child in grid.get_children():
			if child is Button and child.text == label:
				found = true
				break
		if not found:
			_fail("缺少平板操作按鈕：" + label)
			return

	var run_button: Button
	for child in grid.get_children():
		if child is Button and child.text == "奔跑":
			run_button = child
			break
	run_button.button_down.emit()
	if not Input.is_action_pressed("sprint"):
		_fail("平板奔跑按鈕沒有按住 sprint 動作")
		return
	run_button.button_up.emit()
	if Input.is_action_pressed("sprint"):
		_fail("放開平板奔跑按鈕後仍然 sprint")
		return
	var crouch_button := _find_button(grid, "蹲下")
	crouch_button.button_down.emit()
	if not Input.is_action_pressed("crouch"):
		_fail("平板蹲下按鈕沒有按住 crouch 動作")
		return
	crouch_button.button_up.emit()
	var inventory_button := _find_button(grid, "背包 Tab")
	inventory_button.pressed.emit()
	if not bool(player.get("inventory_open")):
		_fail("平板背包按鈕未開啟背包")
		return
	inventory_button.pressed.emit()
	if (player.get_node("GameplayHUD/MiniMap") as Control).visible:
		_fail("拾取地圖前平板也不應看到右上小地圖")
		return
	player.call("receive_item", "paper_map", "紙本地圖")
	player.call("_finish_inventory_arrangement")
	var map_button := _find_button(grid, "地圖 M")
	map_button.pressed.emit()
	if not bool(player.get("map_open")):
		_fail("平板地圖按鈕未開啟地圖")
		return
	map_button.pressed.emit()
	player.call("receive_item", "flashlight", "手電筒")
	_find_button(grid, "手電筒 F").pressed.emit()
	if not bool(player.get("flashlight").visible):
		_fail("平板手電筒按鈕沒有切換光源")
		return
	_find_button(grid, "手電筒 F").pressed.emit()
	if bool(player.get("flashlight").visible) or not (player.get("inventory") as PlayerInventory).has_item("flashlight"):
		_fail("平板關閉手電筒後沒有收回背包")
		return
	_find_button(grid, "互動 E").pressed.emit()
	_find_button(grid, "關閉 Esc").pressed.emit()
	var toggle := touch.get_node("TouchControlsToggle") as Button
	toggle.pressed.emit()
	if touch.get_node("TouchActionButtons").visible:
		_fail("觸控操作隱藏按鈕未生效")
		return
	toggle.pressed.emit()

	var joystick := touch.get_node("VirtualJoystick")
	joystick.call("_update_stick", Vector2(92.0, 24.0))
	if not Input.is_action_pressed("move_forward"):
		_fail("虛擬搖桿未觸發前進動作")
		return
	joystick.call("_release_actions")
	var view_button := _find_button(grid, "前後視野 V")
	var old_rotation := (player.get_node("CameraPivot") as Node3D).rotation.y
	view_button.pressed.emit()
	if is_equal_approx(old_rotation, (player.get_node("CameraPivot") as Node3D).rotation.y):
		_fail("平板前後方視野按鈕沒有切換攝影機")
		return
	player.call("touch_switch_view")

	tutorial.call("_start_current_step")
	player.global_position += Vector3(0.55, 0.0, 0.0)
	await process_frame
	if int(tutorial.get("step_index")) != 0:
		_fail("走路距離尚未分別完成前，不應跳過合併教學")
		return
	view_button.pressed.emit()
	tutorial.call("_process", 0.016)
	if int(tutorial.get("step_index")) != 0:
		_fail("切換視角應與行走、奔跑同屬第一項任務")
		return
	view_button.pressed.emit()
	tutorial.call("_process", 0.016)
	if int(tutorial.get("step_index")) != 0:
		_fail("切回原視角前不應完成第一項任務")
		return
	run_button.button_down.emit()
	player.global_position += Vector3(0.55, 0.0, 0.0)
	tutorial.call("_process", 0.016)
	run_button.button_up.emit()
	if int(tutorial.get("step_index")) != 1:
		_fail("走路與奔跑合併教學沒有完成")
		return
	await process_frame
	tutorial.call("_start_current_step")
	var start: Vector3 = player.global_position
	player.global_position = Vector3(-7.35, start.y, 6.8)
	if bool(player.call("_can_stand")):
		_fail("低矮櫃台出口未阻擋站立玩家")
		return
	player.global_position = start
	crouch_button.button_down.emit()
	player.call("set_touch_action", "move_forward", true)
	var exited_counter := false
	for _frame in range(240):
		await physics_frame
		await process_frame
		if player.global_position.x >= -6.1 and bool(player.get("is_crouching")):
			exited_counter = true
			break
	player.call("set_touch_action", "move_forward", false)
	crouch_button.button_up.emit()
	tutorial.call("_process", 0.016)
	if not exited_counter or int(tutorial.get("step_index")) != 2:
		_fail("平板蹲下操作未能帶玩家穿過櫃台出口")
		return
	await process_frame
	tutorial.call("_start_current_step")
	inventory_button.pressed.emit()
	inventory_button.pressed.emit()
	player.call("receive_item", "flashlight", "手電筒")
	player.call("_finish_inventory_arrangement")
	tutorial.call("_process", 0.016)
	await process_frame
	if int(tutorial.get("step_index")) != 3:
		_fail("查看背包與收納手電筒合併任務沒有完成")
		return
	if not completed_steps.has(3) or tutorial.get_node("TaskCompleteSound").stream == null:
		_fail("任務完成訊號或提示音沒有建立")
		return
	tutorial.call("_start_current_step")
	var revival_count_before := int(root.get_node("SaveSystem").get("revival_count"))
	player.call("receive_monster_contact", 150)
	if (root.get_node("SANManager") as SanManager).current_san != 0 or not bool(player.get("san_collapsed")):
		_fail("教學期間 SAN 沒有允許降至 0")
		return
	await create_timer(2.3).timeout
	if (root.get_node("SANManager") as SanManager).current_san < 70 or bool(player.get("san_collapsed")):
		_fail("教學期間 SAN 歸零後沒有恢復並復活")
		return
	if player.global_position.distance_to(Vector3(15.2, 0.05, 9.6)) > 1.2:
		_fail("教學復活點不是安全室")
		return
	if int(root.get_node("SaveSystem").get("revival_count")) != revival_count_before + 1:
		_fail("SAN 歸零後沒有增加復活次數")
		return
	print("PASS: tutorial launch, touch action buttons, virtual joystick, view toggle, step guidance, SAN safety")
	quit(0)

func _find_button(parent: GridContainer, label: String) -> Button:
	for child in parent.get_children():
		if child is Button and child.text == label:
			return child
	return null

func _fail(message: String) -> void:
	push_error("FAIL: " + message)
	quit(1)
