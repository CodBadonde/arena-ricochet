class_name ReminderPlan
extends RefCounted
## What the phone's reminders say and when (D-065). Pure rules: the Reminders
## autoload passes in the date, the hour and the player's progress.
##
## Never more than one a day, only on days the player hasn't opened the game,
## and fewer the longer they stay away. Opening the game plans everything again.

## Days after the last visit that get a reminder.
const DAYS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 14, 30]
## Reminders come at the hour the player last played, inside these limits.
const EARLIEST_HOUR: int = 10
const LATEST_HOUR: int = 20
## The season reminder comes when this many days are left, counting that day.
const SEASON_WARNING_DAYS: int = 2

const DAILY: String = "daily"
const EVENTS: String = "events"
## Shown by Android in the phone's settings, where each can be switched off too.
const CHANNELS: Array[Dictionary] = [
	{"id": DAILY, "name": "Daily challenges"},
	{"id": EVENTS, "name": "Events, seasons and free heroes"},
]

## In turn, one per day away.
const DAILY_TEXTS: Array[Array] = [
	["New daily challenges are ready", "Your challenges have reset. Finish all {n} today for up to {coins} Coins."],
	["Your challenges have reset", "{n} new ones, today only. Can you finish them all?"],
	["New challenges and a new Token Tumble", "Today's wall is up, and it pays up to {tumble} Coins once a day."],
]


## [{"at": "YYYY-MM-DDTHH:00:00" (local time), "channel", "title", "text"}] in
## time order, for the days after `today`.
static func build(today: String, hour: int, p: PlayerProgress, daily_on: bool, events_on: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var at_hour: int = clampi(hour, EARLIEST_HOUR, LATEST_HOUR)
	for days: int in DAYS:
		var date: String = add_days(today, days)
		var note: Dictionary = {}
		if events_on:
			note = _event(date, p)
		if note.is_empty() and daily_on:
			note = _daily(days, p)
		if not note.is_empty():
			note["at"] = "%sT%02d:00:00" % [date, at_hour]
			out.append(note)
	return out


static func add_days(date: String, days: int) -> String:
	var unix: int = int(Time.get_unix_time_from_datetime_string(date + "T00:00:00"))
	return Time.get_date_string_from_unix_time(unix + days * 86400)


static func _daily(days: int, p: PlayerProgress) -> Dictionary:
	if days == 1 and p.drops_pending > 0:
		return _note(DAILY, "You left a free Drop unopened", "Open it, then try today's new challenges.")
	if days == 1 and p.gifts_claimed > 0 and p.gifts_left():
		return _note(DAILY, "Your day %d gift is waiting" % (p.gifts_claimed + 1), "Come and collect it. %s" % LoginGifts.next_big(p))
	var text: Array = DAILY_TEXTS[(days - 1) % DAILY_TEXTS.size()]
	var values: Dictionary = {"n": EconomyCatalog.DAILY_COUNT, "coins": EconomyCatalog.DAILY_COUNT * EconomyCatalog.DAILY_COINS,
		"tumble": TumbleCatalog.max_coins()}
	return _note(DAILY, text[0], String(text[1]).format(values))


## Something that only happens on this date, {} on an ordinary day.
static func _event(date: String, p: PlayerProgress) -> Dictionary:
	var season: int = SeasonCatalog.season_of(date)
	if SeasonCatalog.season_of(add_days(date, -1)) != season:
		return _note(EVENTS, "Season %d has started" % season, "A new season pass is open, with new rewards to earn.")
	if season > 0 and SeasonCatalog.days_left(season, date) == SEASON_WARNING_DAYS:
		return _note(EVENTS, "Season %d ends tomorrow night" % season, "Last chance to climb the ranks and the season pass.")
	if EventCatalog.weekday(date) == EventCatalog.FIRST_DAY:
		return _note(EVENTS, "Crown Rush is on this weekend", "Grab the crown, keep it, and collect the rewards. Open until Sunday night.")
	var week: int = PlayerProgress.week_of(date)
	if PlayerProgress.week_of(add_days(date, -1)) != week:
		var names: Array[String] = []
		for id: String in PlayerProgress.trial_ids(week):
			if not p.is_owned(id):
				names.append(CharacterRoster.display_name(id).capitalize())
		if names.size() > 1:
			return _note(EVENTS, "%d new heroes to try free" % names.size(), "%s and %s are free to play this week." % [
				", ".join(names.slice(0, -1)), names[-1]])
	return {}


static func _note(channel: String, title: String, text: String) -> Dictionary:
	return {"channel": channel, "title": title, "text": text}
