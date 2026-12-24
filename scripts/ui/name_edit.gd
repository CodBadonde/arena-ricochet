class_name NameEdit
extends LineEdit
## Where players type their name (D-094). Says at once when others may not see it,
## and then keeps the name from before. The first time, the player rules come first.

## Under or over the box; says what is wrong.
var hint: Label
var _hint_text: String
var _before: String = ""


func _init(p_hint: Label, height: float = 80.0) -> void:
	hint = p_hint
	_hint_text = hint.text
	name = "NameEdit"
	text = PlayerProfile.data.player_name
	placeholder_text = "YOUR NAME"
	max_length = NetProtocol.NAME_LENGTH
	alignment = HORIZONTAL_ALIGNMENT_CENTER
	custom_minimum_size.y = height
	select_all_on_focus = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_font_size_override("font_size", 38)
	add_theme_stylebox_override("normal", UiKit.box(Color(0, 0, 0, 0.5), 16, Color(UiKit.ACCENT_2, 0.45), 3))
	add_theme_stylebox_override("read_only", UiKit.box(Color(0, 0, 0, 0.5), 16, Color(UiKit.TEXT_DIM, 0.3), 3))
	add_theme_stylebox_override("focus", UiKit.box(Color(0, 0, 0, 0.0), 16, UiKit.ACCENT, 3))
	text_changed.connect(_on_typed)
	text_submitted.connect(func(_t: String) -> void: release_focus())
	focus_entered.connect(_on_focus)
	focus_exited.connect(_on_done)


func _ready() -> void:
	Account.changed.connect(_show_lock)
	_show_lock()


func _show_lock() -> void:
	var until: int = Account.name_locked_until()
	editable = until == 0
	if until > 0:
		text = PlayerProfile.data.player_name
		_say("YOU CAN CHANGE IT FROM %s" % SafetyDesk.date_text(until).to_upper(), false)


func _on_focus() -> void:
	_before = PlayerProfile.data.player_name
	if editable and not RulesPopup.agreed():
		_rules_first.call_deferred()  # letting go of the focus in here crashes the engine


func _rules_first() -> void:
	release_focus()
	RulesPopup.ask(self, func() -> void: grab_focus.call_deferred())


func _on_typed(typed: String) -> void:
	if PlayerProfile.rename(typed):
		_say(_hint_text, false)
	else:
		PlayerProfile.rename(_before)  # not the start of a word that turned out bad
		_say("THAT NAME ISN'T ALLOWED. TRY ANOTHER.", true)


func _on_done() -> void:
	text = PlayerProfile.data.player_name
	if editable:
		_say(_hint_text, false)


func _say(what: String, bad: bool) -> void:
	hint.text = what
	hint.add_theme_color_override("font_color", UiKit.DANGER if bad else UiKit.TEXT_DIM)
