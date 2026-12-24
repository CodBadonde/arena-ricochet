class_name AdminPopup
extends SafetyPopup
## Conor's desk for reports, in Settings on his own account only (D-094). Everything
## is done, and checked, by the server (SafetyDesk).

var _cases: Array = []
var _case: Dictionary = {}
var _message: String = "Loading…"
var _busy: bool = false
var _sure: String = ""  # the button that has to be tapped once more
var _typed_tag: String = ""
var _coins: String = ""
var _gems: String = ""


func _ready() -> void:
	super()
	_card.custom_minimum_size.x = 1500
	_ask(SafetyDesk.LIST)


func build() -> void:
	if _case.is_empty():
		_build_list()
	else:
		_build_case()
	if _busy:
		for b: Node in box.find_children("*", "Button", true, false):
			(b as Button).disabled = true


func _build_list() -> void:
	line("REPORTS", 50, UiKit.ACCENT)
	if _message != "":
		line(_message, 26, UiKit.ACCENT_2)
	elif _cases.is_empty():
		line("Nothing to look at. Well done, everyone.", 30, UiKit.TEXT_DIM)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(1400, 480)
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	for c: Dictionary in _cases:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 20)
		var who: Label = UiKit.label(c["name"], 32, UiKit.TEXT, 5)
		who.custom_minimum_size.x = 400
		h.add_child(who)
		var what: Label = UiKit.label(_reasons(c), 24, UiKit.TEXT_DIM)
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		what.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		what.clip_text = true
		h.add_child(what)
		h.add_child(named("Open_" + str(c["tag"]), UiKit.button("OPEN", func() -> void:
			_message = ""
			_case = c
			rebuild(), 200)))
		list.add_child(h)
	var find := HBoxContainer.new()
	find.alignment = BoxContainer.ALIGNMENT_CENTER
	find.add_theme_constant_override("separation", 20)
	find.add_child(_edit("PLAYER ID", _typed_tag, 420, func(t: String) -> void: _typed_tag = t))
	find.add_child(named("Find", UiKit.button("FIND", func() -> void: _ask(SafetyDesk.LOOK, {"tag": AccountProtocol.clean_code(_typed_tag)}), 200)))
	find.add_child(named("Refresh", UiKit.button("REFRESH", func() -> void: _ask(SafetyDesk.LIST), 260)))
	find.add_child(close_button())
	box.add_child(find)


func _build_case() -> void:
	var c: Dictionary = _case
	line(c["name"], 50, UiKit.ACCENT)
	line("ID %s  •  level %d  •  %d battles, %d wins  •  %d Trophies  •  %s Coins, %s Gems  •  since %s" % [AccountProtocol.pretty_tag(c["tag"]), c["level"],
		c["matches"], c["wins"], c["trophies"], UiKit.thousands(c["coins"]), UiKit.thousands(c["gems"]), SafetyDesk.date_text(c["created"])], 24, UiKit.TEXT_DIM).custom_minimum_size.x = 1400
	line(_reasons(c), 30).custom_minimum_size.x = 1400
	if not (c["names"] as Array).is_empty():
		line("Names reported: " + ", ".join(c["names"]), 28)
	var past: PackedStringArray = []
	if int(c["renames"]) > 0:
		past.append("Given a new name %d time%s" % [c["renames"], "" if int(c["renames"]) == 1 else "s"])
	if not (c["ban"] as Dictionary).is_empty():
		past.append("Can't play online %s" % ("any more" if int(c["ban"]["until"]) == 0 else "until " + SafetyDesk.date_text(c["ban"]["until"])))
	if not past.is_empty():
		line(".  ".join(past), 28, UiKit.DANGER)
	if _message != "":
		line(_message, 28, UiKit.ACCENT_2)
	row([_act("Rename", "NEW NAME", SafetyDesk.RENAME, {}, 300), _act("Dismiss", "NOTHING WRONG", SafetyDesk.DISMISS, {}, 400)])
	var why: String = _main_reason(c)
	if (c["ban"] as Dictionary).is_empty():
		row([_act("Ban1", "BAN 1 DAY", SafetyDesk.BAN, {"days": 1, "why": why}, 300), _act("Ban7", "BAN 7 DAYS", SafetyDesk.BAN, {"days": 7, "why": why}, 320),
			_act("BanGood", "BAN FOR GOOD", SafetyDesk.BAN, {"days": SafetyDesk.FOR_GOOD, "why": why}, 400)])
	else:
		row([_act("Lift", "LIFT THE BAN", SafetyDesk.BAN, {"days": 0, "why": why}, 400)])
	var give := HBoxContainer.new()
	give.alignment = BoxContainer.ALIGNMENT_CENTER
	give.add_theme_constant_override("separation", 20)
	give.add_child(_edit("COINS", _coins, 260, func(t: String) -> void: _coins = t))
	give.add_child(_edit("GEMS", _gems, 260, func(t: String) -> void: _gems = t))
	give.add_child(_act("Give", "GIVE", SafetyDesk.GIVE, {}, 280))
	box.add_child(give)
	row([close_button("BACK")])


func _edit(hint: String, text: String, width: float, on_typed: Callable) -> LineEdit:
	var e := LineEdit.new()
	e.name = "Edit" + hint.replace(" ", "")
	e.text = text
	e.placeholder_text = hint
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.custom_minimum_size = Vector2(width, 90)
	e.max_length = 14
	e.add_theme_font_size_override("font_size", 32)
	e.text_changed.connect(on_typed)
	return e


## A button that does something to a player: it asks for a second tap.
func _act(id: String, text: String, what: String, args: Dictionary, width: float) -> Button:
	return named(id, UiKit.button("SURE?" if _sure == id else text, func() -> void:
		if _sure != id:
			_sure = id
			_message = ""
			rebuild.call_deferred()
			return
		_sure = ""
		var all: Dictionary = args.merged({"tag": _case["tag"]})
		if what == SafetyDesk.GIVE:
			all.merge({"coins": int(_coins), "gems": int(_gems)})
		_ask(what, all), width))


func _ask(what: String, args: Dictionary = {}) -> void:
	_busy = true
	_message = "Working…"
	rebuild.call_deferred()
	Account.ask_desk(what, args, func(status: String, info: Dictionary) -> void:
		if not is_inside_tree():
			return
		_busy = false
		_message = ""
		match status:
			AccountProtocol.DONE:
				if info.has("cases"):
					_cases = info["cases"]
				if info.has("case"):
					_case = info["case"]
					if what != SafetyDesk.LOOK:
						_message = "Done."
						_coins = ""
						_gems = ""
			AccountProtocol.NO_MATCH:
				_message = "Nobody has that player ID."
			AccountProtocol.REFUSED:
				_message = "This account can't use the desk."
			_:
				_message = "That didn't work. Check your connection and try again."
		rebuild())


static func _reasons(c: Dictionary) -> String:
	var parts: PackedStringArray = []
	for reason: String in c["reasons"]:
		parts.append("%s ×%d" % [SafetyDesk.REASONS.get(reason, reason), c["reasons"][reason]])
	return "%d player%s: %s" % [c["people"], "" if int(c["people"]) == 1 else "s", ", ".join(parts)] if not parts.is_empty() else "No reports"


static func _main_reason(c: Dictionary) -> String:
	var best: String = "play"
	for reason: String in c["reasons"]:
		if int(c["reasons"][reason]) > int(c["reasons"].get(best, 0)):
			best = reason
	return best


func handle_back() -> void:
	if _busy:
		return
	if _case.is_empty():
		close()
	else:
		_case = {}
		_sure = ""
		_ask(SafetyDesk.LIST)
