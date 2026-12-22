class_name CharacterAbility
extends RefCounted
## Names, trigger types and one-line descriptions of the 36 signature abilities
## (docs/CHARACTERS.md). Numbers live in AbilityTuning; behaviour in SimWorld.

## Best tapped while stopped: the next launch carries the effect. Tapped mid-flight,
## the current flight carries it.
const ARMED: int = 0
## Best tapped while moving: happens straight away. Tapped while stopped, it goes
## off the moment you launch.
const FLIGHT: int = 1
## Tap any time it is charged.
const INSTANT: int = 2
## Different effect when stopped and when moving (Magnet).
const CONTEXT: int = 3

const TRIGGER_NAMES: Array[String] = ["POWERS YOUR LAUNCH", "BOOST IN FLIGHT", "ANY TIME", "STOPPED OR MOVING"]

const ABILITIES: Dictionary = {
	"rammer": {"name": "STAMPEDE", "trigger": ARMED, "text": "Next launch plows through the first one it hits, 30% harder. A knockout heals you and reloads it."},
	"dash": {"name": "NITRO", "trigger": FLIGHT, "text": "Burst of speed that hits 40% harder. Tap in flight, or before you launch."},
	"spike": {"name": "SPIKE SHELL", "trigger": INSTANT, "text": "3 s of spikes: attackers take 40% of their damage back."},
	"volt": {"name": "CHAIN LIGHTNING", "trigger": ARMED, "text": "Next launch: first hit arcs to another enemy and stuns them. Alone, the bolt strikes who you hit."},
	"blaze": {"name": "FIRE TRAIL", "trigger": ARMED, "text": "Next launch leaves a burning trail."},
	"frost": {"name": "DEEP FREEZE", "trigger": ARMED, "text": "Next launch freezes the first enemy it hits."},
	"toxic": {"name": "TOXIC LEAK", "trigger": INSTANT, "text": "Drop an acid pool, then leak toxic waste for 4 s. Hurts and slows."},
	"robo": {"name": "REPAIR", "trigger": INSTANT, "text": "Repair 10 health over 3 s. A hit stops it."},
	"gravity": {"name": "SINGULARITY", "trigger": ARMED, "text": "Where your next launch stops, a well pulls everyone in and crushes them."},
	"boom": {"name": "DETONATE", "trigger": INSTANT, "text": "Explode: hurt and throw everyone near you. Catch two or more and you heal."},
	"shadow": {"name": "VANISH", "trigger": ARMED, "text": "Next launch is invisible. First hit +25%."},
	"magnet": {"name": "POLARITY", "trigger": CONTEXT, "text": "Stopped: blast everyone away. Moving: pull an enemy in."},
	"champ": {"name": "BODY SLAM", "trigger": ARMED, "text": "Next hit throws them twice as far. Wall hit = bonus damage."},
	"saw": {"name": "BUZZSAW", "trigger": INSTANT, "text": "3 s: glancing hits count as head-on, contact grinds, and you take 30% less damage."},
	"quake": {"name": "SHOCKWAVE", "trigger": INSTANT, "text": "Slam: hurt, push away and stun everyone near you."},
	"spore": {"name": "SPORE CLOUD", "trigger": INSTANT, "text": "Cloud: enemies inside launch weaker and blind. You heal."},
	"tide": {"name": "RIPTIDE", "trigger": ARMED, "text": "Next launch leaves a current that sweeps others along and hurts them."},
	"void": {"name": "BLINK", "trigger": FLIGHT, "text": "Teleport ahead and hit 50% harder. Tap in flight, or before you launch."},
	"fang": {"name": "BLOODBITE", "trigger": ARMED, "text": "Next launch: first hit heals you for 50% of its damage."},
	"steam": {"name": "OVERPRESSURE", "trigger": ARMED, "text": "Next launch goes 30% faster than full power, and you take 15% less damage."},
	"pharaoh": {"name": "CURSE", "trigger": ARMED, "text": "Next launch: first enemy hit deals 30% less damage for 5 s."},
	"storm": {"name": "TAILWIND", "trigger": INSTANT, "text": "5 s of almost no friction: slide much further and hit 40% harder."},
	"thorn": {"name": "BRAMBLES", "trigger": INSTANT, "text": "Drop thorns for 6 s that stop enemies dead and scratch them."},
	"disco": {"name": "GROOVE", "trigger": INSTANT, "text": "4 s: enemies near you launch off-line and lose health."},
	"draco": {"name": "DRAGON SCALES", "trigger": INSTANT, "text": "3 s: take 40% less damage."},
	"jester": {"name": "SWITCHEROO", "trigger": INSTANT, "text": "Swap places with the nearest enemy. They are dazed, you are settled."},
	"candy": {"name": "BUBBLEGUM", "trigger": INSTANT, "text": "4 s: bounce harder off everything and take 30% less damage."},
	"shogun": {"name": "IAIDO", "trigger": ARMED, "text": "Next launch: first hit deals +40% damage."},
	"alien": {"name": "TRACTOR BEAM", "trigger": INSTANT, "text": "Freeze the nearest enemy in place for 1.5 s and zap them."},
	"knight": {"name": "BULWARK", "trigger": INSTANT, "text": "2.2 s: three times heavier. Hits barely move you."},
	"hive": {"name": "SWARM", "trigger": INSTANT, "text": "A swarm chases the nearest enemy for 4 s, stinging 2.2 per second."},
	"chilli": {"name": "HOT FEET", "trigger": INSTANT, "text": "3.5 s: launch faster, stop sooner and settle twice as fast."},
	"wizard": {"name": "REWIND", "trigger": INSTANT, "text": "Jump back to where you were 3 s ago, settled and slightly healed."},
	"biker": {"name": "SWERVE", "trigger": FLIGHT, "text": "Swerve at the nearest enemy and hit 40% harder. A knockout heals you and reloads it."},
	"target": {"name": "AIRSTRIKE", "trigger": INSTANT, "text": "Mark the nearest enemy's spot: 1.5 s later it explodes."},
	"shark": {"name": "FRENZY", "trigger": INSTANT, "text": "5 s: launch faster and deal +30% damage to anyone under 60% health."},
}


static func info(id: String) -> Dictionary:
	return ABILITIES.get(id, ABILITIES["robo"])


static func display_name(id: String) -> String:
	return info(id)["name"]


static func trigger(id: String) -> int:
	return int(info(id)["trigger"])


static func trigger_name(id: String) -> String:
	return TRIGGER_NAMES[trigger(id)]


static func text(id: String) -> String:
	return info(id)["text"]
