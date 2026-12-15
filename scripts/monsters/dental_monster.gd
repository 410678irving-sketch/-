extends MonsterAI
class_name DentalMonster

var tool_audio: AudioStreamPlayer3D

func _ready() -> void:
	patrol_speed = 1.15
	chase_speed_ratio = 0.9
	detection_range = 7.0
	sound_detection_range = 16.0
	alert_duration = 0.65
	search_duration = 7.0
	super._ready()
	var inherited_food_visual := get_node_or_null("FoodCreatureVisuals")
	if inherited_food_visual != null:
		inherited_food_visual.queue_free()
	if get_node_or_null("DentalCreatureVisuals") == null:
		_build_dental_visuals()
	_build_tool_audio()

func _build_dental_visuals() -> void:
	var visuals := Node3D.new()
	visuals.name = "DentalCreatureVisuals"
	visuals.scale = Vector3(0.92, 1.0, 0.9)
	add_child(visuals)
	var coat := _material(Color("b7b9aa"), 0.0, 0.78)
	var coat_shadow := _material(Color("747b79"), 0.0, 0.72)
	var skin := _material(Color("aaa092"), 0.0, 0.92)
	var mask := _material(Color("607d78"), 0.06, 0.55)
	var metal := _material(Color("a2aaa3"), 0.82, 0.24)
	var eye := _material(Color("c86755"), 0.0, 0.28, true)
	_add_dental_box(visuals, "CoatBody", Vector3(0.86, 1.26, 0.43), Vector3(0.0, 1.18, 0.0), Color("b7b9aa"))
	_add_dental_box(visuals, "CoatLapLeft", Vector3(0.25, 0.75, 0.07), Vector3(-0.18, 1.42, -0.25), Color("747b79"))
	_add_dental_box(visuals, "CoatLapRight", Vector3(0.25, 0.75, 0.07), Vector3(0.18, 1.42, -0.25), Color("747b79"))
	_add_dental_box(visuals, "Trousers", Vector3(0.58, 0.70, 0.39), Vector3(0.0, 0.48, 0.01), Color("303637"))
	_add_dental_sphere(visuals, "Head", Vector3(0.0, 2.06, 0.0), Vector3(0.48, 0.55, 0.42), Color("aaa092"))
	_add_dental_box(visuals, "MedicalMask", Vector3(0.58, 0.38, 0.16), Vector3(0.0, 1.95, -0.34), Color("607d78"))
	for side in [-1.0, 1.0]:
		_add_dental_sphere(visuals, "EyeSocket", Vector3(side * 0.17, 2.20, -0.32), Vector3(0.16, 0.18, 0.06), Color("202423"))
		_add_dental_sphere(visuals, "EyeGlow", Vector3(side * 0.17, 2.20, -0.37), Vector3(0.055, 0.065, 0.025), Color("c86755"))
		_add_dental_box(visuals, "CoatSleeve", Vector3(0.22, 0.78, 0.24), Vector3(side * 0.53, 1.24, 0.0), Color("b7b9aa"))
		_add_dental_sphere(visuals, "Glove", Vector3(side * 0.56, 0.79, -0.05), Vector3(0.19, 0.18, 0.19), Color("303638"))
	_add_dental_box(visuals, "UnevenTeethRow", Vector3(0.36, 0.10, 0.055), Vector3(0.0, 1.78, -0.395), Color("ddd8c4"))
	for tooth_index in range(5):
		var tooth := BoxMesh.new()
		tooth.size = Vector3(0.045, 0.12 if tooth_index % 2 == 0 else 0.075, 0.05)
		var tooth_visual := MeshInstance3D.new()
		tooth_visual.name = "AbnormalTooth_%02d" % tooth_index
		tooth_visual.mesh = tooth
		tooth_visual.position = Vector3(-0.15 + tooth_index * 0.075, 1.72, -0.43)
		tooth_visual.material_override = _material(Color("e4dfcb"), 0.0, 0.36)
		visuals.add_child(tooth_visual)
	_add_dental_box(visuals, "DentalProbeHandle", Vector3(0.055, 0.56, 0.055), Vector3(0.60, 1.12, -0.16), Color("a2aaa3"))
	_add_dental_box(visuals, "DentalMirror", Vector3(0.22, 0.09, 0.07), Vector3(0.60, 1.44, -0.16), Color("a2aaa3"))
	_add_dental_sphere(visuals, "NameTag", Vector3(0.0, 1.48, -0.27), Vector3(0.12, 0.07, 0.035), Color("786d58"))

func _change_state(next_state: State) -> void:
	super._change_state(next_state)
	if next_state == State.ALERT or next_state == State.CHASE:
		if is_instance_valid(tool_audio) and not tool_audio.playing:
			tool_audio.play()

func _build_tool_audio() -> void:
	tool_audio = AudioStreamPlayer3D.new()
	tool_audio.name = "DentalToolClang"
	tool_audio.volume_db = -13.0
	tool_audio.max_distance = 22.0
	tool_audio.stream = _make_clang_stream()
	add_child(tool_audio)

func _make_clang_stream() -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	wav.stereo = false
	var samples := PackedByteArray()
	for index in range(5500):
		var time := float(index) / float(wav.mix_rate)
		var decay := exp(-time * 24.0)
		var ring := sin(TAU * (720.0 - 210.0 * time) * time) * 0.55 + sin(TAU * 1180.0 * time) * 0.35
		var value := int(clampf(ring * decay, -1.0, 1.0) * 11500.0)
		var unsigned_value := value & 0xffff
		samples.append(unsigned_value & 0xff)
		samples.append((unsigned_value >> 8) & 0xff)
	wav.data = samples
	return wav

func _add_dental_box(parent: Node3D, node_name: String, size: Vector3, location: Vector3, tint: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = location
	instance.material_override = _material(tint, 0.0, 0.76)
	parent.add_child(instance)

func _add_dental_sphere(parent: Node3D, node_name: String, location: Vector3, dimensions: Vector3, tint: Color) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = location
	instance.scale = dimensions
	instance.material_override = _material(tint, 0.0, 0.8, tint.r > 0.7)
	parent.add_child(instance)

func _material(tint: Color, metallic: float, roughness: float, emissive := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.metallic = metallic
	material.roughness = roughness
	if emissive:
		material.emission_enabled = true
		material.emission = tint
		material.emission_energy_multiplier = 0.65
	return material
