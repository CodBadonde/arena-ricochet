class_name SaveData
extends RefCounted
## What an account keeps online (D-057): progress, match record, name and
## selected fighter, in one dictionary. Pure data; the Account autoload collects
## and applies it. Sound and control settings stay with each phone.

## Bump when older apps can't use the save. They then ask for an update instead
## of overwriting it.
const FORMAT: int = 1
const MAX_NUMBER: int = 2000000000
## Progress that moves with the date alone. Two phones that differ only here
## haven't really been played apart, so the player isn't asked to choose.
const CALENDAR_KEYS: Array[String] = ["day", "daily", "rerolls_used", "wins_today", "match_coins_today",
	"week", "weekly", "weekly_bonus_claimed", "unseen", "new_looks", "tumble_today", "tumble_paid", "hero_of_day"]


static func make(progress: PlayerProgress, stats: Dictionary, name: String, fighter: String) -> Dictionary:
	return {"format": FORMAT, "progress": progress.to_dict().duplicate(true), "stats": stats.duplicate(true),
		"name": name, "fighter": fighter}


static func is_newer_format(save: Dictionary) -> bool:
	return typeof(save.get("format")) == TYPE_INT and save["format"] > FORMAT


## A save from the server with everything this app can't use left out, {} if it
## isn't a save at all.
static func clean(save: Dictionary) -> Dictionary:
	if typeof(save.get("format")) != TYPE_INT or not save.get("progress") is Dictionary:
		return {}
	var fresh: Dictionary = PlayerProgress.create().to_dict()
	var progress: Dictionary = {}
	for key: String in PlayerProgress.SAVE_KEYS:
		var value: Variant = save["progress"].get(key)
		if typeof(value) != typeof(fresh[key]):
			continue
		match typeof(value):
			TYPE_INT:
				value = clampi(value, -1 if key == "week" else 0, MAX_NUMBER)
			TYPE_DICTIONARY:
				value = value.duplicate(true)
		progress[key] = value
	if progress.has("level"):
		progress["level"] = clampi(progress["level"], 1, EconomyCatalog.MAX_LEVEL)
	if progress.has("gifts_claimed"):
		progress["gifts_claimed"] = mini(progress["gifts_claimed"], LoginGifts.DAYS)
	for key: String in ["owned", "mastery"]:
		progress[key] = _only_fighters(progress.get(key, {}))
	progress["skins"] = _only_fighters(progress.get("skins", {}))
	for hero: String in progress["skins"].keys():
		if typeof(progress["skins"][hero]) != TYPE_STRING:
			progress["skins"].erase(hero)
	for key: String in ["mastery", "counters", "achievements"]:
		var counts: Dictionary = progress.get(key, {})
		for k: Variant in counts.keys():
			if typeof(counts[k]) != TYPE_INT:
				counts.erase(k)
	for key: String in ["daily", "weekly"]:
		var list: Array = progress.get(key, []).filter(_is_challenge)
		if list.size() == progress.get(key, []).size() and not list.is_empty():
			progress[key] = list.duplicate(true)
		else:  # made again by PlayerProgress.refresh
			progress.erase(key)
			progress.erase("day" if key == "daily" else "week")
	progress.erase("unseen")  # reveals belong to the phone the rewards were won on
	progress.erase("season_report")
	var stats: Dictionary = {}
	var saved_stats: Dictionary = _only_fighters(save["stats"] if save.get("stats") is Dictionary else {})
	for id: String in saved_stats:
		if saved_stats[id] is Dictionary:
			var row: Dictionary = {}
			for field: Variant in saved_stats[id]:
				if typeof(field) == TYPE_STRING and typeof(saved_stats[id][field]) == TYPE_INT:
					row[field] = clampi(saved_stats[id][field], 0, MAX_NUMBER)
			stats[id] = row
	var fighter: String = save["fighter"] if typeof(save.get("fighter")) == TYPE_STRING else ""
	return {
		"format": save["format"],
		"progress": progress,
		"stats": stats,
		"name": NetProtocol.clean_name(save.get("name")) if str(save.get("name", "")) != "" else "",
		"fighter": fighter if CharacterRoster.ids().has(fighter) else "",
	}


static func _only_fighters(d: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for id: Variant in d:
		if typeof(id) == TYPE_STRING and CharacterRoster.ids().has(id):
			out[id] = d[id]
	return out


static func _is_challenge(c: Variant) -> bool:
	return c is Dictionary and typeof(c.get("id")) == TYPE_STRING and not EconomyCatalog.challenge(c["id"]).is_empty() \
		and typeof(c.get("progress")) == TYPE_INT and typeof(c.get("done")) == TYPE_BOOL


## Changes whenever anything in the save changes.
static func digest(save: Dictionary) -> String:
	return JSON.stringify(save, "", true, true).sha256_text()


## Changes only when the player has really done something (see CALENDAR_KEYS).
static func play_digest(save: Dictionary) -> String:
	var progress: Dictionary = save["progress"].duplicate()
	for key: String in CALENDAR_KEYS:
		progress.erase(key)
	return digest({"progress": progress, "stats": save["stats"]})


## True for a phone where nothing has been played or collected yet, so a save from
## the account can take its place without asking.
static func is_untouched(save: Dictionary) -> bool:
	var h: Dictionary = headline(save)
	var fresh: PlayerProgress = PlayerProgress.create()
	return save["stats"].is_empty() and h["level"] == 1 and int(save["progress"].get("xp", 0)) == 0 and h["wins"] == 0 \
		and h["coins"] <= fresh.coins and h["gems"] <= fresh.gems and h["fighters"] <= fresh.owned.size()


## The few numbers a player recognises their progress by.
static func headline(save: Dictionary) -> Dictionary:
	var p: PlayerProgress = PlayerProgress.from_dict(save["progress"])
	return {"level": p.level, "fighters": p.owned.size(), "coins": p.coins, "gems": p.gems,
		"trophies": p.trophies, "wins": int(p.counters.get("wins", 0))}
