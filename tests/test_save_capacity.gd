extends SceneTree
const Store=preload('res://systems/saving/save_store.gd')
const LIMIT=8*1024*1024
class Model extends RefCounted:
	var hardcore=false
	var fallen=false
	var payload={'name':'Capacity','text':''}
	func to_dict(): return payload.duplicate(true)
	func valid(data): return data is Dictionary and data.get('name') is String and data.get('text') is String
	func restore(data):
		if not valid(data): return false
		payload=data.duplicate(true); return true
var failures:=0
func check(ok:bool,label:String):
	print(('PASS: ' if ok else 'FAIL: ')+label)
	if not ok: failures+=1
func _initialize():
	var store=Store.new(); store.path='user://capacity_fixture.json'
	for suffix in ['','.bak','.tmp']: DirAccess.remove_absolute(store.path+suffix)
	var model=Model.new()
	check(store.write(model),'initial primary saved')
	model.payload.text='backup generation'
	check(store.write(model),'second primary and backup saved')
	var primary=FileAccess.get_file_as_bytes(store.path)
	var backup=FileAccess.get_file_as_bytes(store.path+'.bak')
	model.payload.text='ş'.repeat(LIMIT/2)
	check(not store.write(model),'oversized UTF8 rejected despite fewer characters')
	check(FileAccess.get_file_as_bytes(store.path)==primary and FileAccess.get_file_as_bytes(store.path+'.bak')==backup,'oversized write preserves primary and backup bytes')
	model.payload.text=''
	var overhead=JSON.stringify(model.to_dict()).to_utf8_buffer().size()
	var count=(LIMIT-overhead)/2
	model.payload.text='ş'.repeat(count)+'a'.repeat((LIMIT-overhead)%2)
	check(JSON.stringify(model.to_dict()).to_utf8_buffer().size()==LIMIT,'unicode fixture reaches exact byte boundary')
	check(store.write(model) and store.valid_file(store.path,model),'exact capacity accepted by writer and validator')
	var loaded=Model.new()
	check(store.read_into(loaded) and loaded.payload==model.payload,'same maximum capacity loads without loss')
	model.payload.text+='a'
	check(not store.write(model),'one byte beyond capacity rejected')
	for suffix in ['','.bak','.tmp']: DirAccess.remove_absolute(store.path+suffix)
	quit(1 if failures else 0)
