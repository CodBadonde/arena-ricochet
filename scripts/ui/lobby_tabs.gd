class_name LobbyTabs
extends HBoxContainer
## The tab bar along the bottom of every main screen (D-054): HOME, HEROES,
## MISSIONS, SHOP, PROGRESS, with the open one in gold. It sits in the same
## place everywhere, so tapping from screen to screen feels like one bar.
## Matches, matchmaking and results don't have it, so a stray tap can't leave them.

signal picked(id: String)

const TABS: Array[Array] = [["home", "HOME"], ["heroes", "HEROES"], ["missions", "MISSIONS"], ["shop", "SHOP"], ["progress", "PROGRESS"]]
const BAR_H: float = 124.0
const BELOW: float = 20.0
## What a screen keeps free at the bottom.
const ROOM: float = BAR_H + BELOW + 14.0
const CONTENT_W: float = 2060.0
const SIDE_MIN: float = 72.0

var _here: String
var _content: MarginContainer  # lined up with the bar's ends


## `here` is the lit tab.
func _init(here: String) -> void:
	_here = here


## Puts the bar on a screen whose content sits in `margin`.
static func attach(screen: Control, margin: MarginContainer, here: String, on_pick: Callable) -> LobbyTabs:
	margin.add_theme_constant_override("margin_bottom", int(ROOM))
	var bar := LobbyTabs.new(here)
	bar._content = margin
	bar.picked.connect(on_pick)
	screen.add_child(bar)
	screen.resized.connect(bar.fit.bind(screen))
	bar.fit(screen)
	return bar


## Space left and right of the main screens' content.
static func side_space(width: float) -> float:
	return maxf(SIDE_MIN, (width - CONTENT_W) / 2.0)


func fit(screen: Control) -> void:
	var side: float = side_space(screen.size.x)
	position = Vector2(side, screen.size.y - BAR_H - BELOW)
	size = Vector2(screen.size.x - side * 2.0, BAR_H)
	if _content != null:
		_content.add_theme_constant_override("margin_left", int(side))
		_content.add_theme_constant_override("margin_right", int(side))


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 8)
	for t: Array in TABS:
		add_child(_make_tab(t[0], t[1]))


func _make_tab(id: String, text: String) -> Button:
	var lit: bool = id == _here
	var skin: LobbyBox = LobbyBox.gold(Vector2(20, 20), 10.0) if lit else LobbyBox.make(Color("323d59"), Color("171e30"), Color("7a89ad"), Vector2(20, 20))
	skin.lip = 10.0
	if lit:
		skin.glow = Color(UiKit.ACCENT, 0.22)
	var b := Button.new()
	b.name = text.capitalize()
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skin.dress(b)
	b.pressed.connect(func() -> void: picked.emit(id))
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", -4)
	UiKit.full_rect(box)
	box.offset_bottom = -12
	box.add_child(GameArt.rect(GameArt.icon(id), Vector2(62, 62)))
	var l := UiKit.label(text, 27, UiKit.TEXT, 9)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	b.add_child(box)
	RedDot.put(b, func() -> bool: return Attention.tab(id, PlayerProfile.data) > 0, Vector2(26, 10))
	return b
