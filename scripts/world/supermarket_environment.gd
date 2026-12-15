extends Node3D

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const TEST_MONSTER_SCENE := preload("res://scenes/monsters/three_bean_monster.tscn")
const PICKUP_SCENE := preload("res://scenes/items/inventory_pickup.tscn")
const LOCKED_DOOR_SCENE := preload("res://scenes/interactables/locked_door.tscn")
const HIDING_SPOT_SCENE := preload("res://scenes/interactables/hiding_spot.tscn")
const SAVE_DEVICE_SCENE := preload("res://scenes/interactables/save_device.tscn")
const SUPERMARKET_EMPLOYEE_SCENE := preload("res://scenes/interactables/supermarket_employee.tscn")
const CITY_NPC_SCENE := preload("res://scenes/interactables/city_street_npc.tscn")
const STREET_ANIMAL_SCRIPT := preload("res://scripts/world/street_animal.gd")
const NATURAL_TREE_BUILDER := preload("res://scripts/world/natural_tree_builder.gd")
const MAP_REGION_SCRIPT := preload("res://scripts/map/region_reveal_area.gd")
const SAFE_ROOM_SCRIPT := preload("res://scripts/safe_rooms/safe_room_area.gd")
const ZONE_TRIGGER_SCRIPT := preload("res://scripts/world/zone_transition_trigger.gd")
const ROOM_SIZE := Vector2(40.0, 28.0)
const AISLE_X := [-8.0, -4.0, 0.0, 4.0, 8.0]
const AISLE_NAMES := ["常溫食品", "飲品與穀物", "家庭日用品", "冷藏食品", "烘焙與零食"]
const TUTORIAL_COUNTER_Z := 6.8
const PRODUCT_COLORS := [
	Color("b74e3d"), Color("d5a34b"), Color("6d8e62"),
	Color("e6dfcf"), Color("65819b"), Color("bb7752"), Color("87933f")
]

var material_cache: Dictionary = {}
var box_mesh_cache: Dictionary = {}
var box_shape_cache: Dictionary = {}
var static_box_batches: Dictionary = {}
var product_batch_transforms: Array[Transform3D] = []
var product_batch_colors: Array[Color] = []
var bottle_cap_batch_transforms: Array[Transform3D] = []
var city_route_npcs: Array[Node] = []
var city_route_index := 0
@export var tutorial_mode := false
@export var managed_zone := false
@export var city_street_only := false

func _ready() -> void:
	if city_street_only:
		_build_city_street()
		_build_residential_entry_preview()
		_build_city_npcs()
		_build_supermarket_exterior()
		_build_zone_transition_trigger("supermarket", "outdoor", Vector3(0.0, 0.0, 13.6), Vector3(6.0, 3.0, 1.6), Vector3(0.0, 0.0, 1.0), 2.0)
		_build_zone_transition_trigger("outdoor", "residential", Vector3(0.0, 0.0, 78.0), Vector3(12.0, 3.0, 1.5), Vector3(0.0, 0.0, 1.0))
		get_node("/root/WorldMap").call("set_objective", "社區街道：與林阿姨交談", Vector3(9.0, 0.0, 26.0))
		_flush_static_box_batches()
		return
	if not managed_zone:
		_build_environment()
	_build_store_shell()
	if managed_zone and not tutorial_mode:
		_build_store_exit_preview()
	if not tutorial_mode and not managed_zone:
		_build_city_street()
	_build_aisles()
	_flush_shelf_product_batches()
	_build_checkout()
	if tutorial_mode:
		_build_tutorial_counter_crawl()
	_build_produce()
	_build_shopping_cart()
	_build_staff_corridor_and_cold_storage()
	_build_lighting()
	_build_signage()
	_build_interactables()
	_build_safe_rooms()
	_build_hiding_spots()
	_build_map_region()
	_flush_static_box_batches()
	if managed_zone:
		_build_zone_transition_trigger("supermarket", "outdoor", Vector3(0.0, 0.0, 13.6), Vector3(6.0, 3.0, 1.6), Vector3(0.0, 0.0, 1.0), 2.0)
	get_node("/root/WorldMap").call("set_objective", "員工通道", Vector3(-14.35, 0.0, 0.65))
	if not managed_zone:
		var player := PLAYER_SCENE.instantiate() as CharacterBody3D
		player.name = "Player"
		player.position = Vector3(0.0, 0.05, 11.0)
		if not tutorial_mode:
			player.rotation.y = PI
		add_child(player)
	if tutorial_mode:
		_build_test_monster()
	elif managed_zone:
		var map_state := get_node("/root/WorldMap") as MapProgress
		if map_state.completed_regions.has("supermarket"):
			map_state.set_objective("離開超市，前往住宅區", Vector3(0.0, 0.0, 15.6))
		else:
			map_state.set_objective("與貨架旁的超市員工交談，完成本區兩道生活問題", Vector3(-6.0, 0.0, -1.0))
	else:
		get_node("/root/WorldMap").call("set_objective", "社區街道：與林阿姨交談", Vector3(9.0, 0.0, 26.0))

func _build_zone_transition_trigger(negative_zone_id: String, positive_zone_id: String, location: Vector3, dimensions: Vector3, travel_axis: Vector3, activation_delay := 0.0) -> void:
	var trigger := Area3D.new()
	trigger.name = "ZoneTransition_%s_to_%s" % [negative_zone_id, positive_zone_id]
	trigger.set_script(ZONE_TRIGGER_SCRIPT)
	trigger.set("negative_zone_id", negative_zone_id)
	trigger.set("positive_zone_id", positive_zone_id)
	trigger.set("travel_axis", travel_axis.normalized())
	trigger.set("activation_delay", activation_delay)
	trigger.position = location
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	shape_node.shape = shape
	trigger.add_child(shape_node)
	add_child(trigger)

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("172124")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("8299a0")
	environment.ambient_light_energy = 0.38
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = environment
	add_child(world)

	var daylight := DirectionalLight3D.new()
	daylight.rotation_degrees = Vector3(-50.0, -28.0, 0.0)
	daylight.light_color = Color("b6c8cd")
	daylight.light_energy = 0.18
	daylight.shadow_enabled = true
	add_child(daylight)

func _build_store_shell() -> void:
	var floor_body := StaticBody3D.new()
	floor_body.name = "StoreFloor"
	floor_body.position.y = -0.2
	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(ROOM_SIZE.x, 0.4, ROOM_SIZE.y)
	floor_collision.shape = floor_shape
	floor_body.add_child(floor_collision)
	var floor_visual := MeshInstance3D.new()
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = ROOM_SIZE
	floor_visual.mesh = floor_mesh
	floor_visual.position.y = 0.011
	var tile_material := ShaderMaterial.new()
	var tile_shader := Shader.new()
	tile_shader.code = """
shader_type spatial;
void fragment() {
	vec2 grid = UV * vec2(40.0, 28.0);
	vec2 cell = fract(grid);
	vec2 edge = min(cell, vec2(1.0) - cell);
	float grout = 1.0 - smoothstep(0.018, 0.04, min(edge.x, edge.y));
	float checker = mod(floor(grid.x) + floor(grid.y), 2.0);
	vec3 tile_a = vec3(0.36, 0.40, 0.41);
	vec3 tile_b = vec3(0.31, 0.35, 0.37);
	vec3 base = mix(tile_a, tile_b, checker * 0.12);
	ALBEDO = mix(base, vec3(0.17, 0.21, 0.23), grout * 0.7);
	ROUGHNESS = 0.22;
	METALLIC = 0.06;
}
"""
	tile_material.shader = tile_shader
	floor_visual.material_override = tile_material
	floor_body.add_child(floor_visual)
	add_child(floor_body)

	# Main walls use layered trim and glass so the room reads as a retail shell.
	_add_box("NorthWall", Vector3(0.0, 2.7, -14.0), Vector3(40.0, 5.4, 0.45), Color("d6d4cb"), true)
	_add_box("WestWall", Vector3(-20.0, 2.7, 0.0), Vector3(0.45, 5.4, 28.0), Color("d6d4cb"), true)
	_add_box("EastWall", Vector3(20.0, 2.7, 0.0), Vector3(0.45, 5.4, 28.0), Color("d6d4cb"), true)
	# Front glazing leaves a broad, visible customer entrance in the centre.
	_add_box("FrontLeftWall", Vector3(-11.5, 2.7, 14.0), Vector3(17.0, 5.4, 0.45), Color("d6d4cb"), true)
	_add_box("FrontRightWall", Vector3(11.5, 2.7, 14.0), Vector3(17.0, 5.4, 0.45), Color("d6d4cb"), true)
	# Keep the entrance blocked during training; the free-roam scene opens onto the community street.
	_add_box("WestBoundaryBarrier", Vector3(-20.35, 2.5, 0.0), Vector3(0.35, 5.0, 28.8), Color("53615e"), true)
	_add_box("EastBoundaryBarrier", Vector3(20.35, 2.5, 0.0), Vector3(0.35, 5.0, 28.8), Color("53615e"), true)
	if tutorial_mode:
		_add_box("EntranceSafetyBarrier", Vector3(0.0, 0.72, 13.72), Vector3(5.85, 1.44, 0.22), Color("a54b3c"), true)
		for stripe_x in [-2.35, -1.15, 0.05, 1.25, 2.45]:
			_add_box("EntranceBarrierStripe", Vector3(stripe_x, 0.74, 13.59), Vector3(0.54, 1.18, 0.04), Color("e2c17a"), false)
		_add_label("區域尚未開放", Vector3(0.0, 1.72, 13.47), 32, Color("fff0cb"))
	_add_box("EntranceHeader", Vector3(0.0, 5.1, 14.0), Vector3(6.0, 0.6, 0.6), Color("b5b8ad"), true)
	_add_box("EntranceFrameLeft", Vector3(-3.0, 2.45, 14.0), Vector3(0.18, 4.9, 0.32), Color("606a69"), true, 0.35)
	_add_box("EntranceFrameRight", Vector3(3.0, 2.45, 14.0), Vector3(0.18, 4.9, 0.32), Color("606a69"), true, 0.35)
	_add_box("FrontGlassLeft", Vector3(-7.5, 2.55, 13.72), Vector3(7.4, 3.9, 0.06), Color(0.56, 0.72, 0.76, 0.25), false, 0.0, 0.12)
	_add_box("FrontGlassRight", Vector3(7.5, 2.55, 13.72), Vector3(7.4, 3.9, 0.06), Color(0.56, 0.72, 0.76, 0.25), false, 0.0, 0.12)
	if not tutorial_mode:
		_build_automatic_entrance_door()

	# Ceiling and beams define the scale of the store and hide the light fixtures.
	_add_box("Ceiling", Vector3(0.0, 5.65, 0.0), Vector3(40.0, 0.3, 28.0), Color("deddd5"), false)
	for x in range(-18, 20, 6):
		_add_box("CeilingBeam", Vector3(float(x), 5.35, 0.0), Vector3(0.16, 0.18, 27.5), Color("aeb2ad"), false, 0.25)
	for z in range(-12, 14, 4):
		_add_box("WallTrim", Vector3(0.0, 0.36, float(z)), Vector3(39.5, 0.22, 0.08), Color("a5a69e"), false)

	# Entrance mat and a pair of reusable entrance bollards.
	_add_box("EntryMat", Vector3(0.0, 0.035, 12.5), Vector3(5.6, 0.06, 1.8), Color("3e514e"), false)
	for x in [-3.4, 3.4]:
		_add_cylinder("EntryBollard", Vector3(x, 0.55, 12.4), 0.08, 1.1, Color("7d827d"), true, 0.55)

func _build_automatic_entrance_door(door_group := "supermarket_exit_door") -> void:
	var automatic_door := Node3D.new()
	automatic_door.name = "AutomaticEntranceDoor"
	automatic_door.set_script(load("res://scripts/world/automatic_sliding_door.gd"))
	automatic_door.set("transition_group", door_group)
	automatic_door.position = Vector3(0.0, 0.0, 14.0)
	add_child(automatic_door)

func _build_supermarket_exterior() -> void:
	# Exterior storefront and a shallow visible interior proxy stay with the
	# outdoor zone, so looking back never faces blank boundary walls.
	var facade := Color("c6c5b9")
	var dark_trim := Color("56625d")
	_add_box("MarketFacadeLeft", Vector3(-7.5, 2.8, 13.9), Vector3(9.0, 5.6, 0.55), facade, true)
	_add_box("MarketFacadeRight", Vector3(7.5, 2.8, 13.9), Vector3(9.0, 5.6, 0.55), facade, true)
	_add_box("MarketHeader", Vector3(0.0, 5.15, 13.9), Vector3(6.2, 0.9, 0.65), dark_trim, true)
	_add_box("MarketCanopy", Vector3(0.0, 5.72, 14.2), Vector3(22.0, 0.22, 1.1), Color("68746d"), false, 0.15)
	_add_label("零號超市", Vector3(0.0, 5.25, 13.52), 48, Color("eee9d8"))
	var clear_glass := Color(0.72, 0.84, 0.86, 0.12)
	_add_box("MarketWindowLeft", Vector3(-5.2, 2.75, 13.56), Vector3(4.8, 3.75, 0.08), clear_glass, false, 0.12, 0.16, null, false)
	_add_box("MarketWindowRight", Vector3(5.2, 2.75, 13.56), Vector3(4.8, 3.75, 0.08), clear_glass, false, 0.12, 0.16, null, false)
	_add_box("MarketDoorJambLeft", Vector3(-2.92, 2.45, 13.9), Vector3(0.16, 4.9, 0.38), dark_trim, false, 0.3)
	_add_box("MarketDoorJambRight", Vector3(2.92, 2.45, 13.9), Vector3(0.16, 4.9, 0.38), dark_trim, false, 0.3)
	_add_box("MarketDoorHeader", Vector3(0.0, 4.92, 13.9), Vector3(5.9, 0.16, 0.38), dark_trim, false, 0.3)
	_add_box("MarketInteriorFloor", Vector3(0.0, 0.02, 10.0), Vector3(18.0, 0.04, 7.8), Color("b8b7aa"), false)
	_add_box("MarketInteriorCeiling", Vector3(0.0, 5.35, 10.0), Vector3(18.0, 0.16, 7.8), Color("d4d2c7"), false)
	for shelf_x in [-5.0, -2.7, 2.7, 5.0]:
		_add_box("InteriorShelfBack", Vector3(shelf_x, 1.55, 8.8), Vector3(0.18, 3.1, 3.1), Color("55635e"), false)
		for level in [0.55, 1.35, 2.15, 2.85]:
			_add_box("InteriorShelfBoard", Vector3(shelf_x, level, 8.8), Vector3(0.9, 0.08, 3.1), Color("87918a"), false)
	for light_x in [-5.0, 0.0, 5.0]:
		_add_box("InteriorCeilingLight", Vector3(light_x, 5.23, 10.0), Vector3(0.4, 0.035, 2.6), Color("f6edcf"), false, 0.0, 0.4, null, false, Color("f6edcf"), 0.65)
	var interior_fill := OmniLight3D.new()
	interior_fill.name = "StorefrontInteriorFill"
	interior_fill.position = Vector3(0.0, 3.8, 10.8)
	interior_fill.light_color = Color("ffe5bd")
	interior_fill.light_energy = 1.4
	interior_fill.omni_range = 11.0
	interior_fill.shadow_enabled = false
	add_child(interior_fill)
	_build_automatic_entrance_door("supermarket_exterior_door")

func _build_store_exit_preview() -> void:
	# Keep a small exterior street vista in the streamed supermarket zone so the
	# glass doors never look out onto an empty sky while the outdoor zone is hidden.
	var apron := StaticBody3D.new()
	apron.name = "ExitPreviewSafetyApron"
	apron.position = Vector3(0.0, -0.28, 27.0)
	apron.collision_layer = 1
	apron.collision_mask = 0
	var apron_collision := CollisionShape3D.new()
	var apron_shape := BoxShape3D.new()
	apron_shape.size = Vector3(18.0, 0.56, 26.0)
	apron_collision.shape = apron_shape
	apron.add_child(apron_collision)
	add_child(apron)
	_add_box("ExitPreviewRoad", Vector3(0.0, -0.18, 27.0), Vector3(18.0, 0.36, 26.0), Color("505b5d"), false, 0.04, 0.82, null, false)
	for side in [-1.0, 1.0]:
		_add_box("ExitPreviewSidewalk", Vector3(side * 10.5, -0.08, 27.0), Vector3(3.0, 0.16, 26.0), Color("8b8e86"), false, 0.0, 0.88, null, false)
		_add_box("ExitPreviewCurb", Vector3(side * 9.0, 0.08, 27.0), Vector3(0.16, 0.2, 26.0), Color("c0b9a3"), false)
		var building_x: float = side * 16.0
		_build_city_building("門外街屋", building_x, 27.0, Color("737970"))
	for stripe_index in range(11):
		var stripe_x := -6.0 + float(stripe_index) * 1.2
		_add_box("ExitPreviewCrosswalk", Vector3(stripe_x, 0.015, 22.0), Vector3(0.62, 0.025, 2.3), Color("d2d2c7"), false)
	for lane_z in [18.0, 26.0, 34.0]:
		_add_box("ExitPreviewRoadDash", Vector3(0.0, 0.014, lane_z), Vector3(0.09, 0.02, 2.4), Color("b9ad81"), false)
	var street_fill := OmniLight3D.new()
	street_fill.name = "StorefrontStreetFill"
	street_fill.position = Vector3(0.0, 5.0, 19.0)
	street_fill.light_color = Color("f6e5ca")
	street_fill.light_energy = 2.2
	street_fill.omni_range = 25.0
	street_fill.shadow_enabled = false
	add_child(street_fill)

func _build_city_street() -> void:
	# Extend the collidable slab one metre under each adjoining zone so floating
	# point boundaries cannot leave a crack at the store exit or district gate.
	_add_box("NeighborhoodGround", Vector3(0.0, -0.28, 47.5), Vector3(48.0, 0.56, 69.0), Color("555b55"), true)
	# A collision-only overlap runs farther under the store threshold. It remains
	# invisible beneath the existing tiled floor, while both scenes retain a
	# solid floor through their handoff positions.
	var seam_floor := StaticBody3D.new()
	seam_floor.name = "NeighborhoodGroundSeam"
	seam_floor.position = Vector3(0.0, -0.28, 11.0)
	seam_floor.collision_layer = 1
	seam_floor.collision_mask = 0
	var seam_shape := CollisionShape3D.new()
	var seam_box := BoxShape3D.new()
	seam_box.size = Vector3(48.0, 0.56, 8.0)
	seam_shape.shape = seam_box
	seam_floor.add_child(seam_shape)
	add_child(seam_floor)
	_add_box("NeighborhoodRoad", Vector3(0.0, -0.18, 48.0), Vector3(15.0, 0.36, 68.0), Color("303638"), false, 0.08, 0.82, null, false)
	for side in [-1.0, 1.0]:
		_add_box("NeighborhoodSidewalk", Vector3(side * 9.5, -0.08, 48.0), Vector3(4.0, 0.16, 68.0), Color("8b8e86"), false, 0.0, 0.88, null, false)
		_add_box("NeighborhoodCurb", Vector3(side * 7.55, 0.08, 48.0), Vector3(0.18, 0.2, 68.0), Color("c0b9a3"), false)
	_add_box("NeighborhoodWestBoundary", Vector3(-24.2, 2.5, 48.0), Vector3(0.4, 5.0, 68.0), Color("4c5550"), true)
	_add_box("NeighborhoodEastBoundary", Vector3(24.2, 2.5, 48.0), Vector3(0.4, 5.0, 68.0), Color("4c5550"), true)
	# Close the unused ends of this street while preserving the actual store door
	# and the road-sized opening to the residential district.
	_add_box("NeighborhoodSouthBoundaryWest", Vector3(-13.6, 2.5, 13.8), Vector3(21.2, 5.0, 0.4), Color("4c5550"), true)
	_add_box("NeighborhoodSouthBoundaryEast", Vector3(13.6, 2.5, 13.8), Vector3(21.2, 5.0, 0.4), Color("4c5550"), true)
	_add_box("NeighborhoodNorthBoundaryWest", Vector3(-15.2, 2.5, 78.0), Vector3(18.0, 5.0, 0.4), Color("4c5550"), true)
	_add_box("NeighborhoodNorthBoundaryEast", Vector3(15.2, 2.5, 78.0), Vector3(18.0, 5.0, 0.4), Color("4c5550"), true)
	for crosswalk_z in [22.0, 49.0, 68.0]:
		for stripe_index in range(11):
			var stripe_x := -6.0 + float(stripe_index) * 1.2
			_add_box("CrosswalkStripe", Vector3(stripe_x, 0.015, crosswalk_z), Vector3(0.62, 0.025, 2.3), Color("d2d2c7"), false)
	for lane_z in range(18, 67, 7):
		_add_box("RoadCenterDash", Vector3(0.0, 0.014, float(lane_z)), Vector3(0.09, 0.02, 2.4), Color("b9ad81"), false)

	var building_data := [
		{"name": "住商混合街屋", "x": -16.0, "z": 26.0, "color": Color("737970")},
		{"name": "社區診所", "x": 16.0, "z": 26.0, "color": Color("777a73")},
		{"name": "街角洗衣店", "x": -16.0, "z": 42.0, "color": Color("656e6c")},
		{"name": "住宅大樓", "x": 16.0, "z": 42.0, "color": Color("686e69")},
		{"name": "文具行", "x": -16.0, "z": 58.0, "color": Color("776e60")},
		{"name": "公寓入口", "x": 16.0, "z": 58.0, "color": Color("686c67")},
		{"name": "里民活動空間", "x": -16.0, "z": 70.0, "color": Color("6f7369")},
		{"name": "街角公寓", "x": 16.0, "z": 70.0, "color": Color("666e69")}
	]
	for building in building_data:
		var facade_tint: Color = building["color"]
		_build_city_building(String(building["name"]), float(building["x"]), float(building["z"]), facade_tint)
	_build_city_street_props()

	for side in [-1.0, 1.0]:
		for lamp_index in range(5):
			var lamp_z := 20.0 + float(lamp_index) * 13.0
			var lamp_x: float = side * 7.15
			_queue_street_lamp_pole(Vector3(lamp_x, 2.5, lamp_z))
			_add_box("StreetLampArm", Vector3(lamp_x - side * 0.36, 4.9, lamp_z), Vector3(0.72, 0.08, 0.08), Color("525b57"), false, 0.55)
			var lamp := OmniLight3D.new()
			lamp.name = "StreetLampGlow"
			lamp.position = Vector3(lamp_x - side * 0.55, 4.75, lamp_z)
			lamp.light_color = Color("e8d5a8")
			lamp.light_energy = 0.8
			lamp.omni_range = 7.0
			lamp.shadow_enabled = false
			add_child(lamp)
	_flush_street_lamp_poles()
	for tree_z in [34.0, 39.0, 50.0, 64.0]:
		for side in [-1.0, 1.0]:
			_build_street_tree(side * 10.45, tree_z)
	_build_street_animals()

	if not tutorial_mode:
		_build_route_light_points()

func _build_residential_entry_preview() -> void:
	# Keep the next district visible while its zone is streamed out. The slab
	# overlaps the current street and the residential ground, avoiding a seam
	# during the handoff at the district gate.
	_add_box("ResidentialPreviewGround", Vector3(0.0, -0.28, 99.5), Vector3(30.0, 0.56, 43.0), Color("5f6061"), true)
	_add_box("ResidentialPreviewRoad", Vector3(0.0, -0.18, 99.5), Vector3(8.0, 0.36, 43.0), Color("323b40"), false, 0.08, 0.82, null, false)
	for side in [-1.0, 1.0]:
		_add_box("ResidentialPreviewSidewalk", Vector3(side * 6.2, -0.08, 99.5), Vector3(4.4, 0.16, 43.0), Color("96908a"), false, 0.0, 0.88, null, false)
		_add_box("ResidentialPreviewCurb", Vector3(side * 4.0, 0.13, 99.5), Vector3(0.18, 0.28, 43.0), Color("c6b6a0"), false)
	for z in [88.0, 103.0, 117.0]:
		_add_box("ResidentialPreviewLaneMark", Vector3(0.0, 0.035, z), Vector3(0.16, 0.025, 2.1), Color("d0b58a"), false)
	for stripe_index in range(11):
		var stripe_x := -3.35 + float(stripe_index) * 0.67
		_add_box("ResidentialPreviewCrosswalkStripe", Vector3(stripe_x, 0.045, 88.0), Vector3(0.42, 0.025, 0.56), Color("e4e1d3"), false)
	# Repeat the residential facades at the same coordinates as the streamed
	# district so the scene remains visually continuous through the portal.
	for side in [-1.0, 1.0]:
		for z in [91.0, 108.0]:
			var center := Vector3(side * 10.2, 0.0, z)
			var facade := Color("817c72") if int(z) % 2 == 1 else Color("756e69")
			_add_box("ResidentialPreviewHome", center + Vector3(0.0, 2.5, 0.0), Vector3(5.8, 5.0, 9.2), facade, false)
			_add_box("ResidentialPreviewRoof", center + Vector3(0.0, 5.2, 0.0), Vector3(6.3, 0.38, 9.6), Color("373d3c"), false)
			for floor_index in range(2):
				for frontage in [-1.0, 1.0]:
					var window_z: float = z + frontage * 2.15
					var window_x: float = center.x - side * 3.02
					_add_box("ResidentialPreviewWindowFrame", Vector3(window_x, 1.75 + floor_index * 1.8, window_z), Vector3(0.08, 1.1, 1.1), Color("4a514f"), false)
					_add_box("ResidentialPreviewWindowGlass", Vector3(window_x - side * 0.06, 1.75 + floor_index * 1.8, window_z), Vector3(0.05, 0.88, 0.86), Color("647682"), false)
			_add_box("ResidentialPreviewDoor", center + Vector3(-side * 3.02, 1.05, 0.0), Vector3(0.08, 2.1, 1.05), Color("4b4841"), false)
	# Tree groups and lamp posts make the approach read as a neighborhood street.
	for tree_z in [96.0, 111.0]:
		for side in [-1.0, 1.0]:
			_add_residential_preview_tree(Vector3(side * 8.9, 0.0, tree_z))
	# The next district's far edge remains physically closed if a transition is
	# ever delayed or fails; normal play changes zones well before this wall.
	_add_box("ResidentialPreviewFarBoundary", Vector3(0.0, 1.5, 120.0), Vector3(28.0, 3.0, 0.45), Color("4a5151"), true)

func _add_residential_preview_tree(at: Vector3) -> void:
	_add_box("ResidentialPreviewTreeTrunk", at + Vector3(0.0, 1.4, 0.0), Vector3(0.38, 2.8, 0.38), Color("594536"), false)
	var leaf_mesh := SphereMesh.new()
	leaf_mesh.radius = 0.5
	leaf_mesh.height = 1.0
	leaf_mesh.radial_segments = 10
	leaf_mesh.rings = 6
	var clusters := [
		{"at": Vector3(0.0, 3.6, 0.0), "scale": Vector3(2.8, 2.3, 2.55), "color": Color("4e704d")},
		{"at": Vector3(-0.9, 3.25, 0.35), "scale": Vector3(1.8, 1.7, 1.8), "color": Color("668653")},
		{"at": Vector3(0.95, 3.35, -0.3), "scale": Vector3(1.85, 1.65, 1.75), "color": Color("78925c")}
	]
	for cluster in clusters:
		var leaves := MeshInstance3D.new()
		leaves.name = "ResidentialPreviewTreeCanopy"
		leaves.mesh = leaf_mesh
		leaves.position = at + cluster["at"]
		leaves.scale = cluster["scale"]
		leaves.material_override = _get_material(cluster["color"], 0.0, 0.92)
		add_child(leaves)

func _build_city_street_props() -> void:
	# Decorative geometry is non-interactive and joins the shared static box batches.
	for side in [-1.0, 1.0]:
		for index in range(4):
			var z := 27.0 + float(index) * 15.0
			var center_x: float = side * 10.45
			_add_box("StreetFlowerBed", Vector3(center_x, 0.19, z), Vector3(1.18, 0.38, 1.72), Color("66584a"), false)
			_add_box("FlowerBedRim", Vector3(center_x, 0.40, z), Vector3(1.28, 0.08, 1.82), Color("9a8e78"), false)
			_add_box("FlowerBedSoil", Vector3(center_x, 0.45, z), Vector3(1.02, 0.035, 1.54), Color("34352c"), false)
			for flower_index in range(5):
				var flower_z := z - 0.58 + float(flower_index) * 0.29
				var flower_x: float = center_x + (0.20 if flower_index % 2 == 0 else -0.20)
				_add_box("FlowerStem", Vector3(flower_x, 0.65, flower_z), Vector3(0.035, 0.38, 0.035), Color("58704b"), false)
				_add_box("StreetFlower", Vector3(flower_x, 0.86, flower_z), Vector3(0.17, 0.12, 0.17), Color("d59d84" if flower_index % 2 == 0 else "d5bd78"), false)
	_build_fire_hydrant_group()

func _build_fire_hydrant_group() -> void:
	var group := Node3D.new()
	group.name = "FireHydrantDecorations"
	add_child(group)
	var body_material := _get_material(Color("a74d3f"), 0.0, 0.78)
	var cap_material := _get_material(Color("c25c48"), 0.0, 0.78)
	var nozzle_material := _get_material(Color("b85a45"), 0.0, 0.78)
	for side in [-1.0, 1.0]:
		for hydrant_z in [31.0, 59.0]:
			var hydrant_x: float = side * 8.55
			var hydrant := Node3D.new()
			hydrant.name = "FireHydrant_%02d" % group.get_child_count()
			hydrant.position = Vector3(hydrant_x, -0.035, hydrant_z)
			group.add_child(hydrant)
			_add_grouped_box(hydrant, "FireHydrantBody", Vector3(0.32, 0.58, 0.30), Vector3(0.0, 0.29, 0.0), body_material)
			_add_grouped_box(hydrant, "FireHydrantCap", Vector3(0.42, 0.12, 0.39), Vector3(0.0, 0.62, 0.0), cap_material)
			_add_grouped_box(hydrant, "FireHydrantNozzle", Vector3(0.15, 0.19, 0.18), Vector3(-side * 0.20, 0.34, 0.0), nozzle_material)

func _add_grouped_box(parent: Node3D, node_name: String, size: Vector3, at: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var visual := MeshInstance3D.new()
	visual.name = node_name
	visual.mesh = mesh
	visual.position = at
	visual.material_override = material
	parent.add_child(visual)

func _queue_street_lamp_pole(location: Vector3) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.5
	mesh.bottom_radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 10
	var transform := Transform3D(Basis.IDENTITY.scaled(Vector3(0.14, 5.0, 0.14)), location)
	var key := "street_lamp_poles"
	if not static_box_batches.has(key):
		static_box_batches[key] = {"mesh": mesh, "transforms": [], "tint": Color("525b57")}
	var batch: Dictionary = static_box_batches[key]
	var transforms: Array = batch["transforms"]
	transforms.append(transform)
	batch["transforms"] = transforms
	static_box_batches[key] = batch

func _flush_street_lamp_poles() -> void:
	var batch: Dictionary = static_box_batches.get("street_lamp_poles", {})
	if batch.is_empty():
		return
	var transforms: Array = batch["transforms"]
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = batch["mesh"]
	multimesh.instance_count = transforms.size()
	for index in range(transforms.size()):
		multimesh.set_instance_transform(index, transforms[index])
	var pole_group := MultiMeshInstance3D.new()
	pole_group.name = "BatchedStreetLampPoles"
	pole_group.multimesh = multimesh
	pole_group.material_override = _get_material(batch["tint"], 0.48, 0.62)
	add_child(pole_group)
	static_box_batches.erase("street_lamp_poles")


func _build_street_tree(center_x: float, center_z: float) -> void:
	var builder := NATURAL_TREE_BUILDER.new()
	builder.call("build", self, "DetailedStreetTree", Vector3(center_x, 0.0, center_z), 3.0, 4.25, true)
func _build_city_building(display_name: String, center_x: float, center_z: float, facade_color: Color) -> void:
	var root := Node3D.new()
	root.name = "CityBlock_" + display_name.replace(" ", "")
	root.position = Vector3(center_x, 0.0, center_z)
	add_child(root)
	var mass := StaticBody3D.new()
	mass.name = "InaccessibleBuildingMass"
	mass.collision_layer = 1
	mass.collision_mask = 0
	var collision := CollisionShape3D.new()
	var body_shape := BoxShape3D.new()
	body_shape.size = Vector3(10.0, 8.0, 9.0)
	collision.shape = body_shape
	collision.position.y = 4.0
	mass.add_child(collision)
	root.add_child(mass)
	_add_box("BuildingFacade", Vector3(0.0, 4.0, 0.0), Vector3(10.0, 8.0, 9.0), facade_color, false, 0.0, 0.9, root)
	var street_side := 1.0 if center_x < 0.0 else -1.0
	var front_x := street_side * 5.06
	var window_material := Color("53696c")
	for window_z in [-2.8, 0.0, 2.8]:
		for window_y in [2.4, 5.8]:
			_add_box("StreetWindow", Vector3(front_x, window_y, window_z), Vector3(0.08, 1.2, 1.65), window_material, false, 0.22, 0.2, root)
	_add_box("ShopAwning", Vector3(street_side * 5.15, 3.35, 0.0), Vector3(0.42, 0.14, 4.9), Color("6c7368"), false, 0.0, 0.72, root)
	_add_box("DisplayOnlyDoor", Vector3(front_x, 1.15, 0.0), Vector3(0.075, 2.3, 1.15), Color("303d3b"), false, 0.1, 0.48, root)
	_add_box("ShopSign", Vector3(street_side * 5.11, 4.05, 0.0), Vector3(0.12, 0.44, 4.8), Color("485c53"), false, 0.0, 0.74, root)
	var sign := Label3D.new()
	sign.name = "BuildingLabel"
	sign.text = display_name
	sign.position = Vector3(street_side * 5.2, 4.08, 0.0)
	sign.rotation.y = -PI * 0.5 if street_side > 0.0 else PI * 0.5
	sign.font_size = 28
	sign.pixel_size = 0.007
	sign.modulate = Color("eee8d9")
	sign.outline_size = 5
	root.add_child(sign)

func _build_street_animals() -> void:
	var animals := [
		{"name": "黃狗", "kind": "dog", "position": Vector3(8.7, 0.0, 44.0), "bounds": [Vector2(8.0, 40.0), Vector2(9.35, 47.0)], "offset": 0.0},
		{"name": "橘貓", "kind": "cat", "position": Vector3(-8.7, 0.0, 38.0), "bounds": [Vector2(-9.35, 35.0), Vector2(-8.0, 42.0)], "offset": 3.0},
		{"name": "虎斑貓", "kind": "cat", "position": Vector3(8.7, 0.0, 67.0), "bounds": [Vector2(8.0, 64.0), Vector2(9.35, 71.0)], "offset": 6.0},
		{"name": "黑狗", "kind": "dog", "position": Vector3(-8.7, 0.0, 61.0), "bounds": [Vector2(-9.35, 58.0), Vector2(-8.0, 65.0)], "offset": 1.5}
	]
	for data in animals:
		var animal := STREET_ANIMAL_SCRIPT.new() as Node3D
		animal.name = String(data["name"])
		animal.set("animal_kind", String(data["kind"]))
		animal.set("call_offset_seconds", float(data["offset"]))
		animal.set("wander_min", data["bounds"][0])
		animal.set("wander_max", data["bounds"][1])
		animal.position = data["position"]
		add_child(animal)
func _build_route_light_points() -> void:
	var points: Array[Vector3] = [
		Vector3(0.0, 0.5, 15.6), Vector3(1.5, 0.5, 17.2), Vector3(4.2, 0.5, 19.1),
		Vector3(6.5, 0.5, 21.2), Vector3(8.2, 0.5, 23.2), Vector3(9.0, 0.5, 26.0),
		Vector3(9.0, 0.5, 34.0), Vector3(9.0, 0.5, 42.0), Vector3(8.0, 0.5, 49.0),
		Vector3(4.5, 0.5, 49.0), Vector3(0.0, 0.5, 49.0), Vector3(-4.5, 0.5, 49.0),
		Vector3(-9.0, 0.5, 49.0), Vector3(-9.0, 0.5, 55.0), Vector3(-9.0, 0.5, 62.0),
		Vector3(-7.0, 0.5, 68.0), Vector3(-3.5, 0.5, 68.0), Vector3(0.0, 0.5, 68.0),
		Vector3(4.5, 0.5, 68.0), Vector3(8.0, 0.5, 68.0), Vector3(9.0, 0.5, 70.0)
	]
	for index in range(points.size()):
		var marker := Node3D.new()
		marker.name = "RouteLightPoint_%02d" % index
		marker.position = points[index]
		add_child(marker)
		var orb := MeshInstance3D.new()
		orb.name = "GlowOrb"
		var mesh := SphereMesh.new()
		mesh.radius = 0.038
		mesh.height = 0.076
		orb.mesh = mesh
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = Color(0.95, 0.82, 0.46, 0.42)
		material.emission_enabled = true
		material.emission = Color("f2cc61")
		material.emission_energy_multiplier = 0.32
		orb.material_override = material
		orb.scale = Vector3(0.62, 0.62, 0.62)
		marker.add_child(orb)
		var pulse := marker.create_tween().set_loops()
		pulse.tween_property(orb, "scale", Vector3(0.74, 0.74, 0.74), 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		pulse.parallel().tween_property(material, "albedo_color:a", 0.2, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		pulse.parallel().tween_property(material, "emission_energy_multiplier", 0.62, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		pulse.tween_property(orb, "scale", Vector3(0.62, 0.62, 0.62), 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		pulse.parallel().tween_property(material, "albedo_color:a", 0.48, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		pulse.parallel().tween_property(material, "emission_energy_multiplier", 0.18, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		if index % 3 == 0:
			var glow := OmniLight3D.new()
			glow.name = "RoutePointLight"
			glow.light_color = Color("f0d47d")
			glow.light_energy = 0.12
			glow.omni_range = 1.0
			glow.shadow_enabled = false
			marker.add_child(glow)

func _build_aisles() -> void:
	for index in range(AISLE_X.size()):
		_create_shelf_aisle(index, AISLE_X[index], AISLE_NAMES[index])

func _create_shelf_aisle(index: int, x: float, aisle_label: String) -> void:
	var rack := StaticBody3D.new()
	rack.name = "AisleRack_%02d" % (index + 1)
	rack.position = Vector3(x, 0.0, -1.0)
	rack.collision_layer = 1
	rack.collision_mask = 0
	var rack_collision := CollisionShape3D.new()
	var rack_shape := BoxShape3D.new()
	rack_shape.size = Vector3(1.72, 2.35, 11.8)
	rack_collision.shape = rack_shape
	rack_collision.position.y = 1.16
	rack.add_child(rack_collision)

	for side in [-1.0, 1.0]:
		for z in [-5.5, -2.75, 0.0, 2.75, 5.5]:
			_add_box("RackUpright", Vector3(side * 0.78, 1.12, z), Vector3(0.07, 2.24, 0.08), Color("59625f"), false, 0.52, 0.76, rack)
		for level in range(4):
			var y := 0.3 + float(level) * 0.52
			_add_box("ShelfDeck", Vector3(0.0, y, 0.0), Vector3(1.62, 0.055, 11.65), Color("9b9c93"), false, 0.45, 0.76, rack)
			_add_box("ShelfPriceRail", Vector3(side * 0.84, y + 0.06, 0.0), Vector3(0.04, 0.09, 11.65), Color("f0eee6"), false, 0.3, 0.76, rack)
			_add_box("ShelfFrontBeam", Vector3(side * 0.78, y + 0.06, 0.0), Vector3(0.07, 0.08, 11.65), Color("6b7470"), false, 0.5, 0.76, rack)
			if level < 3:
				_add_products(rack, side, y + 0.1, index, level)
	add_child(rack)

	var hanging_sign := Label3D.new()
	hanging_sign.name = "AisleSign"
	hanging_sign.text = "%02d  %s" % [index + 1, aisle_label]
	hanging_sign.position = Vector3(x, 4.45, -7.55)
	hanging_sign.font_size = 48
	hanging_sign.pixel_size = 0.006
	hanging_sign.modulate = Color("f2efe6")
	hanging_sign.outline_size = 10
	hanging_sign.outline_modulate = Color("31413f")
	add_child(hanging_sign)
func _add_products(parent: Node3D, side: float, y: float, aisle_index: int, shelf_level: int) -> void:
	for slot in range(10):
		var z := -5.0 + float(slot) * 1.08
		var color_index := posmod(slot * 3 + aisle_index * 2 + shelf_level, PRODUCT_COLORS.size())
		var product_color: Color = PRODUCT_COLORS[color_index]
		var width := 0.2 + float((slot + aisle_index) % 3) * 0.035
		var height := 0.27 + float((slot + shelf_level) % 2) * 0.08
		var depth := 0.24
		var product_dimensions := Vector3(width, height, depth)
		var product_position := parent.position + Vector3(side * 0.48, y + height * 0.5, z)
		product_batch_transforms.append(Transform3D(Basis.IDENTITY.scaled(product_dimensions), product_position))
		product_batch_colors.append(product_color)
		if slot % 4 == 0:
			var cap_position := parent.position + Vector3(side * 0.48, y + height + 0.025, z)
			bottle_cap_batch_transforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.09, 0.05, 0.09)), cap_position))

func _flush_shelf_product_batches() -> void:
	if not product_batch_transforms.is_empty():
		var product_mesh := BoxMesh.new()
		product_mesh.size = Vector3.ONE
		var product_multimesh := MultiMesh.new()
		product_multimesh.transform_format = MultiMesh.TRANSFORM_3D
		product_multimesh.use_colors = true
		product_multimesh.mesh = product_mesh
		product_multimesh.instance_count = product_batch_transforms.size()
		for index in range(product_batch_transforms.size()):
			product_multimesh.set_instance_transform(index, product_batch_transforms[index])
			product_multimesh.set_instance_color(index, product_batch_colors[index])
		var product_material := StandardMaterial3D.new()
		product_material.vertex_color_use_as_albedo = true
		product_material.roughness = 0.7
		var product_batch := MultiMeshInstance3D.new()
		product_batch.name = "ShelfProductBatch"
		product_batch.multimesh = product_multimesh
		product_batch.material_override = product_material
		add_child(product_batch)
	if not bottle_cap_batch_transforms.is_empty():
		var cap_mesh := CylinderMesh.new()
		cap_mesh.top_radius = 0.5
		cap_mesh.bottom_radius = 0.5
		cap_mesh.height = 1.0
		var cap_multimesh := MultiMesh.new()
		cap_multimesh.transform_format = MultiMesh.TRANSFORM_3D
		cap_multimesh.mesh = cap_mesh
		cap_multimesh.instance_count = bottle_cap_batch_transforms.size()
		for index in range(bottle_cap_batch_transforms.size()):
			cap_multimesh.set_instance_transform(index, bottle_cap_batch_transforms[index])
		var cap_material := StandardMaterial3D.new()
		cap_material.albedo_color = Color("d9d2bd")
		cap_material.roughness = 0.3
		var cap_batch := MultiMeshInstance3D.new()
		cap_batch.name = "BottleCapBatch"
		cap_batch.multimesh = cap_multimesh
		cap_batch.material_override = cap_material
		add_child(cap_batch)

func _build_checkout() -> void:
	for lane in range(4):
		var z := 2.5 + float(lane) * 2.8
		var station := StaticBody3D.new()
		station.name = "CheckoutCounter_%02d" % (lane + 1)
		station.position = Vector3(-13.4, 0.0, z)
		station.collision_layer = 1
		station.collision_mask = 0
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(2.4, 1.05, 1.25)
		collision.shape = shape
		collision.position.y = 0.53
		station.add_child(collision)
		_add_box("CounterCabinet", Vector3(0.0, 0.55, 0.0), Vector3(2.35, 1.0, 1.2), Color("c7b99f"), false, 0.0, 0.76, station)
		_add_box("ConveyorBelt", Vector3(0.38, 1.07, 0.0), Vector3(1.45, 0.07, 0.82), Color("343b3a"), false, 0.0, 0.32, station)
		_add_box("ScannerGlass", Vector3(0.95, 1.12, -0.34), Vector3(0.3, 0.035, 0.28), Color("758d8a"), false, 0.0, 0.12, station)
		_add_box("CheckoutDisplay", Vector3(-0.72, 1.28, 0.28), Vector3(0.42, 0.34, 0.11), Color("3f4c4c"), false, 0.0, 0.28, station)
		_add_box("ReceiptPrinter", Vector3(-0.68, 1.11, -0.28), Vector3(0.38, 0.2, 0.3), Color("e1ddd1"), false, 0.0, 0.76, station)
		add_child(station)
		_add_box("QueueGuidePost", Vector3(-10.7, 0.52, z - 0.95), Vector3(0.08, 1.04, 0.08), Color("727d78"), false, 0.48)
		_add_box("QueueGuidePost", Vector3(-10.7, 0.52, z + 0.95), Vector3(0.08, 1.04, 0.08), Color("727d78"), false, 0.48)

	_add_box("CheckoutBackwall", Vector3(-17.4, 2.35, 7.0), Vector3(0.22, 4.7, 12.5), Color("c9c5b8"), true)
	_add_box("CheckoutSignPanel", Vector3(-13.6, 3.25, 0.9), Vector3(6.4, 0.16, 0.28), Color("53645e"), false)
	_add_label("結帳服務", Vector3(-13.5, 3.4, 0.78), 52, Color("f2eee3"))

func _build_tutorial_counter_crawl() -> void:
	# Keep the tutorial enclosure at ordinary checkout height (about one metre).
	# The only way out is a lowered flip board that leaves clearance for a crouch.
	var counter_wood := Color("b99a71")
	var counter_edge := Color("81745f")
	var counter_top := Color("e6e1d5")
	for side in [-1.0, 1.0]:
		var z: float = TUTORIAL_COUNTER_Z + side * 0.83
		_add_box("TutorialCounterBase", Vector3(-10.0, 0.48, z), Vector3(5.8, 0.96, 0.46), counter_wood, true)
		_add_box("TutorialCounterWorktop", Vector3(-10.0, 1.0, z), Vector3(5.96, 0.08, 0.64), counter_top, false, 0.0, 0.28)
		_add_box("TutorialCounterEdgeBand", Vector3(-10.0, 0.94, z), Vector3(5.84, 0.055, 0.48), counter_edge, false, 0.0, 0.42)
		for divider_x in [-11.8, -10.0, -8.2]:
			_add_box("TutorialCounterPanelSeam", Vector3(divider_x, 0.49, z - side * 0.235), Vector3(0.035, 0.78, 0.025), Color("d3bb95"), false, 0.0, 0.62)
	_add_box("TutorialCounterRearBase", Vector3(-12.9, 0.48, TUTORIAL_COUNTER_Z), Vector3(0.46, 0.96, 1.86), counter_wood, true)
	_add_box("TutorialCounterRearWorktop", Vector3(-12.9, 1.0, TUTORIAL_COUNTER_Z), Vector3(0.64, 0.08, 1.96), counter_top, false, 0.0, 0.28)
	_add_box("TutorialCounterRearEdgeBand", Vector3(-12.9, 0.94, TUTORIAL_COUNTER_Z), Vector3(0.48, 0.055, 1.88), counter_edge, false, 0.0, 0.42)
	_add_box("TutorialCounterFlipBoard", Vector3(-7.1, 1.225, TUTORIAL_COUNTER_Z), Vector3(0.90, 0.09, 1.62), Color("d9d2c4"), true, 0.0, 0.32)
	_add_box("TutorialCounterFlipHinge", Vector3(-7.55, 1.225, TUTORIAL_COUNTER_Z), Vector3(0.08, 0.08, 1.75), Color("6f7773"), false, 0.58, 0.3)
	for hinge_z in [TUTORIAL_COUNTER_Z - 0.68, TUTORIAL_COUNTER_Z + 0.68]:
		_add_box("TutorialCounterHingeBracket", Vector3(-7.55, 1.225, hinge_z), Vector3(0.20, 0.18, 0.08), Color("777c76"), false, 0.55, 0.34)
	_add_label("蹲下穿過翻板櫃台", Vector3(-7.05, 1.95, TUTORIAL_COUNTER_Z), 20, Color("f2e5c8"))
func _build_produce() -> void:
	var produce_colors := [Color("b94839"), Color("d6aa42"), Color("6b8d53"), Color("d97e3d")]
	var fruit_transforms: Array[Transform3D] = []
	var fruit_colors: Array[Color] = []
	for island in range(4):
		var x := 10.3 + float(island % 2) * 4.0
		var z := 6.0 + float(island / 2) * 3.7
		var table := StaticBody3D.new()
		table.name = "ProduceIsland_%02d" % (island + 1)
		table.position = Vector3(x, 0.0, z)
		table.collision_layer = 1
		table.collision_mask = 0
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(2.8, 0.9, 2.1)
		collision.shape = shape
		collision.position.y = 0.46
		table.add_child(collision)
		_add_box("ProduceStand", Vector3(0.0, 0.45, 0.0), Vector3(2.75, 0.82, 2.05), Color("9b7759"), false, 0.0, 0.76, table)
		_add_box("ProduceCrate", Vector3(0.0, 0.93, 0.0), Vector3(2.55, 0.15, 1.85), Color("796347"), false, 0.0, 0.76, table)
		for row in range(3):
			for column in range(5):
				var fruit_color: Color = produce_colors[posmod(island + row + column, produce_colors.size())]
				var fruit_position := Vector3(x - 0.85 + column * 0.42, 1.18 + (column % 2) * 0.06, z - 0.48 + row * 0.46)
				fruit_transforms.append(Transform3D(Basis.IDENTITY, fruit_position))
				fruit_colors.append(fruit_color)
		add_child(table)
	var fruit_mesh := SphereMesh.new()
	fruit_mesh.radius = 0.19
	fruit_mesh.height = 0.38
	fruit_mesh.radial_segments = 12
	fruit_mesh.rings = 8
	var fruit_multimesh := MultiMesh.new()
	fruit_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	fruit_multimesh.use_colors = true
	fruit_multimesh.mesh = fruit_mesh
	fruit_multimesh.instance_count = fruit_transforms.size()
	for index in range(fruit_transforms.size()):
		fruit_multimesh.set_instance_transform(index, fruit_transforms[index])
		fruit_multimesh.set_instance_color(index, fruit_colors[index])
	var fruit_material := StandardMaterial3D.new()
	fruit_material.albedo_color = Color.WHITE
	fruit_material.vertex_color_use_as_albedo = true
	fruit_material.roughness = 0.42
	var fruit_batch := MultiMeshInstance3D.new()
	fruit_batch.name = "ProduceFruitBatch"
	fruit_batch.multimesh = fruit_multimesh
	fruit_batch.material_override = fruit_material
	add_child(fruit_batch)
	_add_box("ProduceSign", Vector3(13.8, 2.75, 3.7), Vector3(6.4, 0.16, 0.28), Color("667451"), false)
	_add_label("新鮮蔬果", Vector3(13.8, 2.9, 3.55), 54, Color("f4efdf"))

func _build_shopping_cart() -> void:
	var cart := Node3D.new()
	cart.name = "ShoppingCart"
	cart.position = Vector3(2.0, 0.0, 2.6)
	add_child(cart)
	# Open wire basket with rolled rails and narrow vertical rods.
	for y in [0.62, 1.0]:
		_add_box("CartSideRail", Vector3(-0.31, y, 0.0), Vector3(0.035, 0.035, 0.78), Color("77888a"), false, 0.72, 0.38, cart)
		_add_box("CartSideRail", Vector3(0.31, y, 0.0), Vector3(0.035, 0.035, 0.78), Color("77888a"), false, 0.72, 0.38, cart)
		_add_box("CartEndRail", Vector3(0.0, y, -0.38), Vector3(0.62, 0.035, 0.035), Color("77888a"), false, 0.72, 0.38, cart)
		_add_box("CartEndRail", Vector3(0.0, y, 0.38), Vector3(0.62, 0.035, 0.035), Color("77888a"), false, 0.72, 0.38, cart)
	for side in [-1.0, 1.0]:
		for z in [-0.28, -0.14, 0.0, 0.14, 0.28]:
			_add_box("CartWire", Vector3(side * 0.30, 0.81, z), Vector3(0.018, 0.36, 0.018), Color("9aa7a5"), false, 0.7, 0.42, cart)
		_add_box("CartCornerPost", Vector3(side * 0.30, 0.81, -0.36), Vector3(0.022, 0.38, 0.022), Color("9aa7a5"), false, 0.7, 0.42, cart)
		_add_box("CartCornerPost", Vector3(side * 0.30, 0.81, 0.36), Vector3(0.022, 0.38, 0.022), Color("9aa7a5"), false, 0.7, 0.42, cart)
		_add_box("CartFrameLeg", Vector3(side * 0.27, 0.39, -0.36), Vector3(0.035, 0.56, 0.035), Color("77888a"), false, 0.72, 0.38, cart)
		for z in [-0.36, 0.36]:
			var wheel := _visual_cylinder("CartWheel", Vector3(side * 0.30, 0.16, z), 0.095, 0.052, Color("202628"), 0.76)
			wheel.rotation_degrees.z = 90.0
			cart.add_child(wheel)
	_add_box("CartBase", Vector3(0.0, 0.43, 0.02), Vector3(0.54, 0.035, 0.65), Color("77888a"), false, 0.72, 0.38, cart)
	_add_box("CartHandle", Vector3(0.0, 1.02, -0.58), Vector3(0.43, 0.055, 0.07), Color("33403f"), false, 0.12, 0.56, cart)
	_add_box("CartGroceries", Vector3(0.05, 0.76, 0.06), Vector3(0.28, 0.22, 0.28), Color("586c5d"), false, 0.0, 0.8, cart)
func _build_staff_corridor_and_cold_storage() -> void:
	# A narrow service passage sits behind the checkout wall.
	_add_box("StaffPassageFloor", Vector3(-17.0, 0.02, -1.5), Vector3(5.3, 0.08, 17.0), Color("8d918c"), false)
	# Wall ends meet the closed door panel with a slight overlap, leaving no side slit.
	_add_box("StaffPassageEastWallNorth", Vector3(-14.15, 2.45, -4.3), Vector3(0.2, 4.9, 7.4), Color("c7c5bb"), true)
	_add_box("StaffPassageEastWallSouth", Vector3(-14.15, 2.45, 4.39), Vector3(0.2, 4.9, 4.92), Color("c7c5bb"), true)
	# Build a real three-sided frame; a solid slab here visually covered the door and looked like a gap.
	var staff_door_frame := Node3D.new()
	staff_door_frame.name = "StaffDoorFrame"
	add_child(staff_door_frame)
	var frame_tint := Color("65716c")
	_add_box("StaffDoorFrameLeft", Vector3(-14.15, 2.15, -0.76), Vector3(0.25, 4.3, 0.18), frame_tint, false, 0.38, 0.42, staff_door_frame)
	_add_box("StaffDoorFrameRight", Vector3(-14.15, 2.15, 2.06), Vector3(0.25, 4.3, 0.18), frame_tint, false, 0.38, 0.42, staff_door_frame)
	_add_box("StaffDoorFrameHeader", Vector3(-14.15, 4.3, 0.65), Vector3(0.25, 0.3, 2.82), frame_tint, false, 0.38, 0.42, staff_door_frame)
	var staff_door := LOCKED_DOOR_SCENE.instantiate() as LockedDoor
	staff_door.name = "StaffPassageDoor"
	staff_door.position = Vector3(-14.15, 0.0, 0.65)
	add_child(staff_door)
	_add_label("員工通道", Vector3(-15.7, 3.1, 0.65), 36, Color("f0ece2"))

	# Refrigerated storage opens onto the sales floor.
	var wall := Color("b8c5c1")
	var trim := Color("455955")
	_add_box("ColdRoomPartitionLeft", Vector3(11.0, 2.55, -7.6), Vector3(5.0, 5.1, 0.25), wall, true)
	_add_box("ColdRoomPartitionRight", Vector3(18.0, 2.55, -7.6), Vector3(4.0, 5.1, 0.25), wall, true)
	_add_box("ColdRoomHeader", Vector3(14.75, 4.75, -7.6), Vector3(3.0, 0.7, 0.28), wall, true)
	_add_box("ColdRoomFloor", Vector3(14.5, 0.025, -10.8), Vector3(10.5, 0.05, 6.0), Color("82938f"), false)
	for jamb_x in [13.48, 15.98]:
		_add_box("ColdRoomDoorJamb", Vector3(jamb_x, 2.2, -7.44), Vector3(0.12, 4.4, 0.34), trim, false, 0.55, 0.35)
	_add_box("ColdRoomDoorLintel", Vector3(14.75, 4.4, -7.44), Vector3(2.65, 0.14, 0.34), trim, false, 0.55, 0.35)
	_add_label("冷藏區", Vector3(14.75, 4.78, -7.38), 37, Color("e4f5f0"))
	for stripe_x in range(10, 20):
		_add_box("ColdFloorJoint", Vector3(float(stripe_x), 0.053, -10.8), Vector3(0.012, 0.008, 5.8), Color("667a76"), false)
	for stripe_z in [-13.0, -12.0, -11.0, -10.0, -9.0, -8.0]:
		_add_box("ColdFloorJoint", Vector3(14.5, 0.053, stripe_z), Vector3(10.3, 0.008, 0.012), Color("667a76"), false)
	_build_refrigerated_cabinets()

func _build_refrigerated_cabinets() -> void:
	var steel := Color("899c9b")
	var frame := Color("354744")
	var glass := Color(0.50, 0.76, 0.78, 0.14)
	var package_colors := [Color("d8e2cf"), Color("b5c9a2"), Color("d4a66a"), Color("8ba7b5")]
	for cabinet in range(4):
		var x := 9.9 + float(cabinet) * 2.4
		_add_box("ColdCabinetBack", Vector3(x, 1.53, -13.66), Vector3(2.25, 2.9, 0.12), steel, true, 0.65, 0.34)
		_add_box("ColdCabinetBase", Vector3(x, 0.22, -13.08), Vector3(2.25, 0.38, 1.2), frame, true, 0.55, 0.38)
		_add_box("ColdCabinetTop", Vector3(x, 2.98, -13.08), Vector3(2.25, 0.22, 1.2), steel, true, 0.65, 0.34)
		for side in [-1.0, 1.0]:
			_add_box("ColdCabinetSide", Vector3(x + side * 1.08, 1.59, -13.08), Vector3(0.09, 2.42, 1.2), steel, true, 0.65, 0.34)
			_add_box("ColdDoorStile", Vector3(x + side * 1.04, 1.59, -12.46), Vector3(0.07, 2.4, 0.08), frame, false, 0.55, 0.34)
			_add_box("ColdCabinetLED", Vector3(x + side * 0.98, 1.6, -12.64), Vector3(0.035, 2.25, 0.04), Color("d3f4f3"), false, 0.0, 0.5, null, true, Color("b5e5ef"), 0.8)
		_add_box("ColdDoorGlass", Vector3(x, 1.59, -12.43), Vector3(2.02, 2.35, 0.025), glass, false, 0.05, 0.16, null, false)
		_add_box("ColdDoorDivider", Vector3(x, 1.59, -12.39), Vector3(0.055, 2.4, 0.07), frame, false, 0.5, 0.35)
		_add_box("ColdDoorHandle", Vector3(x + 0.13, 1.55, -12.31), Vector3(0.055, 0.55, 0.09), steel, false, 0.8, 0.25)
		for vent in range(5):
			_add_box("ColdVent", Vector3(x - 0.76 + vent * 0.38, 0.23, -12.465), Vector3(0.25, 0.035, 0.035), Color("1e302f"), false, 0.45)
		for level in range(4):
			var y := 0.57 + float(level) * 0.55
			_add_box("ColdShelf", Vector3(x, y, -13.08), Vector3(2.08, 0.055, 1.02), steel, false, 0.65, 0.36)
			_add_box("ColdShelfLip", Vector3(x, y + 0.02, -12.57), Vector3(2.04, 0.07, 0.035), frame, false, 0.45)
			for product in range(6):
				var px := x - 0.84 + float(product) * 0.335
				var tint: Color = package_colors[(cabinet + level + floori(float(product) / 3.0)) % package_colors.size()]
				_add_box("ColdProduct", Vector3(px, y + 0.25, -12.91), Vector3(0.23, 0.41, 0.27), tint, false)
				_add_box("ColdProductLabel", Vector3(px, y + 0.24, -12.765), Vector3(0.18, 0.13, 0.018), Color("e2dccc"), false)
				_add_box("ColdProductCap", Vector3(px, y + 0.465, -12.91), Vector3(0.12, 0.045, 0.15), frame, false)
		_add_label(["A｜鮮奶 18 罐", "B｜優格 14 罐", "C｜乳品", "D｜冷藏食品"][cabinet], Vector3(x, 3.24, -12.4), 20, Color("d6eeea"))
	_add_box("ColdControlPanel", Vector3(18.9, 1.8, -10.3), Vector3(0.12, 0.65, 0.85), frame, false, 0.5)
	_add_box("ColdControlDisplay", Vector3(18.82, 1.91, -10.3), Vector3(0.025, 0.25, 0.62), Color("79c9ba"), false, 0.0, 0.4, null, true, Color("68c5ba"), 0.6)
	var light := OmniLight3D.new()
	light.position = Vector3(14.0, 3.9, -11.0)
	light.light_color = Color("b2e3ed")
	light.light_energy = 0.8
	light.omni_range = 7.0
	add_child(light)


func _build_lighting() -> void:
	for x in [-15.0, -10.0, -5.0, 0.0, 5.0, 10.0, 15.0]:
		for z in [-10.0, -6.0, -2.0, 2.0, 6.0, 10.0]:
			_add_box("FluorescentFixture", Vector3(x, 5.34, z), Vector3(3.2, 0.08, 0.48), Color("f2f0e5"), false, 0.0, 0.76, null, true, Color("b9d4da"), 0.4)

	# Six broad fill lights spread across the aisles make the fixtures read as a lit ceiling.
	for x in [-11.0, 0.0, 11.0]:
		for z in [-3.0, 9.0]:
			var light := OmniLight3D.new()
			light.position = Vector3(x, 5.0, z)
			light.light_color = Color("a9c8d0")
			light.light_energy = 0.68
			light.omni_range = 12.5
			light.shadow_enabled = false
			add_child(light)

	var cashier_light := OmniLight3D.new()
	cashier_light.position = Vector3(-13.0, 4.8, 6.5)
	cashier_light.light_color = Color("dfcaa6")
	cashier_light.light_energy = 0.68
	cashier_light.omni_range = 8.0
	cashier_light.shadow_enabled = false
	add_child(cashier_light)
	var produce_light := OmniLight3D.new()
	produce_light.position = Vector3(13.5, 4.8, 7.0)
	produce_light.light_color = Color("c9d5c7")
	produce_light.light_energy = 0.7
	produce_light.omni_range = 8.0
	produce_light.shadow_enabled = false
	add_child(produce_light)

func _build_signage() -> void:
	_add_box("StoreHeader", Vector3(0.0, 5.15, 13.45), Vector3(7.0, 0.55, 0.24), Color("42564f"), false)
	_add_label("零號生活超市", Vector3(0.0, 5.35, 13.28), 54, Color("f1eee4"))
	_add_label("入口", Vector3(0.0, 3.9, 13.65), 38, Color("52625c"))
	_add_label("員工專用", Vector3(-15.7, 3.4, -0.05), 27, Color("fff0d2"))
	_add_box("WallClock", Vector3(18.5, 4.6, 11.0), Vector3(0.12, 0.7, 0.7), Color("e3dfd2"), false)
	_add_box("SecurityCameraMount", Vector3(18.6, 5.28, -13.45), Vector3(0.62, 0.12, 0.44), Color("cbd2cf"), false, 0.18, 0.38)
	_add_box("SecurityCameraBody", Vector3(18.48, 5.08, -13.2), Vector3(0.36, 0.28, 0.56), Color("d8ddda"), false, 0.12, 0.34)
	var camera_lens := _visual_sphere("SecurityCameraLens", Vector3(18.25, 5.02, -13.14), 0.11, Color("101a20"))
	camera_lens.scale = Vector3(0.58, 0.58, 0.8)
	add_child(camera_lens)
	var lens_glint := _visual_sphere("SecurityCameraGlint", Vector3(18.17, 5.07, -13.075), 0.026, Color("7ea6b4"))
	add_child(lens_glint)

func _add_box(node_name: String, location: Vector3, dimensions: Vector3, tint: Color, solid: bool, metallic: float = 0.0, roughness: float = 0.76, attach_to: Node3D = null, batch_static: bool = true, emission_color: Color = Color.BLACK, emission_energy: float = 0.0) -> Node3D:
	var target_parent: Node3D = attach_to if attach_to != null else self
	if not solid and batch_static and tint.a >= 1.0:
		_queue_static_box(target_parent, location, dimensions, tint, metallic, roughness, emission_color, emission_energy)
		return target_parent
	var parent: Node3D
	if solid:
		var body := StaticBody3D.new()
		body.name = node_name
		body.position = location
		body.collision_layer = 1
		body.collision_mask = 0
		var collision := CollisionShape3D.new()
		collision.shape = _get_box_shape(dimensions)
		body.add_child(collision)
		parent = body
	else:
		parent = Node3D.new()
		parent.name = node_name
		parent.position = location
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = _get_box_mesh(dimensions)
	mesh_instance.material_override = _get_material(tint, metallic, roughness)
	parent.add_child(mesh_instance)
	if attach_to == null:
		add_child(parent)
	else:
		attach_to.add_child(parent)
	return parent

func _queue_static_box(target_parent: Node3D, location: Vector3, dimensions: Vector3, tint: Color, metallic: float, roughness: float, emission_color: Color, emission_energy: float) -> void:
	var emission_key := emission_color.to_html(true) if emission_energy > 0.0 else "none"
	var key := "%d|%.2f|%.2f|%s|%.2f" % [target_parent.get_instance_id(), metallic, roughness, emission_key, emission_energy]
	if not static_box_batches.has(key):
		static_box_batches[key] = {
			"parent": target_parent,
			"transforms": [],
			"colors": [],
			"metallic": metallic,
			"roughness": roughness,
			"emission_color": emission_color,
			"emission_energy": emission_energy
		}
	var batch: Dictionary = static_box_batches[key]
	var transforms: Array = batch["transforms"]
	var colors: Array = batch["colors"]
	transforms.append(Transform3D(Basis.IDENTITY.scaled(dimensions), location))
	colors.append(tint)
	batch["transforms"] = transforms
	batch["colors"] = colors
	static_box_batches[key] = batch

func _flush_static_box_batches() -> void:
	if static_box_batches.is_empty():
		return
	var unit_box := BoxMesh.new()
	unit_box.size = Vector3.ONE
	var batch_index := 0
	for batch_value in static_box_batches.values():
		var batch: Dictionary = batch_value
		var transforms: Array = batch["transforms"]
		var colors: Array = batch["colors"]
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_colors = true
		multimesh.mesh = unit_box
		multimesh.instance_count = transforms.size()
		for index in range(transforms.size()):
			multimesh.set_instance_transform(index, transforms[index])
			multimesh.set_instance_color(index, colors[index])
		var material := StandardMaterial3D.new()
		material.albedo_color = Color.WHITE
		material.vertex_color_use_as_albedo = true
		material.metallic = float(batch["metallic"])
		material.roughness = float(batch["roughness"])
		var emission_energy := float(batch["emission_energy"])
		if emission_energy > 0.0:
			material.emission_enabled = true
			material.emission = batch["emission_color"]
			material.emission_energy_multiplier = emission_energy
		var batch_node := MultiMeshInstance3D.new()
		batch_node.name = "StaticBoxBatch_%02d" % batch_index
		batch_node.multimesh = multimesh
		batch_node.material_override = material
		(batch["parent"] as Node3D).add_child(batch_node)
		batch_index += 1
	static_box_batches.clear()

func _get_box_mesh(dimensions: Vector3) -> BoxMesh:
	var key := "%.3f|%.3f|%.3f" % [dimensions.x, dimensions.y, dimensions.z]
	if not box_mesh_cache.has(key):
		var mesh := BoxMesh.new()
		mesh.size = dimensions
		box_mesh_cache[key] = mesh
	return box_mesh_cache[key] as BoxMesh

func _get_box_shape(dimensions: Vector3) -> BoxShape3D:
	var key := "%.3f|%.3f|%.3f" % [dimensions.x, dimensions.y, dimensions.z]
	if not box_shape_cache.has(key):
		var shape := BoxShape3D.new()
		shape.size = dimensions
		box_shape_cache[key] = shape
	return box_shape_cache[key] as BoxShape3D

func _visual_box(node_name: String, location: Vector3, dimensions: Vector3, tint: Color, roughness: float) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	mesh_instance.position = location
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _get_material(tint, 0.0, roughness)
	return mesh_instance

func _visual_sphere(node_name: String, location: Vector3, radius: float, tint: Color) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	mesh_instance.position = location
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 8
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _get_material(tint, 0.0, 0.42)
	return mesh_instance

func _visual_cylinder(node_name: String, location: Vector3, radius: float, height: float, tint: Color, roughness: float) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	mesh_instance.position = location
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _get_material(tint, 0.0, roughness)
	return mesh_instance

func _add_cylinder(node_name: String, location: Vector3, radius: float, height: float, tint: Color, solid: bool, roughness: float) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	mesh_instance.position = location
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _get_material(tint, 0.48, roughness)
	if solid:
		var body := StaticBody3D.new()
		body.name = node_name
		body.position = location
		body.collision_layer = 1
		var collision := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = radius
		shape.height = height
		collision.shape = shape
		body.add_child(collision)
		body.add_child(mesh_instance)
		add_child(body)
	else:
		add_child(mesh_instance)

func _add_label(text_value: String, location: Vector3, font_size: int, color_value: Color) -> void:
	var label := Label3D.new()
	label.text = text_value
	label.position = location
	label.font_size = font_size
	label.pixel_size = 0.006
	label.modulate = color_value
	label.outline_size = 8
	label.outline_modulate = Color("333d3a")
	add_child(label)

func _get_material(tint: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var key := "%s_%.2f_%.2f" % [tint.to_html(true), metallic, roughness]
	if not material_cache.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = tint
		material.metallic = metallic
		material.roughness = roughness
		if tint.a < 1.0:
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material_cache[key] = material
	return material_cache[key]




func _build_interactables() -> void:
	if not tutorial_mode:
		_add_label("A 架｜12 盒", Vector3(-7.0, 2.45, -1.0), 25, Color("f2e8cf"))
		_add_label("B 架｜8 盒", Vector3(-5.0, 2.45, -1.0), 25, Color("f2e8cf"))
		var employee := SUPERMARKET_EMPLOYEE_SCENE.instantiate() as SupermarketEmployee
		employee.name = "SupermarketEmployee_ShelfA"
		# The shelf problem giver stands in the real aisle between stocked racks.
		employee.position = Vector3(-6.0, 0.0, -1.0)
		employee.additional_questions = []
		add_child(employee)
		var drink_employee := SUPERMARKET_EMPLOYEE_SCENE.instantiate() as SupermarketEmployee
		drink_employee.name = "SupermarketEmployee_Drinks"
		drink_employee.npc_name = "冷藏區員工・小周"
		drink_employee.introduction = "我剛把幾罐飲料從一層移到另一層，想核對冷藏櫃的總數。"
		drink_employee.question = "冷藏櫃 A 有 18 罐飲品、B 有 14 罐飲品。把部分飲品從 B 移到 A 後，B 剩 9 罐。A 現在有幾罐？"
		drink_employee.correct_answer = "23"
		drink_employee.hint = "先算移動前的總數；從一櫃拿出的飲料會放到另一櫃。"
		drink_employee.correct_feedback = "答對了！總數 18＋14＝32，A 櫃有 32－9＝23 罐。"
		drink_employee.incorrect_feedback = "想想移動前後飲料有沒有離開冷藏櫃，或只是換了位置。"
		drink_employee.problem_id = "sum_invariant_reallocation_drinks"
		drink_employee.additional_questions = []
		drink_employee.position = Vector3(17.3, 0.0, -10.2)
		add_child(drink_employee)
	var flashlight_pickup := PICKUP_SCENE.instantiate() as InventoryPickup
	flashlight_pickup.name = "FlashlightPickup"
	flashlight_pickup.pickup_id = "flashlight_start"
	flashlight_pickup.item_id = "flashlight"
	flashlight_pickup.item_name = "手電筒"
	flashlight_pickup.item_color = Color("c5c9b8")
	flashlight_pickup.position = Vector3(-1.0, 0.45, 8.4)
	add_child(flashlight_pickup)

	var key_pickup := PICKUP_SCENE.instantiate() as InventoryPickup
	key_pickup.name = "StaffKeyPickup"
	key_pickup.pickup_id = "staff_key_start"
	key_pickup.item_id = "staff_key"
	key_pickup.item_name = "員工鑰匙"
	key_pickup.item_color = Color("d8ae4e")
	# Place the key deeper in the store so the player must navigate back to the staff door.
	key_pickup.position = Vector3(-10.4, 0.42, 8.8)
	add_child(key_pickup)
	var map_pickup := PICKUP_SCENE.instantiate() as InventoryPickup
	map_pickup.name = "PaperMapPickup"
	map_pickup.pickup_id = "paper_map_start"
	map_pickup.item_id = "paper_map"
	map_pickup.item_name = "紙本地圖"
	map_pickup.item_color = Color("d9d2b8")
	map_pickup.position = Vector3(1.1, 0.42, 5.0)
	add_child(map_pickup)
	var snack_data := [
		["chocolate_01", "chocolate", "巧克力", Color("56372d"), 10, Vector3(-6.4, 0.45, 8.0)],
		["cookie_01", "cookie", "餅乾", Color("c99755"), 15, Vector3(7.6, 0.45, 10.7)],
		["riceball_01", "riceball", "飯糰", Color("eee8d5"), 20, Vector3(-6.2, 0.45, -9.0)],
		["energy_bar_01", "energy_bar", "能量棒", Color("c85a42"), 30, Vector3(9.8, 0.45, -5.4)]
	]
	for entry in snack_data:
		var snack := PICKUP_SCENE.instantiate() as InventoryPickup
		snack.name = String(entry[0])
		snack.pickup_id = String(entry[0])
		snack.item_id = String(entry[1])
		snack.item_name = String(entry[2])
		snack.item_color = entry[3]
		snack.snack_san_restore = int(entry[4])
		snack.position = entry[5]
		add_child(snack)
	if not tutorial_mode and not managed_zone:
		_build_city_npcs()

func _build_city_npcs() -> void:
	var resident_dialogues: Array[Dictionary] = [
		{"speaker": "林阿姨｜社區志工", "text": "要往前走的話，沿著地上的小光點到街口就好。行人走人行道，過路口記得看斑馬線。"},
		{"speaker": "主角", "text": "我正在找這一帶的線索，也想看看生活裡的數量變化。"},
		{"speaker": "林阿姨｜社區志工", "text": "像把幾本書從一個書架搬到另一個，這邊增加、那邊同樣減少，全部的書還是那些。"},
		{"speaker": "主角", "text": "了解了，要把兩邊一起看，總數才不會被其中一邊的變化誤導。"}
	]
	var student_dialogues: Array[Dictionary] = [
		{"speaker": "阿哲｜附近學生", "text": "你也聽見超市那邊有人喊『快吃三色豆!!!』嗎？我差點以為是廣播。"},
		{"speaker": "主角", "text": "那可能不是廣播。你有看到什麼奇怪的影子嗎？"},
		{"speaker": "阿哲｜附近學生", "text": "只在燈閃的時候看見一團彩色的東西。要是遇到怪物，先記住退路和能躲的地方。"},
		{"speaker": "主角", "text": "我會先保持距離，留意周圍，再找安全的路線離開。"}
	]
	var guard_dialogues: Array[Dictionary] = [
		{"speaker": "周先生｜夜班警衛", "text": "這幾個路口的燈是我巡檢的。地上的光點會帶你走到下一個有人值守的位置。"},
		{"speaker": "主角", "text": "如果那個異常的世界又出現了呢？"},
		{"speaker": "周先生｜夜班警衛", "text": "先別慌，找遮蔽物或置物櫃避開追逐。回到安全室也能恢復 SAN，但記得親自操作設備存檔。"},
		{"speaker": "主角", "text": "我記下來了。準備好後，我會再往下一個區域走。"}
	]
	var npc_data := [
		{"id": "StreetNPC_Lin", "name": "林阿姨", "order": 0, "position": Vector3(9.0, 0.0, 26.0), "turns": resident_dialogues},
		{"id": "StreetNPC_Zhe", "name": "阿哲", "order": 1, "position": Vector3(-9.0, 0.0, 55.0), "turns": student_dialogues},
		{"id": "StreetNPC_Zhou", "name": "周先生", "order": 2, "position": Vector3(9.0, 0.0, 70.0), "turns": guard_dialogues}
	]
	for data in npc_data:
		var npc := CITY_NPC_SCENE.instantiate() as CityStreetNPC
		npc.name = String(data["id"])
		npc.npc_name = String(data["name"])
		npc.route_order = int(data["order"])
		npc.dialogue_turns = data["turns"]
		npc.position = data["position"]
		add_child(npc)
		city_route_npcs.append(npc)
	city_route_index = 0

func advance_city_route(completed_npc: Node) -> void:
	if city_route_index >= city_route_npcs.size() or city_route_npcs[city_route_index] != completed_npc:
		return
	city_route_index += 1
	var map_state := get_node("/root/WorldMap") as MapProgress
	if city_route_index < city_route_npcs.size():
		var next_npc := city_route_npcs[city_route_index] as CityStreetNPC
		map_state.set_objective("社區街道：與%s交談" % next_npc.npc_name, next_npc.global_position)
	else:
		map_state.set_objective("街區對話已完成", Vector3(0.0, 0.0, 64.0))

func _build_safe_rooms() -> void:
	var configs := [
		{"id": "safe_room_front", "label": "前區安全室", "center": Vector3(-15.4, 0.0, -10.2)},
		{"id": "safe_room_back", "label": "後區安全室", "center": Vector3(15.2, 0.0, 9.6)}
	]
	for config in configs:
		var center: Vector3 = config["center"]
		var room := Area3D.new()
		room.name = String(config["id"])
		room.set_script(SAFE_ROOM_SCRIPT)
		room.set("room_id", String(config["id"]))
		room.set("display_name", String(config["label"]))
		var zone_shape := CollisionShape3D.new()
		var zone_box := BoxShape3D.new()
		zone_box.size = Vector3(5.2, 3.0, 4.6)
		zone_shape.shape = zone_box
		zone_shape.position.y = 1.5
		room.add_child(zone_shape)
		room.position = center
		add_child(room)
		_add_box("SafeRoomBackWall", center + Vector3(0.0, 1.35, -2.3), Vector3(5.2, 2.7, 0.18), Color("d6c5a1"), true)
		_add_box("SafeRoomLeftWall", center + Vector3(-2.6, 1.35, 0.0), Vector3(0.18, 2.7, 4.6), Color("c7b88f"), true)
		_add_box("SafeRoomRightWall", center + Vector3(2.6, 1.35, 0.0), Vector3(0.18, 2.7, 4.6), Color("c7b88f"), true)
		_add_box("SafeRoomMat", center + Vector3(0.0, 0.04, 0.0), Vector3(4.7, 0.06, 4.0), Color("82917b"), false)
		var warm := OmniLight3D.new()
		warm.position = center + Vector3(0.0, 2.2, 0.0)
		warm.light_color = Color("ffd69a")
		warm.light_energy = 1.5
		warm.omni_range = 7.0
		add_child(warm)
		var save_device := SAVE_DEVICE_SCENE.instantiate() as Area3D
		save_device.name = "SaveDevice_" + String(config["id"])
		save_device.position = center + Vector3(0.0, 0.25, -0.7)
		add_child(save_device)
		_add_box("SafeRoomConsole", center + Vector3(0.0, 0.48, -0.7), Vector3(0.72, 0.9, 0.42), Color("53655a"), false)






func _build_hiding_spots() -> void:
	var positions: Array[Vector3] = [
		Vector3(17.0, 0.0, 10.0), Vector3(17.0, 0.0, 3.0),
		Vector3(17.0, 0.0, -4.5), Vector3(17.0, 0.0, -11.0),
		Vector3(10.5, 0.0, -11.0), Vector3(5.0, 0.0, -11.0),
		Vector3(-10.0, 0.0, -11.0), Vector3(-16.0, 0.0, -8.0),
		Vector3(-16.0, 0.0, 4.0), Vector3(-18.0, 0.0, 10.0)
	]
	for index in range(positions.size()):
		var spot := HIDING_SPOT_SCENE.instantiate() as HidingSpot
		spot.name = "HidingSpot_%02d" % (index + 1)
		spot.spot_id = "supermarket_hide_%02d" % (index + 1)
		spot.display_name = "收銀台低矮遮蔽處" if index == 0 else "置物櫃"
		if index == 0:
			spot.crawl_shelter = true
			spot.monster_can_find_player = false
		spot.position = positions[index]
		add_child(spot)

func _build_map_region() -> void:
	var region := Area3D.new()
	region.name = "SupermarketExplorationRegion"
	region.set_script(MAP_REGION_SCRIPT)
	region.set("region_id", "supermarket")
	var collision := CollisionShape3D.new()
	var bounds := BoxShape3D.new()
	bounds.size = Vector3(48.0, 3.0, 96.0)
	collision.shape = bounds
	collision.position.y = 1.5
	region.add_child(collision)
	region.position.z = 34.0
	add_child(region)


func _build_test_monster() -> void:
	var monster := TEST_MONSTER_SCENE.instantiate() as MonsterAI
	monster.name = "ThreeBeanMonster"
	monster.position = Vector3(0.0, 0.05, -9.0)
	monster.start_dormant = tutorial_mode
	add_child(monster)
