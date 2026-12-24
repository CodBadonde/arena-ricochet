class_name SimTuning
extends Resource
## Every gameplay number lives here (D-005). Defaults are the starting feel;
## the in-game Settings screen edits a copy and saves overrides to user://.
## Units: world pixels (arena is 1920 x 1080) and seconds.

@export_group("Launch")
## Speed of a full-power launch.
@export var max_launch_speed: float = 2600.0
## Joystick radius in screen units: dragging this far from where you touched gives full power.
@export var max_drag_distance: float = 190.0
## Drags shorter than this cancel the shot.
@export var drag_dead_zone: float = 28.0
## 1.0 = linear. Above 1 gives finer control at low power.
@export var power_curve: float = 1.3

@export_group("Movement")
## Exponential slowdown per second (air drag).
@export var linear_damping: float = 0.9
## Constant slowdown in px/s² (rolling friction). Makes characters settle crisply.
@export var friction: float = 240.0
## Below this speed a character snaps to a stop and may launch again.
@export var stop_speed: float = 30.0
@export var token_radius: float = 46.0
@export var max_speed: float = 4200.0

@export_group("Bounces")
## Restitution against walls and obstacles (1 = no energy lost).
@export var wall_bounce: float = 0.8
## Restitution between characters.
@export var token_bounce: float = 0.92
## Restitution off the central hub bumper (above 1 adds energy).
@export var bumper_bounce: float = 1.15

@export_group("Damage")
@export var max_health: float = 100.0
## Impacts slower than this (head-on component) deal no damage.
@export var min_damage_speed: float = 250.0
## Overall damage multiplier.
@export var damage_scale: float = 0.2
## Above 1 makes fast, direct hits disproportionately stronger.
@export var damage_exponent: float = 1.5
## 0 = both sides take equal damage. 1 = the one moving into the hit takes almost none.
@export var attacker_advantage: float = 0.7
## Damage from hitting walls, as a fraction of a same-speed character hit. 0 = off.
@export var wall_damage: float = 0.0

@export_group("Steady power")
## Hits from a launch fired the moment you stop are weak and build to full
## strength as you settle (D-046). Off = every launch hits at full strength.
@export var steady_power: bool = true
## Damage share of a launch fired with no settling at all.
@export var steady_min: float = 0.2
## Seconds from no settling to full strength.
@export var steady_time: float = 1.0
## Floor grip multiplier while sliding from someone else's hit, so a knocked
## token stops sooner and its player gets to answer. 1 = off.
@export var knock_grip: float = 2.0
## How fast settling carries on during that slide (1 = as fast as at rest).
@export var knock_settle: float = 0.5
## Hits slower than this (head-on speed) don't count as a knock.
@export var knock_speed: float = 250.0

@export_group("Idling")
## Seconds a token may sit still when it could launch before it starts losing
## health. 0 = never.
@export var idle_limit: float = 8.0
## Health lost per second after that.
@export var idle_drain: float = 6.0
## Seconds of warning on screen before that.
@export var idle_warning: float = 3.0

@export_group("Traps")
## Health from rolling over a healing spring, and its rest in seconds.
@export var vine_heal: float = 10.0
@export var vine_rest: float = 8.0
## Speed multiplier from a gear spring (never past a full-power launch).
@export var gear_boost: float = 1.25
@export var gear_rest: float = 3.0
## Seconds a vortex pair stays closed after someone goes through.
@export var vortex_rest: float = 2.0
## Restitution off a scarab tablet (1 = no speed lost).
@export var tablet_bounce: float = 1.0
## Damage multiplier for the rest of a flight that bounced off one.
@export var tablet_power: float = 1.3
@export var tablet_min_speed: float = 200.0
## Restitution off an ice crystal (above 1 adds speed, same limit as the gear).
@export var crystal_bounce: float = 1.15
## Head-on speed that cracks a crate (or breaks an urn), and the speed that
## smashes straight through anything in one go.
@export var crack_speed: float = 700.0
@export var smash_speed: float = 1800.0
## Share of its speed a token keeps when it smashes through.
@export var smash_keep: float = 0.7
## Ability charge for the token that smashes one (1 = a full charge).
@export var smash_charge: float = 0.25
## Capture: radius of the paint splash where it stood.
@export var smash_paint: float = 110.0
## Ember crates push everyone else this close away. No damage.
@export var ember_radius: float = 230.0
@export var ember_push: float = 900.0

@export_group("Paint")
## Width of the painted path, as a multiple of the token radius.
@export var paint_width: float = 1.0
## Size of one paint cell in world px. Smaller = smoother edges, more work.
@export var paint_cell_size: float = 16.0
## Length of a capture-mode match in seconds.
@export var capture_time: float = 45.0
## Capture mode: all damage is multiplied by this, so knockouts are possible
## but usually only near the end of the clock (D-033).
@export var capture_damage: float = 0.5

@export_group("Crown Rush")
## The weekend event (D-097): length of a match, and the seconds with the crown
## that win it early.
@export var crown_time: float = 60.0
@export var crown_goal: float = 20.0
## All damage is multiplied by this, so the crown decides and not the knockouts.
@export var crown_damage: float = 0.5
## Size of the crown on the floor: a token touching this circle picks it up.
@export var crown_radius: float = 34.0
## Seconds after it changes hands before it can again.
@export var crown_guard: float = 0.8
## The match says who is about to win from this many seconds before the goal.
@export var crown_warning: float = 5.0

@export_group("Feel")
## Seconds of freeze per 10 damage on big hits.
@export var hit_stop: float = 0.03
@export var screen_shake: float = 1.0
## Seconds left on the clock from which the battle music gets its extra layer.
@export var close_clock: float = 15.0
## In a duel it gets it once somebody is down to this share of their health...
@export var close_health: float = 0.35
## ...and you hear your own heartbeat from here down.
@export var heartbeat_health: float = 0.25
## Damage in one hit that counts as a SMASH (about 1 hit in 15:
## a settled full-power hit does about 16) and as a crushing one.
@export var smash_damage: float = 11.0
@export var crush_damage: float = 18.0
## Seconds the picture freezes on your own smashes and crushing hits.
@export var smash_freeze: float = 0.08
@export var crush_freeze: float = 0.13
## Farthest a knocked out token flies (px), and on the last knockout of a match.
@export var ko_fling: float = 260.0
@export var finale_fling: float = 420.0
## The last knockout (presentation only, D-068): freeze, slow motion at
## `finale_slow` speed, then `finale_ramp` seconds back to full speed.
@export var finale_freeze: float = 0.16
@export var finale_slow: float = 0.22
@export var finale_slow_time: float = 0.65
@export var finale_ramp: float = 0.5
## How far the camera moves in on the knockout, and on the winner.
@export var finale_zoom: float = 1.4
@export var winner_zoom: float = 1.75
## Seconds the winner is on screen before the results.
@export var winner_time: float = 2.2
## World units of wall art kept visible above and below the playable floor by
## the match camera (presentation only; D-029).
@export var camera_edge_margin: float = 24.0
## Fraction of the predicted travel distance shown by the aim line.
@export var preview_length: float = 0.45
@export var bounce_preview: bool = true

@export_group("Characters")
## Use each character's own stats (docs/CHARACTERS.md). Off = everyone is a 3/3/3/3.
@export var character_stats: bool = true
## Signature abilities on or off.
@export var abilities_enabled: bool = true
## Multipliers for a stat of 1, 2, 3, 4 and 5.
@export var power_steps: PackedFloat32Array = PackedFloat32Array([0.8, 0.9, 1.0, 1.1, 1.2])
@export var speed_steps: PackedFloat32Array = PackedFloat32Array([0.85, 0.925, 1.0, 1.1, 1.2])
@export var weight_steps: PackedFloat32Array = PackedFloat32Array([0.8, 0.9, 1.0, 1.1, 1.15])
@export var toughness_steps: PackedFloat32Array = PackedFloat32Array([0.85, 0.925, 1.0, 1.075, 1.15])
## Ability numbers. Not on the settings screen.
## Never null: the Android export loads default_tuning.tres without this
## sub-resource, which left every ability number missing on phones (D-034).
@export var abilities: AbilityTuning = AbilityTuning.new():
	set(value):
		abilities = value if value != null else AbilityTuning.new()

@export_group("Bots")
## 0 = easy, 1 = normal, 2 = hard.
@export var bot_difficulty: int = 1


## Speed left after sliding `distance` on this floor, 0 if it stops sooner.
func speed_after(speed: float, distance: float, grip: float = 1.0) -> float:
	var v: float = speed
	var dist: float = 0.0
	while dist < distance:
		if v <= stop_speed:
			return 0.0
		v = apply_slowdown(v, 1.0 / 60.0, grip)
		dist += v / 60.0
	return v


## Distance a launch at `speed` would roll on open floor (ignores collisions).
func travel_distance(speed: float, grip: float = 1.0) -> float:
	var v: float = speed
	var dist: float = 0.0
	var dt: float = 1.0 / 60.0
	var guard: int = 0
	while v > stop_speed and guard < 2000:
		v = apply_slowdown(v, dt, grip)
		dist += v * dt
		guard += 1
	return dist


## `grip` scales friction and drag for the arena floor (ice < 1).
func apply_slowdown(speed: float, dt: float, grip: float = 1.0) -> float:
	var v: float = speed * exp(-linear_damping * grip * dt)
	return maxf(0.0, v - friction * grip * dt)


func launch_speed_for_power(power: float) -> float:
	return max_launch_speed * pow(clampf(power, 0.0, 1.0), power_curve)


## Multiplier for a 1-5 stat from one of the *_steps arrays (3 = 1.0).
func stat_mult(steps: PackedFloat32Array, value: int) -> float:
	if not character_stats or steps.size() < 5:
		return 1.0
	return steps[clampi(value, 1, 5) - 1]
