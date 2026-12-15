extends Node
class_name SanManager

signal san_changed(current_value: int, max_value: int, state_name: String)
signal san_depleted
signal tutorial_guard_triggered

const MAX_SAN := 100
const CONTACT_COOLDOWN := 3.0
const TUTORIAL_SAN_FLOOR := 40

var tutorial_protection := false

var current_san := MAX_SAN
var _depletion_emitted := false

func reset_san(value: int = MAX_SAN) -> void:
	current_san = clampi(value, 0, MAX_SAN)
	_depletion_emitted = current_san == 0
	san_changed.emit(current_san, MAX_SAN, get_state_name())

func set_tutorial_protection(enabled: bool) -> void:
	tutorial_protection = enabled
	if enabled and current_san < TUTORIAL_SAN_FLOOR:
		current_san = TUTORIAL_SAN_FLOOR
		_depletion_emitted = false
	san_changed.emit(current_san, MAX_SAN, get_state_name())

func apply_damage(amount: int) -> void:
	if amount <= 0 or current_san <= 0:
		return
	var minimum := TUTORIAL_SAN_FLOOR if tutorial_protection else 0
	var proposed := current_san - amount
	var protected_hit := tutorial_protection and proposed < minimum
	current_san = maxi(minimum, proposed)
	san_changed.emit(current_san, MAX_SAN, get_state_name())
	if protected_hit:
		tutorial_guard_triggered.emit()
	if current_san == 0 and not _depletion_emitted:
		_depletion_emitted = true
		san_depleted.emit()

func restore(amount: int) -> void:
	if amount <= 0 or current_san >= MAX_SAN:
		return
	current_san = mini(MAX_SAN, current_san + amount)
	_depletion_emitted = false
	san_changed.emit(current_san, MAX_SAN, get_state_name())

func get_state_name() -> String:
	if tutorial_protection and current_san <= TUTORIAL_SAN_FLOOR:
		return "新手光環"
	if current_san >= 70:
		return "正常"
	if current_san >= 40:
		return "輕度恐慌"
	if current_san > 0:
		return "高度恐慌"
	return "精神崩潰"
