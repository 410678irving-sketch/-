extends SceneTree

class TestPlayer extends CharacterBody3D:
	var walk_speed := 3.4
	var is_hiding := false
	var san_collapsed := false
	var contact_cooldown_left := 0.0
	var inventory_open := false
	var is_solving_puzzle := false
	var is_in_interaction_cutscene := false
	var map_open := false
	var is_in_safe_room := false
	func receive_monster_contact(_damage: int) -> void:
		pass

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var player := TestPlayer.new()
	player.collision_layer = 2
	player.position = Vector3(0, 0, 2)
	player.add_to_group("player")
	root.add_child(player)
	var roach := preload("res://scenes/monsters/cockroach_monster.tscn").instantiate() as MonsterAI
	root.add_child(roach)
	roach.set_physics_process(false)
	if roach.visible or roach._can_apply_contact():
		_fail("休眠蟑螂仍可造成傷害")
		return
	roach.call("activate_warehouse_hunt")
	roach.set_physics_process(false)
	if not roach.visible or not roach._can_apply_contact():
		_fail("啟用後的蟑螂不可見或無法接觸")
		return
	roach.visible = false
	if roach._can_apply_contact():
		_fail("隱藏的怪物仍可造成傷害")
		return
	roach.visible = true
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	wall.position = Vector3(0, 0.8, 1)
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2, 2, 0.2)
	collider.shape = shape
	wall.add_child(collider)
	root.add_child(wall)
	await physics_frame
	await physics_frame
	if roach._can_apply_contact():
		_fail("牆壁遮擋時仍可造成傷害")
		return
	wall.queue_free()
	roach.queue_free()
	await process_frame
	var overlay_script := preload("res://scripts/world/otherworld_region_overlay.gd")
	for region in ["supermarket", "residential", "school", "community_center"]:
		var overlay := overlay_script.new()
		overlay.configure(player, null, region, "")
		root.add_child(overlay)
		for monster in overlay.roaming_monsters:
			monster.set_physics_process(false)
			if not monster.is_visible_in_tree() or monster.start_dormant or not monster.scale.is_equal_approx(Vector3.ONE * 2.0):
				_fail("裡世界怪物未顯示或尺寸不正確：" + region)
				return
		overlay.queue_free()
		await process_frame
	print("PASS: dormant, hidden and wall-blocked contacts; visible scaled monsters in all four regions")
	quit()

func _fail(message: String) -> void:
	push_error("FAIL: " + message)
	quit(1)
