class_name GraphicsRules
extends RefCounted
## The decisions behind Graphics (D-095), apart from the settings so tests can
## check them.

const AUTO: int = 0
const HIGH: int = 1
const LOW: int = 2

## Phones sold as 4 GB report a little less, those sold as 6 GB clearly more.
const LOW_MEMORY: int = 4_400_000_000
const LOW_FPS: int = 60


## AUTO's answer, from the phone's memory and whether battles have run slowly.
static func auto_level(phone_memory: int, was_slow: bool) -> int:
	return LOW if was_slow or (phone_memory > 0 and phone_memory < LOW_MEMORY) else HIGH


## Pictures a second to stop at (0 = as many as the screen shows). Only on screens
## where every second one is still at least 60: skipping unevenly looks worse.
static func fps_cap(low: bool, screen_hz: float) -> int:
	return LOW_FPS if low and screen_hz >= LOW_FPS * 2 - 2 else 0
