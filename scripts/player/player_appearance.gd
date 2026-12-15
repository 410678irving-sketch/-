extends Node3D
class_name PlayerAppearance

const UNIFORM := Color("18243a")
const UNIFORM_HIGHLIGHT := Color("263652")
const COLLAR := Color("d7dfdb")
const HAIR := Color("121820")
const SKIN := Color("d8ad91")
const STOCKING := Color("171d28")
const SHOE := Color("11161e")
const ACCENT_RED := Color("8d3438")

var held_flashlight: MeshInstance3D
var flashlight_visual: Node3D
var arm_pivots: Array[Node3D] = []
var leg_pivots: Array[Node3D] = []
var walk_phase := 0.0
var gait_blend := 0.0
var visual_base_y := 0.86
@export_enum("female", "male") var presentation := "female"
const CROUCHED_VISUAL_SCALE := 0.62

func _ready() -> void:
	visual_base_y = position.y
	_build_student_character()
	if presentation == "male":
		_apply_male_presentation()

func _process(delta: float) -> void:
	var player := get_parent() as CharacterBody3D
	if player == null:
		return
	if is_instance_valid(flashlight_visual):
		flashlight_visual.visible = player.get("has_flashlight") == true
	var world_velocity: Vector3 = player.get("velocity")
	var local_velocity := player.global_basis.inverse() * world_velocity
	var horizontal_speed := Vector2(local_velocity.x, local_velocity.z).length()
	var is_hiding: bool = player.get("is_hiding") == true
	var target_blend := clampf(horizontal_speed / 2.4, 0.0, 1.0) if not is_hiding else 0.0
	gait_blend = move_toward(gait_blend, target_blend, delta * 5.0)
	if gait_blend > 0.01:
		walk_phase += delta * lerpf(7.2, 10.5, clampf(horizontal_speed / 5.8, 0.0, 1.0))
	else:
		walk_phase = 0.0
	var arm_swing := sin(walk_phase) * 0.48 * gait_blend
	for index in range(arm_pivots.size()):
		var hand_factor := 0.0 if index == 1 and player.get("has_flashlight") == true else 1.0
		arm_pivots[index].rotation.x = lerpf(arm_pivots[index].rotation.x, arm_swing * (1.0 if index == 0 else -1.0) * hand_factor, delta * 12.0)
	for index in range(leg_pivots.size()):
		var stride := sin(walk_phase + (PI if index == 1 else 0.0)) * 0.52 * gait_blend
		leg_pivots[index].rotation.x = lerpf(leg_pivots[index].rotation.x, stride, delta * 12.0)
	var crouching: bool = player.get("is_crouching") == true
	var visual_scale := CROUCHED_VISUAL_SCALE if crouching else 1.0
	scale.y = visual_scale
	position.y = visual_base_y * visual_scale + absf(sin(walk_phase * 2.0)) * 0.025 * gait_blend

func _build_student_character() -> void:
	var uniform := _material(UNIFORM, 0.0, 0.86)
	var uniform_light := _material(UNIFORM_HIGHLIGHT, 0.0, 0.8)
	var white := _material(COLLAR, 0.0, 0.7)
	var hair := _material(HAIR, 0.0, 0.43)
	var skin := _material(SKIN, 0.0, 0.74)
	var red := _material(ACCENT_RED, 0.0, 0.64)
	var dark := _material(STOCKING, 0.0, 0.8)
	var shoe := _material(SHOE, 0.12, 0.5)
	var eye := _material(Color("10151b"), 0.0, 0.28)

	# Student sailor uniform with a complete, unbroken pair of sleeves.
	_add_box("UniformJacket", Vector3(0.0, 0.055, 0.0), Vector3(0.40, 0.48, 0.24), uniform)
	_add_box("Backpack", Vector3(0.0, 0.0, 0.165), Vector3(0.30, 0.39, 0.16), _material(Color("202a36"), 0.0, 0.8))
	_add_box("BackpackPocket", Vector3(0.0, -0.055, 0.255), Vector3(0.20, 0.15, 0.035), uniform_light)
	for side in [-1.0, 1.0]:
		_add_capsule("BackpackStrap", Vector3(side * 0.145, 0.12, 0.115), 0.38, 0.025, uniform_light, Vector3(0.0, 0.0, side * -0.18))

	_add_box("WaistBand", Vector3(0.0, -0.19, 0.0), Vector3(0.39, 0.09, 0.25), uniform_light)
	var skirt := CylinderMesh.new()
	skirt.top_radius = 0.17
	skirt.bottom_radius = 0.34
	# Raise the hem while keeping the waist in place so the legs read about 40%
	# longer; the actual leg and shoes still terminate at the ground plane.
	skirt.height = 0.30
	skirt.radial_segments = 20
	_add_mesh("PleatedSkirt", skirt, Vector3(0.0, -0.31, 0.0), uniform)
	for fold in range(8):
		var angle := TAU * float(fold) / 8.0
		var pleat := _add_box("SkirtPleat", Vector3(sin(angle) * 0.285, -0.35, cos(angle) * 0.285), Vector3(0.012, 0.22, 0.026), uniform_light)
		pleat.rotation.y = angle

	# Long sleeves run from shoulder to wrist, with intact cuffs and small visible hands.
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.name = "ArmPivotLeft" if side < 0.0 else "ArmPivotRight"
		arm.position = Vector3(side * 0.22, 0.23, 0.0)
		add_child(arm)
		arm_pivots.append(arm)
		_add_capsule("FullSleeve", Vector3(side * 0.095, -0.245, 0.0), 0.61, 0.092, uniform, Vector3(0.0, 0.0, side * 0.16), arm)
		_add_box("SleeveCuff", Vector3(side * 0.145, -0.52, -0.002), Vector3(0.13, 0.085, 0.13), white, arm)
		_add_capsule("Hand", Vector3(side * 0.16, -0.62, -0.01), 0.14, 0.061, skin, Vector3.ZERO, arm)

	# Dark tights and simple shoes keep the silhouette readable from the follow camera.
	for side in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.name = "LegPivotLeft" if side < 0.0 else "LegPivotRight"
		leg.position = Vector3(side * 0.115, -0.31, 0.0)
		add_child(leg)
		leg_pivots.append(leg)
		_add_capsule("Leg", Vector3(0.0, -0.29, 0.0), 0.70, 0.078, dark, Vector3.ZERO, leg)
		_add_box("Shoe", Vector3(0.0, -0.50, -0.035), Vector3(0.17, 0.105, 0.27), shoe, leg)

	_add_capsule("Neck", Vector3(0.0, 0.34, -0.01), 0.17, 0.09, skin)
	var face := SphereMesh.new()
	face.radius = 0.18
	face.height = 0.36
	_add_mesh("Face", face, Vector3(0.0, 0.57, -0.045), skin, Vector3(0.82, 1.0, 0.77))
	var eyes := SphereMesh.new()
	eyes.radius = 0.026
	eyes.height = 0.052
	_add_mesh("EyeLeft", eyes, Vector3(-0.057, 0.59, -0.176), eye, Vector3(0.8, 1.0, 0.45))
	_add_mesh("EyeRight", eyes, Vector3(0.057, 0.59, -0.176), eye, Vector3(0.8, 1.0, 0.45))

	# Long anime-style hair: a rounded crown, tapered flowing locks and straight bangs.
	var hair_cap := SphereMesh.new()
	hair_cap.radius = 0.235
	hair_cap.height = 0.43
	_add_mesh("LongHairCap", hair_cap, Vector3(0.0, 0.70, 0.015), hair, Vector3(1.0, 1.0, 0.97))
	var hair_back := _material(Color("0d1219"), 0.02, 0.34)
	hair_back.cull_mode = BaseMaterial3D.CULL_DISABLED
	var hair_highlight := _material(Color("29323e"), 0.0, 0.42)
	hair_highlight.cull_mode = BaseMaterial3D.CULL_DISABLED
	# One continuous curtain of straight hair falls down the center of the back to the waist.
	_add_hair_ribbon("SingleWaistLengthHair", [Vector3(0.0, 0.81, 0.12), Vector3(0.0, 0.60, 0.245), Vector3(0.0, 0.32, 0.265), Vector3(0.0, 0.04, 0.26), Vector3(0.0, -0.22, 0.235), Vector3(0.0, -0.32, 0.20)], [0.05, 0.29, 0.42, 0.44, 0.40, 0.27], hair_back, false)
	# A few narrow, nearly vertical highlights give the single hair sheet depth.
	for strand in range(5):
		var strand_x := -0.14 + float(strand) * 0.07
		_add_hair_ribbon("StraightHairSheen_%02d" % strand, [Vector3(strand_x * 0.25, 0.69, 0.27), Vector3(strand_x, 0.42, 0.30), Vector3(strand_x, 0.14, 0.30), Vector3(strand_x * 0.94, -0.13, 0.26), Vector3(strand_x * 0.88, -0.27, 0.22)], [0.006, 0.012, 0.012, 0.010, 0.002], hair_highlight, false)
	# Neat curved fringe and two long face-framing locks.
	for bang in range(7):
		var x := -0.15 + float(bang) * 0.05
		_add_hair_ribbon("StraightBang_%02d" % bang, [Vector3(x * 0.7, 0.82, -0.13), Vector3(x, 0.72, -0.18), Vector3(x + 0.008, 0.60 + float(bang % 2) * 0.018, -0.195), Vector3(x + 0.014, 0.54, -0.18)], [0.055, 0.060, 0.048, 0.012], hair_back, true)
	_add_hair_ribbon("FaceLockLeft", [Vector3(-0.15, 0.77, -0.10), Vector3(-0.19, 0.57, -0.18), Vector3(-0.20, 0.30, -0.15), Vector3(-0.19, 0.12, -0.04)], [0.07, 0.08, 0.055, 0.008], hair, true)
	_add_hair_ribbon("FaceLockRight", [Vector3(0.15, 0.77, -0.10), Vector3(0.19, 0.56, -0.17), Vector3(0.20, 0.30, -0.13), Vector3(0.19, 0.12, -0.02)], [0.07, 0.08, 0.055, 0.008], hair, true)
	# A small red side bow sits on the continuous hair curtain.
	var ribbon := _material(Color("a22232"), 0.05, 0.4)
	var ribbon_loop_left := _add_box("HairRibbonLoopLeft", Vector3(-0.275, 0.755, -0.17), Vector3(0.15, 0.055, 0.024), ribbon)
	ribbon_loop_left.rotation.z = 0.38
	var ribbon_loop_right := _add_box("HairRibbonLoopRight", Vector3(-0.165, 0.755, -0.17), Vector3(0.15, 0.055, 0.024), ribbon)
	ribbon_loop_right.rotation.z = -0.38
	_add_box("HairRibbonKnot", Vector3(-0.22, 0.75, -0.19), Vector3(0.055, 0.07, 0.04), red)
	_add_hair_ribbon("HairRibbonTail", [Vector3(-0.22, 0.72, -0.16), Vector3(-0.24, 0.61, -0.10), Vector3(-0.25, 0.48, -0.01)], [0.026, 0.022, 0.003], ribbon, false)

	# Sailor collar, parallel trim and red scarf detail on the back and front.
	_add_box("SailorCollarBack", Vector3(0.0, 0.235, 0.137), Vector3(0.37, 0.13, 0.025), white)
	_add_box("CollarStripeBackA", Vector3(0.0, 0.238, 0.153), Vector3(0.31, 0.012, 0.008), white)
	_add_box("CollarStripeBackB", Vector3(0.0, 0.207, 0.153), Vector3(0.31, 0.012, 0.008), white)
	_add_box("SailorCollarFront", Vector3(0.0, 0.245, -0.136), Vector3(0.35, 0.095, 0.024), white)
	_add_box("ScarfKnot", Vector3(0.0, 0.15, -0.16), Vector3(0.12, 0.10, 0.04), red)
	_add_triangle("ScarfTail", Vector3(-0.09, 0.13, -0.166), Vector3(0.09, 0.13, -0.166), Vector3(0.0, -0.045, -0.166), red)
	_add_box("SleeveTrimLeft", Vector3(-0.365, -0.292, -0.072), Vector3(0.09, 0.012, 0.008), uniform_light)
	_add_box("SleeveTrimRight", Vector3(0.365, -0.292, -0.072), Vector3(0.09, 0.012, 0.008), uniform_light)

	# The acquired torch is visibly held in the right hand; its actual beam stays on the camera rig.
	flashlight_visual = Node3D.new()
	flashlight_visual.name = "DetailedHeldFlashlight"
	add_child(flashlight_visual)
	var torch_metal := _material(Color("46545d"), 0.72, 0.28)
	var torch_trim := _material(Color("b39255"), 0.68, 0.3)
	var torch_orientation := Vector3(PI * 0.5, 0.0, 0.0)
	var torch_body := CylinderMesh.new()
	torch_body.top_radius = 0.052
	torch_body.bottom_radius = 0.052
	torch_body.height = 0.34
	held_flashlight = _add_mesh("HeldFlashlight", torch_body, Vector3(0.43, -0.37, -0.07), torch_metal, Vector3.ONE, torch_orientation, flashlight_visual)
	var torch_head := CylinderMesh.new()
	torch_head.top_radius = 0.092
	torch_head.bottom_radius = 0.074
	torch_head.height = 0.105
	_add_mesh("FlashlightHead", torch_head, Vector3(0.43, -0.37, -0.245), torch_metal, Vector3.ONE, torch_orientation, flashlight_visual)
	var torch_rim := CylinderMesh.new()
	torch_rim.top_radius = 0.096
	torch_rim.bottom_radius = 0.096
	torch_rim.height = 0.025
	_add_mesh("FlashlightLensRim", torch_rim, Vector3(0.43, -0.37, -0.302), torch_trim, Vector3.ONE, torch_orientation, flashlight_visual)
	var torch_lens := SphereMesh.new()
	torch_lens.radius = 0.067
	torch_lens.height = 0.027
	var lens_material := _material(Color("f5df9b"), 0.05, 0.22)
	lens_material.emission_enabled = true
	lens_material.emission = Color("d5ae54")
	lens_material.emission_energy_multiplier = 0.5
	_add_mesh("HeldFlashlightLens", torch_lens, Vector3(0.43, -0.37, -0.321), lens_material, Vector3(1.0, 1.0, 0.45), Vector3.ZERO, flashlight_visual)
	for grip_index in range(3):
		var grip_ring := CylinderMesh.new()
		grip_ring.top_radius = 0.057
		grip_ring.bottom_radius = 0.057
		grip_ring.height = 0.012
		_add_mesh("FlashlightGripRing", grip_ring, Vector3(0.43, -0.37, 0.015 + grip_index * 0.045), torch_trim if grip_index == 1 else torch_metal, Vector3.ONE, torch_orientation, flashlight_visual)
	_add_box("FlashlightSwitch", Vector3(0.43, -0.311, -0.035), Vector3(0.045, 0.018, 0.07), torch_trim, flashlight_visual)

func _apply_male_presentation() -> void:
	# Reuse the school uniform rig and replace the skirt/long hair silhouette
	# with straight trousers and a short haircut for male student NPCs.
	for child in get_children():
		var child_name := String(child.name)
		if child_name == "PleatedSkirt" or child_name.begins_with("SkirtPleat") or child_name == "WaistBand":
			child.visible = false
		elif child_name == "LongHairCap" or child_name == "SingleWaistLengthHair" or child_name.begins_with("StraightHairSheen_") or child_name.begins_with("StraightBang_") or child_name.begins_with("FaceLock") or child_name.begins_with("HairRibbon"):
			child.visible = false
		elif child_name in ["SailorCollarBack", "CollarStripeBackA", "CollarStripeBackB", "SailorCollarFront", "ScarfKnot", "ScarfTail"]:
			child.visible = false
	var trousers := _material(Color("172233"), 0.0, 0.78)
	for index in range(leg_pivots.size()):
		_add_capsule("SchoolTrousers", Vector3(0.0, -0.29, 0.0), 0.70, 0.084, trousers, Vector3.ZERO, leg_pivots[index])
	# A white shirt and narrow tie distinguish the boys' blazer-and-trousers
	# uniform from the girls' sailor collar and pleated skirt.
	var shirt := _material(Color("d9ddd8"), 0.0, 0.66)
	var tie := _material(Color("7c3438"), 0.0, 0.55)
	_add_box("MaleUniformShirt", Vector3(0.0, 0.045, -0.126), Vector3(0.19, 0.34, 0.022), shirt)
	_add_box("MaleUniformTie", Vector3(0.0, -0.015, -0.143), Vector3(0.055, 0.24, 0.018), tie)
	_add_box("MaleUniformTieKnot", Vector3(0.0, 0.145, -0.143), Vector3(0.075, 0.065, 0.025), tie)
	var short_hair := _material(Color("171a20"), 0.0, 0.48)
	var cap := SphereMesh.new()
	cap.radius = 0.235
	cap.height = 0.38
	_add_mesh("ShortHairCap", cap, Vector3(0.0, 0.72, 0.01), short_hair, Vector3(1.0, 0.86, 0.96))
	_add_box("ShortHairBack", Vector3(0.0, 0.55, 0.13), Vector3(0.31, 0.24, 0.14), short_hair)

func _add_box(node_name: String, location: Vector3, dimensions: Vector3, material: Material, parent: Node3D = null) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	return _add_mesh(node_name, mesh, location, material, Vector3.ONE, Vector3.ZERO, parent)

func _add_capsule(node_name: String, location: Vector3, height: float, radius: float, material: Material, rotation_value: Vector3 = Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	mesh.rings = 6
	return _add_mesh(node_name, mesh, location, material, Vector3.ONE, rotation_value, parent)

func _add_mesh(node_name: String, mesh: Mesh, location: Vector3, material: Material, scale_value: Vector3 = Vector3.ONE, rotation_value: Vector3 = Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = location
	instance.scale = scale_value
	instance.rotation = rotation_value
	instance.material_override = material
	(self if parent == null else parent).add_child(instance)
	return instance

func _add_triangle(node_name: String, a: Vector3, b: Vector3, c: Vector3, material: Material) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)
	surface.generate_normals()
	var triangle_mesh := surface.commit()
	_add_mesh(node_name, triangle_mesh, Vector3.ZERO, material)

func _add_hair_ribbon(node_name: String, points: Array, widths: Array, material: Material, front_facing: bool) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in range(points.size() - 1):
		var first: Vector3 = points[index]
		var second: Vector3 = points[index + 1]
		var first_half := float(widths[index]) * 0.5
		var second_half := float(widths[index + 1]) * 0.5
		var first_left := first + Vector3(-first_half, 0.0, 0.0)
		var first_right := first + Vector3(first_half, 0.0, 0.0)
		var second_left := second + Vector3(-second_half, 0.0, 0.0)
		var second_right := second + Vector3(second_half, 0.0, 0.0)
		if front_facing:
			surface.add_vertex(first_left)
			surface.add_vertex(first_right)
			surface.add_vertex(second_left)
			surface.add_vertex(first_right)
			surface.add_vertex(second_right)
			surface.add_vertex(second_left)
		else:
			surface.add_vertex(first_right)
			surface.add_vertex(first_left)
			surface.add_vertex(second_right)
			surface.add_vertex(first_left)
			surface.add_vertex(second_left)
			surface.add_vertex(second_right)
	surface.generate_normals()
	var hair_mesh := surface.commit()
	return _add_mesh(node_name, hair_mesh, Vector3.ZERO, material)

func _material(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.metallic = metallic
	result.roughness = roughness
	return result
