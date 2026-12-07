extends Node3D
## Saved scene component. Metadata is authored by the standalone Studio.
signal interaction_toggled(target: Node3D, active: bool)
signal interaction_attempted(target: Node3D, locked: bool)
var inspection_preview := false
var source_override: Node
const META := "drablo_interaction"
var entries: Array[Dictionary] = []
var prompt: Label
var active_camera: Camera3D
var inventory: Dictionary = {}
var inventory_icon: Control
var inventory_label: Label
var notice: Label
var notice_time := 0.0
var one_shots: Array[AudioStreamPlayer] = []

static func pose(original: Transform3D, config: Dictionary, progress: float) -> Transform3D:
    var direction: Vector3 = [Vector3.RIGHT, Vector3.UP, Vector3.BACK][clampi(int(config.get("axis", 1)), 0, 2)]
    var amount := float(config.get("amount", 90.0)) * progress
    if config.get("kind") == "slide":
        return original * Transform3D(Basis.IDENTITY, direction * amount)
    if config.get("kind") == "rotate":
        var pivot: Vector3 = config.get("pivot", Vector3.ZERO)
        return original * Transform3D(Basis.IDENTITY, pivot) * Transform3D(Basis(direction, deg_to_rad(amount)), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -pivot)
    return original

static func meshes_of(node: Node) -> Array[MeshInstance3D]:
    var result: Array[MeshInstance3D] = []
    if node is MeshInstance3D and node.mesh != null: result.append(node)
    for child in node.get_children(): result.append_array(meshes_of(child))
    return result

func _ready() -> void:
    if inspection_preview: set_process(false); set_physics_process(false); return
    add_to_group("drablo_interaction_manager")
    rebuild()
    var layer := CanvasLayer.new()
    add_child(layer)
    prompt = Label.new()
    prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
    prompt.position = Vector2(-220, -100)
    prompt.size = Vector2(440, 40)
    prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    prompt.add_theme_font_size_override("font_size", 21)
    prompt.add_theme_color_override("font_shadow_color", Color.BLACK)
    prompt.add_theme_constant_override("shadow_offset_x", 2)
    prompt.add_theme_constant_override("shadow_offset_y", 2)
    layer.add_child(prompt)
    inventory_icon = Control.new()
    inventory_icon.position = Vector2(24, 26)
    inventory_icon.size = Vector2(30, 28)
    inventory_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    inventory_icon.visible = false
    inventory_icon.draw.connect(func():
        var gold := Color(1.0, 0.8, 0.3)
        inventory_icon.draw_arc(Vector2(8, 8), 6, 0, TAU, 24, gold, 3, true)
        inventory_icon.draw_line(Vector2(12, 12), Vector2(26, 26), gold, 3, true)
        inventory_icon.draw_line(Vector2(21, 21), Vector2(25, 17), gold, 3, true)
        inventory_icon.draw_line(Vector2(25, 25), Vector2(29, 21), gold, 3, true))
    layer.add_child(inventory_icon)
    inventory_label = Label.new()
    inventory_label.position = Vector2(62, 24)
    inventory_label.add_theme_font_size_override("font_size", 22)
    layer.add_child(inventory_label)
    notice = Label.new()
    notice.position = Vector2(24, 60)
    notice.add_theme_font_size_override("font_size", 22)
    layer.add_child(notice)

func rebuild() -> void:
    reset_all()
    entries.clear()
    if get_parent() != null:
        var scene: Node = source_override if is_instance_valid(source_override) else get_parent()
        _scan(scene)
        for entry in entries: configure_switch(entry, scene)

func _scan(node: Node) -> void:
    if node == self: return
    if node is Node3D and node.has_meta(META):
        var config: Dictionary = node.get_meta(META)
        if config.get("kind", "") in ["rotate", "slide", "device", "switch", "pickup", "inspect"]:
            entries.append({"node": node, "config": config.duplicate(true), "original": node.transform,
                "visible": node.visible, "collisions": [], "progress": 0.0, "on": false, "locked":bool(config.get("locked",false)), "meshes": meshes_of(node), "materials": [], "lights": [], "audio": null})
    for child in node.get_children(): _scan(child)

func activate(index: int) -> void:
    if index < 0 or index >= entries.size(): return
    var entry: Dictionary = entries[index]
    if not is_instance_valid(entry.node): return
    if is_inside_tree() and not inspection_preview:
        for goals in get_tree().get_nodes_in_group("drablo_objectives"):
            if goals.get_parent().is_ancestor_of(self) and not goals.allows_interaction(str(entry.node.get_meta("studio_id",""))):
                _notify("Önce ekrandaki görevi tamamla")
                return
    if entry.config.get("kind") == "inspect":
        show_inspection(entry)
        interaction_toggled.emit(entry.node,true)
        return
    var locked: bool = entry.get("locked",false)
    interaction_attempted.emit(entry.node,locked)
    if entry.config.get("kind") == "pickup":
        if entry.on: return
        var key_id := str(entry.config.get("key_id", "")).strip_edges()
        if key_id.is_empty(): return
        inventory[key_id] = str(entry.config.get("label", key_id))
        entry.on = true
        entry.node.hide()
        entry.collisions = []
        for child in _collision_nodes(entry.node):
            entry.collisions.append([child, child.collision_layer, child.collision_mask])
            child.collision_layer = 0
            child.collision_mask = 0
        _play_one_shot(entry, "pickup_sound")
        _notify("Anahtar bulundu: " + inventory[key_id])
        _update_inventory()
        interaction_toggled.emit(entry.node, true)
        return
    if locked:
        var required := str(entry.config.get("required_key", "")).strip_edges()
        if required.is_empty() or not inventory.has(required):
            _play_one_shot(entry, "locked_sound")
            _notify("Kilitli — uygun anahtar gerekli")
            return
        entry.locked = false
        _play_one_shot(entry, "unlock_sound")
        _notify("Kilit açıldı")
    entry.on = not entry.on
    if entry.config.get("kind") in ["rotate", "slide"]: _play_one_shot(entry, "open_sound" if entry.on else "close_sound")
    if entry.config.get("kind") == "device": _device(entry, entry.on)
    if entry.config.get("kind") == "switch" and is_instance_valid(entry.get("switch_light")): entry.switch_light.visible = entry.on
    interaction_toggled.emit(entry.node, entry.on)

func _device(entry: Dictionary, enabled: bool) -> void:
    if entry.config.has("device_mode"):
        _media_device(entry, enabled)
        return
    if enabled:
        for mesh in entry.meshes:
            if not is_instance_valid(mesh): continue
            if mesh.material_override != null:
                if mesh.material_override is StandardMaterial3D:
                    entry.materials.append([mesh, -1, mesh.material_override])
                    mesh.material_override = _lit_material(mesh.material_override, entry.config)
                continue
            for surface in mesh.mesh.get_surface_count():
                var material := mesh.get_active_material(surface) as StandardMaterial3D
                if material == null: continue
                entry.materials.append([mesh, surface, mesh.get_surface_override_material(surface)])
                mesh.set_surface_override_material(surface, _lit_material(material, entry.config))
        for light in entry.node.find_children("*", "Light3D", true, false):
            entry.lights.append([light, light.visible])
            light.visible = true
        var sound: String = entry.config.get("sound", "")
        var authored_audio: Dictionary = entry.node.get_meta("studio_audio", {})
        if authored_audio.get("kind", "") != "source" and not sound.is_empty() and ResourceLoader.exists(sound):
            var stream := load(sound) as AudioStream
            if stream != null:
                var audio := AudioStreamPlayer3D.new()
                audio.stream = stream
                audio.max_distance = 20
                entry.node.add_child(audio)
                entry.audio = audio
                audio.finished.connect(func():
                    if is_instance_valid(audio) and entry.on: audio.play())
                audio.play()
    else:
        for saved in entry.materials:
            if not is_instance_valid(saved[0]): continue
            if saved[1] == -1: saved[0].material_override = saved[2]
            else: saved[0].set_surface_override_material(saved[1], saved[2])
        entry.materials.clear()
        for saved in entry.lights:
            if is_instance_valid(saved[0]): saved[0].visible = saved[1]
        entry.lights.clear()
        if is_instance_valid(entry.audio):
            entry.audio.stop()
            if entry.audio.get_parent() != null: entry.audio.get_parent().remove_child(entry.audio)
            entry.audio.queue_free()
        entry.audio = null

func _lit_material(original: StandardMaterial3D, config: Dictionary) -> StandardMaterial3D:
    var lit := original.duplicate() as StandardMaterial3D
    lit.emission_enabled = true
    lit.emission = config.get("color", Color(0.6,0.8,1))
    lit.emission_energy_multiplier = float(config.get("emission", 1.0))
    return lit

func advance(delta: float) -> void:
    for entry in entries:
        if not is_instance_valid(entry.node): continue
        if entry.config.get("kind") == "device":
            if entry.on and float(entry.get("media_remaining", 0)) > 0:
                entry.media_remaining = maxf(0, entry.media_remaining - delta)
                if entry.media_remaining == 0: set_device(entry.node, false)
            continue
        if entry.config.get("kind") in ["switch", "pickup", "inspect"]: continue
        var goal := 1.0 if entry.on else 0.0
        entry.progress = move_toward(entry.progress, goal, delta / maxf(0.05, float(entry.config.get("duration", 0.5))))
        var eased := smoothstep(0.0, 1.0, float(entry.progress))
        entry.node.transform = pose(entry.original, entry.config, eased)

func reset_all() -> void:
    close_inspection()
    for entry in entries:
        if not is_instance_valid(entry.node): continue
        if entry.config.get("kind") == "device": _device(entry, false)
        elif entry.config.get("kind") == "switch":
            if is_instance_valid(entry.get("switch_light")): entry.switch_light.visible = entry.switch_original
        elif entry.config.get("kind") == "pickup":
            entry.node.visible = entry.get("visible", true)
            for saved in entry.get("collisions", []):
                if is_instance_valid(saved[0]):
                    saved[0].collision_layer = saved[1]
                    saved[0].collision_mask = saved[2]
            entry.collisions = []
        else: entry.node.transform = entry.original
        entry.on = false
        entry.locked = bool(entry.config.get("locked",false))
        entry.progress = 0.0
    inventory.clear()
    _update_inventory()
    notice_time = 0.0
    if is_instance_valid(notice): notice.text = ""
    for audio in one_shots:
        if is_instance_valid(audio):
            audio.stop()
            audio.queue_free()
    one_shots.clear()

func find_target() -> int:
    var cam: Camera3D = active_camera if is_instance_valid(active_camera) else get_viewport().get_camera_3d()
    if cam == null: return -1
    var origin := cam.global_position
    var forward := -cam.global_basis.z.normalized()
    var best := INF
    var found := -1
    for index in entries.size():
        var entry: Dictionary = entries[index]
        if not is_instance_valid(entry.node) or not entry.node.is_visible_in_tree(): continue
        if entry.config.get("kind") == "device" and not entry.config.get("manual", true): continue
        for mesh in entry.meshes:
            if not is_instance_valid(mesh) or not mesh.is_visible_in_tree(): continue
            if absf(mesh.global_transform.basis.determinant()) < 0.000001: continue
            var inverse: Transform3D = mesh.global_transform.affine_inverse()
            var hit = mesh.get_aabb().intersects_ray(inverse * origin, inverse.basis * forward)
            if hit == null: continue
            var distance: float = origin.distance_to(mesh.global_transform * hit)
            var reach := float(entry.config.get("distance", 1.8))
            if entry.config.get("kind", "") in ["rotate", "slide"]: reach = minf(reach, 1.2)
            if distance < best and distance <= reach:
                best = distance
                found = index
    if found < 0: return -1
    # Physics geometry blocks use through walls; ignore the player's own body.
    var query := PhysicsRayQueryParameters3D.create(origin, origin + forward * (best + 0.02))
    var exclusions: Array[RID] = []
    var parent := cam.get_parent()
    while parent != null:
        if parent is CollisionObject3D: exclusions.append(parent.get_rid())
        parent = parent.get_parent()
    query.exclude = exclusions
    var obstruction := cam.get_world_3d().direct_space_state.intersect_ray(query)
    if not obstruction.is_empty() and origin.distance_to(obstruction.position) + 0.03 < best:
        var target: Node = entries[found].node
        if obstruction.collider != target and not target.is_ancestor_of(obstruction.collider): return -1
    return found

func _process(delta: float) -> void:
    advance(delta)
    notice_time = maxf(0.0, notice_time - delta)
    if is_instance_valid(notice) and notice_time == 0.0: notice.text = ""
    var index := find_target()
    if prompt == null: return
    prompt.text = ""
    if index >= 0:
        var entry: Dictionary = entries[index]
        if entry.config.get("kind") == "inspect":
            prompt.text = "[E] %s — İncele" % entry.config.get("label",entry.node.name)
            return
        if entry.config.get("kind") == "pickup":
            prompt.text = "[E] %s — Al" % entry.config.get("label", "Anahtar")
            return
        prompt.text = "[E] %s — %s" % [entry.config.get("label", entry.node.name), "Kilitli" if entry.get("locked",false) else ("Kapat" if entry.on else "Aç")]

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E:
        var index := find_target()
        if index >= 0:
            activate(index)
            get_viewport().set_input_as_handled()


func configure_switch(entry: Dictionary, scene: Node) -> void:
    if entry.config.get("kind") != "switch": return
    var pending: Array[Node] = [scene]
    while not pending.is_empty():
        var node: Node = pending.pop_back()
        pending.append_array(node.get_children())
        if node is Light3D and node.get_meta("studio_id", "") == entry.config.get("light_id", "?"):
            entry.switch_light = node
            entry.switch_original = node.visible
            entry.on = node.visible
            return

func entry_for(target: Node3D) -> Dictionary:
    for entry in entries:
        if entry.node == target: return entry
    return {}

func set_locked(target: Node3D, locked: bool) -> bool:
    var entry := entry_for(target)
    if entry.is_empty() or entry.config.get("kind") not in ["rotate","slide"]: return false
    entry.locked = locked
    return true

func set_open(target: Node3D, opened: bool) -> bool:
    var entry := entry_for(target)
    if entry.is_empty() or entry.config.get("kind") not in ["rotate","slide"]: return false
    if entry.on == opened: return true
    entry.on = opened
    _play_one_shot(entry, "open_sound" if opened else "close_sound")
    interaction_toggled.emit(target,opened)
    return true

func _collision_nodes(node: Node) -> Array[CollisionObject3D]:
    var result: Array[CollisionObject3D] = []
    if node is CollisionObject3D: result.append(node)
    for child in node.get_children(): result.append_array(_collision_nodes(child))
    return result

func _update_inventory() -> void:
    if is_instance_valid(inventory_icon): inventory_icon.visible = not inventory.is_empty()
    if is_instance_valid(inventory_label):
        inventory_label.text = ", ".join(inventory.values())

func _notify(message: String) -> void:
    notice_time = 3.5
    if is_instance_valid(notice): notice.text = message

static func load_sfx(path: String) -> AudioStream:
    path = path.strip_edges()
    if path.is_empty(): return null
    if FileAccess.file_exists(path):
        match path.get_extension().to_lower():
            "mp3":
                var stream := AudioStreamMP3.new()
                stream.data = FileAccess.get_file_as_bytes(path)
                return stream if stream.get_length() > 0 else null
            "wav": return AudioStreamWAV.load_from_file(path)
            "ogg": return AudioStreamOggVorbis.load_from_file(path)
    if ResourceLoader.exists(path): return load(path) as AudioStream
    return null

func _play_one_shot(entry: Dictionary, field: String) -> void:
    if not is_inside_tree(): return
    var path := str(entry.config.get(field, ""))
    var stream := load_sfx(path)
    if stream == null and path.is_empty() and field in ["open_sound", "close_sound"] and entry.config.get("door_sound_fallback", true):
        stream = synthetic_door(field == "close_sound")
    if stream == null: return
    var audio := AudioStreamPlayer.new()
    audio.stream = stream
    add_child(audio)
    one_shots.append(audio)
    audio.finished.connect(func():
        one_shots.erase(audio)
        audio.queue_free())
    audio.play()


# Explicit media devices only affect the authored screen surface. Legacy device
# metadata retains its original emission behavior for backwards compatibility.
const SCREEN_SHADER = """shader_type spatial;
render_mode unshaded;
uniform bool use_image = false;
uniform sampler2D picture : source_color;
uniform vec4 tint : source_color = vec4(0.65,0.8,1.0,1.0);
uniform float brightness = 1.0;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
void fragment() {
    float n = hash(floor(UV*vec2(320.0,240.0))+floor(TIME*24.0));
    vec3 c = use_image ? texture(picture,UV).rgb : tint.rgb * mix(0.05,0.85,n);
    float scan = 0.88 + 0.12*sin(UV.y*720.0);
    ALBEDO = c*scan*brightness;
}
"""

func set_device(target: Node3D, enabled: bool) -> bool:
    var entry := entry_for(target)
    if entry.is_empty() or entry.config.get("kind") != "device": return false
    if entry.on == enabled: return true
    entry.on = enabled
    _device(entry, enabled)
    interaction_toggled.emit(target, enabled)
    return true

static func media_texture(path: String) -> Texture2D:
    if path.is_empty(): return null
    if ResourceLoader.exists(path):
        var resource = load(path)
        if resource is Texture2D: return resource
    if FileAccess.file_exists(path):
        var image := Image.load_from_file(path)
        if image != null and not image.is_empty(): return ImageTexture.create_from_image(image)
    return null

func _media_device(entry: Dictionary, enabled: bool) -> void:
    # Always restore first, including repeated previews and replacing a playlist.
    for saved in entry.materials:
        if not is_instance_valid(saved[0]): continue
        if saved[1] == -1: saved[0].material_override = saved[2]
        else: saved[0].set_surface_override_material(saved[1], saved[2])
    entry.materials.clear()
    if is_instance_valid(entry.audio):
        entry.audio.stop()
        entry.audio.queue_free()
    entry.audio = null
    entry.media_remaining = 0.0
    if not enabled: return
    var cfg: Dictionary = entry.config
    entry.media_remaining = maxf(0, float(cfg.get("play_seconds", 0)))
    if cfg.get("device_mode", "radio") != "radio":
        var screen := entry.node.get_node_or_null(NodePath(str(cfg.get("screen_path", ".")))) as MeshInstance3D
        var surface := int(cfg.get("screen_surface", 0))
        if screen != null and screen.mesh != null and surface >= 0 and surface < screen.mesh.get_surface_count():
            # Preserve global overrides as well as all per-surface overrides.
            var original_override: Material = screen.material_override
            entry.materials.append([screen, -1, original_override])
            for i in screen.mesh.get_surface_count():
                entry.materials.append([screen, i, screen.get_surface_override_material(i)])
                if original_override != null: screen.set_surface_override_material(i, original_override)
            screen.material_override = null
            var shader := Shader.new()
            shader.code = SCREEN_SHADER
            var material := ShaderMaterial.new()
            material.shader = shader
            var texture := media_texture(str(cfg.get("screen_image", "")))
            material.set_shader_parameter("use_image", cfg.get("device_mode") == "image" and texture != null)
            if texture != null: material.set_shader_parameter("picture", texture)
            material.set_shader_parameter("tint", cfg.get("color", Color(0.6,0.8,1)))
            material.set_shader_parameter("brightness", clampf(float(cfg.get("emission", 1)), 0, 4))
            screen.set_surface_override_material(surface, material)
    var playlist: Array = cfg.get("playlist", []).duplicate()
    if playlist.is_empty() and not str(cfg.get("sound", "")).is_empty(): playlist.append(cfg.sound)
    entry.playlist = playlist
    entry.track_index = 0
    _media_track(entry)

func _media_track(entry: Dictionary) -> void:
    var playlist: Array = entry.get("playlist", [])
    if not entry.on or not is_instance_valid(entry.node): return
    if playlist.is_empty() and not entry.config.get("audio_fallback", true): return
    var stream: AudioStream
    # Bound this search: a list of missing files must never loop forever.
    for _attempt in playlist.size():
        if int(entry.track_index) >= playlist.size():
            if not entry.config.get("audio_loop", true): return
            entry.track_index = 0
        stream = load_sfx(str(playlist[entry.track_index]))
        entry.track_index += 1
        if stream != null: break
    if playlist.is_empty(): stream = synthetic_static()
    if stream == null: return
    # Authored clip looping is controlled by the device, not the import flags.
    stream = stream.duplicate()
    if stream is AudioStreamMP3 or stream is AudioStreamOggVorbis: stream.loop = false
    if stream is AudioStreamWAV: stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
    var audio := AudioStreamPlayer3D.new()
    audio.stream = stream
    audio.volume_db = clampf(float(entry.config.get("audio_volume", -12)), -60, 6)
    audio.max_distance = clampf(float(entry.config.get("audio_range", 15)), 1, 100)
    entry.node.add_child(audio)
    entry.audio = audio
    audio.finished.connect(func():
        if entry.audio != audio: return
        entry.audio = null
        audio.queue_free()
        if entry.on: _media_track(entry))
    audio.play()


static func synthetic_static() -> AudioStreamWAV:
    var rate := 22050
    var bytes := PackedByteArray()
    bytes.resize(rate * 2)
    var rng := RandomNumberGenerator.new()
    rng.seed = 761
    var filtered := 0.0
    for i in rate:
        filtered = filtered * 0.35 + rng.randf_range(-1, 1) * 0.65
        bytes.encode_s16(i * 2, int(filtered * 0.6 * 32767))
    var clip := AudioStreamWAV.new()
    clip.format = AudioStreamWAV.FORMAT_16_BITS
    clip.mix_rate = rate
    clip.data = bytes
    return clip

static func synthetic_door(closing: bool) -> AudioStreamWAV:
    var rate := 22050
    var frames := int(rate * 0.45)
    var bytes := PackedByteArray()
    bytes.resize(frames * 2)
    var rng := RandomNumberGenerator.new()
    rng.seed = 44 if closing else 23
    var filtered := 0.0
    for i in frames:
        var t := float(i) / rate
        filtered = filtered * 0.7 + rng.randf_range(-1, 1) * 0.3
        var creak := sin(TAU * (180 * t + 100 * t * t)) * sin(PI * t / 0.45) * 0.2
        var u := t - (0.30 if closing else 0.015)
        var latch := 0.0
        if u >= 0: latch = (filtered * 0.8 + sin(TAU * 110 * u) * 0.5) * exp(-u * 45)
        bytes.encode_s16(i * 2, int(clampf(creak + latch, -0.9, 0.9) * 32767))
    var clip := AudioStreamWAV.new()
    clip.format = AudioStreamWAV.FORMAT_16_BITS
    clip.mix_rate = rate
    clip.data = bytes
    return clip


var inspect_layer: CanvasLayer
var inspect_pivot: Node3D
var inspect_mouse := Input.MOUSE_MODE_VISIBLE
var inspect_paused := false
func show_inspection(entry: Dictionary) -> void:
    if is_instance_valid(inspect_layer): return
    inspect_paused = get_tree().paused
    inspect_mouse = Input.mouse_mode
    inspect_layer = CanvasLayer.new()
    inspect_layer.layer = 90
    inspect_layer.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(inspect_layer)
    var panel := PanelContainer.new()
    panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    inspect_layer.add_child(panel)
    var body := VBoxContainer.new()
    panel.add_child(body)
    var heading := Label.new()
    heading.text = str(entry.config.get("label",entry.node.name)) + " · fareyle sürükle: döndür"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    body.add_child(heading)
    var container := SubViewportContainer.new()
    container.stretch = true
    container.size_flags_vertical = Control.SIZE_EXPAND_FILL
    body.add_child(container)
    var viewport := SubViewport.new()
    viewport.own_world_3d = true
    viewport.size = Vector2i(640,480)
    container.add_child(viewport)
    inspect_pivot = Node3D.new()
    viewport.add_child(inspect_pivot)
    var box := AABB()
    var first := true
    for mesh in entry.meshes:
        if not is_instance_valid(mesh) or mesh.mesh == null: continue
        var clone := MeshInstance3D.new()
        clone.mesh = mesh.mesh
        clone.material_override = mesh.material_override
        for i in mesh.mesh.get_surface_count(): clone.set_surface_override_material(i,mesh.get_surface_override_material(i))
        inspect_pivot.add_child(clone)
        clone.transform = entry.node.global_transform.affine_inverse() * mesh.global_transform
        var bounds: AABB = clone.transform * clone.get_aabb()
        box = bounds if first else box.merge(bounds)
        first = false
    var center := box.get_center()
    for child in inspect_pivot.get_children(): child.position -= center
    var camera := Camera3D.new()
    viewport.add_child(camera)
    camera.position = Vector3(0,0,maxf(box.size.length()*1.2,.5))
    camera.current = true
    var light := DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-25,-30,0)
    light.light_energy = 1.5
    viewport.add_child(light)
    var fill := OmniLight3D.new()
    fill.position = camera.position
    fill.omni_range = camera.position.z*3
    viewport.add_child(fill)
    var text := Label.new()
    text.text = entry.config.get("clue","")
    text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    text.custom_minimum_size.y = 100
    text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    body.add_child(text)
    var close := Button.new()
    close.text = "İncelemeyi bitir"
    body.add_child(close)
    close.pressed.connect(close_inspection)
    container.gui_input.connect(func(event):
        if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
            inspect_pivot.rotate_y(event.relative.x*.01)
            inspect_pivot.rotate_x(event.relative.y*.01))
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    get_tree().paused = true
func close_inspection() -> void:
    if not is_instance_valid(inspect_layer): return
    inspect_layer.queue_free()
    inspect_layer = null
    get_tree().paused = inspect_paused
    Input.mouse_mode = inspect_mouse

func _exit_tree() -> void:
    close_inspection()
