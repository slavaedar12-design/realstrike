extends CharacterBody3D

signal died
var target: Node3D
var max_health := 100.0
var health := 100.0
var speed := 2.4
var attack_cooldown := 0.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready() -> void:
    var capsule := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.38
    shape.height = 1.7
    capsule.shape = shape
    add_child(capsule)
    var body_mesh := MeshInstance3D.new()
    var mesh := CapsuleMesh.new()
    mesh.radius = 0.38
    mesh.height = 1.7
    body_mesh.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.68, 0.16, 0.12)
    mat.roughness = 0.75
    body_mesh.material_override = mat
    add_child(body_mesh)
    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.22
    head_mesh.height = 0.44
    head.mesh = head_mesh
    head.position.y = 0.92
    head.material_override = mat
    add_child(head)

func _physics_process(delta: float) -> void:
    attack_cooldown = maxf(0.0, attack_cooldown - delta)
    if not is_instance_valid(target):
        return
    var to_target: Vector3 = target.global_position - global_position
    var distance := to_target.length()
    if distance > 7.0:
        var dir := to_target
        dir.y = 0
        dir = dir.normalized()
        velocity.x = dir.x * speed
        velocity.z = dir.z * speed
        if dir.length() > 0.1:
            look_at(global_position + dir, Vector3.UP)
    else:
        velocity.x = move_toward(velocity.x, 0, speed * 2)
        velocity.z = move_toward(velocity.z, 0, speed * 2)
        if attack_cooldown <= 0 and target.has_method("take_damage"):
            target.take_damage(7.0 + (max_health - 100.0) * 0.025)
            attack_cooldown = 1.15
    if not is_on_floor():
        velocity.y -= gravity * delta
    move_and_slide()

func take_damage(amount: float) -> void:
    health -= amount
    if health <= 0:
        var player := get_tree().get_first_node_in_group("player")
        if player and player.has_method("notify_bot_killed"):
            player.notify_bot_killed()
        died.emit()
        queue_free()
