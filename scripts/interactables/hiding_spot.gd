extends GameInteractable
class_name HidingSpot

@export var spot_id := "hide_spot"
@export var display_name := "置物櫃"
@export var crawl_shelter := false
@export var monster_can_find_player := true

@onready var visuals: Node3D = $Visuals
@onready var blocking_shape: CollisionShape3D = $Blocker/CollisionShape3D
@onready var exit_point: Marker3D = $ExitPoint
@onready var locker_door_pivot: Node3D = $Visuals/LockerDoorPivot

var occupied := false

func _ready() -> void:
	super._ready()
	if crawl_shelter:
		_build_crawl_shelter()
		# Use the individual table colliders instead of the solid locker blocker.
		blocking_shape.set_deferred("disabled", true)
	else:
		_build_locker_details()
	if crawl_shelter:
		monster_can_find_player = false

func _build_crawl_shelter() -> void:
	# A low school equipment table with a covered back and sides. The front stays
	# open so a crouching player can crawl in and keep a narrow view of the aisle.
	for child in visuals.get_children():
		if child is Node3D:
			(child as Node3D).visible = false
	var frame := Node3D.new()
	frame.name = "CrawlShelter"
	visuals.add_child(frame)
	var steel := _locker_material(Color("596663"), 0.58, 0.42)
	var canvas := _locker_material(Color("485750"), 0.05, 0.9)
	var accent := _locker_material(Color("bda875"), 0.32, 0.52)
	var body := StaticBody3D.new()
	body.name = "CrawlShelterCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	_add_crawl_box(frame, "ShelterTop", Vector3(0.0, 1.28, -0.02), Vector3(1.72, 0.14, 1.62), steel)
	_add_crawl_box(frame, "ShelterApronLeft", Vector3(-0.76, 0.68, -0.02), Vector3(0.18, 1.12, 1.46), canvas)
	_add_crawl_box(frame, "ShelterApronRight", Vector3(0.76, 0.68, -0.02), Vector3(0.18, 1.12, 1.46), canvas)
	_add_crawl_box(frame, "ShelterApronBack", Vector3(0.0, 0.68, -0.72), Vector3(1.7, 1.12, 0.18), canvas)
	_add_crawl_collider(body, Vector3(0.0, 1.28, -0.02), Vector3(1.72, 0.14, 1.62))
	_add_crawl_collider(body, Vector3(-0.76, 0.68, -0.02), Vector3(0.18, 1.12, 1.46))
	_add_crawl_collider(body, Vector3(0.76, 0.68, -0.02), Vector3(0.18, 1.12, 1.46))
	_add_crawl_collider(body, Vector3(0.0, 0.68, -0.72), Vector3(1.7, 1.12, 0.18))
	for x in [-0.73, 0.73]:
		for z in [-0.68, 0.64]:
			_add_crawl_box(frame, "ShelterLeg", Vector3(x, 0.62, z), Vector3(0.11, 1.24, 0.11), steel)
			_add_crawl_collider(body, Vector3(x, 0.62, z), Vector3(0.11, 1.24, 0.11))
	_add_crawl_box(frame, "ShelterFrontMark", Vector3(0.0, 1.18, 0.81), Vector3(0.72, 0.055, 0.025), accent)
	_add_crawl_box(frame, "ShelterSideMarkL", Vector3(-0.866, 1.15, 0.0), Vector3(0.024, 0.06, 0.42), accent)
	_add_crawl_box(frame, "ShelterSideMarkR", Vector3(0.866, 1.15, 0.0), Vector3(0.024, 0.06, 0.42), accent)

func _add_crawl_collider(body: StaticBody3D, at: Vector3, dimensions: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = dimensions
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = at
	body.add_child(collider)

func _add_crawl_box(parent: Node3D, node_name: String, at: Vector3, dimensions: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = at
	instance.material_override = material
	parent.add_child(instance)

func _build_locker_details() -> void:
	var steel := _locker_material(Color("46545a"), 0.72, 0.34)
	var edge := _locker_material(Color("9aa7a4"), 0.65, 0.3)
	var warning := _locker_material(Color("d2a64e"), 0.2, 0.48)
	# Replace the solid box with a hollow steel shell, so the inside camera can see
	# the aisle through the same single hinged door.
	var old_body := visuals.get_node_or_null("LockerBody") as MeshInstance3D
	if is_instance_valid(old_body):
		old_body.visible = false
	_add_locker_box("LockerInteriorBack", Vector3(0.0, 1.08, -0.35), Vector3(0.92, 2.05, 0.06), steel)
	_add_locker_box("LockerInteriorLeft", Vector3(-0.465, 1.08, 0.0), Vector3(0.07, 2.08, 0.76), steel)
	_add_locker_box("LockerInteriorRight", Vector3(0.465, 1.08, 0.0), Vector3(0.07, 2.08, 0.76), steel)
	_add_locker_box("LockerInteriorTop", Vector3(0.0, 2.13, 0.0), Vector3(0.94, 0.07, 0.76), steel)
	_add_locker_box("LockerInteriorFloor", Vector3(0.0, 0.04, 0.0), Vector3(0.94, 0.07, 0.76), steel)
	for side in [-1.0, 1.0]:
		_add_locker_box("LockerDoorTrim", Vector3(side * 0.455, 1.08, 0.462), Vector3(0.035, 2.1, 0.035), edge)
		_add_locker_sphere("LockerRivet", Vector3(side * 0.42, 2.06, 0.466), 0.028, edge)
		_add_locker_sphere("LockerRivet", Vector3(side * 0.42, 0.10, 0.466), 0.028, edge)
	for vent_index in range(4):
		_add_locker_box("LockerVent", Vector3(-0.08, 1.68 + vent_index * 0.075, 0.466), Vector3(0.28, 0.025, 0.022), steel)
	_add_locker_box("LockerNumberPlate", Vector3(0.0, 1.96, 0.47), Vector3(0.27, 0.16, 0.035), steel)
	var number_label := Label3D.new()
	number_label.text = "SAFE  %02d" % (posmod(hash(spot_id), 99) + 1)
	number_label.position = Vector3(0.0, 1.94, 0.495)
	number_label.rotation.y = PI
	number_label.font_size = 16
	number_label.pixel_size = 0.006
	number_label.modulate = Color("e4e5d5")
	visuals.add_child(number_label)
	_add_locker_box("LockerWarningBand", Vector3(0.0, 0.22, 0.47), Vector3(0.78, 0.07, 0.026), warning)
	_add_locker_box("LockerBaseTrim", Vector3(0.0, 0.055, 0.43), Vector3(0.98, 0.09, 0.08), steel)

func _add_locker_box(node_name: String, location: Vector3, dimensions: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = location
	instance.material_override = material
	visuals.add_child(instance)

func _add_locker_sphere(node_name: String, location: Vector3, radius: float, material: Material) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = location
	instance.material_override = material
	visuals.add_child(instance)

func _locker_material(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material

func get_interaction_prompt(actor: Node) -> String:
	if crawl_shelter and not bool(actor.get("is_hiding")):
		return "蹲下並向前移動躲藏"
	if bool(actor.get("is_hiding")) and actor.get("current_hiding_spot") == self:
		return "E 離開躲藏點"
	return "E 躲進%s" % display_name

func get_map_marker_label() -> String:
	return display_name

func get_map_marker_kind() -> String:
	return "hiding"

func get_interaction_cutscene(actor: Node) -> Dictionary:
	if crawl_shelter:
		return {}
	var exiting: bool = bool(actor.get("is_hiding")) and actor.get("current_hiding_spot") == self
	return {
		"kind": "locker_exit" if exiting else "locker_enter",
		"title": display_name,
		"tool": "置物櫃門"
	}

func interact(actor: Node) -> void:
	if bool(actor.get("is_hiding")):
		actor.call("exit_hiding")
	elif crawl_shelter:
		if not bool(actor.get("is_crouching")):
			actor.call("show_notice", "先蹲下，才能鑽進遮蔽處。")
		elif not try_auto_enter(actor as Node3D, -global_basis.z):
			actor.call("show_notice", "請從遮蔽處正面蹲下進入。")
	else:
		actor.call("enter_hiding", self)

func try_auto_enter(actor: Node3D, movement_direction: Vector3) -> bool:
	if not crawl_shelter or occupied or not bool(actor.get("is_crouching")) or bool(actor.get("is_hiding")):
		return false
	if movement_direction.length_squared() < 0.01:
		return false
	var local_position := to_local(actor.global_position)
	if absf(local_position.x) > 0.62 or local_position.z < 0.18 or local_position.z > 1.7:
		return false
	var inward_direction := (global_basis * Vector3(0.0, 0.0, -1.0)).normalized()
	if movement_direction.normalized().dot(inward_direction) < 0.55:
		return false
	actor.call("enter_hiding", self)
	return true

func set_occupied(value: bool) -> void:
	occupied = value
	# Keep the locker shell visible while the player is hidden inside it.
	visuals.visible = true
	blocking_shape.set_deferred("disabled", value or crawl_shelter)
	if value:
		get_node("/root/WorldMap").call("discover_location", spot_id, display_name, global_position, "hiding")

func animate_door(open: bool, duration: float = 0.28) -> void:
	if crawl_shelter:
		return
	var target_angle := deg_to_rad(-102.0) if open else deg_to_rad(-35.0) if occupied else 0.0
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(locker_door_pivot, "rotation:y", target_angle, duration)
	await tween.finished

