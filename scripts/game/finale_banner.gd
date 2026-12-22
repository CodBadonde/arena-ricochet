class_name FinaleBanner
extends Control
## Film bars and lettering over the end of a match (D-068). The words sit in the
## top and bottom of the screen, clear of the action in the middle.

const BAR: float = 0.1  # share of the screen height

var _word: Label
var _winner: Label
var _hint: Label
var _bars: float = 0.0


func _ready() -> void:
	UiKit.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_word = _line(170, 0.12, 0.34)
	_winner = _line(120, 0.68, 0.88)
	_hint = _line(26, 1.0 - BAR, 1.0)
	_hint.text = "TAP TO CONTINUE"
	_hint.add_theme_color_override("font_color", UiKit.TEXT_DIM)


func _line(font_size: int, top: float, bottom: float) -> Label:
	var l := UiKit.label("", font_size, UiKit.TEXT, maxi(4, font_size / 7))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.anchor_right = 1.0
	l.anchor_top = top
	l.anchor_bottom = bottom
	l.modulate.a = 0.0
	add_child(l)
	return l


## "K.O.!" or "TIME!" as the match ends.
func show_word(text: String, color: Color, hold: float) -> void:
	var tw: Tween = _slam(_word, text, color)
	tw.tween_interval(hold)
	tw.tween_property(_word, "modulate:a", 0.0, 0.25)


## `above` puts the words at the top, for a winner standing low on the screen.
func show_winner(text: String, color: Color, above: bool) -> void:
	if above:
		_word.hide()
		_winner.anchor_top = 0.12
		_winner.anchor_bottom = 0.32
	_winner.add_theme_font_size_override("font_size", UiKit.fit_size(text, 120, size.x * 0.8))
	_slam(_winner, text, color)
	create_tween().tween_property(_hint, "modulate:a", 1.0, 0.4).set_delay(0.5)


func _slam(l: Label, text: String, color: Color) -> Tween:
	l.text = text
	l.add_theme_color_override("font_color", color)
	l.pivot_offset = Vector2(size.x, size.y * (l.anchor_bottom - l.anchor_top)) / 2.0
	l.scale = Vector2(2.4, 2.4)
	var tw: Tween = l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 1.0, 0.1)
	return tw


func _process(delta: float) -> void:
	if _bars < 1.0:
		_bars = move_toward(_bars, 1.0, delta * 4.0)
		queue_redraw()


func _draw() -> void:
	# With reduced motion the camera stays put, so bars could hide the winner
	var h: float = 0.0 if GameSettings.reduced_motion else size.y * BAR * ease(_bars, 0.4)
	draw_rect(Rect2(0, 0, size.x, h), Color.BLACK)
	draw_rect(Rect2(0, size.y - h, size.x, h), Color.BLACK)
