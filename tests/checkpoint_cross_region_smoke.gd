extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var manager := (load("res://scenes/world/exploration_world.tscn") as PackedScene).instantiate() as WorldZoneManager
	root.add_child(manager)
	for i in range(600):
		if manager.loaded_regions.has("supermarket") and not manager.transition_in_progress:
			break
		await process_frame
	var player := manager.player
	var saves := root.get_node("SaveSystem") as GameSaveSystem
	var san := root.get_node("SANManager") as SanManager
	saves.save_path_override = "user://checkpoint_cross_region_test_unused.json"
	player.global_position = Vector3(-15.4, 0.15, -10.2)
	saves.last_checkpoint_data = saves._build_snapshot(player)
	var expected := player.global_position
	var count := saves.revival_count
	await manager._load_region("outdoor")
	if manager.current_region_id != "outdoor":
		_fail("Could not enter outdoor")
		return
	san.set_tutorial_protection(false)
	san.reset_san(10)
	san.apply_damage(10)
	await create_timer(3.0).timeout
	print("region=", manager.current_region_id, " position=", player.global_position, " expected=", expected, " san=", san.current_san, " revivals=", saves.revival_count, " collapsed=", player.san_collapsed)
	if manager.current_region_id != "supermarket" or player.global_position.distance_to(expected) > 0.2 or san.current_san < 70 or saves.revival_count != count + 1 or player.san_collapsed:
		_fail("Cross-region death did not restore checkpoint")
		return
	print("PASS: cross-region SAN collapse restores checkpoint region, position and SAN")
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
