class_name InsightsAsk
extends Control
## Asks once, before the first screen, if the game may send crash reports and play
## counts (D-096). Both answers look the same on purpose: players can be 13, so
## nothing here may push them to say yes.

signal answered(yes: bool)

const POINTS: Array[String] = [
	"If something breaks: what went wrong, on which screen, and your phone's model",
	"Simple counts, such as battles played, minutes and tutorial steps",
]

var _done: bool = false


func _enter_tree() -> void:
	add_to_group("popup")


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	add_child(UiKit.dim_layer(0.9))
	var margin: MarginContainer = UiKit.safe_margin()
	add_child(margin)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 60)
	margin.add_child(row)

	var coach := TextureRect.new()
	coach.texture = GameArt.ui("coach")
	coach.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coach.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coach.custom_minimum_size = Vector2(480, 460)
	coach.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(coach)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 22)
	col.custom_minimum_size.x = 980
	row.add_child(col)
	_text(col, "HELP US FIX THE GAME?", 52, UiKit.ACCENT)
	_text(col, "If you say yes, the game sends us:", 32, UiKit.TEXT)
	for point: String in POINTS:
		_text(col, "•  " + point, 32, UiKit.TEXT)
	_text(col, "Never your name or your account, and never for adverts. The game plays the same either way. You can change this in Settings.", 26, UiKit.TEXT_DIM)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 24)
	var no: Button = UiKit.button("NO THANKS", _answer.bind(false), 400)
	no.name = "No"
	buttons.add_child(no)
	var yes: Button = UiKit.button("YES, SEND IT", _answer.bind(true), 400)
	yes.name = "Yes"
	buttons.add_child(yes)
	col.add_child(buttons)
	UiKit.animate_in(row, 0.0, Vector2(0, 50), 0.35)


func _text(col: VBoxContainer, text: String, size_px: int, color: Color) -> void:
	var l: Label = UiKit.label(text, size_px, color, 6)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(l)


## The back button is no answer.
func handle_back() -> void:
	pass


func _answer(yes: bool) -> void:
	if _done:
		return
	_done = true
	answered.emit(yes)
	queue_free()
