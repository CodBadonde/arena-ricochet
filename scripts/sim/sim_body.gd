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
var placement: int = 0


func speed() -> float:
	return velocity.length()


func health_ratio() -> float:
	return clampf(health / max_health, 0.0, 1.0)
