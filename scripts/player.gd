extends CharacterBody3D

var world
var camera
var pitch = 0.0
var yaw = 0.0
var speed = 5.2
var health = 100
var ammo = 30
var reserve = 150
var fire_timer = 0.0
var reload_timer = 0.0
var reload_amount = 0
var joystick_id = -1
var joystick_origin = Vector2.ZERO
var joystick_value = Vector2.ZERO
var look_touch_id = -1
var last_look = Vector2.ZERO
var touch_actions = {}
var fire_button
var weapon_button
var scoreboard_button
var sprint_button
var jump_button
var reload_button
var aim_button
var use_button
var interact_pressed = false
var scope_overlay
var fire_pressed = false
var aim_pressed = false
var is_aiming = false
var weapon_data = {}
var weapon_name = "AR-4"
var weapon_slots = {}
var weapon_ammo = {}
var weapon_reserve = {}
var weapon_model
var weapon_magazine
var reload_tween
var mobile_ui
var mobile_layer
var health_flash = 0.0
var jump_requested = false
var recoil_pitch = 0.0
var recoil_return_speed = 8.0
var ground_acceleration = 24.0
var ground_braking = 30.0
var bullet_script = preload("res://scripts/projectile.gd")

func setup(main, data):
    world = main
    weapon_data = data.duplicate(true)
    weapon_name = str(data.name)
    ammo = int(data.mag)
    reserve = int(data.reserve)
    weapon_slots = {"primary": data.duplicate(true), "pistol": world.WEAPONS["Pistol"].duplicate(true), "knife": world.WEAPONS["Knife"].duplicate(true)}
    weapon_ammo[weapon_name] = ammo
    weapon_reserve[weapon_name] = reserve
    var col = CollisionShape3D.new()
    var capsule = CapsuleShape3D.new()
    capsule.radius = 0.38
    capsule.height = 1.75
    col.shape = capsule
    add_child(col)
    camera = Camera3D.new()
    camera.position = Vector3(0,0.55,0)
    camera.current = false
    camera.fov = 78.0
    camera.near = 0.05
    camera.far = 250.0
    add_child(camera)
    camera.make_current()
    call_deferred("_activate_game_camera")
    _build_weapon_model()
    _make_mobile_ui()
    _add_actions()

func _activate_game_camera():
    if is_instance_valid(camera) and is_inside_tree():
        camera.make_current()

func _add_actions():
    var actions = ["move_forward","move_back","move_left","move_right","fire","reload","jump","aim"]
    for action in actions:
        if not InputMap.has_action(action):
            InputMap.add_action(action)
    _bind_key("move_forward",KEY_W)
    _bind_key("move_back",KEY_S)
    _bind_key("move_left",KEY_A)
    _bind_key("move_right",KEY_D)
    _bind_key("reload",KEY_R)
    _bind_key("jump",KEY_SPACE)
    if InputMap.action_get_events("fire").is_empty():
        var mouse = InputEventMouseButton.new()
        mouse.button_index = MOUSE_BUTTON_LEFT
        InputMap.action_add_event("fire",mouse)
    if InputMap.action_get_events("aim").is_empty():
        var aim_mouse = InputEventMouseButton.new()
        aim_mouse.button_index = MOUSE_BUTTON_RIGHT
        InputMap.action_add_event("aim",aim_mouse)

func _bind_key(action,keycode):
    if InputMap.action_get_events(action).is_empty():
        var event = InputEventKey.new()
        event.physical_keycode = keycode
        InputMap.action_add_event(action,event)

func _material(color, metallic = 0.4, roughness = 0.42):
    var mat = StandardMaterial3D.new()
    mat.albedo_color = color
    mat.metallic = metallic
    mat.roughness = roughness
    return mat

func _build_weapon_model():
    weapon_model = Node3D.new()
    weapon_model.position = Vector3(0.31,-0.28,-0.58)
    camera.add_child(weapon_model)
    var kind = str(weapon_data.get("kind","rifle"))
    var dark = _material(Color(0.055,0.068,0.075),0.72,0.32)
    var body = _material(Color(0.13,0.16,0.17),0.35,0.52)
    var grip = _material(Color(0.19,0.16,0.12),0.05,0.88)
    var steel = _material(Color(0.34,0.38,0.39),0.85,0.24)
    var bronze = _material(Color(0.36,0.24,0.12),0.58,0.4)
    _weapon_box(Vector3(0,0,0),Vector3(0.14,0.14,0.36),body)
    match kind:
        "knife":
            _weapon_box(Vector3(0,-0.01,-0.22),Vector3(0.035,0.055,0.36),steel)
            _weapon_box(Vector3(0,-0.01,-0.43),Vector3(0.012,0.035,0.22),bronze)
            _weapon_box(Vector3(0,-0.01,0.02),Vector3(0.075,0.075,0.18),grip)
            _weapon_box(Vector3(0,-0.01,-0.10),Vector3(0.14,0.035,0.045),dark)
            return
        "pistol":
            _weapon_box(Vector3(0,0.055,-0.19),Vector3(0.105,0.075,0.30),dark)
            _weapon_box(Vector3(0,-0.13,0.10),Vector3(0.09,0.23,0.12),grip)
            _weapon_box(Vector3(0,0.01,-0.39),Vector3(0.045,0.045,0.16),steel)
            _weapon_box(Vector3(0,0.12,-0.16),Vector3(0.08,0.035,0.08),dark)
        "revolver":
            _weapon_cylinder(Vector3(0,0.0,-0.18),0.09,0.17,steel)
            _weapon_box(Vector3(0,-0.13,0.08),Vector3(0.09,0.23,0.13),grip)
            _weapon_box(Vector3(0,0.03,-0.39),Vector3(0.055,0.055,0.30),dark)
            _weapon_box(Vector3(0,0.12,-0.18),Vector3(0.07,0.035,0.1),steel)
        "shotgun":
            _weapon_box(Vector3(0,0,-0.36),Vector3(0.06,0.06,0.72),steel)
            _weapon_box(Vector3(0,-0.08,-0.1),Vector3(0.12,0.13,0.32),grip)
            _weapon_box(Vector3(0,-0.13,0.13),Vector3(0.11,0.26,0.13),bronze)
            _weapon_cylinder(Vector3(0,-0.10,-0.33),0.045,0.55,dark)
            _weapon_box(Vector3(0,0.13,-0.15),Vector3(0.06,0.045,0.35),dark)
        "dmr","sniper":
            _weapon_box(Vector3(0,0,-0.35),Vector3(0.065,0.065,0.88),steel)
            _weapon_box(Vector3(0,0.14,-0.13),Vector3(0.12,0.12,0.32),dark)
            _weapon_box(Vector3(0,0.21,-0.13),Vector3(0.09,0.045,0.24),bronze)
            _weapon_box(Vector3(0,-0.12,0.1),Vector3(0.11,0.22,0.14),grip)
            if kind == "sniper":
                _weapon_cylinder(Vector3(0,0.20,-0.13),0.065,0.32,steel)
        "lmg":
            _weapon_box(Vector3(0,0,-0.34),Vector3(0.075,0.075,0.78),steel)
            _weapon_box(Vector3(0,-0.17,-0.05),Vector3(0.15,0.28,0.22),dark)
            _weapon_box(Vector3(0,-0.10,0.12),Vector3(0.12,0.24,0.13),grip)
            _weapon_box(Vector3(0,0.12,-0.12),Vector3(0.08,0.045,0.32),dark)
        "smg":
            _weapon_box(Vector3(0,0,-0.24),Vector3(0.07,0.07,0.50),steel)
            _weapon_box(Vector3(0,-0.15,-0.05),Vector3(0.08,0.28,0.12),dark)
            _weapon_box(Vector3(0,0.13,-0.07),Vector3(0.07,0.04,0.24),bronze)
        "burst":
            _weapon_box(Vector3(0,0,-0.33),Vector3(0.07,0.07,0.68),steel)
            _weapon_box(Vector3(0,-0.15,0.09),Vector3(0.10,0.25,0.14),grip)
            _weapon_box(Vector3(0,0.12,-0.10),Vector3(0.08,0.045,0.25),dark)
        _:
            _weapon_box(Vector3(0,0,-0.31),Vector3(0.07,0.07,0.66),steel)
            _weapon_box(Vector3(0,-0.13,0.1),Vector3(0.10,0.24,0.14),grip)
            _weapon_box(Vector3(0,0.12,-0.12),Vector3(0.07,0.045,0.27),dark)
            _weapon_box(Vector3(0,-0.08,-0.12),Vector3(0.08,0.17,0.14),body)
    weapon_magazine = MeshInstance3D.new()
    var mag_mesh = BoxMesh.new()
    mag_mesh.size = Vector3(0.095,0.22,0.13)
    weapon_magazine.mesh = mag_mesh
    weapon_magazine.position = Vector3(0,-0.17,0.08)
    weapon_magazine.material_override = grip
    weapon_model.add_child(weapon_magazine)
    _weapon_box(Vector3(0,0.09,0.04),Vector3(0.04,0.035,0.11),bronze)
    # Additional long-gun silhouette: barrel, muzzle, top rail and iron sights.
    if kind != "pistol" and kind != "revolver":
        _weapon_box(Vector3(0,0.015,-0.34),Vector3(0.13,0.11,0.38),body)
        _weapon_cylinder(Vector3(0,0,-0.63),0.027,0.42,steel)
        _weapon_cylinder(Vector3(0,0,-0.86),0.038,0.075,dark)
        _weapon_box(Vector3(0,0.105,-0.20),Vector3(0.075,0.045,0.31),dark)
        _weapon_box(Vector3(0,0.16,-0.20),Vector3(0.035,0.075,0.045),steel)
        _weapon_box(Vector3(0,0.12,-0.77),Vector3(0.045,0.06,0.05),dark)
        _weapon_box(Vector3(0,-0.12,-0.13),Vector3(0.105,0.20,0.12),dark)
        _weapon_box(Vector3(0,-0.19,0.12),Vector3(0.11,0.12,0.24),grip)
    else:
        _weapon_box(Vector3(0,0.11,-0.18),Vector3(0.045,0.045,0.05),steel)
        _weapon_box(Vector3(0,-0.08,0.10),Vector3(0.105,0.12,0.12),grip)

func _weapon_box(pos,size,mat):
    var mesh = MeshInstance3D.new()
    var box = BoxMesh.new()
    box.size = size
    mesh.mesh = box
    mesh.position = pos
    mesh.material_override = mat
    weapon_model.add_child(mesh)

func _weapon_cylinder(pos,radius,height,mat):
    var mesh = MeshInstance3D.new()
    var cyl = CylinderMesh.new()
    cyl.top_radius = radius
    cyl.bottom_radius = radius
    cyl.height = height
    mesh.mesh = cyl
    mesh.position = pos
    mesh.rotation.x = PI/2.0
    mesh.material_override = mat
    weapon_model.add_child(mesh)

func _input(event):
    if event is InputEventKey and event.keycode == KEY_TAB:
        if is_instance_valid(world):
            world.toggle_scoreboard(event.pressed)
    elif event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_1:
            _switch_weapon("primary")
        elif event.keycode == KEY_2:
            _switch_weapon("pistol")
        elif event.keycode == KEY_3 or event.keycode == KEY_Q:
            _switch_weapon("knife")
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
        _toggle_aim()
    elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        yaw -= event.relative.x * 0.0022
        pitch = clampf(pitch - event.relative.y * 0.0022,-1.35,1.35)
    elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    elif event is InputEventScreenTouch:
        if event.pressed:
            var action = _touch_button_at(event.position)
            if action != "":
                touch_actions[event.index] = action
                _set_touch_action(action,true)
            elif event.position.x < get_viewport().get_visible_rect().size.x * 0.42 and joystick_id == -1:
                joystick_id = event.index
                joystick_origin = event.position
                joystick_value = Vector2.ZERO
            elif look_touch_id == -1:
                look_touch_id = event.index
                last_look = event.position
        else:
            if touch_actions.has(event.index):
                _set_touch_action(str(touch_actions[event.index]),false)
                touch_actions.erase(event.index)
            if event.index == joystick_id:
                joystick_id = -1
                joystick_value = Vector2.ZERO
            if event.index == look_touch_id:
                look_touch_id = -1
    elif event is InputEventScreenDrag:
        if touch_actions.has(event.index):
            return
        if event.index == joystick_id:
            joystick_value = ((event.position - joystick_origin) / 72.0).limit_length(1.0)
        elif event.index == look_touch_id:
            var delta = event.position - last_look
            yaw -= delta.x * 0.0042
            pitch = clampf(pitch - delta.y * 0.0042,-1.35,1.35)
            last_look = event.position

func _unhandled_input(_event):
    pass

func _touch_button_at(pos):
    for pair in [[fire_button,"fire"],[weapon_button,"switch"],[scoreboard_button,"scoreboard"],[reload_button,"reload"],[jump_button,"jump"],[sprint_button,"sprint"],[aim_button,"aim"],[use_button,"interact"]]:
        var control = pair[0]
        if is_instance_valid(control) and control.visible and control.get_global_rect().has_point(pos):
            return pair[1]
    return ""

func _set_touch_action(action,pressed):
    match action:
        "fire":
            fire_pressed = pressed
        "switch":
            if pressed:
                _cycle_weapon()
        "scoreboard":
            if is_instance_valid(world):
                world.toggle_scoreboard(pressed)
        "reload":
            if pressed:
                _reload()
        "jump":
            if pressed:
                _jump()
        "sprint":
            speed = 7.6 if pressed else 5.2
        "aim":
            if pressed:
                _toggle_aim()
        "interact":
            interact_pressed = pressed


func _toggle_aim():
    var sniper_class = str(weapon_data.get("kind","")) in ["sniper","dmr"]
    if sniper_class:
        aim_pressed = not aim_pressed
        is_aiming = aim_pressed

func _physics_process(delta):
    rotation.y = yaw
    recoil_pitch = move_toward(recoil_pitch,0.0,recoil_return_speed * delta)
    camera.rotation.x = clampf(pitch + recoil_pitch,-1.35,1.35)
    var sniper_class = str(weapon_data.get("kind","")) == "sniper" or str(weapon_data.get("kind","")) == "dmr"
    is_aiming = sniper_class and aim_pressed
    var target_fov = 24.0 if str(weapon_data.get("kind","")) == "sniper" else 38.0
    camera.fov = lerpf(camera.fov,target_fov if is_aiming else 78.0,clampf(delta*12.0,0.0,1.0))
    if is_instance_valid(weapon_model):
        var target_weapon_pos = Vector3(0.0,-0.23,-0.42) if is_aiming else Vector3(0.31,-0.28,-0.58)
        weapon_model.position = weapon_model.position.lerp(target_weapon_pos,clampf(delta*10.0,0.0,1.0))
        # The 3D optic body was covering the center of the sight picture.
        # Hide the first-person weapon only while scoped; the world stays fully visible.
        weapon_model.visible = not (is_aiming and str(weapon_data.get("kind","")) == "sniper")
    if is_instance_valid(scope_overlay):
        scope_overlay.visible = is_aiming and str(weapon_data.get("kind","")) == "sniper"
    fire_timer = maxf(0.0,fire_timer-delta)
    if reload_timer > 0.0:
        reload_timer = maxf(0.0,reload_timer-delta)
        if reload_timer <= 0.0:
            var loaded = min(reload_amount,reserve)
            ammo += loaded
            reserve -= loaded
            reload_amount = 0
    var input_vector = Vector2(Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),Input.get_action_strength("move_back") - Input.get_action_strength("move_forward"))
    if joystick_value.length() > 0.08:
        input_vector = joystick_value
    var direction = (transform.basis * Vector3(input_vector.x,0,input_vector.y)).normalized()
    var target_velocity = direction * speed
    var horizontal_rate = ground_acceleration if input_vector.length() > 0.08 else ground_braking
    if not is_on_floor():
        horizontal_rate *= 0.32
        velocity.y -= 22.0 * delta
    else:
        velocity.y = -0.1
    velocity.x = move_toward(velocity.x,target_velocity.x,horizontal_rate * delta)
    velocity.z = move_toward(velocity.z,target_velocity.z,horizontal_rate * delta)
    if (Input.is_action_just_pressed("jump") or jump_requested) and is_on_floor():
        velocity.y = 6.0
    jump_requested = false
    move_and_slide()
    if Input.is_action_just_pressed("reload"):
        _reload()
    if fire_pressed or Input.is_action_pressed("fire"):
        _shoot()
    if is_instance_valid(world):
        world.update_hud()

func equip_primary(data):
    var was_primary = weapon_name == str(weapon_slots.get("primary",{}).get("name",""))
    weapon_slots["primary"] = data.duplicate(true)
    if was_primary:
        _switch_weapon("primary")

func _switch_weapon(slot):
    if not weapon_slots.has(slot) or not is_instance_valid(world) or (not world.combat_active and not world.buy_active):
        return
    var next_data: Dictionary = weapon_slots[slot]
    if str(next_data.get("name","")) == weapon_name:
        return
    weapon_ammo[weapon_name] = ammo
    weapon_reserve[weapon_name] = reserve
    if is_instance_valid(weapon_model):
        weapon_model.queue_free()
    weapon_data = next_data.duplicate(true)
    weapon_name = str(weapon_data.name)
    ammo = int(weapon_ammo.get(weapon_name, int(weapon_data.mag)))
    reserve = int(weapon_reserve.get(weapon_name, int(weapon_data.reserve)))
    reload_timer = 0.0
    reload_amount = 0
    aim_pressed = false
    is_aiming = false
    _build_weapon_model()
    if is_instance_valid(aim_button):
        aim_button.visible = str(weapon_data.get("kind","")) in ["sniper","dmr"]
    if is_instance_valid(world):
        world.update_hud()

func _cycle_weapon():
    var current = "primary"
    if weapon_name == str(weapon_slots.get("pistol",{}).get("name","")):
        current = "pistol"
    elif weapon_name == str(weapon_slots.get("knife",{}).get("name","")):
        current = "knife"
    var order = ["primary","pistol","knife"]
    _switch_weapon(order[(order.find(current)+1) % order.size()])

func _knife_attack():
    fire_timer = 0.55
    var origin = camera.global_position
    var direction = -camera.global_transform.basis.z
    var query = PhysicsRayQueryParameters3D.create(origin,origin+direction*2.35)
    query.exclude = [get_rid()]
    query.collision_mask = 3
    query.collide_with_areas = true
    var hit = get_world_3d().direct_space_state.intersect_ray(query)
    if hit.is_empty():
        return
    var collider = hit.collider
    var enemy = collider.get_parent() if collider is Area3D else collider
    if is_instance_valid(enemy) and enemy.has_method("take_damage") and not enemy.dead:
        var headshot = collider is Area3D and collider.has_meta("head_hitbox")
        var killed = enemy.take_damage(100 if headshot else 65,headshot)
        if is_instance_valid(world):
            world.show_hit_feedback(headshot,killed)
            if killed:
                world.register_kill(str(enemy.get_meta("callsign","BOT")),headshot)

func _shoot():
    if fire_timer > 0.0 or reload_timer > 0.0 or not is_instance_valid(world) or not world.combat_active:
        return
    if str(weapon_data.get("kind","")) == "knife":
        _knife_attack()
        return
    if ammo <= 0:
        _reload()
        return
    ammo -= 1
    fire_timer = float(weapon_data.rate)
    _eject_casing()
    var origin = camera.global_position
    var kind = str(weapon_data.get("kind","rifle"))
    var movement_factor = clampf(Vector2(velocity.x,velocity.z).length() / 7.6,0.0,1.0)
    var airborne_factor = 1.0 if not is_on_floor() else 0.0
    var spread = float(weapon_data.spread) + movement_factor * 0.012 + airborne_factor * 0.018
    if is_aiming:
        spread *= 0.12
    var max_range = 140.0 if kind == "sniper" or kind == "dmr" else 90.0
    var pellets = int(weapon_data.pellets)
    for i in range(pellets):
        var direction = -camera.global_transform.basis.z
        direction += camera.global_transform.basis.x * randf_range(-spread,spread)
        direction += camera.global_transform.basis.y * randf_range(-spread,spread)
        direction = direction.normalized()
        var query = PhysicsRayQueryParameters3D.create(origin,origin+direction*max_range)
        query.exclude = [get_rid()]
        query.collision_mask = 3
        query.collide_with_areas = true
        query.collide_with_bodies = true
        var hit = get_world_3d().direct_space_state.intersect_ray(query)
        var tracer_end = hit.position if not hit.is_empty() else origin + direction * minf(max_range,18.0)
        _draw_shot_tracer(origin + direction * 0.45,tracer_end)
        if hit.is_empty():
            continue
        var collider = hit.collider
        var enemy = collider.get_parent() if collider is Area3D else collider
        if is_instance_valid(enemy) and enemy.has_method("take_damage") and not enemy.dead:
            var headshot = collider is Area3D and collider.has_meta("head_hitbox")
            var final_damage = int(round(float(weapon_data.damage) * float(weapon_data.head_mult))) if headshot else int(weapon_data.damage)
            var killed = enemy.take_damage(final_damage,headshot)
            if is_instance_valid(world):
                world.show_hit_feedback(headshot,killed)
                if killed:
                    world.register_kill(str(enemy.get_meta("callsign","BOT")),headshot)
    var muzzle = origin + (-camera.global_transform.basis.z * 0.75) + camera.global_transform.basis.x * 0.20
    recoil_pitch = minf(recoil_pitch + (0.008 + spread * 0.32),0.14)
    _muzzle_flash(muzzle)
    if is_instance_valid(weapon_model):
        weapon_model.position.z = -0.49
        var tween = create_tween()
        tween.tween_property(weapon_model,"position:z",-0.58,0.10)
func _draw_shot_tracer(start_pos,end_pos):
    if not is_instance_valid(world) or not is_instance_valid(world.world_root):
        return
    var mesh = ImmediateMesh.new()
    var material = StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.albedo_color = Color(1.0,0.78,0.38,0.68)
    material.emission_enabled = true
    material.emission = Color(1.0,0.42,0.12)
    material.emission_energy_multiplier = 1.8
    mesh.surface_begin(Mesh.PRIMITIVE_LINES,material)
    mesh.surface_add_vertex(start_pos)
    mesh.surface_add_vertex(start_pos.lerp(end_pos,0.24))
    mesh.surface_end()
    var tracer = MeshInstance3D.new()
    tracer.mesh = mesh
    world.world_root.add_child(tracer)
    tracer.add_to_group("combat_transients")
    get_tree().create_timer(0.075).timeout.connect(tracer.queue_free)

func _muzzle_flash(pos):
    var flash_mesh = MeshInstance3D.new()
    var flash_shape = SphereMesh.new()
    flash_shape.radius = 0.075
    flash_shape.height = 0.15
    flash_mesh.mesh = flash_shape
    var flash_mat = StandardMaterial3D.new()
    flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    flash_mat.albedo_color = Color(1.0,0.62,0.18,0.95)
    flash_mat.emission_enabled = true
    flash_mat.emission = Color(1.0,0.28,0.04)
    flash_mat.emission_energy_multiplier = 4.0
    flash_mesh.material_override = flash_mat
    camera.add_child(flash_mesh)
    flash_mesh.position = camera.to_local(pos)
    flash_mesh.scale = Vector3(1.8,0.75,0.75)
    get_tree().create_timer(0.055).timeout.connect(flash_mesh.queue_free)
    var flash = OmniLight3D.new()
    flash.light_color = Color(1.0,0.62,0.22)
    flash.light_energy = 2.0
    flash.omni_range = 3.0
    flash.position = camera.to_local(pos)
    camera.add_child(flash)
    var timer = get_tree().create_timer(0.055)
    timer.timeout.connect(flash.queue_free)

func _eject_casing():
    var casing = RigidBody3D.new()
    casing.mass = 0.025
    casing.gravity_scale = 1.0
    var mesh = MeshInstance3D.new()
    var cylinder = CylinderMesh.new()
    cylinder.top_radius = 0.012
    cylinder.bottom_radius = 0.012
    cylinder.height = 0.055
    mesh.mesh = cylinder
    var brass = StandardMaterial3D.new()
    brass.albedo_color = Color(0.78,0.52,0.16)
    brass.metallic = 0.85
    brass.roughness = 0.25
    mesh.material_override = brass
    casing.add_child(mesh)
    var shape = CollisionShape3D.new()
    var sphere = SphereShape3D.new()
    sphere.radius = 0.025
    shape.shape = sphere
    casing.add_child(shape)
    world.world_root.add_child(casing)
    casing.global_position = camera.global_position + camera.global_transform.basis.x * 0.28 - camera.global_transform.basis.z * 0.35
    var impulse = camera.global_transform.basis.x * randf_range(1.1,1.8) + Vector3.UP * randf_range(1.0,1.6) - camera.global_transform.basis.z * 0.3
    casing.apply_central_impulse(impulse)
    casing.apply_torque_impulse(Vector3(randf(),randf(),randf()) * 0.08)
    get_tree().create_timer(4.0).timeout.connect(casing.queue_free)

func _reload():
    if reload_timer > 0.0 or ammo >= int(weapon_data.mag) or reserve <= 0 or not is_instance_valid(world) or not world.combat_active:
        return
    reload_amount = int(weapon_data.mag) - ammo
    reload_timer = float(weapon_data.reload)
    _play_reload_animation()

func _play_reload_animation():
    if not is_instance_valid(weapon_model):
        return
    if is_instance_valid(reload_tween) and reload_tween.is_running():
        reload_tween.kill()
    weapon_magazine.position = Vector3(0,-0.17,0.08)
    weapon_model.position = Vector3(0.31,-0.28,-0.58)
    weapon_model.rotation = Vector3.ZERO
    reload_tween = create_tween()
    reload_tween.tween_property(weapon_model,"rotation:x",-0.34,0.22)
    reload_tween.parallel().tween_property(weapon_model,"position:y",-0.43,0.22)
    reload_tween.tween_property(weapon_magazine,"position:y",-0.48,0.24)
    reload_tween.parallel().tween_property(weapon_model,"rotation:z",-0.10,0.24)
    reload_tween.tween_property(weapon_magazine,"position:y",-0.17,0.20)
    reload_tween.tween_property(weapon_model,"rotation:x",0.0,0.24)
    reload_tween.parallel().tween_property(weapon_model,"rotation:z",0.0,0.24)
    reload_tween.parallel().tween_property(weapon_model,"position:y",-0.28,0.24)

func take_enemy_damage(amount,attacker_name = "BOT"):
    if not is_instance_valid(world) or not world.combat_active:
        return
    health = maxi(0,health-amount)
    if health <= 0:
        if is_instance_valid(world):
            world.register_player_death(attacker_name)
        if is_instance_valid(world) and world.selected_mode == 1:
            # In Bomb Defusal, death costs the purchased primary weapon.
            # Keep the sidearm, and let the next buy phase purchase a new primary.
            weapon_slots["primary"] = weapon_slots["pistol"].duplicate(true)
            world.selected_weapon = "Pistol"
            _switch_weapon("pistol")
            world._save()
            health = 0
            velocity = Vector3.ZERO
            set_physics_process(false)
            world._finish_bomb_round(world.player_side == "CT")
        else:
            # TDM respawn must clear every movement component before teleporting.
            # Otherwise a jump/fall impulse from the death frame carries into the spawn.
            velocity = Vector3.ZERO
            jump_requested = false
            health = 100
            global_position = Vector3(0,1.0,25) if world.player_side == "CT" else Vector3(0,1.0,-25)
            set_physics_process(true)
    if is_instance_valid(world):
        world.update_hud()

func _make_mobile_ui():
    mobile_layer = CanvasLayer.new()
    add_child(mobile_layer)
    mobile_ui = Control.new()
    mobile_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mobile_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
    mobile_layer.add_child(mobile_ui)
    # Buttons are visual-only controls; all fingers are routed by _input so
    # movement, aim, jump, sprint and fire can remain active simultaneously.
    fire_button = _make_button("●\nFIRE",Vector2(92,92),Vector2(-108,-104),Color(0.76,0.16,0.12,0.92))
    weapon_button = _make_button("1 / 2 / 3\nSWAP",Vector2(78,66),Vector2(-510,-18),Color(0.18,0.28,0.34,0.94))
    scoreboard_button = _make_button("TAB",Vector2(70,50),Vector2(-510,-82),Color(0.15,0.22,0.28,0.94))
    aim_button = _make_button("◎\nAIM",Vector2(74,74),Vector2(-410,-108),Color(0.12,0.24,0.34,0.94))
    aim_button.visible = str(weapon_data.get("kind","")) == "sniper" or str(weapon_data.get("kind","")) == "dmr"
    use_button = _make_button("E\nUSE",Vector2(64,64),Vector2(-410,-198),Color(0.48,0.32,0.12,0.94))
    use_button.visible = is_instance_valid(world) and world.selected_mode == 1
    scope_overlay = Control.new()
    scope_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    scope_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    scope_overlay.visible = false
    scope_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    mobile_ui.add_child(scope_overlay)
    var scope_h = ColorRect.new()
    scope_h.color = Color(0.02,0.025,0.03,0.78)
    scope_h.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    scope_h.position = Vector2(-85,-1)
    scope_h.size = Vector2(170,2)
    scope_overlay.add_child(scope_h)
    var scope_v = ColorRect.new()
    scope_v.color = Color(0.02,0.025,0.03,0.78)
    scope_v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    scope_v.position = Vector2(-1,-85)
    scope_v.size = Vector2(2,170)
    scope_overlay.add_child(scope_v)
    var scope_dot = ColorRect.new()
    scope_dot.color = Color(0.9,0.25,0.12,0.95)
    scope_dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    scope_dot.position = Vector2(-2,-2)
    scope_dot.size = Vector2(4,4)
    scope_overlay.add_child(scope_dot)
    reload_button = _make_button("↻",Vector2(62,62),Vector2(-225,-104),Color(0.10,0.19,0.24,0.94))
    jump_button = _make_button("↑",Vector2(70,70),Vector2(-126,-218),Color(0.12,0.29,0.24,0.94))
    sprint_button = _make_button("»",Vector2(70,70),Vector2(-315,-104),Color(0.12,0.22,0.28,0.94))
    var hint = Label.new()
    hint.text = "MOVE"
    hint.position = Vector2(28,-42)
    hint.anchor_top = 1
    hint.anchor_bottom = 1
    hint.add_theme_font_size_override("font_size",12)
    hint.modulate = Color(0.8,0.9,1,0.55)
    mobile_ui.add_child(hint)

func _make_button(label_text,button_size,offset,tint):
    var button = Button.new()
    button.text = label_text
    button.size = button_size
    button.position = offset
    button.anchor_left = 1
    button.anchor_top = 1
    button.anchor_right = 1
    button.anchor_bottom = 1
    button.focus_mode = Control.FOCUS_NONE
    button.mouse_filter = Control.MOUSE_FILTER_IGNORE
    button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
    var normal = StyleBoxFlat.new()
    normal.bg_color = tint
    normal.border_color = Color(0.72,0.83,0.87,0.8)
    normal.set_border_width_all(2)
    normal.set_corner_radius_all(32)
    normal.content_margin_left = 6
    normal.content_margin_right = 6
    var pressed = normal.duplicate()
    pressed.bg_color = tint.lightened(0.24)
    button.add_theme_stylebox_override("normal",normal)
    button.add_theme_stylebox_override("hover",pressed)
    button.add_theme_stylebox_override("pressed",pressed)
    button.add_theme_color_override("font_color",Color(0.94,0.97,1.0))
    button.add_theme_font_size_override("font_size",17)
    mobile_ui.add_child(button)
    return button

func _jump():
    jump_requested = true
