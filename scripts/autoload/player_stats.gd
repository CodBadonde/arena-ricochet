extends Node
## Autoload "PlayerStats": the player's lifetime record on this device, overall
## and per character (shown on the main menu and the character stat card).
## Saved to user://stats.cfg. Only finished matches against bots count.

const SAVE_PATH: String = "user://stats.cfg"
const FIELDS: Array[String] = ["matches", "wins", "kos", "damage", "best_hit"]

var _per_character: Dictionary = {}  # id -> {field: value}


func _ready() -> void:
	_load()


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


## Records the player's result from a finished match.
func record_match(body: SimBody, won: bool) -> void:
	var s: Dictionary = for_character(body.character_id)
	s["matches"] += 1
	s["wins"] += 1 if won else 0
	s["kos"] += body.eliminations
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
		_per_character[id] = s
