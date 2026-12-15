extends GameInteractable
class_name LockedDoor

@export var required_key_id := "staff_key"
@export var door_name := "員工通道"

@onready var door_hinge: Node3D = $DoorHinge
@onready var door_panel: MeshInstance3D = $DoorHinge/DoorPanel
@onready var blocking_shape: CollisionShape3D = $DoorHinge/DoorBody/CollisionShape3D
var is_open := false
var is_unlocked := false

func _ready() -> void:
	super._ready()
	_build_door_details()

func _build_door_details() -> void:
	var steel := _door_material(Color("46534e"), 0.72, 0.32)
	var trim := _door_material(Color("c6a45d"), 0.65, 0.3)
	var paint := _door_material(Color("d8d8c8"), 0.0, 0.7)
	_add_door_box("SafetyStripe", Vector3(0.105, -0.82, 0.0), Vector3(0.018, 0.16, 2.22), trim, door_panel)
	_add_door_box("DoorHandlePlate", Vector3(0.11, -0.08, 0.87), Vector3(0.035, 0.42, 0.30), steel, door_panel)
	_add_door_box("DoorHandle", Vector3(0.14, -0.08, 0.87), Vector3(0.05, 0.055, 0.20), trim, door_panel)
	_add_door_box("KeypadHousing", Vector3(0.13, -0.38, 1.02), Vector3(0.07, 0.38, 0.27), steel, door_panel)
	var keypad_glass := _door_material(Color("92c4ad"), 0.15, 0.2)
	keypad_glass.emission_enabled = true
	keypad_glass.emission = Color("3f806c")
	keypad_glass.emission_energy_multiplier = 0.45
	_add_door_box("KeypadScreen", Vector3(0.17, -0.31, 1.02), Vector3(0.018, 0.09, 0.19), keypad_glass, door_panel)
	for button_index in range(3):
		_add_door_box("KeypadButton", Vector3(0.17, -0.45 - button_index * 0.075, 1.02), Vector3(0.02, 0.035, 0.045), trim if button_index == 0 else paint, door_panel)
	for hinge_y in [-1.18, 0.0, 1.18]:
		_add_door_box("HingeStrap", Vector3(0.105, hinge_y, -1.19), Vector3(0.035, 0.2, 0.22), steel, door_panel)
		_door_cylinder("HingeBarrel", 0.048, 0.24, trim, Vector3(0.0, hinge_y, -1.31), door_panel)
	var label := Label3D.new()
	label.name = "StaffOnlyDoorLabel"
	label.text = "員工專用  •  STAFF ONLY"
	label.position = Vector3(0.11, 0.72, 0.0)
	label.rotation.y = -PI * 0.5
	label.font_size = 28
	label.pixel_size = 0.008
	label.modulate = Color("fff0c7")
	label.outline_size = 5
	door_panel.add_child(label)
	for side in [-1.0, 1.0]:
		var bolt := _door_cylinder("DoorBolt", 0.045, 0.025, trim, Vector3(0.11, 1.52, side * 1.0), door_panel)
		bolt.rotation.z = PI * 0.5

func _add_door_box(node_name: String, location: Vector3, dimensions: Vector3, material: Material, parent: Node3D) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = location
	instance.material_override = material
	parent.add_child(instance)
	return instance

func _door_cylinder(node_name: String, radius: float, height: float, material: Material, location: Vector3, parent: Node3D) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = location
	instance.material_override = material
	parent.add_child(instance)
	return instance

func _door_material(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material

func get_interaction_prompt(actor: Node) -> String:
	if is_open:
		return "E 關閉：%s" % door_name
	if is_unlocked:
		return "E 開啟：%s" % door_name
	var actor_inventory := actor.get("inventory") as PlayerInventory
	if actor_inventory and actor_inventory.has_item(required_key_id):
		return "E 使用鑰匙開啟：%s" % door_name
	return "E 互動：%s（需要鑰匙）" % door_name

func get_map_marker_label() -> String:
	return door_name

func get_map_marker_kind() -> String:
	return "door"

func get_interaction_cutscene(actor: Node) -> Dictionary:
	if is_open:
		return {"kind": "door_close", "title": door_name, "tool": "門把"}
	if is_unlocked:
		return {"kind": "door_open", "title": door_name, "tool": "門把"}
	var actor_inventory := actor.get("inventory") as PlayerInventory
	if actor_inventory and actor_inventory.has_item(required_key_id):
		return {"kind": "door_unlock", "title": door_name, "tool": "員工鑰匙"}
	return {}

func interact(actor: Node) -> void:
	if is_open:
		_set_open_state(false, true)
		actor.call("show_notice", "%s已關閉。" % door_name)
		return
	var actor_inventory := actor.get("inventory") as PlayerInventory
	var used_key := false
	if not is_unlocked:
		if not actor_inventory or not actor_inventory.has_item(required_key_id):
			actor.call("show_notice", "這扇門上鎖了，需要員工鑰匙。")
			return
		if not actor_inventory.remove_item(required_key_id):
			return
		is_unlocked = true
		used_key = true
	_set_open_state(true, true)
	actor.call("show_notice", "%s已開啟。%s" % [door_name, "員工鑰匙已使用並收起。" if used_key else ""])

func set_open(value: bool) -> void:
	_set_open_state(value, false)

func _set_open_state(value: bool, animate: bool) -> void:
	is_open = value
	if blocking_shape:
		blocking_shape.set_deferred("disabled", false)
	if not door_panel or not door_hinge:
		return
	door_panel.visible = true
	var target_angle := deg_to_rad(-88.0) if value else 0.0
	if not animate:
		door_hinge.rotation.y = target_angle
		return
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(door_hinge, "rotation:y", target_angle, 0.9)
