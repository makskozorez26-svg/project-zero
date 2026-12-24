extends Node3D

const PlayerScript = preload("res://scripts/player.gd")
const EnemyScript = preload("res://scripts/enemy.gd")

const WEAPONS = {
    "Pistol": {"name":"M9 Pistol", "price":0, "damage":28, "mag":15, "reserve":90, "rate":0.28, "pellets":1, "spread":0.008, "reload":1.1, "kind":"pistol"},
    "Rifle": {"name":"AR-4 Assault Rifle", "price":0, "damage":24, "mag":30, "reserve":150, "rate":0.095, "pellets":1, "spread":0.014, "reload":1.55, "kind":"rifle"},
    "SMG": {"name":"Viper SMG", "price":650, "damage":17, "mag":36, "reserve":180, "rate":0.065, "pellets":1, "spread":0.025, "reload":1.35, "kind":"smg"},
    "Shotgun": {"name":"Breach-12", "price":900, "damage":14, "mag":8, "reserve":48, "rate":0.72, "pellets":8, "spread":0.075, "reload":1.8, "kind":"shotgun"},
    "DMR": {"name":"M- marksman rifle", "price":1200, "damage":78, "mag":10, "reserve":60, "rate":0.62, "pellets":1, "spread":0.002, "reload":1.7, "kind":"dmr"},
    "LMG": {"name":"Atlas LMG", "price":1800, "damage":22, "mag":60, "reserve":240, "rate":0.085, "pellets":1, "spread":0.022, "reload":2.4, "kind":"lmg"}
}
const MAPS = ["DOCKS", "INDUSTRIAL", "NIGHT CITY"]
var credits = 500
var owned = ["Pistol", "Rifle"]
var selected_weapon = "Rifle"
var selected_map = 0
var player
var hud
var menu_layer
var menu_root
var status_label
var ammo_label
var enemies_left = 0
var game_started = false
var world_root

func _ready():
    _load_save()
    _show_loading_then_menu()

func _load_save():
    var cfg = ConfigFile.new()
    if cfg.load("user://project_zero.cfg") == OK:
        credits = int(cfg.get_value("profile", "credits", 500))
        owned = cfg.get_value("profile", "owned", ["Pistol", "Rifle"])
        selected_weapon = str(cfg.get_value("profile", "weapon", "Rifle"))
        if not owned.has(selected_weapon):
            selected_weapon = "Rifle"

func _save():
    var cfg = ConfigFile.new()
    cfg.set_value("profile", "credits", credits)
    cfg.set_value("profile", "owned", owned)
    cfg.set_value("profile", "weapon", selected_weapon)
    cfg.save("user://project_zero.cfg")

func _show_loading_then_menu():
    menu_layer = CanvasLayer.new()
    add_child(menu_layer)
    var bg = ColorRect.new()
    bg.color = Color(0.018, 0.027, 0.038)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_layer.add_child(bg)
    var label = Label.new()
    label.text = "PROJECT ZERO\n\nINITIALIZING SYSTEMS..."
    label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    label.position = Vector2(-210, -65)
    label.size = Vector2(420, 130)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size", 30)
    label.add_theme_color_override("font_color", Color(0.72, 0.88, 0.94))
    bg.add_child(label)
    await get_tree().create_timer(1.0).timeout
    if is_instance_valid(menu_layer):
        _show_main_menu()

func _clear_menu():
    for child in menu_layer.get_children():
        child.queue_free()

func _make_menu_base(subtitle):
    _clear_menu()
    var bg = ColorRect.new()
    bg.color = Color(0.018, 0.027, 0.038, 1)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_layer.add_child(bg)
    var stripe = ColorRect.new()
    stripe.color = Color(0.72, 0.22, 0.12)
    stripe.position = Vector2(0, 0)
    stripe.size = Vector2(12, 720)
    bg.add_child(stripe)
    var title = Label.new()
    title.text = "PROJECT ZERO"
    title.position = Vector2(72, 58)
    title.size = Vector2(700, 70)
    title.add_theme_font_size_override("font_size", 46)
    title.add_theme_color_override("font_color", Color(0.88, 0.93, 0.96))
    bg.add_child(title)
    var sub = Label.new()
    sub.text = subtitle
    sub.position = Vector2(76, 128)
    sub.size = Vector2(800, 36)
    sub.add_theme_font_size_override("font_size", 17)
    sub.add_theme_color_override("font_color", Color(0.85, 0.34, 0.22))
    bg.add_child(sub)
    var info = Label.new()
    info.text = "CREDITS  %d" % credits
    info.position = Vector2(930, 76)
    info.size = Vector2(270, 42)
    info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    info.add_theme_font_size_override("font_size", 22)
    info.add_theme_color_override("font_color", Color(0.95, 0.72, 0.32))
    bg.add_child(info)
    menu_root = VBoxContainer.new()
    menu_root.position = Vector2(80, 225)
    menu_root.size = Vector2(540, 420)
    menu_root.add_theme_constant_override("separation", 14)
    bg.add_child(menu_root)
    return bg

func _add_menu_button(label_text, callback):
    var b = Button.new()
    b.text = label_text
    b.custom_minimum_size = Vector2(500, 62)
    b.add_theme_font_size_override("font_size", 22)
    b.add_theme_color_override("font_color", Color(0.9, 0.94, 0.96))
    b.pressed.connect(callback)
    menu_root.add_child(b)
    return b

func _show_main_menu():
    _make_menu_base("TACTICAL FIRST-PERSON EXPERIENCE  /  BUILD 0.2")
    _add_menu_button("НАЧАТЬ ОПЕРАЦИЮ", _start_game)
    _add_menu_button("ОРУЖЕЙНАЯ / МАГАЗИН", _show_shop)
    _add_menu_button("ВЫБРАТЬ ЛОКАЦИЮ: " + MAPS[selected_map], _cycle_map)
    _add_menu_button("ВЫХОД В МЕНЮ", _show_main_menu)
    var desc = Label.new()
    desc.text = "Выбранное оружие: %s\nЗачисти сектор и получай награду за каждого противника." % WEAPONS[selected_weapon].name
    desc.position = Vector2(690, 260)
    desc.size = Vector2(500, 150)
    desc.add_theme_font_size_override("font_size", 22)
    desc.add_theme_color_override("font_color", Color(0.65, 0.75, 0.8))
    menu_layer.add_child(desc)

func _cycle_map():
    selected_map = (selected_map + 1) % MAPS.size()
    _show_main_menu()

func _show_shop():
    _make_menu_base("ARMORY  /  SELECT OR PURCHASE YOUR LOADOUT")
    var note = Label.new()
    note.text = "Выбери оружие. Купленное оружие сохраняется между запусками."
    note.position = Vector2(700, 195)
    note.size = Vector2(490, 65)
    note.add_theme_font_size_override("font_size", 18)
    note.add_theme_color_override("font_color", Color(0.65, 0.76, 0.82))
    menu_layer.add_child(note)
    var list = VBoxContainer.new()
    list.position = Vector2(80, 210)
    list.size = Vector2(590, 445)
    list.add_theme_constant_override("separation", 7)
    menu_layer.add_child(list)
    for id in WEAPONS.keys():
        var data = WEAPONS[id]
        var owned_now = owned.has(id)
        var text_line = "%s   |   DMG %d   |   MAG %d   |   %s" % [data.name, data.damage, data.mag, "EQUIPPED" if selected_weapon == id else ("OWNED" if owned_now else str(data.price) + " CR")]
        var b = Button.new()
        b.text = text_line
        b.custom_minimum_size = Vector2(570, 54)
        b.add_theme_font_size_override("font_size", 16)
        b.pressed.connect(func(): _choose_weapon(id))
        list.add_child(b)
    var back = Button.new()
    back.text = "НАЗАД"
    back.position = Vector2(760, 570)
    back.size = Vector2(300, 58)
    back.pressed.connect(_show_main_menu)
    menu_layer.add_child(back)

func _choose_weapon(id):
    if owned.has(id):
        selected_weapon = id
        _save()
        _show_shop()
        return
    var price = int(WEAPONS[id].price)
    if credits >= price:
        credits -= price
        owned.append(id)
        selected_weapon = id
        _save()
        _show_shop()

func _start_game():
    menu_layer.visible = false
    game_started = true
    _build_level()
    _spawn_player()
    _spawn_enemies()
    _build_hud()
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_level():
    world_root = Node3D.new()
    world_root.name = "Level"
    add_child(world_root)
    var env_node = WorldEnvironment.new()
    var env = Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    env.sky.sky_material = ProceduralSkyMaterial.new()
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.42, 0.48, 0.55)
    env.ambient_light_energy = 0.65
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env_node.environment = env
    world_root.add_child(env_node)
    var sun = DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -28, 0)
    sun.light_energy = 1.15
    sun.shadow_enabled = true
    world_root.add_child(sun)
    var floor_color = [Color(0.20,0.22,0.23), Color(0.17,0.19,0.18), Color(0.075,0.09,0.13)][selected_map]
    _box("Ground", Vector3(0,-0.25,0), Vector3(42,0.5,42), floor_color)
    for side in [-1, 1]:
        _box("Boundary", Vector3(side * 21, 2, 0), Vector3(0.5,4,42), Color(0.12,0.15,0.17))
        _box("Boundary", Vector3(0, 2, side * 21), Vector3(42,4,0.5), Color(0.12,0.15,0.17))
    if selected_map == 0:
        for i in range(4):
            _box("Shipping container", Vector3(-12 + i * 8, 1.25, -7 if i % 2 == 0 else 8), Vector3(5,2.5,7), Color(0.24 + i * 0.025,0.29,0.30))
        _box("Dock office", Vector3(0,2,-16), Vector3(10,4,3), Color(0.28,0.30,0.31))
        for x in [-16,-8,0,8,16]:
            _box("Cargo barrier", Vector3(x,0.8,1), Vector3(3,1.6,0.8), Color(0.35,0.31,0.22))
    elif selected_map == 1:
        for x in [-14,-7,0,7,14]:
            _box("Factory pillar", Vector3(x,3,-8), Vector3(0.8,6,0.8), Color(0.25,0.28,0.29))
            _box("Factory machine", Vector3(x,1.1,7), Vector3(3.2,2.2,4.0), Color(0.22,0.25,0.25))
        _box("Assembly line", Vector3(0,0.8,-1), Vector3(15,1.6,2), Color(0.32,0.30,0.24))
        _box("Rear wall", Vector3(0,3,-19), Vector3(40,6,0.6), Color(0.18,0.20,0.21))
    else:
        for x in [-15,-5,5,15]:
            _box("Urban building", Vector3(x,3,-12), Vector3(5,6,8), Color(0.12,0.15,0.20))
            _box("Street cover", Vector3(x,0.8,5), Vector3(3.5,1.6,2), Color(0.18,0.20,0.24))
        for x in [-12,0,12]:
            var lamp = OmniLight3D.new()
            lamp.position = Vector3(x,4,0)
            lamp.light_color = Color(0.25,0.55,1.0)
            lamp.light_energy = 2.2
            lamp.omni_range = 12
            world_root.add_child(lamp)
        _box("Road divider", Vector3(0,0.5,0), Vector3(1,1,38), Color(0.28,0.29,0.30))
    for x in [-16,-8,0,8,16]:
        _box("Overhead beam", Vector3(x,5,0), Vector3(0.18,0.18,38), Color(0.07,0.09,0.10))

func _box(n, pos, size, color):
    var body = StaticBody3D.new()
    body.name = n
    body.position = pos
    var mesh = MeshInstance3D.new()
    var box = BoxMesh.new()
    box.size = size
    mesh.mesh = box
    var mat = StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.88
    mesh.material_override = mat
    body.add_child(mesh)
    var shape = CollisionShape3D.new()
    var collision = BoxShape3D.new()
    collision.size = size
    shape.shape = collision
    body.add_child(shape)
    world_root.add_child(body)

func _spawn_player():
    player = CharacterBody3D.new()
    player.set_script(PlayerScript)
    player.position = Vector3(0,1.0,15)
    world_root.add_child(player)
    player.setup(self, WEAPONS[selected_weapon])

func _spawn_enemies():
    var spots = [Vector3(-14,1,-5), Vector3(14,1,-5), Vector3(-14,1,-15), Vector3(14,1,-15), Vector3(0,1,-15), Vector3(-5,1,0), Vector3(6,1,-9)]
    enemies_left = spots.size()
    for p in spots:
        var enemy = CharacterBody3D.new()
        enemy.set_script(EnemyScript)
        enemy.position = p
        world_root.add_child(enemy)
        enemy.setup(player)

func enemy_down():
    enemies_left -= 1
    credits += 100
    _save()
    if is_instance_valid(status_label):
        status_label.text = "SECTOR %02d  |  HOSTILES: %d  |  +100 CR" % [selected_map + 1, enemies_left]
    if enemies_left <= 0:
        status_label.text = "AREA CLEAR  |  ALL HOSTILES DOWN  |  +700 CR"
        status_label.add_theme_color_override("font_color", Color(0.35,1,0.55))
        var complete = Button.new()
        complete.text = "ВЕРНУТЬСЯ В МЕНЮ"
        complete.position = Vector2(500, 610)
        complete.size = Vector2(280, 58)
        complete.pressed.connect(_return_to_menu)
        hud.add_child(complete)

func _build_hud():
    hud = CanvasLayer.new()
    add_child(hud)
    var panel = ColorRect.new()
    panel.color = Color(0.015,0.025,0.035,0.78)
    panel.position = Vector2(18,18)
    panel.size = Vector2(430,92)
    hud.add_child(panel)
    status_label = Label.new()
    status_label.text = "SECTOR %02d  |  HOSTILES: %d" % [selected_map + 1, enemies_left]
    status_label.position = Vector2(34,26)
    status_label.add_theme_font_size_override("font_size", 18)
    status_label.add_theme_color_override("font_color", Color(0.75,0.9,0.95))
    hud.add_child(status_label)
    ammo_label = Label.new()
    ammo_label.position = Vector2(34,61)
    ammo_label.add_theme_font_size_override("font_size", 17)
    ammo_label.add_theme_color_override("font_color", Color(1,0.78,0.38))
    hud.add_child(ammo_label)
    var cross = Label.new()
    cross.text = "+"
    cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    cross.position += Vector2(-7,-17)
    cross.add_theme_font_size_override("font_size", 28)
    cross.add_theme_color_override("font_color", Color(0.8,0.95,1,0.9))
    hud.add_child(cross)
    update_hud()

func update_hud():
    if is_instance_valid(player) and is_instance_valid(ammo_label):
        ammo_label.text = "%s   %02d / %03d     HP %03d" % [player.weapon_name, player.ammo, player.reserve, player.health]

func _return_to_menu():
    game_started = false
    if is_instance_valid(player):
        player.queue_free()
    if is_instance_valid(world_root):
        world_root.queue_free()
    if is_instance_valid(hud):
        hud.queue_free()
    player = null
    world_root = null
    hud = null
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    menu_layer.visible = true
    _show_main_menu()
