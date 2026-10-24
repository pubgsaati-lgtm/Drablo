extends RefCounted

static func detects(origin: Vector2, facing: Vector2, target: Vector2, sight: float, light: float, noise: float, crouched: bool, invisible: bool) -> bool:
	var offset := target - origin
	var distance := offset.length()
	if distance <= 36: return true
	if distance < 220 * clampf(noise, 0, 1): return true
	if invisible: return false
	var visible_range := sight * clampf(light, 0.2, 1.0) * (0.4 if crouched else 1.0)
	return distance <= visible_range and (distance <= 80 or facing.normalized().dot(offset.normalized()) >= 0.25)
