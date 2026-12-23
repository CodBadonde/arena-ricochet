class_name LoginGifts
extends RefCounted
## The 14 days of login gifts (D-081): one a day, in order, once per player.
## Day 7 is a Rare hero of the player's choice and day 14 a Rare skin (D-084).
## The Coins and Gems of the other days stay well under the price of that skin,
## so they help towards the shop without replacing it.
##
## A missed day costs nothing: the next gift waits. To make a missed day start
## over instead, PlayerProgress.gift_ready is the one place that decides.

const GIFTS: Array[Dictionary] = [
	{"kind": "coins", "amount": 200},
	{"kind": "drop", "amount": 1},
	{"kind": "gems", "amount": 20},
	{"kind": "coins", "amount": 200},
	{"kind": "drop", "amount": 1},
	{"kind": "coins", "amount": 250},
	{"kind": "pick"},
	{"kind": "coins", "amount": 250},
	{"kind": "drop", "amount": 1},
	{"kind": "coins", "amount": 300},
	{"kind": "gems", "amount": 30},
	{"kind": "drop", "amount": 2},
	{"kind": "coins", "amount": 500},
	{"kind": "skin"},
]
const DAYS: int = 14
const HERO_DAY: int = 7
## What day 7 offers: every hero sold for Coins at this rarity.
const HERO_RARITIES: Array[String] = ["RARE"]
const SKIN_RARITY: String = "RARE"
## For a player who already owns every skin the last day could give.
const SKIN_FALLBACK_COINS: int = 2500
## For a player who already owns every hero day 7 could give, the same as for
## the season's free pick.
const HERO_FALLBACK_COINS: int = SeasonCatalog.PICK_FALLBACK_COINS


## The gift for `day` (1 to 14) as a RewardReveal reward, except "pick": the
## player chooses from `hero_options` first. The skin is the first
## one of its rarity that `p` doesn't have yet, for a hero they own.
static func gift(day: int, p: PlayerProgress) -> Dictionary:
	var out: Dictionary = GIFTS[day - 1].duplicate()
	if out["kind"] == "pick" and hero_options(p).is_empty():
		return {"kind": "coins", "amount": HERO_FALLBACK_COINS}
	if out["kind"] != "skin":
		return out
	for id: String in SkinCatalog.available():
		if SkinCatalog.rarity(id) == SKIN_RARITY and not p.has_item(id) and p.is_owned(SkinCatalog.entry(id)["hero"]):
			out["item"] = id
			return out
	return {"kind": "coins", "amount": SKIN_FALLBACK_COINS}


static func hero_options(p: PlayerProgress) -> Array[String]:
	return p.pick_options(HERO_RARITIES)


## A line about the next big gift, for the reminder.
static func next_big(p: PlayerProgress) -> String:
	if p.gifts_claimed < HERO_DAY and gift(HERO_DAY, p)["kind"] == "pick":
		return "You pick a free Rare hero on day %d." % HERO_DAY
	return ("A free skin is waiting on day %d." if gift(DAYS, p)["kind"] == "skin" else "The biggest gift is on day %d.") % DAYS
