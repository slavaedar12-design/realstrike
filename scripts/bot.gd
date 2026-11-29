extends CharacterBody3D

signal died
var target: Node3D
var max_health := 100.0
var health := 100.0
var speed := 2.65
var attack_cooldown := 0.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var body_material: StandardMaterial3D

func _ready() -> void:
    add_to_group("enemies")
    var capsule := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.34
    shape.height = 1.72
    capsule.shape = shape
    add_child(capsule)
    body_material = StandardMaterial3D.new()
    body_material.albedo_color = Color(0.22, 0.25, 0.24)
    body_material.roughness = 0.86
    var armor_material := StandardMaterial3D.new()
    armor_material.albedo_color = Color(0.12, 0.17, 0.16)
    armor_material.roughness = 0.72
    var cloth_material := StandardMaterial3D.new()
    cloth_material.albedo_color = Color(0.36, 0.30, 0.22)
    cloth_material.roughness = 0.95
    _add_box(Vector3(0.54, 0.62, 0.30), Vector3(0, 0.12, 0), armor_material)
    _add_box(Vector3(0.20, 0.35, 0.23), Vector3(0, -0.43, 0.02), cloth_material)
    _add_box(Vector3(0.19, 0.55, 0.20), Vector3(-0.17, -0.72, 0), body_material)
    _add_box(Vector3(0.19, 0.55, 0.20), Vector3(0.17, -0.72, 0), body_material)
    _add_box(Vector3(0.16, 0.49, 0.17), Vector3(-0.39, 0.08, 0), cloth_material)
    _add_box(Vector3(0.16, 0.49, 0.17), Vector3(0.39, 0.08, 0), cloth_material)
    _add_box(Vector3(0.46, 0.19, 0.38), Vector3(0, 0.65, 0), armor_material)
    _add_sphere(Vector3(0, 0.78, 0.015), 0.18, Color(0.64, 0.50, 0.38))
    _add_box(Vector3(0.39, 0.13, 0.39), Vector3(0, 0.91, 0.02), Color(0.10, 0.16, 0.15))
    _add_box(Vector3(0.48, 0.07, 0.09), Vector3(0, 0.82, -0.16), Color(0.07, 0.10, 0.10))
    _add_box(Vector3(0.30, 0.40, 0.16), Vector3(0, 0.10, 0.21), armor_material)

func _add_box(box_size: Vector3, pos: Vector3, material: Variant) -> void:
    var surface: Material
    if material is Color:
        var generated := StandardMaterial3D.new()
        generated.albedo_color = material
        generated.roughness = 0.9
        surface = generated
    else:
        surface = material
    var part := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = box_size
    part.mesh = mesh
    part.position = pos
    part.material_override = surface
    add_child(part)

func _add_sphere(pos: Vector3, radius: float, color: Color) -> void:
    var part := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    part.mesh = mesh
    part.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.92
    part.material_override = mat
    add_child(part)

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
        if attack_cooldown <= 0.0 and target.has_method("take_damage"):
            target.take_damage(7.0 + (max_health - 100.0) * 0.025)
            attack_cooldown = 1.15
    if not is_on_floor():
        velocity.y -= gravity * delta
    move_and_slide()

func take_damage(amount: float) -> void:
    health -= amount
    if health <= 0.0:
        var player := get_tree().get_first_node_in_group("player")
        if player and player.has_method("notify_bot_killed"):
            player.notify_bot_killed()
        died.emit()
        queue_free()
