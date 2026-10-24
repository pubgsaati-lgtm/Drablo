extends SceneTree
var failures := 0
func check(value: bool, label: String) -> void:
	print(("PASS: " if value else "FAIL: ") + label)
	if not value: failures += 1
func _initialize() -> void:
	if not ResourceLoader.exists("res://systems/party/party_state.gd"):
		check(false, "party model exists")
		quit(1)
		return
	var party = load("res://systems/party/party_state.gd").new()
	check(party.recruit("skeleton", "bones_1"), "raise eligible skeleton")
	check(not party.recruit("skeleton", "bones_1"), "one corpse cannot create two minions")
	check(party.recruit("wolf", "wolf_1"), "tamed wolf joins roster")
	check(party.recruit("guard", "guard_1"), "human joins third slot")
	check(not party.recruit("wolf", "wolf_2"), "party capacity enforced")
	party.command("wait")
	check(party.order == "wait", "wait command persists")
	party.damage_member("wolf_1", 500)
	check(party.members[1].hp == 0, "companion can die")
	check(party.revive("wolf_1") and party.members[1].hp > 0, "companion revival")
	var saved: Dictionary = party.to_dict()
	var other = load("res://systems/party/party_state.gd").new()
	check(other.restore(saved) and other.to_dict() == saved, "party save round trip")
	var malformed: Dictionary = saved.duplicate(true)
	malformed.members.append(malformed.members[0].duplicate())
	check(not other.restore(malformed), "invalid duplicate roster rejected")
	quit(1 if failures else 0)
