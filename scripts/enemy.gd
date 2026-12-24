extends CharacterBody3D

var target
var game
var health = 100
var speed = 1.8
var attack_cooldown = 0.0
var dead = false
var model_root
var weapon_root
var enemy_variant = 0
var head_area

func setup(player, main):
    target = player
    game = main
    var col = CollisionShape3D.new()
    var capsule = CapsuleShape3D.new()
    capsule.radius = 0.32
    capsule.height = 1.72
    col.shape = capsule
    add_child(col)
    _build_model()
    _build_head_hitbox()

func _material(color,metallic = 0.0):
    var mat = StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.78
    mat.metallic = metallic
    return mat

func _part(parent,mesh_resource,pos,scale,material):
    var mesh = MeshInstance3D.new()
    mesh.mesh = mesh_resource
    mesh.position = pos
    mesh.scale = scale
    mesh.material_override = material
    parent.add_child(mesh)
    return mesh

func _build_model():
    model_root = Node3D.new()
    add_child(model_root)
    var uniforms = [Color(0.12,0.17,0.19),Color(0.18,0.15,0.12),Color(0.10,0.14,0.12)]
    var armor_colors = [Color(0.20,0.25,0.26),Color(0.27,0.21,0.16),Color(0.15,0.22,0.18)]
    var uniform = _material(uniforms[enemy_variant])
    var armor = _material(armor_colors[enemy_variant],0.25)
    var skin = _material(Color(0.42,0.30,0.23))
    var dark = _material(Color(0.045,0.055,0.06),0.35)
    _part(model_root,BoxMesh.new(),Vector3(0,0.02,0),Vector3(0.62,0.72,0.34),armor)
    _part(model_root,SphereMesh.new(),Vector3(0,0.58,0),Vector3(0.27,0.30,0.27),skin)
    _part(model_root,BoxMesh.new(),Vector3(0,0.68,-0.09),Vector3(0.38,0.15,0.34),uniform)
    _part(model_root,BoxMesh.new(),Vector3(0,0.34,-0.19),Vector3(0.34,0.18,0.08),dark)
    for side in [-1.0,1.0]:
        var arm = _part(model_root,CapsuleMesh.new(),Vector3(side*0.36,0.04,-0.04),Vector3(0.15,0.42,0.15),uniform)
        arm.rotation.z = side * -0.20
        _part(model_root,CapsuleMesh.new(),Vector3(side*0.17,-0.52,0.02),Vector3(0.18,0.48,0.18),dark)
        _part(model_root,BoxMesh.new(),Vector3(side*0.17,-0.81,-0.04),Vector3(0.22,0.12,0.36),dark)
        _part(model_root,BoxMesh.new(),Vector3(side*0.17,-0.02,-0.23),Vector3(0.19,0.20,0.08),armor)
    weapon_root = Node3D.new()
    weapon_root.position = Vector3(0.22,-0.08,-0.35)
    model_root.add_child(weapon_root)
    _part(weapon_root,BoxMesh.new(),Vector3(0,0,0),Vector3(0.11,0.12,0.38),dark)
    _part(weapon_root,BoxMesh.new(),Vector3(0,0,-0.30),Vector3(0.055,0.055,0.48),_material(Color(0.28,0.31,0.32),0.65))
    _part(weapon_root,BoxMesh.new(),Vector3(0,-0.12,0.08),Vector3(0.08,0.20,0.12),uniform)
    _part(weapon_root,BoxMesh.new(),Vector3(0,0.12,-0.06),Vector3(0.07,0.04,0.20),dark)

func _build_head_hitbox():
    head_area = Area3D.new()
    head_area.name = "HeadHitbox"
    head_area.set_meta("head_hitbox",true)
    head_area.collision_layer = 2
    head_area.collision_mask = 0
    head_area.position = Vector3(0,0.62,-0.20)
    var shape = CollisionShape3D.new()
    var sphere = SphereShape3D.new()
    sphere.radius = 0.22
    shape.shape = sphere
    head_area.add_child(shape)
    add_child(head_area)

func _physics_process(delta):
    if dead or not is_instance_valid(target):
        return
    attack_cooldown = maxf(0.0,attack_cooldown-delta)
    var to_player = target.global_position - global_position
    var distance = to_player.length()
    var flat_direction = Vector3(to_player.x,0,to_player.z)
    if distance > 10.0:
        var direction = flat_direction.normalized()
        velocity.x = direction.x * speed
        velocity.z = direction.z * speed
        look_at(Vector3(target.global_position.x,global_position.y,target.global_position.z),Vector3.UP)
    else:
        velocity.x = move_toward(velocity.x,0.0,speed*2.0)
        velocity.z = move_toward(velocity.z,0.0,speed*2.0)
        look_at(Vector3(target.global_position.x,global_position.y,target.global_position.z),Vector3.UP)
        if attack_cooldown <= 0.0:
            _fire_at_player()
            attack_cooldown = randf_range(1.0,1.6)
    if not is_on_floor():
        velocity.y -= 20.0 * delta
    else:
        velocity.y = -0.1
    move_and_slide()

func _fire_at_player():
    if not is_instance_valid(target):
        return
    var origin = global_position + Vector3(0,0.45,0) + (-global_transform.basis.z * 0.55)
    var destination = target.global_position + Vector3(0,0.4,0)
    var direction = (destination-origin).normalized()
    var spread = randf_range(-0.035,0.035)
    direction += global_transform.basis.x * spread
    var query = PhysicsRayQueryParameters3D.create(origin,origin+direction.normalized()*24.0)
    query.exclude = [self]
    query.collision_mask = 1
    var hit = get_world_3d().direct_space_state.intersect_ray(query)
    _draw_tracer(origin,origin+direction.normalized()*minf(24.0,origin.distance_to(destination)))
    if not hit.is_empty() and hit.collider == target:
        target.take_enemy_damage(7)

func _draw_tracer(start_pos,end_pos):
    var mesh = ImmediateMesh.new()
    var material = StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.albedo_color = Color(1.0,0.35,0.12,0.85)
    material.emission_enabled = true
    material.emission = Color(1.0,0.18,0.06)
    mesh.surface_begin(Mesh.PRIMITIVE_LINES,material)
    mesh.surface_add_vertex(start_pos)
    mesh.surface_add_vertex(end_pos)
    mesh.surface_end()
    var tracer = MeshInstance3D.new()
    tracer.mesh = mesh
    game.world_root.add_child(tracer)
    get_tree().create_timer(0.07).timeout.connect(tracer.queue_free)

func take_damage(amount,is_headshot = false):
    if dead:
        return false
    health -= amount
    if health <= 0:
        dead = true
        if is_instance_valid(game):
            game.enemy_down(is_headshot)
        queue_free()
        return true
    return false
