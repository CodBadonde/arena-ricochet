class_name Emotes
extends RefCounted
## The six match emotes every fighter has (D-040) and when bots use them.
## Art: assets/emotes/<character>.webp, a 3x2 sheet in this order.
## Pure rules with no nodes, so offline matches and the game server share them.

const LAUGH: int = 0
const ANGRY: int = 1
const CRY: int = 2
const SHOCK: int = 3
const THUMBS_UP: int = 4
const SALUTE: int = 5
const COUNT: int = 6
const COLUMNS: int = 3
const NAMES: Array[String] = ["LAUGH", "ANGRY", "CRY", "SHOCK", "THUMBS UP", "SALUTE"]

## Seconds one fighter must wait between emotes (stops spam).
const COOLDOWN: float = 2.5
## Seconds an emote stays over a fighter's head.
const SHOW_TIME: float = 2.4


static func is_valid(value: Variant) -> bool:
	return typeof(value) == TYPE_INT and int(value) >= 0 and int(value) < COUNT


## Which part of a sheet texture holds emote `index`.
static func region(sheet_size: Vector2, index: int) -> Rect2:
	var cell := Vector2(sheet_size.x / COLUMNS, sheet_size.y / 2.0)
	return Rect2(Vector2(index % COLUMNS, index / COLUMNS) * cell, cell)
