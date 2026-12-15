extends Control
class_name TabletJoystick

var player: Node
var finger_index := -1
var center := Vector2.ZERO
var knob := Vector2.ZERO
var radius := 68.0
var dead_zone := 0.22
var active_actions: Array[StringName] = []

func configure(owner: Node) -> void:
	player = owner

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	center = size * 0.5
	knob = center
	set_process(true)

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		center = size * 0.5
		if finger_index < 0:
			knob = center
		queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and finger_index == -1:
			finger_index = event.index
			_update_stick(event.position)
			accept_event()
		elif not event.pressed and event.index == finger_index:
			_reset_stick()
			accept_event()
	elif event is InputEventScreenDrag and event.index == finger_index:
		_update_stick(event.position)
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and finger_index == -1:
			finger_index = -2
			_update_stick(get_local_mouse_position())
			accept_event()
		elif not event.pressed and finger_index == -2:
			_reset_stick()
			accept_event()
	elif event is InputEventMouseMotion and finger_index == -2:
		_update_stick(get_local_mouse_position())
		accept_event()

func _reset_stick() -> void:
	finger_index = -1
	knob = center
	_release_actions()
	queue_redraw()

func _update_stick(point: Vector2) -> void:
	var delta := point - center
	knob = center + delta.limit_length(radius)
	var normalized := (knob - center) / radius
	var wanted: Array[StringName] = []
	if normalized.y < -dead_zone:
		wanted.append("move_forward")
	if normalized.y > dead_zone:
		wanted.append("move_back")
	if normalized.x < -dead_zone:
		wanted.append("move_left")
	if normalized.x > dead_zone:
		wanted.append("move_right")
	for action in active_actions:
		if not wanted.has(action):
			player.call("set_touch_action", action, false)
	for action in wanted:
		if not active_actions.has(action):
			player.call("set_touch_action", action, true)
	active_actions = wanted
	queue_redraw()

func _release_actions() -> void:
	for action in active_actions:
		player.call("set_touch_action", action, false)
	active_actions.clear()

func _draw() -> void:
	draw_circle(center, radius + 8.0, Color(0.015, 0.04, 0.045, 0.48))
	draw_circle(center, radius, Color(0.18, 0.29, 0.27, 0.58))
	draw_arc(center, radius, 0.0, TAU, 48, Color(0.82, 0.88, 0.78, 0.72), 3.0)
	draw_circle(knob, 31.0, Color(0.75, 0.81, 0.67, 0.82))
	draw_arc(knob, 31.0, 0.0, TAU, 36, Color(0.96, 0.9, 0.7, 0.95), 2.0)
	draw_string(ThemeDB.fallback_font, Vector2(center.x - 24, center.y + radius + 24), "移動", HORIZONTAL_ALIGNMENT_CENTER, 48, 17, Color("f5f0df"))
