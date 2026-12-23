class_name MasteryPopup
extends Control
## One hero's mastery (D-085): the hero full size, how points are earned, how far
## the next level is, and the two titles and the border that are theirs alone.

signal closed

var _hero: String
var _rewards: HBoxContainer


func _init(hero: String) -> void:
	_hero = hero


func _enter_tree() -> void:
	add_to_group("popup")


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UiKit.dim_layer(0.94))
	var p: PlayerProgress = PlayerProfile.data
	var accent: Color = CharacterRoster.accent(_hero)
	var margin: MarginContainer = UiKit.safe_margin()
	add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	margin.add_child(row)
	# The whole pose on its lit stage, never a cropped picture
	var stage := HeroStage.new()
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.heroic = 0.08
	row.add_child(stage)
	stage.set_character(_hero, true, p.skin_of(_hero))

	var text := VBoxContainer.new()
	text.custom_minimum_size.x = 1010
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 14)
	row.add_child(text)
	var points: int = p.mastery_points(_hero)
	var level: int = p.mastery_level_of(_hero)
	var top: int = EconomyCatalog.MASTERY_LEVELS.size()
	text.add_child(UiKit.label("HERO MASTERY", 32, UiKit.ACCENT_2, 8))
	text.add_child(UiKit.label(CharacterRoster.display_name(_hero), 100, accent.lightened(0.5), 20))
	var how := UiKit.label("Every battle as %s gives %d points, +%d for a win and +%d for each KO." % [
		CharacterRoster.display_name(_hero).capitalize(), EconomyCatalog.MASTERY_MATCH, EconomyCatalog.MASTERY_WIN, EconomyCatalog.MASTERY_PER_KO], 26, UiKit.TEXT, 4)
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(how)
	var from: int = 0 if level == 0 else EconomyCatalog.MASTERY_LEVELS[level - 1]
	var to: int = EconomyCatalog.MASTERY_LEVELS[mini(level, top - 1)]
	var head := HBoxContainer.new()
	var now := UiKit.label("MASTERY %d" % level, 38, UiKit.ACCENT, 8)
	now.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(now)
	head.add_child(UiKit.label("TOP LEVEL" if level >= top else "%s / %s points to mastery %d" % [UiKit.thousands(points), UiKit.thousands(to), level + 1], 26, UiKit.GOOD if level >= top else UiKit.TEXT, 4))
	text.add_child(head)
	text.add_child(UiKit.progress_bar(1.0 if level >= top else float(points - from) / float(to - from), UiKit.readable(accent), 24))
	var pays := HBoxContainer.new()
	pays.add_child(UiKit.label("Every level pays", 24, UiKit.TEXT_DIM))
	pays.add_child(UiKit.currency(EconomyCatalog.MASTERY_LEVEL_COINS, false, 24, UiKit.COIN))
	text.add_child(pays)
	_rewards = HBoxContainer.new()
	_rewards.add_theme_constant_override("separation", 16)
	text.add_child(_rewards)
	_fill_rewards()
	var back: Button = UiKit.with_sound(UiKit.button("BACK", handle_back, 260), "ui_back")
	back.name = "Back"
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	text.add_child(back)
	UiKit.animate_in(text, 0.1, Vector2(90, 0), 0.4)


func _fill_rewards() -> void:
	for c: Node in _rewards.get_children():
		_rewards.remove_child(c)
		c.queue_free()
	for level: int in PlayerProgress.MASTERY_ITEM_LEVELS:
		_rewards.add_child(_reward(level))


func _reward(level: int) -> Control:
	var p: PlayerProgress = PlayerProfile.data
	var id: String = "m%d_%s" % [level, _hero]
	var got: bool = p.has_item(id)
	var border: bool = PlayerProgress.item_type(id) == "border"
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(100, 300)
	var style: StyleBoxFlat = UiKit.box(Color(UiKit.PANEL, 0.92), 18, UiKit.GOOD if got else Color(UiKit.ACCENT_2, 0.4), 4)
	style.content_margin_left = 14
	style.content_margin_right = 14
	card.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	AchievementCard._line(box, "MASTERY %d" % level, 24, UiKit.GOOD if got else UiKit.ACCENT)
	var middle := CenterContainer.new()
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(middle)
	if border:
		middle.add_child(GameArt.avatar(_hero, id, 150.0))
	else:
		var words: String = PlayerProgress.title_text(id)
		middle.add_child(UiKit.label(words, UiKit.fit_size(words, 32, 280), PlayerProgress.title_color(id), 6))
	AchievementCard._line(box, "BORDER" if border else "TITLE", 20, UiKit.TEXT_DIM)
	if got:
		var worn: bool = id in [p.border, p.title]
		var wear: Button = UiKit.button("WEARING" if worn else "WEAR", func() -> void:
			PlayerProfile.equip(id)
			_fill_rewards.call_deferred(), 0)
		wear.name = "Wear_" + id
		wear.disabled = worn
		wear.custom_minimum_size.y = 64
		wear.add_theme_font_size_override("font_size", 26)
		box.add_child(wear)
	return card


func handle_back() -> void:
	if is_queued_for_deletion():
		return
	closed.emit()
	queue_free()
