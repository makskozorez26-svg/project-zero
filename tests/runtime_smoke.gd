extends SceneTree

func _initialize():
    call_deferred("_run_smoke_test")

func _fail(message: String) -> void:
    push_error("RUNTIME SMOKE TEST FAILED: " + message)
    quit(1)

func _run_smoke_test() -> void:
    var packed := load("res://main.tscn") as PackedScene
    if packed == null:
        _fail("main.tscn failed to load")
        return

    var game := packed.instantiate()
    root.add_child(game)
    await process_frame

    if not game.has_method("_start_game"):
        _fail("main controller did not load")
        return

    game._start_game()
    for frame in range(6):
        await process_frame

    if not is_instance_valid(game.get("world_root")):
        _fail("level root was not created")
        return
    if not is_instance_valid(game.get("player")):
        _fail("player was not created")
        return

    var player_node = game.get("player")
    if not is_instance_valid(player_node.get("camera")):
        _fail("player camera was not created")
        return
    if not player_node.get("camera").current:
        _fail("player camera is not current")
        return
    if root.get_camera_3d() == null:
        _fail("viewport has no active camera")
        return
    if not is_instance_valid(game.get("hud")):
        _fail("HUD was not created")
        return
    if game.get("world_root").get_child_count() <= 10:
        _fail("level geometry was not created")
        return

    print("RUNTIME SMOKE TEST PASSED: level, player, active camera, HUD and geometry are active")
    quit(0)
