extends Node
class_name MapProgress

signal map_changed

const REGION_INFO := {
	"supermarket": {"label": "超市", "map_position": Vector2(0.50, 0.19)},
	"residential": {"label": "住宅區", "map_position": Vector2(0.21, 0.49)},
	"school": {"label": "學校", "map_position": Vector2(0.79, 0.49)},
	"community_center": {"label": "社區活動中心", "map_position": Vector2(0.50, 0.81)},
	"central_shelter": {"label": "中央避難所", "map_position": Vector2(0.50, 0.52)}
}
const PUZZLE_REGION_IDS := ["supermarket", "residential", "school", "community_center"]
const REGION_OBJECTIVES := {
	"supermarket": {"label": "前往超市完成兩道生活問題", "position": Vector3(-6.0, 0.0, -1.0)},
	"residential": {"label": "前往住宅區完成兩道生活問題", "position": Vector3(4.9, 0.0, 83.0)},
	"school": {"label": "前往學校完成兩道生活問題", "position": Vector3(25.5, 0.0, 90.0)},
	"community_center": {"label": "前往書局完成兩道生活問題", "position": Vector3(119.0, 0.0, 89.0)}
}

var explored_regions: Dictionary = {}
var completed_regions: Dictionary = {}
var known_locations: Dictionary = {}
var interactive_markers: Dictionary = {}
var completed_questions_by_region: Dictionary = {}
var player_position := Vector3.ZERO
var objective_name := ""
var objective_position := Vector3.ZERO
var map_unlocked := false

func reveal_region(region_id: String) -> void:
	if not REGION_INFO.has(region_id) or explored_regions.has(region_id):
		return
	explored_regions[region_id] = true
	map_changed.emit()

func is_region_explored(region_id: String) -> bool:
	return explored_regions.has(region_id)

func mark_region_completed(region_id: String) -> void:
	if not PUZZLE_REGION_IDS.has(region_id) or completed_regions.has(region_id):
		return
	completed_regions[region_id] = true
	map_changed.emit()

func mark_region_question_completed(region_id: String, question_id: String) -> int:
	if not PUZZLE_REGION_IDS.has(region_id) or question_id.is_empty():
		return get_region_question_count(region_id)
	var question_ids: Array = completed_questions_by_region.get(region_id, [])
	if not question_ids.has(question_id):
		question_ids.append(question_id)
		completed_questions_by_region[region_id] = question_ids
		map_changed.emit()
	return question_ids.size()

func get_region_question_count(region_id: String) -> int:
	if completed_regions.has(region_id):
		return 2
	return (completed_questions_by_region.get(region_id, []) as Array).size()

func get_next_incomplete_region() -> String:
	for region_id in PUZZLE_REGION_IDS:
		if not completed_regions.has(region_id):
			return region_id
	return "central_shelter"

func ensure_objective() -> void:
	if not objective_name.strip_edges().is_empty():
		return
	var next_region := get_next_incomplete_region()
	if next_region == "central_shelter":
		set_objective("前往中央避難所完成綜合挑戰", Vector3(104.0, 0.0, 143.5))
	else:
		var objective: Dictionary = REGION_OBJECTIVES[next_region]
		set_objective(String(objective["label"]), objective["position"])

func is_central_shelter_unlocked() -> bool:
	for region_id in PUZZLE_REGION_IDS:
		if not completed_regions.has(region_id):
			return false
	return true

func discover_location(location_id: String, display_name: String, world_position: Vector3, category: String = "important") -> void:
	if known_locations.has(location_id):
		return
	known_locations[location_id] = {
		"label": display_name,
		"position": world_position,
		"category": category
	}
	map_changed.emit()

func register_interactive_marker(marker_id: String, display_name: String, world_position: Vector3, marker_kind: String) -> void:
	if marker_id.is_empty():
		return
	interactive_markers[marker_id] = {
		"label": display_name,
		"position": world_position,
		"kind": marker_kind
	}
	map_changed.emit()

func unregister_interactive_marker(marker_id: String) -> void:
	if interactive_markers.erase(marker_id):
		map_changed.emit()

func set_player_position(world_position: Vector3) -> void:
	if player_position.distance_squared_to(world_position) < 0.16:
		return
	player_position = world_position
	map_changed.emit()

func set_objective(display_name: String, world_position: Vector3) -> void:
	var cleaned_name := display_name.strip_edges()
	if cleaned_name.is_empty():
		cleaned_name = "繼續前往目前區域的任務目標"
	objective_name = cleaned_name
	objective_position = world_position
	map_changed.emit()

func get_region_label(region_id: String) -> String:
	return String(REGION_INFO.get(region_id, {}).get("label", "未探索區域"))

func get_region_map_position(region_id: String) -> Vector2:
	return REGION_INFO.get(region_id, {}).get("map_position", Vector2.ZERO)

func reset_for_new_game() -> void:
	explored_regions.clear()
	completed_regions.clear()
	known_locations.clear()
	interactive_markers.clear()
	completed_questions_by_region.clear()
	player_position = Vector3.ZERO
	objective_name = ""
	objective_position = Vector3.ZERO
	map_unlocked = false
	map_changed.emit()
