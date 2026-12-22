class_name TumbleCatalog
extends RefCounted
## Every number and list behind the daily side game, TOKEN TUMBLE (D-063).
## Tune values here, never in the screens.

const NAME: String = "TOKEN TUMBLE"

# --- The wall -----------------------------------------------------------------

## Columns in the wall at the start, and the first column that is over the line.
const START_COLUMNS: int = 8
const LIMIT: int = 12
## Columns still to come. They roll in when the wall gets thinner than MIN_COLUMNS,
## or after too many misses; once they are used up, only misses bring more.
const RESERVE: int = 7
const MIN_COLUMNS: int = 5
## Shots that smash nothing before the wall moves in, for each time it has moved
## already; the last one repeats.
const MISSES: Array[int] = [5, 5, 4, 4, 3]
## Chance that a new token is one that already has a pair waiting for it, so a run
## of bad luck can't lose the game.
const KIND_DEAL: float = 0.5
## Share of the pattern that is a random other fighter instead.
const NOISE: float = 0.3
const PATTERNS: int = 6

## One fighter from each group is in a day's wall, so no two look alike. Any of
## the 36 could be here, but these read best at a small size.
const KINDS: Array[Array] = [
	["chilli", "draco", "spike", "shogun"],
	["hive", "pharaoh"],
	["alien", "thorn"],
	["shark", "tide"],
	["gravity", "wizard"],
	["candy", "boom"],
]
## The light behind each group's tokens.
const GLOW: Array[Color] = [Color("ff4a2e"), Color("ffcb2e"), Color("5df06a"), Color("38a8ff"), Color("a55bff"), Color("ffd9f2")]

## Arena the day is played in: floor art, the blocks that push the wall, the pad
## the shots leave from, where the middle of its stone is in the picture (the
## painted shadow pushes it off centre) and the light.
const THEMES: Array[Dictionary] = [
	{"arena": "arena_02", "name": "STONE RUINS", "block": "stone_block", "pad": "stone_pad", "mid": Vector2(0.473, 0.467), "color": Color("9be15d")},
	{"arena": "arena_03", "name": "ICE TEMPLE", "block": "ice_crate", "pad": "ice_pad", "mid": Vector2(0.488, 0.475), "color": Color("6fdcff")},
	{"arena": "arena_04", "name": "LAVA FORGE", "block": "lava_crate", "pad": "lava_pad", "mid": Vector2(0.473, 0.461), "color": Color("ff7a2e")},
	{"arena": "arena_05", "name": "DESERT TEMPLE", "block": "desert_tablet", "pad": "desert_pad", "mid": Vector2(0.477, 0.471), "color": Color("ffc65c")},
	{"arena": "arena_06", "name": "SUNKEN RUINS", "block": "sunken_block", "pad": "sunken_pad", "mid": Vector2(0.498, 0.479), "color": Color("3fe0c8")},
]

# --- Points -------------------------------------------------------------------

const POINTS_SMASH: int = 10
## For each token after the third in one smash.
const POINTS_EXTRA: int = 10
## For each token that was left hanging and tumbled.
const POINTS_TUMBLE: int = 20
## Smashes in a row multiply the points, up to this.
const MAX_STREAK: int = 5
const POINTS_CLEAR: int = 1500
## For each shot under PAR when the wall is cleared.
const PAR: int = 50
const POINTS_PER_SPARE: int = 50
## Points for one, two and three stars. Clearing the wall gives all three (D-066).
const STARS: Array[int] = [1500, 5000, 10000]

# --- Your own fighter as a shot --------------------------------------------------

## Tokens smashed or tumbled to charge it, and points for each one it hits.
const HERO_CHARGE: int = 24
const POINTS_HERO: int = 20

# --- Coins --------------------------------------------------------------------

## The first finished go of the day pays; later goes are for fun.
const COINS_PLAY: int = 50
const COINS_PER_STAR: int = 25


static func stars(score: int, won: bool = false) -> int:
	if won:
		return STARS.size()
	return STARS.filter(func(need: int) -> bool: return score >= need).size()


static func coins_for(score: int, won: bool = false) -> int:
	return COINS_PLAY + COINS_PER_STAR * stars(score, won)


static func max_coins() -> int:
	return COINS_PLAY + COINS_PER_STAR * STARS.size()


static func seed_of(date: String) -> int:
	return hash(date + "/tumble")


## The day's fighters, one per group.
static func kinds(day_seed: int) -> Array[String]:
	var rng := RandomNumberGenerator.new()
	rng.seed = day_seed
	var out: Array[String] = []
	for group: Array in KINDS:
		out.append(group[rng.randi_range(0, group.size() - 1)])
	return out


static func theme(day_seed: int) -> Dictionary:
	return THEMES[absi(day_seed) % THEMES.size()]
