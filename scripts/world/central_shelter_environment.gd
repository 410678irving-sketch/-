extends Node3D
class_name CentralShelterEnvironment

const SAVE_DEVICE_SCENE := preload("res://scenes/interactables/save_device.tscn")
const SAFE_ROOM_SCRIPT := preload("res://scripts/safe_rooms/safe_room_area.gd")
const ZONE_TRIGGER_SCRIPT := preload("res://scripts/world/zone_transition_trigger.gd")
const MAP_REGION_SCRIPT := preload("res://scripts/map/region_reveal_area.gd")

@export var managed_zone := false

func _ready() -> void:
	_build_shelter()
	_build_safe_room()
	_build_map_region()
	_add_transition("community_center", "central_shelter", Vector3(104.0, 0.0, 120.4), Vector3(12.0, 3.2, 1.5), Vector3.BACK)
	var map_state := get_node_or_null("/root/WorldMap") as MapProgress
	if is_instance_valid(map_state):
		map_state.set_objective("中央避難所：啟動四區綜合挑戰", Vector3(104.0, 0.0, 143.5))

func _build_shelter() -> void:
	_add_box("CentralShelterGround", Vector3(104.0, -0.22, 150.0), Vector3(64.0, 0.44, 64.0), Color("77786f"), true)
	_add_box("CentralShelterRoad", Vector3(104.0, 0.012, 150.0), Vector3(9.0, 0.025, 64.0), Color("353e40"), false)
	for index in range(10):
		_add_box("ShelterRoadDivider_%02d" % index, Vector3(104.0, 0.04, 124.0 + float(index) * 5.2), Vector3(0.15, 0.025, 2.2), Color("d1b98c"), false)
	# A covered public avenue leads from the district gate to a clearly marked
	# command building; the approach and district seam overlap by two metres.
	_add_box("ShelterApproachCanopy", Vector3(104.0, 4.5, 131.0), Vector3(11.0, 0.3, 13.0), Color("53635d"), false)
	_add_box("ShelterApproachPostLeft", Vector3(99.0, 2.2, 131.0), Vector3(0.35, 4.4, 12.0), Color("69756c"), true)
	_add_box("ShelterApproachPostRight", Vector3(109.0, 2.2, 131.0), Vector3(0.35, 4.4, 12.0), Color("69756c"), true)
	_add_box("CentralCommandFoundation", Vector3(104.0, 0.15, 151.0), Vector3(24.0, 0.3, 18.0), Color("5d655e"), false)
	_add_box("CentralCommandBackWall", Vector3(104.0, 4.0, 160.0), Vector3(24.0, 8.0, 0.45), Color("777d74"), true)
	_add_box("CentralCommandWestWall", Vector3(92.0, 4.0, 151.0), Vector3(0.45, 8.0, 18.0), Color("777d74"), true)
	_add_box("CentralCommandEastWall", Vector3(116.0, 4.0, 151.0), Vector3(0.45, 8.0, 18.0), Color("777d74"), true)
	_add_box("CentralCommandFrontWest", Vector3(97.0, 4.0, 142.0), Vector3(10.0, 8.0, 0.45), Color("777d74"), true)
	_add_box("CentralCommandFrontEast", Vector3(111.0, 4.0, 142.0), Vector3(10.0, 8.0, 0.45), Color("777d74"), true)
	_add_box("CentralCommandDoorHeader", Vector3(104.0, 7.4, 142.0), Vector3(4.0, 1.2, 0.45), Color("777d74"), true)
	_add_box("CentralCommandRoof", Vector3(104.0, 8.2, 151.0), Vector3(24.8, 0.42, 18.8), Color("414b48"), false)
	_add_box("CentralCommandSignboard", Vector3(104.0, 8.95, 141.7), Vector3(10.0, 0.9, 0.22), Color("354941"), false)
	_add_label("CentralCommandSign", "零號避難中心", Vector3(104.0, 8.9, 141.55), Color("f0e4c7"))
	_add_box("FinalChallengeDais", Vector3(104.0, 0.24, 148.0), Vector3(8.0, 0.48, 4.0), Color("928261"), false)
	_add_box("TerminalBase", Vector3(104.0, 0.85, 146.7), Vector3(2.6, 1.7, 0.6), Color("45524d"), false)
	_add_box("TerminalScreen", Vector3(104.0, 2.05, 146.42), Vector3(2.2, 0.9, 0.12), Color("9db49e"), false, true)
	_add_label("TerminalPrompt", "四區資料整合台　／　E 啟動", Vector3(104.0, 2.2, 146.3), Color("f0e7cb"))
	for side in [-1.0, 1.0]:
		var light := OmniLight3D.new()
		light.name = "CentralHallWarmLight"
		light.position = Vector3(104.0 + side * 8.0, 5.8, 149.0)
		light.light_color = Color("f3d5a2")
		light.light_energy = 1.05
		light.omni_range = 13.0
		add_child(light)
	_add_box("ShelterSouthWall", Vector3(104.0, 1.7, 182.0), Vector3(64.0, 3.4, 0.45), Color("56615c"), true)
	_add_box("ShelterEastWall", Vector3(136.0, 1.7, 150.0), Vector3(0.45, 3.4, 64.0), Color("56615c"), true)
	_add_box("ShelterWestWall", Vector3(72.0, 1.7, 150.0), Vector3(0.45, 3.4, 64.0), Color("56615c"), true)
	_add_box("ShelterNorthWallWest", Vector3(83.0, 1.7, 118.0), Vector3(22.0, 3.4, 0.45), Color("56615c"), true)
	_add_box("ShelterNorthWallEast", Vector3(125.0, 1.7, 118.0), Vector3(22.0, 3.4, 0.45), Color("56615c"), true)

func _build_safe_room() -> void:
	var center := Vector3(126.0, 0.0, 153.0)
	var area := Area3D.new()
	area.name = "central_safe_room"
	area.set_script(SAFE_ROOM_SCRIPT)
	area.set("room_id", "central_safe_room")
	area.set("display_name", "中央避難所主安全室")
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(5.0, 3.0, 5.0)
	shape_node.shape = shape
	shape_node.position.y = 1.5
	area.add_child(shape_node)
	area.position = center
	add_child(area)
	_add_box("CentralSafeBackWall", center + Vector3(2.5, 1.5, 0.0), Vector3(0.2, 3.0, 5.0), Color("d8c9a8"), true)
	for side in [-1.0, 1.0]:
		_add_box("CentralSafeSideWall", center + Vector3(0.0, 1.5, side * 2.5), Vector3(5.0, 3.0, 0.2), Color("d3c6ae"), true)
	_add_box("CentralSafeFloor", center + Vector3(0.0, 0.04, 0.0), Vector3(4.8, 0.08, 4.8), Color("87917a"), false)
	var light := OmniLight3D.new()
	light.name = "CentralSafeWarmLight"
	light.position = center + Vector3(0.0, 2.35, 0.0)
	light.light_color = Color("ffddb0")
	light.light_energy = 1.4
	light.omni_range = 7.0
	add_child(light)
	var device: Node = SAVE_DEVICE_SCENE.instantiate()
	device.name = "SaveDevice_CentralSafeRoom"
	device.position = center + Vector3(-1.3, 0.0, 0.0)
	add_child(device)

func _build_map_region() -> void:
	var region := Area3D.new()
	region.name = "CentralShelterExplorationRegion"
	region.set_script(MAP_REGION_SCRIPT)
	region.set("region_id", "central_shelter")
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(62.0, 4.0, 62.0)
	shape_node.shape = shape
	shape_node.position = Vector3(104.0, 1.0, 150.0)
	region.add_child(shape_node)
	add_child(region)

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

func _add_box(node_name: String, at: Vector3, dimensions: Vector3, tint: Color, solid: bool, emissive := false) -> void:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var visual := MeshInstance3D.new()
	visual.name = node_name
	visual.mesh = mesh
	visual.material_override = _material(tint, emissive)
	if solid:
		var body := StaticBody3D.new()
		body.name = node_name + "Body"
		body.position = at
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = dimensions
		shape_node.shape = shape
		body.add_child(shape_node)
		visual.position = Vector3.ZERO
		body.add_child(visual)
		add_child(body)
	else:
		visual.position = at
		add_child(visual)

func _add_label(node_name: String, text: String, at: Vector3, tint: Color) -> void:
	var label := Label3D.new()
	label.name = node_name
	label.text = text
	label.position = at
	label.font_size = 26
	label.pixel_size = 0.01
	label.modulate = tint
	label.outline_size = 5
	add_child(label)

func _material(tint: Color, emissive := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.72
	if emissive:
		material.emission_enabled = true
		material.emission = tint
		material.emission_energy_multiplier = 0.5
	return material
