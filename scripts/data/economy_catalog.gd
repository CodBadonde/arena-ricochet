class_name EconomyCatalog
extends RefCounted
## Every number and list behind Coins, unlocks, levels, challenges, Drops,
## achievements, mastery and the shop (docs/ECONOMY.md, D-020, D-023).
## Phase A: no real money. Tune values here, never in the screens.

# --- Characters ------------------------------------------------------------------

## Owned from the first launch.
const STARTERS: Array[String] = ["robo", "rammer", "dash", "spike"]
## Given free when the account reaches the level (the "level road").
const ROAD: Dictionary = {
	2: "champ", 3: "tide", 5: "blaze", 7: "frost", 10: "saw", 12: "candy", 15: "quake",
	18: "knight", 21: "storm", 24: "thorn", 27: "hive", 30: "pharaoh",
}
## Bought with Coins. Gem prices are shown for later but can't be used yet.
const PRICES: Dictionary = {
	"volt": 3000, "toxic": 3000, "spore": 3000,
	"magnet": 6000, "gravity": 6000, "boom": 6000,
	"shadow": 9000, "void": 9000,
	# Second wave (D-027)
	"fang": 3000, "jester": 3000, "chilli": 3000, "target": 3000,
	"steam": 6000, "disco": 6000, "alien": 6000, "biker": 6000,
	"draco": 9000, "shogun": 9000, "wizard": 9000, "shark": 9000,
}
## Rarity is how special a fighter looks and how hard it is to get, never how
## strong it is. Worst to best; how a fighter is unlocked is a separate thing.
const RARITIES: Array[String] = ["COMMON", "RARE", "EPIC", "LEGENDARY"]
const RARITY_BY_PRICE: Dictionary = {3000: "RARE", 6000: "EPIC", 9000: "LEGENDARY"}
## The starters and early level-road fighters are COMMON; these road ones aren't.
const ROAD_RARITY: Dictionary = {
	"quake": "RARE", "knight": "RARE", "storm": "RARE",
	"thorn": "EPIC", "hive": "EPIC", "pharaoh": "LEGENDARY",
}
const RARITY_COLORS: Dictionary = {
	"COMMON": Color("6fd36a"), "RARE": Color("45a8ff"),
	"EPIC": Color("c069ff"), "LEGENDARY": Color("ffc23d"),
}
## Locked characters anyone can play for free each week.
const TRIAL_COUNT: int = 3

## Percent off the hero of the day (D-073).
const HERO_OF_DAY_DISCOUNT: int = 10
## Coins one Gem is worth when buying a hero.
const COINS_PER_GEM: int = 10

## The hero of the day for a player who owns `is_owned`: changes daily, and only
## ever one you can buy and don't own. "" if none left. PlayerProgress picks it
## once a day and keeps it, so buying it doesn't bring up another discount.
static func featured(date: String, is_owned: Callable) -> String:
	var pool: Array = PRICES.keys().filter(func(id: String) -> bool: return not is_owned.call(id))
	return String(pool[absi(date.hash()) % pool.size()]) if not pool.is_empty() else ""


# --- Match rewards ---------------------------------------------------------------

const COINS_MATCH: int = 20
const COINS_PER_KO: int = 15
const COINS_WIN: int = 40
const COINS_TOP_HALF: int = 15
const COINS_FIRST_WIN: int = 100
## Coins from match results (not challenges or Drops) stop at this many a day.
const DAILY_MATCH_COIN_CAP: int = 600

const XP_MATCH: int = 100
const XP_PER_KO: int = 25
const XP_WIN: int = 60
const MAX_LEVEL: int = 30

# --- Challenges ------------------------------------------------------------------

## kind "sum": add the match value up. kind "max": reach it in one match.
## Stats come from the match summary (see PlayerProgress.summary_keys()).
const DAILY_POOL: Array[Dictionary] = [
	{"id": "d_win", "text": "Win a match", "stat": "wins", "kind": "sum", "target": 1},
	{"id": "d_kos", "text": "Get 3 KOs", "stat": "kos", "kind": "sum", "target": 3},
	{"id": "d_dmg", "text": "Deal 300 damage", "stat": "damage", "kind": "sum", "target": 300},
	{"id": "d_play", "text": "Play 3 matches", "stat": "matches", "kind": "sum", "target": 3},
	{"id": "d_bank", "text": "Bank a shot off a wall into a rival", "stat": "bank_hits", "kind": "sum", "target": 1},
	{"id": "d_top", "text": "Finish in the top half twice", "stat": "top_half", "kind": "sum", "target": 2},
	{"id": "d_big", "text": "Land a hit of 25+ damage", "stat": "best_hit", "kind": "max", "target": 25},
	{"id": "d_paint", "text": "Paint 30% of the floor in one match", "stat": "paint_pct", "kind": "max", "target": 30},
	{"id": "d_big8", "text": "Play a match against 5+ opponents", "stat": "field", "kind": "max", "target": 6},
]
const DAILY_COUNT: int = 3
const DAILY_COINS: int = 50
const DAILY_XP: int = 150
const FREE_REROLLS_PER_DAY: int = 1

const WEEKLY: Array[Dictionary] = [
	{"id": "w_win", "text": "Win 5 matches", "stat": "wins", "kind": "sum", "target": 5},
	{"id": "w_kos", "text": "Get 20 KOs", "stat": "kos", "kind": "sum", "target": 20},
	{"id": "w_bank", "text": "KO a rival with a bank shot", "stat": "bank_kos", "kind": "sum", "target": 1},
	{"id": "w_top", "text": "Finish in the top half 10 times", "stat": "top_half", "kind": "sum", "target": 10},
	{"id": "w_dmg", "text": "Deal 2,000 damage", "stat": "damage", "kind": "sum", "target": 2000},
]
const WEEKLY_COINS: int = 100
const WEEKLY_XP: int = 200
## Extra for finishing all five weekly challenges (5 x 100 + 100 = 600).
const WEEKLY_SET_BONUS: int = 100

# --- Ricochet Drops --------------------------------------------------------------

## The 1st, 3rd and 6th win of each day give a free Drop. Never sold.
const DROP_WINS: Array[int] = [1, 3, 6]
## Weighted table; weights add up to 100, so weight = percent chance.
## The odds are shown on the Drop before it is opened.
const DROP_TABLE: Array[Dictionary] = [
	{"w": 45, "kind": "coins", "amount": 60, "label": "60 Coins"},
	{"w": 25, "kind": "coins", "amount": 120, "label": "120 Coins"},
	{"w": 15, "kind": "xp", "amount": 150, "label": "150 XP"},
	{"w": 8, "kind": "coins", "amount": 300, "label": "300 Coins"},
	{"w": 5, "kind": "gems", "amount": 5, "label": "5 Gems"},
	{"w": 2, "kind": "item", "item": "title_lucky", "fallback_coins": 500, "label": "LUCKY title (or 500 Coins)"},
]

# --- Mastery ---------------------------------------------------------------------

const MASTERY_MATCH: int = 10
const MASTERY_WIN: int = 10
const MASTERY_PER_KO: int = 5
## Points needed for mastery levels 1..10.
const MASTERY_LEVELS: Array[int] = [30, 80, 150, 250, 400, 600, 850, 1150, 1500, 2000]
const MASTERY_LEVEL_COINS: int = 100

# --- Achievements ----------------------------------------------------------------

## "stat" is a lifetime counter in PlayerProgress (or a computed one).
## Each tier pays Coins; some silver and gold tiers also give an item you can't buy.
## Win streaks, full-health wins and 8-player wins only count in fair battles
## (PlayerProgress.is_fair).
const ACHIEVEMENTS: Array[Dictionary] = [
	{"id": "a_kos", "name": "Knockout Artist", "group": "COMBAT", "stat": "kos", "tiers": [50, 500, 5000], "silver": "title_bruiser", "gold": "title_wrecking_ball"},
	{"id": "a_dmg", "name": "Heavy Hitter", "group": "COMBAT", "stat": "damage", "tiers": [10000, 100000, 1000000], "silver": "title_bumper_car", "gold": "border_crimson"},
	{"id": "a_best", "name": "Big One", "group": "COMBAT", "stat": "best_hit", "tiers": [30, 45, 60], "silver": "title_haymaker"},
	{"id": "a_bank", "name": "Bank Shot", "group": "TRICK SHOTS", "stat": "bank_kos", "tiers": [10, 100, 1000], "silver": "title_bank_shot", "gold": "title_ricochet_king"},
	{"id": "a_bankhit", "name": "Off The Wall", "group": "TRICK SHOTS", "stat": "bank_hits", "tiers": [25, 250, 2500], "silver": "title_wall_banger", "gold": "border_wall"},
	{"id": "a_double", "name": "Two For One", "group": "TRICK SHOTS", "stat": "multi_ko", "tiers": [1, 10, 50], "silver": "title_double_trouble"},
	{"id": "a_wins", "name": "Survivor", "group": "SURVIVAL", "stat": "wins", "tiers": [10, 100, 1000], "silver": "title_survivor", "gold": "border_last_one"},
	{"id": "a_flawless", "name": "Untouchable", "group": "SURVIVAL", "stat": "full_health_wins", "tiers": [1, 10, 50], "silver": "title_untouchable"},
	{"id": "a_eight", "name": "Crowd Pleaser", "group": "SURVIVAL", "stat": "eight_wins", "tiers": [1, 10, 50], "silver": "title_crowd_crusher"},
	{"id": "a_streak", "name": "On A Roll", "group": "SURVIVAL", "stat": "best_streak", "tiers": [3, 5, 10], "silver": "title_on_fire", "gold": "title_unstoppable"},
	{"id": "a_paint", "name": "Painter", "group": "PAINT", "stat": "paint_total", "tiers": [500, 5000, 50000], "gold": "title_painter"},
	{"id": "a_capture", "name": "Land Grab", "group": "PAINT", "stat": "capture_wins", "tiers": [1, 10, 100], "gold": "title_floor_hog"},
	{"id": "a_owned", "name": "Collector", "group": "COLLECTOR", "stat": "owned", "tiers": [10, 14, 18], "gold": "border_collector"},
	{"id": "a_mastery", "name": "Specialist", "group": "COLLECTOR", "stat": "mastery5", "tiers": [1, 3, 5], "gold": "title_all_rounder"},
]
const ACHIEVEMENT_COINS: Array[int] = [100, 250, 500]
## The key of the item each tier gives, for tiers that give one.
const TIER_ITEMS: Array[String] = ["bronze", "silver", "gold"]
const TIER_NAMES: Array[String] = ["BRONZE", "SILVER", "GOLD"]
const TIER_COLORS: Array[Color] = [Color("d08a4e"), Color("c9d3e0"), Color("ffc23d")]

# --- Cosmetics (titles and avatar borders) ----------------------------------------

## price 0 = earned only: "source" or "how" says with what. "default" items are
## owned from the start. "fair": only fair battles count towards it.
## Never remove a title or border: players keep what they have.
const ITEMS: Array[Dictionary] = [
	{"id": "title_rookie", "type": "title", "name": "ROOKIE", "rarity": "COMMON", "default": true},
	# For sale: only titles about money, priced so that wearing one shows it off
	{"id": "title_pocket_change", "type": "title", "name": "POCKET CHANGE", "rarity": "COMMON", "price": 1000},
	{"id": "title_gold_collector", "type": "title", "name": "GOLD COLLECTOR", "rarity": "RARE", "price": 5000},
	{"id": "title_high_roller", "type": "title", "name": "HIGH ROLLER", "rarity": "EPIC", "price": 15000},
	{"id": "title_tycoon", "type": "title", "name": "TYCOON", "rarity": "LEGENDARY", "price": 40000},
	# Earned with an achievement tier (ACHIEVEMENTS says which); %s is its target
	{"id": "title_wall_banger", "type": "title", "name": "WALL BANGER", "rarity": "RARE", "how": "Bounce off a wall into a rival %s times"},
	{"id": "title_bruiser", "type": "title", "name": "BRUISER", "rarity": "RARE", "how": "Get %s KOs"},
	{"id": "title_survivor", "type": "title", "name": "SURVIVOR", "rarity": "RARE", "how": "Win %s battles"},
	{"id": "title_on_fire", "type": "title", "name": "ON FIRE", "rarity": "RARE", "how": "Win %s battles in a row", "fair": true},
	{"id": "title_all_rounder", "type": "title", "name": "ALL-ROUNDER", "rarity": "RARE", "how": "Reach mastery 5 with %s heroes"},
	{"id": "title_bumper_car", "type": "title", "name": "BUMPER CAR", "rarity": "EPIC", "how": "Deal %s damage"},
	{"id": "title_bank_shot", "type": "title", "name": "BANK SHOT ARTIST", "rarity": "EPIC", "how": "Get %s KOs with bank shots"},
	{"id": "title_double_trouble", "type": "title", "name": "DOUBLE TROUBLE", "rarity": "EPIC", "how": "KO two rivals in one launch, %s times"},
	{"id": "title_haymaker", "type": "title", "name": "HAYMAKER", "rarity": "EPIC", "how": "Land one hit of %s damage"},
	{"id": "title_crowd_crusher", "type": "title", "name": "CROWD CRUSHER", "rarity": "EPIC", "how": "Win %s battles of 8 players", "fair": true},
	{"id": "title_floor_hog", "type": "title", "name": "FLOOR HOG", "rarity": "EPIC", "how": "Win %s Paint Capture battles"},
	{"id": "title_painter", "type": "title", "name": "PAINTER", "rarity": "EPIC", "how": "Paint %s%% of floor in all"},
	{"id": "title_wrecking_ball", "type": "title", "name": "WRECKING BALL", "rarity": "LEGENDARY", "how": "Get %s KOs"},
	{"id": "title_ricochet_king", "type": "title", "name": "RICOCHET KING", "rarity": "LEGENDARY", "how": "Get %s KOs with bank shots"},
	{"id": "title_untouchable", "type": "title", "name": "UNTOUCHABLE", "rarity": "LEGENDARY", "how": "Win %s battles on full health", "fair": true},
	{"id": "title_unstoppable", "type": "title", "name": "UNSTOPPABLE", "rarity": "LEGENDARY", "how": "Win %s battles in a row", "fair": true},
	# Earned with a feat of their own: a PlayerProgress stat and its target
	{"id": "title_death_defier", "type": "title", "name": "DEATH DEFIER", "rarity": "EPIC", "how": "Win %s battles with 5%% health or less", "stat": "clutch_wins", "target": 25, "fair": true},
	{"id": "title_coin_dragon", "type": "title", "name": "COIN DRAGON", "rarity": "EPIC", "how": "Hold %s Coins at once", "stat": "coins", "target": 25000},
	{"id": "title_hat_trick", "type": "title", "name": "HAT-TRICK HERO", "rarity": "LEGENDARY", "how": "KO three rivals in one launch", "stat": "triple_ko", "target": 1, "fair": true},
	{"id": "title_battle_boss", "type": "title", "name": "BATTLE BOSS", "rarity": "LEGENDARY", "how": "Win an 8-player battle with 5 KOs", "stat": "boss_wins", "target": 1, "fair": true},
	{"id": "title_full_house", "type": "title", "name": "FULL HOUSE", "rarity": "LEGENDARY", "how": "Own all %s heroes", "stat": "owned", "target": 36},
	{"id": "title_lucky", "type": "title", "name": "LUCKY", "rarity": "RARE", "source": "Rare Ricochet Drop"},
	{"id": "border_none", "type": "border", "name": "CLASSIC", "default": true, "color": Color("263142")},
	{"id": "border_steel", "type": "border", "name": "STEEL", "price": 1000, "color": Color("9fb2c8")},
	{"id": "border_ice", "type": "border", "name": "ICE", "rarity": "RARE", "price": 2000, "color": Color("80e8ff")},
	{"id": "border_lava", "type": "border", "name": "LAVA", "rarity": "RARE", "price": 2000, "color": Color("ff6a2a")},
	{"id": "border_neon", "type": "border", "name": "NEON", "rarity": "RARE", "price": 2500, "color": Color("e040fb")},
	{"id": "border_gold", "type": "border", "name": "GOLD", "rarity": "EPIC", "price": 4000, "color": Color("ffc23d")},
	{"id": "border_crimson", "type": "border", "name": "CRIMSON", "rarity": "LEGENDARY", "source": "Heavy Hitter gold", "color": Color("ff1744")},
	{"id": "border_wall", "type": "border", "name": "RICOCHET", "rarity": "LEGENDARY", "source": "Off The Wall gold", "color": Color("3fd0ff")},
	{"id": "border_last_one", "type": "border", "name": "LAST ONE STANDING", "rarity": "LEGENDARY", "source": "Survivor gold", "color": Color("54e38e")},
	{"id": "border_collector", "type": "border", "name": "COLLECTOR", "rarity": "LEGENDARY", "source": "Collector gold", "color": Color("ffffff")},
]


static func price(id: String) -> int:
	return int(PRICES.get(id, 0))


static func gem_price(id: String) -> int:
	return price(id) / COINS_PER_GEM


## A price with the hero of the day's discount taken off.
static func discounted(cost: int) -> int:
	return cost * (100 - HERO_OF_DAY_DISCOUNT) / 100


## One of RARITIES.
static func rarity(id: String) -> String:
	if price(id) > 0:
		return RARITY_BY_PRICE.get(price(id), "RARE")
	return ROAD_RARITY.get(id, "COMMON")


## The level that unlocks a level-road character, 0 if it isn't one.
static func road_level(id: String) -> int:
	for level: int in ROAD.keys():
		if ROAD[level] == id:
			return level
	return 0


## XP needed to go from `level` to the next one.
static func xp_for_level(level: int) -> int:
	return 250 + 50 * level


## Coins for reaching `level` when it doesn't unlock a character.
static func level_coins(level: int) -> int:
	return 100 + 25 * level


static func item(id: String) -> Dictionary:
	for entry: Dictionary in ITEMS:
		if entry["id"] == id:
			return entry
	return {}


## One of RARITIES, for a title or border.
static func item_rarity(id: String) -> String:
	if id.begins_with("m8_") or SeasonCatalog.is_season_item(id):
		return "EPIC"
	return item(id).get("rarity", "COMMON")


## What earns an item: {"stat", "target"}, {} if no single number does.
static func goal_of(id: String) -> Dictionary:
	var entry: Dictionary = item(id)
	if entry.has("stat"):
		return {"stat": entry["stat"], "target": int(entry["target"])}
	for a: Dictionary in ACHIEVEMENTS:
		for t: int in TIER_ITEMS.size():
			if a.get(TIER_ITEMS[t], "") == id:
				return {"stat": a["stat"], "target": int(a["tiers"][t])}
	return {}


static func items_of(type: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Dictionary in ITEMS:
		if entry["type"] == type:
			out.append(entry)
	return out


static func achievement(id: String) -> Dictionary:
	for entry: Dictionary in ACHIEVEMENTS:
		if entry["id"] == id:
			return entry
	return {}


static func challenge(id: String) -> Dictionary:
	for entry: Dictionary in DAILY_POOL + WEEKLY:
		if entry["id"] == id:
			return entry
	return {}


static func mastery_level(points: int) -> int:
	var level: int = 0
	for need: int in MASTERY_LEVELS:
		if points >= need:
			level += 1
	return level


## Mastery titles and borders are made per character (see PlayerProgress).
static func mastery_title(id: String, level: int) -> String:
	if level >= 10:
		return "%s MASTER" % CharacterRoster.display_name(id)
	if level >= 5:
		return "%s VETERAN" % CharacterRoster.display_name(id)
	return ""
