@tool
extends EditorExportPlugin

## Keep the same as in tools/android/playgames/build.gradle.
const LIBRARY: String = "com.google.android.gms:play-services-games-v2:22.1.0"


func _get_name() -> String:
	return "SlamStonesPlayGames"


func _supports_platform(platform: EditorExportPlatform) -> bool:
	return platform is EditorExportPlatformAndroid


## Not without our own library, so a build that skipped it still works.
func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
	return [LIBRARY] if FileAccess.file_exists("res://addons/playgames.aar") else []
