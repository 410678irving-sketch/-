extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var residential_scene := load("res://scenes/world/residential.tscn") as PackedScene
	var school_scene := load("res://scenes/world/school.tscn") as PackedScene
	if residential_scene == null or school_scene == null:
		_fail("住宅與學校場景無法載入")
		return
	var residential := residential_scene.instantiate()
	root.add_child(residential)
	var school := school_scene.instantiate()
	root.add_child(school)
	await process_frame
	if residential.get_node_or_null("EastBoundary") != null:
		_fail("住宅區東側通道仍被整面牆封住")
		return
	if residential.get_node_or_null("ZoneTransition_residential_to_school") == null or school.get_node_or_null("ZoneTransition_residential_to_school") == null:
		_fail("住宅與學校跨區觸發點沒有對接")
		return
	var school_trigger: Area3D = school.get_node("ZoneTransition_residential_to_school")
	if school_trigger.get("travel_axis") != Vector3.RIGHT:
		_fail("學校入口方向軸不正確")
		return
	print("PASS: residential-school opening, reciprocal transition triggers, and school entry direction")
	quit(0)

func _fail(message: String) -> void:
	push_error("FAIL: " + message)
	quit(1)
