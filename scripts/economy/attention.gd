class_name Attention
extends RefCounted
## What gets a red dot (D-064): things to collect now, and today's challenges
## and side game until they are done. Every dot on the way to something asks here, so the tab,
## the sub-tab and the item always agree. Long goals (weekly challenges,
## unfinished achievements, levels) have no dot: it would never go away.
## Something new to collect: add it to the screen it lives on.


## Today's challenges still to finish.
static func dailies(p: PlayerProgress) -> int:
	return p.daily.filter(func(c: Dictionary) -> bool: return not c["done"]).size()


## Today's go of the side game, while it still pays.
static func side_game(p: PlayerProgress) -> int:
	return 0 if p.tumble_paid else 1


static func drops(p: PlayerProgress) -> int:
	return p.drops_pending


## Free fighters to choose. None when there is no fighter left to pick.
static func picks(p: PlayerProgress) -> int:
	return p.fighter_picks if p.fighter_picks > 0 and not p.pick_options().is_empty() else 0


## Season pass rewards to claim, free fighters included.
static func season(p: PlayerProgress) -> int:
	return p.unclaimed_tiers().size() + picks(p)


## Achievement tiers to claim.
static func achievements(p: PlayerProgress) -> int:
	return p.claimable_tiers()


## Today's login gift.
static func gifts(p: PlayerProgress) -> int:
	return 1 if p.gift_ready() else 0


## Crown Rush: rewards to collect, or a weekend it hasn't been played yet.
static func event(p: PlayerProgress) -> int:
	if not p.tour_done:  # its card isn't there yet
		return 0
	var waiting: int = p.event_rewards_ready().size()
	return waiting if waiting > 0 else int(p.event_on() and p.crown_battles == 0)


## New titles or borders to look at on PROFILE; both when `type` is "".
static func looks(p: PlayerProgress, type: String = "") -> int:
	return p.new_looks.keys().filter(func(id: String) -> bool:
		return p.is_new_look(id) and type in ["", PlayerProgress.item_type(id)]).size()


## Everything behind one tab of the bottom bar (LobbyTabs.TABS).
static func tab(id: String, p: PlayerProgress) -> int:
	match id:
		"home":
			return gifts(p) + event(p)
		"missions":
			return dailies(p) + side_game(p) + drops(p)
		"progress":
			return season(p) + achievements(p)
	return 0
