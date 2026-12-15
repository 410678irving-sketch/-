extends Node3D
class_name SchoolEnvironment

const TEACHER_SCENE := preload("res://scenes/interactables/school_teacher.tscn")
const HIDING_SPOT_SCENE := preload("res://scenes/interactables/hiding_spot.tscn")
const SAVE_DEVICE_SCENE := preload("res://scenes/interactables/save_device.tscn")
const SAFE_ROOM_SCRIPT := preload("res://scripts/safe_rooms/safe_room_area.gd")
const ZONE_TRIGGER_SCRIPT := preload("res://scripts/world/zone_transition_trigger.gd")
const MAP_REGION_SCRIPT := preload("res://scripts/map/region_reveal_area.gd")
const NATURAL_TREE_BUILDER := preload("res://scripts/world/natural_tree_builder.gd")
const AMBIENT_CHAT_SCRIPT := preload("res://scripts/world/ambient_chat_group.gd")
const SCHOOL_STUDENT_GROUP_SCRIPT := preload("res://scripts/world/school_student_group.gd")

@export var managed_zone := false

func _ready() -> void:
	_build_campus()
	_build_school()
	_build_school_facilities()
	_build_ecology_pond()
	_build_playground()
	_build_rolling_bins()
	_build_ambient_chat_groups()
	_build_teacher()
	_build_hiding_spots()
	_build_safe_rooms()
	_build_map_region()
	_build_zone_trigger("residential", "school", Vector3(14.0, 0.0, 88.0), Vector3(1.7, 3.0, 12.0), Vector3.RIGHT)
	_build_zone_trigger("school", "community_center", Vector3(71.5, 0.0, 88.0), Vector3(1.7, 3.0, 11.0), Vector3.RIGHT)
	get_node("/root/WorldMap").call("set_objective", "學校區：和陳老師查看自然教室花圃", Vector3(25.5, 0.0, 90.0))

func _build_campus() -> void:
	# Extend the southern campus block to make room for a proper sports field.
	_add_box("SchoolGround", Vector3(43.0, -0.22, 97.0), Vector3(58.0, 0.44, 78.0), Color("777a77"), true)
	_build_residential_gate_preview()
	_add_box("CampusRoad", Vector3(42.0, 0.012, 88.0), Vector3(51.0, 0.025, 7.5), Color("3b4448"), false)
	for dash_index in range(10):
		_add_box("SchoolCampusLaneDivider", Vector3(20.0 + float(dash_index) * 4.5, 0.035, 88.0), Vector3(2.0, 0.025, 0.12), Color("d0b58a"), false)
	_add_box("CampusWalkway", Vector3(42.0, 0.025, 83.7), Vector3(51.0, 0.05, 1.2), Color("b3a897"), false)
	_add_box("NorthCampusBoundary", Vector3(43.0, 1.5, 58.5), Vector3(57.0, 3.0, 0.4), Color("4c5657"), true)
	_add_box("SouthCampusBoundary", Vector3(43.0, 1.5, 135.5), Vector3(57.0, 3.0, 0.4), Color("4c5657"), true)
	_add_box("EastCampusBoundaryNorth", Vector3(72.0, 1.5, 70.0), Vector3(0.4, 3.0, 23.0), Color("4c5657"), true)
	_add_box("EastCampusBoundarySouth", Vector3(72.0, 1.5, 114.5), Vector3(0.4, 3.0, 43.0), Color("4c5657"), true)
	_add_box("WestBoundaryNorth", Vector3(14.0, 1.5, 67.0), Vector3(0.4, 3.0, 18.0), Color("4c5657"), true)
	_add_box("WestBoundarySouth", Vector3(14.0, 1.5, 115.0), Vector3(0.4, 3.0, 42.0), Color("4c5657"), true)
	# Build the school as four collidable walls. The front is split around a real
	# doorway so it no longer behaves like one huge invisible wall.
	_add_box("SchoolFoundation", Vector3(54.0, 0.16, 98.0), Vector3(24.5, 0.32, 20.5), Color("565b58"), false)
	_add_box("SchoolBackWall", Vector3(54.0, 4.0, 108.0), Vector3(24.0, 8.0, 0.45), Color("85867d"), true)
	_add_box("SchoolWestWall", Vector3(42.0, 4.0, 98.0), Vector3(0.45, 8.0, 20.0), Color("85867d"), true)
	_add_box("SchoolEastWall", Vector3(66.0, 4.0, 98.0), Vector3(0.45, 8.0, 20.0), Color("85867d"), true)
	_add_box("SchoolFrontWallWest", Vector3(46.5, 4.0, 88.0), Vector3(9.0, 8.0, 0.45), Color("85867d"), true)
	_add_box("SchoolFrontWallEast", Vector3(61.5, 4.0, 88.0), Vector3(9.0, 8.0, 0.45), Color("85867d"), true)
	_add_box("SchoolFrontDoorHeader", Vector3(54.0, 7.25, 88.0), Vector3(6.0, 1.5, 0.45), Color("85867d"), true)
	_add_box("SchoolRoof", Vector3(54.0, 8.2, 98.0), Vector3(25.0, 0.4, 21.0), Color("454d4d"), false)
	for floor_y in [2.6, 5.1]:
		for window_x in [46.0, 51.0, 57.0, 62.0]:
			_add_box("SchoolWindowFrame", Vector3(window_x, floor_y, 87.9), Vector3(2.1, 1.45, 0.08), Color("4a5354"), false)
			_add_box("SchoolWindowGlass", Vector3(window_x, floor_y, 87.83), Vector3(1.75, 1.12, 0.05), Color("758d99"), false, true)
	_add_box("SchoolEntranceLeftFrame", Vector3(51.1, 1.3, 87.78), Vector3(0.18, 2.6, 0.15), Color("4a4240"), false)
	_add_box("SchoolEntranceRightFrame", Vector3(56.9, 1.3, 87.78), Vector3(0.18, 2.6, 0.15), Color("4a4240"), false)
	_add_box("SchoolEntranceThreshold", Vector3(54.0, 0.05, 87.8), Vector3(5.8, 0.1, 0.7), Color("b7aa91"), false)
	_add_box("SchoolApproachPlaza", Vector3(10.5, 0.035, 88.0), Vector3(7.0, 0.04, 9.0), Color("b8b4a5"), false)
	_add_box("SchoolSignBoard", Vector3(54.0, 8.9, 87.75), Vector3(9.0, 1.0, 0.3), Color("394b4e"), false)
	_add_label("SchoolSign", "安和國小　自然教室", Vector3(54.0, 8.85, 87.55), Color("f0e4ca"))
	_build_auxiliary_school_buildings()
	var campus_tree_positions := [Vector3(20, 0, 67), Vector3(29, 0, 68), Vector3(65, 0, 68), Vector3(68, 0, 108), Vector3(25, 0, 108), Vector3(39, 0, 108)]
	for tree_index in range(campus_tree_positions.size()):
		var builder := NATURAL_TREE_BUILDER.new()
		builder.call("build", self, "CampusNaturalTree_%02d" % tree_index, campus_tree_positions[tree_index], 2.65 + float(tree_index % 2) * 0.35, 3.6 + float(tree_index % 3) * 0.2, false)
	_build_school_gate()
	_add_lamp(Vector3(25.0, 0.0, 84.0))
	_add_lamp(Vector3(43.0, 0.0, 84.0))
	_add_lamp(Vector3(66.0, 0.0, 84.0))

func _build_auxiliary_school_buildings() -> void:
	# A detached administration and science wing gives the gate-side campus a
	# clear school silhouette without narrowing the entrance road or courtyard.
	_add_box("AdministrationWingBase", Vector3(42.0, 0.16, 63.0), Vector3(14.5, 0.32, 7.6), Color("686861"), false)
	_add_box("AdministrationWingShell", Vector3(42.0, 2.85, 63.0), Vector3(13.6, 5.4, 6.8), Color("b5a58b"), true)
	_add_box("AdministrationWingRoof", Vector3(42.0, 5.65, 63.0), Vector3(14.0, 0.24, 7.2), Color("52605b"), false)
	_add_box("AdministrationWingSouthFacade", Vector3(42.0, 2.8, 66.45), Vector3(13.2, 5.0, 0.08), Color("b5a58b"), false)
	for window_x in [37.0, 40.0, 44.0, 47.0]:
		for floor_y in [2.2, 4.15]:
			_add_box("AdministrationWingWindowFrame", Vector3(window_x, floor_y, 66.38), Vector3(1.35, 1.05, 0.08), Color("4a5354"), false)
			_add_box("AdministrationWingWindowGlass", Vector3(window_x, floor_y, 66.32), Vector3(1.12, 0.82, 0.04), Color("81949a"), false, true)
	_add_box("AdministrationWingDoor", Vector3(42.0, 1.25, 66.34), Vector3(1.45, 2.5, 0.1), Color("5a554b"), false)
	_add_box("AdministrationWingSign", Vector3(42.0, 5.0, 66.2), Vector3(4.6, 0.45, 0.12), Color("3f5b50"), false)
	_add_label("AdministrationWingLabel", "行政暨自然科學教室", Vector3(42.0, 4.98, 66.12), Color("f0e7d1"))

	# Finish the existing library facade into a recognizable small building.
	_add_box("LibraryWingBase", Vector3(34.0, 0.15, 104.0), Vector3(9.0, 0.3, 8.4), Color("625d50"), false)
	_add_box("LibraryWingBackWall", Vector3(34.0, 2.5, 100.05), Vector3(8.4, 5.0, 0.16), Color("a08b6d"), true)
	_add_box("LibraryWingSideWallWest", Vector3(29.85, 2.5, 104.0), Vector3(0.16, 5.0, 8.0), Color("927f68"), true)
	_add_box("LibraryWingSideWallEast", Vector3(38.15, 2.5, 104.0), Vector3(0.16, 5.0, 8.0), Color("927f68"), true)
	_add_box("LibraryWingRoof", Vector3(34.0, 5.08, 104.0), Vector3(8.7, 0.24, 8.4), Color("536064"), false)
	_add_box("LibraryEntranceDoor", Vector3(34.0, 1.15, 107.85), Vector3(1.3, 2.3, 0.08), Color("5a5045"), false)

	# The athletics block sits inside the extended south edge and stays clear of
	# the central travel lane and the transition to the community district.
	_add_box("SchoolGymBase", Vector3(67.0, 0.16, 125.0), Vector3(9.0, 0.32, 12.5), Color("686861"), false)
	_add_box("SchoolGymShell", Vector3(67.0, 3.3, 125.0), Vector3(8.0, 6.2, 11.5), Color("a9987d"), true)
	_add_box("SchoolGymRoof", Vector3(67.0, 6.48, 125.0), Vector3(8.5, 0.26, 12.0), Color("4a5552"), false)
	_add_box("SchoolGymNorthFacade", Vector3(67.0, 3.2, 119.2), Vector3(7.8, 5.8, 0.08), Color("a9987d"), false)
	for window_x in [64.5, 69.5]:
		_add_box("SchoolGymWindow", Vector3(window_x, 4.5, 119.12), Vector3(1.4, 1.15, 0.05), Color("758b91"), false, true)
	_add_box("SchoolGymSign", Vector3(67.0, 5.7, 119.08), Vector3(4.8, 0.5, 0.1), Color("42564c"), false)
	_add_label("SchoolGymLabel", "體育館", Vector3(67.0, 5.68, 119.0), Color("f0e7d1"))

func _build_residential_gate_preview() -> void:
	# The neighborhood remains visible beyond the school gate while its zone is
	# inactive. This simple continuation also bridges the ground at the portal.
	_add_box("ResidentialPreviewGround", Vector3(3.0, -0.22, 88.0), Vector3(22.0, 0.44, 30.0), Color("777a77"), true)
	_add_box("ResidentialPreviewRoad", Vector3(3.0, 0.012, 88.0), Vector3(22.0, 0.025, 4.6), Color("343d42"), false)
	_add_box("ResidentialPreviewSidewalkNorth", Vector3(3.0, 0.02, 84.8), Vector3(22.0, 0.08, 1.5), Color("9a9287"), false)
	_add_box("ResidentialPreviewSidewalkSouth", Vector3(3.0, 0.02, 91.2), Vector3(22.0, 0.08, 1.5), Color("9a9287"), false)
	for stripe_index in range(7):
		_add_box("ResidentialPreviewCrosswalkStripe", Vector3(8.2 + float(stripe_index) * 0.76, 0.045, 88.0), Vector3(0.38, 0.025, 4.0), Color("e0ddd2"), false)
	# Low-rise homes sit to either side of the street sightline; their facades
	# face the gate so both windows and entrances read from inside the campus.
	for home_z in [77.0, 99.0]:
		_add_box("ResidentialPreviewHome", Vector3(1.0, 2.15, home_z), Vector3(7.5, 4.3, 8.0), Color("a9947d"), false)
		_add_box("ResidentialPreviewRoof", Vector3(1.0, 4.38, home_z), Vector3(7.9, 0.22, 8.4), Color("4c5150"), false)
		_add_box("ResidentialPreviewFacadeTrim", Vector3(4.82, 0.35, home_z), Vector3(0.12, 0.3, 8.1), Color("c1aa88"), false)
		for window_z in [home_z - 2.0, home_z + 2.0]:
			_add_box("ResidentialPreviewWindowFrame", Vector3(4.83, 2.55, window_z), Vector3(0.08, 1.2, 1.3), Color("4a5150"), false)
			_add_box("ResidentialPreviewWindow", Vector3(4.89, 2.55, window_z), Vector3(0.04, 0.95, 1.05), Color("84939a"), false)
		_add_box("ResidentialPreviewDoor", Vector3(4.84, 1.05, home_z), Vector3(0.1, 2.1, 1.1), Color("5a5045"), false)
	# Street trees and lamps are lightweight view-only silhouettes.
	for tree_z in [69.5, 106.5]:
		_add_box("ResidentialPreviewTreeTrunk", Vector3(8.8, 1.3, tree_z), Vector3(0.38, 2.6, 0.38), Color("68523c"), false)
		_add_multimesh("ResidentialPreviewTreeCanopy", _sphere_mesh(0.5), [Vector3(8.8, 3.0, tree_z), Vector3(8.1, 2.85, tree_z + 0.35), Vector3(9.5, 2.8, tree_z - 0.3)], [Vector3(1.7, 1.65, 1.7), Vector3(1.2, 1.25, 1.2), Vector3(1.25, 1.3, 1.25)], Color("627d59"))

func _build_school() -> void:
	_add_box("CourtyardFlowerbed", Vector3(30.0, 0.16, 90.0), Vector3(6.0, 0.32, 4.0), Color("75684f"), false)
	_add_box("FlowerbedSoil", Vector3(30.0, 0.34, 90.0), Vector3(5.5, 0.08, 3.5), Color("403d32"), false)
	_add_multimesh("GardenShrubs", _sphere_mesh(0.5), [Vector3(28.0, 0.7, 88.7), Vector3(30.0, 0.7, 88.7), Vector3(32.0, 0.7, 88.7), Vector3(28.0, 0.7, 91.3), Vector3(30.0, 0.7, 91.3), Vector3(32.0, 0.7, 91.3)], [Vector3(0.85, 0.75, 0.8), Vector3(0.9, 0.8, 0.85), Vector3(0.82, 0.78, 0.8), Vector3(0.8, 0.75, 0.78), Vector3(0.9, 0.82, 0.82), Vector3(0.85, 0.77, 0.8)], Color("758657"))
	_add_label("GardenMarker", "自然教室花圃：6 m × 4 m", Vector3(30.0, 1.45, 87.3), Color("efe1c5"))
	for x in [24.0, 37.0, 44.0, 68.0]:
		_add_bench(Vector3(x, 0.0, 94.0))

func _build_school_facilities() -> void:
	# Classroom/library wing signage and school kitchen service corner. These
	# details read from the paths without closing the walkable courtyard.
	_add_box("LibraryGardenPlinth", Vector3(34.0, 0.12, 101.5), Vector3(7.0, 0.24, 4.0), Color("68604c"), false)
	_add_box("LibraryFacade", Vector3(34.0, 1.65, 104.0), Vector3(8.0, 3.3, 0.35), Color("a08b6d"), true)
	_add_box("LibraryRoof", Vector3(34.0, 3.35, 104.0), Vector3(8.5, 0.25, 3.5), Color("536064"), false)
	_add_box("LibraryWindowLeft", Vector3(32.0, 2.0, 103.8), Vector3(1.3, 1.2, 0.08), Color("78929b"), false, true)
	_add_box("LibraryWindowRight", Vector3(36.0, 2.0, 103.8), Vector3(1.3, 1.2, 0.08), Color("78929b"), false, true)
	_add_box("KitchenServiceCounter", Vector3(39.0, 0.55, 110.0), Vector3(8.0, 1.1, 2.8), Color("988b71"), true)
	_add_box("KitchenAwning", Vector3(39.0, 2.9, 110.0), Vector3(9.0, 0.25, 3.4), Color("52636a"), false)
	_add_box("KitchenServingWindow", Vector3(39.0, 1.85, 108.55), Vector3(2.2, 1.0, 0.1), Color("313d40"), false)
	_add_box("KitchenSign", Vector3(39.0, 3.35, 108.45), Vector3(4.6, 0.55, 0.15), Color("43584c"), false)
	_add_label("KitchenLabel", "營養午餐廚房", Vector3(39.0, 3.3, 108.3), Color("f1e4c7"))
	_add_box("SchoolBikeRackRail", Vector3(26.0, 0.75, 64.0), Vector3(7.0, 0.12, 0.12), Color("394547"), false)
	for bike_x in [23.5, 25.0, 26.5, 28.0]:
		_add_box("SchoolBikeRackStand", Vector3(bike_x, 0.45, 64.0), Vector3(0.1, 0.75, 0.1), Color("394547"), false)
	_add_label("SchoolLibraryLabel", "圖書室", Vector3(34.0, 3.8, 103.7), Color("f1e4c7"))

func _build_school_gate() -> void:
	# The main west entrance is kept wide open; the panels are parked against
	# the sides and the overhead sign makes the campus entry read as a real gate.
	for side in [-1.0, 1.0]:
		var z: float = 88.0 + side * 10.1
		_add_box("SchoolGatePillar", Vector3(15.4, 2.0, z), Vector3(0.95, 4.0, 1.0), Color("52655c"), true)
		_add_box("SchoolGatePillarCap", Vector3(15.4, 4.08, z), Vector3(1.25, 0.24, 1.3), Color("d4b873"), false)
		_add_box("SchoolSlidingGateParkedPanel", Vector3(17.1, 1.1, z - side * 0.9), Vector3(3.1, 2.0, 0.12), Color("59655e"), false)
		for rail_index in range(5):
			_add_box("SchoolGatePanelBar", Vector3(15.85 + float(rail_index) * 0.55, 1.1, z - side * 0.9), Vector3(0.06, 1.9, 0.08), Color("a7a28d"), false)
	_add_box("SchoolGateHeader", Vector3(15.4, 3.88, 88.0), Vector3(0.5, 0.45, 20.0), Color("505a53"), false)
	_add_box("SchoolGateNamePlate", Vector3(15.72, 4.28, 88.0), Vector3(0.18, 0.95, 8.0), Color("294b43"), false)
	_add_box("SchoolGateNamePlateTrimTop", Vector3(15.6, 4.79, 88.0), Vector3(0.12, 0.055, 8.25), Color("d4b873"), false)
	_add_box("SchoolGateNamePlateTrimBottom", Vector3(15.6, 3.77, 88.0), Vector3(0.12, 0.055, 8.25), Color("d4b873"), false)
	var sign := Label3D.new()
	sign.name = "SchoolMainGateSign"
	sign.text = "安和國小"
	sign.position = Vector3(15.57, 4.28, 88.0)
	# Face the neighborhood road so the school name is readable before entry.
	sign.rotation.y = -PI * 0.5
	sign.font_size = 36
	sign.pixel_size = 0.012
	sign.modulate = Color("f4e8cd")
	sign.outline_size = 5
	add_child(sign)
	_build_school_gate_students()

func _build_school_gate_students() -> void:
	var group: CharacterBody3D = SCHOOL_STUDENT_GROUP_SCRIPT.new() as CharacterBody3D
	group.name = "SchoolGateStudents"
	group.set("member_presentations", PackedStringArray(["female", "male", "female"]))
	group.set("route_points", PackedVector3Array([Vector3(18.8, 0.0, 88.0), Vector3(22.6, 0.0, 85.2), Vector3(23.8, 0.0, 88.8), Vector3(21.6, 0.0, 91.1)]))
	group.set("chat_lines", PackedStringArray(["早安！今天一起去自然教室吧。", "進校門後沿著走道就能到教室。", "下課一起去看看生態池吧！"]))
	group.set("walk_speed", 0.68)
	add_child(group)

func _build_ecology_pond() -> void:
	# Readable school pond: stepped banks, a visible blue-green water surface,
	# aquatic plants, lily pads, ripples and small fish models.
	_add_box("EcologyPondLawn", Vector3(39.0, 0.025, 75.0), Vector3(17.0, 0.05, 13.0), Color("728365"), false)
	_add_box("EcologyPondBank", Vector3(39.0, 0.16, 75.0), Vector3(10.5, 0.28, 7.3), Color("9a9572"), false)
	_add_box("EcologyPondWaterDepth", Vector3(39.0, 0.19, 75.0), Vector3(8.8, 0.12, 5.8), Color("276977"), false, true)
	var water_surface := MeshInstance3D.new()
	water_surface.name = "EcologyPondWaterSurface"
	var surface_mesh := BoxMesh.new()
	surface_mesh.size = Vector3(8.55, 0.035, 5.55)
	water_surface.mesh = surface_mesh
	var water_material := StandardMaterial3D.new()
	water_material.albedo_color = Color("579eaa", 0.88)
	water_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_material.roughness = 0.24
	water_material.metallic = 0.12
	water_material.emission_enabled = true
	water_material.emission = Color("286d7c")
	water_material.emission_energy_multiplier = 0.28
	water_surface.material_override = water_material
	water_surface.position = Vector3(39.0, 0.265, 75.0)
	add_child(water_surface)
	# A few narrow highlights make the water readable even from the approach.
	for ripple in [Vector3(37.1, 0.288, 73.8), Vector3(40.7, 0.288, 76.3), Vector3(38.1, 0.288, 77.0)]:
		_add_box("EcologyPondRipple", ripple, Vector3(1.2, 0.012, 0.055), Color("a8d2cc"), false, true)
	_add_label("EcologyPondSign", "生態池", Vector3(39.0, 1.3, 70.1), Color("e8f0d5"))
	for plant_index in range(6):
		var plant_x: float = [34.2, 43.1, 36.3, 43.4, 35.2, 42.4][plant_index]
		var plant_z: float = [73.0, 74.3, 78.2, 77.4, 76.9, 72.2][plant_index]
		var reed := MeshInstance3D.new()
		reed.name = "PondReed"
		var mesh := _cylinder_mesh(0.045, 0.9 + float(plant_index % 3) * 0.12)
		reed.mesh = mesh
		reed.position = Vector3(plant_x, 0.55, plant_z)
		reed.material_override = _material(Color("657e4d"))
		add_child(reed)
		for leaf_side in [-1.0, 1.0]:
			var leaf := MeshInstance3D.new()
			leaf.name = "PondPlantLeaf"
			leaf.mesh = _sphere_mesh(0.5)
			leaf.scale = Vector3(0.13, 0.42, 0.1)
			leaf.rotation.z = leaf_side * 0.28
			leaf.position = Vector3(plant_x + leaf_side * 0.12, 0.55 + leaf_side * 0.13, plant_z)
			leaf.material_override = _material(Color("829759"))
			add_child(leaf)
	# Broad floating leaves and tiny blossoms break up the open water surface.
	for lily_at in [Vector3(35.7, 0.295, 74.3), Vector3(42.1, 0.295, 76.4), Vector3(38.5, 0.295, 77.6)]:
		var lily := MeshInstance3D.new()
		lily.name = "PondLilyPad"
		var lily_mesh := CylinderMesh.new()
		lily_mesh.top_radius = 0.34
		lily_mesh.bottom_radius = 0.34
		lily_mesh.height = 0.035
		lily.mesh = lily_mesh
		lily.material_override = _material(Color("7f9b58"))
		lily.position = lily_at
		add_child(lily)
	var blossom := MeshInstance3D.new()
	blossom.name = "PondWaterLilyBlossom"
	blossom.mesh = _sphere_mesh(0.5)
	blossom.scale = Vector3(0.19, 0.12, 0.19)
	blossom.position = Vector3(42.1, 0.39, 76.4)
	blossom.material_override = _material(Color("f0d8b4"), true)
	add_child(blossom)
	_build_pond_fish("PondFishGold", Vector3(36.8, 0.39, 75.4), Color("d99948"), 1.0)
	_build_pond_fish("PondFishCream", Vector3(39.5, 0.39, 73.9), Color("e9d29a"), -0.82)
	_build_pond_fish("PondFishOrange", Vector3(41.0, 0.39, 77.0), Color("c9794a"), 0.72)
	_add_bench(Vector3(31.0, 0.0, 75.0))
	_add_bench(Vector3(47.0, 0.0, 75.0))

func _build_pond_fish(fish_name: String, at: Vector3, tint: Color, facing: float) -> void:
	var fish := Node3D.new()
	fish.name = fish_name
	fish.position = at
	fish.rotation.y = facing * PI * 0.5
	add_child(fish)
	var body := MeshInstance3D.new()
	body.name = "FishBody"
	body.mesh = _sphere_mesh(0.5)
	body.scale = Vector3(0.72, 0.25, 0.34)
	body.material_override = _material(tint)
	fish.add_child(body)
	var tail := MeshInstance3D.new()
	tail.name = "FishTail"
	tail.mesh = _sphere_mesh(0.5)
	tail.scale = Vector3(0.24, 0.08, 0.28)
	tail.position = Vector3(-0.39, 0.0, 0.0)
	tail.material_override = _material(tint.darkened(0.12))
	fish.add_child(tail)
	var dorsal := MeshInstance3D.new()
	dorsal.name = "FishDorsalFin"
	dorsal.mesh = _sphere_mesh(0.5)
	dorsal.scale = Vector3(0.22, 0.1, 0.11)
	dorsal.position = Vector3(-0.02, 0.15, 0.0)
	dorsal.material_override = _material(tint.lightened(0.08))
	fish.add_child(dorsal)
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		eye.name = "FishEye"
		eye.mesh = _sphere_mesh(0.5)
		eye.scale = Vector3(0.06, 0.06, 0.045)
		eye.position = Vector3(0.27, 0.035, side * 0.16)
		eye.material_override = _material(Color("20282a"))
		fish.add_child(eye)

func _build_playground() -> void:
	_add_box("PlaygroundSurface", Vector3(61.0, 0.06, 68.0), Vector3(18.0, 0.12, 15.0), Color("b78c58"), false)
	_add_box("PlaygroundRubberInset", Vector3(61.0, 0.14, 68.0), Vector3(16.4, 0.06, 13.4), Color("777d68"), false)
	_add_box("PlaygroundSafetyBorderNorth", Vector3(61.0, 0.2, 60.9), Vector3(16.0, 0.08, 0.12), Color("e8d6a3"), false)
	_add_box("PlaygroundSafetyBorderSouth", Vector3(61.0, 0.2, 75.1), Vector3(16.0, 0.08, 0.12), Color("e8d6a3"), false)
	_add_label("PlaygroundSign", "兒童遊戲區", Vector3(61.0, 2.5, 60.8), Color("f1e4c7"))
	# A small climbing frame, slide and swing frame; the low-impact geometry is
	# visual while only the posts carry collision.
	for post_at in [Vector3(56.0, 1.2, 65.0), Vector3(61.0, 1.2, 65.0), Vector3(56.0, 1.2, 70.0), Vector3(61.0, 1.2, 70.0)]:
		_add_box("PlaygroundClimberPost", post_at, Vector3(0.16, 2.4, 0.16), Color("596b64"), true)
	_add_box("PlaygroundClimberTop", Vector3(58.5, 2.35, 67.5), Vector3(5.1, 0.16, 0.16), Color("596b64"), false)
	_add_box("PlaygroundSlide", Vector3(65.0, 1.0, 69.0), Vector3(2.8, 0.12, 3.8), Color("b45d48"), false)
	_add_box("PlaygroundSlideRailL", Vector3(63.65, 1.45, 67.5), Vector3(0.12, 0.8, 0.16), Color("d0b66c"), false)
	_add_box("PlaygroundSlideRailR", Vector3(66.35, 1.45, 67.5), Vector3(0.12, 0.8, 0.16), Color("d0b66c"), false)
	_add_box("PlaygroundSwingBeam", Vector3(54.0, 2.6, 75.5), Vector3(7.0, 0.18, 0.18), Color("596b64"), false)
	for swing_x in [52.0, 55.5]:
		_add_box("PlaygroundSwingChain", Vector3(swing_x, 1.65, 75.5), Vector3(0.06, 1.8, 0.06), Color("c0b68f"), false)
		_add_box("PlaygroundSwingSeat", Vector3(swing_x, 0.72, 75.5), Vector3(0.95, 0.14, 0.45), Color("b45d48"), false)
	_add_box("PlaygroundCourtLine", Vector3(61.0, 0.19, 68.0), Vector3(0.08, 0.02, 12.5), Color("ece1c1"), false)
	_build_school_athletics_field()

func _build_school_athletics_field() -> void:
	# A full school field with a visible rubber running track and a grass sports
	# area, placed in the added southern campus block.
	var center := Vector3(39.5, 0.0, 126.0)
	_add_box("SchoolRunningTrackBase", center + Vector3(0.0, 0.06, 0.0), Vector3(45.0, 0.12, 15.0), Color("9d5946"), false)
	_add_box("SchoolAthleticsInfield", center + Vector3(0.0, 0.145, 0.0), Vector3(34.0, 0.05, 6.5), Color("788861"), false)
	# Painted lane lines define the oval-like track as a running surface.
	for line_z in [120.2, 121.8, 123.4, 128.6, 130.2, 131.8]:
		_add_box("SchoolRunningLaneLine", Vector3(39.5, 0.14, line_z), Vector3(43.0, 0.025, 0.07), Color("e4d8b8"), false)
	for line_x in [17.4, 18.8, 60.2, 61.6]:
		_add_box("SchoolRunningLaneEndLine", Vector3(line_x, 0.14, 126.0), Vector3(0.07, 0.025, 14.0), Color("e4d8b8"), false)
	_add_box("SchoolFieldCenterLine", Vector3(39.5, 0.18, 126.0), Vector3(0.07, 0.025, 6.0), Color("eee6ca"), false)
	var center_circle := MeshInstance3D.new()
	center_circle.name = "SchoolFieldCenterCircle"
	var circle_mesh := CylinderMesh.new()
	circle_mesh.top_radius = 1.25
	circle_mesh.bottom_radius = 1.25
	circle_mesh.height = 0.025
	center_circle.mesh = circle_mesh
	center_circle.material_override = _material(Color("eee6ca"))
	center_circle.position = Vector3(39.5, 0.185, 126.0)
	add_child(center_circle)
	# Small goal frames signal that the center is used for school sports.
	for goal_x in [23.5, 55.5]:
		for post_z in [124.7, 127.3]:
			_add_box("SchoolFieldGoalPost", Vector3(goal_x, 1.1, post_z), Vector3(0.14, 2.2, 0.14), Color("e4dfca"), false)
		_add_box("SchoolFieldGoalCrossbar", Vector3(goal_x, 2.15, 126.0), Vector3(0.14, 0.14, 2.7), Color("e4dfca"), false)
	_add_label("SchoolAthleticsSign", "操場・跑道", Vector3(39.5, 2.2, 117.9), Color("f0e7d1"))

func _build_rolling_bins() -> void:
	_add_label("RollingBinsLabel", "廚餘／一般垃圾 子母車", Vector3(46.2, 2.0, 111.7), Color("eee5cf"))
	for cart_index in range(2):
		var cart_x := 45.0 + float(cart_index) * 2.6
		var cart := Node3D.new()
		cart.name = "PairedRollingBins_%02d" % (cart_index + 1)
		cart.position = Vector3(cart_x, 0.0, 113.0)
		add_child(cart)
		var bin := MeshInstance3D.new()
		bin.name = "RollingBinBody"
		var bin_mesh := BoxMesh.new()
		bin_mesh.size = Vector3(2.0, 1.6, 1.25)
		bin.mesh = bin_mesh
		bin.position.y = 0.9
		bin.material_override = _material(Color("526b60") if cart_index == 0 else Color("686d60"))
		cart.add_child(bin)
		var lid := MeshInstance3D.new()
		lid.name = "RollingBinLid"
		var lid_mesh := BoxMesh.new()
		lid_mesh.size = Vector3(2.1, 0.14, 1.35)
		lid.mesh = lid_mesh
		lid.position = Vector3(0.0, 1.75, 0.0)
		lid.material_override = _material(Color("354c46"))
		cart.add_child(lid)
		var wheel_index := 0
		for wheel_x in [-1.1, 1.1]:
			for wheel_z in [-0.46, 0.46]:
				var wheel := MeshInstance3D.new()
				wheel.name = "RollingBinWheel_%02d" % wheel_index
				wheel_index += 1
				var wheel_mesh := _cylinder_mesh(0.2, 0.14)
				wheel.mesh = wheel_mesh
				wheel.position = Vector3(wheel_x, 0.22, wheel_z)
				wheel.rotation.z = PI * 0.5
				wheel.material_override = _material(Color("252a2a"))
				cart.add_child(wheel)
		cart.set_meta("interaction_type", "decoration")

func _build_ambient_chat_groups() -> void:
	_add_ambient_chat_group("SchoolAmbientChat_Pond", Vector3(32.5, 0.0, 80.0), "下課一起去生態池看看吧。", "好啊，順便觀察水生植物！")
	_add_ambient_chat_group("SchoolAmbientChat_Courtyard", Vector3(39.0, 0.0, 86.0), "花圃的長度和寬度可以這樣算。", "我想先去操場跑一圈！")
	_add_ambient_chat_group("SchoolAmbientChat_Playground", Vector3(66.0, 0.0, 79.0), "解完題目再去玩吧。", "記得先把垃圾分類喔。")

func _add_ambient_chat_group(group_name: String, at: Vector3, line_one: String, line_two: String) -> void:
	var group := Node3D.new()
	group.name = group_name
	group.position = at
	group.set_script(AMBIENT_CHAT_SCRIPT)
	group.set("dialogue_lines", PackedStringArray([line_one, line_two]))
	group.set("first_appearance_min", 5.0)
	group.set("first_appearance_max", 11.0)
	group.set("interval_min", 12.0)
	group.set("interval_max", 20.0)
	group.set("display_duration", 2.8)
	group.set_meta("interaction_type", "ambient_chat")
	_add_student_figure(group, Vector3(-0.6, 0.0, 0.0), Color("52647f"), Color("332d35"))
	_add_student_figure(group, Vector3(0.6, 0.0, 0.0), Color("746b50"), Color("3b3030"))
	var label := Label3D.new()
	label.name = "FloatingAmbientText"
	label.text = line_one + "\n" + line_two
	label.position = Vector3(0.0, 2.8, 0.0)
	label.font_size = 20
	label.pixel_size = 0.008
	label.modulate = Color("fff0d2")
	label.outline_size = 5
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	group.add_child(label)
	add_child(group)

func _add_student_figure(parent: Node3D, at: Vector3, uniform_color: Color, hair_color: Color) -> void:
	var figure := Node3D.new()
	figure.name = "AmbientStudent"
	figure.position = at
	parent.add_child(figure)
	_add_figure_box(figure, "UniformBody", Vector3(0.0, 0.95, 0.0), Vector3(0.48, 0.82, 0.3), uniform_color)
	_add_figure_box(figure, "UniformSkirt", Vector3(0.0, 0.48, 0.0), Vector3(0.52, 0.25, 0.34), Color("30364a"))
	_add_figure_box(figure, "Legs", Vector3(0.0, 0.19, 0.0), Vector3(0.34, 0.38, 0.32), Color("232b31"))
	var head := MeshInstance3D.new()
	head.name = "Head"
	head.mesh = _sphere_mesh(0.24)
	head.position = Vector3(0.0, 1.58, 0.0)
	head.material_override = _material(Color("edc7a9"))
	figure.add_child(head)
	var hair := MeshInstance3D.new()
	hair.name = "Hair"
	hair.mesh = _sphere_mesh(0.25)
	hair.position = Vector3(0.0, 1.68, 0.02)
	hair.scale = Vector3(1.0, 0.75, 1.0)
	hair.material_override = _material(hair_color)
	figure.add_child(hair)
	_add_figure_box(figure, "LeftSleeve", Vector3(-0.3, 0.98, 0.0), Vector3(0.16, 0.62, 0.18), uniform_color)
	_add_figure_box(figure, "RightSleeve", Vector3(0.3, 0.98, 0.0), Vector3(0.16, 0.62, 0.18), uniform_color)

func _add_figure_box(parent: Node3D, node_name: String, at: Vector3, size: Vector3, tint: Color) -> void:
	var visual := MeshInstance3D.new()
	visual.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	visual.mesh = mesh
	visual.position = at
	visual.material_override = _material(tint)
	parent.add_child(visual)

func _build_teacher() -> void:
	var teacher: Node = TEACHER_SCENE.instantiate()
	teacher.name = "SchoolNPC_TeacherChen"
	teacher.position = Vector3(25.5, 0.0, 90.0)
	add_child(teacher)
	_add_box("AthleticsFlowerbedBorder", Vector3(28.0, 0.18, 115.0), Vector3(5.0, 0.36, 3.2), Color("71634b"), false)
	_add_box("AthleticsFlowerbedSoil", Vector3(28.0, 0.38, 115.0), Vector3(4.5, 0.08, 2.7), Color("403d32"), false)
	for plant_offset in [Vector3(-1.3, 0.0, -0.55), Vector3(0.0, 0.0, 0.4), Vector3(1.25, 0.0, -0.35)]:
		var plant := MeshInstance3D.new()
		plant.name = "AthleticsFlowerbedPlant"
		plant.mesh = _sphere_mesh(0.38)
		plant.scale = Vector3(1.0, 0.76, 1.0)
		plant.position = Vector3(28.0, 0.68, 115.0) + plant_offset
		plant.material_override = _material(Color("708458"))
		add_child(plant)
	_add_label("AthleticsFlowerbedSign", "操場花圃：8 m × 6 m", Vector3(28.0, 1.4, 112.7), Color("efe1c5"))
	var athletics_teacher: SchoolTeacher = TEACHER_SCENE.instantiate() as SchoolTeacher
	athletics_teacher.name = "SchoolNPC_TeacherWang"
	athletics_teacher.question_variant = 1
	athletics_teacher.position = Vector3(31.5, 0.0, 115.0)
	add_child(athletics_teacher)

func _build_hiding_spots() -> void:
	for index in range(3):
		var spot: Node = HIDING_SPOT_SCENE.instantiate()
		spot.name = "SchoolHidingSpot_%02d" % (index + 1)
		spot.set("spot_id", "school_hide_%02d" % (index + 1))
		spot.set("display_name", "學校儲物櫃")
		spot.position = [Vector3(39.0, 0.0, 94.0), Vector3(68.0, 0.0, 94.0), Vector3(23.0, 0.0, 101.0)][index]
		add_child(spot)
	var crawl_positions := [Vector3(25.0, 0.0, 78.0), Vector3(48.5, 0.0, 80.0)]
	for index in range(crawl_positions.size()):
		var shelter := HIDING_SPOT_SCENE.instantiate() as HidingSpot
		shelter.name = "SchoolCrawlShelter_%02d" % (index + 1)
		shelter.spot_id = "school_crawl_hide_%02d" % (index + 1)
		shelter.display_name = "校園低矮遮蔽設施"
		shelter.crawl_shelter = true
		shelter.monster_can_find_player = false
		shelter.position = crawl_positions[index]
		add_child(shelter)

func _build_safe_rooms() -> void:
	_build_safe_room("school_safe_library", "圖書室安全區", Vector3(25.0, 0.0, 101.0))
	_build_safe_room("school_safe_office", "教職員安全室", Vector3(68.5, 0.0, 101.0))

func _build_safe_room(room_id: String, label: String, center: Vector3) -> void:
	var area := Area3D.new()
	area.name = room_id
	area.set_script(SAFE_ROOM_SCRIPT)
	area.set("room_id", room_id)
	area.set("display_name", label)
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(5.0, 3.0, 5.0)
	collision.shape = box
	collision.position.y = 1.5
	area.add_child(collision)
	area.position = center
	add_child(area)
	_add_box("SchoolSafeRoomBack", center + Vector3(0, 1.4, -2.5), Vector3(5.0, 2.8, 0.18), Color("d6d0bf"), true)
	_add_box("SchoolSafeRoomSideL", center + Vector3(-2.5, 1.4, 0), Vector3(0.18, 2.8, 5.0), Color("cbc3b0"), true)
	_add_box("SchoolSafeRoomSideR", center + Vector3(2.5, 1.4, 0), Vector3(0.18, 2.8, 5.0), Color("cbc3b0"), true)
	var lamp := OmniLight3D.new()
	lamp.position = center + Vector3(0, 2.4, 0)
	lamp.light_color = Color("ffe0ad")
	lamp.light_energy = 1.1
	lamp.omni_range = 6.0
	add_child(lamp)
	var save_device: Node = SAVE_DEVICE_SCENE.instantiate()
	save_device.name = "SchoolSaveDevice_" + room_id
	save_device.position = center + Vector3(0, 0, 1.5)
	add_child(save_device)

func _build_map_region() -> void:
	var area := Area3D.new()
	area.name = "SchoolExplorationRegion"
	area.set_script(MAP_REGION_SCRIPT)
	area.set("region_id", "school")
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(57.0, 4.0, 78.0)
	collision.shape = box
	collision.position = Vector3(43.0, 1.0, 97.0)
	area.add_child(collision)
	add_child(area)

func _build_zone_trigger(negative: String, positive: String, at: Vector3, dimensions: Vector3, axis: Vector3) -> void:
	var area := Area3D.new()
	area.name = "ZoneTransition_%s_to_%s" % [negative, positive]
	area.set_script(ZONE_TRIGGER_SCRIPT)
	area.set("negative_zone_id", negative)
	area.set("positive_zone_id", positive)
	area.set("travel_axis", axis)
	area.position = at
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = dimensions
	collision.shape = box
	area.add_child(collision)
	add_child(area)

func _add_bench(at: Vector3) -> void:
	_add_box("BenchSeat", at + Vector3(0, 0.48, 0), Vector3(2.0, 0.12, 0.52), Color("79664f"), true)
	_add_box("BenchBack", at + Vector3(0, 0.88, 0.22), Vector3(2.0, 0.7, 0.12), Color("79664f"), true)
	for side in [-0.75, 0.75]:
		_add_box("BenchLeg", at + Vector3(side, 0.23, 0), Vector3(0.12, 0.46, 0.42), Color("4a5050"), true)

func _add_lamp(at: Vector3) -> void:
	var post := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.055
	cylinder.bottom_radius = 0.08
	cylinder.height = 4.2
	post.mesh = cylinder
	post.position = at + Vector3(0, 2.1, 0)
	post.material_override = _material(Color("343b3c"))
	add_child(post)
	var light := OmniLight3D.new()
	light.position = at + Vector3(0, 4.1, 0)
	light.light_color = Color("ffe0ae")
	light.light_energy = 0.6
	light.omni_range = 8.0
	add_child(light)

func _add_multimesh(node_name: String, mesh: Mesh, positions: Array[Vector3], scales: Array[Vector3], tint: Color) -> void:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = positions.size()
	for index in range(positions.size()):
		multimesh.set_instance_transform(index, Transform3D(Basis().scaled(scales[index]), positions[index]))
	var instance := MultiMeshInstance3D.new()
	instance.name = node_name
	instance.multimesh = multimesh
	instance.material_override = _material(tint)
	add_child(instance)

func _add_box(node_name: String, at: Vector3, size: Vector3, tint: Color, solid: bool, emissive := false) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var visual := MeshInstance3D.new()
	visual.name = node_name
	visual.mesh = mesh
	visual.material_override = _material(tint, emissive)
	if solid:
		var body := StaticBody3D.new()
		body.name = node_name + "Body"
		body.position = at
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		body.add_child(collision)
		visual.position = Vector3.ZERO
		body.add_child(visual)
		add_child(body)
	else:
		visual.position = at
		add_child(visual)

func _add_label(node_name: String, text_value: String, at: Vector3, tint: Color) -> void:
	var label := Label3D.new()
	label.name = node_name
	label.text = text_value
	label.position = at
	label.font_size = 22
	label.pixel_size = 0.009
	label.modulate = tint
	label.outline_size = 4
	add_child(label)

func _sphere_mesh(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	return mesh

func _cylinder_mesh(radius: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius * 1.2
	mesh.height = height
	return mesh

func _material(tint: Color, emissive := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.82
	if emissive:
		material.emission_enabled = true
		material.emission = tint
		material.emission_energy_multiplier = 0.3
	return material
