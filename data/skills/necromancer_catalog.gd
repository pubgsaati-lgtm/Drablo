extends RefCounted
const Definition = preload("res://systems/skills/skill_definition.gd")
## All numbers are base-rank values; SkillDefinition applies rank scaling.
static func build() -> Dictionary:
	var rows := [
		["bone_shard", "Kemik Kıymığı", "bone", 1, "", 5, 1.2, "Hedef yönüne tek bir kemik kıymığı fırlatır; uzaktan güvenli ve ucuz saldırı sağlar.", [{"type":"projectile","power":1.1,"speed":520.0,"range":520.0,"pierce":0,"element":"bone","aoe":0.0}]],
		["ossuary_mind", "Kemiklik Bilgisi", "bone", 2, "bone_shard", 0, 0, "Kemik büyülerini besleyen mana havuzunu büyütür ve büyü hasarını kalıcı artırır.", [], {"flat":{"max_mana":15.0},"percent":{"magical_damage":0.06}}],
		["bone_lance", "Kemik Mızrağı", "bone", 3, "bone_shard", 11, 3.5, "Uzun menzilli kemik mızrağı iki ek hedefi deler; aynı sıradaki düşmanları cezalandırır.", [{"type":"projectile","power":1.4,"speed":650.0,"range":720.0,"pierce":2,"element":"bone","aoe":0.0}]],
		["rib_ward", "Kaburga Siperi", "bone", 4, "ossuary_mind", 13, 10, "Kaburgalardan koruyucu bir siper örer ve kısa süreli zırh kazanır; kuşatılınca zaman kazandırır.", [{"type":"shield","power":32.0,"duration":5.0},{"type":"buff","duration":5.0,"modifiers":{"flat":{"armor":7.0}}}]],
		["marrow_burst", "İlik Patlaması", "bone", 5, "bone_lance", 18, 6, "Yavaş kemik küresi çarptığı yerde patlar; dar bir gruptaki düşmanlara alan hasarı verir.", [{"type":"projectile","power":1.7,"speed":300.0,"range":420.0,"pierce":0,"element":"bone","aoe":105.0}]],
		["calcified_frame", "Kireçleşmiş Beden", "bone", 6, "rib_ward", 0, 0, "Kemik dokusunu güçlendirir; zırh ve azami can kazanırken hareket hızı bir miktar düşer.", [], {"flat":{"armor":6.0},"percent":{"max_hp":0.08,"movement_speed":-0.03}}],
		["venom_spine", "Zehirli Omur", "bone", 7, "marrow_burst", 23, 8, "Zehir taşıyan omur bir ek hedefi deler ve küçük bir alana yayılır; kalabalık hatları yarar.", [{"type":"projectile","power":1.5,"speed":430.0,"range":580.0,"pierce":1,"element":"poison","aoe":65.0}]],
		["ossuary_nova", "Kemiklik Novası", "bone", 8, "venom_spine", 32, 15, "Delici büyük kemik çekirdeğini salar; yakındaki saldırganları aynı anda geri iterek kaçış alanı açar.", [{"type":"projectile","power":2.3,"speed":380.0,"range":600.0,"pierce":3,"element":"bone","aoe":145.0},{"type":"knockback","distance":95.0,"radius":150.0}]],
		["raise_servant", "Mezar Hizmetkârı", "grave", 1, "", 25, 3, "Yakındaki uygun cesedi 180 saniyelik iskelet hizmetkâra dönüştürür; kullanılan ceset yeniden diriltilemez.", [{"type":"raise","kind":"skeleton","count":1,"duration":180.0}]],
		["grave_reserve", "Mezar Sabrı", "grave", 2, "raise_servant", 0, 0, "Uzayan diriltme savaşları için azami mana ve dayanıklılık rezervlerini kalıcı yükseltir.", [], {"flat":{"max_mana":22.0,"max_stamina":12.0}}],
		["mend_dead", "Ölüleri Onar", "grave", 3, "raise_servant", 12, 7, "Ekipteki yaşayan hizmetkâr ve yoldaşların yaralarını onarır; ölmüş üyeleri diriltmez.", [{"type":"heal_party","power":28.0}]],
		["corpse_bomb", "Ceset Bombası", "grave", 4, "grave_reserve", 16, 5, "Yakındaki kullanılmamış cesedi tüketip çevresinde patlatır; aynı ceset sonradan diriltilemez.", [{"type":"corpse_explosion","power":2.0,"radius":135.0}]],
		["death_march", "Ölülerin Yürüyüşü", "grave", 5, "mend_dead", 20, 12, "Hizmetkârların saldırı gücünü geçici artırır; çağıran kişiye küçük bir koruyucu siper verir.", [{"type":"summon_buff","power":0.35,"duration":7.0},{"type":"shield","power":16.0,"duration":7.0}]],
		["mortuary_vigor", "Mezarcı Direnci", "grave", 6, "corpse_bomb", 0, 0, "Cesetlerle geçen savaşlara uyum sağlar; hastalık direnci ve azami can kalıcı artar.", [], {"flat":{"disease_resistance":0.18},"percent":{"max_hp":0.12}}],
		["bone_company", "Kemik Bölüğü", "grave", 7, "death_march", 40, 14, "İki taze insan veya hayvan cesedinden ağır zombi çağırır; bağ 120 saniye sürer.", [{"type":"raise","kind":"zombie","count":2,"duration":120.0,"corpse_kinds":["skeleton","beast"],"max_age":600.0}]],
		["lord_of_graves", "Mezarların Efendisi", "grave", 8, "bone_company", 38, 24, "İnsan cesedini 180 saniyelik ölü savaşçıya bağlar; elit ceset 20 ek mana ister. Ekip güçlenir ve iyileşir.", [{"type":"raise","kind":"dead_warrior","count":1,"duration":180.0,"corpse_kinds":["skeleton"],"max_age":1200.0,"allow_elite":true,"elite_mana_cost":20.0},{"type":"summon_buff","power":0.55,"duration":10.0},{"type":"heal_party","power":45.0}]],
		["frailty", "Çürüme Laneti", "curse", 1, "", 7, 5, "Yakındaki düşmanların verdiği hasarı azaltır; kırılgan çağıran kişiye ilk savunma seçeneği sunar.", [{"type":"weaken","power":0.25,"duration":4.0,"radius":190.0}]],
		["forbidden_lore", "Yasak İlim", "curse", 2, "frailty", 0, 0, "Lanet direncini ve büyü hasarını artırır; düşman büyücülerine karşı kalıcı avantaj sağlar.", [], {"flat":{"curse_resistance":0.15},"percent":{"magical_damage":0.1}}],
		["soul_siphon", "Ruh Sömürüsü", "curse", 3, "frailty", 14, 6, "Yakındaki düşmanlardan yaşam çeker; gerçekten verilen hasarın bir kısmı çağıranı iyileştirir.", [{"type":"drain","power":0.9,"radius":160.0,"heal_fraction":0.4}]],
		["dread_circle", "Dehşet Çemberi", "curse", 4, "forbidden_lore", 16, 9, "Yakındaki düşmanları kısa süreli korkuya sürükler; kaçış veya yeniden konumlanma fırsatı yaratır.", [{"type":"fear","duration":2.3,"radius":200.0}]],
		["open_grave", "Açık Mezar", "curse", 5, "soul_siphon", 19, 10, "Düşmanları alınan hasara açık hale getirirken verdikleri hasarı da kısmen azaltır.", [{"type":"vulnerable","power":0.3,"duration":6.0,"radius":220.0},{"type":"weaken","power":0.15,"duration":6.0,"radius":220.0}]],
		["plague_immunity", "Veba Antlaşması", "curse", 6, "dread_circle", 0, 0, "Zehir ve hastalığa karşı direnç kazandırır; çürümüş topraklarda uzun keşifleri destekler.", [], {"flat":{"poison_resistance":0.2,"disease_resistance":0.14}}],
		["soul_rupture", "Ruh Yarılması", "curse", 7, "open_grave", 27, 13, "Geniş alandan yaşam emer ve yakındaki düşmanları korkutur; sıkışınca can ve alan kazandırır.", [{"type":"drain","power":1.3,"radius":230.0,"heal_fraction":0.3},{"type":"fear","duration":1.5,"radius":180.0}]],
		["grave_sentence", "Mezar Hükmü", "curse", 8, "soul_rupture", 35, 20, "Geniş alana kırılganlık laneti bırakır; taze büyücü cesedini 90 saniyelik menzilli ruha bağlar. Elit ceset 15 ek mana ister.", [{"type":"vulnerable","power":0.45,"duration":7.0,"radius":280.0},{"type":"raise","kind":"spirit","count":1,"duration":90.0,"corpse_kinds":["mage"],"max_age":600.0,"allow_elite":true,"elite_mana_cost":15.0}]]
	]
	var result := {}
	for row in rows:
		var skill = Definition.new()
		skill.id = row[0]; skill.title = row[1]; skill.tree = row[2]; skill.required_level = row[3]
		if row[4] != "": skill.prerequisites[row[4]] = 1
		skill.mana_cost = float(row[5]); skill.cooldown = float(row[6]); skill.description = row[7]
		skill.effects.assign(row[8]); skill.passive = row.size() > 9
		if skill.passive: skill.modifiers = row[9]
		skill.stamina_cost = 0.0
		result[skill.id] = skill
	return result
