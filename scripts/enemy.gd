extends CharacterBody3D

var target
var health = 100
var speed = 2.0
var attack_cooldown = 0.0
var dead = false
var model_root

func setup(player):
    target = player
    var col = CollisionShape3D.new()
    var capsule = CapsuleShape3D.new()
    capsule.radius = 0.36
    capsule.height = 1.8
    col.shape = capsule
    add_child(col)
    _build_human_model()

func _material(color):
    var mat = StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.82
    return mat

func _part(parent, mesh_resource, pos, scale, material):
    var mesh = MeshInstance3D.new()
    mesh.mesh = mesh_resource
    mesh.position = pos
    mesh.scale = scale
    mesh.material_override = material
    parent.add_child(mesh)
    return mesh

func _build_human_model():
    model_root = Node3D.new()
    add_child(model_root)
    var uniform = _material(Color(0.12,0.16,0.18))
    var vest = _material(Color(0.20,0.23,0.22))
    var skin = _material(Color(0.48,0.34,0.26))
    var dark = _material(Color(0.055,0.065,0.07))
    _part(model_root, BoxMesh.new(), Vector3(0,0.05,0), Vector3(0.62,0.72,0.34), vest)
    _part(model_root, SphereMesh.new(), Vector3(0,0.58,0), Vector3(0.29,0.31,0.29), skin)
    _part(model_root, BoxMesh.new(), Vector3(0,0.32,-0.19), Vector3(0.36,0.20,0.08), dark)
    for side in [-1.0,1.0]:
        var arm = _part(model_root, CapsuleMesh.new(), Vector3(side*0.39,0.03,-0.01), Vector3(0.16,0.48,0.16), uniform)
        arm.rotation.z = side * -0.16
        var leg = _part(model_root, CapsuleMesh.new(), Vector3(side*0.17,-0.55,0.02), Vector3(0.19,0.48,0.19), dark)
        leg.rotation.z = side * 0.04
        _part(model_root, BoxMesh.new(), Vector3(side*0.17,-0.83,-0.04), Vector3(0.22,0.12,0.38), dark)
    _part(model_root, BoxMesh.new(), Vector3(0.25,-0.02,-0.30), Vector3(0.12,0.12,0.58), dark)
    var eye_light = OmniLight3D.new()
    eye_light.position = Vector3(0,0.62,-0.22)
    eye_light.light_color = Color(1,0.12,0.06)
    eye_light.light_energy = 0.25
    eye_light.omni_range = 1.2
    model_root.add_child(eye_light)

func _physics_process(delta):
    if dead or not is_instance_valid(target):
        return
    attack_cooldown = max(0.0, attack_cooldown - delta)
    var to_player = target.global_position - global_position
    var distance = to_player.length()
    if distance < 20.0:
        var flat_direction = Vector3(to_player.x, 0, to_player.z)
        if distance > 2.0:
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
        var parent = get_parent().get_parent()
        if is_instance_valid(parent) and parent.has_method("enemy_down"):
            parent.enemy_down()
        queue_free()
