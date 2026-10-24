extends RefCounted
const Definition = preload("res://systems/skills/skill_definition.gd")
# Hand-authored effect compositions. The shared helpers only encode effect schemas.
static func a(power: float, radius: float=85, element: String="physical", extra: Dictionary={}) -> Dictionary:
	var e={"type":"attack","power":power,"radius":radius,"element":element}; e.merge(extra,true); return e
static func p(power: float, element: String="physical", reach: float=600, speed: float=600, pierce: int=0, count: int=1, spread: float=0, area: float=0) -> Dictionary:
	return {"type":"projectile","power":power,"element":element,"range":reach,"speed":speed,"pierce":pierce,"count":count,"spread":spread,"aoe":area}
static func s(type: String,power: float,duration: float=0,radius: float=0) -> Dictionary: return {"type":type,"power":power,"duration":duration,"radius":radius}
static func b(duration: float,percent: Dictionary={},flat: Dictionary={}) -> Dictionary: return {"type":"buff","duration":duration,"modifiers":{"percent":percent,"flat":flat}}
static func z(radius: float,duration: float,interval: float,pulse: Array,follows: bool=false,distance: float=0) -> Dictionary:
	return {"type":"zone","radius":radius,"duration":duration,"interval":interval,"pulse":pulse,"follows":follows,"distance":distance}
static func g(resource: String,power: float,hit: bool=false,radius: float=85) -> Dictionary: return {"type":"resource","resource":resource,"power":power,"requires_hit":hit,"radius":radius}
static func f(form: String,duration: float,percent: Dictionary,flat: Dictionary={}) -> Dictionary: return {"type":"form","form":form,"duration":duration,"modifiers":{"percent":percent,"flat":flat}}
static func t(power: float,radius: float,duration: float,status: String) -> Dictionary: return {"type":"trap","power":power,"radius":radius,"duration":duration,"status":status}
static func k(distance: float,radius: float) -> Dictionary: return {"type":"knockback","distance":distance,"radius":radius}
static func d(power: float,radius: float,fraction: float) -> Dictionary: return {"type":"drain","power":power,"radius":radius,"heal_fraction":fraction}
static func c(statuses: Array=["poison","burn","freeze","weaken","vulnerable","fear"],disease: float=0,injury: float=0) -> Dictionary: return {"type":"cleanse","statuses":statuses,"disease":disease,"injury":injury}
static func w(action: String,radius: float=150,power: float=10) -> Dictionary: return {"type":"world_action","action":action,"radius":radius,"power":power}
static func chain(power: float,element: String,count: int,jump: float=140,falloff: float=0.8) -> Dictionary: return {"type":"chain","power":power,"element":element,"count":count,"radius":250.0,"jump_radius":jump,"falloff":falloff}
static func passive(percent: Dictionary={},flat: Dictionary={}) -> Dictionary: return {"passive":{"percent":percent,"flat":flat}}
static func rc(resource: String,amount: float) -> Dictionary: return {"resource_cost":{resource:amount}}
static func r(id: String,title: String,effects: Array,mana: float=8,cd: float=5,options: Dictionary={}) -> Array: return [id,title,effects,mana,cd,options]

static func barbarian() -> Array:
	return [
	["fury",[
	r("rage_cut","Öfke Yaranı",[a(1.0,85,"physical",{"arc":80}),g("rage",18,true)],0,1.5),
	r("red_pulse","Kızıl Nabız",[],0,0,passive({"max_hp":0.08},{"max_stamina":15})),
	r("blood_hammer","Kan Çekici",[a(2.0,75,"physical",{"max_targets":1}),s("stun",0,1.2,75)],0,5,rc("rage",25)),
	r("reckless_roar","Gözü Kara Nara",[g("rage",30),b(6,{"physical_damage":0.25},{"armor":-6})],0,12,{"health_cost":12}),
	r("frenzy","Çılgınlık",[b(7,{"attack_speed":0.5,"movement_speed":0.12}),s("cleanse",0)],0,12,rc("rage",40)),
	r("wounded_fury","Yaralı Hiddet",[a(1.3,110,"physical",{"missing_health_bonus":3}),g("rage",10,true,110)],0,6),
	r("battle_blood","Savaş Kanı",[],0,0,passive({"physical_damage":0.12},{"critical_damage":0.2})),
	r("berserk","Berserk",[f("berserk",10,{"physical_damage":0.6,"attack_speed":0.4,"armor":-0.5}),z(100,10,2,[a(0.6)])],0,25,rc("rage",70))]],
	["breaker",[
	r("shoulder","Omuz Darbesi",[{"type":"dash","distance":100.0},a(0.8,70),k(70,70)],0,5),
	r("stone_grip","Taş Kavrayış",[],0,0,passive({}, {"armor":5,"block_chance":0.04})),
	r("ground_fist","Yere Yumruk",[a(0.7,160),s("stun",0,1,160),g("rage",12,true,160)],0,7),
	r("armor_crack","Zırh Çatlat",[a(1.0,90),s("vulnerable",0.3,6,90)],0,7),
	r("iron_leap","Demir Sıçrayış",[{"type":"dash","distance":210.0},a(1.6,120),k(55,120)],0,10,rc("rage",20)),
	r("grapple_roar","Çekim Narası",[s("pull",220,0,200),s("weaken",0.25,5,200)],0,12),
	r("quake_steps","Sarsan Adımlar",[z(130,6,1.5,[a(0.6),s("stun",0,0.4)],true)],0,16,rc("rage",35)),
	r("mountain_fall","Dağ Çöküşü",[a(3.0,240),k(130,240),s("stun",0,2,240)],0,24,rc("rage",65))]],
	["wildheart",[
	r("battle_breath","Savaş Nefesi",[s("stamina",25),b(3,{"movement_speed":0.15})],0,8),
	r("tough_blood","Sert Kan",[],0,0,passive({}, {"poison_resistance":0.12,"disease_resistance":0.12})),
	r("warpaint","Savaş Boyası",[s("shield",25,6),b(6,{}, {"fire_resistance":0.2})],0,12),
	r("blood_recovery","Kanla Toparlan",[s("heal",30),c(["freeze","fear"])],0,14,rc("rage",25)),
	r("pack_roar","Sürü Narası",[s("summon_buff",0.3,8),s("stamina",20)],0,14),
	r("thorns_hide","Dikenli Post",[s("ward",0.5,8,130),b(8,{}, {"armor":12})],0,15),
	r("endless_hunt","Bitmeyen Av",[],0,0,passive({"movement_speed":0.12,"max_stamina":0.2})),
	r("ancestor_heart","Ata Yüreği",[s("heal",50),c(),s("shield",40,8),g("rage",35)],0,30,{"health_cost":5})]]]

static func paladin() -> Array:
	return [
	["judgment",[
	r("radiant_cut","Işık Kesisi",[a(1.15,90,"holy",{"arc":95})],7,2),
	r("oath_strength","Yemin Gücü",[],0,0,passive({"magical_damage":0.08},{"curse_resistance":0.1})),
	r("sun_hammer","Güneş Çekici",[p(1.35,"holy",450,350,0,1,0,65)],12,5),
	r("condemn","Mahkûm Et",[s("vulnerable",0.25,5,170),a(0.4,170,"holy")],12,8),
	r("holy_charge","Kutsal Hücum",[{"type":"dash","distance":180.0},a(1.4,100,"holy"),s("stun",0,0.8,100)],15,9),
	r("verdict","Hüküm",[{"type":"execute","power":1.7,"radius":100.0,"threshold":0.35,"bonus":2.0,"element":"holy"}],18,9),
	r("radiant_training","Işık Disiplini",[],0,0,passive({}, {"critical_chance":0.04,"critical_damage":0.15})),
	r("sunfall","Güneşin Düşüşü",[z(210,5,1,[a(0.9,210,"holy")],false,100),s("shield",35,5)],32,22)]],
	["devotion",[
	r("mercy","Merhamet",[s("heal",24),c(["fear"])],12,7),
	r("pure_vessel","Arı Beden",[],0,0,passive({}, {"max_mana":18,"disease_resistance":0.15})),
	r("cleansing_light","Arındıran Işık",[c(["poison","burn","weaken"],25),s("heal",12)],16,10),
	r("healing_aura","Şifa Aurası",[z(140,8,2,[s("heal",7),s("heal_party",7)],true)],20,15),
	r("rescue","Kurtarış",[s("heal_party",35),s("shield",15,4)],20,12),
	r("reviving_oath","Dirilten Yemin",[{"type":"revive_party"},s("shield",20,5)],35,30),
	r("unyielding_faith","Sarsılmaz İman",[],0,0,passive({"max_hp":0.1},{"curse_resistance":0.15})),
	r("sanctuary","Mabet",[z(200,10,1,[s("heal",6),c(),s("weaken",0.25,1.5)],false)],38,30)]],
	["bastion",[
	r("oath_shield","Yemin Kalkanı",[s("shield",30,5)],8,8),
	r("shield_discipline","Kalkan Disiplini",[],0,0,passive({}, {"block_chance":0.06,"armor":4})),
	r("rebuke","Azarlama",[s("ward",0.8,5,110),s("stun",0,0.6,110)],12,10),
	r("courage_aura","Cesaret Aurası",[z(150,8,2,[c(["fear"]),s("stamina",8)],true)],14,14),
	r("consecrate","Kutsanmış Zemin",[z(160,8,1,[a(0.4,160,"holy"),s("shield",8,2)],false)],20,15),
	r("iron_promise","Demir Söz",[b(8,{}, {"armor":20,"block_chance":0.15}),s("weaken",0.2,6,160)],18,16),
	r("aegis","Koruyucu Hale",[],0,0,passive({}, {"fire_resistance":0.12,"cold_resistance":0.12,"lightning_resistance":0.12})),
	r("living_fortress","Yaşayan Kale",[s("shield",80,10),z(170,10,2,[s("shield",12,3),s("heal_party",6)],true)],40,30)]]]

static func dark_knight() -> Array:
	return [
	["bloodsteel",[
	r("siphon_edge","Emen Çelik",[d(0.85,90,0.5)],7,3),
	r("black_marrow","Kara İlik",[],0,0,passive({"max_hp":0.1},{"curse_resistance":0.1})),
	r("blood_price","Kan Bedeli",[a(2.0,90,"shadow"),s("shield",15,4)],5,6,{"health_cost":12}),
	r("hooked_blade","Kancalı Kılıç",[s("pull",250,0,190),d(0.6,110,0.4)],14,9),
	r("wound_feast","Yara Şöleni",[s("bleed",0.3,5,100),d(1.0,100,0.7)],17,10),
	r("scarred_power","Yara Gücü",[a(1.4,120,"shadow",{"missing_health_bonus":3.5})],10,7),
	r("carrion_vigor","Leş Direnci",[],0,0,passive({"magical_damage":0.12},{"disease_resistance":0.2})),
	r("crimson_reign","Kızıl Saltanat",[z(160,8,1,[d(0.35,160,0.6)],true),s("shield",35,8)],25,24,{"health_cost":20})]],
	["dread",[
	r("dread_brand","Dehşet Damgası",[s("fear",0,1.3,130),a(0.4,130,"curse")],9,7),
	r("grave_will","Mezar İradesi",[],0,0,passive({}, {"max_mana":20,"curse_resistance":0.15})),
	r("night_spear","Gece Mızrağı",[p(1.3,"shadow",550,500,1)],12,5),
	r("doom_mark","Kıyamet İşareti",[s("vulnerable",0.35,6,190),s("weaken",0.15,6,190)],17,11),
	r("terror_charge","Korku Hücumu",[{"type":"dash","distance":200.0},s("fear",0,2,150),a(0.8,150,"shadow")],20,12),
	r("grave_chains","Mezar Zincirleri",[chain(1.0,"curse",4,120,0.85),s("stun",0,0.6,130)],24,13),
	r("cruel_verdict","Acımasız Hüküm",[],0,0,passive({}, {"critical_chance":0.04,"critical_damage":0.25})),
	r("nightfall","Gece Çöküşü",[z(230,7,1.5,[s("fear",0,0.7),a(0.8,230,"shadow")],false)],35,24)]],
	["pact",[
	r("dark_ward","Kara Tılsım",[s("shield",35,5)],6,8,{"health_cost":8}),
	r("pact_armor","Antlaşma Zırhı",[],0,0,passive({}, {"armor":8,"max_hp":15})),
	r("pain_mirror","Acı Aynası",[s("ward",1.0,6,160)],14,12),
	r("black_exchange","Kara Takas",[{"type":"sacrifice","power":20.0,"ratio":2.0}],0,10),
	r("shroud","Ölüm Örtüsü",[s("stealth",0.4,4),c(["poison","fear"])],16,14),
	r("night_form","Gece Biçimi",[f("wraith",7,{"movement_speed":0.35,"magical_damage":0.2},{"dodge":0.15})],22,18),
	r("pact_mastery","Antlaşma Ustası",[],0,0,passive({}, {"poison_resistance":0.2,"fire_resistance":0.1})),
	r("death_refusal","Ölümü Reddet",[s("heal",55),s("shield",65,8),c()],30,30,{"health_cost":10})]]]

static func assassin() -> Array:
	return [
	["shadow",[
	r("fade","Silin",[s("stealth",0.7,5)],5,9),
	r("silent_steps","Sessiz Adım",[],0,0,passive({"movement_speed":0.08},{"dodge":0.04})),
	r("backstab","Sırttan Bıçak",[a(1.8,75,"physical",{"max_targets":1}),s("bleed",0.25,4,75)],5,5,{"requires_stealth":true}),
	r("smoke","Duman Perdesi",[s("stealth",0.3,3),s("weaken",0.4,4,150)],12,12),
	r("shadow_step","Gölge Adımı",[{"type":"teleport","distance":220.0},s("stealth",0.8,2)],12,10),
	r("ambush","Pusu Kesisi",[a(2.2,90,"physical",{"max_targets":1}),s("stun",0,1.5,90)],15,9,{"requires_stealth":true}),
	r("dark_precision","Karanlık Kesinlik",[],0,0,passive({}, {"critical_chance":0.06,"critical_damage":0.2})),
	r("vanishing_blades","Kaybolan Bıçaklar",[p(1.2,"physical",420,750,1,5,35),s("stealth",1.0,6)],28,22)]],
	["venom",[
	r("venom_dart","Zehir İğnesi",[p(0.65,"poison",450,750)],6,3),
	r("antitoxin","Panzehir Eğitimi",[],0,0,passive({}, {"poison_resistance":0.25,"disease_resistance":0.1})),
	r("poison_cut","Zehir Kesisi",[a(0.8,80,"poison"),t(0.3,55,4,"poison")],10,6),
	r("venom_pool","Zehir Gölü",[z(110,6,1,[a(0.35,110,"poison")],false,90)],15,10),
	r("toxic_fan","Zehir Yelpazesi",[p(0.6,"poison",380,650,0,5,45)],18,10),
	r("clean_blade","Arı Bıçak",[c(["poison","weaken"],25),s("stamina",25)],12,12),
	r("poison_expertise","Toksin Ustalığı",[],0,0,passive({"physical_damage":0.1},{"critical_chance":0.03})),
	r("black_lotus","Kara Nilüfer",[z(190,8,1,[a(0.6,190,"poison"),s("weaken",0.25,1.5)],false),s("stealth",0.4,4)],30,24)]],
	["execution",[
	r("quick_cut","Çabuk Kesik",[a(0.75,70,"physical",{"max_targets":1}),g("focus",15,true,70)],0,1.5),
	r("knife_dance","Bıçak Dansı",[],0,0,passive({"attack_speed":0.12},{"critical_chance":0.03})),
	r("tendon","Tendon Kes",[a(0.9,80),s("stun",0,0.8,80)],7,5),
	r("heart_seeker","Kalp Arayan",[p(1.8,"physical",600,900,1)],10,7,rc("focus",25)),
	r("finisher","Son Darbe",[{"type":"execute","power":1.6,"radius":85.0,"threshold":0.3,"bonus":2.5,"max_targets":1}],10,8,rc("focus",20)),
	r("escape_roll","Kaçış Yuvarlanışı",[{"type":"dash","distance":170.0},b(3,{}, {"dodge":0.25})],8,8),
	r("cold_blood","Soğukkanlılık",[],0,0,passive({}, {"critical_damage":0.3,"max_stamina":15})),
	r("death_dance","Ölüm Dansı",[{"type":"whirlwind","power":0.7,"radius":135.0,"duration":2.0,"interval":0.3},b(2,{}, {"dodge":0.4})],20,18,rc("focus",50))]]]

static func rogue() -> Array:
	return [
	["trickery",[
	r("pocket","Cep Yokla",[w("steal",110,8)],2,8),
	r("nimble","Çevik Parmak",[],0,0,passive({}, {"dodge":0.04,"critical_chance":0.03})),
	r("lock_tool","Kilit Aleti",[w("unlock",130,12)],3,6),
	r("dust","Göze Toz",[s("weaken",0.45,4,110),s("stealth",0.25,2)],8,9),
	r("tripwire","İp Tuzağı",[t(0.4,100,12,"stun")],6,8),
	r("sabotage","Sabotaj",[w("disarm",170,20),g("focus",20)],5,8),
	r("lucky_escape","Şanslı Kaçış",[],0,0,passive({"movement_speed":0.1},{"dodge":0.07})),
	r("master_job","Usta İşi",[w("steal",150,35),s("stealth",0.5,7)],15,20)]],
	["duelist",[
	r("feint","Aldatıcı Hamle",[a(0.8,85),b(2,{}, {"dodge":0.15}),g("focus",10,true)],0,2),
	r("light_weapon","Hafif Silah",[],0,0,passive({"attack_speed":0.1},{"critical_damage":0.15})),
	r("riposte","Karşılık",[s("ward",0.8,3,100),a(0.7,80)],7,7),
	r("dirty_cut","Kirli Kesik",[s("bleed",0.3,5,90),s("weaken",0.2,5,90)],10,7),
	r("flank","Yan Geç",[{"type":"dash","distance":140.0},a(1.5,85,"physical",{"max_targets":1})],8,6,rc("focus",15)),
	r("disarm_cut","Silahsızlandır",[a(1.1,85),s("weaken",0.5,5,85)],12,9),
	r("duelist_eye","Düellocu Gözü",[],0,0,passive({}, {"critical_chance":0.05,"block_chance":0.04})),
	r("seven_cuts","Yedi Kesik",[{"type":"whirlwind","power":0.5,"radius":95.0,"duration":2.0,"interval":0.28},s("stealth",0.3,2)],20,18,rc("focus",45))]],
	["scavenger",[
	r("search","İz Ara",[w("reveal",240,10)],3,5),
	r("roadwise","Yol Bilgisi",[],0,0,passive({}, {"max_stamina":25,"disease_resistance":0.1})),
	r("scamper","Sıvış",[{"type":"dash","distance":190.0},s("stamina",10)],5,8),
	r("bandage_work","Acil Sargı",[s("heal",20),c([],0,20)],8,12),
	r("smoke_trap","Duman Kapanı",[t(0.2,140,10,"slow"),s("stealth",0.3,3)],12,12),
	r("secret_route","Gizli Rota",[w("reveal",420,25),b(8,{"movement_speed":0.3})],10,16),
	r("pack_light","Hafif Yük",[],0,0,passive({"movement_speed":0.08,"max_stamina":0.15})),
	r("perfect_escape","Kusursuz Kaçış",[c(),s("stealth",0.7,8),s("stamina",45),{ "type":"dash","distance":220.0}],22,24)]]]

static func archer() -> Array:
	return [
	["marksman",[
	r("sight","Nişan Al",[p(1.0,"physical",800,800),g("focus",12)],4,2),
	r("longbow","Uzun Yay",[],0,0,passive({"physical_damage":0.08},{"critical_chance":0.025})),
	r("pinning_arrow","Sabitleyen Ok",[p(0.9,"cold",650,700)],8,5),
	r("headshot","Baş Atışı",[p(2.2,"physical",1000,1100)],12,8,rc("focus",25)),
	r("line_breaker","Hat Delen",[p(1.4,"physical",900,850,3)],15,9),
	r("steady_breath","Sabit Nefes",[g("focus",35),b(6,{}, {"critical_chance":0.15})],10,14),
	r("distance_eye","Uzak Göz",[],0,0,passive({}, {"critical_damage":0.3})),
	r("fatal_line","Ölüm Çizgisi",[p(3.2,"physical",1200,1200,5)],28,20,rc("focus",60))]],
	["volley",[
	r("split_arrow","Çatal Ok",[p(0.65,"physical",550,650,0,2,12)],7,4),
	r("fast_quiver","Hızlı Sadak",[],0,0,passive({"attack_speed":0.15},{"max_stamina":10})),
	r("rain_arrow","Ok Yağmuru",[z(100,3,0.75,[a(0.55)],false,140)],12,8),
	r("wide_fan","Geniş Yelpaze",[p(0.6,"physical",500,650,0,5,55)],14,8),
	r("stagger_volley","Sarsan Yaylım",[p(0.8,"physical",600,700,1,3,20),k(45,100)],18,10),
	r("cover_fire","Örtü Atışı",[z(160,5,1,[a(0.5),s("weaken",0.2,1.5)],false,120)],20,13),
	r("endless_quiver","Bitmez Sadak",[],0,0,passive({"max_stamina":0.2,"physical_damage":0.06})),
	r("skyfall","Gökten Yağmur",[z(240,6,0.75,[a(0.8)],false,160),p(0.7,"physical",650,650,1,5,40)],32,25,rc("focus",30))]],
	["fletching",[
	r("barbed","Dikenli Uç",[p(0.8,"physical",600,700),s("bleed",0.2,4,150)],6,4),
	r("fieldcraft","Arazi Ustalığı",[],0,0,passive({}, {"poison_resistance":0.1,"max_mana":12})),
	r("ember_tip","Kor Uç",[p(1.1,"fire",600,650,0,1,0,65)],12,6),
	r("frost_tip","Buz Uç",[p(0.9,"cold",650,600,1,2,8)],13,7),
	r("toxic_tip","Toksik Uç",[p(0.7,"poison",550,650,0,1,0,110)],16,9),
	r("shock_tip","Şok Uç",[p(1.3,"lightning",650,900,2),g("focus",10)],18,10),
	r("alchemical_wax","Simya Mumu",[],0,0,passive({}, {"fire_resistance":0.15,"cold_resistance":0.15})),
	r("prismatic_fan","Prizma Yelpazesi",[p(0.9,"fire",650,650,1,2,20),p(0.9,"cold",650,700,1,2,10),p(0.9,"poison",650,600)],30,22)]]]

static func mage() -> Array:
	return [
	["pyromancy",[
	r("spark","Kıvılcım",[p(0.9,"fire",500,650)],5,1.5),
	r("warmth","İç Sıcaklık",[],0,0,passive({}, {"fire_resistance":0.2,"max_mana":10})),
	r("fireball","Ateş Topu",[p(1.4,"fire",550,360,0,1,0,100)],12,5),
	r("firewall","Alev Duvarı",[z(100,6,0.8,[a(0.5,100,"fire")],false,140)],16,9),
	r("flame_dash","Alev Adımı",[{"type":"dash","distance":160.0},a(0.8,100,"fire"),s("shield",15,3)],14,8),
	r("meteor","Göktaşı",[p(2.4,"fire",600,220,0,1,0,170)],24,12),
	r("infernal_study","Cehennem Bilgisi",[],0,0,passive({"magical_damage":0.12},{"critical_damage":0.15})),
	r("inferno","Cehennem",[z(230,8,0.7,[a(0.8,230,"fire")],false,100)],38,25)]],
	["cryomancy",[
	r("ice_bolt","Buz Mermisi",[p(0.75,"cold",600,500)],5,2),
	r("frozen_mind","Donmuş Zihin",[],0,0,passive({}, {"cold_resistance":0.2,"max_mana":15})),
	r("frost_ring","Kırağı Halkası",[a(0.7,145,"cold"),s("stun",0,1,145)],12,7),
	r("ice_lance","Buz Mızrağı",[p(1.2,"cold",750,800,2)],13,6),
	r("frozen_armor","Buz Zırhı",[s("shield",40,7),s("ward",0.4,7,100)],17,12),
	r("blizzard","Tipi",[z(190,7,1,[a(0.45,190,"cold"),s("weaken",0.2,1.4)],false,100)],24,15),
	r("stillness","Durgunluk",[],0,0,passive({"casting_speed":0.12},{"armor":5})),
	r("absolute_zero","Mutlak Sıfır",[a(1.8,230,"cold"),s("stun",0,3,230),s("shield",30,5)],36,25)]],
	["lightning",[
	r("arc","Elektrik Yayı",[chain(0.8,"lightning",2,100,0.7)],7,3),
	r("conductor","İletken",[],0,0,passive({}, {"lightning_resistance":0.2,"critical_chance":0.03})),
	r("static_shield","Statik Kalkan",[s("shield",20,5),s("ward",0.7,5,150)],12,10),
	r("chain_lightning","Zincir Yıldırım",[chain(1.15,"lightning",5,150,0.85)],18,8),
	r("blink","Göz Kırp",[{"type":"teleport","distance":230.0},a(0.5,80,"lightning")],14,8),
	r("storm_orb","Fırtına Küresi",[p(1.5,"lightning",600,280,3,1,0,80)],22,11),
	r("charged_mind","Yüklü Zihin",[],0,0,passive({"magical_damage":0.08,"casting_speed":0.1})),
	r("thunder_crown","Yıldırım Tacı",[z(240,7,1,[chain(0.7,"lightning",4,160,0.9)],true),s("mana",15)],36,24)]]]

static func elementalist() -> Array:
	return [
	["storm",[
	r("gust","Rüzgâr Darbesi",[a(0.6,150,"cold"),k(75,150)],7,4),
	r("sky_attunement","Gök Uyumu",[],0,0,passive({}, {"lightning_resistance":0.15,"max_stamina":15})),
	r("storm_call","Fırtına Çağır",[{"type":"world_action","action":"weather","weather":"storm","radius":150.0},s("shield",15,5)],16,20),
	r("cyclone","Siklon",[s("pull",200,0,220),z(130,4,0.8,[a(0.5,130,"lightning")],false)],18,10),
	r("thunder_path","Şimşek Yolu",[{"type":"dash","distance":230.0},chain(0.9,"lightning",3,140)],18,10),
	r("hail_front","Dolu Cephesi",[p(0.7,"cold",550,500,1,5,40)],22,12),
	r("storm_core","Fırtına Çekirdeği",[],0,0,passive({"casting_speed":0.15},{"critical_chance":0.03})),
	r("tempest","Kasırga",[z(260,8,1,[s("pull",120,0,260),chain(0.8,"lightning",5,170)],false)],38,28)]],
	["earth",[
	r("stone_shard","Taş Kıymığı",[p(1.0,"physical",450,450,1)],6,3),
	r("granite_skin","Granit Ten",[],0,0,passive({}, {"armor":8,"max_hp":15})),
	r("stone_prison","Taş Hapishane",[s("stun",0,1.8,160),a(0.5,160,"physical")],14,9),
	r("earth_ward","Toprak Siperi",[s("shield",45,6),b(6,{"movement_speed":-0.15},{"armor":12})],16,12),
	r("fault_line","Fay Hattı",[p(1.7,"physical",700,350,4)],20,11),
	r("quicksand","Batak Kum",[z(170,8,1,[s("weaken",0.35,1.5),a(0.3)],false,100)],20,14),
	r("mountain_soul","Dağ Ruhu",[],0,0,passive({"max_hp":0.15},{"block_chance":0.04})),
	r("stone_avatar","Taş Avatar",[f("stone",12,{"movement_speed":-0.2,"magical_damage":0.3},{"armor":35}),s("shield",60,12)],35,30)]],
	["balance",[
	r("element_shift","Element Değişimi",[c(["burn","freeze"]),s("mana",15)],4,10),
	r("fourfold","Dört Kat Uyum",[],0,0,passive({}, {"fire_resistance":0.1,"cold_resistance":0.1,"lightning_resistance":0.1,"poison_resistance":0.1})),
	r("steam_burst","Buhar Patlaması",[a(0.9,160,"fire"),s("weaken",0.3,4,160)],13,8),
	r("rain_ritual","Yağmur Ayini",[{"type":"world_action","action":"weather","weather":"rain","radius":150.0},c(["burn"]),s("heal",15)],16,18),
	r("prism_bolt","Prizma Oku",[p(0.7,"fire",600,600),p(0.7,"cold",600,500),p(0.7,"lightning",600,700)],20,10),
	r("balanced_form","Denge Biçimi",[f("elemental",8,{"magical_damage":0.25},{"fire_resistance":0.2,"cold_resistance":0.2})],22,18),
	r("clear_sky","Açık Gök",[{"type":"world_action","action":"weather","weather":"clear","radius":150.0},s("mana",25)],12,20),
	r("convergence","Birleşme",[z(200,6,1,[a(0.5,200,"fire"),a(0.5,200,"cold"),a(0.5,200,"lightning")],false)],40,26)]]]

static func shaman() -> Array:
	return [
	["totems",[
	r("ember_totem","Kor Totemi",[z(130,7,1,[a(0.4,130,"fire")],false,60)],10,9),
	r("carver","Totem Oymacısı",[],0,0,passive({}, {"max_mana":20,"armor":3})),
	r("healing_totem","Şifa Totemi",[z(150,9,2,[s("heal",8),s("heal_party",8)],false)],16,13),
	r("binding_totem","Bağlayan Totem",[z(150,6,1.5,[s("stun",0,0.6),a(0.2)],false,80)],18,12),
	r("storm_totem","Fırtına Totemi",[z(200,8,1.5,[chain(0.65,"lightning",3,130)],false,80)],24,15),
	r("warding_totem","Koruyan Totem",[z(160,9,2,[s("shield",18,3),c(["fear"])],false)],22,16),
	r("earth_roots","Toprak Kökleri",[],0,0,passive({}, {"disease_resistance":0.15,"max_hp":20})),
	r("totem_council","Totem Meclisi",[z(220,12,1.5,[a(0.5,220,"fire"),s("heal",8),s("shield",10,2)],false)],38,28)]],
	["spirits",[
	r("spirit_touch","Ruh Dokunuşu",[a(0.7,120,"shadow"),g("spirit",15,true,120)],5,3),
	r("spirit_reserve","Ruh Haznesi",[],0,0,passive({"magical_damage":0.08},{"max_mana":12})),
	r("ancestor_bolt","Ata Oku",[p(1.8,"shadow",700,550,2)],10,7,rc("spirit",20)),
	r("ghost_walk","Hayalet Yürüyüşü",[s("stealth",0.4,5),b(5,{"movement_speed":0.25})],12,12),
	r("spirit_link","Ruh Bağı",[d(0.8,180,0.7),s("heal_party",12)],16,10,rc("spirit",15)),
	r("ancestral_fury","Ata Öfkesi",[s("summon_buff",0.45,8),g("spirit",20)],20,15),
	r("veil_sight","Perde Görüşü",[w("reveal",450,20),g("spirit",15)],10,14),
	r("ancestor_manifest","Ata Tezahürü",[f("ancestor",10,{"magical_damage":0.5},{"dodge":0.15}),z(180,10,2,[s("heal",10)],true)],28,28,rc("spirit",60))]],
	["restoration",[
	r("herb_touch","Ot Dokunuşu",[s("heal",22),c([],10)],10,6),
	r("herbal_wisdom","Ot Bilgeliği",[],0,0,passive({}, {"poison_resistance":0.2,"disease_resistance":0.15})),
	r("purge","Kötülüğü Sök",[c(["poison","weaken","fear"],30)],13,9),
	r("rain_dance","Yağmur Dansı",[{"type":"world_action","action":"weather","weather":"rain","radius":150.0},z(160,6,2,[s("heal",7)],true)],18,18),
	r("renew_pack","Sürüyü Yenile",[s("heal_party",32),s("summon_buff",0.15,6)],20,12),
	r("earth_breath","Toprak Nefesi",[s("stamina",40),s("mana",15),c(["freeze"])],12,14),
	r("living_spirit","Yaşayan Ruh",[],0,0,passive({"max_hp":0.1},{"curse_resistance":0.15})),
	r("rebirth","Yeniden Doğuş",[{"type":"revive_party"},s("heal",35),c([],40,30)],36,30,rc("spirit",30))]]]

static func druid() -> Array:
	return [
	["wolf",[
	r("wolf_form","Kurt Biçimi",[f("wolf",12,{"movement_speed":0.3,"attack_speed":0.2},{"armor":-3})],10,16),
	r("keen_scent","Keskin Koku",[w("reveal",300,10)],5,9),
	r("fang","Diş Darbesi",[a(1.5,80,"physical",{"max_targets":1}),s("bleed",0.2,4,80)],5,3,{"required_form":"wolf"}),
	r("pounce","Av Sıçrayışı",[{"type":"dash","distance":200.0},a(1.1,90),s("stun",0,0.7,90)],8,6,{"required_form":"wolf"}),
	r("pack_howl","Sürü Uluması",[s("summon_buff",0.35,7),b(7,{"attack_speed":0.15})],14,12),
	r("moonfang","Ay Dişi",[d(1.5,90,0.5)],13,7,{"required_form":"wolf"}),
	r("predator","Yırtıcı",[],0,0,passive({}, {"critical_chance":0.05,"critical_damage":0.2})),
	r("direwolf","Ulu Kurt",[f("wolf",20,{"movement_speed":0.35,"physical_damage":0.4,"attack_speed":0.3}),s("heal",25)],30,28)]],
	["bear",[
	r("bear_form","Ayı Biçimi",[f("bear",14,{"movement_speed":-0.15,"physical_damage":0.2},{"armor":20})],12,18),
	r("thick_hide","Kalın Post",[],0,0,passive({"max_hp":0.12},{"cold_resistance":0.15})),
	r("maul","Parçala",[a(1.7,115,"physical",{"arc":130})],7,4,{"required_form":"bear"}),
	r("bear_roar","Ayı Kükreyişi",[s("weaken",0.35,5,200),g("rage",20,true,200)],10,9,{"required_form":"bear"}),
	r("earth_slam","Toprak Tokadı",[a(1.3,170),s("stun",0,1.5,170)],14,10,rc("rage",15)),
	r("hibernate","Kış Uykusu",[z(100,6,1,[s("heal",9)],true),b(6,{"movement_speed":-0.6},{"armor":25})],18,18),
	r("ancient_hide","Kadim Post",[],0,0,passive({}, {"armor":10,"block_chance":0.05})),
	r("great_bear","Ulu Ayı",[f("bear",20,{"physical_damage":0.45,"movement_speed":-0.1},{"armor":35}),s("shield",55,20)],32,30)]],
	["grove",[
	r("thorn","Diken",[p(0.9,"poison",500,550)],6,3),
	r("rooted_soul","Köklü Ruh",[],0,0,passive({}, {"poison_resistance":0.2,"max_mana":15})),
	r("root_cage","Kök Kafesi",[t(0.5,140,10,"stun")],12,8),
	r("regrowth","Yeniden Filizlen",[z(100,8,2,[s("heal",10)],true)],16,12),
	r("bramble_skin","Dikenli Ten",[s("ward",0.75,8,150),b(8,{}, {"armor":10})],18,14),
	r("grove_cleanse","Koruyu Arındır",[c([],35,20),s("heal_party",20)],20,14),
	r("spring_soul","Bahar Ruhu",[],0,0,passive({"magical_damage":0.1},{"disease_resistance":0.2})),
	r("living_forest","Yaşayan Orman",[z(240,12,1.5,[a(0.5,240,"poison"),s("heal",8),s("weaken",0.2,2)],false)],38,28)]]]

static func priest() -> Array:
	return [
	["mercy",[
	r("heal_word","Şifa Sözü",[s("heal",28)],10,5),
	r("gentle_spirit","Yumuşak Ruh",[],0,0,passive({}, {"max_mana":25,"curse_resistance":0.1})),
	r("restoration","Yenilenme",[z(100,8,2,[s("heal",9)],true)],16,10),
	r("group_prayer","Ekip Duası",[s("heal_party",35),s("heal",12)],20,10),
	r("purifying_touch","Arı Dokunuş",[c([],35,25),s("heal",10)],17,12),
	r("revive","Dirilt",[{"type":"revive_party"},s("shield",20,5)],35,28),
	r("mercy_reserve","Merhamet Haznesi",[],0,0,passive({"max_mana":0.2},{"disease_resistance":0.15})),
	r("great_miracle","Büyük Mucize",[s("heal",60),s("heal_party",55),c()],40,30)]],
	["judicator",[
	r("smite","Kutsal Darbe",[p(1.0,"holy",650,550)],6,2),
	r("scripture","Kutsal Metin",[],0,0,passive({"magical_damage":0.1})),
	r("holy_nova","Kutsal Nova",[a(0.8,170,"holy"),s("heal",10)],13,7),
	r("penance","Kefaret",[chain(1.0,"holy",3,150,0.9)],16,8),
	r("censure","Kınama",[s("weaken",0.35,6,200),s("vulnerable",0.15,6,200)],17,10),
	r("pillar","Işık Sütunu",[z(130,5,1,[a(0.8,130,"holy")],false,130)],23,12),
	r("righteous_mind","Haklı Zihin",[],0,0,passive({}, {"critical_chance":0.04,"critical_damage":0.2})),
	r("daybreak","Gün Doğumu",[a(2.0,280,"holy"),s("fear",0,2,280),s("heal",20)],34,24)]],
	["sanctity",[
	r("blessing","Kutsama",[s("shield",25,6),c(["fear"])],8,8),
	r("holy_vessel","Kutsal Beden",[],0,0,passive({}, {"curse_resistance":0.2,"poison_resistance":0.1})),
	r("sanctified_ground","Arı Zemin",[z(170,8,2,[c(["poison","fear"]),s("shield",10,3)],false)],18,13),
	r("courage","Cesaret Duası",[s("summon_buff",0.25,8),c(["fear","weaken"])],15,12),
	r("purity_aura","Saflık Aurası",[z(180,10,2,[c(),s("heal_party",7)],true)],24,18),
	r("martyr_ward","Şehit Siperi",[s("shield",65,7),s("heal_party",25)],18,16,{"health_cost":15}),
	r("divine_armor","İlahi Zırh",[],0,0,passive({}, {"armor":8,"fire_resistance":0.15,"lightning_resistance":0.15})),
	r("holy_refuge","Kutsal Sığınak",[z(230,12,1.5,[s("shield",15,2),s("heal",7),s("weaken",0.3,2)],false)],38,30)]]]

static func plague_doctor() -> Array:
	return [
	["toxins",[
	r("injection","Zehir Enjeksiyonu",[p(0.8,"poison",380,800)],5,2),
	r("sealed_mask","Mühürlü Maske",[],0,0,passive({}, {"poison_resistance":0.25,"disease_resistance":0.2})),
	r("toxic_flask","Zehir Şişesi",[p(0.7,"poison",500,300,0,1,0,120)],12,6),
	r("miasma","Zehirli Sis",[z(160,8,1,[a(0.4,160,"poison"),s("weaken",0.15,1.5)],false)],18,12),
	r("contagion","Bulaşma",[chain(0.85,"poison",5,160,0.9)],20,9),
	r("septic_cut","Septik Kesik",[a(1.1,85,"poison"),s("bleed",0.35,5,85)],14,7),
	r("virulence","Öldürücü Toksin",[],0,0,passive({"magical_damage":0.12},{"critical_chance":0.025})),
	r("plague_front","Veba Cephesi",[z(260,10,1,[a(0.6,260,"poison"),s("vulnerable",0.2,1.5)],false,100)],36,26)]],
	["medicine",[
	r("antidote","Panzehir",[c(["poison"],30),s("heal",10)],8,7),
	r("anatomy","Anatomi",[],0,0,passive({"max_hp":0.1},{"critical_damage":0.15})),
	r("surgery","Acil Cerrahi",[s("heal",40),c([],0,35)],16,14),
	r("stimulant","Uyarıcı",[s("stamina",35),b(5,{"movement_speed":0.2,"attack_speed":0.15})],12,12),
	r("field_hospital","Sahra Hastanesi",[z(180,10,2,[s("heal",10),s("heal_party",10),c([],5,5)],false)],25,20),
	r("experimental_serum","Deneysel Serum",[b(8,{"magical_damage":0.35}),s("mana",20)],12,18,{"health_cost":15}),
	r("hardened_organs","Dayanıklı Organlar",[],0,0,passive({}, {"disease_resistance":0.25,"max_stamina":20})),
	r("universal_cure","Evrensel Tedavi",[c([],60,50),s("heal",45),s("heal_party",35)],34,30)]],
	["alchemy",[
	r("acid_flask","Asit Şişesi",[p(0.9,"poison",450,350,0,1,0,80),s("vulnerable",0.15,4,120)],9,5),
	r("glasswork","Cam Ustalığı",[],0,0,passive({}, {"max_mana":25,"fire_resistance":0.1})),
	r("incendiary","Yanıcı Karışım",[p(1.2,"fire",500,300,0,1,0,135)],16,8),
	r("freezing_mix","Dondurucu Karışım",[p(0.8,"cold",500,350,0,1,0,150)],16,9),
	r("smoke_bomb","Duman Bombası",[s("stealth",0.2,4),s("weaken",0.4,4,170)],14,12),
	r("mine_vial","Şişe Mayını",[t(1.5,130,14,"poison")],19,12),
	r("volatile_formula","Uçucu Formül",[],0,0,passive({"magical_damage":0.08,"casting_speed":0.12})),
	r("red_reaction","Kızıl Tepkime",[p(1.2,"fire",600,300,0,3,25,100),z(160,6,1,[a(0.4,160,"poison")],false,100)],32,24)]]]

static func blood_mage() -> Array:
	return [
	["hemomancy",[
	r("blood_bolt","Kan Oku",[p(1.3,"blood",600,650)],2,2,{"health_cost":6}),
	r("deep_veins","Derin Damar",[],0,0,passive({"max_hp":0.15})),
	r("blood_fan","Kan Yelpazesi",[p(0.8,"blood",500,600,1,3,25)],5,5,{"health_cost":12}),
	r("rupture","Damar Yırt",[s("bleed",0.5,6,160),a(0.6,160,"blood")],6,8,{"health_cost":10}),
	r("red_lance","Kızıl Mızrak",[p(2.1,"blood",800,850,3)],8,8,{"health_cost":16}),
	r("wounded_burst","Yaralı Patlama",[a(1.2,190,"blood",{"missing_health_bonus":4})],6,10,{"health_cost":8}),
	r("arterial_mastery","Damar Ustalığı",[],0,0,passive({"magical_damage":0.15},{"critical_damage":0.15})),
	r("blood_storm","Kan Fırtınası",[z(240,8,1,[a(0.9,240,"blood")],true)],15,24,{"health_cost":30})]],
	["siphoning",[
	r("draining_touch","Emen Dokunuş",[d(0.8,110,0.7)],7,3),
	r("healthy_vessel","Sağlam Damar",[],0,0,passive({}, {"max_hp":25,"disease_resistance":0.1})),
	r("blood_return","Kan Dönüşü",[p(1.1,"blood",600,500,1,1,0,0).merged({"life_steal":0.6})],12,6),
	r("siphon_ring","Emiş Halkası",[d(0.7,200,0.6)],17,8),
	r("crimson_guard","Kızıl Koruma",[s("shield",45,7),d(0.4,130,0.5)],18,12),
	r("blood_chain","Kan Zinciri",[chain(1.1,"blood",4,140,0.8),s("heal",15)],22,12),
	r("endless_vein","Sonsuz Damar",[],0,0,passive({"max_hp":0.1,"max_mana":0.1})),
	r("red_tide","Kızıl Gelgit",[z(240,8,1,[d(0.6,240,0.8)],true)],36,25)]],
	["ritual",[
	r("blood_exchange","Kan Takası",[{"type":"sacrifice","power":15.0,"ratio":2.2}],0,8),
	r("ritual_scar","Ayin Yarası",[],0,0,passive({}, {"curse_resistance":0.2,"armor":5})),
	r("sacrifice_ward","Kurban Siperi",[s("shield",60,8)],5,12,{"health_cost":20}),
	r("blood_circle","Kan Çemberi",[z(150,8,1,[a(0.5,150,"blood"),s("mana",3)],false)],10,14,{"health_cost":15}),
	r("shared_blood","Paylaşılan Kan",[s("heal_party",45),s("summon_buff",0.25,6)],8,13,{"health_cost":20}),
	r("blood_mirror","Kan Aynası",[s("ward",1.5,7,180),b(7,{}, {"armor":8})],12,16,{"health_cost":10}),
	r("red_focus","Kızıl Odak",[],0,0,passive({"casting_speed":0.15},{"critical_chance":0.04})),
	r("scarlet_avatar","Kızıl Avatar",[f("blood",12,{"magical_damage":0.6,"movement_speed":0.2}),z(150,12,2,[d(0.4,150,0.5)],true)],20,30,{"health_cost":25})]]]

static func monk() -> Array:
	return [
	["fists",[
	r("palm","Açık Avuç",[a(0.85,70,"physical",{"max_targets":1}),g("spirit",15,true,70)],0,1.4),
	r("empty_hand","Boş El",[],0,0,passive({"attack_speed":0.15},{"critical_chance":0.02})),
	r("tiger_palm","Kaplan Avucu",[a(1.6,85),k(45,85)],3,4,rc("spirit",15)),
	r("sweeping_kick","Süpüren Tekme",[a(0.9,120),s("stun",0,1,120),g("spirit",10,true,120)],0,6),
	r("dragon_fist","Ejder Yumruğu",[a(2.2,100,"fire",{"arc":90})],8,7,rc("spirit",30)),
	r("hundred_fists","Yüz Yumruk",[{"type":"whirlwind","power":0.4,"radius":100.0,"duration":2.0,"interval":0.2}],6,12,rc("spirit",35)),
	r("pressure_point","Baskı Noktası",[],0,0,passive({}, {"critical_chance":0.06,"critical_damage":0.2})),
	r("heaven_strike","Gök Vuruşu",[a(3.0,150,"holy"),s("stun",0,2,150),k(90,150)],15,22,rc("spirit",60))]],
	["discipline",[
	r("breath","Nefes",[s("stamina",20),g("spirit",20)],0,8),
	r("iron_body","Demir Beden",[],0,0,passive({}, {"armor":6,"block_chance":0.04})),
	r("purifying_breath","Arı Nefes",[c(["poison","fear"],15),s("heal",15)],5,10,rc("spirit",15)),
	r("meditation","Meditasyon",[z(80,6,1,[s("heal",7),s("mana",3)],true),b(6,{"movement_speed":-0.5})],0,14),
	r("iron_skin","Demir Deri",[s("shield",45,6),b(6,{}, {"armor":15})],8,12,rc("spirit",20)),
	r("return_force","Gücü Geri Ver",[s("ward",1.2,5,120)],10,12,rc("spirit",25)),
	r("balanced_soul","Dengeli Ruh",[],0,0,passive({}, {"curse_resistance":0.15,"poison_resistance":0.15,"max_stamina":15})),
	r("inner_sun","İç Güneş",[s("heal",55),c(),g("spirit",40),s("shield",35,8)],20,28)]],
	["wind",[
	r("wind_step","Rüzgâr Adımı",[{"type":"dash","distance":150.0},g("spirit",10)],0,6),
	r("light_foot","Hafif Ayak",[],0,0,passive({"movement_speed":0.12},{"dodge":0.03})),
	r("flying_kick","Uçan Tekme",[{"type":"dash","distance":190.0},a(1.2,85),s("stun",0,0.7,85)],5,7),
	r("wind_ring","Rüzgâr Halkası",[k(100,170),s("weaken",0.25,4,170)],8,9,rc("spirit",15)),
	r("cloud_walk","Bulut Yürüyüşü",[s("stealth",0.3,4),b(4,{"movement_speed":0.4})],10,12),
	r("rushing_wind","Akan Rüzgâr",[z(130,6,0.8,[a(0.35),k(15,130)],true)],12,15,rc("spirit",30)),
	r("flow","Akış",[],0,0,passive({"attack_speed":0.1},{"dodge":0.06})),
	r("storm_form","Fırtına Biçimi",[f("wind",10,{"movement_speed":0.45,"attack_speed":0.4},{"dodge":0.2}),g("spirit",25)],20,24)]]]

static func witch() -> Array:
	return [
	["hexes",[
	r("evil_eye","Kem Göz",[s("weaken",0.3,5,160)],7,5),
	r("forbidden_words","Yasak Sözcükler",[],0,0,passive({}, {"curse_resistance":0.2,"max_mana":15})),
	r("hex_bolt","Lanet Oku",[p(1.1,"curse",600,500,1)],10,4),
	r("misfortune","Talihsizlik",[s("vulnerable",0.3,6,190),s("weaken",0.15,6,190)],15,9),
	r("nightmare","Kâbus",[s("fear",0,2.5,190),a(0.5,190,"curse")],18,11),
	r("curse_chain","Lanet Zinciri",[chain(0.9,"curse",5,160,0.9)],22,12),
	r("hex_mastery","Lanet Ustalığı",[],0,0,passive({"magical_damage":0.12},{"critical_chance":0.03})),
	r("black_sabbath","Kara Ayin",[z(250,9,1.5,[a(0.6,250,"curse"),s("fear",0,0.8),s("vulnerable",0.2,2)],false)],38,28)]],
	["brews",[
	r("bitter_brew","Acı Dem",[s("heal",20),s("mana",10)],5,8),
	r("cauldron_wisdom","Kazan Bilgeliği",[],0,0,passive({}, {"poison_resistance":0.2,"max_hp":15})),
	r("witchfire","Cadı Ateşi",[p(1.1,"fire",500,350,0,1,0,100)],13,6),
	r("sleep_draught","Uyku Şurubu",[t(0.1,160,10,"stun")],15,10),
	r("cleansing_brew","Arı Dem",[c([],30,20),s("stamina",25)],16,12),
	r("toxic_cauldron","Zehir Kazanı",[z(190,10,1,[a(0.4,190,"poison")],false)],23,16),
	r("brew_master","Dem Ustası",[],0,0,passive({"max_mana":0.15},{"disease_resistance":0.2})),
	r("moon_elixir","Ay İksiri",[f("moon",12,{"magical_damage":0.4,"casting_speed":0.3}),s("heal",35),c()],32,28)]],
	["moon",[
	r("moon_dart","Ay İğnesi",[p(0.9,"shadow",650,650),g("spirit",10)],6,3),
	r("night_eyes","Gece Gözleri",[w("reveal",360,15)],5,8),
	r("veil","Gece Tülü",[s("stealth",0.6,5),c(["fear"])],12,12),
	r("moon_ward","Ay Siperi",[s("shield",35,7),s("ward",0.5,7,150)],16,12),
	r("astral_thread","Astral İplik",[d(0.9,200,0.5),s("pull",100,0,200)],18,10),
	r("lunar_circle","Ay Çemberi",[z(180,8,2,[s("mana",6),s("heal",6),s("weaken",0.15,2.5)],false)],22,16),
	r("moon_blood","Ay Kanı",[],0,0,passive({}, {"cold_resistance":0.2,"curse_resistance":0.15})),
	r("eclipse","Tutulma",[a(2.0,240,"shadow"),s("stealth",0.9,7),s("shield",40,7)],32,25,rc("spirit",40))]]]

static func guardian() -> Array:
	return [
	["shieldwall",[
	r("shield_up","Kalkan Kaldır",[s("shield",28,5),g("rage",10)],0,7),
	r("tower_training","Kule Eğitimi",[],0,0,passive({}, {"block_chance":0.08,"armor":5})),
	r("bash","Siper Tokadı",[a(0.7,90),s("stun",0,1.4,90),g("rage",10,true,90)],0,5),
	r("brace","Sıkı Dur",[b(7,{"movement_speed":-0.25},{"armor":25,"block_chance":0.15})],5,12),
	r("shield_throw","Kalkan Fırlat",[p(1.3,"physical",450,500,2)],8,8,rc("rage",15)),
	r("rebuff","Geri Çevir",[s("ward",1.0,6,130),k(60,130)],8,12),
	r("fortress_body","Kale Beden",[],0,0,passive({"max_hp":0.15},{"armor":7})),
	r("unbreakable_wall","Kırılmaz Duvar",[s("shield",100,10),b(10,{"movement_speed":-0.3},{"armor":35})],18,28,rc("rage",45))]],
	["protection",[
	r("rally_guard","Toplanma Siperi",[s("shield",20,5),s("heal_party",12)],8,8),
	r("vigilance","Tetikte",[],0,0,passive({}, {"dodge":0.03,"curse_resistance":0.1})),
	r("taunting_blow","Meydan Okuyan Darbe",[a(0.8,120),s("weaken",0.35,5,190)],8,7),
	r("protective_ground","Koruyucu Zemin",[z(180,8,2,[s("shield",15,3),s("heal_party",6)],false)],15,14),
	r("rescue_charge","Kurtarma Hücumu",[{"type":"dash","distance":190.0},s("stun",0,1.2,120),s("heal_party",18)],15,12),
	r("shared_courage","Ortak Cesaret",[c(["fear","weaken"]),s("summon_buff",0.25,8)],14,14),
	r("unyielding_watch","Yılmaz Nöbet",[],0,0,passive({}, {"fire_resistance":0.12,"cold_resistance":0.12,"poison_resistance":0.12})),
	r("safe_haven","Güvenli Liman",[z(240,12,1.5,[s("shield",20,2),s("heal_party",10),s("weaken",0.25,2)],true)],30,30)]],
	["control",[
	r("sweep","Siper Süpürüşü",[a(0.8,130),k(40,130)],0,4),
	r("heavy_hands","Ağır Eller",[],0,0,passive({"physical_damage":0.1},{"max_stamina":15})),
	r("ground_lock","Zemine Çak",[s("stun",0,1.5,160),g("rage",15,true,160)],5,8),
	r("hook_chain","Kanca Zinciri",[s("pull",280,0,220),a(0.5,120)],8,9),
	r("crushing_line","Ezen Hat",[{"type":"dash","distance":150.0},a(1.5,140),k(90,140)],12,10,rc("rage",20)),
	r("punishment","Cezalandırma",[a(1.7,100),s("vulnerable",0.3,6,100)],12,9),
	r("iron_grip","Demir Kavrama",[],0,0,passive({}, {"critical_damage":0.25,"armor":5})),
	r("earth_shackle","Toprak Prangası",[z(220,8,1.5,[s("stun",0,0.7),a(0.55)],false)],25,24,rc("rage",40))]]]

static func spirit_caller() -> Array:
	return [
	["astral",[
	r("spirit_bolt","Ruh Oku",[p(0.9,"shadow",650,600),g("spirit",12)],5,2),
	r("thin_veil","İnce Perde",[],0,0,passive({}, {"dodge":0.04,"max_mana":20})),
	r("phase_step","Faz Adımı",[{"type":"teleport","distance":200.0},s("stealth",0.4,2)],12,8),
	r("astral_spear","Astral Mızrak",[p(1.8,"shadow",800,800,3)],14,7,rc("spirit",20)),
	r("ghost_form","Hayalet Biçimi",[f("ghost",8,{"movement_speed":0.3},{"dodge":0.25}),c(["freeze","poison"])],18,14),
	r("astral_rift","Astral Yarık",[z(180,6,1,[a(0.65,180,"shadow"),s("pull",80,0,180)],false,100)],24,14),
	r("ether_body","Eter Beden",[],0,0,passive({}, {"curse_resistance":0.2,"cold_resistance":0.1})),
	r("astral_avatar","Astral Avatar",[f("astral",12,{"magical_damage":0.5,"movement_speed":0.35},{"dodge":0.2}),p(1.5,"shadow",850,700,4)],32,28,rc("spirit",50))]],
	["bonds",[
	r("soul_thread","Ruh İpliği",[d(0.65,150,0.6),g("spirit",10,true,150)],7,4),
	r("bondkeeper","Bağ Koruyucu",[],0,0,passive({"max_hp":0.08},{"max_mana":15})),
	r("shared_life","Ortak Yaşam",[s("heal_party",30),s("heal",15)],18,10),
	r("spirit_rally","Ruh Toplanması",[s("summon_buff",0.4,8),g("spirit",20)],18,13),
	r("soul_chain","Ruh Zinciri",[chain(1.0,"shadow",5,170,0.85)],22,11,rc("spirit",15)),
	r("recall_soul","Ruhu Geri Çağır",[{"type":"revive_party"},s("heal_party",15)],30,25,rc("spirit",25)),
	r("strong_tether","Sağlam Bağ",[],0,0,passive({}, {"max_hp":25,"curse_resistance":0.15})),
	r("soul_confluence","Ruh Kavşağı",[z(230,10,2,[s("heal_party",12),s("summon_buff",0.35,3),d(0.35,230,0.5)],true)],38,28,rc("spirit",45))]],
	["echoes",[
	r("echo_totem","Yankı Totemi",[z(140,6,1.5,[a(0.5,140,"shadow")],false,70)],10,8),
	r("listener","Dinleyici",[w("reveal",400,20),g("spirit",10)],6,10),
	r("dread_echo","Dehşet Yankısı",[z(170,5,2,[s("fear",0,1),a(0.3,170,"shadow")],false)],16,11),
	r("ward_echo","Siper Yankısı",[z(150,8,2,[s("shield",18,3),s("mana",4)],false)],18,14),
	r("spirit_drain","Ruh Emici",[z(180,8,1,[d(0.4,180,0.7)],false,80)],24,16),
	r("banish","Sürgün Et",[a(1.5,190,"holy"),k(120,190),s("fear",0,1,190)],23,13),
	r("echo_mastery","Yankı Ustalığı",[],0,0,passive({"magical_damage":0.12,"casting_speed":0.1})),
	r("choir","Ruhlar Korosu",[z(260,12,1,[chain(0.6,"shadow",4,180),s("heal",5),g("spirit",3)],false)],40,30,rc("spirit",35))]]]

static func build(class_id: String) -> Dictionary:
	var trees: Array = []
	match class_id:
		"barbarian": trees=barbarian()
		"paladin": trees=paladin()
		"dark_knight": trees=dark_knight()
		"assassin": trees=assassin()
		"rogue": trees=rogue()
		"archer": trees=archer()
		"mage": trees=mage()
		"elementalist": trees=elementalist()
		"shaman": trees=shaman()
		"druid": trees=druid()
		"priest": trees=priest()
		"plague_doctor": trees=plague_doctor()
		"blood_mage": trees=blood_mage()
		"monk": trees=monk()
		"witch": trees=witch()
		"guardian": trees=guardian()
		"spirit_caller": trees=spirit_caller()
	var result := {}
	for tree in trees:
		var previous := ""
		for i in range(tree[1].size()):
			var row: Array=tree[1][i]
			var skill=Definition.new()
			skill.id=class_id+"_"+row[0]; skill.title=row[1]; skill.tree=tree[0]
			skill.effects.assign(row[2]); skill.mana_cost=row[3]; skill.cooldown=row[4]; skill.required_level=i+1
			if previous != "": skill.prerequisites[previous]=1
			previous=skill.id
			var options: Dictionary=row[5]
			skill.passive=options.has("passive")
			if skill.passive: skill.modifiers=options.passive
			skill.health_cost=float(options.get("health_cost",0)); skill.resource_cost=options.get("resource_cost",{})
			skill.required_form=options.get("required_form",""); skill.requires_stealth=options.get("requires_stealth",false)
			skill.description=describe(skill)
			result[skill.id]=skill
	return result
static func describe(skill) -> String:
	if skill.passive: return "Kalıcı gelişim: "+str(skill.modifiers)
	var parts: Array[String]=[]
	for effect in skill.effects:
		var type: String=effect.type
		var detail=type
		if effect.has("power"): detail+=" %.2f" % float(effect.power)
		if effect.has("element"): detail+=" "+str(effect.element)
		if effect.has("radius") and effect.radius>0: detail+=" · %.0f alan" % effect.radius
		if effect.has("duration") and effect.duration>0: detail+=" · %.1f sn" % effect.duration
		if effect.has("resource"): detail+=" "+str(effect.resource)
		if effect.has("form"): detail+=" "+str(effect.form)
		if effect.has("action"): detail+=" "+str(effect.action)
		if effect.has("pulse"): detail+=" · "+str(effect.pulse)
		parts.append(detail)
	if skill.health_cost>0: parts.append("Can bedeli: %.0f" % skill.health_cost)
	if not skill.resource_cost.is_empty(): parts.append("Kaynak: "+str(skill.resource_cost))
	if skill.requires_stealth: parts.append("Gizlilik gerektirir")
	if skill.required_form!="": parts.append("Biçim: "+skill.required_form)
	return "; ".join(parts)
