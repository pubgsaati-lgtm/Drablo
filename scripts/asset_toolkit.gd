extends CanvasLayer
## DRABLO Toolkit v0.1 — live mesh inspection & PBR authoring (Godot runtime editor).
## T or F6: open/close. Click a mesh or choose from the list. Material changes are immediate.
## Saves JSON overrides and copies chosen ambientCG texture maps into the repository.
const DATA_PATH: String = "res://assets/toolkit_materials.json"
const TEXTURE_DIR: String = "res://assets/toolkit_pbr"
const PANEL_WIDTH: float = 440.0
const MAX_VISIBLE_ROWS: int = 160

var house: Node3D
var player: CharacterBody3D
var camera: Camera3D
var nodes: Array[MeshInstance3D] = []
var current: MeshInstance3D
var surface_index: int = 0
var opened: bool = false
var syncing: bool = false
var stored: Dictionary = {}
var texture_paths: Dictionary = {}
var selected_box: MeshInstance3D

var root_ui: Control
var main_panel: PanelContainer
var list_box: VBoxContainer
var search_field: LineEdit
var selected_name: Label
var surf_choice: OptionButton
var color_field: ColorPickerButton
var rough_field: HSlider
var metallic_field: HSlider
var repeat_field: SpinBox
var triplanar_field: CheckBox
var visibility_field: CheckBox
var status: Label
var file_dialog: FileDialog

func _ready() -> void:
    _build_interface()

func configure(house_node: Node3D, active_player: CharacterBody3D) -> void:
    house = house_node
    player = active_player
    camera = player.get_node("Camera3D") as Camera3D
    _find_all(house, nodes)
    nodes.sort_custom(func(a: MeshInstance3D, b: MeshInstance3D) -> bool: return a.name.naturalnocasecmp_to(b.name) < 0)
    _read_settings()
    _populate()
    _set_status("Hazir: %d mesh. T tusu ile ac." % nodes.size())

func _find_all(node: Node, out: Array[MeshInstance3D]) -> void:
    if node is MeshInstance3D:
        var m: MeshInstance3D = node as MeshInstance3D
        if m.mesh != null:
            out.append(m)
    for child in node.get_children():
        _find_all(child, out)

func _build_interface() -> void:
    root_ui = Control.new()
    root_ui.name = "ToolkitUI"
    root_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
    root_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(root_ui)

    main_panel = PanelContainer.new()
    main_panel.anchor_left = 1.0
    main_panel.anchor_right = 1.0
    main_panel.anchor_top = 0.0
    main_panel.anchor_bottom = 1.0
    main_panel.offset_left = -PANEL_WIDTH
    main_panel.offset_right = 0.0
    main_panel.offset_top = 0.0
    main_panel.offset_bottom = 0.0
    var bg := StyleBoxFlat.new()
    bg.bg_color = Color(0.075, 0.087, 0.114, 0.97)
    bg.border_width_left = 2
    bg.border_color = Color(0.33, 0.49, 0.66)
    main_panel.add_theme_stylebox_override("panel", bg)
    root_ui.add_child(main_panel)
    main_panel.hide()

    var margins := MarginContainer.new()
    margins.add_theme_constant_override("margin_left", 15)
    margins.add_theme_constant_override("margin_right", 15)
    margins.add_theme_constant_override("margin_top", 13)
    margins.add_theme_constant_override("margin_bottom", 12)
    main_panel.add_child(margins)
    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation", 8)
    margins.add_child(content)

    var header := HBoxContainer.new()
    content.add_child(header)
    var headline := _label("DRABLO  /  ASSET TOOLKIT")
    headline.add_theme_font_size_override("font_size", 20)
    headline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(headline)
    var close := Button.new()
    close.text = "KAPAT  T"
    close.pressed.connect(toggle)
    header.add_child(close)

    content.add_child(_label("Oyun icinde canli duzenleme. Sol tik: 3D nesne sec."))
    search_field = LineEdit.new()
    search_field.placeholder_text = "Ara: Wall / Door Slab / Sash / Floor..."
    search_field.text_changed.connect(_on_search)
    content.add_child(search_field)

    var list_scroller := ScrollContainer.new()
    list_scroller.custom_minimum_size = Vector2(0, 180)
    list_scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content.add_child(list_scroller)
    list_box = VBoxContainer.new()
    list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    list_scroller.add_child(list_box)

    content.add_child(HSeparator.new())
    selected_name = _label("SECILI NESNE: YOK")
    content.add_child(selected_name)
    content.add_child(_label("Malzeme yuzeyi:"))
    surf_choice = OptionButton.new()
    surf_choice.item_selected.connect(_on_surface)
    content.add_child(surf_choice)

    var color_line := HBoxContainer.new()
    content.add_child(color_line)
    var color_text := _label("Renk")
    color_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    color_line.add_child(color_text)
    color_field = ColorPickerButton.new()
    color_field.custom_minimum_size = Vector2(74, 29)
    color_field.color_changed.connect(_on_color)
    color_line.add_child(color_field)

    rough_field = _slider(content, "Roughness / Puruzluluk", _on_rough)
    metallic_field = _slider(content, "Metallic / Metal", _on_metal)
    var row := HBoxContainer.new()
    content.add_child(row)
    row.add_child(_label("Doku tekrar / UV olcegi"))
    repeat_field = SpinBox.new()
    repeat_field.min_value = 0.1
    repeat_field.max_value = 25.0
    repeat_field.step = 0.1
    repeat_field.value = 1.0
    repeat_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    repeat_field.value_changed.connect(_on_repeat)
    row.add_child(repeat_field)

    triplanar_field = CheckBox.new()
    triplanar_field.text = "Triplanar (UV'siz zemin / duvar icin)"
    triplanar_field.toggled.connect(_on_triplanar)
    content.add_child(triplanar_field)

    visibility_field = CheckBox.new()
    visibility_field.text = "Nesneyi goster"
    visibility_field.button_pressed = true
    visibility_field.toggled.connect(_on_visible)
    content.add_child(visibility_field)

    var zip := Button.new()
    zip.text = "ambientCG  PBR ZIP YUKLE / CANLI KAPLA"
    zip.pressed.connect(_open_zip)
    content.add_child(zip)

    var save := Button.new()
    save.text = "DEGISIKLIKLERI KAYDET (GitHub dosyalarina)"
    save.pressed.connect(_save)
    content.add_child(save)

    status = _label("")
    status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status.custom_minimum_size = Vector2(0, 50)
    content.add_child(status)

    file_dialog = FileDialog.new()
    file_dialog.access = FileDialog.ACCESS_FILESYSTEM
    file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
    file_dialog.filters = PackedStringArray(["*.zip ; ambientCG ZIP paketleri"])
    file_dialog.title = "ambientCG PBR ZIP Sec"
    file_dialog.file_selected.connect(_on_zip)
    add_child(file_dialog)

func _label(value: String) -> Label:
    var l := Label.new()
    l.text = value
    l.add_theme_color_override("font_color", Color(0.91, 0.94, 0.98))
    return l

func _slider(parent: VBoxContainer, text_value: String, callback: Callable) -> HSlider:
    parent.add_child(_label(text_value))
    var s := HSlider.new()
    s.min_value = 0.0
    s.max_value = 1.0
    s.step = 0.01
    s.custom_minimum_size = Vector2(0, 18)
    s.value_changed.connect(callback)
    parent.add_child(s)
    return s

func _set_status(message: String) -> void:
    if status != null:
        status.text = message
    print("[DRABLO TOOLKIT] ", message)

func toggle() -> void:
    opened = not opened
    main_panel.visible = opened
    if opened:
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        if player != null:
            player.set_physics_process(false)
        _populate()
    else:
        if player != null:
            player.set_physics_process(true)
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and (event.physical_keycode == KEY_F6 or event.physical_keycode == KEY_T):
        toggle()
        get_viewport().set_input_as_handled()
    elif opened and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        if event.position.x < get_viewport().get_visible_rect().size.x - PANEL_WIDTH:
            _pick(event.position)
            get_viewport().set_input_as_handled()

func _pick(pos: Vector2) -> void:
    if camera == null or house == null:
        return
    var origin := camera.project_ray_origin(pos)
    var dest := origin + camera.project_ray_normal(pos) * 150.0
    var query := PhysicsRayQueryParameters3D.create(origin, dest)
    if player != null:
        query.exclude = [player.get_rid()]
    var hit: Dictionary = camera.get_world_3d().direct_space_state.intersect_ray(query)
    if hit.is_empty():
        _set_status("Burada nesne secilemedi. Sag listeden sec.")
        return
    var found: Node = hit["collider"]
    if found is CSGShape3D and str(found.name).begins_with("DrabloCutout_"):
        var target_name: String = str(found.name).trim_prefix("DrabloCutout_")
        for m in nodes:
            if m.name == target_name:
                _select(m)
                return
    while found != null and not (found is MeshInstance3D):
        found = found.get_parent()
    if found is MeshInstance3D and nodes.has(found):
        _select(found as MeshInstance3D)
    else:
        _set_status("Mesh yerine fizik nesnesi secildi; listeden sec.")

func _on_search(_value: String) -> void:
    _populate()

func _populate() -> void:
    if list_box == null:
        return
    for child in list_box.get_children():
        child.queue_free()
    var filter_text: String = search_field.text.strip_edges().to_lower()
    var shown: int = 0
    var matches: int = 0
    for m in nodes:
        if not is_instance_valid(m):
            continue
        if filter_text != "" and filter_text not in m.name.to_lower():
            continue
        matches += 1
        if shown >= MAX_VISIBLE_ROWS:
            continue
        shown += 1
        var button := Button.new()
        button.text = ("● " if m == current else "   ") + m.name
        button.alignment = HORIZONTAL_ALIGNMENT_LEFT
        button.tooltip_text = str(house.get_path_to(m))
        button.pressed.connect(_select.bind(m))
        list_box.add_child(button)
    if matches > shown:
        list_box.add_child(_label("Ilk %d / %d gosteriliyor - arama yap." % [shown, matches]))

func _select(m: MeshInstance3D) -> void:
    if current != null and is_instance_valid(current):
        if selected_box != null and is_instance_valid(selected_box):
            selected_box.queue_free()
    selected_box = null
    current = m
    surface_index = 0
    var b: AABB = current.get_aabb()
    var outline := MeshInstance3D.new()
    outline.name = "__ToolkitSelection"
    var edge_mesh := ImmediateMesh.new()
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_color = Color(1.0, 0.61, 0.11)
    mat.no_depth_test = true
    var lo: Vector3 = b.position - Vector3(0.045, 0.045, 0.045)
    var hi: Vector3 = b.end + Vector3(0.045, 0.045, 0.045)
    var corners: Array[Vector3] = [
        Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z),
        Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z),
        Vector3(lo.x, lo.y, hi.z), Vector3(hi.x, lo.y, hi.z),
        Vector3(lo.x, hi.y, hi.z), Vector3(hi.x, hi.y, hi.z)
    ]
    var edge_indices: PackedInt32Array = PackedInt32Array([
        0, 1, 0, 2, 0, 4, 1, 3, 1, 5, 2, 3,
        2, 6, 3, 7, 4, 5, 4, 6, 5, 7, 6, 7
    ])
    edge_mesh.surface_begin(Mesh.PRIMITIVE_LINES, mat)
    for ei in range(0, edge_indices.size(), 2):
        edge_mesh.surface_add_vertex(corners[edge_indices[ei]])
        edge_mesh.surface_add_vertex(corners[edge_indices[ei + 1]])
    edge_mesh.surface_end()
    outline.mesh = edge_mesh
    outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    current.add_child(outline)
    selected_box = outline
    selected_name.text = "SECILI: " + current.name
    syncing = true
    surf_choice.clear()
    for i in range(current.mesh.get_surface_count()):
        var surface_name: String = current.mesh.surface_get_name(i)
        if surface_name.is_empty():
            surface_name = "Yuzey %d" % (i + 1)
        surf_choice.add_item("%d - %s" % [i + 1, surface_name])
    syncing = false
    _on_surface(0)
    _populate()
    _set_status("Secildi: %s | yuzey: %d" % [current.name, current.mesh.get_surface_count()])

func _on_surface(index: int) -> void:
    if current == null or syncing or current.mesh.get_surface_count() == 0:
        return
    surface_index = index
    var material := _get_material()
    texture_paths = _get_saved_paths()
    syncing = true
    color_field.color = material.albedo_color
    rough_field.value = material.roughness
    metallic_field.value = material.metallic
    repeat_field.value = material.uv1_scale.x
    triplanar_field.button_pressed = material.uv1_triplanar
    var visual_on: bool = current.visible
    for n in current.get_parent().get_children():
        if n is CSGMesh3D and n.name == "DrabloCutout_" + current.name:
            visual_on = n.visible
            break
    visibility_field.button_pressed = visual_on
    syncing = false

func _get_material() -> StandardMaterial3D:
    var override: Material = current.get_surface_override_material(surface_index)
    if override is StandardMaterial3D:
        var active: StandardMaterial3D = override as StandardMaterial3D
        _sync_cutout_material(active)
        return active
    var original: Material = current.get_active_material(surface_index)
    var made: StandardMaterial3D
    if original is StandardMaterial3D:
        made = original.duplicate() as StandardMaterial3D
    else:
        made = StandardMaterial3D.new()
    made.resource_local_to_scene = true
    current.set_surface_override_material(surface_index, made)
    _sync_cutout_material(made)
    return made


func _sync_cutout_material(mat: StandardMaterial3D) -> void:
    # Imported walls might be hidden behind their CSG repair copy.
    # When a wall has one surface, send live PBR edits to its visible cutout.
    if current == null or current.mesh.get_surface_count() != 1:
        return
    var target: String = "DrabloCutout_" + current.name
    for n in current.get_parent().get_children():
        if n is CSGMesh3D and n.name == target:
            n.material_override = mat
            return

func _on_color(value: Color) -> void:
    if not syncing and current != null:
        _get_material().albedo_color = value

func _on_rough(value: float) -> void:
    if not syncing and current != null:
        _get_material().roughness = value

func _on_metal(value: float) -> void:
    if not syncing and current != null:
        _get_material().metallic = value

func _on_repeat(value: float) -> void:
    if not syncing and current != null:
        _get_material().uv1_scale = Vector3(value, value, value)

func _on_triplanar(value: bool) -> void:
    if not syncing and current != null:
        _get_material().uv1_triplanar = value

func _on_visible(value: bool) -> void:
    if syncing or current == null:
        return
    var has_cutout: bool = false
    for n in current.get_parent().get_children():
        if n is CSGMesh3D and n.name == "DrabloCutout_" + current.name:
            n.visible = value
            has_cutout = true
    if not has_cutout:
        current.visible = value

func _open_zip() -> void:
    if current == null:
        _set_status("Once listeden bir asset sec kanka!")
        return
    file_dialog.popup_centered_ratio(0.80)

func _material_key() -> String:
    if house == null or current == null:
        return ""
    return str(house.get_path_to(current)) + "#" + str(surface_index)

func _get_saved_paths() -> Dictionary:
    var k: String = _material_key()
    if stored.has(k) and stored[k] is Dictionary:
        var data: Dictionary = stored[k]
        if data.has("textures") and data["textures"] is Dictionary:
            return (data["textures"] as Dictionary).duplicate()
    return {}

func _on_zip(path: String) -> void:
    if current == null:
        return
    var reader := ZIPReader.new()
    var error: Error = reader.open(path)
    if error != OK:
        _set_status("ZIP acilamadi: " + str(error))
        return
    var candidates: Dictionary = {}
    for entry in reader.get_files():
        var low: String = str(entry).get_file().to_lower()
        if not (low.ends_with(".png") or low.ends_with(".jpg") or low.ends_with(".jpeg") or low.ends_with(".webp")):
            continue
        var category: String = _texture_kind(low)
        if category.is_empty():
            continue
        if not candidates.has(category):
            candidates[category] = entry
        elif _map_score(low) > _map_score(str(candidates[category]).get_file().to_lower()):
            candidates[category] = entry
    if candidates.is_empty():
        reader.close()
        _set_status("ZIP icinde Color/NormalGL/Roughness/AO haritalari bulunamadi.")
        return

    var pack_name: String = _safe(path.get_file().get_basename())
    var output_folder: String = TEXTURE_DIR.path_join(pack_name)
    var dir_err: Error = DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_folder))
    if dir_err != OK:
        reader.close()
        _set_status("Doku klasoru olusturulamadi: " + str(dir_err))
        return

    var material: StandardMaterial3D = _get_material()
    var loaded: PackedStringArray = PackedStringArray()
    for kind in candidates.keys():
        var entry: String = str(candidates[kind])
        var bytes: PackedByteArray = reader.read_file(entry)
        if bytes.is_empty() or bytes.size() > 32000000:
            continue
        var extension: String = entry.get_extension().to_lower()
        var output_path: String = output_folder.path_join(kind + "." + extension)
        var output: FileAccess = FileAccess.open(output_path, FileAccess.WRITE)
        if output == null:
            continue
        output.store_buffer(bytes)
        output.close()
        var tex: ImageTexture = _image_texture(output_path)
        if tex == null:
            continue
        texture_paths[kind] = output_path
        _set_texture(material, str(kind), tex)
        loaded.append(str(kind))
    reader.close()
    if loaded.is_empty():
        _set_status("ZIP bulundu fakat desteklenen gorseller acilamadi.")
        return
    # Helpful default for floors/walls generated without useful UV maps.
    if current.mesh.surface_get_arrays(surface_index).size() > Mesh.ARRAY_TEX_UV:
        var uv_data: Variant = current.mesh.surface_get_arrays(surface_index)[Mesh.ARRAY_TEX_UV]
        if uv_data is PackedVector2Array and (uv_data as PackedVector2Array).is_empty():
            material.uv1_triplanar = true
    var imported_paths: Dictionary = texture_paths.duplicate()
    _on_surface(surface_index)
    texture_paths = imported_paths
    _set_status("PBR uygulandi: " + ", ".join(loaded) + ". Kaydet tusuna bas.")
    print("[DRABLO PBR] ", current.name, " -> ", output_folder)

func _texture_kind(filename: String) -> String:
    if "normaldx" in filename or "directx" in filename:
        return ""
    if "normalgl" in filename or "normal_gl" in filename or "normal" in filename:
        return "normal"
    if "roughness" in filename or "rough" in filename:
        return "roughness"
    if "ambientocclusion" in filename or "_ao_" in filename or filename.begins_with("ao_"):
        return "ao"
    if "metalness" in filename or "metallic" in filename:
        return "metallic"
    if "color" in filename or "albedo" in filename or "diffuse" in filename or "basecolor" in filename:
        return "albedo"
    return ""

func _map_score(filename: String) -> int:
    var score: int = 0
    if "normalgl" in filename:
        score += 20
    if "2k" in filename:
        score += 8
    if "1k" in filename:
        score += 6
    if "4k" in filename:
        score += 4
    if filename.ends_with(".png"):
        score += 3
    return score

func _safe(input_name: String) -> String:
    var clean := ""
    for ch in input_name:
        var n: String = str(ch)
        if n.to_lower() in "abcdefghijklmnopqrstuvwxyz0123456789_":
            clean += n
        else:
            clean += "_"
    return clean.substr(0, 64)

func _image_texture(file_name: String) -> ImageTexture:
    var image: Image = Image.load_from_file(file_name)
    if image == null or image.is_empty():
        return null
    image.generate_mipmaps()
    return ImageTexture.create_from_image(image)

func _set_texture(mat: StandardMaterial3D, kind: String, tex: Texture2D) -> void:
    match kind:
        "albedo":
            mat.albedo_texture = tex
            mat.albedo_color = Color.WHITE
        "normal":
            mat.normal_enabled = true
            mat.normal_texture = tex
        "roughness":
            mat.roughness_texture = tex
            mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
        "ao":
            mat.ao_enabled = true
            mat.ao_texture = tex
            mat.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
        "metallic":
            mat.metallic_texture = tex
            mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
            mat.metallic = 1.0

func _save() -> void:
    if current == null:
        _set_status("Kaydetmek icin nesne sec.")
        return
    var m: StandardMaterial3D = _get_material()
    var col: Color = m.albedo_color
    var entry := {
        "color": [col.r, col.g, col.b, col.a],
        "roughness": m.roughness,
        "metallic": m.metallic,
        "repeat": m.uv1_scale.x,
        "triplanar": m.uv1_triplanar,
        "visible": visibility_field.button_pressed,
        "textures": texture_paths.duplicate()
    }
    stored[_material_key()] = entry
    var output: FileAccess = FileAccess.open(DATA_PATH, FileAccess.WRITE)
    if output == null:
        _set_status("Kayit basarisiz: " + str(FileAccess.get_open_error()))
        return
    output.store_string(JSON.stringify(stored, "\t"))
    output.close()
    _set_status("KAYDEDILDI! assets/toolkit_materials.json + toolkit_pbr -> GitHub Desktop ile push.")

func _read_settings() -> void:
    if not FileAccess.file_exists(DATA_PATH):
        return
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
    if not (parsed is Dictionary):
        _set_status("Kayitli JSON okunamadi.")
        return
    stored = parsed
    var restored: int = 0
    for m in nodes:
        var count: int = m.mesh.get_surface_count()
        for i in range(count):
            var key: String = str(house.get_path_to(m)) + "#" + str(i)
            if not stored.has(key):
                continue
            var cfg: Dictionary = stored[key]
            var orig: Material = m.get_active_material(i)
            var mat: StandardMaterial3D = orig.duplicate() as StandardMaterial3D if orig is StandardMaterial3D else StandardMaterial3D.new()
            var rgba: Array = cfg.get("color", [1.0, 1.0, 1.0, 1.0])
            if rgba.size() == 4:
                mat.albedo_color = Color(float(rgba[0]), float(rgba[1]), float(rgba[2]), float(rgba[3]))
            mat.roughness = float(cfg.get("roughness", 0.6))
            mat.metallic = float(cfg.get("metallic", 0.0))
            var repeat_uv: float = float(cfg.get("repeat", 1.0))
            mat.uv1_scale = Vector3(repeat_uv, repeat_uv, repeat_uv)
            mat.uv1_triplanar = bool(cfg.get("triplanar", false))
            var maps: Dictionary = cfg.get("textures", {})
            for kind in maps:
                var loc: String = str(maps[kind])
                if FileAccess.file_exists(loc):
                    var texture: ImageTexture = _image_texture(loc)
                    if texture != null:
                        _set_texture(mat, str(kind), texture)
            m.set_surface_override_material(i, mat)
            if m.mesh.get_surface_count() == 1:
                for sibling in m.get_parent().get_children():
                    if sibling is CSGMesh3D and sibling.name == "DrabloCutout_" + m.name:
                        sibling.material_override = mat
            # Do not unhide the source of a CSG repaired wall (double surfaces).
            var has_cutout: bool = false
            for sibling in m.get_parent().get_children():
                if sibling is CSGMesh3D and sibling.name == "DrabloCutout_" + m.name:
                    has_cutout = true
                    sibling.visible = bool(cfg.get("visible", true))
                    break
            if not has_cutout:
                m.visible = bool(cfg.get("visible", true))
            restored += 1
    print("[DRABLO TOOLKIT] Restored overrides=", restored)
