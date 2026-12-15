extends SupermarketEmployee
class_name SchoolTeacher

@export_range(0, 1, 1) var question_variant := 0

func _ready() -> void:
	# Give students a little more room to reach the teacher with keyboard or
	# touch controls, especially when approaching from the narrow campus path.
	interaction_range = 2.3
	region_id = "school"
	additional_questions = []
	if question_variant == 0:
		npc_name = "陳老師・自然教室"
		introduction = "我們正在重新規劃校園花圃，想在維持原本面積的情況下調整長寬。"
		question = "花圃原本長 6 公尺、寬 4 公尺。若長增加為 12 公尺，為維持原面積，寬應改為幾公尺？"
		correct_answer = "2"
		hint = "先算原面積，再用原面積除以新的長。"
		correct_feedback = "答對了！原面積 6 × 4 = 24 平方公尺，新的寬為 24 ÷ 12 = 2 公尺。"
		incorrect_feedback = "面積要保持不變。先用原本的長乘寬，再除以新的長。"
		problem_id = "product_invariant_area"
	else:
		npc_name = "王老師・體育組"
		introduction = "我正在把體育器材從 A 倉搬到 B 運動場，想安排學生一起幫忙。"
		question = "王老師一人把器材從 A 倉搬到 B 運動場要 60 分鐘。若每人搬運速度相同，希望 10 分鐘搬完，除了王老師，還需要找幾位學生？"
		correct_answer = "5"
		hint = "先算全部需要幾個人，再扣掉王老師。"
		correct_feedback = "答對了！60 ÷ 10 = 6 人，扣掉王老師，還要找 5 位學生。"
		incorrect_feedback = "先想想每人速度相同時，10 分鐘內需要多少人一起搬。"
		problem_id = "product_invariant_workers"
	super._ready()

func _build_employee_appearance() -> void:
	var visuals := Node3D.new()
	visuals.name = "TeacherVisuals"
	add_child(visuals)
	var skin := _material(Color("c99b78"), 0.0, 0.9)
	var shirt := _material(Color("e1dfd2"), 0.0, 0.9)
	var trousers := _material(Color("343d49"), 0.0, 0.9)
	var hair := _material(Color("292b30"), 0.0, 0.95)
	_add_box(visuals, "TeacherTrousers", Vector3(0.44, 0.88, 0.34), Vector3(0, 0.48, 0), trousers)
	_add_box(visuals, "TeacherShirt", Vector3(0.62, 0.78, 0.36), Vector3(0, 1.3, 0), shirt)
	_add_box(visuals, "TeacherShirtFront", Vector3(0.28, 0.58, 0.035), Vector3(0, 1.3, -0.22), shirt)
	_add_box(visuals, "TeacherTie", Vector3(0.09, 0.47, 0.045), Vector3(0, 1.31, -0.25), _material(Color("6d3b3a"), 0.0, 0.78))
	_add_sphere(visuals, "TeacherHead", Vector3(0, 2.02, 0), Vector3(0.4, 0.48, 0.36), skin)
	_add_sphere(visuals, "TeacherHair", Vector3(0, 2.21, 0.025), Vector3(0.43, 0.25, 0.4), hair)
	for side in [-1.0, 1.0]:
		_add_box(visuals, "TeacherSleeve", Vector3(0.2, 0.68, 0.22), Vector3(side * 0.44, 1.3, 0), shirt)
		_add_box(visuals, "TeacherHand", Vector3(0.15, 0.16, 0.17), Vector3(side * 0.45, 0.87, -0.01), skin)
	var nameplate := Label3D.new()
	nameplate.name = "TeacherName"
	nameplate.text = npc_name.split("・")[0]
	nameplate.position = Vector3(0, 2.72, 0)
	nameplate.font_size = 24
	nameplate.pixel_size = 0.008
	nameplate.modulate = Color("f1ead9")
	nameplate.outline_size = 5
	visuals.add_child(nameplate)
