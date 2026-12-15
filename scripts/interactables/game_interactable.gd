extends Area3D
class_name GameInteractable

var map_marker_id := ""
@export var interaction_range := 2.15

func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	monitoring = false
	monitorable = true
	add_to_group("game_interactables")
	map_marker_id = str(get_instance_id())
	var map_state := get_node_or_null("/root/WorldMap") as MapProgress
	if map_state:
		map_state.register_interactive_marker(map_marker_id, get_map_marker_label(), global_position, get_map_marker_kind())

func _exit_tree() -> void:
	var map_state := get_node_or_null("/root/WorldMap") as MapProgress
	if map_state and not map_marker_id.is_empty():
		map_state.unregister_interactive_marker(map_marker_id)

func get_map_marker_label() -> String:
	return name.replace("_", " ")

func get_map_marker_kind() -> String:
	return "object"

func get_interaction_prompt(_actor: Node) -> String:
	return "E 互動"

func get_interaction_cutscene(_actor: Node) -> Dictionary:
	return {}

func interact(_actor: Node) -> void:
	pass
