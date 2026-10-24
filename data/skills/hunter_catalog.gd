extends RefCounted
## Hunter: aimed ranged attacks, prepared ground control, and companion support.
const Definition = preload("res://systems/skills/skill_definition.gd")
static func arrow(power: float, element: String = "physical", pierce: int = 0, aoe: float = 0.0, count: int = 1, spread: int = 0) -> Dictionary:
	return {"type":"projectile","power":power,"speed":620.0,"range":700.0,"pierce":pierce,"element":element,"aoe":aoe,"count":count,"spread":spread}
static func trap(power: float, radius: float, status: String) -> Dictionary:
	return {"type":"trap","power":power,"radius":radius,"duration":8.0,"status":status}
static func build() -> Dictionary:
	# id, title, tree, level, prerequisite, mana, cooldown, stamina, description, effects, optional passive modifiers
	var rows: Array = [
		["aimed_shot","Nişanlı Atış","archery",1,"",5,1.6,3,"Baktığın yöne tek bir hızlı ok gönderir. Uzakta duran hedefleri güvenli mesafeden avlamak için temel saldırındır.",[arrow(1.25)]],
		["steady_hand","Sabit El","archery",2,"aimed_shot",0,0,0,"Yay tutuşunu sağlamlaştırır; fiziksel hasarını ve kritik vuruş olasılığını kalıcı olarak artırır.",[],{"percent":{"physical_damage":0.06},"flat":{"critical_chance":0.025}}],
		["arrow_fan","Üçlü Yelpaze","archery",3,"aimed_shot",10,4,6,"Önündeki alana yelpaze biçiminde üç ok yollar. Ayrı yönlere açılan oklarla yan yana duran düşmanları vurabilirsin.",[arrow(0.65,"physical",0,0,3,24)]],
		["venom_arrow","Zehirli Ok","archery",4,"arrow_fan",12,5,4,"Zehirle kaplanmış bir ok fırlatır. İsabet alan düşmanı zehirleyerek hareket ederken de yıpratmanı sağlar.",[arrow(0.9,"poison")]],
		["piercing_arrow","Delici Ok","archery",5,"steady_hand",14,6,7,"Sıkı bir çizgide ilerleyen güçlü bir ok atar. Ok ilk hedefi delip arkasındaki iki düşmana daha ulaşabilir.",[arrow(1.55,"physical",2)]],
		["fire_arrow","Kor Uçlu Ok","archery",6,"venom_arrow",18,8,6,"Yanıcı uçlu bir ok yollar; isabet noktasındaki küçük alana ateş hasarı vererek sıkışık düşman gruplarını dağıtır.",[arrow(1.25,"fire",0,85)]],
		["eagle_eye","Kartal Gözü","archery",7,"piercing_arrow",0,0,0,"Avın zayıf noktalarını seçmeyi öğrenirsin. Kritik vuruş olasılığın ve kritik hasarın kalıcı olarak yükselir.",[],{"flat":{"critical_chance":0.04,"critical_damage":0.20}}],
		["arrow_storm","Ok Fırtınası","archery",8,"fire_arrow",28,16,15,"Geniş bir yelpazeye beş delici ok boşaltır. Her ok bir hedefi geçebilir; kalabalığı karşıdan yakaladığında etkilidir.",[arrow(0.9,"physical",1,0,5,48)]],
		["snare_trap","Kapan","traps",1,"",7,5,3,"Bulunduğun yere bir kapan kurar. Yaklaşan düşmana hasar verir ve onu sersemleterek uzaklaşman için fırsat yaratır.",[trap(0.6,65,"stun")]],
		["trail_runner","Patika Koşucusu","traps",2,"snare_trap",0,0,0,"Arazi üzerinde sessiz ve çevik ilerlemeyi öğrenirsin. Hareket hızın ve dayanıklılık kapasiten kalıcı olarak artar.",[],{"percent":{"movement_speed":0.08},"flat":{"max_stamina":12.0}}],
		["poison_snare","Zehirli Kapan","traps",3,"snare_trap",11,7,4,"Zehirli dikenlerle kaplı bir kapan bırakır. Tetikleyen düşmanları zehirleyerek dar geçitleri tehlikeli alanlara çevirir.",[trap(0.85,85,"poison")]],
		["escape_step","Kaçış Adımı","traps",4,"trail_runner",9,8,10,"Baktığın yöne hızla sıçrar ve kısa süreli hareket hızı kazanırsın. Düşmanın vuruş menzilinden çıkmak için yönünü seç.",[{"type":"dash","distance":175.0},{"type":"buff","duration":3.0,"modifiers":{"percent":{"movement_speed":0.18}}}]],
		["bramble_field","Diken Tarlası","traps",5,"poison_snare",15,10,6,"Daha geniş bir diken tuzağı kurar. Alana giren düşmanlara hasar verir ve ilerleyişlerini yavaşlatarak atış mesafeni korur.",[trap(0.7,125,"slow")]],
		["ambush_mark","Pusu İşareti","traps",6,"escape_step",16,12,5,"Yakın çevredeki düşmanların savunma açıklarını işaretler ve ayağına kapan bırakır. İşaretlenen hedefler daha fazla hasar alır.",[{"type":"vulnerable","power":0.25,"duration":5.0,"radius":180.0},trap(0.5,70,"stun")]],
		["venom_lore","Zehir Bilgisi","traps",7,"bramble_field",0,0,0,"Zehirli bitkileri ve kirli yaraları tanırsın. Zehir ve hastalık direncin yükselir; azami canın kalıcı olarak artar.",[],{"flat":{"poison_resistance":0.15,"disease_resistance":0.10,"max_hp":15.0}}],
		["hunters_bastion","Avcı Sığınağı","traps",8,"ambush_mark",26,20,12,"Geniş bir sersemletici tuzak kurup savunma duruşuna geçersin. Artan zırh ve hareket hızı kuşatmadan sağ çıkmana yardım eder.",[trap(1.5,155,"stun"),{"type":"buff","duration":6.0,"modifiers":{"flat":{"armor":15.0},"percent":{"movement_speed":0.15}}}]],
		["pack_command","Sürü Emri","beast",1,"",7,7,3,"Yanındaki yoldaşları avın üzerine yönlendirir. Ekip üyelerinin saldırı hasarını geçici olarak artırır; etkisi için bir yoldaş gerekir.",[{"type":"summon_buff","power":0.30,"duration":6.0}]],
		["wild_bond","Yaban Bağı","beast",2,"pack_command",0,0,0,"Doğada hayatta kalmaya alışmış bedenin güçlenir. Azami canın ve mana kapasiten kalıcı olarak artar.",[],{"flat":{"max_hp":18.0,"max_mana":12.0}}],
		["mend_pack","Sürüyü İyileştir","beast",3,"pack_command",14,9,4,"Hayatta olan ekip üyelerinin yaralarını sarar. Bu destek kendini değil yoldaşlarını iyileştirir; düşmüş olanları diriltmez.",[{"type":"heal_party","power":28.0}]],
		["quarry_mark","Av İşareti","beast",4,"wild_bond",12,8,4,"Yakındaki düşmanları av olarak işaretler. İşaret süresince aldıkları hasar artar; kendi okların ve yoldaş saldırıları birlikte yararlanır.",[{"type":"vulnerable","power":0.20,"duration":6.0,"radius":210.0}]],
		["pack_rush","Sürü Hücumu","beast",5,"mend_pack",18,12,8,"Yoldaşların saldırı gücünü artırırken kendi hareket hızını yükseltirsin. Sürünle birlikte mesafeyi kapatmak veya konum değiştirmek için kullan.",[{"type":"summon_buff","power":0.45,"duration":7.0},{"type":"buff","duration":5.0,"modifiers":{"percent":{"movement_speed":0.25}}}]],
		["shared_breath","Ortak Nefes","beast",6,"quarry_mark",19,14,0,"Ekip üyelerine küçük bir iyileştirme sağlar ve kendi dayanıklılığını yeniler. Uzayan avlarda hareket yeteneklerini kullanmaya devam etmeni sağlar.",[{"type":"heal_party","power":18.0},{"type":"stamina","power":35.0}]],
		["alpha_instinct","Öncü İçgüdü","beast",7,"pack_rush",0,0,0,"Sürünün öncüsü olarak tehditlere daha hızlı karşılık verirsin. Fiziksel hasarın ve hareket hızın kalıcı olarak artar.",[],{"percent":{"physical_damage":0.10,"movement_speed":0.05}}],
		["call_of_the_wild","Yabanın Çağrısı","beast",8,"shared_breath",30,22,12,"Sürüyü güçlü bir saldırı emriyle coşturur, hayatta olan yoldaşları ve kendini iyileştirirsin. Birlikte savaşırken en zor çatışmaya hazırlanırsın.",[{"type":"summon_buff","power":0.65,"duration":8.0},{"type":"heal_party","power":35.0},{"type":"heal","power":20.0}]]
	]
	var result: Dictionary = {}
	for row in rows:
		var skill = Definition.new()
		skill.id = row[0]
		skill.title = row[1]
		skill.tree = row[2]
		skill.required_level = row[3]
		if row[4] != "": skill.prerequisites[row[4]] = 1
		skill.mana_cost = float(row[5])
		skill.cooldown = float(row[6])
		skill.stamina_cost = float(row[7])
		skill.description = row[8]
		skill.effects.assign(row[9])
		skill.passive = row.size() > 10
		if skill.passive: skill.modifiers = row[10].duplicate(true)
		result[skill.id] = skill
	return result
