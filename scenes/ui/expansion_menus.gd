extends RefCounted

var main: Node
var selected_id := ""
var selected_stash_id := ""
const GridView = preload("res://scenes/ui/grid_bag.gd")
const Icons = preload("res://scenes/ui/icon_factory.gd")
const SLOT_LABELS := {"head": "Baş", "shoulders": "Omuz", "chest": "Gövde", "hands": "Eldiven", "waist": "Kemer", "legs": "Bacak", "feet": "Çizme", "neck": "Kolye", "ring_left": "Yüzük 1", "ring_right": "Yüzük 2", "main_hand": "Ana El", "off_hand": "Diğer El", "cloak": "Pelerin", "relic": "Yadigâr"}

func panel(title: String, width: float = 1000, height: float = 650) -> VBoxContainer:
	main.get_tree().paused = true
	main.clear_ui()
	var box: VBoxContainer = main.centered_panel(width, height)
	var header: Label = main.label_in(box,title,25)
	header.add_theme_color_override("font_color",Color("#e1bc7b"))
	var line := HSeparator.new()
	line.add_theme_constant_override("separation",5)
	box.add_child(line)
	return box

func inventory_menu() -> void:
	selected_id = ""
	var box := panel("ENVANTER · Çok hücreli çanta ve ekipman", 1120, 660)
	main.label_in(box, "Sürükle: taşı · Sağ tık: kullan/kuşan · Seçili eşya için aşağıdaki işlemler", 14)
	var row := HBoxContainer.new()
	box.add_child(row)
	var left := VBoxContainer.new()
	row.add_child(left)
	left.custom_minimum_size.x=618
	var grid = GridView.new()
	left.add_child(grid)
	grid.setup(main.state.bag, main.state.ITEMS)
	var detail_panel := PanelContainer.new()
	detail_panel.custom_minimum_size=Vector2(580,90)
	left.add_child(detail_panel)
	var detail: Label = Label.new()
	detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	detail.clip_text=true
	detail.custom_minimum_size=Vector2(560,76)
	detail.text="Eşyaya tıkla: ayrıntılar burada gösterilecek."
	detail_panel.add_child(detail)
	grid.selected.connect(func(id):
		selected_id = id
		var item: Dictionary = main.state.bag.items[id]
		var definition = main.state.ITEMS[item.definition_id]
		detail.text = "%s   ·   %s\nGüç %.0f   •   Dayanıklılık %.0f   •   Adet %d\n%s" % [definition.title,["Sıradan","Nadir","Epik","Efsanevi","Mitik"][clampi(int(item.get("rarity",definition.rarity)),0,4)],definition.power,item.durability,item.quantity,preload("res://scenes/ui/item_text.gd").describe(item,definition).replace("\n","  •  ").substr(0,260)])
	grid.item_activated.connect(func(id):
		if main.state.ITEMS[main.state.bag.items[id].definition_id].use_effect == "read":
			read_book(main.state.bag.items[id].definition_id); return
		if main.state.ITEMS[main.state.bag.items[id].definition_id].kind == "consumable": main.state.consume_instance(id)
		else: main.state.equip_instance(id)
		inventory_menu())
	var actions := HBoxContainer.new()
	left.add_child(actions)
	main.button_in(actions, "Sırala", func(): main.state.bag.sort_items(); inventory_menu())
	main.button_in(actions, "Kilitle / aç", func():
		if main.state.bag.items.has(selected_id): main.state.bag.set_locked(selected_id, not main.state.bag.items[selected_id].locked)
		grid.refresh())
	main.button_in(actions, "Birini ayır", func():
		if main.state.bag.items.has(selected_id): main.state.bag.split_stack(selected_id, 1)
		grid.refresh())
	main.button_in(actions, "Birleştir", func():
		for id in main.state.bag_ids():
			if id != selected_id and main.state.bag.merge_stacks(id, selected_id): break
		grid.refresh())
	main.button_in(actions, "Yere bırak", func():
		if main.state.bag.items.has(selected_id) and not main.state.bag.items[selected_id].locked:
			var item: Dictionary = main.state.bag.items[selected_id]
			if main.world.spawn_drop(item.definition_id, main.world.player.position + Vector2(20, 0), item.duplicate(true)):
				main.state.bag.items.erase(selected_id); main.world.sync_loot()
		inventory_menu())
	main.label_in(left, "Altın: %d    Hasar: %.1f    Zırh: %.1f" % [main.state.gold, main.state.damage(), main.state.stats().armor])
	var filters := HBoxContainer.new(); left.add_child(filters)
	main.label_in(filters, "Yerdeki ganimet:", 13)
	var minimum := OptionButton.new(); filters.add_child(minimum)
	for rarity in ["Tümü", "Nadir+", "Epik+", "Efsanevi+", "Mitik"]: minimum.add_item(rarity)
	var filter: Dictionary = main.state.quest_flags.get("loot_filter", {"minimum":0,"own_class":false})
	minimum.select(int(filter.minimum))
	var own := CheckButton.new(); own.text = "Sınıfıma uygun"; own.button_pressed = filter.own_class; filters.add_child(own)
	minimum.item_selected.connect(func(index):
		main.state.quest_flags.loot_filter = {"minimum":index,"own_class":own.button_pressed})
	own.toggled.connect(func(enabled):
		main.state.quest_flags.loot_filter = {"minimum":minimum.selected,"own_class":enabled})
	main.label_in(left, "Alt tuşu: filtrelenen ganimetleri de göster", 12)
	var gear_panel := VBoxContainer.new()
	row.add_child(gear_panel)
	main.label_in(gear_panel,"EKİPMAN",19)
	var equipment := GridContainer.new()
	equipment.columns = 2
	gear_panel.add_child(equipment)
	for slot in main.state.bag.equipment:
		var id: String = main.state.bag.equipment[slot]
		var title: String = main.state.ITEMS[main.state.bag.items[id].definition_id].title if not id.is_empty() else "—"
		var button: Button = main.button_in(equipment, SLOT_LABELS.get(slot, slot) + "\n" + title, func():
			if main.state.bag.items.has(selected_id): main.state.equip_instance(selected_id, slot)
			else: main.state.unequip_slot(slot)
			inventory_menu())
		button.custom_minimum_size = Vector2(197,46)
		button.add_theme_font_size_override("font_size",12)
		if not id.is_empty():
			button.add_theme_color_override("font_color",main.state.ITEMS[main.state.bag.items[id].definition_id].tint.lightened(0.25))
	main.button_in(box, "Oyuna Dön", main.resume_game)

func stash_menu() -> void:
	selected_id = ""; selected_stash_id = ""
	var box := panel("KASA · Eşyayı seç, aktar", 1080, 670)
	var row := HBoxContainer.new(); box.add_child(row)
	var bag_view = GridView.new(); bag_view.scale = Vector2(0.75, 0.75)
	row.add_child(bag_view); bag_view.setup(main.state.bag, main.state.ITEMS)
	bag_view.selected.connect(func(id): selected_id = id)
	var stash_scroll := ScrollContainer.new(); stash_scroll.custom_minimum_size = Vector2(420, 410); row.add_child(stash_scroll)
	var list := VBoxContainer.new(); stash_scroll.add_child(list)
	for id in main.state.stash.items:
		var item: Dictionary = main.state.stash.items[id]
		main.button_in(list, main.state.ITEMS[item.definition_id].title + " ×" + str(item.quantity), func(): selected_stash_id = id)
	var actions := HBoxContainer.new(); box.add_child(actions)
	main.button_in(actions, "Çantadan kasaya", func():
		main.state.bag.transfer_to(selected_id, main.state.stash); stash_menu())
	main.button_in(actions, "Kasadan çantaya", func():
		main.state.stash.transfer_to(selected_stash_id, main.state.bag); stash_menu())
	main.button_in(actions, "Bekleyen ganimet", overflow_menu)
	main.button_in(box, "Oyuna Dön", main.resume_game)

func skills_menu() -> void:
	var box := panel("YETENEK AĞACI · %d puan" % main.state.skill_points,1100,665)
	main.label_in(box,"Üç uzmanlık · Yeteneğe tıkla ve geliştir · Öğrenilenleri 1–9'a ata",13)
	var top := HBoxContainer.new(); box.add_child(top)
	main.label_in(top,"Hızlı bar:",13)
	var slots := OptionButton.new(); slots.custom_minimum_size.x=310; top.add_child(slots)
	for i in range(9):
		var hot_id: String=main.state.hotbar[i]
		slots.add_item("%d · %s" % [i+1,main.state.skills.catalog[hot_id].title if main.state.skills.catalog.has(hot_id) else "Boş"])
	var detail_panel := PanelContainer.new(); detail_panel.custom_minimum_size.y=106; box.add_child(detail_panel)
	var detail_scroll := ScrollContainer.new()
	detail_scroll.custom_minimum_size=Vector2(970,96)
	detail_panel.add_child(detail_scroll)
	var detail := Label.new()
	detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	detail.custom_minimum_size.x=945
	detail.text="Bir yeteneğin üzerine gel: mana, bekleme ve ön koşullarını incele."
	detail_scroll.add_child(detail)
	var scroll := ScrollContainer.new(); scroll.custom_minimum_size=Vector2(1000,350);box.add_child(scroll)
	var columns := HBoxContainer.new();columns.add_theme_constant_override("separation",10);scroll.add_child(columns)
	var trees: Array=[]
	for id in main.state.skills.catalog:
		var tree: String=main.state.skills.catalog[id].tree
		if not trees.has(tree): trees.append(tree)
	for tree in trees:
		var column := VBoxContainer.new()
		column.custom_minimum_size.x=313
		column.add_theme_constant_override("separation",5)
		columns.add_child(column)
		var section := PanelContainer.new();column.add_child(section)
		var heading: Label = main.label_in(section,{"blade":"KILIÇ","guardian":"MUHAFIZ","warlord":"SAVAŞ LİDERİ","bone":"KEMİK","grave":"MEZAR","curse":"LANET","archery":"OKÇULUK","traps":"TUZAKLAR","beast":"YABAN"}.get(tree,tree.to_upper()),18)
		heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		for id in main.state.skills.catalog:
			var skill=main.state.skills.catalog[id]
			if skill.tree!=tree:continue
			var rank: int=main.state.skills.ranks.get(id,0)
			var skill_row := HBoxContainer.new();column.add_child(skill_row)
			var symbol: String="◆" if skill.passive else "✦"
			var entry: Button = main.button_in(skill_row,"%s  %s   [%d/%d]\nSv %d  •  %d puan" % [symbol,skill.title,rank,skill.max_rank,skill.required_level,skill.point_cost],func():
				main.state.learn_skill(id)
				skills_menu())
			entry.custom_minimum_size=Vector2(247,49)
			entry.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			entry.add_theme_font_size_override("font_size",12)
			if rank>0:entry.add_theme_color_override("font_color",Color("ebc27b"))
			if not skill.icon_path.is_empty():
				entry.icon=load(skill.icon_path)
			else:
				var effect: Dictionary = skill.effects[0] if not skill.effects.is_empty() else {}
				var color:Color=preload("res://systems/skills/skill_presentation.gd").profile(main.state.class_id,id,effect).color
				entry.icon=Icons.icon(id,"skill",str(effect.get("type","passive")),color)
			entry.expand_icon=true
			entry.add_theme_constant_override("icon_max_width",36)
			var pre: Array[String]=[]
			for requirement in skill.prerequisites:
				if main.state.skills.catalog.has(requirement):
					pre.append("%s (%d)" % [main.state.skills.catalog[requirement].title,int(skill.prerequisites[requirement])])
			var info: String="%s  ·  %s\nMana %.0f · Can %.0f · Bekleme %.1f sn · Seviye %d\n%s\nÖn koşullar: %s" % [skill.title,"PASİF" if skill.passive else "AKTİF",skill.mana_cost,skill.health_cost,skill.cooldown,skill.required_level,skill.description," · ".join(pre) if not pre.is_empty() else "Yok"]
			entry.mouse_entered.connect(func(): detail.text=info)
			entry.tooltip_text=""
			if rank>0 and not skill.passive:
				var assign: Button = main.button_in(skill_row,"ATA",func(): main.state.hotbar[slots.selected]=id;skills_menu())
				assign.custom_minimum_size=Vector2(48,49)
	var actions := HBoxContainer.new();box.add_child(actions)
	main.button_in(actions,"Puanları geri al",func():main.state.respec();skills_menu())
	main.button_in(actions,"Oyuna Dön",main.resume_game)

func camp_menu() -> void:
	var box := panel("HAYATTA KALMA / KAMP", 680, 560)
	var s = main.state.survival
	var conditions: Array[String] = []
	for effect in s.status_labels(): conditions.append("%s · %s" % [effect.title, effect.stage])
	if not conditions.is_empty():
		var condition_label: Label = main.label_in(box, ", ".join(conditions), 14)
		condition_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	main.label_in(box, "Açlık %.0f · Susuzluk %.0f · Yorgunluk %.0f\nIslaklık %.0f · Vücut ısısı %.1f °C\nHastalık %.0f · Yaralanma %.0f\n%s · Ateş yakıtı %.0f sn" % [s.hunger, s.thirst, s.fatigue, s.wetness, s.body_temperature, s.disease, s.injury, "İç mekân" if main.world.indoors else "Açık alan", main.state.camp.fuel], 19)
	main.button_in(box, "Ateş yak / besle (1 odun)", func(): main.world.build_fire(); camp_menu())
	main.button_in(box, "Uyu (güvenli barınak/ateş)", func(): main.world.rest_at_camp(); camp_menu())
	main.button_in(box, "Et pişir (çiğ et + odun, ateş gerekli)", func():
		if main.world.near_fire(): main.world.economy.craft("cook")
		camp_menu())
	main.button_in(box, "Bandaj yap (2 kumaş)", func(): main.world.economy.craft("bandage"); camp_menu())
	main.button_in(box, "Çantadan ye / iç / tedavi ol", inventory_menu)
	main.button_in(box, "Öğrenilen tarifler ve üretim", crafting_menu)
	main.button_in(box, "Meşale ve fener", lighting_menu)
	main.button_in(box, "Çadır, yatak ve dinlenme", camp_equipment_menu)
	main.button_in(box, "Oyuna Dön", main.resume_game)

func party_menu() -> void:
	var box := panel("EKİP · %d / 3" % main.state.party.members.size(), 960, 690)
	main.label_in(box, "Emir: " + {"follow": "Takip", "wait": "Bekle", "defend": "Koru", "attack": "Saldır", "retreat": "Geri çekil", "passive": "Pasif", "search": "Araştır"}[main.state.party.order])
	var orders := GridContainer.new(); orders.columns = 4; box.add_child(orders)
	for pair in [["follow", "Takip"], ["wait", "Bekle"], ["defend", "Koru"], ["attack", "Saldır"], ["retreat", "Geri çekil"], ["passive", "Pasif"], ["search", "Araştır"]]:
		main.button_in(orders, pair[1], func(): main.state.party.command(pair[0]); party_menu())
	for member in main.state.party.members:
		var kind_name: String={"skeleton":"İskelet Savaşçı","skeleton_mage":"İskelet Büyücü","skeleton_beast":"Kemik Yaratık","dead_warrior":"Diriltilmiş Savaşçı","zombie":"Zombi","spirit":"Ruh","wolf":"Kurt","bear":"Ayı","boar":"Yaban Domuzu","raven":"Kuzgun","guard":"Muhafız","priest":"Şifacı"}.get(member.kind,member.kind.capitalize())
		var member_title := "%s · Sv %d · HP %.0f/%.0f" % [kind_name,member.level,member.hp,member.max_hp]
		var member_panel := PanelContainer.new();box.add_child(member_panel)
		main.label_in(member_panel,member_title,17)
		main.label_in(box, "Sadakat %.0f · Bağ %.0f · Eğitim %d" % [member.get("loyalty", 100), member.get("bond", 0), member.get("training", 0)], 13)
		var row := HBoxContainer.new(); box.add_child(row)
		main.button_in(row, "Ekipman / Çanta", func(): companion_inventory(member.id))
		main.button_in(row, "Besle", func():
			if main.world.has_method("feed_companion"): main.world.feed_companion(member.id)
			party_menu())
		main.button_in(row, "Eğit", func():
			if main.world.has_method("train_companion"): main.world.train_companion(member.id)
			party_menu())
		main.button_in(row, "İyileştir (1 iksir)", func():
			if member.hp > 0 and member.hp < member.max_hp and main.state.remove_material("potion"):
				main.state.party.heal_member(member.id, 40)
			party_menu())
		main.button_in(row, "Dirilt (20 mana)", func():
			if main.state.mana >= 20 and main.state.party.revive(member.id): main.state.mana -= 20
			party_menu())
	main.label_in(box, "Necromancer: cesede yaklaş, R.\nAvcı: batıdaki kurda E ile üç kez çiğ et ver.", 15)
	main.button_in(box, "Oyuna Dön", main.resume_game)

func trade_menu() -> void:
	var box := panel("KÜLKAPI TÜCCARI · %d altın" % main.state.gold, 950, 650)
	var scroll := ScrollContainer.new(); scroll.custom_minimum_size = Vector2(900, 450); box.add_child(scroll)
	var columns := HBoxContainer.new(); scroll.add_child(columns)
	var stock := VBoxContainer.new(); columns.add_child(stock)
	for id in main.world.economy.prices:
		var price: Dictionary = main.world.economy.prices[id]
		main.button_in(stock, "%s · %d altın" % [main.state.ITEMS[id].title, price.buy], func(): main.world.economy.buy(id); trade_menu())
	var selling := VBoxContainer.new(); columns.add_child(selling)
	main.label_in(selling, "Çantadan sat / ekipmanı tamir et")
	for id in main.state.bag_ids():
		var item: Dictionary = main.state.bag.items[id]
		main.button_in(selling, "Sat: " + main.state.ITEMS[item.definition_id].title, func(): main.world.economy.sell(id); trade_menu())
	for slot in main.state.bag.equipment:
		var id: String = main.state.bag.equipment[slot]
		if not id.is_empty(): main.button_in(selling, "Tamir: " + main.state.ITEMS[main.state.bag.items[id].definition_id].title, func(): main.world.economy.repair(id); trade_menu())
	main.button_in(box, "İşleme / Rün / Soket", func(): preload("res://scenes/ui/artisan_menu.gd").new().open(main))
	main.button_in(box, "Oyuna Dön", main.resume_game)

func quests_menu() -> void:
	var box := panel("GÖREVLER / DEFINE", 800, 570)
	var scroll := ScrollContainer.new(); scroll.custom_minimum_size = Vector2(740, 380); box.add_child(scroll)
	var list := VBoxContainer.new(); scroll.add_child(list)
	var story = preload("res://systems/quests/dialogue_service.gd").new()
	if story.configure(main.state,main.world.economy):
		for id in story.catalog.quests:
			var p: Dictionary = story.progress(id)
			if p.accepted: main.label_in(list,"%s · %d / %d · %s" % [story.catalog.quests[id].title,p.current,p.target,"Ödül alındı" if p.claimed else "Görevi veren kişiyle konuş"],18)
	for id in main.world.journal.catalog:
		var progress: Dictionary = main.world.journal.progress(id)
		main.label_in(list, "%s · %d / %d%s" % [main.world.journal.catalog[id].title, progress.current, progress.target, " · Ödül alındı" if progress.claimed else ""], 19)
		var button: Button = main.button_in(list, "Ödülü al", func(): main.world.journal.claim(id); quests_menu())
		button.disabled = not progress.complete or progress.claimed
	main.label_in(box, "Eski taş yazıt: Doğudaki mezarlığı geç.\nKripta kapısı yolun sonunda (900, 450).\nMuhafızın ardındaki sandıkta kayıp hazine saklı.", 16)
	main.button_in(box, "Oyuna Dön", main.resume_game)

func read_book(id: String, page: int = 0) -> void:
	if not main.world.economy.read_book(id): return
	var pages: Array = main.world.economy.book_pages(id)
	var box := panel(main.state.ITEMS[id].title, 740, 530)
	var body: Label = main.label_in(box, pages[clampi(page, 0, pages.size() - 1)], 22)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(680, 280)
	main.label_in(box, "Sayfa %d / %d · Bilgi karaktere işlendi" % [page + 1, pages.size()])
	var row := HBoxContainer.new(); box.add_child(row)
	if page > 0: main.button_in(row, "Önceki", func(): read_book(id, page - 1))
	if page + 1 < pages.size(): main.button_in(row, "Sonraki", func(): read_book(id, page + 1))
	main.button_in(box, "Çantaya dön", inventory_menu)

func crafting_menu() -> void:
	var box := panel("ÜRETİM VE ÖĞRENİLEN BİLGİ", 830, 620)
	for id in main.world.economy.recipes:
		var recipe: Dictionary = main.world.economy.recipes[id]
		var known: bool = recipe.get("knowledge", "").is_empty() or main.state.quest_flags.get("knowledge", {}).get(recipe.get("knowledge", ""), false)
		var materials: Array[String] = []
		for item in recipe.inputs: materials.append("%s ×%d" % [main.state.ITEMS[item].title, recipe.inputs[item]])
		var needs_fire: bool = recipe.get('requires_fire',false) or id in ["cook", "herbal_tea", "fish_stew", "purify_water"]
		var available: bool = known and (not needs_fire or main.world.near_fire())
		var button: Button = main.button_in(box, str(recipe.get("title", {"cook":"Et pişir", "bandage":"Bandaj"}.get(id,id))) + " · " + ", ".join(materials) + ("" if known else " · Kitap bilgisi gerekli") + (" · Ateş gerekli" if needs_fire else ""), func():
			if not needs_fire or main.world.near_fire(): main.world.economy.craft(id)
			crafting_menu())
		button.disabled = not available
	main.button_in(box, "Kampa dön", camp_menu)

func companion_inventory(member_id: String) -> void:
	var member = main.state.party.find_member(member_id)
	if member == null: return
	var equipment = preload('res://systems/party/party_equipment.gd').new(); equipment.configure(main.state)
	var pack = equipment.inventory(member_id)
	var box := panel('YOLDAŞ · '+member_id, 1060, 650)
	main.label_in(box,'Yaralanma %.0f · Seçilen eşyayı ver, kuşan veya geri al.' % member.get('injury',0),15)
	var row := HBoxContainer.new(); box.add_child(row)
	var player_scroll := ScrollContainer.new(); player_scroll.custom_minimum_size = Vector2(430,380); row.add_child(player_scroll)
	var player_list := VBoxContainer.new(); player_scroll.add_child(player_list)
	main.label_in(player_list,'SENİN ÇANTAN',18)
	for id in main.state.bag_ids():
		var item: Dictionary = main.state.bag.items[id]
		var line := HBoxContainer.new(); player_list.add_child(line)
		main.button_in(line,'Ver: '+main.state.ITEMS[item.definition_id].title,func(): equipment.give(member_id,id); companion_inventory(member_id))
		if main.state.ITEMS[item.definition_id].use_effect in ['heal','bandage','medicine']:
			main.button_in(line,'Tedavi',func(): equipment.treat(member_id,id); companion_inventory(member_id))
	var companion_scroll := ScrollContainer.new(); companion_scroll.custom_minimum_size = Vector2(510,380); row.add_child(companion_scroll)
	var companion_list := VBoxContainer.new(); companion_scroll.add_child(companion_list)
	main.label_in(companion_list,'YOLDAŞIN ÇANTASI / EKİPMANI',18)
	for id in pack.items:
		var item: Dictionary = pack.items[id]
		var definition = main.state.ITEMS[item.definition_id]
		var line := HBoxContainer.new(); companion_list.add_child(line)
		main.button_in(line,definition.title+' · '+item.location,func():
			if item.location == 'equipment':
				for slot in pack.equipment:
					if pack.equipment[slot] == id: equipment.unequip(member_id,slot); break
			else: equipment.take(member_id,id)
			companion_inventory(member_id))
		if item.location == 'bag':
			for slot in main.state.definitions[item.definition_id].slots:
				main.button_in(line,SLOT_LABELS.get(slot,slot),func(): equipment.equip(member_id,id,slot); companion_inventory(member_id))
	main.label_in(box,'Yoldaş eşyasına tıkla: çantadaysa geri al, kuşanılmışsa çıkar. Hayvanlar ekipman kuşanamaz.',13)
	main.button_in(box,'Ekibe dön',party_menu)

func lighting_menu() -> void:
	var light = main.world.portable_light
	var current: Dictionary = light.status()
	var box := panel('TAŞINABİLİR IŞIK', 700, 470)
	main.label_in(box,'Meşale: %.0f sn · Fener: %.0f sn\nIşık: %s' % [current.torch_fuel,current.lantern_fuel,'Yanıyor' if current.lit else 'Sönük'],20)
	main.label_in(box,'Meşale yağmurda söner. Fener için çantada sağlam fener ve yağ gerekir.',15)
	main.button_in(box,'Meşaleyi yak / söndür',func(): light.toggle('torch'); lighting_menu())
	main.button_in(box,'Meşale yükle (1 meşale)',func(): light.refuel('torch'); lighting_menu())
	main.button_in(box,'Feneri yak / söndür',func(): light.toggle('lantern'); lighting_menu())
	main.button_in(box,'Fener doldur (1 yağ)',func(): light.refuel('lantern'); lighting_menu())
	main.button_in(box,'Kampa dön',camp_menu)

func overflow_menu(page: int = 0) -> void:
	var items: Array = main.state.quest_flags.get('overflow_loot',[])
	var store = preload('res://systems/loot/overflow_store.gd').new(); store.configure(main.state)
	var box := panel('BEKLEYEN GANİMET · %d eşya' % items.size(), 780, 600)
	main.label_in(box,'Yer veya kasa dolduğunda korunan eşyalar. Tıkla: çantaya, yer yoksa kasaya al.',14)
	var scroll := ScrollContainer.new(); scroll.custom_minimum_size = Vector2(730,400); box.add_child(scroll)
	var list := VBoxContainer.new(); scroll.add_child(list)
	page = clampi(page,0,maxi(0,(items.size()-1)/50))
	for item in items.slice(page*50,mini(items.size(),(page+1)*50)):
		main.button_in(list,main.state.ITEMS[item.definition_id].title+' · Nadirlik '+str(item.get('rarity',0)),func():
			store.claim(item.id); overflow_menu(page))
	var row := HBoxContainer.new(); box.add_child(row)
	if page > 0: main.button_in(row,'Önceki',func(): overflow_menu(page-1))
	if (page+1)*50 < items.size(): main.button_in(row,'Sonraki',func(): overflow_menu(page+1))
	main.button_in(row,'Kasaya dön',stash_menu)

func dialogue_menu(speaker: String, node: String = "", message: String = "") -> void:
	var service = preload("res://systems/quests/dialogue_service.gd").new()
	if not service.configure(main.state,main.world.economy): return
	var view: Dictionary = service.open(speaker,node)
	if view.is_empty(): return
	var box := panel(view.title, 850, 620)
	var body: Label = main.label_in(box,view.text,22)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(780,120)
	main.label_in(box,"İtibar: %d · İlişki: %d" % [service.flags().reputation,service.flags().relationships.get(speaker,0)],16)
	if not message.is_empty(): main.label_in(box,message,16)
	var scroll := ScrollContainer.new(); scroll.custom_minimum_size = Vector2(780,300); box.add_child(scroll)
	var list := VBoxContainer.new(); scroll.add_child(list)
	for choice in view.choices:
		var button: Button = main.button_in(list,choice.text,func():
			var result: Dictionary = service.choose(speaker,view.node,choice.id)
			if result.ok and result.service == "trade": trade_menu()
			else:
				if result.ok and choice.has("recruit") and main.world.has_method("refresh_companions"): main.world.refresh_companions()
				dialogue_menu(speaker,result.next,result.message))
		button.disabled = not choice.enabled
		button.tooltip_text = choice.reason
	main.button_in(box,"Konuşmayı bitir",main.resume_game)

func camp_equipment_menu() -> void:
	var box=panel('KAMP EKİPMANI',720,580)
	var camp=main.world.camp_shelter
	main.label_in(box,'Çadır yağmurdan korur. Yatak veya tulum uyku sağlar. Açıkta uyku risklidir.',16)
	for kind in ['tent','bedroll','sleeping_bag']:
		var title: String=main.state.ITEMS[kind].title
		main.button_in(box,title+' kur',func(): camp.deploy(kind); camp_equipment_menu())
		main.button_in(box,title+' topla',func(): camp.pack(kind); camp_equipment_menu())
	for action in ['sit','lie','rest','sleep']:
		var title: String={'sit':'Otur','lie':'Yat','rest':'Dinlen','sleep':'Uyu'}[action]
		main.button_in(box,title,func():
			if camp.rest(action): main.resume_game()
			else: camp_equipment_menu())
	main.button_in(box,'Kampa dön',camp_menu)