extends Node3D
class_name FarmCamera

const MAP_WIDTH := 144.8
const MAP_DEPTH := 108.6
const MIN_ZOOM := 42.0

@onready var camera: Camera3D = $Camera3D
var _touches: Dictionary = {}
var _pinch_distance := 0.0
var _build_mode := false

func _ready() -> void:
    _place_camera()
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = _fit_zoom_limit()
    camera.current = true
    _look_at_map()

func set_build_mode(enabled: bool) -> void:
    _build_mode = enabled
    if enabled:
        _touches.clear()
        _pinch_distance = 0.0

func _place_camera() -> void:
    global_position = Vector3(MAP_WIDTH * 0.5, 0.0, MAP_DEPTH * 0.5)
    camera.position = Vector3(0.0, 100.0, 0.0)
    _look_at_map()

func _look_at_map() -> void:
    camera.look_at(global_position, Vector3(0.0, 0.0, -1.0))

func _unhandled_input(event: InputEvent) -> void:
    if _build_mode:
        return
    if event is InputEventScreenTouch:
        if event.pressed:
            _touches[event.index] = event.position
            if _touches.size() == 2:
                _pinch_distance = _current_pinch_distance()
        else:
            _touches.erase(event.index)
            _pinch_distance = _current_pinch_distance() if _touches.size() == 2 else 0.0
    elif event is InputEventScreenDrag:
        _handle_drag(event)
    elif event is InputEventMouseButton and event.pressed:
        if event.button_index == MOUSE_BUTTON_WHEEL_UP:
            _zoom(-4.0)
        elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            _zoom(4.0)
    elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
        _pan(event.relative)

func _handle_drag(event: InputEventScreenDrag) -> void:
    var previous := _touches.duplicate()
    _touches[event.index] = event.position
    if previous.size() < 2:
        _pan(event.relative)
        return
    var old_centroid := _centroid(previous)
    var new_centroid := _centroid(_touches)
    _pan(new_centroid - old_centroid)
    var new_distance := _current_pinch_distance()
    if _pinch_distance > 0.1 and new_distance > 0.1:
        _zoom((_pinch_distance - new_distance) * 0.12)
    _pinch_distance = new_distance

func _centroid(points: Dictionary) -> Vector2:
    var result := Vector2.ZERO
    for p in points.values():
        result += p
    return result / float(maxi(points.size(), 1))

func _current_pinch_distance() -> float:
    if _touches.size() < 2:
        return 0.0
    var points: Array = _touches.values()
    return points[0].distance_to(points[1])

func _pan(delta: Vector2) -> void:
    var viewport_height := maxf(get_viewport().get_visible_rect().size.y, 1.0)
    var units := camera.size / viewport_height
    global_position.x += delta.x * units
    global_position.z -= delta.y * units
    _clamp_position()

func _fit_zoom_limit() -> float:
    var viewport := get_viewport().get_visible_rect().size
    var aspect := maxf(viewport.x / maxf(viewport.y, 1.0), 0.1)
    return minf(MAP_DEPTH, MAP_WIDTH / aspect)

func _zoom(amount: float) -> void:
    camera.size = clampf(camera.size + amount, MIN_ZOOM, _fit_zoom_limit())
    _clamp_position()

func _clamp_position() -> void:
    var viewport := get_viewport().get_visible_rect().size
    var aspect := maxf(viewport.x / maxf(viewport.y, 1.0), 0.1)
    var half_depth := camera.size * 0.5
    var half_width := half_depth * aspect
    global_position.x = clampf(global_position.x, minf(half_width, MAP_WIDTH * 0.5), maxf(MAP_WIDTH - half_width, MAP_WIDTH * 0.5))
    global_position.z = clampf(global_position.z, minf(half_depth, MAP_DEPTH * 0.5), maxf(MAP_DEPTH - half_depth, MAP_DEPTH * 0.5))
