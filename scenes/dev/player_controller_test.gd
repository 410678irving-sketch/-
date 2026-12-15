extends Node3D

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")

func _ready() -> void:
	_build_test_space()
	var player := PLAYER_SCENE.instantiate() as CharacterBody3D
	player.position = Vector3(0.0, 0.05, 5.0)
	add_child(player)
	_build_instructions()

func _build_test_space() -> void:
	var environment := WorldEnvironment.new()
	var settings := Environment.new()
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = Color("111a20")
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color("9aa8b0")
	settings.ambient_light_energy = 0.55
	environment.environment = settings
	add_child(environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	sun.light_energy = 1.0
	add_child(sun)

	_add_block("Ground", Vector3(0.0, -0.25, 0.0), Vector3(24.0, 0.5, 24.0), Color("3a4549"))
	_add_block("NorthWall", Vector3(0.0, 1.5, -11.8), Vector3(24.0, 3.0, 0.4), Color("596267"))
	_add_block("SouthWall", Vector3(0.0, 1.5, 11.8), Vector3(24.0, 3.0, 0.4), Color("596267"))
	_add_block("WestWall", Vector3(-11.8, 1.5, 0.0), Vector3(0.4, 3.0, 24.0), Color("596267"))
	_add_block("EastWall", Vector3(11.8, 1.5, 0.0), Vector3(0.4, 3.0, 24.0), Color("596267"))
	_add_block("CollisionBlockA", Vector3(-2.0, 0.75, 0.0), Vector3(1.4, 1.5, 1.4), Color("78847e"))
	_add_block("CollisionBlockB", Vector3(2.0, 1.0, -3.0), Vector3(2.4, 2.0, 0.8), Color("69767b"))

func _add_block(block_name: String, location: Vector3, dimensions: Vector3, tint: Color) -> void:
	var body := StaticBody3D.new()
	body.name = block_name
	body.position = location
	body.collision_layer = 1
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	body.add_child(collision)
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	visual.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.86
	visual.material_override = material
	body.add_child(visual)
	add_child(body)

func _build_instructions() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(18.0, 18.0)
	panel.custom_minimum_size = Vector2(420.0, 108.0)
	layer.add_child(panel)
	var label := Label.new()
	label.text = "控制測試空間\nWASD／方向鍵移動・Shift 奔跑・Ctrl 蹲下\n滑鼠轉動視角・Esc 釋放滑鼠・點擊重新捕捉"
	label.add_theme_font_size_override("font_size", 18)
	panel.add_child(label)
