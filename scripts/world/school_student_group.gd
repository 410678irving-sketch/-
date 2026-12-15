extends CharacterBody3D
class_name SchoolStudentGroup

const PLAYER_APPEARANCE_SCRIPT := preload("res://scripts/player/player_appearance.gd")

@export var member_presentations := PackedStringArray(["female", "male"])
@export var route_points := PackedVector3Array()
@export var chat_lines := PackedStringArray()
@export var walk_speed := 0.68

var _rng := RandomNumberGenerator.new()
var _target_index := 1
var _idle_time := 0.0
var _chat_time := 0.0
var _chat_visible_time := 0.0
var _chat_index := 0
var _chat_label: Label3D
var _members: Array[Node3D] = []

func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	_rng.randomize()
	_spawn_members()
	_chat_label = get_node_or_null("FloatingAmbientText") as Label3D
	if is_instance_valid(_chat_label):
		_chat_label.visible = false
	_chat_time = _rng.randf_range(3.0, 7.0)
	if route_points.size() > 0:
		global_position = route_points[0]
		_target_index = 1 % route_points.size()
	_idle_time = _rng.randf_range(0.7, 2.0)

func _process(delta: float) -> void:
	if not is_instance_valid(_chat_label) or chat_lines.is_empty():
		return
	if _chat_label.visible:
		_chat_visible_time -= delta
		if _chat_visible_time <= 0.0:
			_chat_label.visible = false
			_chat_time = _rng.randf_range(10.0, 16.0)
		return
	_chat_time -= delta
	if _chat_time <= 0.0:
		_chat_label.text = chat_lines[_chat_index % chat_lines.size()]
		_chat_index += 1
		_chat_visible_time = 2.7
		_chat_label.visible = true

func _physics_process(delta: float) -> void:
	if route_points.size() < 2:
		velocity = Vector3.ZERO
		return
	if _idle_time > 0.0:
		_idle_time = maxf(0.0, _idle_time - delta)
		velocity = Vector3.ZERO
		move_and_slide()
		_face_each_other()
		return
	var target := route_points[_target_index]
	var offset := target - global_position
	offset.y = 0.0
	if offset.length() <= 0.2:
		velocity = Vector3.ZERO
		_target_index = (_target_index + _rng.randi_range(1, route_points.size() - 1)) % route_points.size()
		_idle_time = _rng.randf_range(1.8, 4.0)
		move_and_slide()
		_face_each_other()
		return
	var direction := offset.normalized()
	velocity = direction * walk_speed
	rotation.y = atan2(-direction.x, -direction.z)
	for member in _members:
		member.rotation.y = 0.0
	move_and_slide()

func _spawn_members() -> void:
	var count := member_presentations.size()
	for index in range(count):
		var member := Node3D.new()
		member.name = "UniformStudent_%02d" % (index + 1)
		# Stagger each student in a loose walking cluster instead of a straight
		# shoulder-to-shoulder line.
		var formation := [Vector2(-0.48, -0.62), Vector2(0.42, -0.04), Vector2(-0.20, 0.66)]
		var offset: Vector2 = formation[index % formation.size()]
		member.position = Vector3(offset.x, 0.86, offset.y)
		member.set_script(PLAYER_APPEARANCE_SCRIPT)
		member.set("presentation", String(member_presentations[index]))
		add_child(member)
		_members.append(member)
	var chatter := Label3D.new()
	chatter.name = "FloatingAmbientText"
	chatter.position = Vector3(0.0, 3.05, 0.0)
	chatter.font_size = 20
	chatter.pixel_size = 0.008
	chatter.modulate = Color("fff0d2")
	chatter.outline_size = 5
	chatter.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(chatter)

func _face_each_other() -> void:
	for index in range(_members.size()):
		var member := _members[index]
		member.rotation.y = PI if index < _members.size() * 0.5 else 0.0
