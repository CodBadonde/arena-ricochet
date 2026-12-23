class_name RerollPopup
extends Control
## Asks before a daily challenge is swapped (D-076): there is only one re-roll a
## day, so a stray tap must not spend it.

## `swapped` is true when the player chose RE-ROLL and got a new challenge.
signal closed(swapped: bool)

var _index: int
var _challenge: Dictionary
var _day: String


func _init(index: int) -> void:
	_index = index
	_challenge = PlayerProfile.data.daily[index]
	_day = PlayerProfile.data.day


func _enter_tree() -> void:
	add_to_group("popup")


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UiKit.dim_layer(0.9))
	var center := CenterContainer.new()
	UiKit.full_rect(center)
	add_child(center)
	var card: PanelContainer = UiKit.framed_card()
	card.custom_minimum_size.x = 1040
	center.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 22)
	card.add_child(col)

	var def: Dictionary = EconomyCatalog.challenge(_challenge["id"])
	_text(col, "RE-ROLL THIS CHALLENGE?", 52, UiKit.ACCENT)
	_text(col, String(def["text"]), 38, UiKit.TEXT)
	if int(_challenge["progress"]) > 0:
		_text(col, "You'll lose your progress on it: %s / %s" % [
			UiKit.thousands(int(_challenge["progress"])), UiKit.thousands(int(def["target"]))], 28, UiKit.ACCENT_2)
	var limit: int = EconomyCatalog.FREE_REROLLS_PER_DAY
	_text(col, "You only have %d re-roll%s per day. It swaps this challenge for a new one and leaves the others alone." % [
		limit, "" if limit == 1 else "s"], 30, UiKit.TEXT)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 28)
	col.add_child(buttons)
	var back: Button = UiKit.with_sound(UiKit.button("BACK", handle_back, 340), "ui_back")
	back.name = "Back"
	back.custom_minimum_size.y = 112
	buttons.add_child(back)
	var swap: Button = UiKit.primary_button("RE-ROLL", _swap, 440, UiKit.GOOD)
	swap.name = "Swap"
	buttons.add_child(swap)
	UiKit.animate_in(card, 0.0, Vector2(0, 50), 0.3)


func _text(col: VBoxContainer, text: String, size_px: int, color: Color) -> void:
	var l: Label = UiKit.label(text, size_px, color, 6)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(l)


func _swap() -> void:
	if is_queued_for_deletion():
		return
	# Left open past midnight, this challenge is gone: don't swap one of today's
	PlayerProfile.refresh()
	var p: PlayerProgress = PlayerProfile.data
	var still_there: bool = p.day == _day and p.daily[_index]["id"] == _challenge["id"]
	_close(still_there and PlayerProfile.reroll(_index))


func handle_back() -> void:
	_close(false)


func _close(swapped: bool) -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	closed.emit(swapped)
