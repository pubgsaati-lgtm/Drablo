extends Control

var fraction := 1.0
var tint := Color(0.7, 0.05, 0.08)

func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.42
	draw_circle(center, radius + 6, Color(0.08, 0.07, 0.06))
	draw_arc(center, radius + 4, 0, TAU, 80, Color(0.47, 0.36, 0.2), 3)
	draw_circle(center, radius, tint.darkened(0.8))
	# Horizontal slices keep the liquid level tied to its actual value.
	for y in range(int(-radius), int(radius)):
		if y < radius - 2 * radius * clampf(fraction, 0, 1):
			continue
		var width := sqrt(maxf(0, radius * radius - y * y))
		draw_line(center + Vector2(-width, y), center + Vector2(width, y), tint.lightened((radius - y) / radius * 0.08), 1)
	draw_arc(center + Vector2(-5, -5), radius * 0.7, PI, PI * 1.5, 20, Color(1, 1, 1, 0.13), 3)
	# Ornate gothic metalwork and rim bolts retain a readable liquid surface.
	draw_arc(center,radius+8,0,TAU,88,Color("#17110f"),6,true)
	draw_arc(center,radius+8,0,TAU,88,Color("#a8804e"),2,true)
	for i in range(12):
		var p:=center+Vector2.from_angle(i*TAU/12.0)*(radius+8)
		draw_circle(p,2.6,Color("#221914"))
		draw_circle(p,1.35,Color("#d3a86b"))
	draw_circle(center+Vector2(-radius*.27,-radius*.37),radius*.14,Color(1,1,1,0.07))
