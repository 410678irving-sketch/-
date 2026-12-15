extends RefCounted
class_name NaturalTreeBuilder

func build(parent: Node3D, tree_name: String, at: Vector3, crown_radius := 2.8, trunk_height := 3.8, make_planter := false) -> Node3D:
	var root := Node3D.new()
	root.name = tree_name
	root.position = at
	parent.add_child(root)
	if make_planter:
		_add_box(root, "StonePlanter", Vector3(0.0, 0.28, 0.0), Vector3(1.15, 0.56, 1.5), Color("656b60"))
		_add_box(root, "PlanterRim", Vector3(0.0, 0.59, 0.0), Vector3(1.28, 0.1, 1.62), Color("9a9686"))

	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.16
	trunk_mesh.bottom_radius = 0.30
	trunk_mesh.height = trunk_height
	trunk_mesh.radial_segments = 10
	var trunk := MeshInstance3D.new()
	trunk.name = "NaturalTreeTrunk"
	trunk.mesh = trunk_mesh
	trunk.position.y = trunk_height * 0.5
	trunk.material_override = _material(Color("594536"))
	root.add_child(trunk)
	var trunk_collision := StaticBody3D.new()
	trunk_collision.name = "TreeTrunkCollision"
	var trunk_shape := CollisionShape3D.new()
	var trunk_capsule := CapsuleShape3D.new()
	trunk_capsule.radius = 0.22
	trunk_capsule.height = trunk_height
	trunk_shape.shape = trunk_capsule
	trunk_shape.position.y = trunk_height * 0.5
	trunk_collision.add_child(trunk_shape)
	root.add_child(trunk_collision)

	var branch_material := _material(Color("654d38"))
	var branch_ends := [
		Vector3(-crown_radius * 0.78, trunk_height - 0.3, -0.2), Vector3(crown_radius * 0.75, trunk_height - 0.35, 0.1),
		Vector3(-0.15, trunk_height - 0.2, -crown_radius * 0.76), Vector3(0.2, trunk_height - 0.28, crown_radius * 0.78),
		Vector3(-crown_radius * 0.58, trunk_height + 0.22, crown_radius * 0.42), Vector3(crown_radius * 0.62, trunk_height + 0.18, -crown_radius * 0.45)
	]
	for index in range(branch_ends.size()):
		var start := Vector3(0.0, trunk_height * 0.62 + float(index % 2) * 0.3, 0.0)
		_add_branch(root, "NaturalTreeBranch_%02d" % index, start, branch_ends[index], 0.105 if index < 4 else 0.075, branch_material)

	_add_leaf_canopy(root, tree_name, crown_radius, trunk_height)
	return root

func _add_leaf_canopy(root: Node3D, seed_name: String, crown_radius: float, trunk_height: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = abs(hash(seed_name)) + 613
	var leaf_mesh := SphereMesh.new()
	leaf_mesh.radius = 0.5
	leaf_mesh.height = 1.0
	leaf_mesh.radial_segments = 7
	leaf_mesh.rings = 5
	var transforms_by_color: Array[Array] = [[], [], [], []]
	for _index in range(560):
		var height_offset := rng.randf_range(-1.5, 1.35)
		var radius_scale := sqrt(maxf(0.04, 1.0 - pow(height_offset / 1.65, 2.0)))
		var angle := rng.randf_range(0.0, TAU)
		var distance := rng.randf_range(0.15, 0.98) * crown_radius * radius_scale
		var leaf_position := Vector3(cos(angle) * distance * 1.12, trunk_height + 0.28 + height_offset, sin(angle) * distance * 0.92)
		var leaf_scale := Vector3(rng.randf_range(0.30, 0.52), rng.randf_range(0.08, 0.13), rng.randf_range(0.15, 0.25))
		var leaf_basis := Basis.from_euler(Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(0.0, TAU), rng.randf_range(-0.65, 0.65))).scaled(leaf_scale)
		var shade_index := rng.randi_range(0, 3)
		transforms_by_color[shade_index].append(Transform3D(leaf_basis, leaf_position))
	var shades := [Color("345a41"), Color("49704a"), Color("638052"), Color("79925a")]
	for color_index in range(shades.size()):
		var transforms: Array = transforms_by_color[color_index]
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = leaf_mesh
		multimesh.instance_count = transforms.size()
		for index in range(transforms.size()):
			multimesh.set_instance_transform(index, transforms[index])
		var leaves := MultiMeshInstance3D.new()
		leaves.name = "LeafCanopy_%02d" % color_index
		leaves.multimesh = multimesh
		leaves.material_override = _material(shades[color_index])
		root.add_child(leaves)

func _add_branch(parent: Node3D, node_name: String, start: Vector3, end: Vector3, radius: float, material: Material) -> void:
	var direction := end - start
	var branch_mesh := CylinderMesh.new()
	branch_mesh.top_radius = radius * 0.5
	branch_mesh.bottom_radius = radius
	branch_mesh.height = direction.length()
	branch_mesh.radial_segments = 7
	var branch := MeshInstance3D.new()
	branch.name = node_name
	branch.mesh = branch_mesh
	branch.position = (start + end) * 0.5
	branch.quaternion = Quaternion(Vector3.UP, direction.normalized())
	branch.material_override = material
	parent.add_child(branch)

func _add_box(parent: Node3D, node_name: String, at: Vector3, size: Vector3, tint: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var visual := MeshInstance3D.new()
	visual.name = node_name
	visual.mesh = mesh
	visual.position = at
	visual.material_override = _material(tint)
	parent.add_child(visual)

func _material(tint: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.94
	return material
