extends SceneTree

func _initialize() -> void:
	call_deferred("_run_checks")

func _run_checks() -> void:
	var packed := load("res://scenes/world/supermarket.tscn") as PackedScene
	if packed == null:
		_fail("超市場景無法載入")
		return
	var store := packed.instantiate()
	root.add_child(store)
	await process_frame
	await physics_frame

	var player := store.get_node_or_null("Player") as CharacterBody3D
	if player == null:
		_fail("超市沒有玩家角色")
		return
	if store.get_node_or_null("StoreFloor") == null:
		_fail("超市地板或碰撞不存在")
		return
	if store.get_node_or_null("EntranceSafetyBarrier") != null or store.get_node_or_null("EastBoundaryBarrier") == null:
		_fail("自由探索入口應開放，超市側邊界仍須阻擋")
		return
	if store.get_node_or_null("NeighborhoodRoad") == null or store.get_node_or_null("NeighborhoodGround") == null:
		_fail("超市出口沒有接上社區道路與地面")
		return
	if store.get_node_or_null("NeighborhoodRoad") is StaticBody3D or store.get_node_or_null("NeighborhoodSidewalk") is StaticBody3D:
		_fail("一般道路或人行道不應阻擋玩家通行")
		return
	if store.get_node_or_null("NeighborhoodRoadClosure") != null or store.get_node_or_null("NeighborhoodFarBoundary") != null:
		_fail("住宅區連通道路不應被封路牆阻斷")
		return
	if store.get_node_or_null("BatchedStreetLampPoles") == null:
		_fail("戶外路燈柱沒有合併成 MultiMesh 群組")
		return
	var has_static_prop_batch := false
	for child in store.get_children():
		if child is MultiMeshInstance3D and String(child.name).begins_with("StaticBoxBatch_"):
			has_static_prop_batch = true
			break
	if not has_static_prop_batch:
		_fail("戶外花圃等不互動造物沒有使用靜態批次繪製")
		return
	if store.get_node_or_null("WarehousePartitionLeft") == null or store.get_node_or_null("CheckoutCounter_01") == null:
		_fail("倉庫或收銀區未建立")
		return
	if store.get_node_or_null("ThreeBeanMonster") != null:
		_fail("自由探索表世界不應出現怪物")
		return
	if store.get_node_or_null("SupermarketEmployeeNPC") == null:
		_fail("自由探索超市缺少員工 NPC")
		return
	for npc_name in ["StreetNPC_Lin", "StreetNPC_Zhe", "StreetNPC_Zhou"]:
		if store.get_node_or_null(npc_name) == null:
			_fail("社區街道缺少 NPC：" + npc_name)
			return
	var dog := store.get_node_or_null("黃狗")
	var dog_head := dog.get_node_or_null("AnimalModelRoot/SoftRoundBody/RoundedHead") as Node3D if dog != null else null
	var dog_eye := dog_head.get_node_or_null("GlossyEye") as MeshInstance3D if dog_head != null else null
	if dog_eye == null or absf(dog_eye.position.z) > 0.25:
		_fail("狗眼睛仍與頭部表面分離")
		return
	var dog_highlight := dog_head.get_node_or_null("EyeHighlight") as MeshInstance3D if dog_head != null else null
	if dog_highlight == null or dog_highlight.get_parent() != dog_head:
		_fail("狗的眼白沒有固定在頭部模型上")
		return
	var cat := store.get_node_or_null("橘貓")
	var cat_head := cat.get_node_or_null("AnimalModelRoot/SoftRoundBody/RoundedHead") as Node3D if cat != null else null
	var cat_eye := cat_head.get_node_or_null("EyeHighlight") as MeshInstance3D if cat_head != null else null
	if cat_eye == null or absf(cat_eye.position.z) > 0.25:
		_fail("貓眼睛仍與頭部表面分離")
		return
	var cat_neck := cat.get_node_or_null("AnimalModelRoot/SoftRoundBody/ChestNeckBlend") as MeshInstance3D if cat != null else null
	if cat_neck == null or (cat_neck.scale.y if cat_neck != null else 0.0) < 0.3:
		_fail("貓頭與身體之間缺少連續頸胸輪廓")
		return
	var hydrant_grounded := false
	var hydrant_body := store.get_node_or_null("FireHydrantDecorations/FireHydrant_00/FireHydrantBody") as MeshInstance3D
	if hydrant_body != null:
		var hydrant_bottom := hydrant_body.global_position.y - (hydrant_body.mesh as BoxMesh).size.y * 0.5
		hydrant_grounded = hydrant_bottom >= -0.08 and hydrant_bottom <= 0.0
	if not hydrant_grounded:
		_fail("消防栓底部沒有貼近地面")
		return
	var outdoor_scene := load("res://scenes/world/outdoor_zone.tscn") as PackedScene
	var outdoor := outdoor_scene.instantiate()
	root.add_child(outdoor)
	await process_frame
	var return_trigger := outdoor.get_node_or_null("ZoneTransition_supermarket_to_outdoor") as Area3D
	if return_trigger == null or return_trigger.get("negative_zone_id") != "supermarket" or return_trigger.get("positive_zone_id") != "outdoor":
		_fail("戶外道路缺少返回超市的轉場")
		return
	var street_npc := store.get_node_or_null("StreetNPC_Lin")
	var npc_coat := street_npc.get_node_or_null("StreetResidentVisuals/CoatBody") as MeshInstance3D if street_npc != null else null
	var npc_head := street_npc.get_node_or_null("StreetResidentVisuals/Head") as MeshInstance3D if street_npc != null else null
	var coat_top := npc_coat.position.y + ((npc_coat.mesh as BoxMesh).size.y * 0.5) if npc_coat != null else 0.0
	var head_bottom := npc_head.position.y - npc_head.scale.y * 0.5 if npc_head != null else INF
	if npc_coat == null or npc_head == null or head_bottom > coat_top:
		_fail("街道 NPC 頭部與身體之間仍有懸空縫隙")
		return
	var staff_door := store.get_node("StaffPassageDoor") as LockedDoor
	var door_blocker := staff_door.get_node("DoorHinge/DoorBody/CollisionShape3D") as CollisionShape3D
	if (door_blocker.shape as BoxShape3D).size.z < 2.6:
		_fail("員工通道門碰撞沒有封住門框縫隙")
		return
	var racks := 0
	for child in store.get_children():
		if child is StaticBody3D and String(child.name).begins_with("AisleRack_"):
			racks += 1
	if racks != 5:
		_fail("貨架排數錯誤：%d" % racks)
		return

	# Entering the play area should place the player on the floor.
	for _frame in range(8):
		await physics_frame
	if not player.is_on_floor():
		_fail("玩家沒有站在超市地板上")
		return
	player.global_position = Vector3(19.0, 0.05, 0.0)
	Input.action_press("move_right")
	for _frame in range(45):
		await physics_frame
	Input.action_release("move_right")
	if player.global_position.x >= 20.0 or not player.is_on_floor():
		_fail("玩家可以走出超市地板邊界")
		return
	print("PASS: supermarket scene, player/floor, outside return trigger, grounded hydrants, attached dog/cat eyes, checkout, warehouse, and five aisles")
	quit(0)

func _fail(message: String) -> void:
	push_error("FAIL: " + message)
	quit(1)
