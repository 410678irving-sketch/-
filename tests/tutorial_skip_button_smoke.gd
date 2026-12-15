extends SceneTree

func _initialize() -> void:
	call_deferred("_run_check")

func _run_check() -> void:
	var packed := load("res://scenes/tutorial/tutorial.tscn") as PackedScene
	if packed == null:
		_fail("無法載入新手教學")
		return
	var tutorial := packed.instantiate() as Node
	tutorial.set("min_tutorial_step_interval", 0.0)
	root.add_child(tutorial)
	await process_frame
	var skip_button := tutorial.find_child("SkipTutorialButton", true, false) as Button
	if skip_button == null or not skip_button.visible:
		_fail("新手教學第一頁沒有顯示自由探索略過按鈕")
		return
	print("PASS: first tutorial screen exposes the skip-to-free-exploration button")
	quit(0)

func _fail(message: String) -> void:
	push_error("FAIL: " + message)
	quit(1)


