extends SceneTree

const LESSON_SCENE := preload("res://scenes/world/supermarket_otherworld.tscn")

func _initialize() -> void:
	call_deferred("_run_checks")

func _run_checks() -> void:
	var lesson := LESSON_SCENE.instantiate() as Node3D
	if lesson == null:
		_fail("無法載入超市裡世界教學場景")
		return
	lesson.call("configure", null, null)
	root.add_child(lesson)
	await process_frame
	if String(lesson.get("phase")) != "observe":
		_fail("裡世界沒有從觀察階段開始")
		return
	lesson.call("move_from_b_to_a")
	if int(lesson.get("demo_a")) != 4 or int(lesson.get("demo_b")) != 4 or int(lesson.get("demo_a")) + int(lesson.get("demo_b")) != 8:
		_fail("由 B 移至 A 時，另一邊沒有同步減少或合計改變")
		return
	for _index in range(3):
		lesson.call("show_next_hint")
	if int(lesson.get("hint_level")) != 3:
		_fail("三層提示沒有依序提供")
		return
	lesson.call("begin_practice")
	if String(lesson.get("phase")) != "practice":
		_fail("完成觀察後沒有進入基礎練習")
		return
	lesson.call("submit_practice_answer", 0)
	if String(lesson.get("phase")) != "practice" or bool(lesson.get("practice_passed")):
		_fail("答錯應允許重試且不得直接通過")
		return
	lesson.call("submit_practice_answer", 1)
	if String(lesson.get("phase")) != "complete" or not bool(lesson.get("practice_passed")):
		_fail("基礎練習正確答案沒有通過")
		return
	var return_events: Array[bool] = []
	lesson.connect("return_requested", func(passed: bool) -> void:
		return_events.append(passed))
	lesson.call("return_to_surface")
	if return_events != [true]:
		_fail("練習通過後沒有發出返回表世界事件")
		return
	var displayed_instruction: Label = lesson.get("instruction_label")
	if displayed_instruction.text.contains("12") or displayed_instruction.text.contains("20 盒"):
		_fail("裡世界練習不可揭露原始生活題的數字或答案")
		return
	print("PASS: sum-preserving transfer, three hints, retryable practice, no original answer disclosure, and return event")
	quit(0)

func _fail(message: String) -> void:
	push_error("FAIL: " + message)
	quit(1)

