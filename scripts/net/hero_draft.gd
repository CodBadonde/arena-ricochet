class_name HeroDraft
extends RefCounted
## Picking heroes before an online match (D-086): every seat takes one hero, no
## hero is taken twice, and the server decides who was first. Pure rules with no
## nodes or sockets. NetRoom runs it; the phone uses the static functions to know
## what it may offer.
##
## A seat shows the hero it is looking at until it locks one in. When the time is
## up the rest get the hero they were looking at, their usual one, or any free
## one they have. Someone whose heroes are all taken may borrow a free Common one.

## Bots leave alone what a player with fewer free heroes than this could need.
const SMALL_COLLECTION: int = 10
## Bots lock in somewhere between these times (seconds), quicker once every
## player has.
const BOT_FIRST: float = 1.5
const BOT_LAST: float = 9.0
const BOT_HURRY: float = 0.3

## In seat order: {"peer": int (0 for a bot), "name": String, "look": Dictionary,
## "bot": bool, "hero": String ("" = none yet), "usual": String, "locked": bool,
## "heroes": int (see mask), "items": what they own if the server checks skins, else null, "at": float (when a bot locks in)}.
var seats: Array[Dictionary] = []
var time_left: float = NetProtocol.PICK_TIME
## Everyone has a hero; `time_left` now counts down to the match.
var ready: bool = false
## Something other phones should hear about.
var changed: bool = true

var _clock: float = 0.0
var _rng: RandomNumberGenerator


func _init(rng: RandomNumberGenerator) -> void:
	_rng = rng


# --- What a phone may offer -------------------------------------------------------------

## Heroes as one number, a bit per hero in roster order, so it fits any message.
static func mask(ids: Array[String]) -> int:
	var out: int = 0
	var all: Array[String] = CharacterRoster.ids()
	for id: String in ids:
		if all.has(id):
			out |= 1 << all.find(id)
	return out


## The number a phone sent, always with the heroes everyone starts with.
static func clean_mask(value: Variant) -> int:
	return (int(value) if typeof(value) == TYPE_INT else 0) | mask(EconomyCatalog.STARTERS)


static func has_hero(heroes: int, id: String) -> bool:
	var i: int = CharacterRoster.ids().find(id)
	return i >= 0 and heroes & (1 << i) != 0


## What someone with `heroes` can pick while others hold `taken`: their own free
## heroes or, only if there are none, free Common ones to borrow.
static func choices(heroes: int, taken: Array[String]) -> Array[String]:
	var free: Array[String] = CharacterRoster.ids().filter(func(id: String) -> bool: return not taken.has(id))
	var own: Array[String] = free.filter(func(id: String) -> bool: return has_hero(heroes, id))
	if not own.is_empty():
		return own
	var common: Array[String] = free.filter(func(id: String) -> bool: return EconomyCatalog.rarity(id) == "COMMON")
	return common if not common.is_empty() else free


# --- Seats ------------------------------------------------------------------------------

func add_player(peer: int, player_name: String, look: Dictionary, usual: String, heroes: int, items: Variant = null) -> void:
	seats.append({"peer": peer, "name": player_name, "look": look.duplicate(), "bot": false, "hero": "",
		"usual": usual, "locked": false, "heroes": heroes, "items": items, "at": 0.0})
	if choices(heroes, []).has(usual):
		seats[-1]["hero"] = usual


func add_bot() -> void:
	seats.append({"peer": 0, "name": "BOT", "look": {}, "bot": true, "hero": "", "usual": "", "locked": false,
		"heroes": -1, "items": null, "at": _rng.randf_range(BOT_FIRST, BOT_LAST)})


func seat_of(peer: int) -> Dictionary:
	for s: Dictionary in seats:
		if not s["bot"] and int(s["peer"]) == peer:
			return s
	return {}


## Someone left: a bot takes the seat, with their hero if they had locked one in.
func give_to_bot(peer: int) -> void:
	var s: Dictionary = seat_of(peer)
	if s.is_empty():
		return
	s.merge({"peer": 0, "name": "BOT", "look": {}, "bot": true, "heroes": -1, "at": _clock + BOT_FIRST}, true)
	if not s["locked"]:
		s["hero"] = ""
	changed = true


## Heroes nobody else can have any more.
func taken() -> Array[String]:
	var out: Array[String] = []
	for s: Dictionary in seats:
		if s["locked"]:
			out.append(String(s["hero"]))
	return out


## A player looks at `hero`, or locks it in. False if they can't have it.
func pick(peer: int, hero: String, lock: bool, skin: String = "") -> bool:
	var s: Dictionary = seat_of(peer)
	if s.is_empty() or s["locked"] or ready or not choices(int(s["heroes"]), taken()).has(hero):
		return false
	var owned: bool = s["items"] == null or s["items"].get(skin, false)
	s["look"]["skin"] = skin if owned and SkinCatalog.fits(skin, hero) else ""
	s["hero"] = hero
	if lock:
		_lock(s, hero)
	changed = true
	return true


func _lock(s: Dictionary, hero: String) -> void:
	s["hero"] = hero
	s["locked"] = true
	changed = true
	for other: Dictionary in seats:
		if not other["locked"] and other["hero"] == hero:
			other["hero"] = ""


# --- Time -------------------------------------------------------------------------------

func step(dt: float) -> void:
	_clock += dt
	time_left -= dt
	if ready:
		return
	var players_done: bool = seats.all(func(s: Dictionary) -> bool: return s["bot"] or s["locked"])
	var soonest: float = _clock
	for s: Dictionary in seats:
		if not s["bot"] or s["locked"]:
			continue
		if players_done:
			soonest += BOT_HURRY
			s["at"] = minf(float(s["at"]), soonest)
		if _clock >= float(s["at"]):
			_lock(s, _bot_choice())
	if time_left <= 0.0:
		lock_everyone()
	elif seats.all(func(s: Dictionary) -> bool: return s["locked"]):
		_get_ready()


## True once the match should begin.
func is_over() -> bool:
	return ready and time_left <= 0.0


## Gives everyone still choosing a hero: players first, in seat order.
func lock_everyone() -> void:
	for s: Dictionary in seats:
		if not s["bot"] and not s["locked"]:
			var options: Array[String] = choices(int(s["heroes"]), taken())
			var hero: String = options[_rng.randi_range(0, options.size() - 1)]
			for wish: String in [s["usual"], s["hero"]]:
				if options.has(wish):
					hero = wish
			_lock(s, hero)
	for s: Dictionary in seats:
		if not s["locked"]:
			_lock(s, _bot_choice())
	_get_ready()


func _get_ready() -> void:
	ready = true
	time_left = NetProtocol.READY_TIME
	changed = true


## Any free hero, but not one a player is looking at or may have to fall back on.
func _bot_choice() -> String:
	var gone: Array[String] = taken()
	var free: Array[String] = CharacterRoster.ids().filter(func(id: String) -> bool: return not gone.has(id))
	var polite: Array[String] = free.duplicate()
	for s: Dictionary in seats:
		if s["bot"] or s["locked"]:
			continue
		polite.erase(s["hero"])
		var needs: Array[String] = choices(int(s["heroes"]), gone)
		if needs.size() < SMALL_COLLECTION:
			polite = polite.filter(func(id: String) -> bool: return not needs.has(id))
	var pool: Array[String] = polite if not polite.is_empty() else free
	return pool[_rng.randi_range(0, pool.size() - 1)]


## The seats as every phone may see them.
func info(host_peer: int) -> Array:
	var out: Array = []
	for s: Dictionary in seats:
		out.append({"peer": s["peer"], "name": s["name"], "character": s["hero"], "look": s["look"], "bot": s["bot"],
			"locked": s["locked"], "host": not s["bot"] and int(s["peer"]) == host_peer})
	return out
