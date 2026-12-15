extends Area3D
class_name SafeRoomArea

@export var room_id := "safe_room"
@export var display_name := "安全室"

func _ready() -> void:
	add_to_group("safe_rooms")
	collision_layer = 0
	collision_mask = 10
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		body.call("enter_safe_room", room_id, display_name)
	elif body.is_in_group("monsters"):
		var away := body.global_position - global_position
		away.y = 0.0
		if away.length_squared() < 0.01:
			away = Vector3(0.0, 0.0, 1.0)
		body.global_position += away.normalized() * 2.5
		body.set("velocity", Vector3.ZERO)

func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		body.call("exit_safe_room", room_id)
