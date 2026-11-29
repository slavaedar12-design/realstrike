extends CharacterBody3D

signal bot_killed(reward: int)
signal stats_changed

const WEAPONS := {
    "Pistol": {"damage": 26, "delay": 0.26, "mag": 15, "reserve": 60, "reload": 1.15, "spread": 0.012, "reward": 100, "price": 0, "range": 85.0},
    "SMG": {"damage": 19, "delay": 0.075, "mag": 32, "reserve": 128, "reload": 1.55, "spread": 0.026, "reward": 150, "price": 650, "range": 95.0},
    "Rifle": {"damage": 36, "delay": 0.105, "mag": 30, "reserve": 90, "reload": 1.65, "spread": 0.014, "reward": 220, "price": 1200, "range": 140.0},
    "Sniper": {"damage": 105, "delay": 1.05, "mag": 5, "reserve": 25, "reload": 2.15, "spread": 0.001, "reward": 320, "price": 2200, "range": 240.0}
}
const SPEED := 6.0
const JUMP_VELOCITY := 5.0
var health := 100.0
var armor := 0.0
var money := 800
var weapon_name := "Rifle"
var ammo := 30
var reserve_ammo := 90
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var look_sensitivity := 0.0022
var pitch := 0.0
var fire_cooldown := 0.0
var reload_time := 0.0
var camera: Camera3D
var weapon_root: Node3D
var mobile_joystick: Control
var mobile_look_touch := -1
var is_reloading := false
var kills := 0

func _ready() -> void:
    add_to_group("player")
    var capsule := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.36
    shape.height = 1.78
    capsule.shape = shape
    add_child(capsule)
    camera = Camera3D.new()
    camera.position = Vector3(0, 0.62, 0)
    camera.current = true
    camera.fov = 82
    add_child(camera)
    weapon_root = Node3D.new()
    weapon_root.position = Vector3(0.30, -0.27, -0.52)
    camera.add_child(weapon_root)
    _build_weapon_model()

func _part(parent: Node3D, size: Vector3, pos: Vector3, color: Color, metallic := 0.45, roughness := 0.38) -> MeshInstance3D:
    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    mesh_instance.position = pos
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.metallic = metallic
    material.roughness = roughness
    mesh_instance.material_override = material
    parent.add_child(mesh_instance)
    return mesh_instance

func _cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color) -> void:
    var item := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    item.mesh = mesh
    item.position = pos
    item.rotation.x = PI * 0.5
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.metallic = 0.82
    mat.roughness = 0.24
    item.material_override = mat
    parent.add_child(item)

func _build_weapon_model() -> void:
    for child in weapon_root.get_children():
        child.queue_free()
    _part(weapon_root, Vector3(0.15, 0.16, 0.32), Vector3(-0.18, -0.22, 0.08), Color(0.17, 0.19, 0.18))
    _part(weapon_root, Vector3(0.15, 0.16, 0.32), Vector3(0.18, -0.22, 0.08), Color(0.17, 0.19, 0.18))
    _part(weapon_root, Vector3(0.17, 0.12, 0.16), Vector3(-0.18, -0.20, -0.08), Color(0.07, 0.08, 0.075))
    _part(weapon_root, Vector3(0.17, 0.12, 0.16), Vector3(0.18, -0.20, -0.08), Color(0.07, 0.08, 0.075))
    var steel := Color(0.075, 0.09, 0.105)
    var polymer := Color(0.12, 0.14, 0.13)
    var grip := Color(0.055, 0.065, 0.06)
    var bronze := Color(0.32, 0.29, 0.22)
    var barrel_length := 0.52
    var receiver_size := Vector3(0.18, 0.17, 0.48)
    if weapon_name == "Pistol":
        barrel_length = 0.24
        receiver_size = Vector3(0.16, 0.13, 0.30)
        _part(weapon_root, receiver_size, Vector3(0, 0, 0), steel)
        _part(weapon_root, Vector3(0.13, 0.18, 0.13), Vector3(0, -0.13, 0.045), grip)
        _part(weapon_root, Vector3(0.035, 0.025, 0.09), Vector3(0, -0.075, -0.03), bronze)
    elif weapon_name == "SMG":
        barrel_length = 0.40
        _part(weapon_root, receiver_size, Vector3(0, 0, 0.03), polymer)
        _part(weapon_root, Vector3(0.13, 0.18, 0.15), Vector3(0, -0.14, 0.08), grip)
        _part(weapon_root, Vector3(0.12, 0.25, 0.13), Vector3(0, -0.20, -0.12), steel)
        _part(weapon_root, Vector3(0.12, 0.08, 0.26), Vector3(0, 0.10, 0.29), polymer)
    elif weapon_name == "Sniper":
        barrel_length = 0.90
        _part(weapon_root, Vector3(0.19, 0.18, 0.65), Vector3(0, 0, 0.05), polymer)
        _part(weapon_root, Vector3(0.13, 0.14, 0.32), Vector3(0, -0.13, 0.12), grip)
        _part(weapon_root, Vector3(0.10, 0.11, 0.28), Vector3(0, 0.15, 0.02), steel)
        _part(weapon_root, Vector3(0.10, 0.10, 0.42), Vector3(0, 0.19, -0.04), steel)
        _cylinder(weapon_root, 0.055, 0.32, Vector3(0, 0.29, 0.0), steel)
    else:
        _part(weapon_root, receiver_size, Vector3(0, 0, 0), polymer)
        _part(weapon_root, Vector3(0.13, 0.18, 0.18), Vector3(0, -0.14, 0.12), grip)
        _part(weapon_root, Vector3(0.12, 0.25, 0.22), Vector3(0, -0.08, 0.32), polymer)
        _part(weapon_root, Vector3(0.11, 0.11, 0.24), Vector3(0, 0.13, -0.25), steel)
        _part(weapon_root, Vector3(0.07, 0.07, 0.18), Vector3(0, 0.15, -0.22), bronze)
    _cylinder(weapon_root, 0.038, barrel_length, Vector3(0, 0.015, -0.32 - barrel_length * 0.5), steel)
    _part(weapon_root, Vector3(0.075, 0.045, 0.07), Vector3(0, 0.13, -0.22), steel)
    _part(weapon_root, Vector3(0.045, 0.035, 0.045), Vector3(0, 0.17, -0.22), bronze)
    _part(weapon_root, Vector3(0.035, 0.06, 0.16), Vector3(0, -0.18, 0.02), grip)
    if weapon_name != "Pistol":
        _part(weapon_root, Vector3(0.025, 0.025, 0.42), Vector3(0, 0.11, 0.02), steel)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        _look(event.relative)
    elif event is InputEventScreenTouch:
        if event.pressed and event.position.x > get_viewport().get_visible_rect().size.x * 0.40:
            mobile_look_touch = event.index
        elif not event.pressed and event.index == mobile_look_touch:
            mobile_look_touch = -1
    elif event is InputEventScreenDrag and event.index == mobile_look_touch:
        _look(event.relative * 1.15)
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    if event is InputEventKey and event.pressed:
        match event.keycode:
            KEY_ESCAPE: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
            KEY_1: equip_weapon("Pistol")
            KEY_2: equip_weapon("SMG")
            KEY_3: equip_weapon("Rifle")
            KEY_4: equip_weapon("Sniper")

func _look(relative: Vector2) -> void:
    rotate_y(-relative.x * look_sensitivity)
    pitch = clampf(pitch - relative.y * look_sensitivity, -1.35, 1.35)
    camera.rotation.x = pitch

func _physics_process(delta: float) -> void:
    fire_cooldown = maxf(0.0, fire_cooldown - delta)
    if reload_time > 0.0:
        reload_time -= delta
        if reload_time <= 0.0:
            var needed: int = int(WEAPONS[weapon_name].mag) - ammo
            var loaded: int = mini(needed, reserve_ammo)
            ammo += loaded
            reserve_ammo -= loaded
            is_reloading = false
            stats_changed.emit()
    if not is_on_floor():
        velocity.y -= gravity * delta
    elif Input.is_action_just_pressed("jump"):
        velocity.y = JUMP_VELOCITY
    var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    if is_instance_valid(mobile_joystick):
        var mobile_dir: Vector2 = mobile_joystick.get_value()
        if mobile_dir.length() > 0.12:
            input_dir = mobile_dir
    var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
    if direction.length() > 0.01:
        velocity.x = direction.x * SPEED
        velocity.z = direction.z * SPEED
    else:
        velocity.x = move_toward(velocity.x, 0, SPEED * 5 * delta)
        velocity.z = move_toward(velocity.z, 0, SPEED * 5 * delta)
    move_and_slide()
    if Input.is_action_pressed("fire") and fire_cooldown <= 0.0 and reload_time <= 0.0:
        _shoot()
    if Input.is_action_just_pressed("reload"):
        _reload()
    if Input.is_action_just_pressed("weapon_next"):
        var order := ["Pistol", "SMG", "Rifle", "Sniper"]
        equip_weapon(order[(order.find(weapon_name) + 1) % order.size()])

func _shoot() -> void:
    if ammo <= 0:
        _reload()
        return
    var data: Dictionary = WEAPONS[weapon_name]
    ammo -= 1
    fire_cooldown = float(data.delay)
    weapon_root.position.z = -0.43
    weapon_root.rotation.x = -0.035
    var tween := create_tween()
    tween.set_parallel(true)
    tween.tween_property(weapon_root, "position:z", -0.52, 0.10)
    tween.tween_property(weapon_root, "rotation:x", 0.0, 0.12)
    var spread := float(data.spread)
    var from := camera.global_position
    var aim := -camera.global_transform.basis.z
    aim = (aim + camera.global_transform.basis.x * randf_range(-spread, spread) + camera.global_transform.basis.y * randf_range(-spread, spread)).normalized()
    var query := PhysicsRayQueryParameters3D.create(from, from + aim * float(data.range))
    query.exclude = [self]
    var result := get_world_3d().direct_space_state.intersect_ray(query)
    if not result.is_empty() and result.collider and result.collider.has_method("take_damage"):
        result.collider.take_damage(int(data.damage))
    stats_changed.emit()

func _reload() -> void:
    var data: Dictionary = WEAPONS[weapon_name]
    if ammo < int(data.mag) and reserve_ammo > 0 and reload_time <= 0.0:
        reload_time = float(data.reload)
        is_reloading = true
        stats_changed.emit()

func equip_weapon(next_weapon: String) -> void:
    if not WEAPONS.has(next_weapon):
        return
    if weapon_name == next_weapon:
        return
    weapon_name = next_weapon
    ammo = int(WEAPONS[weapon_name].mag)
    reserve_ammo = int(WEAPONS[weapon_name].reserve)
    reload_time = 0.0
    is_reloading = false
    _build_weapon_model()
    stats_changed.emit()

func buy_weapon(next_weapon: String) -> bool:
    if not WEAPONS.has(next_weapon):
        return false
    if next_weapon == weapon_name:
        return false
    var price := int(WEAPONS[next_weapon].price)
    if money < price:
        return false
    money -= price
    equip_weapon(next_weapon)
    stats_changed.emit()
    return true

func buy_ammo() -> bool:
    if money < 150:
        return false
    money -= 150
    reserve_ammo += int(WEAPONS[weapon_name].mag) * 2
    stats_changed.emit()
    return true

func buy_armor() -> bool:
    if money < 650 or armor >= 100:
        return false
    money -= 650
    armor = 100.0
    stats_changed.emit()
    return true

func take_damage(amount: float) -> void:
    var remaining := amount
    if armor > 0.0:
        var absorbed: float = minf(armor, amount * 0.65)
        armor -= absorbed
        remaining -= absorbed
    health = maxf(0.0, health - remaining)
    stats_changed.emit()
    if health <= 0.0:
        health = 100.0
        armor = 0.0
        global_position = Vector3(0, 1.1, 8)
        stats_changed.emit()

func notify_bot_killed() -> void:
    var reward: int = int(WEAPONS[weapon_name].reward)
    money += reward
    kills += 1
    bot_killed.emit(reward)
    stats_changed.emit()
