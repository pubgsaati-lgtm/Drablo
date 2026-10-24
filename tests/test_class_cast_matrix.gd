extends SceneTree
const State=preload("res://systems/character/game_state.gd")
const Runtime=preload("res://systems/skills/skill_runtime.gd")
class Fighter extends CharacterBody2D:
	var facing:=Vector2.RIGHT
	var hp:=10000.0
	var max_health:=10000.0
	var dead:=false
	var is_boss:=false
	var is_player:=false
	var spawn_id:=""
	var statuses: Dictionary={}
	var shield:=0.0
	var shield_time:=0.0
	var knockback:=Vector2.ZERO
	var definition=preload("res://systems/ai/enemy_definition.gd").new()
	func take_damage(amount: float,_direction: Vector2) -> void: hp=maxf(0,hp-amount)
class Arena extends Node2D:
	var enemies:Array=[]
	var player
	var actions:Array=[]
	func refresh_companions() -> void: pass
	func can_class_action(_action:String,_effect:Dictionary,_actor)->bool: return true
	func perform_class_action(action:String,_effect:Dictionary,_actor)->bool:
		actions.append(action)
		return true
var failures:=0
var casts:=0
func _initialize()->void: call_deferred("run")
func run()->void:
	for entry in preload("res://systems/character/class_registry.gd").entries():
		var catalog=preload("res://systems/skills/skill_book.gd").new(entry.id).catalog
		for id in catalog:
			if catalog[id].passive: continue
			var state=State.new(); state.new_character("Matrix",entry.id); state.level=100; state.skill_points=100
			for key in state.skills.catalog: state.learn_skill(key)
			state.hp=state.max_hp()*0.7; state.mana=state.max_mana(); state.stamina=state.stats().max_stamina
			state.skills.resources={"rage":100.0,"focus":100.0,"spirit":100.0}
			state.party.recruit("guard","ally"); state.party.damage_member("ally",40)
			state.party.recruit("wolf","fallen"); state.party.damage_member("fallen",1000)
			var arena=Arena.new(); root.add_child(arena)
			var actor=Fighter.new(); arena.add_child(actor); actor.is_player=true; arena.player=actor; actor.hp=state.hp
			actor.statuses={"poison":{"remaining":20.0,"power":1.0},"fear":{"remaining":20.0,"power":0.0}}
			for i in range(5):
				var enemy=Fighter.new(); enemy.position=Vector2(40+i*20,0); enemy.spawn_id="target_"+str(i); enemy.dead=i>=3
				if i==4: enemy.definition.corpse_kind='mage'
				arena.add_child(enemy); arena.enemies.append(enemy)
			var runtime=Runtime.new(); actor.add_child(runtime); runtime.configure(actor,arena,state); runtime.set_physics_process(false)
			if catalog[id].required_form!="": runtime.apply_effect({"type":"form","form":catalog[id].required_form,"duration":30.0,"modifiers":{}})
			if catalog[id].requires_stealth: runtime.apply_effect({"type":"stealth","duration":30.0,"power":0.5})
			if not runtime.cast(id):
				print("FAIL: live cast ",id); failures+=1
			else:
				casts+=1
				runtime._physics_process(0.5)
			arena.free()
		print("Class runtime executed: ",entry.id)
	print("ACTIVE_CASTS=",casts," FAILURES=",failures)
	quit(1 if failures else 0)
