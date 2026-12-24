class_name RulesPopup
extends SafetyPopup
## The player rules, agreed to once before choosing a name or meeting others
## (D-094; Google Play asks for this). The full text is docs/store/player-rules.md.

## Raise it when the rules change, and everyone is asked again.
const VERSION: int = 1
const RULES: Array[String] = [
	"Keep your name friendly. No insults, hate, sexual words or adverts.",
	"Stay safe: never put your real name, phone number or address in it.",
	"Play fair. No cheating, and no spoiling matches on purpose.",
]

var _then: Callable


static func agreed() -> bool:
	return GameSettings.rules_agreed >= VERSION


## Opens over the screen `from` is on. `then` runs once the player has agreed.
static func ask(from: Control, then: Callable) -> void:
	var popup := RulesPopup.new()
	popup._then = then
	var screen: Node = from
	while screen.get_parent() is Control:
		screen = screen.get_parent()
	screen.add_child(popup)


func build() -> void:
	line("PLAY FAIR", 54, UiKit.ACCENT)
	for rule: String in RULES:
		line(rule, 32)
	line("You can report or block anyone you meet. Players who break the rules get a new name or can't play online.", 26, UiKit.TEXT_DIM)
	if BuildInfo.RULES_URL != "":
		row([named("Full", UiKit.button("READ ALL THE RULES", func() -> void: OS.shell_open(BuildInfo.RULES_URL), 500))])
	if agreed():
		row([close_button()])
	else:
		row([close_button("NOT NOW"), named("Agree", UiKit.primary_button("I AGREE", _agree, 460, UiKit.GOOD))])


func _agree() -> void:
	GameSettings.rules_agreed = VERSION
	GameSettings.save_settings()
	close()
	if _then.is_valid():
		_then.call()
