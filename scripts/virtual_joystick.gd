extends Control

var finger_id := -1
var value := Vector2.ZERO
var knob := Vector2.ZERO

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_STOP
    queue_redraw()

func get_value() -> Vector2:
    return value

func _gui_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed and finger_id == -1:
            finger_id = event.index
            _update_value(event.position)
        elif not event.pressed and event.index == finger_id:
            finger_id = -1
            value = Vector2.ZERO
            knob = size * 0.5
            queue_redraw()
    elif event is InputEventScreenDrag and event.index == finger_id:
        _update_value(event.position)

func _update_value(local_pos: Vector2) -> void:
    var center := size * 0.5
    var delta := local_pos - center
    var radius := minf(size.x, size.y) * 0.36
    knob = center + delta.limit_length(radius)
    value = Vector2(delta.x / radius, delta.y / radius).limit_length(1.0)
    queue_redraw()

func _draw() -> void:
    var center := size * 0.5
    draw_circle(center, minf(size.x, size.y) * 0.46, Color(0.02, 0.04, 0.06, 0.38))
    draw_arc(center, minf(size.x, size.y) * 0.46, 0, TAU, 48, Color(0.65, 0.78, 0.88, 0.55), 2.0)
    var knob_pos := knob if knob != Vector2.ZERO else center
    draw_circle(knob_pos, minf(size.x, size.y) * 0.22, Color(0.65, 0.78, 0.88, 0.55))
