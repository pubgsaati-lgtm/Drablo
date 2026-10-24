extends RefCounted
var state
var economy
const GEMS = {'ruby':{'flat':{'physical_damage':3.0}},'sapphire':{'flat':{'max_mana':15.0}},'ember_rune':{'flat':{'fire_resistance':0.08},'proc':'emberwake'}}
const ENCHANTS = {'vigor':{'flat':{'max_hp':18.0}},'siphon':{'flat':{'life_steal':0.03,'mana_steal':0.03}},'ward':{'flat':{'cold_resistance':0.1,'poison_resistance':0.1}}}
func configure(model,service): state=model; economy=service
func apply(id: String,operation: String,material: String='') -> bool:
 if not state.bag.items.has(id): return false
 var source: Dictionary=state.bag.items[id]
 var definition=state.ITEMS[source.definition_id]
 if source.locked or not definition.kind in ['weapon','armor']: return false
 var bag=economy.staged_bag()
 if bag==null: return false
 var item: Dictionary=bag.items[id]
 var cost=0
 var inputs={}
 match operation:
  'socket':
   var count=item.affixes.filter(func(a): return a is Dictionary and a.get('id','').begins_with('socket_')).size()
   if count>=2 or not GEMS.has(material): return false
   cost=20; inputs={material:1}
   var affix: Dictionary=GEMS[material].duplicate(true); affix.id='socket_'+material; affix.title='Soket: '+state.ITEMS[material].title
   item.affixes.append(affix)
  'upgrade':
   var rank=0
   for affix in item.affixes:
    if affix is Dictionary and affix.get('id')=='upgrade': rank=int(affix.get('rank',0))
   if rank>=5: return false
   rank+=1; cost=25*rank; inputs={'iron_ore':rank}
   item.affixes=item.affixes.filter(func(a): return not(a is Dictionary and a.get('id')=='upgrade'))
   item.affixes.append({'id':'upgrade','title':'İşlenmiş +'+str(rank),'rank':rank,'flat':{'physical_damage' if definition.kind=='weapon' else 'armor':rank*2.0}})
  'enchant':
   if not ENCHANTS.has(material): return false
   cost=40; inputs={'arcane_dust':1}
   item.affixes=item.affixes.filter(func(a): return not(a is Dictionary and a.get('id')=='enchantment'))
   var affix: Dictionary=ENCHANTS[material].duplicate(true); affix.id='enchantment'; affix.title='Efsun: '+material
   item.affixes.append(affix)
  'purify':
   if definition.curse_modifiers.is_empty() or item.affixes.any(func(a): return a is Dictionary and a.get('id')=='purified'): return false
   if not state.quest_flags.get('knowledge',{}).get('ancient_seals',false): return false
   cost=75; inputs={'medicine':1,'arcane_dust':1}
   item.affixes.append({'id':'purified','title':'Lanet arındırıldı'})
  _: return false
 if state.gold<cost: return false
 for input in inputs:
  if not economy.remove_from(bag,input,int(inputs[input])): return false
 economy.commit(bag,-cost)
 state.hp=minf(state.hp,state.max_hp()); state.mana=minf(state.mana,state.max_mana()); state.stamina=minf(state.stamina,state.stats().max_stamina)
 return true
