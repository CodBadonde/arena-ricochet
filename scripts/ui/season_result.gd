class_name SeasonResult
extends HBoxContainer
## One line for the results screen: Trophies won or lost, the rank, and the
## season pass. Self-contained, so the results layout only has to place it.

var _report: Dictionary


func _init(report: Dictionary) -> void:
	_report = report


func _ready() -> void:
	add_theme_constant_override("separation", 14)
	var now: int = PlayerProfile.data.trophies
	var before: int = int(_report.get("trophies_before", now))
	var change: int = int(_report.get("trophies", 0))
	add_child(RankBadge.new(now, 54.0))
	var ranked_up: bool = SeasonCatalog.rank_name(now) != SeasonCatalog.rank_name(before) and now > before
	add_child(UiKit.label(("RANK UP!  " if ranked_up else "") + SeasonCatalog.rank_name(now), 24, UiKit.readable(SeasonCatalog.rank_color(now)), 6))
	var sign_text: String = "+%d" % change if change > 0 else str(change)
	if not bool(_report.get("ranked", true)):
		add_child(UiKit.label("TROPHIES COME FROM ONLINE QUICK MATCHES", 24, UiKit.TEXT_DIM, 6))
	elif change == 0 and not bool(_report.get("took_part", true)):
		add_child(UiKit.label("NO TROPHIES: DEAL DAMAGE TO EARN THEM", 24, UiKit.ACCENT, 6))
	else:
		add_child(UiKit.label("%s TROPHIES" % sign_text, 24, UiKit.GOOD if change > 0 else UiKit.TEXT_DIM, 6))
		if float(_report.get("counted", 1.0)) < 1.0:
			add_child(UiKit.label("COUNTS LESS: BOTS PLAYED", 20, UiKit.TEXT_DIM, 4))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(gap)
	var tier: int = int(_report.get("pass_tier", 0))
	var tier_up: bool = tier > int(_report.get("pass_tier_before", tier))
	var waiting: int = PlayerProfile.data.unclaimed_tiers().size()
	var text: String = "SEASON TIER %d" % tier
	if tier_up:
		text += " REACHED!"
	if waiting > 0:
		text += "  •  %d TO CLAIM" % waiting
	add_child(UiKit.label(text, 22, UiKit.ACCENT if tier_up or waiting > 0 else UiKit.TEXT_DIM, 4))
