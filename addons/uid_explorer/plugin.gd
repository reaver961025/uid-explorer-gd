@tool
extends EditorPlugin
## Entry point of the UID Explorer GD addon.
##
## Registers the inspector plugin while the addon is enabled and cleans it
## up on disable. A "UID Explorer" entry in the Project > Tools menu opens
## a small panel with the recently used files (the history cache).

const UidInspectorPlugin := preload("uid_inspector_plugin.gd")

var _inspector_plugin: UidInspectorPlugin
var _history_panel: Window


func _enter_tree() -> void:
	_inspector_plugin = UidInspectorPlugin.new()
	add_inspector_plugin(_inspector_plugin)
	add_tool_menu_item("UID Explorer", _open_history_panel)


func _exit_tree() -> void:
	remove_tool_menu_item("UID Explorer")
	if _history_panel != null:
		_history_panel.queue_free()
		_history_panel = null
	if _inspector_plugin != null:
		remove_inspector_plugin(_inspector_plugin)
		_inspector_plugin = null


func _open_history_panel() -> void:
	if _history_panel == null:
		_history_panel = preload("uid_history_panel.gd").new()
	if not _history_panel.is_inside_tree():
		add_child(_history_panel)
	if _history_panel.has_method("refresh_list"):
		_history_panel.refresh_list()
	_history_panel.popup_centered()
