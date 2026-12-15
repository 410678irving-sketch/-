extends Area3D
class_name ZoneTransitionTrigger

@export var negative_zone_id := ""
@export var positive_zone_id := ""
@export var travel_axis := Vector3.FORWARD
@export_range(0.0, 5.0, 0.05) var activation_delay := 0.0
var request_pending := false

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if not body is CharacterBody3D:
		return
	if request_pending:
		return
	var player := body as CharacterBody3D
	var direction := player.velocity.dot(travel_axis)
	if absf(direction) < 0.08:
		return
	request_pending = true
	var target_zone := positive_zone_id if direction > 0.0 else negative_zone_id
	var door_group := ""
	if target_zone == "outdoor":
		door_group = "supermarket_exit_door"
	elif target_zone == "supermarket":
		door_group = "supermarket_exterior_door"
	if not door_group.is_empty() and activation_delay > 0.0:
		# Wait on the door's actual tween instead of a fixed timer, then keep it
		# visibly open for the configured hold before moving into the next zone.
		player.set("is_solving_puzzle", true)
		player.velocity = Vector3.ZERO
		var door := get_tree().get_first_node_in_group(door_group)
		if is_instance_valid(door) and door.has_method("open_and_hold_for_exit"):
			door.call("open_and_hold_for_exit", activation_delay)
			await Signal(door, "exit_ready")
		else:
			await get_tree().create_timer(activation_delay).timeout
		if not is_instance_valid(player):
			request_pending = false
			return
	var manager := get_tree().get_first_node_in_group("world_zone_manager")
	if manager != null:
		var manager_was_transitioning := bool(manager.get("transition_in_progress"))
		var accepted := bool(manager.call("request_zone_transition", target_zone))
		if accepted:
			while is_instance_valid(manager) and bool(manager.get("transition_in_progress")):
				await get_tree().process_frame
		elif not manager_was_transitioning and is_instance_valid(player):
			player.set("is_solving_puzzle", false)
	elif is_instance_valid(player):
		player.set("is_solving_puzzle", false)
	request_pending = false
