extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	create_timer(20.0).timeout.connect(func(): fail("timeout"))
	print("TEST: initialize")
	var map_state = root.get_node("WorldMap")
	for region in ["supermarket", "residential", "school", "community_center"]:
		map_state.mark_region_completed(region)
	var manager = load("res://scripts/world/world_zone_manager.gd").new()
	root.add_child(manager)
	while manager.transition_in_progress:
		await process_frame
	print("TEST: manager ready")
	await manager._load_region("central_shelter")
	print("TEST: central ready")
	var terminal = get_first_node_in_group("central_final_controller")
	if terminal == null:
		fail("missing terminal")
		return
	var player = manager.player
	terminal.interact(player)
	print("TEST: started")
	if terminal.stage != "search" or not manager.central_final_world or terminal.spawned_count != 4:
		fail("start failed")
		return
	await physics_frame
	await physics_frame
	terminal.open_station(player)
	terminal.entry.text = "99999"
	terminal._submit()
	for frame in range(5):
		await process_frame
	if terminal.monster_target != 6 or terminal.spawned_count != 6:
		fail("wrong answer scaling failed")
		return
	var state = terminal.get_run_state()
	terminal.restore_run_state(state)
	for index in range(8):
		terminal.open_station(player)
		terminal.entry.text = terminal.QUESTIONS[terminal.order[terminal.completed_count]][1]
		terminal._submit()
	if terminal.stage != "return" or terminal.completed_count != 8:
		fail("eight questions failed")
		return
	terminal.interact(player)
	await create_timer(4.0).timeout
	var session = root.get_node("GameSession")
	if manager.central_final_world or not session.has_world_key or not session.finished:
		fail("finish failed")
		return
	print("PASS: forced world, four species, 50% escalation, restore, eight questions, return, key and results")
	quit(0)

func fail(message: String) -> void:
	printerr("FAIL: ", message)
	quit(1)

