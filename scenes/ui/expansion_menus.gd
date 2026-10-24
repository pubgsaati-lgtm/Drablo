extends RefCounted

var main: Node
var selected_id := ""
var selected_stash_id := ""
const GridView = preload("res://scenes/ui/grid_bag.gd")
const SLOT_LABELS := {"head": "Baş", "shoulders": "Omuz", "chest": "Gövde", "hands": "Eldiven", "waist": "Kemer", "legs": "Bacak", "feet": "Çizme", "neck": "Kolye", "ring_left": "Yüzük 1", "ring_right": "Yüzük 2", "main_hand": "Ana El", "off_hand": "Diğer El", "cloak": "Pelerin", "relic": "Yadigâr"}

func panel(title: String, width: float = 1000, height: float = 650) -> VBoxContainer:
	main.get_tree().paused = true
	main.clear_ui()
	var box: VBoxContainer = main.centered_panel(width, height)
	main.label_in(box, title, 26)
	return box

func inventory_menu() -> void:
	selected_id = ""
	var box := panel("ENVANTER · Çok hücreli çanta ve ekipman", 1120, 660)
	main.label_in(box, "Sürükle: taşı · Sağ tık: kullan/kuşan · Seçili eşya için aşağıdaki işlemler", 14)
	var row := HBoxContainer.new()
	box.add_child(row)
	var left := VBoxContainer.new()
	row.add_child(left)
	var grid = GridView.new()
	left.add_child(grid)
	grid.setup(main.state.bag, main.state.ITEMS)
	var detail: Label = main.label_in(left, "Bir eşya seç.", 15)
	grid.selected.connect(func(id):
		selected_id = id
		var item: Dictionary = main.state.bag.items[id]
		var definition = main.state.ITEMS[item.definition_id]
		detail.text = "%s · Güç %.0f · Dayanıklılık %.0f · Adet %d" % [definition.title, definition.power, item.durability, item.quantity])
	grid.item_activated.connect(func(id):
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
	var equipment := GridContainer.new()
	equipment.columns = 2
	row.add_child(equipment)
	for slot in main.state.bag.equipment:
		var id: String = main.state.bag.equipment[slot]
		var title: String = main.state.ITEMS[main.state.bag.items[id].definition_id].title if not id.is_empty() else "—"
		var button: Button = main.button_in(equipment, SLOT_LABELS.get(slot, slot) + "\n" + title, func(): main.state.unequip_slot(slot); inventory_menu())
		button.custom_minimum_size = Vector2(205, 50)
		button.add_theme_font_size_override("font_size", 13)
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
	main.button_in(box, "Oyuna Dön", main.resume_game)

func skills_menu() -> void:
	var box := panel("YETENEKLER · Kalan puan: %d" % main.state.skill_points, 1100, 650)
	main.label_in(box, "Öğrenilen aktif yeteneği seçtiğin 1–9 yuvasına ata. Ön koşullar ve seviye geçerlidir.", 14)
	var slots := OptionButton.new(); box.add_child(slots)
	for i in range(9):
		var id: String = main.state.hotbar[i]
		slots.add_item("Yuva %d · %s" % [i + 1, main.state.skills.catalog[id].title if main.state.skills.catalog.has(id) else "Boş"])
	var scroll := ScrollContainer.new(); scroll.custom_minimum_size = Vector2(1050, 430); box.add_child(scroll)
	var columns := HBoxContainer.new(); scroll.add_child(columns)
	var trees: Array = []
	for id in main.state.skills.catalog:
		var tree: String = main.state.skills.catalog[id].tree
		if not trees.has(tree): trees.append(tree)
	for tree in trees:
		var column := VBoxContainer.new(); columns.add_child(column)
		main.label_in(column, {"blade": "KILIÇ", "guardian": "MUHAFIZ", "warlord": "SAVAŞ LİDERİ", "bone": "KEMİK", "grave": "MEZAR", "curse": "LANET", "archery": "OKÇULUK", "traps": "TUZAKLAR", "beast": "YABAN"}.get(tree, tree.to_upper()), 21)
		for id in main.state.skills.catalog:
			var skill = main.state.skills.catalog[id]
			if skill.tree != tree: continue
			var rank: int = main.state.skills.ranks.get(id, 0)
			var row := HBoxContainer.new(); column.add_child(row)
			var button: Button = main.button_in(row, "%s [%d/%d]\nSv %d · %d puan" % [skill.title, rank, skill.max_rank, skill.required_level, skill.point_cost], func(): main.state.learn_skill(id); skills_menu())
			button.custom_minimum_size = Vector2(245, 58); button.add_theme_font_size_override("font_size", 13)
			button.tooltip_text = "Mana %.0f · Bekleme %.1f sn\n%s\nÖn koşul: %s" % [skill.mana_cost, skill.cooldown, skill.description, str(skill.prerequisites)]
			if rank > 0 and not skill.passive:
				main.button_in(row, "Ata", func(): main.state.hotbar[slots.selected] = id; skills_menu())
	var actions := HBoxContainer.new(); box.add_child(actions)
	main.button_in(actions, "Puanları geri al", func(): main.state.respec(); skills_menu())
	main.button_in(actions, "Oyuna Dön", main.resume_game)

func camp_menu() -> void:
	var box := panel("HAYATTA KALMA / KAMP", 680, 560)
	var s = main.state.survival
	main.label_in(box, "Açlık %.0f · Susuzluk %.0f · Yorgunluk %.0f\nIslaklık %.0f · Vücut ısısı %.1f °C\nHastalık %.0f · Yaralanma %.0f\n%s · Ateş yakıtı %.0f sn" % [s.hunger, s.thirst, s.fatigue, s.wetness, s.body_temperature, s.disease, s.injury, "İç mekân" if main.world.indoors else "Açık alan", main.state.camp.fuel], 19)
	main.button_in(box, "Ateş yak / besle (1 odun)", func(): main.world.build_fire(); camp_menu())
	main.button_in(box, "Uyu (güvenli barınak/ateş)", func(): main.world.rest_at_camp(); camp_menu())
	main.button_in(box, "Et pişir (çiğ et + odun, ateş gerekli)", func():
		if main.world.near_fire(): main.world.economy.craft("cook")
		camp_menu())
	main.button_in(box, "Bandaj yap (2 kumaş)", func(): main.world.economy.craft("bandage"); camp_menu())
	main.button_in(box, "Çantadan ye / iç / tedavi ol", inventory_menu)
	main.button_in(box, "Oyuna Dön", main.resume_game)

func party_menu() -> void:
	var box := panel("EKİP · %d / 3" % main.state.party.members.size(), 820, 560)
	main.label_in(box, "Emir: " + {"follow": "Takip", "wait": "Bekle", "defend": "Koru", "attack": "Saldır", "retreat": "Geri çekil", "passive": "Pasif", "search": "Araştır"}[main.state.party.order])
	var orders := GridContainer.new(); orders.columns = 4; box.add_child(orders)
	for pair in [["follow", "Takip"], ["wait", "Bekle"], ["defend", "Koru"], ["attack", "Saldır"], ["retreat", "Geri çekil"], ["passive", "Pasif"], ["search", "Araştır"]]:
		main.button_in(orders, pair[1], func(): main.state.party.command(pair[0]); party_menu())
	for member in main.state.party.members:
		main.label_in(box, "%s · %s · Sv %d · HP %.0f/%.0f" % [member.id, member.kind, member.level, member.hp, member.max_hp])
		var row := HBoxContainer.new(); box.add_child(row)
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
	main.button_in(box, "Oyuna Dön", main.resume_game)

func quests_menu() -> void:
	var box := panel("GÖREVLER / DEFINE", 800, 570)
	for id in ["grave_watch", "crypt_path", "lost_cache"]:
		var progress: Dictionary = main.world.journal.progress(id)
		main.label_in(box, "%s · %d / %d%s" % [main.world.journal.catalog[id].title, progress.current, progress.target, " · Ödül alındı" if progress.claimed else ""], 19)
		var button: Button = main.button_in(box, "Ödülü al", func(): main.world.journal.claim(id); quests_menu())
		button.disabled = not progress.complete or progress.claimed
	main.label_in(box, "Eski taş yazıt: Doğudaki mezarlığı geç.\nKripta kapısı yolun sonunda (900, 450).\nMuhafızın ardındaki sandıkta kayıp hazine saklı.", 16)
	main.button_in(box, "Oyuna Dön", main.resume_game)
