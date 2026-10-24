extends RefCounted

var path := "user://character_01.json"
var last_error := ""

func write(state: RefCounted) -> bool:
	var payload: Dictionary = state.to_dict()
	if not state.valid(payload):
		last_error = "Kayıt verisi geçersiz."
		return false
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		last_error = "Kayıt dosyası açılamadı."
		return false
	file.store_string(JSON.stringify(payload))
	file.flush()
	file.close()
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
	if file == null or file.get_length() > 1000000: return false
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK: return false
	return parser.data is Dictionary and state.valid(parser.data)

func read_into(state: RefCounted) -> bool:
	for candidate in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var file := FileAccess.open(candidate, FileAccess.READ)
		if file == null or file.get_length() > 1000000:
			continue
		var parser := JSON.new()
		if parser.parse(file.get_as_text()) != OK:
			continue
		var data: Variant = parser.data
		if data is Dictionary and state.restore(data):
			last_error = "Yedekten kurtarıldı." if candidate.ends_with(".bak") else ""
			return true
	last_error = "Geçerli kayıt bulunamadı."
	return false
