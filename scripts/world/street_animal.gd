extends Node3D

@export_enum("dog", "cat") var animal_kind := "dog"
@export var call_offset_seconds := 0.0
@export var wander_min := Vector2(-9.35, 32.0)
@export var wander_max := Vector2(9.35, 72.0)
@export_range(0.1, 2.0, 0.05) var wander_speed := 0.58

var _time_until_call := 10.0
var _wander_target := Vector3.ZERO
var _pause_left := 0.0
var _rng := RandomNumberGenerator.new()
var _walk_phase := 0.0
var _model_root: Node3D
var _tail_rest_x := 0.0
var _leg_pivots: Array[Node3D] = []
var _body_root: Node3D
var _body_base_y := 0.41
var _head_root: Node3D
var _tail_root: Node3D
var _call_label: Label3D
var _call_tween: Tween

func _ready() -> void:
	_rng.randomize()
	_time_until_call = 10.0 + call_offset_seconds
	_build_animal()
	_build_call_label()
	_choose_wander_target()

func _process(delta: float) -> void:
	_update_wander(delta)
	_update_walk_animation(delta)
	_time_until_call -= delta
	if _time_until_call <= 0.0:
		_time_until_call = 10.0
		_show_call()
	var camera := get_viewport().get_camera_3d()
	if is_instance_valid(camera) and is_instance_valid(_call_label):
		_call_label.look_at(camera.global_position, Vector3.UP)

func _update_wander(delta: float) -> void:
	if _pause_left > 0.0:
		_pause_left = maxf(0.0, _pause_left - delta)
		return
	var target := Vector3(_wander_target.x, global_position.y, _wander_target.z)
	var offset := target - global_position
	offset.y = 0.0
	if offset.length() < 0.22:
		_pause_left = _rng.randf_range(0.5, 1.8)
		_choose_wander_target()
		return
	var direction := offset.normalized()
	if _path_blocked(direction, minf(0.75, offset.length())):
		_choose_wander_target()
		_pause_left = 0.25
		return
	global_position += direction * wander_speed * delta
	rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), minf(1.0, delta * 5.0))

func _update_walk_animation(delta: float) -> void:
	var moving := _pause_left <= 0.0 and global_position.distance_to(_wander_target) > 0.24
	if moving:
		_walk_phase += delta * 9.0
	else:
		_walk_phase += delta * 2.2
	var stride := 0.24 if moving else 0.0
	for index in range(_leg_pivots.size()):
		var diagonal_phase := 0.0 if index == 0 or index == 3 else PI
		var swing := sin(_walk_phase + diagonal_phase) * stride
		_leg_pivots[index].rotation.x = lerp_angle(_leg_pivots[index].rotation.x, swing, minf(1.0, delta * 12.0))
	if is_instance_valid(_body_root):
		_body_root.position.y = lerpf(_body_root.position.y, _body_base_y + (absf(sin(_walk_phase * 2.0)) * 0.025 if moving else 0.0), minf(1.0, delta * 10.0))
	if is_instance_valid(_head_root):
		_head_root.rotation.x = sin(_walk_phase * 2.0) * 0.025 if moving else 0.0
	if is_instance_valid(_tail_root):
		_tail_root.rotation.z = sin(_walk_phase * 1.4) * 0.07
		_tail_root.rotation.x = _tail_rest_x + sin(_walk_phase * 1.1) * 0.045

func _choose_wander_target() -> void:
	for attempt in range(10):
		var candidate := Vector3(_rng.randf_range(wander_min.x, wander_max.x), global_position.y, _rng.randf_range(wander_min.y, wander_max.y))
		var offset := candidate - global_position
		if offset.length() > 0.8 and not _path_blocked(offset.normalized(), minf(1.5, offset.length())):
			_wander_target = candidate
			return
	_wander_target = global_position
	_pause_left = 1.0

func _path_blocked(direction: Vector3, distance: float) -> bool:
	var origin := global_position + Vector3.UP * 0.28
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * distance)
	query.collision_mask = 1
	query.collide_with_areas = false
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _build_animal() -> void:
	var is_dog := animal_kind == "dog"
	var coat := _material(Color("c98750") if is_dog else Color("b98561"))
	var cream := _material(Color("f4e7d0"))
	var dark := _material(Color("453b35"))
	var eye_white := _material(Color("fff5dd"))
	var pink := _material(Color("c98983"))
	var accent := _material(Color("e0b17a") if is_dog else Color("80604c"))
	_body_base_y = 0.41 if is_dog else 0.44

	_model_root = Node3D.new()
	_model_root.name = "AnimalModelRoot"
	add_child(_model_root)
	_body_root = Node3D.new()
	_body_root.name = "SoftRoundBody"
	_body_root.position.y = _body_base_y
	_model_root.add_child(_body_root)
	var body_size := Vector3(0.48, 0.43, 0.64) if is_dog else Vector3(0.44, 0.42, 0.52)
	_add_ellipsoid("PlushTorso", Vector3.ZERO, body_size, coat, _body_root)
	_add_ellipsoid("ChestNeckBlend", Vector3(0.0, 0.22, -0.28), Vector3(0.36, 0.34, 0.37) if is_dog else Vector3(0.34, 0.35, 0.35), coat, _body_root)
	_add_ellipsoid("ChestPatch", Vector3(0.0, -0.03, -0.37), Vector3(0.31, 0.35, 0.19) if is_dog else Vector3(0.28, 0.31, 0.15), cream, _body_root)

	_head_root = Node3D.new()
	_head_root.name = "RoundedHead"
	_head_root.position = Vector3(0.0, 0.32 if is_dog else 0.30, -0.38 if is_dog else -0.34)
	_body_root.add_child(_head_root)
	_add_ellipsoid("HeadFur", Vector3.ZERO, Vector3(0.48, 0.45, 0.44) if is_dog else Vector3(0.44, 0.43, 0.40), coat, _head_root)
	_add_ellipsoid("Muzzle", Vector3(0.0, -0.14 if is_dog else -0.13, -0.19 if is_dog else -0.18), Vector3(0.27, 0.19, 0.2) if is_dog else Vector3(0.24, 0.16, 0.17), cream, _head_root)
	_add_ellipsoid("Nose", Vector3(0.0, -0.07, -0.29 if is_dog else -0.255), Vector3(0.105, 0.075, 0.06), dark, _head_root)
	for side in [-1.0, 1.0]:
		var eye_y := 0.065 if is_dog else 0.055
		var eye_x := 0.16 if is_dog else 0.13
		# Compute the visible front surface of the head ellipsoid at each eye.
		# The old dog Z offset placed its eyes far in front of the muzzle.
		var head_radius_x := 0.24 if is_dog else 0.22
		var head_radius_y := 0.225 if is_dog else 0.215
		var head_radius_z := 0.22 if is_dog else 0.20
		var surface_ratio := maxf(0.0, 1.0 - pow(eye_x / head_radius_x, 2.0) - pow(eye_y / head_radius_y, 2.0))
		var eye_z := -head_radius_z * sqrt(surface_ratio) - 0.012
		_add_ellipsoid("EyeHighlight", Vector3(side * eye_x, eye_y, eye_z), Vector3(0.075, 0.08, 0.05), eye_white, _head_root)
		_add_ellipsoid("GlossyEye", Vector3(side * eye_x, eye_y, eye_z - 0.022), Vector3(0.052, 0.058, 0.04), dark, _head_root)
		_add_ellipsoid("EyeGlint", Vector3(side * (eye_x - 0.012), eye_y + 0.02, eye_z - 0.04), Vector3(0.018, 0.019, 0.012), eye_white, _head_root)
		if is_dog:
			var ear := _add_ellipsoid("SoftPointedEar", Vector3(side * 0.29, 0.32, 0.0), Vector3(0.19, 0.26, 0.13), coat, _head_root)
			ear.rotation.z = -side * 0.24
			_add_ellipsoid("EarInner", Vector3(side * 0.29, 0.32, -0.075), Vector3(0.105, 0.16, 0.035), pink, _head_root)
			_add_ellipsoid("Cheek", Vector3(side * 0.24, -0.13, -0.22), Vector3(0.13, 0.15, 0.1), cream, _head_root)
		else:
			_add_cat_ear(side, coat, pink, _head_root)
			_add_whiskers(side, accent, _head_root)
	if not is_dog:
		_add_ellipsoid("ForeheadMark", Vector3(0.0, 0.12, -0.16), Vector3(0.065, 0.11, 0.035), accent, _head_root)
		for stripe_side in [-1.0, 1.0]:
			_add_ellipsoid("TabbyStripe", Vector3(stripe_side * 0.15, 0.04, -0.15), Vector3(0.035, 0.14, 0.035), accent, _head_root)
	_build_legs(coat, cream, is_dog)
	_build_tail(coat, is_dog)

func _build_legs(coat: Material, paw_material: Material, is_dog: bool) -> void:
	var leg_width := 0.145 if is_dog else 0.13
	var leg_length := 0.31 if is_dog else 0.31
	var positions := [
		Vector3(-0.16, -0.08, -0.18), Vector3(0.16, -0.08, -0.18),
		Vector3(-0.16, -0.08, 0.18), Vector3(0.16, -0.08, 0.18)
	]
	for position in positions:
		var pivot := Node3D.new()
		pivot.name = "AnimatedLeg"
		pivot.position = position
		_body_root.add_child(pivot)
		_leg_pivots.append(pivot)
		_add_ellipsoid("PlushLeg", Vector3(0.0, -0.11, 0.0), Vector3(leg_width, leg_length, leg_width), coat, pivot)
		_add_ellipsoid("SoftPaw", Vector3(0.0, -0.29, -0.035), Vector3(leg_width * 1.35, 0.13, 0.18), paw_material if is_dog else coat, pivot)

func _build_tail(coat: Material, is_dog: bool) -> void:
	_tail_root = Node3D.new()
	_tail_root.name = "WaggingTail"
	_tail_root.position = Vector3(0.0, 0.08, 0.20)
	_body_root.add_child(_tail_root)
	if is_dog:
		_tail_rest_x = -0.5
		_add_ellipsoid("CurledTailBase", Vector3(0.0, 0.08, 0.03), Vector3(0.24, 0.24, 0.24), coat, _tail_root)
		_add_ellipsoid("CurledTailTip", Vector3(0.0, 0.20, 0.02), Vector3(0.20, 0.21, 0.21), _material(Color("e6c99f")), _tail_root)
	else:
		_tail_rest_x = -0.7
		for index in range(4):
			var fraction := float(index) / 3.0
			var point := Vector3(0.0, 0.08 + fraction * 0.3, fraction * 0.28)
			var tip_color: Material = _material(Color("e6c99f")) if index == 3 else coat
			var segment := _add_ellipsoid("ConnectedCatTail", point, Vector3(0.11, 0.11, 0.19), tip_color, _tail_root)
			segment.rotation.x = -0.3
	_tail_root.rotation.x = _tail_rest_x
func _add_cat_ear(side: float, coat: Material, inner: Material, parent: Node3D) -> void:
	var ear := MeshInstance3D.new()
	ear.name = "CatEar"
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.015
	mesh.bottom_radius = 0.16
	mesh.height = 0.34
	mesh.radial_segments = 5
	ear.mesh = mesh
	ear.position = Vector3(side * 0.23, 0.32, -0.01)
	ear.rotation.z = -side * 0.12
	ear.material_override = coat
	parent.add_child(ear)
	_add_ellipsoid("InnerCatEar", Vector3(side * 0.23, 0.31, -0.082), Vector3(0.075, 0.16, 0.025), inner, parent)

func _add_whiskers(side: float, material: Material, parent: Node3D) -> void:
	for index in range(2):
		var whisker := MeshInstance3D.new()
		whisker.name = "Whisker"
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.006
		mesh.bottom_radius = 0.006
		mesh.height = 0.31
		mesh.radial_segments = 5
		whisker.mesh = mesh
		whisker.position = Vector3(side * 0.19, -0.12 - float(index) * 0.045, -0.235)
		whisker.rotation.z = side * 1.4
		whisker.rotation.x = PI * 0.5
		whisker.material_override = material
		parent.add_child(whisker)

func _build_call_label() -> void:
	_call_label = Label3D.new()
	_call_label.name = "AnimalCallInAir"
	_call_label.text = "汪！汪！" if animal_kind == "dog" else "喵～"
	_call_label.font_size = 40
	_call_label.pixel_size = 0.008
	_call_label.modulate = Color("fff0c9")
	_call_label.outline_size = 12
	_call_label.outline_modulate = Color(0.12, 0.09, 0.07, 0.9)
	_call_label.position = Vector3(0.0, 1.55, 0.0)
	_call_label.visible = false
	add_child(_call_label)

func _show_call() -> void:
	_call_label.visible = true
	_call_label.position.y = 1.55
	_call_label.modulate.a = 1.0
	if _call_tween and _call_tween.is_running():
		_call_tween.kill()
	_call_tween = create_tween()
	_call_tween.set_parallel(true)
	_call_tween.tween_property(_call_label, "position:y", 1.9, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_call_tween.tween_property(_call_label, "modulate:a", 0.0, 1.5)
	_call_tween.set_parallel(false)
	_call_tween.tween_callback(func() -> void: _call_label.visible = false)

func _add_ellipsoid(node_name: String, location: Vector3, dimensions: Vector3, material: Material, parent: Node3D = null) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 20
	mesh.rings = 12
	instance.mesh = mesh
	instance.position = location
	instance.scale = dimensions
	instance.material_override = material
	if parent == null:
		add_child(instance)
	else:
		parent.add_child(instance)
	return instance

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.76
	material.metallic = 0.0
	return material
