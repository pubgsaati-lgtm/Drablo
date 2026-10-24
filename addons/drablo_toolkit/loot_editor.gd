@tool
extends VBoxContainer
var model = preload('res://addons/drablo_toolkit/loot_editor_data.gd').new()
var selection: OptionButton
var identifier: LineEdit
var entries: TextEdit
var weights: Array[SpinBox] = []
var rolls: SpinBox
var minimum_gold: SpinBox
var maximum_gold: SpinBox
var output: TextEdit
var overwrite: CheckBox
func _ready():
 var state = preload('res://systems/character/game_state.gd').new()
 model.configure(state.definitions)
 selection = OptionButton.new(); add_child(selection)
 for id in model.tables: selection.add_item(id)
 selection.item_selected.connect(func(_i): load_table())
 identifier = LineEdit.new(); identifier.placeholder_text = 'Tablo kimliği'; add_child(identifier)
 var label := Label.new(); label.text = 'Eşya havuzu: item ve weight (JSON)'; add_child(label)
 entries = TextEdit.new(); entries.custom_minimum_size = Vector2(280,120); add_child(entries)
 for title in ['Sıradan','Nadir','Epik','Efsanevi','Mitik']:
  var row := HBoxContainer.new(); add_child(row)
  var name_label := Label.new(); name_label.text = title; row.add_child(name_label)
  var number := SpinBox.new(); number.max_value = 100000; number.step = 0.1; row.add_child(number); weights.append(number)
 rolls = number_field('Eşya atışı',1,8)
 minimum_gold = number_field('En az altın',0,100000)
 maximum_gold = number_field('En fazla altın',0,100000)
 overwrite = CheckBox.new(); overwrite.text = 'Tablo dosyasını yedekleyerek güncelle'; add_child(overwrite)
 button('1000 gerçek drop simülasyonu',simulate)
 button('Doğrula ve kaydet',save_table)
 output = TextEdit.new(); output.editable = false; output.custom_minimum_size = Vector2(280,160); add_child(output)
 load_table()
func number_field(title: String, low: float, high: float) -> SpinBox:
 var label := Label.new(); label.text = title; add_child(label)
 var number := SpinBox.new(); number.min_value = low; number.max_value = high; add_child(number); return number
func button(title: String, action: Callable):
 var item := Button.new(); item.text = title; item.pressed.connect(action); add_child(item)
func load_table():
 if selection.item_count == 0: return
 var id := selection.get_item_text(selection.selected)
 var data: Dictionary = model.tables[id]
 identifier.text = id; entries.text = JSON.stringify(data.entries,'  ')
 for i in range(5): weights[i].value = data.rarity_weights[i]
 rolls.value = data.rolls; minimum_gold.value = data.gold[0]; maximum_gold.value = data.gold[1]
func apply_fields() -> bool:
 var parser := JSON.new()
 if parser.parse(entries.text) != OK or not parser.data is Array: output.text = 'Eşya havuzu geçerli JSON dizisi olmalı.'; return false
 var odds: Array = []
 for weight in weights: odds.append(weight.value)
 var ok: bool = model.put(identifier.text,{'entries':parser.data,'rarity_weights':odds,'rolls':int(rolls.value),'gold':[int(minimum_gold.value),int(maximum_gold.value)]})
 if not ok: output.text = model.error
 return ok
func simulate():
 if apply_fields(): output.text = JSON.stringify(model.simulate(identifier.text,1000),'  ')
func save_table():
 if apply_fields():
  output.text = 'Oyun ganimet tabloları kaydedildi.' if model.save('res://data/loot/tables.json',overwrite.button_pressed) else model.error
