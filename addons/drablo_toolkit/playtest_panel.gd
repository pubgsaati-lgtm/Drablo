@tool
extends VBoxContainer
var fields: Dictionary={}
var status: Label
func _ready():
	var note=Label.new();note.text="Kaydedilmiş içerikle gerçek dünya testi.
Yeni geçici karakter; oyuncu kayıtlarına dokunmaz.
Testi Godot Stop düğmesiyle bitir.";note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;add_child(note)
	for key in preload("res://addons/drablo_toolkit/playtest_data.gd").defaults():
		var label=Label.new();label.text=key+" ID (item/enemy/skill isteğe bağlı)";add_child(label)
		var field=LineEdit.new();field.text=preload("res://addons/drablo_toolkit/playtest_data.gd").defaults()[key];fields[key]=field;add_child(field)
	var button=Button.new();button.text="Kaydedilmiş içerikle oyunda test et";button.pressed.connect(launch);add_child(button)
	status=Label.new();status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;add_child(status)
func launch():
	var request={}
	for key in fields:request[key]=fields[key].text.strip_edges()
	status.text=preload("res://addons/drablo_toolkit/playtest_data.gd").save_request(request)
	if not status.text.is_empty():return
	if Engine.is_editor_hint():EditorInterface.play_custom_scene("res://addons/drablo_toolkit/playtest.tscn")
	else:status.text="Playtest Godot Editor içinden başlatılır."
