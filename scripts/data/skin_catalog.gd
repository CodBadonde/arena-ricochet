class_name SkinCatalog
extends RefCounted
## Hero skins (D-071): looks only, never stats. A skin belongs to one hero and
## swaps the hero picture, the portrait and the token with its six expressions.
## Trails, abilities and floor paint keep the hero's own colour, so a skin never
## hides who you are up against.
##
## Art: assets/skins/<id>_pose.png, <id>_portrait.png and <id>_tokens.webp, made
## by tools/art/import_skin.py (own drawings) or recolor_skins.py (new colours).
## A skin listed here stays out of the game until its art is there. <id>_win.png,
## the winner pose, is optional.
##
## Tiers use the names and colours in EconomyCatalog.RARITY_COLORS: RARE is new
## colours, EPIC a new costume, LEGENDARY the showpieces.

const SKINS: Array[Dictionary] = [
	{"id": "skin_rammer_red_alert", "hero": "rammer", "name": "RED ALERT", "rarity": "RARE"},
	{"id": "skin_robo_lime", "hero": "robo", "name": "LIME CIRCUIT", "rarity": "RARE"},
	{"id": "skin_dash_ultraviolet", "hero": "dash", "name": "ULTRAVIOLET", "rarity": "RARE"},
	{"id": "skin_spike_cold_steel", "hero": "spike", "name": "COLD STEEL", "rarity": "RARE"},
	{"id": "skin_rammer_iron_bull", "hero": "rammer", "name": "IRON BULL", "rarity": "EPIC"},
	{"id": "skin_spike_cactus", "hero": "spike", "name": "CACTUS", "rarity": "EPIC"},
	{"id": "skin_toxic_hazmat", "hero": "toxic", "name": "HAZMAT", "rarity": "EPIC"},
	{"id": "skin_robo_golden_king", "hero": "robo", "name": "GOLDEN KING", "rarity": "LEGENDARY"},
]
## Either currency buys any skin. Gems are set a little under what similar games
## charge in real money (docs/ECONOMY.md, D-073).
const COIN_PRICES: Dictionary = {"RARE": 5000, "EPIC": 12000, "LEGENDARY": 20000}
const GEM_PRICES: Dictionary = {"RARE": 500, "EPIC": 1000, "LEGENDARY": 1900}


## {} if there is no such skin.
static func entry(id: String) -> Dictionary:
	for skin: Dictionary in SKINS:
		if skin["id"] == id:
			return skin
	return {}


## Whether `id` is a skin made for `hero`.
static func fits(id: String, hero: String) -> bool:
	return String(entry(id).get("hero", "")) == hero and hero != ""


static func display_name(id: String) -> String:
	return entry(id).get("name", "")


static func rarity(id: String) -> String:
	return entry(id).get("rarity", "RARE")


static func price(id: String, with_gems: bool = false) -> int:
	return int((GEM_PRICES if with_gems else COIN_PRICES)[rarity(id)])


static func art_path(id: String, part: String) -> String:
	return "res://assets/skins/%s_%s" % [id, {"pose": "pose.png", "portrait": "portrait.png", "tokens": "tokens.webp", "win": "win.webp"}[part]]


static func has_art(id: String) -> bool:
	return ["pose", "portrait", "tokens"].all(func(part: String) -> bool: return ResourceLoader.exists(art_path(id, part)))


## The skins in the game, cheapest first; only `hero`'s when given.
static func available(hero: String = "") -> Array[String]:
	var out: Array[String] = []
	for tier: String in COIN_PRICES:
		for skin: Dictionary in SKINS:
			if skin["rarity"] == tier and hero in ["", skin["hero"]] and has_art(skin["id"]):
				out.append(skin["id"])
	return out
