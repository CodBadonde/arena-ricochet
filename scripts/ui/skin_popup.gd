class_name SkinPopup
extends Control
## One skin up close (D-071): the hero wearing it, its token in play, and the
## buttons to buy it with Coins or Gems, or to put it on or take it off. Opened
## from the shop and from HEROES, so nothing is bought with a single stray tap.

## `bought` is true when the skin was just paid for.
signal closed(bought: bool)

## Some of the skin's other expressions, beside its normal token.
const FACES: Array[int] = [TokenFace.LAUNCH, TokenFace.HIT, TokenFace.KO]

var _skin: String
var _hero: String


func _init(skin: String) -> void:
	_skin = skin
	_hero = SkinCatalog.entry(skin)["hero"]


func _enter_tree() -> void:
	add_to_group("popup")


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UiKit.dim_layer(0.94))
	var margin: MarginContainer = UiKit.safe_margin()
	add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	margin.add_child(row)
	var stage := HeroStage.new()
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(stage)
	stage.set_character(_hero, true, _skin)

	var text := VBoxContainer.new()
	text.custom_minimum_size.x = 900
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 14)
	row.add_child(text)
	var rarity: String = SkinCatalog.rarity(_skin)
	var color: Color = EconomyCatalog.RARITY_COLORS[rarity]
	text.add_child(UiKit.label("%s SKIN  •  %s" % [CharacterRoster.display_name(_hero), rarity], 34, color, 8))
	text.add_child(UiKit.label(SkinCatalog.display_name(_skin), 96, Color.WHITE, 20))
	text.add_child(UiKit.label("YOUR TOKEN IN BATTLE", 30, UiKit.ACCENT, 8))
	text.add_child(_token_change(color))
	text.add_child(UiKit.label("A new look in menus and battles. Skins never change a hero's stats.", 24, UiKit.TEXT_DIM))
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 20)
	text.add_child(buttons)
	_fill_buttons(buttons, text)
	var back: Button = UiKit.with_sound(UiKit.button("BACK", handle_back, 260), "ui_back")
	back.name = "Back"
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	text.add_child(back)
	UiKit.animate_in(text, 0.1, Vector2(90, 0), 0.4)


## The hero's own token, an arrow, and the skin's: big, then other expressions.
func _token_change(color: Color) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.add_child(_captioned(GameArt.token_icon(_hero), 150, "ORIGINAL", UiKit.TEXT_DIM))
	var arrow := Polygon2D.new()
	arrow.polygon = PackedVector2Array([Vector2(0, 14), Vector2(26, 14), Vector2(26, 0), Vector2(54, 25), Vector2(26, 50), Vector2(26, 36), Vector2(0, 36)])
	arrow.color = color
	var arrow_box := Control.new()
	arrow_box.custom_minimum_size = Vector2(54, 50)
	arrow_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	arrow_box.add_child(arrow)
	row.add_child(arrow_box)
	row.add_child(_captioned(GameArt.token_icon(_hero, _skin), 220, SkinCatalog.display_name(_skin), color))
	for face: int in FACES:
		var other: TextureRect = GameArt.rect(GameArt.token_icon(_hero, _skin, face), Vector2(112, 112))
		other.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(other)
	return row


func _captioned(token: Texture2D, side: float, caption: String, color: Color) -> Control:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 0)
	box.add_child(GameArt.rect(token, Vector2(side, side)))
	var l := UiKit.label(caption, 22, color, 5)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	return box


func _fill_buttons(row: HBoxContainer, text: Control) -> void:
	var p: PlayerProgress = PlayerProfile.data
	if p.has_item(_skin):
		var worn: bool = p.skin_of(_hero) == _skin
		var wear: Button = UiKit.primary_button("TAKE OFF" if worn else "WEAR", func() -> void:
			PlayerProfile.wear_skin(_hero, "" if worn else _skin)
			_close(false), 420, UiKit.GOOD)
		wear.name = "Wear"
		row.add_child(wear)
		return
	if not p.is_owned(_hero):
		text.add_child(UiKit.label("UNLOCK %s FIRST TO GET THIS SKIN" % CharacterRoster.display_name(_hero), 30, UiKit.ACCENT_2, 6))
		return
	for with_gems: bool in [false, true]:
		var cost: int = SkinCatalog.price(_skin, with_gems)
		var buy: Button = UiKit.primary_button(UiKit.thousands(cost), _buy.bind(with_gems), 360, UiKit.GOOD)
		buy.name = "BuyGems" if with_gems else "BuyCoins"
		buy.icon = UiKit.gem_texture() if with_gems else UiKit.coin_texture()
		buy.expand_icon = true
		buy.add_theme_constant_override("icon_max_width", 64)
		buy.disabled = (p.gems if with_gems else p.coins) < cost
		row.add_child(buy)
	text.add_child(UiKit.label("YOU HAVE %s COINS AND %s GEMS" % [UiKit.thousands(p.coins), UiKit.thousands(p.gems)], 22, UiKit.TEXT, 4))


func _buy(with_gems: bool) -> void:
	if PlayerProfile.buy_skin(_skin, with_gems):
		_close(true)


func handle_back() -> void:
	_close(false)


func _close(bought: bool) -> void:
	if is_queued_for_deletion():
		return
	closed.emit(bought)
	queue_free()
