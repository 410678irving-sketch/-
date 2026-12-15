extends Control

const JOYSTICK_SCRIPT := preload("res://scripts/ui/tablet_joystick.gd")

var player: Node
var controls_panel: PanelContainer
var toggle_button: Button
var joystick: Control
var touch_mode := false
var controls_visible := false

func configure(owner: Node) -> void:
	player = owner
	if is_instance_valid(joystick):
		joystick.call("configure", owner)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# This full-screen container sits above the HUD; let clicks pass through to
	# panels such as inventory unless one of its own visible buttons is targeted.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_mode = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	_build_controls()
	_set_controls_visible(touch_mode)

func _build_controls() -> void:
	joystick = Control.new()
	joystick.name = "VirtualJoystick"
	joystick.set_script(JOYSTICK_SCRIPT)
	joystick.anchor_left = 0.018
	joystick.anchor_top = 1.0
	joystick.anchor_right = 0.018
	joystick.anchor_bottom = 1.0
	joystick.offset_left = 10.0
	joystick.offset_top = -194.0
	joystick.offset_right = 194.0
	joystick.offset_bottom = -10.0
	joystick.call("configure", player)
	add_child(joystick)

	controls_panel = PanelContainer.new()
	controls_panel.name = "TouchActionButtons"
	controls_panel.anchor_left = 1.0
	controls_panel.anchor_top = 1.0
	controls_panel.anchor_right = 1.0
	controls_panel.anchor_bottom = 1.0
	controls_panel.offset_left = -260.0
	controls_panel.offset_top = -302.0
	controls_panel.offset_right = -10.0
	controls_panel.offset_bottom = -10.0
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.025, 0.055, 0.052, 0.78)
	panel_style.set_corner_radius_all(16)
	panel_style.set_content_margin_all(8.0)
	controls_panel.add_theme_stylebox_override("panel", panel_style)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	controls_panel.add_child(grid)
	_add_tap_button(grid, "互動 E", func(): player.call("touch_interact"))
	_add_tap_button(grid, "前後視野 V", func(): player.call("touch_switch_view"))
	_add_hold_button(grid, "奔跑", "sprint")
	_add_hold_button(grid, "蹲下", "crouch")
	_add_tap_button(grid, "背包 Tab", func(): player.call("touch_inventory"))
	_add_tap_button(grid, "地圖 M", func(): player.call("touch_map"))
	_add_tap_button(grid, "手電筒 F", func(): player.call("touch_flashlight"))
	_add_tap_button(grid, "關閉 Esc", func(): player.call("touch_close"))
	add_child(controls_panel)

	toggle_button = Button.new()
	toggle_button.name = "TouchControlsToggle"
	toggle_button.text = "觸控操作"
	toggle_button.anchor_left = 0.44
	toggle_button.anchor_right = 0.44
	toggle_button.anchor_top = 0.015
	toggle_button.anchor_bottom = 0.015
	toggle_button.offset_top = 0.0
	toggle_button.offset_bottom = 46.0
	toggle_button.custom_minimum_size = Vector2(120.0, 46.0)
	toggle_button.add_theme_font_size_override("font_size", 17)
	toggle_button.pressed.connect(_toggle_controls)
	add_child(toggle_button)

func _add_tap_button(parent: GridContainer, label: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = Vector2(112.0, 60.0)
	button.add_theme_font_size_override("font_size", 17)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(callback)
	_style_action_button(button)
	parent.add_child(button)

func _add_hold_button(parent: GridContainer, label: String, action: StringName) -> void:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = Vector2(112.0, 60.0)
	button.add_theme_font_size_override("font_size", 17)
	button.focus_mode = Control.FOCUS_NONE
	button.button_down.connect(func(): player.call("set_touch_action", action, true))
	button.button_up.connect(func(): player.call("set_touch_action", action, false))
	_style_action_button(button)
	parent.add_child(button)

func _style_action_button(button: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("526b61")
	normal.set_corner_radius_all(12)
	normal.set_border_width_all(2)
	normal.border_color = Color("a6b799")
	button.add_theme_stylebox_override("normal", normal)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("859775")
	button.add_theme_stylebox_override("pressed", pressed)

func _toggle_controls() -> void:
	_set_controls_visible(not controls_visible)

func _set_controls_visible(show_controls: bool) -> void:
	controls_visible = show_controls
	if not show_controls and player != null:
		for action in ["move_forward", "move_back", "move_left", "move_right", "sprint", "crouch"]:
			player.call("set_touch_action", action, false)
	joystick.visible = show_controls
	controls_panel.visible = show_controls
	toggle_button.text = "隱藏觸控" if show_controls else "觸控操作"

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_instance_valid(joystick):
		var portrait := size.x < size.y
		joystick.offset_left = 8.0 if portrait else 12.0
		joystick.offset_top = -202.0 if portrait else -194.0
		joystick.offset_right = 194.0
		joystick.offset_bottom = -10.0
