class_name ReminderAsk
extends Control
## Asks to turn notifications on, on the title screen after the first battle
## (D-065, D-069). TURN ON brings up Android's own question, which can only be shown
## twice, so NOT NOW here keeps it for later.

signal closed

var _waiting: bool = false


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
	coach.custom_minimum_size = Vector2(560, 540)
	coach.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(coach)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 22)
	col.custom_minimum_size.x = 900
	row.add_child(col)
	var gifts: bool = PlayerProfile.data.gifts_left()
	_text(col, "DON'T MISS YOUR NEXT GIFT" if gifts else "DON'T MISS NEW CHALLENGES", 52, UiKit.ACCENT)
	_text(col, "Turn on notifications and I'll tell you when:", 32, UiKit.TEXT)
	var lines: Array[String] = ["Your daily challenges have reset", "New heroes are free to try", "A season is about to end"]
	if gifts:
		lines.push_front("Your next daily gift is ready")
	for line: String in lines:
		_text(col, "•  " + line, 34, UiKit.TEXT)
	_text(col, "One a day at most, and only on days you haven't played. You can change this in Settings.", 26, UiKit.TEXT_DIM)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 24)
	var later: Button = UiKit.with_sound(UiKit.button("NOT NOW", handle_back, 300), "ui_back")
	later.name = "NotNow"
	buttons.add_child(later)
	var on: Button = UiKit.primary_button("TURN ON", _turn_on, 460, UiKit.GOOD)
	on.name = "TurnOn"
	buttons.add_child(on)
	col.add_child(buttons)
	UiKit.animate_in(row, 0.0, Vector2(0, 50), 0.35)
	Reminders.note_asked()


func _text(col: VBoxContainer, text: String, size_px: int, color: Color) -> void:
	var l: Label = UiKit.label(text, size_px, color, 6)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(l)


func _turn_on() -> void:
	if _waiting:
		return
	_waiting = true
	Reminders.changed.connect(_close, CONNECT_ONE_SHOT)
	Reminders.ask_permission()


func handle_back() -> void:
	if not _waiting:
		_close()


func _close() -> void:
	closed.emit()
	queue_free()
