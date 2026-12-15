extends Node3D
class_name ResidentialEnvironment

const RESIDENT_SCENE := preload("res://scenes/interactables/residential_resident.tscn")
const DENTAL_MONSTER_SCENE := preload("res://scenes/monsters/dental_monster.tscn")
const HIDING_SPOT_SCENE := preload("res://scenes/interactables/hiding_spot.tscn")
const SAVE_DEVICE_SCENE := preload("res://scenes/interactables/save_device.tscn")
const SAFE_ROOM_SCRIPT := preload("res://scripts/safe_rooms/safe_room_area.gd")
const ZONE_TRIGGER_SCRIPT := preload("res://scripts/world/zone_transition_trigger.gd")
const MAP_REGION_SCRIPT := preload("res://scripts/map/region_reveal_area.gd")
const NATURAL_TREE_BUILDER := preload("res://scripts/world/natural_tree_builder.gd")
const SCHOOL_STUDENT_GROUP_SCRIPT := preload("res://scripts/world/school_student_group.gd")

@export var managed_zone := false

func _ready() -> void:
	_build_street()
	_build_homes()
	_build_school_approach()
	_build_school_gate_preview()
	_build_lighting()
	_build_resident()
	_build_hiding_spots()
	_build_safe_rooms()
	_build_map_region()
	_build_zone_trigger("outdoor", "residential", Vector3(0.0, 0.0, 60.0), Vector3(14.0, 3.0, 1.5), Vector3(0.0, 0.0, 1.0))
	_build_zone_trigger("residential", "school", Vector3(14.0, 0.0, 88.0), Vector3(1.7, 3.0, 12.0), Vector3.RIGHT)
	get_node("/root/WorldMap").call("set_objective", "住宅區：與林阿姨及張叔叔完成年齡與紀年問題", Vector3(4.9, 0.0, 83.0))

func _build_street() -> void:
	_add_box("ResidentialGround", Vector3(0.0, -0.22, 88.0), Vector3(30.0, 0.44, 64.0), Color("5f6061"), true)
	_add_box("ResidentialRoad", Vector3(0.0, 0.012, 88.0), Vector3(8.0, 0.025, 64.0), Color("323b40"), false)
	for side in [-1.0, 1.0]:
		_add_box("Sidewalk", Vector3(side * 6.2, -0.08, 88.0), Vector3(4.4, 0.16, 64.0), Color("96908a"), false)
		_add_box("Curb", Vector3(side * 4.0, 0.13, 88.0), Vector3(0.18, 0.28, 64.0), Color("c6b6a0"), false)
	for z in range(64, 118, 5):
		_add_box("RoadMarking", Vector3(0.0, 0.035, float(z)), Vector3(0.16, 0.025, 2.1), Color("d0b58a"), false)
	# Clear zebra crossings at district entrances, the school approach and the
	# far end. Paint sits just above the road and never adds collision.
	var crosswalk_index := 0
	for crosswalk_z in [62.0, 88.0, 118.0]:
		for stripe_index in range(11):
			var stripe_x := -3.35 + float(stripe_index) * 0.67
			_add_box("ResidentialZebraCrossingStripe_%02d_%02d" % [crosswalk_index, stripe_index], Vector3(stripe_x, 0.045, crosswalk_z), Vector3(0.42, 0.025, 0.56), Color("e4e1d3"), false)
		for stop_offset in [-2.1, 2.1]:
			_add_box("ResidentialCrosswalkStopLine_%02d" % crosswalk_index, Vector3(0.0, 0.045, crosswalk_z + stop_offset), Vector3(7.4, 0.025, 0.14), Color("e4e1d3"), false)
		crosswalk_index += 1
	# The road turns east toward the school; continue the crosswalk directly to its gate.
	for stripe_index in range(13):
		var stripe_x := 4.45 + float(stripe_index) * 0.67
		_add_box("SchoolGateApproachCrosswalkStripe_%02d" % stripe_index, Vector3(stripe_x, 0.045, 88.0), Vector3(0.42, 0.025, 2.8), Color("e4e1d3"), false)
	_add_box("SchoolGateApproachStopLine", Vector3(4.25, 0.045, 88.0), Vector3(0.14, 0.025, 3.0), Color("e4e1d3"), false)
	# Keep the south road open for the return route. There is no region beyond
	# the north edge, so close it before the ground ends to prevent falls.
	_add_box("DistrictBoundaryWest", Vector3(-9.5, 1.5, 55.5), Vector3(9.0, 3.0, 0.45), Color("4a5151"), true)
	_add_box("DistrictBoundaryEast", Vector3(9.5, 1.5, 55.5), Vector3(9.0, 3.0, 0.45), Color("4a5151"), true)
	_add_box("ResidentialNorthBoundary", Vector3(0.0, 1.5, 119.9), Vector3(28.0, 3.0, 0.45), Color("4a5151"), true)
	_add_box("WestBoundary", Vector3(-14.0, 1.5, 88.0), Vector3(0.45, 3.0, 68.0), Color("4a5151"), true)
	_add_box("EastBoundaryNorth", Vector3(14.0, 1.5, 68.0), Vector3(0.45, 3.0, 28.0), Color("4a5151"), true)
	_add_box("EastBoundarySouth", Vector3(14.0, 1.5, 108.0), Vector3(0.45, 3.0, 28.0), Color("4a5151"), true)
	_add_box("NeighborhoodWelcomeSign", Vector3(0.0, 2.6, 64.0), Vector3(5.0, 1.5, 0.18), Color("505d57"), true)
	var sign := Label3D.new()
	sign.name = "ResidentialDistrictSign"
	sign.text = "安和里住宅區　／　住宅街"
	sign.position = Vector3(0.0, 2.75, 63.88)
	sign.font_size = 24
	sign.pixel_size = 0.01
	sign.modulate = Color("f2e8cd")
	sign.outline_size = 4
	add_child(sign)
	for z in [74.0, 87.0, 100.0, 113.0]:
		_build_tree(Vector3(-4.6, 0.0, z))
		_build_tree(Vector3(4.6, 0.0, z + 5.0))

func _build_school_approach() -> void:
	# Keep the gate visible while the campus scene is streamed inactive.
	_add_box("SchoolApproachPlaza", Vector3(10.5, 0.025, 88.0), Vector3(7.0, 0.035, 9.0), Color("b8b4a5"), false)
	for gate_z in [83.2, 92.8]:
		_add_box("SchoolApproachPillar", Vector3(13.45, 1.9, gate_z), Vector3(0.75, 3.8, 0.8), Color("52655c"), true)
		_add_box("SchoolApproachPillarCap", Vector3(13.45, 3.88, gate_z), Vector3(1.0, 0.22, 1.05), Color("d4b873"), false)
	_add_box("SchoolApproachHeader", Vector3(13.45, 3.62, 88.0), Vector3(0.42, 0.42, 9.6), Color("505a53"), false)
	_add_box("SchoolApproachNamePlate", Vector3(13.68, 4.12, 88.0), Vector3(0.16, 0.8, 5.6), Color("294b43"), false)
	_add_box("SchoolApproachTrimTop", Vector3(13.58, 4.56, 88.0), Vector3(0.08, 0.05, 5.85), Color("d4b873"), false)
	_add_box("SchoolApproachTrimBottom", Vector3(13.58, 3.68, 88.0), Vector3(0.08, 0.05, 5.85), Color("d4b873"), false)
	var sign := Label3D.new()
	sign.name = "SchoolApproachSign"
	sign.text = "安和國小"
	sign.position = Vector3(13.5, 4.12, 88.0)
	sign.rotation.y = -PI * 0.5
	sign.font_size = 34
	sign.pixel_size = 0.012
	sign.modulate = Color("fff0d2")
	sign.outline_size = 5
	add_child(sign)
	var students: CharacterBody3D = SCHOOL_STUDENT_GROUP_SCRIPT.new() as CharacterBody3D
	students.name = "ResidentialSchoolGateStudents"
	students.set("member_presentations", PackedStringArray(["male", "female", "male"]))
	students.set("route_points", PackedVector3Array([Vector3(8.8, 0.0, 85.2), Vector3(11.0, 0.0, 85.8), Vector3(11.0, 0.0, 90.0), Vector3(8.8, 0.0, 91.0)]))
	students.set("chat_lines", PackedStringArray(["早安，一起進校門吧！", "先過斑馬線，再往前就是學校。", "放學後一起去看看生態池。"]))
	students.set("walk_speed", 0.62)
	add_child(students)

func _build_school_gate_preview() -> void:
	# A lightweight view-only campus extension remains visible when the school
	# zone is streamed out. The ground is solid to keep the threshold continuous;
	# every building, tree and window is visual-only and cannot block the route.
	_add_box("CampusPreviewGround", Vector3(25.0, -0.22, 88.0), Vector3(22.0, 0.44, 38.0), Color("71806d"), true)
	_add_box("CampusPreviewWalkway", Vector3(25.0, 0.025, 88.0), Vector3(22.0, 0.05, 4.8), Color("aaa696"), false)
	_add_box("CampusPreviewRoadEdgeNorth", Vector3(25.0, 0.04, 85.2), Vector3(22.0, 0.05, 0.14), Color("d4c39f"), false)
	_add_box("CampusPreviewRoadEdgeSouth", Vector3(25.0, 0.04, 90.8), Vector3(22.0, 0.05, 0.14), Color("d4c39f"), false)
	# Two low school wings frame the sightline, leaving the entrance corridor open.
	for wing_z in [79.0, 97.0]:
		_add_box("CampusPreviewWing", Vector3(34.0, 2.2, wing_z), Vector3(5.4, 4.4, 8.0), Color("a2947d"), false)
		_add_box("CampusPreviewWingRoof", Vector3(34.0, 4.48, wing_z), Vector3(5.8, 0.2, 8.4), Color("4d5b56"), false)
		for window_z in [wing_z - 2.1, wing_z, wing_z + 2.1]:
			_add_box("CampusPreviewWindowFrame", Vector3(31.26, 2.55, window_z), Vector3(0.08, 1.35, 1.35), Color("4b5654"), false)
			_add_box("CampusPreviewWindow", Vector3(31.2, 2.55, window_z), Vector3(0.04, 1.1, 1.08), Color("84979a"), false)
	# Small grouped canopies and trunks suggest the courtyard beyond the gate.
	for tree_z in [72.5, 103.5]:
		_add_box("CampusPreviewTreeTrunk", Vector3(23.5, 1.25, tree_z), Vector3(0.42, 2.5, 0.42), Color("66533e"), false)
	for tree_z in [72.5, 103.5]:
		_add_sphere("CampusPreviewTreeCanopy", Vector3(23.5, 3.0, tree_z), Vector3(2.3, 2.0, 2.2), Color("687d55"))
		_add_sphere("CampusPreviewTreeCanopy", Vector3(22.8, 2.75, tree_z + (0.3 if tree_z < 88.0 else -0.3)), Vector3(1.5, 1.5, 1.5), Color("71875d"))
		_add_sphere("CampusPreviewTreeCanopy", Vector3(24.2, 2.8, tree_z + (-0.4 if tree_z < 88.0 else 0.4)), Vector3(1.6, 1.6, 1.5), Color("5f754f"))

func _build_homes() -> void:
	for side in [-1.0, 1.0]:
		for index in range(3):
			# Clear the east-side block at the school junction. This house sat
			# directly across the gate approach and hid the entrance.
			if side > 0.0 and index == 1:
				continue
			var z := 74.0 + float(index) * 17.0
			var center := Vector3(side * 10.2, 0.0, z)
			var wall := Color("817c72") if index % 2 == 0 else Color("756e69")
			_add_box("HomeShell", center + Vector3(0.0, 2.5, 0.0), Vector3(5.8, 5.0, 9.2), wall, true)
			_add_box("HomeFoundation", center + Vector3(0.0, 0.2, 0.0), Vector3(6.0, 0.4, 9.4), Color("4d5452"), true)
			_add_box("HomeRoof", center + Vector3(0.0, 5.2, 0.0), Vector3(6.3, 0.38, 9.6), Color("373d3c"), true)
			for floor_index in range(2):
				for frontage in [-1.0, 1.0]:
					_add_box("HomeWindowFrame", center + Vector3(-side * 2.96, 1.75 + floor_index * 1.8, frontage * 2.15), Vector3(0.08, 1.1, 1.1), Color("4a514f"), false)
					_add_box("HomeWindowGlass", center + Vector3(-side * 3.02, 1.75 + floor_index * 1.8, frontage * 2.15), Vector3(0.05, 0.88, 0.86), Color("a17f69" if index == 0 else "647682"), false, true)
			_add_box("HomeDoor", center + Vector3(-side * 3.02, 1.05, 0.0), Vector3(0.08, 2.1, 1.05), Color("4b4841"), false)
			_add_box("DoorStep", center + Vector3(-side * 3.25, 0.14, 0.0), Vector3(0.55, 0.28, 1.5), Color("b0a18c"), true)
			_add_box("HouseNumberPlate", center + Vector3(-side * 3.08, 2.5, 0.85), Vector3(0.06, 0.32, 0.52), Color("d8c7a2"), false)
			_add_label("HouseNumber", str(18 + index * 2 + int(side + 1.0) * 19), center + Vector3(-side * 3.13, 2.48, 0.85), Color("343a38"))

func _build_resident() -> void:
	_add_box("FamilyAgeNoticeBoard", Vector3(6.15, 1.62, 82.1), Vector3(0.16, 1.65, 1.8), Color("594b3f"), true)
	_add_box("FamilyAgeNoticePaper", Vector3(6.04, 1.62, 82.1), Vector3(0.05, 1.42, 1.56), Color("e5dcc6"), false)
	_add_label("FamilyAgeNoticeTitle", "林家成長紀錄", Vector3(5.98, 2.18, 82.1), Color("343a38"))
	_add_label("FamilyAgeNoticeEntries", "兄 12／妹 8\n兩年後的年齡差？", Vector3(5.97, 1.55, 82.1), Color("45433b"))
	var resident: Node = RESIDENT_SCENE.instantiate()
	resident.name = "ResidentialNPC_Lin"
	resident.position = Vector3(4.9, 0.0, 83.0)
	add_child(resident)
	_add_box("NeighborAgeNoticeBoard", Vector3(-6.12, 1.62, 101.0), Vector3(0.16, 1.65, 1.8), Color("594b3f"), false)
	_add_box("NeighborAgeNoticePaper", Vector3(-6.02, 1.62, 101.0), Vector3(0.05, 1.42, 1.56), Color("e5dcc6"), false)
	_add_label("NeighborAgeNoticeTitle", "社區啟用紀錄", Vector3(-5.97, 2.18, 101.0), Color("343a38"))
	_add_label("NeighborAgeNoticeEntries", "社區活動中心\n啟用日：民國 112 年", Vector3(-5.96, 1.55, 101.0), Color("45433b"))
	var neighbor: ResidentialResident = RESIDENT_SCENE.instantiate() as ResidentialResident
	neighbor.name = "ResidentialNPC_Zhang"
	neighbor.question_variant = 1
	neighbor.position = Vector3(-4.6, 0.0, 101.0)
	add_child(neighbor)

func _build_dental_monster() -> void:
	var monster: Node = DENTAL_MONSTER_SCENE.instantiate()
	monster.name = "DentalMonster"
	monster.position = Vector3(-2.0, 0.05, 105.0)
	add_child(monster)

func _build_hiding_spots() -> void:
	var spots := [Vector3(-6.6, 0.0, 90.0), Vector3(6.6, 0.0, 99.0), Vector3(-6.6, 0.0, 111.0)]
	for index in range(spots.size()):
		var spot: Node = HIDING_SPOT_SCENE.instantiate()
		spot.name = "ResidentialHidingSpot_%02d" % (index + 1)
		spot.set("spot_id", "residential_hide_%02d" % (index + 1))
		spot.set("display_name", "騎樓下方遮蔽處" if index == 0 else "住宅區置物櫃")
		if index == 0:
			spot.set("crawl_shelter", true)
			spot.set("monster_can_find_player", false)
		spot.position = spots[index]
		add_child(spot)

func _build_safe_rooms() -> void:
	_build_safe_room("residential_safe_west", "西側安全室", Vector3(-7.3, 0.0, 77.0), -1.0)
	_build_safe_room("residential_safe_east", "東側安全室", Vector3(7.3, 0.0, 108.0), 1.0)

func _build_safe_room(room_id: String, label: String, center: Vector3, side: float) -> void:
	var room := Area3D.new()
	room.name = room_id
	room.set_script(SAFE_ROOM_SCRIPT)
	room.set("room_id", room_id)
	room.set("display_name", label)
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(5.0, 3.0, 4.8)
	shape_node.shape = shape
	shape_node.position.y = 1.5
	room.add_child(shape_node)
	room.position = center
	add_child(room)
	_add_box("SafeRoomBackWall", center + Vector3(side * 2.4, 1.4, 0.0), Vector3(0.18, 2.8, 4.8), Color("d7c9ae"), true)
	for z_side in [-1.0, 1.0]:
		_add_box("SafeRoomSideWall", center + Vector3(-side * 0.1, 1.4, z_side * 2.35), Vector3(4.8, 2.8, 0.18), Color("c9bda7"), true)
	_add_box("SafeRoomFloorMat", center + Vector3(-side * 0.1, 0.035, 0.0), Vector3(4.6, 0.07, 4.4), Color("7a8877"), false)
	var warm := OmniLight3D.new()
	warm.name = "SafeRoomWarmLight"
	warm.position = center + Vector3(-side * 0.2, 2.3, 0.0)
	warm.light_color = Color("ffd5a0")
	warm.light_energy = 1.2
	warm.omni_range = 6.4
	add_child(warm)
	var device: Node = SAVE_DEVICE_SCENE.instantiate()
	device.name = "SaveDevice_" + room_id
	device.position = center + Vector3(-side * 1.0, 0.0, 0.0)
	add_child(device)

func _build_map_region() -> void:
	var region := Area3D.new()
	region.name = "ResidentialExplorationRegion"
	region.set_script(MAP_REGION_SCRIPT)
	region.set("region_id", "residential")
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(27.0, 4.0, 62.0)
	shape_node.shape = shape
	shape_node.position.z = 88.0
	shape_node.position.y = 1.0
	region.add_child(shape_node)
	add_child(region)

func _build_zone_trigger(negative: String, positive: String, location: Vector3, dimensions: Vector3, axis: Vector3) -> void:
	var trigger := Area3D.new()
	trigger.name = "ZoneTransition_%s_to_%s" % [negative, positive]
	trigger.set_script(ZONE_TRIGGER_SCRIPT)
	trigger.set("negative_zone_id", negative)
	trigger.set("positive_zone_id", positive)
	trigger.set("travel_axis", axis.normalized())
	trigger.position = location
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	shape_node.shape = shape
	trigger.add_child(shape_node)
	add_child(trigger)

func _build_tree(location: Vector3) -> void:
	var builder := NATURAL_TREE_BUILDER.new()
	builder.call("build", self, "ResidentialNaturalTree_%02d" % get_child_count(), location, 2.55, 3.65, false)

func _build_lighting() -> void:
	for z in [69.0, 84.0, 99.0, 114.0]:
		for side in [-1.0, 1.0]:
			var x: float = side * 3.6
			_add_cylinder("StreetLampPost", Vector3(x, 2.35, z), 0.075, 4.7, Color("333e40"), true)
			_add_box("StreetLampArm", Vector3(x - side * 0.36, 4.65, z), Vector3(0.75, 0.075, 0.075), Color("333e40"), false)
			var lamp := OmniLight3D.new()
			lamp.name = "ResidentialStreetLamp"
			lamp.position = Vector3(x - side * 0.68, 4.54, z)
			lamp.light_color = Color("ffc58d")
			lamp.light_energy = 0.45
			lamp.omni_range = 8.0
			add_child(lamp)

func _add_box(node_name: String, location: Vector3, size: Vector3, tint: Color, solid: bool, emissive := false) -> void:
	var parent: Node3D = self
	var visual := MeshInstance3D.new()
	visual.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	visual.mesh = mesh
	visual.position = location
	visual.material_override = _make_material(tint, emissive)
	if solid:
		var body := StaticBody3D.new()
		body.name = node_name + "Body"
		body.position = location
		var collision := CollisionShape3D.new()
		var collision_shape := BoxShape3D.new()
		collision_shape.size = size
		collision.shape = collision_shape
		body.add_child(collision)
		visual.position = Vector3.ZERO
		body.add_child(visual)
		parent.add_child(body)
	else:
		parent.add_child(visual)

func _add_sphere(node_name: String, location: Vector3, size: Vector3, tint: Color) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	var visual := MeshInstance3D.new()
	visual.name = node_name
	visual.mesh = mesh
	visual.position = location
	visual.scale = size
	visual.material_override = _make_material(tint)
	add_child(visual)

func _add_cylinder(node_name: String, location: Vector3, radius: float, height: float, tint: Color, solid: bool) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	if solid:
		var body := StaticBody3D.new()
		body.name = node_name + "Body"
		body.position = location
		var collision := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = radius
		shape.height = height
		collision.shape = shape
		body.add_child(collision)
		var visual := MeshInstance3D.new()
		visual.name = node_name
		visual.mesh = mesh
		visual.material_override = _make_material(tint)
		body.add_child(visual)
		add_child(body)
	else:
		var visual := MeshInstance3D.new()
		visual.name = node_name
		visual.mesh = mesh
		visual.position = location
		visual.material_override = _make_material(tint)
		add_child(visual)

func _add_label(node_name: String, text_value: String, location: Vector3, tint: Color) -> void:
	var label := Label3D.new()
	label.name = node_name
	label.text = text_value
	label.position = location
	label.font_size = 20
	label.pixel_size = 0.008
	label.modulate = tint
	label.outline_size = 4
	add_child(label)

func _make_material(tint: Color, emissive := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.83
	if emissive:
		material.emission_enabled = true
		material.emission = tint
		material.emission_energy_multiplier = 0.4
	return material
