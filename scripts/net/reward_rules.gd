class_name RewardRules
extends RefCounted
## What the server believes of a phone's Ledger (D-091). Prices, odds and amounts
## come from PlayerProgress; this decides the rest: dates, and battles played on
## the phone, which the server didn't see. Those can't be proven, so they are held
## to what is possible, never move Trophies, and only so many count a day.

## Battles played on the phone that count each day. Six hours of play or more.
const PHONE_BATTLES_A_DAY: int = 300
## How far back play without a connection still counts on its own dates.
const BACKLOG_DAYS: int = 14
## The same for a phone the server has never heard from.
const NEW_PHONE_DAYS: int = 3
## Entries the server takes in one request.
const MAX_BATCH: int = 100
## The most one battle can plausibly show.
const MAX_DAMAGE: int = 2500
const MAX_HIT: int = 100
const MAX_BANK_HITS: int = 200
const MAX_TUMBLE_SCORE: int = 1000000
## The time zones reach from 12 hours behind the server's clock (UTC) to 14 ahead.
const ZONE_BEHIND: int = 12 * 3600
const ZONE_AHEAD: int = 14 * 3600

## Argument types of every kind of entry.
const SHAPES: Dictionary = {
	Ledger.MATCH: [TYPE_ARRAY], Ledger.LEAVE: [TYPE_ARRAY],
	Ledger.ONLINE: [TYPE_STRING, TYPE_ARRAY], Ledger.ONLINE_LEAVE: [TYPE_STRING, TYPE_ARRAY],
	Ledger.TUMBLE: [TYPE_INT, TYPE_BOOL], Ledger.TIER: [TYPE_INT], Ledger.ACHIEVEMENT: [TYPE_STRING],
	Ledger.GIFT: [TYPE_STRING], Ledger.PICK: [TYPE_STRING], Ledger.UNLOCK: [TYPE_STRING], Ledger.BUY: [TYPE_STRING],
	Ledger.SKIN: [TYPE_STRING, TYPE_BOOL], Ledger.REROLL: [TYPE_INT], Ledger.DROP: [], Ledger.EVENT: [TYPE_INT], Ledger.DEBUG: [TYPE_STRING, TYPE_INT],
}


## Whether a phone's list can be read at all: [[number, date, kind, args], ...] with rising numbers.
static func is_list(value: Variant) -> bool:
	if not value is Array or value.size() > MAX_BATCH:
		return false
	var before: int = 0
	for e: Variant in value:
		if not e is Array or e.size() != 4 or typeof(e[0]) != TYPE_INT or typeof(e[1]) != TYPE_STRING \
				or typeof(e[2]) != TYPE_STRING or typeof(e[3]) != TYPE_ARRAY or e[0] <= before:
			return false
		before = e[0]
	return true


static func well_formed(kind: String, args: Array) -> bool:
	if not SHAPES.has(kind) or SHAPES[kind].size() != args.size():
		return false
	for i: int in args.size():
		if typeof(args[i]) != SHAPES[kind][i]:
			return false
	return not args.back() is Array or _is_summary(args.back()) if not args.is_empty() else true


static func _is_summary(packed: Array) -> bool:
	var types: Array = Ledger.SUMMARY.values()
	if packed.size() != types.size():
		return false
	for i: int in packed.size():
		if typeof(packed[i]) != typeof(types[i]) or (packed[i] is float and not is_finite(packed[i])):
			return false
	return true


## A phone's date held to what it can be somewhere on Earth now, and not before
## `days` ago. (Ledger.apply never lets it go back either.) So each real day pays once.
static func clamp_date(date: String, now: int, days: int) -> String:
	var latest: String = Time.get_date_string_from_unix_time(now + ZONE_AHEAD)
	var earliest: String = Time.get_date_string_from_unix_time(now - ZONE_BEHIND - days * 86400)
	if not _is_date(date) or date < earliest:
		return earliest
	return date if date < latest else latest


static func _is_date(text: String) -> bool:
	if text.length() != 10 or text[4] != "-" or text[7] != "-":
		return false
	var parts: PackedStringArray = text.split("-")
	if parts.size() != 3 or not (parts[0].is_valid_int() and parts[1].is_valid_int() and parts[2].is_valid_int()) \
			or int(parts[0]) < 2000 or int(parts[1]) not in range(1, 13) or int(parts[2]) not in range(1, 32):
		return false
	return Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_datetime_string(text + "T00:00:00"))) == text


## A battle played on the phone, held to what is possible. Never for Trophies.
static func phone_battle(packed: Array) -> Array:
	var s: Dictionary = Ledger.unpack(packed)
	s["field"] = clampi(s["field"], 2, NetProtocol.MAX_PLAYERS)
	s["placement"] = clampi(s["placement"], 1, s["field"])
	s["wins"] = clampi(s["wins"], 0, 1 if s["placement"] == 1 else 0)
	s["kos"] = clampi(s["kos"], 0, s["field"] - 1)
	s["damage"] = clampi(s["damage"], 0, MAX_DAMAGE)
	s["best_hit"] = clampi(s["best_hit"], 0, mini(MAX_HIT, s["damage"]))
	s["bank_hits"] = clampi(s["bank_hits"], 0, MAX_BANK_HITS)
	s["bank_kos"] = clampi(s["bank_kos"], 0, s["kos"])
	s["multi_ko"] = clampi(s["multi_ko"], 0, 1 if s["kos"] >= 2 else 0)
	s["triple_ko"] = clampi(s["triple_ko"], 0, 1 if s["kos"] >= 3 else 0)
	s["health_ratio"] = clampf(s["health_ratio"], 0.0, 1.0)
	s["paint_pct"] = clampi(s["paint_pct"], 0, 100) if s["capture"] else 0
	s["difficulty"] = clampi(s["difficulty"], 0, 2)
	s["event"] = s["event"] and s["field"] == EventCatalog.SEATS and not s["capture"]
	s["crown"] = clampi(s["crown"], 0, EventCatalog.MAX_SECONDS) if s["event"] else 0
	s["ranked"] = false
	s["real_share"] = 0.0
	return Ledger.pack(s)


## What the player may choose freely, taken over from a phone as far as they own
## it. `sent` has been through SaveData.clean.
static func take_choices(p: PlayerProgress, sent: Dictionary) -> void:
	for type: String in ["title", "border"]:
		var id: String = sent.get(type, "")
		if p.has_item(id) and PlayerLook.is_known(id, type):
			p.set(type, id)
	p.set_avatar(sent.get("avatar", ""))
	p.avatar = p.avatar_id()
	if str(sent.get("player_name", "")) != "" and NameFilter.is_ok(NetProtocol.clean_name(sent["player_name"])):
		p.player_name = NetProtocol.clean_name(sent["player_name"])
	if sent.get("blocked") is Dictionary:
		p.blocked = {}
		for tag: Variant in sent["blocked"]:
			if p.blocked.size() < PlayerProgress.MAX_BLOCKED and tag is String:
				p.block(tag, str(sent["blocked"][tag]))
	p.skins = {}
	for hero: String in sent.get("skins", {}):
		p.wear_skin(hero, sent["skins"][hero])
	p.tour = clampi(sent.get("tour", 0), p.tour, TourSteps.CHAPTERS.size())
	p.new_looks = {}
	for id: Variant in sent.get("new_looks", {}):
		if id is String and p.has_item(id):
			p.new_looks[id] = true


# --- On the game server -------------------------------------------------------------------

## Heroes an account can bring to an online match (HeroDraft.mask): its own and
## the free ones, of last or next week too where that week is on somewhere now.
static func heroes_of(p: PlayerProgress, now: int) -> int:
	var ids: Array[String] = CharacterRoster.ids().filter(p.is_owned)
	for shift: int in [-ZONE_BEHIND, ZONE_AHEAD]:
		ids.append_array(PlayerProgress.trial_ids(PlayerProgress.week_of(Time.get_date_string_from_unix_time(now + shift))))
	return HeroDraft.mask(ids)


## A look with only what the account owns.
static func look_of(p: PlayerProgress, sent: Dictionary) -> Dictionary:
	var own: PlayerProgress = p if p != null else PlayerProgress.create()
	return {
		"avatar": sent["avatar"] if own.is_owned(sent["avatar"]) else EconomyCatalog.STARTERS[0],
		"border": sent["border"] if own.has_item(sent["border"]) else PlayerLook.NO_BORDER,
		"title": sent["title"] if own.has_item(sent["title"]) else "",
		"skin": sent["skin"] if own.has_item(sent["skin"]) else "",
	}
