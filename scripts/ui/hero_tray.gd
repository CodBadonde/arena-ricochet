class_name HeroTray
extends PanelContainer
## The bottom of the match lobby while heroes are picked (D-086): what the hero
## on show can do, every hero the player has, and LOCK IN. Heroes someone else
## locked in are crossed out. It only asks: the server decides (HeroDraft).

## The player looks at a hero, or locks it in.
signal picked(id: String, lock: bool)

const BIG_TILE: float = 178.0
const SMALL_TILE: float = 106.0

var hero: String = ""

var _locked: bool = false
var _asked: bool = false  # LOCK IN pressed, no answer yet
var _taken: Array[String] = []
var _offer: Array[String] = []
var _tiles: Dictionary = {}  # id -> Button
var _icon: TextureRect
var _name: Label
var _ability: Label
var _text: Label
var _slot: Control
var _lock: Button


func _init() -> void:
	name = "HeroTray"
	var back: StyleBoxFlat = UiKit.box(Color(0.03, 0.045, 0.075, 0.95), 26, Color(UiKit.ACCENT, 0.5), 3)
	back.set_content_margin_all(14)
	add_theme_stylebox_override("panel", back)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	add_child(row)

	var about := HBoxContainer.new()
	about.custom_minimum_size.x = 480
	about.add_theme_constant_override("separation", 14)
	row.add_child(about)
	_icon = GameArt.rect(null, Vector2(124, 124))
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	about.add_child(_icon)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 2)
	about.add_child(words)
	_name = UiKit.label("", 38, UiKit.TEXT, 8)
	_ability = UiKit.label("", 23, UiKit.ACCENT)
	_text = UiKit.label("", 21, UiKit.TEXT)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = 330
	for l: Label in [_name, _ability, _text]:
		words.add_child(l)

	_slot = Control.new()
	_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_slot)

	_lock = UiKit.primary_button("LOCK IN", _on_lock, 300, UiKit.GOOD)
	_lock.name = "LockIn"
	_lock.custom_minimum_size.y = 130
	_lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_lock.add_theme_font_size_override("font_size", 46)
	row.add_child(_lock)


## What the server says: who is taken, and whether we are locked in with `mine`.
func update_picks(taken: Array[String], mine: String, locked: bool) -> void:
	var news: bool = taken != _taken or locked != _locked
	_taken = taken
	if locked:
		hero = mine
		_asked = false
	elif hero != "" and taken.has(hero):
		_name.text = "%s IS TAKEN!" % CharacterRoster.display_name(hero)
		hero = ""
		_asked = false
		Sound.play("ui_back", 0.9)
		Haptics.tick()
		news = true
	elif hero == "" and _offer.is_empty():
		hero = mine
	_locked = locked
	var free: Array[String] = HeroDraft.choices(Online.my_heroes(), taken)
	var own: Array[String] = CharacterRoster.ids().filter(func(id: String) -> bool: return HeroDraft.has_hero(Online.my_heroes(), id))
	var offer: Array[String] = own.duplicate()
	for id: String in free:
		if not offer.has(id):
			offer.append(id)  # only when all of ours are gone
	if locked and not offer.has(hero):
		offer.append(hero)
	if offer != _offer:
		_offer = offer
		_build_tiles(own)
		news = true
	if news:
		_refresh()


## Owned ones on two rows once they don't fit on one.
func _build_tiles(own: Array[String]) -> void:
	for c: Node in _slot.get_children():
		c.queue_free()
	_tiles.clear()
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	UiKit.full_rect(scroll)
	_slot.add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var grid := GridContainer.new()
	var one_row: bool = _offer.size() <= 5
	grid.columns = _offer.size() if one_row else ceili(_offer.size() / 2.0)
	for side: String in ["h_separation", "v_separation"]:
		grid.add_theme_constant_override(side, 8)
	center.add_child(grid)
	var side: float = BIG_TILE if one_row else SMALL_TILE
	for id: String in _offer:
		var tile := PickTile.new()
		tile.name = "Hero_" + id
		tile.id = id
		tile.borrowed = not own.has(id)
		tile.custom_minimum_size = Vector2(side, side)
		tile.pressed.connect(_on_tile.bind(id))
		grid.add_child(tile)
		_tiles[id] = tile


func _on_tile(id: String) -> void:
	if _locked or _asked or _taken.has(id):
		return
	hero = id
	_refresh()
	picked.emit(id, false)


func _on_lock() -> void:
	if hero == "" or _locked or _asked:
		return
	_asked = true
	_refresh()
	picked.emit(hero, true)


func _refresh() -> void:
	_name.add_theme_color_override("font_color", UiKit.TEXT if hero != "" else UiKit.DANGER)
	for id: String in _tiles:
		var tile: PickTile = _tiles[id]
		tile.chosen = id == hero
		tile.taken = _taken.has(id) and not (_locked and id == hero)
		tile.asleep = _locked and id != hero
		tile.disabled = _locked or tile.taken
		tile.queue_redraw()
	_lock.disabled = hero == "" or _locked or _asked
	_lock.text = "LOCKED" if _locked else "LOCK IN"
	_icon.texture = GameArt.ability_icon(hero) if hero != "" else null
	_icon.visible = hero != ""
	if hero == "":
		if not _name.text.ends_with("TAKEN!"):
			_name.text = "PICK A HERO"
		_ability.text = "One of each hero per match"
		_text.text = "Tap a free one, then LOCK IN." if own_left() else "All your heroes are taken, so borrow one for this match."
		return
	_name.text = CharacterRoster.display_name(hero)
	_ability.text = CharacterAbility.display_name(hero).to_upper()
	_text.text = CharacterAbility.text(hero)


## Whether any hero of the player's own is still free.
func own_left() -> bool:
	return _offer.any(func(id: String) -> bool: return HeroDraft.has_hero(Online.my_heroes(), id) and not _taken.has(id))


## A portrait to tap.
class PickTile:
	extends Button

	var id: String = ""
	var chosen: bool = false
	var taken: bool = false
	var asleep: bool = false
	var borrowed: bool = false

	func _init() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		for state: String in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var col: Color = CharacterRoster.accent(id)
		var fade: float = 0.3 if taken else (0.5 if asleep else 1.0)
		draw_style_box(UiKit.box(col.darkened(0.45 if not taken else 0.8), 16, Color.TRANSPARENT, 0), r)
		var art: Texture2D = GameArt.portrait(id, PlayerProfile.skin_of(id))
		var full: Vector2 = art.get_size()
		var fit: Vector2 = full * (size.x - 10.0) / maxf(full.x, full.y)
		draw_texture_rect(art, Rect2(Vector2((size.x - fit.x) / 2.0, size.y - 5.0 - fit.y), fit), false, Color(fade, fade, fade))
		var edge: StyleBoxFlat = UiKit.box(Color.TRANSPARENT, 16, UiKit.ACCENT if chosen else Color(col.lightened(0.2), fade * 0.8), 6 if chosen else 3)
		edge.draw_center = false
		draw_style_box(edge, r)
		if taken:
			draw_line(r.position + Vector2(16, 16), r.end - Vector2(16, 16), Color(UiKit.DANGER, 0.9), 7.0, true)
			draw_line(Vector2(r.end.x - 16, 16), Vector2(16, r.end.y - 16), Color(UiKit.DANGER, 0.9), 7.0, true)
		var word: String = "TAKEN" if taken else ("BORROW" if borrowed else (CharacterRoster.display_name(id) if size.x > 150.0 else ""))
		if word == "":
			return
		var fs: int = UiKit.fit_size(word, 24 if size.x > 150.0 else 20, size.x - 14.0)
		var strip := Rect2(5, size.y - fs - 15.0, size.x - 10.0, fs + 10.0)
		draw_rect(strip, Color(0, 0, 0, 0.72))
		draw_string(UiKit.font(), Vector2(0, strip.end.y - 9.0), word, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs,
			UiKit.DANGER.lightened(0.3) if taken else UiKit.TEXT)
