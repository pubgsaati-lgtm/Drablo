extends Control
## Grid presentation; all mutations are validated by the inventory model.
signal item_activated(id: String)
signal selected(id: String)
signal changed
const CELL := 60
const INSET := 10
const ItemText = preload("res://scenes/ui/item_text.gd")
var inventory: RefCounted
var item_resources: Dictionary = {}
var selected_id := ""
var item_buttons: Dictionary = {}

class ItemButton extends Button:
	var bag: Control
	func _get_drag_data(at_position: Vector2) -> Variant:
		return bag._get_drag_data(position + at_position)
	func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
		return bag._can_drop_data(position + at_position, data)
	func _drop_data(at_position: Vector2, data: Variant) -> void:
		bag._drop_data(position + at_position, data)

func _init():
	custom_minimum_size = Vector2(620, 260)
	mouse_filter = Control.MOUSE_FILTER_STOP

func setup(model: RefCounted, resources: Dictionary) -> void:
	inventory = model
	item_resources = resources
	custom_minimum_size = Vector2(inventory.width * CELL + INSET * 2, inventory.height * CELL + INSET * 2)
	refresh()

func _draw():
	if inventory == null: return
	for y in range(inventory.height):
		for x in range(inventory.width):
			var rect = Rect2(INSET + x * CELL, INSET + y * CELL, CELL - 2, CELL - 2)
			draw_rect(rect, Color("171921"))
			draw_rect(rect, Color("44414a"), false)

func _value(definition_id: String, key: String, fallback: Variant) -> Variant:
	var resource: Variant = item_resources.get(definition_id)
	if resource is Dictionary:
		return resource.get(key, fallback)
	if resource is Object:
		var value: Variant = resource.get(key)
		return fallback if value == null else value
	return fallback

func _style(tint: Color, locked: bool, active: bool) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = tint.darkened(0.82)
	style.border_color = Color("d9b969") if locked else (Color.WHITE if active else tint.darkened(0.15))
	style.set_border_width_all(3 if locked or active else 1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 3
	style.content_margin_right = 3
	return style

func refresh() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	item_buttons.clear()
	if inventory == null: return
	if not inventory.items.has(selected_id): selected_id = ""
	for id in inventory.items:
		var item: Dictionary = inventory.items[id]
		if item.location != "bag": continue
		var button = ItemButton.new()
		button.bag = self
		var icon: Variant = _value(item.definition_id, "icon", null)
		if icon is Texture2D:
			button.icon = icon
			button.expand_icon = true
			button.add_theme_constant_override("icon_max_width", 32)
		button.name = "Item_" + id
		var title: String = str(_value(item.definition_id, "title", item.definition_id))
		var tint: Color = _value(item.definition_id, "tint", Color("b4aba0"))
		if item.has("rarity"): tint = ItemText.COLORS[ItemText.rarity(item)]
		button.text = title + ("\n×%d" % item.quantity if item.quantity > 1 else "") + ("\n🔒" if item.locked else "")
		button.tooltip_text = "%s\nDayanıklılık: %.0f\nSürükle: taşı · Sağ tık: kullan/kuşan" % [title, item.durability]
		if item_resources.get(item.definition_id) is Resource: button.tooltip_text = ItemText.describe(item, item_resources[item.definition_id])
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.clip_text = true
		button.add_theme_font_size_override("font_size", 12)
		button.add_theme_color_override("font_color", tint.lightened(0.3))
		button.add_theme_stylebox_override("normal", _style(tint, item.locked, selected_id == id))
		button.add_theme_stylebox_override("hover", _style(tint.lightened(0.25), item.locked, true))
		button.add_theme_stylebox_override("pressed", _style(tint, item.locked, true))
		button.position = Vector2(INSET + item.x * CELL + 1, INSET + item.y * CELL + 1)
		button.size = Vector2(inventory.dimensions(item) * CELL) - Vector2(4,4)
		button.pressed.connect(_select.bind(id))
		button.gui_input.connect(_item_input.bind(id))
		add_child(button)
		item_buttons[id] = button
	queue_redraw()

func _select(id: String):
	selected_id = id
	selected.emit(id)
	refresh()

func _item_input(event: InputEvent, id: String):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_select(id)
		item_activated.emit(id)
		accept_event()

func _cell(at_position: Vector2) -> Vector2i:
	return Vector2i(floori((at_position.x - INSET) / CELL), floori((at_position.y - INSET) / CELL))

func _get_drag_data(at_position: Vector2) -> Variant:
	if inventory == null: return null
	var cell = _cell(at_position)
	for id in inventory.items:
		var item: Dictionary = inventory.items[id]
		if item.location != "bag" or item.locked: continue
		if Rect2i(Vector2i(item.x, item.y), inventory.dimensions(item)).has_point(cell):
			if get_viewport().gui_is_dragging():
				var preview = Label.new()
				preview.text = str(_value(item.definition_id, "title", item.definition_id))
				preview.modulate = Color(1,1,1,0.8)
				set_drag_preview(preview)
			return {"grid_bag":self, "id":id, "offset":cell - Vector2i(item.x, item.y)}
	return null

func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
	if inventory == null or not data is Dictionary or data.get("grid_bag") != self or not data.get("id") is String or not data.get("offset") is Vector2i:
		return false
	var id: String = data.id
	if not inventory.items.has(id): return false
	var item: Dictionary = inventory.items[id]
	if item.locked or item.location != "bag": return false
	var cell: Vector2i = _cell(at_position) - data.offset
	return inventory.can_place(item, cell.x, cell.y, id)

func _drop_data(at_position: Vector2, data: Variant) -> void:
	if not _can_drop_data(at_position, data): return
	var cell: Vector2i = _cell(at_position) - data.offset
	if inventory.move_item(data.id, cell.x, cell.y, inventory.items[data.id].rotated):
		selected_id = data.id
		refresh()
		selected.emit(selected_id)
		changed.emit()
