extends Node
## Autoload "Reminders": the phone's notifications (D-065). Plans them on the
## phone itself, so there is no server and nothing leaves the device. The texts
## and days are in ReminderPlan; the Android side is in tools/android/reminders.
## Everywhere but Android this does nothing.

## Android's permission or the player's choice changed.
signal changed

const JAVA_CLASS: String = "com.codbadonde.reminders.Reminders"
const PERMISSION: String = "android.permission.POST_NOTIFICATIONS"
## Android asks for permission from version 13; older phones allow it already.
const SDK_WITH_PERMISSION: int = 33
## Asked after the first battle, then once more if the answer was no.
const MAX_ASKS: int = 2
const DAYS_BETWEEN_ASKS: int = 3
## Android answers faster than this when it refuses without showing its question.
const SILENT_REFUSAL_MS: int = 500
const TEST_DELAY_S: int = 8

## Screenshots on a computer: show the screens as if on a phone.
var demo: bool = false

var _java: JavaClass
var _runtime: Object
var _hour: int = 12
var _asked_at_ms: int = 0
var _open_settings_if_refused: bool = false
var _test: Dictionary = {}
var _test_until: float = 0.0


func _ready() -> void:
	_hour = Time.get_time_dict_from_system()["hour"]
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		return
	_runtime = Engine.get_singleton("AndroidRuntime")
	_java = JavaClassWrapper.wrap(JAVA_CLASS)
	if _java == null:
		push_warning("Reminders: this build has no reminders library")
		return
	get_tree().on_request_permissions_result.connect(_on_permission)
	_java.clearShown(_context())
	refresh()


func available() -> bool:
	return _java != null or demo


## Whether Android lets the game show notifications.
func allowed() -> bool:
	return _java != null and bool(_java.allowed(_context()))


## True when the game should bring it up itself: after the first battle, and once
## more a few days later if the player said no.
func should_ask() -> bool:
	if not demo and (_java == null or allowed() or int(_java.sdk()) < SDK_WITH_PERMISSION):
		return false
	return ask_is_due(GameSettings.reminder_asks, GameSettings.reminder_asked_day, PlayerProfile.today())


static func ask_is_due(asks: int, last_day: String, today: String) -> bool:
	return asks == 0 or (asks < MAX_ASKS and today >= ReminderPlan.add_days(last_day, DAYS_BETWEEN_ASKS))


func note_asked() -> void:
	GameSettings.reminder_asks += 1
	GameSettings.reminder_asked_day = PlayerProfile.today()
	GameSettings.save_settings()


## Android's own question; `changed` follows. From the settings screen, a phone
## that no longer asks opens its notification page instead.
func ask_permission(from_settings: bool = false) -> void:
	if _java == null:
		changed.emit()
		return
	_open_settings_if_refused = from_settings
	if from_settings and int(_java.sdk()) < SDK_WITH_PERMISSION:
		_java.openSettings(_runtime.getActivity())
		return
	_asked_at_ms = Time.get_ticks_msec()
	if OS.request_permission(PERMISSION):  # already granted
		if from_settings and not allowed():
			_java.openSettings(_runtime.getActivity())
		changed.emit()


func _on_permission(permission: String, granted: bool) -> void:
	if permission != PERMISSION:
		return
	if not granted and _open_settings_if_refused and Time.get_ticks_msec() - _asked_at_ms < SILENT_REFUSAL_MS:
		_java.openSettings(_runtime.getActivity())
	_open_settings_if_refused = false
	refresh()
	changed.emit()


## Plans everything again from today. Cheap; call it when anything it uses changes.
func refresh() -> void:
	if _java == null:
		return
	var plan: Array[Dictionary] = ReminderPlan.build(PlayerProfile.today(), _hour, PlayerProfile.data,
		GameSettings.remind_daily, GameSettings.remind_events)
	if not _test.is_empty() and Time.get_unix_time_from_system() < _test_until:
		plan.push_front(_test)
	_java.schedule(_context(), JSON.stringify(plan), JSON.stringify(ReminderPlan.CHANNELS))


## Developer tools: tomorrow's reminder, a few seconds from now.
func send_test() -> void:
	var plan: Array[Dictionary] = ReminderPlan.build(PlayerProfile.today(), _hour, PlayerProfile.data, true, true)
	_test = plan[0].duplicate()
	_test_until = Time.get_unix_time_from_system() + TEST_DELAY_S
	var bias_s: int = int(Time.get_time_zone_from_system()["bias"]) * 60
	_test["at"] = Time.get_datetime_string_from_unix_time(int(_test_until) + bias_s)
	refresh()


func _notification(what: int) -> void:
	if _java == null:
		return
	if what == NOTIFICATION_APPLICATION_PAUSED:
		refresh()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_hour = Time.get_time_dict_from_system()["hour"]
		_java.clearShown(_context())
		changed.emit()  # they may have come back from the phone's settings


func _context() -> Object:
	return _runtime.getApplicationContext()
