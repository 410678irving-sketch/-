extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	create_timer(120.0).timeout.connect(func(): fail("timeout"))
	var map_state = root.get_node("WorldMap")
	for region in ["supermarket", "residential", "school", "community_center"]:
		map_state.mark_region_completed(region)
	var manager = load("res://scripts/world/world_zone_manager.gd").new()
	root.add_child(manager)
	while manager.transition_in_progress:
		await process_frame
	await manager._load_region("central_shelter")
	var terminal = get_first_node_in_group("central_final_controller")
	if terminal == null:
		fail("missing terminal")
		return
	var player = manager.player
	terminal.interact(player)
	if terminal.stage != "search" or not manager.central_final_world or terminal.spawned_count != 4:
		fail("start failed")
		return
	for index in range(8):
		var destination: String = terminal.get_final_target_region()
		if manager.current_region_id != destination:
			await manager._load_region(destination)
		if not is_instance_valid(terminal.station):
			fail("station missing in destination " + destination)
			return
		if terminal.arena_region != destination or terminal.spawned_count < 4:
			fail("region monsters missing")
			return
		terminal.open_station(player)
		if index == 0:
			terminal.entry.text = "99999"
			terminal._submit()
			for frame in range(5):
				await process_frame
			if terminal.monster_target != 6 or terminal.spawned_count != 6:
				fail("wrong answer scaling failed")
				return
			var saved = terminal.get_run_state()
			terminal.restore_run_state(saved)
			terminal.open_station(player)
		terminal.entry.text = terminal.QUESTIONS[terminal.order[terminal.completed_count]][1]
		terminal._submit()
	if terminal.stage != "return" or terminal.completed_count != 8:
		fail("eight questions failed")
		return
	await manager._load_region("central_shelter")
	terminal.interact(player)
	await create_timer(4.0).timeout
	var session = root.get_node("GameSession")
	if manager.central_final_world or not session.has_world_key or not session.finished:
		fail("finish failed")
		return
	print("PASS: cross-region tests, escalation, restore, return, key and results")
	quit(0)

func fail(message: String) -> void:
	printerr("FAIL: ", message)
	quit(1)
