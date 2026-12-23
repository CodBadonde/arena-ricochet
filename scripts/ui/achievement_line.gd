class_name AchievementLine
extends HBoxContainer
## One line on the results: an achievement tier this battle reached, to be claimed
## in PROGRESS, or else the achievement closest to its next tier (D-085).

var _report: Dictionary


func _init(report: Dictionary) -> void:
	_report = report


func _ready() -> void:
	name = "AchievementLine"
	add_theme_constant_override("separation", 14)
	var ready_tiers: Array = _report.get("tiers", [])
	var id: String = String(ready_tiers[0]["id"]) if not ready_tiers.is_empty() else String(_report.get("nearest", ""))
	if id == "":
		return
	var a: Dictionary = EconomyCatalog.achievement(id)
	var badge: TextureRect = GameArt.rect(GameArt.achievement_badge(id), Vector2(44, 44))
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(badge)
	if not ready_tiers.is_empty():
		var more: String = "" if ready_tiers.size() == 1 else "  +%d MORE" % (ready_tiers.size() - 1)
		var won := UiKit.label("%s %s REACHED!%s" % [String(a["name"]).to_upper(), EconomyCatalog.TIER_NAMES[int(ready_tiers[0]["tier"])], more], 24, UiKit.ACCENT, 6)
		won.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_child(won)
		add_child(UiKit.label("CLAIM IT IN PROGRESS", 22, UiKit.GOOD, 4))
		return
	var p: PlayerProgress = PlayerProfile.data
	var t: int = p.tiers_reached(a)
	var target: int = int(a["tiers"][t])
	var value: int = p.stat_value(a["stat"])
	var goal := UiKit.label(EconomyCatalog.tier_goal(a, t), 22, UiKit.ACCENT_2, 4)
	goal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	goal.clip_text = true
	goal.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(goal)
	var bar: Control = UiKit.progress_bar(float(value) / float(target), EconomyCatalog.TIER_COLORS[t], 14)
	bar.custom_minimum_size.x = 200
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(bar)
	add_child(UiKit.label("%s / %s" % [UiKit.thousands(value), UiKit.thousands(target)], 22, UiKit.TEXT, 4))
