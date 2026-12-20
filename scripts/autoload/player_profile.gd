extends Node
## Autoload "PlayerProfile": owns the player's PlayerProgress (Coins, unlocks,
## challenges, Drops, achievements), saves it to user://progress.cfg and gives
## it today's local date. Phase A of docs/ECONOMY.md: everything is on this
## device and there is no real money.

signal changed

const SAVE_PATH: String = "user://progress.cfg"

var data: PlayerProgress
## The report from the last finished match, for the results screen.
var last_report: Dictionary = {}

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_load()
	data.refresh(today())
	if not data.can_play(GameSettings.player_character):
		GameSettings.player_character = EconomyCatalog.STARTERS[0]


## Local date as "YYYY-MM-DD": daily challenges and Drops reset at local midnight.
func today() -> String:
	return Time.get_date_string_from_system()


## Call before showing anything date-based (the app may stay open past midnight).
func refresh() -> void:
	var before: String = data.day
	data.refresh(today())
	if data.day != before:
		_save()


func record_match(summary: Dictionary) -> Dictionary:
	last_report = data.record_match(summary, today())
	_save()
	return last_report


func unlock(id: String) -> bool:
	return _saved(data.unlock(id))


func buy(item_id: String) -> bool:
	return _saved(data.buy(item_id))


func equip(item_id: String) -> bool:
	return _saved(data.equip(item_id))


func reroll(index: int) -> bool:
	return _saved(data.reroll(index, _rng))


func open_drop() -> Dictionary:
	var reward: Dictionary = data.open_drop(_rng)
	_saved(not reward.is_empty())
	return reward


## Test builds only (Settings > Test tools).
func debug_add_coins(amount: int) -> void:
	data.coins += amount
	_saved(true)


func debug_reset() -> void:
	data = PlayerProgress.create()
	data.refresh(today())
	last_report = {}
	if not data.can_play(GameSettings.player_character):
		GameSettings.player_character = EconomyCatalog.STARTERS[0]
	_saved(true)


func _saved(ok: bool) -> bool:
	if ok:
		_save()
	return ok


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "data", data.to_dict())
	cfg.save(SAVE_PATH)
	changed.emit()


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		data = PlayerProgress.from_dict(cfg.get_value("progress", "data", {}))
		return
	data = PlayerProgress.create()
	# Testers from before the economy keep every character they've played.
	for id: String in CharacterRoster.ids():
		if PlayerStats.for_character(id)["matches"] > 0:
			data.owned[id] = true
	_save()
