@tool
extends RefCounted
const Definition = preload("res://systems/survival/condition_definition.gd")
const KEYS = ["id","title","duration","initial_severity","progression_rate","recovery_rate","trigger","trigger_threshold","trigger_after","treatment","damage_per_second","modifiers","icon","vfx_color"]
static func defaults() -> Dictionary: return from_resource(Definition.new())
static func from_resource(resource: Resource) -> Dictionary:
	var data := {}
	for key in KEYS: data[key] = resource.get(key)
	return data
static func make_resource(data: Dictionary) -> Resource:
	if not data.has_all(KEYS) or data.size() != KEYS.size(): return null
	for key in ["id","title","trigger","treatment","icon"]:
		if not data[key] is String: return null
	for key in ["duration","initial_severity","progression_rate","recovery_rate","trigger_threshold","trigger_after","damage_per_second"]:
		if not (data[key] is int or data[key] is float) or not is_finite(float(data[key])): return null
	if not data.modifiers is Dictionary or not data.vfx_color is Color: return null
	var resource := Definition.new()
	for key in KEYS: resource.set(key,data[key])
	return resource if resource.validate() else null
static func save(data: Dictionary, overwrite: bool = false, folder: String = "res://data/survival") -> Dictionary:
	var resource := make_resource(data)
	if resource == null: return {"ok":false,"error":"Geçersiz durum tanımı: eşik, süre, tedavi ve değiştiricileri kontrol edin."}
	var path := folder.path_join(resource.id + ".tres")
	if FileAccess.file_exists(path) and not overwrite: return {"ok":false,"error":"Kimlik mevcut; üzerine yazmayı seçin veya yeni kimlik kullanın."}
	if DirAccess.make_dir_recursive_absolute(folder) != OK: return {"ok":false,"error":"Klasör oluşturulamadı."}
	var pending := folder.path_join(resource.id + ".pending.tres")
	if ResourceSaver.save(resource,pending) != OK: return {"ok":false,"error":"Durum kaydedilemedi."}
	if FileAccess.file_exists(path) and DirAccess.copy_absolute(path,path + ".bak") != OK: return {"ok":false,"error":"Yedek korunamadı."}
	var error := DirAccess.rename_absolute(pending,path)
	return {"ok":error == OK,"path":path,"error":"" if error == OK else "Dosya değiştirilemedi."}
