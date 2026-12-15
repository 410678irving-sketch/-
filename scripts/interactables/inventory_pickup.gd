extends GameInteractable
class_name InventoryPickup

@export var item_id := "item"
@export var item_name := "道具"
@export var item_color := Color("d4b46c")
@export var pickup_id := ""
@export var snack_san_restore := 0

const SNACK_RESPAWN_SECONDS := 60.0

var pickup_shape: CollisionShape3D
var snack_respawn_left := 0.0
var snack_available := true

func _ready() -> void:
	super._ready()
	_build_pickup_visual()
	pickup_shape = get_node_or_null("CollisionShape3D") as CollisionShape3D
	get_node("/root/SaveSystem").call("register_pickup", self)

func _process(delta: float) -> void:
	if snack_respawn_left <= 0.0:
		return
	snack_respawn_left = maxf(0.0, snack_respawn_left - delta)
	if snack_respawn_left == 0.0:
		_respawn_snack()

func get_interaction_prompt(_actor: Node) -> String:
	return "E 拾取：%s" % item_name

func get_map_marker_label() -> String:
	return item_name

func get_map_marker_kind() -> String:
	return "pickup"

func interact(actor: Node) -> void:
	if snack_san_restore > 0 and not snack_available:
		return
	if actor.has_method("receive_item"):
		if not bool(actor.receive_item(item_id, item_name)):
			return
		if snack_san_restore > 0:
			_start_snack_respawn()
		else:
			queue_free()

func _start_snack_respawn() -> void:
	snack_available = false
	snack_respawn_left = SNACK_RESPAWN_SECONDS
	visible = false
	monitorable = false
	if pickup_shape:
		pickup_shape.set_deferred("disabled", true)
	remove_from_group("game_interactables")
	var map_state := get_node_or_null("/root/WorldMap") as MapProgress
	if map_state:
		map_state.unregister_interactive_marker(map_marker_id)

func _respawn_snack() -> void:
	snack_available = true
	visible = true
	monitorable = true
	if pickup_shape:
		pickup_shape.set_deferred("disabled", false)
	if not is_in_group("game_interactables"):
		add_to_group("game_interactables")
	var map_state := get_node_or_null("/root/WorldMap") as MapProgress
	if map_state:
		map_state.register_interactive_marker(map_marker_id, get_map_marker_label(), global_position, get_map_marker_kind())

func _build_pickup_visual() -> void:
	var collision := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.42
	collision.shape = sphere
	add_child(collision)
	if item_id == "paper_map":
		var map_sheet := _mesh_box(Vector3(0.58, 0.045, 0.42), item_color)
		map_sheet.position.y = 0.06
		add_child(map_sheet)
		var map_frame := _mesh_box(Vector3(0.48, 0.012, 0.32), Color("a88755"))
		map_frame.position = Vector3(0.0, 0.09, 0.0)
		add_child(map_frame)
		for line_x in [-0.16, 0.0, 0.16]:
			var map_line := _mesh_box(Vector3(0.012, 0.008, 0.23), Color("718276"))
			map_line.position = Vector3(line_x, 0.102, 0.0)
			add_child(map_line)
		for line_z in [-0.11, 0.0, 0.11]:
			var map_line := _mesh_box(Vector3(0.42, 0.008, 0.012), Color("718276"))
			map_line.position = Vector3(0.0, 0.104, line_z)
			add_child(map_line)
		var map_marker := _mesh_cylinder(0.035, 0.012, Color("b94f3c"))
		map_marker.position = Vector3(0.10, 0.114, -0.055)
		add_child(map_marker)
		_add_pickup_label("地圖", 0.36)
	elif snack_san_restore > 0:
		if item_id == "cookie":
			var cookie := _mesh_cylinder(0.19, 0.10, item_color)
			cookie.position.y = 0.09
			add_child(cookie)
			for chip_index in range(5):
				var angle := TAU * float(chip_index) / 5.0
				var chip := _mesh_cylinder(0.025, 0.012, Color("50362b"))
				chip.position = Vector3(cos(angle) * 0.10, 0.145, sin(angle) * 0.10)
				add_child(chip)
		elif item_id == "riceball":
			var rice := SphereMesh.new()
			rice.radius = 0.19
			rice.height = 0.34
			var rice_instance := MeshInstance3D.new()
			rice_instance.name = "RiceBall"
			rice_instance.mesh = rice
			rice_instance.position.y = 0.13
			rice_instance.scale = Vector3(1.0, 0.78, 0.72)
			rice_instance.material_override = _material(Color("ece7d5"))
			add_child(rice_instance)
			var nori := _mesh_box(Vector3(0.20, 0.13, 0.035), Color("202c29"))
			nori.position = Vector3(0.0, 0.11, -0.14)
			add_child(nori)
		else:
			var pack := _mesh_box(Vector3(0.42, 0.30, 0.28), item_color)
			pack.position.y = 0.12
			add_child(pack)
			var foil_top := _mesh_box(Vector3(0.44, 0.035, 0.30), Color("ded3b8"))
			foil_top.position = Vector3(0.0, 0.287, 0.0)
			add_child(foil_top)
			var wrapper_band := _mesh_box(Vector3(0.43, 0.085, 0.018), Color("f1dfae"))
			wrapper_band.position = Vector3(0.0, 0.13, -0.151)
			add_child(wrapper_band)
			var brand_mark := _mesh_box(Vector3(0.105, 0.105, 0.02), Color("813f36"))
			brand_mark.position = Vector3(-0.105, 0.13, -0.166)
			add_child(brand_mark)
			var wrapper_seal := _mesh_box(Vector3(0.46, 0.026, 0.018), Color("8d7556"))
			wrapper_seal.position = Vector3(0.0, -0.035, -0.151)
			add_child(wrapper_seal)
		_add_pickup_label(item_name, 0.5)
	elif item_id == "flashlight":
		var orientation := Vector3(PI * 0.5, 0.0, 0.0)
		var body := _mesh_cylinder(0.105, 0.40, Color("46545d"))
		body.position = Vector3(0.0, 0.09, 0.0)
		body.rotation = orientation
		add_child(body)
		var head := _mesh_cylinder(0.16, 0.13, Color("303b43"))
		head.position = Vector3(0.0, 0.09, -0.22)
		head.rotation = orientation
		add_child(head)
		var rim := _mesh_cylinder(0.17, 0.025, Color("bd9d5e"))
		rim.position = Vector3(0.0, 0.09, -0.30)
		rim.rotation = orientation
		add_child(rim)
		var lens := _mesh_cylinder(0.125, 0.018, Color("f5df9b"))
		lens.position = Vector3(0.0, 0.09, -0.322)
		lens.rotation = orientation
		if lens.material_override is StandardMaterial3D:
			(lens.material_override as StandardMaterial3D).emission_enabled = true
			(lens.material_override as StandardMaterial3D).emission = Color("d5ae54")
			(lens.material_override as StandardMaterial3D).emission_energy_multiplier = 0.6
		add_child(lens)
		for grip_index in range(3):
			var grip := _mesh_cylinder(0.115, 0.018, Color("9b7942") if grip_index == 1 else Color("59636a"))
			grip.position = Vector3(0.0, 0.09, -0.02 + grip_index * 0.055)
			grip.rotation = orientation
			add_child(grip)
		var item_label := Label3D.new()
		item_label.text = "手電筒"
		item_label.position.y = 0.48
		item_label.font_size = 24
		item_label.pixel_size = 0.008
		add_child(item_label)
	else:
		var key_material := _material(item_color)
		key_material.metallic = 0.88
		key_material.roughness = 0.22
		var shaft := _mesh_box(Vector3(0.48, 0.075, 0.07), item_color)
		shaft.position = Vector3(0.04, 0.06, 0.0)
		shaft.material_override = key_material
		add_child(shaft)
		for tooth_index in range(3):
			var tooth := _mesh_box(Vector3(0.055, 0.13 if tooth_index == 1 else 0.095, 0.075), item_color)
			tooth.position = Vector3(0.18 + tooth_index * 0.11, 0.005, 0.0)
			tooth.material_override = key_material
			add_child(tooth)
		var key_bow := TorusMesh.new()
		key_bow.inner_radius = 0.075
		key_bow.outer_radius = 0.14
		key_bow.rings = 12
		key_bow.ring_segments = 8
		var key_bow_node := MeshInstance3D.new()
		key_bow_node.name = "KeyBow"
		key_bow_node.mesh = key_bow
		key_bow_node.position = Vector3(-0.27, 0.06, 0.0)
		key_bow_node.material_override = key_material
		add_child(key_bow_node)
		var key_label := Label3D.new()
		key_label.text = "STAFF"
		key_label.position.y = 0.35
		key_label.font_size = 18
		key_label.pixel_size = 0.008
		add_child(key_label)

func _add_pickup_label(label_text: String, height: float) -> void:
	var label := Label3D.new()
	label.text = label_text
	label.position.y = height
	label.font_size = 24
	label.pixel_size = 0.008
	label.outline_size = 6
	label.modulate = Color("fff0c9")
	add_child(label)

func _mesh_box(size: Vector3, color: Color) -> MeshInstance3D:
	var mesh_node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_node.mesh = mesh
	mesh_node.material_override = _material(color)
	return mesh_node

func _mesh_cylinder(radius: float, height: float, color: Color) -> MeshInstance3D:
	var mesh_node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh_node.mesh = mesh
	mesh_node.material_override = _material(color)
	return mesh_node

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.5 if item_id == "staff_key" else 0.0
	material.roughness = 0.38
	return material
