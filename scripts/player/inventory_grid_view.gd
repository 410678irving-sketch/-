extends Control
class_name InventoryGridView

signal selection_changed(item_id: String)
signal item_activated(item_id: String)

const COLUMNS := 3
const ROWS := 4
const CELL_SIZE := Vector2(104.0, 70.0)
const GAP := 7.0

var inventory: PlayerInventory
var selected_item_id := ""
var arrangement_mode := false

func configure(contents: PlayerInventory) -> void:
	inventory = contents
	inventory.contents_changed.connect(_on_contents_changed)
	custom_minimum_size = Vector2(COLUMNS * CELL_SIZE.x + (COLUMNS - 1) * GAP, ROWS * CELL_SIZE.y + (ROWS - 1) * GAP)
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	_on_contents_changed()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	for y in range(ROWS):
		for x in range(COLUMNS):
			var cell_rect := _cell_rect(Vector2i(x, y))
			draw_rect(cell_rect, Color("1c2727"), true)
			draw_rect(cell_rect, Color("697a70"), false, 1.5)
	if inventory == null:
		return
	for item_id in inventory.item_positions:
		var origin: Vector2i = inventory.item_positions[item_id]
		var footprint: Vector2i = inventory.item_sizes[item_id]
		var item_rect := Rect2(
			Vector2(origin.x * (CELL_SIZE.x + GAP), origin.y * (CELL_SIZE.y + GAP)),
			Vector2(footprint.x * CELL_SIZE.x + (footprint.x - 1) * GAP, footprint.y * CELL_SIZE.y + (footprint.y - 1) * GAP)
		)
		var color := _item_color(String(item_id))
		draw_rect(item_rect, color, true)
		draw_rect(item_rect, Color("f5e7c4") if String(item_id) == selected_item_id else color.lightened(0.42), false, 3.0 if String(item_id) == selected_item_id else 1.5)
		var item_name := String(inventory.item_names.get(item_id, item_id))
		draw_string(font, item_rect.position + Vector2(5.0, item_rect.size.y * 0.55), item_name, HORIZONTAL_ALIGNMENT_CENTER, item_rect.size.x - 10.0, 15, Color("fff4dc"))
		var footprint_label := "%d×%d" % [footprint.x, footprint.y]
		draw_string(font, item_rect.position + Vector2(5.0, 18.0), footprint_label, HORIZONTAL_ALIGNMENT_LEFT, item_rect.size.x - 10.0, 12, Color("e1d8bd"))
		if int(inventory.item_counts.get(item_id, 1)) > 1:
			draw_string(font, item_rect.position + item_rect.size - Vector2(25.0, 6.0), "×%d" % int(inventory.item_counts[item_id]), HORIZONTAL_ALIGNMENT_RIGHT, 20.0, 13, Color("fff4dc"))

func _cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(Vector2(cell.x * (CELL_SIZE.x + GAP), cell.y * (CELL_SIZE.y + GAP)), CELL_SIZE)

func _item_rect(item_id: String) -> Rect2:
	var origin: Vector2i = inventory.item_positions[item_id]
	var footprint: Vector2i = inventory.item_sizes[item_id]
	return Rect2(Vector2(origin.x * (CELL_SIZE.x + GAP), origin.y * (CELL_SIZE.y + GAP)), Vector2(footprint.x * CELL_SIZE.x + (footprint.x - 1) * GAP, footprint.y * CELL_SIZE.y + (footprint.y - 1) * GAP))

func _item_color(item_id: String) -> Color:
	match item_id:
		"flashlight":
			return Color("56656b")
		"staff_key":
			return Color("9e8145")
		"paper_map":
			return Color("778a73")
		"chocolate":
			return Color("6d493a")
		"cookie":
			return Color("a77c4b")
		"riceball":
			return Color("77796b")
		"energy_bar":
			return Color("914c3c")
		_:
			return Color("65736d")

func select_relative(direction: Vector2i) -> void:
	if inventory == null or inventory.item_positions.is_empty():
		return
	if not inventory.item_positions.has(selected_item_id):
		_select_item(String(inventory.item_positions.keys()[0]))
		return
	var current_origin: Vector2i = inventory.item_positions[selected_item_id]
	var current_size: Vector2i = inventory.item_sizes[selected_item_id]
	var current_center := Vector2(current_origin) + Vector2(current_size) * 0.5
	var best_id := ""
	var best_score := INF
	for item_id in inventory.item_positions:
		if String(item_id) == selected_item_id:
			continue
		var origin: Vector2i = inventory.item_positions[item_id]
		var footprint: Vector2i = inventory.item_sizes[item_id]
		var center := Vector2(origin) + Vector2(footprint) * 0.5
		var delta := center - current_center
		var forward := delta.dot(Vector2(direction))
		if forward <= 0.0:
			continue
		var lateral := absf(delta.x * direction.y - delta.y * direction.x)
		var score := forward + lateral * 1.8
		if score < best_score:
			best_score = score
			best_id = String(item_id)
	if best_id == "":
		var wrap_score := INF
		for item_id in inventory.item_positions:
			if String(item_id) == selected_item_id:
				continue
			var origin: Vector2i = inventory.item_positions[item_id]
			var footprint: Vector2i = inventory.item_sizes[item_id]
			var center := Vector2(origin) + Vector2(footprint) * 0.5
			var projection := center.dot(Vector2(direction))
			if projection < wrap_score:
				wrap_score = projection
				best_id = String(item_id)
	if best_id != "":
		_select_item(best_id)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if arrangement_mode:
			var cell := Vector2i(int(event.position.x / (CELL_SIZE.x + GAP)), int(event.position.y / (CELL_SIZE.y + GAP)))
			inventory.move_item_to(selected_item_id, cell)
			accept_event()
			return
		var item_id := _item_at(event.position)
		if item_id != "":
			if item_id == selected_item_id and event.double_click:
				item_activated.emit(item_id)
			else:
				_select_item(item_id)
		accept_event()
	elif event is InputEventScreenTouch and event.pressed:
		if arrangement_mode:
			var cell := Vector2i(int(event.position.x / (CELL_SIZE.x + GAP)), int(event.position.y / (CELL_SIZE.y + GAP)))
			inventory.move_item_to(selected_item_id, cell)
			accept_event()
			return
		var item_id := _item_at(event.position)
		if item_id != "":
			_select_item(item_id)
		accept_event()

func _item_at(point: Vector2) -> String:
	if inventory == null:
		return ""
	for item_id in inventory.item_positions:
		if _item_rect(String(item_id)).has_point(point):
			return String(item_id)
	return ""

func _select_item(item_id: String) -> void:
	selected_item_id = item_id
	selection_changed.emit(item_id)
	queue_redraw()

func set_arrangement_mode(enabled: bool, item_id: String = "") -> void:
	arrangement_mode = enabled
	if enabled and item_id != "" and inventory.item_positions.has(item_id):
		_select_item(item_id)
	else:
		queue_redraw()

func move_arranged_item(direction: Vector2i) -> void:
	if arrangement_mode and selected_item_id != "":
		inventory.move_item(selected_item_id, direction)

func rotate_arranged_item() -> void:
	if arrangement_mode and selected_item_id != "":
		inventory.rotate_item(selected_item_id)

func _on_contents_changed() -> void:
	if inventory == null:
		return
	if not inventory.item_positions.has(selected_item_id):
		selected_item_id = String(inventory.item_positions.keys()[0]) if not inventory.item_positions.is_empty() else ""
	selection_changed.emit(selected_item_id)
	queue_redraw()
