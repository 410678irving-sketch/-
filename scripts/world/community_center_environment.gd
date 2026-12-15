extends Node3D
class_name CommunityCenterEnvironment

const CLERK_SCENE := preload("res://scenes/interactables/community_clerk.tscn")
const HIDING_SPOT_SCENE := preload("res://scenes/interactables/hiding_spot.tscn")
const SAVE_DEVICE_SCENE := preload("res://scenes/interactables/save_device.tscn")
const SAFE_ROOM_SCRIPT := preload("res://scripts/safe_rooms/safe_room_area.gd")
const ZONE_TRIGGER_SCRIPT := preload("res://scripts/world/zone_transition_trigger.gd")
const MAP_REGION_SCRIPT := preload("res://scripts/map/region_reveal_area.gd")

@export var managed_zone := false

var central_gate_collision: CollisionShape3D
var central_gate_visual: MeshInstance3D
var bookshop_scanner_status: Label3D
var bookshop_scanner_light: OmniLight3D

func _ready() -> void:
	_build_street_and_boundaries()
	_build_activity_hall()
	_build_stationery_warehouse()
	_build_bookshop_fluorescents()
	_build_bookshop_entry()
	_build_interactables()
	_build_safe_rooms()
	_build_map_region()
	_build_transitions()
	var map_state := get_node_or_null("/root/WorldMap") as MapProgress
	if is_instance_valid(map_state):
		map_state.set_objective("書局：在文具貨架旁與周老師交談", Vector3(117.0, 0.0, 86.8))
		map_state.map_changed.connect(_update_central_gate)
		_update_central_gate()

func _build_street_and_boundaries() -> void:
	# Community center fills the next city block east of school; slabs overlap at
	# both transitions so streamed regions never leave a walkable seam.
	_add_box("CommunityGround", Vector3(104.0, -0.22, 88.0), Vector3(64.0, 0.44, 64.0), Color("807d70"), true)
	_add_box("CommunityMainRoad", Vector3(104.0, 0.014, 88.0), Vector3(8.0, 0.028, 64.0), Color("3b4445"), false)
	for side in [-1.0, 1.0]:
		_add_box("CommunitySidewalk", Vector3(104.0 + side * 6.3, 0.04, 88.0), Vector3(4.5, 0.08, 64.0), Color("aaa18e"), false)
	for z in range(62, 119, 5):
		_add_box("CommunityLaneDivider", Vector3(104.0, 0.04, float(z)), Vector3(0.14, 0.02, 2.0), Color("d0b78b"), false)
	for index in range(9):
		_add_box("CommunityCrosswalkStripe_%02d" % index, Vector3(101.0 + float(index) * 0.75, 0.052, 88.0), Vector3(0.48, 0.025, 2.8), Color("e2dfd1"), false)
	# Keep edge barriers continuous, with deliberate openings only at the school
	# road and the locked central shelter gate.
	_add_box("CommunityWestWallNorth", Vector3(72.0, 1.5, 70.0), Vector3(0.42, 3.0, 24.0), Color("515c58"), true)
	_add_box("CommunityWestWallSouth", Vector3(72.0, 1.5, 106.0), Vector3(0.42, 3.0, 28.0), Color("515c58"), true)
	_add_box("CommunityNorthWall", Vector3(104.0, 1.5, 56.0), Vector3(64.0, 3.0, 0.42), Color("515c58"), true)
	_add_box("CommunityEastWall", Vector3(136.0, 1.5, 88.0), Vector3(0.42, 3.0, 64.0), Color("515c58"), true)
	_add_box("CommunitySouthWallWest", Vector3(83.0, 1.5, 120.0), Vector3(22.0, 3.0, 0.42), Color("515c58"), true)
	_add_box("CommunitySouthWallEast", Vector3(125.0, 1.5, 120.0), Vector3(22.0, 3.0, 0.42), Color("515c58"), true)
	_add_box("CentralGatePostLeft", Vector3(91.0, 2.0, 119.5), Vector3(0.7, 4.0, 0.9), Color("586359"), true)
	_add_box("CentralGatePostRight", Vector3(117.0, 2.0, 119.5), Vector3(0.7, 4.0, 0.9), Color("586359"), true)
	central_gate_collision = CollisionShape3D.new()
	central_gate_collision.name = "CentralGateCollision"
	var gate_box := BoxShape3D.new()
	gate_box.size = Vector3(25.0, 3.8, 0.48)
	central_gate_collision.shape = gate_box
	central_gate_collision.position = Vector3(104.0, 1.9, 119.5)
	var gate_body := StaticBody3D.new()
	gate_body.name = "CentralShelterGate"
	gate_body.collision_layer = 1
	gate_body.add_child(central_gate_collision)
	central_gate_visual = MeshInstance3D.new()
	central_gate_visual.name = "CentralGateShutter"
	var gate_mesh := BoxMesh.new()
	gate_mesh.size = Vector3(25.0, 3.8, 0.32)
	central_gate_visual.mesh = gate_mesh
	central_gate_visual.position = Vector3(0.0, 1.9, 0.0)
	central_gate_visual.material_override = _material(Color("46514d"), 0.32, 0.76)
	gate_body.add_child(central_gate_visual)
	_add_label("CentralGateSign", "四區任務完成後開啟　／　中央避難所", Vector3(104.0, 4.35, 119.1), Color("eed9a8"))
	add_child(gate_body)
	for index in range(9):
		var x := 76.0 + float(index) * 7.0
		_build_street_lamp(Vector3(x, 0.0, 68.0 + float(index % 4) * 13.0))

func _build_activity_hall() -> void:
	# Three-sided exterior leaves a readable public entrance facing the road.
	_add_box("CommunityHallFoundation", Vector3(86.0, 0.16, 80.0), Vector3(18.0, 0.32, 13.0), Color("676b63"), false)
	_add_box("CommunityHallBack", Vector3(86.0, 3.2, 73.8), Vector3(18.0, 6.0, 0.4), Color("99907d"), true)
	_add_box("CommunityHallWest", Vector3(77.2, 3.2, 80.0), Vector3(0.4, 6.0, 12.0), Color("99907d"), true)
	_add_box("CommunityHallEast", Vector3(94.8, 3.2, 80.0), Vector3(0.4, 6.0, 12.0), Color("99907d"), true)
	_add_box("CommunityHallRoof", Vector3(86.0, 6.3, 80.0), Vector3(18.8, 0.35, 13.4), Color("465451"), false)
	_add_box("CommunityHallEntranceCanopy", Vector3(86.0, 3.4, 87.0), Vector3(10.0, 0.28, 3.0), Color("b6a16e"), false)
	_add_label("CommunityHallSign", "安和里民活動中心", Vector3(86.0, 5.25, 73.4), Color("f2e8d2"))
	for window_x in [80.0, 86.0, 92.0]:
		_add_box("CommunityHallWindowFrame", Vector3(window_x, 3.2, 73.57), Vector3(3.5, 2.5, 0.12), Color("48524f"), false)
		_add_box("CommunityHallWindowGlass", Vector3(window_x, 3.2, 73.48), Vector3(3.0, 2.0, 0.08), Color("7d9897"), false, true)
	_add_box("CommunityPlaza", Vector3(87.0, 0.03, 93.0), Vector3(18.0, 0.06, 9.0), Color("b5aa91"), false)
	_add_box("CommunityNoticeBoard", Vector3(86.0, 1.45, 91.2), Vector3(4.8, 1.7, 0.18), Color("625a49"), true)
	_add_label("CommunityNoticeText", "課後共學　｜　文具交換角", Vector3(86.0, 2.05, 91.08), Color("f1e7d2"))

func _build_stationery_warehouse() -> void:
	_add_box("StationeryWarehouseFloor", Vector3(123.0, -0.175, 93.0), Vector3(22.4, 0.40, 18.4), Color("a0947d"), true)
	_add_box("StationeryWarehouseBack", Vector3(123.0, 2.5, 102.0), Vector3(22.0, 4.8, 0.35), Color("8d8576"), true)
	_add_box("StationeryWarehouseLeft", Vector3(112.0, 2.5, 93.0), Vector3(0.35, 4.8, 18.0), Color("8d8576"), true)
	_add_box("StationeryWarehouseRight", Vector3(134.0, 2.5, 93.0), Vector3(0.35, 4.8, 18.0), Color("8d8576"), true)
	_add_box("StationeryWarehouseRoof", Vector3(123.0, 4.95, 93.0), Vector3(22.4, 0.3, 18.4), Color("58615d"), false)
	_add_box("StationeryWarehouseSign", Vector3(123.0, 4.42, 83.72), Vector3(8.0, 0.72, 0.18), Color("374d47"), false)
	_add_label("StationeryWarehouseLabel", "松禾書局　文具・書刊", Vector3(123.0, 4.38, 83.6), Color("f1e8d3"))
	for shelf_z in [88.0, 93.0, 98.0]:
		_add_box("WarehouseShelf", Vector3(126.2, 1.0, shelf_z), Vector3(8.2, 0.16, 0.55), Color("565a54"), true)
	for shelf_z in [89.0, 95.0]:
		_add_box("WarehouseShelfLeft", Vector3(118.2, 1.0, shelf_z), Vector3(6.5, 0.16, 0.55), Color("565a54"), true)
		for product_index in range(4):
			var carton_x := 115.5 + float(product_index) * 1.65
			var carton_color: Color = [Color("718b82"), Color("c8ad72"), Color("9d7661"), Color("718196")][product_index]
			_add_box("PencilRefillBox", Vector3(carton_x, 1.43, shelf_z), Vector3(0.92, 0.68, 0.42), carton_color, false)
			_add_box("PencilRefillPackLabel", Vector3(carton_x, 1.44, shelf_z - 0.219), Vector3(0.62, 0.27, 0.018), Color("e4ddc8"), false)
			_add_box("PencilRefillPackStripe", Vector3(carton_x, 1.44, shelf_z - 0.235), Vector3(0.48, 0.055, 0.012), Color("4b695f"), false)
	_add_label("PencilRefillAisleLabel", "筆芯補充包", Vector3(118.2, 2.08, 88.58), Color("f1e8d3"))
	_add_label("PencilRefillSecondLabel", "自動鉛筆芯", Vector3(118.2, 2.08, 94.58), Color("f1e8d3"))
	_build_bookshop_products()
	# Put the paper-weight question beside the actual paper stacks and tabletop scale.
	_add_box("PaperWeightScaleBase", Vector3(120.0, 1.3, 88.15), Vector3(0.72, 0.12, 0.5), Color("3e4948"), false)
	_add_box("PaperWeightScalePlatform", Vector3(120.0, 1.39, 88.15), Vector3(0.58, 0.05, 0.42), Color("b5a16e"), false)
	_add_box("PaperWeightScaleDisplay", Vector3(120.0, 1.53, 88.15), Vector3(0.43, 0.18, 0.11), Color("4e7e70"), false, true)
	_add_label("PaperWeightScaleReadout", "10 lb", Vector3(120.0, 1.56, 88.05), Color("d7f2cb"))
	for sheet_layer in range(5):
		_add_box("MeasuredPaperStack", Vector3(120.0, 1.26 + float(sheet_layer) * 0.035, 88.72), Vector3(0.72, 0.035, 0.52), Color("e7dfca" if sheet_layer % 2 == 0 else "cfc7b4"), false)
	_add_box("PaperWeightInfoCard", Vector3(121.1, 1.38, 88.68), Vector3(0.42, 0.32, 0.035), Color("e5dcc7"), false)
	_add_label("PaperWeightInfoText", "250 張\n10 磅", Vector3(121.1, 1.43, 88.64), Color("45433b"))
	var clerk := CLERK_SCENE.instantiate()
	clerk.name = "CommunityCenterClerk"
	clerk.position = Vector3(117.0, 0.0, 86.8)
	add_child(clerk)
	_add_box("ClerkCounter", Vector3(117.0, 0.6, 85.8), Vector3(3.2, 1.2, 0.9), Color("89795e"), false)
	_add_label("PencilRefillQuestionSign", "筆芯補貨｜48 支／6 筒", Vector3(124.0, 2.2, 96.0), Color("f0e5ce"))
	var refill_clerk: CommunityCenterClerk = CLERK_SCENE.instantiate() as CommunityCenterClerk
	refill_clerk.name = "CommunityCenterClerk_Refills"
	refill_clerk.question_variant = 1
	refill_clerk.position = Vector3(123.0, 0.0, 96.0)
	add_child(refill_clerk)

func _build_bookshop_products() -> void:
	_build_pen_display()
	_build_scissor_display()
	_build_glue_display()
	_build_poster_paper_display()
	_build_globe_display()
	_build_magazine_display()

func _build_pen_display() -> void:
	var display := Node3D.new()
	display.name = "BallpointPenDisplay"
	display.position = Vector3(123.3, 1.08, 88.0)
	add_child(display)
	_bookshop_display_box(display, "PenTray", Vector3(2.2, 0.06, 0.48), Vector3(0.0, 0.04, 0.0), Color("3f4d49"))
	var pen_colors: Array[Color] = [Color("28528b"), Color("a63e3e"), Color("28302f"), Color("64836c"), Color("7b648a")]
	for index in range(10):
		var x := -0.88 + float(index) * 0.19
		var pen_color: Color = pen_colors[index % pen_colors.size()]
		_bookshop_display_cylinder(display, "BallpointPen_%02d" % index, 0.025, 0.58, Vector3(x, 0.36, 0.0), pen_color)
		_bookshop_display_cylinder(display, "BallpointPenCap_%02d" % index, 0.032, 0.12, Vector3(x, 0.67, 0.0), Color("d9d3c2") if index % 2 == 0 else pen_color)
		_bookshop_display_box(display, "BallpointPenClip_%02d" % index, Vector3(0.014, 0.12, 0.035), Vector3(x + 0.026, 0.60, -0.005), Color("d6c9a5"))
	_add_label("BallpointPenShelfLabel", "原子筆｜0.5 mm", Vector3(123.4, 2.18, 87.56), Color("f2e8d3"))

func _build_scissor_display() -> void:
	var display := Node3D.new()
	display.name = "ScissorDisplay"
	display.position = Vector3(126.4, 1.08, 88.0)
	add_child(display)
	_bookshop_display_box(display, "ScissorCard", Vector3(1.4, 0.055, 0.48), Vector3.ZERO, Color("a78e66"))
	for index in range(3):
		var x := -0.42 + float(index) * 0.42
		var scissors := Node3D.new()
		scissors.name = "MetalScissors_%02d" % index
		scissors.position = Vector3(x, 0.05, 0.0)
		display.add_child(scissors)
		var handle_material := _material(Color("536b76") if index % 2 == 0 else Color("8a5f55"), 0.1, 0.52)
		for side in [-1.0, 1.0]:
			var loop_mesh := TorusMesh.new()
			loop_mesh.inner_radius = 0.045
			loop_mesh.outer_radius = 0.085
			loop_mesh.rings = 12
			loop_mesh.ring_segments = 8
			var loop := MeshInstance3D.new()
			loop.name = "ScissorHandleLoop"
			loop.mesh = loop_mesh
			loop.position = Vector3(side * 0.075, 0.12, 0.0)
			loop.rotation_degrees.x = 90.0
			loop.material_override = handle_material
			scissors.add_child(loop)
		_bookshop_display_box(scissors, "ScissorBladeLeft", Vector3(0.045, 0.62, 0.025), Vector3(-0.06, 0.52, 0.0), Color("b9c1bd"), Vector3(0.0, 0.0, -7.0))
		_bookshop_display_box(scissors, "ScissorBladeRight", Vector3(0.045, 0.62, 0.025), Vector3(0.06, 0.52, 0.0), Color("8e9997"), Vector3(0.0, 0.0, 7.0))
		_bookshop_display_sphere(scissors, "ScissorPivot", Vector3(0.0, 0.42, -0.025), Vector3(0.07, 0.07, 0.035), Color("d3b976"))
	_add_label("ScissorShelfLabel", "剪刀｜安全圓頭", Vector3(126.4, 2.18, 87.56), Color("f2e8d3"))

func _build_glue_display() -> void:
	var display := Node3D.new()
	display.name = "GlueDisplay"
	display.position = Vector3(129.1, 1.08, 88.0)
	add_child(display)
	_bookshop_display_box(display, "GlueTray", Vector3(1.8, 0.06, 0.48), Vector3.ZERO, Color("3f4d49"))
	for index in range(3):
		var x := -0.54 + float(index) * 0.54
		var bottle := Node3D.new()
		bottle.name = "WhiteGlueBottle_%02d" % index
		bottle.position = Vector3(x, 0.04, 0.0)
		display.add_child(bottle)
		_bookshop_display_cylinder(bottle, "GlueBottleBody", 0.105, 0.38, Vector3(0.0, 0.22, 0.0), Color("e8e4d7"))
		_bookshop_display_box(bottle, "GlueBottleLabel", Vector3(0.16, 0.12, 0.025), Vector3(0.0, 0.22, -0.098), Color("789285"))
		_bookshop_display_cylinder(bottle, "GlueBottleNeck", 0.065, 0.09, Vector3(0.0, 0.44, 0.0), Color("ded9c7"))
		_bookshop_display_cylinder(bottle, "GlueBottleCap", 0.075, 0.12, Vector3(0.0, 0.54, 0.0), Color("c78c4c"))
	_add_label("GlueShelfLabel", "膠水｜白膠・口紅膠", Vector3(129.1, 2.18, 87.56), Color("f2e8d3"))

func _build_poster_paper_display() -> void:
	var display := Node3D.new()
	display.name = "PosterPaperDisplay"
	display.position = Vector3(124.1, 1.08, 93.0)
	add_child(display)
	_bookshop_display_box(display, "PosterPaperRackBase", Vector3(2.9, 0.06, 0.5), Vector3(0.0, 0.03, 0.0), Color("56594f"))
	var roll_colors: Array[Color] = [Color("e8dec7"), Color("d5d9d0"), Color("dfc8a8")]
	for index in range(3):
		var x := -0.78 + float(index) * 0.66
		_bookshop_display_cylinder(display, "PosterPaperRoll_%02d" % index, 0.13, 0.86, Vector3(x, 0.17, 0.0), roll_colors[index], Vector3(0.0, 0.0, 90.0))
		_bookshop_display_cylinder(display, "PosterPaperRollCore_%02d" % index, 0.045, 0.88, Vector3(x, 0.17, 0.0), Color("b5a27c"), Vector3(0.0, 0.0, 90.0))
	for layer in range(4):
		_bookshop_display_box(display, "LargePosterSheet_%02d" % layer, Vector3(0.58, 0.025, 0.68), Vector3(0.98, 0.075 + float(layer) * 0.028, 0.0), Color("eee7d5") if layer % 2 == 0 else Color("d9d0bd"), Vector3(0.0, float(layer) * 1.5, 0.0))
	_add_label("PosterPaperShelfLabel", "海報紙・美術紙", Vector3(124.1, 2.18, 92.56), Color("f2e8d3"))

func _build_globe_display() -> void:
	var display := Node3D.new()
	display.name = "GlobeDisplay"
	display.position = Vector3(127.9, 1.08, 93.0)
	add_child(display)
	_bookshop_display_cylinder(display, "GlobePedestal", 0.28, 0.12, Vector3(0.0, 0.08, 0.0), Color("5c5041"))
	_bookshop_display_cylinder(display, "GlobeStem", 0.045, 0.48, Vector3(0.0, 0.36, 0.0), Color("b49a64"), Vector3(0.0, 0.0, -16.0))
	_bookshop_display_sphere(display, "GlobeOcean", Vector3(0.0, 0.84, 0.0), Vector3(0.74, 0.74, 0.74), Color("527b88"))
	for index in range(7):
		var x := -0.23 + float(index % 4) * 0.13
		var y := 0.73 + float(index / 4) * 0.20
		_bookshop_display_sphere(display, "GlobeLand_%02d" % index, Vector3(x, y, -0.31), Vector3(0.14, 0.08, 0.035), Color("a7ad79") if index % 2 == 0 else Color("c5b77c"))
	var meridian_mesh := TorusMesh.new()
	meridian_mesh.inner_radius = 0.39
	meridian_mesh.outer_radius = 0.415
	meridian_mesh.rings = 24
	meridian_mesh.ring_segments = 8
	var meridian := MeshInstance3D.new()
	meridian.name = "GlobeMeridianRing"
	meridian.mesh = meridian_mesh
	meridian.position = Vector3(0.0, 0.84, 0.0)
	meridian.rotation_degrees = Vector3(90.0, 0.0, -16.0)
	meridian.material_override = _material(Color("c2a66b"), 0.72, 0.34)
	display.add_child(meridian)
	_add_label("GlobeShelfLabel", "地球儀", Vector3(127.9, 2.5, 92.56), Color("f2e8d3"))

func _build_magazine_display() -> void:
	var display := Node3D.new()
	display.name = "MagazineDisplay"
	display.position = Vector3(126.4, 1.08, 98.0)
	add_child(display)
	_bookshop_display_box(display, "MagazineRackBase", Vector3(6.8, 0.07, 0.5), Vector3(0.0, 0.035, 0.0), Color("4c514c"))
	var cover_colors: Array[Color] = [Color("557a72"), Color("b3664f"), Color("6b7793"), Color("c3a45f"), Color("8c6950")]
	var cover_titles: Array[String] = ["自然觀察", "城市生活", "旅人誌", "美術手帖", "少年科學"]
	for index in range(5):
		var x := -2.65 + float(index) * 1.3
		var magazine := Node3D.new()
		magazine.name = "Magazine_%02d" % index
		magazine.position = Vector3(x, 0.08, -0.03)
		magazine.rotation_degrees.y = -8.0 if index % 2 == 0 else 7.0
		display.add_child(magazine)
		_bookshop_display_box(magazine, "MagazinePages", Vector3(0.82, 0.66, 0.10), Vector3(0.0, 0.36, 0.0), Color("e7e0d1"))
		_bookshop_display_box(magazine, "MagazineCover", Vector3(0.83, 0.67, 0.035), Vector3(0.0, 0.37, -0.068), cover_colors[index])
		_bookshop_display_box(magazine, "MagazineTopMasthead", Vector3(0.69, 0.09, 0.018), Vector3(0.0, 0.63, -0.094), Color("eee7d6"))
		_bookshop_display_box(magazine, "MagazineCoverPhoto", Vector3(0.46, 0.24, 0.018), Vector3(0.0, 0.39, -0.095), Color("9caa8c") if index % 2 == 0 else Color("c38d62"))
		var title := Label3D.new()
		title.text = cover_titles[index]
		title.position = Vector3(0.0, 0.18, -0.102)
		title.font_size = 13
		title.pixel_size = 0.003
		title.modulate = Color("f7f0df")
		title.outline_size = 2
		magazine.add_child(title)
	_add_label("MagazineSectionLabel", "雜誌區｜生活・科普・美術", Vector3(126.4, 2.18, 97.56), Color("f2e8d3"))

func _bookshop_display_box(parent: Node3D, node_name: String, dimensions: Vector3, at: Vector3, tint: Color, rotation_degrees := Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var visual := MeshInstance3D.new()
	visual.name = node_name
	visual.mesh = mesh
	visual.position = at
	visual.rotation_degrees = rotation_degrees
	visual.material_override = _material(tint, 0.0, 0.72)
	parent.add_child(visual)
	return visual

func _bookshop_display_cylinder(parent: Node3D, node_name: String, radius: float, height: float, at: Vector3, tint: Color, rotation_degrees := Vector3.ZERO) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	var visual := MeshInstance3D.new()
	visual.name = node_name
	visual.mesh = mesh
	visual.position = at
	visual.rotation_degrees = rotation_degrees
	visual.material_override = _material(tint, 0.1, 0.52)
	parent.add_child(visual)
	return visual

func _bookshop_display_sphere(parent: Node3D, node_name: String, at: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 16
	mesh.rings = 10
	var visual := MeshInstance3D.new()
	visual.name = node_name
	visual.mesh = mesh
	visual.position = at
	visual.scale = size
	visual.material_override = _material(tint, 0.0, 0.48)
	parent.add_child(visual)
	return visual

func _build_bookshop_entry() -> void:
	# A visible two-panel entrance uses the same slow, clear sliding motion as the supermarket.
	_add_box("BookshopFrontLeft", Vector3(116.325, 2.4, 84.02), Vector3(8.65, 4.8, 0.28), Color("988f7d"), true)
	_add_box("BookshopFrontRight", Vector3(129.675, 2.4, 84.02), Vector3(8.65, 4.8, 0.28), Color("988f7d"), true)
	_add_box("BookshopFrontWindowLeft", Vector3(119.0, 2.55, 83.84), Vector3(3.0, 2.9, 0.06), Color(0.63, 0.77, 0.76, 0.28), false)
	_add_box("BookshopFrontWindowRight", Vector3(127.0, 2.55, 83.84), Vector3(3.0, 2.9, 0.06), Color(0.63, 0.77, 0.76, 0.28), false)
	_add_box("BookshopDoorHeader", Vector3(123.0, 4.84, 84.02), Vector3(4.9, 0.28, 0.34), Color("59655f"), false)
	_add_box("BookshopDoorJambLeft", Vector3(120.65, 2.35, 84.02), Vector3(0.16, 4.7, 0.34), Color("59655f"), false)
	_add_box("BookshopDoorJambRight", Vector3(125.35, 2.35, 84.02), Vector3(0.16, 4.7, 0.34), Color("59655f"), false)
	var automatic_door := Node3D.new()
	automatic_door.name = "BookshopAutomaticEntranceDoor"
	automatic_door.set_script(load("res://scripts/world/automatic_sliding_door.gd"))
	automatic_door.set("transition_group", "bookshop_entrance_door")
	automatic_door.position = Vector3(123.0, 0.0, 84.02)
	add_child(automatic_door)
	_add_label("BookshopEntrySign", "自動門　｜　松禾書局", Vector3(123.0, 5.32, 83.72), Color("f3e6ca"))
	_build_bookshop_security_gate()

func _build_bookshop_security_gate() -> void:
	for side in [-1.0, 1.0]:
		var x: float = 123.0 + float(side) * 1.72
		_add_box("BookshopSensorPillar", Vector3(x, 0.88, 87.0), Vector3(0.24, 1.76, 0.32), Color("68736d"), false)
		_add_box("BookshopSensorFace", Vector3(x, 1.28, 86.82), Vector3(0.16, 0.48, 0.045), Color("394844"), false)
		_add_box("BookshopSensorBrand", Vector3(x, 1.48, 86.78), Vector3(0.11, 0.06, 0.025), Color("d1b56e"), false, true)
	_add_box("BookshopSensorArch", Vector3(123.0, 1.82, 87.0), Vector3(3.5, 0.14, 0.32), Color("69746d"), false)
	bookshop_scanner_status = Label3D.new()
	bookshop_scanner_status.name = "BookshopScannerStatus"
	bookshop_scanner_status.text = "購物感應器｜待命"
	bookshop_scanner_status.position = Vector3(123.0, 2.18, 86.76)
	bookshop_scanner_status.font_size = 19
	bookshop_scanner_status.pixel_size = 0.006
	bookshop_scanner_status.modulate = Color("d9e4d5")
	bookshop_scanner_status.outline_size = 4
	add_child(bookshop_scanner_status)
	bookshop_scanner_light = OmniLight3D.new()
	bookshop_scanner_light.name = "BookshopScannerStatusLight"
	bookshop_scanner_light.position = Vector3(123.0, 2.12, 87.0)
	bookshop_scanner_light.light_color = Color("81bd8a")
	bookshop_scanner_light.light_energy = 0.25
	bookshop_scanner_light.omni_range = 2.0
	add_child(bookshop_scanner_light)
	var sensor := Area3D.new()
	sensor.name = "BookshopUnpaidGoodsScanner"
	sensor.collision_layer = 0
	sensor.collision_mask = 2
	var sensor_shape := CollisionShape3D.new()
	var bounds := BoxShape3D.new()
	bounds.size = Vector3(3.8, 2.8, 1.25)
	sensor_shape.shape = bounds
	sensor_shape.position = Vector3(0.0, 1.2, 0.0)
	sensor.add_child(sensor_shape)
	sensor.position = Vector3(123.0, 0.0, 87.0)
	sensor.body_entered.connect(_on_bookshop_scanner_body_entered)
	sensor.body_exited.connect(_on_bookshop_scanner_body_exited)
	add_child(sensor)

func _on_bookshop_scanner_body_entered(body: Node3D) -> void:
	if not body is CharacterBody3D or not is_instance_valid(bookshop_scanner_status) or not is_instance_valid(bookshop_scanner_light):
		return
	var inventory := body.get("inventory") as PlayerInventory
	var has_unpaid_goods := false
	if is_instance_valid(inventory):
		for item_id in inventory.item_counts.keys():
			var id := String(item_id)
			if id.begins_with("bookshop_") or id.begins_with("stationery_"):
				has_unpaid_goods = true
				break
	bookshop_scanner_status.text = "商品未結帳！請到櫃台" if has_unpaid_goods else "掃描完成｜無未結帳商品"
	bookshop_scanner_status.modulate = Color("f2aaa0") if has_unpaid_goods else Color("cce3cb")
	bookshop_scanner_light.light_color = Color("d9504d") if has_unpaid_goods else Color("81bd8a")
	bookshop_scanner_light.light_energy = 1.2 if has_unpaid_goods else 0.7

func _on_bookshop_scanner_body_exited(body: Node3D) -> void:
	if not body is CharacterBody3D or not is_instance_valid(bookshop_scanner_status) or not is_instance_valid(bookshop_scanner_light):
		return
	bookshop_scanner_status.text = "購物感應器｜待命"
	bookshop_scanner_status.modulate = Color("d9e4d5")
	bookshop_scanner_light.light_color = Color("81bd8a")
	bookshop_scanner_light.light_energy = 0.25

func _build_interactables() -> void:
	var hiding_positions := [Vector3(98.0, 0.0, 69.0), Vector3(111.0, 0.0, 67.0), Vector3(128.0, 0.0, 68.0), Vector3(97.0, 0.0, 107.0), Vector3(113.0, 0.0, 108.0), Vector3(129.0, 0.0, 107.0), Vector3(77.0, 0.0, 100.0), Vector3(132.0, 0.0, 82.0)]
	for index in range(hiding_positions.size()):
		var spot: Node = HIDING_SPOT_SCENE.instantiate()
		spot.name = "CommunityHidingSpot_%02d" % (index + 1)
		spot.set("spot_id", "community_hide_%02d" % (index + 1))
		spot.set("display_name", "活動中心遮蔽設施" if index == 0 else "活動中心儲物櫃")
		if index == 0:
			spot.set("crawl_shelter", true)
			spot.set("monster_can_find_player", false)
		spot.position = hiding_positions[index]
		add_child(spot)

func _build_safe_rooms() -> void:
	_build_safe_room("community_safe_hall", "活動中心休息室", Vector3(79.0, 0.0, 82.0), -1.0)
	_build_safe_room("community_safe_warehouse", "倉庫值班室", Vector3(129.0, 0.0, 96.0), 1.0)

func _build_safe_room(room_id: String, label_text: String, center: Vector3, side: float) -> void:
	var room := Area3D.new()
	room.name = room_id
	room.set_script(SAFE_ROOM_SCRIPT)
	room.set("room_id", room_id)
	room.set("display_name", label_text)
	var sensor := CollisionShape3D.new()
	var sensor_shape := BoxShape3D.new()
	sensor_shape.size = Vector3(4.6, 3.0, 4.6)
	sensor.shape = sensor_shape
	sensor.position.y = 1.5
	room.add_child(sensor)
	room.position = center
	add_child(room)
	_add_box("SafeRoomBackWall", center + Vector3(side * 2.35, 1.4, 0.0), Vector3(0.18, 2.8, 4.6), Color("d2c5a9"), true)
	for z_side in [-1.0, 1.0]:
		_add_box("SafeRoomSideWall", center + Vector3(-side * 0.05, 1.4, z_side * 2.25), Vector3(4.6, 2.8, 0.18), Color("c7bba5"), true)
	_add_box("SafeRoomWarmMat", center + Vector3(-side * 0.1, 0.035, 0.0), Vector3(4.4, 0.07, 4.3), Color("84907b"), false)
	var light := OmniLight3D.new()
	light.name = "SafeRoomWarmLight"
	light.position = center + Vector3(-side * 0.2, 2.5, 0.0)
	light.light_color = Color("ffd5a0")
	light.light_energy = 1.1
	light.omni_range = 6.0
	add_child(light)
	var device: Node = SAVE_DEVICE_SCENE.instantiate()
	device.name = "SaveDevice_" + room_id
	device.position = center + Vector3(-side * 0.8, 0.0, 0.0)
	add_child(device)

func _build_map_region() -> void:
	var region := Area3D.new()
	region.name = "CommunityCenterExplorationRegion"
	region.set_script(MAP_REGION_SCRIPT)
	region.set("region_id", "community_center")
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(62.0, 4.0, 62.0)
	shape_node.shape = shape
	shape_node.position = Vector3(104.0, 1.0, 88.0)
	region.add_child(shape_node)
	add_child(region)

func _build_transitions() -> void:
	_add_transition("school", "community_center", Vector3(73.5, 0.0, 88.0), Vector3(1.5, 3.2, 11.0), Vector3.RIGHT)
	_add_transition("community_center", "central_shelter", Vector3(104.0, 0.0, 120.4), Vector3(12.0, 3.2, 1.5), Vector3.BACK)

func _add_transition(negative: String, positive: String, at: Vector3, dimensions: Vector3, axis: Vector3) -> void:
	var trigger := Area3D.new()
	trigger.name = "ZoneTransition_%s_to_%s" % [negative, positive]
	trigger.set_script(ZONE_TRIGGER_SCRIPT)
	trigger.set("negative_zone_id", negative)
	trigger.set("positive_zone_id", positive)
	trigger.set("travel_axis", axis.normalized())
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	shape_node.shape = shape
	trigger.add_child(shape_node)
	trigger.position = at
	add_child(trigger)

func _update_central_gate() -> void:
	if not is_inside_tree() or not is_instance_valid(central_gate_collision):
		return
	var map_state := get_node_or_null("/root/WorldMap") as MapProgress
	var open := is_instance_valid(map_state) and map_state.is_central_shelter_unlocked()
	central_gate_collision.disabled = open
	if is_instance_valid(central_gate_visual):
		central_gate_visual.visible = not open

func _build_street_lamp(at: Vector3) -> void:
	_add_cylinder("StreetLampPost", at + Vector3(0.0, 2.15, 0.0), 0.07, 4.3, Color("333d3c"), true)
	_add_box("StreetLampArm", at + Vector3(0.38, 4.15, 0.0), Vector3(0.75, 0.08, 0.08), Color("333d3c"), false)
	_add_box("StreetLampHead", at + Vector3(0.7, 4.0, 0.0), Vector3(0.38, 0.11, 0.3), Color("e4ca91"), false, true)
	var light := OmniLight3D.new()
	light.position = at + Vector3(0.7, 3.9, 0.0)
	light.light_color = Color("ffd59c")
	light.light_energy = 0.38
	light.omni_range = 6.0
	add_child(light)

func _add_box(node_name: String, location: Vector3, dimensions: Vector3, tint: Color, solid: bool, emissive := false) -> void:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var visual := MeshInstance3D.new()
	visual.name = node_name
	visual.mesh = mesh
	visual.material_override = _material(tint, 0.0, 0.76, emissive)
	if solid:
		var body := StaticBody3D.new()
		body.name = node_name + "Body"
		body.position = location
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = dimensions
		shape_node.shape = shape
		body.add_child(shape_node)
		visual.position = Vector3.ZERO
		body.add_child(visual)
		add_child(body)
	else:
		visual.position = location
		add_child(visual)

func _add_cylinder(node_name: String, location: Vector3, radius: float, height: float, tint: Color, solid: bool) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	var visual := MeshInstance3D.new()
	visual.name = node_name
	visual.mesh = mesh
	visual.material_override = _material(tint, 0.3, 0.55)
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
		body.add_child(visual)
		add_child(body)
	else:
		visual.position = location
		add_child(visual)

func _add_label(node_name: String, text: String, location: Vector3, tint: Color) -> void:
	var label := Label3D.new()
	label.name = node_name
	label.text = text
	label.position = location
	label.font_size = 24
	label.pixel_size = 0.009
	label.modulate = tint
	label.outline_size = 4
	add_child(label)

func _material(tint: Color, metallic: float, roughness: float, emissive := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.metallic = metallic
	material.roughness = roughness
	if emissive:
		material.emission_enabled = true
		material.emission = tint
		material.emission_energy_multiplier = 0.35
	return material

func _build_bookshop_fluorescents() -> void:
	for x in [117.0, 123.0, 129.0]:
		for z in [89.0, 97.0]:
			_add_box("BookshopFluorescentHousing", Vector3(x, 4.72, z), Vector3(0.48, 0.14, 2.7), Color("b9c0b9"), false)
			for side in [-0.12, 0.12]:
				_add_box("BookshopFluorescentTube", Vector3(x + side, 4.63, z), Vector3(0.09, 0.06, 2.45), Color("e0e9df"), false, true)
			var light := OmniLight3D.new()
			light.name = "BookshopCeilingLight"
			light.position = Vector3(x, 4.48, z)
			light.light_color = Color("e2eee5")
			light.light_energy = 0.85
			light.omni_range = 7.0
			add_child(light)
