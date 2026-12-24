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
var model_clock = 0.0
var model_breath = 0.0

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
    var is_terrorist = str(get_meta("team","T")) == "T"
    var model_path = "res://assets/models/soldier_camouflage.glb" if is_terrorist else "res://assets/models/special_forces.glb"
    if ResourceLoader.exists(model_path):
        var model_scene = load(model_path) as PackedScene
        if model_scene != null:
            var imported_model = model_scene.instantiate() as Node3D
            if imported_model != null:
                model_root.add_child(imported_model)
                _fit_imported_model(imported_model)
                _build_imported_rifle()
                return
    var uniforms = [Color(0.10,0.15,0.17),Color(0.20,0.15,0.11),Color(0.08,0.14,0.11)] if not is_terrorist else [Color(0.24,0.20,0.14),Color(0.19,0.16,0.12),Color(0.16,0.17,0.15)]
    var armor_colors = [Color(0.23,0.29,0.31),Color(0.31,0.24,0.17),Color(0.16,0.25,0.20)] if not is_terrorist else [Color(0.31,0.27,0.19),Color(0.27,0.20,0.14),Color(0.23,0.24,0.21)]
    var uniform = _material(uniforms[enemy_variant])
    var armor = _material(armor_colors[enemy_variant],0.28)
    var dark = _material(Color(0.025,0.034,0.039),0.38)
    var fabric = _material(Color(0.12,0.15,0.16))
    var metal = _material(Color(0.34,0.39,0.41),0.72)
    var visor = _material(Color(0.035,0.13,0.17),0.78)
    var glass = _material(Color(0.025,0.12,0.16),0.88)
    var rubber = _material(Color(0.035,0.04,0.04),0.05)
    var webbing = _material(Color(0.30,0.28,0.20),0.12)
    var accent = _material(Color(0.82,0.43,0.16),0.3)
    # A single coherent operator silhouette: rounded anatomy under fitted armor.
    var torso = _part(model_root,CapsuleMesh.new(),Vector3(0,0.02,0),Vector3(0.39,0.53,0.24),uniform)
    torso.rotation.z = PI
    _part(model_root,SphereMesh.new(),Vector3(0,-0.36,0),Vector3(0.34,0.23,0.25),uniform)
    _part(model_root,CapsuleMesh.new(),Vector3(0,0.04,-0.17),Vector3(0.37,0.40,0.13),armor)
    _part(model_root,BoxMesh.new(),Vector3(0,0.05,-0.285),Vector3(0.30,0.30,0.035),fabric)
    for x in [-0.12,0.0,0.12]:
        _part(model_root,BoxMesh.new(),Vector3(x,-0.10,-0.31),Vector3(0.075,0.11,0.035),dark)
    # Neck, head, helmet and low-profile face protection.
    _part(model_root,CylinderMesh.new(),Vector3(0,0.47,0),Vector3(0.10,0.13,0.10),fabric)
    _part(model_root,SphereMesh.new(),Vector3(0,0.66,0),Vector3(0.22,0.27,0.20),dark)
    _part(model_root,SphereMesh.new(),Vector3(0,0.77,0.015),Vector3(0.25,0.20,0.23),armor)
    _part(model_root,BoxMesh.new(),Vector3(0,0.68,-0.185),Vector3(0.20,0.075,0.025),visor)
    _part(model_root,BoxMesh.new(),Vector3(0,0.52,-0.16),Vector3(0.19,0.12,0.07),dark)
    if is_terrorist:
        _part(model_root,CapsuleMesh.new(),Vector3(0,0.54,-0.205),Vector3(0.18,0.12,0.075),rubber)
    else:
        _part(model_root,BoxMesh.new(),Vector3(0,0.28,-0.305),Vector3(0.10,0.08,0.025),accent)
    _part(model_root,BoxMesh.new(),Vector3(0,0.89,0.01),Vector3(0.28,0.055,0.25),fabric)
    # Helmet rails, dual-lens night optics and padded comms headset.
    _part(model_root,BoxMesh.new(),Vector3(0,0.72,-0.205),Vector3(0.22,0.045,0.045),rubber)
    for lens_x in [-0.075,0.075]:
        _part(model_root,CylinderMesh.new(),Vector3(lens_x,0.72,-0.238),Vector3(0.038,0.038,0.018),glass)
    for side in [-1.0,1.0]:
        _part(model_root,CylinderMesh.new(),Vector3(side*0.215,0.67,0.005),Vector3(0.075,0.095,0.075),rubber)
        _part(model_root,BoxMesh.new(),Vector3(side*0.22,0.67,-0.025),Vector3(0.045,0.11,0.10),armor)
    # Shoulders and articulated arms; each segment is a capsule rather than a stack of cubes.
    for side in [-1.0,1.0]:
        var shoulder = _part(model_root,SphereMesh.new(),Vector3(side*0.34,0.22,-0.01),Vector3(0.20,0.19,0.20),armor)
        shoulder.rotation.z = side * -0.18
        var upper = _part(model_root,CapsuleMesh.new(),Vector3(side*0.40,0.00,-0.04),Vector3(0.125,0.31,0.125),uniform)
        upper.rotation.z = side * -0.16
        var forearm = _part(model_root,CapsuleMesh.new(),Vector3(side*0.42,-0.22,-0.17),Vector3(0.105,0.25,0.105),armor)
        forearm.rotation.z = side * -0.08
        _part(model_root,SphereMesh.new(),Vector3(side*0.42,-0.36,-0.19),Vector3(0.10,0.09,0.10),dark)
        # Thighs, knee pads, shins and boots.
        var thigh = _part(model_root,CapsuleMesh.new(),Vector3(side*0.16,-0.49,0.015),Vector3(0.145,0.34,0.15),uniform)
        thigh.rotation.z = side * -0.025
        _part(model_root,SphereMesh.new(),Vector3(side*0.16,-0.68,-0.105),Vector3(0.14,0.11,0.07),armor)
        _part(model_root,CapsuleMesh.new(),Vector3(side*0.16,-0.78,0.015),Vector3(0.12,0.24,0.12),fabric)
        _part(model_root,BoxMesh.new(),Vector3(side*0.16,-0.91,-0.10),Vector3(0.22,0.12,0.34),dark)
    # Belt, radio and compact chest rig add detail without breaking proportions.
    _part(model_root,BoxMesh.new(),Vector3(0,-0.31,-0.16),Vector3(0.44,0.10,0.12),dark)
    _part(model_root,BoxMesh.new(),Vector3(-0.25,-0.08,-0.12),Vector3(0.12,0.22,0.13),fabric)
    _part(model_root,BoxMesh.new(),Vector3(0.25,-0.08,-0.12),Vector3(0.12,0.22,0.13),fabric)
    _part(model_root,BoxMesh.new(),Vector3(-0.25,0.22,0.03),Vector3(0.10,0.16,0.14),dark)
    _part(model_root,BoxMesh.new(),Vector3(0.25,0.20,-0.10),Vector3(0.08,0.16,0.08),accent)
    # Chest harness, segmented magazine pouches, hydration pack and radio antenna.
    for side in [-1.0,1.0]:
        var strap = _part(model_root,CapsuleMesh.new(),Vector3(side*0.13,0.04,-0.315),Vector3(0.035,0.27,0.025),webbing)
        strap.rotation.z = side * -0.22
        _part(model_root,BoxMesh.new(),Vector3(side*0.20,-0.17,-0.34),Vector3(0.12,0.15,0.065),dark)
        _part(model_root,BoxMesh.new(),Vector3(side*0.20,-0.17,-0.378),Vector3(0.085,0.095,0.018),fabric)
        _part(model_root,BoxMesh.new(),Vector3(side*0.27,-0.38,0.02),Vector3(0.13,0.19,0.16),dark)
        _part(model_root,BoxMesh.new(),Vector3(side*0.27,-0.38,-0.07),Vector3(0.10,0.12,0.035),armor)
    _part(model_root,BoxMesh.new(),Vector3(0,0.02,0.19),Vector3(0.36,0.43,0.18),dark)
    _part(model_root,BoxMesh.new(),Vector3(0,0.02,0.285),Vector3(0.28,0.29,0.035),fabric)
    # Extra fitted field equipment breaks up the toy-like silhouette.
    for side in [-1.0,1.0]:
        var shoulder_mark = _part(model_root,BoxMesh.new(),Vector3(side*0.35,0.24,-0.155),Vector3(0.12,0.075,0.025),accent if not is_terrorist else webbing)
        shoulder_mark.rotation.z = side * -0.12
        _part(model_root,BoxMesh.new(),Vector3(side*0.16,-0.53,-0.185),Vector3(0.12,0.075,0.035),dark)
        _part(model_root,BoxMesh.new(),Vector3(side*0.16,-0.53,-0.207),Vector3(0.085,0.045,0.018),webbing)
    _part(model_root,BoxMesh.new(),Vector3(0,0.34,-0.245),Vector3(0.16,0.055,0.035),dark)
    _part(model_root,BoxMesh.new(),Vector3(0,0.36,-0.268),Vector3(0.09,0.028,0.018),accent)
    var antenna = _part(model_root,CylinderMesh.new(),Vector3(-0.25,0.34,0.06),Vector3(0.012,0.24,0.012),metal)
    antenna.rotation.z = -0.10
    # Reinforced glove cuffs, boot soles and shoulder unit markings.
    for side in [-1.0,1.0]:
        _part(model_root,BoxMesh.new(),Vector3(side*0.42,-0.34,-0.20),Vector3(0.12,0.07,0.12),rubber)
        _part(model_root,BoxMesh.new(),Vector3(side*0.16,-0.98,-0.11),Vector3(0.23,0.055,0.34),rubber)
        _part(model_root,BoxMesh.new(),Vector3(side*0.35,0.22,-0.13),Vector3(0.13,0.10,0.035),fabric)
    # Readable compact rifle held across the chest.
    weapon_root = Node3D.new()
    weapon_root.position = Vector3(0.27,-0.04,-0.34)
    model_root.add_child(weapon_root)
    _part(weapon_root,BoxMesh.new(),Vector3(0,0,0.03),Vector3(0.11,0.13,0.32),dark)
    _part(weapon_root,BoxMesh.new(),Vector3(0,0,-0.23),Vector3(0.075,0.09,0.30),metal)
    var barrel = _part(weapon_root,CylinderMesh.new(),Vector3(0,0,-0.49),Vector3(0.026,0.026,0.26),metal)
    barrel.rotation.x = PI/2.0
    _part(weapon_root,BoxMesh.new(),Vector3(0,-0.14,-0.02),Vector3(0.075,0.22,0.11),fabric)
    _part(weapon_root,BoxMesh.new(),Vector3(0,0.12,-0.12),Vector3(0.06,0.06,0.18),dark)
    _part(weapon_root,BoxMesh.new(),Vector3(0,0.105,-0.20),Vector3(0.09,0.045,0.16),metal)
    _part(weapon_root,BoxMesh.new(),Vector3(0,-0.07,-0.16),Vector3(0.045,0.18,0.055),fabric)

func _fit_imported_model(imported_model: Node3D):
    var combined_bounds = AABB()
    var found_mesh = false
    for node in imported_model.find_children("*","MeshInstance3D",true,false):
        if not node is MeshInstance3D:
            continue
        var mesh_node = node as MeshInstance3D
        if mesh_node.mesh == null:
            continue
        var relative_transform = imported_model.global_transform.affine_inverse() * mesh_node.global_transform
        var mesh_bounds = relative_transform * mesh_node.get_aabb()
        if not found_mesh:
            combined_bounds = mesh_bounds
            found_mesh = true
        else:
            combined_bounds = combined_bounds.merge(mesh_bounds)
    if found_mesh and combined_bounds.size.y > 0.01:
        var fit_scale = 1.72 / combined_bounds.size.y
        imported_model.scale = Vector3.ONE * fit_scale
        imported_model.position = Vector3(-combined_bounds.get_center().x * fit_scale,-0.86 - combined_bounds.position.y * fit_scale,-combined_bounds.get_center().z * fit_scale)

func _build_imported_rifle():
    weapon_root = Node3D.new()
    weapon_root.position = Vector3(0.24,0.16,-0.34)
    model_root.add_child(weapon_root)
    var dark = _material(Color(0.045,0.055,0.06),0.55)
    var metal = _material(Color(0.27,0.31,0.33),0.72)
    var grip = _material(Color(0.13,0.12,0.10),0.05)
    _part(weapon_root,BoxMesh.new(),Vector3(0,0,0.02),Vector3(0.10,0.12,0.30),dark)
    _part(weapon_root,BoxMesh.new(),Vector3(0,0,-0.22),Vector3(0.075,0.075,0.34),metal)
    var barrel = _part(weapon_root,CylinderMesh.new(),Vector3(0,0,-0.49),Vector3(0.022,0.022,0.28),metal)
    barrel.rotation.x = PI/2.0
    _part(weapon_root,BoxMesh.new(),Vector3(0,-0.12,0.02),Vector3(0.075,0.20,0.10),grip)
    _part(weapon_root,BoxMesh.new(),Vector3(0,0.10,-0.12),Vector3(0.06,0.05,0.18),dark)

func _build_head_hitbox():
    head_area = Area3D.new()
    head_area.name = "HeadHitbox"
    head_area.set_meta("head_hitbox",true)
    head_area.collision_layer = 2
    head_area.collision_mask = 0
    head_area.position = Vector3(0,0.62,-0.12)
    var shape = CollisionShape3D.new()
    var sphere = SphereShape3D.new()
    sphere.radius = 0.29
    shape.shape = sphere
    head_area.add_child(shape)
    add_child(head_area)

func _process(delta):
    if dead or not is_instance_valid(model_root):
        return
    model_clock += delta
    var moving = Vector2(velocity.x,velocity.z).length() > 0.25
    var target_breath = sin(model_clock * (7.5 if moving else 2.2)) * (0.012 if moving else 0.006)
    model_breath = lerpf(model_breath,target_breath,clampf(delta*7.0,0.0,1.0))
    model_root.position.y = model_breath
    model_root.rotation.z = sin(model_clock * 8.0) * 0.018 if moving else sin(model_clock * 1.4) * 0.006

func _physics_process(delta):
    if dead or not is_instance_valid(target) or not is_instance_valid(game) or not game.combat_active or game.enemies_left <= 0:
        velocity = Vector3.ZERO
        return
    attack_cooldown = maxf(0.0,attack_cooldown-delta)
    var to_player = target.global_position - global_position
    var distance = to_player.length()
    var flat_direction = Vector3(to_player.x,0,to_player.z)
    if distance <= 50.0:
        look_at(Vector3(target.global_position.x,global_position.y,target.global_position.z),Vector3.UP)
    if distance > 50.0:
        velocity.x = move_toward(velocity.x,0.0,speed*2.0)
        velocity.z = move_toward(velocity.z,0.0,speed*2.0)
    else:
        var visible = _has_line_of_sight(global_position + Vector3(0,0.55,0),target.global_position + Vector3(0,0.28,0))
        if distance > 8.5 or not visible:
            var direction = flat_direction.normalized()
            velocity.x = direction.x * speed
            velocity.z = direction.z * speed
        else:
            velocity.x = move_toward(velocity.x,0.0,speed*2.5)
            velocity.z = move_toward(velocity.z,0.0,speed*2.5)
        if distance <= 12.0 and visible and attack_cooldown <= 0.0:
            _fire_at_player()
            attack_cooldown = randf_range(1.25,1.85)
    if not is_on_floor():
        velocity.y -= 20.0 * delta
    else:
        velocity.y = -0.1
    move_and_slide()

func _has_line_of_sight(origin,destination):
    if not is_instance_valid(target):
        return false
    var query = PhysicsRayQueryParameters3D.create(origin,destination)
    query.exclude = [get_rid()]
    query.collision_mask = 1
    var hit = get_world_3d().direct_space_state.intersect_ray(query)
    return not hit.is_empty() and hit.collider == target

func _fire_at_player():
    if dead or not is_instance_valid(target) or not is_instance_valid(game) or not game.combat_active or game.enemies_left <= 0:
        return
    var origin = global_position + Vector3(0,0.55,0) + (-global_transform.basis.z * 0.55)
    var destination = target.global_position + Vector3(0,0.28,0)
    var distance = origin.distance_to(destination)
    if distance > 12.0 or not _has_line_of_sight(origin,destination):
        return
    var direction = (destination-origin).normalized()
    direction += global_transform.basis.x * randf_range(-0.025,0.025)
    direction = direction.normalized()
    var query = PhysicsRayQueryParameters3D.create(origin,origin+direction*(distance+0.2))
    query.exclude = [get_rid()]
    query.collision_mask = 1
    var hit = get_world_3d().direct_space_state.intersect_ray(query)
    if not hit.is_empty() and hit.collider == target:
        _draw_tracer(origin,hit.position)
        target.take_enemy_damage(7,str(get_meta("callsign","BOT")))


func _draw_tracer(start_pos,end_pos):
    if dead or not is_instance_valid(game) or not game.combat_active or game.enemies_left <= 0 or not is_instance_valid(game.world_root):
        return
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
    tracer.add_to_group("combat_transients")
    get_tree().create_timer(0.07).timeout.connect(tracer.queue_free)

func stop_combat():
    dead = true
    if is_instance_valid(weapon_root):
        weapon_root.visible = false
    velocity = Vector3.ZERO
    attack_cooldown = 999999.0
    set_process(false)
    set_physics_process(false)
    if is_instance_valid(weapon_root):
        weapon_root.visible = false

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
