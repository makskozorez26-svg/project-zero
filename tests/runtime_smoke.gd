extends SceneTree

func _initialize():
    call_deferred("_run_smoke_test")

func _run_smoke_test():
    var packed = load("res://main.tscn") as PackedScene
    assert(packed != null, "main.tscn failed to load")
    var game = packed.instantiate()
    root.add_child(game)
    await process_frame
    assert(game.has_method("_start_game"), "main controller did not load")
    game._start_game()
    await process_frame
    await process_frame
    assert(is_instance_valid(game.world_root), "level root was not created")
    assert(is_instance_valid(game.player), "player was not created")
    assert(is_instance_valid(game.player.camera), "player camera was not created")
    assert(game.player.camera.current, "player camera is not current")
    assert(get_root().get_camera_3d() != null, "viewport has no active camera")
    assert(is_instance_valid(game.hud), "HUD was not created")
    assert(game.world_root.get_child_count() > 10, "level geometry was not created")
    print("RUNTIME SMOKE TEST PASSED: level, player, camera, HUD and geometry are active")
    quit(0)
