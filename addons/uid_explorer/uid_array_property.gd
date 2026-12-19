@tool
extends EditorProperty
## Array editor for UID string properties.
##
## Handles `@export var paths: Array[String]` exported with a file/uid
## element hint, and C# `string[]` / `PackedStringArray`. Each row is a
## compact UID picker (see uid_property.gd); rows are paginated with a
## page size configurable in the editor settings.

const UidUtil := preload("uid_util.gd")
const UidProperty := preload("uid_property.gd")

## Full element hint string of the array ("4/13:uid" style). Kept for
## reference; the rows are created as plain UID pickers.
var element_hint_string: String = ""

## True when the underlying property is a PackedStringArray instead of a
## plain Array; element values are then converted on read and write.
var packed_mode: bool = false

var _rows_box: VBoxContainer
var _paginator_box: HBoxContainer
var _page_label: Label
var _add_button: Button
var _edit_size_button: Button
var _size_menu: PopupMenu
var _page: int = 0
var _editors_per_page: int = 10
var _rebuilding: bool = false


func _init() -> void:
	_rows_box = VBoxContainer.new()
	add_child(_rows_box)

	_paginator_box = HBoxContainer.new()
	_paginator_box.visible = false
	add_child(_paginator_box)

	var first_button := _make_page_button("«", _on_first_page_pressed)
	_paginator_box.add_child(first_button)
	var prev_button := _make_page_button("‹", _on_prev_page_pressed)
	_paginator_box.add_child(prev_button)
	_page_label = Label.new()
	_page_label.tooltip_text = "Current page / total pages."
	_paginator_box.add_child(_page_label)
	var next_button := _make_page_button("›", _on_next_page_pressed)
	_paginator_box.add_child(next_button)
	var last_button := _make_page_button("»", _on_last_page_pressed)
	_paginator_box.add_child(last_button)

	_add_button = Button.new()
	_add_button.flat = true
	_add_button.text = "Add UID"
	_add_button.tooltip_text = "Append a new (empty) UID entry."
	_add_button.pressed.connect(_on_add_pressed)
	add_child(_add_button)

	_edit_size_button = Button.new()
	_edit_size_button.flat = true
	_edit_size_button.tooltip_text = "Change the number of entries shown per page."
	_edit_size_button.pressed.connect(_on_edit_size_pressed)
	add_child(_edit_size_button)

	_size_menu = PopupMenu.new()
	for size in [5, 10, 20, 50]:
		_size_menu.add_item("Elements per page: %d" % size, size)
	_size_menu.index_pressed.connect(_on_size_index_pressed)
	add_child(_size_menu)

	add_focusable(_add_button)
	_editors_per_page = UidUtil.get_page_size()


func _update_property() -> void:
	_rebuild_rows()


func _get_array_value() -> PackedStringArray:
	var raw: Variant = get_edited_object().get(get_edited_property())
	if raw is PackedStringArray:
		return raw
	if raw is Array:
		var packed := PackedStringArray()
		for entry in raw:
			packed.append(String(entry))
		return packed
	return PackedStringArray()


func _store_array(value: PackedStringArray) -> void:
	if packed_mode:
		emit_changed(get_edited_property(), value)
	else:
		var untyped: Array = []
		for entry in value:
			untyped.append(entry)
		emit_changed(get_edited_property(), untyped)


func _rebuild_rows() -> void:
	if _rebuilding:
		return
	_rebuilding = true
	var entries := _get_array_value()
	var count := entries.size()
	var max_page := maxi(0, count - 1) / _editors_per_page
	if _page < 0 or _page > max_page:
		_page = clampi(_page, 0, max_page)

	for child in _rows_box.get_children():
		child.queue_free()

	var begin := _page * _editors_per_page
	var endi := mini(count, begin + _editors_per_page)
	for i in range(begin, endi):
		var row := _make_row(i, entries[i])
		_rows_box.add_child(row)

	_page_label.text = " %d / %d " % [_page + 1, max_page + 1]
	_paginator_box.visible = max_page > 0
	_add_button.visible = _page == max_page
	_add_button.disabled = is_read_only()
	_rebuilding = false


func _make_row(index: int, value: String) -> Control:
	var row := HBoxContainer.new()

	var number := Label.new()
	number.text = "%d" % index
	number.custom_minimum_size = Vector2(24, 0)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	number.tooltip_text = "Element %d" % index
	row.add_child(number)

	var picker := UidProperty.new()
	picker.filter = "uid"
	picker.row_mode = true
	picker.row_index = index
	picker.value_changed_from_row.connect(_on_row_changed.bind(index))
	picker.setup_row_value(value)
	row.add_child(picker)

	if not is_read_only():
		var remove_button := Button.new()
		remove_button.flat = true
		remove_button.tooltip_text = "Remove element %d." % index
		remove_button.pressed.connect(_on_remove_pressed.bind(index))
		row.add_child(remove_button)
		remove_button.icon = _theme_icon("Remove")

	return row


func _make_page_button(label: String, handler: Callable) -> Button:
	var button := Button.new()
	button.flat = true
	button.text = label
	button.tooltip_text = "Page navigation."
	button.pressed.connect(handler)
	button.custom_minimum_size = Vector2(18, 0)
	return button


func _on_row_changed(new_uid: String, index: int) -> void:
	# `index` is the absolute element index the row was created for.
	var entries := _get_array_value()
	if index < 0 or index >= entries.size():
		return
	entries[index] = new_uid
	_store_array(entries)


func _on_add_pressed() -> void:
	var entries := _get_array_value()
	entries.append("")
	_store_array(entries)
	var max_page := maxi(0, entries.size() - 1) / _editors_per_page
	_page = max_page
	update_property()


func _on_remove_pressed(index: int) -> void:
	var entries := _get_array_value()
	if index < 0 or index >= entries.size():
		return
	entries.remove_at(index)
	_store_array(entries)
	update_property()


func _on_first_page_pressed() -> void:
	_page = 0
	update_property()


func _on_prev_page_pressed() -> void:
	_page = maxi(0, _page - 1)
	update_property()


func _on_next_page_pressed() -> void:
	var count := _get_array_value().size()
	var max_page := maxi(0, count - 1) / _editors_per_page
	_page = mini(max_page, _page + 1)
	update_property()


func _on_last_page_pressed() -> void:
	var count := _get_array_value().size()
	var max_page := maxi(0, count - 1) / _editors_per_page
	_page = max_page
	update_property()


func _on_edit_size_pressed() -> void:
	_size_menu.reset_size()
	_size_menu.position = _edit_size_button.screen_position + Vector2i(0, _edit_size_button.size.y)
	_size_menu.popup()


func _on_size_index_pressed(index: int) -> void:
	_editors_per_page = _size_menu.get_item_id(index)
	UidUtil.set_page_size(_editors_per_page)
	_page = 0
	update_property()


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED or what == NOTIFICATION_READY:
		_edit_size_button.icon = _theme_icon("GuiEllipsis")
		_retheme_row_icons()


func _retheme_row_icons() -> void:
	for row in _rows_box.get_children():
		var buttons := row.find_children("*", "Button", true, false)
		for button in buttons:
			if button.tooltip_text.begins_with("Remove element"):
				button.icon = _theme_icon("Remove")


func _theme_icon(icon_name: String) -> Texture2D:
	var theme := EditorInterface.get_base_control().theme
	return (
		theme.get_icon(icon_name, "EditorIcons")
		if theme != null and theme.has_icon(icon_name, "EditorIcons")
		else null
	)
