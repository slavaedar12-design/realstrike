extends Node3D

const PLAYER = preload("res://scenes/player.tscn")
const BOT = preload("res://scenes/bot.tscn")
const JOYSTICK_SCRIPT = preload("res://scripts/virtual_joystick.gd")
var player: CharacterBody3D
var hud: CanvasLayer
var stats_label: Label
var shop_panel: PanelContainer
var kills := 0
var wave := 1
var bots_alive := 0
var shop_open := false

func _ready() -> void:
    randomize()
    _build_environment()
    player = PLAYER.instantiate()
    player.position = Vector3(0, 1.1, 8)
    add_child(player)
    player.bot_killed.connect(_on_bot_killed)
    player.stats_changed.connect(_refresh_hud)
    _build_hud()
    _spawn_wave()
    if not OS.has_feature("mobile"):
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _mat(color: Color, roughness := 0.8, metallic := 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    m.metallic = metallic
    return m

func _build_environment() -> void:
    var world_env := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.58, 0.64, 0.72)
    env.ambient_light_energy = 0.72
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    world_env.environment = env
    add_child(world_env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -25, 0)
    sun.light_energy = 1.35
    sun.shadow_enabled = true
    add_child(sun)
    _make_box("Asphalt arena", Vector3(0, -0.55, 0), Vector3(52, 1, 52), Color(0.15, 0.17, 0.18))
    _make_box("Road surface", Vector3(0, -0.035, 0), Vector3(11, 0.08, 48), Color(0.105, 0.12, 0.13))
    _make_box("West sidewalk", Vector3(-7.3, 0.02, 0), Vector3(3.2, 0.18, 48), Color(0.36, 0.36, 0.33))
    _make_box("East sidewalk", Vector3(7.3, 0.02, 0), Vector3(3.2, 0.18, 48), Color(0.36, 0.36, 0.33))
    for z in range(-20, 22, 5):
        _make_box("Road center dash", Vector3(0, 0.015, z), Vector3(0.16, 0.025, 2.2), Color(0.82, 0.76, 0.55))
    for z in range(-20, 22, 4):
        _make_box("Road edge marking", Vector3(-5.1, 0.015, z), Vector3(0.10, 0.025, 1.8), Color(0.82, 0.82, 0.76))
        _make_box("Road edge marking", Vector3(5.1, 0.015, z), Vector3(0.10, 0.025, 1.8), Color(0.82, 0.82, 0.76))
    _make_box("North perimeter", Vector3(0, 2.0, -25), Vector3(52, 4, 1), Color(0.25, 0.29, 0.31))
    _make_box("South perimeter", Vector3(0, 2.0, 25), Vector3(52, 4, 1), Color(0.25, 0.29, 0.31))
    _make_box("West perimeter", Vector3(-25, 2.0, 0), Vector3(1, 4, 52), Color(0.25, 0.29, 0.31))
    _make_box("East perimeter", Vector3(25, 2.0, 0), Vector3(1, 4, 52), Color(0.25, 0.29, 0.31))
    _make_building(Vector3(-16, 0, -14), Vector3(10, 7, 13), Color(0.31, 0.34, 0.34))
    _make_building(Vector3(16, 0, -14), Vector3(10, 7, 13), Color(0.39, 0.35, 0.29))
    _make_building(Vector3(-16, 0, 14), Vector3(10, 6, 12), Color(0.34, 0.36, 0.35))
    _make_building(Vector3(16, 0, 14), Vector3(10, 6, 12), Color(0.29, 0.33, 0.36))
    _make_container(Vector3(-7.8, 0, -4), Color(0.10, 0.26, 0.34))
    _make_container(Vector3(7.8, 0, 5), Color(0.42, 0.23, 0.12))
    _make_box("Concrete barricade", Vector3(0, 0.65, -10), Vector3(7, 1.3, 1.5), Color(0.43, 0.45, 0.43))
    _make_box("Concrete barricade side", Vector3(-11, 0.55, 7), Vector3(3, 1.1, 1.2), Color(0.43, 0.45, 0.43))
    _make_box("Concrete barricade side", Vector3(11, 0.55, -7), Vector3(3, 1.1, 1.2), Color(0.43, 0.45, 0.43))
    for pos in [Vector3(-11, 0, -18), Vector3(11, 0, -18), Vector3(-11, 0, 18), Vector3(11, 0, 18)]:
        _make_lamp(pos)
    for pos in [Vector3(-13, 0, -6), Vector3(13, 0, 8), Vector3(-13, 0, 11), Vector3(13, 0, -10), Vector3(-3, 0, 18), Vector3(3, 0, -19)]:
        _make_grass_patch(pos)
    for pos in [Vector3(-19, 0, -4), Vector3(19, 0, 5), Vector3(-19, 0, 19), Vector3(19, 0, -20)]:
        _make_tree(pos)
    for pos in [Vector3(-3, 0, -5), Vector3(3, 0, 7), Vector3(-14, 0, 5), Vector3(14, 0, -5)]:
        _make_barrel(pos)

func _make_box(label: String, pos: Vector3, box_size: Vector3, color: Color, roughness := 0.82, metallic := 0.0) -> void:
    var body := StaticBody3D.new()
    body.name = label
    body.position = pos
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = box_size
    mesh.mesh = box
    mesh.material_override = _mat(color, roughness, metallic)
    body.add_child(mesh)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = box_size
    collision.shape = shape
    body.add_child(collision)
    add_child(body)

func _make_building(pos: Vector3, dimensions: Vector3, color: Color) -> void:
    _make_box("Building shell", pos + Vector3(0, dimensions.y * 0.5, 0), dimensions, color)
    var floors := int(dimensions.y / 2.1)
    for floor_index in range(floors):
        var y := 1.35 + floor_index * 2.0
        for x_side in [-1, 1]:
            var window_color := Color(0.07, 0.12, 0.15)
            _make_box("Dark window", pos + Vector3(x_side * (dimensions.x * 0.5 + 0.012), y, -dimensions.z * 0.22), Vector3(0.04, 0.95, 1.45), window_color, 0.24, 0.3)
            _make_box("Dark window", pos + Vector3(x_side * (dimensions.x * 0.5 + 0.012), y, dimensions.z * 0.22), Vector3(0.04, 0.95, 1.45), window_color, 0.24, 0.3)
    _make_box("Building roof rim", pos + Vector3(0, dimensions.y + 0.12, 0), Vector3(dimensions.x + 0.35, 0.24, dimensions.z + 0.35), color.darkened(0.22))

func _make_container(pos: Vector3, color: Color) -> void:
    _make_box("Shipping container", pos + Vector3(0, 1.15, 0), Vector3(4.5, 2.3, 3.2), color, 0.72, 0.28)
    for i in range(10):
        var z := -1.42 + i * 0.315
        _make_box("Container corrugation", pos + Vector3(2.27, 1.15, z), Vector3(0.08, 2.12, 0.055), color.lightened(0.12), 0.68, 0.25)
    _make_box("Container top rail", pos + Vector3(0, 2.34, 0), Vector3(4.65, 0.12, 3.32), color.darkened(0.18))

func _make_lamp(pos: Vector3) -> void:
    _make_box("Lamp post", pos + Vector3(0, 3.0, 0), Vector3(0.13, 6.0, 0.13), Color(0.07, 0.08, 0.09), 0.3, 0.75)
    _make_box("Lamp arm", pos + Vector3(0.55, 5.8, 0), Vector3(1.2, 0.10, 0.12), Color(0.07, 0.08, 0.09), 0.3, 0.75)
    _make_box("Lamp head", pos + Vector3(1.05, 5.72, 0), Vector3(0.65, 0.16, 0.35), Color(0.82, 0.78, 0.58), 0.2, 0.1)

func _make_grass_patch(pos: Vector3) -> void:
    _make_box("Grass island", pos + Vector3(0, 0.035, 0), Vector3(3.1, 0.08, 2.1), Color(0.18, 0.25, 0.15))
    var grass_mat := _mat(Color(0.27, 0.36, 0.19), 1.0)
    for i in range(26):
        var blade := MeshInstance3D.new()
        var mesh := BoxMesh.new()
        mesh.size = Vector3(0.045, randf_range(0.15, 0.42), 0.045)
        blade.mesh = mesh
        blade.position = pos + Vector3(randf_range(-1.35, 1.35), 0.12, randf_range(-0.85, 0.85))
        blade.rotation.z = randf_range(-0.25, 0.25)
        blade.material_override = grass_mat
        add_child(blade)

func _make_tree(pos: Vector3) -> void:
    _make_box("Tree trunk", pos + Vector3(0, 1.1, 0), Vector3(0.45, 2.2, 0.45), Color(0.22, 0.15, 0.10))
    for offset in [Vector3(0, 2.6, 0), Vector3(0.35, 2.35, 0.15), Vector3(-0.3, 2.4, -0.1)]:
        var crown := MeshInstance3D.new()
        var sphere := SphereMesh.new()
        sphere.radius = 1.0
        sphere.height = 1.8
        crown.mesh = sphere
        crown.position = pos + offset
        crown.scale = Vector3(1.1, 0.85, 1.1)
        crown.material_override = _mat(Color(0.13, 0.25, 0.14), 1.0)
        add_child(crown)

func _make_barrel(pos: Vector3) -> void:
    var body := StaticBody3D.new()
    body.position = pos + Vector3(0, 0.55, 0)
    var mesh := MeshInstance3D.new()
    var cylinder := CylinderMesh.new()
    cylinder.top_radius = 0.42
    cylinder.bottom_radius = 0.42
    cylinder.height = 1.1
    mesh.mesh = cylinder
    mesh.material_override = _mat(Color(0.37, 0.22, 0.12), 0.72, 0.35)
    body.add_child(mesh)
    var collision := CollisionShape3D.new()
    var shape := CylinderShape3D.new()
    shape.radius = 0.42
    shape.height = 1.1
    collision.shape = shape
    body.add_child(collision)
    add_child(body)

func _spawn_wave() -> void:
    var count := mini(4 + wave, 10)
    var spots := [Vector3(-10, 0.1, -12), Vector3(10, 0.1, -13), Vector3(0, 0.1, -18), Vector3(12, 0.1, 10), Vector3(-13, 0.1, -2), Vector3(14, 0.1, 0), Vector3(-3, 0.1, -17), Vector3(5, 0.1, -18), Vector3(-17, 0.1, 3), Vector3(17, 0.1, -3)]
    bots_alive = count
    for i in range(count):
        var bot = BOT.instantiate()
        bot.position = spots[i]
        bot.target = player
        bot.max_health = 100.0 + float(wave - 1) * 15.0
        bot.health = bot.max_health
        bot.speed = 2.55 + float(wave - 1) * 0.08
        bot.died.connect(_on_bot_died)
        add_child(bot)

func _build_hud() -> void:
    hud = CanvasLayer.new()
    add_child(hud)
    var panel := ColorRect.new()
    panel.position = Vector2(18, 16)
    panel.size = Vector2(390, 118)
    panel.color = Color(0.012, 0.022, 0.034, 0.82)
    hud.add_child(panel)
    stats_label = Label.new()
    stats_label.position = Vector2(32, 23)
    stats_label.add_theme_font_size_override("font_size", 19)
    stats_label.add_theme_color_override("font_color", Color(0.88, 0.93, 0.96))
    hud.add_child(stats_label)
    var crosshair := Label.new()
    crosshair.anchor_left = 0.5
    crosshair.anchor_top = 0.5
    crosshair.anchor_right = 0.5
    crosshair.anchor_bottom = 0.5
    crosshair.offset_left = -12
    crosshair.offset_top = -20
    crosshair.offset_right = 12
    crosshair.offset_bottom = 20
    crosshair.text = "+"
    crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    crosshair.add_theme_font_size_override("font_size", 28)
    crosshair.add_theme_color_override("font_color", Color(0.9, 0.95, 1.0, 0.95))
    hud.add_child(crosshair)
    var shop_button := Button.new()
    shop_button.text = "МАГАЗИН  [B]"
    shop_button.position = Vector2(18, 146)
    shop_button.size = Vector2(170, 44)
    shop_button.pressed.connect(_toggle_shop)
    hud.add_child(shop_button)
    var hint := Label.new()
    hint.anchor_left = 1
    hint.anchor_right = 1
    hint.offset_left = -520
    hint.offset_top = 18
    hint.offset_right = -18
    hint.offset_bottom = 48
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    hint.text = "WASD движение  •  мышь обзор  •  ЛКМ огонь  •  R перезарядка"
    hint.add_theme_font_size_override("font_size", 14)
    hud.add_child(hint)
    _refresh_hud()
    _build_shop()
    if OS.has_feature("mobile"):
        _add_mobile_controls()

func _build_shop() -> void:
    shop_panel = PanelContainer.new()
    var view_size := get_viewport().get_visible_rect().size
    shop_panel.size = Vector2(minf(420.0, view_size.x - 28.0), minf(470.0, view_size.y - 36.0))
    shop_panel.position = (view_size - shop_panel.size) * 0.5
    shop_panel.visible = false
    hud.add_child(shop_panel)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 9)
    shop_panel.add_child(column)
    var title := Label.new()
    title.text = "АРСЕНАЛ / СНАРЯЖЕНИЕ"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 22)
    column.add_child(title)
    var subtitle := Label.new()
    subtitle.text = "Покупки оплачиваются игровой валютой"
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    column.add_child(subtitle)
    _shop_item(column, "Пистолет — бесплатно", "Pistol", 0)
    _shop_item(column, "Пистолет-пулемёт — $650", "SMG", 650)
    _shop_item(column, "Штурмовая винтовка — $1200", "Rifle", 1200)
    _shop_item(column, "Снайперская винтовка — $2200", "Sniper", 2200)
    var ammo_button := Button.new()
    ammo_button.text = "Патроны +2 магазина — $150"
    ammo_button.pressed.connect(_buy_ammo)
    column.add_child(ammo_button)
    var armor_button := Button.new()
    armor_button.text = "Броня 100 — $650"
    armor_button.pressed.connect(_buy_armor)
    column.add_child(armor_button)
    var close_button := Button.new()
    close_button.text = "ЗАКРЫТЬ"
    close_button.pressed.connect(_toggle_shop)
    column.add_child(close_button)

func _shop_item(parent: VBoxContainer, label_text: String, weapon: String, _price: int) -> void:
    var button := Button.new()
    button.text = label_text
    button.pressed.connect(_buy_weapon.bind(weapon))
    parent.add_child(button)

func _buy_weapon(weapon: String) -> void:
    if not player.buy_weapon(weapon):
        _show_notice("Недостаточно денег или оружие уже выбрано")
    _refresh_hud()

func _buy_ammo() -> void:
    if not player.buy_ammo():
        _show_notice("Недостаточно денег на патроны")
    _refresh_hud()

func _buy_armor() -> void:
    if not player.buy_armor():
        _show_notice("Недостаточно денег или броня уже полная")
    _refresh_hud()

func _show_notice(message: String) -> void:
    var notice := Label.new()
    notice.text = message
    notice.position = Vector2(420, 80)
    notice.add_theme_color_override("font_color", Color(1.0, 0.78, 0.35))
    hud.add_child(notice)
    var tween := create_tween()
    tween.tween_interval(1.4)
    tween.tween_callback(notice.queue_free)

func _toggle_shop() -> void:
    shop_open = not shop_open
    shop_panel.visible = shop_open
    if not OS.has_feature("mobile"):
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if shop_open else Input.MOUSE_MODE_CAPTURED

func _add_mobile_controls() -> void:
    var viewport := get_viewport().get_visible_rect().size
    var joystick := Control.new()
    joystick.set_script(JOYSTICK_SCRIPT)
    joystick.position = Vector2(25, viewport.y - 205)
    joystick.size = Vector2(176, 176)
    hud.add_child(joystick)
    player.mobile_joystick = joystick
    _add_touch_button(Vector2(viewport.x - 105, viewport.y - 110), 55, "fire")
    _add_touch_button(Vector2(viewport.x - 225, viewport.y - 92), 38, "jump")
    _add_touch_button(Vector2(viewport.x - 105, viewport.y - 235), 36, "reload")
    _add_touch_button(Vector2(viewport.x - 225, viewport.y - 220), 36, "weapon_next")
    var shop_touch := Button.new()
    shop_touch.text = "SHOP"
    shop_touch.position = Vector2(viewport.x - 115, 24)
    shop_touch.size = Vector2(95, 42)
    shop_touch.pressed.connect(_toggle_shop)
    hud.add_child(shop_touch)

func _add_touch_button(pos: Vector2, radius: float, action_name: String) -> void:
    var button := TouchScreenButton.new()
    var shape := CircleShape2D.new()
    shape.radius = radius
    button.shape = shape
    button.position = pos
    button.action = action_name
    hud.add_child(button)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and event.keycode == KEY_B:
        _toggle_shop()

func _process(_delta: float) -> void:
    _refresh_hud()

func _refresh_hud() -> void:
    if not is_instance_valid(player) or not is_instance_valid(stats_label):
        return
    var reload_text := "  |  ПЕРЕЗАРЯДКА" if player.is_reloading else ""
    stats_label.text = "REAL STRIKE  |  HP %d  БРОНЯ %d\n$ %d  |  Убийства: %d  |  Раунд: %d\n%s  |  %d / %d%s" % [int(player.health), int(player.armor), player.money, kills, wave, player.weapon_name, player.ammo, player.reserve_ammo, reload_text]

func _on_bot_killed(_reward: int) -> void:
    kills += 1
    _refresh_hud()

func _on_bot_died() -> void:
    bots_alive -= 1
    if bots_alive <= 0:
        wave += 1
        await get_tree().create_timer(2.5).timeout
        _spawn_wave()
