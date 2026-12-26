class_name PlayerLook
extends RefCounted
## How a player looks to everyone else (D-062): {"avatar", "border", "title",
## "skin"}, all ids. "skin" is the one their hero wears (D-071), "" for none. Phones send theirs to the server, which passes on only ids the game
## knows, so nobody can put their own text or pictures on other screens.
## Our own server adds "tag", the player id to report or block them by (D-094).
## An empty look means "no player": bots have none.

const NO_BORDER: String = "border_none"


static func of(progress: PlayerProgress, hero: String = "") -> Dictionary:
	return {"avatar": progress.avatar_id(), "border": progress.border, "title": progress.title, "skin": progress.skin_of(hero)}


## The skin to draw `hero` in. A look can still hold the last hero's skin for a
## moment after its player picks another one.
static func skin_for(look: Dictionary, hero: String) -> String:
	var id: String = str(look.get("skin", ""))
	return id if SkinCatalog.fits(id, hero) else ""


## A look that is safe to show, whatever a phone sent.
static func clean(value: Variant) -> Dictionary:
	var sent: Dictionary = value if typeof(value) == TYPE_DICTIONARY else {}
	var avatar: String = _text(sent, "avatar")
	var border: String = _text(sent, "border")
	var title: String = _text(sent, "title")
	var skin: String = _text(sent, "skin")
	var out: Dictionary = {
		"avatar": avatar if CharacterRoster.ids().has(avatar) else EconomyCatalog.STARTERS[0],
		"border": border if is_known(border, "border") else NO_BORDER,
		"title": title if is_known(title, "title") else "",
		"skin": skin if not SkinCatalog.entry(skin).is_empty() else "",
	}
	if AccountProtocol.is_tag(sent.get("tag")):
		out["tag"] = sent["tag"]
	return out


## The player id in a look, "" where nobody can be reported (bots, Wi-Fi play).
static func tag_of(look: Dictionary) -> String:
	return str(look.get("tag", ""))


## Whether `id` is a border or title that exists in the game.
static func is_known(id: String, type: String) -> bool:
	if String(EconomyCatalog.item(id).get("type", "")) == type:
		return true
	var parts: PackedStringArray = id.split("_")
	if type == "border":
		return (_after(id, "m8_") in CharacterRoster.ids()) or (parts.size() == 3 and id.begins_with("border_season_") and _is_season(parts[2]))
	if _after(id, "m5_") in CharacterRoster.ids() or _after(id, "m10_") in CharacterRoster.ids():
		return true
	if parts.size() == 3 and id.begins_with("title_season_"):
		return _is_season(parts[2])
	if parts.size() == 4 and id.begins_with("title_rank_") and _is_season(parts[2]):
		return SeasonCatalog.RANKS.any(func(r: Dictionary) -> bool: return r["id"] == parts[3])
	return false


static func title_of(look: Dictionary) -> String:
	return PlayerProgress.title_text(String(look.get("title", "")))


static func _text(sent: Dictionary, key: String) -> String:
	var v: Variant = sent.get(key, "")
	return v if typeof(v) == TYPE_STRING else ""


static func _after(id: String, prefix: String) -> String:
	return id.trim_prefix(prefix) if id.begins_with(prefix) else ""


static func _is_season(text: String) -> bool:
	return text.length() <= 3 and text.is_valid_int() and int(text) >= 0 and str(int(text)) == text
