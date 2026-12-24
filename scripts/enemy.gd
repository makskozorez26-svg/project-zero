extends CharacterBody3D

var target
var health = 100
var speed = 2.2
var attack_cooldown = 0.0
var dead = false
var mesh_node

func setup(player):
    target = player
    var col = CollisionShape3D.new()
    var capsule = CapsuleShape3D.new()
    capsule.radius = 0.38
    capsule.height = 1.8
    col.shape = capsule
    add_child(col)
    mesh_node = MeshInstance3D.new()
    var mesh = CapsuleMesh.new()
    mesh.radius = 0.38
    mesh.height = 1.8
    mesh_node.mesh = mesh
    var mat = StandardMaterial3D.new()
    mat.albedo_color = Color(0.42,0.12,0.09)
    mat.roughness = 0.8
    mesh_node.material_override = mat
    add_child(mesh_node)
    var eye = OmniLight3D.new()
    eye.position = Vector3(0,0.45,-0.25)
    eye.light_color = Color(1,0.12,0.06)
    eye.light_energy = 0.6
    eye.omni_range = 2.5
    add_child(eye)

func _physics_process(delta):
    if dead or not is_instance_valid(target):
        return
    attack_cooldown = max(0.0, attack_cooldown - delta)
    var to_player = target.global_position - global_position
    var distance = to_player.length()
    if distance < 15.0:
        var flat_direction = Vector3(to_player.x, 0, to_player.z)
        if distance > 2.1:
            var direction = flat_direction.normalized()
            velocity.x = direction.x * speed
            velocity.z = direction.z * speed
            look_at(Vector3(target.global_position.x, global_position.y, target.global_position.z), Vector3.UP)
        else:
            velocity.x = move_toward(velocity.x, 0.0, speed)
            velocity.z = move_toward(velocity.z, 0.0, speed)
            if attack_cooldown <= 0.0:
                target.health = max(0, target.health - 8)
                attack_cooldown = 0.9
    else:
        velocity.x = 0.0
        velocity.z = 0.0
    if not is_on_floor():
        velocity.y -= 20.0 * delta
    else:
        velocity.y = -0.1
    move_and_slide()

func take_damage(amount):
    if dead:
        return
    health -= amount
    if health <= 0:
        dead = true
        var parent = get_parent()
        if is_instance_valid(parent) and parent.has_method("enemy_down"):
            parent.enemy_down()
        queue_free()
