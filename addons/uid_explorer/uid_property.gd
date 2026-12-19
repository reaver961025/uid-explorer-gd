@tool
extends EditorProperty
## Inspector editor for a single `uid://` string property.
##
## Replaces the default plain-text editor of an `@export_file("uid")` string
## with a picker that:
##  - picks a project resource and stores its UID,
##  - shows the resolved resource path (with a warning when the UID is
##    stale, i.e. no longer registered in the project cache),
##  - expands the referenced resource in a sub-inspector,
##  - jumps to the file in the FileSystem dock,
##  - accepts drag & drop of resources from the FileSystem dock,
##  - offers a history of recently picked files.

## Emitted by row-mode pickers: (new_uid, row_index).
signal value_changed_from_row(new_uid: String, index: int)

const UidUtil := preload("uid_util.gd")

## Filter passed by the inspector plugin; expected to be "uid".
var filter: String = "uid"

## When true this picker is embedded as one row of the array editor and
## reports value changes through the `value_changed_from_row` signal
## instead of `emit_changed` (the array editor owns the property).
var row_mode: bool = false

## Element index of this picker when used inside the array editor.
var row_index: int = -1

var _value_label: Label
var _status_button: Button
var _expand_button: Button
var _open_button: Button
var _select_button: Button
var _history_button: Button
var _file_dialog: FileDialog
var _history_menu: PopupMenu
var _inner: VBoxContainer
var _expanded_resource: Resource
var _grab_focus_control: Control
var _row_value: String = ""


func _init() -> void:
	var row := HBoxContainer.new()
	row.set_h_size_flags(Control.SIZE_EXPAND_FILL)
	add_child(row)

	var select_button := Button.new()
	select_button.flat = true
	select_button.clip_text = true
	select_button.tooltip_text = "Pick a project resource and store its UID."
	select_button.pressed.connect(_on_pick_pressed)
	row.add_child(select_button)
	_select_button = select_button

	_value_label = Label.new()
	_value_label.clip_text = true
	_value_label.text_overrun_behavior = TextServer.OVERRUN_ELLIPSIS
	_value_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_value_label)

	_status_button = Button.new()
	_status_button.flat = true
	_status_button.tooltip_text = "A UID with no registered path (stale UID)."
	_status_button.pressed.connect(_on_pick_pressed)
	row.add_child(_status_button)

	_expand_button = Button.new()
	_expand_button.flat = true
	_expand_button.tooltip_text = "Expand the referenced resource in a sub-inspector."
	_expand_button.toggle_mode = true
	_expand_button.toggled.connect(_on_expand_toggled)
	row.add_child(_expand_button)

	_open_button = Button.new()
	_open_button.flat = true
	_open_button.tooltip_text = "Show this file in the FileSystem dock."
	_open_button.pressed.connect(_on_open_pressed)
	row.add_child(_open_button)

	var history_button := Button.new()
	history_button.flat = true
	history_button.tooltip_text = "Recently picked files."
	history_button.pressed.connect(_on_history_pressed)
	row.add_child(history_button)
	_history_button = history_button

	_history_menu = PopupMenu.new()
	_history_menu.index_pressed.connect(_on_history_index_pressed)
	add_child(_history_menu)

	_inner = VBoxContainer.new()
	_inner.visible = false
	add_child(_inner)
	add_focusable(select_button)
	add_focusable(_expand_button)
	add_focusable(_open_button)


func _update_property() -> void:
	var value: String = get_edited_object().get(get_edited_property())
	_refresh(value)


## Fill the picker from an array element value (row mode only). A standalone
## picker reads the value itself in _update_property().
func setup_row_value(value: String) -> void:
	_row_value = value
	_refresh(value)


func _refresh(value: String) -> void:
	var resolved_path := UidUtil.uid_to_path(value)
	var has_value := not value.is_empty()
	var valid_uid := has_value and not resolved_path.is_empty()

	if has_value and valid_uid:
		_value_label.text = resolved_path
		_value_label.tooltip_text = "%s\n%s" % [value, resolved_path]
		_status_button.icon = _theme_icon("GuiChecked")
		_status_button.tooltip_text = "The UID resolves to %s." % resolved_path
	elif has_value:
		_value_label.text = value
		_value_label.tooltip_text = value + "\nThis UID is not registered in this project."
		_status_button.icon = _theme_icon("Warning")
		var stale_text := "Stale UID: no file is registered with %s.\nClick to pick a replacement."
		_status_button.tooltip_text = stale_text % value
	else:
		_value_label.text = "<empty>"
		_value_label.tooltip_text = "No UID set."
		_status_button.icon = null
		_status_button.tooltip_text = "No UID set."

	var can_load := valid_uid and ResourceLoader.exists(resolved_path)
	_expand_button.disabled = not can_load
	_open_button.disabled = not valid_uid

	if _expand_button.button_pressed and not can_load:
		_expand_button.set_pressed_no_signal(false)
		_collapse_resource()


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED or what == NOTIFICATION_READY:
		_select_button.icon = _theme_icon("File")
		_history_button.icon = _theme_icon("History")
		_expand_button.icon = _theme_icon("Object")
		_open_button.icon = _theme_icon("Folder")
		var value: String = (
			get_edited_object().get(get_edited_property())
			if is_instance_valid(get_edited_object())
			else ""
		)
		if not value.is_empty():
			_refresh(value)


func _theme_icon(icon_name: String) -> Texture2D:
	var theme := EditorInterface.get_base_control().theme
	return (
		theme.get_icon(icon_name, "EditorIcons")
		if theme != null and theme.has_icon(icon_name, "EditorIcons")
		else null
	)


func _on_pick_pressed() -> void:
	if _file_dialog == null:
		_file_dialog = FileDialog.new()
		_file_dialog.access = FileDialog.ACCESS_RESOURCES
		_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		_file_dialog.filters = _build_filters()
		_file_dialog.file_selected.connect(_on_file_selected)
		add_child(_file_dialog)
	var current := UidUtil.uid_to_path(_current_value())
	if not current.is_empty():
		_file_dialog.current_dir = current.get_base_dir()
	_file_dialog.popup_centered_ratio(0.8)


func _build_filters() -> PackedStringArray:
	# The filter string is "uid": the picker accepts any file that carries a
	# UID. Show all common resource types, the editor file list shows which
	# files have UIDs.
	return PackedStringArray(
		[
			"*.tres; Resource Files",
			"*.tscn; Scene Files",
			"*.res; Binary Resource",
			"*.scn; Binary Scene",
		]
	)


func _current_value() -> String:
	if row_mode:
		return _row_value
	if not is_instance_valid(get_edited_object()):
		return ""
	return String(get_edited_object().get(get_edited_property()))


func _on_file_selected(path: String) -> void:
	var uid := UidUtil.path_to_uid(path)
	if uid.is_empty():
		_refresh(_current_value())
		return
	UidUtil.remember_file(path)
	if row_mode:
		_row_value = uid
		_refresh(uid)
		value_changed_from_row.emit(uid, row_index)
	else:
		emit_changed(get_edited_property(), uid)
		update_property()


func _on_open_pressed() -> void:
	var path := UidUtil.uid_to_path(_current_value())
	if path.is_empty():
		return
	EditorInterface.get_file_system_dock().navigate_to_path(path)


func _on_history_pressed() -> void:
	var history := UidUtil.get_history()
	_history_menu.clear()
	if history.is_empty():
		_history_menu.add_item("(no recent files)", 0)
		_history_menu.set_item_disabled(0, true)
		return
	for i in history.size():
		var path: String = history[i]
		var display := path.get_file()
		_history_menu.add_item(display, i)
		_history_menu.set_item_tooltip(i, path)
	_history_menu.reset_size()
	_history_menu.position = _history_button.screen_position + Vector2i(0, _history_button.size.y)
	_history_menu.popup()


func _on_history_index_pressed(index: int) -> void:
	var history := UidUtil.get_history()
	if index < 0 or index >= history.size():
		return
	var path: String = history[index]
	_on_file_selected(path)


func _on_expand_toggled(pressed: bool) -> void:
	if pressed:
		_expand_resource()
	else:
		_collapse_resource()


func _expand_resource() -> void:
	var path := UidUtil.uid_to_path(_current_value())
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	var resource: Resource = load(path)
	if resource == null:
		return
	_expanded_resource = resource
	EditorInterface.inspect_object(resource, get_edited_property(), true)
	for child in _inner.get_children():
		child.queue_free()
	var preview := Label.new()
	preview.text = "Inspected in the inspector: %s" % path.get_file()
	preview.clip_text = true
	_inner.add_child(preview)
	_inner.visible = true


func _collapse_resource() -> void:
	_expanded_resource = null
	for child in _inner.get_children():
		child.queue_free()
	_inner.visible = false


func _can_drop_data(_position: Vector2, data: Variant) -> bool:
	return _is_resource_drop(data) or _is_file_drop(data)


func _drop_data(_position: Vector2, data: Variant) -> void:
	var paths := _drop_paths(data)
	if paths.is_empty():
		return
	var path: String = paths[0]
	if path.is_empty():
		return
	_on_file_selected(path)


func _is_resource_drop(data: Variant) -> bool:
	if typeof(data) != TYPE_DICTIONARY:
		return false
	var dict: Dictionary = data
	return (
		dict.has("type")
		and String(dict["type"]) == "resource"
		and dict.has("resource")
		and dict["resource"] is Resource
	)


func _is_file_drop(data: Variant) -> bool:
	if typeof(data) != TYPE_DICTIONARY:
		return false
	var dict: Dictionary = data
	return (
		dict.has("type")
		and String(dict["type"]) == "files"
		and dict.has("files")
		and dict["files"] is PackedStringArray
	)


func _drop_paths(data: Variant) -> PackedStringArray:
	var dict: Dictionary = data
	if _is_resource_drop(data):
		var resource: Resource = dict["resource"]
		var resource_path := resource.resource_path
		return (
			PackedStringArray([resource_path])
			if not resource_path.is_empty()
			else PackedStringArray()
		)
	if _is_file_drop(data):
		return dict["files"]
	return PackedStringArray()
