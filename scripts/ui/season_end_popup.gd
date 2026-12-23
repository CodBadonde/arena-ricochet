class_name SeasonEndPopup
extends Control
## Shown once on the title screen after a season ends: the rank you finished
## with, what it paid, and where you start the new season.

signal closed

var _report: Dictionary


func _init(report: Dictionary) -> void:
	_report = report


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	add_child(UiKit.dim_layer(0.9))
	var center := CenterContainer.new()
	UiKit.full_rect(center)
	add_child(center)
	var best: int = int(_report["best"])
	var card: PanelContainer = UiKit.framed_card(SeasonCatalog.rank_color(best))
	card.custom_minimum_size.x = 900
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)
	_line(box, "%s IS OVER" % SeasonCatalog.season_name(int(_report["season"])), 50, UiKit.ACCENT)
	var badge := RankBadge.new(best, 230.0)
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(badge)
	_line(box, "BEST RANK: %s" % SeasonCatalog.rank_name(best), 40, UiKit.readable(SeasonCatalog.rank_color(best)))
	if int(_report.get("coins", 0)) > 0:
		box.add_child(UiKit.currency(int(_report["coins"]), false, 46, UiKit.COIN))
	else:
		_line(box, "A season reward needs %d ranked battles" % SeasonCatalog.SEASON_REWARD_BATTLES, 26, UiKit.TEXT_DIM)
	if _report.has("title"):
		_line(box, "NEW TITLE: %s" % SeasonCatalog.item_name(_report["title"]), 30, PlayerProgress.title_color(_report["title"]))
	if int(_report["claimed"]) > 0:
		var n: int = int(_report["claimed"])
		_line(box, "%d unclaimed pass reward%s added for you" % [n, "" if n == 1 else "s"], 26, UiKit.TEXT)
	_line(box, "You start season %d in %s with %s Trophies" % [
		PlayerProfile.data.season, SeasonCatalog.rank_name(int(_report["trophies"])), UiKit.thousands(int(_report["trophies"]))], 26, UiKit.TEXT)
	var ok: Button = UiKit.primary_button("LET'S GO", handle_back, 420, UiKit.GOOD)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(ok)
	Sound.play("victory", 0.7)


func _enter_tree() -> void:
	add_to_group("popup")
	Purse.cover(1, get_tree())


func _exit_tree() -> void:
	Purse.cover(-1, get_tree())


func handle_back() -> void:
	queue_free()
	tree_exited.connect(func() -> void: closed.emit())


func _line(box: VBoxContainer, text: String, size_px: int, color: Color) -> void:
	var l := UiKit.label(text, size_px, color, 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
