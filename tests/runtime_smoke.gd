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

    # Classic-mode baseline.
    game._start_game()
    for frame in range(6):
        await process_frame

    if not is_instance_valid(game.get("world_root")):
        _fail("classic level root was not created")
        return
    if not is_instance_valid(game.get("player")):
        _fail("classic player was not created")
        return

    var classic_player = game.get("player")
    if not is_instance_valid(classic_player.get("camera")) or not classic_player.get("camera").current:
        _fail("player camera was not created or is not current")
        return
    if root.get_camera_3d() == null:
        _fail("viewport has no active camera")
        return
    if not is_instance_valid(game.get("hud")):
        _fail("classic HUD was not created")
        return
    if game.get("world_root").get_child_count() <= 10:
        _fail("classic level geometry was not created")
        return
    if not game.buy_active:
        _fail("pre-round buy phase did not open")
        return
    game.credits = 1200
    game._purchase_round_weapon("SMG")
    if str(classic_player.weapon_slots["primary"].get("kind","")) != "smg":
        _fail("round purchase did not equip the primary slot")
        return
    classic_player._switch_weapon("pistol")
    if str(classic_player.weapon_data.get("kind","")) != "pistol":
        _fail("pistol weapon switch failed")
        return
    classic_player._switch_weapon("knife")
    if str(classic_player.weapon_data.get("kind","")) != "knife":
        _fail("knife weapon switch failed")
        return
    classic_player._switch_weapon("primary")
    if str(classic_player.weapon_data.get("kind","")) != "smg":
        _fail("switching back to primary weapon failed")
        return
    game._begin_combat_round()
    game.toggle_scoreboard(true)
    if not game.scoreboard_panel.visible:
        _fail("Tab scoreboard did not open")
        return
    game.toggle_scoreboard(false)
    classic_player.take_enemy_damage(200,"BOT-TDM")
    if classic_player.health != 100 or game.session_deaths != 1:
        _fail("TDM player did not respawn after death")
        return

    # Tactical bomb mode, terrorist side, sniper ADS and touch interaction.
    game._return_to_menu()
    await process_frame
    game.selected_mode = 1
    game.selected_side = 1
    game.selected_weapon = "Sniper"
    game._start_game()
    for frame in range(6):
        await process_frame

    if game.player_side != "T":
        _fail("terrorist side selection was not applied")
        return
    if not is_instance_valid(game.get("bomb_status_label")):
        _fail("bomb objective HUD was not created")
        return
    var sniper_player = game.get("player")
    if not sniper_player.aim_button.visible:
        _fail("sniper aim button is not visible")
        return
    if str(sniper_player.weapon_data.get("kind","")) != "sniper":
        _fail("selected sniper weapon data was not applied")
        return
    sniper_player.aim_pressed = true
    sniper_player._physics_process(0.016)
    if not sniper_player.is_aiming or not sniper_player.scope_overlay.visible:
        _fail("sniper ADS did not activate or scope overlay stayed hidden")
        return
    sniper_player.aim_pressed = false
    sniper_player._physics_process(0.016)
    game._begin_combat_round()

    sniper_player.global_position = game.bomb_site_a + Vector3(0,0.5,0)
    sniper_player.interact_pressed = true
    game._update_bomb_mode(3.1)
    if not game.bomb_planted or not is_instance_valid(game.bomb_device):
        _fail("bomb did not plant at site A from hold interaction")
        return
    if not sniper_player.use_button.visible:
        _fail("bomb interaction button is not visible")
        return

    game.register_kill("BOT-TEST",true)
    if game.kill_feed_entries.is_empty() or not game.kill_feed_entries[0].contains("BOT-TEST"):
        _fail("nickname kill feed did not record a kill")
    sniper_player.take_enemy_damage(200,"BOT-CT")
    if sniper_player.health != 0 or game.round_wins_ct != 1:
        _fail("bomb mode player incorrectly respawned instead of losing the round")
        return

    print("RUNTIME SMOKE TEST PASSED: TDM respawn, round purchase, pistol/knife switching, scoreboard, bomb planting, round death and sniper ADS")
    quit(0)
