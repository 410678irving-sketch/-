extends CharacterBody3D
class_name MonsterAI

enum State { PATROL, ALERT, CHASE, SEARCH, RETURN }

@export var patrol_speed := 1.3
@export_range(0.1, 1.5, 0.05) var chase_speed_ratio := 0.9
@export var detection_range := 9.5
@export var sound_detection_range := 0.0
@export var full_3d_movement := false
@export var touch_damage := 20
@export var alert_duration := 0.8
@export var chase_duration := 14.0
@export var search_duration := 6.0
@export_range(0.0, 1.0) var hiding_spot_find_chance := 0.3
@export var start_dormant := false
@export var patrol_points: Array[Vector3] = []
@export var bark_lines: PackedStringArray = PackedStringArray(["快吃三色豆!!!", "你看起來也像一道配菜。", "玉米、豌豆、紅蘿蔔，少一樣都不行！"])
@export var bark_interval_min := 12.0
@export var bark_interval_max := 24.0
@export var bark_duration := 3.2

@onready var damage_zone: Area3D = $DamageZone

var player: CharacterBody3D
var current_state: State = State.PATROL
var state_name := "巡邏"
var last_known_player_position := Vector3.ZERO
var patrol_index := 0
var state_timer := 0.0
var chase_time_left := 0.0
var search_target := Vector3.ZERO
var hiding_spot_checked := false
var gravity := 20.0
var bark_timer := 0.0
var bark_visible_time := 0.0
var bark_label: Label3D

func _ready() -> void:
	add_to_group("monsters")
	player = get_tree().get_first_node_in_group("player") as CharacterBody3D
	if patrol_points.is_empty():
		patrol_points = [global_position, global_position + Vector3(4.0, 0.0, 0.0), global_position + Vector3(4.0, 0.0, 3.0), global_position + Vector3(0.0, 0.0, 3.0)]
	last_known_player_position = global_position
	_build_creature_visuals()
	_build_bark_bubble()
	bark_timer = randf_range(bark_interval_min, bark_interval_max)
	_change_state(State.PATROL)
	if start_dormant:
		set_physics_process(false)

func activate_tutorial() -> void:
	start_dormant = false
	bark_timer = randf_range(2.0, 5.0)
	set_physics_process(true)
	set_process(true)

func _process(delta: float) -> void:
	if start_dormant and not is_physics_processing():
		_set_bark_visible(false)
		return
	if bark_visible_time > 0.0:
		bark_visible_time = maxf(0.0, bark_visible_time - delta)
		if bark_visible_time <= 0.0:
			_set_bark_visible(false)
	else:
		bark_timer -= delta
		if bark_timer <= 0.0:
			_show_random_bark()
	_update_bark_visibility()

func _build_bark_bubble() -> void:
	bark_label = Label3D.new()
	bark_label.name = "MonsterAirSpeech"
	bark_label.position = Vector3(0.0, 2.25, 0.0)
	bark_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bark_label.font_size = 42
	bark_label.pixel_size = 0.005
	bark_label.outline_size = 8
	bark_label.outline_modulate = Color("10130c")
	bark_label.modulate = Color("f1ebc9")
	bark_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bark_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bark_label.visible = false
	add_child(bark_label)

func _show_random_bark() -> void:
	if bark_lines.is_empty() or not is_instance_valid(bark_label):
		bark_timer = randf_range(bark_interval_min, bark_interval_max)
		return
	bark_label.text = bark_lines[randi_range(0, bark_lines.size() - 1)]
	bark_visible_time = bark_duration
	bark_timer = randf_range(bark_interval_min, bark_interval_max)
	_set_bark_visible(true)

func _set_bark_visible(value: bool) -> void:
	if is_instance_valid(bark_label):
		bark_label.visible = value

func _update_bark_visibility() -> void:
	if not is_instance_valid(bark_label) or bark_visible_time <= 0.0:
		return
	var modal_open := is_instance_valid(player) and (bool(player.get("map_open")) or bool(player.get("inventory_open")) or bool(player.get("is_in_interaction_cutscene")))
	bark_label.visible = not modal_open

func _cleanup_bark_bubble() -> void:
	if is_instance_valid(bark_label):
		bark_label.queue_free()

func _physics_process(delta: float) -> void:
	# Hidden or dormant monsters must never move or damage the player.
	if start_dormant or not is_visible_in_tree():
		velocity = Vector3.ZERO
		return
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as CharacterBody3D
		return
	if bool(player.get("inventory_open")) or bool(player.get("is_solving_puzzle")) or bool(player.get("is_in_interaction_cutscene")) or bool(player.get("map_open")):
		velocity = Vector3.ZERO
		return
	for room in get_tree().get_nodes_in_group("safe_rooms"):
		var room_local: Vector3 = room.to_local(global_position)
		if absf(room_local.x) <= 2.6 and absf(room_local.z) <= 2.3 and room_local.y >= -0.5 and room_local.y <= 3.0:
			room_local.x = 2.9 if room_local.x >= 0.0 else -2.9
			global_position = room.to_global(room_local)
			velocity = Vector3.ZERO
			break
	if bool(player.get("is_in_safe_room")):
		if current_state != State.RETURN and current_state != State.PATROL:
			_change_state(State.RETURN)
		if current_state == State.PATROL:
			# A safe player cannot be pursued, but the creature should still roam
			# its patrol route outside the safe-room boundary.
			_update_patrol(delta)
		else:
			_update_return(delta)
		if not full_3d_movement and not is_on_floor():
			velocity.y -= gravity * delta
		elif not full_3d_movement:
			velocity.y = 0.0
		move_and_slide()
		return
	var can_see_player := _can_see_player()
	var can_hear_player := _can_hear_player()
	if can_see_player:
		last_known_player_position = player.global_position
		if current_state == State.PATROL or current_state == State.RETURN or current_state == State.SEARCH:
			_change_state(State.ALERT)
	elif can_hear_player:
		last_known_player_position = player.global_position
		if current_state == State.PATROL or current_state == State.RETURN or current_state == State.SEARCH:
			_change_state(State.ALERT)
	elif current_state == State.CHASE:
		_change_state(State.SEARCH)

	match current_state:
		State.PATROL:
			_update_patrol(delta)
		State.ALERT:
			if full_3d_movement:
				velocity = Vector3.ZERO
			else:
				velocity.x = 0.0
				velocity.z = 0.0
			state_timer -= delta
			if state_timer <= 0.0:
				chase_time_left = chase_duration
				_change_state(State.CHASE)
		State.CHASE:
			_update_chase(delta, can_see_player)
		State.SEARCH:
			_update_search(delta)
		State.RETURN:
			_update_return(delta)

	if full_3d_movement:
		pass
	elif not is_on_floor():
		velocity.y -= gravity * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0
	move_and_slide()
	if player and damage_zone.overlaps_body(player) and _can_apply_contact():
		player.call("receive_monster_contact", touch_damage)

func _can_apply_contact() -> bool:
	if start_dormant or not is_visible_in_tree() or not is_instance_valid(player):
		return false
	# The animated model must be present and visible as well as the physics body.
	var has_visible_model := false
	for child in get_children():
		if child is Node3D and String(child.name).ends_with("Visuals") and (child as Node3D).is_visible_in_tree():
			has_visible_model = true
			break
	if not has_visible_model:
		return false
	# A touch sphere can extend through a wall. Block damage through solid scenery.
	var contact_origin := damage_zone.global_position
	var target := player.global_position + Vector3.UP * 0.9
	var query := PhysicsRayQueryParameters3D.create(contact_origin, target, 1)
	query.exclude = [get_rid(), player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func add_otherworld_presence() -> void:
	# A restrained local glow makes the creature readable in the red fog.
	if has_node("OtherworldPresence"):
		return
	var light := OmniLight3D.new()
	light.name = "OtherworldPresence"
	light.position = Vector3(0.0, 0.9, 0.0)
	light.light_color = Color("d77b60")
	light.light_energy = 0.5
	light.omni_range = 3.0
	light.shadow_enabled = false
	add_child(light)

func _update_patrol(delta: float) -> void:
	if patrol_points.is_empty():
		velocity = Vector3.ZERO if full_3d_movement else Vector3(0.0, velocity.y, 0.0)
		return
	var target: Vector3 = patrol_points[patrol_index]
	_move_toward(target, patrol_speed, delta)
	if _distance_to_target(target) < 0.55:
		patrol_index = (patrol_index + 1) % patrol_points.size()

func _update_chase(delta: float, can_see_player: bool) -> void:
	chase_time_left -= delta
	if can_see_player:
		_move_toward(player.global_position, _get_chase_speed(), delta)
	else:
		_move_toward(last_known_player_position, patrol_speed, delta)
	if chase_time_left <= 0.0:
		_change_state(State.SEARCH)

func _get_chase_speed() -> float:
	var student_walk_speed := float(player.get("walk_speed")) if player != null else 3.4
	return student_walk_speed * chase_speed_ratio

func _update_search(delta: float) -> void:
	state_timer -= delta
	if _distance_to_target(search_target) > 0.65:
		_move_toward(search_target, patrol_speed, delta)
	else:
		if full_3d_movement:
			velocity = Vector3.ZERO
		else:
			velocity.x = 0.0
			velocity.z = 0.0
		_try_find_hidden_player()
	if state_timer <= 0.0:
		_change_state(State.RETURN)

func _update_return(delta: float) -> void:
	if patrol_points.is_empty():
		_change_state(State.PATROL)
		return
	var home: Vector3 = patrol_points[patrol_index]
	if _distance_to_target(home) < 0.7:
		_change_state(State.PATROL)
	else:
		_move_toward(home, patrol_speed, delta)

func _move_toward(target: Vector3, speed: float, delta: float) -> void:
	var direction := target - global_position
	if not full_3d_movement:
		direction.y = 0.0
	if direction.length_squared() < 0.02:
		velocity.x = 0.0
		velocity.y = 0.0 if full_3d_movement else velocity.y
		velocity.z = 0.0
		return
	direction = direction.normalized()
	if full_3d_movement:
		velocity = direction * speed
	else:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	var horizontal_direction := Vector2(direction.x, direction.z)
	if horizontal_direction.length_squared() > 0.01:
		var target_rotation := atan2(-direction.x, -direction.z)
		rotation.y = lerp_angle(rotation.y, target_rotation, minf(delta * 7.0, 1.0))

func _distance_to_target(target: Vector3) -> float:
	return global_position.distance_to(target) if full_3d_movement else Vector2(global_position.x - target.x, global_position.z - target.z).length()

func _can_see_player() -> bool:
	if bool(player.get("is_hiding")) or bool(player.get("san_collapsed")) or float(player.get("contact_cooldown_left")) > 0.0:
		return false
	var eye_position := global_position + Vector3(0.0, 1.2, 0.0)
	var player_position := player.global_position + Vector3(0.0, 1.0, 0.0)
	if eye_position.distance_to(player_position) > detection_range:
		return false
	var query := PhysicsRayQueryParameters3D.create(eye_position, player_position)
	query.collision_mask = 1
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty()

func _can_hear_player() -> bool:
	if sound_detection_range <= 0.0 or not is_instance_valid(player):
		return false
	if bool(player.get("is_hiding")) or bool(player.get("san_collapsed")) or bool(player.get("is_solving_puzzle")):
		return false
	if global_position.distance_to(player.global_position) > sound_detection_range:
		return false
	return player.velocity.length() >= 1.15

func _try_find_hidden_player() -> void:
	if hiding_spot_checked or not bool(player.get("is_hiding")):
		return
	var spot := player.get("current_hiding_spot") as HidingSpot
	if spot == null or not spot.monster_can_find_player or global_position.distance_to(spot.global_position) > 2.4:
		return
	hiding_spot_checked = true
	if randf() <= hiding_spot_find_chance:
		player.call("exit_hiding")
		last_known_player_position = player.global_position
		chase_time_left = chase_duration
		_change_state(State.CHASE)

func _change_state(next_state: State) -> void:
	current_state = next_state
	match current_state:
		State.PATROL:
			state_name = "巡邏"
		State.ALERT:
			state_name = "警戒"
			state_timer = alert_duration
		State.CHASE:
			state_name = "追逐"
		State.SEARCH:
			state_name = "搜尋"
			state_timer = search_duration
			search_target = last_known_player_position
			hiding_spot_checked = false
		State.RETURN:
			state_name = "返回巡邏"
			patrol_index = _nearest_patrol_point()

func _nearest_patrol_point() -> int:
	var nearest_index := 0
	var nearest_distance := INF
	for index in range(patrol_points.size()):
		var point: Vector3 = patrol_points[index]
		var distance := global_position.distance_squared_to(point)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_index = index
	return nearest_index

func _build_creature_visuals() -> void:
	_build_food_creature_visuals()

func _build_food_creature_visuals() -> void:
	var visuals := Node3D.new()
	visuals.name = "FoodCreatureVisuals"
	visuals.scale = Vector3(0.72, 1.0, 0.82)
	add_child(visuals)
	var corn := Color("d4a92f")
	var corn_light := Color("f2d66d")
	var pea_dark := Color("315d39")
	var pea_light := Color("638e48")
	var carrot := Color("c95c36")
	var green := Color("537b46")
	_add_sphere(visuals, "CornCore", Vector3(0.0, 0.96, 0.0), Vector3(0.78, 1.18, 0.72), 0.46, corn)
	_add_sphere(visuals, "CornShoulderHuskLeft", Vector3(-0.23, 0.72, 0.0), Vector3(0.54, 1.0, 0.52), 0.37, Color("718342"))
	_add_sphere(visuals, "CornShoulderHuskRight", Vector3(0.23, 0.73, -0.01), Vector3(0.54, 1.0, 0.52), 0.37, Color("7c8d3e"))
	# Individual kernels make the corn core read clearly at normal play distance.
	for row in range(5):
		for column in range(5):
			var x := (float(column) - 2.0) * 0.105
			var y := 0.62 + float(row) * 0.15
			var z := -0.327 - (1.0 - absf(x) * 2.0) * 0.028
			var kernel_color := corn_light if (row + column) % 3 == 0 else Color("e4bd45")
			_add_sphere(visuals, "CornKernel_%02d_%02d" % [row, column], Vector3(x, y, z), Vector3(0.38, 0.48, 0.22), 0.052, kernel_color)

	# Two glossy pea pods with dimples and a small highlight.
	_add_sphere(visuals, "PeaClusterLeft", Vector3(-0.43, 0.77, -0.025), Vector3(0.88, 0.88, 0.9), 0.37, pea_dark)
	_add_sphere(visuals, "PeaClusterRight", Vector3(0.43, 1.12, -0.04), Vector3(0.88, 0.9, 0.92), 0.34, pea_light)
	_add_sphere(visuals, "PeaDimpleLeft", Vector3(-0.47, 0.79, -0.344), Vector3(0.34, 0.34, 0.25), 0.08, Color("274b31"))
	_add_sphere(visuals, "PeaDimpleRight", Vector3(0.39, 1.14, -0.348), Vector3(0.30, 0.32, 0.22), 0.07, Color("436b39"))
	_add_sphere(visuals, "PeaShineLeft", Vector3(-0.55, 0.93, -0.32), Vector3(0.38, 0.65, 0.25), 0.035, Color("a6bd69"))
	_add_sphere(visuals, "PeaShineRight", Vector3(0.32, 1.28, -0.33), Vector3(0.34, 0.58, 0.24), 0.03, Color("b0c76f"))

	# A tapered carrot tip and leafy crown complete the vegetable silhouette.
	var carrot_tip := _add_tapered_carrot(visuals)
	carrot_tip.position = Vector3(0.02, 1.62, -0.035)
	_add_sphere(visuals, "CarrotRoot", Vector3(0.02, 1.48, -0.02), Vector3(0.88, 0.94, 0.82), 0.24, carrot)
	for leaf_index in range(5):
		var angle := TAU * float(leaf_index) / 5.0
		var leaf := _add_sphere(visuals, "CarrotLeaf_%02d" % leaf_index, Vector3(sin(angle) * 0.12, 1.94 + float(leaf_index % 2) * 0.035, cos(angle) * 0.08), Vector3(0.36, 1.5, 0.3), 0.11, green)
		leaf.rotation.z = -0.4 + sin(angle) * 0.5

	# Large, readable face: ivory eyes, dark pupils, brows and a crooked mouth.
	_add_sphere(visuals, "EyeWhiteLeft", Vector3(-0.145, 1.13, -0.356), Vector3(0.78, 1.0, 0.55), 0.105, Color("f4e9cc"))
	_add_sphere(visuals, "EyeWhiteRight", Vector3(0.135, 1.18, -0.36), Vector3(0.74, 0.93, 0.55), 0.098, Color("f4e9cc"))
	_add_sphere(visuals, "PupilLeft", Vector3(-0.125, 1.12, -0.406), Vector3.ONE, 0.052, Color("161d19"))
	_add_sphere(visuals, "PupilRight", Vector3(0.151, 1.16, -0.407), Vector3.ONE, 0.048, Color("161d19"))
	_add_sphere(visuals, "EyeGlintLeft", Vector3(-0.142, 1.145, -0.45), Vector3.ONE, 0.016, Color("ffffff"))
	_add_sphere(visuals, "EyeGlintRight", Vector3(0.135, 1.185, -0.45), Vector3.ONE, 0.014, Color("ffffff"))
	var brow_left := _add_sphere(visuals, "BrowLeft", Vector3(-0.15, 1.29, -0.35), Vector3(1.7, 0.3, 0.4), 0.06, pea_dark)
	var brow_right := _add_sphere(visuals, "BrowRight", Vector3(0.14, 1.31, -0.35), Vector3(1.6, 0.28, 0.4), 0.055, pea_dark)
	brow_left.rotation.z = 0.18
	brow_right.rotation.z = -0.24
	_add_sphere(visuals, "CrookedMouth", Vector3(0.035, 0.96, -0.39), Vector3(0.96, 0.38, 0.25), 0.085, Color("392324"))
	_add_sphere(visuals, "Tooth", Vector3(0.055, 0.989, -0.421), Vector3(0.62, 0.48, 0.23), 0.032, Color("efe2bd"))
	_add_sphere(visuals, "CheekLeft", Vector3(-0.27, 0.99, -0.332), Vector3(0.65, 0.48, 0.25), 0.052, Color("c97150"))
	_add_sphere(visuals, "CheekRight", Vector3(0.27, 1.02, -0.332), Vector3(0.62, 0.46, 0.25), 0.048, Color("c97150"))

	# Short vine arms and root-like feet add a clear full-body silhouette.
	for side in [-1.0, 1.0]:
		var arm := _add_sphere(visuals, "VineArm", Vector3(side * 0.48, 0.68, 0.0), Vector3(0.42, 1.25, 0.42), 0.12, green)
		arm.rotation.z = side * -0.42
		_add_sphere(visuals, "VineHand", Vector3(side * 0.62, 0.39, -0.015), Vector3(0.9, 0.82, 0.78), 0.095, pea_light)
		_add_sphere(visuals, "RootFoot", Vector3(side * 0.22, 0.12, -0.015), Vector3(1.2, 0.64, 1.55), 0.12, Color("524831"))

func _add_tapered_carrot(parent: Node3D) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.025
	mesh.bottom_radius = 0.19
	mesh.height = 0.48
	mesh.radial_segments = 16
	var instance := MeshInstance3D.new()
	instance.name = "CarrotTaper"
	instance.mesh = mesh
	instance.material_override = _creature_material(Color("bb4d31"), 0.24)
	instance.rotation.x = -0.16
	parent.add_child(instance)
	return instance

func _add_sphere(parent: Node3D, node_name: String, location: Vector3, scale_value: Vector3, radius: float, tint: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = node_name
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	node.mesh = mesh
	node.position = location
	node.scale = scale_value
	node.material_override = _creature_material(tint, 0.68)
	parent.add_child(node)
	return node

func _creature_material(tint: Color, roughness_value: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = roughness_value
	return material

