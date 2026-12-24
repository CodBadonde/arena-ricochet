class_name InsightRules
extends RefCounted
## What crash reports and play counts may hold (D-096). The phone and the server
## both use this, so nothing outside these lists is sent or kept: no names, no
## account, no number that tells one player from another. "Came back after 7 days"
## is worked out on the phone and sent as a count, so no player has to be followed.

## How a battle was played, and how it went.
const BATTLES: Array[String] = ["solo", "online", "private"]
const BATTLE_STEPS: Array[String] = ["start", "end", "left"]
## Days after the first one on which coming back is counted.
const RETURN_DAYS: Array[int] = [1, 7, 30]
## Battles finished in all: how far players get before they stop.
const MILESTONES: Array[int] = [1, 3, 5, 10, 25, 50, 100]

## Kinds of report. ERROR: a mistake in the game's code, which goes on running. The
## others end the game.
const ERROR: String = "error"
const CRASH: String = "crash"
const FREEZE: String = "freeze"
const MEMORY: String = "memory"    # Android needed the memory while the game was on screen
const STOPPED: String = "stopped"  # it was gone and the phone can't say why (before Android 11)
const KINDS: Array[String] = [ERROR, CRASH, FREEZE, MEMORY, STOPPED]

## Longest text in a report, and the most of everything in one message.
const TEXT_FIELDS: Dictionary = {"what": 200, "at": 600, "where": 40, "app": 20, "system": 30, "phone": 40}
const MAX_REPORTS: int = 20
const MAX_COUNT: int = 2000
## Days counted while there was no connection; older ones are dropped.
const BACKLOG_DAYS: int = 14


## Every count there is, in the order things happen to a player.
static func keys() -> Array[String]:
	var out: Array[String] = ["install"]
	for step: Dictionary in TutorialSteps.STEPS:
		out.append("tutorial_%s" % step["id"])
	out.append("tutorial_done")
	for i: int in TourSteps.CHAPTERS.size():
		out.append("tour_%d" % (i + 1))
	for n: int in MILESTONES:
		out.append("battles_%d" % n)
	out.append("active")
	out.append("minutes")
	for n: int in RETURN_DAYS:
		out.append("back_%d" % n)
	for kind: String in BATTLES:
		for step: String in BATTLE_STEPS:
			out.append("%s_%s" % [kind, step])
	return out


## The counts that are ones we know, {date: {key: number}}. {} if it is none of that.
static func clean_counts(value: Variant) -> Dictionary:
	var out: Dictionary = {}
	if not value is Dictionary or value.size() > BACKLOG_DAYS * 2:
		return out
	var known: Array[String] = keys()
	for date: Variant in value:
		if not date is String or not value[date] is Dictionary:
			continue
		var day: Dictionary = {}
		for key: String in known:
			var n: Variant = value[date].get(key)
			if n is int and n > 0:
				day[key] = mini(n, MAX_COUNT)
		if not day.is_empty():
			out[date] = day
	return out


## The reports that are well formed, with nothing but the known fields.
static func clean_reports(value: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not value is Array:
		return out
	for r: Variant in value.slice(0, MAX_REPORTS):
		if not r is Dictionary or not r.get("kind") is String or not r["kind"] in KINDS:
			continue
		var good: Dictionary = {"kind": r["kind"]}
		for field: String in TEXT_FIELDS:
			good[field] = plain(r.get(field), TEXT_FIELDS[field])
		out.append(good)
	return out


## Text without control characters (line ends stay), cut to `length`.
static func plain(value: Variant, length: int) -> String:
	var out: String = ""
	if value is String:
		for ch: String in value.left(length):
			if ch.unicode_at(0) >= 32 or ch == "\n":
				out += ch
	return out


## An error message without anything a player may have typed: Godot quotes the
## values it trips over, and one could be a player's name. Only Godot's own type
## names stay; the place in the code says the rest.
static func scrub(text: String) -> String:
	var out: String = ""
	var from: int = 0
	for m: RegExMatch in RegEx.create_from_string("'([^']*)'|\"([^\"]*)\"").search_all(text):
		var word: String = m.get_string(1) + m.get_string(2)
		out += text.substr(from, m.get_start() - from) + ("'%s'" % (word if _is_type(word) else "…"))
		from = m.get_end()
	return out + text.substr(from)


static func _is_type(word: String) -> bool:
	if ClassDB.class_exists(word):
		return true
	for i: int in TYPE_MAX:
		if type_string(i) == word:
			return true
	return false


## Reports with the same number are the same problem, on any phone and in any version.
static func signature(report: Dictionary) -> String:
	var first_line: String = String(report["at"]).get_slice("\n", 0)
	# Without a place in the code, the screen is the best clue there is
	var place: String = first_line if first_line != "" else String(report["where"])
	# Line numbers move with every version
	place = RegEx.create_from_string(":\\d+").sub(place, "", true)
	return ("%s|%s|%s" % [report["kind"], report["what"], place]).sha256_text().left(16)
