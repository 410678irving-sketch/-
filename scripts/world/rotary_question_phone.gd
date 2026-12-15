extends GameInteractable
class_name RotaryQuestionPhone

var overlay: Node
var visual_root: Node3D

func _ready() -> void:
	interaction_range = 2.2
	super._ready()
	_build_phone()
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.42
	shape.shape = sphere
	shape.position = Vector3(0.0, 0.82, 0.0)
	add_child(shape)

func get_map_marker_label() -> String:
	return "裡世界轉盤電話"

func get_map_marker_kind() -> String:
	return "objective"

func get_interaction_prompt(_actor: Node) -> String:
	return "E 接聽轉盤電話"

func interact(_actor: Node) -> void:
	if is_instance_valid(overlay) and overlay.has_method("receive_phone_call"):
		overlay.call("receive_phone_call", self)

func _build_phone() -> void:
	visual_root = Node3D.new()
	visual_root.name = "RotaryPhoneStand"
	visual_root.position.y = 0.68
	add_child(visual_root)
	var base_mat := _mat(Color("241e22"), 0.36, 0.28)
	var brass_mat := _mat(Color("a17a43"), 0.72, 0.24)
	var bakelite := _mat(Color("100e12"), 0.18, 0.22)
	_box(Vector3(0.0, -0.30, 0.0), Vector3(0.14, 0.82, 0.14), _mat(Color("343638"), 0.62, 0.35))
	_box(Vector3(0.0, -0.72, 0.0), Vector3(0.42, 0.08, 0.34), _mat(Color("343638"), 0.62, 0.35))
	var base := _box(Vector3(0.0, 0.18, 0.0), Vector3(0.52, 0.22, 0.43), base_mat)
	base.name = "BakelitePhoneBase"
	var rotary := _cylinder(Vector3(0.0, 0.32, 0.0), 0.15, 0.045, brass_mat)
	rotary.name = "BrassRotaryDial"
	rotary.rotation.x = -0.18
	var center := _cylinder(Vector3(0.0, 0.35, 0.0), 0.042, 0.05, bakelite)
	center.name = "DialCenter"
	center.rotation.x = -0.18
	for n in range(10):
		var angle := TAU * float(n) / 10.0
		var key := _cylinder(Vector3(cos(angle) * 0.102, 0.366, sin(angle) * 0.102), 0.017, 0.032, bakelite)
		key.rotation.x = -0.18
		key.name = "DialHole_%02d" % n
	var handset := _box(Vector3(0.0, 0.52, -0.14), Vector3(0.48, 0.075, 0.09), bakelite)
	handset.name = "TelephoneHandset"
	for side in [-1.0, 1.0]:
		var earpiece := _cylinder(Vector3(side * 0.23, 0.52, -0.14), 0.07, 0.07, bakelite)
		earpiece.rotation.z = PI * 0.5
	var cord := MeshInstance3D.new()
	var cord_mesh := CylinderMesh.new()
	cord_mesh.top_radius = 0.012
	cord_mesh.bottom_radius = 0.012
	cord_mesh.height = 0.24
	cord.mesh = cord_mesh
	cord.position = Vector3(0.22, 0.40, -0.07)
	cord.rotation.z = -0.5
	cord.material_override = brass_mat
	visual_root.add_child(cord)

func _box(at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = at
	node.material_override = material
	visual_root.add_child(node)
	return node

func _cylinder(at: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	node.mesh = mesh
	node.position = at
	node.material_override = material
	visual_root.add_child(node)
	return node

func _mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material
