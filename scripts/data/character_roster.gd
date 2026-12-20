class_name CharacterRoster
extends RefCounted
## The 18 playable characters. Art lives in assets/characters/<id>.png.
## All characters share identical stats for the test build: only the token differs.

const CHARACTERS: Array[Dictionary] = [
	{"id": "rammer", "name": "RAMMER", "color": Color("f4c430")},
	{"id": "dash", "name": "DASH", "color": Color("29b6f6")},
	{"id": "spike", "name": "SPIKE", "color": Color("e53935")},
	{"id": "volt", "name": "VOLT", "color": Color("ffd740")},
	{"id": "blaze", "name": "BLAZE", "color": Color("ff7a1a")},
	{"id": "frost", "name": "FROST", "color": Color("80d8ff")},
	{"id": "toxic", "name": "TOXIC", "color": Color("76ff03")},
	{"id": "robo", "name": "ROBO", "color": Color("ff9800")},
	{"id": "gravity", "name": "GRAVITY", "color": Color("7c4dff")},
	{"id": "boom", "name": "BOOM", "color": Color("ff5252")},
	{"id": "shadow", "name": "SHADOW", "color": Color("9575cd")},
	{"id": "magnet", "name": "MAGNET", "color": Color("448aff")},
	{"id": "champ", "name": "CHAMP", "color": Color("ffb300")},
	{"id": "saw", "name": "SAW", "color": Color("ff7043")},
	{"id": "quake", "name": "QUAKE", "color": Color("ffab40")},
	{"id": "spore", "name": "SPORE", "color": Color("8bc34a")},
	{"id": "tide", "name": "TIDE", "color": Color("26c6da")},
	{"id": "void", "name": "VOID", "color": Color("d500f9")},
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
