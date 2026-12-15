extends Node3D
class_name WorldZoneManager

const FINAL_TERMINAL_SCENE := preload("res://scenes/interactables/central_final_terminal.tscn")
const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const OTHERWORLD_LESSON_SCENE := preload("res://scenes/world/supermarket_otherworld.tscn")
const RESIDENTIAL_OTHERWORLD_SCENE := preload("res://scenes/world/residential_otherworld.tscn")
const SCHOOL_OTHERWORLD_SCENE := preload("res://scenes/world/school_otherworld.tscn")
const COMMUNITY_OTHERWORLD_SCENE := preload("res://scenes/world/community_otherworld.tscn")
const OTHERWORLD_REGION_OVERLAY := preload("res://scripts/world/otherworld_region_overlay.gd")
const REGION_SCENES := {
	"supermarket": "res://scenes/world/supermarket.tscn",
	"outdoor": "res://scenes/world/outdoor_zone.tscn",
	"residential": "res://scenes/world/residential.tscn",
	"school": "res://scenes/world/school.tscn",
	"community_center": "res://scenes/world/community_center.tscn",
	"central_shelter": "res://scenes/world/central_shelter.tscn"
}

var loaded_regions: Dictionary = {}
var current_region_id := ""
var previous_region_id := ""
var transition_in_progress := false
var player: CharacterBody3D
var status_label: Label
var test_skip_region_button: Button
var shared_world_environment: WorldEnvironment
var shared_daylight: DirectionalLight3D
var surface_environment: Environment
var outdoor_environment: Environment
var afternoon_environment: Environment
var active_otherworld: Node3D
var active_problem_npc: Node
var saved_surface_environment: Environment
var saved_daylight_energy := 0.0
var player_surface_transform := Transform3D.IDENTITY
var route_guide_beacons: Array[MeshInstance3D] = []
var route_guide_material: StandardMaterial3D
var route_guide_time := 0.0
var otherworld_time := 0.0
var central_final_world := false
var central_final_controller: Node3D
var final_surface_monsters: Array[Dictionary] = []
var disabled_surface_monsters: Array[MonsterAI] = []

func _ready() -> void:
	add_to_group("world_zone_manager")
	_build_shared_environment()
	_build_transition_safety_ground()
	_build_status_ui()
	_build_route_guide()
	current_region_id = "supermarket"
	player = PLAYER_SCENE.instantiate() as CharacterBody3D
	player.name = "Player"
	player.position = Vector3(0.0, 0.05, 11.0)
	player.rotation.y = PI
	add_child(player)
	player.otherworld_transition_requested.connect(_on_otherworld_transition_requested)
	central_final_controller = FINAL_TERMINAL_SCENE.instantiate() as Node3D
	central_final_controller.position = Vector3(104.0, 0.5, 146.7)
	add_child(central_final_controller)
	central_final_controller.call("set_region_available", false)
	_load_region("supermarket")

func _process(delta: float) -> void:
	_update_test_skip_region_button()
	if is_instance_valid(active_otherworld) or central_final_world:
		otherworld_time += delta
		if is_instance_valid(shared_daylight):
			shared_daylight.light_energy = 0.11 + 0.045 * absf(sin(otherworld_time * 2.4))
	if not is_instance_valid(player) or route_guide_beacons.is_empty():
		return
	route_guide_time += delta
	var map_state := get_node_or_null("/root/WorldMap") as MapProgress
	if not is_instance_valid(map_state):
		return
	map_state.ensure_objective()
	var guide_target := get_final_navigation_target(map_state.objective_position) if central_final_world else map_state.objective_position
	if central_final_world and current_region_id == "central_shelter":
		guide_target = _central_guide_target(player.global_position, guide_target)
	var offset := guide_target - player.global_position
	var flat_offset := Vector3(offset.x, 0.0, offset.z)
	var distance := flat_offset.length()
	if distance < 1.5:
		for marker in route_guide_beacons:
			marker.visible = false
		return
	var direction := flat_offset / distance
	var guide_length := minf(distance - 1.0, 17.0)
	for index in range(route_guide_beacons.size()):
		var marker := route_guide_beacons[index]
		var along := minf(2.0 + float(index) * 2.8, guide_length)
		marker.visible = along < guide_length + 0.1
		if not marker.visible:
			continue
		marker.global_position = player.global_position + direction * along + Vector3.UP * 0.20
		var pulse := 0.78 + 0.22 * sin(route_guide_time * 3.0 - float(index) * 0.45)
		marker.scale = Vector3.ONE * pulse

func _build_transition_safety_ground() -> void:
	# The residential and campus zones are streamed independently. Keep a wide
	# invisible apron under the gate pillars and approach so changing collision
	# ownership can never expose a seam beside the entrance.
	var body := StaticBody3D.new()
	body.name = "SchoolTransitionSafetyGround"
	body.position = Vector3(14.0, -0.22, 88.0)
	body.collision_layer = 1
	body.collision_mask = 0
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(16.0, 0.44, 24.0)
	collision.shape = box
	body.add_child(collision)
	add_child(body)

func request_zone_transition(region_id: String) -> bool:
	if transition_in_progress or region_id == current_region_id:
		return false
	if not REGION_SCENES.has(region_id):
		_show_status("未知區域：" + region_id)
		return false
	var map_state := get_node("/root/WorldMap") as MapProgress
	if not _can_enter_region(region_id, map_state):
		return false
	var path: String = REGION_SCENES[region_id]
	if not ResourceLoader.exists(path):
		_show_status("「%s」區域尚未建置，之後會在此接續探索。" % _region_display_name(region_id))
		return false
	_load_region(region_id)
	return true

func _can_enter_region(region_id: String, map_state: MapProgress) -> bool:
	if region_id == "central_shelter":
		if map_state.is_central_shelter_unlocked():
			return true
		_show_status("先完成超市、住宅區、學校與畫室的生活任務，避難所入口才會開啟。")
		return false
	var prerequisite := ""
	match region_id:
		"outdoor", "residential": prerequisite = "supermarket"
		"school": prerequisite = "residential"
		"community_center": prerequisite = "school"
	if prerequisite.is_empty() or map_state.completed_regions.has(prerequisite):
		return true
	var names := {"supermarket": "超市", "residential": "住宅區", "school": "學校"}
	_show_status("請先完成%s的兩道生活問題，才能前往%s。" % [names.get(prerequisite, "上一區域"), _region_display_name(region_id)])
	return false

func _build_route_guide() -> void:
	route_guide_material = StandardMaterial3D.new()
	route_guide_material.albedo_color = Color(0.92, 0.78, 0.36, 0.76)
	route_guide_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	route_guide_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	route_guide_material.emission_enabled = true
	route_guide_material.emission = Color("f5ce67")
	route_guide_material.emission_energy_multiplier = 1.25
	for index in range(7):
		var marker := MeshInstance3D.new()
		marker.name = "MissionRouteGlow_%02d" % index
		var orb := SphereMesh.new()
		orb.radius = 0.0525
		orb.height = 0.105
		marker.mesh = orb
		marker.material_override = route_guide_material
		marker.visible = false
		add_child(marker)
		route_guide_beacons.append(marker)

func _load_region(region_id: String) -> void:
	if transition_in_progress:
		return
	transition_in_progress = true
	if is_instance_valid(player):
		player.set("is_solving_puzzle", true)
	_show_status("正在載入「%s」…" % _region_display_name(region_id))

	var region: Node3D
	if loaded_regions.has(region_id):
		region = loaded_regions[region_id] as Node3D
	else:
		var path: String = REGION_SCENES[region_id]
		var request_result := ResourceLoader.load_threaded_request(path, "PackedScene")
		if request_result != OK and request_result != ERR_BUSY:
			_finish_transition(false, "無法開始載入區域：" + _region_display_name(region_id))
			return
		var load_status := ResourceLoader.load_threaded_get_status(path)
		while load_status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
			load_status = ResourceLoader.load_threaded_get_status(path)
		if load_status != ResourceLoader.THREAD_LOAD_LOADED:
			_finish_transition(false, "載入區域失敗：" + _region_display_name(region_id))
			return
		var packed_scene := ResourceLoader.load_threaded_get(path) as PackedScene
		if packed_scene == null:
			_finish_transition(false, "區域場景格式錯誤：" + _region_display_name(region_id))
			return
		region = packed_scene.instantiate() as Node3D
		if region == null:
			_finish_transition(false, "無法建立區域：" + _region_display_name(region_id))
			return
		region.name = "Region_" + region_id
		region.set("managed_zone", true)
		add_child(region)
		# Keep the new zone dormant until the player has been placed at its entry.
		_set_region_active(region, false)
		loaded_regions[region_id] = region

	previous_region_id = current_region_id
	current_region_id = region_id
	for loaded_id in loaded_regions.keys():
		# Only one district may own physics triggers at a time. Leaving both the
		# source and destination live makes their overlapping border triggers fire
		# repeatedly while the player stands at the seam.
		_set_region_active(loaded_regions[loaded_id] as Node3D, false)
	_place_player_at_zone_entry(previous_region_id, current_region_id)
	_set_region_active(loaded_regions[current_region_id] as Node3D, true)
	_apply_region_environment(region_id)
	central_final_controller.call("set_region_available", region_id == "central_shelter")
	if central_final_world:
		_set_final_surface_monsters(region_id)
	if central_final_world:
		central_final_controller.call("on_final_region_changed", region_id)
	else:
		_maintain_campaign_objective(region_id)
	_finish_transition(true, "%s區域已就緒" % _region_display_name(region_id))

func restore_saved_location(region_id: String, world_position: Vector3, rotation_y: float) -> bool:
	var target_region := region_id if REGION_SCENES.has(region_id) else current_region_id
	if target_region.is_empty():
		return false
	_cancel_otherworld_for_save_load()
	if current_region_id != target_region:
		await _load_region(target_region)
	if not loaded_regions.has(target_region):
		return false
	for loaded_id in loaded_regions.keys():
		_set_region_active(loaded_regions[loaded_id] as Node3D, String(loaded_id) == target_region)
	current_region_id = target_region
	_apply_region_environment(target_region)
	central_final_controller.call("set_region_available", target_region == "central_shelter")
	if central_final_world:
		central_final_controller.call("on_final_region_changed", target_region)
	if is_instance_valid(player):
		player.global_position = world_position
		player.global_rotation.y = rotation_y
		player.velocity = Vector3.ZERO
		player.set("is_solving_puzzle", false)
		player.set("is_in_safe_room", false)
		var safe_room_ids: Array = player.get("safe_room_ids")
		safe_room_ids.clear()
		player.call("_update_safe_room_membership")
	return true

func set_central_final_world(enabled: bool) -> void:
	central_final_world = enabled
	_set_final_surface_monsters(current_region_id if enabled else "")
	otherworld_time = 0.0
	if enabled:
		_apply_region_environment(current_region_id)
	else:
		_apply_region_environment(current_region_id)

func _set_final_surface_monsters(region_id: String) -> void:
	for saved in final_surface_monsters:
		var monster = saved["node"]
		if is_instance_valid(monster):
			monster.visible = saved["visible"]
			monster.process_mode = saved["mode"]
	final_surface_monsters.clear()
	var region := loaded_regions.get(region_id) as Node3D
	if not is_instance_valid(region):
		return
	for candidate in get_tree().get_nodes_in_group("monsters"):
		var monster := candidate as MonsterAI
		if is_instance_valid(monster) and region.is_ancestor_of(monster):
			final_surface_monsters.append({"node": monster, "visible": monster.visible, "mode": monster.process_mode})
			monster.visible = false
			monster.process_mode = Node.PROCESS_MODE_DISABLED

func recover_central_final_run(actor: Node) -> bool:
	if not central_final_world:
		return false
	var safe_positions := {
		"supermarket": Vector3(-15.4, 0.15, -10.2),
		"outdoor": Vector3(0, 0.15, 17),
		"residential": Vector3(-7.3, 0.15, 77),
		"school": Vector3(25, 0.15, 101),
		"community_center": Vector3(79, 0.15, 82),
		"central_shelter": Vector3(126, 0.15, 153)
	}
	actor.set("global_position", safe_positions.get(current_region_id, Vector3(0, 0.15, 17)))
	actor.set("velocity", Vector3.ZERO)
	actor.set("is_solving_puzzle", false)
	actor.call("finish_san_collapse", 70)
	if is_instance_valid(central_final_controller):
		central_final_controller.call("refresh_final_objective")
	return true

# Point toward the next district boundary until the player reaches the test.
func get_final_navigation_target(destination: Vector3) -> Vector3:
	if not central_final_world or not is_instance_valid(central_final_controller):
		return destination
	var target_region := String(central_final_controller.call("get_final_target_region"))
	if target_region == current_region_id:
		return destination
	var route := ["supermarket", "outdoor", "residential", "school", "community_center", "central_shelter"]
	var current_index := route.find(current_region_id)
	var target_index := route.find(target_region)
	if current_index < 0 or target_index < 0:
		return destination
	var next_index := current_index + (1 if target_index > current_index else -1)
	var edge := current_region_id + ":" + String(route[next_index])
	var exits := {
		"supermarket:outdoor": Vector3(0, 0, 13.6),
		"outdoor:supermarket": Vector3(0, 0, 13.6),
		"outdoor:residential": Vector3(0, 0, 78),
		"residential:outdoor": Vector3(0, 0, 60),
		"residential:school": Vector3(14, 0, 88),
		"school:residential": Vector3(14, 0, 88),
		"school:community_center": Vector3(73.5, 0, 88),
		"community_center:school": Vector3(73.5, 0, 88),
		"community_center:central_shelter": Vector3(104, 0, 120.4),
		"central_shelter:community_center": Vector3(104, 0, 120.4)
	}
	return exits.get(edge, destination)

func _cancel_otherworld_for_save_load() -> void:
	if central_final_world:
		var controller := get_tree().get_first_node_in_group("central_final_controller")
		if is_instance_valid(controller):
			controller.call("restore_run_state", {})
		set_central_final_world(false)
	if is_instance_valid(shared_daylight):
		shared_daylight.light_color = Color("fff0d7") if current_region_id == "outdoor" else Color("ffe0b4")
		otherworld_time = 0.0
	if is_instance_valid(active_otherworld):
		active_otherworld.queue_free()
	active_otherworld = null
	if is_instance_valid(active_problem_npc):
		active_problem_npc.visible = bool(active_problem_npc.get_meta("otherworld_previous_visible", true))
		active_problem_npc.process_mode = int(active_problem_npc.get_meta("otherworld_previous_process_mode", Node.PROCESS_MODE_INHERIT))
		if active_problem_npc.has_method("get_interaction_prompt"):
			active_problem_npc.add_to_group("game_interactables")
	active_problem_npc = null
	for monster in disabled_surface_monsters:
		if is_instance_valid(monster):
			monster.start_dormant = true
			monster.set_physics_process(false)
			monster.set_process(false)
	disabled_surface_monsters.clear()
	transition_in_progress = false
	if is_instance_valid(player):
		player.set("is_solving_puzzle", false)

func _maintain_campaign_objective(entered_region: String) -> void:
	var map_state := get_node_or_null("/root/WorldMap") as MapProgress
	if not is_instance_valid(map_state):
		return
	var next_region := map_state.get_next_incomplete_region()
	if next_region == "central_shelter":
		map_state.set_objective("前往中央避難所完成綜合挑戰", Vector3(104.0, 0.0, 143.5))
		return
	if entered_region == "outdoor" or map_state.completed_regions.has(entered_region):
		var target: Dictionary = MapProgress.REGION_OBJECTIVES[next_region]
		map_state.set_objective(String(target["label"]), target["position"])

func _place_player_at_zone_entry(from_region: String, to_region: String) -> void:
	if not is_instance_valid(player):
		return
	var entry := Vector3.ZERO
	var should_place := false
	if from_region == "residential" and to_region == "school":
		# Step beyond the shared border and school gate onto the campus roadway.
		entry = Vector3(18.5, 0.08, 88.0)
		player.rotation.y = -PI * 0.5
		should_place = true
	elif from_region == "school" and to_region == "residential":
		# The road approaches the school from the east, but x=9 is inside a
		# roadside house shell. Return to the open road just west of the houses.
		entry = Vector3(4.5, 0.08, 88.0)
		player.rotation.y = PI * 0.5
		should_place = true
	elif from_region == "supermarket" and to_region == "outdoor":
		# The transition trigger straddles the exact edge of the outdoor slab.
		# Move fully onto the sidewalk/road before physics resumes.
		entry = Vector3(0.0, 0.05, 17.0)
		player.rotation.y = PI
		should_place = true
	elif from_region == "outdoor" and to_region == "supermarket":
		# Land well inside the store so the return trigger and the floor edge are
		# both behind the player before physics resumes.
		entry = Vector3(0.0, 0.05, 9.5)
		player.rotation.y = 0.0
		should_place = true
	elif from_region == "school" and to_region == "community_center":
		entry = Vector3(77.5, 0.08, 88.0)
		player.rotation.y = -PI * 0.5
		should_place = true
	elif from_region == "community_center" and to_region == "school":
		entry = Vector3(69.5, 0.08, 88.0)
		player.rotation.y = PI * 0.5
		should_place = true
	elif from_region == "community_center" and to_region == "central_shelter":
		entry = Vector3(104.0, 0.08, 124.0)
		player.rotation.y = PI
		should_place = true
	elif from_region == "central_shelter" and to_region == "community_center":
		entry = Vector3(104.0, 0.08, 114.5)
		player.rotation.y = 0.0
		should_place = true
	if should_place:
		player.global_position = entry
		player.velocity = Vector3.ZERO

func _on_otherworld_transition_requested(region_id: String, problem_id: String) -> void:
	if central_final_world or transition_in_progress or is_instance_valid(active_otherworld):
		return
	var is_supermarket_problem := current_region_id == "supermarket" and region_id == "supermarket" and problem_id.begins_with("sum_invariant_reallocation")
	var is_residential_problem := current_region_id == "residential" and region_id == "residential" and problem_id.begins_with("difference_invariant_")
	var is_school_problem := current_region_id == "school" and region_id == "school" and problem_id.begins_with("product_invariant_area")
	var is_art_studio_problem := current_region_id == "community_center" and region_id == "community_center" and problem_id.begins_with("quotient_invariant_")
	if not is_supermarket_problem and not is_residential_problem and not is_school_problem and not is_art_studio_problem:
		_show_status("這個裡世界入口尚未建置。")
		return
	var dialogue := player.get("active_npc_dialogue") as Node
	if not is_instance_valid(dialogue):
		_show_status("找不到原本的生活問題，請再與居民交談。")
		return
	active_problem_npc = dialogue.get("npc") as Node
	if not is_instance_valid(active_problem_npc):
		_show_status("找不到出題的居民，請重新開始對話。")
		return
	# The surface world stays visible under the Otherworld overlay, but its
	# question giver and any surface monster must not participate in the phone lesson.
	active_problem_npc.set_meta("otherworld_previous_visible", active_problem_npc.visible)
	active_problem_npc.set_meta("otherworld_previous_process_mode", active_problem_npc.process_mode)
	active_problem_npc.visible = false
	active_problem_npc.process_mode = Node.PROCESS_MODE_DISABLED
	active_problem_npc.remove_from_group("game_interactables")
	var active_region := loaded_regions.get(current_region_id) as Node3D
	disabled_surface_monsters.clear()
	if is_instance_valid(active_region):
		for candidate in get_tree().get_nodes_in_group("monsters"):
			var monster := candidate as MonsterAI
			if monster != null and active_region.is_ancestor_of(monster):
				monster.start_dormant = true
				monster.set_physics_process(false)
				monster.set_process(false)
				disabled_surface_monsters.append(monster)

	player_surface_transform = player.global_transform
	if dialogue.has_method("_close_panel"):
		dialogue.call("_close_panel")
	player.velocity = Vector3.ZERO
	player.set("is_solving_puzzle", true)
	transition_in_progress = true
	_show_status("周遭的空間正在改變…")

	var surface_region := loaded_regions.get(current_region_id) as Node3D
	if not is_instance_valid(surface_region):
		transition_in_progress = false
		_show_status("目前區域尚未載入，無法進入裡世界。")
		return

	saved_surface_environment = shared_world_environment.environment if is_instance_valid(shared_world_environment) else null
	saved_daylight_energy = shared_daylight.light_energy if is_instance_valid(shared_daylight) else 0.0
	if is_instance_valid(shared_world_environment):
		shared_world_environment.environment = _make_otherworld_environment(saved_surface_environment)
	if is_instance_valid(shared_daylight):
		shared_daylight.light_color = Color("9a7384")
		shared_daylight.light_energy = 0.16
	player.velocity = Vector3.ZERO
	var lesson := OTHERWORLD_REGION_OVERLAY.new() as Node3D
	lesson.name = "OtherworldOverlay_" + current_region_id
	lesson.call("configure", player, active_problem_npc, current_region_id, problem_id)
	active_otherworld = lesson
	add_child(lesson)
	lesson.connect("return_requested", _on_otherworld_return)
	transition_in_progress = false
	_show_status("裡世界已覆蓋目前區域；尋找路上的光點。安全室與存檔點仍可使用。")

func _on_otherworld_return(practice_passed: bool) -> void:
	_finish_otherworld_transition(practice_passed)

func _finish_otherworld_transition(practice_passed: bool) -> void:
	if not practice_passed:
		_show_status("先完成裡世界的補救題與第二題測驗，才能返回表世界。")
		return
	if is_instance_valid(shared_world_environment) and saved_surface_environment != null:
		shared_world_environment.environment = saved_surface_environment
	if is_instance_valid(shared_daylight):
		shared_daylight.light_energy = saved_daylight_energy
	if is_instance_valid(shared_daylight):
		shared_daylight.light_color = Color("fff0d7") if current_region_id == "outdoor" else Color("ffe0b4")
	otherworld_time = 0.0
	for monster in disabled_surface_monsters:
		if is_instance_valid(monster):
			monster.start_dormant = true
			monster.set_physics_process(false)
			monster.set_process(false)
	disabled_surface_monsters.clear()
	var old_lesson := active_otherworld
	active_otherworld = null
	if is_instance_valid(player):
		player.global_transform = player_surface_transform
		player.velocity = Vector3.ZERO
		player.set("is_solving_puzzle", false)
	transition_in_progress = false
	if is_instance_valid(old_lesson):
		old_lesson.queue_free()
	if is_instance_valid(active_problem_npc):
		active_problem_npc.visible = bool(active_problem_npc.get_meta("otherworld_previous_visible", true))
		active_problem_npc.process_mode = int(active_problem_npc.get_meta("otherworld_previous_process_mode", Node.PROCESS_MODE_INHERIT))
		if active_problem_npc.has_method("get_interaction_prompt"):
			active_problem_npc.add_to_group("game_interactables")
		var map_state := get_node("/root/WorldMap") as MapProgress
		var source_region := String(active_problem_npc.get("region_id"))
		var remediated_id := String(active_problem_npc.get("problem_id"))
		if active_problem_npc.has_method("complete_current_question_by_remediation"):
			active_problem_npc.call("complete_current_question_by_remediation")
			player.call("_on_npc_task_completed", remediated_id, active_problem_npc)
		player.call("show_notice", "裡世界兩題都答對了，已返回表世界。")
		if not bool(active_problem_npc.get("completed")):
			call_deferred("_reopen_original_problem")

func _reopen_original_problem() -> void:
	if is_instance_valid(player) and is_instance_valid(active_problem_npc):
		player.call("open_npc_dialogue", active_problem_npc)

func _make_otherworld_environment(source: Environment) -> Environment:
	var environment := source.duplicate(true) as Environment if source != null else Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("080b14")
	sky_material.sky_horizon_color = Color("6f2437")
	sky_material.ground_bottom_color = Color("080b11")
	sky_material.ground_horizon_color = Color("3a2029")
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("51404d")
	environment.ambient_light_energy = 0.16
	environment.fog_enabled = true
	environment.fog_light_color = Color("432c39")
	environment.fog_density = 0.032
	environment.fog_sky_affect = 0.72
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	return environment

func _finish_transition(succeeded: bool, message: String) -> void:
	transition_in_progress = false
	if is_instance_valid(player):
		player.set("is_solving_puzzle", false)
	_show_status(message)
	if not succeeded:
		push_warning(message)

func _set_region_active(region: Node3D, active: bool) -> void:
	if not is_instance_valid(region):
		return
	region.visible = active
	region.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	for child in region.find_children("*", "CollisionObject3D", true, false):
		var collision_object := child as CollisionObject3D
		if active:
			if collision_object.has_meta("zone_saved_layer"):
				collision_object.collision_layer = int(collision_object.get_meta("zone_saved_layer"))
				collision_object.collision_mask = int(collision_object.get_meta("zone_saved_mask"))
				collision_object.remove_meta("zone_saved_layer")
				collision_object.remove_meta("zone_saved_mask")
				if collision_object is Area3D:
					(collision_object as Area3D).monitoring = bool(collision_object.get_meta("zone_saved_monitoring", true))
					(collision_object as Area3D).monitorable = bool(collision_object.get_meta("zone_saved_monitorable", true))
		else:
			if not collision_object.has_meta("zone_saved_layer"):
				collision_object.set_meta("zone_saved_layer", collision_object.collision_layer)
				collision_object.set_meta("zone_saved_mask", collision_object.collision_mask)
				if collision_object is Area3D:
					var area := collision_object as Area3D
					collision_object.set_meta("zone_saved_monitoring", area.monitoring)
					collision_object.set_meta("zone_saved_monitorable", area.monitorable)
			collision_object.collision_layer = 0
			collision_object.collision_mask = 0
			if collision_object is Area3D:
				var area := collision_object as Area3D
				area.monitoring = false
				area.monitorable = false

func _build_shared_environment() -> void:
	shared_world_environment = WorldEnvironment.new()
	surface_environment = Environment.new()
	surface_environment.background_mode = Environment.BG_COLOR
	surface_environment.background_color = Color("172124")
	surface_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	surface_environment.ambient_light_color = Color("8299a0")
	surface_environment.ambient_light_energy = 0.38
	surface_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC

	# Surface outdoor zones stay in daylight: morning around the supermarket,
	# warmer afternoon light through residential and school districts.
	outdoor_environment = _make_day_environment(Color("83b4dc"), Color("f4d7b4"), Color("87947d"), Color("d6c6a4"), Color("dbe8ec"), 0.72, 0.98)
	afternoon_environment = _make_day_environment(Color("6687aa"), Color("e7b985"), Color("6f7968"), Color("c9a77e"), Color("eee0cb"), 0.66, 0.96)

	shared_world_environment.environment = surface_environment
	add_child(shared_world_environment)
	shared_daylight = DirectionalLight3D.new()
	shared_daylight.rotation_degrees = Vector3(-50.0, -28.0, 0.0)
	shared_daylight.light_color = Color("b6c8cd")
	shared_daylight.light_energy = 0.18
	shared_daylight.shadow_enabled = true
	add_child(shared_daylight)

func _apply_region_environment(region_id: String) -> void:
	if not is_instance_valid(shared_world_environment) or not is_instance_valid(shared_daylight):
		return
	if central_final_world:
		var base_environment := outdoor_environment if region_id == "outdoor" else afternoon_environment if region_id in ["residential", "school", "community_center"] else surface_environment
		shared_world_environment.environment = _make_otherworld_environment(base_environment)
		shared_daylight.light_color = Color("9a7384")
		shared_daylight.light_energy = 0.16
		return
	if region_id == "outdoor":
		shared_world_environment.environment = outdoor_environment
		shared_daylight.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
		shared_daylight.light_color = Color("fff0d7")
		shared_daylight.light_energy = 0.88
	elif region_id == "residential" or region_id == "school" or region_id == "community_center":
		shared_world_environment.environment = afternoon_environment
		shared_daylight.rotation_degrees = Vector3(-32.0, -38.0, 0.0)
		shared_daylight.light_color = Color("ffe0b4")
		shared_daylight.light_energy = 0.8
	else:
		shared_world_environment.environment = surface_environment
		shared_daylight.rotation_degrees = Vector3(-50.0, -28.0, 0.0)
		shared_daylight.light_color = Color("b6c8cd")
		shared_daylight.light_energy = 0.18

func _make_day_environment(top_color: Color, horizon_color: Color, ground_bottom: Color, ground_horizon: Color, ambient_tint: Color, ambient_energy: float, exposure: float) -> Environment:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = top_color
	sky_material.sky_horizon_color = horizon_color
	sky_material.sky_curve = 0.18
	sky_material.sky_energy_multiplier = 1.0
	sky_material.ground_bottom_color = ground_bottom
	sky_material.ground_horizon_color = ground_horizon
	sky_material.ground_curve = 0.24
	sky_material.ground_energy_multiplier = 0.9
	sky_material.sun_angle_max = 24.0
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_color = ambient_tint
	environment.ambient_light_energy = ambient_energy
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = exposure
	return environment

func _build_status_ui() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "RegionStatus"
	add_child(canvas)
	status_label = Label.new()
	status_label.name = "Message"
	status_label.anchor_left = 0.5
	status_label.anchor_right = 0.5
	status_label.anchor_top = 1.0
	status_label.anchor_bottom = 1.0
	status_label.offset_left = -260.0
	status_label.offset_top = -92.0
	status_label.offset_right = 260.0
	status_label.offset_bottom = -54.0
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_color_override("font_color", Color("f4edda"))
	status_label.add_theme_font_size_override("font_size", 18)
	canvas.add_child(status_label)
	test_skip_region_button = Button.new()
	test_skip_region_button.name = "TestSkipCurrentRegion"
	test_skip_region_button.text = "測試用：跳過本區"
	test_skip_region_button.anchor_left = 0.77
	test_skip_region_button.anchor_top = 0.91
	test_skip_region_button.anchor_right = 0.985
	test_skip_region_button.anchor_bottom = 0.97
	test_skip_region_button.add_theme_font_size_override("font_size", 14)
	test_skip_region_button.tooltip_text = "測試流程用：將目前區域的兩道生活問題視為已完成。"
	test_skip_region_button.pressed.connect(_skip_current_region_for_test)
	canvas.add_child(test_skip_region_button)
	_update_test_skip_region_button()

func _update_test_skip_region_button() -> void:
	if not is_instance_valid(test_skip_region_button):
		return
	var map_state := get_node_or_null("/root/WorldMap") as MapProgress
	if not is_instance_valid(map_state):
		test_skip_region_button.visible = false
		return
	var target_region: String = current_region_id
	if not MapProgress.PUZZLE_REGION_IDS.has(target_region) or map_state.completed_regions.has(target_region):
		target_region = map_state.get_next_incomplete_region()
	if target_region == "central_shelter":
		test_skip_region_button.visible = false
		return
	var region_names := {"supermarket": "超市", "residential": "住宅區", "school": "學校", "community_center": "畫室"}
	test_skip_region_button.text = "測試用：跳過%s" % region_names.get(target_region, "本區")
	test_skip_region_button.visible = true

func _skip_current_region_for_test() -> void:
	var map_state := get_node_or_null("/root/WorldMap") as MapProgress
	if not is_instance_valid(map_state):
		return
	var target_region: String = current_region_id
	if not MapProgress.PUZZLE_REGION_IDS.has(target_region) or map_state.completed_regions.has(target_region):
		target_region = map_state.get_next_incomplete_region()
	if target_region == "central_shelter":
		return
	map_state.mark_region_completed(target_region)
	var next_region := map_state.get_next_incomplete_region()
	if next_region == "central_shelter":
		map_state.set_objective("前往中央避難所完成綜合挑戰", Vector3(104.0, 0.0, 143.5))
	else:
		var next_objective: Dictionary = MapProgress.REGION_OBJECTIVES[next_region]
		map_state.set_objective("測試略過%s：前往%s完成問題" % [_region_display_name(target_region), _region_display_name(next_region)], next_objective["position"])
	_show_status("測試流程已略過%s區域。" % _region_display_name(target_region))
	_update_test_skip_region_button()

func _show_status(message: String) -> void:
	if is_instance_valid(status_label):
		status_label.text = message
		_clear_status_after_delay(message)

func _clear_status_after_delay(expected_message: String) -> void:
	await get_tree().create_timer(2.5).timeout
	if is_instance_valid(status_label) and status_label.text == expected_message:
		status_label.text = ""

func _region_display_name(region_id: String) -> String:
	var names := {"supermarket": "超市", "outdoor": "社區街道", "residential": "住宅區", "school": "學校", "community_center": "里民活動中心", "central_shelter": "中央避難所"}
	return String(names.get(region_id, region_id))

# Route the ground lights around the command building and through its entrance.
func _central_guide_target(from: Vector3, target: Vector3) -> Vector3:
	var building := Rect2(Vector2(91.7, 141.7), Vector2(24.6, 18.6))
	var start := Vector2(from.x, from.z)
	var end := Vector2(target.x, target.z)
	var entrance := Vector3(104, 0, 139.5)
	var start_inside := building.has_point(start)
	var end_inside := building.has_point(end)
	if start_inside and not end_inside:
		return entrance
	if end_inside and not start_inside:
		if from.distance_to(entrance) > 2.2:
			target = entrance
			end = Vector2(target.x, target.z)
		else:
			return target
	if start_inside or not _guide_segment_hits_building(start, end, building):
		return target
	var corners := [
		Vector2(89.5, 139.5), Vector2(118.5, 139.5),
		Vector2(89.5, 162.5), Vector2(118.5, 162.5)
	]
	var nodes: Array[Vector2] = [start, end]
	nodes.append_array(corners)
	var distances: Array[float] = []
	var previous: Array[int] = []
	var visited: Array[bool] = []
	for _i in range(nodes.size()):
		distances.append(INF)
		previous.append(-1)
		visited.append(false)
	distances[0] = 0.0
	for _step in range(nodes.size()):
		var best := -1
		for i in range(nodes.size()):
			if not visited[i] and (best < 0 or distances[i] < distances[best]):
				best = i
		if best < 0 or distances[best] == INF:
			break
		if best == 1:
			break
		visited[best] = true
		for j in range(nodes.size()):
			if visited[j] or j == best or _guide_segment_hits_building(nodes[best], nodes[j], building):
				continue
			var distance := distances[best] + nodes[best].distance_to(nodes[j])
			if distance < distances[j]:
				distances[j] = distance
				previous[j] = best
	if previous[1] < 0:
		return target
	var waypoint := 1
	while previous[waypoint] > 0:
		waypoint = previous[waypoint]
	var point := nodes[waypoint]
	return Vector3(point.x, 0, point.y)

func _guide_segment_hits_building(a: Vector2, b: Vector2, rect: Rect2) -> bool:
	var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for i in range(4):
		if Geometry2D.segment_intersects_segment(a, b, corners[i], corners[(i + 1) % 4]) != null:
			return true
	return false
