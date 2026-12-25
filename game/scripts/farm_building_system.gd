extends Node3D
class_name FarmBuildingSystem

const MAP_WIDTH := 144.8
const MAP_DEPTH := 108.6
const GRID_STEP := 2.0
const UI_SAFE_BOTTOM := 280.0
const SAVE_PATH := "user://farm_buildings.json"

@onready var farm_camera: Camera3D = get_node("../CameraRig/Camera3D")
@onready var camera_rig: FarmCamera = get_node("../CameraRig")

var selected_type := ""
var preview: Node3D
var preview_valid := false
var preview_position := Vector3.ZERO
var placed_buildings: Array[Dictionary] = []
var status_label: Label
var build_panel: PanelContainer
var catalog_row: HBoxContainer
var action_row: HBoxContainer
var confirm_button: Button
var cancel_button: Button
var management_row: HBoxContainer
var management_label: Label
var upgrade_button: Button
var selected_building_index := -1

func _ready() -> void:
    _create_interface()
    _load_buildings()

func _input(event: InputEvent) -> void:
    if not selected_type.is_empty():
        if event is InputEventScreenTouch and event.pressed:
            _update_preview_from_screen(event.position)
        elif event is InputEventScreenDrag:
            _update_preview_from_screen(event.position)
        elif event is InputEventMouseMotion:
            _update_preview_from_screen(event.position)
        elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
            _update_preview_from_screen(event.position)
        return
    if event is InputEventScreenTouch and not event.pressed:
        _try_select_building(event.position)
    elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        _try_select_building(event.position)

func _create_interface() -> void:
    var layer := CanvasLayer.new()
    layer.name = "FarmHUD"
    add_child(layer)

    # Top game HUD: level, farm title and currencies.
    var top := HBoxContainer.new()
    top.anchor_left = 0.02
    top.anchor_right = 0.98
    top.anchor_top = 0.018
    top.anchor_bottom = 0.018
    top.offset_bottom = 78
    top.add_theme_constant_override("separation", 14)
    layer.add_child(top)

    var level_panel := _make_hud_panel()
    level_panel.custom_minimum_size = Vector2(260, 68)
    top.add_child(level_panel)
    var level_box := VBoxContainer.new()
    level_box.add_theme_constant_override("separation", 1)
    level_panel.add_child(level_box)
    var level_title := Label.new()
    level_title.text = "★  УРОВЕНЬ 1"
    level_title.add_theme_font_size_override("font_size", 22)
    level_title.add_theme_color_override("font_color", Color("#fff0c8"))
    level_box.add_child(level_title)
    var xp := Label.new()
    xp.text = "0 / 100 XP"
    xp.add_theme_font_size_override("font_size", 14)
    xp.add_theme_color_override("font_color", Color("#e6d9b8"))
    level_box.add_child(xp)

    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top.add_child(spacer)

    var logo := Label.new()
    logo.text = "FARM  ONLINE"
    logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    logo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    logo.custom_minimum_size = Vector2(300, 68)
    logo.add_theme_font_size_override("font_size", 34)
    logo.add_theme_color_override("font_color", Color("#ffe3a0"))
    logo.add_theme_color_override("font_shadow_color", Color("#4b2816"))
    logo.add_theme_constant_override("shadow_offset_x", 3)
    logo.add_theme_constant_override("shadow_offset_y", 4)
    top.add_child(logo)

    var spacer_right := Control.new()
    spacer_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top.add_child(spacer_right)

    var currency_panel := _make_hud_panel()
    currency_panel.custom_minimum_size = Vector2(300, 68)
    top.add_child(currency_panel)
    var currency_box := HBoxContainer.new()
    currency_box.alignment = BoxContainer.ALIGNMENT_CENTER
    currency_box.add_theme_constant_override("separation", 18)
    currency_panel.add_child(currency_box)
    var coins := Label.new()
    coins.text = "🟡  1 000  ＋"
    coins.add_theme_font_size_override("font_size", 21)
    coins.add_theme_color_override("font_color", Color("#fff0c8"))
    currency_box.add_child(coins)
    var gems := Label.new()
    gems.text = "💎  50  ＋"
    gems.add_theme_font_size_override("font_size", 21)
    gems.add_theme_color_override("font_color", Color("#d9efff"))
    currency_box.add_child(gems)

    build_panel = PanelContainer.new()
    build_panel.name = "BuildPanel"
    build_panel.anchor_left = 0.025
    build_panel.anchor_right = 0.975
    build_panel.anchor_top = 1.0
    build_panel.anchor_bottom = 1.0
    build_panel.offset_top = -300
    build_panel.custom_minimum_size = Vector2(0, 288)
    build_panel.offset_bottom = -12
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color(0.13, 0.20, 0.12, 0.94)
    panel_style.border_color = Color("#d5b66e")
    panel_style.set_border_width_all(3)
    panel_style.set_corner_radius_all(28)
    panel_style.content_margin_left = 18
    panel_style.content_margin_right = 18
    panel_style.content_margin_top = 10
    panel_style.content_margin_bottom = 10
    build_panel.add_theme_stylebox_override("panel", panel_style)
    layer.add_child(build_panel)

    var vertical := VBoxContainer.new()
    vertical.add_theme_constant_override("separation", 8)
    build_panel.add_child(vertical)

    status_label = Label.new()
    status_label.text = "ВЫБЕРИТЕ ПОСТРОЙКУ"
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status_label.add_theme_color_override("font_color", Color("#fff0c8"))
    status_label.add_theme_font_size_override("font_size", 18)
    vertical.add_child(status_label)

    catalog_row = HBoxContainer.new()
    catalog_row.alignment = BoxContainer.ALIGNMENT_CENTER
    catalog_row.custom_minimum_size = Vector2(0, 184)
    catalog_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
    catalog_row.add_theme_constant_override("separation", 16)
    vertical.add_child(catalog_row)

    _add_catalog_button("Сарай", "barn")
    _add_catalog_button("Дом", "house")
    _add_catalog_button("Грядка", "garden")

    action_row = HBoxContainer.new()
    action_row.alignment = BoxContainer.ALIGNMENT_CENTER
    action_row.add_theme_constant_override("separation", 12)
    vertical.add_child(action_row)

    confirm_button = Button.new()
    confirm_button.text = "ПОСТРОИТЬ"
    confirm_button.custom_minimum_size = Vector2(190, 54)
    _style_catalog_button(confirm_button, true)
    confirm_button.pressed.connect(_confirm_placement)
    action_row.add_child(confirm_button)

    cancel_button = Button.new()
    cancel_button.text = "ОТМЕНА"
    cancel_button.custom_minimum_size = Vector2(150, 54)
    _style_catalog_button(cancel_button)
    cancel_button.pressed.connect(_cancel_placement)
    action_row.add_child(cancel_button)

    management_label = Label.new()
    management_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    management_label.add_theme_color_override("font_color", Color("#fff0c8"))
    management_label.add_theme_font_size_override("font_size", 16)
    vertical.add_child(management_label)

    management_row = HBoxContainer.new()
    management_row.alignment = BoxContainer.ALIGNMENT_CENTER
    vertical.add_child(management_row)
    upgrade_button = Button.new()
    upgrade_button.text = "УЛУЧШИТЬ"
    upgrade_button.custom_minimum_size = Vector2(190, 54)
    _style_catalog_button(upgrade_button, true)
    upgrade_button.pressed.connect(_upgrade_selected_building)
    management_row.add_child(upgrade_button)

    _show_catalog()

func _make_hud_panel() -> PanelContainer:
    var panel := PanelContainer.new()
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.12, 0.16, 0.12, 0.90)
    style.border_color = Color("#d5b66e")
    style.set_border_width_all(2)
    style.set_corner_radius_all(22)
    style.content_margin_left = 14
    style.content_margin_right = 14
    style.content_margin_top = 7
    style.content_margin_bottom = 7
    panel.add_theme_stylebox_override("panel", style)
    return panel

func _add_catalog_button(caption: String, kind: String) -> void:
    # Build cards use explicit TextureRect + Label children instead of Button.icon.
    # This avoids SVG icon sizing differences between desktop and Android.
    var button := Button.new()
    button.name = "BuildCard_%s" % kind
    button.text = ""
    button.custom_minimum_size = Vector2(230, 178)
    button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    button.size_flags_vertical = Control.SIZE_FILL
    _style_catalog_button(button)
    button.pressed.connect(_begin_placement.bind(kind))

    var content := VBoxContainer.new()
    content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    content.mouse_filter = Control.MOUSE_FILTER_IGNORE
    content.alignment = BoxContainer.ALIGNMENT_CENTER
    content.add_theme_constant_override("separation", 3)
    button.add_child(content)

    var art := TextureRect.new()
    art.name = "BuildingArtwork"
    art.custom_minimum_size = Vector2(0, 126)
    art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    art.size_flags_vertical = Control.SIZE_EXPAND_FILL
    art.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
    art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    art.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var texture := load("res://assets/buildings/%s.svg" % kind) as Texture2D
    if texture != null:
        art.texture = texture
    content.add_child(art)

    var title := Label.new()
    title.text = caption
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 22)
    title.add_theme_color_override("font_color", Color("#fff4d8"))
    title.mouse_filter = Control.MOUSE_FILTER_IGNORE
    content.add_child(title)

    catalog_row.add_child(button)

func _style_catalog_button(button: Button, highlighted: bool = false) -> void:
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color("#d9bd7a") if highlighted else Color("#344b32")
    normal.border_color = Color("#f7e4ad") if highlighted else Color("#9c8756")
    normal.set_border_width_all(2)
    normal.set_corner_radius_all(14)
    normal.content_margin_left = 16
    normal.content_margin_right = 16
    normal.content_margin_top = 8
    normal.content_margin_bottom = 8
    var hover := normal.duplicate() as StyleBoxFlat
    hover.bg_color = Color("#ead59c") if highlighted else Color("#49643f")
    var pressed := normal.duplicate() as StyleBoxFlat
    pressed.bg_color = Color("#b99850") if highlighted else Color("#263b27")
    button.add_theme_stylebox_override("normal", normal)
    button.add_theme_stylebox_override("hover", hover)
    button.add_theme_stylebox_override("pressed", pressed)
    button.add_theme_color_override("font_color", Color("#2d281c") if highlighted else Color("#fff4d8"))
    button.add_theme_color_override("font_hover_color", Color("#241f16"))
    button.add_theme_color_override("font_pressed_color", Color("#fff4d8"))
    button.add_theme_font_size_override("font_size", 18)

func _show_catalog() -> void:
    selected_building_index = -1
    catalog_row.visible = true
    action_row.visible = false
    management_label.visible = false
    management_row.visible = false
    status_label.text = "Ваша ферма · выберите постройку"
    camera_rig.set_build_mode(false)

func _show_building_management(index: int) -> void:
    selected_building_index = index
    catalog_row.visible = false
    action_row.visible = false
    management_label.visible = true
    management_row.visible = true
    var item: Dictionary = placed_buildings[index]
    var kind := str(item.type)
    var level := int(item.get("level", 1))
    var title := _building_title(kind)
    management_label.text = "%s · уровень %d\\nУлучшение увеличит размер и откроет новые возможности." % [title, level]
    upgrade_button.disabled = level >= 5
    status_label.text = "Управление постройкой"
    camera_rig.set_build_mode(true)

func _building_title(kind: String) -> String:
    match kind:
        "barn":
            return "Сарай"
        "house":
            return "Дом фермера"
        "garden":
            return "Грядка"
    return "Постройка"

func _try_select_building(screen_position: Vector2) -> void:
    if get_viewport().get_visible_rect().size.y - screen_position.y < UI_SAFE_BOTTOM:
        return
    var origin := farm_camera.project_ray_origin(screen_position)
    var direction := farm_camera.project_ray_normal(screen_position)
    if absf(direction.y) < 0.0001:
        return
    var distance := (0.16 - origin.y) / direction.y
    if distance < 0.0:
        return
    var point := origin + direction * distance
    for index in range(placed_buildings.size() - 1, -1, -1):
        var item: Dictionary = placed_buildings[index]
        var size: Vector2 = _building_size(str(item.type))
        var center: Vector3 = item.position
        if absf(point.x - center.x) <= size.x * 0.5 and absf(point.z - center.z) <= size.y * 0.5:
            _show_building_management(index)
            return

func _upgrade_selected_building() -> void:
    if selected_building_index < 0 or selected_building_index >= placed_buildings.size():
        return
    var item: Dictionary = placed_buildings[selected_building_index]
    var old_level := int(item.get("level", 1))
    if old_level >= 5:
        return
    var new_level := old_level + 1
    item["level"] = new_level
    var building: Node3D = item.node
    var scale_factor := 1.0 + float(new_level - 1) * 0.055
    building.scale = Vector3.ONE * scale_factor
    placed_buildings[selected_building_index] = item
    _save_buildings()
    management_label.text = "УЛУЧШЕНИЕ ЗАВЕРШЕНО!\\n%s · уровень %d\\nПостройка стала больше. Вместимость и производительность повышены." % [_building_title(str(item.type)), new_level]
    upgrade_button.disabled = new_level >= 5
    status_label.text = "Внешний вид постройки обновлён"

func _begin_placement(kind: String) -> void:
    _clear_preview()
    selected_type = kind
    preview = _make_building(kind, true)
    add_child(preview)
    catalog_row.visible = false
    action_row.visible = true
    status_label.text = "Переместите объект по карте"
    confirm_button.disabled = true
    camera_rig.set_build_mode(true)
    _update_preview_from_screen(get_viewport().get_mouse_position())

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
    preview_valid = _is_valid_position(preview_position, selected_type)
    _set_preview_tint(Color(0.25, 0.95, 0.35, 0.58) if preview_valid else Color(1.0, 0.2, 0.18, 0.58))
    confirm_button.disabled = not preview_valid
    status_label.text = "Место свободно" if preview_valid else "Здесь строить нельзя — выберите другое место"

func _building_size(kind: String) -> Vector2:
    var size := Vector2(8.0, 8.0)
    match kind:
        "barn":
            size = Vector2(10.0, 8.0)
        "house":
            size = Vector2(8.0, 8.0)
        "garden":
            size = Vector2(8.0, 6.0)
    return size

func _is_valid_position(point: Vector3, kind: String) -> bool:
    var size := _building_size(kind)
    if point.x - size.x * 0.5 < 1.0 or point.x + size.x * 0.5 > MAP_WIDTH - 1.0:
        return false
    if point.z - size.y * 0.5 < 1.0 or point.z + size.y * 0.5 > MAP_DEPTH - 1.0:
        return false
    for item in placed_buildings:
        var other_size: Vector2 = _building_size(str(item.type))
        var other: Vector3 = item.position
        if absf(point.x - other.x) < (size.x + other_size.x) * 0.5 and absf(point.z - other.z) < (size.y + other_size.y) * 0.5:
            return false
    return true

func _confirm_placement() -> void:
    if selected_type.is_empty() or not preview_valid:
        return
    var building := _make_building(selected_type, false)
    building.position = preview_position
    add_child(building)
    placed_buildings.append({
        "type": selected_type,
        "position": preview_position,
        "level": 1,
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
    var asset_path := ""
    var sprite_size := Vector2(12.0, 12.0)
    match kind:
        "barn":
            asset_path = "res://assets/buildings/barn_A_lvl1.png"
            sprite_size = Vector2(14.0, 14.0)
        "house":
            asset_path = "res://assets/buildings/house_A_lvl1.png"
            sprite_size = Vector2(13.0, 13.0)
        "garden":
            asset_path = "res://assets/buildings/garden_bed_seedlings.png"
            sprite_size = Vector2(10.0, 10.0)

    var texture := load(asset_path) as Texture2D
    if texture != null:
        var plane := PlaneMesh.new()
        # The source sprites use a square transparent canvas. Keep a square world plane
        # so the approved artwork is never stretched or squashed.
        plane.size = sprite_size
        var visual := MeshInstance3D.new()
        visual.mesh = plane
        visual.position.y = 0.16
        var material := StandardMaterial3D.new()
        material.albedo_texture = texture
        material.albedo_color = Color(0.25, 0.95, 0.35, 0.58) if is_preview else Color.WHITE
        material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        material.cull_mode = BaseMaterial3D.CULL_DISABLED
        material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
        visual.material_override = material
        visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        root.add_child(visual)
    else:
        # Keep the existing vector/geometry fallback if an imported sprite is unavailable.
        match kind:
            "barn":
                _make_barn(root, is_preview)
            "house":
                _make_house(root, is_preview)
            "garden":
                _make_garden(root, is_preview)
    return root

func _make_barn(root: Node3D, ghost: bool) -> void:
    # Raised timber foundation and classic red barn body.
    _add_box(root, Vector3(0, 0.35, 0), Vector3(9.4, 0.7, 7.4), Color("#745035"), ghost)
    _add_box(root, Vector3(0, 2.85, 0), Vector3(8.5, 5.0, 6.5), Color("#a83d2d"), ghost)
    # Gable roof: two broad dark slate planes.
    _add_box(root, Vector3(-2.05, 5.65, 0), Vector3(4.65, 0.42, 7.35), Color("#303b49"), ghost, 0.58)
    _add_box(root, Vector3(2.05, 5.65, 0), Vector3(4.65, 0.42, 7.35), Color("#303b49"), ghost, -0.58)
    _add_box(root, Vector3(0, 5.18, 3.29), Vector3(8.65, 0.22, 0.18), Color("#f0d7a2"), ghost)
    # Large double doors, cross braces and upper loft window.
    _add_box(root, Vector3(-1.0, 1.65, 3.31), Vector3(1.9, 2.9, 0.16), Color("#63301f"), ghost)
    _add_box(root, Vector3(1.0, 1.65, 3.31), Vector3(1.9, 2.9, 0.16), Color("#63301f"), ghost)
    _add_box(root, Vector3(0, 1.65, 3.42), Vector3(0.16, 2.9, 0.12), Color("#e8c58b"), ghost)
    _add_box(root, Vector3(-0.95, 1.65, 3.43), Vector3(0.12, 2.55, 0.12), Color("#e8c58b"), ghost, -0.63)
    _add_box(root, Vector3(0.95, 1.65, 3.43), Vector3(0.12, 2.55, 0.12), Color("#e8c58b"), ghost, 0.63)
    _add_box(root, Vector3(0, 4.15, 3.33), Vector3(1.2, 0.9, 0.14), Color("#e8c58b"), ghost)
    _add_box(root, Vector3(0, 4.15, 3.43), Vector3(0.82, 0.55, 0.08), Color("#6a9ab0"), ghost)
    # Side loft window, hay bales and lantern.
    _add_box(root, Vector3(-4.3, 3.25, 0.0), Vector3(0.12, 1.0, 1.0), Color("#e8c58b"), ghost)
    _add_box(root, Vector3(-4.38, 3.25, 0.0), Vector3(0.08, 0.72, 0.72), Color("#6a9ab0"), ghost)
    for x in [-3.1, -1.9]:
        _add_box(root, Vector3(x, 0.95, -4.5), Vector3(1.0, 1.0, 1.0), Color("#d4a84e"), ghost)
    _add_box(root, Vector3(2.45, 1.05, 3.48), Vector3(0.28, 0.48, 0.18), Color("#f5bd52"), ghost)

func _make_house(root: Node3D, ghost: bool) -> void:
    _add_box(root, Vector3(0, 0.3, 0), Vector3(8.0, 0.6, 7.7), Color("#92704b"), ghost)
    _add_box(root, Vector3(0, 2.35, 0), Vector3(6.8, 4.1, 6.7), Color("#e8d2a8"), ghost)
    # Warm terracotta roof and ridge.
    _add_box(root, Vector3(-1.75, 4.55, 0), Vector3(4.05, 0.42, 7.55), Color("#a94e31"), ghost, 0.62)
    _add_box(root, Vector3(1.75, 4.55, 0), Vector3(4.05, 0.42, 7.55), Color("#a94e31"), ghost, -0.62)
    _add_box(root, Vector3(0, 5.78, 0), Vector3(0.38, 0.32, 7.8), Color("#7d3828"), ghost)
    # Porch, door, windows and flower boxes.
    _add_box(root, Vector3(0, 0.7, 4.0), Vector3(3.2, 0.28, 1.8), Color("#b58a58"), ghost)
    _add_box(root, Vector3(0, 1.75, 3.42), Vector3(1.25, 2.6, 0.18), Color("#71452e"), ghost)
    for x in [-2.2, 2.2]:
        _add_box(root, Vector3(x, 2.65, 3.43), Vector3(1.15, 1.35, 0.18), Color("#f4e3bd"), ghost)
        _add_box(root, Vector3(x, 2.65, 3.55), Vector3(0.88, 1.08, 0.08), Color("#78a9b5"), ghost)
        _add_box(root, Vector3(x, 1.92, 3.6), Vector3(1.28, 0.18, 0.28), Color("#8b5138"), ghost)
    _add_box(root, Vector3(-2.7, 0.35, 4.15), Vector3(1.0, 0.55, 0.7), Color("#b66a43"), ghost)
    _add_box(root, Vector3(2.7, 0.35, 4.15), Vector3(1.0, 0.55, 0.7), Color("#b66a43"), ghost)
    # Chimney.
    _add_box(root, Vector3(2.0, 6.0, -1.7), Vector3(0.85, 1.8, 0.85), Color("#9b4935"), ghost)
    _add_box(root, Vector3(2.0, 6.95, -1.7), Vector3(1.05, 0.2, 1.05), Color("#6d3d32"), ghost)

func _make_garden(root: Node3D, ghost: bool) -> void:
    _add_box(root, Vector3(0, 0.18, 0), Vector3(8.1, 0.36, 6.2), Color("#70472b"), ghost)
    _add_box(root, Vector3(0, 0.42, 0), Vector3(7.45, 0.22, 5.55), Color("#4b2e1d"), ghost)
    # Raised timber edging.
    for x in [-3.9, 3.9]:
        _add_box(root, Vector3(x, 0.42, 0), Vector3(0.22, 0.55, 6.35), Color("#b47a43"), ghost)
    for z in [-2.95, 2.95]:
        _add_box(root, Vector3(0, 0.42, z), Vector3(8.0, 0.55, 0.22), Color("#b47a43"), ghost)
    # Six planted rows with paired leaves.
    for row in range(3):
        for col in range(4):
            var x := -2.55 + float(col) * 1.7
            var z := -1.9 + float(row) * 1.9
            _add_box(root, Vector3(x, 0.78, z), Vector3(0.12, 0.55, 0.12), Color("#548b37"), ghost)
            _add_box(root, Vector3(x - 0.2, 0.86, z - 0.08), Vector3(0.48, 0.12, 0.22), Color("#70b94a"), ghost, -0.22)
            _add_box(root, Vector3(x + 0.2, 0.92, z + 0.08), Vector3(0.48, 0.12, 0.22), Color("#8acb58"), ghost, 0.22)

func _add_box(parent: Node3D, position: Vector3, size: Vector3, color: Color, is_preview: bool, rotation_z: float = 0.0) -> void:
    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    mesh_instance.position = position
    mesh_instance.rotation.z = rotation_z
    var material := StandardMaterial3D.new()
    material.roughness = 0.82
    material.metallic = 0.0
    material.albedo_color = Color(0.25, 0.95, 0.35, 0.58) if is_preview else color
    if is_preview:
        material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mesh_instance.material_override = material
    mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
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
            "level": int(item.get("level", 1)),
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
        var building := _make_building(kind, false)
        building.position = point
        var level := maxi(int(entry.get("level", 1)), 1)
        building.scale = Vector3.ONE * (1.0 + float(level - 1) * 0.055)
        add_child(building)
        placed_buildings.append({
            "type": kind,
            "position": point,
            "level": level,
            "node": building
        })
