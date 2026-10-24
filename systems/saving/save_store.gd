extends RefCounted

var path := "user://character_01.json"
var last_error := ""
var directory: String = "user://"
const SLOT_COUNT: int = 8
const MAX_SAVE_BYTES: int = 8 * 1024 * 1024

func write(state: RefCounted) -> bool:
	if is_tombstoned() or (state.hardcore and state.fallen):
		last_error = "Kalıcı ölüm kaydı değiştirilemez."
		return false
	var payload: Dictionary = state.to_dict()
	if not state.valid(payload):
		last_error = "Kayıt verisi geçersiz."
		return false
	var encoded: PackedByteArray = JSON.stringify(payload).to_utf8_buffer()
	if encoded.size() > MAX_SAVE_BYTES:
		last_error = "Kayıt boyutu 8 MiB sınırını aşıyor; önceki kayıt korundu."
		return false
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		last_error = "Kayıt dosyası açılamadı."
		return false
	file.store_buffer(encoded)
	file.flush()
	var write_error := file.get_error()
	var written_bytes := file.get_length()
	file.close()
	if write_error != OK or written_bytes != encoded.size():
		last_error = "Kayıt diske tam yazılamadı; önceki kayıt ve yedek korundu."
		return false
	if valid_file(path, state):
		# A corrupt primary must never replace a recoverable backup.
		if DirAccess.copy_absolute(path, path + ".bak") != OK:
			last_error = "Kayıt yedeği oluşturulamadı."
			return false
	if DirAccess.rename_absolute(path + ".tmp", path) != OK:
		last_error = "Kayıt değiştirilemedi; önceki dosya/yedek korundu."
		return false
	last_error = ""
	return true

func valid_file(candidate: String, state: RefCounted) -> bool:
	if not FileAccess.file_exists(candidate): return false
	var file := FileAccess.open(candidate, FileAccess.READ)
	if file == null or file.get_length() > MAX_SAVE_BYTES: return false
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK: return false
	return parser.data is Dictionary and state.valid(parser.data)

func read_into(state: RefCounted) -> bool:
	if is_tombstoned():
		last_error = "Bu hardcore karakter kalıcı olarak öldü."
		return false
	for candidate in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var file := FileAccess.open(candidate, FileAccess.READ)
		if file == null or file.get_length() > MAX_SAVE_BYTES:
			continue
		var parser := JSON.new()
		if parser.parse(file.get_as_text()) != OK:
			continue
		var data: Variant = parser.data
		if data is Dictionary and state.valid(data) and data.get("hardcore", false) and (data.get("fallen", false) or float(data.get("hp", 0)) <= 0):
			last_error = "Bu hardcore karakter kalıcı olarak öldü."
			return false
		if data is Dictionary and state.restore(data):
			last_error = "Yedekten kurtarıldı." if candidate.ends_with(".bak") else ""
			return true
	last_error = "Geçerli kayıt bulunamadı."
	return false

func slot_path(slot: int) -> String:
	return directory.path_join("character_%02d.json" % slot)
func select_slot(slot: int) -> bool:
	if slot < 1 or slot > SLOT_COUNT: return false
	path = slot_path(slot)
	return true
func occupied(slot: int) -> bool:
	var candidate := slot_path(slot)
	for suffix in ["", ".bak", ".dead", ".dead.tmp", ".tmp"]:
		if FileAccess.file_exists(candidate + suffix): return true
	return false
func first_empty_slot() -> int:
	for slot in range(1, SLOT_COUNT + 1):
		if not occupied(slot): return slot
	return -1
func is_tombstoned() -> bool:
	return FileAccess.file_exists(path + ".dead") or FileAccess.file_exists(path + ".dead.tmp")
func mark_permanent_death(state: RefCounted) -> bool:
	if not state.hardcore: return false
	state.fallen = true; state.hp = 0
	if FileAccess.file_exists(path + ".dead"): return true
	var file := FileAccess.open(path + ".dead.tmp", FileAccess.WRITE)
	if file == null:
		last_error = "Kalıcı ölüm diske yazılamadı; yeniden dene."
		return false
	file.store_string(JSON.stringify({"version":1,"name":state.character_name,"class_id":state.class_id,"fallen":true}))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK or DirAccess.rename_absolute(path + ".dead.tmp", path + ".dead") != OK:
		last_error = "Ölüm işareti beklemede; bu yuva yüklenemez."
		return false
	last_error = ""
	return true
func list_slots() -> Array:
	var result: Array = []
	for slot in range(1, SLOT_COUNT + 1):
		var candidate := slot_path(slot)
		var entry := {"slot":slot,"occupied":occupied(slot),"name":"Boş yuva","level":0,"class_id":"","fallen":false}
		entry.fallen = FileAccess.file_exists(candidate + ".dead") or FileAccess.file_exists(candidate + ".dead.tmp")
		for suffix in ["", ".bak"]:
			if not FileAccess.file_exists(candidate + suffix): continue
			var file := FileAccess.open(candidate + suffix, FileAccess.READ)
			if file == null or file.get_length() > MAX_SAVE_BYTES: continue
			var parsed = JSON.parse_string(file.get_as_text())
			if parsed is Dictionary and parsed.get("name") is String:
				entry.name = parsed.name.left(24); entry.level = parsed.get("level", 0); entry.class_id = parsed.get("class_id", "")
				break
		if entry.occupied and entry.name == "Boş yuva": entry.name = "Kurtarılacak kayıt"
		result.append(entry)
	return result
