class_name FighterPickPopup
extends Control
## Choose one free Rare or Epic fighter (season pass tier 25). Two taps: pick,
## then UNLOCK. LATER keeps the pick saved.

## `picked` is the fighter unlocked, "" if the player chose LATER.
signal closed(picked: String)

var _picked: String = ""
var _unlock: Button
var _name: Label


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	add_child(UiKit.dim_layer(0.94))
	var margin: MarginContainer = UiKit.safe_margin()
	add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	margin.add_child(box)
	_name = UiKit.label("PICK A FIGHTER TO KEEP", 50, UiKit.ACCENT, 12)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_name)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(center)
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	center.add_child(grid)
	var group := ButtonGroup.new()
	for id: String in PlayerProfile.data.pick_options():
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size = Vector2(260, 290)
		b.text = CharacterRoster.display_name(id)
		b.icon = GameArt.portrait(id)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		b.add_theme_font_size_override("font_size", 28)
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.pressed.connect(_pick.bind(id))
		grid.add_child(b)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 20)
	box.add_child(buttons)
	buttons.add_child(UiKit.with_sound(UiKit.button("LATER", handle_back, 260), "ui_back"))
	_unlock = UiKit.primary_button("UNLOCK", _confirm, 460, UiKit.GOOD)
	_unlock.custom_minimum_size.y = 96
	_unlock.disabled = true
	buttons.add_child(_unlock)


func _pick(id: String) -> void:
	_picked = id
	_name.text = "%s: %s" % [CharacterRoster.display_name(id), CharacterAbility.display_name(id).to_upper()]
	_unlock.disabled = false


func _confirm() -> void:
	if PlayerProfile.pick_fighter(_picked):
		_close(_picked)


func _enter_tree() -> void:
	add_to_group("popup")


func handle_back() -> void:
	_close("")


func _close(picked: String) -> void:
	closed.emit(picked)
	queue_free()
