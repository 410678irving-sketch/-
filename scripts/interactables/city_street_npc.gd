extends GameInteractable
class_name CityStreetNPC

@export var npc_name := "街區居民"
@export var route_order := 0
@export var dialogue_turns: Array[Dictionary] = []

var dialogue_completed := false

func _ready() -> void:
	super._ready()
	_build_appearance()

func get_interaction_prompt(_actor: Node) -> String:
	return "E 與%s交談" % npc_name

func get_map_marker_label() -> String:
	return npc_name

func get_map_marker_kind() -> String:
	return "npc"

func get_dialogue_turns() -> Array[Dictionary]:
	return dialogue_turns

func interact(actor: Node) -> void:
	if actor.has_method("open_npc_dialogue"):
		actor.call("open_npc_dialogue", self)

func mark_dialogue_completed() -> void:
	dialogue_completed = true

func _build_appearance() -> void:
	var visuals := Node3D.new()
	visuals.name = "StreetResidentVisuals"
	add_child(visuals)
	var skin := _material(Color("c99d7c"), 0.0, 0.9)
	var coat_color := Color("607762") if route_order == 0 else Color("536980") if route_order == 1 else Color("796955")
	var coat := _material(coat_color, 0.0, 0.82)
	var shirt := _material(Color("d8d4c7"), 0.0, 0.86)
	var trousers := _material(Color("343d3b"), 0.0, 0.9)
	var hair := _material(Color("292b29"), 0.0, 0.95)
	_add_box(visuals, "CoatBody", Vector3(0.58, 0.98, 0.34), Vector3(0.0, 1.18, 0.0), coat)
	_add_box(visuals, "ShirtFront", Vector3(0.27, 0.68, 0.035), Vector3(0.0, 1.2, -0.19), shirt)
	_add_box(visuals, "Trousers", Vector3(0.42, 0.9, 0.31), Vector3(0.0, 0.45, 0.0), trousers)
	_add_sphere(visuals, "Head", Vector3(0.0, 1.78, 0.0), Vector3(0.4, 0.45, 0.36), skin)
	_add_sphere(visuals, "Hair", Vector3(0.0, 1.96, 0.02), Vector3(0.42, 0.24, 0.39), hair)
	for side in [-1.0, 1.0]:
		_add_box(visuals, "Sleeve", Vector3(0.18, 0.72, 0.22), Vector3(side * 0.37, 1.18, 0.0), coat)
		_add_box(visuals, "Hand", Vector3(0.14, 0.16, 0.16), Vector3(side * 0.39, 0.81, -0.02), skin)
	var nameplate := Label3D.new()
	nameplate.name = "StreetNPCName"
	nameplate.text = npc_name
	nameplate.position = Vector3(0.0, 2.48, 0.0)
	nameplate.font_size = 24
	nameplate.pixel_size = 0.008
	nameplate.modulate = Color("f1ead9")
	nameplate.outline_size = 5
	visuals.add_child(nameplate)

func _add_box(parent: Node3D, node_name: String, dimensions: Vector3, location: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = location
	instance.material_override = material
	parent.add_child(instance)

func _add_sphere(parent: Node3D, node_name: String, location: Vector3, dimensions: Vector3, material: Material) -> void:
	var instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	instance.name = node_name
	instance.mesh = mesh
	instance.position = location
	instance.scale = dimensions
	instance.material_override = material
	parent.add_child(instance)

func _material(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material
