extends SceneTree
class Fighter extends CharacterBody2D:
	var facing := Vector2.RIGHT
	var dead := false
	var hp := 1000.0
	var max_health := 1000.0
	var knockback := Vector2.ZERO
	var statuses := {}
	var shield := 0.0
	var shield_time := 0.0
	var spawn_id := ""
	var is_boss := false
	var is_player := false
	var definition = load("res://systems/ai/enemy_definition.gd").new()
	func take_damage(amount: float,_direction: Vector2) -> void: hp = maxf(0,hp-amount)
class Arena extends Node2D:
	var enemies: Array = []
	var player
	var refreshed := 0
	func refresh_companions() -> void: refreshed += 1
var failures := 0
func check(ok: bool,label: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures += 1
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var state = load("res://systems/character/game_state.gd").new()
	state.new_character("Caster","necromancer")
	state.level = 100; state.skill_points = 100; state.mana = 999; state.stamina = 999
	for id in state.skills.catalog: state.learn_skill(id)
	var arena = Arena.new()
	root.add_child(arena)
	var actor = Fighter.new()
	actor.is_player = true
	arena.add_child(actor); arena.player = actor
	var runtime = load("res://systems/skills/skill_runtime.gd").new()
	actor.add_child(runtime)
	runtime.configure(actor,arena,state); runtime.set_physics_process(false)
	var mana: float = state.mana
	check(not runtime.cast("raise_servant") and state.mana == mana and not state.skills.cooldowns.has("raise_servant"),"no corpse preflight spends nothing")
	check(not runtime.cast("death_march") and state.mana == mana,"no party preflight spends nothing")
	var no_corpse = Fighter.new()
	no_corpse.dead = true; no_corpse.spawn_id = "specter_ordinary"; no_corpse.definition.corpse_kind = "none"
	arena.add_child(no_corpse); arena.enemies.append(no_corpse)
	check(not runtime.cast("raise_servant") and state.mana == mana and state.party.used_corpses.is_empty(),"ordinary corpse_kind none cannot be raised or charged")
	check(not runtime.cast("corpse_bomb") and state.mana == mana and not state.skills.cooldowns.has("corpse_bomb"),"corpse_kind none cannot explode or consume resources")
	arena.enemies.erase(no_corpse); no_corpse.free()
	var corpse = Fighter.new()
	corpse.dead = true; corpse.spawn_id = "corpse_one"; corpse.position = Vector2(20,0)
	arena.add_child(corpse); arena.enemies.append(corpse)
	check(not runtime.cast("bone_company") and state.mana == mana,"two summon preflight needs two available corpses")
	check(runtime.cast("raise_servant") and state.mana == mana-25 and state.party.members.size() == 1,"raising consumes exact mana and creates party member")
	check(state.party.used_corpses.has("corpse_one") and not corpse.visible,"raised corpse consumed once and hidden")
	state.skills.tick(10)
	mana = state.mana
	check(not runtime.cast("raise_servant") and state.mana == mana,"used corpse cannot be raised again")
	var target = Fighter.new()
	target.position = Vector2(45,0)
	arena.add_child(target); arena.enemies.append(target)
	var second = Fighter.new()
	second.dead = true; second.spawn_id = "corpse_two"; second.position = Vector2(30,0)
	arena.add_child(second); arena.enemies.append(second)
	check(runtime.cast("corpse_bomb") and target.hp < 1000 and state.party.used_corpses.has("corpse_two"),"corpse explosion damages enemies and consumes corpse")
	state.hp = 20
	var health: float = target.hp
	check(runtime.cast("soul_siphon") and state.hp > 20 and target.hp < health,"drain heals from damage")
	state.party.members[0].hp = 10
	check(runtime.cast("mend_dead") and state.party.members[0].hp > 10,"party heal affects real roster")
	check(runtime.cast("death_march") and state.party.members[0].damage_bonus > 0,"summon buff stored on roster")
	check(runtime.cast("dread_circle") and target.statuses.has("fear"),"fear status applied")
	actor.facing = Vector2.ZERO
	mana = state.mana
	check(not runtime.cast("bone_shard") and state.mana == mana and not state.skills.cooldowns.has("bone_shard"),"invalid projectile direction spends nothing")
	actor.facing = Vector2.RIGHT
	var children := arena.get_child_count()
	check(runtime.cast("bone_shard") and arena.get_child_count() == children+1,"projectile skill creates real projectile")
	for child in arena.get_children():
		if child.get_script() == load("res://systems/combat/projectile.gd"): child.free()
	state.new_character("Hunter","hunter")
	state.level = 100; state.skill_points = 100; state.mana = 999; state.stamina = 999
	for id in state.skills.catalog: state.learn_skill(id)
	check(runtime.cast("snare_trap"),"hunter trap casts")
	runtime._physics_process(0.4)
	check(target.statuses.has("stun") and runtime.traps.is_empty(),"armed trap triggers status and removes itself")
	runtime.apply_effect({"type":"trap","power":1.0,"radius":100.0,"duration":0.1,"status":"poison"})
	health = target.hp
	runtime._physics_process(0.5)
	check(target.hp == health and runtime.traps.is_empty(),"expired trap cannot trigger damage")
	for i in range(2): runtime.apply_effect({"type":"trap","power":1.0,"radius":100.0,"duration":8.0,"status":"slow"})
	health = target.hp
	runtime._physics_process(0.4)
	check(is_equal_approx(target.hp, health-state.damage()*2) and runtime.traps.is_empty() and target.statuses.has("freeze"),"multiple traps processed without mutation skips")
	for i in range(12): runtime.apply_effect({"type":"trap","power":1.0,"radius":10.0,"duration":8.0,"status":"stun"})
	mana = state.mana
	check(not runtime.cast("poison_snare") and state.mana == mana and not state.skills.cooldowns.has("poison_snare"),"trap cap preflight spends nothing")
	actor.statuses.freeze = {"remaining":0.1,"power":0.5}
	actor.dead = true
	health = target.hp
	runtime._physics_process(0.5)
	check(target.hp == health and runtime.traps.is_empty(),"dead caster traps cleared without damage")
	check(not actor.statuses.has("freeze"),"player elemental statuses expire under one timer owner")
	arena.free()
	quit(1 if failures else 0)
