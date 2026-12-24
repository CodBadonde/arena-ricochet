class_name Ledger
extends RefCounted
## The list of what the player did since the server last answered (D-091). The
## phone does everything at once and writes it down here; the server goes through
## the list with the same rules (`apply`) on its own copy, and its result counts.
## So a changed app can ask for anything, but only gets what the rules give.
##
## Used only when there is a server. Without one nothing is written down.
## Pure logic and one file; Account sends it, RewardRules checks it on the server.

const PATH: String = "user://ledger.cfg"
## Months of play without a connection. Beyond it nothing more is written down.
const MAX_ENTRIES: int = 2000

# Kinds of entries, with their arguments
const MATCH: String = "match"        # [packed summary] a battle played on this phone
const LEAVE: String = "leave"        # [packed summary] left before it was over
const ONLINE: String = "online"      # [receipt, packed summary] a battle on our server; the server uses its own summary
const ONLINE_LEAVE: String = "online_leave"  # [receipt, packed summary]
const TUMBLE: String = "tumble"      # [score, won]
const TIER: String = "tier"          # [tier]
const ACHIEVEMENT: String = "achievement"  # [id]
const GIFT: String = "gift"          # [hero]
const PICK: String = "pick"          # [hero]
const UNLOCK: String = "unlock"      # [hero]
const BUY: String = "buy"            # [item]
const SKIN: String = "skin"          # [skin, with_gems]
const REROLL: String = "reroll"      # [index]
const DROP: String = "drop"          # []
const EVENT: String = "event"        # [step] a Crown Rush reward
const DEBUG: String = "debug"        # [what, amount] test tools; a real server refuses them

## A match summary as a short list, in this order. The example says the type.
const SUMMARY: Dictionary = {
	"character": "", "field": 0, "placement": 0, "wins": 0, "kos": 0, "damage": 0, "best_hit": 0, "bank_hits": 0, "bank_kos": 0,
	"multi_ko": 0, "triple_ko": 0, "health_ratio": 0.0, "paint_pct": 0, "difficulty": 0,
	"took_part": false, "capture": false, "ranked": false, "private": false, "real_share": 0.0,
	"event": false, "crown": 0,
}

## Everything as the server last had it (SaveData.make), and its signature under
## it: proof for the server that these numbers were its own.
var base: Dictionary = {}
var seal: String = ""
## Not confirmed yet, oldest first: [number, date, kind, arguments].
var entries: Array = []
var last: int = 0
## Seconds the server's clock is ahead of this phone's.
var clock_ahead: int = 0
## Too much happened to write down.
var full: bool = false


static func load_or_new() -> Ledger:
	var out := Ledger.new()
	var saved: Dictionary = SafeFile.load_newest(PATH)
	if saved.is_empty():
		return out
	out.base = saved["base"]
	out.seal = saved["seal"]
	out.entries = saved["entries"]
	out.last = saved["last"]
	out.clock_ahead = saved["clock_ahead"]
	out.full = saved["full"]
	return out


func save() -> void:
	SafeFile.save(PATH, {"base": base, "seal": seal, "entries": entries, "last": last, "clock_ahead": clock_ahead, "full": full})


## Starts again from `save`: nothing is waiting to be confirmed.
func start_from(from: Dictionary, p_seal: String) -> void:
	base = from
	seal = p_seal
	entries = []
	full = false
	save()


func write(kind: String, args: Array, date: String) -> void:
	if entries.size() >= MAX_ENTRIES:
		full = true
	else:
		last += 1
		entries.append([last, date, kind, args])
	save()


## The server went through everything up to entry `number`, and has `state` now.
func confirm(number: int, state: Dictionary, p_seal: String) -> void:
	entries = entries.filter(func(e: Array) -> bool: return int(e[0]) > number)
	full = full and not entries.is_empty()
	base = state
	seal = p_seal
	save()


## What the phone should show: the server's numbers plus what it hasn't seen yet.
func replay(p: PlayerProgress, stats: Dictionary) -> void:
	for e: Array in entries:
		apply(p, stats, e[2], e[3], e[1])


# --- Rules shared by phone and server ---------------------------------------------------

## Does one entry. `args` must be well-formed (RewardRules.well_formed). Online
## entries need their summary put in by the caller. False if nothing came of it.
static func apply(p: PlayerProgress, stats: Dictionary, kind: String, args: Array, date: String) -> bool:
	date = date if date > p.day else p.day  # a date never goes back
	p.refresh(date)
	var ok: bool = true
	match kind:
		MATCH, ONLINE:
			var s: Dictionary = unpack(args[-1])
			p.record_match(s, date)
			PlayerProgress.add_to_record(stats, s)
		LEAVE, ONLINE_LEAVE:
			p.record_leave(unpack(args[-1]), date)
			p.take_rank_rewards()
		TUMBLE:
			p.record_tumble(args[0], date, args[1])
		TIER:
			ok = not p.claim_tier(args[0]).is_empty()
		ACHIEVEMENT:
			ok = not p.claim_achievement(args[0]).is_empty()
		GIFT:
			ok = not p.claim_gift(args[0]).is_empty()
		PICK:
			ok = p.pick_fighter(args[0])
		UNLOCK:
			ok = p.unlock(args[0])
		BUY:
			ok = p.buy(args[0])
		SKIN:
			ok = p.buy_skin(args[0], args[1])
		REROLL:
			ok = p.reroll(args[0], p.reroll_rng(args[0]))
		DROP:
			ok = not p.open_drop(p.drop_rng()).is_empty()
		EVENT:
			ok = not p.claim_event(args[0]).is_empty()
		DEBUG:
			ok = debug(p, args[0], args[1])
		_:
			ok = false
	p.check_titles()
	return ok


## The test tools in Settings.
static func debug(p: PlayerProgress, what: String, amount: int) -> bool:
	match what:
		"coins":
			p.coins += amount
		"trophies":
			p.trophies += amount
			p.season_best = maxi(p.season_best, p.trophies)
			p.take_rank_rewards()
		"xp":
			p.add_xp(amount)
		"drop":
			p.drops_pending += amount
		"gift":
			if not p.gifts_left():
				p.gifts_claimed = 0
			p.gift_day = ""
		"event":  # opens or closes it, or adds seconds with the crown
			if amount > 0:
				p.crown_seconds += amount
			else:
				p.event_test = not p.event_test
		"reset":
			var today: String = p.day
			var fresh: PlayerProgress = PlayerProgress.create()
			fresh.luck = p.luck
			fresh.drops_opened = p.drops_opened
			p.copy_from(fresh)
			p.refresh(today)
		_:
			return false
	return true


static func pack(s: Dictionary) -> Array:
	var out: Array = []
	for key: String in SUMMARY:
		out.append(type_convert(s.get(key, SUMMARY[key]), typeof(SUMMARY[key])))
	return out


## Fills in what follows from the rest: matches and top_half.
static func unpack(packed: Array) -> Dictionary:
	var s: Dictionary = {"matches": 1}
	var i: int = 0
	for key: String in SUMMARY:
		s[key] = packed[i]
		i += 1
	s["top_half"] = 1 if s["placement"] > 0 and s["placement"] <= ceili(s["field"] / 2.0) else 0
	return s
