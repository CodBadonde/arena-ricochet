class_name ProfileScreen
extends Control
## Who the player is (D-061), opened from the avatar on the title screen: name,
## avatar, border and title on the left; everything they can be changed to on the
## right, locked ones included with how to get them. The account that keeps it
## all (AccountPopup) opens from here too.

signal back_requested
signal tab_picked(id: String)

const TABS: Array[String] = ["AVATAR", "BORDER", "TITLE"]
const CARD_W: float = 560.0
const TAP_SLOP: float = 12.0
const PICK_HINTS: Array[String] = ["Pick any hero you own.", "Pick the frame around your avatar.", "Pick the line under your name."]

var _card: VBoxContainer
var _look: Control  # the avatar and title, rebuilt after each pick
var _account_note: Label
var _hint: Label
var _scroll: ScrollContainer
var _tab_buttons: Array[Button] = []
var _tab: int = 0
var _scroll_at_press: float = 0.0
var _new_here: Array[String] = []  # new titles or borders on the open tab


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	var bg := TextureRect.new()
	bg.texture = load(ArenaLayout.arena_02().background_path)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	UiKit.full_rect(bg)
	add_child(bg)
	add_child(UiKit.dim_layer(0.76))
	var margin: MarginContainer = UiKit.safe_margin()
	add_child(margin)
	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 14)
	margin.add_child(main)
	main.add_child(UiKit.screen_header("PROFILE", func() -> void: back_requested.emit()))
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 30)
	main.add_child(cols)
	cols.add_child(_build_card())

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 12)
	cols.add_child(right)
	var tab_row := HBoxContainer.new()
	tab_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_tab_buttons = UiKit.tabs(TABS, _show_tab, 300)
	for b: Button in _tab_buttons:
		tab_row.add_child(b)
	for i: int in [1, 2]:
		RedDot.put(_tab_buttons[i], func() -> bool: return Attention.looks(PlayerProfile.data, TABS[i].to_lower()) > 0)
	right.add_child(tab_row)
	_hint = UiKit.label("", 24, UiKit.ACCENT_2, 5)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right.add_child(_hint)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(_scroll)
	show_tab(0)
	Account.changed.connect(_show_account)
	UiKit.animate_in(main, 0.05, Vector2(0, 40))
	LobbyTabs.attach(self, margin, "", func(id: String) -> void: tab_picked.emit(id))


# --- The player's card ------------------------------------------------------------------

func _build_card() -> Control:
	var panel: PanelContainer = UiKit.framed_card(UiKit.ACCENT_2)
	panel.custom_minimum_size.x = CARD_W
	_card = VBoxContainer.new()
	_card.alignment = BoxContainer.ALIGNMENT_CENTER
	_card.add_theme_constant_override("separation", 10)
	panel.add_child(_card)
	_look = VBoxContainer.new()
	_look.add_theme_constant_override("separation", 4)
	_card.add_child(_look)

	var edit := LineEdit.new()
	edit.name = "NameEdit"
	edit.text = PlayerProfile.data.player_name
	edit.placeholder_text = "YOUR NAME"
	edit.max_length = 14
	edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	edit.custom_minimum_size.y = 76
	edit.select_all_on_focus = true
	edit.add_theme_font_size_override("font_size", 38)
	edit.add_theme_stylebox_override("normal", UiKit.box(Color(0, 0, 0, 0.5), 16, Color(UiKit.ACCENT_2, 0.45), 3))
	edit.add_theme_stylebox_override("focus", UiKit.box(Color(0, 0, 0, 0.0), 16, UiKit.ACCENT, 3))
	edit.text_changed.connect(PlayerProfile.rename)
	_card.add_child(edit)
	_card.move_child(edit, 0)
	_centered(_card, "TAP YOUR NAME TO CHANGE IT", 18, UiKit.TEXT_DIM)
	_card.move_child(_card.get_child(-1), 1)

	var p: PlayerProgress = PlayerProfile.data
	var rank := HBoxContainer.new()
	rank.alignment = BoxContainer.ALIGNMENT_CENTER
	rank.add_theme_constant_override("separation", 12)
	rank.add_child(RankBadge.new(p.trophies, 72.0))
	rank.add_child(UiKit.label("%s  •  LEVEL %d" % [SeasonCatalog.rank_name(p.trophies), p.level], 26, UiKit.readable(SeasonCatalog.rank_color(p.trophies)), 5))
	_card.add_child(rank)
	var account: Button = UiKit.button("ACCOUNT", func() -> void: add_child(AccountPopup.new()), 380)
	account.name = "Account"
	account.custom_minimum_size.y = 76
	account.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	RedDot.put(account, Account.needs_attention)
	_card.add_child(account)
	_account_note = _centered(_card, "", 19, UiKit.TEXT_DIM)
	_account_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_show_account()
	_show_look()
	return panel


func _show_account() -> void:
	_account_note.text = AccountPopup.status_line()


func _show_look() -> void:
	for c: Node in _look.get_children():
		_look.remove_child(c)
		c.queue_free()
	var p: PlayerProgress = PlayerProfile.data
	var picture: Control = GameArt.avatar(p.avatar_id(), p.border, 270.0)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_look.add_child(picture)
	_centered(_look, PlayerProgress.title_text(p.title), 32, PlayerProgress.title_color(p.title))


func _centered(parent: Control, text: String, font_size: int, color: Color) -> Label:
	var l := UiKit.label(text, font_size, color, 5)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l


# --- What it can be changed to --------------------------------------------------------------

func show_tab(index: int) -> void:
	_tab_buttons[index].button_pressed = true
	_show_tab(index)


func _exit_tree() -> void:
	PlayerProfile.see_looks(_new_here)


## New titles and borders lose their dot once you leave the tab they are on.
func _show_tab(index: int) -> void:
	PlayerProfile.see_looks(_new_here)
	_tab = index
	_new_here = PlayerProfile.data.owned_of(TABS[index].to_lower()).filter(PlayerProfile.data.is_new_look) if index > 0 else ([] as Array[String])
	_hint.text = PICK_HINTS[index]
	_scroll.scroll_vertical = 0
	_fill()


## Owned ones first, new ones at the very front, then the locked ones. Titles go
## by rarity, best first.
func _fill() -> void:
	for c: Node in _scroll.get_children():
		_scroll.remove_child(c)
		c.queue_free()
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 12)
	_scroll.add_child(pad)
	var flow := HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", 16)
	flow.add_theme_constant_override("v_separation", 16)
	pad.add_child(flow)
	var p: PlayerProgress = PlayerProfile.data
	if _tab == 0:
		var ids: Array[String] = CharacterRoster.ids()
		for owned: bool in [true, false]:
			for id: String in ids:
				if p.is_owned(id) == owned:
					flow.add_child(_choice(id, owned, id == p.avatar_id()))
		return
	var type: String = "border" if _tab == 1 else "title"
	var have: Array[String] = p.owned_of(type)
	var locked: Array[String] = []
	for entry: Dictionary in EconomyCatalog.items_of(type):
		if not p.has_item(entry["id"]):
			locked.append(entry["id"])
	if type == "title":
		have = TitleCard.sorted(have)
		locked = TitleCard.sorted(locked)
	have = _new_here + have.filter(func(id: String) -> bool: return not id in _new_here)
	for id: String in have:
		flow.add_child(_choice(id, true, id in [p.border, p.title]))
	for id: String in locked:
		flow.add_child(_choice(id, false, false))


func _choice(id: String, owned: bool, picked: bool) -> Button:
	var b := Button.new()
	b.name = "Pick_" + id
	b.focus_mode = Control.FOCUS_NONE
	# PASS lets a swipe that starts here also reach the scroll list
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.custom_minimum_size = [Vector2(172, 172), Vector2(236, 250), Vector2(480, 132)][_tab]
	var normal: StyleBoxFlat = UiKit.box(Color(UiKit.PANEL, 0.92), 20, UiKit.GOOD if picked else Color(UiKit.ACCENT_2, 0.3), 6 if picked else 3)
	for key: String in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(key, normal)
	b.button_down.connect(func() -> void: _scroll_at_press = _scroll.scroll_vertical)
	b.pressed.connect(_pick.bind(id, owned))
	var inside := VBoxContainer.new()
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	UiKit.full_rect(inside)
	b.add_child(inside)
	match _tab:
		0:
			var art: TextureRect = GameArt.rect(GameArt.portrait(id), Vector2(152, 152))
			art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			inside.add_child(art)
		1:
			var frame: Control = GameArt.avatar(PlayerProfile.data.avatar_id(), id, 178.0)
			frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			inside.add_child(frame)
			var n: Label = _centered(inside, PlayerProgress.border_name(id), 22 if PlayerProgress.border_name(id).length() < 14 else 17, UiKit.readable(PlayerProgress.border_color(id)))
			n.clip_text = true
			n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		2:
			TitleCard.fill(inside, id, true)
	if not owned:
		inside.modulate = Color(0.5, 0.5, 0.56) if _tab < 2 else Color(0.78, 0.78, 0.82)
		var lock: TextureRect = GameArt.rect(GameArt.ui("lock"))
		UiKit.place(lock, Vector2(1, 0), Vector2(-46, 6), Vector2(38, 46))
		b.add_child(lock)
	elif id in _new_here:
		RedDot.put(b, func() -> bool: return PlayerProfile.data.is_new_look(id))
	return b


## A tap picks it, or says how to get it. A swipe only scrolls.
func _pick(id: String, owned: bool) -> void:
	if absf(_scroll.scroll_vertical - _scroll_at_press) > TAP_SLOP:
		return
	if not owned:
		_hint.text = _how_to_get(id)
		return
	if _tab == 0:
		PlayerProfile.set_avatar(id)
	else:
		PlayerProfile.equip(id)
	_hint.text = PICK_HINTS[_tab]
	_show_look()
	_fill.call_deferred()  # not while the tapped button is still busy
	Sound.play("ui_confirm", 0.6)


func _how_to_get(id: String) -> String:
	if _tab == 0:
		var fighter: String = CharacterRoster.display_name(id)
		var road: int = EconomyCatalog.road_level(id)
		return "%s unlocks at level %d." % [fighter, road] if road > 0 else "Unlock %s in the SHOP to use this avatar." % fighter
	var entry: Dictionary = EconomyCatalog.item(id)
	if entry.has("how"):
		return "%s%s." % [PlayerProgress.title_how(id), TitleCard.FAIR_NOTE if entry.get("fair", false) else ""]
	if entry.has("source"):
		return "Earned with: %s." % entry["source"]
	return "%s Coins in the SHOP." % UiKit.thousands(int(entry.get("price", 0)))
