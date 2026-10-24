extends RefCounted
var main
var selected := ''
var message := ''
func open(owner) -> void:
 main=owner
 main.get_tree().paused=true; main.clear_ui()
 var box=main.centered_panel(1000,660)
 main.label_in(box,'İŞLEME · RÜN · SOKET',26)
 main.label_in(box,'Altın: %d · En fazla 2 soket ve +5 işleme. Efsun yenilemek eskisini değiştirir.' % main.state.gold,15)
 var row=HBoxContainer.new(); box.add_child(row)
 var scroll=ScrollContainer.new(); scroll.custom_minimum_size=Vector2(400,400); row.add_child(scroll)
 var list=VBoxContainer.new(); scroll.add_child(list)
 for id in main.state.bag.items:
  var item=main.state.bag.items[id]
  var definition=main.state.ITEMS[item.definition_id]
  if not definition.kind in ['weapon','armor']: continue
  main.button_in(list,('▸ ' if id==selected else '')+definition.title+(' [Kilitli]' if item.locked else ''),func(): selected=id; open(main))
 var actions=VBoxContainer.new(); row.add_child(actions)
 if main.state.bag.items.has(selected):
  var item=main.state.bag.items[selected]
  var detail=main.label_in(actions,preload('res://scenes/ui/item_text.gd').describe(item,main.state.ITEMS[item.definition_id]),14)
  detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; detail.custom_minimum_size.x=490
  main.button_in(actions,'İşle +1 · 25 × yeni seviye altın, yeni seviye kadar demir',func(): act('upgrade'))
  for gem in ['ruby','sapphire','ember_rune']:
   main.button_in(actions,'Soket: '+main.state.ITEMS[gem].title+' · 20 altın + 1 taş/rün',func(): act('socket',gem))
  for pair in [['vigor','Can +18'],['siphon','Can / mana çalma +%3'],['ward','Soğuk / zehir direnci +%10']]:
   main.button_in(actions,'Efsun: '+pair[1]+' · 40 altın + 1 esrar tozu',func(): act('enchant',pair[0]))
  main.button_in(actions,'Arındır · 75 altın + ilaç + esrar tozu · Mühür bilgisi gerekir',func(): act('purify'))
 else: main.label_in(actions,'İşlemek için bir eşya seç.',18)
 main.label_in(box,message,15)
 main.button_in(box,'Tüccara dön',main.menus.trade_menu)
 main.button_in(box,'Oyuna Dön',main.resume_game)
func act(operation: String,material: String='') -> void:
 var artisan=preload('res://systems/inventory/item_artisan.gd').new(); artisan.configure(main.state,main.world.economy)
 message='Eşya işlendi.' if artisan.apply(selected,operation,material) else 'İşlem yapılamadı: altın, malzeme, kilit, bilgi veya eşya sınırını kontrol et.'
 open(main)
