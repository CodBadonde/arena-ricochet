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
var skins: Dictionary = {}  # character id -> the skin it wears (owned ones are in items)
## Who the player is, apart from the fighter they play (D-061): the name others
## see and the picture, any owned fighter's portrait. Empty until PlayerProfile
## fills them in.
var player_name: String = ""
## Players this one doesn't want to meet (D-094): player id -> their name then.
var blocked: Dictionary = {}
var avatar: String = ""
var mastery: Dictionary = {}  # character id -> points
var counters: Dictionary = {}  # lifetime stats for achievements
var achievements: Dictionary = {}  # achievement id -> tiers claimed (0..3); see tiers_reached
var streak: int = 0

var day: String = ""
var daily: Array = []  # [{"id", "progress", "done"}]
var rerolls_used: int = 0
var wins_today: int = 0
var match_coins_today: int = 0
var drops_pending: int = 0
var hero_of_day: String = ""  # today's discounted hero, also after buying it

var week: int = -1
var weekly: Array = []
var weekly_bonus_claimed: bool = false

# Ranks and the season pass (SeasonCatalog, D-042)
var trophies: int = 0
var season_best: int = 0  # most Trophies held this season
var best_trophies: int = 0  # most ever
var season_matches: int = 0
## Battles this season that could move Trophies; a season reward needs enough of them.
var season_ranked: int = 0
var season: int = 0
var pass_xp: int = 0  # this season
var pass_claimed: Dictionary = {}  # tier -> true
var pass_bonuses: int = 0  # Coin bonuses paid after the last tier
var fighter_picks: int = 0  # free Rare or Epic fighters still to choose
# The daily side game (TumbleCatalog, D-063)
var tumble_today: int = 0  # best score today
var tumble_paid: bool = false  # today's go has paid its Coins
var tumble_best: int = 0  # best score ever
# Login gifts (LoginGifts, D-081)
var gifts_claimed: int = 0
var gift_day: String = ""  # the date the last one was claimed
# The weekend event (EventCatalog, D-097), all of it for this week only
var crown_seconds: int = 0  # time with the crown so far
var crown_battles: int = 0
var crown_claimed: Dictionary = {}  # step of EventCatalog.STEPS -> true
## Test tools: open whatever day it is.
var event_test: bool = false
## What the last season paid out, until the player has seen it ({} = nothing).
var season_report: Dictionary = {}
## Fighters, ranks, titles and borders already given that the player hasn't been
## shown yet (RewardReveal). Saved, so closing the app early doesn't hide them.
var unseen: Array = []
## Titles and borders the player got but hasn't looked at on PROFILE yet
## (id -> true). They have a red dot there (Attention).
var new_looks: Dictionary = {}
## The guided tour of the menus (TourSteps, D-082): chapters finished.
var tour: int = 0
## Decides what Drops and new challenges turn out to be (drop_rng, reroll_rng), so
## the server gets the same result as the phone without asking it (D-091).
var luck: int = 0
var drops_opened: int = 0
var tour_done: bool:
	get:
		return tour >= TourSteps.CHAPTERS.size()

const SAVE_KEYS: Array[String] = [
	"coins", "gems", "level", "xp", "owned", "items", "title", "border", "mastery",
	"counters", "achievements", "streak", "day", "daily", "rerolls_used", "wins_today",
	"match_coins_today", "drops_pending", "week", "weekly", "weekly_bonus_claimed",
	"trophies", "season_best", "best_trophies", "season_matches", "season_ranked", "season", "pass_xp",
	"pass_claimed", "pass_bonuses", "fighter_picks", "season_report", "unseen",
	"player_name", "avatar", "skins", "hero_of_day", "tumble_today", "tumble_paid", "tumble_best",
	"new_looks", "gifts_claimed", "gift_day", "tour", "luck", "drops_opened", "blocked",
	"crown_seconds", "crown_battles", "crown_claimed", "event_test",
]
## What the player chooses freely among what they own, or that only decides what
## is shown. The server takes these from the phone; it works out all the rest (D-091).
const CHOICE_KEYS: Array[String] = ["title", "border", "player_name", "avatar", "skins", "tour", "new_looks", "blocked"]


## DEATH DEFIER: winning with this share of your health left, or less.
const CLUTCH_HEALTH: float = 0.05
## Untouchable: winning with at least this share of your health left. Every hit
## you land also hurts you a little, so full health hardly ever happens (D-085).
const HEALTHY: float = 0.5
## BATTLE BOSS: KOs in one won 8-player battle.
const BOSS_KOS: int = 5

## Mastery levels that give a title or border of the hero's own.
const MASTERY_ITEM_LEVELS: Array[int] = [5, 8, 10]

## Rewards that get a page of their own (RewardReveal).
const BIG_REWARDS: Array[String] = ["weekly", "fighter", "rank", "title", "border", "skin"]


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
	# Whoever played before there was a tour knows the menus
	if not d.has("tour") and int(p.counters.get("matches", 0)) > 0:
		p.tour = TourSteps.CHAPTERS.size()
	# Untouchable used to need full health; those wins still count
	if not p.counters.has("healthy_wins") and p.counters.has("full_health_wins"):
		p.counters["healthy_wins"] = p.counters["full_health_wins"]
	for id: String in EconomyCatalog.STARTERS:
		p.owned[id] = true
	# Anyone past a level owns its hero, also when the road's order has changed
	for road_level: int in EconomyCatalog.ROAD:
		if p.level >= road_level:
			p.owned[EconomyCatalog.ROAD[road_level]] = true
	return p


## Takes over everything from `other`, so screens holding this object stay right.
func copy_from(other: PlayerProgress) -> void:
	for key: String in SAVE_KEYS:
		var value: Variant = other.get(key)
		set(key, value.duplicate(true) if value is Dictionary or value is Array else value)


# --- Blocked players (D-094) ---------------------------------------------------------

const MAX_BLOCKED: int = 100


## The oldest makes room when there are too many.
func block(tag: String, their_name: String) -> bool:
	if not AccountProtocol.is_tag(tag) or blocked.has(tag):
		return false
	while blocked.size() >= MAX_BLOCKED:
		blocked.erase(blocked.keys()[0])
	blocked[tag] = NameFilter.safe(their_name)
	return true


# --- Luck ------------------------------------------------------------------------

func draw_luck(rng: RandomNumberGenerator) -> void:
	luck = rng.randi_range(1, SaveData.MAX_NUMBER)


func drop_rng() -> RandomNumberGenerator:
	return _lucky("drop/%d" % drops_opened)


func reroll_rng(index: int) -> RandomNumberGenerator:
	return _lucky("reroll/%s/%d/%d" % [day, rerolls_used, index])


func _lucky(what: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d/%s" % [luck, what]).sha256_buffer().decode_s64(0)
	return rng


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
		tumble_today = 0
		tumble_paid = false
		daily = []
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(date + "/daily")
		var pool: Array = EconomyCatalog.DAILY_POOL.duplicate()
		for _i: int in EconomyCatalog.DAILY_COUNT:
			var pick: Dictionary = pool.pop_at(rng.randi_range(0, pool.size() - 1))
			daily.append({"id": pick["id"], "progress": 0, "done": false})
		hero_of_day = ""
	if hero_of_day == "":
		hero_of_day = EconomyCatalog.featured(day, is_owned)
	var w: int = week_of(date)
	if w != week:
		_end_event()
		week = w
		weekly_bonus_claimed = false
		weekly = []
		for entry: Dictionary in EconomyCatalog.WEEKLY:
			weekly.append({"id": entry["id"], "progress": 0, "done": false})
	var s: int = SeasonCatalog.season_of(date)
	if s > season:  # only forwards: turning the phone's clock back changes nothing
		_end_season()
		season = s
	elif SeasonCatalog.season_one_start == "":
		season = 0  # test saves from when season 1 had a date belong to the preseason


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


## Whether the hero of the day's discount applies to `id`.
func is_deal(id: String) -> bool:
	return id != "" and id == hero_of_day and not is_owned(id) and EconomyCatalog.price(id) > 0


## What a Coin character costs this player today, 0 if it isn't for sale.
func hero_price(id: String) -> int:
	var cost: int = EconomyCatalog.price(id)
	return EconomyCatalog.discounted(cost) if is_deal(id) else cost


## Spends Coins on a Coin character. False if not for sale or too few Coins.
func unlock(id: String) -> bool:
	var cost: int = hero_price(id)
	if is_owned(id) or cost <= 0 or coins < cost:
		return false
	coins -= cost
	owned[id] = true
	return true


## An earned title or border, to be shown to the player later.
func _give_item(id: String, why: String) -> void:
	if has_item(id):
		return
	_add_look(id)
	unseen.append({"kind": item_type(id), "item": id, "why": why})


## A title or border that wasn't bought: it is new until looked at.
func _add_look(id: String) -> void:
	if not has_item(id):
		new_looks[id] = true
	items[id] = true


func is_new_look(id: String) -> bool:
	return new_looks.get(id, false) and has_item(id)


## Titles and borders that have been looked at. True if that changed anything.
func see_looks(ids: Array[String]) -> bool:
	var changed: bool = false
	for id: String in ids:
		changed = new_looks.erase(id) or changed
	return changed


static func item_type(id: String) -> String:
	return "border" if id.begins_with("border") or id.begins_with("m8_") else "title"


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
	if item_type(item_id) == "border":
		border = item_id
	else:
		title = item_id
	new_looks.erase(item_id)
	return true


# --- Skins (SkinCatalog, D-071) ---------------------------------------------------

## Pays with Coins or Gems and puts the skin on. Only for heroes you own.
func buy_skin(id: String, with_gems: bool = false) -> bool:
	var entry: Dictionary = SkinCatalog.entry(id)
	if entry.is_empty() or has_item(id) or not is_owned(entry["hero"]):
		return false
	var cost: int = SkinCatalog.price(id, with_gems)
	if (gems if with_gems else coins) < cost:
		return false
	if with_gems:
		gems -= cost
	else:
		coins -= cost
	items[id] = true
	return wear_skin(entry["hero"], id)


## Puts an owned skin on its hero; "" goes back to the original look.
func wear_skin(hero: String, id: String) -> bool:
	if id == "":
		skins.erase(hero)
		return true
	if not has_item(id) or not SkinCatalog.fits(id, hero):
		return false
	skins[hero] = id
	return true


## The skin a hero wears, "" for the original look.
func skin_of(hero: String) -> String:
	var id: String = str(skins.get(hero, ""))
	return id if has_item(id) and SkinCatalog.fits(id, hero) else ""


## The picture to show: a new player's is the first starter.
func avatar_id() -> String:
	return avatar if is_owned(avatar) else EconomyCatalog.STARTERS[0]


## Any fighter you own can be your picture; a free-week fighter can't.
func set_avatar(id: String) -> bool:
	if not is_owned(id):
		return false
	avatar = id
	return true


## Display text for a title id (shop, achievement or mastery title).
static func title_text(item_id: String) -> String:
	if SeasonCatalog.is_season_item(item_id):
		return SeasonCatalog.item_name(item_id)
	if item_id.begins_with("m5_"):
		return EconomyCatalog.mastery_title(item_id.trim_prefix("m5_"), 5)
	if item_id.begins_with("m10_"):
		return EconomyCatalog.mastery_title(item_id.trim_prefix("m10_"), 10)
	return String(EconomyCatalog.item(item_id).get("name", ""))


## How special a title is, one of EconomyCatalog.RARITIES.
static func title_rarity(item_id: String) -> String:
	if item_id.begins_with("m10_"):
		return "LEGENDARY"
	if item_id.begins_with("m5_"):
		return "RARE"
	if item_id.begins_with("title_rank_"):
		return "EPIC" if item_id.ends_with("_platinum") else "LEGENDARY"
	if SeasonCatalog.is_season_item(item_id):
		return "EPIC"
	return String(EconomyCatalog.item(item_id).get("rarity", "COMMON"))


static func title_color(item_id: String) -> Color:
	return EconomyCatalog.RARITY_COLORS[title_rarity(item_id)]


## How to get a title or border: "Win 100 battles". "" for one that is always
## there or for sale.
static func look_how(item_id: String) -> String:
	var level: int = mastery_of_item(item_id)
	if level > 0:
		return "Reach mastery %d with %s" % [level, CharacterRoster.display_name(item_id.get_slice("_", 1))]
	if item_id.begins_with("title_season_"):
		return "Reach season tier %d" % SeasonCatalog.tier_with("title")
	if item_id.begins_with("border_season_"):
		return "Reach season tier %d" % SeasonCatalog.tier_with("border")
	var rank: int = SeasonCatalog.rank_of_title(item_id)
	if rank >= 0:
		return "Reach %s this season, given when it ends" % String(SeasonCatalog.RANKS[rank]["name"]).capitalize()
	var from: Dictionary = EconomyCatalog.tier_of_item(item_id)
	if not from.is_empty():
		return EconomyCatalog.tier_goal(EconomyCatalog.achievement(from["id"]), from["tier"])
	var entry: Dictionary = EconomyCatalog.item(item_id)
	if entry.has("how"):
		var how: String = entry["how"]
		return how % EconomyCatalog.thousands(int(entry["target"])) if "%s" in how else how
	return String(entry.get("source", ""))


## How far the player is with a title or border: {"value", "target"}, {} if no
## single number says it.
func look_goal(item_id: String) -> Dictionary:
	var level: int = mastery_of_item(item_id)
	if level > 0:
		return {"value": mastery_points(item_id.get_slice("_", 1)), "target": EconomyCatalog.MASTERY_LEVELS[level - 1]}
	if item_id.begins_with("title_season_"):
		return {"value": pass_tier(), "target": SeasonCatalog.tier_with("title")}
	if item_id.begins_with("border_season_"):
		return {"value": pass_tier(), "target": SeasonCatalog.tier_with("border")}
	var rank: int = SeasonCatalog.rank_of_title(item_id)
	if rank >= 0:
		return {"value": season_best, "target": int(SeasonCatalog.RANKS[rank]["from"])}
	if item_id == EventCatalog.STEPS[-1].get("item", ""):
		return {"value": crown_seconds, "target": EventCatalog.STEPS[-1]["seconds"]}
	var goal: Dictionary = EconomyCatalog.goal_of(item_id)
	return {} if goal.is_empty() else {"value": stat_value(goal["stat"]), "target": goal["target"]}


## The mastery level that gives an item ("m8_robo" -> 8), 0 if it isn't one.
static func mastery_of_item(item_id: String) -> int:
	for level: int in MASTERY_ITEM_LEVELS:
		if item_id.begins_with("m%d_" % level):
			return level
	return 0


static func border_color(item_id: String) -> Color:
	if SeasonCatalog.is_season_item(item_id):
		return SeasonCatalog.border_color(item_id)
	if item_id.begins_with("m8_"):
		return CharacterRoster.accent(item_id.trim_prefix("m8_"))
	return EconomyCatalog.item(item_id).get("color", Color("263142"))


static func border_name(item_id: String) -> String:
	if SeasonCatalog.is_season_item(item_id):
		return SeasonCatalog.item_name(item_id)
	if item_id.begins_with("m8_"):
		return CharacterRoster.display_name(item_id.trim_prefix("m8_"))
	return String(EconomyCatalog.item(item_id).get("name", ""))


## Owned titles or borders, in catalogue order then mastery and season ones.
func owned_of(type: String) -> Array[String]:
	var out: Array[String] = []
	for entry: Dictionary in EconomyCatalog.items_of(type):
		if has_item(entry["id"]):
			out.append(entry["id"])
	for id: String in items.keys():
		var mastery_item: bool = id.begins_with("m8_") if type == "border" else (id.begins_with("m5_") or id.begins_with("m10_"))
		if mastery_item or (SeasonCatalog.is_season_item(id) and id.begins_with(type + "_")):
			out.append(id)
	return out


# --- Levels and mastery -----------------------------------------------------------

func xp_needed() -> int:
	return EconomyCatalog.xp_for_level(level)


## Adds XP to the level and the season pass. Returns what each new level gave,
## e.g. ["LEVEL 3: TIDE unlocked"], and any Coins from past the last pass tier.
func add_xp(amount: int) -> Array[String]:
	var rewards: Array[String] = _add_pass_xp(amount)
	xp += amount
	while level < EconomyCatalog.MAX_LEVEL and xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		var road_id: String = EconomyCatalog.ROAD.get(level, "")
		if road_id != "" and not is_owned(road_id):
			owned[road_id] = true
			unseen.append({"kind": "fighter", "id": road_id, "why": "LEVEL %d" % level})
			rewards.append("LEVEL %d: %s UNLOCKED" % [level, CharacterRoster.display_name(road_id)])
		else:
			var c: int = EconomyCatalog.level_coins(level)
			coins += c
			rewards.append("LEVEL %d  +%d" % [level, c])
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
		"coins":
			return coins
		"mastery5":
			return mastery5_count()
	return int(counters.get(stat, 0))


func tiers_claimed(achievement_id: String) -> int:
	return int(achievements.get(achievement_id, 0))


## Tiers whose target has been met. Claimed ones always count: some targets
## have changed since they were claimed.
func tiers_reached(a: Dictionary) -> int:
	var value: int = stat_value(a["stat"])
	var met: int = (a["tiers"] as Array).filter(func(target: int) -> bool: return value >= target).size()
	return maxi(met, tiers_claimed(a["id"]))


## Achievement tiers waiting to be claimed, over all of them or for one `id`.
func claimable_tiers(id: String = "") -> int:
	var out: int = 0
	for a: Dictionary in EconomyCatalog.ACHIEVEMENTS:
		if id in ["", a["id"]]:
			out += tiers_reached(a) - tiers_claimed(a["id"])
	return out


## Claims the lowest waiting tier of an achievement. Returns what it gave
## ([] if nothing was waiting): Coins, then maybe a title or border.
func claim_achievement(id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if EconomyCatalog.achievement(id).is_empty() or claimable_tiers(id) <= 0:
		return out
	var a: Dictionary = EconomyCatalog.achievement(id)
	var t: int = tiers_claimed(id)
	achievements[id] = t + 1
	coins += EconomyCatalog.ACHIEVEMENT_COINS[t]
	out.append({"kind": "coins", "amount": EconomyCatalog.ACHIEVEMENT_COINS[t]})
	var prize: String = a.get(EconomyCatalog.TIER_ITEMS[t], "")
	if prize != "" and not has_item(prize):
		_add_look(prize)
		out.append({"kind": item_type(prize), "item": prize, "why": _tier_name(a, t)})
	return out


func _reached_tiers() -> Dictionary:
	var out: Dictionary = {}
	for a: Dictionary in EconomyCatalog.ACHIEVEMENTS:
		out[a["id"]] = tiers_reached(a)
	return out


## The achievement to show after a battle: of the ones it moved on, the one
## closest to its next tier; of all of them if it moved none. "" if all are done.
func nearest_achievement(values_before: Dictionary) -> String:
	var best: String = ""
	var best_score: float = -1.0
	for a: Dictionary in EconomyCatalog.ACHIEVEMENTS:
		var t: int = tiers_reached(a)
		if t >= (a["tiers"] as Array).size():
			continue
		var value: int = stat_value(a["stat"])
		var score: float = float(value) / float(a["tiers"][t])
		if value > int(values_before.get(a["id"], value)):
			score += 1.0
		if score > best_score:
			best_score = score
			best = a["id"]
	return best


func _achievement_values() -> Dictionary:
	var out: Dictionary = {}
	for a: Dictionary in EconomyCatalog.ACHIEVEMENTS:
		out[a["id"]] = stat_value(a["stat"])
	return out


## Gives titles earned with a feat of their own, and items that were added to an
## achievement tier after the player had claimed it. Returns lines for the report.
func check_titles() -> Array[String]:
	var out: Array[String] = []
	for entry: Dictionary in EconomyCatalog.ITEMS:
		if entry.has("stat") and not has_item(entry["id"]) and stat_value(entry["stat"]) >= int(entry["target"]):
			_give_item(entry["id"], look_how(entry["id"]).to_upper())
			out.append("TITLE EARNED: %s" % entry["name"])
	for a: Dictionary in EconomyCatalog.ACHIEVEMENTS:
		for t: int in tiers_claimed(a["id"]):
			var prize: String = a.get(EconomyCatalog.TIER_ITEMS[t], "")
			if prize != "":
				_give_item(prize, _tier_name(a, t))
	return out


static func _tier_name(a: Dictionary, tier: int) -> String:
	return "%s %s" % [String(a["name"]).to_upper(), EconomyCatalog.TIER_NAMES[tier]]


# --- Matches ------------------------------------------------------------------------

## What the economy needs to know about a finished match, from the sim's data.
static func summary_from_match(world: SimWorld, player: SimBody, capture: bool) -> Dictionary:
	var field: int = world.bodies.size()
	var won: bool = world.winner == player
	var paint_pct: int = roundi(world.coverage(player) * 100.0) if world.paint != null else 0
	return {
		"took_part": SeasonCatalog.took_part(roundi(player.damage_dealt), player.eliminations, paint_pct) or player.crown_time >= 1.0,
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
		"triple_ko": 1 if player.best_flight_kos >= 3 else 0,
		"health_ratio": player.health_ratio() if player.alive else 0.0,
		"paint_pct": paint_pct,
		"capture": capture,
		"event": world.crown != null,
		"crown": floori(player.crown_time + 0.001),
		"difficulty": world.tuning.bot_difficulty,
	}


## Adds a finished match to a match record per hero (PlayerStats).
static func add_to_record(stats: Dictionary, s: Dictionary) -> void:
	var id: String = s["character"]
	var row: Dictionary = stats.get(id, {})
	var add: Dictionary = {"matches": 1, "wins": int(s["wins"]), "kos": int(s["kos"]),
		"deaths": 0 if float(s["health_ratio"]) > 0.0 else 1, "damage": int(s["damage"])}
	for field: String in add:
		row[field] = int(row.get(field, 0)) + int(add[field])
	row["best_hit"] = maxi(int(row.get("best_hit", 0)), int(s["best_hit"]))
	stats[id] = row


## Battles where the hardest feats count: against Normal bots or better, and
## not in private rooms, where friends could let each other win.
static func is_fair(s: Dictionary) -> bool:
	return not s.get("private", false) and int(s.get("difficulty", 1)) >= 1


## Leaving a battle before it is over ends a win streak, like losing it.
func record_leave(s: Dictionary, date: String) -> int:
	if is_fair(s):
		streak = 0
	return record_placement(s, date)


## Applies a finished match: Coins, XP, mastery, challenges, Drops and
## achievement progress. Returns a report for the results screen.
func record_match(s: Dictionary, date: String) -> Dictionary:
	refresh(date)
	var won: bool = int(s.get("wins", 0)) > 0
	var kos: int = int(s.get("kos", 0))
	var report: Dictionary = {
		"coins": [], "coins_total": 0, "capped": false, "xp": 0,
		"level_before": level, "xp_before": xp, "level_rewards": [],
		"challenges": [], "achievements": [], "tiers": [], "nearest": "", "drops": 0,
		"mastery_before": 0, "mastery_after": 0, "character": s.get("character", ""),
		"took_part": bool(s.get("took_part", true)), "ranked": bool(s.get("ranked", true)),
		"counted": SeasonCatalog.counted_share(float(s.get("real_share", 1.0)), trophies, season), "trophies_before": trophies, "trophies": 0, "pass_tier_before": pass_tier(),
		"pass_xp_before": pass_xp, "mastery_points_before": mastery_points(s.get("character", "")),
	}
	var coins_before: int = coins
	var reached_before: Dictionary = _reached_tiers()
	var values_before: Dictionary = _achievement_values()
	report["trophies"] = record_placement(s, date)
	report["event"] = bool(s.get("event", false))
	_record_event(s)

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
	if won and s.get("capture", false):
		_count("capture_wins")
	if is_fair(s):
		streak = streak + 1 if won else 0
		counters["best_streak"] = maxi(int(counters.get("best_streak", 0)), streak)
		if int(s.get("triple_ko", 0)) > 0:
			_count("triple_ko")
		if won:
			var health: float = float(s.get("health_ratio", 0.0))
			if health >= HEALTHY:
				_count("healthy_wins")
			elif health > 0.0 and health <= CLUTCH_HEALTH:
				_count("clutch_wins")
			if int(s.get("field", 0)) >= 8:
				_count("eight_wins")
				if kos >= BOSS_KOS:
					_count("boss_wins")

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
		unseen.append({"kind": "weekly", "amount": EconomyCatalog.WEEKLY_SET_BONUS})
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
				_give_item("m5_" + id, "MASTERY 5")
				line += "  +TITLE"
			elif lv == 8:
				_give_item("m8_" + id, "MASTERY 8")
				line += "  +BORDER"
			elif lv == 10:
				_give_item("m10_" + id, "MASTERY 10")
				line += "  +TITLE"
			report["achievements"].append(line)

	# Level (may unlock road characters), then titles and achievements (may count them)
	report["xp"] = gained_xp
	report["level_rewards"] = add_xp(gained_xp)
	report["achievements"].append_array(check_titles())
	for a: Dictionary in EconomyCatalog.ACHIEVEMENTS:  # newly reached, to be claimed
		for t: int in range(int(reached_before[a["id"]]), tiers_reached(a)):
			report["tiers"].append({"id": a["id"], "tier": t})
	report["nearest"] = nearest_achievement(values_before)
	report["rank_rewards"] = take_rank_rewards()
	report["pass_tier"] = pass_tier()
	report["coins_total"] = coins - coins_before
	return report


func _count(stat: String) -> void:
	counters[stat] = int(counters.get(stat, 0)) + 1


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


# --- Daily side game --------------------------------------------------------------

## Applies a finished go of TOKEN TUMBLE. Only the first of the day pays.
func record_tumble(score: int, date: String, won: bool = false) -> Dictionary:
	refresh(date)
	var report: Dictionary = {"coins": 0, "stars": TumbleCatalog.stars(score, won), "new_best": score > tumble_best}
	if not tumble_paid:
		tumble_paid = true
		report["coins"] = TumbleCatalog.coins_for(score, won)
		coins += int(report["coins"])
	tumble_today = maxi(tumble_today, score)
	tumble_best = maxi(tumble_best, score)
	return report


# --- The weekend event ------------------------------------------------------------

## Whether Crown Rush can be played on this player's day.
func event_on() -> bool:
	return event_test or EventCatalog.is_on(day)


## A finished Crown Rush match: its seconds with the crown count for the weekend.
func _record_event(s: Dictionary) -> void:
	if s.get("event", false) and event_on():
		crown_battles += 1
		crown_seconds += int(s.get("crown", 0))


func event_step_ready(step: int) -> bool:
	return step >= 0 and step < EventCatalog.STEPS.size() and not crown_claimed.get(step, false) \
		and crown_seconds >= int(EventCatalog.STEPS[step]["seconds"])


## Steps reached whose reward is still waiting.
func event_rewards_ready() -> Array[int]:
	var out: Array[int] = []
	for step: int in EventCatalog.STEPS.size():
		if event_step_ready(step):
			out.append(step)
	return out


## The step to play for: the first not reached yet, -1 when all are.
func event_next_step() -> int:
	for step: int in EventCatalog.STEPS.size():
		if crown_seconds < int(EventCatalog.STEPS[step]["seconds"]):
			return step
	return -1


## What a step pays this player: Coins when they already had its title.
func event_reward(step: int) -> Dictionary:
	var entry: Dictionary = EventCatalog.STEPS[step]
	if entry["kind"] == "title" and has_item(entry["item"]) and not crown_claimed.get(step, false):
		return {"kind": "coins", "amount": entry["fallback"]}
	return entry


## Takes a step's reward. Returns it ({} if there is nothing to take).
func claim_event(step: int) -> Dictionary:
	if not event_step_ready(step):
		return {}
	var reward: Dictionary = event_reward(step).duplicate()
	crown_claimed[step] = true
	match reward["kind"]:
		"coins":
			coins += int(reward["amount"])
		"gems":
			gems += int(reward["amount"])
		"drop":
			drops_pending += int(reward["amount"])
		"title":
			_add_look(reward["item"])
	return reward


## The weekend is over. Nothing earned is lost: rewards still waiting are handed
## over and shown the next time the game opens.
func _end_event() -> void:
	for step: int in event_rewards_ready():
		var reward: Dictionary = claim_event(step)
		reward["why"] = "CROWN RUSH REWARD"
		unseen.append(reward)
	crown_seconds = 0
	crown_battles = 0
	crown_claimed = {}


# --- Ranks ------------------------------------------------------------------------

## Moves Trophies for a finished (or abandoned) match and returns the change.
## Private rooms pass "ranked": false, so friends can't trade wins, and so do
## solo battles once the servers are open (D-078).
func record_placement(s: Dictionary, date: String) -> int:
	refresh(date)
	season_matches += 1
	if not s.get("ranked", true):
		return 0
	season_ranked += 1
	var change: int = SeasonCatalog.trophies_for(int(s.get("placement", 0)), int(s.get("field", 0)), int(s.get("difficulty", 1)), trophies,
		bool(s.get("took_part", true)), season, float(s.get("real_share", 1.0)))
	trophies += change
	season_best = maxi(season_best, trophies)
	return change


## Pays the Coins for every rank reached for the first time ever.
func take_rank_rewards() -> Array[String]:
	var out: Array[String] = []
	for i: int in range(SeasonCatalog.rank_index(best_trophies) + 1, SeasonCatalog.rank_index(trophies) + 1):
		var rank: Dictionary = SeasonCatalog.RANKS[i]
		coins += int(rank["first"])
		unseen.append({"kind": "rank", "trophies": maxi(int(rank["from"]), trophies if i == SeasonCatalog.rank_index(trophies) else 0), "amount": int(rank["first"])})
		out.append("%s REACHED  +%d" % [rank["name"], rank["first"]])
	best_trophies = maxi(best_trophies, trophies)
	return out


## Pays out the season that just finished and starts everyone a little lower.
func _end_season() -> void:
	var played: bool = season_matches > 0 or pass_xp > 0
	var report: Dictionary = {"season": season, "best": season_best, "trophies_before": trophies, "pass_tier": pass_tier(), "claimed": 0}
	# Nothing earned is lost: unclaimed pass rewards are handed over
	for tier: int in unclaimed_tiers():
		claim_tier(tier)
		report["claimed"] = int(report["claimed"]) + 1
	if season_ranked >= SeasonCatalog.SEASON_REWARD_BATTLES:
		var rank: int = SeasonCatalog.rank_index(season_best)
		report["coins"] = int(SeasonCatalog.RANKS[rank]["season"])
		coins += int(report["coins"])
		if rank >= SeasonCatalog.SEASON_TITLE_RANK:
			report["title"] = SeasonCatalog.rank_title(season, rank)
			_add_look(report["title"])
	# Preseason Trophies could come from solo battles, so season 1 starts everyone at zero
	trophies = SeasonCatalog.after_reset(trophies) if season > 0 else 0
	report["trophies"] = trophies
	season_best = trophies
	season_matches = 0
	season_ranked = 0
	pass_xp = 0
	pass_claimed = {}
	pass_bonuses = 0
	if played:
		season_report = report


# --- Season pass --------------------------------------------------------------------

func pass_tier() -> int:
	return SeasonCatalog.tier_of(pass_xp)


func _add_pass_xp(amount: int) -> Array[String]:
	var out: Array[String] = []
	pass_xp += amount
	var due: int = maxi(0, pass_xp - SeasonCatalog.total_xp(SeasonCatalog.PASS_TIERS)) / SeasonCatalog.PASS_BONUS_XP
	while pass_bonuses < due:
		pass_bonuses += 1
		coins += SeasonCatalog.PASS_BONUS_COINS
		out.append("SEASON BONUS  +%d" % SeasonCatalog.PASS_BONUS_COINS)
	return out


func can_claim(tier: int) -> bool:
	return tier >= 1 and tier <= pass_tier() and not pass_claimed.get(tier, false) and not SeasonCatalog.free_reward(tier).is_empty()


## Finished tiers whose free reward is still waiting.
func unclaimed_tiers() -> Array[int]:
	var out: Array[int] = []
	for tier: int in range(1, pass_tier() + 1):
		if can_claim(tier):
			out.append(tier)
	return out


## A tier's free reward for this player: Coins when they had its border already.
func tier_reward(tier: int) -> Dictionary:
	var reward: Dictionary = SeasonCatalog.free_reward(tier)
	if reward.get("kind", "") == "border" and has_item(SeasonCatalog.pass_border(season)) and not pass_claimed.get(tier, false):
		return {"kind": "coins", "amount": SeasonCatalog.BORDER_FALLBACK_COINS}
	return reward


## Takes a tier's free reward. Returns it ({} if there is nothing to take).
func claim_tier(tier: int) -> Dictionary:
	if not can_claim(tier):
		return {}
	var reward: Dictionary = tier_reward(tier).duplicate()
	pass_claimed[tier] = true
	match reward["kind"]:
		"coins":
			coins += int(reward["amount"])
		"gems":
			gems += int(reward["amount"])
		"drop":
			drops_pending += 1
		"title":
			reward["item"] = SeasonCatalog.pass_title(season)
			_add_look(reward["item"])
		"border":
			reward["item"] = SeasonCatalog.pass_border(season)
			_add_look(reward["item"])
		"pick":
			if pick_options().is_empty():
				coins += SeasonCatalog.PICK_FALLBACK_COINS
				reward = {"kind": "coins", "amount": SeasonCatalog.PICK_FALLBACK_COINS}
			else:
				fighter_picks += 1
	return reward


## Adds up Coins, Gems and Drops; keeps everything else in order.
static func merge_rewards(rewards: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var sums: Dictionary = {"coins": 0, "gems": 0, "drop": 0}
	for r: Dictionary in rewards:
		if r["kind"] in BIG_REWARDS:
			out.append(r)
		if r["kind"] in ["rank", "weekly"]:
			sums["coins"] += int(r["amount"])
		elif sums.has(r["kind"]):
			sums[r["kind"]] += int(r.get("amount", 1))
	for kind: String in sums:
		if int(sums[kind]) > 0:
			out.append({"kind": kind, "amount": sums[kind]})
	return out


## "HEAVY HITTER GOLD  +500  +CRIMSON" -> ["HEAVY HITTER GOLD  +CRIMSON", 500].
static func split_line(line: String) -> Array:
	var text: String = ""
	var amount: int = 0
	for part: String in line.split("  +"):
		if part.is_valid_int():
			amount += int(part)
		else:
			text += part if text == "" else "  +" + part
	return [text, amount]


## Heroes a free pick can unlock: sold for Coins, not owned yet, and one of
## `rarities` (the season's pick by default).
func pick_options(rarities: Array[String] = SeasonCatalog.PICK_RARITIES) -> Array[String]:
	var out: Array[String] = []
	for id: String in CharacterRoster.ids():
		if not is_owned(id) and EconomyCatalog.price(id) > 0 and EconomyCatalog.rarity(id) in rarities:
			out.append(id)
	return out


## Spends a free pick on a fighter.
func pick_fighter(id: String) -> bool:
	if fighter_picks <= 0 or not id in pick_options():
		return false
	fighter_picks -= 1
	owned[id] = true
	# Nothing left to choose: swap any other saved picks for Coins
	if pick_options().is_empty():
		coins += fighter_picks * SeasonCatalog.PICK_FALLBACK_COINS
		fighter_picks = 0
	return true


# --- Login gifts (LoginGifts, D-081) ------------------------------------------------

## Whether today's gift is waiting. Days away don't matter: the next gift does.
func gift_ready() -> bool:
	return gifts_left() and gift_day != day


func gifts_left() -> bool:
	return gifts_claimed < LoginGifts.DAYS


## Takes today's gift. Returns it ({} if there is none). A skin goes straight on
## its hero, like one from the shop. On the day you pick a hero, `hero` is the
## one chosen; without a valid one nothing is claimed and the gift waits.
func claim_gift(hero: String = "") -> Dictionary:
	if not gift_ready():
		return {}
	var reward: Dictionary = LoginGifts.gift(gifts_claimed + 1, self)
	if reward["kind"] == "pick":
		if not hero in LoginGifts.hero_options(self):
			return {}
		reward = {"kind": "fighter", "id": hero}
	gifts_claimed += 1
	gift_day = day
	match reward["kind"]:
		"coins":
			coins += int(reward["amount"])
		"gems":
			gems += int(reward["amount"])
		"drop":
			drops_pending += int(reward["amount"])
		"fighter":
			owned[hero] = true
		"skin":
			items[reward["item"]] = true
			wear_skin(SkinCatalog.entry(reward["item"])["hero"], reward["item"])
	return reward


# --- Drops --------------------------------------------------------------------------

## Opens one pending Drop. Returns the reward ({} if none pending).
func open_drop(rng: RandomNumberGenerator) -> Dictionary:
	if drops_pending <= 0:
		return {}
	drops_pending -= 1
	drops_opened += 1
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
				_add_look(pick["item"])
				reward["label"] = "TITLE: %s" % EconomyCatalog.item(pick["item"])["name"]
	reward["achievements"] = check_titles()
	return reward


## Several opened Drops as one prize of each kind, best odds last. Titles stay apart.
static func merge_drops(rewards: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r: Dictionary in rewards:
		var same: Array[Dictionary] = out.filter(func(o: Dictionary) -> bool: return o["kind"] == r["kind"] and r["kind"] != "item")
		if same.is_empty():
			out.append(r.duplicate(true))
			continue
		var into: Dictionary = same[0]
		into["amount"] = int(into["amount"]) + int(r["amount"])
		into["label"] = "%d %s" % [into["amount"], String(into["label"]).get_slice(" ", 1)]
		into["odds"] = mini(int(into["odds"]), int(r["odds"]))
		for key: String in ["levels", "achievements"]:
			into[key] = into.get(key, []) + r.get(key, [])
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["odds"]) > int(b["odds"]))
	return out
