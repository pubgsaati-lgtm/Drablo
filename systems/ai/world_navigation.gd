extends RefCounted

var grid := AStarGrid2D.new()
const CELL := 32.0

func _init() -> void:
	grid.region = Rect2i(-54, -35, 109, 71)
	grid.cell_size = Vector2(CELL, CELL)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()

func block_circle(at: Vector2, radius: float) -> void:
	var center := Vector2i((at / CELL).round())
	var cells := ceili((radius + 20) / CELL)
	for x in range(center.x - cells, center.x + cells + 1):
		for y in range(center.y - cells, center.y + cells + 1):
			var id := Vector2i(x, y)
			if grid.is_in_boundsv(id) and (Vector2(id) * CELL).distance_to(at) < radius + 23:
				grid.set_point_solid(id)

func nearest_open(at: Vector2) -> Vector2i:
	var id := Vector2i((at / CELL).round()).clamp(grid.region.position, grid.region.end - Vector2i.ONE)
	if not grid.is_point_solid(id): return id
	for radius in range(1, 8):
		for x in range(-radius, radius + 1):
			for y in range(-radius, radius + 1):
				var candidate := id + Vector2i(x, y)
				if grid.is_in_boundsv(candidate) and not grid.is_point_solid(candidate): return candidate
	return id

func path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var start := nearest_open(from)
	var finish := nearest_open(to)
	if grid.is_point_solid(start) or grid.is_point_solid(finish): return PackedVector2Array()
	return grid.get_point_path(start, finish, true)

func safe_position(at: Vector2) -> Vector2:
	return Vector2(nearest_open(at)) * CELL
