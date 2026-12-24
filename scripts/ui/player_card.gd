class_name PlayerCard
extends SafetyPopup
## Another player up close, to report or block them (D-094). Opened from the
## results, the lobby, and the list of players in Settings.

enum Page { MAIN, REPORT, SENDING, SENT, FAILED }

## Seconds to wait for the server to say it has the report.
const PATIENCE: float = 6.0

## Blocked or unblocked.
signal changed

var _tag: String
var _name: String
var _look: Dictionary
var _page: Page = Page.MAIN
var _waited: float = 0.0


func _init(tag: String, their_name: String, look: Dictionary) -> void:
	_tag = tag
	_name = their_name
	_look = look


func _ready() -> void:
	super()
	Online.client.reported.connect(_on_reported)


func build() -> void:
	match _page:
		Page.MAIN:
			_build_main()
		Page.REPORT:
			line("WHAT'S WRONG WITH %s?" % _name, 44, UiKit.ACCENT)
			for reason: String in SafetyDesk.REASONS:
				row([named("Reason_" + reason, UiKit.button(String(SafetyDesk.REASONS[reason]).to_upper(), _send.bind(reason), 760))])
			row([close_button("BACK")])
		Page.SENDING:
			line("Sending your report…", 36)
		Page.SENT:
			line("THANK YOU", 54, UiKit.GOOD)
			line("We look at every report. They won't know it was you.", 32)
			_last_buttons()
		Page.FAILED:
			line("NOT SENT", 54, UiKit.DANGER)
			line("The server didn't take your report. You can report players you met online today, while you're connected.", 32)
			_last_buttons()


func _build_main() -> void:
	var picture: Control = GameArt.avatar(str(_look.get("avatar", EconomyCatalog.STARTERS[0])), str(_look.get("border", PlayerLook.NO_BORDER)), 260.0)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(picture)
	line(_name, 54, UiKit.ACCENT)
	if PlayerLook.title_of(_look) != "":
		line(PlayerLook.title_of(_look), 30, PlayerProgress.title_color(_look["title"]))
	line("PLAYER ID  " + AccountProtocol.pretty_tag(_tag), 22, UiKit.TEXT_DIM)
	line("You won't be matched with them again, and you won't see their emotes." if _is_blocked() else "Block them and you won't be matched again.", 28, UiKit.TEXT_DIM)
	row([close_button(), _block_button(), named("Report", UiKit.primary_button("REPORT", _go.bind(Page.REPORT), 340, UiKit.DANGER))])


func _last_buttons() -> void:
	if _is_blocked():
		row([close_button()])
	else:
		row([close_button(), _block_button()])


func _block_button() -> Button:
	if _is_blocked():
		return named("Unblock", UiKit.button("UNBLOCK", func() -> void:
			PlayerProfile.unblock(_tag)
			changed.emit()
			_go(Page.MAIN), 340))
	return named("Block", UiKit.button("BLOCK", func() -> void:
		PlayerProfile.block(_tag, _name)
		changed.emit()
		_go(Page.MAIN), 340))


func _is_blocked() -> bool:
	return PlayerProfile.data.blocked.has(_tag)


func _go(page: Page) -> void:
	_page = page
	rebuild()


func _send(reason: String) -> void:
	_waited = 0.0
	if Online.client.is_welcomed:
		Online.client.send_report(_tag, reason)
		_go(Page.SENDING)
	else:
		_go(Page.FAILED)


func _process(delta: float) -> void:
	if _page == Page.SENDING:
		_waited += delta
		if _waited > PATIENCE:
			_go(Page.FAILED)


func _on_reported(tag: String, taken: bool) -> void:
	if tag == _tag and _page == Page.SENDING:
		_go(Page.SENT if taken else Page.FAILED)


func handle_back() -> void:
	if _page == Page.REPORT:
		_go(Page.MAIN)
	else:
		close()
