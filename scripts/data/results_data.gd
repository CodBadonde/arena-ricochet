class_name ResultsData
extends RefCounted
## The rules behind the numbers on the results screen (D-087). The simulation
## counts damage in fractions; every number a player reads goes through here, so
## the same one never shows as 187 in one place and 186 in another.


## A match number as shown: always to the nearest whole one, never cut off.
static func whole(value: float) -> String:
	return str(roundi(value))


## A share of the floor (0 to 1) as shown.
static func floor_share(share: float) -> String:
	return "%.1f%%" % (share * 100.0)


## Time with the crown as shown.
static func seconds(value: float) -> String:
	return "%d s" % floori(value + 0.001)


# --- Progress as one number --------------------------------------------------------
# "Level 4, a quarter of the way to 5" is 4.25, so a bar can run through any
# number of levels in one go.

static func level_at(level: int, xp: int) -> float:
	if level >= EconomyCatalog.MAX_LEVEL:
		return EconomyCatalog.MAX_LEVEL
	return level + float(xp) / float(EconomyCatalog.xp_for_level(level))


static func mastery_at(points: int) -> float:
	var level: int = EconomyCatalog.mastery_level(points)
	if level >= EconomyCatalog.MASTERY_LEVELS.size():
		return level
	var from: int = EconomyCatalog.MASTERY_LEVELS[level - 1] if level > 0 else 0
	return level + float(points - from) / float(EconomyCatalog.MASTERY_LEVELS[level] - from)


static func tier_at(pass_xp: int) -> float:
	var tier: int = SeasonCatalog.tier_of(pass_xp)
	if tier >= SeasonCatalog.PASS_TIERS:
		return tier
	return tier + float(pass_xp - SeasonCatalog.total_xp(tier)) / float(SeasonCatalog.tier_xp(tier + 1))


## How full the bar is at `at`. The last level's bar stays full.
static func fill(at: float, last: int) -> float:
	return 1.0 if at >= last else at - floorf(at)


static func rank_fill(trophies: int) -> float:
	var step: Array[int] = SeasonCatalog.step_range(trophies)
	return 1.0 if step[1] <= step[0] else float(trophies - step[0]) / float(step[1] - step[0])


# --- Level-up and mastery moments ----------------------------------------------------

## What the new levels paid, from the report's lines: "+150 COINS", "FROST UNLOCKED".
static func paid_for(lines: Array, starts_with: String) -> String:
	var coins: int = 0
	var rest: Array[String] = []
	for line: String in lines:
		if not line.begins_with(starts_with):
			continue
		if ": " in line:
			rest.append(line.get_slice(": ", 1))
			continue
		var parts: PackedStringArray = line.split("  +")
		for i: int in range(1, parts.size()):
			if parts[i].is_valid_int():
				coins += int(parts[i])
			else:
				rest.append("NEW " + parts[i])
	if coins > 0:
		rest.push_front("+%s COINS" % EconomyCatalog.thousands(coins))
	return "  •  ".join(rest)
