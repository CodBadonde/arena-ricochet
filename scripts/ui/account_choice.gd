class_name AccountChoice
extends Control
## Two saves side by side, this phone's and the account's, and the player picks
## which to keep (D-057). Used when both were played apart, and before a code
## replaces what is on this phone.

## True for the account's save, false for this phone's. Not sent if closed.
signal picked(online: bool)

var _online: Dictionary
var _recovering: bool


## `info` is {"save", "saved_at"} from the server. With `recovering`, the choice
## is to take that save or leave everything as it is.
func _init(info: Dictionary, recovering: bool = false) -> void:
	_online = info
	_recovering = recovering


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	add_child(UiKit.dim_layer(0.99))
	var center := CenterContainer.new()
	UiKit.full_rect(center)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 22)
	center.add_child(box)
	_line(box, "ACCOUNT FOUND" if _recovering else "WHICH PROGRESS DO YOU WANT TO KEEP?", 50, UiKit.ACCENT)
	_line(box, "Using it replaces the progress on this phone." if _recovering
		else "Your Google Play account already has progress from another phone. The one you don't keep is replaced." if _online.has("key")
		else "This phone and your account were played separately. The other one will be replaced.", 28, UiKit.TEXT)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 40)
	box.add_child(row)
	row.add_child(_card("THIS PHONE", SaveData.headline(Account.local_save()), "What you have here now", "CANCEL" if _recovering else "KEEP THIS PHONE", false))
	row.add_child(_card("ACCOUNT", SaveData.headline(SaveData.clean(_online["save"])), "Saved %s" % AccountPopup.ago(int(_online["saved_at"])),
		"USE ACCOUNT", true))


func _card(title: String, h: Dictionary, when: String, action: String, online: bool) -> Control:
	var card: PanelContainer = UiKit.framed_card(UiKit.ACCENT_2 if online else UiKit.ACCENT)
	card.custom_minimum_size.x = 620
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)
	_line(box, title, 40, UiKit.ACCENT_2 if online else UiKit.ACCENT)
	_line(box, when, 24, UiKit.TEXT_DIM)
	_line(box, "LEVEL %d" % h["level"], 46, UiKit.TEXT)
	_line(box, "%d heroes  •  %s wins" % [h["fighters"], UiKit.thousands(h["wins"])], 30, UiKit.TEXT)
	_line(box, "%s Trophies" % UiKit.thousands(h["trophies"]), 30, UiKit.TEXT)
	_line(box, "%s Coins  •  %s Gems" % [UiKit.thousands(h["coins"]), UiKit.thousands(h["gems"])], 30, UiKit.TEXT)
	var b: Button = UiKit.primary_button(action, _pick.bind(online), 520, UiKit.GOOD) if online or not _recovering \
		else UiKit.button(action, handle_back, 520)
	b.name = "UseAccount" if online else "UsePhone"
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.size_flags_vertical = Control.SIZE_SHRINK_END | Control.SIZE_EXPAND
	box.add_child(b)
	return card


func _pick(online: bool) -> void:
	queue_free()
	if _recovering:
		picked.emit(online)
	else:
		Account.choose(online)


func _enter_tree() -> void:
	add_to_group("popup")


## Deciding later is fine: nothing is replaced (see Account.choice_put_off).
func handle_back() -> void:
	Account.choice_put_off = Account.choice_put_off or not _recovering
	queue_free()


func _line(box: VBoxContainer, text: String, size_px: int, color: Color) -> void:
	var l := UiKit.label(text, size_px, color, 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
