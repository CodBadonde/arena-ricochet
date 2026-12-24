class_name BattleFeel
extends RefCounted
## How big a hit or knockout should feel, and the timing of the last knockout
## (D-068). Pure rules with no nodes, so they can be tested; Match, FxLayer and
## Finale show the result. Nothing here changes who wins or where anyone goes.

enum Hit { NORMAL, SMASH, CRUSH }

## Knockouts by the same fighter this close together count as one streak (seconds).
const STREAK_GAP: float = 4.0
const STREAKS: Array[String] = ["KO!", "DOUBLE KO!", "TRIPLE KO!", "MEGA KO!"]


## How hard a hit landed, from the damage the harder-hit fighter took.
static func hit_size(t: SimTuning, damage: float) -> Hit:
	if damage >= t.crush_damage:
		return Hit.CRUSH
	return Hit.SMASH if damage >= t.smash_damage else Hit.NORMAL


## Seconds the picture freezes on a hit. Only your own big hits stop it for longer,
## so a crowd smashing into each other doesn't make the match stutter.
static func freeze(t: SimTuning, total_damage: float, size: Hit, yours: bool) -> float:
	var base: float = minf(t.hit_stop * total_damage / 10.0, 0.14)
	if not yours or size == Hit.NORMAL:
		return base
	return maxf(base, t.crush_freeze if size == Hit.CRUSH else t.smash_freeze)


static func streak_text(count: int) -> String:
	return STREAKS[clampi(count, 1, STREAKS.size()) - 1]


## How far a knocked out token flies before it is gone.
static func fling(t: SimTuning, hit_speed: float, last: bool) -> float:
	var full: float = t.finale_fling if last else t.ko_fling
	return full * clampf(hit_speed / maxf(1.0, t.max_launch_speed), 0.25, 1.0)


## Whether the battle music brings in its extra layer: two left out of a crowd,
## somebody nearly out in a duel, or the clock running down.
static func is_close(t: SimTuning, alive: int, started: int, weakest: float, clock: float) -> bool:
	if clock <= t.close_clock:
		return true
	return alive <= 2 and (started > 2 or weakest <= t.close_health)


# --- The last knockout --------------------------------------------------------------
# freeze, slow motion, back to full speed, then the winner's moment. A match that
# ends on the clock has no knockout to show and goes to the winner after "TIME!".

## Speed of everything on the floor `at` seconds after the match ended.
static func finale_speed(t: SimTuning, at: float, by_ko: bool) -> float:
	if not by_ko:
		return 1.0
	if at < t.finale_freeze:
		return 0.0
	var k: float = clampf((at - t.finale_freeze - t.finale_slow_time) / maxf(0.01, t.finale_ramp), 0.0, 1.0)
	return lerpf(t.finale_slow, 1.0, k * k)


## When the camera turns to the winner.
static func winner_at(t: SimTuning, by_ko: bool) -> float:
	return t.finale_freeze + t.finale_slow_time + t.finale_ramp if by_ko else 0.9


## When the results come up. Your own win gets a little longer.
static func finale_length(t: SimTuning, by_ko: bool, has_winner: bool, yours: bool) -> float:
	return winner_at(t, by_ko) + ((t.winner_time if yours else t.winner_time * 0.75) if has_winner else 0.6)
