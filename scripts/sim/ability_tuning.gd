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
	"rammer": 16.0, "dash": 8.0, "spike": 14.0, "volt": 15.0, "blaze": 15.0, "frost": 16.0,
	"toxic": 14.0, "robo": 22.0, "gravity": 17.0, "boom": 18.0, "shadow": 16.0, "magnet": 15.0,
	"champ": 18.0, "saw": 14.0, "quake": 15.0, "spore": 16.0, "tide": 12.0, "void": 8.0,
}

@export_group("Rammer: Stampede")
## Share of speed kept after plowing through the first character hit.
@export var stampede_keep: float = 0.7

@export_group("Dash: Nitro")
## Speed after Nitro, as a share of Dash's full-power launch speed.
@export var nitro_speed: float = 0.7

@export_group("Spike: Spike Shell")
@export var spike_time: float = 3.0
## Share of the damage an attacker deals that comes straight back to them.
@export var spike_reflect: float = 0.5
## Extra push (px/s) on an attacker who hits the shell.
@export var spike_push: float = 450.0

@export_group("Volt: Chain Lightning")
@export var chain_range: float = 520.0
@export var chain_damage: float = 10.0
@export var chain_stun: float = 1.0

@export_group("Blaze: Fire Trail")
@export var fire_life: float = 4.0
@export var fire_radius: float = 44.0
@export var burn_time: float = 2.0
@export var burn_dps: float = 3.0

@export_group("Frost: Deep Freeze")
@export var freeze_time: float = 1.5
## Floor grip while frozen (1 = normal, lower slides further).
@export var freeze_grip: float = 0.12

@export_group("Toxic: Acid Pool")
@export var acid_time: float = 5.0
@export var acid_radius: float = 130.0
@export var acid_dps: float = 3.5
## Floor grip multiplier inside the pool (above 1 slows).
@export var acid_grip: float = 4.0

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

@export_group("Boom: Detonate")
@export var boom_radius: float = 180.0
@export var boom_damage: float = 14.0
@export var boom_push: float = 1100.0
@export var boom_self_damage: float = 8.0

@export_group("Shadow: Vanish")
@export var vanish_time: float = 3.0
@export var vanish_bonus: float = 0.25

@export_group("Magnet: Polarity")
@export var repel_radius: float = 320.0
@export var repel_push: float = 1000.0
@export var attract_range: float = 450.0
@export var attract_time: float = 1.0
@export var attract_pull: float = 2400.0
@export var attract_drift: float = 260.0

@export_group("Champ: Body Slam")
## Knockback multiplier on the first enemy hit.
@export var slam_knockback: float = 1.5
@export var slam_window: float = 1.0
@export var slam_wall_damage: float = 8.0

@export_group("Saw: Buzzsaw")
@export var buzz_time: float = 3.0
@export var grind_dps: float = 14.0

@export_group("Quake: Shockwave")
@export var quake_radius: float = 260.0
@export var quake_push: float = 800.0
@export var quake_stun: float = 0.8

@export_group("Spore: Spore Cloud")
@export var cloud_time: float = 5.0
@export var cloud_radius: float = 170.0
## Launch power multiplier for enemies inside the cloud.
@export var cloud_power: float = 0.75
@export var cloud_heal: float = 2.0

@export_group("Tide: Riptide")
@export var current_life: float = 4.0
@export var current_radius: float = 70.0
@export var current_push: float = 2800.0
@export var current_drift: float = 300.0

@export_group("Void: Blink")
@export var blink_distance: float = 250.0


func cooldown(id: String) -> float:
	return float(cooldowns.get(id, 15.0))
