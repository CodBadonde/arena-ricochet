class_name EventScreen
extends Control
## CROWN RUSH (D-097): the weekend event's page. A live match shows what it is,
## three lines say how it works, and along the bottom are the weekend's rewards,
## tapped to collect. Rules and amounts: EventCatalog.

signal play_requested
signal back_requested

const WINDOW := Vector2(780, 439)
const TRACK_H: float = 300.0
const GOLD_TOP := Color("7a5316")
const GOLD_BOTTOM := Color("2a180b")
const RULES: Array[String] = [
	"Roll over the crown to pick it up.",
	"Ram whoever has it to steal it.",
	"First to hold it for %d seconds wins.",
]

var _clock: Label
var _total: Label
var _track: HBoxContainer
var _play: Button
var _was_on: bool = false


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	PlayerProfile.refresh()
	_was_on = PlayerProfile.data.event_on()
	_build_backdrop()
	var margin: MarginContainer = UiKit.safe_margin()
	margin.add_theme_constant_override("margin_bottom", 30)
	add_child(margin)
	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 12)
	margin.add_child(main)
	main.add_child(UiKit.screen_header(EventCatalog.TITLE, func() -> void: back_requested.emit()))
	_clock = UiKit.label("", 30, UiKit.ACCENT_2, 8)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main.add_child(_clock)
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top.add_theme_constant_override("separation", 60)
	main.add_child(top)
	top.add_child(_window())
	top.add_child(_side())
	_total = UiKit.label("", 30, UiKit.TEXT, 8)
	_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main.add_child(_total)
	_track = HBoxContainer.new()
	_track.custom_minimum_size.y = TRACK_H
	_track.add_theme_constant_override("separation", 18)
	main.add_child(_track)
	_rebuild()
	UiKit.animate_in(main, 0.05, Vector2(0, 40))
	var tick := Timer.new()
	tick.wait_time = 1.0
	tick.autostart = true
	tick.timeout.connect(_tick)
	add_child(tick)


func _build_backdrop() -> void:
	var bg := TextureRect.new()
	bg.texture = GameArt.ui("lobby")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(1.0, 0.82, 0.6)
	add_child(UiKit.full_rect(bg))
	var shade := TextureRect.new()
	shade.texture = UiKit.gradient_texture([Color("140b08d9"), Color("2a180b80"), Color("140b08e6")], [0.0, 0.5, 1.0])
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(UiKit.full_rect(shade))


## A Crown Rush match between bots in this weekend's arena.
func _window() -> Control:
	var win := Control.new()
	win.custom_minimum_size = WINDOW
	win.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var holder := SubViewportContainer.new()
	holder.stretch = true
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.add_child(UiKit.full_rect(holder))
	var vp := SubViewport.new()
	vp.handle_input_locally = false
	vp.gui_disable_input = true
	vp.audio_listener_enable_2d = false
	holder.add_child(vp)
	var live := Match.new()
	live.attract = true
	live.event = true
	vp.add_child(live)
	var border := Panel.new()
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame: StyleBoxTexture = GameArt.slice("window_frame", Vector4(48, 48, 48, 48))
	if frame != null:
		frame.set_expand_margin_all(12.0)
		frame.modulate_color = Color.WHITE.lerp(UiKit.ACCENT, 0.35)
		border.add_theme_stylebox_override("panel", frame)
	win.add_child(UiKit.full_rect(border))
	var tag := UiKit.label("●  LIVE  •  %s" % MatchSetup.arena_name(EventCatalog.arena(PlayerProfile.data.week)), 24, Color.WHITE, 6)
	tag.add_theme_stylebox_override("normal", UiKit.box(Color(GOLD_BOTTOM, 0.9), 14, Color(UiKit.ACCENT, 0.8), 2))
	tag.position = Vector2(26, 24)
	win.add_child(tag)
	return win


## The crown, how it works, and PLAY.
func _side() -> Control:
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.custom_minimum_size.x = 640
	col.add_theme_constant_override("separation", 10)
	var crown: TextureRect = GameArt.rect(GameArt.ui("crown"), Vector2(230, 150))
	crown.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(crown)
	for i: int in RULES.size():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		row.add_child(UiKit.label(str(i + 1), 38, UiKit.ACCENT, 8))
		var text: String = RULES[i] % EventCatalog.MAX_SECONDS if "%d" in RULES[i] else RULES[i]
		row.add_child(UiKit.label(text, 32, UiKit.TEXT, 8))
		col.add_child(row)
	var gap := Control.new()
	gap.custom_minimum_size.y = 6
	col.add_child(gap)
	_play = UiKit.primary_button("PLAY", func() -> void: play_requested.emit(), 560)
	_play.name = "Play"
	_play.set_meta("sfx", "ui_start")
	_play.custom_minimum_size.y = 120
	_play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(_play)
	RedDot.put(_play, func() -> bool: return PlayerProfile.data.event_on() and PlayerProfile.data.crown_battles == 0, Vector2(10, 6))
	return col


# --- Rewards ------------------------------------------------------------------------

func _rebuild() -> void:
	var p: PlayerProgress = PlayerProfile.data
	for c: Node in _track.get_children():
		_track.remove_child(c)
		c.queue_free()
	for step: int in EventCatalog.STEPS.size():
		_track.add_child(_card(step))
	var next: int = p.event_next_step()
	_total.text = "%s SECONDS WITH THE CROWN THIS WEEKEND" % UiKit.thousands(p.crown_seconds)
	if not p.event_on():
		_total.text = "HOLD THE CROWN THIS WEEKEND TO EARN THESE"
	elif next >= 0:
		_total.text += "  •  %s TO GO" % UiKit.thousands(int(EventCatalog.STEPS[next]["seconds"]) - p.crown_seconds)
	_play.disabled = not p.event_on()
	_play.text = "PLAY" if p.event_on() else "OPENS FRIDAY"
	_tick()


func _card(step: int) -> Control:
	var p: PlayerProgress = PlayerProfile.data
	var target: int = EventCatalog.STEPS[step]["seconds"]
	var before: int = int(EventCatalog.STEPS[step - 1]["seconds"]) if step > 0 else 0
	var taken: bool = p.crown_claimed.get(step, false)
	var ready_now: bool = p.event_step_ready(step)
	var gift: Dictionary = p.event_reward(step)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	col.add_child(UiKit.progress_bar(clampf(float(p.crown_seconds - before) / float(target - before), 0.0, 1.0), UiKit.GOOD if taken or ready_now else UiKit.ACCENT, 18))
	var skin: LobbyBox = LobbyBox.make(GOLD_TOP, GOLD_BOTTOM, Color("c79a3e"), Vector2(24, 24), Vector2(14, 10))
	if taken:
		skin.top = GOLD_TOP.darkened(0.55)
		skin.bottom = GOLD_BOTTOM.darkened(0.45)
		skin.rim = Color("5c6684")
	if ready_now:
		skin.rim = UiKit.GOOD
		skin.rim_width = 5.0
		skin.glow = Color(UiKit.GOOD, 0.35)
		skin.glow_size = 8.0
	var card := PanelContainer.new()
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", skin)
	col.add_child(card)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	card.add_child(box)
	box.add_child(_centered("%d SECONDS" % target, 27, UiKit.ACCENT))
	var art: Control
	if gift["kind"] == "title":
		art = GameArt.rect(GameArt.ui("crown"), Vector2(150, 110))
	else:
		art = GiftScreen.GiftArt.new(gift, UiKit.ACCENT, ready_now)
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(art)
	var words: String = RewardReveal._name_of(gift)
	box.add_child(_centered("CLAIM" if ready_now else ("TITLE: " + words if gift["kind"] == "title" else words), 32 if ready_now else 26, UiKit.GOOD if ready_now else UiKit.TEXT))
	if taken:
		box.modulate = Color(0.5, 0.52, 0.62)
		var mark := CenterContainer.new()
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.add_child(GameArt.rect(GameArt.icon("check"), Vector2(120, 120)))
		card.add_child(mark)
	elif ready_now:
		var b := Button.new()
		b.name = "Claim%d" % step
		b.focus_mode = Control.FOCUS_NONE
		b.set_meta("sfx", "ui_confirm")
		for key: String in ["normal", "hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(key, StyleBoxEmpty.new())
		b.pressed.connect(_claim.bind(step))
		card.add_child(b)
		RedDot.put(card, Callable(), Vector2(2, 2))
	return col


static func _centered(text: String, size_px: int, color: Color) -> Label:
	var l: Label = UiKit.label(text, size_px, color, 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _claim(step: int) -> void:
	var got: Array[Dictionary] = RewardClaims.event([step], get_tree(), get_global_mouse_position())
	_rebuild.call_deferred()  # not while the tapped button is still busy
	if got.is_empty():
		return
	RewardClaims.show(self, got, func(action: String) -> void:
		if action == "open_drop":
			var popup := DropPopup.new()
			popup.closed.connect(func() -> void: RewardReveal.open_waiting_soon(self))
			add_child(popup)
		else:
			RewardReveal.open_waiting_soon(self))


# --- The clock ------------------------------------------------------------------------

## "2d 5h left", for this page and the title screen's card.
static func time_left() -> String:
	var p: PlayerProgress = PlayerProfile.data
	return "%s left" % EventCatalog.time_left(p.day, EventCatalog.clock_now()) if EventCatalog.is_on(p.day) else "Test: open every day"


func _tick() -> void:
	PlayerProfile.refresh()
	var on: bool = PlayerProfile.data.event_on()
	if on != _was_on:  # it opened or closed while this page was up
		_was_on = on
		_rebuild()
		RewardReveal.open_waiting_soon(self)
		return
	_clock.text = "THIS WEEKEND  •  %s" % time_left().to_upper() if on else "EVERY FRIDAY TO SUNDAY"
