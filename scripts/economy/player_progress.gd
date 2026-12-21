class_name PlayerProgress
extends RefCounted
## The player's economy state and rules (Phase A, no real money): Coins, Gems,
## owned characters and items, level, mastery, challenges, Drops and
## achievements. Pure data and logic: no nodes, no files, no clock. The
## PlayerProfile autoload owns one, saves it and passes in today's date, so
## tests can drive it with any date.
##
## Never read by the simulation (D-004): a finished match is turned into a
## summary dictionary (see summary_from_match) and handed to record_match.

var coins: int = 0
var gems: int = 0
var level: int = 1
var xp: int = 0  # towards the next level
var owned: Dictionary = {}  # character id -> true
var items: Dictionary = {}  # item id -> true
var title: String = "title_rookie"
var border: String = "border_none"
var mastery: Dictionary = {}  # character id -> points
var counters: Dictionary = {}  # lifetime stats for achievements
var achievements: Dictionary = {}  # achievement id -> tiers claimed (0..3)
var streak: int = 0

var day: String = ""
var daily: Array = []  # [{"id", "progress", "done"}]
var rerolls_used: int = 0
var wins_today: int = 0
var match_coins_today: int = 0
var drops_pending: int = 0

var week: int = -1
var weekly: Array = []
var weekly_bonus_claimed: bool = false

const SAVE_KEYS: Array[String] = [
	"coins", "gems", "level", "xp", "owned", "items", "title", "border", "mastery",
	"counters", "achievements", "streak", "day", "daily", "rerolls_used", "wins_today",
	"match_coins_today", "drops_pending", "week", "weekly", "weekly_bonus_claimed",
]


static func create() -> PlayerProgress:
	var p := PlayerProgress.new()
	for id: String in EconomyCatalog.STARTERS:
		p.owned[id] = true
	for entry: Dictionary in EconomyCatalog.ITEMS:
		if entry.get("default", false):
			p.items[entry["id"]] = true
	return p


func to_dict() -> Dictionary:
	var out: Dictionary = {}
	for key: String in SAVE_KEYS:
		out[key] = get(key)
	return out


static func from_dict(d: Dictionary) -> PlayerProgress:
	var p: PlayerProgress = create()
	for key: String in SAVE_KEYS:
		if d.has(key):
			p.set(key, d[key])
	for id: String in EconomyCatalog.STARTERS:
		p.owned[id] = true
	return p


# --- Calendar ------------------------------------------------------------------

## Monday-based week number for a "YYYY-MM-DD" date.
static func week_of(date: String) -> int:
	var days: int = int(Time.get_unix_time_from_datetime_string(date + "T00:00:00")) / 86400
	return (days + 3) / 7


## Starts a new day's or week's challenges when the date has moved on.
func refresh(date: String) -> void:
	if date != day:
		day = date
		rerolls_used = 0
		wins_today = 0
		match_coins_today = 0
		daily = []
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(date + "/daily")
		var pool: Array = EconomyCatalog.DAILY_POOL.duplicate()
		for _i: int in EconomyCatalog.DAILY_COUNT:
			var pick: Dictionary = pool.pop_at(rng.randi_range(0, pool.size() - 1))
			daily.append({"id": pick["id"], "progress": 0, "done": false})
	var w: int = week_of(date)
	if w != week:
		week = w
		weekly_bonus_claimed = false
		weekly = []
		for entry: Dictionary in EconomyCatalog.WEEKLY:
			weekly.append({"id": entry["id"], "progress": 0, "done": false})


func can_reroll() -> bool:
	return rerolls_used < EconomyCatalog.FREE_REROLLS_PER_DAY


## Swaps an unfinished daily challenge for a different one (one free a day).
func reroll(index: int, rng: RandomNumberGenerator) -> bool:
	if not can_reroll() or index < 0 or index >= daily.size() or daily[index]["done"]:
		return false
	var current: Array = daily.map(func(c: Dictionary) -> String: return c["id"])
	var options: Array = EconomyCatalog.DAILY_POOL.filter(func(e: Dictionary) -> bool: return not e["id"] in current)
	if options.is_empty():
		return false
	daily[index] = {"id": options[rng.randi_range(0, options.size() - 1)]["id"], "progress": 0, "done": false}
	rerolls_used += 1
	return true


# --- Characters and items ------------------------------------------------------

func is_owned(id: String) -> bool:
	return owned.get(id, false)


## Locked Coin characters anyone can play this week (rotates every Monday).
static func trial_ids(week_number: int) -> Array[String]:
	var pool: Array = EconomyCatalog.PRICES.keys()
	pool.sort()
	var out: Array[String] = []
	for i: int in EconomyCatalog.TRIAL_COUNT:
		out.append(pool[(week_number * EconomyCatalog.TRIAL_COUNT + i) % pool.size()])
	return out


func is_trial(id: String) -> bool:
	return not is_owned(id) and id in trial_ids(week)


func can_play(id: String) -> bool:
	return is_owned(id) or is_trial(id)


## Spends Coins on a Coin character. False if not for sale or too few Coins.
func unlock(id: String) -> bool:
	var cost: int = EconomyCatalog.price(id)
	if is_owned(id) or cost <= 0 or coins < cost:
		return false
	coins -= cost
	owned[id] = true
	return true


func has_item(id: String) -> bool:
	return items.get(id, false)


func buy(item_id: String) -> bool:
	var entry: Dictionary = EconomyCatalog.item(item_id)
	var cost: int = int(entry.get("price", 0))
	if entry.is_empty() or has_item(item_id) or cost <= 0 or coins < cost:
		return false
	coins -= cost
	items[item_id] = true
	return true


func equip(item_id: String) -> bool:
	if not has_item(item_id):
		return false
	if item_id.begins_with("border") or item_id.begins_with("m8_"):
		border = item_id
	else:
		title = item_id
	return true


## Display text for a title id (shop, achievement or mastery title).
static func title_text(item_id: String) -> String:
	if item_id.begins_with("m5_"):
		return EconomyCatalog.mastery_title(item_id.trim_prefix("m5_"), 5)
	if item_id.begins_with("m10_"):
		return EconomyCatalog.mastery_title(item_id.trim_prefix("m10_"), 10)
	return String(EconomyCatalog.item(item_id).get("name", ""))


static func border_color(item_id: String) -> Color:
	if item_id.begins_with("m8_"):
		return CharacterRoster.accent(item_id.trim_prefix("m8_"))
	return EconomyCatalog.item(item_id).get("color", Color("263142"))


static func border_name(item_id: String) -> String:
	if item_id.begins_with("m8_"):
		return CharacterRoster.display_name(item_id.trim_prefix("m8_"))
	return String(EconomyCatalog.item(item_id).get("name", ""))


## Owned titles or borders, in catalogue order then mastery ones.
func owned_of(type: String) -> Array[String]:
	var out: Array[String] = []
	for entry: Dictionary in EconomyCatalog.items_of(type):
		if has_item(entry["id"]):
			out.append(entry["id"])
	for id: String in items.keys():
		var mastery_item: bool = id.begins_with("m8_") if type == "border" else (id.begins_with("m5_") or id.begins_with("m10_"))
		if mastery_item:
			out.append(id)
	return out


# --- Levels and mastery -----------------------------------------------------------

func xp_needed() -> int:
	return EconomyCatalog.xp_for_level(level)


## Adds XP and returns what each new level gave, e.g. ["LEVEL 3: TIDE unlocked"].
func add_xp(amount: int) -> Array[String]:
	var rewards: Array[String] = []
	xp += amount
	while level < EconomyCatalog.MAX_LEVEL and xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		var road_id: String = EconomyCatalog.ROAD.get(level, "")
		if road_id != "" and not is_owned(road_id):
			owned[road_id] = true
			rewards.append("LEVEL %d: %s UNLOCKED" % [level, CharacterRoster.display_name(road_id)])
		else:
			var c: int = EconomyCatalog.level_coins(level)
			coins += c
			rewards.append("LEVEL %d: +%d COINS" % [level, c])
	if level >= EconomyCatalog.MAX_LEVEL:
		xp = 0
	return rewards


func mastery_points(id: String) -> int:
	return int(mastery.get(id, 0))


func mastery_level_of(id: String) -> int:
	return EconomyCatalog.mastery_level(mastery_points(id))


func mastery5_count() -> int:
	var n: int = 0
	for id: String in mastery.keys():
		if mastery_level_of(id) >= 5:
			n += 1
	return n


# --- Achievements -----------------------------------------------------------------

func stat_value(stat: String) -> int:
	match stat:
		"owned":
			return owned.size()
		"mastery5":
			return mastery5_count()
	return int(counters.get(stat, 0))


func tiers_claimed(achievement_id: String) -> int:
	return int(achievements.get(achievement_id, 0))


## Pays out every achievement tier newly reached. Returns lines for the report.
func check_achievements() -> Array[String]:
	var out: Array[String] = []
	for a: Dictionary in EconomyCatalog.ACHIEVEMENTS:
		var t: int = tiers_claimed(a["id"])
		var value: int = stat_value(a["stat"])
		while t < 3 and value >= int(a["tiers"][t]):
			coins += EconomyCatalog.ACHIEVEMENT_COINS[t]
			var line: String = "%s %s  +%d" % [a["name"].to_upper(), EconomyCatalog.TIER_NAMES[t], EconomyCatalog.ACHIEVEMENT_COINS[t]]
			if t == 2 and a.has("gold"):
				items[a["gold"]] = true
				line += "  +%s" % EconomyCatalog.item(a["gold"])["name"]
			out.append(line)
			t += 1
		achievements[a["id"]] = t
	return out


# --- Matches ------------------------------------------------------------------------

## What the economy needs to know about a finished match, from the sim's data.
static func summary_from_match(world: SimWorld, player: SimBody, capture: bool) -> Dictionary:
	var field: int = world.bodies.size()
	var won: bool = world.winner == player
	return {
		"character": player.character_id,
		"matches": 1,
		"wins": 1 if won else 0,
		"placement": player.placement,
		"field": field,
		"top_half": 1 if player.placement > 0 and player.placement <= ceili(field / 2.0) else 0,
		"kos": player.eliminations,
		"damage": roundi(player.damage_dealt),
		"best_hit": roundi(player.biggest_hit),
		"bank_hits": player.bank_hits,
		"bank_kos": player.bank_kos,
		"multi_ko": 1 if player.best_flight_kos >= 2 else 0,
		"health_ratio": player.health_ratio() if player.alive else 0.0,
		"paint_pct": roundi(world.coverage(player) * 100.0) if world.paint != null else 0,
		"capture": capture,
	}


## Applies a finished match: Coins, XP, mastery, challenges, Drops and
## achievements. Returns a report for the results screen.
func record_match(s: Dictionary, date: String) -> Dictionary:
	refresh(date)
	var won: bool = int(s.get("wins", 0)) > 0
	var kos: int = int(s.get("kos", 0))
	var report: Dictionary = {
		"coins": [], "coins_total": 0, "capped": false, "xp": 0,
		"level_before": level, "xp_before": xp, "level_rewards": [],
		"challenges": [], "achievements": [], "drops": 0,
		"mastery_before": 0, "mastery_after": 0, "character": s.get("character", ""),
	}
	var coins_before: int = coins

	# Match Coins, capped per day
	var lines: Array = [["MATCH", EconomyCatalog.COINS_MATCH]]
	if kos > 0:
		lines.append(["%d KO%s" % [kos, "" if kos == 1 else "s"], EconomyCatalog.COINS_PER_KO * kos])
	if won:
		lines.append(["WIN", EconomyCatalog.COINS_WIN])
	elif int(s.get("top_half", 0)) > 0:
		lines.append(["TOP HALF", EconomyCatalog.COINS_TOP_HALF])
	var room: int = maxi(0, EconomyCatalog.DAILY_MATCH_COIN_CAP - match_coins_today)
	for line: Array in lines:
		var paid: int = mini(int(line[1]), room)
		room -= paid
		if paid < int(line[1]):
			report["capped"] = true
		if paid > 0:
			report["coins"].append([line[0], paid])
			coins += paid
			match_coins_today += paid
	if won:
		if wins_today == 0:
			coins += EconomyCatalog.COINS_FIRST_WIN
			report["coins"].append(["FIRST WIN TODAY", EconomyCatalog.COINS_FIRST_WIN])
		wins_today += 1
		if wins_today in EconomyCatalog.DROP_WINS:
			drops_pending += 1
			report["drops"] = 1

	# Lifetime counters
	for key: String in ["matches", "wins", "kos", "damage", "bank_hits", "bank_kos", "multi_ko"]:
		counters[key] = int(counters.get(key, 0)) + int(s.get(key, 0))
	counters["best_hit"] = maxi(int(counters.get("best_hit", 0)), int(s.get("best_hit", 0)))
	counters["paint_total"] = int(counters.get("paint_total", 0)) + int(s.get("paint_pct", 0))
	streak = streak + 1 if won else 0
	counters["best_streak"] = maxi(int(counters.get("best_streak", 0)), streak)
	if won:
		if float(s.get("health_ratio", 0.0)) >= 0.999:
			counters["full_health_wins"] = int(counters.get("full_health_wins", 0)) + 1
		if int(s.get("field", 0)) >= 8:
			counters["eight_wins"] = int(counters.get("eight_wins", 0)) + 1
		if s.get("capture", false):
			counters["capture_wins"] = int(counters.get("capture_wins", 0)) + 1

	# Challenges
	var gained_xp: int = EconomyCatalog.XP_MATCH + EconomyCatalog.XP_PER_KO * kos + (EconomyCatalog.XP_WIN if won else 0)
	for c: Dictionary in daily:
		if _advance(c, s):
			coins += EconomyCatalog.DAILY_COINS
			gained_xp += EconomyCatalog.DAILY_XP
			report["challenges"].append("%s  +%d" % [EconomyCatalog.challenge(c["id"])["text"].to_upper(), EconomyCatalog.DAILY_COINS])
	for c: Dictionary in weekly:
		if _advance(c, s):
			coins += EconomyCatalog.WEEKLY_COINS
			gained_xp += EconomyCatalog.WEEKLY_XP
			report["challenges"].append("WEEKLY: %s  +%d" % [EconomyCatalog.challenge(c["id"])["text"].to_upper(), EconomyCatalog.WEEKLY_COINS])
	if not weekly_bonus_claimed and not weekly.is_empty() and weekly.all(func(c: Dictionary) -> bool: return c["done"]):
		weekly_bonus_claimed = true
		coins += EconomyCatalog.WEEKLY_SET_BONUS
		report["challenges"].append("ALL WEEKLY CHALLENGES  +%d" % EconomyCatalog.WEEKLY_SET_BONUS)

	# Mastery
	var id: String = s.get("character", "")
	if id != "":
		var before: int = mastery_level_of(id)
		mastery[id] = mastery_points(id) + EconomyCatalog.MASTERY_MATCH + (EconomyCatalog.MASTERY_WIN if won else 0) + EconomyCatalog.MASTERY_PER_KO * kos
		var after: int = mastery_level_of(id)
		report["mastery_before"] = before
		report["mastery_after"] = after
		for lv: int in range(before + 1, after + 1):
			coins += EconomyCatalog.MASTERY_LEVEL_COINS
			var line: String = "%s MASTERY %d  +%d" % [CharacterRoster.display_name(id), lv, EconomyCatalog.MASTERY_LEVEL_COINS]
			if lv == 5:
				items["m5_" + id] = true
				line += "  +TITLE"
			elif lv == 8:
				items["m8_" + id] = true
				line += "  +BORDER"
			elif lv == 10:
				items["m10_" + id] = true
				line += "  +TITLE"
			report["achievements"].append(line)

	# Level (may unlock road characters), then achievements (may count them)
	report["xp"] = gained_xp
	report["level_rewards"] = add_xp(gained_xp)
	report["achievements"].append_array(check_achievements())
	report["coins_total"] = coins - coins_before
	return report


## Moves one challenge on with a match summary. True when it just finished.
static func _advance(c: Dictionary, s: Dictionary) -> bool:
	if c["done"]:
		return false
	var def: Dictionary = EconomyCatalog.challenge(c["id"])
	var value: int = int(s.get(def["stat"], 0))
	if def["kind"] == "max":
		c["progress"] = maxi(int(c["progress"]), value)
	else:
		c["progress"] = int(c["progress"]) + value
	if int(c["progress"]) >= int(def["target"]):
		c["progress"] = int(def["target"])
		c["done"] = true
		return true
	return false


# --- Drops --------------------------------------------------------------------------

## Opens one pending Drop. Returns the reward ({} if none pending).
func open_drop(rng: RandomNumberGenerator) -> Dictionary:
	if drops_pending <= 0:
		return {}
	drops_pending -= 1
	var roll: int = rng.randi_range(1, 100)
	var pick: Dictionary = EconomyCatalog.DROP_TABLE[-1]
	for entry: Dictionary in EconomyCatalog.DROP_TABLE:
		roll -= int(entry["w"])
		if roll <= 0:
			pick = entry
			break
	var reward: Dictionary = {"label": pick["label"], "kind": pick["kind"], "amount": int(pick.get("amount", 0)), "odds": pick["w"]}
	match pick["kind"]:
		"coins":
			coins += int(pick["amount"])
			reward["label"] = "%d COINS" % pick["amount"]
		"gems":
			gems += int(pick["amount"])
			reward["label"] = "%d GEMS" % pick["amount"]
		"xp":
			reward["levels"] = add_xp(int(pick["amount"]))
			reward["label"] = "%d XP" % pick["amount"]
		"item":
			if has_item(pick["item"]):
				coins += int(pick["fallback_coins"])
				reward["label"] = "%d COINS" % pick["fallback_coins"]
				reward["kind"] = "coins"
				reward["amount"] = int(pick["fallback_coins"])
			else:
				items[pick["item"]] = true
				reward["label"] = "TITLE: %s" % EconomyCatalog.item(pick["item"])["name"]
	reward["achievements"] = check_achievements()
	return reward
