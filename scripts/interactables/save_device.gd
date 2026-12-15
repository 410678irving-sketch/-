extends GameInteractable
class_name SaveDevice

func get_map_marker_label() -> String:
	return "存檔設備"

func get_map_marker_kind() -> String:
	return "save"

func get_interaction_cutscene(actor: Node) -> Dictionary:
	if not bool(actor.get("is_in_safe_room")):
		return {}
	return {"kind": "operate_console", "title": "安全記錄設備", "tool": "記錄終端"}

func _ready() -> void:
	super._ready()
	_build_console_details()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.9, 1.2, 0.8)
	shape.shape = box
	shape.position.y = 0.6
	add_child(shape)

func _build_console_details() -> void:
	var casing := _console_material(Color("43554e"), 0.54, 0.4)
	var trim := _console_material(Color("b5a16c"), 0.58, 0.34)
	var screen_material := _console_material(Color("80c5aa"), 0.12, 0.22)
	screen_material.emission_enabled = true
	screen_material.emission = Color("3d9a75")
	screen_material.emission_energy_multiplier = 0.8
	_add_console_box("SaveConsoleFace", Vector3(0.0, 0.63, 0.235), Vector3(0.68, 0.75, 0.055), casing)
	_add_console_box("SaveScreenFrame", Vector3(0.0, 0.91, 0.272), Vector3(0.55, 0.30, 0.025), trim)
	_add_console_box("SaveScreen", Vector3(0.0, 0.91, 0.289), Vector3(0.48, 0.23, 0.016), screen_material)
	var screen_label := Label3D.new()
	screen_label.text = "SAFE\nSAVE"
	screen_label.position = Vector3(0.0, 0.91, 0.304)
	screen_label.rotation.y = PI
	screen_label.font_size = 18
	screen_label.pixel_size = 0.006
	screen_label.modulate = Color("e3ffe9")
	screen_label.outline_size = 3
	add_child(screen_label)
	for row in range(2):
		for column in range(3):
			var button_material: Material = trim
			if row != 0 or column != 1:
				button_material = _console_material(Color("5a6c62"), 0.48, 0.42)
			_add_console_box("SaveKey", Vector3(-0.16 + column * 0.16, 0.62 - row * 0.13, 0.273), Vector3(0.09, 0.075, 0.025), button_material)
	var status_material := _console_material(Color("a5d287"), 0.0, 0.3)
	status_material.emission_enabled = true
	status_material.emission = Color("7fcf63")
	status_material.emission_energy_multiplier = 0.75
	var status_light := SphereMesh.new()
	status_light.radius = 0.035
	status_light.height = 0.07
	_add_console_mesh("SaveStatusLight", status_light, Vector3(0.27, 1.04, 0.285), status_material)

func _add_console_box(node_name: String, location: Vector3, dimensions: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	_add_console_mesh(node_name, mesh, location, material)

func _add_console_mesh(node_name: String, mesh: Mesh, location: Vector3, material: Material) -> void:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = location
	instance.material_override = material
	add_child(instance)

func _console_material(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material

func get_interaction_prompt(actor: Node) -> String:
	return "E 使用安全記錄設備" if bool(actor.get("is_in_safe_room")) else "進入安全室後才能使用記錄設備"

func interact(actor: Node) -> void:
	if actor.has_method("open_save_menu"):
		actor.open_save_menu()
