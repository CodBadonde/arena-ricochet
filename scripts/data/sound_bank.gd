class_name SoundBank
extends RefCounted
## The name of every sound file in assets/audio (docs/AUDIO.md). No nodes, so it
## can be tested; the Sound autoload plays them.

const DIR: String = "res://assets/audio/"
const SFX_NAMES: Array[String] = [
	"ui_click", "ui_back", "ui_select", "ui_confirm", "ui_start", "ui_denied", "screen_change",
	"aim_tick", "settled", "ability_ready", "heartbeat", "clock_tick", "slide",
	"ko_final", "count", "go", "victory", "triumph", "defeat",
	"reward", "reward_big", "challenge_done", "level_up", "mastery_up", "trophies", "mvp",
	"drop_land", "drop_open", "match_found", "lock_in",
	"trap_heal", "trap_power", "trap_launch", "trap_warp", "crate_crack", "crate_smash",
	"ab_power", "fin_crash", "fin_slam", "fin_boom", "fin_zap", "fin_freeze", "fin_curse", "fin_heal",
	"fin_spike", "fin_well", "fin_slash", "fin_ambush", "fin_steam",
	"tt_pop", "tt_tumble", "tt_push",
]
## Sounds heard all the time come in several takes (launch_1, launch_2...), and
## the same take never plays twice in a row.
const TAKES: Dictionary[String, int] = {
	"launch": 3, "hit_light": 4, "hit_heavy": 4, "smash": 2, "bumper": 2, "ko": 2,
	"wall_stone": 3, "wall_ice": 3, "wall_brass": 3, "coins": 2, "drop_tap": 3, "tt_land": 3,
}
const MUSIC_NAMES: Array[String] = ["music_menu", "music_battle", "music_battle_hot", "music_tumble"]


## Every file in assets/audio that the game plays, without ".ogg".
static func file_names() -> Array[String]:
	var out: Array[String] = SFX_NAMES + MUSIC_NAMES
	for n: String in TAKES:
		for i: int in int(TAKES[n]):
			out.append("%s_%d" % [n, i + 1])
	for id: String in CharacterAbility.ABILITIES:
		out.append("ab_" + id)
	return out


## Whether Sound.play() knows this name.
static func has(sfx_name: String) -> bool:
	return TAKES.has(sfx_name) or file_names().has(sfx_name)
