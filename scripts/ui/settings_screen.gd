class_name SettingsScreen
extends Control
## Physics and feel tuning. Every slider edits GameSettings.tuning live, so
## changes made from the pause menu apply to the match in progress.

signal closed

var _rows: Dictionary = {}  # key -> {"slider": HSlider, "value": Label} or {"check": CheckButton}


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	add_child(UiKit.dim_layer(0.85))

	var margin := MarginContainer.new()
	UiKit.full_rect(margin)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 140)
	for side: String in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 36)
	add_child(margin)

	var panel := PanelContainer.new()
	margin.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	panel.add_child(col)

	var title := UiKit.label("PHYSICS SETTINGS", 54, UiKit.ACCENT, 10)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var sub := UiKit.label("Changes apply instantly and are saved on this device. Highlighted values differ from the defaults.", 24, UiKit.TEXT_DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(sub)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)

	for row: Dictionary in GameSettings.TUNING_UI:
		if row.has("section"):
			var h := UiKit.label(String(row["section"]).to_upper(), 30, UiKit.ACCENT_2)
			h.custom_minimum_size.y = 64
			h.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			list.add_child(h)
		elif row.get("bool", false):
			list.add_child(_make_check(row["key"], row["label"], func() -> bool: return GameSettings.tuning.get(row["key"]),
				func(v: bool) -> void: GameSettings.set_tuning(row["key"], v)))
		else:
			list.add_child(_make_slider(row))

	var dbg := UiKit.label("DEBUG", 30, UiKit.ACCENT_2)
	dbg.custom_minimum_size.y = 64
	dbg.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	list.add_child(dbg)
	list.add_child(_make_check("show_debug", "Show debug info in matches", func() -> bool: return GameSettings.show_debug,
		func(v: bool) -> void: GameSettings.show_debug = v))

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_child(UiKit.button("RESET TO DEFAULTS", _reset, 460))
	footer.add_child(UiKit.button("DONE", func() -> void: closed.emit(), 300))
	col.add_child(footer)
	_refresh_all()


func _make_slider(row: Dictionary) -> Control:
	var key: String = row["key"]
	var line := HBoxContainer.new()
	line.custom_minimum_size.y = 74
	var caption := UiKit.label(row["label"], 30)
	caption.custom_minimum_size.x = 470
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.mouse_filter = Control.MOUSE_FILTER_PASS
	line.add_child(caption)
	var slider := HSlider.new()
	slider.min_value = row["min"]
	slider.max_value = row["max"]
	slider.step = row["step"]
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_FILL
	slider.custom_minimum_size.y = 64
	slider.value = float(GameSettings.tuning.get(key))
	line.add_child(slider)
	var value := UiKit.label("", 30)
	value.custom_minimum_size.x = 150
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_child(value)
	slider.value_changed.connect(func(v: float) -> void:
		GameSettings.set_tuning(key, v)
		_refresh(key))
	_rows[key] = {"slider": slider, "value": value, "step": row["step"]}
	return line


func _make_check(key: String, text: String, getter: Callable, setter: Callable) -> Control:
	var check := CheckButton.new()
	check.text = text
	check.custom_minimum_size.y = 74
	check.button_pressed = getter.call()
	check.toggled.connect(setter)
	_rows[key] = {"check": check, "getter": getter}
	return check


func _refresh(key: String) -> void:
	var row: Dictionary = _rows[key]
	if row.has("check"):
		(row["check"] as CheckButton).set_pressed_no_signal(row["getter"].call())
		return
	var v: float = float(GameSettings.tuning.get(key))
	(row["slider"] as HSlider).set_value_no_signal(v)
	var step: float = row["step"]
	var text: String = str(roundi(v)) if step >= 1.0 else ("%.3f" % v if step < 0.01 else "%.2f" % v)
	var label: Label = row["value"]
	label.text = text
	var is_default: bool = is_equal_approx(v, float(GameSettings.default_value(key)))
	label.add_theme_color_override("font_color", UiKit.TEXT if is_default else UiKit.ACCENT)


func _refresh_all() -> void:
	for key: String in _rows.keys():
		_refresh(key)


func _reset() -> void:
	GameSettings.reset_tuning()
	_refresh_all()
