extends Control

@export var weapon_kind = "rifle"

func _draw():
    var c = Color(0.72,0.79,0.82)
    var dark = Color(0.16,0.21,0.24)
    var metal = Color(0.43,0.50,0.53)
    var accent = Color(0.86,0.34,0.18)
    var y = size.y * 0.5
    var x = size.x * 0.5
    draw_rect(Rect2(5,5,size.x-10,size.y-10),Color(0.035,0.055,0.07,0.95),true)
    match weapon_kind:
        "pistol":
            draw_rect(Rect2(x-30,y-7,44,13),dark,true)
            draw_rect(Rect2(x+10,y-4,25,7),metal,true)
            draw_rect(Rect2(x-19,y+5,10,19),accent,true)
        "revolver":
            draw_rect(Rect2(x-28,y-7,40,13),dark,true)
            draw_circle(Vector2(x-2,y),10,metal)
            draw_rect(Rect2(x+10,y-3,26,6),metal,true)
            draw_rect(Rect2(x-17,y+5,10,18),accent,true)
        "shotgun":
            draw_rect(Rect2(x-37,y-6,73,9),metal,true)
            draw_rect(Rect2(x-17,y+1,36,10),dark,true)
            draw_rect(Rect2(x-34,y+10,23,7),accent,true)
        "dmr","sniper":
            draw_rect(Rect2(x-40,y-5,78,8),metal,true)
            draw_rect(Rect2(x-8,y-13,28,8),dark,true)
            draw_rect(Rect2(x-1,y-17,12,4),accent,true)
            draw_rect(Rect2(x-24,y+3,11,18),dark,true)
        "lmg":
            draw_rect(Rect2(x-42,y-7,83,12),dark,true)
            draw_rect(Rect2(x-12,y+4,18,22),accent,true)
            draw_rect(Rect2(x+35,y-3,13,5),metal,true)
        "smg":
            draw_rect(Rect2(x-34,y-7,63,12),dark,true)
            draw_rect(Rect2(x+23,y-4,20,6),metal,true)
            draw_rect(Rect2(x-14,y+4,11,18),accent,true)
        _:
            draw_rect(Rect2(x-38,y-7,75,13),dark,true)
            draw_rect(Rect2(x+29,y-4,17,6),metal,true)
            draw_rect(Rect2(x-15,y+5,12,20),accent,true)
            draw_rect(Rect2(x-5,y-14,26,5),metal,true)
    draw_rect(Rect2(5,5,size.x-10,size.y-10),Color(0.25,0.36,0.42,0.65),false,1.0)
