extends SupermarketEmployee
class_name ResidentialResident

@export_range(0, 1, 1) var question_variant := 0

func _ready() -> void:
	region_id = "residential"
	additional_questions = []
	if question_variant == 0:
		npc_name = "林阿姨・住宅區居民"
		introduction = "我在整理孩子的成長紀錄，想知道過幾年後兩人的年齡差。"
		question = "哥哥現在 12 歲、妹妹 8 歲。幾年後哥哥 15 歲，若兩人年齡差不變，妹妹幾歲？"
		correct_answer = "11"
		hint = "先算原本的年齡差，再用哥哥的新年齡減去差距。"
		correct_feedback = "答對了！年齡差 12－8＝4，妹妹現在是 15－4＝11 歲。"
		incorrect_feedback = "兩人的年齡差維持不變，先找差距再求妹妹的年齡。"
		problem_id = "difference_invariant_ages"
	else:
		npc_name = "張叔叔・住宅區居民"
		introduction = "我在整理社區活動中心的啟用資料，想把民國年換成西元年。"
		question = "社區活動中心在民國 112 年啟用。民國 112 年是西元幾年？"
		correct_answer = "2023"
		hint = "民國元年對應西元 1912 年，想想兩種紀年相差多少。"
		correct_feedback = "答對了！民國年加 1911 就是西元年，112 + 1911 = 2023。"
		incorrect_feedback = "先找出民國元年與西元 1912 年的差，再用相同差距換算。"
		problem_id = "difference_invariant_calendar"
	super._ready()

func _build_employee_appearance() -> void:
	var visuals := Node3D.new()
	visuals.name = "ResidentVisuals"
	add_child(visuals)
	var skin := _material(Color("c99b78"), 0.0, 0.9)
	var cardigan := _material(Color("78806a"), 0.0, 0.92)
	var shirt := _material(Color("e4d9c8"), 0.0, 0.9)
	var skirt := _material(Color("50483f"), 0.0, 0.9)
	var hair := _material(Color("56504a"), 0.0, 0.95)
	_add_box(visuals, "Skirt", Vector3(0.52, 0.68, 0.36), Vector3(0.0, 0.53, 0.0), skirt)
	_add_box(visuals, "Cardigan", Vector3(0.68, 0.78, 0.38), Vector3(0.0, 1.28, 0.0), cardigan)
	_add_box(visuals, "ShirtFront", Vector3(0.30, 0.55, 0.035), Vector3(0.0, 1.3, -0.20), shirt)
	_add_sphere(visuals, "Head", Vector3(0.0, 2.02, 0.0), Vector3(0.40, 0.46, 0.36), skin)
	_add_sphere(visuals, "Hair", Vector3(0.0, 2.20, 0.025), Vector3(0.43, 0.28, 0.40), hair)
	for side in [-1.0, 1.0]:
		_add_box(visuals, "Sleeve", Vector3(0.18, 0.66, 0.22), Vector3(side * 0.39, 1.28, 0.0), cardigan)
		_add_box(visuals, "Hand", Vector3(0.14, 0.16, 0.16), Vector3(side * 0.40, 0.88, -0.01), skin)
	var nameplate := Label3D.new()
	nameplate.name = "ResidentName"
	nameplate.text = npc_name.split("・")[0]
	nameplate.position = Vector3(0.0, 2.7, 0.0)
	nameplate.font_size = 24
	nameplate.pixel_size = 0.008
	nameplate.modulate = Color("f1ead9")
	nameplate.outline_size = 5
	visuals.add_child(nameplate)
