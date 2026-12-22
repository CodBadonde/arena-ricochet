class_name AbilityTuning
extends Resource
## Every signature-ability number (D-005, D-022). One group per character.
## Cooldowns are seconds; dealing damage shortens the wait (charge_per_damage).

@export_group("Charging")
## Seconds of cooldown removed per point of damage dealt.
@export var charge_per_damage: float = 0.1
## Fraction of the cooldown already charged when a match starts.
@export var start_charge: float = 0.5

@export_group("Cooldowns")
@export var cooldowns: Dictionary = {
	"rammer": 13.0, "dash": 8.0, "spike": 14.0, "volt": 15.0, "blaze": 15.0, "frost": 16.0,
	"toxic": 14.0, "robo": 22.0, "gravity": 17.0, "boom": 18.0, "shadow": 16.0, "magnet": 15.0,
	"champ": 18.0, "saw": 14.0, "quake": 15.0, "spore": 16.0, "tide": 10.0, "void": 6.0,
	"fang": 15.0, "steam": 14.0, "pharaoh": 15.0, "storm": 10.0, "thorn": 15.0, "disco": 16.0, "draco": 18.0, "jester": 10.0, "candy": 14.0, "shogun": 15.0, "alien": 17.0, "knight": 17.0, "hive": 16.0, "chilli": 15.0, "wizard": 12.0, "biker": 7.0, "target": 15.0, "shark": 17.0,
}

@export_group("Rammer: Stampede")
## Share of speed kept after plowing through the first character hit.
@export var stampede_keep: float = 0.9
## Extra damage on that hit.
@export var stampede_bonus: float = 0.3
## Health for each knockout, which also readies Stampede again.
@export var stampede_ko_heal: float = 15.0

@export_group("Dash: Nitro")
## Speed after Nitro, as a share of Dash's full-power launch speed.
@export var nitro_speed: float = 0.7
## Damage multiplier for the rest of that flight.
@export var nitro_power: float = 1.4

@export_group("Spike: Spike Shell")
@export var spike_time: float = 3.0
## Share of the damage an attacker deals that comes straight back to them.
@export var spike_reflect: float = 0.4
## Extra push (px/s) on an attacker who hits the shell.
@export var spike_push: float = 450.0

@export_group("Volt: Chain Lightning")
@export var chain_range: float = 520.0
@export var chain_damage: float = 8.0
@export var chain_stun: float = 1.0
## Share of the bolt when it has nobody to jump to and stays in the one Volt hit.
@export var chain_solo: float = 0.4

@export_group("Blaze: Fire Trail")
@export var fire_life: float = 4.0
@export var fire_radius: float = 44.0
@export var burn_time: float = 2.0
@export var burn_dps: float = 2.2

@export_group("Frost: Deep Freeze")
@export var freeze_time: float = 2.0
## Floor grip while frozen (1 = normal, lower slides further).
@export var freeze_grip: float = 0.12

@export_group("Toxic: Acid Pool")
@export var acid_time: float = 5.0
@export var acid_radius: float = 130.0
@export var acid_dps: float = 2.6
## Floor grip multiplier inside the pool (above 1 slows).
@export var acid_grip: float = 4.0
## Toxic leaks waste for this long after using it: puddles dropped as it moves.
@export var leak_time: float = 4.0
@export var leak_radius: float = 62.0
@export var leak_life: float = 2.5
## Leak puddles hurt this much per second (overlapping puddles don't stack).
@export var leak_dps: float = 1.2

@export_group("Robo: Repair")
@export var repair_amount: float = 10.0
@export var repair_time: float = 3.0

@export_group("Gravity: Singularity")
@export var well_time: float = 3.0
@export var well_radius: float = 340.0
## Pull on moving characters, px/s².
@export var well_pull: float = 1400.0
## Drift speed of characters that are stopped, px/s (they can still launch).
@export var well_drift: float = 150.0
## Damage per second inside the well.
@export var well_dps: float = 5.0

@export_group("Boom: Detonate")
@export var boom_radius: float = 280.0
@export var boom_damage: float = 8.0
@export var boom_push: float = 1100.0
@export var boom_self_damage: float = 6.0
## Health back for each rival caught after the first.
@export var boom_crowd_heal: float = 10.0

@export_group("Shadow: Vanish")
@export var vanish_time: float = 3.0
@export var vanish_bonus: float = 0.25

@export_group("Magnet: Polarity")
@export var repel_radius: float = 320.0
@export var repel_push: float = 1000.0
@export var repel_damage: float = 5.0
@export var attract_range: float = 450.0
@export var attract_time: float = 1.0
@export var attract_pull: float = 2400.0
@export var attract_drift: float = 260.0

@export_group("Champ: Body Slam")
## Knockback multiplier on the first enemy hit.
@export var slam_knockback: float = 1.5
@export var slam_window: float = 1.0
@export var slam_wall_damage: float = 6.0

@export_group("Saw: Buzzsaw")
@export var buzz_time: float = 3.0
@export var grind_dps: float = 18.0
## Share of damage taken while the saw spins.
@export var buzz_mult: float = 0.7

@export_group("Quake: Shockwave")
@export var quake_radius: float = 260.0
@export var quake_push: float = 800.0
@export var quake_stun: float = 0.8
@export var quake_damage: float = 3.0

@export_group("Spore: Spore Cloud")
@export var cloud_time: float = 5.0
@export var cloud_radius: float = 170.0
## Launch power multiplier for enemies inside the cloud.
@export var cloud_power: float = 0.75
@export var cloud_heal: float = 1.6

@export_group("Tide: Riptide")
@export var current_life: float = 4.0
@export var current_radius: float = 70.0
@export var current_push: float = 2800.0
@export var current_drift: float = 300.0
## Damage per second to enemies caught in it (overlaps don't stack).
@export var current_dps: float = 9.0

@export_group("Void: Blink")
@export var blink_distance: float = 250.0
## Damage multiplier for the rest of that flight.
@export var blink_power: float = 1.5

@export_group("Fang: Bloodbite")
## Share of the first hit's damage Fang heals.
@export var bloodbite_heal: float = 0.5

@export_group("Steam: Overpressure")
## Launch speed multiplier for the armed launch.
@export var overpressure_boost: float = 1.3
## Share of damage taken during that flight.
@export var overpressure_mult: float = 0.85

@export_group("Pharaoh: Curse")
@export var curse_time: float = 5.0
## Damage multiplier for a cursed character's hits.
@export var curse_mult: float = 0.7

@export_group("Storm: Tailwind")
@export var tailwind_time: float = 5.0
@export var tailwind_grip: float = 0.15
## Extra damage on hits with the wind behind you.
@export var tailwind_bonus: float = 0.25

@export_group("Thorn: Brambles")
@export var bramble_time: float = 6.0
@export var bramble_radius: float = 120.0
@export var bramble_grip: float = 9.0
@export var bramble_dps: float = 1.5

@export_group("Disco: Groove")
@export var groove_time: float = 4.0
@export var groove_radius: float = 300.0
## Largest bend (degrees) applied to an enemy launch near Disco.
@export var groove_bend: float = 25.0
## Damage per second to enemies on the dance floor.
@export var groove_dps: float = 2.5

@export_group("Draco: Dragon Scales")
@export var scales_time: float = 3.0
@export var scales_mult: float = 0.6

@export_group("Jester: Switcheroo")
@export var swap_range: float = 700.0
## Seconds the other one can't launch.
@export var swap_stun: float = 1.1

@export_group("Candy: Bubblegum")
@export var gum_time: float = 4.0
## Added to wall and character bounciness.
@export var gum_bounce: float = 0.25
@export var gum_mult: float = 0.7

@export_group("Shogun: Iaido")
@export var iaido_bonus: float = 0.4

@export_group("Alien: Tractor Beam")
@export var beam_range: float = 550.0
@export var beam_time: float = 1.5
@export var beam_damage: float = 3.0

@export_group("Knight: Bulwark")
@export var bulwark_time: float = 2.2
@export var bulwark_mass: float = 3.0

@export_group("Hive: Swarm")
@export var swarm_time: float = 4.0
@export var swarm_speed: float = 520.0
@export var swarm_radius: float = 70.0
@export var swarm_dps: float = 2.2

@export_group("Chilli: Hot Feet")
@export var hot_time: float = 3.5
@export var hot_launch: float = 1.1
## Stop threshold multiplier (higher = stops sooner).
@export var hot_stop: float = 5.0
## Steady power fills this much faster.
@export var hot_steady: float = 2.0

@export_group("Wizard: Rewind")
@export var rewind_seconds: float = 3.0
@export var rewind_heal: float = 5.0

@export_group("Biker: Swerve")
@export var swerve_range: float = 900.0
## Damage multiplier for the rest of that flight.
@export var swerve_power: float = 1.4
## Health for each knockout, which also readies Swerve again.
@export var swerve_ko_heal: float = 25.0

@export_group("Target: Airstrike")
@export var strike_range: float = 1000.0
@export var strike_fuse: float = 1.5
@export var strike_radius: float = 150.0
@export var strike_damage: float = 10.0
@export var strike_push: float = 700.0

@export_group("Shark: Frenzy")
@export var frenzy_time: float = 5.0
@export var frenzy_bonus: float = 0.3
@export var frenzy_launch: float = 1.1
## Victims below this share of health take the bonus.
@export var frenzy_threshold: float = 0.6


func cooldown(id: String) -> float:
	return float(cooldowns.get(id, 15.0))
