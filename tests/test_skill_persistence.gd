extends SceneTree
var failures := 0
func check(ok: bool,label: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures += 1
func _initialize() -> void:
	var book = load("res://systems/skills/skill_book.gd").new()
	book.learn("cleave",1,1)
	book.cast("cleave",100,100)
	book.tick(0.5)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(book.to_dict()))
	var restored = load("res://systems/skills/skill_book.gd").new()
	check(restored.restore(saved,1,1),"cooldown snapshot accepted")
	check(restored.cooldowns.get("cleave",0) == 1.5 and not restored.cast("cleave",100,100).ok,"reload preserves remaining cooldown")
	restored.tick(1.5)
	check(restored.cast("cleave",100,100).ok,"remaining cooldown expires normally")
	var before: Dictionary = restored.to_dict()
	for value in ["bad",[],null,-1,999,INF]:
		check(not restored.restore({"ranks":{"cleave":1},"cooldowns":{"cleave":value}},1,1),"invalid cooldown rejected: "+str(value))
		check(restored.to_dict() == before,"rejection atomic")
	check(not restored.restore({"ranks":{"cleave":1},"cooldowns":{"unknown":1}},1,1),"unknown cooldown ID rejected")
	check(restored.restore({"ranks":{"cleave":1}},1,1) and restored.cooldowns.is_empty(),"older snapshot without cooldowns supported")
	book.respec()
	check(restored.restore(book.to_dict(),1,1) and restored.cooldowns.get("cleave",0) == 1.5,"respec reload cannot erase active cooldown")
	quit(1 if failures else 0)
