extends Node
class_name GameSaveSystem

const SCHEMA_VERSION := 1

var save_path_override := ""
var last_error := ""
var save_history: Array[Dictionary] = []
var last_checkpoint_data: Dictionary = {}
var revival_count := 0
var collected_pickup_ids: Array[String] = []
var pickup_catalog: Dictionary = {}
var badges: Array[String] = []
var completed_puzzles: Dictionary = {}

func _ready() -> void:
	var saved := _read_save_data()
	if bool(saved.get("ok", false)):
		last_checkpoint_data = saved["data"].duplicate(true)
		last_checkpoint_data["is_player_save"] = true
		_load_history(last_checkpoint_data)
		revival_count = int(last_checkpoint_data.get("revival_count", 0))
		collected_pickup_ids.assign(last_checkpoint_data.get("world", {}).get("collected_pickup_ids", []))
		badges.assign(last_checkpoint_data.get("badges", []))
		completed_puzzles = last_checkpoint_data.get("completed_puzzles", {}).duplicate(true)

func register_initial_checkpoint(player: Node) -> void:
	if last_checkpoint_data.is_empty():
		last_checkpoint_data = _build_snapshot(player)

func register_tutorial_fallback_checkpoint(player: Node, checkpoint_position: Vector3, checkpoint_rotation_y: float = 0.0) -> void:
	var snapshot := _build_snapshot(player)
	var player_data: Dictionary = snapshot["player"]
	player_data["position"] = _vector_to_array(checkpoint_position)
	player_data["rotation_y"] = checkpoint_rotation_y
	snapshot["san"] = 70
	last_checkpoint_data = snapshot.duplicate(true)

func save_game(player: Node) -> bool:
	if not bool(player.get("is_in_safe_room")):
		last_error = "必須在安全室內使用存檔設備。"
		return false
	var snapshot := _build_snapshot(player)
	snapshot["is_player_save"] = true
	var next_history: Array[Dictionary] = save_history.duplicate(true)
	next_history.push_front({"saved_at": snapshot["saved_at"], "location_name": snapshot["world"]["location_name"]})
	if next_history.size() > 50:
		next_history.resize(50)
	snapshot["save_history"] = next_history
	if not _write_save_data(snapshot):
		return false
	save_history = next_history
	last_checkpoint_data = snapshot.duplicate(true)
	last_error = "遊戲已儲存。"
	return true

func load_game(player: Node) -> bool:
	if not bool(player.get("is_in_safe_room")):
		last_error = "必須在安全室內使用讀檔設備。"
		return false
	var saved := _read_save_data()
	if not bool(saved.get("ok", false)):
		last_error = String(saved.get("error", "找不到有效存檔。"))
		return false
	var data: Dictionary = saved["data"]
	var world_data: Dictionary = data.get("world", {})
	var zone_manager := get_tree().get_first_node_in_group("world_zone_manager") as WorldZoneManager
	if is_instance_valid(zone_manager):
		var player_data: Dictionary = data.get("player", {})
		var region_id := _infer_saved_region(data, zone_manager.current_region_id)
		var position := _array_to_vector(player_data.get("position", [0.0, 0.0, 0.0]))
		var rotation_y := float(player_data.get("rotation_y", 0.0))
		var region_restored: bool = await zone_manager.restore_saved_location(region_id, position, rotation_y)
		if not region_restored:
			last_error = "存檔區域載入失敗，角色位置沒有變更。"
			return false
	if not _apply_snapshot(player, data, false):
		last_error = "存檔資料無法套用，遊戲狀態未變更。"
		return false
	last_checkpoint_data = data.duplicate(true)
	last_error = "已讀取存檔。"
	return true

var restoring_checkpoint := false

func restore_last_checkpoint(player: Node) -> bool:
	if restoring_checkpoint or not is_instance_valid(player):
		return false
	restoring_checkpoint = true
	var manager := get_tree().get_first_node_in_group("world_zone_manager") as WorldZoneManager
	if is_instance_valid(manager) and manager.recover_central_final_run(player):
		revival_count += 1
		restoring_checkpoint = false
		last_error = "已在中央安全室復活，測驗進度保留。"
		return true
	var checkpoint := last_checkpoint_data.duplicate(true)
	if checkpoint.is_empty():
		# A new game always registers its initial checkpoint when the player spawns.
		restoring_checkpoint = false
		last_error = "找不到安全記錄點。"
		return false
	if not _validate_snapshot(checkpoint):
		restoring_checkpoint = false
		last_error = "安全記錄點資料無效。"
		return false
	var player_data: Dictionary = checkpoint["player"]
	var region_id := _infer_saved_region(checkpoint, manager.current_region_id if is_instance_valid(manager) else "")
	if is_instance_valid(manager):
		# Load and activate the checkpoint's district before applying its position.
		# The player must remain collapsed until the asynchronous load finishes.
		var restored: bool = await manager.restore_saved_location(region_id, _array_to_vector(player_data["position"]), float(player_data.get("rotation_y", 0.0)))
		if not restored:
			restoring_checkpoint = false
			last_error = "安全記錄點所在區域載入失敗。"
			return false
	if not is_instance_valid(player) or not _apply_snapshot(player, checkpoint, true):
		restoring_checkpoint = false
		last_error = "無法套用安全記錄點。"
		return false
	revival_count += 1
	checkpoint["revival_count"] = revival_count
	checkpoint["save_history"] = save_history.duplicate(true)
	last_checkpoint_data = checkpoint.duplicate(true)
	if bool(checkpoint.get("is_player_save", false)) and FileAccess.file_exists(_get_save_path()):
		_write_save_data(checkpoint)
	player.call("finish_san_collapse", 70)
	restoring_checkpoint = false
	last_error = "已返回最後的安全記錄點。"
	return true
func mark_pickup_collected(pickup_id: String) -> void:
	if pickup_id.is_empty() or collected_pickup_ids.has(pickup_id):
		return
	collected_pickup_ids.append(pickup_id)

func is_pickup_collected(pickup_id: String) -> bool:
	return collected_pickup_ids.has(pickup_id)

func register_pickup(pickup: InventoryPickup) -> void:
	if pickup.pickup_id.is_empty():
		pickup.pickup_id = pickup.name
	# Restorative snacks return on a local timer instead of being permanently
	# removed by checkpoint collection tracking.
	if pickup.snack_san_restore > 0:
		pickup.remove_from_group("persistent_pickups")
		pickup_catalog.erase(pickup.pickup_id)
		return
	pickup.add_to_group("persistent_pickups")
	pickup_catalog[pickup.pickup_id] = {
		"scene_path": pickup.scene_file_path,
		"parent_path": pickup.get_parent().get_path(),
		"position": pickup.global_position,
		"rotation": pickup.global_rotation,
		"item_id": pickup.item_id,
		"item_name": pickup.item_name,
		"item_color": [pickup.item_color.r, pickup.item_color.g, pickup.item_color.b, pickup.item_color.a],
		"snack_san_restore": pickup.snack_san_restore
	}
	if is_pickup_collected(pickup.pickup_id):
		pickup.queue_free()

func award_region_badge(region_id: String) -> void:
	if not MapProgress.PUZZLE_REGION_IDS.has(region_id):
		return
	var badge_id := "badge_" + region_id
	if not badges.has(badge_id):
		badges.append(badge_id)

func _build_snapshot(player: Node) -> Dictionary:
	var inventory := player.get("inventory") as PlayerInventory
	var san_manager := get_node("/root/SANManager") as SanManager
	var map_state := get_node("/root/WorldMap") as MapProgress
	var known_locations: Dictionary = {}
	for location_id in map_state.known_locations:
		var location: Dictionary = map_state.known_locations[location_id]
		known_locations[String(location_id)] = {
			"label": String(location.get("label", "")),
			"position": _vector_to_array(location.get("position", Vector3.ZERO)),
			"category": String(location.get("category", "important"))
		}
	var current_scene := get_tree().current_scene
	var staff_door := current_scene.find_child("StaffPassageDoor", true, false) as LockedDoor if current_scene else null
	var zone_manager := get_tree().get_first_node_in_group("world_zone_manager") as WorldZoneManager
	var region_id := zone_manager.current_region_id if is_instance_valid(zone_manager) else ""
	var camera_pivot := player.get_node_or_null("CameraPivot") as Node3D
	var saved_inventory := inventory.get_persisted_contents()
	return {
		"schema_version": SCHEMA_VERSION,
		"is_player_save": false,
		"saved_at": Time.get_datetime_string_from_system(),
		"player": {
			"position": _vector_to_array(player.global_position),
			"rotation_y": player.global_rotation.y,
			"camera_rotation": _vector_to_array(camera_pivot.rotation if camera_pivot else Vector3.ZERO)
		},
		"player_code": (get_node("/root/GameSession") as GameSessionState).player_code,
		"run_id": (get_node("/root/GameSession") as GameSessionState).ensure_run_id(),
		"san": san_manager.current_san,
		"inventory": {
			"item_counts": saved_inventory["item_counts"],
			"item_names": saved_inventory["item_names"]
		},
		"mission": {"current_objective": map_state.objective_name},
		"world": {
			"region_id": region_id,
			"location_name": _describe_save_location(player, map_state, region_id),
			"map_unlocked": map_state.map_unlocked or inventory.has_item("paper_map"),
			"staff_door_open": staff_door.is_open if staff_door else false,
			"staff_door_unlocked": staff_door.is_unlocked if staff_door else false,
			"collected_pickup_ids": collected_pickup_ids.duplicate(),
			"explored_regions": map_state.explored_regions.duplicate(true),
			"completed_regions": map_state.completed_regions.duplicate(true),
			"completed_questions_by_region": map_state.completed_questions_by_region.duplicate(true),
			"known_locations": known_locations,
			"map_player_position": _vector_to_array(map_state.player_position),
			"objective_position": _vector_to_array(map_state.objective_position)
		},
		"badges": badges.duplicate(),
		"completed_puzzles": completed_puzzles.duplicate(true),
		"revival_count": revival_count,
		"scaffold_uses": (get_node("/root/GameSession") as GameSessionState).scaffold_uses,
		"has_world_key": (get_node("/root/GameSession") as GameSessionState).has_world_key,
		"final_run": _get_final_run_state(region_id),
		"play_duration_seconds": get_node("/root/GameSession").call("get_play_duration_seconds") if get_node_or_null("/root/GameSession") != null else 0
	}

func _describe_save_location(player: Node, map_state: MapProgress, region_id: String) -> String:
	var region_names := {"supermarket": "超市", "outdoor": "社區街道", "residential": "住宅區", "school": "學校", "community_center": "畫室", "central_shelter": "中央避難所"}
	var region_name := String(region_names.get(region_id, "目前區域"))
	for room in get_tree().get_nodes_in_group("safe_rooms"):
		if not is_instance_valid(room):
			continue
		var local_position: Vector3 = room.to_local(player.global_position)
		if absf(local_position.x) <= 2.8 and absf(local_position.z) <= 2.8 and local_position.y >= -0.8 and local_position.y <= 3.2:
			return "%s・%s（記錄設備旁）" % [region_name, String(room.get("display_name"))]
	var closest_label := ""
	var closest_distance := INF
	for location in map_state.known_locations.values():
		var location_position: Vector3 = location.get("position", Vector3.ZERO)
		var distance: float = player.global_position.distance_to(location_position)
		if distance < closest_distance:
			closest_distance = distance
			closest_label = String(location.get("label", ""))
	if not closest_label.is_empty() and closest_distance <= 18.0:
		return "%s・%s附近" % [region_name, closest_label]
	return "%s・安全記錄點" % region_name

func get_location_description(data: Dictionary) -> String:
	var world_data: Dictionary = data.get("world", {})
	var location_name := String(world_data.get("location_name", ""))
	if not location_name.is_empty():
		return location_name
	var region_id := _infer_saved_region(data, "")
	var region_names := {"supermarket": "超市", "outdoor": "社區街道", "residential": "住宅區", "school": "學校", "community_center": "畫室", "central_shelter": "中央避難所"}
	var region_name := String(region_names.get(region_id, "安全記錄點"))
	var player_data: Dictionary = data.get("player", {})
	var saved_position := _array_to_vector(player_data.get("position", [0.0, 0.0, 0.0]))
	var known_locations: Dictionary = world_data.get("known_locations", {})
	var nearest_name := ""
	var nearest_distance := INF
	for location in known_locations.values():
		var location_position: Vector3 = _array_to_vector(location.get("position", [0.0, 0.0, 0.0]))
		var distance: float = saved_position.distance_to(location_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_name = String(location.get("label", ""))
	if not nearest_name.is_empty() and nearest_distance <= 18.0:
		return "%s・%s附近" % [region_name, nearest_name]
	return "%s・安全記錄點" % region_name

func _infer_saved_region(data: Dictionary, fallback_region: String) -> String:
	var world_data: Dictionary = data.get("world", {})
	var saved_region := String(world_data.get("region_id", ""))
	if not saved_region.is_empty():
		return saved_region
	var known_locations: Dictionary = world_data.get("known_locations", {})
	for location_id in known_locations.keys():
		var id := String(location_id)
		if id.begins_with("safe_room_front") or id.begins_with("safe_room_back"):
			return "supermarket"
		if id.begins_with("residential_safe"):
			return "residential"
		if id.begins_with("school_safe"):
			return "school"
		if id.begins_with("community_safe"):
			return "community_center"
		if id == "central_safe_room":
			return "central_shelter"
	return fallback_region

func _apply_snapshot(player: Node, data: Dictionary, collapse_restore: bool) -> bool:
	if not _validate_snapshot(data):
		return false
	var player_data: Dictionary = data["player"]
	var world_data: Dictionary = data["world"]
	var inventory_data: Dictionary = data["inventory"]
	var map_state := get_node("/root/WorldMap") as MapProgress
	var inventory := player.get("inventory") as PlayerInventory
	player.global_position = _array_to_vector(player_data["position"])
	player.global_rotation.y = float(player_data.get("rotation_y", 0.0))
	var camera_pivot := player.get_node_or_null("CameraPivot") as Node3D
	if camera_pivot:
		camera_pivot.rotation = _array_to_vector(player_data.get("camera_rotation", [0.0, 0.0, 0.0]))
	inventory.restore_contents(inventory_data.get("item_counts", {}), inventory_data.get("item_names", {}))
	player.set("has_flashlight", inventory.has_item("flashlight"))
	var flashlight := player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D/Flashlight") as SpotLight3D
	if flashlight:
		flashlight.visible = false
	var san_manager := get_node("/root/SANManager") as SanManager
	san_manager.reset_san(70 if collapse_restore else int(data.get("san", SanManager.MAX_SAN)))
	var mission: Dictionary = data.get("mission", {})
	map_state.objective_name = String(mission.get("current_objective", ""))
	map_state.objective_position = _array_to_vector(world_data.get("objective_position", [0.0, 0.0, 0.0]))
	map_state.player_position = _array_to_vector(world_data.get("map_player_position", player_data["position"]))
	map_state.explored_regions = world_data.get("explored_regions", {}).duplicate(true)
	map_state.completed_regions = world_data.get("completed_regions", {}).duplicate(true)
	map_state.completed_questions_by_region = world_data.get("completed_questions_by_region", {}).duplicate(true)
	map_state.map_unlocked = bool(world_data.get("map_unlocked", inventory.has_item("paper_map")))
	if player.has_method("_refresh_inventory"):
		player.call("_refresh_inventory")
	map_state.known_locations.clear()
	for location_id in world_data.get("known_locations", {}):
		var location: Dictionary = world_data["known_locations"][location_id]
		map_state.known_locations[String(location_id)] = {
			"label": String(location.get("label", "")),
			"position": _array_to_vector(location.get("position", [0.0, 0.0, 0.0])),
			"category": String(location.get("category", "important"))
		}
	map_state.map_changed.emit()
	collected_pickup_ids.assign(world_data.get("collected_pickup_ids", []))
	badges.assign(data.get("badges", []))
	completed_puzzles = data.get("completed_puzzles", {}).duplicate(true)
	revival_count = int(data.get("revival_count", revival_count))
	var session: Node = get_node_or_null("/root/GameSession")
	if is_instance_valid(session):
		session.restore_run_id(String(data.get("run_id", "")))
		if not String(data.get("player_code", "")).is_empty():
			session.player_code = String(data["player_code"])
		session.set_elapsed_seconds(float(data.get("play_duration_seconds", session.elapsed_seconds)))
		session.scaffold_uses = int(data.get("scaffold_uses", 0))
		session.has_world_key = bool(data.get("has_world_key", false))
		if bool(completed_puzzles.get("central_final_challenge", false)):
			session.finish_run()
	var final_controller := get_tree().get_first_node_in_group("central_final_controller")
	if is_instance_valid(final_controller):
		var run_data: Dictionary = data.get("final_run", {})
		if run_data.is_empty() and bool(completed_puzzles.get("central_final_challenge", false)):
			run_data = {"stage": "complete"}
		final_controller.call("restore_run_state", run_data)
	_restore_pickups_to_snapshot()
	var current_scene := get_tree().current_scene
	var door := current_scene.find_child("StaffPassageDoor", true, false) as LockedDoor if current_scene else null
	if door:
		door.is_unlocked = bool(world_data.get("staff_door_unlocked", world_data.get("staff_door_open", false)))
		door.set_open(bool(world_data.get("staff_door_open", false)))
	player.set("safe_room_san_accumulator", 0.0)
	return true

func _restore_pickups_to_snapshot() -> void:
	var present: Dictionary = {}
	for pickup in get_tree().get_nodes_in_group("persistent_pickups"):
		if not is_instance_valid(pickup) or pickup.is_queued_for_deletion():
			continue
		var id := String(pickup.get("pickup_id"))
		present[id] = true
		if collected_pickup_ids.has(id):
			pickup.queue_free()
	for pickup_id in pickup_catalog:
		if collected_pickup_ids.has(pickup_id) or present.has(pickup_id):
			continue
		var descriptor: Dictionary = pickup_catalog[pickup_id]
		var parent := get_node_or_null(descriptor["parent_path"] as NodePath)
		if parent == null:
			parent = get_tree().current_scene
		if parent == null:
			continue
		var packed := load(String(descriptor["scene_path"])) as PackedScene
		if packed == null:
			continue
		var pickup := packed.instantiate() as InventoryPickup
		pickup.pickup_id = String(pickup_id)
		pickup.item_id = String(descriptor["item_id"])
		pickup.item_name = String(descriptor["item_name"])
		var color_values: Array = descriptor["item_color"]
		pickup.item_color = Color(float(color_values[0]), float(color_values[1]), float(color_values[2]), float(color_values[3]))
		pickup.snack_san_restore = int(descriptor["snack_san_restore"])
		parent.add_child(pickup)
		pickup.global_position = descriptor["position"]
		pickup.global_rotation = descriptor["rotation"]

func _read_save_data() -> Dictionary:
	var base_path := _get_save_path()
	for candidate in [base_path, base_path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var file := FileAccess.open(candidate, FileAccess.READ)
		if file == null:
			continue
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		file.close()
		if _validate_snapshot(parsed):
			return {"ok": true, "data": parsed, "path": candidate}
	last_error = "沒有可讀取的有效存檔。"
	return {"ok": false, "error": last_error}

func _write_save_data(data: Dictionary) -> bool:
	var path := _get_save_path()
	var temp_path := path + ".tmp"
	var backup_path := path + ".bak"
	var temp_abs := _to_absolute_path(temp_path)
	var save_abs := _to_absolute_path(path)
	var backup_abs := _to_absolute_path(backup_path)
	if FileAccess.file_exists(temp_path):
		DirAccess.remove_absolute(temp_abs)
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		last_error = "無法建立暫存存檔（錯誤 %d）。" % FileAccess.get_open_error()
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		last_error = "寫入暫存存檔失敗（錯誤 %d）。" % write_error
		return false

	var had_original := FileAccess.file_exists(path)
	if had_original:
		if FileAccess.file_exists(backup_path):
			DirAccess.remove_absolute(backup_abs)
		var copy_error := DirAccess.copy_absolute(save_abs, backup_abs)
		if copy_error != OK:
			last_error = "無法保留原存檔備份；原存檔未變更。"
			return false
		var remove_error := DirAccess.remove_absolute(save_abs)
		if remove_error != OK:
			last_error = "無法更新存檔；原存檔備份仍保留。"
			return false
	var rename_error := DirAccess.rename_absolute(temp_abs, save_abs)
	if rename_error != OK:
		if had_original and FileAccess.file_exists(backup_path):
			DirAccess.copy_absolute(backup_abs, save_abs)
		last_error = "存檔提交失敗（錯誤 %d）；原存檔已保留。" % rename_error
		return false
	return true

func _validate_snapshot(value: Variant) -> bool:
	if typeof(value) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = value
	if int(data.get("schema_version", 0)) != SCHEMA_VERSION:
		return false
	if typeof(data.get("player")) != TYPE_DICTIONARY or typeof(data.get("world")) != TYPE_DICTIONARY or typeof(data.get("inventory")) != TYPE_DICTIONARY:
		return false
	var player_data: Dictionary = data["player"]
	var inventory_data: Dictionary = data["inventory"]
	return _valid_vector(player_data.get("position")) and _valid_vector(player_data.get("camera_rotation", [0.0, 0.0, 0.0])) and _is_number(data.get("san")) and int(data["san"]) >= 0 and int(data["san"]) <= SanManager.MAX_SAN and typeof(inventory_data.get("item_counts")) == TYPE_DICTIONARY and typeof(inventory_data.get("item_names")) == TYPE_DICTIONARY

func _valid_vector(value: Variant) -> bool:
	if typeof(value) != TYPE_ARRAY or value.size() != 3:
		return false
	return _is_number(value[0]) and _is_number(value[1]) and _is_number(value[2])

func _is_number(value: Variant) -> bool:
	return typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT

func _vector_to_array(value: Vector3) -> Array:
	return [value.x, value.y, value.z]

func _array_to_vector(value: Variant) -> Vector3:
	if not _valid_vector(value):
		return Vector3.ZERO
	return Vector3(float(value[0]), float(value[1]), float(value[2]))

func _get_save_path() -> String:
	return save_path_override if not save_path_override.is_empty() else "user://equation_zero_save.json"

func _to_absolute_path(path: String) -> String:
	return ProjectSettings.globalize_path(path) if path.begins_with("user://") or path.begins_with("res://") else path

func _load_history(snapshot: Dictionary) -> void:
	save_history.clear()
	var entries: Variant = snapshot.get("save_history", [])
	if entries is Array:
		for entry in entries:
			if entry is Dictionary and entry.has("saved_at") and entry.has("location_name"):
				save_history.append({"saved_at": String(entry["saved_at"]), "location_name": String(entry["location_name"])})
	if not save_history.is_empty():
		return
	if bool(snapshot.get("is_player_save", false)):
		save_history.append({"saved_at": String(snapshot.get("saved_at", "時間不明")), "location_name": get_location_description(snapshot)})
	# Older versions kept one previous snapshot as a backup.
	var backup_path := _get_save_path() + ".bak"
	if not FileAccess.file_exists(backup_path):
		return
	var file := FileAccess.open(backup_path, FileAccess.READ)
	if file == null:
		return
	var backup: Variant = JSON.parse_string(file.get_as_text())
	if _validate_snapshot(backup) and bool(backup.get("is_player_save", true)):
		var entry := {"saved_at": String(backup.get("saved_at", "時間不明")), "location_name": get_location_description(backup)}
		if not save_history.has(entry):
			save_history.append(entry)

func get_save_history() -> Array[Dictionary]:
	return save_history.duplicate(true)

func _get_final_run_state(_region_id: String) -> Dictionary:
	var controller := get_tree().get_first_node_in_group("central_final_controller")
	return controller.call("get_run_state") if is_instance_valid(controller) else {}

# Keep the on-disk save available for an explicit load.
func reset_runtime_for_new_game() -> void:
	last_checkpoint_data.clear()
	revival_count = 0
	collected_pickup_ids.clear()
	completed_puzzles.clear()
	badges.clear()
	last_error = ""
