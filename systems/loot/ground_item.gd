extends Node2D

var item_id := "potion"
var instance_data: Dictionary = {}
var definition: Resource
var phase := 0.0
const ItemText = preload("res://scenes/ui/item_text.gd")

func _process(delta: float) -> void:
	phase += delta
	queue_redraw()

func _draw() -> void:
	var color: Color = definition.tint
	if instance_data.has("rarity"): color = ItemText.COLORS[ItemText.rarity(instance_data)]
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.5))
	draw_circle(Vector2.ZERO, 14, Color(color, 0.2))
	draw_arc(Vector2.ZERO, 12, 0, TAU, 24, color, 1)
	draw_set_transform(Vector2.ZERO)
	var y := -7 + sin(phase * 2) * 2
	if definition.kind == "weapon":
		draw_line(Vector2(-7, y + 4), Vector2(10, y - 14), color, 3)
		draw_line(Vector2(-6, y - 5), Vector2(3, y + 3), color, 3)
	else:
		draw_circle(Vector2(0, y - 5), 5, color)
		draw_rect(Rect2(-2, y - 13, 4, 5), Color(0.6, 0.5, 0.4))
	draw_string(ThemeDB.fallback_font, Vector2(-45, -30), definition.title, HORIZONTAL_ALIGNMENT_CENTER, 100, 12, color)
