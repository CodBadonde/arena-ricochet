class_name EventCatalog
extends RefCounted
## The weekend event, Crown Rush (D-097): when it is on, where it is played and
## what it pays. Pure rules: dates come in as "YYYY-MM-DD", like in
## PlayerProgress. The match itself is SimCrown.

const TITLE: String = "CROWN RUSH"
## Open from this day of the week (0 = Monday) to the end of Sunday.
const FIRST_DAY: int = 4
## Fighters in a match, you included.
const SEATS: int = 4
## Arenas with nothing in the middle, where the crown lies. They take turns.
const ARENAS: Array[String] = ["twin_shrines", "brassworks"]
## The most seconds one match can give: SimTuning.crown_goal.
const MAX_SECONDS: int = 20
## Seconds with the crown over the whole weekend, and what each step pays.
## Whoever has a title already gets `fallback` Coins instead.
const STEPS: Array[Dictionary] = [
	{"seconds": 20, "kind": "coins", "amount": 100},
	{"seconds": 60, "kind": "drop", "amount": 1},
	{"seconds": 150, "kind": "coins", "amount": 200},
	{"seconds": 270, "kind": "gems", "amount": 10},
	{"seconds": 400, "kind": "title", "item": "title_crown_keeper", "fallback": 500},
]


## 0 = Monday to 6 = Sunday.
static func weekday(date: String) -> int:
	return (int(Time.get_unix_time_from_datetime_string(date + "T00:00:00")) / 86400 + 3) % 7


static func is_on(date: String) -> bool:
	return weekday(date) >= FIRST_DAY


static func arena(week: int) -> String:
	return ARENAS[posmod(week, ARENAS.size())]


## Until it closes on Sunday at midnight: "2d 5h", "5h 12m" or "12m". `clock` is
## the time of day in seconds.
static func time_left(date: String, clock: int) -> String:
	var minutes: int = ceili(((7 - weekday(date)) * 86400 - clock) / 60.0)
	if minutes >= 1440:
		return "%dd %dh" % [minutes / 1440, minutes % 1440 / 60]
	if minutes >= 60:
		return "%dh %dm" % [minutes / 60, minutes % 60]
	return "%dm" % minutes


## Seconds since local midnight.
static func clock_now() -> int:
	var now: Dictionary = Time.get_time_dict_from_system()
	return int(now["hour"]) * 3600 + int(now["minute"]) * 60 + int(now["second"])
