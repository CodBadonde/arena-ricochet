class_name SafetyPopup
extends Control
## What the player safety windows share (D-094): a card in the middle with a
## title, lines of text and rows of buttons, closed with the back button.

var box: VBoxContainer
var _card: PanelContainer
var _center: CenterContainer


func _enter_tree() -> void:
	add_to_group("popup")


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UiKit.dim_layer(0.9))
	_center = CenterContainer.new()
	UiKit.full_rect(_center)
	add_child(_center)
	_card = UiKit.framed_card(UiKit.ACCENT_2)
	_card.custom_minimum_size.x = 1160
	_center.add_child(_card)
	box = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 16)
	_card.add_child(box)
	build()
	UiKit.animate_in(_center, 0.0, Vector2(0, 50), 0.3)


## Fills `box`.
func build() -> void:
	pass


func rebuild() -> void:
	for c: Node in box.get_children():
		box.remove_child(c)
		c.queue_free()
	build()


func handle_back() -> void:
	close()


func close() -> void:
	queue_free()


func line(text: String, font_size: int = 30, color: Color = UiKit.TEXT) -> Label:
	var l: Label = UiKit.label(text, font_size, color, 5)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 1040
	l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(l)
	return l


func row(buttons: Array[Button]) -> void:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 20)
	for b: Button in buttons:
		h.add_child(b)
	box.add_child(h)


static func named(id: String, b: Button) -> Button:
	b.name = id
	return b


func close_button(text: String = "CLOSE") -> Button:
	return named("Close", UiKit.with_sound(UiKit.button(text, handle_back, 280), "ui_back"))
