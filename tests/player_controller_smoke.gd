extends SceneTree

func _initialize() -> void:
	call_deferred("_run_checks")

func _run_checks() -> void:
	var packed := load("res://scenes/dev/player_controller_test.tscn") as PackedScene
	if packed == null:
		_fail("測試場景無法載入")
		return
	var world := packed.instantiate()
	root.add_child(world)
	await process_frame
	var player := world.get_node_or_null("Player") as CharacterBody3D
	if player == null:
		_fail("玩家角色未建立")
		return
	await physics_frame

	var pivot := player.get_node("CameraPivot") as Node3D
	var before_view := pivot.rotation.y
	var before_player_yaw := player.rotation.y
	player.call("touch_switch_view")
	if is_equal_approx(before_view, pivot.rotation.y):
		_fail("前後方視野切換沒有轉動攝影機")
		return

	var start_position := player.global_position
	Input.action_press("move_forward")
	for _frame in range(18):
		await physics_frame
	Input.action_release("move_forward")
	if player.global_position.distance_to(start_position) < 0.35:
		_fail("前進輸入未移動玩家")
		return
	var appearance := player.get_node("BodyVisual") as PlayerAppearance
	var left_leg := appearance.get_node("LegPivotLeft") as Node3D
	var still_leg_rotation := left_leg.rotation.x
	Input.action_press("move_forward")
	for _frame in range(8):
		await physics_frame
	appearance._process(0.1)
	Input.action_release("move_forward")
	if is_equal_approx(still_leg_rotation, left_leg.rotation.x):
		_fail("玩家行走時腿部沒有播放動畫")
		return
	if is_equal_approx(before_player_yaw, player.rotation.y):
		_fail("角色行走時沒有轉向行進方向")
		return
	if appearance.get_node_or_null("ArmPivotLeft/FullSleeve") == null or appearance.get_node_or_null("ArmPivotRight/FullSleeve") == null:
		_fail("角色手臂袖子不完整或模型不存在")
		return

	Input.action_press("move_forward")
	Input.action_press("sprint")
	await physics_frame
	var sprint_velocity := player.velocity.length()
	Input.action_release("sprint")
	Input.action_release("move_forward")
	if sprint_velocity < 5.0:
		_fail("奔跑速度未生效")
		return
	Input.action_press("crouch")
	await physics_frame
	var crouch_shape := (player.get_node("CollisionShape3D") as CollisionShape3D).shape as CapsuleShape3D
	if not player.is_crouching or crouch_shape.height >= 1.8:
		_fail("蹲下姿勢或碰撞高度未生效")
		return
	Input.action_release("crouch")
	await physics_frame
	if player.is_crouching:
		_fail("玩家在無天花板阻擋時無法站起")
		return

	player.global_position = Vector3(0.0, 0.05, 5.0)
	pivot.rotation = Vector3(-0.12, 0.0, 0.0)
	Input.action_press("move_forward")
	for _frame in range(240):
		await physics_frame
	Input.action_release("move_forward")
	if player.global_position.z < -11.2:
		_fail("玩家穿過測試牆面")
		return

	player.global_position = Vector3(0.0, 0.05, 10.5)
	player.rotation.y = 0.0
	pivot.rotation = Vector3(-0.12, 0.0, 0.0)
	await physics_frame
	await process_frame
	var spring_arm := player.get_node("CameraPivot/SpringArm3D") as SpringArm3D
	var pivot_position := pivot.global_position
	var camera_endpoint := spring_arm.global_transform * Vector3(0.0, 0.0, spring_arm.spring_length)
	var wall_query := PhysicsRayQueryParameters3D.create(pivot_position, camera_endpoint)
	wall_query.collision_mask = spring_arm.collision_mask
	wall_query.exclude = [player.get_rid()]
	var wall_hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(wall_query)
	if wall_hit.is_empty() or spring_arm.collision_mask == 0 or spring_arm.shape == null:
		_fail("攝影機彈簧臂路徑未偵測到阻擋牆面")
		return

	print("PASS: player move, front/back view toggle, sprint, crouch, body collision, and camera wall collision")
	quit(0)

func _fail(message: String) -> void:
	push_error("FAIL: " + message)
	quit(1)
