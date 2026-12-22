class_name TutorialSteps
extends RefCounted
## The first-launch tutorial's lesson plan (D-038): which step the player is on
## and which game event finishes it. Pure data and rules, so it can be tested
## headless; TutorialCoach shows it and feeds it events from the match.

## The tutorial always uses this arena: open floor, a stone ring to bounce off.
const ARENA: String = "stone_ruins"
## Spawn points in that arena: bottom-left for the player, bottom-middle for the
## dummy, so the first shot has a clear straight line (the stone ring is above).
const PLAYER_SPAWN: int = 7
const DUMMY_SPAWN: int = 1
## Display name over the practice opponent.
const DUMMY_NAME: String = "DUMMY"
## Damage the player must deal in the "hit" step (a gentle tap does ~1).
const HIT_DAMAGE: float = 3.0
## Seconds of sweeping that finish the "sweep" step.
const SWEEP_SECONDS: float = 0.4
## A wall hit slower than this is a nudge, not a bounce.
const MIN_BOUNCE_SPEED: float = 250.0
## At the last step the dummy starts with at most this share of its health,
## and the player is topped up whenever they fall below PLAYER_FLOOR.
const DUMMY_FINAL_HEALTH: float = 0.5
const PLAYER_FLOOR: float = 0.35
const PLAYER_REFILL: float = 0.7

const STEPS: Array[Dictionary] = [
	{
		"id": "aim",
		"title": "AIM & LAUNCH",
		"text": "Touch anywhere and pull back like a slingshot. Pull further for more power. Let go to launch!",
	},
	{
		"id": "bounce",
		"title": "BOUNCE OFF WALLS",
		"text": "Walls and stone bounce you around. Once you stop, launch into a wall: the aim line shows the bounce.",
	},
	{
		"id": "sweep",
		"title": "SWEEP LIKE CURLING",
		"text": "Hold the SWEEP button with your other thumb, then launch. While you hold it your token keeps its speed, so it goes further and hits harder.",
	},
	{
		"id": "hit",
		"title": "SMASH THE DUMMY",
		"text": "Ram the dummy. Wait for the ring around you to fill: a settled launch hits much harder than a rushed one.",
	},
	{
		"id": "ability",
		"title": "USE YOUR ABILITY",
		"text": "Your ability is charged: tap the round button. Some fire at once, some power up your next launch. It recharges, faster when you deal damage.",
	},
	{
		"id": "win",
		"title": "LAST ONE STANDING",
		"text": "The dummy fights back now. Knock it out to win the match!",
	},
]

var index: int = 0
var skip_ability: bool = false
var _launched: bool = false
var _damage: float = 0.0
var _swept: float = 0.0


func _init(abilities_on: bool = true) -> void:
	skip_ability = not abilities_on


## The practice opponent: never the same character as the player.
static func dummy_for(player_character: String) -> String:
	return "rammer" if player_character == "robo" else "robo"


func done() -> bool:
	return index >= STEPS.size()


func current() -> Dictionary:
	return {} if done() else STEPS[index]


func current_id() -> String:
	return String(current().get("id", ""))


## Steps the player will actually see (the ability step is left out when abilities are off).
func total() -> int:
	return STEPS.size() - (1 if skip_ability else 0)


## 1-based number of the current step as the player counts them.
func number() -> int:
	var n: int = index + 1
	if skip_ability and index > _ability_index():
		n -= 1
	return mini(n, total())


## Feed a game event: "launch", "wall" (value = speed), "damage" (value =
## damage the player dealt), "ability", "sweep" (value = seconds swept) or "won". Returns true when it
## finished the current step.
func notify(event: String, value: float = 0.0) -> bool:
	var ok: bool = false
	match current_id():
		"aim":
			ok = event == "launch"
		"bounce":
			if event == "launch":
				_launched = true
			ok = event == "wall" and _launched and value >= MIN_BOUNCE_SPEED
		"sweep":
			if event == "sweep":
				_swept += value
			ok = _swept >= SWEEP_SECONDS
		"hit":
			if event == "damage":
				_damage += value
			ok = _damage >= HIT_DAMAGE
		"ability":
			ok = event == "ability"
		"win":
			ok = event == "won"
	if ok:
		_advance()
	return ok


func _advance() -> void:
	index += 1
	_launched = false
	_damage = 0.0
	_swept = 0.0
	if skip_ability and current_id() == "ability":
		index += 1


func _ability_index() -> int:
	for i: int in STEPS.size():
		if STEPS[i]["id"] == "ability":
			return i
	return -1
