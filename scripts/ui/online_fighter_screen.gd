class_name OnlineFighterScreen
extends Control
## Fighter select inside the online flow (D-037, Conor: online needs its own
## player select instead of going back through PLAY). The same roster, stage and
## card as match setup; CONFIRM returns to the ONLINE screen and, if you are
## already in a room, tells the server so the lobby shows your new fighter.

signal done
signal cancelled
## Only as HEROES: a tab along the bottom.
signal tab_picked(id: String)

## Opened from the main menu ONLINE button: BACK goes to the menu, not the lobby.
var from_menu: bool = false
## HEROES on the title screen (D-052): the same screen, but only picking a fighter.
var heroes: bool = false

var fighter: CharacterSelect


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	var bg := TextureRect.new()
	bg.texture = load(ArenaLayout.arena_02().background_path)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	UiKit.full_rect(bg)
	add_child(bg)
	add_child(UiKit.dim_layer(0.82))

	var margin := MarginContainer.new()
	UiKit.full_rect(margin)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 50)
	for side: String in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	add_child(margin)
	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 18)
	margin.add_child(main)
	var header: Control = UiKit.screen_header("HEROES" if heroes else "CHOOSE HERO", go_back)
	main.add_child(header)
	if heroes:
		var how: Button = UiKit.button("?  HOW TO UNLOCK", func() -> void: add_child(UnlockGuide.new()), 330)
		how.name = "HowToUnlock"
		var sides: Node = header.get_child(1)
		sides.add_child(how)
		sides.move_child(how, 1)  # beside BACK

	var holder := Control.new()
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_child(holder)
	fighter = CharacterSelect.new()
	fighter.confirm_text = "SELECT" if heroes else "CONFIRM"
	fighter.start_requested.connect(_confirm)
	UiKit.full_rect(fighter)
	holder.add_child(fighter)
	UiKit.animate_in(holder, 0.0, Vector2(160, 0), 0.35)
	if heroes:
		main.add_theme_constant_override("separation", 8)
		LobbyTabs.attach(self, margin, "heroes", func(id: String) -> void: tab_picked.emit(id))


func _confirm() -> void:
	GameSettings.save_settings()
	Online.client.set_profile(Online.player_name(), Online.my_look(), Online.my_heroes())
	Online.client.set_character(GameSettings.player_character)
	done.emit()


## BACK keeps whichever playable fighter was last picked.
func go_back() -> void:
	if from_menu:
		GameSettings.save_settings()
		cancelled.emit()
	else:
		_confirm()
