@tool
extends VBoxContainer
const Data=preload('res://addons/drablo_toolkit/class_editor_data.gd')
var entries: Array = []
var selection: OptionButton
var fields: Dictionary = {}
var overwrite: CheckBox
var status: Label
func _ready():
 selection = OptionButton.new(); add_child(selection)
 entries = preload('res://systems/character/class_registry.gd').entries()
 for entry in entries: selection.add_item(entry.title)
 selection.item_selected.connect(func(index): fill(entries[index]))
 for key in Data.defaults():
  var label := Label.new(); label.text = key; add_child(label)
  var control: Control
  if key == 'caster': control = CheckBox.new()
  elif key == 'attack_type':
   control = OptionButton.new(); control.add_item('melee'); control.add_item('ranged')
  elif Data.defaults()[key] is Dictionary or Data.defaults()[key] is Array:
   control = TextEdit.new(); control.custom_minimum_size=Vector2(280,100)
  else: control = LineEdit.new()
  fields[key] = control; add_child(control)
 overwrite = CheckBox.new(); overwrite.text = 'Mevcut sınıfı yedekleyerek değiştir'; add_child(overwrite)
 button('Yeni sınıf',func(): fill(Data.defaults()))
 button('Kopyala',func(): fields.id.text += '_copy'; overwrite.button_pressed = false)
 button('Sınıfı oyuna kaydet',save_entry)
 status = Label.new(); status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; add_child(status)
 var hint := Label.new(); hint.text = 'Skill Maker ile bu sınıfa özel yetenekler ekle. Sınıf, karakter seçiminde otomatik görünür.'; hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; add_child(hint)
 if not entries.is_empty(): fill(entries[0])
func button(title: String, callback: Callable):
 var control := Button.new(); control.text = title; control.pressed.connect(callback); add_child(control)
func fill(entry: Dictionary):
 var complete=Data.defaults(); complete.merge(entry,true)
 for key in fields:
  if fields[key] is CheckBox: fields[key].button_pressed = complete[key]
  elif fields[key] is OptionButton: fields[key].select(1 if complete[key]=='ranged' else 0)
  elif fields[key] is TextEdit: fields[key].text=JSON.stringify(complete[key],'  ')
  else: fields[key].text = complete[key]
 overwrite.button_pressed = false
func collect() -> Dictionary:
 var entry := {}
 for key in fields:
  if fields[key] is CheckBox: entry[key] = fields[key].button_pressed
  elif fields[key] is OptionButton: entry[key] = fields[key].get_item_text(fields[key].selected)
  elif fields[key] is TextEdit:
   var parser=JSON.new()
   if parser.parse(fields[key].text)!=OK: status.text='JSON hatası: '+key; return {}
   entry[key]=parser.data
  else: entry[key] = fields[key].text
 return entry
func save_entry():
 var entry=collect()
 if entry.is_empty(): return
 var result = preload('res://addons/drablo_toolkit/class_editor_data.gd').save_entry(entry,overwrite.button_pressed)
 status.text = 'Sınıf kaydedildi; karakter seçiminde kullanılabilir.' if result.ok else result.error
