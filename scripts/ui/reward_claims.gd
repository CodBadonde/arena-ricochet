class_name RewardClaims
extends RefCounted
## Taking season and achievement rewards, the same way on every screen that has a
## CLAIM button. Each reward is paid and saved before anything is shown.


## Takes these season tiers. Returns what they gave.
static func season(tiers: Array, tree: SceneTree, from: Vector2) -> Array[Dictionary]:
	var got: Array[Dictionary] = []
	Purse.cover(1, tree)  # the balance moves after the reveal
	for t: int in tiers:
		var reward: Dictionary = PlayerProfile.claim_tier(t)
		if not reward.is_empty():
			reward["why"] = "SEASON TIER %d" % t
			got.append(reward)
	Purse.from = from
	Purse.cover(-1, tree)
	return got


## Takes the next tier of these achievements, or every waiting one.
static func achievements(ids: Array, every_tier: bool, tree: SceneTree, from: Vector2) -> Array[Dictionary]:
	var got: Array[Dictionary] = []
	Purse.cover(1, tree)
	for id: String in ids:
		var one: Array[Dictionary] = PlayerProfile.claim_achievement(id)
		got.append_array(one)
		while every_tier and not one.is_empty():
			one = PlayerProfile.claim_achievement(id)
			got.append_array(one)
	Purse.from = from
	Purse.cover(-1, tree)
	return got


## Takes these Crown Rush steps.
static func event(steps: Array, tree: SceneTree, from: Vector2) -> Array[Dictionary]:
	var got: Array[Dictionary] = []
	Purse.cover(1, tree)
	for step: int in steps:
		var reward: Dictionary = PlayerProfile.claim_event(step)
		if not reward.is_empty():
			reward["why"] = "%s  •  %d SECONDS" % [EventCatalog.TITLE, EventCatalog.STEPS[step]["seconds"]]
			got.append(reward)
	Purse.from = from
	Purse.cover(-1, tree)
	return got


## Shows what was taken. Coins or Gems from a single reward fly straight to the
## balance; everything else gets its page, and a free hero is picked last.
## `after` gets "open_drop" if the player asked for the Drop, "pick" to show the
## hero picker, "" when all is done.
static func show(host: Node, got: Array[Dictionary], after: Callable) -> void:
	var pick: bool = got.any(func(r: Dictionary) -> bool: return r["kind"] == "pick")
	var shown: Array[Dictionary] = got.filter(func(r: Dictionary) -> bool: return r["kind"] != "pick")
	var rest: String = "pick" if pick else ""
	if shown.is_empty() or (shown.size() == 1 and shown[0]["kind"] in ["coins", "gems"]):
		if not shown.is_empty():
			Haptics.pulse(50, 0.6)
		after.call(rest)
		return
	RewardReveal.open(host, shown).closed.connect(func(action: String) -> void:
		after.call(action if action != "" else rest))
