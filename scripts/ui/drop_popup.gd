class_name DropPopup
extends Control
## Opens pending Ricochet Drops one at a time. The odds are shown before every
## opening (fairness rule: never sold, odds always visible; docs/ECONOMY.md).

signal closed

var _panel: PanelContainer
var _box: VBoxContainer
var _t: float = 0.0
var _shine: Label
var _chest: TextureRect  # Conor's chest art (D-035), wobbles while closed
var _chest_open: bool = false


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UiKit.dim_layer(0.88))
	var center := CenterContainer.new()
	UiKit.full_rect(center)
	add_child(center)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiKit.panel_box(UiKit.GOOD, 0.98))
	_panel.custom_minimum_size = Vector2(900, 0)
	center.add_child(_panel)
	_box = VBoxContainer.new()
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_theme_constant_override("separation", 12)
	_panel.add_child(_box)
	_show_closed_drop()
	UiKit.animate_in(_panel, 0.0, Vector2(0, 80), 0.4)


func _clear() -> void:
	for c: Node in _box.get_children():
		c.queue_free()


func _centered(text: String, size: int, color: Color, outline: int = 0) -> Label:
	var l := UiKit.label(text, size, color, outline)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(l)
	return l


func _show_closed_drop() -> void:
	_clear()
	var n: int = PlayerProfile.data.drops_pending
	_centered("RICOCHET DROP", 64, UiKit.GOOD, 12)
	_add_chest("drop_closed", 230.0)
	_centered("%d ready  •  free for your 1st, 3rd and 6th win each day" % n, 24, UiKit.TEXT_DIM)
	_centered("WHAT'S INSIDE", 24, UiKit.ACCENT_2)
	var odds := GridContainer.new()
	odds.columns = 2
	odds.add_theme_constant_override("h_separation", 40)
	odds.add_theme_constant_override("v_separation", 2)
	odds.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for entry: Dictionary in EconomyCatalog.DROP_TABLE:
		odds.add_child(UiKit.label(String(entry["label"]).to_upper(), 26, UiKit.TEXT))
		var pct := UiKit.label("%d%%" % entry["w"], 26, UiKit.ACCENT)
		pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		odds.add_child(pct)
	_box.add_child(odds)
	_centered("Drops are never sold.", 20, UiKit.TEXT_DIM)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	row.add_child(UiKit.primary_button("OPEN", _open, 360, UiKit.GOOD))
	row.add_child(UiKit.with_sound(UiKit.button("LATER", _close, 240), "ui_back"))
	_box.add_child(row)


func _open() -> void:
	var reward: Dictionary = PlayerProfile.open_drop()
	if reward.is_empty():
		_close()
		return
	_clear()
	_add_chest("drop_open", 260.0)
	_pop(_chest, 0.4)
	_centered("YOU GOT", 30, UiKit.TEXT_DIM)
	_shine = _centered(String(reward["label"]), 86, UiKit.ACCENT, 14)
	for line: String in reward.get("levels", []):
		_centered(line, 26, UiKit.ACCENT_2)
	for line: String in reward.get("achievements", []):
		_centered(line, 24, UiKit.GOOD)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	if PlayerProfile.data.drops_pending > 0:
		row.add_child(UiKit.primary_button("NEXT DROP (%d)" % PlayerProfile.data.drops_pending, _show_closed_drop, 420, UiKit.GOOD))
	row.add_child(UiKit.button("DONE", _close, 240))
	_box.add_child(row)
	Sound.play("victory", 0.8)
	Haptics.pulse(120, 0.9)
	_shine.pivot_offset = Vector2(450, 50)
	_shine.scale = Vector2(0.2, 0.2)
	var tw: Tween = _shine.create_tween()
	tw.tween_property(_shine, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _add_chest(art: String, height: float) -> void:
	_chest = GameArt.rect(GameArt.ui(art), Vector2(height * 1.1, height))
	_chest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_chest_open = art == "drop_open"
	_box.add_child(_chest)


func _pop(c: Control, from: float) -> void:
	c.scale = Vector2(from, from)
	var tw: Tween = c.create_tween()
	tw.tween_property(c, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _close() -> void:
	closed.emit()
	queue_free()


func _process(delta: float) -> void:
	_t += delta
	if is_instance_valid(_chest):
		_chest.pivot_offset = _chest.size / 2.0
		if _chest_open:
			_chest.rotation = 0.0
		else:
			# A closed drop rattles every couple of seconds, as if something wants out
			var shake: float = maxf(0.0, sin(_t * 2.2)) ** 6
			_chest.rotation = sin(_t * 38.0) * 0.06 * shake
	if is_instance_valid(_shine):
		_shine.add_theme_color_override("font_color", UiKit.ACCENT.lerp(Color.WHITE, 0.25 + 0.25 * sin(_t * 5.0)))
