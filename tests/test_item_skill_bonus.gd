extends SceneTree
var failures=0
func check(ok: bool,label: String):
 print(('PASS: ' if ok else 'FAIL: ')+label)
 if not ok: failures+=1
func _initialize():
 var state=load('res://systems/character/game_state.gd').new(); state.new_character('Bonus'); state.level=8
 var id=state.bag.add_item('antique_blade')
 check(state.equip_instance(id) and state.equipment_skill_bonuses().get('cleave')==1,'unique equipment grants authored skill bonus')
 check(not state.skills.cast('cleave',100,100,1).ok,'bonus does not bypass learning prerequisites')
 state.skills.ranks.cleave=1
 var baseline=state.skills.catalog.cleave.effects_at(1)[0].power
 var cast=state.skills.cast('cleave',100,100,state.equipment_skill_bonuses().cleave)
 check(cast.ok and cast.effects[0].power>baseline and state.skills.ranks.cleave==1,'bonus scales actual effects without spending or modifying learned ranks')
 state.bag.items[id].durability=0
 check(state.equipment_skill_bonuses().is_empty(),'broken equipment grants no skill bonus')
 var rng=RandomNumberGenerator.new(); rng.seed=77
 var loot=load('res://systems/loot/loot_generator.gd').new(state.definitions,rng)
 var antique=loot.roll_item('antique_blade',10,0)
 check(antique.rarity==3 and antique.durability==0,'antique drops broken and retains unique rarity floor')
 state.bag.items[id].durability=100; state.ITEMS.antique_blade.skill_bonuses['weapon_mastery']=1
 state.skills.ranks.weapon_mastery=1
 var boosted=state.stats().physical_damage
 state.ITEMS.antique_blade.skill_bonuses.erase('weapon_mastery')
 check(boosted>state.stats().physical_damage,'learned passive benefits from item ranks')
 var other=load('res://systems/character/game_state.gd').new(); other.new_character('Mage','mage'); other.level=20
 check(not other.equip_instance(other.bag.add_item('antique_blade')),'class restriction rejects otherwise high-level character')
 var data=load('res://addons/drablo_toolkit/toolkit_data.gd').item_data(state.ITEMS.antique_blade)
 check(data.skill_bonuses.cleave==1,'item authoring serializes skill bonuses')
 data.skill_bonuses.cleave=INF
 check(not load('res://addons/drablo_toolkit/toolkit_data.gd').validate_item(data).is_empty(),'invalid bonus fails authoring validation')
 quit(1 if failures else 0)
