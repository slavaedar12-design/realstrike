extends CharacterBody3D

signal bot_killed(reward: int)

const WEAPONS := {
    "Pistol": {"damage": 24, "delay": 0.28, "mag": 12, "reserve": 48, "reload": 1.25, "spread": 0.012, "reward": 120},
    "SMG": {"damage": 19, "delay": 0.075, "mag": 32, "reserve": 128, "reload": 1.7, "spread": 0.025, "reward": 180},
    "Rifle": {"damage": 34, "delay": 0.105, "mag": 30, "reserve": 90, "reload": 1.65, "spread": 0.016, "reward": 240},
    "Sniper": {"damage": 100, "delay": 1.05, "mag": 5, "reserve": 25, "reload": 2.2, "spread": 0.001, "reward": 350}
}
const SPEED := 6.2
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

func _ready() -> void:
    add_to_group("player")
    var capsule := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.38
    shape.height = 1.8
    capsule.shape = shape
    add_child(capsule)
    camera = Camera3D.new()
    camera.position = Vector3(0, 0.62, 0)
    camera.current = true
    camera.fov = 82
    add_child(camera)
    weapon_root = Node3D.new()
    weapon_root.position = Vector3(0.28, -0.25, -0.55)
    camera.add_child(weapon_root)
    _build_weapon_model()

func _build_weapon_model() -> void:
    for child in weapon_root.get_children():
        child.queue_free()
    var gun := MeshInstance3D.new()
    var gun_mesh := BoxMesh.new()
    var length := 0.62
    if weapon_name == "Pistol": length = 0.34
    elif weapon_name == "SMG": length = 0.48
    elif weapon_name == "Sniper": length = 0.95
    gun_mesh.size = Vector3(0.16, 0.18, length)
    gun.mesh = gun_mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.075, 0.085, 0.095)
    mat.metallic = 0.72
    mat.roughness = 0.28
    gun.material_override = mat
    weapon_root.add_child(gun)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        _look(event.relative)
    elif event is InputEventScreenTouch:
        if event.pressed and event.position.x > get_viewport().get_visible_rect().size.x * 0.42:
            mobile_look_touch = event.index
        elif not event.pressed and event.index == mobile_look_touch:
            mobile_look_touch = -1
    elif event is InputEventScreenDrag and event.index == mobile_look_touch:
        _look(event.relative * 1.15)
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
            Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    if event is InputEventKey and event.pressed:
        if event.keycode == KEY_ESCAPE:
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        elif event.keycode == KEY_1: equip_weapon("Pistol")
        elif event.keycode == KEY_2: equip_weapon("SMG")
        elif event.keycode == KEY_3: equip_weapon("Rifle")
        elif event.keycode == KEY_4: equip_weapon("Sniper")

func _look(relative: Vector2) -> void:
    rotate_y(-relative.x * look_sensitivity)
    pitch = clamp(pitch - relative.y * look_sensitivity, -1.35, 1.35)
    camera.rotation.x = pitch

func _physics_process(delta: float) -> void:
    fire_cooldown = maxf(0.0, fire_cooldown - delta)
    if reload_time > 0:
        reload_time -= delta
        if reload_time <= 0:
            var needed: int = int(WEAPONS[weapon_name].mag) - ammo
            var loaded: int = mini(needed, reserve_ammo)
            ammo += loaded
            reserve_ammo -= loaded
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
    if direction:
        velocity.x = direction.x * SPEED
        velocity.z = direction.z * SPEED
    else:
        velocity.x = move_toward(velocity.x, 0, SPEED * 5 * delta)
        velocity.z = move_toward(velocity.z, 0, SPEED * 5 * delta)
    move_and_slide()
    if Input.is_action_pressed("fire") and fire_cooldown <= 0 and reload_time <= 0:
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
    weapon_root.position.z = -0.46
    var tween = create_tween()
    tween.tween_property(weapon_root, "position:z", -0.55, 0.09)
    var spread := float(data.spread)
    var from := camera.global_position
    var aim := -camera.global_transform.basis.z
    aim = (aim + camera.global_transform.basis.x * randf_range(-spread, spread) + camera.global_transform.basis.y * randf_range(-spread, spread)).normalized()
    var query := PhysicsRayQueryParameters3D.create(from, from + aim * 150.0)
    query.exclude = [self]
    var result := get_world_3d().direct_space_state.intersect_ray(query)
    if result and result.collider and result.collider.has_method("take_damage"):
        result.collider.take_damage(int(data.damage))

func _reload() -> void:
    var data: Dictionary = WEAPONS[weapon_name]
    if ammo < int(data.mag) and reserve_ammo > 0 and reload_time <= 0:
        reload_time = float(data.reload)

func equip_weapon(next_weapon: String) -> void:
    if not WEAPONS.has(next_weapon) or next_weapon == weapon_name:
        return
    weapon_name = next_weapon
    ammo = int(WEAPONS[weapon_name].mag)
    reserve_ammo = int(WEAPONS[weapon_name].reserve)
    reload_time = 0
    _build_weapon_model()

func buy_weapon(next_weapon: String) -> bool:
    var prices := {"Pistol": 0, "SMG": 650, "Rifle": 1200, "Sniper": 2200}
    if not prices.has(next_weapon) or money < int(prices[next_weapon]):
        return false
    money -= int(prices[next_weapon])
    equip_weapon(next_weapon)
    return true

func take_damage(amount: float) -> void:
    var remaining := amount
    if armor > 0:
        var absorbed: float = minf(armor, amount * 0.55)
        armor -= absorbed
        remaining -= absorbed
    health = maxf(0, health - remaining)
    if health <= 0:
        health = 100
        armor = 0
        global_position = Vector3(0, 1.1, 8)

func notify_bot_killed() -> void:
    var reward: int = int(WEAPONS[weapon_name].reward)
    money += reward
    bot_killed.emit(reward)
