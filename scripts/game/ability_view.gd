class_name AbilityView
extends Node2D
## Draws ability zones on the floor (fire trail, acid pool, spore cloud,
## gravity well, riptide current). Reads SimAbilities.zones; never changes them.

var world: SimWorld
var _time: float = 0.0
var _drawn: bool = false  # something is on the floor from the last drawing


func _ready() -> void:
	material = Brush.material()


func _process(delta: float) -> void:
	_time += delta
	var busy: bool = world != null and not world.abilities.zones.is_empty()
	if busy or _drawn:
		queue_redraw()
	_drawn = busy


func _draw() -> void:
	if world == null:
		return
	for z: Dictionary in world.abilities.zones:
		var pos: Vector2 = z["pos"]
		var r: float = z["radius"]
		var life: float = maxf(0.01, z["life"])
		var left: float = float(z["time"]) / life
		var fade: float = clampf(left * 4.0, 0.0, 1.0) * clampf((1.0 - left) * 12.0, 0.0, 1.0)
		var owner: SimBody = world.get_body(z["owner"])
		var accent: Color = CharacterRoster.accent(owner.character_id) if owner != null else Color.WHITE
		match z["kind"]:
			"fire":
				var flick: float = 0.85 + 0.15 * sin(_time * 18.0 + pos.x * 0.05)
				Brush.disc(self, pos, r * flick, Color(1.0, 0.35, 0.05, 0.35 * fade))
				Brush.disc(self, pos, r * 0.55 * flick, Color(1.0, 0.8, 0.2, 0.45 * fade))
			"acid", "leak":
				# Toxic waste: thick neon goo with a dark edge so it reads on any
				# floor or paint colour, bubbles popping, and a hazard-stripe ring
				var big: bool = z["kind"] == "acid"
				var dark := Color(0.06, 0.14, 0.0, 0.85 * fade)
				var goo := Color(0.5, 1.0, 0.05, 0.62 * fade)
				var hot := Color(0.85, 1.0, 0.3, 0.75 * fade)
				for i: int in 5:
					var ang: float = i * 1.26 + pos.x * 0.01
					var off := Vector2(cos(ang), sin(ang)) * r * 0.32
					var rr: float = r * (0.6 + 0.05 * sin(_time * 3.0 + i))
					Brush.disc(self, pos + off, rr + 5.0, dark)
				for i: int in 5:
					var ang2: float = i * 1.26 + pos.x * 0.01
					var off2 := Vector2(cos(ang2), sin(ang2)) * r * 0.32
					Brush.disc(self, pos + off2, r * (0.6 + 0.05 * sin(_time * 3.0 + i)), goo)
				Brush.disc(self, pos, r * 0.38, hot)
				for i: int in (6 if big else 2):
					var bub: float = fmod(_time * 1.4 + i * 0.37 + pos.y * 0.013, 1.0)
					var bp: Vector2 = pos + Vector2.from_angle(i * 2.4 + pos.x) * r * 0.45
					Brush.ring(self, bp, 4.0 + 12.0 * bub, Color(1, 1, 0.8, (1.0 - bub) * fade), 3.0)
				if big:
					_hazard_ring(pos, r + 4.0, 12.0, fade)
			"cloud":
				for i: int in 7:
					var a2: float = i * TAU / 7.0 + _time * 0.3
					Brush.disc(self, pos + Vector2(cos(a2), sin(a2)) * r * 0.45, r * 0.55, Color(0.62, 0.78, 0.45, 0.16 * fade))
				Brush.ring(self, pos, r, Color(0.75, 0.9, 0.5, 0.55 * fade), 3.0)
			"well":
				Brush.disc(self, pos, r, Color(0.3, 0.1, 0.6, 0.18 * fade))
				for i: int in 4:
					var k: float = fmod(_time * 0.8 + i * 0.25, 1.0)
					Brush.ring(self, pos, r * (1.0 - k), Color(accent, 0.6 * fade * k), 4.0)
				Brush.disc(self, pos, 26.0, Color(0.05, 0.0, 0.1, 0.8 * fade))
			"current":
				var dir: Vector2 = z["dir"]
				Brush.disc(self, pos, r, Color(0.15, 0.75, 0.9, 0.18 * fade))
				var shift: float = fmod(_time * 120.0, 40.0) - 20.0
				var tip: Vector2 = pos + dir * (shift + 14.0)
				var side: Vector2 = dir.orthogonal() * 12.0
				Brush.triangle(self, tip, tip - dir * 18.0 + side, tip - dir * 18.0 - side, Color(0.7, 0.95, 1.0, 0.6 * fade))
			"bramble":
				Brush.disc(self, pos, r, Color(0.2, 0.45, 0.12, 0.35 * fade))
				for i: int in 14:
					var a4: float = TAU * i / 14.0
					var d4 := Vector2.from_angle(a4)
					Brush.line(self, pos + d4 * r * 0.55, pos + d4 * (r + 6.0), Color(0.45, 0.75, 0.25, 0.8 * fade), 4.0)
				Brush.ring(self, pos, r, Color(0.35, 0.65, 0.2, 0.9 * fade), 5.0)
			"swarm":
				for i: int in 9:
					var a5: float = _time * 7.0 + i * 0.7
					var off := Vector2(cos(a5), sin(a5 * 1.7)) * r * 0.6
					Brush.disc(self, pos + off, 7.0, Color(1.0, 0.85, 0.1, fade))
					Brush.disc(self, pos + off + Vector2(3, 0), 3.0, Color(0.1, 0.1, 0.1, fade))
			"strike":
				var k: float = 1.0 - left
				Brush.disc(self, pos, r, Color(1.0, 0.2, 0.15, 0.12 + 0.2 * k))
				Brush.ring(self, pos, r, Color(1.0, 0.25, 0.2, 0.9), 5.0)
				Brush.ring(self, pos, r * (1.0 - k), Color(1.0, 0.9, 0.3, 0.9), 4.0)
				Brush.line(self, pos - Vector2(r * 0.4, 0), pos + Vector2(r * 0.4, 0), Color(1, 0.3, 0.2), 4.0)
				Brush.line(self, pos - Vector2(0, r * 0.4), pos + Vector2(0, r * 0.4), Color(1, 0.3, 0.2), 4.0)


## Rotating yellow-and-black hazard stripes: the toxic waste warning sign.
func _hazard_ring(pos: Vector2, radius: float, width: float, fade: float) -> void:
	Brush.ring(self, pos, radius, Color(0.05, 0.05, 0.0, 0.9 * fade), width + 4.0)
	Brush.dashes(self, pos, radius, 10, _time * 0.8, Color(1.0, 0.85, 0.05, 0.95 * fade), width)

