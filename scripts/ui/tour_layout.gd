class_name TourLayout
extends RefCounted
## Where the guided tour's bubble goes (Tour, D-082). On its own so the unit
## checks can try it everywhere on the screen.

const EDGE: float = 24.0  # kept free along the sides of the screen
## Room for the arrow between the bubble and what it points at.
const ARROW_ROOM: float = 96.0


## Where a bubble of `whole` goes for a lit `hole`: [top left corner, direction
## to the target]. Beside it wherever there is room. Something too big for that,
## like a whole list, ends up a little under the bubble; nothing to tap is.
static func spot_for(hole: Rect2, whole: Vector2, view: Vector2) -> Array:
	var most: Vector2 = view - whole - Vector2(EDGE, EDGE)
	if hole.size == Vector2.ZERO:
		return [(view - whole) / 2.0, Vector2.ZERO]
	var c: Vector2 = hole.get_center()
	# Room left above, below, left and right once the bubble and arrow are there
	var spare: Dictionary = {
		Vector2.DOWN: hole.position.y - whole.y - ARROW_ROOM - EDGE,
		Vector2.UP: view.y - hole.end.y - whole.y - ARROW_ROOM - EDGE,
		Vector2.RIGHT: hole.position.x - whole.x - ARROW_ROOM - EDGE,
		Vector2.LEFT: view.x - hole.end.x - whole.x - ARROW_ROOM - EDGE,
	}
	var best: Vector2 = Vector2.ZERO
	for dir: Vector2 in spare:
		if spare[dir] >= 0.0 and (best == Vector2.ZERO or spare[dir] > spare[best]):
			best = dir
	var at: Vector2 = c - whole / 2.0
	match best:
		Vector2.DOWN:
			at.y = hole.position.y - ARROW_ROOM - whole.y
		Vector2.UP:
			at.y = hole.end.y + ARROW_ROOM
		Vector2.RIGHT:
			at.x = hole.position.x - ARROW_ROOM - whole.x
		Vector2.LEFT:
			at.x = hole.end.x + ARROW_ROOM
		_:
			# Too big to sit beside: the corner that hides least of it
			var least: float = INF
			for corner: Vector2 in [Vector2(EDGE, most.y), Vector2(most.x, most.y), Vector2(EDGE, EDGE), Vector2(most.x, EDGE)]:
				var over: Vector2 = Rect2(corner, whole).intersection(hole).size
				if over.x * over.y < least - 1.0:
					least = over.x * over.y
					at = corner
	return [at.clamp(Vector2(EDGE, EDGE), most), best]
