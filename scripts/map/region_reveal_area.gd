extends Area3D
class_name RegionRevealArea

@export var region_id := "supermarket"

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		get_node("/root/WorldMap").call("reveal_region", region_id)

