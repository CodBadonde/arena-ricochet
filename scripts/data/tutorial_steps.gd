class_name TutorialSteps
extends RefCounted
## The first-launch tutorial's lesson plan (D-038, D-069): which step the player is on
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
## A wall hit slower than this is a nudge, not a bounce.
const MIN_BOUNCE_SPEED: float = 250.0
## At the last step the dummy starts with at most this share of its health,
## and the player is topped up whenever they fall below PLAYER_FLOOR.
const DUMMY_FINAL_HEALTH: float = 0.5
const PLAYER_FLOOR: float = 0.35
const PLAYER_REFILL: float = 0.7
## The first battle: the other starter heroes, on Easy, with this share of their
## health. An Easy bot in the player's seat wins about 85% of these, a Normal one nearly all.
const FIRST_BATTLE_HEALTH: float = 0.5

## "goal" is the short line that stays up once the card is closed.
const STEPS: Array[Dictionary] = [
	{
		"id": "aim",
		"title": "AIM & LAUNCH",
		"goal": "PULL BACK AND LET GO",
		"text": "Touch anywhere and pull back like a slingshot. Pull further for more power. Let go to launch!",
	},
	{
		"id": "bounce",
		"title": "BOUNCE OFF WALLS",
		"goal": "LAUNCH INTO A WALL",
		"text": "Walls and stone bounce you around. Once you stop, launch into a wall: the aim line shows the bounce.",
	},
	{
		"id": "hit",
		"title": "SMASH THE DUMMY",
		"goal": "RAM THE DUMMY",
		"text": "Ram the dummy. Wait for the ring around you to fill: a settled launch hits much harder than a rushed one.",
	},
	{
		"id": "ability",
		"title": "USE YOUR ABILITY",
		"goal": "TAP THE ROUND BUTTON",
		"text": "%s is charged: tap the round button. %s.",
	},
	{
		"id": "win",
		"title": "LAST ONE STANDING",
		"goal": "KNOCK OUT THE DUMMY",
		"text": "The dummy fights back once you close this. Knock it out to win!",
	},
]

var index: int = 0
var skip_ability: bool = false
var _launched: bool = false
var _damage: float = 0.0


func _init(abilities_on: bool = true) -> void:
	skip_ability = not abilities_on


## The practice opponent: never the same character as the player.
static func dummy_for(player_character: String) -> String:
	return "rammer" if player_character == "robo" else "robo"


static func first_opponents(player_character: String) -> Array[String]:
	var out: Array[String] = EconomyCatalog.STARTERS.filter(func(id: String) -> bool: return id != player_character)
	return out.slice(0, 3)


func done() -> bool:
	return index >= STEPS.size()


func current() -> Dictionary:
	return {} if done() else STEPS[index]


## The current lesson, about the ability of the hero being played.
func text(character_id: String) -> String:
	var out: String = current().get("text", "")
	if current_id() == "ability":
		var about: String = CharacterAbility.text(character_id).get_slice(". ", 0).trim_suffix(".")
		return out % [CharacterAbility.display_name(character_id), about]
	return out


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
## damage the player dealt), "ability" or "won". Returns true when it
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
	if skip_ability and current_id() == "ability":
		index += 1


func _ability_index() -> int:
	for i: int in STEPS.size():
		if STEPS[i]["id"] == "ability":
			return i
	return -1
