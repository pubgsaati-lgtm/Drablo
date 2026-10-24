extends SceneTree
# Minimal headless regression checks. Visible rendering still requires Windows acceptance.
var failures := 0
func check(ok: bool, title: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + title)
	if not ok: failures += 1
func _initialize() -> void:
	var pool=load("res://systems/world/floating_pool.gd").new()
	pool.add(0.03,Vector2.ZERO)
	pool.add(0.49,Vector2.ZERO)
	check(pool.active.is_empty(),"tiny environmental damage does not render floating zero")
	pool.add(2.0,Vector2(25,30))
	check(pool.active.size()==1 and pool.active[0].amount=="2","real hits retain floating text")
	pool.add(-0.03,Vector2.ZERO)
	check(pool.active.size()==1,"tiny healing does not render zero")
	var map=load("res://scenes/ui/world_map.gd").new()
	check(map.displayed_bounds()==map.world_bounds,"expanded map keeps original bounds")
	map.compact=true
	check(map.displayed_bounds()==map.world_bounds,"compact map without player has safe fallback")
	var impact=load("res://systems/combat/impact_effect.gd").new()
	check(impact is Node2D,"projectile impact effect can be instantiated")
	impact.free()
	map.free()
	check(load("res://systems/skills/skill_presentation.gd").profile("necromancer","bone_shard",{"type":"projectile"}).glyph=="burst","spell impact visual uses burst instead of geometry spokes")
	check(ResourceLoader.exists("res://systems/animation/character_visual.gd"),"character rendering entry point remains available")
	quit(1 if failures else 0)
