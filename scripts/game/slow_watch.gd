class_name SlowWatch
extends RefCounted
## Notices when battles run slowly on this phone (D-095). One hiccup, such as a
## message coming in, is not enough: two stretches in a row must be slow.

## Seconds of battle judged at a time.
const STRETCH: float = 8.0
## Slower than this is under 45 pictures a second.
const SLOW_FRAME: float = 1.0 / 45.0
## Share of the stretch's frames that must be slow.
const SLOW_SHARE: float = 0.3
## Longer gaps are the game being away or loading, not drawing slowly.
const AWAY: float = 0.5

var _time: float = 0.0
var _frames: int = 0
var _slow: int = 0
var _bad_stretches: int = 0


## Call once a frame with its real length. True when the phone proves too slow.
func frame(seconds: float) -> bool:
	if seconds > AWAY:
		return false
	_time += seconds
	_frames += 1
	if seconds > SLOW_FRAME:
		_slow += 1
	if _time < STRETCH:
		return false
	_bad_stretches = _bad_stretches + 1 if _slow >= _frames * SLOW_SHARE else 0
	_time = 0.0
	_frames = 0
	_slow = 0
	return _bad_stretches >= 2
