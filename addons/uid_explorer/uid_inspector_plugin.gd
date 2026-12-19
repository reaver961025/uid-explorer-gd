@tool
extends EditorInspectorPlugin
## Decides which properties are handled by this addon.
##
## A property is handled when it is a string (or an Array of strings /
## PackedStringArray) whose editor hint marks it as a file picker with the
## "uid" filter, i.e. `@export_file("uid")` in GDScript or
## `[Export(PropertyHint.File, "uid")]` in C#.

const UidProperty := preload("uid_property.gd")
const UidArrayProperty := preload("uid_array_property.gd")


func _can_handle(_object: Object) -> bool:
	return true


func _parse_property(
	_object: Object,
	type: Variant.Type,
	name: String,
	hint_type: PropertyHint,
	hint_string: String,
	_usage_flags: int,
	_wide: bool
) -> bool:
	if (
		type == TYPE_STRING
		and hint_type == PROPERTY_HINT_FILE
		and hint_string.strip_edges() == "uid"
	):
		var editor := UidProperty.new()
		editor.filter = hint_string
		add_property_editor(name, editor)
		return true

	# Typed arrays exported as `@export var paths: Array[String]` arrive with
	# hint PROPERTY_HINT_TYPE_STRING and hint "4/13:uid" (element type 4 is
	# string, hint 13 is FILE). C# `string[]` arrives as PackedStringArray.
	if type == TYPE_ARRAY and hint_type == PROPERTY_HINT_TYPE_STRING:
		if _array_hint_has_uid_file_element(hint_string):
			var array_editor := UidArrayProperty.new()
			array_editor.element_hint_string = hint_string
			add_property_editor(name, array_editor)
			return true
	elif type == TYPE_PACKED_STRING_ARRAY:
		# For PackedStringArray the element hint is not carried in the hint
		# string; handle it only when the base hint is a file/uid one.
		if hint_type == PROPERTY_HINT_FILE and hint_string.strip_edges() == "uid":
			var packed_editor := UidArrayProperty.new()
			packed_editor.element_hint_string = (
				"%d/%d:%s" % [TYPE_STRING, PROPERTY_HINT_FILE, hint_string]
			)
			packed_editor.packed_mode = true
			add_property_editor(name, packed_editor)
			return true

	return false


func _array_hint_has_uid_file_element(hint_string: String) -> bool:
	# Format: "elementType/elementHint:elementHintString"
	var separator := hint_string.find(":")
	if separator < 0:
		return false
	var type_and_hint := hint_string.substr(0, separator)
	var parts := type_and_hint.split("/", false)
	if parts.size() < 2:
		return false
	return (
		parts[0].to_int() == TYPE_STRING
		and parts[1].to_int() == PROPERTY_HINT_FILE
		and hint_string.substr(separator + 1).strip_edges() == "uid"
	)
