extends Node
## Autoload "GameSettings": the live tuning values, the player's match setup,
## and saving both to user://settings.cfg so tweaks survive restarts.

signal tuning_changed

const PAINT_OFF: int = 0
const PAINT_ON: int = 1
const PAINT_CAPTURE: int = 2

const SAVE_PATH: String = "user://settings.cfg"
## Bump when a saved setting changes meaning (see load_settings).
const SETTINGS_VERSION: int = 2
const DEFAULT_TUNING_PATH: String = "res://resources/default_tuning.tres"

## Settings screen rows: [property, label, min, max, step, suffix/format]
const TUNING_UI: Array[Dictionary] = [
	{"section": "Launch"},
	{"key": "max_launch_speed", "label": "Launch power", "min": 1000.0, "max": 4000.0, "step": 50.0},
	{"key": "max_drag_distance", "label": "Joystick size", "min": 100.0, "max": 400.0, "step": 10.0},
	{"key": "power_curve", "label": "Power curve", "min": 0.6, "max": 2.5, "step": 0.05},
	{"section": "Movement"},
	{"key": "friction", "label": "Floor friction", "min": 0.0, "max": 800.0, "step": 10.0},
	{"key": "linear_damping", "label": "Air drag", "min": 0.0, "max": 3.0, "step": 0.05},
	{"key": "stop_speed", "label": "Stop threshold", "min": 5.0, "max": 120.0, "step": 5.0},
	{"key": "token_radius", "label": "Token size", "min": 30.0, "max": 70.0, "step": 1.0},
	{"section": "Bounces"},
	{"key": "wall_bounce", "label": "Wall bounciness", "min": 0.2, "max": 1.0, "step": 0.02},
	{"key": "token_bounce", "label": "Token bounciness", "min": 0.2, "max": 1.0, "step": 0.02},
	{"section": "Damage"},
	{"key": "max_health", "label": "Starting health", "min": 30.0, "max": 300.0, "step": 10.0},
	{"key": "damage_scale", "label": "Damage amount", "min": 0.1, "max": 2.0, "step": 0.05},
	{"key": "damage_exponent", "label": "Reward for fast hits", "min": 1.0, "max": 2.5, "step": 0.05},
	{"key": "min_damage_speed", "label": "Min damaging speed", "min": 0.0, "max": 800.0, "step": 10.0},
	{"key": "attacker_advantage", "label": "Attacker advantage", "min": 0.0, "max": 1.0, "step": 0.05},
	{"key": "wall_damage", "label": "Wall hit damage", "min": 0.0, "max": 1.0, "step": 0.05},
	{"section": "Pace"},
	{"key": "steady_power", "label": "Steady power (settle for full damage)", "bool": true},
	{"key": "steady_time", "label": "Settling time (s)", "min": 0.3, "max": 3.0, "step": 0.1},
	{"key": "knock_grip", "label": "Recovery after a knock (1 = off)", "min": 1.0, "max": 4.0, "step": 0.1},
	{"key": "idle_limit", "label": "Sitting still before losing health (s, 0 = off)", "min": 0.0, "max": 20.0, "step": 1.0},
	{"section": "Characters"},
	{"key": "character_stats", "label": "Character stats (off = all equal)", "bool": true},
	{"key": "abilities_enabled", "label": "Signature abilities", "bool": true},
	{"section": "Paint mode"},
	{"key": "paint_width", "label": "Paint trail width", "min": 0.4, "max": 2.5, "step": 0.1},
	{"key": "capture_time", "label": "Capture match length (s)", "min": 30.0, "max": 300.0, "step": 10.0},
	{"section": "Feel"},
	{"key": "hit_stop", "label": "Hit-stop", "min": 0.0, "max": 0.1, "step": 0.005},
	{"key": "screen_shake", "label": "Screen shake", "min": 0.0, "max": 2.0, "step": 0.1},
	{"key": "preview_length", "label": "Aim line length", "min": 0.1, "max": 1.0, "step": 0.05},
	{"key": "bounce_preview", "label": "Show bounce on aim line", "bool": true},
]

var tuning: SimTuning
var player_character: String = "rammer"
var opponent_count: int = 3
## "stone_ruins", "ice_temple" or "random"
var arena_id: String = "random"
## Floor traps in offline matches (D-044). Online matches always have them.
var traps_on: bool = true
## Quick match size: one of NetProtocol.QUICK_SIZES.
var quick_seats: int = 4
var show_debug: bool = false
## Floor paint (D-012): PAINT_OFF (Elimination) or PAINT_CAPTURE (timed, coverage wins, low damage;
## D-033). PAINT_ON (paint as a bonus score) still works but is no longer offered.
var paint_mode: int = PAINT_OFF
## Only read, from builds before D-061: the name is in PlayerProgress now.
var online_name: String = ""
## Online play (D-037): the last server used.
var server_address: String = "127.0.0.1"
## What BATTLE! starts on the title screen (D-052): "solo", "online" or
## "private". Empty until the player picks one; see MainMenu.play_mode().
var play_mode: String = ""

# Sound and vibration (presentation only, not part of the simulation tuning)
var music_volume: float = 0.6
var sfx_volume: float = 0.9
var vibration: bool = true
var vibration_strength: float = 1.0
## The guided tutorial match plays on first launch until it is finished or skipped (D-038).
var tutorial_done: bool = false

## Show other fighters' emotes in matches (D-040).
var show_emotes: bool = true
## Less movement (D-072): no screen shake, camera zooms, full-screen flashes or
## confetti, and screens fade instead of sliding.
var reduced_motion: bool = false
## Graphics.AUTO, HIGH or LOW, and whether AUTO found this phone slow (D-095).
var graphics: int = Graphics.AUTO
var graphics_slow: bool = false
## Physics sliders, server address, test tools and debug info (D-040). Off for
## players; tap the version number in Settings seven times to switch it.
var dev_tools: bool = false
## Opponents for the next match instead of random ones (store pictures only, never saved).
var cast: Array[String] = []

## Phone notifications (D-065): which ones the player wants, and how often and
## when the game asked to turn them on.
var remind_daily: bool = true
var remind_events: bool = true
var reminder_asks: int = 0
var reminder_asked_day: String = ""
## The version of the player rules this player agreed to (RulesPopup), 0 for none.
var rules_agreed: int = 0

var _defaults: SimTuning


func _ready() -> void:
	_defaults = load(DEFAULT_TUNING_PATH) as SimTuning
	if _defaults == null:
		_defaults = SimTuning.new()
	tuning = _defaults.duplicate() as SimTuning
	load_settings()


func default_value(key: String) -> Variant:
	return _defaults.get(key)


func set_tuning(key: String, value: Variant) -> void:
	tuning.set(key, value)
	tuning_changed.emit()


## Copies defaults into the live object (a match in progress keeps its reference).
func reset_tuning() -> void:
	for row: Dictionary in TUNING_UI:
		if row.has("key"):
			tuning.set(row["key"], _defaults.get(row["key"]))
	tuning_changed.emit()
	save_settings()


## The tutorial has been played, skipped or left: it won't open by itself again.
func finish_tutorial() -> void:
	if not tutorial_done:
		tutorial_done = true
		save_settings()


## Only values the player changed are saved, so improved defaults in new
## builds still reach players who never touched that setting.
func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", SETTINGS_VERSION)
	for row: Dictionary in TUNING_UI:
		if row.has("key"):
			var value: Variant = tuning.get(row["key"])
			if typeof(value) == TYPE_FLOAT and is_equal_approx(value, float(_defaults.get(row["key"]))):
				continue
			if typeof(value) == TYPE_BOOL and value == _defaults.get(row["key"]):
				continue
			cfg.set_value("tuning", row["key"], value)
	cfg.set_value("tuning", "bot_difficulty", tuning.bot_difficulty)
	cfg.set_value("match", "player_character", player_character)
	cfg.set_value("match", "opponent_count", opponent_count)
	cfg.set_value("match", "arena_id", arena_id)
	cfg.set_value("match", "paint_mode", paint_mode)
	cfg.set_value("match", "traps_on", traps_on)
	cfg.set_value("match", "quick_seats", quick_seats)
	cfg.set_value("prefs", "music_volume", music_volume)
	cfg.set_value("prefs", "sfx_volume", sfx_volume)
	cfg.set_value("prefs", "vibration", vibration)
	cfg.set_value("prefs", "vibration_strength", vibration_strength)
	cfg.set_value("prefs", "tutorial_done", tutorial_done)
	cfg.set_value("prefs", "show_emotes", show_emotes)
	cfg.set_value("prefs", "reduced_motion", reduced_motion)
	cfg.set_value("prefs", "graphics", graphics)
	cfg.set_value("prefs", "graphics_slow", graphics_slow)
	cfg.set_value("prefs", "remind_daily", remind_daily)
	cfg.set_value("prefs", "remind_events", remind_events)
	cfg.set_value("prefs", "reminder_asks", reminder_asks)
	cfg.set_value("prefs", "reminder_asked_day", reminder_asked_day)
	cfg.set_value("prefs", "rules_agreed", rules_agreed)
	cfg.set_value("debug", "dev_tools", dev_tools)
	cfg.set_value("debug", "show_debug", show_debug)
	cfg.set_value("online", "server", server_address)
	cfg.set_value("prefs", "play_mode", play_mode)
	cfg.save(SAVE_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	var version: int = cfg.get_value("meta", "version", 1)
	if cfg.has_section("tuning"):
		for key: String in cfg.get_section_keys("tuning"):
			# Version 1 saved every value; drop ones whose meaning changed since.
			if version < 2 and key in ["max_drag_distance", "drag_dead_zone", "bumper_bounce"]:
				continue
			if key in tuning:
				tuning.set(key, cfg.get_value("tuning", key))
	player_character = cfg.get_value("match", "player_character", player_character)
	opponent_count = clampi(cfg.get_value("match", "opponent_count", opponent_count), 1, 7)
	arena_id = cfg.get_value("match", "arena_id", arena_id)
	paint_mode = clampi(cfg.get_value("match", "paint_mode", paint_mode), PAINT_OFF, PAINT_CAPTURE)
	if paint_mode == PAINT_ON:
		paint_mode = PAINT_OFF  # Paint Brawl was dropped from the menus (D-033)
	traps_on = bool(cfg.get_value("match", "traps_on", true))
	quick_seats = NetProtocol.valid_seats(cfg.get_value("match", "quick_seats", 4))
	music_volume = clampf(cfg.get_value("prefs", "music_volume", music_volume), 0.0, 1.0)
	sfx_volume = clampf(cfg.get_value("prefs", "sfx_volume", sfx_volume), 0.0, 1.0)
	vibration = cfg.get_value("prefs", "vibration", vibration)
	vibration_strength = clampf(cfg.get_value("prefs", "vibration_strength", vibration_strength), 0.1, 1.0)
	tutorial_done = cfg.get_value("prefs", "tutorial_done", false)
	show_emotes = cfg.get_value("prefs", "show_emotes", true)
	reduced_motion = cfg.get_value("prefs", "reduced_motion", false)
	graphics = clampi(cfg.get_value("prefs", "graphics", Graphics.AUTO), Graphics.AUTO, Graphics.LOW)
	graphics_slow = cfg.get_value("prefs", "graphics_slow", false)
	remind_daily = cfg.get_value("prefs", "remind_daily", true)
	remind_events = cfg.get_value("prefs", "remind_events", true)
	reminder_asks = cfg.get_value("prefs", "reminder_asks", 0)
	reminder_asked_day = str(cfg.get_value("prefs", "reminder_asked_day", ""))
	rules_agreed = cfg.get_value("prefs", "rules_agreed", 0)
	dev_tools = cfg.get_value("debug", "dev_tools", false) and not BuildInfo.is_store()
	show_debug = cfg.get_value("debug", "show_debug", false) and dev_tools
	online_name = str(cfg.get_value("online", "name", online_name))
	server_address = str(cfg.get_value("online", "server", server_address))
	play_mode = str(cfg.get_value("prefs", "play_mode", play_mode))
