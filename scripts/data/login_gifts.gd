class_name LoginGifts
extends RefCounted
## The 14 days of login gifts (D-081): one a day, in order, once per player.
## All 13 smaller gifts together stay well under the price of the skin on the
## last day, so they help towards the shop without replacing it.
##
## A missed day costs nothing: the next gift waits. To make a missed day start
## over instead, PlayerProgress.gift_ready is the one place that decides.

const GIFTS: Array[Dictionary] = [
	{"kind": "coins", "amount": 200},
	{"kind": "drop", "amount": 1},
	{"kind": "gems", "amount": 10},
	{"kind": "coins", "amount": 200},
	{"kind": "drop", "amount": 1},
	{"kind": "coins", "amount": 250},
	{"kind": "gems", "amount": 20},
	{"kind": "coins", "amount": 250},
	{"kind": "drop", "amount": 1},
	{"kind": "coins", "amount": 300},
	{"kind": "gems", "amount": 20},
	{"kind": "drop", "amount": 2},
	{"kind": "coins", "amount": 500},
	{"kind": "skin"},
]
const DAYS: int = 14
const SKIN_RARITY: String = "RARE"
## For a player who already owns every skin the last day could give.
const SKIN_FALLBACK_COINS: int = 2500


## The gift for `day` (1 to 14) as a RewardReveal reward. The skin is the first
## one of its rarity that `p` doesn't have yet, for a hero they own.
static func gift(day: int, p: PlayerProgress) -> Dictionary:
	var out: Dictionary = GIFTS[day - 1].duplicate()
	if out["kind"] != "skin":
		return out
	for id: String in SkinCatalog.available():
		if SkinCatalog.rarity(id) == SKIN_RARITY and not p.has_item(id) and p.is_owned(SkinCatalog.entry(id)["hero"]):
			out["item"] = id
			return out
	return {"kind": "coins", "amount": SKIN_FALLBACK_COINS}
