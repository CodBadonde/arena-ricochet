class_name NoticePopup
extends SafetyPopup
## Something the player has to know from us: a new name, a ban, a gift (SafetyDesk).

signal closed

var _texts: PackedStringArray


func _init(texts: PackedStringArray) -> void:
	_texts = texts


func build() -> void:
	line("MESSAGE FROM SLAM STONES", 44, UiKit.ACCENT)
	for text: String in _texts:
		line(text, 32)
	row([named("Rules", UiKit.button("PLAYER RULES", func() -> void: RulesPopup.ask(self, Callable()), 420)),
		named("Ok", UiKit.primary_button("OK", handle_back, 300, UiKit.GOOD))])


func close() -> void:
	closed.emit()
	super()
