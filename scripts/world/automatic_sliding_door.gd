extends Node3D
class_name AutomaticSlidingDoor

signal exit_ready

@export var transition_group := "supermarket_exit_door"

const PANEL_WIDTH := 1.58
const PANEL_CLOSED_X := 0.79
const PANEL_OPEN_X := 2.42

var panels: Array[StaticBody3D] = []
var nearby_bodies: Dictionary = {}
var is_open := false
var close_generation := 0
var panel_tweens: Array[Tween] = []
var exit_hold_active := false

func _ready() -> void:
	add_to_group(transition_group)
	_build_panels()
	var sensor := Area3D.new()
	sensor.name = "ApproachSensor"
	sensor.collision_layer = 0
	# The player uses collision layer 2; layer 1 is the world geometry.
	sensor.collision_mask = 2
	var sensor_shape := CollisionShape3D.new()
	var bounds := BoxShape3D.new()
	bounds.size = Vector3(4.2, 3.0, 4.0)
	sensor_shape.shape = bounds
	sensor_shape.position = Vector3(0.0, 1.7, 0.0)
	sensor.add_child(sensor_shape)
	add_child(sensor)
	sensor.body_entered.connect(_on_body_entered)
	sensor.body_exited.connect(_on_body_exited)

func _build_panels() -> void:
	for side in [-1.0, 1.0]:
		var panel := StaticBody3D.new()
		panel.name = "SlidingPanelLeft" if side < 0.0 else "SlidingPanelRight"
		panel.position = Vector3(side * PANEL_CLOSED_X, 1.95, 0.0)
		panel.collision_layer = 1
		panel.collision_mask = 0
		var shape := CollisionShape3D.new()
		var bounds := BoxShape3D.new()
		bounds.size = Vector3(PANEL_WIDTH, 3.9, 0.16)
		shape.shape = bounds
		panel.add_child(shape)
		var mesh := BoxMesh.new()
		mesh.size = Vector3(PANEL_WIDTH, 3.9, 0.10)
		var glass := MeshInstance3D.new()
		glass.name = "SmokedSafetyGlass"
		glass.mesh = mesh
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.72, 0.84, 0.86, 0.14)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.metallic = 0.12
		material.roughness = 0.16
		glass.material_override = material
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		panel.add_child(glass)
		var stile_mesh := BoxMesh.new()
		stile_mesh.size = Vector3(0.055, 3.9, 0.13)
		var stile := MeshInstance3D.new()
		stile.name = "MetalDoorStile"
		stile.mesh = stile_mesh
		stile.material_override = _steel_material()
		stile.position.x = -side * 0.69
		panel.add_child(stile)
		add_child(panel)
		panels.append(panel)

func _on_body_entered(body: Node3D) -> void:
	if not body is CharacterBody3D:
		return
	nearby_bodies[body.get_instance_id()] = true
	close_generation += 1
	_set_open(true)

func _on_body_exited(body: Node3D) -> void:
	nearby_bodies.erase(body.get_instance_id())
	close_generation += 1
	var generation := close_generation
	_close_after_clear(generation)

func _close_after_clear(generation: int) -> void:
	await get_tree().create_timer(0.35).timeout
	if generation == close_generation and nearby_bodies.is_empty() and not exit_hold_active:
		_set_open(false)

func open_and_hold_for_exit(hold_seconds: float) -> void:
	close_generation += 1
	exit_hold_active = true
	_set_open(true)
	if not panel_tweens.is_empty() and is_instance_valid(panel_tweens[0]) and panel_tweens[0].is_running():
		await panel_tweens[0].finished
	if hold_seconds > 0.0:
		await get_tree().create_timer(hold_seconds).timeout
	exit_hold_active = false
	close_generation += 1
	if nearby_bodies.is_empty():
		_close_after_clear(close_generation)
	exit_ready.emit()

func _set_open(value: bool) -> void:
	if is_open == value:
		return
	# Cancel any unfinished motion before reversing direction. Otherwise a late
	# close tween can keep pulling the panels shut while a new open tween runs.
	for tween in panel_tweens:
		if is_instance_valid(tween) and tween.is_running():
			tween.kill()
	is_open = value
	panel_tweens.clear()
	for index in range(panels.size()):
		var side := -1.0 if index == 0 else 1.0
		var tween := create_tween()
		tween.set_trans(Tween.TRANS_CUBIC)
		tween.set_ease(Tween.EASE_IN_OUT)
		var target_x := side * (PANEL_OPEN_X if value else PANEL_CLOSED_X)
		tween.tween_property(panels[index], "position:x", target_x, 2.4 if value else 0.48)
		panel_tweens.append(tween)

func _steel_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("87928e")
	material.metallic = 0.78
	material.roughness = 0.28
	return material
