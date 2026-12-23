class_name LoadingScreen
extends Control
## First thing after the boot splash (D-040): Conor's key art filling the whole
## screen with the logo, a loading bar and a tip, while the art the menus need
## loads in the background. It is the same picture as the boot splash, in the
## same place, so the hand-over is seamless.

signal finished

## Shown at least this long, so the art can be enjoyed on fast phones.
const MIN_TIME: float = 3.0
## Longest wait for a returning player's progress on a new phone (D-088).
const MAX_RESTORE_TIME: float = 12.0
## Where the logo sits on the key art (fractions; matches tools/art/import_emotes.py).
const LOGO_POS := Vector2(0.045, 0.15)
const LOGO_W: float = 0.29
const TIPS: Array[String] = [
	"Fast, head-on hits do the most damage.",
	"The aim line shows your first bounce. Use the walls!",
	"Dealing damage charges your ability faster.",
	"You can use your ability while you are still aiming.",
	"In Paint Capture, the most floor wins. Keep moving!",
	"Your 1st, 3rd and 6th wins each day earn a free Drop.",
	"Heavy heroes shove. Light heroes fly.",
	"Tap the face button in a match to send an emote.",
]

var _paths: Array[String] = []
var _loaded: int = 0
var _shown: float = 0.0
var _t: float = 0.0
var _done: bool = false
var _tip: String = ""
var _key: Texture2D
var _logo: Texture2D


func _ready() -> void:
	UiKit.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_key = GameArt.ui("key_art")
	_logo = GameArt.ui("logo")
	_tip = TIPS[randi() % TIPS.size()]
	_paths = GameArt.preload_paths()
	for p: String in _paths:
		ResourceLoader.load_threaded_request(p)


func _process(delta: float) -> void:
	_t += delta
	# Collect what the loader threads have finished
	while _loaded < _paths.size():
		var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(_paths[_loaded])
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			break
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			GameArt.keep(_paths[_loaded], ResourceLoader.load_threaded_get(_paths[_loaded]))
		_loaded += 1
	var real: float = float(_loaded) / maxf(1.0, _paths.size())
	_shown = move_toward(_shown, minf(real, _t / MIN_TIME), delta * 1.5)
	queue_redraw()
	var restoring: bool = Account.is_restoring() and _t < MAX_RESTORE_TIME
	if restoring:
		_tip = "Looking for your progress…"
	if not _done and not restoring and _loaded >= _paths.size() and _t >= MIN_TIME and _shown >= 0.999:
		_done = true
		finished.emit()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("0a0d14"))
	if _key != null:
		var k: float = maxf(size.x / _key.get_width(), size.y / _key.get_height())
		var full: Vector2 = _key.get_size() * k
		var at: Vector2 = (size - full) / 2.0
		draw_texture_rect(_key, Rect2(at, full), false)
		if _logo != null:
			var w: float = full.x * LOGO_W
			draw_texture_rect(_logo, Rect2(at + full * LOGO_POS, Vector2(w, w * _logo.get_height() / _logo.get_width())), false)
	# Soft dark foot so the bar and tip read on any part of the art
	var foot: float = 230.0
	var fade_in: float = clampf(_t / 0.4, 0.0, 1.0)
	draw_polygon(PackedVector2Array([Vector2(0, size.y - foot), Vector2(size.x, size.y - foot), size, Vector2(0, size.y)]),
		PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.85 * fade_in), Color(0, 0, 0, 0.85 * fade_in)]))
	var font: Font = UiKit.font()
	var bar := Rect2(size.x * 0.25, size.y - 82.0, size.x * 0.5, 22.0)
	draw_style_box(UiKit.box(Color(0, 0, 0, 0.7 * fade_in), 11, Color(1, 1, 1, 0.35 * fade_in), 2), bar)
	var fill := Rect2(bar.position + Vector2(4, 4), Vector2(maxf(14.0, (bar.size.x - 8.0) * _shown), bar.size.y - 8.0))
	draw_style_box(UiKit.box(Color(UiKit.ACCENT, fade_in), 7, Color.TRANSPARENT, 0), fill)
	var y: float = bar.position.y - 26.0
	draw_string_outline(font, Vector2(0, y), _tip, HORIZONTAL_ALIGNMENT_CENTER, size.x, 32, 8, Color(0, 0, 0, 0.8 * fade_in))
	draw_string(font, Vector2(0, y), _tip, HORIZONTAL_ALIGNMENT_CENTER, size.x, 32, Color(UiKit.TEXT, fade_in))
