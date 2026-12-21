class_name WalletBar
extends HBoxContainer
## Level badge with XP bar, Coins and Gems. Updates itself when progress changes.

var _compact: bool = false


func _init(compact: bool = false) -> void:
	_compact = compact


func _ready() -> void:
	add_theme_constant_override("separation", 18)
	alignment = BoxContainer.ALIGNMENT_END
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	PlayerProfile.changed.connect(_rebuild)
	_rebuild()


func _rebuild() -> void:
	for c: Node in get_children():
		c.queue_free()
	var p: PlayerProgress = PlayerProfile.data
	var level_box := VBoxContainer.new()
	level_box.add_theme_constant_override("separation", 2)
	level_box.custom_minimum_size.x = 150
	level_box.alignment = BoxContainer.ALIGNMENT_CENTER
	var lv := UiKit.label("LEVEL %d" % p.level, 26, UiKit.ACCENT_2, 6)
	lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_box.add_child(lv)
	level_box.add_child(UiKit.progress_bar(float(p.xp) / float(p.xp_needed()), UiKit.ACCENT_2, 12))
	var star: TextureRect = GameArt.rect(GameArt.ui("star"), Vector2(52, 52))
	add_child(star)
	add_child(level_box)
	add_child(UiKit.currency(p.coins, false, 34))
	if not _compact:
		add_child(UiKit.currency(p.gems, true, 30))
