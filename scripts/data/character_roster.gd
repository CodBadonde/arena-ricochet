class_name CharacterRoster
extends RefCounted
## The 18 playable characters. Art lives in assets/characters/<id>.png.
## Stats are 1 to 5 with 12 points each (docs/CHARACTERS.md, D-022). How a stat
## turns into numbers lives in SimTuning; abilities are described in
## CharacterAbility and run in SimWorld.

const CHARACTERS: Array[Dictionary] = [
	{"id": "rammer", "name": "RAMMER", "color": Color("f4c430"), "tagline": "Head first. Every time.", "power": 4, "speed": 2, "weight": 4, "toughness": 2, "role": "Bruiser"},
	{"id": "dash", "name": "DASH", "color": Color("29b6f6"), "tagline": "Gone before you blink.", "power": 2, "speed": 5, "weight": 2, "toughness": 3, "role": "Speedster"},
	{"id": "spike", "name": "SPIKE", "color": Color("e53935"), "tagline": "Don't touch. Seriously.", "power": 3, "speed": 2, "weight": 3, "toughness": 4, "role": "Counter"},
	{"id": "volt", "name": "VOLT", "color": Color("ffd740"), "tagline": "Fully charged, always.", "power": 3, "speed": 4, "weight": 2, "toughness": 3, "role": "Striker"},
	{"id": "blaze", "name": "BLAZE", "color": Color("ff7a1a"), "tagline": "Leaves the arena scorched.", "power": 4, "speed": 3, "weight": 2, "toughness": 3, "role": "Zoner"},
	{"id": "frost", "name": "FROST", "color": Color("80d8ff"), "tagline": "Cool head, cold hits.", "power": 2, "speed": 3, "weight": 3, "toughness": 4, "role": "Control"},
	{"id": "toxic", "name": "TOXIC", "color": Color("76ff03"), "tagline": "Spreads trouble everywhere.", "power": 2, "speed": 2, "weight": 3, "toughness": 5, "role": "Attrition tank"},
	{"id": "robo", "name": "ROBO", "color": Color("ff9800"), "tagline": "Calculated ricochets.", "power": 3, "speed": 3, "weight": 3, "toughness": 3, "role": "All-rounder"},
	{"id": "gravity", "name": "GRAVITY", "color": Color("7c4dff"), "tagline": "Everything falls my way.", "power": 2, "speed": 3, "weight": 4, "toughness": 3, "role": "Control"},
	{"id": "boom", "name": "BOOM", "color": Color("ff5252"), "tagline": "Subtle as an explosion.", "power": 5, "speed": 3, "weight": 2, "toughness": 2, "role": "Burst"},
	{"id": "shadow", "name": "SHADOW", "color": Color("9575cd"), "tagline": "You never see the hit.", "power": 4, "speed": 4, "weight": 1, "toughness": 3, "role": "Assassin"},
	{"id": "magnet", "name": "MAGNET", "color": Color("448aff"), "tagline": "Opposites crash together.", "power": 3, "speed": 3, "weight": 4, "toughness": 2, "role": "Control"},
	{"id": "champ", "name": "CHAMP", "color": Color("ffb300"), "tagline": "Undefeated. Allegedly.", "power": 3, "speed": 2, "weight": 5, "toughness": 2, "role": "Heavyweight"},
	{"id": "saw", "name": "SAW", "color": Color("ff7043"), "tagline": "Cuts every corner.", "power": 4, "speed": 3, "weight": 3, "toughness": 2, "role": "Striker"},
	{"id": "quake", "name": "QUAKE", "color": Color("ffab40"), "tagline": "Shakes the whole floor.", "power": 3, "speed": 1, "weight": 5, "toughness": 3, "role": "Fortress"},
	{"id": "spore", "name": "SPORE", "color": Color("8bc34a"), "tagline": "Grows on you. Hard.", "power": 1, "speed": 3, "weight": 3, "toughness": 5, "role": "Support tank"},
	{"id": "tide", "name": "TIDE", "color": Color("26c6da"), "tagline": "Rolls in, washes out.", "power": 3, "speed": 4, "weight": 3, "toughness": 2, "role": "Mover"},
	{"id": "void", "name": "VOID", "color": Color("d500f9"), "tagline": "Swallows the competition.", "power": 3, "speed": 4, "weight": 1, "toughness": 4, "role": "Trickster"},
]

static var _textures: Dictionary = {}


static func count() -> int:
	return CHARACTERS.size()


static func get_entry(id: String) -> Dictionary:
	for entry: Dictionary in CHARACTERS:
		if entry["id"] == id:
			return entry
	return CHARACTERS[0]


static func ids() -> Array[String]:
	var out: Array[String] = []
	for entry: Dictionary in CHARACTERS:
		out.append(entry["id"])
	return out


static func texture(id: String) -> Texture2D:
	if not _textures.has(id):
		_textures[id] = load("res://assets/characters/%s.png" % id)
	return _textures[id]


static func display_name(id: String) -> String:
	return get_entry(id)["name"]


static func accent(id: String) -> Color:
	return get_entry(id)["color"]


static func tagline(id: String) -> String:
	return get_entry(id).get("tagline", "")


## Stat card values, 1 to 5.
static func stats(id: String) -> Dictionary:
	var entry: Dictionary = get_entry(id)
	return {
		"POWER": entry.get("power", 3),
		"SPEED": entry.get("speed", 3),
		"WEIGHT": entry.get("weight", 3),
		"TOUGHNESS": entry.get("toughness", 3),
	}


static func role(id: String) -> String:
	return get_entry(id).get("role", "")


static func stat(id: String, key: String) -> int:
	return int(get_entry(id).get(key, 3))
