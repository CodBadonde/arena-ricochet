@tool
extends EditorPlugin
## Only for exporting: tells the Android build which Google library to download.
## Our own part is addons/playgames.aar, built by tools/android/build_playgames.sh.

const ExportPlugin: GDScript = preload("export_plugin.gd")

var _export: EditorExportPlugin


func _enter_tree() -> void:
	_export = ExportPlugin.new()
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)
	_export = null
