extends CharacterBody3D

signal gameplay_action(action_name: String)
signal otherworld_transition_requested(region_id: String, problem_id: String)

@export var walk_speed := 3.4
@export var sprint_speed := 5.8
@export var crouch_speed := 1.8
@export var mouse_sensitivity := 0.000455
@export var turn_speed := 4.0
@export var gravity := 20.0
@export var interaction_distance := 2.15

const STANDING_HEIGHT := 1.8
const CROUCHING_HEIGHT := 1.1
const CROUCHED_VISUAL_SCALE := 0.62
const BODY_VISUAL_BASE_Y := 0.86
const CAMERA_STANDING_HEIGHT := 1.55
const CAMERA_CROUCHING_HEIGHT := 1.0
const MAP_DISPLAY_SCRIPT := preload("res://scripts/map/map_display.gd")
const TOUCH_CONTROLS_SCRIPT := preload("res://scripts/ui/touch_controls.gd")
const INVENTORY_GRID_SCRIPT := preload("res://scripts/player/inventory_grid_view.gd")
const INTERACTION_CUTSCENE_SCRIPT := preload("res://scripts/ui/interaction_cutscene.gd")
const NPC_DIALOGUE_SCRIPT := preload("res://scripts/ui/npc_dialogue_panel.gd")
const CITY_NPC_DIALOGUE_SCRIPT := preload("res://scripts/ui/city_npc_bubble.gd")
const INVENTORY_PICKUP_SCENE := preload("res://scenes/items/inventory_pickup.tscn")
const FLASHLIGHT_MIST_SHADER := preload("res://scripts/player/flashlight_mist.gdshader")

@onready var body_collision: CollisionShape3D = $CollisionShape3D
@onready var body_visual: Node3D = $BodyVisual
@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
@onready var inventory: PlayerInventory = $Inventory
@onready var flashlight: SpotLight3D = $CameraPivot/SpringArm3D/Camera3D/Flashlight

var map_state: MapProgress
var san_manager: SanManager
var mini_map: Control
var full_map_control: Control
var san_overlay: ColorRect
var san_label: Label
var collapse_panel: CenterContainer
var is_crouching := false
var has_flashlight := false
var is_hiding := false
var map_open := false
var inventory_open := false
var is_solving_puzzle := false
var is_in_interaction_cutscene := false
var active_npc_dialogue: Control
var san_collapsed := false
var contact_cooldown_left := 0.0
var current_hiding_spot: HidingSpot
var saved_camera_transform: Transform3D
var saved_spring_length := 4.2
var hiding_view_yaw := 0.0
var hiding_view_pitch := 0.0
var prompt_label: Label
var notice_label: Label
var mission_panel: PanelContainer
var mission_label: Label
var inventory_label: Label
var inventory_panel: PanelContainer
var inventory_grid_view: Control
var inventory_selection_status: Label
var inventory_action_button: Button
var inventory_discard_button: Button
var arranging_inventory_item := ""
var save_panel: PanelContainer
var save_status: Label
var save_selection_hint: Label
var save_buttons: Array[Button] = []
var save_selected_index := 0
var save_history_page := -1
var is_in_safe_room := false
var safe_room_ids: Array[String] = []
var safe_room_san_accumulator := 0.0
var last_san_value := SanManager.MAX_SAN
var touch_controls: Control
var touch_device := false
var notice_time_left := 0.0
var reverse_view := false
var last_movement_intent := Vector2.ZERO
var movement_reference_yaw := 0.0
var movement_reference_initialized := false
var backward_turn_pending := false
var backward_camera_yaw := 0.0

func _ready() -> void:
	add_to_group("player")
	# Keep the player's capsule active against world geometry at runtime.
	collision_layer = 2
	collision_mask = 1
	safe_margin = 0.04
	body_collision.disabled = false
	map_state = get_node("/root/WorldMap") as MapProgress
	san_manager = get_node("/root/SANManager") as SanManager
	last_san_value = san_manager.current_san
	_setup_input_actions()
	_build_flashlight_mist()
	_build_hud()
	_build_mission_hud()
	map_state.map_changed.connect(_refresh_mission_hud)
	map_state.ensure_objective()
	touch_device = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	inventory.contents_changed.connect(_refresh_inventory)
	san_manager.san_changed.connect(_on_san_changed)
	san_manager.san_depleted.connect(_on_san_depleted)
	san_manager.tutorial_guard_triggered.connect(_on_tutorial_guard_triggered)
	_apply_stance(false)
	saved_spring_length = spring_arm.spring_length
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh_inventory()
	get_node("/root/SaveSystem").call("register_initial_checkpoint", self)
	_update_san_hud(san_manager.current_san, SanManager.MAX_SAN, san_manager.get_state_name())

func _build_flashlight_mist() -> void:
	# Soft light scattering remains available in the web-compatible renderer.
	flashlight.light_volumetric_fog_energy = 1.5
	var beam := MeshInstance3D.new()
	beam.name = "MistLightScattering"
	var cone := CylinderMesh.new()
	cone.top_radius = 0.025
	cone.bottom_radius = 5.8
	cone.height = 10.0
	cone.radial_segments = 40
	cone.rings = 4
	cone.cap_top = false
	cone.cap_bottom = false
	beam.mesh = cone
	beam.rotation.x = PI * 0.5
	beam.position.z = -5.0
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = FLASHLIGHT_MIST_SHADER
	beam.material_override = material
	flashlight.add_child(beam)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _input(event: InputEvent) -> void:
	if is_hiding and not is_in_interaction_cutscene:
		if event is InputEventMouseMotion:
			_rotate_hiding_view(event.relative)
		elif event is InputEventScreenDrag and event.position.x >= get_viewport().get_visible_rect().size.x * 0.35:
			_rotate_hiding_view(event.relative)
	# The focused inventory controls can consume Tab for focus navigation before
	# _unhandled_input sees it, so close the bag at the earliest input stage.
	if san_collapsed or is_in_interaction_cutscene or not inventory_open:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB:
		_toggle_inventory()
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if san_collapsed or is_in_interaction_cutscene:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if is_instance_valid(active_npc_dialogue):
				active_npc_dialogue.call("_close_panel")
			elif save_panel.visible:
				_close_save_menu()
			elif map_open:
				_toggle_map()
			elif inventory_open:
				_toggle_inventory()
			else:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_viewport().set_input_as_handled()
			return
		if is_instance_valid(active_npc_dialogue):
			if event.keycode == KEY_E and active_npc_dialogue.has_method("advance_dialogue"):
				active_npc_dialogue.call("advance_dialogue")
			get_viewport().set_input_as_handled()
			return
		if save_panel.visible:
			match event.keycode:
				KEY_LEFT, KEY_RIGHT:
					if save_history_page >= 0:
						_change_save_history_page(-1 if event.keycode == KEY_LEFT else 1)
					get_viewport().set_input_as_handled()
					return
				KEY_UP:
					_move_save_selection(-1)
				KEY_DOWN:
					_move_save_selection(1)
				KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
					_activate_save_option(save_selected_index)
				_:
					return
			get_viewport().set_input_as_handled()
			return
		if inventory_open:
			match event.keycode:
				KEY_UP:
					if arranging_inventory_item != "":
						inventory_grid_view.call("move_arranged_item", Vector2i.UP)
					else:
						inventory_grid_view.call("select_relative", Vector2i.UP)
				KEY_DOWN:
					if arranging_inventory_item != "":
						inventory_grid_view.call("move_arranged_item", Vector2i.DOWN)
					else:
						inventory_grid_view.call("select_relative", Vector2i.DOWN)
				KEY_LEFT:
					if arranging_inventory_item != "":
						inventory_grid_view.call("move_arranged_item", Vector2i.LEFT)
					else:
						inventory_grid_view.call("select_relative", Vector2i.LEFT)
				KEY_RIGHT:
					if arranging_inventory_item != "":
						inventory_grid_view.call("move_arranged_item", Vector2i.RIGHT)
					else:
						inventory_grid_view.call("select_relative", Vector2i.RIGHT)
				KEY_R:
					if arranging_inventory_item != "":
						inventory_grid_view.call("rotate_arranged_item")
				KEY_DELETE, KEY_BACKSPACE:
					if arranging_inventory_item == "":
						_discard_selected_inventory_item()
				KEY_TAB:
					_toggle_inventory()
				KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
					if arranging_inventory_item != "":
						_finish_inventory_arrangement()
					else:
						_activate_selected_inventory_item()
				_:
					return
			get_viewport().set_input_as_handled()
			return
		if is_solving_puzzle:
			if get_viewport().gui_get_focus_owner() is LineEdit:
				return
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("interact"):
			gameplay_action.emit("interact")
			attempt_interaction()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("inventory"):
			gameplay_action.emit("inventory")
			_toggle_inventory()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("flashlight"):
			gameplay_action.emit("flashlight")
			_toggle_flashlight()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("map"):
			gameplay_action.emit("map")
			_toggle_map()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("sprint"):
			gameplay_action.emit("sprint")
		elif event.is_action_pressed("crouch"):
			gameplay_action.emit("crouch")
		elif event.is_action_pressed("switch_view"):
			_toggle_view_direction()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("touch_controls"):
			touch_controls.call("_toggle_controls")

func _process(delta: float) -> void:
	map_state.set_player_position(global_position)
	_refresh_mission_hud()
	_update_safe_room_membership()
	contact_cooldown_left = maxf(0.0, contact_cooldown_left - delta)
	if is_in_safe_room and not san_collapsed and san_manager.current_san < SanManager.MAX_SAN:
		safe_room_san_accumulator += delta * 8.0
		if safe_room_san_accumulator >= 1.0:
			var recover := int(safe_room_san_accumulator)
			safe_room_san_accumulator -= recover
			san_manager.restore(recover)
	if not inventory_open and not map_open and not is_hiding:
		_update_interaction_prompt()
	if notice_time_left > 0.0:
		notice_time_left -= delta
		if notice_time_left <= 0.0:
			notice_label.text = ""

func _physics_process(delta: float) -> void:
	var puzzle_movement_locked := is_solving_puzzle and not _is_in_otherworld_lesson()
	if san_collapsed or is_hiding or inventory_open or map_open or save_panel.visible or is_in_interaction_cutscene or puzzle_movement_locked:
		velocity = Vector3.ZERO
		return
	var wants_to_crouch := Input.is_action_pressed("crouch")
	if wants_to_crouch:
		_apply_stance(true)
	elif is_crouching and _can_stand():
		_apply_stance(false)

	var movement := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var camera_heading_yaw := camera_pivot.global_rotation.y
	var camera_needs_initial_alignment := not movement_reference_initialized
	if not movement_reference_initialized or movement.distance_to(last_movement_intent) > 0.1:
		movement_reference_yaw = camera_heading_yaw
		last_movement_intent = movement
		movement_reference_initialized = true
	var camera_forward := Vector3(-sin(movement_reference_yaw), 0.0, -cos(movement_reference_yaw))
	var camera_right := Vector3(cos(movement_reference_yaw), 0.0, -sin(movement_reference_yaw))
	var direction := (camera_right * movement.x - camera_forward * movement.y).normalized()
	var returning_forward_from_backward := movement.y < -0.1 and backward_turn_pending
	if direction.length_squared() > 0.01:
		var desired_yaw := movement_reference_yaw + PI if movement.y > 0.1 else atan2(-direction.x, -direction.z)
		if movement.y > 0.1:
			# Capture the camera's original world direction once, then turn the player toward it.
			if not backward_turn_pending:
				backward_camera_yaw = camera_heading_yaw
			rotation.y = backward_camera_yaw + PI
			backward_turn_pending = true
		elif returning_forward_from_backward:
			# Snap directly back to the stored forward direction; do not pan the camera.
			rotation.y = desired_yaw
			backward_turn_pending = false
		else:
			rotation.y = lerp_angle(rotation.y, desired_yaw, minf(delta * turn_speed, 1.0))
		# Capture the world-space movement direction once per input change. This
		# avoids feeding camera rotation back into the movement vector every frame.
	# Camera stays locked to the original world direction for the entire back-turn cycle.
	if backward_turn_pending or returning_forward_from_backward:
		camera_pivot.global_rotation.y = backward_camera_yaw
	elif camera_needs_initial_alignment or (direction.length_squared() > 0.01 and movement.y <= 0.1):
		camera_pivot.global_rotation.y = global_rotation.y + (PI if reverse_view else 0.0)
	var speed := crouch_speed if is_crouching else sprint_speed if Input.is_action_pressed("sprint") else walk_speed
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0
	move_and_slide()
	if is_crouching and direction.length_squared() > 0.01:
		for candidate in get_tree().get_nodes_in_group("game_interactables"):
			var shelter := candidate as HidingSpot
			if shelter != null and shelter.try_auto_enter(self, direction):
				break

func _is_in_otherworld_lesson() -> bool:
	var manager := get_tree().get_first_node_in_group("world_zone_manager")
	if not is_instance_valid(manager):
		return false
	var otherworld := manager.get("active_otherworld") as Node
	return is_instance_valid(otherworld)
	map_state.set_player_position(global_position)

func _toggle_view_direction() -> void:
	reverse_view = not reverse_view
	camera_pivot.rotation.y = PI if reverse_view else 0.0
	movement_reference_initialized = false
	gameplay_action.emit("view_toggle")

func touch_switch_view() -> void:
	_toggle_view_direction()

func set_touch_action(action: StringName, pressed: bool) -> void:
	if not InputMap.has_action(action):
		return
	if pressed:
		Input.action_press(action)
	else:
		Input.action_release(action)
	if pressed and action == "sprint":
		gameplay_action.emit("sprint")
	elif pressed and action == "crouch":
		gameplay_action.emit("crouch")

func touch_interact() -> void:
	gameplay_action.emit("interact")
	attempt_interaction()

func touch_inventory() -> void:
	gameplay_action.emit("inventory")
	_toggle_inventory()

func touch_map() -> void:
	gameplay_action.emit("map")
	_toggle_map()

func touch_flashlight() -> void:
	gameplay_action.emit("flashlight")
	_toggle_flashlight()

func touch_close() -> void:
	if save_panel.visible:
		_close_save_menu()
	elif map_open:
		_toggle_map()
	elif inventory_open:
		_toggle_inventory()
	else:
		Input.action_release("sprint")
		Input.action_release("crouch")

func attempt_interaction() -> void:
	if is_in_interaction_cutscene:
		return
	if is_hiding:
		if is_instance_valid(current_hiding_spot):
			_start_interaction_cutscene(current_hiding_spot)
		else:
			exit_hiding()
		return
	if san_collapsed or inventory_open or map_open or is_solving_puzzle:
		return
	var query := PhysicsRayQueryParameters3D.create(
		camera.global_position,
		camera.global_position - camera.global_basis.z * interaction_distance
	)
	query.collision_mask = 5
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var target := _resolve_interactable(hit.collider) if not hit.is_empty() else null
	if target == null:
		target = _find_nearby_interactable()
	if target:
		var cutscene := target.get_interaction_cutscene(self)
		if cutscene.is_empty():
			target.interact(self)
			_update_interaction_prompt()
		else:
			_start_interaction_cutscene(target, cutscene)

func open_npc_dialogue(npc: Node) -> void:
	if is_solving_puzzle or san_collapsed or inventory_open or map_open or not is_instance_valid(npc):
		return
	is_solving_puzzle = true
	gameplay_action.emit("dialogue_open")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	active_npc_dialogue = Control.new()
	var is_city_npc := npc.has_method("get_dialogue_turns")
	active_npc_dialogue.name = "CityNPCDialogueBubble" if is_city_npc else "NPCDialoguePanel"
	active_npc_dialogue.set_script(CITY_NPC_DIALOGUE_SCRIPT if is_city_npc else NPC_DIALOGUE_SCRIPT)
	active_npc_dialogue.process_mode = Node.PROCESS_MODE_ALWAYS
	get_node("GameplayHUD").add_child(active_npc_dialogue)
	active_npc_dialogue.call("configure", npc)
	active_npc_dialogue.connect("closed", _on_npc_dialogue_closed)
	if is_city_npc:
		active_npc_dialogue.connect("dialogue_completed", _on_city_npc_dialogue_completed)
	else:
		active_npc_dialogue.connect("otherworld_requested", _on_otherworld_transition_requested)
		active_npc_dialogue.connect("task_completed", _on_npc_task_completed)

func _on_npc_dialogue_closed() -> void:
	is_solving_puzzle = false
	gameplay_action.emit("dialogue_close")
	if is_instance_valid(active_npc_dialogue):
		active_npc_dialogue.queue_free()
	active_npc_dialogue = null
	_update_interaction_prompt()

func _on_city_npc_dialogue_completed(npc: Node) -> void:
	if is_instance_valid(npc) and npc.has_method("mark_dialogue_completed"):
		npc.call("mark_dialogue_completed")
	var city: Node
	if is_instance_valid(npc):
		city = npc.get_parent()
	if city and city.has_method("advance_city_route"):
		city.call("advance_city_route", npc)

func _on_otherworld_transition_requested(region_id: String, problem_id: String) -> void:
	otherworld_transition_requested.emit(region_id, problem_id)
	gameplay_action.emit("otherworld_requested")
	show_notice("已觸發裡世界基礎概念教學。")

func _on_npc_task_completed(task_id: String, npc_override: Node = null) -> void:
	var completed_region := "supermarket"
	var completed_npc := npc_override
	if not is_instance_valid(completed_npc) and is_instance_valid(active_npc_dialogue):
		completed_npc = active_npc_dialogue.get("npc") as Node
	if is_instance_valid(completed_npc):
		completed_region = String(completed_npc.get("region_id"))
	var completed_question_count := map_state.mark_region_question_completed(completed_region, task_id)
	if completed_question_count < 2:
		var pending_region_names := {"supermarket": "超市", "residential": "住宅區", "school": "學校", "community_center": "畫室"}
		var next_problem_giver: SupermarketEmployee
		for candidate in get_tree().get_nodes_in_group("game_interactables"):
			if not is_instance_valid(candidate) or candidate == completed_npc or not candidate is SupermarketEmployee:
				continue
			if String(candidate.get("region_id")) == completed_region and not bool(candidate.get("completed")):
				next_problem_giver = candidate as SupermarketEmployee
				break
		var target_position: Vector3 = next_problem_giver.global_position if is_instance_valid(next_problem_giver) else (completed_npc.global_position if is_instance_valid(completed_npc) else global_position)
		var giver_name: String = next_problem_giver.npc_name if is_instance_valid(next_problem_giver) else "另一位出題者"
		map_state.set_objective("%s第一題完成：尋找%s完成第二題" % [pending_region_names.get(completed_region, "本區"), giver_name], target_position)
		show_notice("第一題完成，請到不同位置尋找本區另一位出題者。")
		gameplay_action.emit("npc_question_completed:%s" % task_id)
		return
	map_state.mark_region_completed(completed_region)
	var save_system := get_node_or_null("/root/SaveSystem") as GameSaveSystem
	if is_instance_valid(save_system):
		save_system.award_region_badge(completed_region)
	var region_names := {"supermarket": "超市", "residential": "住宅區", "school": "學校", "community_center": "畫室"}
	var region_name: String = region_names.get(completed_region, "區域")
	gameplay_action.emit("npc_task_completed:%s" % task_id)
	if map_state.is_central_shelter_unlocked():
		map_state.set_objective("前往中央避難所完成綜合挑戰", Vector3(104.0, 0.0, 143.5))
		show_notice("四區任務完成：中央避難所已開放。")
	else:
		var next_region := map_state.get_next_incomplete_region()
		var next_objectives := {
			"residential": {"text": "前往住宅區完成兩道生活問題", "position": Vector3(4.9, 0.0, 83.0)},
			"school": {"text": "前往學校完成兩道生活問題", "position": Vector3(25.5, 0.0, 90.0)},
			"community_center": {"text": "前往畫室完成兩道生活問題", "position": Vector3(119.0, 0.0, 89.0)}
		}
		if next_objectives.has(next_region):
			var next_objective: Dictionary = next_objectives[next_region]
			map_state.set_objective(String(next_objective["text"]), next_objective["position"])
		else:
			map_state.set_objective("前往社區街道，繼續尋找下一個任務", Vector3(0.0, 0.0, 78.0))
		show_notice("%s任務完成。" % region_name)
	_refresh_mission_hud()

func _start_interaction_cutscene(target: GameInteractable, cutscene: Dictionary = {}) -> void:
	if is_in_interaction_cutscene or not is_instance_valid(target):
		return
	if cutscene.is_empty():
		cutscene = target.get_interaction_cutscene(self)
	if cutscene.is_empty():
		target.interact(self)
		_update_interaction_prompt()
		return
	is_in_interaction_cutscene = true
	gameplay_action.emit("cutscene_begin")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var overlay := Control.new()
	overlay.name = "InteractionCutscene"
	overlay.set_script(INTERACTION_CUTSCENE_SCRIPT)
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_node("GameplayHUD").add_child(overlay)
	overlay.call("configure", cutscene)
	await get_tree().create_timer(3.0, true).timeout
	if is_instance_valid(target) and not san_collapsed:
		target.interact(self)
	if is_instance_valid(overlay):
		overlay.queue_free()
	is_in_interaction_cutscene = false
	gameplay_action.emit("cutscene_end")
	_update_interaction_prompt()

func enter_hiding(spot: HidingSpot) -> void:
	if san_collapsed or is_hiding or map_open or inventory_open:
		return
	is_hiding = true
	gameplay_action.emit("hide_enter")
	current_hiding_spot = spot
	saved_camera_transform = camera_pivot.transform
	saved_spring_length = spring_arm.spring_length
	spot.set_occupied(true)
	body_collision.set_deferred("disabled", true)
	await spot.animate_door(true)
	var doorway_position := spot.exit_point.global_position
	doorway_position.y = global_position.y
	var entry_tween := create_tween()
	entry_tween.set_trans(Tween.TRANS_SINE)
	entry_tween.set_ease(Tween.EASE_IN_OUT)
	entry_tween.tween_property(self, "global_position", doorway_position, 0.18)
	entry_tween.tween_property(self, "global_position", Vector3(spot.global_position.x, global_position.y, spot.global_position.z), 0.42)
	await entry_tween.finished
	body_visual.visible = false
	spot.set_occupied(true)
	await spot.animate_door(false)
	camera_pivot.position = Vector3(0.0, 0.95 if spot.crawl_shelter else 1.35, -0.05)
	hiding_view_yaw = 0.0
	hiding_view_pitch = 0.0
	camera_pivot.rotation = Vector3(0.0, PI, 0.0)
	spring_arm.spring_length = 0.32
	show_notice("躲藏中。再次按 E 離開。")
	_update_interaction_prompt()

func exit_hiding() -> void:
	if not is_hiding or current_hiding_spot == null:
		return
	var spot := current_hiding_spot
	await spot.animate_door(true)
	body_visual.visible = true
	var exit_position := spot.exit_point.global_position
	exit_position.y = global_position.y
	var exit_tween := create_tween()
	exit_tween.set_trans(Tween.TRANS_SINE)
	exit_tween.set_ease(Tween.EASE_IN_OUT)
	exit_tween.tween_property(self, "global_position", exit_position, 0.6)
	await exit_tween.finished
	spot.set_occupied(false)
	body_collision.set_deferred("disabled", false)
	set_collision_mask_value(1, true)
	await spot.animate_door(false)
	camera_pivot.transform = saved_camera_transform
	spring_arm.spring_length = saved_spring_length
	current_hiding_spot = null
	is_hiding = false
	spot.set_occupied(false)
	gameplay_action.emit("hide_exit")
	show_notice("已離開躲藏點。")
	_update_interaction_prompt()

func _rotate_hiding_view(relative_motion: Vector2) -> void:
	# A wider, mouse/touch-drag look lets players check both sides of the aisle.
	hiding_view_yaw = clampf(hiding_view_yaw - relative_motion.x * 0.0018, -1.25, 1.25)
	hiding_view_pitch = clampf(hiding_view_pitch - relative_motion.y * 0.0014, -0.28, 0.28)
	camera_pivot.rotation = Vector3(hiding_view_pitch, PI + hiding_view_yaw, 0.0)

func receive_monster_contact(damage: int) -> void:
	if san_collapsed or is_hiding or contact_cooldown_left > 0.0:
		return
	contact_cooldown_left = SanManager.CONTACT_COOLDOWN
	var previous_san := san_manager.current_san
	san_manager.apply_damage(damage)
	gameplay_action.emit("monster_contact")
	if not san_collapsed and previous_san > san_manager.current_san:
		show_notice("受到怪物驚嚇，SAN -%d。" % (previous_san - san_manager.current_san))

func _on_san_changed(current_value: int, max_value: int, state_name: String) -> void:
	var san_delta := current_value - last_san_value
	last_san_value = current_value
	_update_san_hud(current_value, max_value, state_name)
	_refresh_inventory()
	if san_delta != 0:
		_show_san_delta(san_delta)

func _on_tutorial_guard_triggered() -> void:
	var hud := get_node_or_null("GameplayHUD") as CanvasLayer
	if not is_instance_valid(hud):
		return
	var popup := Label.new()
	popup.text = "新手光環 · 已保護 SAN"
	popup.anchor_left = 0.02
	popup.anchor_top = 0.34
	popup.anchor_right = 0.38
	popup.anchor_bottom = 0.39
	popup.add_theme_font_size_override("font_size", 18)
	popup.add_theme_color_override("font_color", Color("f4d985"))
	popup.add_theme_color_override("font_outline_color", Color("101715"))
	popup.add_theme_constant_override("outline_size", 4)
	popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(popup)
	var tween := create_tween()
	tween.tween_property(popup, "modulate:a", 0.0, 0.8).set_delay(1.2)
	tween.tween_callback(popup.queue_free)

func _show_san_delta(amount: int) -> void:
	var hud := get_node_or_null("GameplayHUD") as CanvasLayer
	if hud == null:
		return
	var popup := Label.new()
	popup.name = "SANDeltaPopup_%d" % popup.get_instance_id()
	popup.text = ("+" if amount > 0 else "−") + str(absi(amount)) + " SAN"
	popup.anchor_left = 0.025
	popup.anchor_top = 0.255
	popup.anchor_right = 0.22
	popup.anchor_bottom = 0.30
	popup.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	popup.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	popup.add_theme_font_size_override("font_size", 19)
	popup.add_theme_color_override("font_color", Color("a9ed9b") if amount > 0 else Color("ffb0a4"))
	popup.add_theme_color_override("font_outline_color", Color("101715"))
	popup.add_theme_constant_override("outline_size", 4)
	popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(popup)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(popup, "position:y", popup.position.y - 22.0, 0.72).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(popup, "modulate:a", 0.0, 0.72).set_delay(0.18)
	tween.chain().tween_callback(popup.queue_free)

func _update_san_hud(current_value: int, max_value: int, state_name: String) -> void:
	if not is_instance_valid(san_label) or not is_instance_valid(san_overlay):
		return
	san_label.text = "SAN %d / %d　%s" % [current_value, max_value, state_name]
	if current_value >= 70:
		san_overlay.color = Color(0.34, 0.04, 0.16, 0.0)
	elif current_value >= 40:
		var mild_intensity := remap(float(current_value), 40.0, 69.0, 0.12, 0.035)
		san_overlay.color = Color(0.48, 0.05, 0.20, mild_intensity)
	elif current_value > 0:
		var severe_intensity := remap(float(current_value), 1.0, 39.0, 0.26, 0.13)
		san_overlay.color = Color(0.58, 0.035, 0.12, severe_intensity)
	else:
		san_overlay.color = Color(0.08, 0.025, 0.07, 0.52)

func _on_san_depleted() -> void:
	san_collapsed = true
	collapse_panel.visible = true
	var fade := create_tween()
	fade.tween_property(san_overlay, "color", Color(0.015, 0.008, 0.02, 0.92), 1.4)
	fade.tween_callback(_restore_after_collapse)

func _restore_after_collapse() -> void:
	var saves := get_node("/root/SaveSystem") as GameSaveSystem
	var restored: bool = await saves.restore_last_checkpoint(self)
	if not restored:
		# Keep the failure visible and allow a retry instead of leaving a frozen screen.
		collapse_panel.visible = false
		show_notice(String(saves.last_error) + " 請重試讀取存檔。")
		san_collapsed = false
		san_manager.reset_san(70)
		san_overlay.color.a = 0.0
func _toggle_map() -> void:
	if san_collapsed or is_hiding:
		return
	if not inventory.has_item("paper_map") and not map_state.map_unlocked:
		show_notice("先找到紙本地圖，才能查看區域資訊。")
		return
	if inventory_open:
		_toggle_inventory()
	map_open = not map_open
	if map_open:
		Input.action_release("move_forward")
		Input.action_release("move_back")
		Input.action_release("move_left")
		Input.action_release("move_right")
		Input.action_release("sprint")
	gameplay_action.emit("map_open" if map_open else "map_close")
	full_map_control.visible = map_open
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_update_interaction_prompt()

func receive_item(item_id: String, item_name: String) -> bool:
	if not inventory.add_item(item_id, item_name):
		show_notice("背包空間不足，請先使用或整理物品。")
		return false
	if item_id == "flashlight":
		has_flashlight = true
		show_notice("取得手電筒。按 F 開啟或關閉。")
	elif item_id == "paper_map":
		map_state.map_unlocked = true
		show_notice("取得紙本地圖。右上角地圖現在會顯示任務位置。")
	else:
		show_notice("取得：%s" % item_name)
	_begin_inventory_arrangement(item_id)
	return true

func show_notice(message: String) -> void:
	notice_label.text = message
	notice_time_left = 3.0

func _toggle_flashlight() -> void:
	if san_collapsed:
		return
	if not has_flashlight:
		show_notice("尚未取得手電筒。")
		return
	var turning_on := not flashlight.visible
	if turning_on and inventory.has_item("flashlight"):
		if not set_inventory_item_in_use("flashlight", true):
			return
	elif not turning_on and inventory.is_item_withdrawn("flashlight"):
		if not set_inventory_item_in_use("flashlight", false):
			show_notice("目前無法收起手電筒，請先整理背包空間。")
			return
	flashlight.visible = turning_on
	gameplay_action.emit("flashlight_on" if flashlight.visible else "flashlight_off")
	show_notice("手電筒已%s。" % ("取出並開啟" if flashlight.visible else "關閉並收回背包"))

func set_inventory_item_in_use(item_id: String, in_use: bool) -> bool:
	if in_use:
		return inventory.take_out_item(item_id)
	return inventory.put_away_item(item_id)

func _update_interaction_prompt() -> void:
	if is_hiding:
		prompt_label.text = "E 離開置物櫃｜右鍵／觸控拖曳觀察外面"
		return
	if inventory_open or map_open or san_collapsed:
		prompt_label.text = ""
		return
	var query := PhysicsRayQueryParameters3D.create(
		camera.global_position,
		camera.global_position - camera.global_basis.z * interaction_distance
	)
	query.collision_mask = 5
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var target := _resolve_interactable(hit.collider) if not hit.is_empty() else null
	if target == null:
		target = _find_nearby_interactable()
	prompt_label.text = target.get_interaction_prompt(self) if target else ""

func _resolve_interactable(candidate: Object) -> GameInteractable:
	var current := candidate as Node
	while current != null:
		var interactable := current as GameInteractable
		if interactable != null:
			return interactable
		current = current.get_parent()
	return null

func _find_nearby_interactable() -> GameInteractable:
	var nearest: GameInteractable
	var nearest_distance := INF
	for candidate in get_tree().get_nodes_in_group("game_interactables"):
		var interactable := candidate as GameInteractable
		if interactable == null or not is_instance_valid(interactable):
			continue
		var distance := global_position.distance_to(interactable.global_position)
		if distance <= maxf(interaction_distance, interactable.interaction_range) and distance < nearest_distance:
			# Third-person camera rays can be blocked by shelves behind the player
			# when the camera spring arm is compressed or clipped into scenery. Check
			# nearby interactions from the player's eye line so reachable objects
			# remain usable while still respecting walls between the player and item.
			var sight_origin := global_position + Vector3.UP * 1.25
			var can_see_interactable := false
			if interactable is LockedDoor and (interactable as LockedDoor).is_open and distance <= 2.0:
				# The open door leaf can occlude its own interaction zone; allow
				# closing it while standing at the threshold from either side.
				can_see_interactable = true
			else:
				for target_height in [0.65, 1.25]:
					var sight_query := PhysicsRayQueryParameters3D.create(sight_origin, interactable.global_position + Vector3.UP * target_height)
					sight_query.collision_mask = 5
					sight_query.collide_with_areas = true
					sight_query.collide_with_bodies = true
					sight_query.exclude = [get_rid()]
					var sight_hit := get_world_3d().direct_space_state.intersect_ray(sight_query)
					if sight_hit.is_empty() or _resolve_interactable(sight_hit.collider) == interactable:
						can_see_interactable = true
						break
			if can_see_interactable:
				nearest = interactable
				nearest_distance = distance
	return nearest

func _toggle_inventory() -> void:
	if map_open or san_collapsed:
		return
	inventory_open = not inventory_open
	gameplay_action.emit("inventory_open" if inventory_open else "inventory_close")
	inventory_panel.visible = inventory_open
	prompt_label.text = ""
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if inventory_open:
		inventory_grid_view.grab_focus()
	else:
		arranging_inventory_item = ""
		inventory_grid_view.call("set_arrangement_mode", false)
		inventory_grid_view.release_focus()

func _begin_inventory_arrangement(item_id: String) -> void:
	arranging_inventory_item = item_id
	inventory_open = true
	inventory_panel.visible = true
	gameplay_action.emit("inventory_open")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	inventory_grid_view.call("set_arrangement_mode", true, item_id)
	inventory_grid_view.grab_focus()
	_update_inventory_selection(item_id)

func _finish_inventory_arrangement() -> void:
	if arranging_inventory_item == "":
		return
	gameplay_action.emit("inventory_placed:" + arranging_inventory_item)
	show_notice("已放置：%s" % String(inventory.item_names.get(arranging_inventory_item, arranging_inventory_item)))
	arranging_inventory_item = ""
	inventory_grid_view.call("set_arrangement_mode", false)
	_toggle_inventory()

func set_puzzle_open(is_open: bool) -> void:
	is_solving_puzzle = is_open

func _refresh_inventory() -> void:
	if is_instance_valid(mini_map):
		mini_map.visible = inventory.has_item("paper_map") or map_state.map_unlocked
	if not is_instance_valid(inventory_label):
		return
	var withdrawn_names := inventory.get_withdrawn_item_names()
	var withdrawn_hint := "　（取出使用：%s）" % "、".join(withdrawn_names) if not withdrawn_names.is_empty() else ""
	inventory_label.text = "背包｜%d / %d 格%s" % [inventory.get_used_cell_count(), PlayerInventory.GRID_COLUMNS * PlayerInventory.GRID_ROWS, withdrawn_hint]
	if is_instance_valid(inventory_grid_view):
		inventory_grid_view.queue_redraw()
		_update_inventory_selection(String(inventory_grid_view.get("selected_item_id")))

func _update_inventory_selection(item_id: String) -> void:
	if not is_instance_valid(inventory_selection_status) or not is_instance_valid(inventory_action_button):
		return
	if item_id == "" or not inventory.item_positions.has(item_id):
		inventory_selection_status.text = "方向鍵選物品，Enter 使用；Delete／Backspace 丟棄。"
		inventory_action_button.text = "尚未選取物品"
		inventory_action_button.disabled = true
		if is_instance_valid(inventory_discard_button):
			inventory_discard_button.disabled = true
		return
	var footprint: Vector2i = inventory.item_sizes[item_id]
	var display_name := String(inventory.item_names.get(item_id, item_id))
	inventory_selection_status.text = "%s　佔用 %d × %d 格　數量 ×%d%s" % [display_name, footprint.x, footprint.y, int(inventory.item_counts[item_id]), "　擺放中：方向鍵移動、R旋轉、Enter完成" if arranging_inventory_item == item_id else "　Delete／Backspace 丟棄 1 個"]
	if arranging_inventory_item == item_id:
		inventory_selection_status.text += "\n方向鍵或螢幕箭頭移動位置，點選格子決定位置。\nR 或「旋轉 90°」調整方向，Enter 確認。"
	inventory_action_button.text = "完成擺放" if arranging_inventory_item == item_id else "使用／查看選取物品"
	inventory_action_button.disabled = false
	if is_instance_valid(inventory_discard_button):
		inventory_discard_button.disabled = arranging_inventory_item == item_id
		inventory_discard_button.text = "丟棄 1 個"

func _on_inventory_item_activated(item_id: String) -> void:
	if String(inventory_grid_view.get("selected_item_id")) == item_id:
		_activate_selected_inventory_item()

func _activate_selected_inventory_item() -> void:
	var item_id := String(inventory_grid_view.get("selected_item_id"))
	if item_id == "" or not inventory.has_item(item_id):
		return
	var snack_restore := {"chocolate": 10, "cookie": 15, "riceball": 20, "energy_bar": 30}
	if snack_restore.has(item_id):
		_use_snack(item_id, int(snack_restore[item_id]))
	elif item_id == "flashlight":
		_toggle_flashlight()
	else:
		show_notice("查看物品：%s" % String(inventory.item_names.get(item_id, item_id)))

func _handle_inventory_direction(direction: Vector2i) -> void:
	if arranging_inventory_item != "":
		inventory_grid_view.call("move_arranged_item", direction)
	else:
		inventory_grid_view.call("select_relative", direction)

func _rotate_inventory_item() -> void:
	if arranging_inventory_item != "":
		inventory_grid_view.call("rotate_arranged_item")
	else:
		var item_id := String(inventory_grid_view.get("selected_item_id"))
		inventory.rotate_item(item_id)

func _on_inventory_action_pressed() -> void:
	if arranging_inventory_item != "":
		_finish_inventory_arrangement()
	else:
		_activate_selected_inventory_item()

func _on_inventory_discard_pressed() -> void:
	_discard_selected_inventory_item()

func _discard_selected_inventory_item() -> void:
	if arranging_inventory_item != "":
		return
	var item_id := String(inventory_grid_view.get("selected_item_id"))
	if item_id.is_empty() or not inventory.has_item(item_id):
		return
	var item_name := String(inventory.item_names.get(item_id, item_id))
	var world_parent := get_parent() as Node3D
	if world_parent == null:
		world_parent = get_tree().current_scene as Node3D
	if world_parent == null:
		show_notice("目前無法丟棄物品。")
		return
	var pickup := INVENTORY_PICKUP_SCENE.instantiate() as InventoryPickup
	pickup.name = "Dropped_%s_%d" % [item_id, Time.get_ticks_usec()]
	pickup.pickup_id = String(pickup.name)
	pickup.item_id = item_id
	pickup.item_name = item_name
	pickup.item_color = _get_inventory_item_color(item_id)
	pickup.snack_san_restore = int({"chocolate": 10, "cookie": 15, "riceball": 20, "energy_bar": 30}.get(item_id, 0))
	var drop_position := global_position - global_basis.z * 0.95 + Vector3.UP * 0.04
	pickup.position = world_parent.to_local(drop_position)
	if not inventory.remove_item(item_id):
		pickup.queue_free()
		return
	world_parent.add_child(pickup)
	gameplay_action.emit("item_dropped")
	show_notice("已丟棄 1 個：%s（掉在你前方）" % item_name)

func _get_inventory_item_color(item_id: String) -> Color:
	var colors := {
		"flashlight": Color("aab7b5"),
		"staff_key": Color("c8a44e"),
		"paper_map": Color("b9b394"),
		"chocolate": Color("79543e"),
		"cookie": Color("b99968"),
		"riceball": Color("e9e3d2"),
		"energy_bar": Color("82956c")
	}
	return colors.get(item_id, Color("d4b46c"))

func _use_snack(item_id: String, recovery: int) -> void:
	if san_manager.current_san >= SanManager.MAX_SAN:
		show_notice("SAN 已滿，無法使用補給品。")
		return
	if inventory.remove_item(item_id):
		san_manager.restore(recovery)
		gameplay_action.emit("snack_used")
		show_notice("使用補給品，SAN +%d。" % recovery)

func enter_safe_room(room_id: String, display_name: String) -> void:
	if not safe_room_ids.has(room_id):
		safe_room_ids.append(room_id)
	is_in_safe_room = true
	map_state.discover_location(room_id, display_name, global_position, "safe_room")
	show_notice("已進入安全室；SAN 將逐步恢復。存檔需操作記錄設備。")

func exit_safe_room(room_id: String) -> void:
	safe_room_ids.erase(room_id)
	is_in_safe_room = not safe_room_ids.is_empty()

func _update_safe_room_membership() -> void:
	for room in get_tree().get_nodes_in_group("safe_rooms"):
		if not is_instance_valid(room):
			continue
		var local_position: Vector3 = room.to_local(global_position)
		var inside := absf(local_position.x) <= 2.6 and absf(local_position.z) <= 2.3 and local_position.y >= -0.8 and local_position.y <= 3.1
		var room_id := String(room.get("room_id"))
		if inside and not safe_room_ids.has(room_id):
			enter_safe_room(room_id, String(room.get("display_name")))
		elif not inside and safe_room_ids.has(room_id):
			exit_safe_room(room_id)

func open_save_menu() -> void:
	if not is_in_safe_room:
		show_notice("必須在安全室內使用存檔設備。")
		return
	save_history_page = -1
	save_panel.visible = true
	is_solving_puzzle = true
	save_selected_index = 0
	_update_save_selection()
	_refresh_save_status()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _move_save_selection(direction: int) -> void:
	if save_buttons.is_empty():
		return
	save_selected_index = wrapi(save_selected_index + direction, 0, save_buttons.size())
	_update_save_selection()

func _update_save_selection() -> void:
	for index in range(save_buttons.size()):
		var button := save_buttons[index]
		var base_text: String = ["儲存目前進度", "讀取記錄進度", "查看記錄", "關閉"][index]
		button.text = ("▶ " if index == save_selected_index else "　") + base_text
		button.modulate = Color("ffe7a8") if index == save_selected_index else Color.WHITE
	if is_instance_valid(save_selection_hint):
		save_selection_hint.text = "方向鍵選取　Enter 確認　Esc 返回"

func _activate_save_option(index: int) -> void:
	save_selected_index = clampi(index, 0, save_buttons.size() - 1)
	_update_save_selection()
	match save_selected_index:
		0:
			_save_action(false)
		1:
			_save_action(true)
		2:
			save_history_page = 0
			_show_save_history()
		3:
			_close_save_menu()

func _change_save_history_page(direction: int) -> void:
	var entries: Array = get_node("/root/SaveSystem").call("get_save_history")
	var page_count := maxi(1, ceili(float(entries.size()) / 3.0))
	save_history_page = clampi(save_history_page + direction, 0, page_count - 1)
	_show_save_history()

func _show_save_history() -> void:
	var entries: Array = get_node("/root/SaveSystem").call("get_save_history")
	if entries.is_empty():
		save_status.text = "尚無可檢視的存檔紀錄。"
		return
	var page_count := maxi(1, ceili(float(entries.size()) / 3.0))
	var lines := PackedStringArray(["存檔紀錄　%d / %d" % [save_history_page + 1, page_count]])
	for i in range(save_history_page * 3, mini((save_history_page + 1) * 3, entries.size())):
		var entry: Dictionary = entries[i]
		lines.append("%d. %s　%s" % [i + 1, String(entry.get("saved_at", "時間不明")), String(entry.get("location_name", "地點不明"))])
	save_status.text = "
".join(lines) + "
左右鍵切換頁面"
	if is_instance_valid(save_selection_hint):
		save_selection_hint.text = "左右鍵翻頁　上下鍵選取　Esc 返回"

func _refresh_save_status() -> void:
	save_history_page = -1
	var save_system := get_node("/root/SaveSystem")
	var record: Dictionary = save_system.get("last_checkpoint_data")
	var message := String(save_system.get("last_error"))
	if record.is_empty() or not bool(record.get("is_player_save", false)):
		message += "\n尚無可檢視的存檔紀錄。"
	else:
		var world_record: Dictionary = record.get("world", {})
		var saved_at := String(record.get("saved_at", "尚無儲存時間"))
		var location_name := String(save_system.call("get_location_description", record))
		message += "\n\n最近紀錄\n儲存時間：%s\n儲存地點：%s" % [saved_at, location_name]
	save_status.text = message

func _save_action(load_existing: bool) -> void:
	var save_system := get_node("/root/SaveSystem") as GameSaveSystem
	if load_existing:
		await save_system.load_game(self)
	else:
		save_system.save_game(self)
	if not load_existing and String(save_system.get("last_error")) == "遊戲已儲存。":
		gameplay_action.emit("save_completed")
	_refresh_save_status()
	_refresh_inventory()

func finish_san_collapse(recovered_san: int = 70) -> void:
	san_manager.reset_san(recovered_san)
	san_collapsed = false
	collapse_panel.visible = false
	san_overlay.color = Color(0.34, 0.04, 0.16, 0.0)
	safe_room_ids.clear()
	is_in_safe_room = false
	velocity = Vector3.ZERO
	show_notice("已返回最後的記錄點。復活次數：%d" % int(get_node("/root/SaveSystem").get("revival_count")))
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _build_mission_hud() -> void:
	mission_panel = PanelContainer.new()
	mission_panel.name = "CampaignMissionPanel"
	mission_panel.anchor_left = 0.02
	mission_panel.anchor_top = 0.035
	mission_panel.anchor_right = 0.36
	mission_panel.anchor_bottom = 0.18
	mission_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.025, 0.045, 0.04, 0.78)
	panel_style.border_color = Color("7d927f")
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(9)
	panel_style.set_content_margin_all(10.0)
	mission_panel.add_theme_stylebox_override("panel", panel_style)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 3)
	mission_panel.add_child(content)
	var header := Label.new()
	header.text = "目前任務"
	header.add_theme_font_size_override("font_size", 14)
	header.add_theme_color_override("font_color", Color("c7d5ab"))
	content.add_child(header)
	mission_label = Label.new()
	mission_label.name = "CampaignMissionText"
	mission_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mission_label.add_theme_font_size_override("font_size", 18)
	mission_label.add_theme_color_override("font_color", Color("f3efe2"))
	content.add_child(mission_label)
	get_node("GameplayHUD").add_child(mission_panel)

func _refresh_mission_hud() -> void:
	if not is_inside_tree() or not is_instance_valid(mission_panel) or not is_instance_valid(map_state):
		return
	map_state.ensure_objective()
	if is_instance_valid(mission_label):
		mission_label.text = "• " + map_state.objective_name
	var scene_tree := get_tree()
	if scene_tree == null:
		return
	var tutorial_director := scene_tree.get_first_node_in_group("tutorial_director")
	mission_panel.visible = tutorial_director == null and not inventory_open and not map_open and not save_panel.visible

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "GameplayHUD"
	add_child(layer)
	san_overlay = ColorRect.new()
	san_overlay.name = "SANVisualEffect"
	san_overlay.anchor_right = 1.0
	san_overlay.anchor_bottom = 1.0
	san_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	san_overlay.color = Color(0.34, 0.04, 0.16, 0.0)
	layer.add_child(san_overlay)
	prompt_label = Label.new()
	prompt_label.name = "InteractionPrompt"
	prompt_label.anchor_left = 0.12
	prompt_label.anchor_top = 0.84
	prompt_label.anchor_right = 0.88
	prompt_label.anchor_bottom = 0.93
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt_label.add_theme_font_size_override("font_size", 20)
	prompt_label.add_theme_color_override("font_color", Color("fff3d0"))
	prompt_label.add_theme_color_override("font_outline_color", Color("101313"))
	prompt_label.add_theme_constant_override("outline_size", 4)
	layer.add_child(prompt_label)
	notice_label = Label.new()
	notice_label.name = "StatusNotice"
	notice_label.anchor_left = 0.15
	notice_label.anchor_top = 0.76
	notice_label.anchor_right = 0.85
	notice_label.anchor_bottom = 0.83
	notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	notice_label.add_theme_font_size_override("font_size", 18)
	notice_label.add_theme_color_override("font_color", Color("ffe19c"))
	notice_label.add_theme_color_override("font_outline_color", Color("101313"))
	notice_label.add_theme_constant_override("outline_size", 4)
	layer.add_child(notice_label)
	san_label = Label.new()
	san_label.name = "SANStatus"
	san_label.anchor_left = 0.02
	# The tutorial checklist now occupies the upper-left HUD area; keep SAN
	# status just below it so the two panels never overlap.
	san_label.anchor_top = 0.39
	san_label.anchor_right = 0.38
	san_label.anchor_bottom = 0.45
	san_label.add_theme_font_size_override("font_size", 20)
	san_label.add_theme_color_override("font_color", Color("f5eee2"))
	san_label.add_theme_color_override("font_outline_color", Color("101313"))
	san_label.add_theme_constant_override("outline_size", 4)
	layer.add_child(san_label)
	inventory_panel = PanelContainer.new()
	inventory_panel.name = "InventoryPanel"
	inventory_panel.anchor_left = 0.20
	inventory_panel.anchor_top = 0.08
	inventory_panel.anchor_right = 0.80
	inventory_panel.anchor_bottom = 0.88
	inventory_panel.visible = false
	layer.add_child(inventory_panel)
	var inventory_layout := VBoxContainer.new()
	inventory_layout.add_theme_constant_override("separation", 10)
	inventory_panel.add_child(inventory_layout)
	inventory_label = Label.new()
	inventory_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inventory_label.add_theme_font_size_override("font_size", 18)
	inventory_layout.add_child(inventory_label)
	inventory_grid_view = Control.new()
	inventory_grid_view.name = "InventoryGrid"
	inventory_grid_view.set_script(INVENTORY_GRID_SCRIPT)
	inventory_grid_view.call("configure", inventory)
	inventory_layout.add_child(inventory_grid_view)
	inventory_grid_view.connect("selection_changed", _update_inventory_selection)
	inventory_grid_view.connect("item_activated", _on_inventory_item_activated)
	var inventory_controls := HBoxContainer.new()
	inventory_controls.alignment = BoxContainer.ALIGNMENT_CENTER
	for control_spec in [["←", Vector2i.LEFT], ["↑", Vector2i.UP], ["↓", Vector2i.DOWN], ["→", Vector2i.RIGHT]]:
		var direction_button := Button.new()
		direction_button.text = String(control_spec[0])
		direction_button.custom_minimum_size = Vector2(56.0, 42.0)
		direction_button.focus_mode = Control.FOCUS_NONE
		direction_button.pressed.connect(_handle_inventory_direction.bind(control_spec[1]))
		inventory_controls.add_child(direction_button)
	var rotate_button := Button.new()
	rotate_button.text = "旋轉 90°"
	rotate_button.custom_minimum_size = Vector2(110.0, 42.0)
	rotate_button.focus_mode = Control.FOCUS_NONE
	rotate_button.pressed.connect(_rotate_inventory_item)
	inventory_controls.add_child(rotate_button)
	inventory_layout.add_child(inventory_controls)
	var navigation_hint := Label.new()
	navigation_hint.text = "方向鍵或點按格子移動／選擇　R／旋轉　Enter使用　Delete丟棄　Tab／Esc關閉"
	navigation_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	navigation_hint.add_theme_color_override("font_color", Color("c9d3c4"))
	inventory_layout.add_child(navigation_hint)
	inventory_selection_status = Label.new()
	inventory_selection_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inventory_layout.add_child(inventory_selection_status)
	var inventory_action_row := HBoxContainer.new()
	inventory_action_row.alignment = BoxContainer.ALIGNMENT_CENTER
	inventory_action_button = Button.new()
	inventory_action_button.focus_mode = Control.FOCUS_NONE
	inventory_action_button.custom_minimum_size = Vector2(210.0, 42.0)
	inventory_action_button.pressed.connect(_on_inventory_action_pressed)
	inventory_action_row.add_child(inventory_action_button)
	inventory_discard_button = Button.new()
	inventory_discard_button.text = "丟棄 1 個"
	inventory_discard_button.focus_mode = Control.FOCUS_NONE
	inventory_discard_button.custom_minimum_size = Vector2(140.0, 42.0)
	inventory_discard_button.pressed.connect(_on_inventory_discard_pressed)
	inventory_action_row.add_child(inventory_discard_button)
	inventory_layout.add_child(inventory_action_row)
	mini_map = Control.new()
	mini_map.name = "MiniMap"
	mini_map.set_script(MAP_DISPLAY_SCRIPT)
	mini_map.anchor_left = 0.75
	mini_map.anchor_top = 0.025
	mini_map.anchor_right = 0.985
	mini_map.anchor_bottom = 0.29
	mini_map.call("configure", self, map_state, false)
	mini_map.visible = inventory.has_item("paper_map") or map_state.map_unlocked
	layer.add_child(mini_map)
	full_map_control = Control.new()
	full_map_control.name = "FullMap"
	full_map_control.set_script(MAP_DISPLAY_SCRIPT)
	full_map_control.anchor_left = 0.035
	full_map_control.anchor_top = 0.035
	full_map_control.anchor_right = 0.965
	full_map_control.anchor_bottom = 0.965
	full_map_control.call("configure", self, map_state, true)
	full_map_control.visible = false
	layer.add_child(full_map_control)
	collapse_panel = CenterContainer.new()
	collapse_panel.name = "SANCollapsePanel"
	collapse_panel.anchor_right = 1.0
	collapse_panel.anchor_bottom = 1.0
	collapse_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	collapse_panel.visible = false
	var collapse_card := PanelContainer.new()
	collapse_card.custom_minimum_size = Vector2(620.0, 150.0)
	collapse_panel.add_child(collapse_card)
	var collapse_message := Label.new()
	collapse_message.text = "精神崩潰\n返回最後的安全記錄點"
	collapse_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	collapse_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	collapse_message.add_theme_font_size_override("font_size", 30)
	collapse_card.add_child(collapse_message)
	layer.add_child(collapse_panel)
	save_panel = PanelContainer.new()
	save_panel.name = "SavePanel"
	save_panel.anchor_left = 0.25
	save_panel.anchor_top = 0.18
	save_panel.anchor_right = 0.75
	save_panel.anchor_bottom = 0.84
	save_panel.visible = false
	var save_layout := VBoxContainer.new()
	save_panel.add_child(save_layout)
	var save_title := Label.new()
	save_title.text = "安全記錄設備"
	save_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	save_layout.add_child(save_title)
	save_status = Label.new()
	save_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	save_layout.add_child(save_status)
	var save_button := Button.new()
	save_button.text = "儲存目前進度"
	save_button.focus_mode = Control.FOCUS_NONE
	save_button.pressed.connect(_activate_save_option.bind(0))
	save_layout.add_child(save_button)
	var load_button := Button.new()
	load_button.text = "讀取記錄進度"
	load_button.focus_mode = Control.FOCUS_NONE
	load_button.pressed.connect(_activate_save_option.bind(1))
	save_layout.add_child(load_button)
	var close_button := Button.new()
	close_button.text = "查看記錄"
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.pressed.connect(_activate_save_option.bind(2))
	save_layout.add_child(close_button)
	var exit_button := Button.new()
	exit_button.text = "關閉"
	exit_button.focus_mode = Control.FOCUS_NONE
	exit_button.pressed.connect(_activate_save_option.bind(3))
	save_layout.add_child(exit_button)
	save_buttons = [save_button, load_button, close_button, exit_button]
	save_selection_hint = Label.new()
	save_selection_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	save_layout.add_child(save_selection_hint)
	_update_save_selection()
	layer.add_child(save_panel)
	touch_controls = Control.new()
	touch_controls.name = "TouchControls"
	touch_controls.set_script(TOUCH_CONTROLS_SCRIPT)
	layer.add_child(touch_controls)
	touch_controls.call("configure", self)

func _close_save_menu() -> void:
	save_panel.visible = false
	is_solving_puzzle = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _apply_stance(crouched: bool) -> void:
	is_crouching = crouched
	var capsule := body_collision.shape as CapsuleShape3D
	capsule.height = CROUCHING_HEIGHT if crouched else STANDING_HEIGHT
	body_collision.position.y = capsule.height * 0.5
	var visual_scale := CROUCHED_VISUAL_SCALE if crouched else 1.0
	body_visual.position.y = BODY_VISUAL_BASE_Y * visual_scale
	body_visual.scale.y = visual_scale
	camera_pivot.position.y = CAMERA_CROUCHING_HEIGHT if crouched else CAMERA_STANDING_HEIGHT

func _can_stand() -> bool:
	var standing_shape := CapsuleShape3D.new()
	standing_shape.radius = 0.34
	standing_shape.height = STANDING_HEIGHT
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = standing_shape
	query.transform = Transform3D(Basis(), global_position + Vector3(0.0, STANDING_HEIGHT * 0.5, 0.0))
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func _setup_input_actions() -> void:
	_register_keys("move_forward", [KEY_W, KEY_UP])
	_register_keys("move_back", [KEY_S, KEY_DOWN])
	_register_keys("move_left", [KEY_A, KEY_LEFT])
	_register_keys("move_right", [KEY_D, KEY_RIGHT])
	_register_keys("sprint", [KEY_SHIFT])
	_register_keys("crouch", [KEY_CTRL])
	_register_keys("interact", [KEY_E])
	_register_keys("inventory", [KEY_TAB])
	_register_keys("flashlight", [KEY_F])
	_register_keys("map", [KEY_M])
	_register_keys("touch_controls", [KEY_T])
	_register_keys("switch_view", [KEY_V])

func _register_keys(action: StringName, keys: Array[int]) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for key_code in keys:
		var key_event := InputEventKey.new()
		key_event.physical_keycode = key_code
		if not InputMap.action_has_event(action, key_event):
			InputMap.action_add_event(action, key_event)

