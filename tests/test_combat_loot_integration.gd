extends SceneTree
var failures:=0
func check(ok:bool,label:String):
	print(('PASS: ' if ok else 'FAIL: ')+label)
	if not ok: failures+=1
func near(a:float,b:float)->bool: return absf(a-b)<0.001
func _initialize(): call_deferred('run')
func run():
	var state=preload('res://systems/character/game_state.gd').new(); state.new_character('Integration')
	var world=load('res://scenes/world/world.tscn').instantiate(); world.state=state; root.add_child(world)
	world.set_process(false); world.set_physics_process(false); world.player.set_physics_process(false); world.player.skill_runtime.set_physics_process(false)
	for actor in world.enemies: actor.set_physics_process(false)
	check(world.spawn_drop('potion',Vector2(9000,-9000)) and world.drops.back().position==Vector2(1700,-1100),'drop location clamps to save bounds')
	check(not world.spawn_drop('potion',Vector2(INF,0)),'nonfinite drop position rejected')
	var enemy=world.enemies[0]
	enemy.empowered=true; enemy.attack_stealth_bonus=0.7; enemy.windup=0.31; enemy.attack_time=0.25
	world.sync_loot()
	var record=world.region_record().enemies[enemy.spawn_id]
	check(record.empowered and near(record.attack_stealth_bonus,0.7),'pending attack flags serialized')
	enemy.empowered=false; enemy.attack_stealth_bonus=0; enemy.windup=0
	world.restore_region_enemies()
	check(enemy.empowered and near(enemy.attack_stealth_bonus,0.7) and near(enemy.windup,0.31),'pending attack semantics restored')
	record.erase('empowered'); record.erase('attack_stealth_bonus')
	world.restore_region_enemies()
	check(not enemy.empowered and enemy.windup==0 and enemy.attack_time==0,'legacy incomplete pending attack canceled')
	enemy.definition=enemy.definition.duplicate(true); enemy.definition.armor=100; enemy.definition.resistances={'fire':0.5,'curse':0.25}
	enemy.hp=1000; enemy.max_health=1000
	enemy.take_attack_damage(100,Vector2.ZERO,'physical',0)
	check(near(enemy.hp,950),'enemy physical armor mitigates actual damage')
	enemy.take_attack_damage(100,Vector2.ZERO,'physical',0.5)
	check(near(enemy.hp,950-100/1.5),'armor penetration reduces enemy effective armor')
	var before=enemy.hp; enemy.take_elemental_damage(100,Vector2.ZERO,'fire')
	check(near(before-enemy.hp,50),'enemy elemental resistance applied')
	enemy.statuses.shock={'remaining':3.0,'power':10.0}
	before=enemy.hp; enemy.take_elemental_damage(100,Vector2.ZERO,'fire')
	check(near(before-enemy.hp,57.5),'shock amplifies mitigated elemental damage')
	enemy.statuses.clear()
	state.temporary_modifiers=[{'flat':{'life_steal':0.2,'mana_steal':0.3,'armor_penetration':0.5}}]
	state.hp=20; world.player.hp=20; state.mana=0
	var expected=state.damage()/1.5
	before=enemy.hp
	world.player.skill_runtime.damage_target(enemy,1,false,'physical')
	check(near(before-enemy.hp,expected),'runtime forwards armor penetration')
	check(near(state.hp,20+expected*0.2) and near(state.mana,expected*0.3),'runtime steal based on actual post armor damage')
	state.hp=20; world.player.hp=20; state.mana=0
	var projectile=preload('res://systems/combat/projectile.gd').new(); world.add_child(projectile)
	projectile.initialize(world,world.player,Vector2.RIGHT,30,400,500,{'element':'physical'})
	before=enemy.hp; projectile.hit_target(enemy)
	check(near(before-enemy.hp,20) and near(state.hp,24) and near(state.mana,6),'projectile penetration and steals delivered once')
	projectile.hit_target(enemy)
	check(near(state.hp,24),'same projectile cannot steal twice from same target')
	projectile.free()
	while world.drops.size()<128: world.spawn_drop('potion',Vector2.ZERO)
	check(not world.spawn_drop('potion',Vector2.ZERO) and world.drops.size()==128,'ground cap rejects 129th drop')
	world.loot_generator.tables={'fixture':{'rolls':1,'gold':[3,3],'rarity_weights':[1,0,0,0,0],'entries':[{'item':'potion','weight':1}]}}
	enemy.definition.loot_table='fixture'
	enemy.take_damage(100000,Vector2.ZERO,'true')
	check(state.stash.items.size()==1 and world.drops.size()==128,'actual enemy death overflow goes to stash')
	var saved=preload('res://systems/character/game_state.gd').new()
	check(saved.restore(JSON.parse_string(JSON.stringify(state.to_dict()))),'capped loot and overflow remain saveable')
	while not state.stash.add_item('potion').is_empty(): pass
	var second=world.enemies[1]; second.definition=second.definition.duplicate(true); second.definition.loot_table='fixture'
	var gold_before=state.gold
	second.take_damage(100000,Vector2.ZERO,'true')
	check(state.gold==gold_before+3 and state.quest_flags.overflow_loot.size()==1,'full ground and stash preserve loot in overflow without conversion')
	var full_queue: Array=[]
	var fixture=state.quest_flags.overflow_loot[0]
	for i in range(8192):
		var retained=fixture.duplicate(true); retained.id="capacity_"+str(i); full_queue.append(retained)
	state.quest_flags.overflow_loot=full_queue
	check(preload('res://systems/loot/overflow_store.gd').validate_snapshot(state),'full capacity queue contains valid unique retained items')
	var third=world.enemies[2]; var defeated_before=state.defeated.size(); gold_before=state.gold
	third.take_damage(100000,Vector2.ZERO,'true')
	check(not third.dead and third.hp==1 and state.defeated.size()==defeated_before and state.gold==gold_before,'full recovery queue defers death before rewards without losing loot')
	world.free(); quit(1 if failures else 0)
