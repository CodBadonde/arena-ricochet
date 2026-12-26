class_name PlayersPopup
extends SafetyPopup
## Everyone the player has blocked, and the people they met since opening the app,
## from Settings (D-094).

func build() -> void:
	line("PLAYERS", 54, UiKit.ACCENT)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(1060, 560)
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 12)
	scroll.add_child(list)
	var met: Array[Dictionary] = Online.recent.filter(func(r: Dictionary) -> bool: return not PlayerProfile.data.blocked.has(r["tag"]))
	_heading(list, "MET ONLINE")
	if met.is_empty():
		_note(list, "Nobody since you opened the game.")
	for r: Dictionary in met:
		_entry(list, r["tag"], r["name"], r["look"])
	_heading(list, "BLOCKED")
	var blocked: Dictionary = PlayerProfile.data.blocked
	if blocked.is_empty():
		_note(list, "Nobody. You can block players on the results screen.")
	for tag: String in blocked:
		_entry(list, tag, blocked[tag], {})
	row([named("Rules", UiKit.button("PLAYER RULES", func() -> void: RulesPopup.ask(self, Callable()), 420)), close_button()])


func _heading(list: Container, text: String) -> void:
	list.add_child(UiKit.label(text, 30, UiKit.ACCENT_2, 5))


func _note(list: Container, text: String) -> void:
	list.add_child(UiKit.label(text, 26, UiKit.TEXT_DIM))


func _entry(list: Container, tag: String, their_name: String, look: Dictionary) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	if not look.is_empty():
		h.add_child(GameArt.avatar(look["avatar"], look["border"], 84.0))
	var who: Label = UiKit.label(their_name, 32, UiKit.TEXT, 5)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(who)
	var open: Callable = func() -> void:
		var card := PlayerCard.new(tag, their_name, look)
		card.changed.connect(rebuild)
		add_child(card)
	if look.is_empty():
		h.add_child(named("Unblock_" + tag, UiKit.button("UNBLOCK", func() -> void:
			PlayerProfile.unblock(tag)
			rebuild.call_deferred(), 260)))
	else:
		h.add_child(named("Open_" + tag, UiKit.button("REPORT OR BLOCK", open, 400)))
	list.add_child(h)
