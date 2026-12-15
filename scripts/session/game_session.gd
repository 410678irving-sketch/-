extends Node
class_name GameSessionState

var player_code := ""
var run_id := ""
var elapsed_seconds := 0.0
var finished := false
var scaffold_uses := 0
var has_world_key := false

func _process(delta: float) -> void:
	if not finished:
		elapsed_seconds += delta

func set_elapsed_seconds(value: float) -> void:
	finished = false
	elapsed_seconds = maxf(0.0, value)

func get_play_duration_seconds() -> int:
	return int(floor(elapsed_seconds))

func get_formatted_duration() -> String:
	var total := get_play_duration_seconds()
	var hours := total / 3600
	var minutes := (total % 3600) / 60
	var seconds := total % 60
	return "%02d:%02d:%02d" % [hours, minutes, seconds]

func finish_run() -> void:
	finished = true

func start_new_session(code: String) -> void:
	player_code = code
	run_id = Crypto.new().generate_random_bytes(16).hex_encode()
	elapsed_seconds = 0.0
	finished = false
	scaffold_uses = 0
	has_world_key = false
	var map_state := get_node_or_null("/root/WorldMap") as MapProgress
	if is_instance_valid(map_state):
		map_state.reset_for_new_game()
	var saves := get_node_or_null("/root/SaveSystem") as GameSaveSystem
	if is_instance_valid(saves):
		saves.reset_runtime_for_new_game()
	var san := get_node_or_null("/root/SANManager") as SanManager
	if is_instance_valid(san):
		san.set_tutorial_protection(false)
		san.reset_san()

func ensure_run_id() -> String:
	if run_id.is_empty():
		run_id = Crypto.new().generate_random_bytes(16).hex_encode()
	return run_id

func restore_run_id(value: String) -> void:
	var pattern := RegEx.new()
	pattern.compile("^[a-f0-9]{32}$")
	run_id = value if pattern.search(value) != null else ""
	ensure_run_id()
