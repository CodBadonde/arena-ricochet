class_name GameArt
extends RefCounted
## Conor's painted art (D-035): full-body poses, portraits, ability icons and
## the UI kit (logo, currency, chests, frames). One place that knows the paths,
## caches the textures and falls back to the old token art if a file is missing.
##   assets/poses/<id>.png       full-body character art (character select, results)
##   assets/poses/win/<id>.webp  the winner's pose on the results podium (D-098)
##   assets/portraits/<id>.png   head-and-shoulders crop of the pose (tiles, cards)
##   assets/abilities/<id>.png   round ability icon (ability button, select, HUD)
##   assets/ui/<name>.png        logo, coin, gem, star, trophy, lock, drop_closed,
##                               drop_open, button, panel, frame_blue/purple/gold,
##                               button_dark/green, badge_pill, hud_card,
##                               healthbar_frame, ability_ring, window_frame
##   assets/ui/borders/          avatar borders (round 2, D-039)
##   assets/ui/cards/            rarity card frames
##   assets/ui/ranks/            rank badges (round 3, D-049)
##   assets/ui/achievements/     achievement badges, named by achievement id
##   assets/ui/matchmaking.jpg   behind the online screens
##   assets/ui/results/          podiums, medals, victory/defeat banners, MVP tag
##   assets/emotes/<id>.webp     six emote faces per character (D-040)
##   assets/token_faces/<id>.webp  token expressions, six per strip (D-041)
##   assets/skins/               the same three pictures for each skin (SkinCatalog)
##   assets/props/               floor objects (spawn pads, crates, blocks)
## tools/art/ has the scripts that cut these from Conor's uploads.

static var _cache: Dictionary = {}


## Loading in the background, asked for by warm().
static var _coming: Dictionary = {}
## Pictures of these are big and there are many: see trim().
const BIG: Array[String] = ["res://assets/poses/", "res://assets/emotes/", "res://assets/token_faces/", "res://assets/skins/", "res://assets/arenas/"]


## Starts loading pictures a battle will need, so none of them holds up a frame
## when it is first shown.
static func warm(paths: Array[String]) -> void:
	for path: String in paths:
		if not _cache.has(path) and not _coming.has(path) and ResourceLoader.exists(path):
			if ResourceLoader.load_threaded_request(path) == OK:
				_coming[path] = true


## On phones with little memory: lets go of the big pictures. Those on screen stay,
## because what shows them holds on to them; the rest load again when needed.
static func trim() -> void:
	for path: String in _coming.keys():  # asked for and never shown
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
			_coming.erase(path)
			ResourceLoader.load_threaded_get(path)
	for path: String in _cache.keys():
		for folder: String in BIG:
			if path.begins_with(folder):
				_cache.erase(path)
				break


## Small version of an arena's art for the picker.
static func arena_thumb(background_path: String) -> Texture2D:
	return _load(background_path.replace("/arenas/", "/arenas/thumbs/"))


static func _load(path: String) -> Texture2D:
	if _coming.has(path):
		_coming.erase(path)
		_cache[path] = ResourceLoader.load_threaded_get(path)
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _cache[path]


## A piece of a skin's art ("pose", "portrait", "tokens"), or null to show the
## hero as painted: no skin, another hero's skin, or art this build lacks.
static func _skin_art(id: String, skin: String, part: String) -> Texture2D:
	return _load(SkinCatalog.art_path(skin, part)) if SkinCatalog.fits(skin, id) else null


static func pose(id: String, skin: String = "") -> Texture2D:
	var tex: Texture2D = _skin_art(id, skin, "pose")
	if tex == null:
		tex = _load("res://assets/poses/%s.png" % id)
	return tex if tex != null else CharacterRoster.texture(id)


## The winner's pose for the results podium, see CharacterRoster.winner_stance().
## Null if there is none for what the hero wears: then show pose(), as the plain
## hero's picture would change their clothes.
static func win_pose(id: String, skin: String = "") -> Texture2D:
	if SkinCatalog.fits(skin, id) and SkinCatalog.has_art(skin):
		return _skin_art(id, skin, "win")
	return _load("res://assets/poses/win/%s.webp" % id)


static func portrait(id: String, skin: String = "") -> Texture2D:
	var tex: Texture2D = _skin_art(id, skin, "portrait")
	if tex == null:
		tex = _load("res://assets/portraits/%s.png" % id)
	return tex if tex != null else CharacterRoster.texture(id)


static func ability_icon(id: String) -> Texture2D:
	var tex: Texture2D = _load("res://assets/abilities/%s.png" % id)
	return tex if tex != null else CharacterRoster.texture(id)


## The character's emote sheet (3x2 faces, see Emotes). Null if missing.
static func emotes(id: String) -> Texture2D:
	return _load("res://assets/emotes/%s.webp" % id)


## The character's token expressions (a strip, see TokenFace). Null if missing.
static func token_faces(id: String, skin: String = "") -> Texture2D:
	var tex: Texture2D = _skin_art(id, skin, "tokens")
	return tex if tex != null else _load("res://assets/token_faces/%s.webp" % id)


## The token's round body with one expression, for buttons and cards. Null if missing.
static func token_icon(id: String, skin: String = "", face: int = TokenFace.NORMAL) -> Texture2D:
	var strip: Texture2D = token_faces(id, skin)
	if strip == null:
		return null
	var icon := AtlasTexture.new()
	icon.atlas = strip
	icon.region = TokenFace.region(strip.get_size(), face)
	return icon


## Art the menus show straight away, for LoadingScreen to load ahead of time.
static func preload_paths() -> Array[String]:
	var out: Array[String] = []
	for name: String in ["coin", "gem", "star", "trophy", "lock", "drop_closed", "drop_open", "button", "button_dark",
			"button_green", "panel", "badge_pill", "window_frame", "crown", "hud_card", "ability_ring", "coach"]:
		out.append("res://assets/ui/%s.png" % name)
	out.append_array(["res://assets/ui/logo.png", "res://assets/ui/lobby.jpg", "res://assets/ui/button_battle.png"])
	for rarity: String in ["common", "rare", "epic", "legendary"]:
		out.append("res://assets/ui/cards/card_%s.png" % rarity)
	for id: String in CharacterRoster.ids():
		out.append("res://assets/portraits/%s.png" % id)
	out.append("res://assets/poses/%s.png" % GameSettings.player_character)
	if PlayerProfile.skin_of(GameSettings.player_character) != "":
		out.append(SkinCatalog.art_path(PlayerProfile.skin_of(GameSettings.player_character), "pose"))
	if not Graphics.tight_memory():  # 15 MB each
		for layout: Dictionary in ArenaLayout.ARENAS:
			out.append(ArenaLayout.by_id(String(layout["id"])).background_path)
	return out.filter(func(p: String) -> bool: return ResourceLoader.exists(p))


## Keeps a texture loaded elsewhere (LoadingScreen) in the cache.
static func keep(path: String, tex: Resource) -> void:
	if tex is Texture2D:
		_cache[path] = tex


## UI art by name ("coin", "gem", "logo", ...). Null if missing.
static func ui(name: String) -> Texture2D:
	var tex: Texture2D = _load("res://assets/ui/%s.png" % name)
	if tex == null:
		tex = _load("res://assets/ui/%s.jpg" % name)
	return tex


## Title screen icons: painted (home, heroes, missions, shop, progress, flag) or
## drawn as SVG (battle, check, gear).
static func icon(name: String) -> Texture2D:
	var tex: Texture2D = _load("res://assets/ui/icons/%s.png" % name)
	return tex if tex != null else _load("res://assets/ui/icons/%s.svg" % name)


## Conor's painted avatar border (round 2 art, D-039) for a border cosmetic id.
## "border_none" is the Classic border; "border_wall" is painted as Ricochet;
## per-character mastery borders ("m8_<id>") and seasons without their own painted
## border (assets/ui/borders/border_season_<n>.png) share one white frame that
## border_tint() colours.
const BORDER_ART: Dictionary = {
	"border_none": "classic", "border_steel": "steel", "border_ice": "ice",
	"border_lava": "lava", "border_neon": "neon", "border_gold": "gold",
	"border_crimson": "crimson", "border_wall": "ricochet",
	"border_last_one": "last_one", "border_collector": "collector",
}


## The painted border of a season, or null if that season has none yet.
static func season_border(border_id: String) -> Texture2D:
	return _load("res://assets/ui/borders/%s.png" % border_id) if border_id.begins_with("border_season_") else null


static func frame_for_border(border_id: String) -> Texture2D:
	var season_art: Texture2D = season_border(border_id)
	if season_art != null:
		return season_art
	var tinted: bool = border_id.begins_with("m8_") or SeasonCatalog.is_season_item(border_id)
	var key: String = "mastery" if tinted else String(BORDER_ART.get(border_id, "classic"))
	var tex: Texture2D = _load("res://assets/ui/borders/border_%s.png" % key)
	return tex if tex != null else ui("frame_gold")


## Modulate for the border art: white, except mastery borders take the
## character's accent colour and seasons without painted art their season colour.
static func border_tint(border_id: String) -> Color:
	if border_id.begins_with("m8_"):
		return CharacterRoster.accent(border_id.trim_prefix("m8_")).lightened(0.15)
	if SeasonCatalog.is_season_item(border_id) and season_border(border_id) == null:
		return SeasonCatalog.border_color(border_id).lightened(0.15)
	return Color.WHITE


## A square avatar: the character's portrait inside the equipped border art.
## The painted borders leave about 18% on each side for the frame.
static func avatar(character_id: String, border_id: String, size: float) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(size, size)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var inset: float = size * 0.17
	var art: TextureRect = rect(portrait(character_id))
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.clip_contents = true
	art.anchor_right = 1.0
	art.anchor_bottom = 1.0
	art.offset_left = inset
	art.offset_top = inset
	art.offset_right = -inset
	art.offset_bottom = -inset
	holder.add_child(art)
	var fr: TextureRect = rect(frame_for_border(border_id))
	fr.stretch_mode = TextureRect.STRETCH_SCALE
	fr.modulate = border_tint(border_id)
	fr.anchor_right = 1.0
	fr.anchor_bottom = 1.0
	holder.add_child(fr)
	return holder


## The same avatar for screens that paint themselves.
static func draw_avatar(on: CanvasItem, look: Dictionary, box: Rect2) -> void:
	var border_id: String = String(look.get("border", PlayerLook.NO_BORDER))
	var tex: Texture2D = portrait(String(look.get("avatar", EconomyCatalog.STARTERS[0])))
	var full: Vector2 = tex.get_size()
	var side: float = minf(full.x, full.y)
	on.draw_texture_rect_region(tex, box.grow(-box.size.x * 0.17), Rect2((full - Vector2(side, side)) / 2.0, Vector2(side, side)))
	on.draw_texture_rect(frame_for_border(border_id), box, false, border_tint(border_id))


## The painted card frame for one of EconomyCatalog.RARITIES.
static func card_frame(rarity: String) -> Texture2D:
	return _load("res://assets/ui/cards/card_%s.png" % rarity.to_lower())


## Painted badge for a rank id ("bronze" ... "champion"); null if missing.
static func rank_badge(rank_id: String) -> Texture2D:
	return _load("res://assets/ui/ranks/rank_%s.png" % rank_id)


## Painted badge for an achievement id; falls back to the trophy.
static func achievement_badge(id: String) -> Texture2D:
	var tex: Texture2D = _load("res://assets/ui/achievements/%s.png" % id)
	return tex if tex != null else ui("trophy")


## Results art: "podium_1".."podium_3", "medal_1".."medal_3",
## "banner_victory", "banner_defeat", "tag_mvp".
static func results_art(name: String) -> Texture2D:
	return _load("res://assets/ui/results/%s.png" % name)


## Floor object art (assets/props): spawn pads, crates, blocks and so on.
static func prop(name: String) -> Texture2D:
	return _load("res://assets/props/%s.png" % name)


## A 9-slice of a painted UI piece (button_dark, button_green, badge_pill,
## hud_card, healthbar_frame, window_frame, ...). `margins` = left, top,
## right, bottom in texture pixels; `scale` shrinks the drawn edges for
## small widgets.
static func slice(name: String, margins: Vector4, scale: float = 1.0) -> StyleBoxTexture:
	var tex: Texture2D = ui(name)
	if tex == null:
		return null
	if not is_equal_approx(scale, 1.0):
		tex = _scaled(name, tex, scale)
		margins *= scale
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = margins.x
	sb.texture_margin_top = margins.y
	sb.texture_margin_right = margins.z
	sb.texture_margin_bottom = margins.w
	return sb


## A smaller copy of a UI texture (cached) so 9-slice edges can shrink.
static func _scaled(name: String, tex: Texture2D, scale: float) -> Texture2D:
	var key: String = "scaled:%s:%.2f" % [name, scale]
	if not _cache.has(key):
		var img: Image = tex.get_image()
		if img == null:
			return tex
		img = img.duplicate()
		if img.is_compressed():
			img.decompress()
		if img.has_mipmaps():
			img.clear_mipmaps()
		img.resize(maxi(1, roundi(img.get_width() * scale)), maxi(1, roundi(img.get_height() * scale)), Image.INTERPOLATE_LANCZOS)
		_cache[key] = ImageTexture.create_from_image(img)
	return _cache[key]


## The painted dark button (theme default) or green button as styleboxes.
## Content margins match the old flat buttons so layouts keep their size.
static func art_button_box(name: String, pressed: bool = false, scale: float = 0.6) -> StyleBox:
	var sb: StyleBoxTexture = slice(name, Vector4(44, 38, 44, 48), scale)
	if sb == null:
		return null
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = 18 if pressed else 12
	sb.content_margin_bottom = 10 if pressed else 18
	if pressed:
		sb.modulate_color = Color(0.85, 0.85, 0.85)
	return sb


## A TextureRect that keeps aspect and ignores input; the usual way to show art.
static func rect(tex: Texture2D, min_size: Vector2 = Vector2.ZERO) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.custom_minimum_size = min_size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## The painted orange button as a stylebox (stretches in the middle).
static func button_box(pressed: bool = false) -> StyleBox:
	var tex: Texture2D = ui("button")
	if tex == null:
		return null
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 44.0
	sb.texture_margin_right = 44.0
	sb.texture_margin_top = 38.0
	sb.texture_margin_bottom = 48.0
	sb.content_margin_left = 30
	sb.content_margin_right = 30
	sb.content_margin_top = 14 if not pressed else 22
	sb.content_margin_bottom = 26 if not pressed else 18
	if pressed:
		sb.modulate_color = Color(0.85, 0.85, 0.85)
	return sb


## The painted dark panel as a stylebox (metal rim, stretches in the middle).
static func panel_box(tint: Color = Color.WHITE) -> StyleBox:
	var tex: Texture2D = ui("panel")
	if tex == null:
		return UiKit.panel_box()
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.set_texture_margin_all(26.0)
	sb.content_margin_left = 40
	sb.content_margin_right = 40
	sb.content_margin_top = 34
	sb.content_margin_bottom = 34
	sb.modulate_color = tint
	return sb


## The painted orange button art for the call to action.
static func style_button(b: Button) -> void:
	var normal: StyleBox = button_box()
	if normal == null:
		return
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", button_box(true))
	b.add_theme_stylebox_override("hover_pressed", button_box(true))
	var off: StyleBox = button_box()
	(off as StyleBoxTexture).modulate_color = Color(0.45, 0.45, 0.5, 0.9)
	b.add_theme_stylebox_override("disabled", off)
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(key, Color("2a1300"))
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.8))
	b.add_theme_color_override("font_outline_color", Color(1, 0.9, 0.6, 0.6))
	b.add_theme_constant_override("outline_size", 4)
