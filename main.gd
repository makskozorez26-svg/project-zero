extends Node3D

const PlayerScript = preload("res://scripts/player.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
var player
var hud
var ammo_label
var status_label
var enemies_left = 0

func _ready():
    _build_world()
    _spawn_player()
    _spawn_enemies()
    _build_hud()
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_world():
    var world_env = WorldEnvironment.new()
    var env = Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    env.sky.sky_material = ProceduralSkyMaterial.new()
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.42, 0.48, 0.55)
    env.ambient_light_energy = 0.55
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    world_env.environment = env
    add_child(world_env)

    var sun = DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -28, 0)
    sun.light_energy = 1.15
    sun.shadow_enabled = true
    add_child(sun)

    _box("Concrete floor", Vector3(0, -0.25, 0), Vector3(34, 0.5, 34), Color(0.20,0.22,0.23))
    _box("Back wall", Vector3(0, 2, -17), Vector3(34, 4, 0.5), Color(0.16,0.19,0.21))
    _box("Left wall", Vector3(-17, 2, 0), Vector3(0.5, 4, 34), Color(0.16,0.19,0.21))
    _box("Right wall", Vector3(17, 2, 0), Vector3(0.5, 4, 34), Color(0.16,0.19,0.21))
    _box("Front wall", Vector3(0, 2, 17), Vector3(34, 4, 0.5), Color(0.16,0.19,0.21))

    # Cover, partitions and industrial props.
    _box("Central concrete barrier", Vector3(0, 0.85, -3), Vector3(7, 1.7, 0.8), Color(0.30,0.32,0.32))
    _box("Left partition", Vector3(-7, 1.4, -7), Vector3(0.7, 2.8, 8), Color(0.23,0.26,0.27))
    _box("Right partition", Vector3(7, 1.4, -9), Vector3(0.7, 2.8, 9), Color(0.23,0.26,0.27))
    _box("Container A", Vector3(-10, 1.1, 5), Vector3(3.2, 2.2, 5.5), Color(0.22,0.29,0.28))
    _box("Container B", Vector3(10, 1.1, 3), Vector3(3.2, 2.2, 5.5), Color(0.30,0.25,0.20))
    _box("Office block", Vector3(0, 1.5, -12), Vector3(8, 3, 0.5), Color(0.26,0.28,0.29))
    _box("Office side", Vector3(-4, 1.5, -14), Vector3(0.5, 3, 4), Color(0.26,0.28,0.29))
    _box("Office side 2", Vector3(4, 1.5, -14), Vector3(0.5, 3, 4), Color(0.26,0.28,0.29))

    for i in range(7):
        var x = -12.0 + i * 4.0
        _box("Ceiling beam %d" % i, Vector3(x, 3.8, 0), Vector3(0.18, 0.18, 33), Color(0.09,0.12,0.13))

    for p in [Vector3(-12,0.8,-10), Vector3(12,0.8,-11), Vector3(-12,0.8,11), Vector3(12,0.8,11)]:
        var lamp = OmniLight3D.new()
        lamp.position = p + Vector3(0, 2.0, 0)
        lamp.light_color = Color(0.55,0.72,0.82)
        lamp.light_energy = 1.4
        lamp.omni_range = 8
        add_child(lamp)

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
    add_child(body)

func _spawn_player():
    player = CharacterBody3D.new()
    player.set_script(PlayerScript)
    player.position = Vector3(0, 1.0, 11)
    add_child(player)
    player.setup(self)

func _spawn_enemies():
    var spots = [Vector3(-10,1, -3), Vector3(10,1,-5), Vector3(-11,1,-14), Vector3(11,1,-14), Vector3(0,1,-15)]
    for p in spots:
        var enemy = CharacterBody3D.new()
        enemy.set_script(EnemyScript)
        enemy.position = p
        add_child(enemy)
        enemy.setup(player)
        enemies_left += 1

func enemy_down():
    enemies_left -= 1
    if enemies_left <= 0:
        status_label.text = "AREA CLEAR  |  ALL HOSTILES DOWN"
        status_label.add_theme_color_override("font_color", Color(0.35,1,0.55))

func _build_hud():
    hud = CanvasLayer.new()
    add_child(hud)
    var panel = ColorRect.new()
    panel.color = Color(0.015,0.025,0.035,0.72)
    panel.position = Vector2(18,18)
    panel.size = Vector2(360,82)
    hud.add_child(panel)
    status_label = Label.new()
    status_label.text = "SECTOR 01  |  HOSTILES: %d" % enemies_left
    status_label.position = Vector2(34,26)
    status_label.add_theme_font_size_override("font_size", 18)
    status_label.add_theme_color_override("font_color", Color(0.75,0.9,0.95))
    hud.add_child(status_label)
    ammo_label = Label.new()
    ammo_label.text = "AMMO  24 / 96     HP  100"
    ammo_label.position = Vector2(34,58)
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

func update_hud():
    if is_instance_valid(player) and is_instance_valid(ammo_label):
        ammo_label.text = "AMMO  %02d / %02d     HP  %03d" % [player.ammo, player.reserve, player.health]
