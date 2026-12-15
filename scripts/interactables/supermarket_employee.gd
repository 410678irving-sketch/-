extends GameInteractable
class_name SupermarketEmployee

signal otherworld_requested(region_id: String, problem_id: String)
signal task_completed(task_id: String)

@export var npc_name := "超市員工・小林"
@export_multiline var introduction := "我剛把幾盒商品從一個貨架移到另一個貨架，想確認總數有沒有改變。"
@export_multiline var question := "A 架原本有 12 盒，B 架有 8 盒。把部分商品從 B 架移到 A 架後，A 架有 15 盒。B 架現在有幾盒？"
@export var correct_answer := "5"
@export_multiline var hint := "先算移動前的總數，再想想一邊增加 3 盒時，另一邊同時減少了幾盒。"
@export_multiline var correct_feedback := "答對了！原本共 12＋8＝20 盒，A 架有 15 盒，所以 B 架有 20－15＝5 盒。"
@export_multiline var incorrect_feedback := "先算原本兩架的總數，再扣掉現在 A 架的數量。"
@export var region_id := "supermarket"
@export var problem_id := "sum_invariant_reallocation"
@export var additional_questions: Array[Dictionary] = []


var completed := false
var question_index := 0
var completed_question_ids: Array[String] = []
var _base_problem_id := ""

func _ready() -> void:
	_base_problem_id = problem_id
	super._ready()
	_build_employee_appearance()
	_apply_question_index()

func get_interaction_prompt(_actor: Node) -> String:
	return "E 與%s交談%s" % [npc_name, "（已完成）" if completed else ""]

func get_map_marker_label() -> String:
	return npc_name

func get_map_marker_kind() -> String:
	return "npc"

func interact(actor: Node) -> void:
	if actor.has_method("open_npc_dialogue"):
		actor.call("open_npc_dialogue", self)

func submit_answer(answer_text: String) -> Dictionary:
	if completed:
		return {"correct": true, "feedback": "這個問題已完成。"}
	if _numeric_answer(answer_text) == _numeric_answer(correct_answer):
		if not completed_question_ids.has(problem_id):
			completed_question_ids.append(problem_id)
		completed = completed_question_ids.size() >= additional_questions.size() + 1
		task_completed.emit(problem_id)
		return {"correct": true, "feedback": correct_feedback, "more_questions": not completed, "all_complete": completed}
	return {"correct": false, "feedback": incorrect_feedback}

func advance_question() -> bool:
	if completed or question_index >= additional_questions.size():
		return false
	question_index += 1
	_apply_question_index()
	return true

func complete_current_question_by_remediation() -> bool:
	if not completed_question_ids.has(problem_id):
		completed_question_ids.append(problem_id)
	completed = completed_question_ids.size() >= additional_questions.size() + 1
	var passed_id := problem_id
	task_completed.emit(passed_id)
	if not completed:
		advance_question()
	return completed

func _apply_question_index() -> void:
	if question_index == 0:
		problem_id = _base_problem_id
		return
	var next_question: Dictionary = additional_questions[question_index - 1]
	problem_id = "%s_%d" % [_base_problem_id, question_index + 1]
	question = String(next_question.get("question", question))
	correct_answer = String(next_question.get("answer", correct_answer))
	hint = String(next_question.get("hint", hint))
	correct_feedback = String(next_question.get("correct_feedback", correct_feedback))
	incorrect_feedback = String(next_question.get("incorrect_feedback", incorrect_feedback))

func request_otherworld() -> void:
	otherworld_requested.emit(region_id, problem_id)

func _numeric_answer(value: String) -> String:
	var matcher := RegEx.new()
	matcher.compile("[+-]?\\d+(?:\\.\\d+)?")
	var match_result := matcher.search(value.replace(",", ""))
	return match_result.get_string() if match_result != null else value.strip_edges().to_lower()

func _build_employee_appearance() -> void:
	var visuals := Node3D.new()
	visuals.name = "EmployeeVisuals"
	add_child(visuals)
	var skin := _material(Color("c89f7d"), 0.0, 0.88)
	var shirt := _material(Color("d2d2c2"), 0.0, 0.78)
	var apron := _material(Color("314b47"), 0.05, 0.76)
	var trousers := _material(Color("343b3a"), 0.0, 0.86)
	var hair := _material(Color("262724"), 0.0, 0.91)
	_add_box(visuals, "Trousers", Vector3(0.42, 0.84, 0.32), Vector3(0.0, 0.48, 0.0), trousers)
	_add_box(visuals, "Shirt", Vector3(0.66, 0.8, 0.36), Vector3(0.0, 1.32, 0.0), shirt)
	_add_box(visuals, "Apron", Vector3(0.56, 0.7, 0.04), Vector3(0.0, 1.27, -0.2), apron)
	_add_sphere(visuals, "Head", Vector3(0.0, 2.02, 0.0), Vector3(0.42, 0.5, 0.38), skin)
	_add_sphere(visuals, "Hair", Vector3(0.0, 2.23, 0.025), Vector3(0.43, 0.24, 0.4), hair)
	for side in [-1.0, 1.0]:
		_add_box(visuals, "Sleeve", Vector3(0.2, 0.67, 0.22), Vector3(side * 0.43, 1.31, 0.0), shirt)
		_add_box(visuals, "Hand", Vector3(0.16, 0.16, 0.18), Vector3(side * 0.44, 0.88, -0.01), skin)
	var nameplate := Label3D.new()
	nameplate.name = "EmployeeName"
	nameplate.text = npc_name
	nameplate.position = Vector3(0.0, 2.72, 0.0)
	nameplate.font_size = 24
	nameplate.pixel_size = 0.008
	nameplate.modulate = Color("f1ead9")
	nameplate.outline_size = 5
	visuals.add_child(nameplate)

func _add_box(parent: Node3D, node_name: String, size: Vector3, location: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = location
	instance.material_override = material
	parent.add_child(instance)

func _add_sphere(parent: Node3D, node_name: String, location: Vector3, dimensions: Vector3, material: Material) -> void:
	var instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	instance.name = node_name
	instance.mesh = mesh
	instance.position = location
	instance.scale = dimensions
	instance.material_override = material
	parent.add_child(instance)

func _material(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material
