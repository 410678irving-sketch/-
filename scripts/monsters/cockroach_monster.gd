extends MonsterAI
class_name CockroachMonster

func _ready() -> void:
	start_dormant = true
	patrol_speed = 1.1
	chase_speed_ratio = 1.0
	detection_range = 10.5
	sound_detection_range = 13.0
	touch_damage = 20
	bark_lines = PackedStringArray(["紙箱裡還有一整排。", "別踩到散落的筆芯。", "我會沿著貨架縫追上你。"])
	bark_interval_min = 18.0
	bark_interval_max = 30.0
	super._ready()
	visible = false

func activate_warehouse_hunt() -> void:
	start_dormant = false
	visible = true
	set_physics_process(true)
	set_process(true)
	last_known_player_position = player.global_position if is_instance_valid(player) else global_position
	_change_state(State.ALERT)

func _build_creature_visuals() -> void:
	var visuals := Node3D.new()
	visuals.name = "CockroachCreatureVisuals"
	visuals.position.y = 0.3
	add_child(visuals)
	var shell := _bug_material(Color("39271e"), 0.56, 0.28)
	var wing := _bug_material(Color("584033"), 0.42, 0.34)
	var joint := _bug_material(Color("221b18"), 0.25, 0.38)
	var seam := _bug_material(Color("9c7252"), 0.46, 0.32)
	var eye := _bug_material(Color("a83329"), 0.1, 0.23, true)
	_add_ellipsoid(visuals, "Thorax", Vector3(0.0, 0.12, -0.25), Vector3(0.66, 0.28, 0.54), shell)
	_add_ellipsoid(visuals, "Abdomen", Vector3(0.0, 0.05, 0.28), Vector3(0.72, 0.32, 0.96), wing)
	_add_ellipsoid(visuals, "WingCoverLeft", Vector3(-0.2, 0.23, 0.18), Vector3(0.38, 0.18, 0.86), shell, Vector3(0.04, 0.0, -0.08))
	_add_ellipsoid(visuals, "WingCoverRight", Vector3(0.2, 0.23, 0.18), Vector3(0.38, 0.18, 0.86), shell, Vector3(-0.04, 0.0, 0.08))
	_add_ellipsoid(visuals, "Pronotum", Vector3(0.0, 0.27, -0.51), Vector3(0.48, 0.16, 0.34), seam)
	_add_ellipsoid(visuals, "Head", Vector3(0.0, 0.03, -0.72), Vector3(0.37, 0.28, 0.35), joint)
	for side in [-1.0, 1.0]:
		_add_ellipsoid(visuals, "CompoundEye", Vector3(side * 0.21, 0.12, -0.84), Vector3(0.12, 0.13, 0.09), eye)
		_add_limb(visuals, "AntennaBase", Vector3(side * 0.12, 0.16, -0.88), Vector3(side * 0.28, 0.3, -1.16), 0.025, joint)
		_add_limb(visuals, "AntennaTip", Vector3(side * 0.28, 0.3, -1.16), Vector3(side * 0.55, 0.37, -1.55), 0.012, seam)
	for index in range(6):
		var side := -1.0 if index % 2 == 0 else 1.0
		var row := index / 2
		var hip := Vector3(side * 0.28, -0.06, -0.36 + float(row) * 0.37)
		var knee := Vector3(side * (0.78 + float(row % 2) * 0.12), -0.10, hip.z + (float(row) - 1.0) * 0.2)
		var foot := Vector3(side * (1.12 + float(row % 2) * 0.08), -0.35, knee.z + 0.18)
		_add_limb(visuals, "LegUpper_%02d" % index, hip, knee, 0.07, joint)
		_add_ellipsoid(visuals, "LegJoint_%02d" % index, knee, Vector3(0.12, 0.12, 0.12), seam)
		_add_limb(visuals, "LegLower_%02d" % index, knee, foot, 0.045, joint)
		_add_ellipsoid(visuals, "Foot_%02d" % index, foot, Vector3(0.08, 0.06, 0.15), seam)
	for plate in range(5):
		_add_box(visuals, "AbdominalRidge_%02d" % plate, Vector3(0.52, 0.025, 0.07), Vector3(0.0, -0.095, 0.0 + float(plate) * 0.16), seam)

func _add_ellipsoid(parent: Node3D, node_name: String, at: Vector3, dimensions: Vector3, material: Material, rotation_value := Vector3.ZERO) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 16
	mesh.rings = 8
	var visual := MeshInstance3D.new()
	visual.name = node_name
	visual.mesh = mesh
	visual.position = at
	visual.scale = dimensions
	visual.rotation = rotation_value
	visual.material_override = material
	parent.add_child(visual)

func _add_box(parent: Node3D, node_name: String, dimensions: Vector3, at: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var visual := MeshInstance3D.new()
	visual.name = node_name
	visual.mesh = mesh
	visual.position = at
	visual.material_override = material
	parent.add_child(visual)

func _add_limb(parent: Node3D, node_name: String, start: Vector3, finish: Vector3, radius: float, material: Material) -> void:
	var direction := finish - start
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.62
	mesh.bottom_radius = radius
	mesh.height = direction.length()
	mesh.radial_segments = 9
	var visual := MeshInstance3D.new()
	visual.name = node_name
	visual.mesh = mesh
	visual.position = (start + finish) * 0.5
	visual.quaternion = Quaternion(Vector3.UP, direction.normalized())
	visual.material_override = material
	parent.add_child(visual)

func _bug_material(color: Color, metallic: float, roughness: float, glow := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	if glow:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 0.28
	return material
