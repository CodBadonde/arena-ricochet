class_name TouchScroll
extends RefCounted
## Makes every list scroll with a finger, wherever on it the finger lands
## (D-075). main.gd hands each new node to `adopt`, so screens only need a plain
## ScrollContainer:
## - a swipe that starts on a card or button scrolls the list and presses nothing
## - a slightly shaky tap still presses (gui/common/default_scroll_deadzone)
## - a tap that stops a list still gliding only stops it
## Sliders, scroll bars and text boxes keep their own drags.

## A list that moved this recently (frames) is still gliding.
const GLIDE_FRAMES: int = 4


static func adopt(node: Node) -> void:
	if node is ScrollContainer:
		_watch_glide(node as ScrollContainer)
	var c := node as Control
	if c == null or c.mouse_filter != Control.MOUSE_FILTER_STOP or c is Range or c is LineEdit or c is TextEdit:
		return
	if list_of(c) != null:
		c.mouse_filter = Control.MOUSE_FILTER_PASS


## The list `node` is in, or null.
static func list_of(node: Node) -> ScrollContainer:
	var up: Node = node.get_parent()
	while up is Control:
		if up is ScrollContainer:
			return up as ScrollContainer
		up = up.get_parent()
	return null


static func _watch_glide(list: ScrollContainer) -> void:
	if list.has_meta("_glide"):
		return
	list.set_meta("_glide", -GLIDE_FRAMES)
	var moved := func(_value: float) -> void: list.set_meta("_glide", Engine.get_process_frames())
	list.get_v_scroll_bar().value_changed.connect(moved)
	list.get_h_scroll_bar().value_changed.connect(moved)
	# The button under the finger gets the touch first, then the list: taking the
	# press back here works the same way as when a swipe begins.
	list.gui_input.connect(func(event: InputEvent) -> void:
		var touch := event as InputEventScreenTouch
		if touch != null and touch.pressed and Engine.get_process_frames() - int(list.get_meta("_glide")) < GLIDE_FRAMES:
			list.propagate_notification(Control.NOTIFICATION_SCROLL_BEGIN)
			list.scroll_started.emit())
