extends Node3D

const PlayerScript = preload("res://scripts/player.gd")
const EnemyScript = preload("res://scripts/enemy.gd")

const WEAPONS = {
    "Pistol": {"name":"M9 Tactical", "price":0, "damage":28, "mag":15, "reserve":90, "rate":0.28, "pellets":1, "spread":0.008, "reload":1.1, "kind":"pistol", "head_mult":2.5},
    "Knife": {"name":"Combat Knife", "price":0, "damage":65, "mag":0, "reserve":0, "rate":0.55, "pellets":1, "spread":0.0, "reload":0.0, "kind":"knife", "head_mult":1.5},
    "Rifle": {"name":"AR-4 Carbine", "price":0, "damage":25, "mag":30, "reserve":180, "rate":0.105, "pellets":1, "spread":0.012, "reload":1.55, "kind":"rifle", "head_mult":2.4},
    "SMG": {"name":"Viper-9 SMG", "price":650, "damage":18, "mag":36, "reserve":180, "rate":0.068, "pellets":1, "spread":0.023, "reload":1.35, "kind":"smg", "head_mult":2.2},
    "Shotgun": {"name":"Breach-12", "price":900, "damage":13, "mag":8, "reserve":56, "rate":0.72, "pellets":9, "spread":0.065, "reload":1.8, "kind":"shotgun", "head_mult":1.8},
    "DMR": {"name":"M- marksman", "price":1250, "damage":76, "mag":10, "reserve":60, "rate":0.62, "pellets":1, "spread":0.002, "reload":1.7, "kind":"dmr", "head_mult":2.5},
    "LMG": {"name":"Atlas LMG", "price":1800, "damage":23, "mag":60, "reserve":240, "rate":0.085, "pellets":1, "spread":0.019, "reload":2.45, "kind":"lmg", "head_mult":2.2},
    "Burst": {"name":"Kestrel-3 Burst", "price":1450, "damage":31, "mag":27, "reserve":162, "rate":0.16, "pellets":1, "spread":0.009, "reload":1.6, "kind":"burst", "head_mult":2.4},
    "Revolver": {"name":"R-44 Revolver", "price":1100, "damage":62, "mag":6, "reserve":48, "rate":0.48, "pellets":1, "spread":0.004, "reload":1.9, "kind":"revolver", "head_mult":2.6},
    "Sniper": {"name":"Longshot .308", "price":2300, "damage":115, "mag":5, "reserve":35, "rate":1.0, "pellets":1, "spread":0.0005, "reload":2.2, "kind":"sniper", "head_mult":3.0},
    "M98": {"name":"M-98 Heavy", "price":2850, "damage":145, "mag":5, "reserve":25, "rate":1.25, "pellets":1, "spread":0.00035, "reload":2.65, "kind":"sniper", "head_mult":3.2}
}
const MAPS = ["HARBOR: DOCKYARD", "BLACKSITE", "NEON DISTRICT", "OLD TOWN: MARKET"]
const GAME_MODES = ["TEAM DEATHMATCH", "BOMB DEFUSAL"]
const MODE_MAPS = [[0,2,3],[0,1,3]]
const SIDES = ["CT / SPECIAL FORCES", "T / TERRORISTS"]
const BOT_NICKS = ["Raven","Viper","Mako","Ghost","Kobra","Nomad","Stryke","Zero"]
var credits = 500
var owned = ["Pistol", "Rifle", "Knife"]
var selected_weapon = "Rifle"
var selected_map = 0
var selected_mode = 0
var selected_side = 0
var player_side = "CT"
var kill_feed_label
var kill_feed_entries = []
var bomb_site_a = Vector3(-23,0, -20)
var bomb_site_b = Vector3(23,0, 20)
var bomb_planted = false
var bomb_position = Vector3.ZERO
var bomb_timer = 0.0
var bomb_phase_timer = 0.0
var bomb_hold_progress = 0.0
var bomb_status_label
var bomb_result = false
var bomb_device
var bomb_light
var player
var hud
var menu_layer
var menu_root
var status_label
var ammo_label
var health_bar
var health_text
var enemies_left = 0
var combat_active = false
var world_root
var shop_detail
var shop_preview
var shop_inspect_button
var shop_inspect_mode = false
var hitmarker
var hitmarker_timer = 0.0
var profile_stats = {"kills":0,"headshots":0,"matches":0,"wins":0}
var session_kills = 0
var session_headshots = 0
var buy_layer
var buy_active = false
var buy_timer = 0.0
var buy_timer_label
var round_number = 1
var round_wins_ct = 0
var round_wins_t = 0
var tdm_time_remaining = 300.0
var session_deaths = 0
var bot_kills = 0
var scoreboard_panel
var scoreboard_label
var pause_layer

func _ready():
    _load_save()
    _show_loading_then_menu()

func _load_save():
    var cfg = ConfigFile.new()
    if cfg.load("user://project_zero.cfg") == OK:
        credits = int(cfg.get_value("profile", "credits", 500))
        owned = cfg.get_value("profile", "owned", ["Pistol", "Rifle"])
        selected_weapon = str(cfg.get_value("profile", "weapon", "Rifle"))
        selected_map = int(cfg.get_value("profile", "map", 0))
        profile_stats = cfg.get_value("profile", "stats", profile_stats)
        if not owned.has("Knife"):
            owned.append("Knife")
        if not owned.has(selected_weapon):
            selected_weapon = "Rifle"
        selected_map = clampi(selected_map, 0, MAPS.size() - 1)
        selected_mode = clampi(int(cfg.get_value("profile", "mode", 0)), 0, GAME_MODES.size() - 1)
        selected_side = clampi(int(cfg.get_value("profile", "side", 0)), 0, SIDES.size() - 1)
        var saved_mode_maps: Array = MODE_MAPS[selected_mode]
        if not saved_mode_maps.has(selected_map):
            selected_map = int(saved_mode_maps[0])

func _save():
    var cfg = ConfigFile.new()
    cfg.set_value("profile", "credits", credits)
    cfg.set_value("profile", "owned", owned)
    cfg.set_value("profile", "weapon", selected_weapon)
    cfg.set_value("profile", "map", selected_map)
    cfg.set_value("profile", "mode", selected_mode)
    cfg.set_value("profile", "side", selected_side)
    cfg.set_value("profile", "stats", profile_stats)
    cfg.save("user://project_zero.cfg")

func _show_loading_then_menu():
    menu_layer = CanvasLayer.new()
    add_child(menu_layer)
    var bg = ColorRect.new()
    bg.color = Color(0.012, 0.019, 0.029)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_layer.add_child(bg)
    var label = Label.new()
    label.text = "PROJECT ZERO\n\nDEPLOYING INTO THEATER..."
    label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    label.position = Vector2(-260, -75)
    label.size = Vector2(520, 150)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size", 30)
    label.add_theme_color_override("font_color", Color(0.76, 0.9, 0.95))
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
    var hero_art = TextureRect.new()
    hero_art.name = "MenuHeroArtwork"
    hero_art.texture = load("res://assets/menu/project_zero_menu_bg.jpg")
    hero_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hero_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    hero_art.stretch_mode = TextureRect.STRETCH_SCALE
    hero_art.modulate = Color(0.72, 0.79, 0.83, 0.88)
    hero_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
    bg.add_child(hero_art)
    var cinematic_shade = ColorRect.new()
    cinematic_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    cinematic_shade.color = Color(0.008, 0.018, 0.026, 0.46)
    cinematic_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    bg.add_child(cinematic_shade)
    var stripe = ColorRect.new()
    stripe.color = Color(0.86, 0.25, 0.13)
    stripe.size = Vector2(7, 720)
    bg.add_child(stripe)
    var backdrop = ColorRect.new()
    backdrop.position = Vector2(620,0)
    backdrop.size = Vector2(660,720)
    backdrop.color = Color(0.035,0.065,0.08,0.72)
    bg.add_child(backdrop)
    for i in range(12):
        var line = ColorRect.new()
        line.position = Vector2(635 + i * 54,0)
        line.size = Vector2(1,720)
        line.color = Color(0.25,0.39,0.44,0.16)
        bg.add_child(line)
    var top_rule = ColorRect.new()
    top_rule.position = Vector2(64,160)
    top_rule.size = Vector2(1090,2)
    top_rule.color = Color(0.42,0.55,0.59,0.32)
    bg.add_child(top_rule)
    var title = Label.new()
    title.text = "PROJECT ZERO"
    title.position = Vector2(66, 42)
    title.size = Vector2(700, 70)
    title.add_theme_font_size_override("font_size", 46)
    title.add_theme_color_override("font_color", Color(0.9, 0.95, 0.98))
    bg.add_child(title)
    var sub = Label.new()
    sub.text = subtitle
    sub.position = Vector2(71, 112)
    sub.size = Vector2(850, 32)
    sub.add_theme_font_size_override("font_size", 16)
    sub.add_theme_color_override("font_color", Color(0.92, 0.36, 0.22))
    bg.add_child(sub)
    var info = Label.new()
    info.text = "◈  %d CR" % credits
    info.position = Vector2(930, 62)
    info.size = Vector2(270, 42)
    info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    info.add_theme_font_size_override("font_size", 23)
    info.add_theme_color_override("font_color", Color(1.0, 0.76, 0.32))
    bg.add_child(info)
    menu_root = VBoxContainer.new()
    menu_root.position = Vector2(76, 205)
    menu_root.size = Vector2(510, 440)
    menu_root.add_theme_constant_override("separation", 13)
    bg.add_child(menu_root)
    return bg

func _add_menu_button(label_text, callback):
    var b = Button.new()
    b.text = label_text
    b.custom_minimum_size = Vector2(220, 46)
    b.add_theme_font_size_override("font_size", 16)
    b.add_theme_color_override("font_color", Color(0.9, 0.94, 0.96))
    var normal = StyleBoxFlat.new()
    normal.bg_color = Color(0.055,0.085,0.105,0.96)
    normal.border_color = Color(0.25,0.40,0.47,0.95)
    normal.set_border_width_all(1)
    normal.border_width_left = 5
    normal.set_corner_radius_all(5)
    normal.content_margin_left = 18
    var hover = normal.duplicate()
    hover.bg_color = Color(0.11,0.17,0.19,1)
    hover.border_color = Color(0.88,0.35,0.19,1)
    b.add_theme_stylebox_override("normal",normal)
    b.add_theme_stylebox_override("hover",hover)
    b.add_theme_stylebox_override("pressed",hover)
    b.pressed.connect(callback)
    menu_root.add_child(b)
    return b

func _menu_label(parent: Control, text_value: String, pos: Vector2, box_size: Vector2, font_size: int, color: Color):
    var label = Label.new()
    label.text = text_value
    label.position = pos
    label.size = box_size
    label.add_theme_font_size_override("font_size",font_size)
    label.add_theme_color_override("font_color",color)
    parent.add_child(label)
    return label

func _menu_card(parent: Node, pos: Vector2, card_size: Vector2, accent := Color(0.82,0.34,0.18)):
    var card = Panel.new()
    card.position = pos
    card.size = card_size
    card.add_theme_stylebox_override("panel",_panel_style(Color(0.012,0.025,0.035,0.94),Color(accent.r,accent.g,accent.b,0.72)))
    parent.add_child(card)
    return card

func _menu_action(parent: Control, text_value: String, pos: Vector2, box_size: Vector2, callback: Callable, primary := false):
    var button = Button.new()
    button.text = text_value
    button.position = pos
    button.size = box_size
    button.add_theme_font_size_override("font_size",18 if primary else 14)
    button.add_theme_color_override("font_color",Color(0.98,0.98,0.96))
    var normal = StyleBoxFlat.new()
    normal.bg_color = Color(0.72,0.22,0.10,0.98) if primary else Color(0.035,0.065,0.078,0.96)
    normal.border_color = Color(1.0,0.52,0.27,0.95) if primary else Color(0.27,0.43,0.49,0.9)
    normal.set_border_width_all(1)
    normal.border_width_left = 4
    normal.set_corner_radius_all(4)
    normal.content_margin_left = 14
    var hover = normal.duplicate()
    hover.bg_color = Color(0.9,0.32,0.14,1) if primary else Color(0.09,0.16,0.18,1)
    hover.border_color = Color(1.0,0.72,0.4,1)
    button.add_theme_stylebox_override("normal",normal)
    button.add_theme_stylebox_override("hover",hover)
    button.add_theme_stylebox_override("pressed",hover)
    button.pressed.connect(callback)
    parent.add_child(button)
    return button

func _show_main_menu():
    _make_menu_base("TACTICAL OPERATIONS  /  PRIVATE COMBAT NETWORK")
    # Left navigation rail
    var rail = _menu_card(menu_layer,Vector2(42,185),Vector2(224,458),Color(0.30,0.48,0.54))
    _menu_label(rail,"COMMAND",Vector2(18,18),Vector2(185,28),16,Color(0.96,0.69,0.36))
    _menu_label(rail,"ОПЕРАТИВНЫЙ\nЦЕНТР",Vector2(18,53),Vector2(185,58),23,Color(0.92,0.96,0.98))
    var nav_line = ColorRect.new()
    nav_line.position = Vector2(18,122)
    nav_line.size = Vector2(186,2)
    nav_line.color = Color(0.78,0.34,0.18,0.9)
    rail.add_child(nav_line)
    _menu_action(rail,"▶   БОЕВОЙ ВЫХОД",Vector2(14,145),Vector2(196,48),_start_game,true)
    _menu_action(rail,"ПРОФИЛЬ ОПЕРАТОРА",Vector2(14,257),Vector2(196,42),_show_profile)
    _menu_label(rail,"СИСТЕМА",Vector2(18,323),Vector2(180,22),12,Color(0.94,0.66,0.35))
    _menu_label(rail,"●  СЕРВЕР ДОСТУПЕН\n●  АНТИЧИТ АКТИВЕН\n●  СОХРАНЕНИЕ ВКЛЮЧЕНО",Vector2(18,352),Vector2(190,72),12,Color(0.58,0.76,0.80))

    # Main operation panel with strong visual hierarchy
    var mission = _menu_card(menu_layer,Vector2(286,185),Vector2(660,458),Color(0.82,0.34,0.18))
    _menu_label(mission,"АКТИВНАЯ ОПЕРАЦИЯ   /   0%d" % (selected_map+1),Vector2(26,18),Vector2(590,24),14,Color(0.96,0.67,0.34))
    _menu_label(mission,MAPS[selected_map],Vector2(26,52),Vector2(600,52),32,Color(0.96,0.98,0.99))
    var descriptions = ["ПОРТ. КОНТЕЙНЕРНЫЕ МАРШРУТЫ И ОТКРЫТЫЕ ПРОСТРАНСТВА","ЗАКРЫТЫЙ КОМПЛЕКС. УЗКИЕ ПРОХОДЫ И УКРЕПЛЕНИЯ","ГОРОДСКАЯ НОЧЬ. НЕОНОВЫЕ УЛИЦЫ И ВЕРТИКАЛЬНОСТЬ","СТАРЫЙ РАЙОН. ПЛОЩАДИ, ДВОРЫ И ПЕРЕУЛКИ"]
    _menu_label(mission,descriptions[selected_map],Vector2(28,103),Vector2(600,24),12,Color(0.66,0.79,0.83))
    var hero = TextureRect.new()
    hero.texture = load("res://assets/menu/project_zero_menu_bg.jpg")
    hero.position = Vector2(24,140)
    hero.size = Vector2(612,178)
    hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    hero.modulate = Color(0.86,0.92,0.94,0.95)
    hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
    mission.add_child(hero)
    var hero_shade = ColorRect.new()
    hero_shade.position = hero.position
    hero_shade.size = hero.size
    hero_shade.color = Color(0.008,0.018,0.025,0.38)
    hero_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    mission.add_child(hero_shade)
    _menu_label(mission,"MISSION BRIEF",Vector2(42,155),Vector2(260,22),13,Color(1.0,0.72,0.39))
    _menu_label(mission,"ЗАДАЧА: " + ("УСТРАНИТЬ ПРОТИВНИКОВ" if selected_mode == 0 else "ЗАКЛАДКА / ОБЕЗВРЕЖИВАНИЕ"),Vector2(42,188),Vector2(550,28),17,Color(0.98,0.98,0.96))
    _menu_label(mission,"БОЕВАЯ ЗОНА  •  УРОВЕНЬ УГРОЗЫ: ВЫСОКИЙ  •  БОТЫ: АКТИВНЫ",Vector2(42,222),Vector2(560,22),11,Color(0.77,0.86,0.88))
    _menu_label(mission,"ПАРАМЕТРЫ МАТЧА",Vector2(28,333),Vector2(250,22),13,Color(0.96,0.68,0.35))
    _menu_action(mission,"РЕЖИМ  /  " + ("КОМАНДНЫЙ БОЙ" if selected_mode == 0 else "ЗАКЛАДКА БОМБЫ"),Vector2(26,362),Vector2(290,38),_cycle_mode)
    _menu_action(mission,"КАРТА  /  " + MAPS[selected_map],Vector2(334,362),Vector2(300,38),_cycle_map)
    _menu_action(mission,"СТОРОНА  /  " + ("СПЕЦНАЗ" if selected_side == 0 else "ТЕРРОРИСТЫ"),Vector2(26,407),Vector2(290,36),_cycle_side)
    var loadout = Control.new()
    loadout.position = Vector2(334,407)
    loadout.size = Vector2(300,36)
    mission.add_child(loadout)
    var active_weapon = WEAPONS.get(selected_weapon,WEAPONS["Rifle"])
    var weapon_icon = Control.new()
    weapon_icon.position = Vector2(0,0)
    weapon_icon.size = Vector2(86,34)
    weapon_icon.set_script(preload("res://scripts/weapon_icon.gd"))
    weapon_icon.set("weapon_kind",str(active_weapon.get("kind","rifle")))
    loadout.add_child(weapon_icon)
    _menu_label(loadout,"LOADOUT\n" + str(active_weapon.get("name","AR-4 CARBINE")).to_upper(),Vector2(94,1),Vector2(200,34),12,Color(0.90,0.94,0.95))

    # Right profile/status column
    var profile = _menu_card(menu_layer,Vector2(964,185),Vector2(270,458),Color(0.30,0.48,0.54))
    _menu_label(profile,"ОПЕРАТОР",Vector2(20,18),Vector2(220,24),14,Color(0.96,0.68,0.35))
    _menu_label(profile,"ROOKIE  /  LEVEL %02d" % (1+int(profile_stats.get("kills",0)/25)),Vector2(20,52),Vector2(230,32),19,Color(0.95,0.97,0.98))
    var profile_rule = ColorRect.new()
    profile_rule.position = Vector2(20,92)
    profile_rule.size = Vector2(228,2)
    profile_rule.color = Color(0.28,0.43,0.48,0.9)
    profile.add_child(profile_rule)
    _menu_label(profile,"БОЕВАЯ СТАТИСТИКА",Vector2(20,112),Vector2(230,22),12,Color(0.96,0.68,0.35))
    _menu_label(profile,"УБИЙСТВА        %04d\nХЕДШОТЫ        %04d\nПОБЕДЫ          %04d\nКРЕДИТЫ       %04d CR" % [int(profile_stats.get("kills",0)),int(profile_stats.get("headshots",0)),int(profile_stats.get("wins",0)),credits],Vector2(20,146),Vector2(230,124),15,Color(0.78,0.87,0.90))
    _menu_label(profile,"ГОТОВНОСТЬ",Vector2(20,286),Vector2(220,22),12,Color(0.96,0.68,0.35))
    _menu_label(profile,"●  ОРУЖИЕ: " + str(active_weapon.get("name","RIFLE")).to_upper() + "\n●  КАРТА: " + MAPS[selected_map] + "\n●  РЕЖИМ: " + ("TDM" if selected_mode == 0 else "BOMB"),Vector2(20,319),Vector2(230,86),12,Color(0.68,0.82,0.85))
    var footer = Label.new()
    footer.text = "PROJECT ZERO   /   TACTICAL FPS                                      BUILD 0.6  •  COMBAT NETWORK ONLINE"
    footer.position = Vector2(48,665)
    footer.size = Vector2(1160,24)
    footer.add_theme_font_size_override("font_size",11)
    footer.add_theme_color_override("font_color",Color(0.62,0.73,0.77))
    menu_layer.add_child(footer)

func _cycle_mode():
    selected_mode = (selected_mode + 1) % GAME_MODES.size()
    var available_maps: Array = MODE_MAPS[selected_mode]
    if not available_maps.has(selected_map):
        selected_map = int(available_maps[0])
    _save()
    _show_main_menu()

func _cycle_side():
    selected_side = (selected_side + 1) % SIDES.size()
    _save()
    _show_main_menu()

func _cycle_map():
    var available_maps: Array = MODE_MAPS[selected_mode]
    var current_index = available_maps.find(selected_map)
    selected_map = int(available_maps[(current_index + 1) % available_maps.size()])
    _save()
    _show_main_menu()

func _show_profile():
    _make_menu_base("PLAYER PROFILE  /  COMBAT RECORD")
    var panel = Panel.new()
    panel.position = Vector2(650,190)
    panel.size = Vector2(500,420)
    panel.add_theme_stylebox_override("panel",_panel_style(Color(0.035,0.055,0.07,0.96),Color(0.25,0.42,0.48,0.9)))
    menu_layer.add_child(panel)
    var avatar = Label.new()
    avatar.text = "PZ"
    avatar.position = Vector2(55,38)
    avatar.size = Vector2(120,100)
    avatar.add_theme_font_size_override("font_size",52)
    avatar.add_theme_color_override("font_color",Color(0.92,0.34,0.2))
    panel.add_child(avatar)
    var player_name = Label.new()
    player_name.text = "OPERATOR  /  ROOKIE"
    player_name.position = Vector2(185,42)
    player_name.size = Vector2(270,36)
    player_name.add_theme_font_size_override("font_size",22)
    player_name.add_theme_color_override("font_color",Color(0.92,0.96,0.98))
    panel.add_child(player_name)
    var kills = int(profile_stats.get("kills",0))
    var headshots = int(profile_stats.get("headshots",0))
    var level = 1 + int(kills / 25)
    var xp = kills % 25
    var stats = Label.new()
    stats.text = "LEVEL  %02d     XP  %02d / 25\n\nMATCHES PLAYED     %d\nROUNDS WON              %d\nELIMINATIONS              %d\nHEADSHOTS                  %d\nHEADSHOT RATE           %.1f%%\nCREDITS                       %d CR" % [level,xp,int(profile_stats.get("matches",0)),int(profile_stats.get("wins",0)),kills,headshots,(100.0 * float(headshots) / maxf(1.0,float(kills))),credits]
    stats.position = Vector2(55,165)
    stats.size = Vector2(400,220)
    stats.add_theme_font_size_override("font_size",18)
    stats.add_theme_color_override("font_color",Color(0.7,0.82,0.87))
    panel.add_child(stats)
    var back = Button.new()
    back.text = "НАЗАД"
    back.position = Vector2(770,630)
    back.size = Vector2(260,54)
    back.pressed.connect(_show_main_menu)
    menu_layer.add_child(back)

func _show_inventory():
    _make_menu_base("INVENTORY  /  EQUIPPED LOADOUT")
    var panel = Panel.new()
    panel.position = Vector2(650,190)
    panel.size = Vector2(500,420)
    panel.add_theme_stylebox_override("panel",_panel_style(Color(0.035,0.055,0.07,0.96),Color(0.25,0.42,0.48,0.9)))
    menu_layer.add_child(panel)
    var title = Label.new()
    title.text = "ACTIVE LOADOUT"
    title.position = Vector2(34,28)
    title.add_theme_font_size_override("font_size",22)
    title.add_theme_color_override("font_color",Color(0.92,0.96,0.98))
    panel.add_child(title)
    var list = VBoxContainer.new()
    list.position = Vector2(34,85)
    list.size = Vector2(420,285)
    list.add_theme_constant_override("separation",12)
    panel.add_child(list)
    for id in owned:
        var data = WEAPONS.get(id,{})
        if data.is_empty():
            continue
        var item = Label.new()
        var prefix = "▶  " if id == selected_weapon else "     "
        item.text = "%s%s     /     %d DMG     /     %d MAG" % [prefix,str(data.name),int(data.damage),int(data.mag)]
        item.add_theme_font_size_override("font_size",17)
        item.add_theme_color_override("font_color",Color(1.0,0.72,0.34) if id == selected_weapon else Color(0.72,0.82,0.86))
        list.add_child(item)
    # Inventory is a loadout overview; purchases happen at round start.
    var back = Button.new()
    back.text = "НАЗАД"
    back.position = Vector2(770,620)
    back.size = Vector2(260,54)
    back.pressed.connect(_show_main_menu)
    menu_layer.add_child(back)

func _show_shop():
    _make_menu_base("АРСЕНАЛ  /  ВЫБОР И ОСМОТР ОРУЖИЯ")
    shop_inspect_mode = false
    var list_panel = Panel.new()
    list_panel.position = Vector2(48,185)
    list_panel.size = Vector2(660,470)
    list_panel.add_theme_stylebox_override("panel",_panel_style(Color(0.018,0.035,0.05,0.96),Color(0.30,0.43,0.49,0.9)))
    menu_layer.add_child(list_panel)
    var list = ScrollContainer.new()
    list.position = Vector2(14,14)
    list.size = Vector2(632,440)
    list_panel.add_child(list)
    var rows = VBoxContainer.new()
    rows.custom_minimum_size = Vector2(600,0)
    rows.add_theme_constant_override("separation",8)
    list.add_child(rows)
    for id in WEAPONS.keys():
        var data = WEAPONS[id]
        var owned_now = owned.has(id)
        var row = HBoxContainer.new()
        row.custom_minimum_size = Vector2(590,86)
        row.add_theme_constant_override("separation",10)
        rows.add_child(row)
        var icon = Control.new()
        icon.custom_minimum_size = Vector2(142,78)
        icon.set_script(preload("res://scripts/weapon_icon.gd"))
        icon.set("weapon_kind",str(data.kind))
        row.add_child(icon)
        var details = VBoxContainer.new()
        details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_child(details)
        var title = Label.new()
        title.text = str(data.name).to_upper() + ("  •  ВЫБРАНО" if selected_weapon == id else "")
        title.add_theme_font_size_override("font_size",15)
        title.add_theme_color_override("font_color",Color(0.95,0.78,0.43) if selected_weapon == id else Color(0.9,0.94,0.96))
        details.add_child(title)
        var stats = Label.new()
        stats.text = "УРОН %d   |   МАГ %d   |   %.1f ВЫСТР/С" % [data.damage,data.mag,1.0/float(data.rate)]
        stats.add_theme_font_size_override("font_size",11)
        stats.add_theme_color_override("font_color",Color(0.63,0.75,0.80))
        details.add_child(stats)
        var action = Button.new()
        if selected_weapon == id:
            action.text = "ВЫБРАНО"
            action.disabled = true
        elif owned_now:
            action.text = "ВЫБРАТЬ"
        else:
            action.text = "%d CR" % int(data.price)
            action.disabled = credits < int(data.price)
        action.custom_minimum_size = Vector2(105,54)
        action.pressed.connect(_choose_weapon.bind(id))
        row.add_child(action)
    var preview_panel = Panel.new()
    preview_panel.position = Vector2(735,185)
    preview_panel.size = Vector2(480,470)
    preview_panel.add_theme_stylebox_override("panel",_panel_style(Color(0.025,0.045,0.06,0.97),Color(0.40,0.52,0.57,0.95)))
    menu_layer.add_child(preview_panel)
    var selected = WEAPONS[selected_weapon]
    var preview_title = Label.new()
    preview_title.text = str(selected.name).to_upper()
    preview_title.position = Vector2(24,18)
    preview_title.size = Vector2(430,38)
    preview_title.add_theme_font_size_override("font_size",23)
    preview_title.add_theme_color_override("font_color",Color(0.95,0.78,0.43))
    preview_panel.add_child(preview_title)
    shop_preview = Control.new()
    shop_preview.position = Vector2(22,70)
    shop_preview.size = Vector2(436,205)
    shop_preview.set_script(preload("res://scripts/weapon_icon.gd"))
    shop_preview.set("weapon_kind",str(selected.kind))
    preview_panel.add_child(shop_preview)
    var stat_text = Label.new()
    stat_text.text = "УРОН ПО ТЕЛУ       %d\nУРОН В ГОЛОВУ   %d\nМАГАЗИН              %d\nЗАПАС ПАТРОНОВ  %d\nСКОРОСТРЕЛЬНОСТЬ  %.2f сек\nПЕРЕЗАРЯДКА       %.2f сек" % [selected.damage,int(round(float(selected.damage)*float(selected.head_mult))),selected.mag,selected.reserve,selected.rate,selected.reload]
    stat_text.position = Vector2(30,292)
    stat_text.size = Vector2(420,135)
    stat_text.add_theme_font_size_override("font_size",16)
    stat_text.add_theme_color_override("font_color",Color(0.75,0.85,0.89))
    preview_panel.add_child(stat_text)
    shop_inspect_button = Button.new()
    shop_inspect_button.text = "ВРАЩАТЬ ОБЗОР"
    shop_inspect_button.position = Vector2(28,425)
    shop_inspect_button.size = Vector2(205,42)
    shop_inspect_button.pressed.connect(_toggle_weapon_inspect)
    preview_panel.add_child(shop_inspect_button)
    var back = Button.new()
    back.text = "НАЗАД"
    back.position = Vector2(970,665)
    back.size = Vector2(245,44)
    back.pressed.connect(_show_main_menu)
    menu_layer.add_child(back)

func _toggle_weapon_inspect():
    shop_inspect_mode = not shop_inspect_mode
    if is_instance_valid(shop_preview):
        shop_preview.set("inspect_mode",shop_inspect_mode)
    if is_instance_valid(shop_inspect_button):
        shop_inspect_button.text = "ОСТАНОВИТЬ ОСМОТР" if shop_inspect_mode else "ВРАЩАТЬ ОБЗОР"

func _choose_weapon(id):
    if owned.has(id):
        selected_weapon = id
    else:
        var price = int(WEAPONS[id].price)
        if credits < price:
            return
        credits -= price
        owned.append(id)
        selected_weapon = id
    _save()
    _show_shop()

func _start_game():
    set_process(true)
    combat_active = false
    buy_active = false
    player_side = "CT" if selected_side == 0 else "T"
    bomb_planted = false
    bomb_timer = 0.0
    bomb_phase_timer = 0.0
    bomb_hold_progress = 0.0
    bomb_result = false
    kill_feed_entries.clear()
    if is_instance_valid(menu_layer):
        menu_layer.visible = false
    profile_stats.matches = int(profile_stats.get("matches",0)) + 1
    session_kills = 0
    session_headshots = 0
    session_deaths = 0
    bot_kills = 0
    round_number = 1
    round_wins_ct = 0
    round_wins_t = 0
    tdm_time_remaining = 300.0
    _save()
    _build_level()
    _ensure_fallback_camera()
    _spawn_player()
    _spawn_enemies()
    _build_hud()
    player.set_physics_process(false)
    _show_buy_menu()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _show_buy_menu():
    buy_active = true
    buy_timer = 18.0
    buy_layer = CanvasLayer.new()
    buy_layer.layer = 20
    add_child(buy_layer)
    var shade = ColorRect.new()
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shade.color = Color(0.005,0.012,0.02,0.88)
    buy_layer.add_child(shade)
    var panel = Panel.new()
    panel.position = Vector2(365,45)
    panel.size = Vector2(550,625)
    panel.add_theme_stylebox_override("panel",_panel_style(Color(0.018,0.035,0.05,0.99),Color(0.82,0.39,0.18,0.95)))
    shade.add_child(panel)
    var title = Label.new()
    title.text = "ЗАКУПКА ПЕРЕД РАУНДОМ"
    title.position = Vector2(28,18)
    title.size = Vector2(490,38)
    title.add_theme_font_size_override("font_size",24)
    title.add_theme_color_override("font_color",Color(0.96,0.76,0.42))
    panel.add_child(title)
    buy_timer_label = Label.new()
    buy_timer_label.position = Vector2(30,60)
    buy_timer_label.size = Vector2(480,30)
    buy_timer_label.add_theme_font_size_override("font_size",17)
    buy_timer_label.add_theme_color_override("font_color",Color(0.76,0.87,0.91))
    panel.add_child(buy_timer_label)
    var list = VBoxContainer.new()
    list.position = Vector2(28,105)
    list.size = Vector2(490,430)
    list.add_theme_constant_override("separation",7)
    panel.add_child(list)
    for id in WEAPONS.keys():
        if id == "Knife" or id == "Pistol":
            continue
        var data = WEAPONS[id]
        var buy = Button.new()
        buy.text = "      %s     |     %d CR     |     DMG %d     MAG %d" % [str(data.name),int(data.price),int(data.damage),int(data.mag)]
        buy.custom_minimum_size = Vector2(470,48)
        buy.alignment = HORIZONTAL_ALIGNMENT_LEFT
        buy.add_theme_font_size_override("font_size",14)
        var weapon_icon = Control.new()
        weapon_icon.position = Vector2(5,3)
        weapon_icon.size = Vector2(92,40)
        weapon_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
        weapon_icon.set_script(preload("res://scripts/weapon_icon.gd"))
        weapon_icon.set("weapon_kind",str(data.get("kind","rifle")))
        buy.add_child(weapon_icon)
        buy.pressed.connect(_purchase_round_weapon.bind(id))
        list.add_child(buy)
    var hint = Label.new()
    hint.text = "1 — основное   2 — пистолет   3 / Q — нож\nПокупка заменяет основное оружие. Пистолет и нож всегда доступны."
    hint.position = Vector2(28,545)
    hint.size = Vector2(490,45)
    hint.add_theme_font_size_override("font_size",13)
    hint.add_theme_color_override("font_color",Color(0.64,0.76,0.81))
    panel.add_child(hint)
    var start = Button.new()
    start.text = "НАЧАТЬ РАУНД"
    start.position = Vector2(28,590)
    start.size = Vector2(490,42)
    start.pressed.connect(_begin_combat_round)
    panel.add_child(start)
    _update_buy_timer_label()

func _update_buy_timer_label():
    if is_instance_valid(buy_timer_label):
        buy_timer_label.text = "БАЛАНС: %d CR     |     СТАРТ ЧЕРЕЗ: %02d" % [credits,int(ceil(buy_timer))]

func _purchase_round_weapon(id):
    if not buy_active or not WEAPONS.has(id) or id == "Knife":
        return
    if selected_weapon == id:
        return
    var price = int(WEAPONS[id].price)
    if credits < price:
        if is_instance_valid(buy_timer_label):
            buy_timer_label.text = "НЕДОСТАТОЧНО КРЕДИТОВ  |  БАЛАНС %d CR" % credits
        return
    credits -= price
    selected_weapon = id
    if is_instance_valid(player):
        player.equip_primary(WEAPONS[id])
    _save()
    _update_buy_timer_label()
    update_hud()

func _begin_combat_round():
    if not buy_active:
        return
    buy_active = false
    if is_instance_valid(buy_layer):
        buy_layer.queue_free()
    buy_layer = null
    combat_active = true
    if is_instance_valid(player):
        # Bomb mode: pistol is mandatory in round one. From round two onward,
        # use the primary weapon purchased during the buy phase.
        if selected_mode == 1:
            player._switch_weapon("pistol" if round_number == 1 else "primary")
        else:
            player._switch_weapon("primary")
        player.set_physics_process(true)
    for hostile in get_tree().get_nodes_in_group("hostile_units"):
        if is_instance_valid(hostile):
            hostile.set_physics_process(true)
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _ensure_fallback_camera():
    # Keep a valid world camera active even if the player camera fails to initialize.
    var fallback = get_node_or_null("FallbackGameCamera") as Camera3D
    if fallback == null:
        fallback = Camera3D.new()
        fallback.name = "FallbackGameCamera"
        fallback.fov = 78.0
        fallback.near = 0.05
        fallback.far = 250.0
        add_child(fallback)
    fallback.global_position = Vector3(0, 1.65, 16)
    fallback.look_at(Vector3(0, 1.65, 0), Vector3.UP)
    fallback.make_current()

func _mat(color, roughness = 0.8, metallic = 0.0, emission = Color.BLACK):
    var mat = StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = roughness
    mat.metallic = metallic
    if emission != Color.BLACK:
        mat.emission_enabled = true
        mat.emission = emission
        mat.emission_energy_multiplier = 1.6
    return mat

func _box(n, pos, size, color, solid = true, roughness = 0.82, metallic = 0.0):
    var parent = StaticBody3D.new() if solid else Node3D.new()
    parent.name = n
    parent.position = pos
    var mesh = MeshInstance3D.new()
    var box = BoxMesh.new()
    box.size = size
    mesh.mesh = box
    mesh.material_override = _mat(color, roughness, metallic)
    parent.add_child(mesh)
    if solid:
        var shape = CollisionShape3D.new()
        var collision = BoxShape3D.new()
        collision.size = size
        shape.shape = collision
        parent.add_child(shape)
    world_root.add_child(parent)
    return parent

func _cylinder(n, pos, radius, height, color, solid = false):
    var parent = StaticBody3D.new() if solid else Node3D.new()
    parent.name = n
    parent.position = pos
    var mesh = MeshInstance3D.new()
    var cyl = CylinderMesh.new()
    cyl.top_radius = radius
    cyl.bottom_radius = radius
    cyl.height = height
    mesh.mesh = cyl
    mesh.material_override = _mat(color, 0.48, 0.45)
    parent.add_child(mesh)
    if solid:
        var shape = CollisionShape3D.new()
        var collision = CylinderShape3D.new()
        collision.radius = radius
        collision.height = height
        shape.shape = collision
        parent.add_child(shape)
    world_root.add_child(parent)
    return parent

func _light(pos, color, energy, radius):
    var light = OmniLight3D.new()
    light.position = pos
    light.light_color = color
    light.light_energy = energy
    light.omni_range = radius
    light.shadow_enabled = true
    world_root.add_child(light)
    return light

func _build_level():
    world_root = Node3D.new()
    world_root.name = "Level"
    add_child(world_root)
    var env_node = WorldEnvironment.new()
    var env = Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    var sky_mat = ProceduralSkyMaterial.new()
    if selected_map == 2:
        sky_mat.sky_top_color = Color(0.055, 0.095, 0.17)
        sky_mat.sky_horizon_color = Color(0.34, 0.17, 0.20)
        sky_mat.ground_bottom_color = Color(0.045, 0.055, 0.075)
        sky_mat.ground_horizon_color = Color(0.16, 0.10, 0.13)
    else:
        sky_mat.sky_top_color = Color(0.09, 0.16, 0.23)
        sky_mat.sky_horizon_color = Color(0.38, 0.42, 0.42)
    env.sky.sky_material = sky_mat
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.42, 0.48, 0.55) if selected_map != 2 else Color(0.22, 0.25, 0.48)
    env.ambient_light_energy = 0.92 if selected_map != 2 else 1.15
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.fog_enabled = true
    env.fog_light_color = Color(0.34, 0.39, 0.42) if selected_map != 2 else Color(0.16, 0.12, 0.17)
    env.fog_density = 0.008 if selected_map != 2 else 0.009
    env_node.environment = env
    world_root.add_child(env_node)
    var sun = DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -28, 0)
    sun.light_energy = 1.15 if selected_map != 2 else 0.72
    sun.light_color = Color(0.82, 0.88, 1.0) if selected_map != 2 else Color(0.62, 0.68, 0.92)
    sun.shadow_enabled = true
    world_root.add_child(sun)
    var ground = Color(0.17,0.20,0.21) if selected_map == 0 else (Color(0.13,0.15,0.15) if selected_map == 1 else Color(0.105,0.12,0.16))
    var map_extent = 90.0 if selected_mode == 1 else 68.0
    var map_half = map_extent * 0.5
    _box("Asphalt floor", Vector3(0,-0.3,0), Vector3(map_extent,0.6,map_extent), ground, true, 0.96)
    for side in [-1, 1]:
        _box("Perimeter wall", Vector3(side * map_half,2,0), Vector3(0.6,4,map_extent), Color(0.11,0.14,0.16), true)
        _box("Perimeter wall", Vector3(0,2,side * map_half), Vector3(map_extent,4,0.6), Color(0.11,0.14,0.16), true)
    if selected_map == 0:
        _build_harbor()
    elif selected_map == 1:
        _build_blacksite()
    elif selected_map == 2:
        _build_neon()
    else:
        _build_old_town()
    _add_bomb_sites()
    _add_expanded_map_flanks()
    _add_scatter_details()

func _build_harbor():
    # Rebuilt open cargo terminal: distinct lanes, low cover and readable sightlines.
    var concrete = Color(0.27,0.30,0.30)
    var steel = Color(0.16,0.22,0.25)
    var rust = Color(0.43,0.19,0.12)
    var blue = Color(0.10,0.27,0.34)
    var sand = Color(0.42,0.36,0.24)
    _box("Harbor loading hall",Vector3(0,3,-19),Vector3(26,6,5),concrete,true,0.9)
    _box("Loading hall roof",Vector3(0,6.2,-19),Vector3(27,0.4,6),steel,true,0.55,0.35)
    for x in [-10,-5,0,5,10]:
        _box("Loading bay shutter",Vector3(x,2.2,-16.43),Vector3(3.7,4.2,0.12),Color(0.22,0.25,0.26),false,0.7,0.3)
        _box("Bay warning stripe",Vector3(x,0.12,-16.25),Vector3(3.5,0.08,0.22),Color(0.88,0.58,0.12),false)
    var cargo = [[Vector3(-15,1.35,-7),rust],[Vector3(15,1.35,-7),blue],[Vector3(-15,1.35,7),sand],[Vector3(15,1.35,7),rust],[Vector3(-7,1.35,15),blue],[Vector3(7,1.35,15),sand]]
    for item in cargo:
        var p: Vector3 = item[0]
        var col: Color = item[1]
        _box("Cargo container",p,Vector3(6.5,2.7,5.2),col,true,0.62,0.22)
        for rib in range(1,7):
            _box("Container vertical rib",Vector3(p.x-3.05+float(rib)*0.87,p.y,p.z-2.64),Vector3(0.065,2.45,0.08),col.lightened(0.18),false,0.6,0.3)
        _box("Container ID panel",Vector3(p.x,p.y+0.72,p.z-2.68),Vector3(1.7,0.42,0.06),Color(0.78,0.69,0.48),false)
    _box("Central cargo lane marking",Vector3(0,0.015,1),Vector3(4,0.025,36),Color(0.62,0.55,0.34),false)
    for z in [-11,-1,9]:
        _box("Concrete waist cover",Vector3(0,0.72,z),Vector3(5.2,1.44,1.15),Color(0.34,0.36,0.35),true,0.92)
        _box("Cover edge stripe",Vector3(0,1.47,z-0.58),Vector3(5.2,0.06,0.08),Color(0.88,0.57,0.12),false)
    for x in [-20,20]:
        _box("Crane support",Vector3(x,4,0),Vector3(0.55,8,0.55),steel,true,0.42,0.65)
        _box("Crane crossbeam",Vector3(x*0.72,7.8,-1),Vector3(12,0.35,0.45),steel,true,0.42,0.65)
        _light(Vector3(x*0.72,7.25,-1),Color(1.0,0.78,0.52),2.1,17)
    _box("Dock safety barrier",Vector3(0,0.7,21),Vector3(42,1.4,0.35),Color(0.22,0.27,0.27),true)
    for x in range(-19,20,4):
        _box("Barrier reflective panel",Vector3(float(x),0.72,20.78),Vector3(1.25,0.58,0.04),Color(0.86,0.57,0.13),false)
    _box("Forklift body",Vector3(-5,0.72,4),Vector3(2.2,1.25,3.0),Color(0.72,0.42,0.10),true,0.5,0.3)
    _box("Forklift mast",Vector3(-5,1.75,2.45),Vector3(0.18,2.4,0.18),steel,true,0.4,0.7)
    _box("Forklift fork",Vector3(-5,0.28,1.5),Vector3(1.4,0.12,1.4),steel,false,0.4,0.7)
    for x in [-18,18]:
        _light(Vector3(x,5,12),Color(1.0,0.78,0.56),1.8,14)
func _build_blacksite():
    _box("Main bunker", Vector3(0,3,-20), Vector3(30,6,5), Color(0.19,0.22,0.22), true)
    _box("Bunker roof", Vector3(0,6.2,-20), Vector3(31,0.4,6), Color(0.10,0.12,0.13), true, 0.55, 0.4)
    for x in [-16,-8,0,8,16]:
        _box("Reinforced pillar", Vector3(x,3,-9), Vector3(0.8,6,0.8), Color(0.28,0.31,0.30), true, 0.42, 0.55)
        _box("Overhead truss", Vector3(x,5.8,-1), Vector3(0.25,0.25,28), Color(0.09,0.11,0.12), false, 0.4, 0.7)
        _light(Vector3(x,5.4,-1), Color(0.72,0.84,1.0), 1.3, 10)
    for x in [-14,-7,7,14]:
        _box("Industrial machinery", Vector3(x,1.25,5), Vector3(3.2,2.5,4.2), Color(0.20,0.24,0.24), true, 0.45, 0.45)
        _box("Machine yellow panel", Vector3(x,2.55,5), Vector3(2.8,0.12,3.8), Color(0.73,0.48,0.12), false)
    _box("Central workbench", Vector3(0,0.8,-2), Vector3(12,1.6,2.2), Color(0.25,0.27,0.26), true, 0.5, 0.3)
    _box("Warning stripe", Vector3(0,0.02,13), Vector3(36,0.025,0.15), Color(0.9,0.58,0.08), false)
    for x in [-19,19]:
        _box("Pipe vertical", Vector3(x,2,0), Vector3(0.45,4,36), Color(0.29,0.32,0.31), true, 0.35, 0.65)
    _light(Vector3(0,5,-12), Color(1.0,0.72,0.42), 2.0, 16)

func _build_neon():
    var building_colors = [Color(0.09,0.12,0.22),Color(0.17,0.08,0.19),Color(0.08,0.16,0.20),Color(0.19,0.12,0.15)]
    for i in range(8):
        var x = -19.0 + float(i % 4) * 12.5
        var z = -18.0 + float(i / 4) * 34.0
        var h = 8.0 + float(i % 3) * 2.5
        _box("City tower", Vector3(x,h/2.0 - 0.2,z), Vector3(5.2,h,7.5), building_colors[i % 4], true, 0.7, 0.22)
        for floor in range(1, int(h / 1.5)):
            for side in [-1,1]:
                var win_color = Color(0.06,0.72,0.92) if (i + floor) % 2 == 0 else Color(0.95,0.18,0.48)
                var window_node = _box("Neon window", Vector3(x + side * 1.35, float(floor)*1.5,z - 3.79), Vector3(0.75,0.55,0.08), win_color, false, 0.25, 0.1)
                window_node.get_child(0).material_override = _mat(win_color,0.25,0.0,win_color)
    _box("Street median", Vector3(0,0.35,0), Vector3(0.8,0.7,40), Color(0.12,0.13,0.17), true)
    for z in [-15,-5,5,15]:
        _box("Crosswalk marking", Vector3(-8,0.012,z), Vector3(7,0.025,0.28), Color(0.68,0.7,0.72), false)
        _box("Crosswalk marking", Vector3(8,0.012,z), Vector3(7,0.025,0.28), Color(0.68,0.7,0.72), false)
    for x in [-13,13]:
        _box("Streetlight pole", Vector3(x,3,0), Vector3(0.16,6,0.16), Color(0.11,0.13,0.17), true)
        _box("Streetlight arm", Vector3(x*0.88,5.8,0), Vector3(3,0.12,0.12), Color(0.11,0.13,0.17), false)
        _light(Vector3(x*0.88,5.55,0), Color(0.18,0.72,1.0) if x < 0 else Color(1.0,0.16,0.42), 2.5, 15)
    _box("Bus shelter", Vector3(17,1.5,9), Vector3(3.5,3,5), Color(0.12,0.19,0.22), true, 0.35, 0.4)
    _box("Neon sign", Vector3(0,4.5,-18), Vector3(5,1.0,0.15), Color(0.05,0.7,0.9), false, 0.2, 0.0)

func _build_old_town():
    # Original tactical market district: intersecting streets, courtyards and two flanking routes.
    var plaster = Color(0.48,0.42,0.32)
    var stone = Color(0.25,0.27,0.26)
    var roof = Color(0.16,0.18,0.19)
    for x in [-23.0,-10.0,10.0,23.0]:
        for z in [-22.0,20.0]:
            _box("Market block",Vector3(x,3.8,z),Vector3(8.5,7.6,15.0),plaster,true,0.92)
            _box("Market roof",Vector3(x,7.75,z),Vector3(9.0,0.35,15.5),roof,true,0.72)
            for floor_y in [2.0,4.4,6.6]:
                for side_x in [-1.0,1.0]:
                    _box("Window recess",Vector3(x+side_x*2.7,floor_y,z-7.56),Vector3(1.0,1.25,0.12),Color(0.07,0.10,0.12),false,0.5)
    _box("Market central kiosk",Vector3(0,1.5,0),Vector3(7,3,6),Color(0.32,0.22,0.14),true,0.82)
    _box("Market awning",Vector3(0,3.15,-0.2),Vector3(8,0.22,7),Color(0.55,0.18,0.12),false,0.6)
    for x in [-17,17]:
        _box("Stone arch support",Vector3(x,2.4,-1),Vector3(1.2,4.8,2.0),stone,true)
        _box("Stone arch lintel",Vector3(x,4.7,-1),Vector3(7,0.8,2),stone,true)
    for z in [-13,13]:
        _box("Street cover",Vector3(0,0.65,z),Vector3(8,1.3,1.1),stone,true)
        _box("Market stall",Vector3(-27,1.1,z),Vector3(3.2,2.2,3.0),Color(0.31,0.23,0.15),true)
        _box("Market stall",Vector3(27,1.1,z),Vector3(3.2,2.2,3.0),Color(0.24,0.29,0.30),true)
    for x in [-30,30]:
        _light(Vector3(x,5,0),Color(1.0,0.76,0.48),1.6,16)

func _add_expanded_map_flanks():
    # Each existing arena receives a longer outer route with low cover and hard blockers.
    for side in [-1.0,1.0]:
        _box("Outer lane wall",Vector3(side*28,1.8,0),Vector3(1.0,3.6,50),Color(0.19,0.22,0.23),true,0.8,0.2)
        for z in [-23.0,-11.0,1.0,13.0,25.0]:
            _box("Flank cover",Vector3(side*25,0.85,z),Vector3(3.2,1.7,2.2),Color(0.29,0.31,0.30),true,0.9)
    for z in [-29.0,29.0]:
        _box("Long route barricade",Vector3(0,0.7,z),Vector3(24,1.4,1.2),Color(0.24,0.27,0.27),true)
    if selected_mode == 1:
        for side in [-1.0,1.0]:
            _box("Bomb mode outer warehouse",Vector3(side*37.0,3.0,0),Vector3(7.0,6.0,24.0),Color(0.16,0.20,0.21),true,0.72,0.24)
            _box("Warehouse loading canopy",Vector3(side*37.0,6.2,0),Vector3(8.0,0.35,25.0),Color(0.09,0.12,0.14),true,0.48,0.55)
            for z in [-12.0,0.0,12.0]:
                _box("Outer lane cargo cover",Vector3(side*30.0,1.2,z),Vector3(4.0,2.4,5.0),Color(0.28,0.24,0.18),true,0.62,0.18)
                _light(Vector3(side*37.0,5.2,z),Color(1.0,0.72,0.42),1.0,10.0)
        _box("Bomb route central barrier",Vector3(0,0.65,0),Vector3(2.0,1.3,48.0),Color(0.21,0.24,0.25),true)

func _add_bomb_sites():
    if selected_mode != 1:
        return
    for item in [["A",bomb_site_a],["B",bomb_site_b]]:
        var label_text = str(item[0])
        var p: Vector3 = item[1]
        var ring = _cylinder("Bomb site " + label_text,Vector3(p.x,0.035,p.z),3.2,0.07,Color(0.88,0.58,0.15),false)
        var mark = MeshInstance3D.new()
        var torus = TorusMesh.new()
        torus.inner_radius = 2.85
        torus.outer_radius = 3.0
        mark.mesh = torus
        mark.position = Vector3(p.x,0.12,p.z)
        mark.material_override = _mat(Color(1.0,0.66,0.16),0.35,0.3,Color(1.0,0.38,0.05))
        world_root.add_child(mark)
        var sign = Label3D.new()
        sign.text = "SITE " + label_text
        sign.position = Vector3(p.x,2.1,p.z)
        sign.font_size = 56
        sign.modulate = Color(1.0,0.75,0.28)
        world_root.add_child(sign)

func _add_scatter_details():
    for i in range(24):
        var x = randf_range(-20,20)
        var z = randf_range(-19,19)
        if absf(x) < 3.0 and z > 9.0:
            continue
        if selected_map == 2:
            _box("Road debris", Vector3(x,0.06,z), Vector3(randf_range(0.25,0.8),0.12,randf_range(0.25,0.8)), Color(0.10,0.12,0.15), false)
        else:
            _box("Ground debris", Vector3(x,0.035,z), Vector3(randf_range(0.3,1.0),0.07,randf_range(0.2,0.7)), Color(0.23,0.24,0.22), false)

func _spawn_player():
    player = CharacterBody3D.new()
    player.set_script(PlayerScript)
    player.position = Vector3(0,1.0,25) if player_side == "CT" else Vector3(0,1.0,-25)
    world_root.add_child(player)
    player.setup(self, WEAPONS[selected_weapon])

func _spawn_enemies():
    var spots = [Vector3(-23,1,-12),Vector3(23,1,-12),Vector3(-17,1,-18),Vector3(17,1,-18),Vector3(0,1,-18),Vector3(-7,1,-5),Vector3(8,1,-8),Vector3(0,1,2)]
    if player_side == "T":
        for i in range(spots.size()):
            var mirrored_spot: Vector3 = spots[i]
            mirrored_spot.z = -mirrored_spot.z
            spots[i] = mirrored_spot
    enemies_left = spots.size()
    for i in range(spots.size()):
        var enemy = CharacterBody3D.new()
        enemy.set_script(EnemyScript)
        enemy.position = spots[i]
        enemy.add_to_group("hostile_units")
        enemy.enemy_variant = i % 3
        enemy.set_meta("callsign",BOT_NICKS[i % BOT_NICKS.size()])
        enemy.set_meta("team","T" if player_side == "CT" else "CT")
        world_root.add_child(enemy)
        enemy.setup(player, self)

func register_kill(victim_name, headshot = false):
    if not combat_active:
        return
    var entry = "YOU  ›  %s%s" % [str(victim_name), "  /  HEADSHOT" if headshot else ""]
    kill_feed_entries.push_front(entry)
    while kill_feed_entries.size() > 5:
        kill_feed_entries.pop_back()
    _refresh_kill_feed()

func _refresh_kill_feed():
    if is_instance_valid(kill_feed_label):
        kill_feed_label.text = "\n".join(kill_feed_entries)

func register_player_death(attacker_name):
    session_deaths += 1
    bot_kills += 1
    var entry = "%s  ›  YOU" % str(attacker_name)
    kill_feed_entries.push_front(entry)
    while kill_feed_entries.size() > 5:
        kill_feed_entries.pop_back()
    _refresh_kill_feed()

func _finish_bomb_round(attacker_won):
    if bomb_result:
        return
    bomb_result = true
    var round_winner = "T" if attacker_won else "CT"
    if attacker_won:
        round_wins_t += 1
    else:
        round_wins_ct += 1
    var player_won = (player_side == "T" and attacker_won) or (player_side == "CT" and not attacker_won)
    credits += 325 if player_won else 140
    combat_active = false
    _stop_combat_entities()
    if is_instance_valid(bomb_status_label):
        bomb_status_label.text = "%s WINS ROUND %02d" % [round_winner,round_number]
    if is_instance_valid(status_label):
        status_label.text = "%s ROUND WIN  |  CT %d : %d T" % [round_winner,round_wins_ct,round_wins_t]
    _save()
    if round_wins_ct >= 8 or round_wins_t >= 8:
        if player_won:
            profile_stats.wins = int(profile_stats.get("wins",0)) + 1
        if is_instance_valid(status_label):
            status_label.text = "MATCH COMPLETE  |  CT %d : %d T" % [round_wins_ct,round_wins_t]
        _save()
        _show_complete_button()
        return
    round_number += 1
    get_tree().create_timer(2.0).timeout.connect(_reset_bomb_round)

func _reset_bomb_round():
    if not is_instance_valid(player) or not is_instance_valid(world_root):
        return
    if is_instance_valid(bomb_device):
        bomb_device.queue_free()
    bomb_device = null
    bomb_light = null
    bomb_planted = false
    bomb_timer = 0.0
    bomb_phase_timer = 0.0
    bomb_hold_progress = 0.0
    bomb_result = false
    for hostile in get_tree().get_nodes_in_group("hostile_units"):
        if is_instance_valid(hostile):
            hostile.queue_free()
    for transient in get_tree().get_nodes_in_group("combat_transients"):
        if is_instance_valid(transient):
            transient.queue_free()
    # Hard reset movement state before placing the player at the next-round spawn.
    player.health = 100
    player.velocity = Vector3.ZERO
    player.jump_requested = false
    player.global_position = Vector3(0,1.0,25) if player_side == "CT" else Vector3(0,1.0,-25)
    # Weapon selection is finalized when the next buy phase ends.
    player.set_physics_process(false)
    _spawn_enemies()
    set_process(true)
    _show_buy_menu()
    if is_instance_valid(bomb_status_label):
        bomb_status_label.text = "ROUND %02d / FIRST TO 8  |  CT %d : %d T" % [round_number,round_wins_ct,round_wins_t]
    update_hud()

func _explode_bomb(pos):
    if not is_instance_valid(world_root):
        return
    var blast = Node3D.new()
    blast.name = "BombExplosion"
    blast.position = pos + Vector3(0,0.3,0)
    world_root.add_child(blast)
    var fire = MeshInstance3D.new()
    var fire_mesh = SphereMesh.new()
    fire_mesh.radius = 0.7
    fire_mesh.height = 1.4
    fire.mesh = fire_mesh
    fire.material_override = _mat(Color(1.0,0.34,0.06,0.92),0.2,0.0,Color(1.0,0.18,0.015))
    blast.add_child(fire)
    var shockwave = MeshInstance3D.new()
    var ring = TorusMesh.new()
    ring.inner_radius = 0.65
    ring.outer_radius = 0.9
    shockwave.mesh = ring
    shockwave.position.y = -0.15
    shockwave.material_override = _mat(Color(1.0,0.62,0.16,0.85),0.3,0.0,Color(1.0,0.24,0.04))
    blast.add_child(shockwave)
    var flash = OmniLight3D.new()
    flash.light_color = Color(1.0,0.34,0.08)
    flash.light_energy = 9.0
    flash.omni_range = 28.0
    blast.add_child(flash)
    var tween = create_tween()
    tween.set_parallel(true)
    tween.tween_property(fire,"scale",Vector3(10,8,10),0.65)
    tween.tween_property(shockwave,"scale",Vector3(13,1,13),0.8)
    tween.tween_property(flash,"light_energy",0.0,0.75)
    tween.chain().tween_callback(blast.queue_free)

func _spawn_bomb_device(pos):
    if is_instance_valid(bomb_device):
        bomb_device.queue_free()
    bomb_device = Node3D.new()
    bomb_device.name = "PlantedBombDevice"
    bomb_device.position = pos + Vector3(0,0.22,0)
    world_root.add_child(bomb_device)
    var body = MeshInstance3D.new()
    var body_mesh = BoxMesh.new()
    body_mesh.size = Vector3(0.42,0.22,0.30)
    body.mesh = body_mesh
    body.material_override = _mat(Color(0.055,0.065,0.065),0.38,0.72)
    bomb_device.add_child(body)
    for side in [-1.0,1.0]:
        var rail = MeshInstance3D.new()
        var rail_mesh = BoxMesh.new()
        rail_mesh.size = Vector3(0.025,0.25,0.34)
        rail.mesh = rail_mesh
        rail.position.x = side * 0.20
        rail.material_override = _mat(Color(0.26,0.29,0.29),0.7,0.65)
        bomb_device.add_child(rail)
    var keypad = MeshInstance3D.new()
    var keypad_mesh = BoxMesh.new()
    keypad_mesh.size = Vector3(0.14,0.025,0.12)
    keypad.mesh = keypad_mesh
    keypad.position = Vector3(0,0.125,0.035)
    keypad.material_override = _mat(Color(0.12,0.15,0.15),0.3,0.2)
    bomb_device.add_child(keypad)
    for row in range(3):
        for col in range(3):
            var key = MeshInstance3D.new()
            var key_mesh = BoxMesh.new()
            key_mesh.size = Vector3(0.025,0.012,0.02)
            key.mesh = key_mesh
            key.position = Vector3(-0.04 + float(col)*0.04,0.145,0.005 + float(row)*0.035)
            key.material_override = _mat(Color(0.48,0.54,0.50),0.35,0.1)
            bomb_device.add_child(key)
    var display = MeshInstance3D.new()
    var display_mesh = BoxMesh.new()
    display_mesh.size = Vector3(0.19,0.09,0.018)
    display.mesh = display_mesh
    display.position = Vector3(0,0.07,-0.16)
    display.material_override = _mat(Color(0.7,0.12,0.06),0.3,0.1,Color(1.0,0.08,0.02))
    bomb_device.add_child(display)
    bomb_light = OmniLight3D.new()
    bomb_light.position = Vector3(0,0.25,0)
    bomb_light.light_color = Color(1.0,0.08,0.025)
    bomb_light.light_energy = 1.8
    bomb_light.omni_range = 4.5
    bomb_device.add_child(bomb_light)

func _update_bomb_mode(delta):
    if selected_mode != 1 or bomb_result or not combat_active:
        return
    # Elimination before the plant ends the round immediately. Never let the
    # delayed AI-plant timer run after the final attacker has been eliminated.
    if enemies_left <= 0 and not bomb_planted:
        _finish_bomb_round(player_side == "T")
        return
    bomb_phase_timer += delta
    if not bomb_planted and player_side == "CT" and enemies_left > 0 and bomb_phase_timer >= 28.0:
        bomb_planted = true
        bomb_position = bomb_site_b
        bomb_timer = 40.0
        _spawn_bomb_device(bomb_position)
    if bomb_planted:
        bomb_timer = maxf(0.0,bomb_timer-delta)
        if is_instance_valid(bomb_light):
            bomb_light.light_energy = 0.7 + absf(sin(bomb_phase_timer * 5.0)) * 2.8
        if bomb_timer <= 0.0:
            _explode_bomb(bomb_position)
            _finish_bomb_round(true)
            return
        if player_side == "CT" and is_instance_valid(player) and player.global_position.distance_to(bomb_position) <= 4.0 and (Input.is_key_pressed(KEY_E) or player.interact_pressed):
            bomb_hold_progress += delta
            if bomb_hold_progress >= 4.0:
                if is_instance_valid(bomb_device):
                    bomb_device.queue_free()
                _finish_bomb_round(false)
                return
        elif player_side == "T" and is_instance_valid(player) and player.global_position.distance_to(bomb_position) <= 4.0 and (Input.is_key_pressed(KEY_E) or player.interact_pressed):
            bomb_hold_progress += delta
        else:
            bomb_hold_progress = 0.0
    elif player_side == "T" and is_instance_valid(player):
        var near_a = player.global_position.distance_to(bomb_site_a) <= 4.0
        var near_b = player.global_position.distance_to(bomb_site_b) <= 4.0
        if (near_a or near_b) and (Input.is_key_pressed(KEY_E) or player.interact_pressed):
            bomb_hold_progress += delta
            if bomb_hold_progress >= 3.0:
                bomb_planted = true
                bomb_position = bomb_site_a if near_a else bomb_site_b
                bomb_timer = 40.0
                _spawn_bomb_device(bomb_position)
                bomb_hold_progress = 0.0
        else:
            bomb_hold_progress = 0.0
    if is_instance_valid(bomb_status_label):
        if bomb_planted:
            if player_side == "CT" and bomb_hold_progress > 0.0:
                bomb_status_label.text = "BOMB %04.1f s  /  DEFUSING %0.1f/4.0" % [bomb_timer,bomb_hold_progress]
            elif player_side == "CT":
                bomb_status_label.text = "BOMB %04.1f s  /  HOLD E TO DEFUSE" % bomb_timer
            else:
                bomb_status_label.text = "BOMB %04.1f s  /  DEFEND SITE" % bomb_timer
        elif player_side == "T":
            bomb_status_label.text = "HOLD E AT SITE A/B TO PLANT  (%0.1f/3.0)" % bomb_hold_progress
        else:
            bomb_status_label.text = "DEFEND SITES  /  AI PLANT IN %0.1f s" % maxf(0.0,28.0-bomb_phase_timer)

func enemy_down(headshot = false):
    enemies_left = maxi(0, enemies_left - 1)
    credits += 100
    profile_stats.kills = int(profile_stats.get("kills",0)) + 1
    session_kills += 1
    if headshot:
        profile_stats.headshots = int(profile_stats.get("headshots",0)) + 1
        session_headshots += 1
    _save()
    if is_instance_valid(status_label):
        status_label.text = "%s  /  OPERATION 0%d   /   HOSTILES %02d" % [player_side, selected_map + 1, enemies_left]
    if selected_mode == 0 and combat_active:
        get_tree().create_timer(1.8).timeout.connect(_respawn_tdm_enemy)
    elif enemies_left <= 0 and selected_mode == 1:
        # A planted bomb remains the objective: CT must complete the defuse even
        # after eliminating every attacker. Elimination only ends an unplanted round.
        if not (player_side == "CT" and bomb_planted):
            _finish_bomb_round(player_side == "T")

func _respawn_tdm_enemy():
    if not combat_active or selected_mode != 0:
        return
    _spawn_one_enemy()

func _spawn_one_enemy():
    if not is_instance_valid(world_root) or not is_instance_valid(player):
        return
    var spots = [Vector3(-23,1,-12),Vector3(23,1,-12),Vector3(-17,1,-18),Vector3(17,1,-18),Vector3(0,1,-18),Vector3(-7,1,-5),Vector3(8,1,-8),Vector3(0,1,2)]
    var spawn_pos: Vector3 = spots[randi() % spots.size()]
    if player_side == "T":
        spawn_pos.z = -spawn_pos.z
    if spawn_pos.distance_to(player.global_position) < 12.0:
        spawn_pos.z = -spawn_pos.z
    var enemy = CharacterBody3D.new()
    enemy.set_script(EnemyScript)
    enemy.position = spawn_pos
    enemy.add_to_group("hostile_units")
    enemy.enemy_variant = randi() % 3
    enemy.set_meta("callsign",BOT_NICKS[randi() % BOT_NICKS.size()])
    enemy.set_meta("team","T" if player_side == "CT" else "CT")
    world_root.add_child(enemy)
    enemy.setup(player,self)
    enemies_left += 1

func _stop_combat_entities():
    combat_active = false
    set_process(false)
    for hostile in get_tree().get_nodes_in_group("hostile_units"):
        if is_instance_valid(hostile) and hostile.has_method("stop_combat"):
            hostile.stop_combat()
    for transient in get_tree().get_nodes_in_group("combat_transients"):
        if is_instance_valid(transient):
            transient.free()
    for projectile in get_tree().get_nodes_in_group("combat_projectiles"):
        if is_instance_valid(projectile):
            projectile.free()
    for hostile in get_tree().get_nodes_in_group("hostile_units"):
        if is_instance_valid(hostile):
            hostile.set_process(false)
            hostile.set_physics_process(false)

func _unhandled_input(event):
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
        if combat_active or buy_active:
            if is_instance_valid(pause_layer):
                _resume_game()
            else:
                _open_pause_menu()
            get_viewport().set_input_as_handled()

func _open_pause_menu():
    if is_instance_valid(pause_layer):
        return
    pause_layer = CanvasLayer.new()
    pause_layer.layer = 90
    pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(pause_layer)
    var shade = ColorRect.new()
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shade.color = Color(0.005,0.012,0.02,0.52)
    pause_layer.add_child(shade)
    var panel = Panel.new()
    panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    panel.position = Vector2(-235,-190)
    panel.size = Vector2(470,380)
    panel.add_theme_stylebox_override("panel",_panel_style(Color(0.012,0.027,0.038,0.99),Color(0.86,0.35,0.17,1)))
    shade.add_child(panel)
    var title = Label.new()
    title.text = "МЕНЮ ИГРЫ"
    title.position = Vector2(28,28)
    title.size = Vector2(414,42)
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size",22)
    title.add_theme_color_override("font_color",Color(0.97,0.72,0.39))
    panel.add_child(title)
    var sub = Label.new()
    sub.text = "МАТЧ ПРОДОЛЖАЕТСЯ  /  ВЫБЕРИ ДЕЙСТВИЕ"
    sub.position = Vector2(30,82)
    sub.size = Vector2(410,28)
    sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    sub.add_theme_font_size_override("font_size",13)
    sub.add_theme_color_override("font_color",Color(0.69,0.82,0.86))
    panel.add_child(sub)
    var resume = Button.new()
    resume.text = "ПРОДОЛЖИТЬ ИГРУ"
    resume.position = Vector2(55,145)
    resume.size = Vector2(360,62)
    resume.add_theme_font_size_override("font_size",19)
    resume.pressed.connect(_resume_game)
    panel.add_child(resume)
    var exit = Button.new()
    exit.text = "ВЫЙТИ В ГЛАВНОЕ МЕНЮ"
    exit.position = Vector2(55,225)
    exit.size = Vector2(360,58)
    exit.add_theme_font_size_override("font_size",17)
    exit.pressed.connect(_leave_match_to_menu)
    panel.add_child(exit)
    var hint = Label.new()
    hint.text = "ESC  /  ВЕРНУТЬСЯ В МАТЧ"
    hint.position = Vector2(30,320)
    hint.size = Vector2(410,22)
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint.add_theme_font_size_override("font_size",11)
    hint.add_theme_color_override("font_color",Color(0.53,0.67,0.72))
    panel.add_child(hint)

func _resume_game():
    if is_instance_valid(pause_layer):
        pause_layer.queue_free()
    pause_layer = null
    get_tree().paused = false
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _leave_match_to_menu():
    get_tree().paused = false
    if is_instance_valid(pause_layer):
        pause_layer.queue_free()
    pause_layer = null
    _return_to_menu()

func _show_complete_button():
    var complete = Button.new()
    complete.text = "ОПЕРАЦИЯ ЗАВЕРШЕНА  /  В МЕНЮ"
    complete.position = Vector2(440, 620)
    complete.size = Vector2(400, 62)
    complete.add_theme_font_size_override("font_size", 18)
    complete.pressed.connect(_return_to_menu)
    hud.add_child(complete)

func show_hit_feedback(headshot, killed):
    if not combat_active:
        return
    if not is_instance_valid(hitmarker):
        return
    hitmarker.text = "HEADSHOT!" if headshot else "×"
    if killed and headshot:
        hitmarker.text = "HEADSHOT  /  ELIMINATED"
    hitmarker.add_theme_color_override("font_color", Color(1.0,0.28,0.12) if headshot else Color(0.8,0.95,1.0))
    hitmarker.add_theme_font_size_override("font_size", 23 if headshot else 28)
    hitmarker.visible = true
    hitmarker_timer = 0.8 if headshot else 0.22

func _process(delta):
    if combat_active and selected_mode == 0:
        tdm_time_remaining = maxf(0.0,tdm_time_remaining-delta)
        if is_instance_valid(status_label):
            status_label.text = "TEAM DEATHMATCH  |  %02d:%02d  |  KILLS %d  DEATHS %d" % [int(tdm_time_remaining / 60.0),int(tdm_time_remaining) % 60,session_kills,session_deaths]
        if tdm_time_remaining <= 0.0:
            _finish_tdm_match()
    if buy_active:
        buy_timer = maxf(0.0,buy_timer-delta)
        _update_buy_timer_label()
        if buy_timer <= 0.0:
            _begin_combat_round()
    _update_bomb_mode(delta)
    if hitmarker_timer > 0.0:
        hitmarker_timer -= delta
        if hitmarker_timer <= 0.0 and is_instance_valid(hitmarker):
            hitmarker.visible = false

func _finish_tdm_match():
    if not combat_active:
        return
    combat_active = false
    _stop_combat_entities()
    if session_kills > bot_kills:
        profile_stats.wins = int(profile_stats.get("wins",0)) + 1
    _save()
    if is_instance_valid(status_label):
        status_label.text = "TEAM DEATHMATCH OVER  |  KILLS %d  DEATHS %d" % [session_kills,session_deaths]
    _show_complete_button()

func toggle_scoreboard(show_scoreboard):
    if is_instance_valid(scoreboard_panel):
        scoreboard_panel.visible = show_scoreboard
        if show_scoreboard and is_instance_valid(scoreboard_label):
            if selected_mode == 1:
                scoreboard_label.text = "PROJECT ZERO  /  BOMB MATCH\nROUND %02d  |  FIRST TO 8\nCT  %d  :  %d  T\n\nPLAYER                 KILLS       DEATHS\nYOU                         %02d             %02d\nOPPOSING BOT TEAM          %02d             %02d" % [round_number,round_wins_ct,round_wins_t,session_kills,session_deaths,bot_kills,session_kills]
            else:
                scoreboard_label.text = "PROJECT ZERO  /  SCOREBOARD\n\nPLAYER                 KILLS       DEATHS\nYOU                         %02d             %02d\nOPPOSING BOT TEAM          %02d             %02d\n\nTIME LEFT  %02d:%02d" % [session_kills,session_deaths,bot_kills,session_kills,int(tdm_time_remaining / 60.0),int(tdm_time_remaining) % 60]

func _build_hud():
    hud = CanvasLayer.new()
    add_child(hud)
    var pause_button = Button.new()
    pause_button.text = "Ⅱ"
    pause_button.position = Vector2(get_viewport().get_visible_rect().size.x - 78,18)
    pause_button.size = Vector2(58,54)
    pause_button.add_theme_font_size_override("font_size",24)
    pause_button.add_theme_color_override("font_color",Color(0.98,0.78,0.45))
    pause_button.pressed.connect(_open_pause_menu)
    hud.add_child(pause_button)
    var panel = Panel.new()
    panel.position = Vector2(20,18)
    panel.size = Vector2(340,105)
    panel.add_theme_stylebox_override("panel", _panel_style(Color(0.015,0.025,0.035,0.86), Color(0.24,0.35,0.4,0.9)))
    hud.add_child(panel)
    status_label = Label.new()
    status_label.text = "%s  /  OPERATION 0%d   /   HOSTILES %02d" % [player_side, selected_map + 1, enemies_left]
    status_label.position = Vector2(36,28)
    status_label.add_theme_font_size_override("font_size", 16)
    status_label.add_theme_color_override("font_color", Color(0.75,0.9,0.95))
    hud.add_child(status_label)
    health_bar = ProgressBar.new()
    health_bar.position = Vector2(36,59)
    health_bar.size = Vector2(205,16)
    health_bar.max_value = 100
    health_bar.value = 100
    health_bar.show_percentage = false
    health_bar.add_theme_stylebox_override("background", _panel_style(Color(0.13,0.16,0.18),Color(0.13,0.16,0.18)))
    health_bar.add_theme_stylebox_override("fill", _panel_style(Color(0.2,0.78,0.47),Color(0.2,0.78,0.47)))
    hud.add_child(health_bar)
    health_text = Label.new()
    health_text.text = "100 HP"
    health_text.position = Vector2(250,55)
    health_text.add_theme_font_size_override("font_size", 15)
    health_text.add_theme_color_override("font_color", Color(0.45,0.95,0.68))
    hud.add_child(health_text)
    ammo_label = Label.new()
    ammo_label.position = Vector2(20, get_viewport().get_visible_rect().size.y - 56)
    ammo_label.size = Vector2(440,42)
    ammo_label.add_theme_font_size_override("font_size", 20)
    ammo_label.add_theme_color_override("font_color", Color(1,0.78,0.38))
    hud.add_child(ammo_label)
    kill_feed_label = Label.new()
    kill_feed_label.position = Vector2(get_viewport().get_visible_rect().size.x - 350,24)
    kill_feed_label.size = Vector2(330,150)
    kill_feed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    kill_feed_label.add_theme_font_size_override("font_size",15)
    kill_feed_label.add_theme_color_override("font_color",Color(0.92,0.95,0.96))
    hud.add_child(kill_feed_label)
    scoreboard_panel = Panel.new()
    scoreboard_panel.position = Vector2(365,175)
    scoreboard_panel.size = Vector2(550,360)
    scoreboard_panel.visible = false
    scoreboard_panel.add_theme_stylebox_override("panel",_panel_style(Color(0.012,0.025,0.035,0.96),Color(0.76,0.39,0.18,0.95)))
    hud.add_child(scoreboard_panel)
    scoreboard_label = Label.new()
    scoreboard_label.position = Vector2(28,24)
    scoreboard_label.size = Vector2(490,300)
    scoreboard_label.add_theme_font_size_override("font_size",20)
    scoreboard_label.add_theme_color_override("font_color",Color(0.9,0.94,0.96))
    scoreboard_panel.add_child(scoreboard_label)
    if selected_mode == 1:
        bomb_status_label = Label.new()
        bomb_status_label.position = Vector2(400,28)
        bomb_status_label.size = Vector2(480,34)
        bomb_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        bomb_status_label.add_theme_font_size_override("font_size",16)
        bomb_status_label.add_theme_color_override("font_color",Color(1.0,0.72,0.28))
        hud.add_child(bomb_status_label)
        bomb_status_label.text = "ROUND %02d / FIRST TO 8  |  CT %d : %d T" % [round_number,round_wins_ct,round_wins_t]
    var cross = Label.new()
    cross.text = "+"
    cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    cross.position += Vector2(-7,-17)
    cross.add_theme_font_size_override("font_size", 28)
    cross.add_theme_color_override("font_color", Color(0.82,0.95,1,0.9))
    hud.add_child(cross)
    hitmarker = Label.new()
    hitmarker.text = "×"
    hitmarker.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    hitmarker.position += Vector2(-105,-58)
    hitmarker.size = Vector2(210,40)
    hitmarker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hitmarker.visible = false
    hitmarker.add_theme_color_override("font_color", Color(1.0,0.3,0.15))
    hud.add_child(hitmarker)
    update_hud()

func _panel_style(bg, border):
    var style = StyleBoxFlat.new()
    style.bg_color = bg
    style.border_color = border
    style.set_border_width_all(1)
    style.set_corner_radius_all(7)
    style.content_margin_left = 8
    style.content_margin_right = 8
    return style

func update_hud():
    if is_instance_valid(player):
        if is_instance_valid(ammo_label):
            ammo_label.text = "%s     %02d / %03d" % [player.weapon_name, player.ammo, player.reserve]
        if is_instance_valid(health_bar):
            health_bar.value = player.health
            var fill_color = Color(0.2,0.78,0.47) if player.health > 55 else (Color(0.95,0.62,0.18) if player.health > 25 else Color(0.92,0.2,0.16))
            health_bar.add_theme_stylebox_override("fill", _panel_style(fill_color,fill_color))
        if is_instance_valid(health_text):
            health_text.text = "%03d HP" % player.health
            health_text.add_theme_color_override("font_color", Color(0.45,0.95,0.68) if player.health > 25 else Color(1,0.28,0.18))

func _return_to_menu():
    get_tree().paused = false
    if is_instance_valid(pause_layer):
        pause_layer.queue_free()
    pause_layer = null
    _stop_combat_entities()
    buy_active = false
    if is_instance_valid(buy_layer):
        buy_layer.queue_free()
    buy_layer = null
    if is_instance_valid(player):
        player.queue_free()
    if is_instance_valid(world_root):
        world_root.queue_free()
    if is_instance_valid(hud):
        hud.queue_free()
    scoreboard_panel = null
    scoreboard_label = null
    player = null
    world_root = null
    hud = null
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    menu_layer.visible = true
    _show_main_menu()
