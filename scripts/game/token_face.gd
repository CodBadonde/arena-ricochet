class_name TokenFace
extends RefCounted
## Which expression a token shows right now (D-041). Pure rules with no nodes,
## so they can be tested; TokenView draws the result.
## Switched off for now: Conor is making new token art. A fighter's expressions
## turn on when assets/token_faces/<character>.webp exists, a strip of discs in
## the order below.

const NONE: int = -1  # the painted token as it is
const LAUGH: int = 0
const ANGRY: int = 1
const CRY: int = 2
const SHOCK: int = 3
const COUNT: int = 4

## Seconds each reaction stays on the token.
const LAUNCH_TIME: float = 0.7
const HIT_TIME: float = 1.0
const HURT_TIME: float = 0.9
const WIN_TIME: float = 6.0
## Below this share of health the token looks worried whenever nothing else happens.
const LOW_HEALTH: float = 0.3
## Smallest damage (health points) worth a reaction, so poison ticks don't flicker.
const MIN_DAMAGE: float = 1.5
## The fighter dealing at least this many times the damage they took "won" the hit.
const WON_HIT_RATIO: float = 1.15
## Damage seen this soon after winning a hit belongs to that same hit.
const SAME_HIT_WINDOW: float = 0.25

var _reaction: int = NONE
var _left: float = 0.0
var _since_won_hit: float = 1000.0
var _out: bool = false


## A collision: what this token dealt and what it took.
func on_hit(dealt: float, taken: float) -> void:
	if maxf(dealt, taken) < MIN_DAMAGE:
		return
	if dealt >= taken * WON_HIT_RATIO:
		_since_won_hit = 0.0
		_react(LAUGH, HIT_TIME)
	else:
		_react(SHOCK, HURT_TIME)


## Health went down for any reason (abilities, burning, online snapshots).
func on_damage(amount: float) -> void:
	if amount >= MIN_DAMAGE and _since_won_hit > SAME_HIT_WINDOW:
		_react(SHOCK, HURT_TIME)


func on_launched() -> void:
	_react(ANGRY, LAUNCH_TIME)


func on_won() -> void:
	_react(LAUGH, WIN_TIME)


func on_eliminated() -> void:
	_out = true


func update(delta: float) -> void:
	_since_won_hit += delta
	_left = maxf(0.0, _left - delta)
	if _left <= 0.0:
		_reaction = NONE


func current(health_ratio: float, aiming: bool) -> int:
	if _out:
		return SHOCK
	if _reaction != NONE:
		return _reaction
	if aiming:
		return ANGRY
	return CRY if health_ratio < LOW_HEALTH else NONE


## Which part of a strip texture holds expression `index`.
static func region(strip_size: Vector2, index: int) -> Rect2:
	var w: float = strip_size.x / COUNT
	return Rect2(w * index, 0.0, w, strip_size.y)


func _react(face: int, seconds: float) -> void:
	_reaction = face
	_left = seconds
