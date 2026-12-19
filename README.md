<div align="center">
<h1>UID Explorer GD</h1>
<p>A 100% GDScript (clean-room) reimplementation of the UID Explorer inspector plugin for the Godot editor.</p>
</div>

## Overview

`UID Explorer GD` adds a new inspector widget for `string` export properties
annotated with the `uid` file filter. It stores the resource's
[UID](https://docs.godotengine.org/en/stable/classes/class_resourceuid.html)
(`uid://...`) instead of a plain path, and adds editor conveniences on top of
it:

- a file picker restricted to the `uid` filter,
- the UID resolved to its real file path, shown next to the picker
  (with a warning icon when the UID is stale — not registered in the
  project's UID cache),
- one-click expansion of the referenced resource in the inspector,
- navigation to the file in the FileSystem dock,
- drag & drop of resources or files from the FileSystem dock onto the
  property,
- a history (cache) of recently picked files, reachable both from the
  property and from `Project > Tools > UID Explorer`,
- support for arrays of UID strings (`Array[String]`, `string[]` /
  `PackedStringArray`) with pagination, where the number of elements per
  page is configurable.

Because references are stored as UIDs, they keep working when files are
moved or renamed — and because the widget shows the resolved path, you keep
the readability of a plain path reference.

## Requirements

- Godot **4.4+** (tested against 4.4 APIs). Works in standard editor builds —
  **no C# / mono build required**, this addon is 100% GDScript.

## Installation

1. Copy the `addons/uid_explorer` folder into your project's `addons/` folder.
2. Enable **UID Explorer GD** in `Project > Project Settings > Plugins`.
3. Use `@export_file("uid")` (or the array form) on your scripts.

## Usage

GDScript:

```gdscript
@export_file("uid")
var my_resource_path: String = ""

func _ready() -> void:
    var my_resource: Resource = load(my_resource_path)
```

Arrays (paginated in the inspector):

```gdscript
@export
var resource_paths: Array[String] = []
```

C# (if your project is a mono build, the plugin works there too — it is
purely an editor plugin):

```csharp
[Export(PropertyHint.File, "uid")]
private string myResourcePath = "";

[Export(PropertyHint.File, "uid")]
private string[] multipleResourcePaths = Array.Empty<string>();
```

In the inspector you can then:

- click the picker button to select a resource — the property is filled
  with its UID,
- click the expand (object) button to inspect the referenced resource,
- click the folder button to reveal the file in the FileSystem dock,
- drag a resource from the FileSystem dock onto the property,
- reopen a recent file from the history dropdown (or the Tools panel).

## Elements per page

The array editor shows `N` elements per page (default 10). Change it via the
`...` button next to the array editor, or persist a default by setting
`uid_explorer/array_page_size` in the editor settings file. The value is
remembered for the session and stored per-editor-settings.

## Differences from the original (C#) UID Explorer

This is a **clean-room** reimplementation: it was written from the original
plugin's public README and behavior description only, without reading its
source code. It is 100% GDScript, so it runs in standard Godot editor builds
(no mono build needed) and the behavior is equivalent:

| Feature | Original (C# 1.3) | This addon (GDScript) |
| --- | --- | --- |
| uid file picker | yes | yes |
| path preview of UID | yes | yes (with stale-UID warning) |
| resource expansion | yes | via `inspect_object` |
| FileSystem navigation | yes | via `navigate_to_path` |
| drag & drop | yes | yes (resource and file drops) |
| history cache | yes | yes (editor settings storage) |
| arrays + pagination | yes | yes (page size configurable) |

## License

MIT — see [LICENSE](LICENSE).

## Credits

Original concept: *UID Explorer* by Justin Sasso (C#). This repo is an
independent GDScript implementation by a clean-room process and is not
affiliated with the original project.
