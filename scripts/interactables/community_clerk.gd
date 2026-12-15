extends SupermarketEmployee
class_name CommunityCenterClerk

@export_range(0, 1, 1) var question_variant := 0

func _ready() -> void:
	interaction_range = 2.3
	region_id = "community_center"
	additional_questions = []
	if question_variant == 0:
		npc_name = "書法老師・周老師"
		introduction = "我在整理同款畫紙的磅重紀錄，想確認每張紙的平均重量是否固定。"
		question = "書局秤 250 張同款畫紙共重 10 磅。每張重量相同，350 張共重幾磅？"
		correct_answer = "14"
		hint = "先找每張重量，再用新的張數乘每張重量。"
		correct_feedback = "答對了！10 ÷ 250 × 350＝14 磅。"
		incorrect_feedback = "先用總重量除以張數，再乘新的張數。"
		problem_id = "quotient_invariant_paper_weight"
	else:
		npc_name = "文具店員・許小姐"
		introduction = "我在筆芯補貨區整理分裝數量，想確認每筒平均幾支筆芯。"
		question = "書局把 36 支同款筆芯平均裝入 3 盒。每盒支數相同，6 盒需要幾支筆芯？"
		correct_answer = "72"
		hint = "先算每盒幾支，再乘新的盒數。"
		correct_feedback = "答對了！36 ÷ 3＝12，6 × 12＝72 支。兩次每盒支數相同。"
		incorrect_feedback = "先求每盒支數，再想 6 盒共需要多少支。"
		problem_id = "quotient_invariant_refills"
	super._ready()

func _build_employee_appearance() -> void:
	var visuals := Node3D.new()
	visuals.name = "StationeryClerkVisuals"
	add_child(visuals)
	var skin := _material(Color("c89c7b"), 0.0, 0.88)
	var shirt := _material(Color("e4e1d4"), 0.0, 0.84)
	var apron := _material(Color("3f5e57"), 0.05, 0.68)
	var trousers := _material(Color("394149"), 0.0, 0.82)
	var hair := _material(Color("282a28"), 0.0, 0.9)
	_add_box(visuals, "ClerkTrousers", Vector3(0.44, 0.86, 0.34), Vector3(0.0, 0.47, 0.0), trousers)
	_add_box(visuals, "ClerkShirt", Vector3(0.66, 0.82, 0.36), Vector3(0.0, 1.3, 0.0), shirt)
	if question_variant == 1:
		_add_box(visuals, "ClerkApron", Vector3(0.58, 0.74, 0.045), Vector3(0.0, 1.27, -0.2), apron)
		_add_box(visuals, "ApronPocket", Vector3(0.3, 0.22, 0.035), Vector3(0.0, 1.06, -0.23), _material(Color("526d63"), 0.0, 0.72))
	else:
		_add_box(visuals, "TeacherTie", Vector3(0.09, 0.48, 0.045), Vector3(0.0, 1.3, -0.24), _material(Color("654045"), 0.0, 0.78))
	_add_sphere(visuals, "ClerkHead", Vector3(0.0, 2.02, 0.0), Vector3(0.42, 0.5, 0.38), skin)
	_add_sphere(visuals, "ClerkHair", Vector3(0.0, 2.23, 0.02), Vector3(0.43, 0.23, 0.39), hair)
	for side in [-1.0, 1.0]:
		_add_box(visuals, "ClerkSleeve", Vector3(0.2, 0.67, 0.22), Vector3(side * 0.43, 1.31, 0.0), shirt)
		_add_box(visuals, "ClerkHand", Vector3(0.16, 0.16, 0.17), Vector3(side * 0.44, 0.88, 0.0), skin)
	var plate := Label3D.new()
	plate.name = "ClerkNameplate"
	plate.text = npc_name
	plate.position = Vector3(0.0, 2.75, 0.0)
	plate.font_size = 21
	plate.pixel_size = 0.008
	plate.modulate = Color("f2ead7")
	plate.outline_size = 4
	visuals.add_child(plate)
