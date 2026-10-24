extends SceneTree
const Data=preload('res://addons/drablo_toolkit/toolkit_data.gd')
var failures:=0
func check(ok:bool,label:String):
	print(('PASS: ' if ok else 'FAIL: ')+label)
	if not ok: failures+=1
func _initialize():
	var item=preload('res://systems/inventory/item_definition.gd').new()
	item.id='qa_item_fields'; item.title='QA'; item.required_classes.assign(['warrior']); item.set_id='grave_set'; item.unique_effect='emberwake'; item.curse_modifiers={'percent':{'max_hp':-0.1}}
	var data=Data.item_data(item)
	check(data.get('required_classes')==['warrior'] and data.get('set_id')=='grave_set' and data.get('unique_effect')=='emberwake' and data.get('curse_modifiers')==item.curse_modifiers,'authoring reads all new fields')
	var dock=preload('res://addons/drablo_toolkit/dock.gd').new()
	dock.image_preview=TextureRect.new(); dock.overwrite=CheckBox.new(); dock.status=Label.new()
	for key in ['required_classes','set_id','unique_effect','curse_modifiers']:
		dock.fields[key]=TextEdit.new() if key in ['required_classes','curse_modifiers'] else LineEdit.new()
	dock._fill(data)
	var ui=dock._collect_item()
	check(ui.required_classes==['warrior'] and ui.set_id=='grave_set' and ui.unique_effect=='emberwake' and ui.curse_modifiers==item.curse_modifiers,'dock controls preserve new item fields')
	for control in dock.fields.values(): control.free()
	dock.image_preview.free(); dock.overwrite.free(); dock.status.free(); dock.free()
	var result=Data.save_item(data,true,'user://item_fields_test')
	check(result.ok,'authored item saves')
	if result.ok:
		var loaded=load(result.path)
		check(loaded.required_classes==item.required_classes and loaded.set_id==item.set_id and loaded.unique_effect==item.unique_effect and loaded.curse_modifiers==item.curse_modifiers,'saved resource preserves all four fields')
		DirAccess.remove_absolute(result.path); DirAccess.remove_absolute(result.path+'.bak'); DirAccess.remove_absolute('user://item_fields_test')
	for field in ['required_classes','set_id','unique_effect','curse_modifiers']:
		var bad=data.duplicate(true); bad[field]=123
		check(not Data.validate_item(bad).is_empty(),'invalid type rejected '+field)
	var bad=data.duplicate(true); bad.unique_effect='unknown_proc'
	check(not Data.validate_item(bad).is_empty(),'unknown proc rejected')
	bad=data.duplicate(true); bad.required_classes=['unknown_class']
	check(not Data.validate_item(bad).is_empty(),'unknown class rejected')
	bad=data.duplicate(true); bad.curse_modifiers={'flat':{'max_hp':INF}}
	check(not Data.validate_item(bad).is_empty(),'nonfinite curse rejected')
	quit(1 if failures else 0)
