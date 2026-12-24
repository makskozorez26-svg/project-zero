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
var joystick_id = -1
var joystick_origin = Vector2.ZERO
var joystick_value = Vector2.ZERO
var look_touch_id = -1
var last_look = Vector2.ZERO
var fire_pressed = false
var reload_pressed = false
var ui
var weapon_data = {}
var weapon_name = "AR-4"
var weapon_model

func setup(main, data):
    world = main
    weapon_data = data.duplicate(true)
    weapon_name = str(data.name)
    ammo = int(data.mag)
    reserve = int(data.reserve)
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
    _build_weapon_model()
    _make_mobile_ui()
    if not InputMap.has_action("move_forward"):
        _add_actions()

func _add_actions():
    for action in ["move_forward","move_back","move_left","move_right","fire","reload","jump"]:
        InputMap.add_action(action)
    InputMap.action_add_event("move_forward", _key(KEY_W))
    InputMap.action_add_event("move_back", _key(KEY_S))
    InputMap.action_add_event("move_left", _key(KEY_A))
    InputMap.action_add_event("move_right", _key(KEY_D))
    InputMap.action_add_event("reload", _key(KEY_R))
    InputMap.action_add_event("jump", _key(KEY_SPACE))
    InputMap.action_add_event("fire", _mouse())

func _key(k):
    var event = InputEventKey.new()
    event.physical_keycode = k
    return event

func _mouse():
    var event = InputEventMouseButton.new()
    event.button_index = MOUSE_BUTTON_LEFT
    return event

func _build_weapon_model():
    weapon_model = Node3D.new()
    weapon_model.position = Vector3(0.30, -0.27, -0.58)
    camera.add_child(weapon_model)
    var kind = str(weapon_data.get("kind", "rifle"))
    var metal = _mat(Color(0.075,0.09,0.10))
    var polymer = _mat(Color(0.16,0.18,0.17))
    var accent = _mat(Color(0.34,0.22,0.12))
    _weapon_box(Vector3(0,0,0), Vector3(0.13,0.14,0.38), polymer)
    _weapon_box(Vector3(0,0,-0.28), Vector3(0.055,0.055,0.48 if kind != "pistol" else 0.23), metal)
    _weapon_box(Vector3(0,-0.13,0.10), Vector3(0.09,0.22,0.12), accent)
    if kind != "pistol":
        _weapon_box(Vector3(0,-0.09,-0.10), Vector3(0.09,0.16,0.14), polymer)
        _weapon_box(Vector3(0,0.10,0.02), Vector3(0.07,0.045,0.28), metal)
        _weapon_box(Vector3(0.0,0.13,-0.24), Vector3(0.09,0.035,0.13), polymer)
    if kind == "shotgun":
        _weapon_box(Vector3(0,-0.04,-0.36), Vector3(0.09,0.07,0.55), metal)
    if kind == "dmr":
        _weapon_box(Vector3(0,0.17,-0.12), Vector3(0.10,0.10,0.28), metal)
        _weapon_box(Vector3(0,0.23,-0.12), Vector3(0.08,0.04,0.18), accent)

func _mat(color):
    var m = StandardMaterial3D.new()
    m.albedo_color = color
    m.metallic = 0.55
    m.roughness = 0.42
    return m

func _weapon_box(pos, size, material):
    var mesh = MeshInstance3D.new()
    var box = BoxMesh.new()
    box.size = size
    mesh.mesh = box
    mesh.position = pos
    mesh.material_override = material
    weapon_model.add_child(mesh)

func _unhandled_input(event):
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        yaw -= event.relative.x * 0.0022
        pitch = clamp(pitch - event.relative.y * 0.0022, -1.35, 1.35)
    if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    if event is InputEventScreenTouch:
        var viewport_size = get_viewport().get_visible_rect().size
        if event.pressed:
            if event.position.x < viewport_size.x * 0.42 and joystick_id == -1:
                joystick_id = event.index
                joystick_origin = event.position
                joystick_value = Vector2.ZERO
            elif event.position.x >= viewport_size.x * 0.42 and look_touch_id == -1:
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
    var input_vector = Vector2(Input.get_action_strength("move_right") - Input.get_action_strength("move_left"), Input.get_action_strength("move_back") - Input.get_action_strength("move_forward"))
    if joystick_value.length() > 0.08:
        input_vector = joystick_value
    var direction = (transform.basis * Vector3(input_vector.x, 0, input_vector.y)).normalized()
    velocity.x = direction.x * speed
    velocity.z = direction.z * speed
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
    if fire_timer > 0.0 or reload_timer > 0.0 or ammo <= 0:
        if ammo <= 0:
            _reload()
        return
    ammo -= 1
    fire_timer = float(weapon_data.rate)
    var pellets = int(weapon_data.pellets)
    for i in range(pellets):
        var spread = float(weapon_data.spread)
        var direction = -camera.global_transform.basis.z
        direction += camera.global_transform.basis.x * randf_range(-spread, spread)
        direction += camera.global_transform.basis.y * randf_range(-spread, spread)
        var ray_start = camera.global_position
        var ray_end = ray_start + direction.normalized() * 100.0
        var query = PhysicsRayQueryParameters3D.create(ray_start, ray_end)
        query.exclude = [self]
        var hit = get_world_3d().direct_space_state.intersect_ray(query)
        if not hit.is_empty() and hit.collider.has_method("take_damage"):
            hit.collider.take_damage(int(weapon_data.damage))
    if is_instance_valid(weapon_model):
        weapon_model.position.z = -0.51
        var tween = create_tween()
        tween.tween_property(weapon_model, "position:z", -0.58, 0.09)

func _reload():
    if reload_timer > 0.0 or ammo >= int(weapon_data.mag) or reserve <= 0:
        return
    var reload_amount = min(int(weapon_data.mag) - ammo, reserve)
    reload_timer = float(weapon_data.reload)
    await get_tree().create_timer(reload_timer).timeout
    if not is_inside_tree():
        return
    ammo += reload_amount
    reserve -= reload_amount
    reload_timer = 0.0

func _make_mobile_ui():
    ui = Control.new()
    ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(ui)
    var fire_button = Button.new()
    fire_button.text = "FIRE"
    fire_button.size = Vector2(100,70)
    fire_button.position = Vector2(-125,-105)
    fire_button.anchor_left = 1
    fire_button.anchor_top = 1
    fire_button.anchor_right = 1
    fire_button.anchor_bottom = 1
    fire_button.modulate = Color(1,0.35,0.25,0.85)
    fire_button.button_down.connect(func(): fire_pressed = true)
    fire_button.button_up.connect(func(): fire_pressed = false)
    ui.add_child(fire_button)
    var reload_button = Button.new()
    reload_button.text = "RELOAD"
    reload_button.size = Vector2(92,52)
    reload_button.position = Vector2(-235,-95)
    reload_button.anchor_left = 1
    reload_button.anchor_top = 1
    reload_button.anchor_right = 1
    reload_button.anchor_bottom = 1
    reload_button.modulate = Color(0.8,0.8,0.8,0.85)
    reload_button.pressed.connect(func(): reload_pressed = true)
    ui.add_child(reload_button)
    var hint = Label.new()
    hint.text = "LEFT: MOVE     RIGHT: LOOK"
    hint.position = Vector2(18,-35)
    hint.anchor_top = 1
    hint.anchor_bottom = 1
    hint.add_theme_font_size_override("font_size", 13)
    hint.modulate = Color(0.8,0.9,1,0.65)
    ui.add_child(hint)
