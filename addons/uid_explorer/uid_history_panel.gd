@tool
extends Window
## Floating panel with the UID Explorer history cache.
##
## Opened from the Project > Tools > "UID Explorer" menu item. Lists the
## most recently picked files, allows jumping to one in the FileSystem
## dock and clearing the cache.

const UidUtil := preload("uid_util.gd")

var _list: ItemList
var _goto_button: Button
var _clear_button: Button


func _init() -> void:
	title = "UID Explorer"
	min_size = Vector2(420, 260)

	var margin := MarginContainer.new()
	margin.anchor_right = 1.0
	margin.anchor_bottom = 1.0
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	add_child(margin)

	var box := VBoxContainer.new()
	margin.add_child(box)

	_list = ItemList.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.custom_minimum_size = Vector2(0, 160)
	box.add_child(_list)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	box.add_child(buttons)

	_goto_button = Button.new()
	_goto_button.text = "Show in FileSystem"
	_goto_button.tooltip_text = "Select the highlighted entry in the FileSystem dock."
	_goto_button.pressed.connect(_on_goto_pressed)
	buttons.add_child(_goto_button)

	_clear_button = Button.new()
	_clear_button.text = "Clear"
	_clear_button.tooltip_text = "Remove all entries from the history cache."
	_clear_button.pressed.connect(_on_clear_pressed)
	buttons.add_child(_clear_button)

	refresh_list()


func refresh_list() -> void:
	_list.clear()
	var history := UidUtil.get_history()
	for path in history:
		_list.add_item(path.get_file())
		var index := _list.item_count - 1
		_list.set_item_tooltip(index, path)
	_list.deselect_all()


func _on_goto_pressed() -> void:
	var selected := _list.get_selected_items()
	if selected.is_empty():
		return
	var history := UidUtil.get_history()
	var index: int = selected[0]
	if index < 0 or index >= history.size():
		return
	EditorInterface.get_file_system_dock().navigate_to_path(history[index])


func _on_clear_pressed() -> void:
	var settings := (
		Engine.get_singleton("EditorInterface").get_editor_settings()
		if Engine.has_singleton("EditorInterface")
		else null
	)
	if settings != null and settings.has_setting(UidUtil.HISTORY_SETTING):
		settings.set_setting(UidUtil.HISTORY_SETTING, PackedStringArray())
	refresh_list()
