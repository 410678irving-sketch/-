extends MonsterAI
class_name SpiderMonster

func _ready() -> void:
	full_3d_movement = true
	start_dormant = true
	patrol_speed = 1.0
	chase_speed_ratio = 0.9
	detection_range = 12.0
	touch_damage = 20
	bark_lines = PackedStringArray(["上面……有東西在爬。", "別抬頭。", "你的影子先被我看見了。"])
	super._ready()
	visible = false

func activate_ambush() -> void:
	start_dormant = false
	visible = true
	set_physics_process(true)
	set_process(true)
	last_known_player_position = player.global_position if is_instance_valid(player) else global_position
	_change_state(State.ALERT)

func _build_creature_visuals() -> void:
	var visuals := Node3D.new()
	visuals.name = "SpiderCreatureVisuals"
	visuals.position.y = 0.35
	visuals.scale = Vector3(0.92, 0.9, 0.92)
	add_child(visuals)
	var shell := _spider_material(Color("111820"), 0.26)
	var abdomen_mat := _spider_material(Color("202832"), 0.32)
	var leg_mat := _spider_material(Color("090d12"), 0.2)
	var joint_mat := _spider_material(Color("39414b"), 0.38)
	var eye_mat := _spider_material(Color("a42232"), 0.16, true)
	_add_spider_sphere(visuals, "Cephalothorax", Vector3(0, 0.0, -0.28), Vector3(0.78, 0.42, 0.72), shell)
	_add_spider_sphere(visuals, "Abdomen", Vector3(0, -0.03, 0.42), Vector3(0.98, 0.62, 1.18), abdomen_mat)
	_add_spider_sphere(visuals, "CarapaceRidge", Vector3(0, 0.19, -0.26), Vector3(0.52, 0.12, 0.52), joint_mat)
	for index in range(8):
		var side := -1.0 if index % 2 == 0 else 1.0
		var row := index / 2
		var z := -0.52 + row * 0.34
		var hip := Vector3(side * 0.32, -0.03, z)
		var knee := Vector3(side * (0.92 + float(row % 2) * 0.14), 0.08 + float(row) * 0.035, z + (float(row) - 1.5) * 0.28)
		var foot := Vector3(side * (1.36 + float(row % 2) * 0.12), -0.28, knee.z + (float(row) - 1.1) * 0.27)
		_add_limb(visuals, "LegUpper_%02d" % index, hip, knee, 0.105, leg_mat)
		_add_spider_sphere(visuals, "LegJoint_%02d" % index, knee, Vector3(0.17, 0.17, 0.17), joint_mat)
		_add_limb(visuals, "LegLower_%02d" % index, knee, foot, 0.075, leg_mat)
		_add_spider_sphere(visuals, "FootTip_%02d" % index, foot, Vector3(0.09, 0.09, 0.09), shell)
	for index in range(6):
		var x := (float(index) - 2.5) * 0.15
		var y := 0.13 if index % 2 == 0 else 0.035
		_add_spider_sphere(visuals, "Eye_%02d" % index, Vector3(x, y, -0.65), Vector3(0.09, 0.09, 0.07), eye_mat)

func _add_limb(parent: Node3D, node_name: String, start: Vector3, finish: Vector3, radius: float, material: Material) -> void:
	var direction := finish - start
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.74
	mesh.bottom_radius = radius
	mesh.height = direction.length()
	mesh.radial_segments = 8
	var limb := MeshInstance3D.new()
	limb.name = node_name
	limb.mesh = mesh
	limb.position = (start + finish) * 0.5
	limb.quaternion = Quaternion(Vector3.UP, direction.normalized())
	limb.material_override = material
	parent.add_child(limb)

func _add_spider_sphere(parent: Node3D, node_name: String, at: Vector3, size: Vector3, material: Material) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 16
	mesh.rings = 8
	var visual := MeshInstance3D.new()
	visual.name = node_name
	visual.mesh = mesh
	visual.position = at
	visual.scale = size
	visual.material_override = material
	parent.add_child(visual)

func _spider_material(tint: Color, roughness: float, emissive := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = roughness
	if emissive:
		material.emission_enabled = true
		material.emission = tint
		material.emission_energy_multiplier = 1.8
	return material
