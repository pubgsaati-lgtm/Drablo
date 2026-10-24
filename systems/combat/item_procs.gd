extends RefCounted
static func apply(source: Node2D,target: Node2D,amount: float) -> void:
	if not is_instance_valid(source) or not is_instance_valid(target) or not is_finite(amount) or amount<=0 or source.get('is_player')!=true: return
	var state=source.get('state'); var world=source.get('world')
	if state==null or world==null: return
	var effects: Array=[]
	for id in state.bag.equipment.values():
		if not state.bag.items.has(id) or state.bag.items[id].durability<=0: continue
		var instance=state.bag.items[id]
		var definition=state.ITEMS[instance.definition_id]
		if definition.unique_effect in ['emberwake','storm_echo'] and not definition.unique_effect in effects: effects.append(definition.unique_effect)
		for affix in instance.affixes:
			if affix is Dictionary and affix.get('proc','') in ['emberwake','storm_echo'] and not affix.proc in effects: effects.append(affix.proc)
	if 'emberwake' in effects and target.get('dead')!=true and target.get('statuses') is Dictionary:
		var old: Dictionary=target.statuses.get('burn',{})
		target.statuses.burn={'remaining':maxf(3,float(old.get('remaining',0))),'power':maxf(amount*0.15,float(old.get('power',0)))}
	if 'storm_echo' in effects:
		var closest: Node2D=null; var distance:=180.0
		for enemy in world.enemies:
			if not is_instance_valid(enemy) or enemy==target or enemy.get('dead')==true: continue
			var gap=target.global_position.distance_to(enemy.global_position)
			if gap<distance: closest=enemy; distance=gap
		if closest!=null:
			# Secondary damage never calls the source's hit hooks: no recursive procs/steal.
			if closest.has_method('take_elemental_damage'): closest.take_elemental_damage(amount*0.3,target.global_position.direction_to(closest.global_position),'lightning')
			else: closest.take_damage(amount*0.3,target.global_position.direction_to(closest.global_position))
