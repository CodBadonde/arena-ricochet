class_name CharacterRoster
extends RefCounted
## The 36 playable characters. Art lives in assets/characters/<id>.png.
## Stats are 1 to 5 with 12 points each (docs/CHARACTERS.md, D-022). How a stat
## turns into numbers lives in SimTuning; abilities are described in
## CharacterAbility and run in SimWorld.

const CHARACTERS: Array[Dictionary] = [
	{"id": "rammer", "name": "RAMMER", "color": Color("f4c430"), "tagline": "Head first. Every time.", "power": 4, "speed": 2, "weight": 4, "toughness": 2, "role": "Bruiser"},
	{"id": "dash", "name": "DASH", "color": Color("29b6f6"), "tagline": "Gone before you blink.", "power": 3, "speed": 4, "weight": 2, "toughness": 3, "role": "Speedster"},
	{"id": "spike", "name": "SPIKE", "color": Color("e53935"), "tagline": "Don't touch. Seriously.", "power": 3, "speed": 2, "weight": 3, "toughness": 4, "role": "Counter"},
	{"id": "volt", "name": "VOLT", "color": Color("ffd740"), "tagline": "Fully charged, always.", "power": 3, "speed": 4, "weight": 2, "toughness": 3, "role": "Striker"},
	{"id": "blaze", "name": "BLAZE", "color": Color("ff7a1a"), "tagline": "Leaves the arena scorched.", "power": 4, "speed": 3, "weight": 2, "toughness": 3, "role": "Zoner"},
	{"id": "frost", "name": "FROST", "color": Color("80d8ff"), "tagline": "Cool head, cold hits.", "power": 2, "speed": 3, "weight": 3, "toughness": 4, "role": "Control"},
	{"id": "toxic", "name": "TOXIC", "color": Color("76ff03"), "tagline": "Spreads trouble everywhere.", "power": 2, "speed": 3, "weight": 3, "toughness": 4, "role": "Attrition tank"},
	{"id": "robo", "name": "ROBO", "color": Color("ff9800"), "tagline": "Calculated ricochets.", "power": 3, "speed": 3, "weight": 3, "toughness": 3, "role": "All-rounder"},
	{"id": "gravity", "name": "GRAVITY", "color": Color("7c4dff"), "tagline": "Everything falls my way.", "power": 2, "speed": 3, "weight": 4, "toughness": 3, "role": "Control"},
	{"id": "boom", "name": "BOOM", "color": Color("ff5252"), "tagline": "Subtle as an explosion.", "power": 4, "speed": 3, "weight": 2, "toughness": 3, "role": "Burst"},
	{"id": "shadow", "name": "SHADOW", "color": Color("9575cd"), "tagline": "You never see the hit.", "power": 4, "speed": 4, "weight": 1, "toughness": 3, "role": "Assassin"},
	{"id": "magnet", "name": "MAGNET", "color": Color("448aff"), "tagline": "Opposites crash together.", "power": 3, "speed": 3, "weight": 4, "toughness": 2, "role": "Control"},
	{"id": "champ", "name": "CHAMP", "color": Color("ffb300"), "tagline": "Undefeated. Allegedly.", "power": 3, "speed": 2, "weight": 5, "toughness": 2, "role": "Heavyweight"},
	{"id": "saw", "name": "SAW", "color": Color("ff7043"), "tagline": "Cuts every corner.", "power": 4, "speed": 2, "weight": 3, "toughness": 3, "role": "Striker"},
	{"id": "quake", "name": "QUAKE", "color": Color("ffab40"), "tagline": "Shakes the whole floor.", "power": 3, "speed": 1, "weight": 5, "toughness": 3, "role": "Fortress"},
	{"id": "spore", "name": "SPORE", "color": Color("8bc34a"), "tagline": "Grows on you. Hard.", "power": 1, "speed": 3, "weight": 3, "toughness": 5, "role": "Support tank"},
	{"id": "tide", "name": "TIDE", "color": Color("26c6da"), "tagline": "Rolls in, washes out.", "power": 3, "speed": 4, "weight": 3, "toughness": 2, "role": "Mover"},
	{"id": "void", "name": "VOID", "color": Color("d500f9"), "tagline": "Swallows the competition.", "power": 3, "speed": 4, "weight": 1, "toughness": 4, "role": "Trickster"},
	{"id": "fang", "name": "FANG", "color": Color("c62828"), "tagline": "Bites back.", "power": 4, "speed": 3, "weight": 2, "toughness": 3, "role": "Duelist"},
	{"id": "steam", "name": "STEAM", "color": Color("b87333"), "tagline": "Full steam ahead.", "power": 3, "speed": 4, "weight": 2, "toughness": 3, "role": "Rocket"},
	{"id": "pharaoh", "name": "PHARAOH", "color": Color("d4af37"), "tagline": "Walk like a winner.", "power": 2, "speed": 3, "weight": 3, "toughness": 4, "role": "Hexer"},
	{"id": "storm", "name": "STORM", "color": Color("90caf9"), "tagline": "Never stops blowing.", "power": 3, "speed": 4, "weight": 2, "toughness": 3, "role": "Drifter"},
	{"id": "thorn", "name": "THORN", "color": Color("43a047"), "tagline": "Watch your step.", "power": 3, "speed": 2, "weight": 3, "toughness": 4, "role": "Trapper"},
	{"id": "disco", "name": "DISCO", "color": Color("e040fb"), "tagline": "Can't stop the groove.", "power": 2, "speed": 4, "weight": 2, "toughness": 4, "role": "Disruptor"},
	{"id": "draco", "name": "DRACO", "color": Color("e65100"), "tagline": "Scales of steel.", "power": 4, "speed": 2, "weight": 4, "toughness": 2, "role": "Juggernaut"},
	{"id": "jester", "name": "JESTER", "color": Color("9c27b0"), "tagline": "The joke's on you.", "power": 3, "speed": 3, "weight": 2, "toughness": 4, "role": "Trickster"},
	{"id": "candy", "name": "CANDY", "color": Color("f06292"), "tagline": "Sweet. Then sticky.", "power": 2, "speed": 4, "weight": 3, "toughness": 3, "role": "Bouncer"},
	{"id": "shogun", "name": "SHOGUN", "color": Color("b71c1c"), "tagline": "One cut.", "power": 4, "speed": 3, "weight": 2, "toughness": 3, "role": "Blade"},
	{"id": "alien", "name": "ALIEN", "color": Color("69f0ae"), "tagline": "Take me to your leader.", "power": 2, "speed": 3, "weight": 2, "toughness": 5, "role": "Abductor"},
	{"id": "knight", "name": "KNIGHT", "color": Color("b0bec5"), "tagline": "Hold the line.", "power": 3, "speed": 2, "weight": 4, "toughness": 3, "role": "Defender"},
	{"id": "hive", "name": "HIVE", "color": Color("fbc02d"), "tagline": "Busy. Very busy.", "power": 1, "speed": 5, "weight": 2, "toughness": 4, "role": "Harasser"},
	{"id": "chilli", "name": "CHILLI", "color": Color("ff3d00"), "tagline": "Too hot to stop.", "power": 3, "speed": 4, "weight": 2, "toughness": 3, "role": "Tempo"},
	{"id": "wizard", "name": "WIZARD", "color": Color("7e57c2"), "tagline": "Seen it before.", "power": 3, "speed": 3, "weight": 1, "toughness": 5, "role": "Escape artist"},
	{"id": "biker", "name": "BIKER", "color": Color("8d6e63"), "tagline": "Born to ride.", "power": 3, "speed": 5, "weight": 3, "toughness": 1, "role": "Hunter"},
	{"id": "target", "name": "TARGET", "color": Color("689f38"), "tagline": "Target acquired.", "power": 2, "speed": 2, "weight": 4, "toughness": 4, "role": "Artillery"},
	{"id": "shark", "name": "SHARK", "color": Color("0288d1"), "tagline": "Smells blood.", "power": 4, "speed": 4, "weight": 2, "toughness": 2, "role": "Finisher"},
]

## Where each pose really stands, as fractions of its picture: x is the middle of
## the body and feet, y the soles. Props, smoke and splashes push many fighters
## away from the middle of their picture, so centring the picture is not enough.
const POSE_ANCHORS: Dictionary = {
	"alien": Vector2(0.64, 0.93), "biker": Vector2(0.45, 0.985), "blaze": Vector2(0.475, 0.945), "boom": Vector2(0.52, 0.985),
	"candy": Vector2(0.44, 0.985), "champ": Vector2(0.51, 0.985), "chilli": Vector2(0.45, 0.955), "dash": Vector2(0.48, 0.985),
	"disco": Vector2(0.44, 0.985), "draco": Vector2(0.52, 0.89), "fang": Vector2(0.49, 0.985), "frost": Vector2(0.47, 0.955),
	"gravity": Vector2(0.49, 0.985), "hive": Vector2(0.52, 0.985), "jester": Vector2(0.53, 0.985), "knight": Vector2(0.49, 0.985),
	"magnet": Vector2(0.36, 0.985), "pharaoh": Vector2(0.465, 0.985), "quake": Vector2(0.53, 0.92), "rammer": Vector2(0.5, 0.985),
	"robo": Vector2(0.49, 0.985), "saw": Vector2(0.46, 0.985), "shadow": Vector2(0.38, 0.985), "shark": Vector2(0.5, 0.94),
	"shogun": Vector2(0.48, 0.985), "spike": Vector2(0.49, 0.985), "spore": Vector2(0.42, 0.98), "steam": Vector2(0.48, 0.985),
	"storm": Vector2(0.5, 0.965), "target": Vector2(0.49, 0.985), "thorn": Vector2(0.5, 0.985), "tide": Vector2(0.48, 0.94),
	"toxic": Vector2(0.47, 0.975), "void": Vector2(0.42, 0.985), "volt": Vector2(0.45, 0.985), "wizard": Vector2(0.51, 0.985),
}


static func pose_anchor(id: String) -> Vector2:
	return POSE_ANCHORS.get(id, Vector2(0.5, 1.0))


## Where the hero is in their winner pose (assets/poses/win, D-098), as fractions of
## the picture: x the middle between the feet, y the top of everything solid (raised
## arms, swords), z the top of the head, w the soles. A skin with its own drawing has
## its own row, named by the skin's id; other skins share their hero's.
const WINNER_STANCES: Dictionary = {
	"rammer": Vector4(0.52, 0.067, 0.18, 0.935), "dash": Vector4(0.48, 0.075, 0.11, 0.945), "spike": Vector4(0.48, 0.052, 0.16, 0.929),
	"volt": Vector4(0.50, 0.094, 0.16, 0.970), "blaze": Vector4(0.52, 0.115, 0.15, 0.919), "frost": Vector4(0.50, 0.055, 0.21, 0.949),
	"toxic": Vector4(0.48, 0.047, 0.22, 0.939), "robo": Vector4(0.51, 0.047, 0.23, 0.956), "gravity": Vector4(0.51, 0.043, 0.18, 0.974),
	"boom": Vector4(0.51, 0.039, 0.13, 0.980), "shadow": Vector4(0.48, 0.062, 0.08, 0.970), "magnet": Vector4(0.48, 0.022, 0.24, 0.970),
	"champ": Vector4(0.50, 0.022, 0.05, 0.980), "saw": Vector4(0.47, 0.058, 0.08, 0.943), "quake": Vector4(0.50, 0.046, 0.13, 0.873),
	"spore": Vector4(0.45, 0.096, 0.10, 0.929), "tide": Vector4(0.45, 0.053, 0.08, 0.903), "void": Vector4(0.48, 0.088, 0.13, 0.974),
	"fang": Vector4(0.48, 0.028, 0.09, 0.966), "steam": Vector4(0.49, 0.034, 0.10, 0.966), "pharaoh": Vector4(0.51, 0.037, 0.13, 0.974),
	"storm": Vector4(0.50, 0.033, 0.11, 0.935), "thorn": Vector4(0.52, 0.057, 0.16, 0.966), "disco": Vector4(0.47, 0.062, 0.08, 0.966),
	"draco": Vector4(0.48, 0.054, 0.17, 0.842), "jester": Vector4(0.52, 0.038, 0.20, 0.970), "candy": Vector4(0.46, 0.050, 0.10, 0.949),
	"shogun": Vector4(0.53, 0.038, 0.13, 0.970), "alien": Vector4(0.50, 0.068, 0.18, 0.923), "knight": Vector4(0.49, 0.046, 0.27, 0.966),
	"hive": Vector4(0.49, 0.052, 0.12, 0.966), "chilli": Vector4(0.45, 0.054, 0.12, 0.923), "wizard": Vector4(0.52, 0.051, 0.25, 0.970),
	"biker": Vector4(0.45, 0.066, 0.15, 0.929), "target": Vector4(0.52, 0.035, 0.10, 0.976), "shark": Vector4(0.52, 0.071, 0.14, 0.899),
	"skin_rammer_iron_bull": Vector4(0.52, 0.067, 0.19, 0.936),
}


static func winner_stance(id: String, skin: String = "") -> Vector4:
	return WINNER_STANCES.get(skin, WINNER_STANCES.get(id, Vector4(0.5, 0.05, 0.1, 0.96)))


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
