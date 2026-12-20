class_name MainMenu
extends Node
## Title screen. Bots battle in the background (attract mode) behind the menu.

signal start_pressed
signal settings_pressed
signal quit_pressed

var _title: Label


func _ready() -> void:
	var attract := Match.new()
	attract.attract = true
	add_child(attract)

	var ui := CanvasLayer.new()
	ui.layer = 5
	add_child(ui)
	var root: Control = UiKit.full_rect(Control.new())
	root.theme = UiKit.theme()
	ui.add_child(root)
	root.add_child(UiKit.dim_layer(0.55))

	var center := CenterContainer.new()
	UiKit.full_rect(center)
	root.add_child(center)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 22)
	center.add_child(box)

	_title = UiKit.label("ARENA RICOCHET", 128, UiKit.ACCENT, 28)
	_title.add_theme_color_override("font_outline_color", Color("2a1300"))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)
	var sub := UiKit.label("DRAG  •  LAUNCH  •  RICOCHET  •  SURVIVE", 30, UiKit.ACCENT_2, 8)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 30)
	box.add_child(spacer)

	for entry: Array in [
		["NEW GAME", func() -> void: start_pressed.emit()],
		["SETTINGS", func() -> void: settings_pressed.emit()],
		["QUIT", func() -> void: quit_pressed.emit()],
	]:
		var b: Button = UiKit.button(entry[0], entry[1], 480)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(b)

	var version := UiKit.label("Test build %s" % ProjectSettings.get_setting("application/config/version", "0.1"), 24, UiKit.TEXT_DIM)
	UiKit.place(version, Vector2(1, 1), Vector2(-360, -60), Vector2(330, 40))
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(version)


func _process(_delta: float) -> void:
	var t: float = Time.get_ticks_msec() / 1000.0
	_title.pivot_offset = _title.size / 2.0
	_title.rotation = sin(t * 1.3) * 0.015
	_title.scale = Vector2.ONE * (1.0 + 0.02 * sin(t * 2.1))
