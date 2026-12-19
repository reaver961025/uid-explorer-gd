<div align="center">

# UID Explorer GD

**A 100% GDScript inspector plugin for Godot 4 that turns `uid://` string properties into a first-class picker.**

</div>

## Overview

Store resource references as UIDs (`uid://...`) instead of plain paths, and
keep the readability of a path: the widget shows the resolved file path next
to the picker, warns you when a UID is stale, and adds one-click utilities
(expand the resource, reveal it in the FileSystem dock, pick it again from
the history).

Because references are stored as UIDs, they keep working when files are
moved or renamed.

## Features

- **UID-aware file picker** — select a project resource and the property is
  filled with its `uid://` string.
- **Resolved path preview** — the row shows the real `res://` path behind the
  UID, with a warning icon when the UID is no longer registered.
- **Expand resource** — inspect the referenced resource directly from the
  property row.
- **Reveal in FileSystem** — jump to the file in the FileSystem dock.
- **Drag & drop** — drop a resource or file from the FileSystem dock onto
  the property to fill its UID.
- **History cache** — recently picked files, available as a dropdown on each
  property and as a panel under `Project > Tools > UID Explorer`.
- **Arrays with pagination** — `Array[String]`, `PackedStringArray` and C#
  `string[]` properties get one UID picker per row, paged 5/10/20/50
  elements at a time.

## Screenshots

Single `uid://` property: pick a file, see the resolved path, expand the
resource, reveal it in the FileSystem dock or reopen it from the history.

![Single UID property](images/screenshot_single.png)

Array of UID strings with pagination (`« ‹ 1 / 2 › »`), per-row pickers and
remove buttons, plus `Add UID` and page-size controls.

![UID array with pagination](images/screenshot_array.png)

History panel (Project > Tools > UID Explorer): recently picked files with
"Show in FileSystem" and "Clear" actions.

![History panel](images/screenshot_history.png)

## Requirements

- Godot **4.4+** — works in standard editor builds, **no C# / mono build
  required** (the addon is 100% GDScript).

## Installation

1. Copy the `addons/uid_explorer` folder into your project's `addons/`
   folder.
2. Enable **UID Explorer GD** in `Project > Project Settings > Plugins`.

## Usage

Declare the properties in your scripts:

GDScript:

```gdscript
@export_file("uid")
var my_resource_path: String = ""

@export
var resource_paths: Array[String] = []
```

C# (mono builds — the plugin is a pure editor plugin, so it works there too):

```csharp
[Export(PropertyHint.File, "uid")]
private string myResourcePath = "";

[Export(PropertyHint.File, "uid")]
private string[] multipleResourcePaths = Array.Empty<string>();
```

Then, in the inspector:

1. Click the **file button** on the property row and choose a resource —
   the property is stored as its UID and the row shows the resolved path
   (green check icon). See the first screenshot.
2. Click the **cube button** to expand/inspect the referenced resource in
   the inspector.
3. Click the **folder button** to reveal the file in the FileSystem dock.
4. **Drag & drop** a file from the FileSystem dock onto the row to fill the
   UID.
5. Open the **history dropdown** (clock button) to re-pick one of the
   recently used files, or open `Project > Tools > UID Explorer` for the
   full history panel with `Show in FileSystem` and `Clear` actions.
6. For array properties, use the **paginator** to move between pages,
   `Add UID` to append an entry and the row `x` button to remove one. See
   the second screenshot.

If a UID cannot be resolved (for example the file was deleted), the row
shows the raw UID with a **warning icon** so stale references are easy to
spot and replace.

## Elements per page

The array editor shows 10 elements per page by default. Change it with the
`...` button next to the paginator (5 / 10 / 20 / 50). The choice is stored
in the editor settings under `uid_explorer/array_page_size` and the same
value is used for every array editor in the session.

## How it works

- The addon registers an `EditorInspectorPlugin` that claims `String`
  properties with hint `PROPERTY_HINT_FILE` and filter `uid`, as well as
  string arrays whose element hint is a file/uid one.
- Each claimed property gets a custom `EditorProperty` built from plain
  `Control` widgets — no editor classes are patched at runtime.
- UIDs are resolved through the `ResourceUID` singleton and validated
  against the project's UID cache on every refresh.

## License

MIT — see [LICENSE](LICENSE).
