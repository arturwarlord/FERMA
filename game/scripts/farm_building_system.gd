extends Node3D
class_name FarmBuildingSystem

const MAP_WIDTH := 144.8
const MAP_DEPTH := 108.6
const GRID_STEP := 2.0
const UI_SAFE_BOTTOM := 154.0
const SAVE_PATH := "user://farm_buildings.json"

@onready var farm_camera: Camera3D = get_node("../CameraRig/Camera3D")
@onready var camera_rig: FarmCamera = get_node("../CameraRig")

var selected_type := ""
var preview: Node3D
var preview_valid := false
var preview_position := Vector3.ZERO
var preview_rotation := 0.0
var placed_buildings: Array[Dictionary] = []
var status_label: Label
var build_panel: PanelContainer
var catalog_row: HBoxContainer
var action_row: HBoxContainer
var confirm_button: Button
var rotate_button: Button
var cancel_button: Button

func _ready() -> void:
    _create_interface()
    _load_buildings()

func _input(event: InputEvent) -> void:
    if selected_type.is_empty():
        return
    if event is InputEventScreenTouch and event.pressed:
        _update_preview_from_screen(event.position)
    elif event is InputEventScreenDrag:
        _update_preview_from_screen(event.position)
    elif event is InputEventMouseMotion:
        _update_preview_from_screen(event.position)
    elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        _update_preview_from_screen(event.position)

func _create_interface() -> void:
    var layer := CanvasLayer.new()
    layer.name = "BuildingUI"
    add_child(layer)

    build_panel = PanelContainer.new()
    build_panel.name = "BuildPanel"
    build_panel.anchor_left = 0.03
    build_panel.anchor_right = 0.97
    build_panel.anchor_top = 1.0
    build_panel.anchor_bottom = 1.0
    build_panel.offset_top = -142
    build_panel.offset_bottom = -12
    layer.add_child(build_panel)

    var vertical := VBoxContainer.new()
    vertical.add_theme_constant_override("separation", 6)
    build_panel.add_child(vertical)

    status_label = Label.new()
    status_label.text = "Ваша ферма · Уровень 1"
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    vertical.add_child(status_label)

    catalog_row = HBoxContainer.new()
    catalog_row.alignment = BoxContainer.ALIGNMENT_CENTER
    catalog_row.add_theme_constant_override("separation", 6)
    vertical.add_child(catalog_row)

    _add_catalog_button("Сарай", "barn")
    _add_catalog_button("Дом", "house")
    _add_catalog_button("Грядка", "garden")

    action_row = HBoxContainer.new()
    action_row.alignment = BoxContainer.ALIGNMENT_CENTER
    action_row.add_theme_constant_override("separation", 8)
    vertical.add_child(action_row)

    confirm_button = Button.new()
    confirm_button.text = "Построить"
    confirm_button.custom_minimum_size = Vector2(112, 40)
    confirm_button.pressed.connect(_confirm_placement)
    action_row.add_child(confirm_button)

    rotate_button = Button.new()
    rotate_button.text = "Повернуть"
    rotate_button.custom_minimum_size = Vector2(104, 40)
    rotate_button.pressed.connect(_rotate_preview)
    action_row.add_child(rotate_button)

    cancel_button = Button.new()
    cancel_button.text = "Отмена"
    cancel_button.custom_minimum_size = Vector2(88, 40)
    cancel_button.pressed.connect(_cancel_placement)
    action_row.add_child(cancel_button)

    _show_catalog()

func _add_catalog_button(caption: String, kind: String) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(92, 42)
    button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    button.pressed.connect(_begin_placement.bind(kind))
    catalog_row.add_child(button)

func _show_catalog() -> void:
    catalog_row.visible = true
    action_row.visible = false
    status_label.text = "Ваша ферма · выберите постройку"
    camera_rig.set_build_mode(false)

func _begin_placement(kind: String) -> void:
    _clear_preview()
    selected_type = kind
    preview_rotation = 0.0
    preview = _make_building(kind, true)
    add_child(preview)
    catalog_row.visible = false
    action_row.visible = true
    status_label.text = "Переместите объект по карте"
    confirm_button.disabled = true
    camera_rig.set_build_mode(true)
    _update_preview_from_screen(get_viewport().get_mouse_position())

func _rotate_preview() -> void:
    if preview == null:
        return
    preview_rotation = wrapf(preview_rotation + PI * 0.5, 0.0, TAU)
    preview.rotation.y = preview_rotation
    _refresh_preview_validity()

func _update_preview_from_screen(screen_position: Vector2) -> void:
    if selected_type.is_empty() or preview == null:
        return
    var viewport_size := get_viewport().get_visible_rect().size
    if screen_position.y >= viewport_size.y - UI_SAFE_BOTTOM:
        return
    var origin := farm_camera.project_ray_origin(screen_position)
    var direction := farm_camera.project_ray_normal(screen_position)
    if absf(direction.y) < 0.0001:
        return
    var distance := -origin.y / direction.y
    if distance < 0.0:
        return
    var point := origin + direction * distance
    preview_position = Vector3(snappedf(point.x, GRID_STEP), 0.08, snappedf(point.z, GRID_STEP))
    preview.global_position = preview_position
    _refresh_preview_validity()

func _refresh_preview_validity() -> void:
    if preview == null:
        return
    preview_valid = _is_valid_position(preview_position, selected_type, preview_rotation)
    _set_preview_tint(Color(0.25, 0.95, 0.35, 0.58) if preview_valid else Color(1.0, 0.2, 0.18, 0.58))
    confirm_button.disabled = not preview_valid
    status_label.text = "Место свободно" if preview_valid else "Здесь строить нельзя — выберите другое место"

func _building_size(kind: String, rotation: float = 0.0) -> Vector2:
    var size := Vector2(8.0, 8.0)
    match kind:
        "barn":
            size = Vector2(10.0, 8.0)
        "house":
            size = Vector2(8.0, 8.0)
        "garden":
            size = Vector2(8.0, 6.0)
    if absf(fposmod(rotation, PI) - PI * 0.5) < 0.01:
        size = Vector2(size.y, size.x)
    return size

func _is_valid_position(point: Vector3, kind: String, rotation: float = 0.0) -> bool:
    var size := _building_size(kind, rotation)
    if point.x - size.x * 0.5 < 1.0 or point.x + size.x * 0.5 > MAP_WIDTH - 1.0:
        return false
    if point.z - size.y * 0.5 < 1.0 or point.z + size.y * 0.5 > MAP_DEPTH - 1.0:
        return false
    for item in placed_buildings:
        var other_size: Vector2 = _building_size(str(item.type), float(item.get("rotation", 0.0)))
        var other: Vector3 = item.position
        if absf(point.x - other.x) < (size.x + other_size.x) * 0.5 and absf(point.z - other.z) < (size.y + other_size.y) * 0.5:
            return false
    return true

func _confirm_placement() -> void:
    if selected_type.is_empty() or not preview_valid:
        return
    var building := _make_building(selected_type, false)
    building.position = preview_position
    building.rotation.y = preview_rotation
    add_child(building)
    placed_buildings.append({
        "type": selected_type,
        "position": preview_position,
        "rotation": preview_rotation,
        "node": building
    })
    _clear_preview()
    selected_type = ""
    _save_buildings()
    _show_catalog()
    status_label.text = "Постройка размещена!"

func _cancel_placement() -> void:
    _clear_preview()
    selected_type = ""
    _show_catalog()

func _clear_preview() -> void:
    if is_instance_valid(preview):
        preview.queue_free()
    preview = null

func _make_building(kind: String, is_preview: bool) -> Node3D:
    var root := Node3D.new()
    root.name = ("Preview_" if is_preview else "Building_") + kind

    match kind:
        "barn":
            _add_box(root, Vector3(0, 2.6, 0), Vector3(8.0, 5.2, 6.0), Color(0.72, 0.19, 0.13), is_preview)
            _add_box(root, Vector3(0, 0.25, 0), Vector3(9.0, 0.5, 7.0), Color(0.42, 0.28, 0.17), is_preview)
            _add_box(root, Vector3(0, 1.5, 3.06), Vector3(2.4, 3.0, 0.16), Color(0.34, 0.16, 0.09), is_preview)
            _add_box(root, Vector3(-2.2, 5.45, 0), Vector3(4.9, 0.35, 7.2), Color(0.22, 0.24, 0.27), is_preview, 0.55)
            _add_box(root, Vector3(2.2, 5.45, 0), Vector3(4.9, 0.35, 7.2), Color(0.22, 0.24, 0.27), is_preview, -0.55)
        "house":
            _add_box(root, Vector3(0, 2.2, 0), Vector3(6.5, 4.4, 6.5), Color(0.82, 0.68, 0.48), is_preview)
            _add_box(root, Vector3(0, 4.65, 0), Vector3(7.5, 0.45, 7.5), Color(0.55, 0.22, 0.14), is_preview)
            _add_box(root, Vector3(0, 1.35, 3.3), Vector3(1.4, 2.7, 0.18), Color(0.32, 0.18, 0.1), is_preview)
        "garden":
            _add_box(root, Vector3(0, 0.35, 0), Vector3(7.5, 0.7, 5.5), Color(0.38, 0.22, 0.12), is_preview)
            for x in [-2.2, 0.0, 2.2]:
                for z in [-1.4, 1.4]:
                    _add_box(root, Vector3(x, 0.95, z), Vector3(0.65, 0.55, 0.65), Color(0.18, 0.55, 0.18), is_preview)
    return root

func _add_box(parent: Node3D, position: Vector3, size: Vector3, color: Color, is_preview: bool, rotation_z: float = 0.0) -> void:
    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    mesh_instance.position = position
    mesh_instance.rotation.z = rotation_z
    var material := StandardMaterial3D.new()
    material.roughness = 0.88
    if is_preview:
        material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        material.albedo_color = Color(0.25, 0.95, 0.35, 0.58)
    else:
        material.albedo_color = color
    mesh_instance.material_override = material
    parent.add_child(mesh_instance)

func _set_preview_tint(tint: Color) -> void:
    if preview == null:
        return
    for child in preview.get_children():
        if child is MeshInstance3D:
            var material := child.material_override as StandardMaterial3D
            if material:
                material.albedo_color = tint

func _save_buildings() -> void:
    var data: Array = []
    for item in placed_buildings:
        var p: Vector3 = item.position
        data.append({
            "type": item.type,
            "position": [p.x, p.y, p.z],
            "rotation": float(item.get("rotation", 0.0))
        })
    var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file:
        file.store_string(JSON.stringify(data))

func _load_buildings() -> void:
    if not FileAccess.file_exists(SAVE_PATH):
        return
    var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if file == null:
        return
    var parsed = JSON.parse_string(file.get_as_text())
    if not parsed is Array:
        return
    for entry in parsed:
        if not entry is Dictionary or not entry.has("type") or not entry.has("position"):
            continue
        var coords: Array = entry.position
        if coords.size() != 3:
            continue
        var kind := str(entry.type)
        if kind not in ["barn", "house", "garden"]:
            continue
        var point := Vector3(float(coords[0]), float(coords[1]), float(coords[2]))
        var rotation := float(entry.get("rotation", 0.0))
        var building := _make_building(kind, false)
        building.position = point
        building.rotation.y = rotation
        add_child(building)
        placed_buildings.append({
            "type": kind,
            "position": point,
            "rotation": rotation,
            "node": building
        })
