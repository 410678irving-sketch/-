extends Control

var kind := ""
var model: Array = []
var bins: Array = [[], []]
var selected_bin := 0
var selected_index := 0
var elapsed := 0
var width_units := 1
var height_units := 1
var group_size := 1
var candidate_year := 1
var people := 1
var unit := 1
var token_rects: Array[Dictionary] = []
var bin_rects: Array[Rect2] = []
var colors := [Color("e9bb69"), Color("79c9cb")]

func configure(diagram_kind: String, values: Array) -> void:
	kind = diagram_kind
	model = values.duplicate()
	elapsed = 0
	if kind == "items":
		bins = [[], []]
		for i in range(int(model[0])):
			bins[0].append(0)
		for i in range(int(model[1])):
			bins[1].append(1)
		selected_bin = 0
		selected_index = 0
	elif kind == "area":
		width_units = int(model[0])
		height_units = int(model[1])
	elif kind == "workers":
		people = 1
	elif kind == "calendar":
		candidate_year = 2000 if bool(model[1]) else 100
	elif kind == "paper":
		unit = _gcd(int(model[0]), int(model[2]))
		group_size = unit
	custom_minimum_size.y = 230.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func _gcd(a: int, b: int) -> int:
	while b != 0:
		var remainder := a % b
		a = b
		b = remainder
	return maxi(a, 1)

func act(action: String) -> void:
	match action:
		"next":
			if kind == "items":
				if not bins[selected_bin].is_empty():
					selected_index = (selected_index + 1) % bins[selected_bin].size()
				else:
					selected_bin = 1 - selected_bin
					selected_index = 0
		"move":
			if kind == "items":
				_move_selected(1 - selected_bin)
		"minus", "plus":
			var delta := -1 if action == "minus" else 1
			if kind == "workers":
				people = clampi(people + delta, 1, 12)
			elif kind == "age":
				elapsed = clampi(elapsed + delta, 0, maxi(int(model[2]), 1))
			elif kind == "paper":
				group_size = clampi(group_size + delta, 1, int(model[0]))
			elif kind == "calendar":
				candidate_year = clampi(candidate_year + delta, 1, 9999)
		"minus10", "plus10":
			if kind == "calendar":
				candidate_year = clampi(candidate_year + (-10 if action == "minus10" else 10), 1, 9999)
		"width_minus", "width_plus":
			if kind == "area":
				width_units = clampi(width_units + (-1 if action == "width_minus" else 1), 1, int(model[3]))
		"height_minus", "height_plus":
			if kind == "area":
				height_units = clampi(height_units + (-1 if action == "height_minus" else 1), 1, int(model[4]))
	queue_redraw()

func _move_selected(target: int) -> void:
	if target == selected_bin or bins[selected_bin].is_empty():
		return
	selected_index = clampi(selected_index, 0, bins[selected_bin].size() - 1)
	var token: int = bins[selected_bin][selected_index]
	bins[selected_bin].remove_at(selected_index)
	bins[target].append(token)
	selected_bin = target
	selected_index = bins[target].size() - 1

func _gui_input(event: InputEvent) -> void:
	var point := Vector2.ZERO
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		point = event.position
	elif event is InputEventScreenTouch and event.pressed:
		point = event.position
	else:
		return
	if kind != "items":
		return
	for token in token_rects:
		if (token["rect"] as Rect2).has_point(point):
			selected_bin = int(token["bin"])
			selected_index = int(token["index"])
			queue_redraw()
			accept_event()
			return
	for i in range(bin_rects.size()):
		if bin_rects[i].has_point(point):
			_move_selected(i)
			queue_redraw()
			accept_event()
			return

func _label(pos: Vector2, value: String, width: float, tint: Color = Color("dce5dc"), font_size: int = 15) -> void:
	draw_string(ThemeDB.fallback_font, pos, value, HORIZONTAL_ALIGNMENT_LEFT, width, font_size, tint)

func _draw() -> void:
	if model.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("192422"), true)
	draw_rect(Rect2(Vector2.ZERO, size), Color("50625a"), false, 1.0)
	token_rects.clear()
	bin_rects.clear()
	match kind:
		"items": _draw_items()
		"age": _draw_age()
		"area": _draw_area()
		"paper": _draw_paper()
		"calendar": _draw_calendar()
		"workers": _draw_workers()

func _draw_items() -> void:
	_label(Vector2(10, 21), "點選物品，再點另一格區域搬移", size.x - 20)
	var gap := 8.0
	var w := (size.x - 30.0) * 0.5
	for b in range(2):
		var rect := Rect2(10.0 + b * (w + gap), 32.0, w, size.y - 42.0)
		bin_rects.append(rect)
		draw_rect(rect, Color("24332f"), true)
		draw_rect(rect, Color("91a59a"), false, 1.5)
		_label(rect.position + Vector2(7, 20), "區域 A" if b == 0 else "區域 B", w - 14)
		var cols := maxi(1, int((w - 12) / 21.0))
		var rows := maxi(1, int((rect.size.y - 32) / 22.0))
		var count: int = bins[b].size()
		var spacing := minf(21.0, (rect.size.y - 34.0) / maxf(1.0, ceilf(float(count) / cols)))
		var cell_w := minf(21.0, (w - 12.0) / cols)
		for i in range(count):
			var p := rect.position + Vector2(7 + (i % cols) * cell_w, 29 + floori(float(i) / cols) * spacing)
			var hit := Rect2(p, Vector2(cell_w, spacing))
			var tint: Color = colors[int(bins[b][i]) % colors.size()]
			var center := hit.get_center()
			draw_circle(center + Vector2(0, 2), minf(cell_w, spacing) * 0.32, tint)
			draw_rect(Rect2(center + Vector2(-2, -spacing * 0.40), Vector2(4, spacing * 0.22)), tint)
			if selected_bin == b and selected_index == i:
				draw_rect(hit, Color("ffe5a3"), false, 2.0)
			token_rects.append({"rect": hit, "bin": b, "index": i})

func _draw_age() -> void:
	var schematic := bool(model[3])
	_label(Vector2(10, 22), "年齡長條｜示意比例" if schematic else "年齡長條｜調整經過年數", size.x - 20)
	var a := int(model[0])
	var b := int(model[1])
	var max_value := maxi(a, b) + maxi(int(model[2]), 1)
	var scale_x := maxf(1.0, (size.x - 80.0) / max_value)
	for i in range(2):
		var base := a if i == 0 else b
		var y := 48.0 + i * 68.0
		_label(Vector2(10, y), "人物 A" if i == 0 else "人物 B", 70)
		var start := Vector2(10, y + 7)
		draw_rect(Rect2(start, Vector2(base * scale_x, 19)), colors[i], true)
		draw_rect(Rect2(start + Vector2(base * scale_x, 0), Vector2(elapsed * scale_x, 19)), Color("ad99d8"), true)
	_label(Vector2(10, size.y - 16), "紫色代表經過的年數　%d 年" % elapsed, size.x - 20)

func _draw_area() -> void:
	_label(Vector2(10, 22), "方格示意｜調整長與寬，觀察圖形變化", size.x - 20)
	var unit_scale := int(model[2])
	var cell := minf((size.x - 24.0) / int(model[3]), (size.y - 65.0) / int(model[4]))
	var w := width_units * cell
	var h := height_units * cell
	var origin := Vector2(12, 37)
	draw_rect(Rect2(origin, Vector2(w, h)), Color("477c79"), true)
	for x in range(width_units + 1):
		draw_line(origin + Vector2(x * cell, 0), origin + Vector2(x * cell, h), Color("a0c9bd"), 1)
	for y in range(height_units + 1):
		draw_line(origin + Vector2(0, y * cell), origin + Vector2(w, y * cell), Color("a0c9bd"), 1)
	var wt := _fraction(width_units, unit_scale)
	var ht := _fraction(height_units, unit_scale)
	_label(Vector2(10, size.y - 15), "長 %s　寬 %s　（公尺）" % [wt, ht], size.x - 20)

func _fraction(value: int, divisor: int) -> String:
	if value % divisor == 0:
		return str(value / divisor)
	return "%d/%d" % [value, divisor]

func _draw_paper() -> void:
	_label(Vector2(10, 22), "等量分組｜調整每組數量，觀察份數", size.x - 20)
	var total := int(model[0])
	var target := int(model[2])
	var shown := 0
	var y := 46.0
	for row in range(2):
		var amount := total if row == 0 else target
		var measure := String(model[3])
		var output_unit := String(model[4]) if model.size() > 4 else "磅"
		_label(Vector2(10, y), "已知 %d %s，共 %d %s" % [total, measure, int(model[1]), output_unit] if row == 0 else "題目指定 %d %s，共多少 %s？" % [target, measure, output_unit], size.x - 20)
		var groups := ceili(float(amount) / group_size)
		var visible_groups := mini(groups, 24)
		var cols := maxi(1, int((size.x - 20) / 25.0))
		for i in range(visible_groups):
			var p := Vector2(12 + (i % cols) * 24, y + 8 + floori(float(i) / cols) * 17)
			draw_rect(Rect2(p, Vector2(18, 12)), colors[row], true)
		if groups > visible_groups:
			_label(Vector2(size.x - 40, y + 21), "…", 30)
		y += 69
	_label(Vector2(10, size.y - 15), "每組 %d %s；最後一組可不足此數" % [group_size, String(model[3])], size.x - 20)


func _draw_calendar() -> void:
	var roc_given := bool(model[1])
	_label(Vector2(10, 22), "紀年對照｜調整另一種紀年的候選年", size.x - 20)
	_label(Vector2(14, 62), "民國 1 年", size.x * 0.45, colors[0], 18)
	_label(Vector2(size.x * 0.54, 62), "西元 1912 年", size.x * 0.45, colors[1], 18)
	draw_line(Vector2(18, 76), Vector2(size.x - 18, 76), Color("91a59a"), 2)
	draw_circle(Vector2(24, 76), 5, colors[0])
	draw_circle(Vector2(size.x - 24, 76), 5, colors[1])
	_label(Vector2(14, 116), "題目已知", size.x - 28)
	_label(Vector2(14, 144), ("民國 %d 年" if roc_given else "西元 %d 年") % int(model[0]), size.x - 28, colors[0], 20)
	_label(Vector2(14, 177), "另一種紀年候選值", size.x - 28)
	_label(Vector2(14, 207), ("西元 %d 年" if roc_given else "民國 %d 年") % candidate_year, size.x - 28, colors[1], 20)

func _draw_workers() -> void:
	var total := int(model[0])
	var target := int(model[1])
	var level := int(model[2])
	_label(Vector2(10, 22), "搬運工作量", size.x - 20)
	if level < 2:
		return
	_label(Vector2(10, 46), "每格代表一人工作一分鐘", size.x - 20)
	var cols := 12
	var cell := minf((size.x - 24) / cols, 20.0)
	for i in range(total):
		var p := Vector2(12 + (i % cols) * cell, 56 + floori(float(i) / cols) * cell)
		draw_rect(Rect2(p, Vector2(cell - 2, cell - 2)), colors[0] if level < 3 or int(float(i) / maxi(ceili(float(total) / people), 1)) % 2 == 0 else colors[1])
	if level >= 3:
		_label(Vector2(10, 180), "目前人數：%d 人" % people, size.x - 20)
		_label(Vector2(10, 205), "預估時間：%.1f 分鐘　目標：%d 分鐘" % [float(total) / people, target], size.x - 20)
