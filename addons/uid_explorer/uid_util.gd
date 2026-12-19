@tool
extends RefCounted
## Shared helpers for the UID Explorer addon.
##
## Converts between `uid://` strings and resource paths, remembers recently
## picked files (the history cache), and stores the settings the addon
## exposes in the Editor Settings.

const HISTORY_SETTING := "uid_explorer/history"
const HISTORY_MAX := 24
const PAGE_SIZE_SETTING := "uid_explorer/array_page_size"

## Cached fallback while the editor settings singleton is unavailable (for
## example when the addon code is parsed outside of the editor).
static var _page_size_cache: int = 10


static func uid_to_path(uid_text: String) -> String:
	if not uid_text.begins_with("uid://"):
		return uid_text
	var id := ResourceUID.text_to_id(uid_text)
	if id == ResourceUID.INVALID_ID or not ResourceUID.has_id(id):
		return ""
	return ResourceUID.get_id_path(id)


static func path_to_uid(path: String) -> String:
	if path.is_empty():
		return ""
	var id := ResourceLoader.get_resource_uid(path)
	if id == ResourceUID.INVALID_ID:
		return ""
	return ResourceUID.id_to_text(id)


static func resource_exists(path: String) -> bool:
	if path.is_empty():
		return false
	if path.begins_with("uid://"):
		return not uid_to_path(path).is_empty()
	return ResourceLoader.exists(path)


static func load_resource(path: String) -> Resource:
	var path_resolved := path if path.begins_with("uid://") else path
	if not resource_exists(path_resolved):
		return null
	return load(path_resolved)


## Element rows per page in the array property editor.
static func get_page_size() -> int:
	var settings := _get_editor_settings()
	if settings != null and settings.has_setting(PAGE_SIZE_SETTING):
		var value: int = settings.get_setting(PAGE_SIZE_SETTING)
		return value if value > 0 else 1
	return _page_size_cache


static func set_page_size(value: int) -> void:
	_page_size_cache = value
	var settings := _get_editor_settings()
	if settings != null:
		settings.set_setting(PAGE_SIZE_SETTING, value)


static func get_history() -> PackedStringArray:
	var settings := _get_editor_settings()
	if settings == null or not settings.has_setting(HISTORY_SETTING):
		return PackedStringArray()
	var value: Variant = settings.get_setting(HISTORY_SETTING)
	if value is PackedStringArray:
		return value
	if value is Array:
		var packed := PackedStringArray()
		for entry in value:
			if entry is String:
				packed.append(entry)
		return packed
	return PackedStringArray()


static func remember_file(path: String) -> void:
	if path.is_empty():
		return
	var history := get_history()
	var index := history.find(path)
	if index >= 0:
		history.remove_at(index)
	history.insert(0, path)
	while history.size() > HISTORY_MAX:
		history.resize(HISTORY_MAX)
	var settings := _get_editor_settings()
	if settings != null:
		settings.set_setting(HISTORY_SETTING, history)


static func forget_file(path: String) -> void:
	var history := get_history()
	var index := history.find(path)
	if index < 0:
		return
	history.remove_at(index)
	var settings := _get_editor_settings()
	if settings != null:
		settings.set_setting(HISTORY_SETTING, history)


static func _get_editor_settings() -> EditorSettings:
	if not Engine.is_editor_hint() or not Engine.has_singleton("EditorInterface"):
		return null
	return Engine.get_singleton("EditorInterface").get_editor_settings()
