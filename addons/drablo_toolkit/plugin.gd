@tool
extends EditorPlugin
var dock: Control
func _enter_tree():
	dock = preload("res://addons/drablo_toolkit/dock.gd").new()
	dock.name = "DRABLO Toolkit"
	add_control_to_dock(DOCK_SLOT_RIGHT_UL,dock)
func _exit_tree():
	if is_instance_valid(dock):
		remove_control_from_docks(dock)
		dock.queue_free()
