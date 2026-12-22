extends Node
## Autoload "PlayerStats": the player's lifetime record on this device, overall
## and per character (shown on the main menu and the character stat card).
## Saved to user://stats.cfg. Only finished matches against bots count.
## "deaths" counts matches where the player's fighter was knocked out.

const SAVE_PATH: String = "user://stats.cfg"
const FIELDS: Array[String] = ["matches", "wins", "kos", "deaths", "damage", "best_hit"]
## A character needs this many matches before it can be "best K/D", so one
## lucky match doesn't top the board.
const KD_MIN_MATCHES: int = 3

var _per_character: Dictionary = {}  # id -> {field: value}


func _ready() -> void:
	_load()


## Every character's record, for saving online.
func all() -> Dictionary:
	return _per_character


## Swaps in the record from an online save (Account).
func replace(per_character: Dictionary) -> void:
	_per_character = per_character
	_save()


func for_character(id: String) -> Dictionary:
	var out: Dictionary = {}
	var saved: Dictionary = _per_character.get(id, {})
	for f: String in FIELDS:
		out[f] = saved.get(f, 0)
	return out


func totals() -> Dictionary:
	var out: Dictionary = {}
	for f: String in FIELDS:
		out[f] = 0
	for id: String in _per_character.keys():
		var s: Dictionary = for_character(id)
		for f: String in FIELDS:
			out[f] = maxi(out[f], s[f]) if f == "best_hit" else out[f] + s[f]
	return out


## Kills per death; with no deaths it is just the KO count.
static func kd_of(s: Dictionary) -> float:
	return float(s.get("kos", 0)) / maxf(1.0, float(s.get("deaths", 0)))


## The character played most (ties: more wins). "" if nothing played yet.
static func pick_most_played(per_character: Dictionary) -> String:
	var best: String = ""
	for id: String in per_character.keys():
		var s: Dictionary = per_character[id]
		if s.get("matches", 0) <= 0:
			continue
		if best == "" or _ranks_above(s, per_character[best], "matches", "wins"):
			best = id
	return best


## The character with the best K/D among those with KD_MIN_MATCHES matches
## (ties: more matches). "" if none qualifies.
static func pick_best_kd(per_character: Dictionary) -> String:
	var best: String = ""
	for id: String in per_character.keys():
		var s: Dictionary = per_character[id]
		if s.get("matches", 0) < KD_MIN_MATCHES:
			continue
		if best == "":
			best = id
			continue
		var kd: float = kd_of(s)
		var best_kd: float = kd_of(per_character[best])
		if kd > best_kd or (is_equal_approx(kd, best_kd) and s["matches"] > per_character[best]["matches"]):
			best = id
	return best


static func _ranks_above(a: Dictionary, b: Dictionary, key: String, tie_key: String) -> bool:
	if a.get(key, 0) != b.get(key, 0):
		return a.get(key, 0) > b.get(key, 0)
	return a.get(tie_key, 0) > b.get(tie_key, 0)


func most_played() -> String:
	return pick_most_played(_per_character)


func best_kd() -> String:
	return pick_best_kd(_per_character)


func kd(id: String) -> float:
	return kd_of(for_character(id))


## Records the player's result from a finished match.
func record_match(body: SimBody, won: bool) -> void:
	var s: Dictionary = for_character(body.character_id)
	s["matches"] += 1
	s["wins"] += 1 if won else 0
	s["kos"] += body.eliminations
	s["deaths"] += 0 if body.alive else 1
	s["damage"] += roundi(body.damage_dealt)
	s["best_hit"] = maxi(s["best_hit"], roundi(body.biggest_hit))
	_per_character[body.character_id] = s
	_save()


func _save() -> void:
	var cfg := ConfigFile.new()
	for id: String in _per_character.keys():
		for f: String in FIELDS:
			cfg.set_value(id, f, _per_character[id][f])
	cfg.save(SAVE_PATH)


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for id: String in cfg.get_sections():
		var s: Dictionary = {}
		for f: String in FIELDS:
			s[f] = int(cfg.get_value(id, f, 0))
		if not cfg.has_section_key(id, "deaths"):
			# Saved before deaths were tracked: every loss was almost always a KO.
			s["deaths"] = s["matches"] - s["wins"]
		_per_character[id] = s
