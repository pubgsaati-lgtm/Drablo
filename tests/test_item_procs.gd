extends SceneTree
var failures:=0
func check(ok:bool,label:String):
	print(('PASS: ' if ok else 'FAIL: ')+label)
	if not ok: failures+=1
func _initialize(): call_deferred('run')
func run():
	var state=preload('res://systems/character/game_state.gd').new(); state.new_character('Procs')
	var world=load('res://scenes/world/world.tscn').instantiate(); world.state=state; root.add_child(world); world.set_process(false)
	for enemy in world.enemies: enemy.set_physics_process(false); enemy.position=Vector2(1000,1000)
	var primary=world.enemies[0]; var secondary=world.enemies[1]
	primary.position=world.player.position+Vector2(40,0); secondary.position=primary.position+Vector2(60,0)
	primary.hp=1000; primary.max_health=1000; secondary.hp=1000; secondary.max_health=1000
	primary.definition=primary.definition.duplicate(true); primary.definition.armor=0
	secondary.definition=secondary.definition.duplicate(true); secondary.definition.resistances={}
	var weapon=state.bag.items[state.bag.equipment.main_hand]
	weapon.affixes=[{'proc':'emberwake'},{'proc':'storm_echo'},{'proc':'storm_echo'}]
	var helper=preload('res://systems/combat/item_procs.gd')
	helper.apply(world.player,primary,20)
	check(primary.statuses.has('burn') and primary.statuses.burn.power==3,'emberwake applies burn to actual enemy')
	check(secondary.hp==994,'storm echo damages nearest enemy once without recursion')
	var hp_before=primary.hp; primary._physics_process(0.25)
	check(primary.hp<hp_before,'applied burn ticks actual damage')
	var before=secondary.hp; helper.apply(world.player,primary,0)
	check(secondary.hp==before,'zero damage never triggers effects')
	weapon.durability=0; helper.apply(world.player,primary,20)
	check(secondary.hp==before,'broken gear cannot proc')
	weapon.durability=100; primary.statuses.clear()
	var projectile=preload('res://systems/combat/projectile.gd').new(); world.add_child(projectile); projectile.initialize(world,world.player,Vector2.RIGHT,20,400,500)
	projectile.hit_target(primary)
	check(primary.statuses.has('burn') and secondary.hp<before,'real projectile forwards item hit')
	projectile.free(); primary.statuses.clear(); before=secondary.hp
	world.player.skill_runtime.damage_target(primary,1,true,'physical')
	check(primary.statuses.has('burn') and secondary.hp<before,'real skill forwards item hit')
	primary.statuses.clear(); world.player.facing=Vector2.RIGHT
	world.player.attack(false); world.player.impact()
	check(primary.statuses.has('burn'),'real melee forwards item hit')
	world.free(); quit(1 if failures else 0)
