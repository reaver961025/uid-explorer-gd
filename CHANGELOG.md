# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-12-19

### Added

- Clean-room GDScript reimplementation of the UID Explorer inspector plugin
  (originally a C# addon).
- Inspector widget for single `@export_file("uid")` string properties:
  picker, resolved path preview with stale-UID warning, resource expansion
  via the inspector, FileSystem dock navigation, drag & drop of resources
  and files, history dropdown.
- Array support for `Array[String]` / `PackedStringArray` UID properties
  with pagination and configurable elements-per-page (5/10/20/50).
- History cache panel under `Project > Tools > UID Explorer` with
  "show in FileSystem" and "clear" actions.
- MIT license, README and this changelog.
