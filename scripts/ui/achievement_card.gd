class_name AchievementCard
extends PanelContainer
## One achievement (D-085): what to do, how far along you are, and what Bronze,
## Silver and Gold each give, with CLAIM on a tier that is waiting.

signal claim_requested(id: String)

var _a: Dictionary


func _init(achievement: Dictionary) -> void:
	_a = achievement
	name = "Achievement_" + String(_a["id"])


func _ready() -> void:
	var p: PlayerProgress = PlayerProfile.data
	var tiers: Array = _a["tiers"]
	var claimed: int = p.tiers_claimed(_a["id"])
	var reached: int = p.tiers_reached(_a)
	var done: bool = claimed >= tiers.size()
	var now: int = mini(reached, tiers.size() - 1)  # the tier being worked on
	var value: int = p.stat_value(_a["stat"])
	add_theme_stylebox_override("panel", UiKit.framed_box(UiKit.GOOD if reached > claimed else (EconomyCatalog.TIER_COLORS[claimed - 1] if claimed > 0 else Color.WHITE)))
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 22)
	box.add_child(top)
	var badge: TextureRect = GameArt.rect(GameArt.achievement_badge(_a["id"]), Vector2(124, 124))
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if reached == 0:
		badge.modulate = Color(0.6, 0.62, 0.7, 0.9)
	top.add_child(badge)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 4)
	top.add_child(text)
	var head := HBoxContainer.new()
	var title := UiKit.label(String(_a["name"]).to_upper(), 36, UiKit.TEXT, 6)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var all_met: bool = reached >= tiers.size()
	head.add_child(UiKit.label("COMPLETE" if done else "%s / %s" % [UiKit.thousands(value), UiKit.thousands(int(tiers[now]))], 28, UiKit.GOOD if all_met else UiKit.TEXT))
	text.add_child(head)
	text.add_child(UiKit.label(EconomyCatalog.tier_goal(_a, now), 28, UiKit.ACCENT_2, 4))
	if _a.get("fair", false):
		text.add_child(UiKit.label("Easy bots and private rooms don't count", 21, UiKit.TEXT_DIM))
	text.add_child(UiKit.progress_bar(1.0 if all_met else float(value) / float(tiers[now]), EconomyCatalog.TIER_COLORS[now], 20))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	for t: int in tiers.size():
		row.add_child(_tier(t, claimed, reached))


func _tier(t: int, claimed: int, reached: int) -> Control:
	var color: Color = EconomyCatalog.TIER_COLORS[t]
	var waiting: bool = t >= claimed and t < reached
	var card := PanelContainer.new()
	card.name = "Tier%d" % t
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(100, 122)
	var style: StyleBoxFlat = UiKit.box(Color(UiKit.BG, 0.72), 16, UiKit.GOOD if waiting else Color(color, 0.8), 5 if waiting else 3)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	card.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	_line(box, "%s  •  %s" % [EconomyCatalog.TIER_NAMES[t], UiKit.thousands(int(_a["tiers"][t]))], 24, color)
	var pays := HBoxContainer.new()
	pays.alignment = BoxContainer.ALIGNMENT_CENTER
	pays.add_theme_constant_override("separation", 14)
	box.add_child(pays)
	pays.add_child(UiKit.currency(EconomyCatalog.ACHIEVEMENT_COINS[t], false, 28, UiKit.COIN))
	var prize: String = _a.get(EconomyCatalog.TIER_ITEMS[t], "")
	if prize != "":
		pays.add_child(UiKit.label("+", 28, UiKit.TEXT))
		if PlayerProgress.item_type(prize) == "border":
			pays.add_child(GameArt.avatar(PlayerProfile.data.avatar_id(), prize, 72.0))
		var what := VBoxContainer.new()
		what.alignment = BoxContainer.ALIGNMENT_CENTER
		what.add_theme_constant_override("separation", 0)
		var title: bool = PlayerProgress.item_type(prize) == "title"
		_line(what, PlayerProgress.title_text(prize), 24, PlayerProgress.title_color(prize) if title else UiKit.readable(PlayerProgress.border_color(prize)))
		_line(what, "TITLE" if title else "BORDER", 18, UiKit.TEXT_DIM)
		pays.add_child(what)
	if waiting and t == claimed:
		var b: Button = UiKit.primary_button("CLAIM", func() -> void: claim_requested.emit(_a["id"]), 0, UiKit.GOOD)
		b.name = "Claim_" + String(_a["id"])
		b.custom_minimum_size.y = 66
		b.add_theme_font_size_override("font_size", 28)
		box.add_child(b)
		RedDot.put(card, Callable(), ProgressScreen.CARD_CORNER)
	elif waiting:
		_line(box, "CLAIM %s FIRST" % EconomyCatalog.TIER_NAMES[claimed], 20, UiKit.GOOD)
	elif t < claimed:
		_line(box, "CLAIMED", 20, UiKit.GOOD)
		box.modulate = Color(0.75, 0.75, 0.8)
	return card


static func _line(box: Container, text: String, font_size: int, color: Color) -> void:
	var l: Label = UiKit.label(text, font_size, color, 4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)


## A flash of light when the player was sent to this card.
func flash() -> void:
	if GameSettings.reduced_motion:
		return
	var tw: Tween = create_tween()
	for _i: int in 2:
		tw.tween_property(self, "self_modulate", Color(1.7, 1.7, 1.7), 0.25)
		tw.tween_property(self, "self_modulate", Color.WHITE, 0.35)
