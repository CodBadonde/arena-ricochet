class_name RedDot
extends Control
## The little red dot on the corner of anything that needs attention (D-064).
## `RedDot.put(button, func() -> bool: ...)` adds one that appears and goes by
## itself as the player's progress or account changes. What counts: Attention.

const RADIUS: float = 15.0
const RIM: float = 3.5
const COLOR: Color = Color("e8232f")

var _needed: Callable
var _corner: Vector2  # from the top right corner of the parent, inwards


func _init(needed: Callable, corner: Vector2) -> void:
	_needed = needed
	_corner = corner


## Works on buttons, and on cards that lay out their children. Leave out
## `needed` for a dot that stays as long as `on` does.
static func put(on: Control, needed: Callable = Callable(), corner: Vector2 = Vector2(8, 8)) -> RedDot:
	var dot := RedDot.new(needed, corner)
	dot.name = "RedDot"
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.full_rect(dot)
	on.add_child(dot)
	return dot


func _ready() -> void:
	if _needed.is_valid():
		PlayerProfile.changed.connect(refresh)
		Account.changed.connect(refresh)
	refresh()


func refresh() -> void:
	visible = not _needed.is_valid() or bool(_needed.call())


func _draw() -> void:
	var at := Vector2(size.x - _corner.x, _corner.y)
	draw_circle(at + Vector2(0, 2), RADIUS + RIM + 1.5, Color(0, 0, 0, 0.45), true, -1.0, true)
	draw_circle(at, RADIUS + RIM, Color.WHITE, true, -1.0, true)
	draw_circle(at, RADIUS, COLOR, true, -1.0, true)
