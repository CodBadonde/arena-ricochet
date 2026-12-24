class_name InsightStore
extends RefCounted
## Crash reports and play counts on the server's disk (D-096). Everything is added
## up on arrival and nothing is kept per player, phone or address:
##   <dir>/days/2026-12-24.cfg   {key: number}
##   <dir>/problems/<signature>.cfg  {kind, what, at, count, first, last, app: {version: n}, phone: {}, system: {}, where: {}}
## `-- --insights-report --accounts-dir=...` prints what is in there (report()).

## Problems not seen for this long are deleted.
const KEEP_DAYS: int = 90
## Different problems kept, so made-up reports can't fill the disk.
const MAX_PROBLEMS: int = 2000
## Different phones, versions and so on listed for each problem.
const MAX_VARIANTS: int = 40
const DETAILS: Array[String] = ["app", "phone", "system", "where"]
## Message numbers remembered, to count a message that was sent twice only once.
const MAX_BATCHES: int = 5000

var dir: String

var _days: Dictionary = {}      # date -> {key: n}, the ones this message changes
var _problems: Dictionary = {}  # signature -> problem, the same
var _known: Dictionary = {}     # signature -> date last seen, all of them
var _batches: Dictionary = {}
var _tidied: String = ""


func _init(p_dir: String) -> void:
	dir = p_dir


func open() -> bool:
	for sub: String in ["days", "problems"]:
		if DirAccess.make_dir_recursive_absolute(dir.path_join(sub)) != OK:
			return false
	for file: String in DirAccess.get_files_at(dir.path_join("problems")):
		if file.ends_with(".cfg"):
			_known[file.get_basename()] = str(SafeFile.load_newest(dir.path_join("problems").path_join(file)).get("last", ""))
	return true


## Adds up one phone's message. False if it isn't one.
func add(args: Dictionary, now: int) -> bool:
	if not AccountProtocol.is_hex(args.get("batch"), 32) or not args.get("counts") is Dictionary or not args.get("reports") is Array:
		return false
	if _batches.has(args["batch"]):
		return true
	if _batches.size() >= MAX_BATCHES:
		_batches.erase(_batches.keys()[0])
	_batches[args["batch"]] = true
	var counts: Dictionary = InsightRules.clean_counts(args["counts"])
	for date: String in counts:
		_add_up(_day(RewardRules.clamp_date(date, now, InsightRules.BACKLOG_DAYS)), counts[date])
	var today: String = Time.get_date_string_from_unix_time(now)
	for report: Dictionary in InsightRules.clean_reports(args["reports"]):
		_add_report(report, today)
	flush()  # the phone forgets it once we answer
	return true


func _add_report(report: Dictionary, today: String) -> void:
	if report["kind"] != InsightRules.ERROR:
		_add_up(_day(today), {"%s_%s" % [report["kind"], "battle" if String(report["where"]).begins_with("battle") else "menu"]: 1})
	var id: String = InsightRules.signature(report)
	if not _known.has(id) and _known.size() >= MAX_PROBLEMS:
		return
	_known[id] = today
	if not _problems.has(id):
		var saved: Dictionary = SafeFile.load_newest(_problem_path(id))
		_problems[id] = saved if not saved.is_empty() else {"kind": report["kind"], "what": report["what"], "count": 0, "first": today}
	var p: Dictionary = _problems[id]
	p["count"] = int(p["count"]) + 1
	p["last"] = today
	p["at"] = report["at"]  # as in the newest version seen
	for detail: String in DETAILS:
		var seen: Dictionary = p.get_or_add(detail, {})
		if seen.has(report[detail]) or seen.size() < MAX_VARIANTS:
			seen[report[detail]] = int(seen.get(report[detail], 0)) + 1


func _day(date: String) -> Dictionary:
	if not _days.has(date):
		_days[date] = SafeFile.load_newest(_day_path(date))
	return _days[date]


static func _add_up(total: Dictionary, more: Dictionary) -> void:
	for key: String in more:
		total[key] = int(total.get(key, 0)) + int(more[key])


## Call each frame: tidies up once a day.
func tick(now: int) -> void:
	var today: String = Time.get_date_string_from_unix_time(now)
	if _tidied != today:
		_tidied = today
		_tidy(Time.get_date_string_from_unix_time(now - KEEP_DAYS * 86400))


func flush() -> void:
	for date: String in _days:
		if not _days[date].is_empty():
			SafeFile.save(_day_path(date), _days[date])
	for id: String in _problems:
		SafeFile.save(_problem_path(id), _problems[id])
	_days = {}
	_problems = {}


func _tidy(oldest: String) -> void:
	for id: String in _known.keys():
		if _known[id] < oldest:
			_known.erase(id)
			for ending: String in ["", ".bak", ".new"]:
				if FileAccess.file_exists(_problem_path(id) + ending):
					DirAccess.remove_absolute(_problem_path(id) + ending)


func _day_path(date: String) -> String:
	return dir.path_join("days").path_join(date + ".cfg")


func _problem_path(id: String) -> String:
	return dir.path_join("problems").path_join(id + ".cfg")


# --- Reading it ---------------------------------------------------------------------

## The last `days` days in words. Works on the files, also beside a running server.
func report(now: int, days: int = 28) -> String:
	var total: Dictionary = {}
	var came: Dictionary = {}  # n -> [new players who could have come back by now, how many did]
	for n: int in InsightRules.RETURN_DAYS:
		came[n] = [0, 0]
	var out: PackedStringArray = ["PLAYERS WHO SAID YES, LAST %d DAYS" % days, "date         players     new  battles  minutes each  crashes"]
	for i: int in range(days - 1, -1, -1):
		var date: String = Time.get_date_string_from_unix_time(now - i * 86400)
		var day: Dictionary = SafeFile.load_newest(_day_path(date))
		if day.is_empty():
			continue
		_add_up(total, day)
		var active: int = day.get("active", 0)
		out.append("%s %9d %7d %8d %13.1f %8d" % [date, active, day.get("install", 0), _sum(day, InsightRules.BATTLES, "_start"),
			float(day.get("minutes", 0)) / maxf(1.0, active), _crashes(day, "battle") + _crashes(day, "menu")])
	for n: int in InsightRules.RETURN_DAYS:
		for i: int in range(1, days + 1):  # days that are over, so everyone had the chance
			var back: String = Time.get_date_string_from_unix_time(now - i * 86400)
			var first: String = Time.get_date_string_from_unix_time(now - (i + n) * 86400)
			came[n][0] += int(SafeFile.load_newest(_day_path(first)).get("install", 0))
			came[n][1] += int(SafeFile.load_newest(_day_path(back)).get("back_%d" % n, 0))
	out.append("\nCAME BACK")
	for n: int in InsightRules.RETURN_DAYS:
		out.append("%d day%s later: %s" % [n, "" if n == 1 else "s", _share(came[n][1], came[n][0])])
	out.append("\nHOW FAR NEW PLAYERS GET")
	for key: String in InsightRules.keys():
		if key == "active":
			break
		out.append("%-20s %s" % [key, _share(total.get(key, 0), total.get("install", 0))])
	out.append("\nBATTLES")
	for kind: String in InsightRules.BATTLES:
		out.append("%-8s started %d, finished %d, left early %d" % [kind, total.get(kind + "_start", 0), total.get(kind + "_end", 0), total.get(kind + "_left", 0)])
	var battles: int = _sum(total, InsightRules.BATTLES, "_start")
	out.append("ended by a crash: %s (the goal is under 1%%)" % _share(_crashes(total, "battle"), battles))
	out.append("\nPROBLEMS, MOST FREQUENT FIRST (kept %d days)" % KEEP_DAYS)
	var problems: Array[Dictionary] = []
	for file: String in DirAccess.get_files_at(dir.path_join("problems")):
		if file.ends_with(".cfg"):
			problems.append(SafeFile.load_newest(dir.path_join("problems").path_join(file)))
	problems = problems.filter(func(p: Dictionary) -> bool: return not p.is_empty())
	problems.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["count"] > b["count"])
	if problems.is_empty():
		out.append("none")
	for p: Dictionary in problems.slice(0, 30):
		out.append("%dx %s: %s (%s to %s)" % [p["count"], p["kind"], p["what"], p["first"], p["last"]])
		if p["at"] != "":
			out.append("    " + String(p["at"]).replace("\n", "\n    "))
		for detail: String in DETAILS:
			out.append("    %s: %s" % [detail, _top(p.get(detail, {}))])
	return "\n".join(out)


static func _sum(day: Dictionary, names: Array[String], ending: String) -> int:
	var n: int = 0
	for name: String in names:
		n += int(day.get(name + ending, 0))
	return n


static func _crashes(day: Dictionary, place: String) -> int:
	var n: int = 0
	for kind: String in InsightRules.KINDS:
		n += int(day.get("%s_%s" % [kind, place], 0))
	return n


static func _share(part: int, whole: int) -> String:
	return "%d of %d (%.1f%%)" % [part, whole, 100.0 * part / whole] if whole > 0 else str(part)


static func _top(seen: Dictionary) -> String:
	var names: Array = seen.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return seen[a] > seen[b])
	return ", ".join(names.slice(0, 6).map(func(name: String) -> String: return "%s (%d)" % [name, seen[name]]))
