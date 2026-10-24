extends RefCounted
const MODES = ["idle", "walk", "run", "attack", "cast", "hurt", "death", "block", "dodge", "interact", "sit", "lie", "sleep"]
var mode := "idle"
var direction := 0
var remaining := 0.0
var elapsed := 0.0
func play(value: String, duration: float) -> bool:
	if not value in MODES or mode == "death" or not is_finite(duration) or duration < 0: return false
	mode = value; remaining = duration; elapsed = 0.0
	return true
func tick(delta: float, facing: Vector2, moving: bool, running: bool) -> void:
	if not is_finite(delta) or delta < 0: return
	if not facing.is_zero_approx(): direction = posmod(roundi(facing.angle() / (PI / 4)), 8)
	elapsed += delta
	if mode == "death": return
	remaining = maxf(0, remaining - delta)
	if remaining <= 0: mode = ("run" if running else "walk") if moving else "idle"
