class_name TourSteps
extends RefCounted
## The guided tour of the menus after the tutorial (D-082, D-083), as plain data:
## Tour plays it. Change the words and the order here.
##
## A step has:
## - "chapter": index into CHAPTERS. Finished chapters are saved, so closing the
##   app carries on at the start of the one that was open.
## - "screen": where it plays: "home", "gifts", "heroes", "shop", "progress",
##   "season", "missions", or "" for wherever the player is.
## - "target": node name of the thing in the spotlight, or "" for none.
## - "do": how it ends. TAP: the player taps the target. NEXT: a button on the
##   bubble. CLAIM: the player taps the target and the gift has been handed over.
##   POPUP: like TAP, and what opens has been closed. PAGE: `page` is opened and
##   closed. TAP_OR_NEXT: either.
## - "title" and "text" (not for a PAGE), "next": words on the bubble's button.
## - "if": a condition Tour checks first ("drop", "gift", "again", "ask", "new", "played"); the step is left
##   out when it isn't met. A step whose target isn't there is left out too, so
##   the tour can never get stuck.

enum Do { TAP, NEXT, CLAIM, POPUP, PAGE, TAP_OR_NEXT }

const CHAPTERS: Array[String] = ["WELCOME", "DAILY GIFTS", "NEW HEROES", "SHOP", "SEASON", "MISSIONS", "READY"]

## The cards on UnlockGuide: one of each rarity, climbing to a Legendary.
const HERO_CARDS: Array[String] = ["champ", "volt", "disco", "draco"]

const STEPS: Array[Dictionary] = [
	{"chapter": 0, "screen": "home", "target": "", "do": Do.NEXT, "next": "SHOW ME!",
		"title": "WELCOME TO SLAM STONES!", "text": "Let me show you around. It only takes a minute, and you get a free gift!"},
	{"chapter": 0, "screen": "home", "target": "Drop", "do": Do.POPUP, "if": "drop",
		"title": "YOU WON A DROP!", "text": "Your first win of the day always earns one. Tap to see what's inside."},

	{"chapter": 1, "screen": "home", "target": "Gifts", "do": Do.TAP,
		"title": "FREE GIFTS EVERY DAY", "text": "There's a gift waiting for you each day you play. Tap to see them."},
	{"chapter": 1, "screen": "gifts", "target": "Claim", "do": Do.CLAIM, "if": "gift",
		"title": "DAY 1 IS YOURS", "text": "Tap to claim it. Come back daily: pick a free hero on day 7, and get a free skin on day 14!"},
	{"chapter": 1, "screen": "gifts", "target": "", "do": Do.NEXT, "if": "again",
		"title": "COME BACK TOMORROW", "text": "You've had today's gift. Miss a day? The next one waits for you."},
	{"chapter": 1, "screen": "gifts", "target": "", "do": Do.PAGE, "page": "ask", "if": "ask"},

	{"chapter": 2, "screen": "", "target": "Heroes", "do": Do.TAP,
		"title": "MEET THE HEROES", "text": "You start with 4. There are 32 more to unlock. Tap HEROES."},
	{"chapter": 2, "screen": "heroes", "target": "", "do": Do.PAGE, "page": "heroes"},
	{"chapter": 2, "screen": "heroes", "target": "Roster", "do": Do.NEXT,
		"title": "PICK YOUR HERO HERE", "text": "Tap any hero to see their ability. Locked ones show what they cost, or the level that unlocks them."},

	{"chapter": 3, "screen": "heroes", "target": "Shop", "do": Do.TAP,
		"title": "SPEND YOUR COINS", "text": "Every battle pays Coins, win or lose. Tap SHOP to see what they buy."},
	{"chapter": 3, "screen": "shop", "target": "HeroOfDay", "do": Do.NEXT,
		"title": "HERO OF THE DAY", "text": "A new hero is 10% off each day. You'll find skins, titles and borders here too."},

	{"chapter": 4, "screen": "shop", "target": "Progress", "do": Do.TAP,
		"title": "WATCH YOURSELF GROW", "text": "Everything you do earns XP. Tap PROGRESS to see where it takes you."},
	{"chapter": 4, "screen": "progress", "target": "Road", "do": Do.NEXT,
		"title": "THE LEVEL ROAD", "text": "Level up to collect Coins, and 12 free heroes along the way."},
	{"chapter": 4, "screen": "progress", "target": "Season", "do": Do.TAP,
		"title": "NOW THE SEASON", "text": "The same XP also moves you up the season. Tap SEASON."},
	{"chapter": 4, "screen": "season", "target": "PassTrack", "do": Do.NEXT,
		"title": "50 SEASON TIERS", "text": "Climb them to win Coins, Gems and Drops. At tier 25 you pick a free hero!"},
	{"chapter": 4, "screen": "season", "target": "RankTab", "do": Do.TAP,
		"title": "HOW GOOD ARE YOU?", "text": "Battles also earn Trophies. Tap RANK."},
	{"chapter": 4, "screen": "season", "target": "RankPage", "do": Do.NEXT,
		"title": "CLIMB THE RANKS", "text": "From Bronze up to Champion. You never lose Trophies, so every battle helps."},

	{"chapter": 5, "screen": "season", "target": "Missions", "do": Do.TAP,
		"title": "ONE MORE STOP", "text": "Want Coins and XP faster? Tap MISSIONS."},
	{"chapter": 5, "screen": "missions", "target": "Dailies", "do": Do.NEXT,
		"title": "3 CHALLENGES A DAY", "text": "They fill up while you battle and pay out by themselves. Don't like one? Swap it with RE-ROLL."},
	{"chapter": 5, "screen": "missions", "target": "TumbleCard", "do": Do.NEXT,
		"title": "TOKEN TUMBLE", "text": "A quick side game for more Coins. It pays once every day."},

	{"chapter": 6, "screen": "missions", "target": "Home", "do": Do.TAP,
		"title": "THAT'S EVERYTHING!", "text": "Tap HOME and let's get you into a battle."},
	{"chapter": 6, "screen": "home", "target": "Battle", "do": Do.TAP, "if": "new",
		"title": "YOUR FIRST BATTLE!", "text": "Three easy rivals are waiting. Win and you get a free Drop to open. Tap BATTLE!"},
	{"chapter": 6, "screen": "home", "target": "Battle", "do": Do.TAP_OR_NEXT, "next": "GOT IT", "if": "played",
		"title": "YOU'RE READY!", "text": "Tap BATTLE! to choose your arena, your rivals and your hero. Good luck!"},
]


## Index of the first step of `chapter`, or STEPS.size() when there is none.
static func first_of(chapter: int) -> int:
	for i: int in STEPS.size():
		if int(STEPS[i]["chapter"]) >= chapter:
			return i
	return STEPS.size()


static func taps_target(step: Dictionary) -> bool:
	return step["do"] in [Do.TAP, Do.CLAIM, Do.POPUP, Do.TAP_OR_NEXT]


static func has_button(step: Dictionary) -> bool:
	return step["do"] in [Do.NEXT, Do.TAP_OR_NEXT]
