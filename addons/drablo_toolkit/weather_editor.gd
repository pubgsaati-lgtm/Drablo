@tool
extends VBoxContainer
const Data = preload("res://addons/drablo_toolkit/toolkit_data.gd")
var states: Dictionary = {}
var picker: OptionButton
var fields: Dictionary = {}
var status: Label
var overwrite: CheckBox
func _ready():
	states=JSON.parse_string(FileAccess.get_file_as_string("res://data/weather/states.json"))
	picker=OptionButton.new(); add_child(picker)
	for id in states: picker.add_item(id)
	picker.item_selected.connect(func(_i): fill())
	for key in ["label","temperature","precipitation","wind","visibility","movement_multiplier","hail_damage","weight","surface","lightning"]:
		var label := Label.new(); label.text=key; add_child(label)
		var field: Control
		if key == "label": field=LineEdit.new()
		elif key=="surface":
			field=OptionButton.new()
			for value in ["dry","wet","mud","ice","snow"]: field.add_item(value)
		elif key=="lightning": field=CheckBox.new()
		else:
			field=SpinBox.new(); field.min_value=-60 if key=="temperature" else 0; field.max_value=60 if key=="temperature" else 1; field.step=0.05
			if key=="weight": field.min_value=1; field.max_value=20; field.step=1
			elif key=="hail_damage": field.max_value=5
			elif key=="movement_multiplier": field.min_value=0.1
		fields[key]=field; add_child(field)
	overwrite=CheckBox.new(); overwrite.text="Mevcut hava dosyasını yedekleyerek değiştir"; add_child(overwrite)
	var apply := Button.new(); apply.text="Seçili havayı uygula"; apply.pressed.connect(apply_selected); add_child(apply)
	var save := Button.new(); save.text="Hava tanımlarını kaydet"; save.pressed.connect(func():
		if not apply_selected(): return
		status.text=save_to("res://data/weather/states.json",overwrite.button_pressed)
	); add_child(save)
	status=Label.new(); status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; add_child(status)
	fill()
func fill():
	if picker.item_count==0: return
	var selected: Dictionary=states[picker.get_item_text(picker.selected)]
	for key in fields:
		if key=="label": fields[key].text=selected[key]
		elif key=="surface": fields[key].select(["dry","wet","mud","ice","snow"].find(selected.get(key,"dry")))
		elif key=="lightning": fields[key].button_pressed=selected.get(key,false)
		else: fields[key].value=selected.get(key,1 if key in ["weight","movement_multiplier"] else 0)
func apply_selected() -> bool:
	var candidate=states.duplicate(true)
	var selected: String=picker.get_item_text(picker.selected)
	for key in fields:
		if key=="label": candidate[selected][key]=fields[key].text
		elif key=="surface": candidate[selected][key]=fields[key].get_item_text(fields[key].selected)
		elif key=="lightning": candidate[selected][key]=fields[key].button_pressed
		else: candidate[selected][key]=fields[key].value
	var error=Data.validate_weather(candidate)
	if not error.is_empty(): status.text=error; return false
	states=candidate; status.text="Hava tanımı güncellendi; kaydetmeyi unutma."
	return true
func save_to(path: String,allow_overwrite: bool) -> String:
	var error=Data.validate_weather(states)
	if not error.is_empty(): return error
	if FileAccess.file_exists(path) and not allow_overwrite: return "Üzerine yazmayı etkinleştir."
	var file=FileAccess.open(path+".pending",FileAccess.WRITE)
	if file==null: return "Dosya yazılamadı."
	file.store_string(JSON.stringify(states,"  ")); file.flush(); file.close()
	if FileAccess.file_exists(path) and DirAccess.copy_absolute(path,path+".bak")!=OK: return "Yedek korunamadı."
	if DirAccess.rename_absolute(path+".pending",path)!=OK: return "Dosya değiştirilemedi."
	return ""
