extends Control

@export var weapon_kind = "rifle"
@export var inspect_mode = false
var inspect_angle = 0.0

func _process(delta):
    if inspect_mode:
        inspect_angle += delta * 0.75
        queue_redraw()

func _draw():
    var w = size.x
    var h = size.y
    var cx = w * 0.5
    var cy = h * 0.54
    var dark = Color(0.055,0.075,0.085)
    var receiver = Color(0.20,0.25,0.27)
    var steel = Color(0.48,0.55,0.57)
    var highlight = Color(0.69,0.75,0.75)
    var grip = Color(0.12,0.105,0.085)
    var accent = Color(0.86,0.35,0.16)
    draw_rect(Rect2(4,4,w-8,h-8),Color(0.025,0.043,0.055,0.98),true)
    draw_rect(Rect2(4,4,w-8,h-8),Color(0.30,0.42,0.47,0.9),false,1.4)
    draw_set_transform(Vector2(cx,cy), sin(inspect_angle) * 0.055 if inspect_mode else 0.0, Vector2.ONE)
    var scale_factor = minf((w-52)/230.0,(h-42)/105.0)
    draw_set_transform(Vector2(cx,cy), sin(inspect_angle) * 0.055 if inspect_mode else 0.0, Vector2(scale_factor,scale_factor))
    # Common weapon receiver and upper rail.
    draw_rect(Rect2(-60,-9,115,19),dark,true)
    draw_rect(Rect2(-54,-7,103,13),receiver,true)
    draw_rect(Rect2(-48,-10,82,3),highlight,true)
    draw_rect(Rect2(-42,-15,74,4),steel,true)
    draw_rect(Rect2(54,-5,18,10),steel,true)
    draw_rect(Rect2(-62,-5,9,10),dark,true)
    if weapon_kind == "pistol":
        draw_rect(Rect2(-34,-8,68,16),receiver,true)
        draw_rect(Rect2(-17,5,17,34),grip,true)
        draw_rect(Rect2(-14,7,10,26),Color(0.24,0.20,0.15),true)
        draw_rect(Rect2(29,-5,34,8),steel,true)
        draw_rect(Rect2(-20,-14,23,5),dark,true)
        draw_rect(Rect2(4,-14,14,4),accent,true)
    elif weapon_kind == "revolver":
        draw_circle(Vector2(-4,0),17,steel)
        draw_circle(Vector2(-4,0),11,dark)
        for i in range(6):
            var a = float(i) * TAU / 6.0
            draw_circle(Vector2(-4,0)+Vector2(cos(a),sin(a))*7.0,2.1,highlight)
        draw_rect(Rect2(11,-5,53,9),steel,true)
        draw_rect(Rect2(-20,10,16,30),grip,true)
    elif weapon_kind == "shotgun":
        draw_rect(Rect2(-72,-8,139,8),steel,true)
        draw_rect(Rect2(-48,3,96,12),receiver,true)
        draw_rect(Rect2(-35,14,42,7),accent,true)
        draw_rect(Rect2(-12,-17,35,5),dark,true)
        draw_rect(Rect2(-68,-4,20,5),highlight,true)
        draw_rect(Rect2(-20,8,13,28),grip,true)
    elif weapon_kind == "dmr" or weapon_kind == "sniper":
        draw_rect(Rect2(-80,-5,155,8),steel,true)
        draw_rect(Rect2(-14,-18,42,12),dark,true)
        draw_rect(Rect2(-7,-23,28,6),highlight,true)
        draw_rect(Rect2(-28,7,17,34),grip,true)
        draw_rect(Rect2(-50,-13,28,6),accent,true)
        draw_rect(Rect2(63,-3,20,5),highlight,true)
    elif weapon_kind == "lmg":
        draw_rect(Rect2(-73,-10,145,20),dark,true)
        draw_rect(Rect2(-52,-6,106,12),receiver,true)
        draw_rect(Rect2(-12,10,28,37),dark,true)
        draw_rect(Rect2(-9,13,21,28),steel,true)
        draw_rect(Rect2(68,-5,18,9),steel,true)
        draw_rect(Rect2(-40,-17,72,5),highlight,true)
    elif weapon_kind == "smg":
        draw_rect(Rect2(-60,-8,121,16),receiver,true)
        draw_rect(Rect2(-11,7,14,28),dark,true)
        draw_rect(Rect2(49,-4,30,7),steel,true)
        draw_rect(Rect2(-34,-15,42,5),highlight,true)
        draw_rect(Rect2(-48,7,15,20),grip,true)
    else:
        draw_rect(Rect2(-74,-6,145,12),receiver,true)
        draw_rect(Rect2(-14,7,17,35),dark,true)
        draw_rect(Rect2(-10,10,10,27),grip,true)
        draw_rect(Rect2(-28,-17,51,5),steel,true)
        draw_rect(Rect2(61,-4,25,7),steel,true)
        draw_rect(Rect2(-47,11,18,5),accent,true)
    # Controls, sling loop and a small serial plate.
    draw_rect(Rect2(-3,19,19,3),accent,true)
    draw_rect(Rect2(29,9,17,3),highlight,true)
    draw_line(Vector2(-74,27),Vector2(56,27),Color(0.48,0.57,0.59,0.6),1.2)
    draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)
