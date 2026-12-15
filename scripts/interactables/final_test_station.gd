extends GameInteractable

var controller: Node

func _ready() -> void:
	super._ready()
	interaction_range = 2.3
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 1.05
	collision.shape = shape
	collision.position.y = 0.9
	add_child(collision)
	_box(Vector3(0, 0.12, 0), Vector3(1.1, 0.24, 1.1), Color("515b59"))
	_box(Vector3(0, 0.85, 0), Vector3(0.34, 1.35, 0.34), Color("65736b"))
	_box(Vector3(0, 1.6, 0), Vector3(1.05, 0.65, 0.18), Color("d3bb70"))
	var beacon := OmniLight3D.new()
	beacon.position.y = 1.8
	beacon.light_color = Color("ffd064")
	beacon.light_energy = 1.0
	beacon.omni_range = 4.0
	add_child(beacon)
	var label := Label3D.new()
	label.text = "測驗點"
	label.position.y = 2.25
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 32
	label.pixel_size = 0.009
	label.outline_size = 5
	add_child(label)

func _box(at: Vector3, dimensions: Vector3, tint: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.position = at
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	visual.material_override = material
	add_child(visual)

func get_map_marker_label() -> String:
	return "中央測驗點"

func get_map_marker_kind() -> String:
	return "important"

func get_interaction_prompt(_actor: Node) -> String:
	return "E 開始純測驗"

func interact(actor: Node) -> void:
	if is_instance_valid(controller):
		controller.call("open_station", actor)

