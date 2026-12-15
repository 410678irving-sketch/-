extends Node
class_name PlayerInventory

signal contents_changed

const GRID_COLUMNS := 3
const GRID_ROWS := 4
const ITEM_SIZES := {
	"flashlight": Vector2i(2, 1),
	"staff_key": Vector2i(2, 1),
	"paper_map": Vector2i(2, 1),
	"riceball": Vector2i(1, 1),
	"energy_bar": Vector2i(1, 2),
	"chocolate": Vector2i(1, 1),
	"cookie": Vector2i(1, 1)
}
const DEFAULT_ITEM_SIZE := Vector2i(1, 1)
const STACK_LIMIT := 3

var item_counts: Dictionary = {}
var item_names: Dictionary = {}
var item_positions: Dictionary = {}
var item_sizes: Dictionary = {}
var withdrawn_items: Dictionary = {}

func add_item(item_id: String, display_name: String) -> bool:
	if withdrawn_items.has(item_id):
		return false
	if item_counts.has(item_id):
		if int(item_counts[item_id]) >= STACK_LIMIT:
			return false
		item_counts[item_id] = int(item_counts[item_id]) + 1
	else:
		var footprint: Vector2i = ITEM_SIZES.get(item_id, DEFAULT_ITEM_SIZE)
		var free_position := _find_free_position(footprint)
		if free_position.x < 0:
			return false
		item_positions[item_id] = free_position
		item_sizes[item_id] = footprint
		item_counts[item_id] = 1
	item_names[item_id] = display_name
	contents_changed.emit()
	return true

func _find_free_position(footprint: Vector2i, near_position: Vector2i = Vector2i(-1, -1)) -> Vector2i:
	var best_position := Vector2i(-1, -1)
	var best_distance := INF
	for y in range(GRID_ROWS - footprint.y + 1):
		for x in range(GRID_COLUMNS - footprint.x + 1):
			var position := Vector2i(x, y)
			if not _can_place("", position, footprint):
				continue
			if near_position.x < 0:
				return position
			var distance := absi(position.x - near_position.x) + absi(position.y - near_position.y)
			if distance < best_distance:
				best_distance = distance
				best_position = position
	return best_position

func move_item(item_id: String, direction: Vector2i) -> bool:
	if not item_positions.has(item_id):
		return false
	var destination: Vector2i = item_positions[item_id] + direction
	return move_item_to(item_id, destination)

func move_item_to(item_id: String, destination: Vector2i) -> bool:
	if not item_positions.has(item_id):
		return false
	if not _can_place(item_id, destination, item_sizes[item_id]):
		return false
	item_positions[item_id] = destination
	contents_changed.emit()
	return true

func rotate_item(item_id: String) -> bool:
	if not item_sizes.has(item_id):
		return false
	var current_size: Vector2i = item_sizes[item_id]
	var rotated_size := Vector2i(current_size.y, current_size.x)
	if not _can_place(item_id, item_positions[item_id], rotated_size):
		return false
	item_sizes[item_id] = rotated_size
	contents_changed.emit()
	return true

func _can_place(item_id: String, origin: Vector2i, footprint: Vector2i) -> bool:
	if origin.x < 0 or origin.y < 0 or origin.x + footprint.x > GRID_COLUMNS or origin.y + footprint.y > GRID_ROWS:
		return false
	for other_id in item_positions:
		if String(other_id) == item_id:
			continue
		var other_origin: Vector2i = item_positions[other_id]
		var other_size: Vector2i = item_sizes[other_id]
		var overlaps_x := origin.x < other_origin.x + other_size.x and origin.x + footprint.x > other_origin.x
		var overlaps_y := origin.y < other_origin.y + other_size.y and origin.y + footprint.y > other_origin.y
		if overlaps_x and overlaps_y:
			return false
	return true

func has_item(item_id: String) -> bool:
	return int(item_counts.get(item_id, 0)) > 0

func remove_item(item_id: String, amount: int = 1) -> bool:
	if amount <= 0 or not has_item(item_id):
		return false
	var remaining := int(item_counts[item_id]) - amount
	if remaining <= 0:
		item_counts.erase(item_id)
		item_names.erase(item_id)
		item_positions.erase(item_id)
		item_sizes.erase(item_id)
	else:
		item_counts[item_id] = remaining
	contents_changed.emit()
	return true

func take_out_item(item_id: String) -> bool:
	if not has_item(item_id) or withdrawn_items.has(item_id):
		return false
	withdrawn_items[item_id] = {
		"count": int(item_counts[item_id]),
		"name": String(item_names.get(item_id, item_id)),
		"position": item_positions[item_id],
		"size": item_sizes[item_id]
	}
	item_counts.erase(item_id)
	item_names.erase(item_id)
	item_positions.erase(item_id)
	item_sizes.erase(item_id)
	contents_changed.emit()
	return true

func put_away_item(item_id: String) -> bool:
	if not withdrawn_items.has(item_id):
		return false
	var item: Dictionary = withdrawn_items[item_id]
	var destination: Vector2i = item["position"]
	var footprint: Vector2i = item["size"]
	if not _can_place(item_id, destination, footprint):
		destination = _find_free_position(footprint, destination)
	if destination.x < 0:
		return false
	item_counts[item_id] = int(item["count"])
	item_names[item_id] = String(item["name"])
	item_positions[item_id] = destination
	item_sizes[item_id] = footprint
	withdrawn_items.erase(item_id)
	contents_changed.emit()
	return true

func is_item_withdrawn(item_id: String) -> bool:
	return withdrawn_items.has(item_id)

func get_persisted_contents() -> Dictionary:
	var counts := item_counts.duplicate(true)
	var names := item_names.duplicate(true)
	for item_id in withdrawn_items:
		var item: Dictionary = withdrawn_items[item_id]
		counts[item_id] = int(item["count"])
		names[item_id] = String(item["name"])
	return {"item_counts": counts, "item_names": names}

func get_withdrawn_item_names() -> PackedStringArray:
	var names := PackedStringArray()
	for item_id in withdrawn_items:
		var item: Dictionary = withdrawn_items[item_id]
		names.append(String(item["name"]))
	return names

func get_inventory_text() -> String:
	if item_counts.is_empty():
		return "背包\n（目前沒有物品）"
	var lines: PackedStringArray = ["背包（%d 格）" % get_used_cell_count()]
	for item_id in item_counts:
		lines.append("%s × %d" % [item_names.get(item_id, item_id), item_counts[item_id]])
	return "\n".join(lines)

func get_used_cell_count() -> int:
	var used := 0
	for footprint in item_sizes.values():
		used += footprint.x * footprint.y
	return used

func restore_contents(counts: Dictionary, names: Dictionary) -> void:
	item_counts.clear()
	item_names.clear()
	item_positions.clear()
	item_sizes.clear()
	withdrawn_items.clear()
	for item_id in counts:
		var count := maxi(0, int(counts[item_id]))
		if count > 0:
			var restored_id := String(item_id)
			for _copy_index in range(mini(count, STACK_LIMIT)):
				if not add_item(restored_id, String(names.get(item_id, item_id))):
					break
	contents_changed.emit()
