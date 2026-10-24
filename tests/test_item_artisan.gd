extends SceneTree
var failures=0
func check(ok: bool,label: String):
 print(('PASS: ' if ok else 'FAIL: ')+label)
 if not ok: failures+=1
func _initialize():
 var state=load('res://systems/character/game_state.gd').new(); state.new_character('Artisan')
 var economy=load('res://systems/crafting/economy.gd').new(); economy.configure(state)
 var artisan=load('res://systems/inventory/item_artisan.gd').new(); artisan.configure(state,economy)
 var sword=state.bag.equipment.main_hand
 var before=state.bag.serialize().duplicate(true)
 check(not artisan.apply(sword,'upgrade') and state.bag.serialize()==before,'unfunded upgrade leaves every item untouched')
 state.gold=2000; state.bag.add_item('iron_ore',15); state.bag.add_item('ruby',3); state.bag.add_item('arcane_dust',3)
 var old_damage=state.stats().physical_damage
 check(artisan.apply(sword,'upgrade') and state.gold==1975 and economy.count('iron_ore')==14,'upgrade atomically spends gold and ore')
 check(state.stats().physical_damage>old_damage,'equipped upgrade changes actual combat damage')
 state.bag.set_locked(sword,true)
 check(not artisan.apply(sword,'socket','ruby') and economy.count('ruby')==3,'locked gear cannot be modified')
 state.bag.set_locked(sword,false)
 check(artisan.apply(sword,'socket','ruby') and artisan.apply(sword,'socket','ruby'),'two real sockets consume stones')
 var gold=state.gold
 check(not artisan.apply(sword,'socket','ruby') and state.gold==gold and economy.count('ruby')==1,'third socket rejected without payment')
 check(artisan.apply(sword,'enchant','vigor') and artisan.apply(sword,'enchant','siphon'),'enchantment can be replaced')
 check(state.bag.items[sword].affixes.filter(func(a): return a.id=='enchantment').size()==1 and state.stats().life_steal>=0.03,'replacement does not stack old enchantments')
 for i in range(4): check(artisan.apply(sword,'upgrade'),'upgrade to rank '+str(i+2))
 check(not artisan.apply(sword,'upgrade'),'rank six rejected')
 var restored=load('res://systems/character/game_state.gd').new()
 check(restored.restore(state.to_dict()) and restored.bag.items.has(sword) and restored.bag.items[sword].affixes==state.bag.items[sword].affixes,'processed equipment UUID and modifiers survive save')
 var relic=state.bag.add_item('cursed_relic'); var hp=state.max_hp()
 check(state.equip_instance(relic) and state.max_hp()==hp-25,'curse reduces actual maximum health')
 state.bag.add_item('medicine'); gold=state.gold
 check(not artisan.apply(relic,'purify') and state.gold==gold,'purification requires learned seals')
 state.quest_flags.knowledge={'ancient_seals':true}
 check(artisan.apply(relic,'purify') and state.max_hp()==hp,'purification removes curse but preserves relic benefits')
 check(not artisan.apply(relic,'purify'),'purification cannot charge twice')
 var set_state=load('res://systems/character/game_state.gd').new(); set_state.new_character('Set')
 for slot in set_state.bag.equipment:
  if slot!='main_hand': set_state.unequip_slot(slot)
 var stamina=set_state.stats().max_stamina
 for item in ['winter_boots','wool_cloak','leather_gloves']: set_state.equip_instance(set_state.bag.add_item(item))
 check(set_state.stats().max_stamina>=stamina+20,'three active set pieces grant the two-piece bonus')
 var full_hp=set_state.max_hp(); set_state.bag.items[set_state.bag.equipment.hands].durability=0
 check(set_state.max_hp()<=full_hp-30,'broken set piece disables three-piece bonus')
 quit(1 if failures else 0)
