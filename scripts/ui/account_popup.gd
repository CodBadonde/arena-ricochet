class_name AccountPopup
extends Control
## The account screen, opened from Settings (D-057): whether progress is saved
## online, the recovery code, moving to this phone with a code, and deleting
## the account.

enum Page { MAIN, ENTER_CODE, NEW_CODE, DELETE }

var _box: VBoxContainer
var _page: Page = Page.MAIN
var _show_code: bool = false
var _message: String = ""
var _busy: bool = false
var _typed: String = ""


## One line on where the player's progress is kept.
static func status_line() -> String:
	match Account.state:
		Account.State.NO_SERVER:
			return "Progress is saved on this phone. Online saving isn't switched on yet."
		Account.State.OFF:
			return "Progress is saved on this phone only."
		Account.State.CHOICE:
			return "This phone and your account have different progress."
		Account.State.UPDATE:
			return "Your account was saved by a newer version. Update the game."
		Account.State.SAVED:
			return "Progress saved online %s." % ago(Account.saved_at())
	return "Waiting for a connection. Your progress is safe on this phone."


static func ago(unix: int) -> String:
	var s: int = int(Time.get_unix_time_from_system()) - unix
	if s < 120:
		return "just now"
	if s < 7200:
		return "%d minutes ago" % (s / 60)
	if s < 172800:
		return "%d hours ago" % (s / 3600)
	return "%d days ago" % (s / 86400)


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	add_child(UiKit.dim_layer(0.99))
	var margin: MarginContainer = UiKit.safe_margin()
	add_child(margin)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 20)
	margin.add_child(_box)
	Account.changed.connect(_on_account_changed)
	_build()


func _on_account_changed() -> void:
	if _page != Page.ENTER_CODE:  # don't rebuild under the keyboard
		_build()


func _enter_tree() -> void:
	add_to_group("popup")


func handle_back() -> void:
	if _busy:
		return
	if _page != Page.MAIN:
		_go(Page.MAIN)
	else:
		queue_free()


func _go(page: Page, message: String = "") -> void:
	_page = page
	_message = message
	_build()


func _build() -> void:
	for c: Node in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	# The keyboard covers the lower half while a code is typed
	_box.alignment = BoxContainer.ALIGNMENT_BEGIN if _page == Page.ENTER_CODE else BoxContainer.ALIGNMENT_CENTER
	_text("ACCOUNT", 54, UiKit.ACCENT)
	match _page:
		Page.MAIN:
			_build_main()
		Page.ENTER_CODE:
			_build_enter()
		Page.NEW_CODE:
			_text("Your old code stops working, and every other phone is signed out of this account.", 32)
			_buttons([UiKit.button("BACK", handle_back, 300), _named("Confirm", UiKit.primary_button("MAKE A NEW CODE", func() -> void:
				Account.change_code()
				_show_code = true
				_go(Page.MAIN), 560))])
		Page.DELETE:
			_text("This deletes the progress saved online for good, and your code and Google Play link stop working.\nThe progress on this phone stays.", 32)
			_buttons([UiKit.button("BACK", handle_back, 300), _named("Confirm", UiKit.primary_button("DELETE ACCOUNT", _delete, 560, UiKit.DANGER))])
	if _message != "":
		_text(_message, 30, UiKit.ACCENT)
	if _busy:
		for b: Node in _box.find_children("*", "Button", true, false):
			(b as Button).disabled = true


func _build_main() -> void:
	_text(status_line(), 32)
	match Account.state:
		Account.State.NO_SERVER:
			_buttons([_close_button()])
			return
		Account.State.OFF:
			match Account.off_reason():
				"signed_out":
					_text("This phone was signed out, because a new code was made or the account is on too many phones.", 28, UiKit.TEXT_DIM)
				"gone":
					_text("The account was deleted.", 28, UiKit.TEXT_DIM)
			_buttons([_named("TurnOn", UiKit.primary_button("SAVE ONLINE", Account.turn_on, 460, UiKit.GOOD)), _enter_button()])
			_buttons([_close_button()])
			return
		Account.State.CHOICE:
			_buttons([_named("Choose", UiKit.primary_button("CHOOSE", func() -> void: add_child(AccountChoice.new(Account.choice)), 460, UiKit.GOOD))])
	_build_google()
	if Account.tag() != "":
		_text("PLAYER ID  " + AccountProtocol.pretty_tag(Account.tag()), 26, UiKit.TEXT_DIM)
	if Account.code() != "":
		_text("YOUR CODE", 28, UiKit.ACCENT_2)
		var code := _text(AccountProtocol.pretty_code(Account.code()) if _show_code else "••••-••••-••••-••••", 64)
		code.name = "Code"
		_text("Write it down. It brings your progress back on a new phone.\nKeep it private: anyone with the code can use your account.", 28, UiKit.TEXT_DIM)
		var show_it: Button = _named("Show", UiKit.button("HIDE CODE" if _show_code else "SHOW CODE", func() -> void:
			_show_code = not _show_code
			_go(Page.MAIN), 340))
		var copy: Button = _named("Copy", UiKit.button("COPY", func() -> void:
			DisplayServer.clipboard_set(AccountProtocol.pretty_code(Account.code()))
			_go(Page.MAIN, "Code copied."), 240))
		_buttons([show_it, copy, _named("NewCode", UiKit.button("NEW CODE", _go.bind(Page.NEW_CODE), 320))])
	elif Account.is_code_unknown():
		_text("Google Play brought your progress to this phone.\nWant a code as a backup? A new one replaces the old code and signs out your other phones.", 28, UiKit.TEXT_DIM)
		_buttons([_named("NewCode", UiKit.button("MAKE A CODE", _go.bind(Page.NEW_CODE), 380))])
	elif Account.is_changing_code():
		_text("Making your new code. This needs an internet connection.", 28, UiKit.TEXT_DIM)
	_buttons([_enter_button(), _named("Delete", UiKit.button("DELETE ACCOUNT", _go.bind(Page.DELETE), 420)), _close_button()])


## Google Play: linked, or a button to link it (D-088). Nothing on phones without it.
func _build_google() -> void:
	if Account.has_google():
		_text("Linked to Google Play. On a new phone, your progress comes back by itself.", 28, UiKit.GOOD)
		return
	if not Account.can_link_google():
		return
	var other: bool = Account.google_problem == AccountProtocol.OTHER_GOOGLE
	var note: String = "Link Google Play and your progress comes back by itself on a new phone."
	if Account.is_linking_google():
		note = "Asking Google Play…"
	elif other:
		note = "This account is linked to a different Google Play account than the one on this phone."
	elif Account.google_problem != "":
		note = "Google Play couldn't confirm who you are. Try again later. Your progress is safe."
	_text(note, 28, UiKit.TEXT_DIM)
	var link: Button = UiKit.primary_button("LINK THIS ONE INSTEAD" if other else "LINK GOOGLE PLAY", Account.link_google.bind(other), 660 if other else 560)
	link.disabled = Account.is_linking_google()
	_buttons([_named("Google", link)])


func _build_enter() -> void:
	_text("Type the code from your other phone.", 32)
	var edit := LineEdit.new()
	edit.name = "CodeEdit"
	edit.text = _typed
	edit.placeholder_text = "XXXX-XXXX-XXXX-XXXX"
	edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	edit.custom_minimum_size = Vector2(900, 100)
	edit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	edit.max_length = 40
	edit.add_theme_font_size_override("font_size", 48)
	edit.add_theme_stylebox_override("normal", UiKit.box(Color(0, 0, 0, 0.5), 16, Color(UiKit.ACCENT_2, 0.45), 3))
	edit.add_theme_stylebox_override("focus", UiKit.box(Color(0, 0, 0, 0.0), 16, UiKit.ACCENT, 3))
	edit.text_changed.connect(func(t: String) -> void: _typed = t)
	edit.text_submitted.connect(func(_t: String) -> void: _find())
	_box.add_child(edit)
	_buttons([UiKit.button("BACK", handle_back, 300), _named("Find", UiKit.primary_button("FIND ACCOUNT", _find, 520, UiKit.GOOD))])


func _find() -> void:
	if _busy:
		return
	_busy = true
	_go(Page.ENTER_CODE, "Looking for your account…")
	Account.find(_typed, _on_found)


func _on_found(status: String, info: Dictionary) -> void:
	if not is_inside_tree():
		return
	_busy = false
	match status:
		AccountProtocol.FOUND:
			_go(Page.ENTER_CODE)
			var choice := AccountChoice.new(info, true)
			choice.picked.connect(_use.bind(info))
			add_child(choice)
		AccountProtocol.NO_MATCH, AccountProtocol.BAD:
			_go(Page.ENTER_CODE, "No account has that code. Check each letter and number.")
		AccountProtocol.BUSY:
			_go(Page.ENTER_CODE, "Too many tries. Wait ten minutes and try again.")
		"update":
			_go(Page.ENTER_CODE, "That account was saved by a newer version. Update the game first.")
		_:
			_go(Page.ENTER_CODE, "Can't reach the server. Check your internet connection.")


func _use(_online: bool, info: Dictionary) -> void:
	_typed = ""
	_go(Page.MAIN, "Welcome back! Your progress is on this phone now.")
	Account.use_found(info)


func _delete() -> void:
	_busy = true
	_go(Page.DELETE, "Deleting…")
	Account.delete(func(status: String) -> void:
		if not is_inside_tree():
			return
		_busy = false
		if status == AccountProtocol.DONE:
			_go(Page.MAIN, "Account deleted.")
		else:
			_go(Page.DELETE, "Not deleted: can't reach the server. Try again when you're online."))


# --- Bits -----------------------------------------------------------------------------

func _text(text: String, size_px: int, color: Color = UiKit.TEXT) -> Label:
	var l := UiKit.label(text, size_px, color, 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(l)
	return l


func _buttons(list: Array[Button]) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	for b: Button in list:
		row.add_child(b)
	_box.add_child(row)


func _named(button_name: String, b: Button) -> Button:
	b.name = button_name
	return b


func _enter_button() -> Button:
	return _named("Enter", UiKit.button("I HAVE A CODE", _go.bind(Page.ENTER_CODE), 420))


func _close_button() -> Button:
	return _named("Close", UiKit.with_sound(UiKit.button("CLOSE", handle_back, 280), "ui_back"))
