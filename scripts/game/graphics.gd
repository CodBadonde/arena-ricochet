class_name Graphics
extends RefCounted
## How much a phone is asked to do (D-095). HIGH is the full look. LOW keeps every
## picture, ring and callout, and only thins out sparks and smoke, stops chasing
## more than 60 pictures a second on fast screens, and draws the small live battle
## in the match menu at half size. AUTO starts on HIGH, unless the phone has little
## memory, and moves to LOW when battles run slowly (SlowWatch).

const AUTO: int = GraphicsRules.AUTO
const HIGH: int = GraphicsRules.HIGH
const LOW: int = GraphicsRules.LOW
const NAMES: Array[String] = ["AUTO", "HIGH", "LOW"]

## Under this the menus let go of big pictures they aren't showing (GameArt.trim).
const TIGHT_MEMORY: int = 6_600_000_000
const SPARKS_ON_LOW: float = 0.5

static var _memory: int = -1


## The phone's memory in bytes, 0 if it doesn't say.
static func memory() -> int:
	if _memory < 0:
		_memory = maxi(0, int(OS.get_memory_info().get("physical", 0)))
	return _memory


static func level() -> int:
	if GameSettings.graphics != AUTO:
		return GameSettings.graphics
	return GraphicsRules.auto_level(memory() if OS.has_feature("mobile") else 0, GameSettings.graphics_slow)


static func is_low() -> bool:
	return level() == LOW


## Particles to use where the full look has `full`.
static func sparks(full: int) -> int:
	return maxi(4, roundi(full * SPARKS_ON_LOW)) if is_low() else full


static func tight_memory() -> bool:
	return is_low() or (OS.has_feature("mobile") and memory() > 0 and memory() < TIGHT_MEMORY)


## Call at the start and whenever the setting or AUTO's answer changes.
static func apply() -> void:
	Engine.max_fps = GraphicsRules.fps_cap(is_low(), DisplayServer.screen_get_refresh_rate())
