extends SceneTree
const Registry=preload('res://systems/character/class_registry.gd')
const Data=preload('res://addons/drablo_toolkit/class_editor_data.gd')
const State=preload('res://systems/character/game_state.gd')
var failures:=0
func check(ok:bool,label:String):
	print(('PASS: ' if ok else 'FAIL: ')+label)
	if not ok: failures+=1
func _initialize(): call_deferred('run')
func run():
	var path='res://data/classes/custom.json'
	var had=FileAccess.file_exists(path)
	var original=FileAccess.get_file_as_bytes(path) if had else PackedByteArray()
	var had_backup=FileAccess.file_exists(path+'.bak')
	var backup=FileAccess.get_file_as_bytes(path+'.bak') if had_backup else PackedByteArray()
	var entry={'id':'qa_authored','title':'QA','description':'Authored class','weapon':'rust_sword','attack_type':'melee','caster':false,'icon':'','starting_attributes':{'strength':18,'dexterity':11,'vitality':12,'intelligence':8,'wisdom':9,'willpower':13,'endurance':14,'luck':7},'passive_modifiers':{'flat':{'max_hp':25}},'starter_items':[{'id':'potion','quantity':1}]}
	check(Registry.valid_entry(entry),'authored class accepted')
	check(Data.save_entry(entry,true).ok,'authored class saves')
	var state=State.new(); state.new_character('Test','qa_authored')
	check(state.attributes==entry.starting_attributes,'all eight authored attributes applied')
	check(state.max_hp()==135 and state.hp==135,'class passive affects initial and derived HP')
	check(state.inventory.has('potion') and state.equipment=='rust_sword','starter bag items and weapon applied')
	var extended=entry.duplicate(true)
	var icon_path='res://.test-output/class_authoring_icon.tres'
	var icon=GradientTexture2D.new(); icon.gradient=Gradient.new()
	ResourceSaver.save(icon,icon_path)
	extended.icon=icon_path
	extended.starter_items.append({'id':'iron_helm','quantity':1,'slot':'head'})
	check(Registry.valid_entry(extended),'texture icon and valid armor slot accepted')
	check(Data.save_entry(extended,true).ok,'extended starter gear saves')
	state.new_character('Armored','qa_authored')
	check(not state.bag.equipment.head.is_empty() and state.bag.items[state.bag.equipment.head].definition_id=='iron_helm','authored starter armor equipped')
	var editor=preload('res://addons/drablo_toolkit/class_editor.gd').new(); root.add_child(editor)
	editor.fill(entry)
	check(JSON.parse_string(JSON.stringify(editor.collect()))==JSON.parse_string(JSON.stringify(entry)),'class editor roundtrip preserves authored fields')
	editor.free()
	var invalid=entry.duplicate(true); invalid.starting_attributes.strength=1.5
	check(not Registry.valid_entry(invalid),'fractional attribute rejected')
	invalid=entry.duplicate(true); invalid.passive_modifiers={'flat':{'unknown':1}}
	check(not Registry.valid_entry(invalid),'unknown class passive rejected')
	invalid=entry.duplicate(true); invalid.starter_items=[{'id':'potion','quantity':100000}]
	check(not Registry.valid_entry(invalid),'unfittable starter stack rejected')
	invalid=entry.duplicate(true); invalid.icon='res://project.godot'
	check(not Registry.valid_entry(invalid),'non texture icon rejected')
	invalid=entry.duplicate(true); invalid.weapon='potion'
	check(not Registry.valid_entry(invalid),'consumable primary weapon remains rejected')
	state.new_character('Old','warrior')
	check(state.strength==10 and state.max_hp()==100 and state.inventory.is_empty(),'builtin starting values unchanged')
	if had:
		var file=FileAccess.open(path,FileAccess.WRITE); file.store_buffer(original); file.close()
	else: DirAccess.remove_absolute(path)
	if had_backup:
		var file=FileAccess.open(path+'.bak',FileAccess.WRITE); file.store_buffer(backup); file.close()
	else: DirAccess.remove_absolute(path+'.bak')
	DirAccess.remove_absolute(icon_path)
	quit(1 if failures else 0)
