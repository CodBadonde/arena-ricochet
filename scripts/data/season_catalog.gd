class_name SeasonCatalog
extends RefCounted
## Every number and list behind ranks (Trophies) and the season pass
## (docs/ECONOMY.md sections 5 and 9, D-042). Tune values here, never in the
## screens. PlayerProgress holds the player's state and applies these rules.

# --- Seasons ---------------------------------------------------------------------

## Date season 1 begins (YYYY-MM-DD). Empty until the launch date is known: until
## then everyone plays in the preseason (season 0). Every season lasts SEASON_DAYS.
const SEASON_ONE_START: String = ""
## What is used; tests set their own date.
static var season_one_start: String = SEASON_ONE_START
const SEASON_DAYS: int = 30

# --- Ranks -----------------------------------------------------------------------

## "from": Trophies needed. "first": Coins the first time you ever get there. "season": Coins when a
## season ends, for the best rank you held in it.
const RANKS: Array[Dictionary] = [
	{"id": "bronze", "name": "BRONZE", "from": 0, "first": 0, "season": 100, "color": Color("d08a4e")},
	{"id": "silver", "name": "SILVER", "from": 100, "first": 100, "season": 200, "color": Color("c9d3e0")},
	{"id": "gold", "name": "GOLD", "from": 300, "first": 200, "season": 400, "color": Color("ffc23d")},
	{"id": "platinum", "name": "PLATINUM", "from": 650, "first": 300, "season": 700, "color": Color("4fe0c8")},
	{"id": "diamond", "name": "DIAMOND", "from": 1200, "first": 400, "season": 1000, "color": Color("5fa8ff")},
	{"id": "champion", "name": "CHAMPION", "from": 2000, "first": 500, "season": 1500, "color": Color("ff5f8f")},
]
## Each rank below the top one is split into this many steps (III, II, I).
const DIVISIONS: int = 3
const DIVISION_NAMES: Array[String] = ["III", "II", "I"]
## Finishing a season in this rank or better also gives a dated title.
const SEASON_TITLE_RANK: int = 2
## A new season starts this many ranks lower, but never below Silver if you were there (D-078).
const RESET_RANKS: int = 2
## Ranked battles needed before a season pays its rank reward and title (D-078).
const SEASON_REWARD_BATTLES: int = 10

## Trophies for each place, by the number of fighters. Nobody ever loses
## Trophies; a win pays most, and the biggest battles pay best (D-078).
const PLACE_TROPHIES: Dictionary = {
	2: [12, 1],
	3: [15, 6, 1],
	4: [18, 7, 3, 1],
	5: [22, 10, 5, 3, 1],
	6: [27, 12, 6, 4, 2, 1],
	7: [32, 13, 7, 5, 3, 2, 1],
	8: [36, 14, 8, 5, 4, 3, 2, 1],
}
## Trophies won against Easy, Normal and Hard bots.
const DIFFICULTY_GAIN: Array[float] = [0.5, 1.0, 1.25]
## Everything pays this much in the first season (and the preseason).
const FIRST_SEASON_GAIN: float = 1.25
## Platinum: up to here seats filled by bots count in full. From here a battle
## counts by its share of real rivals, but at least this much.
const SERIOUS_RANK: int = 3
const MIN_REAL_SHARE: float = 0.25
const FIRST_SEASON_MIN_REAL_SHARE: float = 0.5

# --- Season pass -----------------------------------------------------------------

const PASS_TIERS: int = 50
## Pass XP for tier 1, and how much more each later tier needs. Pass XP is the
## same XP that fills the account level. These sum to 37,050 for all 50 tiers:
## about 3 weeks for a regular player, and tier 30 in a season for a casual one.
const PASS_XP_FIRST: int = 300
const PASS_XP_STEP: int = 18
## After the last tier: Coins again and again.
const PASS_BONUS_XP: int = 3000
const PASS_BONUS_COINS: int = 500
## The tier 25 pick when you already own every Rare and Epic fighter.
const PICK_FALLBACK_COINS: int = 2000
## The last tier's Coins for a player who already has its border: the preseason
## gives season 1's (D-085).
const BORDER_FALLBACK_COINS: int = 1000
const PICK_RARITIES: Array[String] = ["RARE", "EPIC"]

const PASS_COINS_EARLY: int = 100
const PASS_COINS_LATE: int = 150
## Free track: these tiers, plus Coins on every other odd tier.
const PASS_FREE: Dictionary = {
	5: {"kind": "drop"},
	10: {"kind": "gems", "amount": 15},
	15: {"kind": "drop"},
	20: {"kind": "gems", "amount": 15},
	25: {"kind": "pick"},
	30: {"kind": "gems", "amount": 20},
	35: {"kind": "drop"},
	40: {"kind": "title"},
	45: {"kind": "drop"},
	50: {"kind": "border"},
}
## Paid track: a plan to show, nothing more. It can't be bought or claimed until
## real purchases work. No Drops here, ever: a paid Drop would be a loot box.
const PASS_PAID_PLAN: Dictionary = {
	1: "NEW SKIN", 5: "LAUNCH TRAIL", 10: "50 GEMS", 15: "NEW SKIN", 20: "HIT EFFECT",
	25: "50 GEMS", 30: "NEW SKIN", 35: "KO EFFECT", 40: "50 GEMS", 45: "TITLE", 50: "LEGENDARY SKIN",
}
## Tint of each season's border, in turn (painted borders can replace this).
const SEASON_COLORS: Array[Color] = [Color("3fd0ff"), Color("ff8a3d"), Color("b06bff"), Color("54e38e")]


# --- Dates -------------------------------------------------------------------------

static func _day_number(date: String) -> int:
	return int(Time.get_unix_time_from_datetime_string(date + "T00:00:00")) / 86400


## Season number for a "YYYY-MM-DD" date: 0 is the preseason, then 1, 2, ...
static func season_of(date: String) -> int:
	if season_one_start == "":
		return 0
	var days: int = _day_number(date) - _day_number(season_one_start)
	return days / SEASON_DAYS + 1 if days >= 0 else 0


## Days left in the season, counting today (1 = last day). -1 while nobody knows.
static func days_left(season: int, date: String) -> int:
	if season_one_start == "":
		return -1
	return maxi(0, _day_number(season_one_start) + season * SEASON_DAYS - _day_number(date))


## "SEASON 2", or "PRESEASON" before season 1.
static func season_name(season: int) -> String:
	return "SEASON %d" % season if season > 0 else "PRESEASON"


## The preseason pays like season 1, so testers try the real thing.
static func is_first_season(season: int) -> bool:
	return season <= 1


# --- Ranks -------------------------------------------------------------------------

## Index into RANKS for a Trophy count.
static func rank_index(trophies: int) -> int:
	var out: int = 0
	for i: int in RANKS.size():
		if trophies >= int(RANKS[i]["from"]):
			out = i
	return out


## 0, 1, 2 for III, II, I. The top rank has no divisions (-1).
static func division(trophies: int) -> int:
	var i: int = rank_index(trophies)
	if i == RANKS.size() - 1:
		return -1
	var from: int = int(RANKS[i]["from"])
	return (trophies - from) * DIVISIONS / (int(RANKS[i + 1]["from"]) - from)


## "GOLD II", or "CHAMPION".
static func rank_name(trophies: int) -> String:
	var d: int = division(trophies)
	var base: String = RANKS[rank_index(trophies)]["name"]
	return base if d < 0 else "%s %s" % [base, DIVISION_NAMES[d]]


static func rank_color(trophies: int) -> Color:
	return RANKS[rank_index(trophies)]["color"]


## Trophies where the current step begins and the next one starts ([from, to]).
## At the top both are the same.
static func step_range(trophies: int) -> Array[int]:
	var i: int = rank_index(trophies)
	var from: int = int(RANKS[i]["from"])
	var d: int = division(trophies)
	if d < 0:
		return [from, from]
	var span: int = int(RANKS[i + 1]["from"]) - from
	return [from + ceili(float(span * d) / DIVISIONS), from + ceili(float(span * (d + 1)) / DIVISIONS)]


## What counts as taking part in a match (any one of these).
const PART_DAMAGE: int = 25
const PART_PAINT_PCT: int = 10


static func took_part(damage: int, kos: int, paint_pct: int) -> bool:
	return damage >= PART_DAMAGE or kos > 0 or paint_pct >= PART_PAINT_PCT


## Trophies for finishing `placement` of `field`: never a loss, and nothing if
## you didn't take part (D-046). `real_share`: how many of the rivals were people
## (0 to 1); it only matters from Platinum.
static func trophies_for(placement: int, field: int, difficulty: int, trophies: int, took_part: bool = true, season: int = 2, real_share: float = 1.0) -> int:
	if not took_part or not PLACE_TROPHIES.has(field) or placement < 1 or placement > field:
		return 0
	var pay: float = float(PLACE_TROPHIES[field][placement - 1]) * DIFFICULTY_GAIN[clampi(difficulty, 0, 2)]
	if is_first_season(season):
		pay *= FIRST_SEASON_GAIN
	return maxi(1, roundi(pay * counted_share(real_share, trophies, season)))


## How much a battle counts (0 to 1) when bots took some of the seats.
static func counted_share(real_share: float, trophies: int, season: int) -> float:
	if rank_index(trophies) < SERIOUS_RANK:
		return 1.0
	return clampf(real_share, FIRST_SEASON_MIN_REAL_SHARE if is_first_season(season) else MIN_REAL_SHARE, 1.0)


## Trophies you start the next season with.
static func after_reset(trophies: int) -> int:
	var i: int = rank_index(trophies)
	if i <= 1:
		return trophies
	return int(RANKS[maxi(1, i - RESET_RANKS)]["from"])


# --- Pass ---------------------------------------------------------------------------

## Pass XP needed to go from the tier before to `tier` (1..PASS_TIERS).
static func tier_xp(tier: int) -> int:
	return PASS_XP_FIRST + PASS_XP_STEP * (tier - 1)


## Pass XP needed in total to have finished `tier` tiers.
static func total_xp(tier: int) -> int:
	return tier * PASS_XP_FIRST + PASS_XP_STEP * tier * (tier - 1) / 2


## Tiers finished with this much Pass XP (0..PASS_TIERS).
static func tier_of(pass_xp: int) -> int:
	var t: int = 0
	while t < PASS_TIERS and pass_xp >= total_xp(t + 1):
		t += 1
	return t


## The free reward at a tier, or {} if that tier has none:
## {"kind": "coins"|"gems"|"drop"|"pick"|"title"|"border", "amount"}.
static func free_reward(tier: int) -> Dictionary:
	if PASS_FREE.has(tier):
		return PASS_FREE[tier]
	if tier % 2 == 1:
		return {"kind": "coins", "amount": PASS_COINS_EARLY if tier < 25 else PASS_COINS_LATE}
	return {}


# --- Season titles and borders (made per season, never sold) ----------------------------

static func pass_title(season: int) -> String:
	return "title_season_%d" % season


## The preseason shows and gives season 1's border.
static func pass_border(season: int) -> String:
	return "border_season_%d" % maxi(1, season)


static func rank_title(season: int, rank: int) -> String:
	return "title_rank_%d_%s" % [season, RANKS[rank]["id"]]


static func is_season_item(id: String) -> bool:
	return id.begins_with("title_season_") or id.begins_with("border_season_") or id.begins_with("title_rank_")


## The tier with the season's "title" or "border".
static func tier_with(kind: String) -> int:
	for tier: int in PASS_FREE:
		if PASS_FREE[tier]["kind"] == kind:
			return tier
	return 0


## Index into RANKS of a rank title ("title_rank_1_gold"), -1 for anything else.
static func rank_of_title(id: String) -> int:
	if not id.begins_with("title_rank_"):
		return -1
	for i: int in RANKS.size():
		if id.ends_with("_" + String(RANKS[i]["id"])):
			return i
	return -1


## The titles and border that can be earned in a season.
static func items_of(season: int) -> Array[String]:
	var out: Array[String] = [pass_title(season), pass_border(season)]
	for i: int in range(SEASON_TITLE_RANK, RANKS.size()):
		out.append(rank_title(season, i))
	return out


static func item_name(id: String) -> String:
	if id.begins_with("title_season_"):
		return "%s STAR" % season_name(int(id.trim_prefix("title_season_")))
	if id.begins_with("border_season_"):
		return "SEASON %s" % id.trim_prefix("border_season_")
	if id.begins_with("title_rank_"):
		var parts: PackedStringArray = id.trim_prefix("title_rank_").split("_")
		return "%s %s" % [season_name(int(parts[0])), parts[1].to_upper()] if parts.size() == 2 else ""
	return ""


static func border_color(id: String) -> Color:
	return SEASON_COLORS[maxi(0, int(id.trim_prefix("border_season_")) - 1) % SEASON_COLORS.size()]


## The tier where you choose a hero for free.
static func pick_tier() -> int:
	return tier_with("pick")
