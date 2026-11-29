extends Node3D

const PLAYER = preload("res://scenes/player.tscn")
const BOT = preload("res://scenes/bot.tscn")
const JOYSTICK_SCRIPT = preload("res://scripts/virtual_joystick.gd")
var player: CharacterBody3D
var hud: CanvasLayer
var stats_label: Label
var kills := 0
var wave := 1
var bots_alive := 0

func _ready() -> void:
    randomize()
    _build_environment()
    player = PLAYER.instantiate()
    player.position = Vector3(0, 1.1, 8)
    add_child(player)
    player.bot_killed.connect(_on_bot_killed)
    _build_hud()
    _spawn_wave()
    if not OS.has_feature("mobile"):
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_environment() -> void:
    var world_env := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.55, 0.62, 0.72)
    env.ambient_light_energy = 0.8
    world_env.environment = env
    add_child(world_env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -25, 0)
    sun.light_energy = 1.25
    sun.shadow_enabled = true
    add_child(sun)
    _make_box("Arena floor", Vector3(0, -0.5, 0), Vector3(42, 1, 42), Color(0.28, 0.31, 0.33))
    _make_box("North wall", Vector3(0, 2, -21), Vector3(42, 4, 1), Color(0.38, 0.40, 0.42))
    _make_box("South wall", Vector3(0, 2, 21), Vector3(42, 4, 1), Color(0.38, 0.40, 0.42))
    _make_box("West wall", Vector3(-21, 2, 0), Vector3(1, 4, 42), Color(0.38, 0.40, 0.42))
    _make_box("East wall", Vector3(21, 2, 0), Vector3(1, 4, 42), Color(0.38, 0.40, 0.42))
    _make_box("Blue container", Vector3(-6, 1, -3), Vector3(4, 2, 3), Color(0.12, 0.31, 0.38))
    _make_box("Orange container", Vector3(6, 1, 3), Vector3(4, 2, 3), Color(0.48, 0.25, 0.12))
    _make_box("Concrete cover", Vector3(0, 0.65, -9), Vector3(7, 1.3, 1.6), Color(0.48, 0.49, 0.46))
    _make_box("Crate A", Vector3(10, 0.8, -8), Vector3(2.2, 1.6, 2.2), Color(0.42, 0.29, 0.16))
    _make_box("Crate B", Vector3(-11, 0.8, 8), Vector3(2.2, 1.6, 2.2), Color(0.42, 0.29, 0.16))
    _make_box("Center barrier", Vector3(0, 0.55, 1), Vector3(5, 1.1, 1), Color(0.30, 0.34, 0.36))

func _make_box(label: String, pos: Vector3, box_size: Vector3, color: Color) -> void:
    var body := StaticBody3D.new()
    body.name = label
    body.position = pos
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = box_size
    mesh.mesh = box
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.82
    mesh.material_override = mat
    body.add_child(mesh)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = box_size
    collision.shape = shape
    body.add_child(collision)
    add_child(body)

func _spawn_wave() -> void:
    var count := mini(3 + wave, 8)
    var spots := [Vector3(-10, 0.1, -12), Vector3(10, 0.1, -13), Vector3(0, 0.1, -16), Vector3(12, 0.1, 10), Vector3(-13, 0.1, -2), Vector3(14, 0.1, 0), Vector3(-3, 0.1, -17), Vector3(5, 0.1, -18)]
    bots_alive = count
    for i in range(count):
        var bot = BOT.instantiate()
        bot.position = spots[i]
        bot.target = player
        bot.max_health = 100 + (wave - 1) * 15
        bot.health = bot.max_health
        bot.died.connect(_on_bot_died)
        add_child(bot)

func _build_hud() -> void:
    hud = CanvasLayer.new()
    add_child(hud)
    var panel := ColorRect.new()
    panel.position = Vector2(18, 16)
    panel.size = Vector2(360, 105)
    panel.color = Color(0.015, 0.025, 0.04, 0.78)
    hud.add_child(panel)
    stats_label = Label.new()
    stats_label.position = Vector2(32, 24)
    stats_label.add_theme_font_size_override("font_size", 20)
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
    crosshair.add_theme_color_override("font_color", Color(0.9, 0.95, 1.0, 0.9))
    hud.add_child(crosshair)
    var hint := Label.new()
    hint.anchor_left = 1
    hint.anchor_right = 1
    hint.offset_left = -490
    hint.offset_top = 18
    hint.offset_right = -18
    hint.offset_bottom = 48
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    hint.text = "WASD — движение  •  мышь — обзор  •  ЛКМ — огонь  •  R — перезарядка"
    hint.add_theme_font_size_override("font_size", 15)
    hud.add_child(hint)
    _refresh_hud()
    if OS.has_feature("mobile"):
        _add_mobile_controls()

func _add_mobile_controls() -> void:
    var joystick := Control.new()
    joystick.set_script(JOYSTICK_SCRIPT)
    joystick.position = Vector2(28, 500)
    joystick.size = Vector2(176, 176)
    hud.add_child(joystick)
    player.mobile_joystick = joystick
    _add_touch_button(Vector2(1110, 575), 56, "fire")
    _add_touch_button(Vector2(1000, 590), 36, "jump")
    _add_touch_button(Vector2(1110, 465), 34, "reload")
    _add_touch_button(Vector2(1000, 475), 34, "weapon_next")

func _add_touch_button(pos: Vector2, radius: float, action_name: String) -> void:
    var button := TouchScreenButton.new()
    var shape := CircleShape2D.new()
    shape.radius = radius
    button.shape = shape
    button.position = pos
    button.action = action_name
    hud.add_child(button)

func _process(_delta: float) -> void:
    _refresh_hud()

func _refresh_hud() -> void:
    if not is_instance_valid(player) or not is_instance_valid(stats_label):
        return
    stats_label.text = "REAL STRIKE   |   HP %d   ARMOR %d\n$ %d   |   Убийства: %d   |   Раунд: %d\n%s  |  %d / %d" % [int(player.health), int(player.armor), player.money, kills, wave, player.weapon_name, player.ammo, player.reserve_ammo]

func _on_bot_killed(_reward: int) -> void:
    kills += 1
    _refresh_hud()

func _on_bot_died() -> void:
    bots_alive -= 1
    if bots_alive <= 0:
        wave += 1
        await get_tree().create_timer(2.0).timeout
        _spawn_wave()
