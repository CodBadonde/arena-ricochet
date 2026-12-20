class_name CharacterRoster
extends RefCounted
## The 18 playable characters. Art lives in assets/characters/<id>.png.
## All characters share identical stats for now: only the token differs.
## Per-character stats are the next step ("Character identity" on the roadmap);
## the stat card on the select screen already reads them from stats().

const CHARACTERS: Array[Dictionary] = [
	{"id": "rammer", "name": "RAMMER", "color": Color("f4c430"), "tagline": "Head first. Every time."},
	{"id": "dash", "name": "DASH", "color": Color("29b6f6"), "tagline": "Gone before you blink."},
	{"id": "spike", "name": "SPIKE", "color": Color("e53935"), "tagline": "Don't touch. Seriously."},
	{"id": "volt", "name": "VOLT", "color": Color("ffd740"), "tagline": "Fully charged, always."},
	{"id": "blaze", "name": "BLAZE", "color": Color("ff7a1a"), "tagline": "Leaves the arena scorched."},
	{"id": "frost", "name": "FROST", "color": Color("80d8ff"), "tagline": "Cool head, cold hits."},
	{"id": "toxic", "name": "TOXIC", "color": Color("76ff03"), "tagline": "Spreads trouble everywhere."},
	{"id": "robo", "name": "ROBO", "color": Color("ff9800"), "tagline": "Calculated ricochets."},
	{"id": "gravity", "name": "GRAVITY", "color": Color("7c4dff"), "tagline": "Everything falls my way."},
	{"id": "boom", "name": "BOOM", "color": Color("ff5252"), "tagline": "Subtle as an explosion."},
	{"id": "shadow", "name": "SHADOW", "color": Color("9575cd"), "tagline": "You never see the hit."},
	{"id": "magnet", "name": "MAGNET", "color": Color("448aff"), "tagline": "Opposites crash together."},
	{"id": "champ", "name": "CHAMP", "color": Color("ffb300"), "tagline": "Undefeated. Allegedly."},
	{"id": "saw", "name": "SAW", "color": Color("ff7043"), "tagline": "Cuts every corner."},
	{"id": "quake", "name": "QUAKE", "color": Color("ffab40"), "tagline": "Shakes the whole floor."},
	{"id": "spore", "name": "SPORE", "color": Color("8bc34a"), "tagline": "Grows on you. Hard."},
	{"id": "tide", "name": "TIDE", "color": Color("26c6da"), "tagline": "Rolls in, washes out."},
	{"id": "void", "name": "VOID", "color": Color("d500f9"), "tagline": "Swallows the competition."},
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


## Stat card values, 1 to 5. Everyone is balanced (3) until characters get
## their own mass, speed and toughness.
static func stats(id: String) -> Dictionary:
	var entry: Dictionary = get_entry(id)
	return {
		"POWER": entry.get("power", 3),
		"SPEED": entry.get("speed", 3),
		"WEIGHT": entry.get("weight", 3),
		"TOUGHNESS": entry.get("toughness", 3),
	}
