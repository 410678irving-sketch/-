extends Node

signal upload_status_changed(run_id: String, status: String)

const GAS_URL := "https://script.google.com/macros/s/AKfycbz4yKwBz17CGFmyTCCGy2urURS-6WGsB0N4RVanyInpoRY6aZVx8zsyXYA4GtpVvBFM/exec"
const QUEUE_PATH := "user://pending_game_records.json"
const MAX_RETRY_DELAY := 600.0

var pending: Dictionary = {}
var blocked: Dictionary = {}
var statuses: Dictionary = {}
var request: HTTPRequest
var active_id := ""
var retry_in := 0.0
var retry_delay := 30.0
var redirect_count := 0

func _ready() -> void:
	_load_queue()
	request = HTTPRequest.new()
	request.timeout = 30.0
	# GAS redirects the POST response to a one-time Googleusercontent URL.
	# On desktop, issue a fresh GET so the POST body is not carried forward.
	request.max_redirects = 8 if OS.has_feature("web") else 0
	add_child(request)
	request.request_completed.connect(_on_request_completed)

func queue_completed_run(session: GameSessionState, saves: GameSaveSystem) -> void:
	var id := session.ensure_run_id()
	if session.player_code.is_empty():
		_set_status(id, "未上傳，缺少玩家代碼")
		return
	if pending.has(id):
		return
	var record := {
		"schema_version": 1,
		"run_id": id,
		"game_version": String(ProjectSettings.get_setting("application/config/version", "1.0.0")),
		"duration_seconds": session.get_play_duration_seconds(),
		"revival_count": saves.revival_count,
		"scaffold_uses": session.scaffold_uses
	}
	if not session.player_code.is_empty():
		record["player_code"] = session.player_code
	pending[id] = record
	blocked.erase(id)
	_save_queue()
	_set_status(id, "等待上傳")
	retry_in = 0.0

func _process(delta: float) -> void:
	if not active_id.is_empty() or pending.is_empty():
		return
	retry_in = maxf(0.0, retry_in - delta)
	if retry_in > 0.0:
		return
	for id in pending.keys():
		if not blocked.has(id):
			_send(String(id))
			return

func _send(id: String) -> void:
	active_id = id
	redirect_count = 0
	_set_status(id, "正在上傳")
	# GAS reads postData.contents. text/plain also avoids a JSON preflight in browsers.
	var error := request.request(GAS_URL, PackedStringArray(["Content-Type: text/plain; charset=utf-8"]), HTTPClient.METHOD_POST, JSON.stringify(pending[id]))
	if error != OK:
		_retry_later(id, "上傳失敗，將自動重試")

func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var id := active_id
	if id.is_empty():
		return
	if not OS.has_feature("web") and response_code in [301, 302, 303, 307, 308]:
		_follow_google_redirect(id, _headers)
		return
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		_retry_later(id, "連線失敗，將自動重試")
		return
	var response: Variant = JSON.parse_string(body.get_string_from_utf8())
	if response is Dictionary and bool(response.get("ok", false)):
		pending.erase(id)
		blocked.erase(id)
		active_id = ""
		retry_delay = 30.0
		retry_in = 0.0
		_save_queue()
		_set_status(id, "已上傳")
		return
	var reason := String(response.get("error", "")) if response is Dictionary else ""
	if reason == "invalid_record":
		blocked[id] = reason
		active_id = ""
		retry_in = 0.0
		_save_queue()
		_set_status(id, "上傳需檢查 GAS 設定（%s）" % reason)
	else:
		_retry_later(id, "上傳失敗，將自動重試")

func _retry_later(id: String, message: String) -> void:
	active_id = ""
	retry_in = retry_delay
	retry_delay = minf(MAX_RETRY_DELAY, retry_delay * 2.0)
	_set_status(id, message)

func retry_now() -> void:
	retry_in = 0.0
	retry_delay = 30.0

func get_status(id: String) -> String:
	if statuses.has(id):
		return String(statuses[id])
	if blocked.has(id):
		return "上傳需檢查 GAS 設定"
	return "等待上傳" if pending.has(id) else "尚未提交"

func can_retry(id: String) -> bool:
	return pending.has(id) and not blocked.has(id) and active_id.is_empty()

func _set_status(id: String, status: String) -> void:
	statuses[id] = status
	upload_status_changed.emit(id, status)

func _load_queue() -> void:
	if not FileAccess.file_exists(QUEUE_PATH):
		return
	var file := FileAccess.open(QUEUE_PATH, FileAccess.READ)
	if file == null:
		return
	var data: Variant = JSON.parse_string(file.get_as_text())
	if data is Dictionary:
		if data.get("pending") is Dictionary:
			pending = data["pending"]
		if data.get("blocked") is Dictionary:
			blocked = data["blocked"]

func _save_queue() -> void:
	var file := FileAccess.open(QUEUE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("無法儲存待上傳紀錄。")
		return
	file.store_string(JSON.stringify({"pending": pending, "blocked": blocked}))

func _follow_google_redirect(id: String, headers: PackedStringArray) -> void:
	var location := ""
	for header in headers:
		if header.to_lower().begins_with("location:"):
			location = header.substr(9).strip_edges()
			break
	if redirect_count >= 4 or not location.begins_with("https://script.googleusercontent.com/"):
		_retry_later(id, "請檢查 GAS 部署存取權")
		return
	redirect_count += 1
	var error := request.request(location, PackedStringArray(), HTTPClient.METHOD_GET, "")
	if error != OK:
		_retry_later(id, "無法讀取 GAS 回應，將自動重試")
