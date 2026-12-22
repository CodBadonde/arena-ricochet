class_name SimBody
extends RefCounted
## One character in the simulation. Pure data: no nodes, no input, no drawing.

var id: int = 0
var character_id: String = ""
var is_bot: bool = true
var display_name: String = ""

var position: Vector2 = Vector2.ZERO
var velocity: Vector2 = Vector2.ZERO
var radius: float = 46.0
var mass: float = 1.0

## Stat multipliers from the roster (1.0 = a 3 on the stat card).
var power_mult: float = 1.0
var launch_mult: float = 1.0

var health: float = 100.0
var max_health: float = 100.0
var alive: bool = true
var at_rest: bool = true

# Match statistics
var damage_dealt: float = 0.0
var damage_taken: float = 0.0
var hits_landed: int = 0
var eliminations: int = 0
var biggest_hit: float = 0.0
var launches: int = 0
var eliminated_at: float = -1.0
## Wall and obstacle bounces since this body's last launch (for bank shots).
var flight_bounces: int = 0
## Hits landed after bouncing off a wall or obstacle first in the same flight.
var bank_hits: int = 0
## Knockouts whose final hit was a bank shot.
var bank_kos: int = 0
## Knockouts during the current flight, and the most in any one flight.
var flight_kos: int = 0
var best_flight_kos: int = 0
var placement: int = 0

# Steady power, knocks and sweeping (D-046)
## How settled this token is, 0 to 1. Launching spends it; it fills while the
## token is at rest or sliding from someone else's hit. Decides launch damage.
var steady: float = 1.0
## Damage multiplier until this token next stops, set from `steady` at launch.
var flight_power: float = 1.0
## Moving under its own launch (not stopped, and not knocked off course since).
var own_flight: bool = false
## Sliding because of someone else's hit: grips harder so it stops sooner.
var knocked: bool = false
## The sweep button is held (input). Sweeping only happens in the token's own flight.
var sweep_held: bool = false
var sweeping: bool = false
## Seconds of sweeping left for this launch.
var sweep_left: float = 0.0
## Seconds this token could have launched but didn't, since its last launch.
var idle_time: float = 0.0

# Signature ability (D-022). Effects run in SimWorld.
## Seconds until the ability is ready (0 = ready).
var ability_wait: float = 0.0
var ability_cooldown: float = 15.0
var abilities_used: int = 0
## Ability is armed for the next launch (ARMED abilities).
var armed: bool = false
## The current flight carries the armed effect; cleared on its first use or at rest.
var flight_effect: bool = false
## Seconds left on timed effects.
var shell_time: float = 0.0     # Spike Shell
var buzz_time: float = 0.0      # Saw Buzzsaw
var vanish_time: float = 0.0    # Shadow Vanish
var repair_left: float = 0.0    # Robo Repair: health still to restore
var stun_time: float = 0.0      # cannot launch
var freeze_time: float = 0.0    # cannot launch, slides
var burn_time: float = 0.0
var burn_by: int = -1
var slam_time: float = 0.0      # Champ Body Slam victim window
var slam_by: int = -1
var attract_time: float = 0.0   # Magnet attract: pulled toward attract_by
var attract_by: int = -1
var curse_time: float = 0.0     # Pharaoh: this body's hits are weaker
var glide_time: float = 0.0     # Storm Tailwind
var groove_time: float = 0.0    # Disco Groove
var scales_time: float = 0.0    # Draco Dragon Scales
var gum_time: float = 0.0       # Candy Bubblegum
var bulwark_time: float = 0.0   # Knight Bulwark
## Toxic: seconds left leaking toxic waste puddles.
var leak_time: float = 0.0
var hot_time: float = 0.0       # Chilli Hot Feet
var frenzy_time: float = 0.0    # Shark Frenzy
## Which trap pads this token is on (one bit per trap, SimTraps).
var on_pads: int = 0
## Mass before Bulwark made it heavier.
var base_mass: float = 1.0
## Wizard: recent positions, oldest first (one every 0.1 s).
var trail: Array[Vector2] = []


func ability_ready() -> bool:
	return ability_wait <= 0.0


func ability_charge() -> float:
	return 1.0 - clampf(ability_wait / maxf(0.01, ability_cooldown), 0.0, 1.0)


func is_hidden() -> bool:
	return vanish_time > 0.0


func is_stunned() -> bool:
	return stun_time > 0.0 or freeze_time > 0.0


func speed() -> float:
	return velocity.length()


func health_ratio() -> float:
	return clampf(health / max_health, 0.0, 1.0)
