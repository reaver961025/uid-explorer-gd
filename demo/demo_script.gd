@tool
extends Node
## Demo script showing how the addon's properties appear in the inspector.
##
## Attach to any node, enable the "UID Explorer GD" plugin, then select the
## node in the editor to see the UID widgets.

@export_file("uid")
var single_resource: String = ""

@export
var resource_list: Array[String] = []

@export_file("uid")
var legacy_path: String = ""


func _ready() -> void:
	var loaded := load(single_resource) if not single_resource.is_empty() else null
	print("single_resource uid: %s -> %s" % [single_resource, loaded])
	print("resource_list size: %d" % resource_list.size())
