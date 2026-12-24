class_name NameFilter
extends RefCounted
## Which player names may be shown to others (D-094). The phone uses it to say so
## while you type; the server uses it again, because a phone can be changed.
## It knows the usual tricks (sh1t, f.u.c.k, fuuuck, look-alike Cyrillic letters).
## No list catches everything: the rest is what reports are for.

## What others see instead of a name that isn't allowed.
const INSTEAD: String = "PLAYER"

# The lists are written in ROT13 so this public file doesn't show the words.
# Read or add to them with: tr 'a-z' 'n-za-m'. Lower case, no accents.
## Bad wherever they are, also inside a longer word. Apps and sites to meet
## elsewhere are here too: some players are young.
const ANYWHERE: String = """
nefpuybpu ovgpu oybjwbo oylng obyybpx ohprgn pnenyub pnmmb pyvgbevf pbaaneq phag qvpxurnq qvyqb qvfpbeq
rwnphyng raphyr snttbg sntbg sbgmr shpx shx unaqwbo uragnv uvgyre uherafbua vaprfg vafgntenz wronp wvmm
xybbgmnx xhejn znevpba znfgheong zvreqn zbyrfg anmv arhxra avttn avttre avtte baylsnaf bebfch cnrqbcuvy
crqbcuvy craqrwb cravf cuhpx cvqbe cvmqn cbea chffl chgnva chggnan ergneq fnybcr fpurvffr fpuynzcr fuvg
fvxgve fyhg fancpung fgebamb fhvpvqr gryrtenz gvxgbx genaal gjng inssnaphyb intvan jnax jungfncc juber jvpufre"""
## Only as a whole word: they are also inside harmless ones.
const WHOLE: String = """
nqzva nqzvavfgengbe nzx nany nahf nefr nefrubyr nff nffubyr obbo obbof pnoeba puvax puhw pbpx pbpxf pbba phyb
phz phzzvat plxn qrirybcre qvpx qvpxf qlxr snt sntf svpx sbqre tbbx urvy ubzb uhw uher vfvf wbqre xnaxre xvxr
xxx xlf zreqr zvys zbqrengbe arteb avdhr abapr ahqr ahqrf bssvpvny cnrqb cnxv crqb chgn chgr chgb encr encrq encvfg
encre frk frkl fcvp fgnss fhxn fhccbeg gubg gvg gvgf gvggvrf gebvn iretn ivnqb jbt"""
## Looked for with the spaces taken out.
const PHRASES: String = """
tnfpunzore tbbtyrcynl urvyuvgyre xvyyhefrys xvyylbhefrys fynzfgbarf fhpxzl juvgrcbjre"""
## Harmless words with a bad one inside.
const FINE: String = """
anmvz anmve anmven ergneqnag fnygjngre fphagubecr fuvvgnxr fuvgnxr fjnax fjnaxre fjnaxl jnaxry"""

const LOOKALIKES: Dictionary = {
	"0": "o", "3": "e", "4": "a", "5": "s", "6": "g", "7": "t", "8": "b", "9": "g", "@": "a", "$": "s", "€": "e", "+": "t", "(": "c", "£": "l", "¡": "i",
	"à": "a", "á": "a", "â": "a", "ã": "a", "ä": "a", "å": "a", "ā": "a", "ą": "a", "æ": "a", "ç": "c", "ć": "c", "č": "c",
	"è": "e", "é": "e", "ê": "e", "ë": "e", "ē": "e", "ę": "e", "ě": "e", "ì": "i", "í": "i", "î": "i", "ï": "i", "ī": "i", "ı": "i",
	"ñ": "n", "ń": "n", "ň": "n", "ò": "o", "ó": "o", "ô": "o", "õ": "o", "ö": "o", "ø": "o", "ō": "o", "ő": "o", "ł": "l", "ř": "r",
	"ś": "s", "š": "s", "ş": "s", "ß": "ss", "ù": "u", "ú": "u", "û": "u", "ü": "u", "ū": "u", "ů": "u", "ű": "u", "ý": "y", "ÿ": "y", "ź": "z", "ż": "z", "ž": "z", "ğ": "g",
}
## Cyrillic (and a few Greek) letters that look like ours, for names that mix them.
const CYRILLIC_LOOKS: Dictionary = {
	"а": "a", "в": "b", "с": "c", "е": "e", "ё": "e", "н": "h", "і": "i", "ї": "i", "ј": "j", "к": "k", "м": "m", "о": "o", "р": "p", "ѕ": "s", "т": "t", "у": "y", "х": "x",
	"α": "a", "ε": "e", "ι": "i", "κ": "k", "ν": "v", "ο": "o", "ρ": "p", "τ": "t", "υ": "u", "χ": "x",
}
## How they sound, for names written in Cyrillic.
const CYRILLIC_SOUNDS: Dictionary = {
	"а": "a", "б": "b", "в": "v", "г": "g", "д": "d", "е": "e", "ё": "e", "ж": "zh", "з": "z", "и": "i", "й": "y", "к": "k", "л": "l", "м": "m", "н": "n",
	"о": "o", "п": "p", "р": "r", "с": "s", "т": "t", "у": "u", "ф": "f", "х": "h", "ц": "ts", "ч": "ch", "ш": "sh", "щ": "sh", "ы": "y", "э": "e", "ю": "yu", "я": "ya", "ь": "", "ъ": "",
}
## A phone number, with room for PLAYER1234 and a birth year.
const MAX_DIGITS: int = 6

static var _anywhere: RegEx
static var _whole: RegEx
static var _phrases: RegEx
static var _fine: RegEx
static var _link: RegEx


## The name to show others: tidied up, or INSTEAD.
static func safe(value: Variant) -> String:
	var tidy: String = NetProtocol.clean_name(value)
	return tidy if is_ok(tidy) else INSTEAD


static func is_ok(text: String) -> bool:
	_prepare()
	var low: String = text.to_lower()
	if _link.search(low) != null or _digits(low) > MAX_DIGITS:
		return false
	for sounds: Dictionary in [CYRILLIC_LOOKS, CYRILLIC_SOUNDS]:
		for one: String in ["i", "l"]:
			if _is_bad(_letters(low, sounds, one)):
				return false
	# "TIT4" and "88ASS": numbers that aren't meant as letters
	return not _is_bad(_letters(low, CYRILLIC_LOOKS, "", false))


## The name in plain letters, with single spaces for everything else. `one` is what 1, | and ! stand for.
static func _letters(low: String, sounds: Dictionary, one: String, digits_too: bool = true) -> String:
	var out: String = ""
	for ch: String in low:
		if ch >= "a" and ch <= "z":
			out += ch
		elif ch in "0123456789" and not digits_too:
			out += " "
		elif ch in "1|!":
			out += one if one != "" else " "
		else:
			out += LOOKALIKES.get(ch, sounds.get(ch, " "))
	return out


static func _is_bad(text: String) -> bool:
	var words: PackedStringArray = _fine.sub(text, " ", true).split(" ", false)
	var short: int = 0
	for word: String in words:
		if _anywhere.search(word) != null or _whole.search(word) != null:
			return true
		short += int(word.length() <= 2)
	var joined: String = "".join(words)
	# Only when it looks spelled out, or MASS HIT would be bad too
	return _phrases.search(joined) != null or (words.size() > 1 and short * 2 >= words.size() and (_anywhere.search(joined) != null or _whole.search(joined) != null))


static func _digits(text: String) -> int:
	var n: int = 0
	for ch: String in text:
		n += int(ch >= "0" and ch <= "9")
	return n


static func _prepare() -> void:
	if _link != null:
		return
	_anywhere = _pattern(ANYWHERE, "%s")
	_whole = _pattern(WHOLE, "^(%s)$")
	_phrases = _pattern(PHRASES, "%s")
	_fine = _pattern(FINE, "%s")
	_link = RegEx.create_from_string("@.+\\.|https?:|www\\.|\\.(com|net|org|gg|io)\\b")


## Every letter may be repeated: "fuuuck" is the same word.
static func _pattern(list: String, frame: String) -> RegEx:
	var words: PackedStringArray = []
	for word: String in list.replace("\n", " ").split(" ", false):
		var part: String = ""
		for ch: String in word:
			part += char((ch.unicode_at(0) - 97 + 13) % 26 + 97) + "+"
		words.append(part)
	return RegEx.create_from_string(frame % "|".join(words))
