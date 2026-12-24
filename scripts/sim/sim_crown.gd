class_name SimCrown
extends RefCounted
## The crown of Crown Rush (D-097). One crown lies on the floor; the first token
## to touch it carries it and scores for every second it does. A real hit between
## the holder and someone faster hands it over. Part of the simulation: pure
## data, no nodes, so it can run on a server with the rest of SimWorld.

## `from` is who lost it, or null when it was picked up off the floor.
signal taken(body: SimBody, from: SimBody)
## The holder was knocked out with nobody to hand it to.
signal dropped(point: Vector2)

const NOBODY: int = -1

## Body id of the one carrying it, or NOBODY while it lies on the floor.
var holder: int = NOBODY
## Where it lies, or its holder's position.
var position: Vector2
## Seconds the holder can't lose it to another hit, so one crash is one steal.
var guard: float = 0.0

var _world: SimWorld


func _init(world: SimWorld) -> void:
	_world = world
	position = world.layout.bounds.get_center()


func holder_body() -> SimBody:
	return _world.get_body(holder)


## Seconds this body still needs to win on the crown alone.
func time_to_goal(body: SimBody) -> float:
	return maxf(0.0, _world.tuning.crown_goal - body.crown_time)


## Once per physics slice: is anyone rolling over a loose crown?
func pick_up() -> void:
	if holder != NOBODY or _world.finished:
		return
	var reach: float = _world.tuning.crown_radius
	var nearest: SimBody = null
	var nearest_gap: float = INF
	for body: SimBody in _world.bodies:
		if not body.alive:
			continue
		var gap: float = body.position.distance_to(position) - body.radius - reach
		if gap <= 0.0 and gap < nearest_gap:
			nearest = body
			nearest_gap = gap
	if nearest != null:
		_give(nearest, null)


## Two tokens met hard enough to count: `fast` came in quicker than `slow`.
func on_hit(fast: SimBody, slow: SimBody) -> void:
	if holder == slow.id and guard <= 0.0 and not _world.finished:
		_give(fast, slow)


## The holder is out: it goes to whoever did it, or stays where they fell.
func on_out(body: SimBody, by: SimBody) -> void:
	if holder != body.id:
		return
	if by != null and by != body and by.alive:
		_give(by, body)
	else:
		holder = NOBODY
		position = body.position
		dropped.emit(position)


## Once per step while the match runs.
func score(dt: float) -> void:
	guard = maxf(0.0, guard - dt)
	var body: SimBody = holder_body()
	if body != null:
		position = body.position
		body.crown_time += dt


func _give(body: SimBody, from: SimBody) -> void:
	holder = body.id
	position = body.position
	guard = _world.tuning.crown_guard
	if from != null:
		body.crown_steals += 1
	taken.emit(body, from)
