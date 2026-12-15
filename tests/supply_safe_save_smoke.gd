extends SceneTree

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var scene := load("res://scenes/world/supermarket.tscn") as PackedScene
    var world := scene.instantiate()
    root.add_child(world)
    await process_frame
    await physics_frame
    await process_frame
    var player := world.get_node("Player")
    var san := root.get_node("SANManager") as SanManager
    var saves := root.get_node("SaveSystem") as GameSaveSystem
    var inventory := player.get("inventory") as PlayerInventory
    var snack := world.get_node_or_null("chocolate_01") as InventoryPickup
    if snack == null or snack.snack_san_restore != 10:
        _fail("巧克力補給沒有建立")
        return
    snack.interact(player)
    if not inventory.has_item("chocolate") or snack.snack_available or snack.snack_respawn_left <= 0.0:
        _fail("拾取補給後沒有加入背包或啟動原位刷新")
        return
    if bool(player.get("inventory_open")):
        player.call("_toggle_inventory")
    snack.set("snack_respawn_left", 0.01)
    await create_timer(0.1).timeout
    if not snack.snack_available or not snack.visible:
        _fail("SAN 補給沒有在計時後原位刷新")
        return
    san.reset_san(60)
    player.call("_use_snack", "chocolate", 10)
    if san.current_san != 70 or inventory.has_item("chocolate"):
        _fail("補給品使用後 SAN/數量錯誤")
        return
    inventory.add_item("cookie", "餅乾")
    san.reset_san(100)
    player.call("_use_snack", "cookie", 15)
    if not inventory.has_item("cookie") or san.current_san != 100:
        _fail("SAN 已滿時應拒絕消耗補給品")
        return
    inventory.remove_item("cookie")

    player.global_position = Vector3(-15.4, 0.05, -10.2)
    await physics_frame
    await physics_frame
    await process_frame
    if not bool(player.get("is_in_safe_room")):
        _fail("玩家進入安全室後未啟用安全狀態")
        return
    var intruder := load("res://scenes/monsters/three_bean_monster.tscn").instantiate() as MonsterAI
    intruder.position = Vector3(-15.4, 0.05, -10.2)
    world.add_child(intruder)
    await physics_frame
    await physics_frame
    var intruder_in_room: Vector3 = world.get_node("safe_room_front").to_local(intruder.global_position)
    if absf(intruder_in_room.x) <= 2.6 and absf(intruder_in_room.z) <= 2.3:
        _fail("怪物可以進入安全室")
        return
    san.reset_san(50)
    await create_timer(1.1).timeout
    if san.current_san < 56:
        _fail("安全室內未漸進恢復 SAN")
        return
    var save_device := world.get_node("SaveDevice_safe_room_front") as SaveDevice
    var camera := player.get_node("CameraPivot/SpringArm3D/Camera3D") as Camera3D
    camera.look_at(save_device.global_position + Vector3(0.0, 0.5, 0.0))
    player.call("attempt_interaction")
    await create_timer(3.2).timeout
    if not (player.get_node("GameplayHUD/SavePanel") as Control).visible:
        _fail("按 E 無法開啟安全記錄設備面板")
        return
    player.call("_close_save_menu")

    var path := "C:/Users/user/OneDrive/game2/Final game/phase7_smoke_save.json"
    saves.set("save_path_override", path)
    var map_state := root.get_node("WorldMap") as MapProgress
    map_state.mark_region_completed("supermarket")
    player.global_position = Vector3(-14.0, 0.05, -9.5)
    san.reset_san(62)
    inventory.add_item("cookie", "餅乾")
    if not saves.save_game(player):
        _fail("安全室內手動存檔失敗：" + String(saves.get("last_error")))
        return
    var saved_position: Vector3 = player.global_position
    player.global_position = Vector3(3.0, 0.05, 4.0)
    san.reset_san(20)
    inventory.remove_item("cookie")
    map_state.completed_regions.clear()
    if not saves.load_game(player):
        _fail("安全室內讀檔失敗：" + String(saves.get("last_error")))
        return
    if not player.global_position.is_equal_approx(saved_position) or san.current_san != 62 or not inventory.has_item("cookie"):
        _fail("讀檔未還原位置、SAN 與背包")
        return
    if not map_state.completed_regions.has("supermarket"):
        _fail("讀檔未保留已完成的區域進度")
        return

    var prior_revivals := int(saves.get("revival_count"))
    if not await saves.restore_last_checkpoint(player):
        _fail("SAN 崩潰後無法返回已存記錄點")
        return
    if san.current_san != 70 or int(saves.get("revival_count")) != prior_revivals + 1 or not player.global_position.is_equal_approx(saved_position):
        _fail("復活後 SAN、次數或存檔位置錯誤")
        return
    for suffix in ["", ".bak", ".tmp"]:
        var file_path: String = path + String(suffix)
        if FileAccess.file_exists(file_path):
            DirAccess.remove_absolute(file_path)
    print("PASS: snack pickup/use, safe-room SAN regeneration, manual save/load, checkpoint revival")
    quit(0)

func _fail(message: String) -> void:
    push_error("FAIL: " + message)
    quit(1)



