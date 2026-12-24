extends CharacterBody3D

var world
var camera
var pitch = 0.0
var yaw = 0.0
var speed = 5.2
var health = 100
var ammo = 24
var reserve = 96
var fire_timer = 0.0
var reload_timer = 0.0
var mobile_move = Vector2.ZERO
var look_touch_id = -1
var last_look = Vector2.ZERO
var joystick_id = -1
var joystick_origin = Vector2.ZERO
var joystick_value = Vector2.ZERO
var fire_pressed = false
var reload_pressed = false
var ui

func setup(main):
    world = main
    var col = CollisionShape3D.new()
    var capsule = CapsuleShape3D.new()
    capsule.radius = 0.38
    capsule.height = 1.75
    col.shape = capsule
    add_child(col)
    camera = Camera3D.new()
    camera.position = Vector3(0,0.55,0)
    camera.current = true
    add_child(camera)
    _make_mobile_ui()
    if not InputMap.has_action("move_forward"):
        _add_actions()

func _add_actions():
    for a in ["move_forward","move_back","move_left","move_right","fire","reload","jump"]:
        InputMap.add_action(a)
    InputMap.action_add_event("move_forward", _key(KEY_W))
    InputMap.action_add_event("move_back", _key(KEY_S))
    InputMap.action_add_event("move_left", _key(KEY_A))
    InputMap.action_add_event("move_right", _key(KEY_D))
    InputMap.action_add_event("reload", _key(KEY_R))
    InputMap.action_add_event("jump", _key(KEY_SPACE))
    InputMap.action_add_event("fire", _mouse())

func _key(k):
    var e = InputEventKey.new()
    e.physical_keycode = k
    return e

func _mouse():
    var e = InputEventMouseButton.new()
    e.button_index = MOUSE_BUTTON_LEFT
    return e

func _unhandled_input(event):
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        yaw -= event.relative.x * 0.0022
        pitch = clamp(pitch - event.relative.y * 0.0022, -1.35, 1.35)
    if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    if event is InputEventScreenTouch:
        var size = get_viewport().get_visible_rect().size
        if event.pressed:
            if event.position.x < size.x * 0.42 and joystick_id == -1:
                joystick_id = event.index
                joystick_origin = event.position
            elif event.position.x >= size.x * 0.42 and look_touch_id == -1:
                look_touch_id = event.index
                last_look = event.position
        else:
            if event.index == joystick_id:
                joystick_id = -1
                joystick_value = Vector2.ZERO
            if event.index == look_touch_id:
                look_touch_id = -1
    elif event is InputEventScreenDrag:
        if event.index == joystick_id:
            joystick_value = ((event.position - joystick_origin) / 65.0).limit_length(1.0)
        elif event.index == look_touch_id:
            var delta = event.position - last_look
            yaw -= delta.x * 0.004
            pitch = clamp(pitch - delta.y * 0.004, -1.35, 1.35)
            last_look = event.position

func _physics_process(delta):
    rotation.y = yaw
    camera.rotation.x = pitch
    fire_timer = max(0.0, fire_timer - delta)
    reload_timer = max(0.0, reload_timer - delta)
    if reload_pressed or Input.is_action_just_pressed("reload"):
        _reload()
        reload_pressed = false
    var input_vec = Vector2(
        Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
        Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
    )
    if joystick_value.length() > 0.08:
        input_vec = joystick_value
    var dir = (transform.basis * Vector3(input_vec.x, 0, input_vec.y)).normalized()
    velocity.x = dir.x * speed
    velocity.z = dir.z * speed
    if not is_on_floor():
        velocity.y -= 22.0 * delta
    else:
        velocity.y = -0.1
    if Input.is_action_just_pressed("jump") and is_on_floor():
        velocity.y = 6.0
    move_and_slide()
    if fire_pressed or Input.is_action_pressed("fire"):
        _shoot()
    if is_instance_valid(world):
        world.update_hud()

func _shoot():
    if fire_timer > 0 or reload_timer > 0:
        return
    if ammo <= 0:
        _reload()
        return
    ammo -= 1
    fire_timer = 0.115
    var from = camera.global_position
    var to = from + (-camera.global_transform.basis.z * 90.0)
    var query = PhysicsRayQueryParameters3D.create(from, to)
    query.exclude = [self]
    var hit = get_world_3d().direct_space_state.intersect_ray(query)
    if hit and hit.collider.has_method("take_damage"):
        hit.collider.take_damage(34)

func _reload():
    if reload_timer > 0 or ammo == 24 or reserve <= 0:
        return
    reload_timer = 1.35
    await get_tree().create_timer(1.35).timeout
    var needed = 24 - ammo
    var amount = min(needed, reserve)
    ammo += amount
    reserve -= amount

func _make_mobile_ui():
    ui = Control.new()
    ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(ui)
    var fire = Button.new()
    fire.text = "FIRE"
    fire.size = Vector2(100,70)
    fire.position = Vector2(-125,-105)
    fire.anchor_left = 1
    fire.anchor_top = 1
    fire.anchor_right = 1
    fire.anchor_bottom = 1
    fire.modulate = Color(1,0.35,0.25,0.8)
    fire.button_down.connect(func(): fire_pressed = true)
    fire.button_up.connect(func(): fire_pressed = false)
    ui.add_child(fire)
    var reload = Button.new()
    reload.text = "RELOAD"
    reload.size = Vector2(92,52)
    reload.position = Vector2(-235,-95)
    reload.anchor_left = 1
    reload.anchor_top = 1
    reload.anchor_right = 1
    reload.anchor_bottom = 1
    reload.modulate = Color(0.8,0.8,0.8,0.8)
    reload.pressed.connect(func(): reload_pressed = true)
    ui.add_child(reload)
    var hint = Label.new()
    hint.text = "LEFT: MOVE     RIGHT: LOOK"
    hint.position = Vector2(18,-35)
    hint.anchor_top = 1
    hint.anchor_bottom = 1
    hint.add_theme_font_size_override("font_size", 13)
    hint.modulate = Color(0.8,0.9,1,0.65)
    ui.add_child(hint)
