extends Node3D

var shooter
var damage = 20
var head_multiplier = 2.4
var velocity = Vector3.ZERO
var age = 0.0
var max_lifetime = 1.25
var gravity = 9.81
var bullet_radius = 0.018

func setup(owner_node, base_damage, head_mult, start_position, initial_velocity):
    shooter = owner_node
    add_to_group("combat_projectiles")
    damage = base_damage
    head_multiplier = head_mult
    global_position = start_position
    velocity = initial_velocity
    _build_visual()

func _build_visual():
    var mesh_instance = MeshInstance3D.new()
    var mesh = SphereMesh.new()
    mesh.radius = bullet_radius
    mesh.height = bullet_radius * 2.0
    mesh_instance.mesh = mesh
    var material = StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.albedo_color = Color(1.0,0.72,0.28,0.82)
    material.emission_enabled = true
    material.emission = Color(1.0,0.36,0.08)
    material.emission_energy_multiplier = 2.0
    mesh_instance.material_override = material
    add_child(mesh_instance)

func _physics_process(delta):
    age += delta
    if age >= max_lifetime or not is_instance_valid(shooter) or not is_instance_valid(shooter.world) or not shooter.world.combat_active or shooter.world.enemies_left <= 0:
        queue_free()
        return
    var old_position = global_position
    velocity.y -= gravity * delta
    var next_position = old_position + velocity * delta
    var query = PhysicsRayQueryParameters3D.create(old_position,next_position)
    query.exclude = [shooter.get_rid()]
    query.collision_mask = 3
    query.collide_with_areas = true
    var hit = get_world_3d().direct_space_state.intersect_ray(query)
    if not hit.is_empty():
        if not is_instance_valid(shooter) or not is_instance_valid(shooter.world) or not shooter.world.combat_active or shooter.world.enemies_left <= 0:
            queue_free()
            return
        _impact(hit)
        return
    global_position = next_position
    if velocity.length_squared() > 0.001:
        look_at(global_position + velocity.normalized(),Vector3.UP)

func _impact(hit):
    if not is_instance_valid(shooter) or not is_instance_valid(shooter.world) or not shooter.world.combat_active or shooter.world.enemies_left <= 0:
        queue_free()
        return
    var collider = hit.collider
    var enemy = collider.get_parent() if collider is Area3D else collider
    var is_headshot = collider is Area3D and collider.has_meta("head_hitbox")
    if is_instance_valid(enemy) and enemy.has_method("take_damage"):
        var final_damage = damage
        if is_headshot:
            final_damage = int(round(float(damage) * head_multiplier))
        var killed = enemy.take_damage(final_damage,is_headshot)
        if is_instance_valid(shooter.world):
            shooter.world.show_hit_feedback(is_headshot,killed)
    queue_free()
