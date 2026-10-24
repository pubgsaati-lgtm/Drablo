extends RefCounted
static func authoring_defaults() -> Dictionary:
	var attributes := {}
	for key in preload('res://systems/attributes/stat_calculator.gd').ATTRIBUTES: attributes[key]=10
	return {'starting_attributes':attributes,'passive_modifiers':{},'icon':'','starter_items':[]}
static func entries() -> Array:
	var rows := [
		["warrior","Savaşçı","Kılıç ustalığı, siper ve savaş emirleri.","rust_sword","melee",false],
		["barbarian","Barbar","Öfke biriktiren ağır darbeler ve kanlı hücumlar.","iron_sword","melee",false],
		["paladin","Paladin","Kutsal auralar, arındırma ve koruyucu yeminler.","rust_sword","melee",true],
		["dark_knight","Kara Şövalye","Yaşam emen lanetler ve bedeli kan olan güç.","iron_sword","melee",true],
		["assassin","Suikastçı","Gizlilik, zehir ve doğru anda yapılan ölümcül saldırı.","rust_sword","melee",false],
		["rogue","Haydut","Hırsızlık, kilitler, tuzaklar ve kirli dövüş.","rust_sword","melee",false],
		["archer","Okçu","Odak biriktiren atışlar ve farklı ok uçları.","hunting_bow","ranged",false],
		["hunter","Avcı","Kapanlar, yay ve hayvan yoldaşlarla avlanma.","hunting_bow","ranged",false],
		["mage","Büyücü","Ateş, buz ve yıldırımın farklı savaş kuralları.","bone_staff","ranged",true],
		["elementalist","Elementalist","Fırtına, taş ve element dönüşümleri.","bone_staff","ranged",true],
		["necromancer","Necromancer","Cesetler, kemik büyüleri ve ölü hizmetkârlar.","bone_staff","ranged",true],
		["shaman","Şaman","Totem bölgeleri, ruh birikimi ve doğa şifası.","bone_staff","ranged",true],
		["druid","Druid","Kurt ve ayı biçimleri, kökler ve yenilenme.","bone_staff","melee",true],
		["priest","Rahip","Şifa, arındırma ve kutsal koruma alanları.","bone_staff","ranged",true],
		["plague_doctor","Veba Doktoru","Zehirli bulutlar, panzehir ve deneysel karışımlar.","bone_staff","ranged",true],
		["blood_mage","Kan Büyücüsü","Can harcayan ritüeller, kan emme ve kurban bölgeleri.","bone_staff","ranged",true],
		["monk","Savaş Keşişi","Ruh üreten yakın dövüş ve odaklanmış nefes teknikleri.","unarmed","melee",false],
		["witch","Cadı","Lanetler, iksirler ve büyülü ayin çemberleri.","bone_staff","ranged",true],
		["guardian","Muhafız","Siper, alan kontrolü ve yoldaşları koruyan duruşlar.","rust_sword","melee",false],
		["spirit_caller","Ruh Çağırıcı","Astral beden, ruh bağları ve yankılanan totemler.","bone_staff","ranged",true]
	]
	var result: Array = []
	for row in rows: result.append({"id":row[0],"title":row[1],"description":row[2],"weapon":row[3],"attack_type":row[4],"caster":row[5]})
	if FileAccess.file_exists("res://data/classes/custom.json"):
		var parsed=JSON.parse_string(FileAccess.get_file_as_string("res://data/classes/custom.json"))
		var custom=parsed.get("classes",[]) if parsed is Dictionary else parsed
		if custom is Array:
			for entry in custom:
				if not valid_entry(entry): continue
				result=result.filter(func(old): return old.id!=entry.id)
				result.append(entry.duplicate(true))
	for entry in result:
		for key in authoring_defaults():
			if not entry.has(key): entry[key]=authoring_defaults()[key]
	return result
static func get_definition(id: String) -> Dictionary:
	for entry in entries():
		if entry.id == id: return entry
	return {}
static func has_class(id: String) -> bool: return not get_definition(id).is_empty()
static func valid_entry(entry: Variant) -> bool:
	if not entry is Dictionary or not entry.has_all(["id","title","description","weapon","attack_type","caster"]): return false
	var validator=preload("res://systems/skills/skill_definition.gd")
	if not validator.safe_id(entry.id) or not validator.safe_id(entry.weapon): return false
	if not entry.title is String or entry.title.is_empty() or entry.title.length()>100 or not entry.description is String or entry.description.length()>2000: return false
	if not entry.attack_type in ["melee","ranged"] or not entry.caster is bool: return false
	var attributes=entry.get('starting_attributes',authoring_defaults().starting_attributes)
	if not attributes is Dictionary or attributes.size()!=8: return false
	for key in preload('res://systems/attributes/stat_calculator.gd').ATTRIBUTES:
		var value=attributes.get(key)
		if not validator.finite_number(value) or value<0 or value>10000 or value!=floor(float(value)): return false
	if not validator.valid_modifiers(entry.get('passive_modifiers',{})): return false
	var icon=entry.get('icon','')
	if not icon is String: return false
	if not icon.is_empty():
		if not icon.begins_with('res://') or '..' in icon or not ResourceLoader.exists(icon) or not load(icon) is Texture2D: return false
	var path: String = "res://data/items/"+entry.weapon+".tres"
	if not ResourceLoader.exists(path): return false
	var item = load(path)
	if not (item is Resource and item.get_script() == preload("res://systems/inventory/item_definition.gd") and item.kind == "weapon" and (item.slots.is_empty() or "main_hand" in item.slots)): return false
	return valid_starters(entry,item)
static func valid_starters(entry: Dictionary,weapon: Resource) -> bool:
	var starters=entry.get('starter_items',[])
	if not starters is Array or starters.size()>40: return false
	var definitions={weapon.id:item_shape(weapon)}
	for row in starters:
		if not row is Dictionary or not row.get('id') is String or not preload('res://systems/skills/skill_definition.gd').safe_id(row.id): return false
		var quantity=row.get('quantity',1)
		if not (quantity is int or quantity is float) or not is_finite(float(quantity)) or quantity<1 or quantity!=floor(float(quantity)): return false
		var path='res://data/items/'+row.id+'.tres'
		if not ResourceLoader.exists(path): return false
		var item=load(path)
		if not item is Resource or item.get_script()!=preload('res://systems/inventory/item_definition.gd') or quantity>item.max_stack: return false
		if row.has('slot') and (not row.slot is String or row.slot=='main_hand' or not row.slot in item.slots): return false
		definitions[row.id]=item_shape(item)
	var grid=preload('res://systems/inventory/grid_inventory.gd').new(definitions)
	var primary=grid.add_item(weapon.id)
	if primary.is_empty() or not grid.equip(primary,'main_hand'): return false
	var used_slots: Array=[]
	for row in starters:
		var id=grid.add_item(row.id,int(row.get('quantity',1)))
		if id.is_empty(): return false
		if row.has('slot'):
			if row.slot in used_slots or not grid.equip(id,row.slot): return false
			used_slots.append(row.slot)
	return true
static func item_shape(item: Resource) -> Dictionary:
	return {'width':item.width,'height':item.height,'max_stack':item.max_stack,'slots':item.slots if not item.slots.is_empty() else (['main_hand'] if item.kind=='weapon' else []),'rarity':item.rarity,'unique_effect':item.unique_effect}
