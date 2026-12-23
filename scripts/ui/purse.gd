class_name Purse
extends HBoxContainer
## Your Coins and Gems. When they go up, Coins fly in and the number counts to
## the new balance; what was last on screen is remembered between screens, so
## Coins from a match count up on the title screen. It waits while a reward is
## being shown (`covers`), so the player always sees the number move.

const FLY_TIME: float = 0.55
const FLY_GAP: float = 0.05

## Where the next flying Coins start (screen position); INF = no flight.
static var from: Vector2 = Vector2.INF
## Rewards on screen now. They add and remove themselves.
static var covers: int = 0
## Seconds before the first count, so the screen has arrived.
var start_delay: float = 0.7

static var _shown: Dictionary = {}  # "coins" / "gems" -> last amount on screen

var _kinds: Array[String] = ["coins"]
var _font_size: int
var _labels: Dictionary = {}
var _icons: Dictionary = {}
var _counting: Tween


func _init(font_size: int = 32, with_gems: bool = true) -> void:
	_font_size = font_size
	if with_gems:
		_kinds.append("gems")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("purse")
	for kind: String in _kinds:
		if not _shown.has(kind):
			_shown[kind] = _balance(kind)
		var row: HBoxContainer = UiKit.currency(int(_shown[kind]), kind == "gems", _font_size)
		_icons[kind] = row.get_child(0)
		_labels[kind] = row.get_child(1)
		add_child(row)
	PlayerProfile.changed.connect(sync)
	get_tree().create_timer(start_delay).timeout.connect(sync)


static func _balance(kind: String) -> int:
	return PlayerProfile.data.gems if kind == "gems" else PlayerProfile.data.coins


## A reward screen opened (+1) or closed (-1).
static func cover(change: int, tree: SceneTree) -> void:
	covers = maxi(0, covers + change)
	if covers == 0:
		tree.call_group_flags(SceneTree.GROUP_CALL_DEFERRED, "purse", "sync")


## Moves the numbers to the real balance.
func sync() -> void:
	if covers > 0 or is_queued_for_deletion() or not is_inside_tree():
		return
	if _counting != null:
		_counting.kill()
		_counting = null
	for kind: String in _kinds:
		var start: int = int(_shown[kind])
		var goal: int = _balance(kind)
		if start == goal:
			_show(kind, goal)
			continue
		if _counting == null:
			_counting = create_tween().set_parallel(true)
		var wait: float = 0.0
		var time: float = 0.3
		if goal > start:
			time = 0.6
			if from.is_finite() and not GameSettings.reduced_motion:
				_fly(kind, goal - start)
				wait = FLY_TIME
			else:
				Sound.play("coins", 0.6)
			_counting.tween_callback(_pop.bind(kind)).set_delay(wait)
		_counting.tween_method(func(v: float) -> void: _show(kind, roundi(v)), float(start), float(goal), time).set_delay(wait)
	from = Vector2.INF


func _show(kind: String, amount: int) -> void:
	_shown[kind] = amount
	(_labels[kind] as Label).text = UiKit.thousands(amount)


func _pop(kind: String) -> void:
	var l: Label = _labels[kind]
	l.pivot_offset = l.size / 2.0
	var tw: Tween = l.create_tween()
	tw.tween_property(l, "scale", Vector2(1.25, 1.25), 0.12)
	tw.parallel().tween_property(l, "modulate", Color(1.4, 1.25, 0.7), 0.12)
	tw.tween_interval(0.45)
	tw.tween_property(l, "scale", Vector2.ONE, 0.2)
	tw.parallel().tween_property(l, "modulate", Color.WHITE, 0.2)


func _fly(kind: String, gained: int) -> void:
	var icon: Control = _icons[kind]
	var goal: Vector2 = icon.get_global_rect().get_center()
	for i: int in clampi(gained / 25, 5, 12):
		var coin: TextureRect = GameArt.rect(UiKit.gem_texture() if kind == "gems" else UiKit.coin_texture(), Vector2(52, 52))
		coin.top_level = true
		coin.z_index = 100
		add_child(coin)
		coin.size = Vector2(52, 52)
		var start: Vector2 = from + Vector2(randf_range(-70, 70), randf_range(-50, 50)) - coin.size / 2.0
		var bend: Vector2 = start.lerp(goal, 0.4) + Vector2(randf_range(-160, 160), 120)
		coin.global_position = start
		var tw: Tween = coin.create_tween()
		tw.tween_interval(i * FLY_GAP)
		tw.tween_method(func(k: float) -> void:
			coin.global_position = start.bezier_interpolate(bend, bend, goal - coin.size / 2.0, k), 0.0, 1.0, FLY_TIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
		if i == 0:
			tw.tween_callback(func() -> void:
				Sound.play("coins", 0.8)
				Haptics.tick())
		tw.tween_callback(coin.queue_free)
