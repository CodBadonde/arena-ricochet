class_name TokenFace
extends RefCounted
## Which expression a token shows right now (D-041). Pure rules with no nodes,
## so they can be tested; TokenView draws the result.
## Art: assets/token_faces/<character>.webp, a strip of six whole tokens in this
## order, cut from Conor's sheets by tools/art/import_token_sheets.py. Fighters
## without one keep their single painted token.

## Radius of the token's round body as a share of half a cell. The importer scales
## every fighter to this; horns, spikes and fuses stick out past it.
const BODY_FILL: float = 0.84
## Radius of the middle that stays upright while the ring spins, as a share of the
## body. It runs along the painted inner rim, which is round, so the cut is hidden.
const FACE_RADIUS: float = 0.663
const FACE_RADII: Dictionary = {"boom": 0.64, "champ": 0.64, "hive": 0.72, "wizard": 0.71}
## Hats, swords or handlebars cross the rim here, so the whole token spins as one.
const SPINS_WHOLE: Array[String] = ["spore", "draco", "jester", "shogun", "knight", "chilli", "biker"]

const NORMAL: int = 0
const LAUNCH: int = 1
const HIT: int = 2
const HURT: int = 3
const LOW: int = 4
const KO: int = 5
const COUNT: int = 6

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

var _reaction: int = NORMAL
var _left: float = 0.0
var _since_won_hit: float = 1000.0
var _out: bool = false


## A collision: what this token dealt and what it took.
func on_hit(dealt: float, taken: float) -> void:
	if maxf(dealt, taken) < MIN_DAMAGE:
		return
	if dealt >= taken * WON_HIT_RATIO:
		_since_won_hit = 0.0
		_react(HIT, HIT_TIME)
	else:
		_react(HURT, HURT_TIME)


## Health went down for any reason (abilities, burning, online snapshots).
func on_damage(amount: float) -> void:
	if amount >= MIN_DAMAGE and _since_won_hit > SAME_HIT_WINDOW:
		_react(HURT, HURT_TIME)


func on_launched() -> void:
	_react(LAUNCH, LAUNCH_TIME)


func on_won() -> void:
	_react(HIT, WIN_TIME)


func on_eliminated() -> void:
	_out = true


func update(delta: float) -> void:
	_since_won_hit += delta
	_left = maxf(0.0, _left - delta)
	if _left <= 0.0:
		_reaction = NORMAL


func current(health_ratio: float, aiming: bool) -> int:
	if _out:
		return KO
	if _reaction != NORMAL:
		return _reaction
	if aiming:
		return LAUNCH
	return LOW if health_ratio < LOW_HEALTH else NORMAL


## Which part of a strip texture holds expression `index`.
static func region(strip_size: Vector2, index: int) -> Rect2:
	var w: float = strip_size.x / COUNT
	return Rect2(w * index, 0.0, w, strip_size.y)


## The round body in expression `index`, without the margin around it.
static func body_region(strip_size: Vector2, index: int) -> Rect2:
	var cell: Rect2 = region(strip_size, index)
	return cell.grow(-cell.size.x * (1.0 - BODY_FILL) / 2.0)


func _react(face: int, seconds: float) -> void:
	_reaction = face
	_left = seconds
