@tool
extends VBoxContainer
const Data = preload('res://addons/drablo_toolkit/skill_editor_data.gd')
var classes: OptionButton
var skills: OptionButton
var fields: Dictionary = {}
var overwrite: CheckBox
var preview: TextEdit
var catalog: Dictionary = {}
var timeline: Control
var asset_dialog: FileDialog
var asset_field := ""
func _ready():
 classes = OptionButton.new(); add_child(classes)
 for entry in preload('res://systems/character/class_registry.gd').entries():
  classes.add_item(entry.title); classes.set_item_metadata(classes.item_count-1,entry.id)
 classes.item_selected.connect(func(_index): load_class())
 skills = OptionButton.new(); add_child(skills); skills.item_selected.connect(func(_index): fill(Data.from_resource(catalog[skills.get_item_metadata(skills.selected)])))
 for key in Data.defaults():
  var label := Label.new(); label.text = key; add_child(label)
  var value: Variant = Data.defaults()[key]
  var field: Control
  if value is Array or value is Dictionary:
   field = TextEdit.new(); field.custom_minimum_size = Vector2(280,85)
  elif value is bool: field = CheckBox.new()
  elif value is float or value is int:
   field = SpinBox.new(); field.max_value = 10000; field.step = 0.1 if value is float else 1
  else: field = LineEdit.new()
  fields[key] = field; add_child(field)
  if key in ['icon_path','animation_path','projectile_path','sound_path']:
   var choose:=Button.new(); choose.text='Choose audio' if key=='sound_path' else 'Choose imported texture'; choose.pressed.connect(func(): asset_field=key; asset_dialog.filters=PackedStringArray(['*.wav, *.ogg, *.mp3, *.tres; AudioStream'] if key=='sound_path' else ['*.png, *.webp, *.svg, *.tres; Texture2D']); asset_dialog.popup_centered_ratio(0.7)); add_child(choose)
 asset_dialog=FileDialog.new(); asset_dialog.file_mode=FileDialog.FILE_MODE_OPEN_FILE; asset_dialog.access=FileDialog.ACCESS_RESOURCES; asset_dialog.filters=PackedStringArray(['*.png, *.webp, *.svg, *.tres; Texture2D']); add_child(asset_dialog)
 asset_dialog.file_selected.connect(func(path):
  if (preload('res://systems/skills/skill_definition.gd').valid_sound_path(path) if asset_field=='sound_path' else preload('res://systems/skills/skill_definition.gd').valid_texture_path(path)): fields[asset_field].text=path
  else: preview.text='Select an imported Texture2D resource.')
 timeline=preload('res://addons/drablo_toolkit/skill_preview.gd').new(); add_child(timeline)
 add_button('Preview Play',func():
  var data=collect()
  if not Data.validate(data).is_empty(): return
  var resource=preload('res://systems/skills/skill_definition.gd').new()
  for key in data:
   if key=='effects': resource.effects.assign(data.effects)
   else: resource.set(key,data[key])
  if timeline.configure(resource): timeline.playing=true)
 add_button('Preview Pause',func(): timeline.playing=false)
 var speed:=SpinBox.new(); speed.min_value=0.1; speed.max_value=4; speed.step=0.1; speed.value=1; speed.prefix='Playback '; speed.value_changed.connect(func(value): timeline.playback_speed=value); add_child(speed)
 overwrite = CheckBox.new(); overwrite.text = 'Mevcut yeteneği yedekleyerek değiştir'; add_child(overwrite)
 add_button('Yeni',func(): fill(Data.defaults()))
 add_button('Kopyala',func(): fields.id.text += '_copy'; overwrite.button_pressed = false)
 add_button('Üç rank efekt önizlemesi',show_preview)
 add_button('Doğrula ve kaydet',save_skill)
 preview = TextEdit.new(); preview.editable = false; preview.custom_minimum_size = Vector2(280,160); add_child(preview)
 load_class()
func add_button(title: String,action: Callable):
 var button := Button.new(); button.text = title; button.pressed.connect(action); add_child(button)
func load_class():
 var book = preload('res://systems/skills/skill_book.gd').new(classes.get_item_metadata(classes.selected))
 catalog = book.catalog; skills.clear()
 for id in catalog:
  skills.add_item(catalog[id].title); skills.set_item_metadata(skills.item_count-1,id)
 if not catalog.is_empty(): fill(Data.from_resource(catalog.values()[0]))
 else: fill(Data.defaults())
func fill(data: Dictionary):
 var complete := Data.defaults()
 complete.merge(data,true)
 for key in fields:
  var field: Control = fields[key]
  if field is SpinBox: field.value = complete[key]
  elif field is CheckBox: field.button_pressed = complete[key]
  elif field is TextEdit: field.text = JSON.stringify(complete[key],'  ')
  else: field.text = complete[key]
 overwrite.button_pressed = false
func collect() -> Dictionary:
 var data := {}
 for key in fields:
  var field: Control = fields[key]
  if field is SpinBox: data[key] = field.value
  elif field is CheckBox: data[key] = field.button_pressed
  elif field is TextEdit:
   var parser := JSON.new()
   if parser.parse(field.text) != OK: preview.text = 'JSON hatası: '+key; return {}
   data[key] = parser.data
  else: data[key] = field.text
 return data
func show_preview():
 var data := collect()
 if data.is_empty(): return
 var problem := Data.validate(data)
 if not problem.is_empty(): preview.text = problem; return
 var resource = preload('res://systems/skills/skill_definition.gd').new()
 resource.effects.assign(data.effects)
 preview.text = ''
 for rank in range(1,int(data.max_rank)+1): preview.text += 'Rank %d\n%s\n' % [rank,JSON.stringify(resource.effects_at(rank))]
func save_skill():
 var data := collect()
 if data.is_empty(): return
 var result := Data.save(classes.get_item_metadata(classes.selected),data,overwrite.button_pressed)
 preview.text = 'Kaydedildi: '+result.path if result.ok else result.error
