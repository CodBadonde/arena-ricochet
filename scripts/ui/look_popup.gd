class_name LookPopup
extends Control
## One title or border up close (D-085): how it looks on you, how to get it, how
## far along you are, and a button that wears it, buys it or goes to where it is
## earned.

## `where` is "goal" when the player asked to see what earns it, "bought" after
## buying it, "" otherwise.
signal closed(where: String)

var _id: String


func _init(id: String) -> void:
	_id = id


func _enter_tree() -> void:
	add_to_group("popup")


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UiKit.dim_layer(0.9))
	var center := CenterContainer.new()
	UiKit.full_rect(center)
	add_child(center)
	var p: PlayerProgress = PlayerProfile.data
	var border: bool = PlayerProgress.item_type(_id) == "border"
	var rarity: String = EconomyCatalog.item_rarity(_id) if border else PlayerProgress.title_rarity(_id)
	var color: Color = UiKit.readable(PlayerProgress.border_color(_id)) if border else PlayerProgress.title_color(_id)
	var card: PanelContainer = UiKit.framed_card(color)
	card.custom_minimum_size.x = 1060
	center.add_child(card)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)

	var picture: Control = GameArt.avatar(p.avatar_id(), _id if border else p.border, 320.0)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(picture)
	if not border:
		AchievementCard._line(box, p.player_name, 34, UiKit.TEXT)
	AchievementCard._line(box, PlayerProgress.border_name(_id) if border else PlayerProgress.title_text(_id), 54, color)
	var cost: int = int(EconomyCatalog.item(_id).get("price", 0))
	AchievementCard._line(box, "%s %s%s" % [rarity, "BORDER" if border else "TITLE", "" if cost > 0 else "  •  EARNED, NEVER SOLD"], 24, EconomyCatalog.RARITY_COLORS[rarity])
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 20)
	var back: Button = UiKit.with_sound(UiKit.button("BACK", handle_back, 260), "ui_back")
	back.name = "Back"
	back.custom_minimum_size.y = 112
	buttons.add_child(back)

	if p.has_item(_id):
		buttons.add_child(_main_button("WEAR", func() -> void:
			PlayerProfile.equip(_id)
			_close("")))
	elif cost > 0:
		if p.coins < cost:
			_bar(box, p.coins, cost, UiKit.COIN)
			AchievementCard._line(box, "%s more Coins to go" % UiKit.thousands(cost - p.coins), 26, UiKit.TEXT)
		var buy: Button = _main_button(UiKit.thousands(cost), func() -> void:
			if PlayerProfile.buy(_id):
				PlayerProfile.equip(_id)
				_close("bought"))
		buy.icon = UiKit.coin_texture()
		buy.expand_icon = true
		buy.add_theme_constant_override("icon_max_width", 64)
		buy.disabled = p.coins < cost
		buttons.add_child(buy)
	else:
		AchievementCard._line(box, PlayerProgress.look_how(_id), 34, UiKit.TEXT)
		if EconomyCatalog.is_fair_item(_id):
			AchievementCard._line(box, "Easy bots and private rooms don't count", 22, UiKit.TEXT_DIM)
		var goal: Dictionary = p.look_goal(_id)
		if not goal.is_empty():
			_bar(box, goal["value"], goal["target"], color)
		if goal_button(_id) != "":
			var go: Button = _main_button(goal_button(_id), _close.bind("goal"))
			go.name = "Goal"
			buttons.add_child(go)
	box.add_child(buttons)
	UiKit.animate_in(center, 0.0, Vector2(0, 50), 0.3)


func _main_button(text: String, callback: Callable) -> Button:
	var b: Button = UiKit.primary_button(text, callback, 480, UiKit.GOOD)
	b.name = "Main"
	return b


func _bar(box: Container, value: int, target: int, color: Color) -> void:
	box.add_child(UiKit.progress_bar(float(value) / float(target), color, 24))
	AchievementCard._line(box, "%s / %s" % [UiKit.thousands(mini(value, target)), UiKit.thousands(target)], 28, UiKit.TEXT)


## Words on the button to what earns it, "" when there is no such screen. Main
## knows the way (show_goal).
static func goal_button(id: String) -> String:
	if PlayerProgress.mastery_of_item(id) > 0:
		return "SEE MASTERY"
	if SeasonCatalog.is_season_item(id):
		return "SEE SEASON"
	return "SEE ACHIEVEMENT" if not EconomyCatalog.tier_of_item(id).is_empty() else ""


func handle_back() -> void:
	_close("")


func _close(where: String) -> void:
	if is_queued_for_deletion():
		return
	closed.emit(where)
	queue_free()
