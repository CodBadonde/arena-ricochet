extends Node
## Autoload "Insights" (D-096): crash reports and play counts, so we can see what
## breaks and where players stop. Off until there is a server and the player has said
## yes (InsightsAsk, or Settings); before that nothing is written down or sent.
##
## What it holds is in InsightRules. It never goes together with the account: every
## message has a connection and a random number of its own, which only stops the
## server from counting it twice.

const SAVE_PATH: String = "user://insights.cfg"
## Says which screen the game was on, and is removed when the game closes properly. If
## it is still there at the next start, the game may have crashed.
const RUN_PATH: String = "user://insights_run.cfg"
const JAVA_CLASS: String = "com.codbadonde.exitinfo.ExitInfo"
const SEND_DELAY: float = 30.0
const RETRY_FIRST: float = 60.0
const RETRY_MAX: float = 3600.0
## Lines of a call stack that are kept.
const STACK_LINES: int = 6

const YES: String = "yes"
const NO: String = "no"


## Catches mistakes in the game's own scripts. Godot calls this from any thread.
class Catcher extends Logger:
	var _lock := Mutex.new()
	var _caught: Array[Dictionary] = []

	func _log_error(function: String, file: String, line: int, code: String, _rationale: String, _editor: bool, type: int, stacks: Array[ScriptBacktrace]) -> void:
		if type != ERROR_TYPE_SCRIPT:
			return
		var at: PackedStringArray = []
		for stack: ScriptBacktrace in stacks:
			for i: int in mini(stack.get_frame_count(), STACK_LINES):
				at.append("%s:%d %s" % [stack.get_frame_file(i), stack.get_frame_line(i), stack.get_frame_function(i)])
		if at.is_empty():
			at.append("%s:%d %s" % [file, line, function])
		_lock.lock()
		if _caught.size() < InsightRules.MAX_REPORTS:
			_caught.append({"what": code, "at": "\n".join(at)})
		_lock.unlock()

	func take() -> Array[Dictionary]:
		_lock.lock()
		var out: Array[Dictionary] = _caught
		_caught = []
		_lock.unlock()
		return out


var client: AccountClient

## {"answer": "" | YES | NO, "first_day": "" if this isn't a new player's phone, "back": days already
## counted, "steps": {key: true} already counted, "counts": {date: {key: n}}, "reports": [...],
## "sending": {"batch", "counts", "reports"} until the server has it}
var _d: Dictionary = {}
var _started: bool = false
var _running: bool = false  # this session is being watched
var _catcher: Catcher
var _seen: Dictionary = {}  # reports made since the game opened
var _where: String = ""
var _in_battle: bool = false
var _in_front: bool = true
var _since_ms: int = 0
var _dirty: bool = false
var _timer: float = INF
var _retry: float = RETRY_FIRST


func _ready() -> void:
	client = AccountClient.new()
	add_child(client)
	client.answered.connect(_on_answered)


## Called once when the app opens (never on a game server).
func start() -> void:
	if _started or not available():
		return
	_started = true
	_d = SafeFile.load_newest(SAVE_PATH)
	if is_on():
		_begin()


## There is a server to send to. Without one nothing in here does anything.
func available() -> bool:
	return Account.server_address() != ""


func is_on() -> bool:
	return _started and str(_d.get("answer", "")) == YES


## The player hasn't been asked yet.
func should_ask() -> bool:
	return _started and str(_d.get("answer", "")) == ""


## The player's choice, from the question at the first start or from Settings.
## Saying no throws away everything that hasn't been sent.
func set_answer(yes: bool, new_player: bool = false) -> void:
	if not _started or yes == is_on() and not should_ask():
		return
	if yes:
		_d = {"answer": YES, "first_day": PlayerProfile.today() if new_player else ""}
		_begin()
		if new_player:
			count("install")
	else:
		_end()
		_d = {"answer": NO}
	_save()


# --- What the game tells it ---------------------------------------------------------

func count(key: String, n: int = 1) -> void:
	if not is_on() or n <= 0:
		return
	var date: String = PlayerProfile.today()
	var counts: Dictionary = _d.get_or_add("counts", {})
	var day: Dictionary = counts.get_or_add(date, {})
	day[key] = int(day.get(key, 0)) + n
	while counts.size() > InsightRules.BACKLOG_DAYS:
		counts.erase(counts.keys().min())
	_mark()


## Something that happens to a player once, such as a tutorial step.
func count_once(key: String) -> void:
	if not is_on() or _d.get_or_add("steps", {}).has(key):
		return
	_d["steps"][key] = true
	count(key)


## A battle began, ended or was left. `kind` is one of InsightRules.BATTLES.
func battle(kind: String, step: String) -> void:
	count("%s_%s" % [kind, step])
	if step == "end":
		var played: int = int(PlayerProfile.data.counters.get("matches", 0))
		if played in InsightRules.MILESTONES:
			count_once("battles_%d" % played)


## The screen that is up now, for the crash report.
func at_screen(screen: String, in_battle: bool = false) -> void:
	_where = screen
	_in_battle = in_battle
	_write_run()


# --- Watching -----------------------------------------------------------------------

func _begin() -> void:
	_running = true
	_since_ms = Time.get_ticks_msec()
	_look_back()
	_write_run()
	_catcher = Catcher.new()
	OS.add_logger(_catcher)
	_new_day()
	_schedule(SEND_DELAY)


func _end() -> void:
	if not _running:
		return
	_running = false
	OS.remove_logger(_catcher)
	_catcher = null
	_timer = INF
	_forget_run()


func _exit_tree() -> void:
	if _running:
		_count_minutes()
		_save()
		_end()


func _notification(what: int) -> void:
	if not _running:
		return
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_count_minutes()
		_in_front = false
		_write_run()
		_save()  # Android may close the game without another word
	elif what == NOTIFICATION_APPLICATION_RESUMED and not _in_front:
		_in_front = true
		_since_ms = Time.get_ticks_msec()
		_write_run()
		_new_day()


func _process(delta: float) -> void:
	if not _running:
		return
	for e: Dictionary in _catcher.take():
		_report(InsightRules.ERROR, InsightRules.scrub(e["what"]), e["at"], _where)
	_timer -= delta
	# Never in a battle: connecting could make it stutter
	if _timer <= 0.0 and not client.is_busy() and not _in_battle:
		_timer = INF
		_send()


## Opened today, and coming back a day, a week or a month after the first time.
func _new_day() -> void:
	var today: String = PlayerProfile.today()
	if str(_d.get("active_day", "")) == today:
		return
	_d["active_day"] = today
	count("active")
	var first: String = str(_d.get("first_day", ""))
	for n: int in InsightRules.RETURN_DAYS:
		if first != "" and today == ReminderPlan.add_days(first, n):
			count_once("back_%d" % n)


## Whole minutes with the game on screen; what is left over counts next time.
func _count_minutes() -> void:
	if not _in_front:
		return
	var minutes: int = (Time.get_ticks_msec() - _since_ms) / 60000
	_since_ms += minutes * 60000
	count("minutes", minutes)


func _report(kind: String, what: String, at: String, where: String, app: String = _version()) -> void:
	var report: Dictionary = InsightRules.clean_reports([{"kind": kind, "what": what, "at": at, "where": where, "app": app,
		"system": "%s %s" % [OS.get_name(), OS.get_version()], "phone": OS.get_model_name()}])[0]
	var id: String = InsightRules.signature(report)
	var reports: Array = _d.get_or_add("reports", [])
	if _seen.has(id) or reports.size() >= InsightRules.MAX_REPORTS:
		return  # the same mistake sixty times a second is one report
	_seen[id] = true
	reports.append(report)
	_mark()


static func _version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", ""))


# --- Did it crash last time? --------------------------------------------------------

func _write_run() -> void:
	if not _running:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("run", "where", _where)
	cfg.set_value("run", "front", _in_front)
	cfg.set_value("run", "app", _version())
	cfg.set_value("run", "at", int(Time.get_unix_time_from_system()))
	cfg.save(RUN_PATH)


func _forget_run() -> void:
	if FileAccess.file_exists(RUN_PATH):
		DirAccess.remove_absolute(RUN_PATH)


func _look_back() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(RUN_PATH) != OK:
		return
	var front: bool = bool(cfg.get_value("run", "front", false))
	var ended: Array = how_it_ended(_android_exit(int(cfg.get_value("run", "at", 0))), front)
	if not ended.is_empty():
		_report(ended[0], ended[1], "", str(cfg.get_value("run", "where", "")), str(cfg.get_value("run", "app", "")))


## [kind, what] for a report, [] if nothing went wrong. `exit` is what Android wrote
## down (ExitInfo.java): "" if it can't say, "none" if it has nothing new.
static func how_it_ended(exit: String, front: bool) -> Array:
	var reason: String = exit.get_slice(" ", 0)
	match reason:
		"native":
			return [InsightRules.CRASH, "Signal %s" % exit.get_slice(" ", 1)]
		"java":
			return [InsightRules.CRASH, "Java"]
		"frozen":
			return [InsightRules.FREEZE, "Not responding"]
		"memory":  # in the background that is normal
			return [InsightRules.MEMORY, "Out of memory"] if front else []
		"":
			return [InsightRules.STOPPED, "Unknown"] if front else []
	return []  # closed by the player, updated, phone restarted


func _android_exit(since: int) -> String:
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		return ""
	var java: JavaClass = JavaClassWrapper.wrap(JAVA_CLASS)
	if java == null:
		push_warning("Insights: this build has no exit info library")
		return ""
	return str(java.last(Engine.get_singleton("AndroidRuntime").getApplicationContext(), str(since)))


# --- Sending ------------------------------------------------------------------------

func _schedule(seconds: float) -> void:
	_timer = minf(_timer, seconds)


func _send() -> void:
	_count_minutes()
	if not _d.has("sending"):
		if _d.get("counts", {}).is_empty() and _d.get("reports", []).is_empty():
			return
		_d["sending"] = {"batch": AccountProtocol.make_id(), "counts": _d.get("counts", {}), "reports": _d.get("reports", [])}
		_d["counts"] = {}
		_d["reports"] = []
		_save()  # with its number, so that a second try is known to be one
	client.ask(Account.server_address(), Account.server_port(), AccountProtocol.INSIGHTS, _d["sending"])


func _on_answered(status: String, _info: Dictionary) -> void:
	if not _running or not _d.has("sending"):
		return  # switched off meanwhile
	if status in ["", AccountProtocol.BUSY]:
		_schedule(_retry)
		_retry = minf(_retry * 2.0, RETRY_MAX)
		return
	_retry = RETRY_FIRST
	_d.erase("sending")
	_mark()
	if _d.get("counts", {}).is_empty() and _d.get("reports", []).is_empty():
		_timer = INF


## Something new to save now and send a little later.
func _mark() -> void:
	_schedule(maxf(SEND_DELAY, _retry if _retry > RETRY_FIRST else 0.0))
	if not _dirty:
		_dirty = true
		_save_soon.call_deferred()


func _save_soon() -> void:
	if _dirty:
		_save()


func _save() -> void:
	_dirty = false
	SafeFile.save(SAVE_PATH, _d)
