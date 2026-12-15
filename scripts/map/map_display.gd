extends Control
class_name GameMapDisplay

var player: Node3D
var map_state: MapProgress
var full_map := false

const REGION_IDS := ["central_shelter", "supermarket", "residential", "school", "community_center"]
const CONNECTIONS := [
	["central_shelter", "supermarket"],
	["central_shelter", "residential"],
	["central_shelter", "school"],
	["central_shelter", "community_center"]
]
const MAP_BOUNDS := Vector2(40.0, 28.0)
var objective_blink_time := 0.0

func configure(owner: Node3D, progress: MapProgress, show_full_map: bool) -> void:
	player = owner
	map_state = progress
	full_map = show_full_map
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	objective_blink_time += delta * 2.4
	queue_redraw()

func _draw_objective_marker(point: Vector2, base_radius: float) -> void:
	var pulse := (sin(objective_blink_time) + 1.0) * 0.5
	var glow_color := Color(0.89, 0.77, 0.29, 0.10 + pulse * 0.13)
	draw_circle(point, base_radius + 2.0 + pulse * 1.5, glow_color, false, 1.2)
	draw_circle(point, base_radius + pulse * 0.45, Color("e4c34c"))

func _draw() -> void:
	if player == null or map_state == null:
		return
	if full_map:
		_draw_full_map()
	else:
		_draw_minimap()

func _draw_minimap() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.055, 0.06, 0.88), true)
	draw_rect(Rect2(Vector2(1, 1), size - Vector2(2, 2)), Color("71827d"), false, 2.0)
	var font := ThemeDB.fallback_font
	var region_id := _active_region_id()
	var region_name: String = {"supermarket": "超市地圖", "outdoor": "社區街道", "residential": "住宅區", "school": "學校", "community_center": "活動中心", "central_shelter": "中央避難所"}.get(region_id, "區域地圖")
	draw_string(font, Vector2(12, 22), "%s　△朝向" % region_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("f0ecdd"))
	var floor_rect := Rect2(Vector2(12, 32), Vector2(size.x - 24, size.y - 44))
	if region_id == "outdoor" or region_id == "residential":
		_draw_street_minimap(floor_rect, region_id)
		return
	if region_id == "school":
		_draw_school_minimap(floor_rect)
		return
	if region_id == "community_center" or region_id == "central_shelter":
		_draw_civic_minimap(floor_rect, region_id)
		return
	_draw_supermarket_minimap(floor_rect)

func _draw_civic_minimap(floor_rect: Rect2, region_id: String) -> void:
	var bounds := _minimap_region_bounds(region_id)
	draw_rect(floor_rect, Color("48534a"), true)
	draw_rect(floor_rect, Color("83928a"), false, 1.5)
	var road := _region_rect(Vector2(bounds.get_center().x - 4.0, bounds.position.y), Vector2(8.0, bounds.size.y), floor_rect, region_id)
	draw_rect(road.grow(3.0), Color("92998b"), true)
	draw_rect(road, Color("303936"), true)
	for index in range(8):
		var z := bounds.position.y + 5.0 + float(index) * (bounds.size.y - 10.0) / 8.0
		var dash := _world_to_region_minimap(Vector3(bounds.get_center().x, 0.0, z), floor_rect, region_id)
		draw_line(dash, dash + Vector2(0.0, 3.0), Color("d0b58a"), 1.2)
	var plaza_position := Vector2(78.0, 74.0) if region_id == "community_center" else Vector2(92.0, 144.0)
	var plaza_size := Vector2(20.0, 14.0) if region_id == "community_center" else Vector2(24.0, 18.0)
	var plaza := _region_rect(plaza_position, plaza_size, floor_rect, region_id)
	draw_rect(plaza, Color("7c8478"), true)
	draw_rect(plaza, Color("c8bea3"), false, 1.0)
	if region_id == "community_center":
		var warehouse := _region_rect(Vector2(114.0, 84.0), Vector2(18.0, 16.0), floor_rect, region_id)
		draw_rect(warehouse, Color("6b6e66"), true)
		draw_rect(warehouse, Color("c1b18c"), false, 1.0)
	else:
		var safe_hall := _region_rect(Vector2(123.5, 150.5), Vector2(5.0, 5.0), floor_rect, region_id)
		draw_rect(safe_hall, Color("526d59"), true)
	_draw_current_region_markers(floor_rect, region_id)
	var player_point := _world_to_region_minimap(map_state.player_position, floor_rect, region_id)
	_draw_minimap_objective(player_point, floor_rect, region_id)
	_draw_player_arrow(player_point, Color("69a9e8"))

func _draw_supermarket_minimap(floor_rect: Rect2) -> void:
	draw_rect(floor_rect, Color("303a36"), true)
	draw_rect(floor_rect, Color("83928a"), false, 1.5)
	for aisle_index in range(5):
		var world_x := -8.0 + aisle_index * 4.0
		var x_ratio := (world_x + MAP_BOUNDS.x * 0.5) / MAP_BOUNDS.x
		var x := floor_rect.position.x + floor_rect.size.x * x_ratio
		var top := _world_to_minimap(Vector3(world_x, 0, -5.0), floor_rect)
		var bottom := _world_to_minimap(Vector3(world_x, 0, 5.0), floor_rect)
		draw_line(top, bottom, Color("626e67"), 2.0)
	var player_point := _world_to_minimap(map_state.player_position, floor_rect)
	_draw_player_arrow(player_point, Color("69a9e8"))
	_draw_minimap_objective(player_point, floor_rect, "supermarket")
	_draw_current_region_markers(floor_rect, "supermarket")

func _draw_street_minimap(floor_rect: Rect2, region_id: String) -> void:
	draw_rect(floor_rect, Color("48534a"), true)
	draw_rect(floor_rect, Color("83928a"), false, 1.5)
	var road := Rect2(floor_rect.position + Vector2(floor_rect.size.x * 0.31, 0.0), Vector2(floor_rect.size.x * 0.38, floor_rect.size.y))
	draw_rect(road.grow(4.0), Color("92998b"), true)
	draw_rect(road, Color("303936"), true)
	var center_x := road.get_center().x
	for dash in range(7):
		var dash_y := road.position.y + 7.0 + float(dash) * (road.size.y - 14.0) / 7.0
		draw_line(Vector2(center_x, dash_y), Vector2(center_x, dash_y + 4.0), Color("d0b58a"), 1.3)
	var crosswalk_zs := [22.0, 49.0, 68.0] if region_id == "outdoor" else [62.0, 88.0, 118.0]
	for crosswalk_z in crosswalk_zs:
		var cross_y := _world_to_region_minimap(Vector3(0.0, 0.0, crosswalk_z), floor_rect, region_id).y
		for stripe in range(7):
			var stripe_x := road.position.x + 4.0 + float(stripe) * (road.size.x - 8.0) / 7.0
			draw_rect(Rect2(Vector2(stripe_x, cross_y - 1.5), Vector2(2.2, 3.0)), Color("e2e0cf"), true)
	if region_id == "residential":
		var school_road_y := _world_to_region_minimap(Vector3(0.0, 0.0, 88.0), floor_rect, region_id).y
		draw_rect(Rect2(Vector2(road.end.x - 1.0, school_road_y - 2.5), Vector2(floor_rect.end.x - road.end.x + 1.0, 5.0)), Color("777e75"), true)
	for side in [-1.0, 1.0]:
		var building_x := floor_rect.position.x + (0.08 if side < 0.0 else 0.80) * floor_rect.size.x
		for building_index in range(5):
			var building_y := floor_rect.position.y + 5.0 + float(building_index) * (floor_rect.size.y - 18.0) / 5.0
			draw_rect(Rect2(Vector2(building_x, building_y), Vector2(floor_rect.size.x * 0.13, floor_rect.size.y * 0.12)), Color("65716a"), true)
	_draw_current_region_markers(floor_rect, region_id)
	_draw_minimap_objective(_world_to_region_minimap(map_state.player_position, floor_rect, region_id), floor_rect, region_id)
	_draw_player_arrow(_world_to_region_minimap(map_state.player_position, floor_rect, region_id), Color("69a9e8"))

func _draw_school_minimap(floor_rect: Rect2) -> void:
	draw_rect(floor_rect, Color("54664f"), true)
	draw_rect(floor_rect, Color("a3ac98"), false, 1.5)
	var center_path_a := _world_to_region_minimap(Vector3(14.0, 0.0, 88.0), floor_rect, "school")
	var center_path_b := _world_to_region_minimap(Vector3(54.0, 0.0, 88.0), floor_rect, "school")
	draw_line(center_path_a, center_path_b, Color("c3bba7"), 6.0)
	var pond := _world_to_region_minimap(Vector3(39.0, 0.0, 75.0), floor_rect, "school")
	draw_circle(pond, maxf(4.0, floor_rect.size.x * 0.07), Color("347b82"))
	draw_circle(pond, maxf(5.0, floor_rect.size.x * 0.085), Color("9a9572"), false, 2.0)
	var playground := _region_rect(Vector2(61.0, 68.0), Vector2(18.0, 15.0), floor_rect, "school")
	draw_rect(playground, Color("a98559"), true)
	draw_rect(playground, Color("d5c394"), false, 1.0)
	var athletics := _region_rect(Vector2(39.5, 126.0), Vector2(45.0, 15.0), floor_rect, "school")
	draw_rect(athletics, Color("9d5946"), true)
	draw_rect(_region_rect(Vector2(39.5, 126.0), Vector2(34.0, 6.5), floor_rect, "school"), Color("788861"), true)
	draw_rect(athletics, Color("e4d8b8"), false, 1.0)
	var school_building := _region_rect(Vector2(42.0, 88.0), Vector2(24.0, 20.0), floor_rect, "school")
	draw_rect(school_building, Color("85867d"), true)
	draw_rect(school_building, Color("c9c2ae"), false, 1.0)
	draw_rect(_region_rect(Vector2(42.0, 63.0), Vector2(14.5, 7.6), floor_rect, "school"), Color("b5a58b"), true)
	draw_rect(_region_rect(Vector2(67.0, 125.0), Vector2(9.0, 12.5), floor_rect, "school"), Color("a9987d"), true)
	var kitchen := _world_to_region_minimap(Vector3(39.0, 0.0, 110.0), floor_rect, "school")
	draw_rect(Rect2(kitchen - Vector2(3.0, 2.0), Vector2(6.0, 4.0)), Color("ab9071"), true)
	_draw_current_region_markers(floor_rect, "school")
	_draw_minimap_objective(_world_to_region_minimap(map_state.player_position, floor_rect, "school"), floor_rect, "school")
	_draw_player_arrow(_world_to_region_minimap(map_state.player_position, floor_rect, "school"), Color("69a9e8"))

func _active_region_id() -> String:
	if is_instance_valid(player):
		var manager := player.get_tree().get_first_node_in_group("world_zone_manager")
		if is_instance_valid(manager):
			var current := String(manager.get("current_region_id"))
			if not current.is_empty():
				return current
	return "outdoor" if map_state.player_position.z > 14.0 else "supermarket"

func _minimap_region_bounds(region_id: String) -> Rect2:
	match region_id:
		"outdoor": return Rect2(Vector2(-24.0, 14.0), Vector2(48.0, 68.0))
		"residential": return Rect2(Vector2(-14.0, 55.0), Vector2(28.0, 68.0))
		"school": return Rect2(Vector2(14.0, 59.0), Vector2(58.0, 78.0))
		"community_center": return Rect2(Vector2(72.0, 56.0), Vector2(64.0, 64.0))
		"central_shelter": return Rect2(Vector2(72.0, 118.0), Vector2(64.0, 64.0))
		_: return Rect2(Vector2(-20.0, -14.0), Vector2(40.0, 28.0))

func _world_to_region_minimap(world_position: Vector3, floor_rect: Rect2, region_id: String) -> Vector2:
	var bounds := _minimap_region_bounds(region_id)
	var normalized_x := clampf((world_position.x - bounds.position.x) / bounds.size.x, 0.0, 1.0)
	var normalized_y := clampf((world_position.z - bounds.position.y) / bounds.size.y, 0.0, 1.0)
	return floor_rect.position + Vector2(normalized_x * floor_rect.size.x, normalized_y * floor_rect.size.y)

func _region_rect(origin: Vector2, world_size: Vector2, floor_rect: Rect2, region_id: String) -> Rect2:
	var top_left := _world_to_region_minimap(Vector3(origin.x, 0.0, origin.y), floor_rect, region_id)
	var bottom_right := _world_to_region_minimap(Vector3(origin.x + world_size.x, 0.0, origin.y + world_size.y), floor_rect, region_id)
	return Rect2(top_left, bottom_right - top_left)

func _position_is_in_region(position: Vector3, region_id: String) -> bool:
	var bounds := _minimap_region_bounds(region_id)
	return position.x >= bounds.position.x and position.x <= bounds.end.x and position.z >= bounds.position.y and position.z <= bounds.end.y

func _objective_macro_region(position: Vector3) -> String:
	var controller := get_tree().get_first_node_in_group("central_final_controller")
	if is_instance_valid(controller) and bool(controller.call("is_run_active")):
		return String(controller.call("get_final_target_region"))
	for region_id in ["supermarket", "residential", "school", "community_center", "central_shelter"]:
		if _position_is_in_region(position, region_id):
			return region_id
	if position.z > 14.0 and position.z <= 82.0:
		return "residential"
	return "supermarket"

func _draw_current_region_markers(floor_rect: Rect2, region_id: String) -> void:
	for location in map_state.known_locations.values():
		var marker_position: Vector3 = location["position"]
		if not _position_is_in_region(marker_position, region_id):
			continue
		var marker_point := _world_to_region_minimap(marker_position, floor_rect, region_id)
		if location["category"] == "safe_room":
			draw_circle(marker_point, 4.0, Color("5f9c6b"))
		elif location["category"] == "hiding":
			draw_circle(marker_point, 3.0, Color("f1f1e8"))
	for marker in map_state.interactive_markers.values():
		var marker_position: Vector3 = marker["position"]
		if _position_is_in_region(marker_position, region_id):
			_draw_interactive_marker(_world_to_region_minimap(marker_position, floor_rect, region_id), String(marker["kind"]), 3.5)

func _draw_minimap_objective(player_point: Vector2, floor_rect: Rect2, region_id: String) -> void:
	if map_state.objective_name == "":
		return
	var bounds := _minimap_region_bounds(region_id)
	var target: Vector3 = map_state.objective_position
	var manager := get_tree().get_first_node_in_group("world_zone_manager")
	if is_instance_valid(manager) and bool(manager.get("central_final_world")):
		target = manager.call("get_final_navigation_target", target)
	var normalized := Vector2(
		(target.x - bounds.position.x) / bounds.size.x,
		(target.z - bounds.position.y) / bounds.size.y
	)
	var projected_point := floor_rect.position + normalized * floor_rect.size
	_draw_objective_route(player_point, projected_point, floor_rect, _position_is_in_region(target, region_id))

func _draw_objective_route(player_point: Vector2, projected_point: Vector2, map_rect: Rect2, target_is_visible: bool) -> void:
	var objective_point := projected_point
	if not target_is_visible:
		var inset_rect := map_rect.grow(-5.0)
		objective_point = Vector2(
			clampf(projected_point.x, inset_rect.position.x, inset_rect.end.x),
			clampf(projected_point.y, inset_rect.position.y, inset_rect.end.y)
		)
	draw_line(player_point, objective_point, Color("d4b34f"), 1.5)
	_draw_objective_marker(objective_point, 4.0)
	if target_is_visible:
		return
	var direction := (projected_point - player_point).normalized()
	if direction.length_squared() < 0.01:
		direction = Vector2.UP
	var perpendicular := Vector2(-direction.y, direction.x)
	var arrow := PackedVector2Array([
		objective_point + direction * 5.0,
		objective_point - direction * 3.5 + perpendicular * 3.0,
		objective_point - direction * 3.5 - perpendicular * 3.0
	])
	draw_colored_polygon(arrow, Color("f0d26a"))

func _draw_full_map() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.023, 0.027, 0.94), true)
	draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), Color("82918a"), false, 2.0)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(42, 50), "零號封鎖區｜街區地圖", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("f4efdf"))
	draw_string(font, Vector2(42, 80), "道路連接各區；灰色建物尚未探索且目前不開放進入。按 M 返回遊戲。", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("bbc5bf"))
	var map_rect := Rect2(Vector2(size.x * 0.12, size.y * 0.17), Vector2(size.x * 0.76, size.y * 0.68))
	_draw_city_map_base(map_rect)
	for connection in CONNECTIONS:
		var a := _region_to_screen(String(connection[0]), map_rect)
		var b := _region_to_screen(String(connection[1]), map_rect)
		draw_line(a, b, Color("8c958c"), 28.0)
		draw_line(a, b, Color("343d3a"), 21.0)
		draw_dashed_line(a, b, Color("9d9b79"), 1.4, 9.0, 7.0, true)
	for region_id in REGION_IDS:
		var point := _region_to_screen(region_id, map_rect)
		if region_id == "central_shelter" and not map_state.is_central_shelter_unlocked():
			draw_string(font, point + Vector2(0, 6), "一般道路", HORIZONTAL_ALIGNMENT_CENTER, 120, 15, Color("d2d4c9"))
			continue
		var explored := map_state.is_region_explored(region_id)
		var block_size := Vector2(82.0, 48.0) if region_id != "central_shelter" else Vector2(68.0, 42.0)
		var block_rect := Rect2(point - block_size * 0.5, block_size)
		var block_color := Color("687671") if explored else Color("626865")
		if region_id == "central_shelter" and explored:
			block_color = Color("526f5b")
		draw_rect(block_rect, block_color, true)
		draw_rect(block_rect, Color("c1c7bd"), false, 1.5)
		_draw_region_buildings(region_id, point, explored)
		var region_label := map_state.get_region_label(region_id) if explored or region_id == "central_shelter" else "未探索區域"
		draw_string(font, point + Vector2(-64, 43), region_label, HORIZONTAL_ALIGNMENT_CENTER, 128, 16, Color("f1eee5") if explored else Color("b8bcb9"))

	var active_region := _active_region_id()
	_draw_player_arrow(_full_map_local_position(map_rect, active_region, map_state.player_position), Color("69a9e8"))
	if map_state.objective_name != "":
		if _objective_macro_region(map_state.objective_position) == active_region and _position_is_in_region(map_state.objective_position, active_region):
			_draw_objective_marker(_full_map_local_position(map_rect, active_region, map_state.objective_position), 7.0)
		else:
			var objective_region := _objective_macro_region(map_state.objective_position)
			var current_macro_point := _full_map_local_position(map_rect, active_region, map_state.player_position) if active_region == "outdoor" else _region_to_screen(active_region, map_rect)
			var objective_macro_point := _region_to_screen(objective_region, map_rect)
			draw_dashed_line(current_macro_point, objective_macro_point, Color("d4b34f"), 2.0, 6.0, 5.0, true)
			_draw_objective_marker(objective_macro_point, 7.0)
	for location in map_state.known_locations.values():
		var marker_position: Vector3 = location["position"]
		if _position_is_in_region(marker_position, active_region) and (location["category"] == "hiding" or location["category"] == "safe_room"):
			var marker_point := _full_map_local_position(map_rect, active_region, marker_position)
			var marker_color := Color("5f9c6b") if location["category"] == "safe_room" else Color("f1f1e8")
			var marker_radius := 6.0 if location["category"] == "safe_room" else 4.0
			draw_circle(marker_point, marker_radius, marker_color)
	for marker in map_state.interactive_markers.values():
		var marker_position: Vector3 = marker["position"]
		if _position_is_in_region(marker_position, active_region):
			_draw_interactive_marker(_full_map_local_position(map_rect, active_region, marker_position), String(marker["kind"]), 5.0)

	var legend_y := size.y - 42.0
	_draw_legend_item(Vector2(42, legend_y), Color("69a9e8"), "玩家")
	_draw_legend_item(Vector2(150, legend_y), Color("e4c34c"), "任務目標")
	_draw_legend_item(Vector2(300, legend_y), Color("5f9c6b"), "安全室")
	_draw_legend_item(Vector2(420, legend_y), Color("f1f1e8"), "已發現位置")
	_draw_legend_item(Vector2(590, legend_y), Color("a85850"), "危險區域")
	_draw_legend_item(Vector2(730, legend_y), Color("777f7c"), "未探索區域")
	_draw_legend_item(Vector2(875, legend_y), Color("e7b64b"), "道具")
	_draw_legend_item(Vector2(965, legend_y), Color("67b6c5"), "門")
	_draw_legend_item(Vector2(1030, legend_y), Color("d8ded8"), "躲藏點")
	_draw_legend_item(Vector2(1110, legend_y), Color("b98be5"), "存檔")
	_draw_legend_item(Vector2(1190, legend_y), Color("f0dfac"), "NPC")

func _draw_city_map_base(map_rect: Rect2) -> void:
	draw_rect(map_rect, Color("34403a"), true)
	# A compact street grid with blocks, service roads, sidewalks, parks and intersections.
	for row in range(4):
		for column in range(5):
			var origin := map_rect.position + Vector2(34.0 + float(column) * map_rect.size.x * 0.19, 26.0 + float(row) * map_rect.size.y * 0.205)
			var block_size := Vector2(map_rect.size.x * 0.125, map_rect.size.y * 0.105)
			var block_color := Color("46544b") if (row + column) % 3 == 0 else Color("4c554d")
			draw_rect(Rect2(origin, block_size), block_color, true)
			for building_index in range(3):
				var building_origin := origin + Vector2(5.0 + float(building_index) * (block_size.x * 0.30), 5.0 + float((building_index + row) % 2) * 7.0)
				var building_size := Vector2(block_size.x * 0.23, block_size.y * 0.62)
				draw_rect(Rect2(building_origin, building_size), Color("69716c"), true)
				draw_rect(Rect2(building_origin, building_size), Color("8a9288"), false, 1.0)
	# Sidewalk underlays and asphalt streets on the central cross and connector roads.
	for x_ratio in [0.20, 0.50, 0.80]:
		var x: float = map_rect.position.x + map_rect.size.x * float(x_ratio)
		draw_line(Vector2(x, map_rect.position.y + 8.0), Vector2(x, map_rect.end.y - 6.0), Color("93998c"), 20.0)
		draw_line(Vector2(x, map_rect.position.y + 8.0), Vector2(x, map_rect.end.y - 6.0), Color("303936"), 14.0)
		draw_dashed_line(Vector2(x, map_rect.position.y + 8.0), Vector2(x, map_rect.end.y - 6.0), Color("b0a982"), 1.2, 7.0, 6.0, true)
	for y_ratio in [0.19, 0.49, 0.80]:
		var y: float = map_rect.position.y + map_rect.size.y * float(y_ratio)
		draw_line(Vector2(map_rect.position.x + 7.0, y), Vector2(map_rect.end.x - 7.0, y), Color("93998c"), 20.0)
		draw_line(Vector2(map_rect.position.x + 7.0, y), Vector2(map_rect.end.x - 7.0, y), Color("303936"), 14.0)
		draw_dashed_line(Vector2(map_rect.position.x + 7.0, y), Vector2(map_rect.end.x - 7.0, y), Color("b0a982"), 1.2, 7.0, 6.0, true)
	# Park strip and a small plaza make the plan read like a lived-in neighborhood.
	var park := Rect2(map_rect.position + Vector2(map_rect.size.x * 0.64, map_rect.size.y * 0.05), Vector2(map_rect.size.x * 0.13, map_rect.size.y * 0.09))
	draw_rect(park, Color("527258"), true)
	for tree_index in range(5):
		var tree_point := park.position + Vector2(9.0 + float(tree_index) * 15.0, park.size.y * 0.5)
		draw_circle(tree_point, 3.4, Color("80956f"))

func _draw_region_buildings(region_id: String, center: Vector2, explored: bool) -> void:
	var roof := Color("78837b") if explored else Color("707670")
	var trim := Color("c3c8bc") if explored else Color("90958e")
	match region_id:
		"supermarket":
			for index in range(3):
				var building := Rect2(center + Vector2(-31.0 + float(index) * 22.0, -13.0), Vector2(18.0, 24.0))
				draw_rect(building, roof, true)
				draw_rect(building, trim, false, 1.1)
		"residential":
			for row in range(2):
				for column in range(3):
					var building := Rect2(center + Vector2(-31.0 + float(column) * 21.0, -15.0 + float(row) * 19.0), Vector2(16.0, 13.0))
					draw_rect(building, roof, true)
		"school":
			draw_rect(Rect2(center + Vector2(-31.0, -14.0), Vector2(62.0, 28.0)), roof, true)
			draw_rect(Rect2(center + Vector2(23.0, 7.0), Vector2(8.0, 7.0)), Color("73906d") if explored else Color("717a72"), true)
		"community_center":
			for index in range(3):
				var building := Rect2(center + Vector2(-31.0 + float(index) * 23.0, -12.0), Vector2(19.0, 24.0))
				draw_rect(building, roof, true)
		"central_shelter":
			draw_rect(Rect2(center + Vector2(-24.0, -14.0), Vector2(48.0, 28.0)), Color("68836d") if explored else roof, true)

func _draw_city_minimap(floor_rect: Rect2) -> void:
	var road := Rect2(floor_rect.position + Vector2(floor_rect.size.x * 0.31, 0.0), Vector2(floor_rect.size.x * 0.38, floor_rect.size.y))
	draw_rect(floor_rect, Color("48534a"), true)
	draw_rect(road.grow(7.0), Color("92998b"), true)
	draw_rect(road, Color("303936"), true)
	draw_line(Vector2(road.get_center().x, road.position.y), Vector2(road.get_center().x, road.end.y), Color("a49973"), 1.2, true)
	for side in [-1.0, 1.0]:
		var building_x := floor_rect.position.x + (0.10 if side < 0.0 else 0.77) * floor_rect.size.x
		for building_index in range(4):
			var building_y := floor_rect.position.y + 8.0 + float(building_index) * (floor_rect.size.y - 20.0) / 4.0
			draw_rect(Rect2(Vector2(building_x, building_y), Vector2(floor_rect.size.x * 0.13, floor_rect.size.y * 0.15)), Color("65716a"), true)
	for marker in map_state.interactive_markers.values():
		var marker_position: Vector3 = marker["position"]
		if marker_position.z < 14.0:
			continue
		_draw_interactive_marker(_world_to_city_minimap(marker_position, floor_rect), String(marker["kind"]), 3.5)
	if map_state.objective_name != "":
		var target: Vector3 = map_state.objective_position
		var manager := get_tree().get_first_node_in_group("world_zone_manager")
		if is_instance_valid(manager) and bool(manager.get("central_final_world")):
			target = manager.call("get_final_navigation_target", target)
		var target_is_visible := target.z >= 14.0 and target.z <= 82.0 and absf(target.x) <= 14.0
		var objective_ratio := Vector2((target.x + 14.0) / 28.0, (target.z - 14.0) / 68.0)
		var projected_objective := floor_rect.position + objective_ratio * floor_rect.size
		_draw_objective_route(_world_to_city_minimap(map_state.player_position, floor_rect), projected_objective, floor_rect, target_is_visible)
	_draw_player_arrow(_world_to_city_minimap(map_state.player_position, floor_rect), Color("69a9e8"))

func _world_to_city_minimap(world_position: Vector3, floor_rect: Rect2) -> Vector2:
	var x_ratio := clampf((world_position.x + 14.0) / 28.0, 0.0, 1.0)
	var y_ratio := clampf((world_position.z - 14.0) / 68.0, 0.0, 1.0)
	return floor_rect.position + Vector2(x_ratio * floor_rect.size.x, y_ratio * floor_rect.size.y)

func _supermarket_local_offset(world_position: Vector3) -> Vector2:
	return Vector2(clampf(world_position.x, -18.0, 18.0) * 2.2, clampf(world_position.z, -16.0, 68.0) * 4.2)

func _draw_player_arrow(point: Vector2, color: Color) -> void:
	draw_circle(point, 8.0, color)
	var forward := _player_heading_direction()
	var side := Vector2(-forward.y, forward.x)
	var nose := point + forward * 7.0
	var tail := point - forward * 4.0
	draw_colored_polygon(PackedVector2Array([nose, tail + side * 4.5, tail - side * 4.5]), Color("f2f6ee"))
	draw_circle(point, 1.6, color)

func _player_heading_direction() -> Vector2:
	if not is_instance_valid(player):
		return Vector2.UP
	var yaw := player.global_rotation.y
	return Vector2(-sin(yaw), -cos(yaw)).normalized()

func _full_map_local_position(map_rect: Rect2, region_id: String, world_position: Vector3) -> Vector2:
	if region_id == "supermarket":
		return _region_to_screen("supermarket", map_rect) + _supermarket_local_offset(world_position)
	if region_id == "outdoor":
		var progress := clampf((world_position.z - 14.0) / 64.0, 0.0, 1.0)
		return _region_to_screen("supermarket", map_rect).lerp(_region_to_screen("residential", map_rect), progress)
	var region_center := _region_to_screen(region_id, map_rect)
	var bounds := _minimap_region_bounds(region_id)
	var local_x := ((world_position.x - bounds.get_center().x) / bounds.size.x) * 34.0
	var local_y := ((world_position.z - bounds.get_center().y) / bounds.size.y) * 30.0
	return region_center + Vector2(local_x, local_y)

func _draw_interactive_marker(point: Vector2, kind: String, radius: float) -> void:
	var color := _marker_color(kind)
	match kind:
		"pickup":
			var diamond := PackedVector2Array([
				point + Vector2(0.0, -radius),
				point + Vector2(radius, 0.0),
				point + Vector2(0.0, radius),
				point + Vector2(-radius, 0.0)
			])
			draw_colored_polygon(diamond, color)
		"door":
			draw_rect(Rect2(point - Vector2(radius * 0.8, radius), Vector2(radius * 1.6, radius * 2.0)), color, true)
			draw_rect(Rect2(point - Vector2(radius * 0.8, radius), Vector2(radius * 1.6, radius * 2.0)), Color("e7f3f2"), false, 1.0)
		"hiding":
			draw_circle(point, radius, color)
			draw_circle(point, radius * 0.52, Color("303a36"))
		"save":
			draw_circle(point, radius, color)
			draw_line(point + Vector2(-radius * 0.52, 0.0), point + Vector2(radius * 0.52, 0.0), Color("241a2c"), 1.5)
			draw_line(point + Vector2(0.0, -radius * 0.52), point + Vector2(0.0, radius * 0.52), Color("241a2c"), 1.5)
		_:
			draw_circle(point, radius, color)

func _marker_color(kind: String) -> Color:
	match kind:
		"pickup": return Color("e7b64b")
		"door": return Color("67b6c5")
		"hiding": return Color("d8ded8")
		"save": return Color("b98be5")
		"npc": return Color("f0dfac")
		_: return Color("e7b64b")

func _draw_legend_item(point: Vector2, color: Color, label: String) -> void:
	draw_circle(point, 6.0, color)
	draw_string(ThemeDB.fallback_font, point + Vector2(13, 5), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("e4e7e2"))

func _world_to_minimap(world_position: Vector3, floor_rect: Rect2) -> Vector2:
	var normalized_x := clampf((world_position.x + MAP_BOUNDS.x * 0.5) / MAP_BOUNDS.x, 0.0, 1.0)
	var normalized_y := clampf((world_position.z + MAP_BOUNDS.y * 0.5) / MAP_BOUNDS.y, 0.0, 1.0)
	return floor_rect.position + Vector2(normalized_x * floor_rect.size.x, normalized_y * floor_rect.size.y)

func _region_to_screen(region_id: String, map_rect: Rect2) -> Vector2:
	return map_rect.position + map_state.get_region_map_position(region_id) * map_rect.size
