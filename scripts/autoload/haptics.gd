extends Node
## Autoload "Haptics": short phone vibrations for launches, hits and knockouts.
## Uses Input.vibrate_handheld (Android needs the VIBRATE permission, set in
## export_presets.cfg). Does nothing on desktop or when the player turns it off.

## Ignore requests closer together than this (seconds) unless stronger.
const MIN_GAP: float = 0.06

var _last_time: float = -1.0
var _last_strength: float = 0.0


## `ms` duration, `strength` 0..1 (amplitude; S25-class phones support it).
func pulse(ms: int, strength: float = 0.6) -> void:
	if not GameSettings.vibration or not OS.has_feature("mobile"):
		return
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - _last_time < MIN_GAP and strength <= _last_strength:
		return
	_last_time = now
	_last_strength = strength
	Input.vibrate_handheld(ms, clampf(strength * GameSettings.vibration_strength, 0.05, 1.0))


func tick() -> void:
	pulse(12, 0.35)


func launch(power: float) -> void:
	pulse(int(18 + 22 * power), 0.4 + 0.4 * power)


func hit(strength: float) -> void:
	var s: float = clampf(strength, 0.0, 1.0)
	pulse(int(25 + 70 * s), 0.45 + 0.55 * s)


## Your own big hit: a hard slam with an echo.
func smash(crushing: bool) -> void:
	pulse(130 if crushing else 90, 1.0)
	_later(0.17, 60 if crushing else 35, 0.6)


## The winner's moment, in time with the fanfare.
func triumph() -> void:
	pulse(70, 0.8)
	_later(0.16, 70, 0.8)
	_later(0.32, 260, 1.0)


func knockout() -> void:
	pulse(320, 1.0)


## A strong double thump when you fire your own ability.
func ability() -> void:
	pulse(60, 1.0)
	_later(0.11, 90, 0.85)


## Steady rumble while a big ability is live (Stampede charge, Nitro).
## Call every frame; it only buzzes every so often.
func rumble(strength: float) -> void:
	if Time.get_ticks_msec() / 1000.0 - _last_time > 0.12:
		pulse(70, strength)


func _later(delay: float, ms: int, strength: float) -> void:
	if not is_inside_tree():
		return
	get_tree().create_timer(delay).timeout.connect(func() -> void:
		_last_time = -1.0
		pulse(ms, strength))
