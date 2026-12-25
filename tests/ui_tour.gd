extends Node
## Debug-only: screenshots chosen screens quickly, one group at a time, so
## several can run side by side. Run (needs a display, e.g. xvfb-run):
##   godot --path . --resolution 2340x1080 -- --ui-tour --screens=menu,shop --shots=/tmp/shots
## Screens: menu drop shop progress season leave settings match capture emotes results online
##   traps (every arena with its traps, plus the arena picker), podiums (all 36 on the results podium),
##   winners (every hero and skin in their winner pose; `--part=0` to `5` for eight at a time; D-098),
##   rules (countdown beacon, steady ring, idle warning; D-046, D-047),
##   victory (the results screen's counting, level-up, claims with real taps, and that every number agrees; D-087),
##   victoryquiet (a loss with nothing to claim, a skipped show, the last levels, reduced motion),
##   arenas (every arena right after GO with 8 fighters), starts (one arena with 2 to 8 fighters),
##   home (title screen with wide and thin fighters, and rewards waiting), taps (every title screen button),
##   dots (the red dots, followed from tab to item with real taps, until all are gone; D-064),
##   herochange (CHANGE HERO on that page and back: the live window must return),
##   setup (BATTLE! for solo, private and online), profile (avatar, border and title),
##   heroes (the roster, and that every card fits above the tabs),
##   tabs (walks the bottom tab bar and shoots each screen), fighters (all 36 on the title screen),
##   idle (the title screen's movement, then a tap on the crate),
##   rewards (every reward screen: after a match, on the title screen, season, shop, crate, back button),
##   account (the account screen; needs `--account --account-server=127.0.0.1:7778` and a server running;
##       add `--fake-google=nobody` for the Google Play part, with the server set up as in tools/net/google_test.sh),
##   reminders (the notification question and its settings; D-065),
##   insights (the question about crash reports and its switch, needs `--account-server=127.0.0.1:7778`; D-096),
##   tumble (the daily side game, played with real touches: intro, aiming, smashes, results),
##   epic (a smash, a knockout and the last knockout, shot moment by moment; D-068),
##   reroll (swapping a daily challenge: the warning, BACK, RE-ROLL; D-076),
##   gifts (the 14 login gifts: claimed with real taps from the title screen, then day by day; D-081),
##   touches (crate SKIP and OPEN ALL, the finished week, then all of it with reduced motion; D-072),
##   epicloss, epictime (losing the last one; a match that ends on the clock),
##   goals (achievements claimed, borders, titles and mastery opened and followed to what earns them; D-085),
##   rarity (the roster by rarity, owned and locked),
##   scroll (swipes and taps all over every list in the menus; needs no display:
##   `--headless --fixed-fps 60`. Prints SCRIPT ERROR for any that doesn't work; D-075),
##   storebuild (what the Google Play build leaves out; run it with and without `--store`; D-090),
##   store (the Google Play pictures, at --resolution 1920x1080 --fixed-fps 30; `--pics=smash,aim` for some of them),
##   clips (scenes for short upright videos, see clip_tour.gd),
##   light (no hard edges in the light behind heroes),
##   lobby (looking for players, a room, picks and last look for 2, 4 and 8 players, then a real one with taps; D-086),
##   safety (names, player rules, reporting and blocking, the desk for reports; D-094),
##   event (Crown Rush: the card, its page, claims with real taps, a match, its results; D-097),
##   faces (token expressions, once there is art for them)

var _dir: String = "user://shots"
var _main: Node
var _screens: PackedStringArray = ["menu"]


func _ready() -> void:
	_main = get_parent()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_dir = arg.trim_prefix("--shots=")
		elif arg.begins_with("--screens="):
			_screens = arg.trim_prefix("--screens=").split(",")
	DirAccess.make_dir_recursive_absolute(_dir)
	GameSettings.arena_id = "stone_ruins"
	_run.call_deferred()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [_dir, name], 0.9)
	print("shot ", name)


func _touch(pos: Vector2, pressed: bool, index: int = 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = pressed
	Input.parse_input_event(e)


func _drag(pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.position = pos
	Input.parse_input_event(e)


func _run() -> void:
	await _wait(1.0)
	for s: String in _screens:
		await call("_do_" + s)
	get_tree().quit()


func _do_menu() -> void:
	PlayerProfile.debug_add_coins(4335)
	_main.show_menu()
	await _wait(2.5)
	await _shot("menu")
	PlayerProfile.data.drops_pending = 2
	_main.show_menu()
	await _wait(2.0)
	await _shot("menu_drop")


## The title screen with awkwardly shaped fighters, then with everything done
## and rewards waiting.
func _do_home() -> void:
	var before: String = GameSettings.player_character
	for id: String in ["toxic", "draco", "biker", "wizard", "shark"]:
		GameSettings.player_character = id
		_main.show_menu()
		await _wait(2.0)
		await _shot("home_" + id)
	var p: PlayerProgress = PlayerProfile.data
	for c: Dictionary in p.daily:
		c["done"] = true
	p.pass_xp = SeasonCatalog.total_xp(4)
	p.drops_pending = 0
	p.wins_today = 99
	GameSettings.player_character = "toxic"
	GameSettings.play_mode = "online"
	_main.show_menu()
	await _wait(2.0)
	await _shot("home_rewards")
	GameSettings.play_mode = ""
	GameSettings.player_character = before


func _claims(screen: GiftScreen) -> void:
	await _tap(screen, "Claim")
	await _wait(0.9)


## Day 7: LATER keeps the gift, then a real tap on a hero and UNLOCK.
func _pick_gift_hero(screen: GiftScreen) -> void:
	await _shot("gifts_pick")
	_main._handle_back()
	await _wait(0.4)
	if PlayerProfile.data.gifts_claimed != LoginGifts.HERO_DAY - 1:
		push_error("LATER used up the hero gift")
	await _claims(screen)
	await _tap(screen, "Pick_toxic")
	await _wait(0.3)
	await _shot("gifts_picked")
	await _tap(screen, "Unlock")
	await _wait(0.9)
	print("day 7 gave toxic: ", PlayerProfile.data.is_owned("toxic"))


## Your own token must be easy to pick out among eight, on every floor and in both
## modes, also for heroes whose own colour is close to the marker's.
func _do_own() -> void:
	var arena_before: String = GameSettings.arena_id
	var mode_before: int = GameSettings.paint_mode
	var heroes: Array[String] = ["rammer", "tide", "frost", "volt", "shark", "candy", "dash", "knight"]
	var arenas: Array[ArenaLayout] = ArenaLayout.all()
	for i: int in arenas.size():
		GameSettings.arena_id = arenas[i].id
		GameSettings.paint_mode = GameSettings.PAINT_CAPTURE if i % 3 == 2 else GameSettings.PAINT_OFF
		var game: Match = await _start(7, heroes[i % heroes.size()])
		var marks: Array[Node] = game.find_children("*", "OwnMark", true, false)
		_expect(marks.size() == 1 and (marks[0] as OwnMark).view.body == game.player, "%s: one marker, on the player" % arenas[i].id)
		await _wait(2.0)
		await _shot("own_" + arenas[i].id)
	GameSettings.arena_id = arena_before
	GameSettings.paint_mode = mode_before


## The weekend event from the title screen to the results and back, whatever day it is.
func _do_event() -> void:
	var p: PlayerProgress = PlayerProfile.data
	p.tour = TourSteps.CHAPTERS.size()
	p.event_test = true
	_main.show_menu()
	await _wait(2.5)
	await _shot("event_home")
	p.pass_xp = SeasonCatalog.total_xp(2)  # the tallest this column gets
	_main.current_screen()._refresh()
	await _wait(0.3)
	await _shot("event_home_full")
	var column: VBoxContainer = _main.current_screen()._right
	var last: Control = column.get_child(-1) as Control
	_expect(last.get_global_rect().end.y < _main.current_screen()._nav.get_global_rect().position.y, "every card fits above the tabs")
	_expect(Attention.tab("home", p) > 0, "a weekend not played yet has a red dot")
	await _tap(_main.current_screen(), "Event")
	await _wait(5.0)
	_expect(_main.current_screen() is EventScreen, "the card opens the event")
	await _shot("event_page")
	PlayerProfile.debug_add_crown_time(160)
	(_main.current_screen() as EventScreen)._rebuild()
	await _wait(0.5)
	await _shot("event_claims")
	var coins: int = p.coins
	await _tap(_main.current_screen(), "Claim0")
	await _wait(1.2)
	_expect(p.coins == coins + 100, "the first reward pays 100 Coins")
	await _tap(_main.current_screen(), "Claim1")
	await _wait(1.5)
	await _shot("event_drop")
	_main._handle_back()
	await _wait(0.8)
	await _shot("event_claimed")
	await _tap(_main.current_screen(), "Play")
	await _wait(2.6)
	var game: Match = _main.current_screen() as Match
	_expect(game != null and game.event, "PLAY starts a Crown Rush match")
	await _shot("event_count")
	await _wait(2.6)
	await _shot("event_go")
	var got: Array[bool] = [false]
	for i: int in 400:
		if game.world.crown.holder >= 0 and not got[0]:
			got[0] = true
			await _wait(0.15)
			await _shot("event_taken")
			await _wait(1.0)
			await _shot("event_held")
		if got[0] or game.world.finished:
			break
		await _wait(0.1)
	# The player takes it and is about to win
	game.bots_active = false
	var me: SimBody = game.player
	game.world.crown._give(me, game.world.crown.holder_body())
	await _wait(0.12)
	await _shot("event_mine")
	await _wait(0.6)
	await _shot("event_mine_glow")
	me.crown_time = 15.5
	await _wait(0.5)
	await _shot("event_warning")
	me.crown_time = 19.8
	await _wait(0.7)
	await _shot("event_crowned")
	await _wait(1.3)
	await _shot("event_winner")
	await _wait(8.0)
	for i: int in 6:  # past the level-up pages
		if not get_tree().get_nodes_in_group("popup").is_empty():
			_main._handle_back()
		await _wait(0.8)
	await _shot("event_results")
	_expect(p.crown_battles == 1 and p.crown_seconds == 180, "the match's 20 seconds count (%d)" % p.crown_seconds)
	await _tap(_main.current_screen(), "Rematch")
	await _wait(2.0)
	_expect(_main.current_screen() is Match and (_main.current_screen() as Match).event, "REMATCH stays in the event")
	_main._on_match_exit("event")
	await _wait(1.5)
	_expect(_main.current_screen() is EventScreen, "EVENT leads back to its page")
	PlayerProfile.debug_toggle_event()
	p.gifts_claimed = LoginGifts.DAYS
	await _wait(1.5)
	await _shot("event_closed")
	_main.show_menu()
	await _wait(2.0)
	await _shot("event_home_closed")


## Day 1 with real taps from the title screen, then every other day.
func _do_gifts() -> void:
	var p: PlayerProgress = PlayerProfile.data
	p.gifts_claimed = 0
	p.gift_day = ""
	_main.show_menu()
	await _wait(2.0)
	await _dots("gifts_home")
	await _tap(_main.current_screen(), "Gifts")
	await _wait(1.8)
	var screen: GiftScreen = _main.current_screen()
	var done: Array[int] = [0]
	screen.claimed.connect(func() -> void: done[0] += 1)
	await _shot("gifts_day1")
	for day: int in range(1, LoginGifts.DAYS + 1):
		p.gift_day = ""
		screen._rebuild()
		await _wait(0.4)
		if day in [3, 7, 11, 12, 14]:
			await _shot("gifts_ready_%d" % day)
		await _claims(screen)
		if day == LoginGifts.HERO_DAY:
			await _pick_gift_hero(screen)
		if day in [1, 2, 7, 14]:
			await _shot("gifts_reveal_%d" % day)
		(get_tree().get_nodes_in_group("popup")[-1] as RewardReveal).handle_back()
		await _wait(0.9)
		if day in [1, 6, 7, 14]:
			await _shot("gifts_after_%d" % day)
		if p.gifts_claimed != day or done[0] != day:
			push_error("gift %d: claimed %d, told %d" % [day, p.gifts_claimed, done[0]])
	print("gifts paid: %d Coins, %d Gems, %d Drops, wearing %s" % [p.coins, p.gems, p.drops_pending, p.skins])
	_main._handle_back()
	await _wait(2.0)
	await _shot("gifts_home_done")
	p.gifts_claimed = 4
	_main.show_menu()
	await _wait(2.0)
	await _dots("gifts_home_waiting")
	# On a new day it opens by itself, once
	p.gift_day = ""
	p.counters["matches"] = 1
	MainMenu.offer_gifts = true
	_main.show_menu()
	await _wait(3.2)
	print("a new day opens ", (_main.current_screen().get_script() as Script).get_global_name())
	_main._handle_back()
	await _wait(3.2)
	print("back, unclaimed: stays on ", (_main.current_screen().get_script() as Script).get_global_name())
	MainMenu.offer_gifts = false


func _do_reminders() -> void:
	Reminders.demo = true
	GameSettings.reminder_asks = 0
	PlayerProfile.data.counters["matches"] = 1  # it comes after the first battle
	_main._show_loading(_main._make_menu)
	var ask: ReminderAsk = null
	while ask == null:
		await _wait(0.2)
		for n: Node in get_tree().get_nodes_in_group("popup"):
			if n is ReminderAsk:
				ask = n
	await _wait(1.0)
	await _shot("reminders_ask")
	await _tap(_main.current_screen(), "NotNow")
	await _wait(2.0)
	print("after NOT NOW: menu %s, asks again today %s" % [_main.current_screen() is MainMenu, Reminders.should_ask()])
	_main.open_settings()
	await _wait(1.0)
	var row: Control = _main._settings_layer.find_children("*", "ScrollContainer", true, false)[0]
	(row as ScrollContainer).scroll_vertical = 1000
	await _wait(0.3)
	await _shot("reminders_settings")
	_main.close_settings()
	Reminders.demo = false


func _do_insights() -> void:
	Insights.start()
	_main._show_loading(_main._make_menu)
	var ask: InsightsAsk = null
	while ask == null:
		await _wait(0.2)
		for n: Node in get_tree().get_nodes_in_group("popup"):
			if n is InsightsAsk:
				ask = n
	await _wait(1.0)
	await _shot("insights_ask")
	await _tap(_main.current_screen(), "Yes")
	await _wait(2.0)
	print("after YES: menu %s, on %s, asks again %s" % [_main.current_screen() is MainMenu, Insights.is_on(), Insights.should_ask()])
	_main.open_settings()
	await _wait(1.0)
	var row: ScrollContainer = _main._settings_layer.find_children("*", "ScrollContainer", true, false)[0]
	row.ensure_control_visible(_main._settings_layer.get_child(0)._rows["insights"]["check"])
	await _wait(0.3)
	await _shot("insights_settings")
	_main.close_settings()
	# The first go of the tutorial is counted step by step, and leaving a battle too
	GameSettings.tutorial_done = false
	_main.start_tutorial()
	await _wait(5.0)
	var coach: TutorialCoach = (_main.current_screen() as Match)._coach
	coach._feed("launch")
	await _wait(2.0)
	_main.current_screen().exit_requested.emit("menu")
	await _wait(2.0)
	_main.start_match()
	await _wait(5.0)
	_main.current_screen().exit_requested.emit("menu")
	await _wait(1.0)
	var counts: Dictionary = Insights._d["counts"].merged(Insights._d.get("sending", {}).get("counts", {}))
	print("counted: ", counts.values())


## Presses every button on the title screen with a real tap and prints where it
## leads. The first two only change the title screen itself.
func _do_taps() -> void:
	GameSettings.play_mode = ""
	PlayerProfile.data.drops_pending = 1
	PlayerProfile.data.pass_claimed = {}
	PlayerProfile.data.pass_xp = 0
	for steps: String in ["Count", "Home", "Drop", "Fighter", "Heroes", "Missions", "ViewAll", "Shop", "Progress", "Rank", "Season", "Gifts", "Profile", "ModeNote", "Gear",
			"Solo>Battle", "Private>Battle", "Online>Battle"]:
		_main.show_menu()
		await _wait(1.8)
		var menu: MainMenu = _main.current_screen()
		for step: String in steps.split(">"):
			await _tap(menu, step)
		await _wait(1.6)
		var now: Node = _main.current_screen()
		var text: String = (now.get_script() as Script).get_global_name()
		if now is ProgressScreen:
			text += " tab %d" % (now as ProgressScreen)._tab
		elif now is MainMenu:
			text += " settings %s, popup %s, list open %s" % [_main._settings_layer != null,
				not menu._root.find_children("*", "DropPopup", false, false).is_empty(), menu._show_missions]
		print("tap ", steps, " -> ", text)
		if now is MatchSetup:
			text = ((now as MatchSetup)._title as Label).text
			print("    ", text)


## Every screen where a hero stands beside or inside other panels: the light must
## fade out, never end in a straight line.
func _do_light() -> void:
	for id: String in ["rammer", "draco"]:
		PlayerProfile.data.owned[id] = true
		GameSettings.player_character = id
		_main.show_setup()
		await _wait(2.2)
		await _shot("light_setup_" + id)
		_main.show_online()
		await _wait(1.8)
		await _shot("light_online_" + id)
	PlayerProfile.data.hero_of_day = "toxic"
	_main.show_shop()
	await _wait(1.8)
	await _shot("light_shop")
	GameSettings.player_character = "rammer"


## The match setup for each kind of battle: real taps on the mode, an arena and
## the hero, then the start button, and what match that gives.
func _do_setup() -> void:
	for kind: String in ["solo", "private", "online"]:
		GameSettings.play_mode = kind
		GameSettings.paint_mode = GameSettings.PAINT_OFF
		GameSettings.arena_id = "random"
		GameSettings.player_character = "rammer"
		_main.show_setup()
		await _wait(2.0)
		var setup: MatchSetup = _main.current_screen()
		await _tap(setup, "Mode1")
		await _tap(setup, "Arena_ice_temple")
		if kind == "online":
			await _tap(setup, "Seats8")
		await _wait(1.0)
		await _shot("setup_" + kind)
		await _tap(setup, "ChangeHero")
		await _wait(1.0)
		setup.fighter._select("dash", false)
		if kind == "solo":
			await _shot("setup_hero")
		setup.fighter._on_start()
		await _wait(1.0)
		await _tap(setup, "Start")
		await _wait(2.5)
		var now: Node = _main.current_screen()
		if now is OnlineScreen:
			await _shot("setup_%s_lobby" % kind)
			print("setup ", kind, " -> ", Online.lobby)
			if kind == "private":
				Online.leave()
				continue
			await _wait(NetProtocol.QUICK_WAIT_BIG + NetProtocol.PICK_TIME + NetProtocol.READY_TIME + 3.0)
			now = _main.current_screen()
		if not now is Match:
			print("setup ", kind, " STUCK on ", (now.get_script() as Script).get_global_name())
			continue
		var game: Match = now as Match
		print("setup ", kind, " -> match in ", game.layout.id, ", paint ", game.world.paint != null, ", as ", game.player.character_id, ", fighters ", game.world.bodies.size())
	GameSettings.play_mode = ""
	GameSettings.paint_mode = GameSettings.PAINT_OFF


## The profile: real taps on an avatar, a border, a title and a locked one.
func _do_profile() -> void:
	var p: PlayerProgress = PlayerProfile.data
	for id: String in ["border_gold", "border_lava", "title_unstoppable", "border_season_1"]:
		p.items[id] = true
	p.counters.merge({"kos": 342, "bank_kos": 61, "wins": 88, "damage": 41250, "bank_hits": 212, "multi_ko": 4}, true)
	p.items.erase("title_bank_shot")
	_main.show_menu()
	await _wait(1.8)
	await _tap(_main.current_screen(), "Profile")
	await _wait(1.8)
	var screen: ProfileScreen = _main.current_screen()
	await _tap(screen, "Pick_robo")
	await _wait(0.4)
	await _shot("profile_avatar")
	screen.show_tab(1)
	await _wait(0.4)
	await _tap(screen, "Pick_border_gold")
	await _wait(0.4)
	await _shot("profile_border")
	screen.show_tab(2)
	await _wait(0.4)
	await _tap(screen, "Pick_title_unstoppable")
	await _shot("profile_title")
	screen._scroll.ensure_control_visible(screen.find_child("Pick_title_bank_shot", true, false))
	await _wait(0.3)
	await _tap(screen, "Pick_title_bank_shot")
	await _wait(0.6)
	await _shot("profile_title_how")
	_main._handle_back()
	await _wait(0.2)
	PlayerProfile.rename("CONOR")
	print("profile: ", [p.avatar, p.border, p.title, p.player_name], " while playing ", GameSettings.player_character)
	await _tap(screen, "Account")
	await _wait(0.6)
	await _shot("profile_account")
	_main._handle_back()
	await _wait(0.2)
	print("back -> ", (_main.current_screen().get_script() as Script).get_global_name(), ", popups ", get_tree().get_nodes_in_group("popup").size())
	_main._handle_back()
	await _wait(2.0)
	await _shot("profile_home")


## Achievements, borders, titles and mastery with real taps (D-085): claims, asks
## how to get a border, follows the button to what earns it, and back.
func _do_goals() -> void:
	var p: PlayerProgress = PlayerProfile.data
	p.level = 9
	p.counters = {"kos": 512, "damage": 31400, "best_hit": 24, "bank_kos": 7, "bank_hits": 640, "wins": 88, "healthy_wins": 1, "matches": 240, "best_streak": 4, "eight_wins": 3}
	p.achievements = {"a_kos": 1, "a_dmg": 1, "a_bankhit": 2, "a_wins": 1, "a_streak": 1, "a_eight": 1}
	p.mastery = {"rammer": 700, "draco": 90, "robo": 2000, "frost": 260}
	for id: String in ["title_wall_banger", "m5_rammer", "m5_robo", "m8_robo", "m10_robo", "border_gold"]:
		p.items[id] = true
	p.border = "border_gold"
	_main.show_menu()
	await _wait(1.8)
	await _tap(_main.current_screen(), "Progress")
	await _wait(1.8)
	print("goals: waiting ", p.claimable_tiers(), ", dot on PROGRESS ", Attention.tab("progress", p) > 0)
	await _tap(_main.current_screen(), "AchievementsTab")
	await _wait(0.5)
	await _shot("goals_achievements")
	var coins: int = p.coins
	await _tap(_main.current_screen(), "Claim_a_kos")
	await _wait(1.0)
	await _shot("goals_claimed")
	print("goals: claimed BRUISER ", p.has_item("title_bruiser"), ", Coins +", p.coins - coins, ", page ", _reveal() != null)
	while _reveal() != null:
		_reveal()._next()
		await _wait(0.5)
	await _tap(_main.current_screen(), "ClaimAll")
	await _wait(1.0)
	print("goals: left after CLAIM ALL ", p.claimable_tiers())
	while _reveal() != null:
		_reveal()._next()
		await _wait(0.5)
	await _wait(0.8)
	var achievements: ProgressScreen = _main.current_screen()
	achievements._scroll.scroll_vertical = 1000
	await _wait(0.3)
	await _shot("goals_achievements_2")
	achievements.show_tab(ProgressScreen.MASTERY)
	await _wait(0.4)
	await _shot("goals_mastery")
	await _tap(achievements, "Mastery_rammer")
	await _wait(1.2)
	await _shot("goals_mastery_rammer")
	await _tap(achievements, "Wear_m5_rammer")
	await _wait(0.3)
	print("goals: wearing ", p.title)
	_main._handle_back()
	await _wait(0.2)
	for hero: String in ["robo", "draco", "biker"]:
		achievements.open_mastery(hero)
		await _wait(1.0)
		await _shot("goals_mastery_" + hero)
		_main._handle_back()
		await _wait(0.2)
	_main.show_profile()
	await _wait(1.8)
	var profile: ProfileScreen = _main.current_screen()
	profile.show_tab(1)
	await _wait(0.4)
	await _shot("goals_borders")
	profile._scroll.scroll_vertical = 700
	await _wait(0.3)
	await _shot("goals_borders_2")
	profile._scroll.scroll_vertical = 0
	await _wait(0.2)
	await _tap(profile, "Pick_border_crimson")
	await _wait(0.7)
	await _shot("goals_border_how")
	await _tap(profile, "Goal")
	await _wait(2.0)
	await _shot("goals_border_goal")
	print("goals: SEE ACHIEVEMENT -> ", _main.screen_id())
	for item: String in ["m8_frost", "title_rank_%d_gold" % p.season, SeasonCatalog.pass_border(p.season)]:
		_main.show_goal(item)
		await _wait(1.8)
		print("goals: ", item, " -> ", _main.screen_id(), ", popups ", get_tree().get_nodes_in_group("popup").size())
		_main._handle_back()
		await _wait(0.2)
	_main.show_profile()
	await _wait(1.8)
	profile = _main.current_screen()
	profile.show_tab(2)
	profile._scroll.scroll_vertical = 500
	await _wait(0.4)
	await _shot("goals_titles")
	p.coins = 2600
	for id: String in ["border_ice", "border_neon", "title_tycoon", "title_death_defier", "title_lucky"]:
		profile._open_look(id)
		await _wait(0.5)
		await _shot("goals_look_" + id)
		_main._handle_back()
		await _wait(0.2)
	_main.show_shop()
	await _wait(1.8)
	(_main.current_screen() as ShopScreen).show_tab(3)
	await _wait(0.4)
	await _shot("goals_shop_borders")


## Walks the bottom tabs from screen to screen and prints where each one leads.
func _do_tabs() -> void:
	_main.show_menu()
	await _wait(1.8)
	for tab: String in ["Heroes", "Missions", "Shop", "Progress", "Heroes", "Progress", "Missions", "Missions", "Home"]:
		await _tap(_main.current_screen(), tab)
		await _wait(1.9)
		var now: Node = _main.current_screen()
		print("tab ", tab, " -> ", (now.get_script() as Script).get_global_name(), " tab %d" % (now as ProgressScreen)._tab if now is ProgressScreen else "")
		await _shot("tabs_" + tab.to_lower())
	for t: int in [SeasonScreen.Tab.PASS, SeasonScreen.Tab.RANK]:
		_main.show_season(t)
		await _wait(1.9)
		await _shot("tabs_season_%d" % t)
	await _tap(_main.current_screen(), "Progress")
	await _wait(1.6)
	print("tab Progress from season -> ", (_main.current_screen().get_script() as Script).get_global_name())


## Prints what has a red dot on the open screen, named after what it sits on.
func _dots(where: String) -> void:
	await _wait(0.2)
	var on: Array[String] = []
	for d: Node in _main.find_children("RedDot*", "RedDot", true, false):
		if (d as Control).is_visible_in_tree() and not d.is_queued_for_deletion():
			var b: Node = d.get_parent()
			on.append(str(b.get("text")) if b is Button and b.get("text") != "" else str(b.name) if b is Button else b.get_class())
	print("dots ", where, ": ", on)
	await _shot("dots_" + where)


func _do_dots() -> void:
	var p: PlayerProgress = PlayerProfile.data
	for c: Dictionary in p.daily:
		c["done"] = false
	p.daily[0]["done"] = true
	p.drops_pending = 1
	p.tumble_paid = false
	p.pass_claimed = {}
	p.fighter_picks = 0  # left over from an earlier run
	p.pass_xp = SeasonCatalog.total_xp(25)
	Account.state = Account.State.CHOICE
	Account.choice_put_off = true
	_main.show_menu()
	await _wait(2.0)
	await _dots("home")
	await _tap(_main.current_screen(), "Missions")
	await _wait(1.8)
	await _dots("missions")
	PlayerProfile.open_drop()
	(_main.current_screen() as ProgressScreen).show_tab(0)
	await _dots("missions_drop_opened")
	for c: Dictionary in p.daily:
		c["done"] = true
	PlayerProfile.record_tumble(1000)
	await _tap(_main.current_screen(), "Progress")
	await _wait(1.8)
	await _dots("progress")
	await _tap(_main.current_screen(), "Season")
	await _wait(1.8)
	await _dots("season")
	for t: int in p.unclaimed_tiers():
		PlayerProfile.claim_tier(t)
	(_main.current_screen() as SeasonScreen).show_tab(0)
	await _dots("season_claimed")
	PlayerProfile.pick_fighter(p.pick_options()[0])
	p.drops_pending = 0  # tiers 5 and 15 gave one each
	PlayerProfile.changed.emit()
	(_main.current_screen() as SeasonScreen).show_tab(0)
	await _dots("season_picked")
	_main.show_profile()
	await _wait(1.8)
	await _dots("profile")
	_main.open_settings()
	await _wait(0.6)
	await _dots("settings")
	_main.close_settings()
	Account.state = Account.State.NO_SERVER
	Account.changed.emit()
	_main.show_menu()
	await _wait(2.0)
	await _dots("home_all_done")
	# A new title: avatar, TITLE tab, the title itself, then gone once left
	p.items.erase("title_hat_trick")
	p.counters["triple_ko"] = 1
	PlayerProfile.debug_add_coins(0)
	p.unseen.clear()
	_main.show_menu()
	await _wait(2.0)
	await _dots("home_new_title")
	await _tap(_main.current_screen(), "Profile")
	await _wait(1.8)
	(_main.current_screen() as ProfileScreen).show_tab(2)
	await _dots("profile_new_title")
	(_main.current_screen() as ProfileScreen).show_tab(1)
	await _dots("profile_title_seen")


## HEROES has the least height: every fighter's card must end above the tabs.
func _do_heroes() -> void:
	_main.show_heroes()
	await _wait(1.8)
	var screen: OnlineFighterScreen = _main.current_screen()
	var bar: float = (screen.find_child("Home", true, false) as Control).get_global_rect().position.y
	for id: String in CharacterRoster.ids():
		screen.fighter._select(id, false)
		await _wait(0.1)
		var low: float = screen.fighter._start.get_global_rect().end.y
		if low > bar:
			print("tab bar covers the button for ", id, " by ", low - bar)
	screen.fighter._select("rammer", false)
	await _wait(0.5)
	await _shot("heroes")
	PlayerProfile.refresh()
	PlayerProfile.debug_add_coins(1234567)  # the longest line the card has to fit
	screen.fighter._select(PlayerProfile.data.hero_of_day, false)
	await _wait(0.5)
	if screen.fighter._grid_scroll.get_global_rect().end.x > screen.size.x:
		push_error("the roster runs off the screen")
	await _shot("heroes_deal")


func _do_idle() -> void:
	PlayerProfile.data.drops_pending = 2
	_main.show_menu()
	await _wait(1.8)
	for i: int in 9:
		await _shot("idle_%d" % i)
		await _wait(0.55)
	(_main.current_screen().find_child("Drop", true, false) as Button).pressed.emit()
	await _wait(0.3)
	await _shot("idle_poke")
	await _wait(1.0)
	await _shot("idle_popup")


func _do_fighters() -> void:
	var before: String = GameSettings.player_character
	for id: String in CharacterRoster.ids():
		GameSettings.player_character = id
		_main.show_menu()
		await _wait(1.5)
		await _shot("fighter_" + id)
	GameSettings.player_character = before


## Changing hero on the match setup, by SELECT and by BACK: the live window of the
## picked mode must be there again, the same size, on screen and with a battle going.
## The taps land in frames with no physics step, which a 120 Hz phone has all the time.
func _do_herochange() -> void:
	for kind: String in ["online", "private", "solo"]:
		await _hero_change(kind)
	GameSettings.play_mode = ""
	GameSettings.paint_mode = GameSettings.PAINT_OFF


func _hero_change(kind: String) -> void:
	for mode: int in [GameSettings.PAINT_OFF, GameSettings.PAINT_CAPTURE]:
		GameSettings.play_mode = kind
		GameSettings.paint_mode = mode
		GameSettings.player_character = "rammer"
		_main.show_setup()
		await _wait(2.5)
		var setup: MatchSetup = _main.current_screen()
		var first: Rect2 = await _check_live(setup, "%s mode %d first" % [kind, mode], Rect2())
		await _shot("herochange_%s_%d_before" % [kind, mode])
		for way: String in ["select", "back"]:
			await _tap(setup, "ChangeHero")
			await _wait(1.0)
			setup.fighter._select("dash" if way == "select" else "rammer", false)
			Engine.physics_ticks_per_second = 1
			if way == "select":
				setup.fighter._start.name = "Select"
				await _tap(setup, "Select")
			else:
				(setup.find_children("*", "Button", true, false)[0] as Button).name = "Back"  # first in the header
				await _tap(setup, "Back")
			Engine.physics_ticks_per_second = 60
			await _wait(2.0)
			await _check_live(setup, "%s mode %d after %s" % [kind, mode, way], first)
			await _shot("herochange_%s_%d_%s" % [kind, mode, way])


func _check_live(setup: MatchSetup, what: String, want: Rect2) -> Rect2:
	var win: Control = setup._mode_window
	if win == null:
		_expect(false, what + ": no live window")
		return Rect2()
	var rect: Rect2 = win.get_global_rect()
	var games: Array[Node] = win.find_children("*", "SubViewport", true, false)
	var game: Match = games[0].get_child(0) as Match
	var before: float = game.world.time
	await _wait(0.5)
	_expect(rect.size.x > 300.0 and get_viewport().get_visible_rect().encloses(rect), "%s: live window at %s" % [what, rect])
	_expect(want.size == Vector2.ZERO or rect.is_equal_approx(want), "%s: same place as before" % what)
	_expect(game.world.time > before and win.modulate.a > 0.9, "%s: battle running (%.1f to %.1f)" % [what, before, game.world.time])
	return rect


func _tap(menu: Node, button: String) -> void:
	var b: Control = menu.find_child(button, true, false) as Control
	if b == null:
		print("NO BUTTON ", button)
		return
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = get_viewport().get_screen_transform() * (b.get_global_rect().get_center() + (Vector2(0, -100) if button == "Fighter" else Vector2.ZERO))
		e.global_position = e.position
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(0.1)


## The daily side game from its card in MISSIONS: every shot is a real touch at the
## best target a quick search finds. `--day=N` picks another day's wall and
## `--lose` aims as badly as it can.
func _do_tumble() -> void:
	if "--still" in OS.get_cmdline_user_args():
		GameSettings.reduced_motion = true
	PlayerProfile.data.tumble_paid = false
	_main.show_progress()
	await _wait(1.6)
	await _shot("tumble_missions")
	await _tap(_main.current_screen(), "Tumble")
	await _wait(2.0)
	var game: TumbleScreen = _main.current_screen()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--day="):
			game._seed = int(arg.trim_prefix("--day="))
			game._light = TumbleCatalog.light(game._seed)
			game._start()
			await _wait(1.0)
	await _shot("tumble_intro")
	await _tap(game, "Play")
	for i: int in 4:
		while game._countdown._step < i:
			await get_tree().process_frame
		await _wait(0.22)
		await _shot("tumble_count_%d" % (3 - i))
		if i == 1:  # paused, the count waits
			game._pause()
			await _wait(1.0)
			if game._countdown._step != 1:
				print("COUNT NOT HELD BY PAUSE")
			game._close_overlay()
	await _wait(0.8)
	var coins: int = PlayerProfile.data.coins
	var seen: Dictionary = {}
	while not game.board.over and game.board.shots < 90:
		while not game.field.can_fire():
			await get_tree().process_frame
		if game.board.hero_ready() and not game.board.hero_loaded:
			if not seen.has("charged"):
				seen["charged"] = true
				await _wait(0.5)
				await _shot("tumble_charged")
				await _wait(1.12)
				await _shot("tumble_power")
				await _wait(0.6)
				await _shot("tumble_ready")
			await _tap(game, "Hero")
		var best := Vector2.RIGHT
		var most: float = -INF
		for i: int in 41:
			var dir := Vector2.from_angle(lerpf(-1.3, 1.3, i / 40.0))
			var trial: TumbleBoard = game.board.copy()
			var r: Dictionary = trial.shoot(dir)
			var value: float = r["smashed"].size() + 1.5 * r["tumbled"].size() - 0.02 * r["cell"].x + (0.5 if r["points"].size() > 2 else 0.0)
			if "--lose" in OS.get_cmdline_user_args():
				value = -absf(value - 1.0) - r["smashed"].size() * 9.0
			if value > most:
				most = value
				best = dir
		var to_screen: Transform2D = get_viewport().get_screen_transform() * game.field.get_global_transform()
		var sling: bool = game.board.shots % 3 == 1
		var start: Vector2 = TumbleBoard.LAUNCHER if sling else TumbleBoard.LAUNCHER + best * 500.0 + Vector2(0, 30)
		var end: Vector2 = TumbleBoard.LAUNCHER - best * 150.0 if sling else TumbleBoard.LAUNCHER + best * 500.0
		_touch(to_screen * start, true)
		await _wait(0.05)
		_drag(to_screen * end)
		await _wait(0.12)
		var kind: String = "hero" if game.board.hero_loaded else ("sling" if sling else ("bank" if absf(best.y) > 0.6 else "aim"))
		if not seen.has(kind):
			seen[kind] = true
			await _shot("tumble_aim_" + kind)
		var before: int = game.board.shots
		_touch(to_screen * end, false)
		await _wait(0.05)
		if game.board.shots == before:
			print("SHOT NOT FIRED ", kind)
			break
		if kind == "hero":
			await _wait(0.12)
			await _shot("tumble_hero")
		while not game.field._flight.is_empty():
			await get_tree().process_frame
		if most >= 8.0 and seen.get("big", 0) < 3:
			seen["big"] = seen.get("big", 0) + 1
			await _wait(0.28)
			await _shot("tumble_big_%d" % seen["big"])
			await _wait(0.3)
			await _shot("tumble_big_%db" % seen["big"])
	print("tumble: won ", game.board.won, ", ", game.board.score, " points in ", game.board.shots, " shots")
	await _wait(1.0)
	await _shot("tumble_end")
	await _wait(3.6)
	await _shot("tumble_results")
	print("tumble paid ", PlayerProfile.data.coins - coins)
	await _tap(game, "Again")
	await _wait(1.5)
	await _shot("tumble_again")
	_main._handle_back()
	await _wait(0.6)
	await _shot("tumble_pause")
	await _tap(game, "FinishNow")
	await _wait(1.6)
	await _shot("tumble_missions_paid")
	print("after leaving -> ", (_main.current_screen().get_script() as Script).get_global_name())


func _do_drop() -> void:
	PlayerProfile.data.drops_pending = 2
	var popup := DropPopup.new()
	_main.current_screen()._root.add_child(popup)
	await _wait(1.2)
	await _shot("drop_1_closed")
	popup._tap()
	await _wait(0.12)
	popup._tap()
	await _wait(0.12)
	await _shot("drop_2_cracking")
	popup._tap()
	await _wait(0.35)
	await _shot("drop_3_burst")
	await _wait(1.6)
	await _shot("drop_4_prize")
	popup._close()


## Crate SKIP and OPEN ALL with real taps, the finished week, reduced motion.
func _do_touches() -> void:
	var p: PlayerProgress = PlayerProfile.data
	for still: bool in [false, true]:
		var tag: String = "_still" if still else ""
		GameSettings.reduced_motion = still
		_main.show_menu()
		await _wait(0.2)
		await _shot("touches_wipe" + tag)
		await _wait(1.6)
		p.drops_pending = 4
		var popup := DropPopup.new()
		_main.current_screen()._root.add_child(popup)
		await _wait(0.9)
		await _shot("touches_closed" + tag)
		await _tap(popup, "Skip")
		popup._close()  # before the slow screenshot: this is the second half of a double tap
		print("touches: a double tap leaves the prize up ", not popup.is_queued_for_deletion(), ", left ", p.drops_pending)
		await _shot("touches_skip" + tag)
		await _wait(0.6)
		await _shot("touches_skipped" + tag)
		await _tap(popup, "OpenAll")
		await _wait(0.6)
		await _shot("touches_all" + tag)
		print("touches: all opened, left ", p.drops_pending, ", landed ", popup._arriving.is_empty())
		popup._close()
		await _wait(0.3)
		p.drops_pending = 1
		popup = DropPopup.new()
		_main.current_screen()._root.add_child(popup)
		await _wait(0.8)
		for i: int in 3:
			popup._tap()
			await _wait(0.05)
		await _shot("touches_flash" + tag)
		await _wait(0.1)
		popup._finish_arriving()
		await _shot("touches_landed" + tag)
		await _wait(0.5)
		popup._close()
		await _wait(0.3)
		var week: Array[Dictionary] = [{"kind": "weekly", "amount": EconomyCatalog.WEEKLY_SET_BONUS}, {"kind": "rank", "trophies": 120, "amount": 100}]
		RewardReveal.open(_main.current_screen(), week)
		await _wait(0.75)
		await _shot("touches_week_early" + tag)
		await _wait(1.6)
		await _shot("touches_week" + tag)
		_reveal()._skip()
		await _wait(0.5)
		await _shot("touches_week_tiles" + tag)
		_reveal()._close("")
		await _wait(0.4)
	_main.open_settings()
	await _wait(0.6)
	(_main._settings_layer.find_children("*", "ScrollContainer", true, false)[0] as ScrollContainer).scroll_vertical = 620
	await _wait(0.3)
	await _shot("touches_settings")
	_main.close_settings()
	GameSettings.reduced_motion = true
	await _do_epic()
	GameSettings.reduced_motion = false
	GameSettings.save_settings()


func _reveal() -> RewardReveal:
	for n: Node in get_tree().get_nodes_in_group("popup"):
		if n is RewardReveal and not n.is_queued_for_deletion():
			return n
	return null


## A packed match, then every place that hands out rewards.
func _do_rewards() -> void:
	var p: PlayerProgress = PlayerProfile.data
	p.level = 2
	p.xp = 300
	p.trophies = 115
	p.best_trophies = 115
	p.pass_xp = SeasonCatalog.total_xp(4) + 340
	p.counters = {"kos": 48, "wins": 9, "damage": 9900, "bank_kos": 999}
	for i: int in p.weekly.size():
		p.weekly[i]["done"] = i != 0
	p.weekly[0]["progress"] = 4
	_main.show_menu()
	await _wait(1.5)
	var game: Match = await _start(7, "dash")
	game.player.damage_dealt = 320
	game.player.eliminations = 4
	game.player.bank_kos = 1
	for b: SimBody in game.world.bodies:
		if b != game.player:
			b.health = 0.0
	while _reveal() == null:
		await get_tree().process_frame
	await _wait(1.0)
	print("rewards: waiting pages ", _reveal()._pages.size(), ", saved as unseen ", p.unseen.size())
	for i: int in _reveal()._pages.size():
		await _shot("rewards_page_%d" % i)
		if i < _reveal()._pages.size() - 1:
			_reveal()._next()
			await _wait(1.0)
	_reveal()._skip()
	await _wait(0.6)
	await _shot("rewards_skipped")
	_reveal()._next()
	await _wait(0.5)
	await _shot("rewards_results")
	for b: Node in _main.current_screen().find_children("*", "Button", true, false):
		if b.name == "AllRewards":
			(b as Button).pressed.emit()
	await _wait(0.6)
	await _shot("rewards_list")
	_main.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.4)
	print("rewards: list closed by back ", _reveal() == null, ", still in the match screen ", _main.current_screen() is Match)
	_main.show_menu()
	await _wait(1.5)
	await _shot("rewards_home_counting")
	# The crate: back button before and after it opens
	p.drops_pending = 2
	for opened: bool in [false, true]:
		_main.current_screen()._open_drops()
		await _wait(0.8)
		var drop: DropPopup = get_tree().get_nodes_in_group("popup")[0]
		if opened:
			drop._open()
			await _wait(1.0)
		_main.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
		await _wait(0.45)
		await _shot("rewards_crate_back_%s" % opened)
		await _wait(1.0)
		print("rewards: back on the crate, opened ", opened, " -> popups ", get_tree().get_nodes_in_group("popup").size(), ", Drops left ", p.drops_pending)
		if _reveal() != null:
			_reveal()._close("")
			await _wait(0.3)
	p.pass_xp = SeasonCatalog.total_xp(50)
	_main.show_season()
	await _wait(1.8)
	(_main.current_screen() as SeasonScreen)._claim([1])
	await _wait(0.5)
	await _shot("rewards_one_tier")
	await _wait(0.8)
	(_main.current_screen() as SeasonScreen)._claim(p.unclaimed_tiers())
	await _wait(1.0)
	await _shot("rewards_season_title")
	_reveal()._next()
	await _wait(1.0)
	await _shot("rewards_season_border")
	_reveal()._next()
	await _wait(1.0)
	await _shot("rewards_season_tiles")
	_reveal()._next()
	await _wait(0.5)
	var pick: FighterPickPopup = get_tree().get_nodes_in_group("popup")[0]
	pick._pick("alien")
	pick._confirm()
	await _wait(1.0)
	await _shot("rewards_picked")
	print("rewards: picked fighter shown ", _reveal() != null and _reveal()._all[0]["id"] == "alien")
	_reveal()._close("")
	PlayerProfile.debug_add_coins(9000)
	_main.show_shop()
	await _wait(1.8)
	PlayerProfile.unlock("volt")
	(_main.current_screen() as ShopScreen)._bought({"kind": "fighter", "id": "volt"})
	await _wait(1.0)
	await _shot("rewards_shop")
	_reveal()._close("")
	await _wait(1.0)
	await _shot("rewards_shop_after")
	print("rewards: Coins shown ", Purse._shown["coins"], " of ", p.coins, ", covers ", Purse.covers)


func _do_shop() -> void:
	_main.show_shop()
	await _wait(1.5)
	await _shot("shop_0")
	var shop: ShopScreen = _main.current_screen()
	shop._scroll.scroll_vertical = 460
	await _wait(0.3)
	await _shot("shop_0b")
	shop._scroll.ensure_control_visible(shop._content.find_child("Card_" + PlayerProfile.data.hero_of_day, true, false))
	await _wait(0.3)
	await _shot("shop_0c")
	for i: int in [1, 2, 3, 4]:
		shop._scroll.scroll_vertical = 0
		shop.show_tab(i)
		await _wait(0.4)
		await _shot("shop_%d" % i)


## Buys a skin in the shop, tries another on in HEROES, then wears them in battle,
## on the results, in a lobby and in the side game.
func _do_skins() -> void:
	PlayerProfile.debug_add_coins(12000)
	for id: String in ["skin_rammer_red_alert", "skin_robo_lime"]:
		PlayerProfile.data.items.erase(id)
	_main.show_shop()
	await _wait(1.2)
	var shop: ShopScreen = _main.current_screen()
	shop.show_tab(1)
	await _wait(0.4)
	await _shot("skins_shop")
	shop._open_skin("skin_rammer_red_alert")
	await _wait(1.0)
	await _shot("skins_popup")
	(shop.find_child("BuyCoins", true, false) as Button).pressed.emit()
	await _wait(1.2)
	await _shot("skins_bought")
	_reveal().handle_back()
	await _wait(0.4)
	await _shot("skins_shop_after")
	GameSettings.player_character = "robo"
	_main.show_heroes()
	await _wait(1.8)
	var heroes: CharacterSelect = (_main.current_screen() as OnlineFighterScreen).fighter
	heroes._try_skin("skin_robo_lime")
	await _wait(1.0)
	await _shot("skins_try")
	heroes._on_start()
	await _wait(0.8)
	await _shot("skins_try_popup")
	(heroes.find_child("BuyCoins", true, false) as Button).pressed.emit()
	await _wait(0.8)
	_reveal().handle_back()
	await _wait(0.6)
	await _shot("skins_try_after")
	heroes._select("rammer", true)
	await _wait(0.8)
	await _shot("skins_heroes_rammer")
	# From here on Rammer wears the one with its own drawings
	heroes._try_skin("skin_rammer_iron_bull")
	await _wait(1.0)
	await _shot("skins_drawn")
	heroes._on_start()
	await _wait(0.8)
	await _shot("skins_drawn_popup")
	(heroes.find_child("Back", true, false) as Button).pressed.emit()
	PlayerProfile.data.items["skin_rammer_iron_bull"] = true
	PlayerProfile.wear_skin("rammer", "skin_rammer_iron_bull")
	_main.show_shop()
	await _wait(1.2)
	(_main.current_screen() as ShopScreen).show_tab(1)
	await _wait(0.4)
	await _shot("skins_drawn_shop")
	_main.show_menu()
	await _wait(1.5)
	await _shot("skins_home")
	_main.show_online()
	await _wait(1.5)
	var online: OnlineScreen = _main.current_screen()
	var players: Array = []
	for hero: String in ["rammer", "robo"]:
		players.append({"peer": players.size() + 1, "name": hero.to_upper(), "character": hero, "look": PlayerLook.of(PlayerProfile.data, hero), "host": hero == "rammer"})
	online._show_lobby({"code": "K4XZS", "mode": 0, "players": players, "you_host": true})
	await _wait(1.0)
	await _shot("skins_lobby")
	await _start(3, "rammer")
	await _shot("skins_battle")
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var world := SimWorld.new(ArenaLayout.arena_03(), SimTuning.new())
	for hero: String in ["rammer", "robo", "dash"]:
		var b: SimBody = world.add_body(hero, hero != "rammer", hero.to_upper(), world.bodies.size())
		b.placement = world.bodies.size()
	world.winner = world.bodies[0]
	layer.add_child(ResultsScreen.new(world, world.bodies[0], {0: PlayerLook.of(PlayerProfile.data, "rammer"), 1: PlayerLook.of(PlayerProfile.data, "robo")}))
	await _wait(2.6)
	await _shot("skins_results")
	layer.queue_free()
	_main.show_tumble()
	await _wait(1.5)
	await _shot("skins_tumble")


func _do_progress() -> void:
	_main.show_progress()
	await _wait(1.5)
	await _shot("progress_0")
	for i: int in [1, 2, 3]:
		(_main.current_screen() as ProgressScreen).show_tab(i)
		await _wait(0.4)
		await _shot("progress_%d" % i)


## The daily re-roll with real taps: BACK must change nothing, RE-ROLL only the
## challenge it was pressed on, once.
func _do_reroll() -> void:
	var p: PlayerProgress = PlayerProfile.data
	var ids := func() -> Array: return p.daily.map(func(c: Dictionary) -> String: return c["id"])
	_main.show_progress()
	p.daily[1]["progress"] = 1
	var before: Array = ids.call()
	await _wait(1.5)
	await _shot("reroll_list")
	for button: String in ["Back", "Swap"]:
		await _tap(_main.current_screen(), "Reroll1")
		await _wait(0.8)
		await _shot("reroll_ask")
		if _main.current_screen().find_child(button, true, false) == null:
			push_error("the re-roll question did not open")
			return
		await _tap(_main.current_screen(), button)
		await _wait(1.0)
		var now: Array = ids.call()
		var ok: bool = now == before and p.can_reroll() if button == "Back" else \
				now[0] == before[0] and now[1] != before[1] and now[2] == before[2] and not p.can_reroll()
		print("reroll %s: %s -> %s %s" % [button, before, now, "ok" if ok else "WRONG"])
		if not ok:
			push_error("re-roll %s went wrong" % button)
	if _main.current_screen().find_child("Reroll*", true, false) != null:
		push_error("a re-roll button is still there after the day's re-roll")
	await _shot("reroll_done")


func _do_season() -> void:
	var p: PlayerProgress = PlayerProfile.data
	p.trophies = 372
	p.season_best = 372
	p.best_trophies = 372
	p.season_matches = 40
	p.season_ranked = 40
	p.pass_xp = 0
	PlayerProfile.debug_add_xp(SeasonCatalog.total_xp(26) + 200)
	for t: int in range(1, 23):
		PlayerProfile.claim_tier(t)
	_main.show_menu()
	await _wait(2.5)
	await _shot("season_menu")
	_main.show_season()
	await _wait(1.8)
	await _shot("season_pass")
	var screen: SeasonScreen = _main.current_screen()
	# Drag the track with a finger, starting on a card
	var before: int = screen._track.scroll_horizontal
	Input.emulate_mouse_from_touch = true
	_touch(Vector2(1300, 600), true)
	for i: int in 10:
		var e := InputEventScreenDrag.new()
		e.index = 0
		e.position = Vector2(1300 - 40 * (i + 1), 600)
		e.relative = Vector2(-40, 0)
		Input.parse_input_event(e)
		await _wait(0.03)
	_touch(Vector2(900, 600), false)
	await _wait(0.5)
	print("pass track moved by finger: ", before, " -> ", screen._track.scroll_horizontal)
	screen._track.scroll_horizontal = 99999
	await _wait(0.3)
	await _shot("season_pass_end")
	screen.show_tab(SeasonScreen.Tab.RANK)
	await _wait(0.5)
	await _shot("season_rank")
	screen.show_tab(SeasonScreen.Tab.PASS)
	screen._claim(p.unclaimed_tiers())
	await _wait(0.6)
	var popup: FighterPickPopup = get_tree().root.find_children("*", "FighterPickPopup", true, false)[0]
	popup._pick("alien")
	await _wait(0.3)
	await _shot("season_pick")
	popup._confirm()
	print("picked fighter owned: ", p.is_owned("alien"), ", picks left ", p.fighter_picks)
	SeasonCatalog.season_one_start = "2026-12-21"  # launch day: the preseason ends
	p.refresh("2027-01-01")
	_main.show_menu()
	await _wait(2.0)
	await _shot("season_end")


## Pause menu warning, and Trophies when you leave a match early.
func _do_leave() -> void:
	var p: PlayerProgress = PlayerProfile.data
	p.trophies = 372
	var game: Match = await _start(3, "dash")
	game._hud.open_pause_menu()
	await _wait(0.5)
	await _shot("leave_warning")
	game.exit_requested.emit("menu")
	print("trophies after leaving: ", p.trophies)
	await _wait(1.0)


func _do_settings() -> void:
	_main.open_settings()
	await _wait(0.8)
	await _shot("settings")
	_main.close_settings()


func _start(opponents: int, fighter: String) -> Match:
	GameSettings.opponent_count = opponents
	GameSettings.player_character = fighter
	_main.start_match()
	await _wait(5.0)
	return _main.current_screen() as Match


func _aim(game: Match, name: String) -> void:
	var from: Vector2 = game.get_canvas_transform() * game.player.position
	var to: Vector2 = game.get_canvas_transform() * (game.layout.size / 2.0 + Vector2(-260, -300))
	var pull: Vector2 = (from - to).normalized() * 200.0
	var start := Vector2(1200, 560)
	_touch(start, true)
	for i: int in 6:
		_drag(start + pull * (i + 1) / 6.0)
		await get_tree().process_frame
	await _wait(0.15)
	await _shot(name)
	_touch(start + pull, false)


func _do_match() -> void:
	var game: Match = await _start(7, "shadow")
	await _aim(game, "match_aim")
	await _wait(3.0)
	await _shot("match")


func _do_capture() -> void:
	GameSettings.paint_mode = GameSettings.PAINT_CAPTURE
	await _start(7, "tide")
	await _wait(9.0)
	await _shot("capture")
	GameSettings.paint_mode = GameSettings.PAINT_OFF


## Opens the picker and picks a face with real touches; everyone else emotes too.
func _do_emotes() -> void:
	var game: Match = await _start(5, "rammer")
	var button: Rect2 = game._hud._emote.get_global_rect()
	_touch(button.get_center(), true, 1)
	_touch(button.get_center(), false, 1)
	await _wait(0.5)
	await _shot("emote_picker")
	var face: Vector2 = game._hud._emote.global_position + game._hud._emote._face_rect(Emotes.LAUGH).get_center()
	_touch(face, true, 1)
	_touch(face, false, 1)
	for b: SimBody in game.world.bodies:
		if b != game.player:
			game._emotes.request(b, b.id % Emotes.COUNT)
	await _wait(0.5)
	print("player emote shown: ", game._emote_view._live.has(game.player.id))
	await _shot("emotes")


## Puts everyone but the player and `target` out of the way, and hits `target`.
func _ram(game: Match, target: SimBody, health: float) -> void:
	var me: SimBody = game.player
	var c: Vector2 = game.layout.bounds.get_center() + Vector2(-60, 230)
	for b: SimBody in game.world.bodies:
		b.velocity = Vector2.ZERO
	me.position = c - Vector2(520, 0)
	target.position = c
	target.health = health
	me.at_rest = true
	me.steady = 1.0
	game.world.launch(me.id, Vector2(1, 0.03), 1.0)


func _moments(name: String, seconds: Array) -> void:
	var at: float = 0.0
	for s: float in seconds:
		await _wait(s - at)
		at = s
		await _shot("%s_%03d" % [name, roundi(s * 100.0)])


func _do_epic() -> void:
	var game: Match = await _start(3, "rammer")
	game.bots_active = false
	var foes: Array[SimBody] = []
	for b: SimBody in game.world.bodies:
		if b != game.player:
			foes.append(b)
	_ram(game, foes[0], 100.0)
	await _moments("smash", [0.22, 0.3, 0.45, 0.8, 1.5])
	await _wait(1.0)
	_ram(game, foes[0], 1.0)
	await _moments("ko", [0.22, 0.35, 0.6, 1.0])
	foes[1].health = 0.0
	await _wait(1.5)
	_ram(game, foes[2], 1.0)
	await _moments("final", [0.22, 0.3, 0.5, 0.8, 1.2, 1.7, 2.0, 2.4, 3.0, 3.8, 5.5])


func _do_epicloss() -> void:
	var game: Match = await _start(1, "rammer")
	game.bots_active = false
	_ram(game, game.world.bodies[1], 100.0)
	game.player.health = 1.0
	await _moments("loss", [0.3, 0.8, 1.8, 2.6, 5.0])


func _do_epictime() -> void:
	GameSettings.paint_mode = GameSettings.PAINT_CAPTURE
	var game: Match = await _start(3, "dash")
	game.world.time_limit = game.world.match_time + 0.1
	await _moments("time", [0.4, 0.9, 1.6, 2.4, 4.0])
	GameSettings.paint_mode = GameSettings.PAINT_OFF


func _do_results() -> void:
	for won: bool in [true, false]:
		GameSettings.paint_mode = GameSettings.PAINT_OFF if won else GameSettings.PAINT_CAPTURE
		var game: Match = await _start(7, "dash")
		if won:
			for b: SimBody in game.world.bodies:
				if b != game.player:
					b.health = 0.0
		else:
			game.world.time_limit = game.world.match_time + 0.1
		await _wait(5.0)
		await _shot("results_" + ("win" if won else "capture"))
		for b: Node in get_tree().root.find_children("*", "Button", true, false):
			if (b as Button).text in ["REMATCH", "HEROES", "MENU"] and (b as Button).is_visible_in_tree():
				var r: Rect2 = (b as Button).get_global_rect()
				print((b as Button).text, " y ", roundi(r.position.y), "-", roundi(r.end.y), " of ", get_viewport().get_visible_rect().size.y)
				if not get_viewport().get_visible_rect().encloses(r):
					printerr("SCRIPT ERROR: results button off screen")
		for t: Node in get_tree().root.find_children("*", "Button", true, false):
			if (t as Button).text == "SCOREBOARD":
				(t as Button).button_pressed = true
				(t as Button).pressed.emit()
		await _wait(1.5)
		await _shot("results_%s_board" % ("win" if won else "capture"))
	GameSettings.paint_mode = GameSettings.PAINT_OFF


func _expect(ok: bool, what: String) -> void:
	print("ok: " if ok else "SCRIPT ERROR: ", what)


## A finished battle on the results screen, without playing it. `mine` sets our numbers.
func _results_of(field: int, place: int, mine: Dictionary, hero: String = "dash", capture: bool = false) -> ResultsScreen:
	var world := SimWorld.new(ArenaLayout.arena_03(), SimTuning.new())
	var ids: Array[String] = CharacterRoster.ids().filter(func(id: String) -> bool: return id != hero)
	for i: int in field:
		var id: String = hero if i == 0 else ids[i * 3 % ids.size()]
		var b: SimBody = world.add_body(id, i > 0, CharacterRoster.display_name(id), i)
		b.placement = place if i == 0 else (i + 1 if i >= place else i)
		b.damage_dealt = 150.4 - 15.0 * i
		b.biggest_hit = 20.6 - i
		b.hits_landed = 12 - i
		if b.placement == 1:
			world.winner = b
	var me: SimBody = world.bodies[0]
	for key: String in mine:
		me.set(key, mine[key])
	world.match_time = 83.0
	if capture:
		world.start_capture()
	PlayerProfile.record_match(PlayerProgress.summary_from_match(world, me, capture))
	var screen := ResultsScreen.new(world, me, {0: PlayerLook.of(PlayerProfile.data, hero)})
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	layer.add_child(screen)
	return screen


## Nothing behind the results that would show rewards of its own.
func _empty_stage() -> void:
	_main.show_progress()
	await _wait(1.0)
	_main.current_screen().visible = false


func _texts(root: Node) -> PackedStringArray:
	var out: PackedStringArray = []
	for l: Node in root.find_children("*", "Label", true, false):
		out.append((l as Label).text)
	return out


func _do_victory() -> void:
	var p: PlayerProgress = PlayerProfile.data
	p.level = 2
	p.xp = 300
	p.trophies = 270
	p.best_trophies = 270
	p.pass_xp = SeasonCatalog.total_xp(4) + 340
	p.mastery = {"dash": 70}
	p.counters = {"kos": 48, "wins": 9, "damage": 9900}
	p.weekly = []
	await _empty_stage()
	var coins: int = p.coins
	var screen: ResultsScreen = _results_of(8, 1, {"damage_dealt": 186.7, "biggest_hit": 34.6, "eliminations": 5, "hits_landed": 21})
	var earned: int = p.coins - coins
	for shot: Array in [[1.5, "land"], [0.6, "coins"], [0.7, "trophies"], [1.0, "level"], [0.8, "level_2"], [1.2, "mastery"], [0.8, "mastery_2"]]:
		await _wait(shot[0])
		await _shot("victory_" + shot[1])
	while _reveal() == null:
		await get_tree().process_frame
	await _wait(0.6)
	await _shot("victory_waiting")
	while _reveal() != null:
		_reveal()._next()
		await _wait(0.5)
	await _wait(1.0)
	await _shot("victory_done")
	var texts: PackedStringArray = _texts(screen)
	_expect(not texts.has("186") and texts.count("187") >= 3, "my damage is 187 on the tile, the award and the scoreboard")
	_expect(not texts.has("34") and texts.count("35") >= 3, "my biggest hit is 35 everywhere")
	_expect(texts.has("+" + UiKit.thousands(earned)) and earned == int(PlayerProfile.last_report["coins_total"]), "the Coins shown are the Coins paid")
	# Claiming, with real taps
	var tiers: int = p.unclaimed_tiers().size()
	coins = p.coins
	await _tap(screen, "ClaimSeason")
	await _tap(screen, "ClaimSeason")  # an impatient second tap
	await _wait(1.0)
	await _shot("victory_season")
	_expect(tiers > 0 and p.unclaimed_tiers().is_empty() and p.coins > coins, "%d season rewards claimed on the spot" % tiers)
	while _reveal() != null:
		_reveal()._next()
		await _wait(0.5)
	await _shot("victory_flying")
	var goals: int = p.claimable_tiers()
	await _tap(screen, "ClaimAchievements")
	await _wait(0.8)
	_expect(goals > 0 and p.claimable_tiers() == 0, "%d achievements claimed on the spot" % goals)
	while _reveal() != null:
		_reveal()._next()
		await _wait(0.5)
	await _wait(1.6)
	await _shot("victory_claimed")
	_expect(screen.find_child("ClaimSeason", true, false) == null and screen.find_child("ClaimAchievements", true, false) == null, "the claim buttons are gone")
	_expect(int(Purse._shown["coins"]) == p.coins and Purse.covers == 0, "the balance shown is the real one")
	await _tap(screen, "OpenDrop")
	await _wait(0.8)
	await _shot("victory_drop")
	_main._handle_back()
	await _wait(0.6)
	_expect(is_instance_valid(screen) and get_tree().get_nodes_in_group("popup").is_empty(), "back from the Drop to the results")
	screen.get_parent().queue_free()
	await _wait(0.2)


func _do_victoryquiet() -> void:
	var p: PlayerProgress = PlayerProfile.data
	p.counters = {"kos": 20, "wins": 3}
	p.achievements = {"a_kos": 1}
	p.owned["robo"] = true
	p.wins_today = 9
	await _empty_stage()
	var screen: ResultsScreen = _results_of(8, 5, {"damage_dealt": 41.5, "biggest_hit": 9.5}, "robo", true)
	await _wait(4.5)
	await _shot("victory_loss")
	_expect(get_viewport().get_visible_rect().size.y - (screen.find_child("Rematch", true, false) as Control).get_global_rect().end.y >= 20.0, "the fullest screen fits")
	screen.get_parent().queue_free()
	# REMATCH can be tapped while a level-up is showing
	p.xp = p.xp_needed() - 10
	screen = _results_of(2, 1, {"damage_dealt": 99.5, "biggest_hit": 20.4, "eliminations": 1}, "robo")
	var choices: Array[String] = []
	screen.choice_made.connect(choices.append)
	while screen.find_child("ProgressMoment", true, false) == null:
		await get_tree().process_frame
	await _wait(0.5)
	await _shot("victory_1v1_level")
	await _tap(screen, "Rematch")
	_expect(choices == ["rematch"], "REMATCH works during the level-up")
	screen._rewards.finish()
	await _wait(0.4)
	_expect(screen.find_child("ProgressMoment", true, false) == null, "a tap ends the show")
	_expect(_texts(screen).has("+" + UiKit.thousands(int(PlayerProfile.last_report["coins_total"]))), "a skipped show ends on the right number")
	await _wait(1.0)
	await _shot("victory_1v1")
	screen.get_parent().queue_free()
	while _reveal() != null:
		await _wait(0.1)
	# Everything full, and no movement
	GameSettings.reduced_motion = true
	p.level = EconomyCatalog.MAX_LEVEL - 1
	p.xp = p.xp_needed() - 10
	p.trophies = 2400
	p.best_trophies = 2400
	p.pass_xp = SeasonCatalog.total_xp(50)
	p.mastery["robo"] = 1995
	screen = _results_of(4, 1, {"damage_dealt": 1186.5, "biggest_hit": 45.5, "eliminations": 3}, "robo")
	while screen.find_child("ProgressMoment", true, false) == null:
		await get_tree().process_frame
	await _wait(0.6)
	await _shot("victory_still_level")
	screen._rewards.finish(true)
	await _wait(0.6)
	await _shot("victory_still")
	GameSettings.reduced_motion = false
	screen.get_parent().queue_free()
	await _wait(0.2)


## Other players' avatars, borders and titles in the lobby and on the results.
func _do_looks() -> void:
	var people: Array = [
		["PLAYER8077", "rammer", {"avatar": "toxic", "border": "border_gold", "title": "m5_toxic"}],
		["MIDNIGHT MOOSE", "volt", {"avatar": "dash", "border": "border_season_1", "title": "title_rank_1_champion"}],
		["BEN", "boom", {"avatar": "boom", "border": "m8_boom", "title": "m10_boom"}],
		["CAL", "tide", {"avatar": "frost", "border": "border_none", "title": ""}],
	]
	_main.show_online()
	await _wait(1.5)
	var screen: OnlineScreen = _main.current_screen()
	var players: Array = []
	for i: int in people.size():
		players.append({"peer": i + 1, "name": people[i][0], "character": people[i][1], "look": people[i][2], "host": i == 0})
	Online.client.peer_id = 1
	screen._show_lobby({"code": "K4XZS", "mode": 0, "players": players, "you_host": true})
	await _wait(1.0)
	await _shot("looks_room")
	screen._show_lobby({"phase": "queue", "seats": 4, "mode": 0, "players": players.slice(0, 2), "wait": 5.0})
	await _wait(1.0)
	await _shot("looks_queue")
	Online.client.peer_id = 0
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	for bots: int in [1, 4]:
		var world := SimWorld.new(ArenaLayout.arena_03(), SimTuning.new())
		var looks: Dictionary = {}
		for i: int in people.size() + bots:
			var bot: bool = i >= people.size()
			var cid: String = CharacterRoster.ids()[20 + i] if bot else people[i][1]
			var b: SimBody = world.add_body(cid, bot, CharacterRoster.display_name(cid) if bot else people[i][0], i)
			b.placement = [2, 1, 3, 4, 5, 6, 7, 8][i]
			b.damage_dealt = 300.0 - 30.0 * b.placement
			if not bot:
				looks[b.id] = people[i][2]
		world.winner = world.bodies[1]
		if bots == 4:
			world.start_capture()  # one more column
		PlayerProfile.last_report = {}
		_main.show_menu()
		var results := ResultsScreen.new(world, world.bodies[0], looks)
		layer.add_child(results)
		await _wait(2.6)
		await _shot("looks_results_%d" % bots)
		for t: Node in results.find_children("*", "Button", true, false):
			if (t as Button).text == "SCOREBOARD":
				(t as Button).button_pressed = true
				(t as Button).pressed.emit()
		await _wait(1.5)
		await _shot("looks_board_%d" % bots)
		results.queue_free()
	layer.queue_free()


## The match lobby in every size (D-086), then a real quick match with real taps.
func _do_lobby() -> void:
	var p: PlayerProgress = PlayerProfile.data
	var ids: Array[String] = CharacterRoster.ids()
	var people: Array = [
		["CONOR", "rammer", {"avatar": "rammer", "border": "border_gold", "title": "m5_toxic"}],
		["MIDNIGHT MOOSE", "draco", {"avatar": "dash", "border": "border_season_1", "title": "title_rank_1_champion"}],
		["BEN", "biker", {"avatar": "boom", "border": "m8_boom", "title": "m10_boom"}],
		["CAL", "", {"avatar": "frost", "border": "border_none", "title": "title_rookie"}],
		["WWWWWWWWWWWWWW", "shark", {"avatar": "shark", "border": "border_lava", "title": "title_unstoppable"}],
		["BOT", "quake", {}], ["BOT", "wizard", {}], ["BOT", "champ", {}],
	]
	_main.show_online()
	await _wait(1.5)
	var screen: OnlineScreen = _main.current_screen()
	Online.client.peer_id = 1
	for count: int in [2, 4, 8]:
		var players: Array = []
		for i: int in count:
			var bot: bool = i >= 5
			players.append({"peer": 0 if bot else i + 1, "name": people[i][0], "character": people[i][1], "look": PlayerLook.clean(people[i][2]) if not bot else {},
				"bot": bot, "host": i == 0, "locked": i in [1, 4, 5, 6]})
		p.owned = {}
		for id: String in (EconomyCatalog.STARTERS if count == 2 else ids.slice(0, 14 if count == 4 else 36)):
			p.owned[id] = true
		var info: Dictionary = {"phase": "queue", "quick": true, "mode": 0, "seats": count, "players": players.slice(0, count / 2), "wait": 6.0}
		screen._show_lobby(info)
		await _wait(1.0)
		await _shot("lobby_%d_queue" % count)
		info.merge({"phase": "pick", "players": players, "time": 14.0, "arena": ["desert_temple", "lava_forge", "ice_temple"][[2, 4, 8].find(count)]}, true)
		screen._show_lobby(info)
		await _wait(1.6)
		await _shot("lobby_%d_pick" % count)
		var done: Dictionary = info.duplicate(true)
		for i: int in count:
			done["players"][i]["locked"] = true
			if done["players"][i]["character"] == "":
				done["players"][i]["character"] = "frost"
		done.merge({"phase": "ready", "time": 3.4}, true)
		screen._show_lobby(done)
		await _wait(1.4)
		await _shot("lobby_%d_ready" % count)
		screen._show_lobby({})
		screen._lobby.queue_free()
		_main.show_online()
		await _wait(1.6)
		screen = _main.current_screen()
	# Everything of ours taken
	p.owned = {}
	for id: String in EconomyCatalog.STARTERS:
		p.owned[id] = true
	var gone: Array = [{"peer": 1, "name": "CONOR", "character": "rammer", "look": PlayerLook.clean({}), "locked": false}]
	var full: Dictionary = {"phase": "pick", "quick": true, "mode": 0, "arena": "brassworks", "time": 9.0, "players": gone}
	var ours: Array[String] = ids.filter(p.can_play)
	for id: String in ours:
		gone.append({"peer": 0, "name": "BOT", "character": "", "bot": true, "locked": false})
	screen._show_lobby(full.duplicate(true))
	await _wait(0.8)
	for i: int in ours.size():
		gone[i + 1].merge({"character": ours[i], "locked": true}, true)
	gone[0]["character"] = ""
	screen._show_lobby(full.duplicate(true))
	await _wait(0.8)
	await _shot("lobby_borrow")
	screen._show_lobby({"phase": "room", "code": "K4XZS", "mode": 2, "arena": "random", "you_host": true, "players": [
		{"peer": 1, "name": "CONOR", "character": "rammer", "look": PlayerLook.clean(people[0][2]), "host": true},
		{"peer": 2, "name": "BEN", "character": "boom", "look": PlayerLook.clean(people[2][2]), "host": false}]})
	await _wait(1.0)
	await _shot("lobby_room")
	screen._show_lobby({})
	Online.client.peer_id = 0
	# For real
	GameSettings.player_character = "rammer"
	GameSettings.quick_seats = 8
	screen._quick_match()
	await _wait(NetProtocol.QUICK_WAIT_BIG + 3.0)
	await _tap(screen, "Hero_spike")
	await _wait(0.5)
	await _shot("lobby_real_look")
	await _tap(screen, "LockIn")
	await _wait(1.0)
	await _shot("lobby_real_locked")
	var waited: float = 0.0
	while not _main.current_screen() is Match and waited < 25.0:
		await _wait(0.25)
		waited += 0.25
	await _wait(1.0)
	var game: Match = _main.current_screen() as Match
	if game == null or game.player.character_id != "spike" or game.world.bodies.size() != 8:
		printerr("SCRIPT ERROR: lobby: no match as the hero that was picked")
	else:
		print("lobby: in a match %.1f s after locking in, as " % waited, game.player.character_id, ", main hero still ", GameSettings.player_character)
	await _shot("lobby_real_match")


## Pictures for the Google Play page: the real game, set up so that something is
## happening. Several moments of each, to pick from.
func _do_clips() -> void:
	var clips: Node = load("res://tests/clip_tour.gd").new()
	add_child(clips)
	await clips.run()


func _do_store() -> void:
	var pics: PackedStringArray = ["smash", "aim", "blast", "finish", "capture", "heroes", "results"]
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pics="):
			pics = arg.trim_prefix("--pics=").split(",")
	var p: PlayerProgress = PlayerProfile.data
	p.level = 14
	p.coins = 4335
	p.trophies = 640
	p.best_trophies = 640
	seed(7)
	for pic: String in pics:
		await call("_store_" + pic)


## A match with chosen fighters where we say, as [id, x, y] from the arena's
## centre. The first is the player. Bots wait until told.
func _store_match(arena: String, fighters: Array) -> Match:
	GameSettings.arena_id = arena
	GameSettings.opponent_count = fighters.size() - 1
	GameSettings.player_character = fighters[0][0]
	GameSettings.cast.assign(fighters.slice(1).map(func(f: Array) -> String: return f[0]))
	_main.start_match()
	await _wait(1.0)
	GameSettings.cast.clear()
	var game: Match = _main.current_screen() as Match
	game.bots_active = false
	await _wait(4.0)
	game.world.launch(game.player.id, Vector2.LEFT, 0.1)  # the how-to line goes after the first launch
	await _wait(1.6)
	var bodies: Array[SimBody] = [game.player]
	bodies.append_array(game.world.bodies.filter(func(b: SimBody) -> bool: return b != game.player))
	for i: int in bodies.size():
		bodies[i].position = game.layout.bounds.get_center() + Vector2(fighters[i][1], fighters[i][2])
		bodies[i].health *= 1.0 if i == 0 else [0.9, 0.55, 0.75, 0.4, 0.85, 0.65, 0.5][i - 1]
		bodies[i].steady = 1.0
		bodies[i].ability_wait = 0.0
		bodies[i].velocity = Vector2.ZERO
	return game


func _store_go(game: Match, id: String, toward: Vector2, power: float = 1.0) -> void:
	for b: SimBody in game.world.bodies:
		if b.character_id == id:
			game.world.launch(b.id, toward, power)


func _store_use(game: Match, id: String) -> void:
	for b: SimBody in game.world.bodies:
		if b.character_id == id:
			game.world.use_ability(b.id)


func _store_smash() -> void:
	var game: Match = await _store_match("lava_forge", [["rammer", -560, 235], ["toxic", 60, 250], ["blaze", -700, -260],
		["volt", 640, 250], ["robo", 560, -270], ["frost", 60, -290], ["champ", -330, -120], ["shark", 780, 20]])
	_store_use(game, "rammer")
	_store_use(game, "blaze")
	_store_use(game, "volt")
	await _wait(1.3)  # until READY has faded
	_store_go(game, "blaze", Vector2(1, 0.05), 0.75)
	_store_go(game, "volt", Vector2(0.55, -1), 0.8)
	await _wait(0.12)
	_store_go(game, "rammer", Vector2(1, 0.03))
	await _moments("store_smash", [0.2, 0.27, 0.33, 0.4, 0.47, 0.53, 0.6])


func _store_aim() -> void:
	var game: Match = await _store_match("ice_temple", [["frost", -520, 60], ["draco", 330, -190], ["jester", -120, -300],
		["knight", 690, -160], ["candy", -640, -250], ["wizard", -30, 225]])
	_store_use(game, "frost")
	await _wait(1.0)
	var start := Vector2(1490, 700)
	_touch(start, true)
	await _wait(0.1)
	for turn: int in 6:
		_drag(start - Vector2.from_angle([-0.35, -0.5, 0.3, 0.42, 0.75, 0.9][turn]) * 200.0)
		await _wait(0.15)
		await _shot("store_aim_%d" % turn)
	_touch(start, false)


func _store_blast() -> void:
	var game: Match = await _store_match("desert_temple", [["boom", 470, 235], ["pharaoh", 600, 170], ["thorn", 380, 320],
		["quake", 540, 350], ["biker", -560, -240], ["hive", -420, 270], ["toxic", -640, 180], ["dash", 250, -290]])
	_store_use(game, "toxic")
	_store_go(game, "toxic", Vector2(0.25, -1), 0.6)
	_store_go(game, "dash", Vector2(-1, 0.02), 0.8)
	_store_use(game, "dash")
	await _wait(0.5)
	_store_use(game, "hive")
	_store_use(game, "boom")
	await _moments("store_blast", [0.07, 0.13, 0.2, 0.27, 0.35, 0.45])


func _store_finish() -> void:
	var game: Match = await _store_match("sunken_ruins", [["rammer", -580, 235], ["tide", -40, 250]])
	for b: SimBody in game.world.bodies:
		if b != game.player:
			b.health = 1.0
	_store_go(game, "rammer", Vector2(1, 0.03))
	await _moments("store_finish", [1.9, 2.05, 2.2, 2.4])


func _store_capture() -> void:
	GameSettings.paint_mode = GameSettings.PAINT_CAPTURE
	GameSettings.arena_id = "twin_shrines"
	GameSettings.opponent_count = 7
	GameSettings.player_character = "disco"
	_main.start_match()
	await _wait(5.0)
	var game: Match = _main.current_screen() as Match
	for i: int in 9:
		for k: int in 3:
			if game.world.can_launch(game.player):
				game.world.launch(game.player.id, Vector2.from_angle(randf() * TAU), 1.0)
			await _wait(0.8)
		if i > 2:
			await _shot("store_capture_%d" % i)
	GameSettings.paint_mode = GameSettings.PAINT_OFF


func _store_heroes() -> void:
	for id: String in CharacterRoster.ids():
		PlayerProfile.data.owned[id] = true
	PlayerProfile.data.unseen.clear()
	for id: String in ["draco", "toxic", "shogun"]:
		GameSettings.player_character = id
		_main.show_heroes()
		await _wait(2.5)
		for d: Node in _main.find_children("RedDot*", "RedDot", true, false):
			(d as Control).modulate.a = 0.0
		await _shot("store_heroes_" + id)


func _store_results() -> void:
	await _empty_stage()
	_results_of(8, 1, {"damage_dealt": 186.7, "biggest_hit": 34.6, "eliminations": 5, "hits_landed": 21}, "champ")
	await _moments("store_results", [2.6, 3.2, 8.0])


## Every fighter on the podium, three at a time (12 shots).
func _do_podiums() -> void:
	var ids: Array[String] = CharacterRoster.ids()
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	for i: int in range(0, ids.size(), 3):
		var world := SimWorld.new(ArenaLayout.arena_03(), SimTuning.new())
		for k: int in 3:
			var b: SimBody = world.add_body(ids[i + k], k > 0, CharacterRoster.display_name(ids[i + k]), k)
			b.placement = k + 1
			b.damage_dealt = 100.0 + 40.0 * (k if i % 2 == 0 else -k)
		world.winner = world.bodies[0]
		var screen := ResultsScreen.new(world, world.bodies[0])
		layer.add_child(screen)
		await _wait(2.6)
		await _shot("podium_%02d" % (i / 3))
		screen.queue_free()
	layer.queue_free()


## Every hero and skin as the winner, with whom they beat (D-098). Eight at a time
## with `--part=0` to `--part=5`, so several can run side by side.
func _do_winners() -> void:
	var shows: Array[Array] = []
	for id: String in CharacterRoster.ids():
		shows.append([id, ""])
	for skin: String in SkinCatalog.available():
		shows.append([String(SkinCatalog.entry(skin)["hero"]), skin])
	var part: int = -1
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--part="):
			part = int(arg.trim_prefix("--part="))
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var ids: Array[String] = CharacterRoster.ids()
	for i: int in shows.size():
		if part >= 0 and i / 8 != part:
			continue
		var world := SimWorld.new(ArenaLayout.arena_03(), SimTuning.new())
		for k: int in 3:
			var id: String = shows[i][0] if k == 0 else ids[(ids.find(shows[i][0]) + k) % ids.size()]
			var b: SimBody = world.add_body(id, k > 0, CharacterRoster.display_name(id), k)
			b.placement = k + 1
			b.damage_dealt = 100.0 - 20.0 * k
		world.winner = world.bodies[0]
		var looks: Dictionary = {} if shows[i][1] == "" else {world.bodies[0].id: PlayerLook.clean({"skin": shows[i][1]})}
		var screen := ResultsScreen.new(world, world.bodies[0], looks)
		layer.add_child(screen)
		await _wait(2.6)
		await _shot("winner_%s" % (shows[i][1] if shows[i][1] != "" else shows[i][0]))
		screen.queue_free()
	layer.queue_free()


## All fighters' tokens side by side in every expression, then mid-spin, then a
## real launch and hit by the player.
func _do_faces() -> void:
	var game: Match = await _start(5, "rammer")
	game.bots_active = false
	await _wait(2.5)
	var layer := Node2D.new()
	layer.z_index = 50
	game.views[game.player.id].get_parent().add_child(layer)
	var sheet: Array[TokenView] = []
	var ids: Array[String] = CharacterRoster.ids()
	for i: int in ids.size():
		var b := SimBody.new()
		b.id = 100 + i
		b.character_id = ids[i]
		b.display_name = CharacterRoster.display_name(ids[i])
		b.position = Vector2(240.0 + 180.0 * (i % 9), 190.0 + 240.0 * (i / 9))
		var v := TokenView.new()
		layer.add_child(v)
		v.setup(b, false)
		sheet.append(v)
	for v: TokenView in game.views.values():
		v.visible = false
	var hud: Array[Node] = game.find_children("*", "CanvasLayer", true, false)
	for h: CanvasLayer in hud:
		h.visible = false
	for face: int in TokenFace.COUNT:
		for v: TokenView in sheet:
			v._face._react(face, 1.0)
		await _wait(0.4)
		await _shot("faces_%d" % face)
		await _wait(0.7)
	for v: TokenView in sheet:
		v.set_process(false)
		v._sprite.rotation = 0.9
		v._face_disc.rotation = 0.9 if TokenFace.SPINS_WHOLE.has(v.body.character_id) else 0.0
	await _shot("faces_spin")
	layer.queue_free()
	for h: CanvasLayer in hud:
		h.visible = true
	for v: TokenView in game.views.values():
		v.visible = true
	var me: SimBody = game.player
	var target: SimBody = game.world.bodies[2]
	target.health = target.max_health * 0.28
	me.position = target.position + Vector2(620, 0)
	await _wait(0.5)
	await _shot("faces_play_low")
	game.world.launch(me.id, Vector2.LEFT, 0.9)
	await _wait(0.12)
	await _shot("faces_play_launch")
	for i: int in 4:
		await _wait(0.22)
		await _shot("faces_play_hit_%d" % i)


func _do_online() -> void:
	_main.show_online()
	await _wait(1.5)
	await _shot("online_home")
	var screen: OnlineScreen = _main.current_screen()
	screen._open_wifi()
	await _wait(0.4)
	await _shot("online_wifi")
	screen._wifi.queue_free()
	screen._create_room()
	await _wait(1.5)
	await _shot("online_room")
	Online.leave()
	screen._quick_match()
	await _wait(2.0)
	await _shot("online_queue")
	await _wait(5.0)
	await _shot("online_queue_filling")
	await _wait(4.0)
	await _shot("online_pick")
	await _wait(NetProtocol.PICK_TIME + NetProtocol.READY_TIME + 1.0)
	await _shot("online_match")
	Online.send_emote(Emotes.SALUTE)
	await _wait(0.6)
	await _shot("online_emote")


## Every arena's trap at rest and going off, with the aim line on the way in.
func _do_rules() -> void:
	GameSettings.arena_id = "twin_shrines"
	GameSettings.opponent_count = 7
	var before: Node = _main.current_screen()
	_main.start_match()
	while _main.current_screen() == before or not _main.current_screen() is Match:
		await get_tree().process_frame
	var game: Match = _main.current_screen() as Match
	for left: float in [2.9, 2.2, 1.6, 1.1]:
		while game._countdown > left:
			await get_tree().process_frame
		await _shot("rules_count_%.1f" % left)
	while game.countdown_active():
		await _wait(0.05)
	game.bots_active = false
	var p: SimBody = game.player
	p.position = Vector2(300, 900)
	p.velocity = Vector2.ZERO
	await _wait(0.5)
	var stick := Vector2(1750, 760)
	_touch(stick, true, 0)
	await _wait(0.05)
	_drag(stick + Vector2(-240, 0))
	await _wait(0.2)
	_touch(stick + Vector2(-240, 0), false, 0)
	await _wait(0.12)
	# The next shot is lined up while still rolling
	_touch(stick, true, 0)
	await _wait(0.05)
	_drag(stick + Vector2(-140, 160))
	await _wait(0.2)
	await _shot("rules_3_aim_ahead")
	while not p.at_rest:
		await get_tree().process_frame
	await _wait(0.45)
	await _shot("rules_4_settling")
	await _wait(0.65)
	await _shot("rules_5_settled")
	_touch(stick, false, 0)
	await _wait(3.0)
	p.idle_time = GameSettings.tuning.idle_limit - 1.0
	await _wait(0.5)
	await _shot("rules_6_idle_warning")


func _do_arenas() -> void:
	for entry: Dictionary in ArenaLayout.ARENAS:
		GameSettings.arena_id = entry["id"]
		await _start_still(7)
		await _shot("arena_%s" % entry["id"])


func _do_starts() -> void:
	GameSettings.arena_id = "stone_ruins"
	for others: int in range(1, 8):
		await _start_still(others)
		await _shot("starts_%d" % (others + 1))


## A match just after GO, before anyone has moved.
func _start_still(others: int) -> void:
	GameSettings.opponent_count = others
	_main.start_match()
	await _wait(1.0)  # past the wipe
	var game: Match = _main.current_screen() as Match
	game.bots_active = false
	await _wait(3.4)


## Each arena's breakable: aiming at a whole one, cracked, and the moment it breaks.
func _do_breakables() -> void:
	for entry: Dictionary in ArenaLayout.ARENAS:
		var id: String = entry["id"]
		if not ArenaLayout.BREAKABLES.has(id):
			continue
		GameSettings.arena_id = id
		var game: Match = await _start(3, "robo")
		game.bots_active = false
		var b: SimBody = game.player
		var prop: Vector2 = game.layout.traps[2]["c"]
		b.position = prop + Vector2(0, 260 if id != "twin_shrines" else 240)
		b.velocity = Vector2.ZERO
		game.world.traps.mark_used(3, SimTraps.CRACK)
		await _wait(0.6)
		var centre := Vector2(1750, 760)
		_touch(centre, true)
		await _wait(0.05)
		_drag(centre + Vector2(0, 170))
		await _wait(0.3)
		await _shot("break_%s_aim" % id)
		_touch(centre + Vector2(0, 170), false)
		await _wait(0.3)
		await _shot("break_%s_go" % id)


func _do_traps() -> void:
	for entry: Dictionary in ArenaLayout.ARENAS:
		var id: String = entry["id"]
		GameSettings.arena_id = id
		var game: Match = await _start(3, "robo")
		game.bots_active = false
		var b: SimBody = game.player
		var trap: Vector2 = game.layout.traps[0]["c"]
		b.position = trap + Vector2(-190 if trap.x > 600.0 else 190, 60 if id in ["ice_temple", "desert_temple"] else 0)
		b.velocity = Vector2.ZERO
		await _wait(0.6)
		var centre := Vector2(1750, 760)
		_touch(centre, true)
		await _wait(0.05)
		_drag(centre + (b.position - trap - (Vector2(0, 30) if b.position.y != trap.y else Vector2.ZERO)).normalized() * 170.0)
		await _wait(0.3)
		await _shot("trap_%s_aim" % id)
		_touch(centre + (b.position - trap).normalized() * 170.0, false)
		await _wait(0.16)
		await _shot("trap_%s_go" % id)
	await _do_breakables()


## Walks the account screen with real taps, against a real server.
## Names, rules, a player's card from the lobby and the results, the lists, a
## notice, and the desk with made-up answers.
func _do_safety() -> void:
	GameSettings.rules_agreed = 0
	var p: PlayerProgress = PlayerProfile.data
	p.player_name = "CONOR"
	_main.show_profile()
	await _wait(1.8)
	var screen: Node = _main.current_screen()
	await _tap(screen, "NameEdit")
	await _wait(0.6)
	await _shot("safety_1_rules")
	await _tap(screen, "Agree")
	await _wait(0.6)
	var edit: NameEdit = screen.find_child("NameEdit", true, false)
	if not GameSettings.rules_agreed == RulesPopup.VERSION or not edit.has_focus():
		printerr("SCRIPT ERROR: safety: agreeing should lead back to the name")
	for typed: String in ["S", "SM", "MODERATOR"]:
		edit.text = typed
		edit.text_changed.emit(typed)
	await _wait(0.2)
	await _shot("safety_2_name")
	edit.release_focus()
	if p.player_name != "CONOR" or edit.text != "CONOR":
		printerr("SCRIPT ERROR: safety: the name before a rude one should stay, got ", p.player_name)

	var look: Dictionary = PlayerLook.clean({"avatar": "boom", "border": "border_gold", "title": "title_rookie", "tag": AccountProtocol.tag_of("ben")})
	_main.show_online()
	await _wait(1.5)
	Online.client.peer_id = 1
	Online.lobby_changed.emit({"phase": "pick", "quick": true, "mode": 0, "arena": "stone_ruins", "time": 15.0, "players": [
		{"peer": 1, "name": "CONOR", "character": "rammer", "look": PlayerLook.clean({}), "locked": false},
		{"peer": 2, "name": "BEN", "character": "boom", "look": look, "locked": false}]})
	await _wait(0.8)
	var lobby: MatchLobby = _main.current_screen()._lobby
	lobby._seats[1].name = "BenSeat"
	await _tap(lobby, "BenSeat")
	await _wait(0.6)
	await _shot("safety_3_lobby_card")
	await _tap(lobby, "Report")
	await _wait(0.3)
	await _shot("safety_4_reasons")
	Online.client.is_welcomed = true
	await _tap(lobby, "Reason_cheat")
	await _wait(0.2)
	Online.client.reported.emit(look["tag"], true)
	await _wait(0.3)
	await _shot("safety_5_thanks")
	Online.client.is_welcomed = false
	Online.client.peer_id = 0

	await _safety_results(look, false)
	await _safety_results(look, true)

	PlayerProfile.block(look["tag"], "BEN")
	Online.recent.assign([{"tag": AccountProtocol.tag_of("1"), "name": "MIDNIGHT MOOSE", "look": look}, {"tag": AccountProtocol.tag_of("2"), "name": "CAL", "look": look}])
	Account._a = {"id": "a", "key": "b", "rev": 3, "admin": true}
	PlayerProfile.ledger = Ledger.new()
	Account.state = Account.State.SAVED
	p.unseen.clear()
	_main.show_menu()
	await _wait(2.0)
	_main.current_screen()._root.add_child(NoticePopup.new(PackedStringArray(["Players reported your name, so you have a new one: PLAYER4821. You can choose another from 26 December. Please keep it friendly."])))
	await _wait(0.6)
	await _shot("safety_7_notice")
	_main._handle_back()
	_main.open_settings()
	await _wait(0.6)
	var settings: Node = _main._settings_layer.get_child(0)
	var row: Control = settings.find_child("Players", true, false)
	(settings.find_children("*", "ScrollContainer", true, false)[0] as ScrollContainer).ensure_control_visible(row)
	await _wait(0.4)
	await _shot("safety_8_settings")
	await _tap(settings, "Players")
	await _wait(0.6)
	await _shot("safety_9_players")
	await _tap(settings, "Unblock_" + str(look["tag"]))
	await _wait(0.3)
	if not p.blocked.is_empty():
		printerr("SCRIPT ERROR: safety: UNBLOCK did nothing")
	_main._handle_back()
	await _wait(0.2)
	var desk := AdminPopup.new()
	settings.add_child(desk)
	await _wait(0.3)
	desk._busy = false
	desk._message = ""
	for n: int in 5:
		desk._cases.append({"tag": AccountProtocol.tag_of(str(n)), "name": ["MR RUDE", "WWWWWWWWWWWWWW", "FASTFINGERS", "BEN", "PLAYER2041"][n], "people": 5 - n, "reasons": {"name": 5 - n, "cheat": 1},
			"names": ["MR RUDE", "MR RUDER"], "last": 0, "ban": {} if n else {"until": 1799000000, "why": "name"}, "renames": 1, "created": 1798000000, "level": 7,
			"coins": 4300, "gems": 120, "trophies": 310, "matches": 61, "wins": 20})
	desk.rebuild()
	await _wait(0.3)
	await _shot("safety_10_desk")
	for n: int in 2:
		desk._case = desk._cases[n]
		desk.rebuild()
		await _wait(0.3)
		await _shot("safety_11_case_%d" % n)
	Account.state = Account.State.NO_SERVER
	Account._a = {}
	PlayerProfile.ledger = null


## The scoreboard with seven people to report; everything has to fit.
func _safety_results(look: Dictionary, capture: bool) -> void:
	GameSettings.paint_mode = GameSettings.PAINT_CAPTURE if capture else GameSettings.PAINT_OFF
	var game: Match = await _start(7, "dash")
	var looks: Dictionary = {}
	for b: SimBody in game.world.bodies:
		b.damage_dealt = 188.0
		b.biggest_hit = 88.0
		looks[b.id] = look.merged({"tag": AccountProtocol.tag_of(str(b.id))}, true)
		if b != game.player:
			b.display_name = ["BEN", "MIDNIGHT MOOSE", "WWWWWWWWWWWWWW"][b.id % 3]
	var results := ResultsScreen.new(game.world, game.player, looks, true)
	var on_top := CanvasLayer.new()
	on_top.layer = 50
	add_child(on_top)
	on_top.add_child(results)
	for t: Node in results.find_children("*", "Button", true, false):
		if (t as Button).text == "SCOREBOARD":
			(t as Button).button_pressed = true
			(t as Button).pressed.emit()
	await _wait(2.8)
	await _shot("safety_6_results" + ("_capture" if capture else ""))
	var found: Array[Node] = results.find_children("Report_*", "Button", true, false)
	found.append_array(results.find_children("Rematch", "Button", true, false))
	for t: Node in results.find_children("*", "Button", true, false):
		if (t as Button).text == "MENU":
			found.append(t)
	if found.size() < 9 or not found.all(func(b: Node) -> bool: return get_viewport().get_visible_rect().encloses((b as Button).get_global_rect())):
		printerr("SCRIPT ERROR: safety: the results don't fit")
	on_top.queue_free()
	GameSettings.paint_mode = GameSettings.PAINT_OFF


func _do_account() -> void:
	_main.show_menu()
	await _wait(3.0)
	_main.open_settings()
	await _wait(0.6)
	var settings: Node = _main._settings_layer.get_child(0)
	await _shot("account_0_settings")
	await _tap(settings, "Account")
	await _wait(1.0)
	await _shot("account_1_main")
	var popup: AccountPopup = settings.find_children("*", "AccountPopup", true, false)[0]
	if GooglePlay.available():  # run with --fake-google=nobody
		GooglePlay.fake = "liar"
		await _tap(popup, "Google")
		await _wait(1.5)
		await _shot("account_google_1_failed")
		GooglePlay.fake = "tour"
		await _tap(popup, "Google")
		await _wait(1.5)
		print("google linked ", Account.has_google())
		await _shot("account_google_2_linked")
		var had: String = Account._a["code"]
		Account._a["code"] = ""
		Account.changed.emit()
		await _wait(0.2)
		await _shot("account_google_3_new_phone")
		Account._a["code"] = had
		Account._a["google"] = false
		Account.google_problem = AccountProtocol.OTHER_GOOGLE
		Account.changed.emit()
		await _wait(0.2)
		await _shot("account_google_4_other")
		Account.google_problem = ""
		Account._a["google"] = true
		Account.changed.emit()
		await _wait(0.2)
	await _tap(popup, "Show")
	await _wait(0.3)
	await _shot("account_2_code")
	var code: String = Account.code()
	await _tap(popup, "NewCode")
	await _wait(0.3)
	await _shot("account_3_new_code")
	await _tap(popup, "Confirm")
	await _wait(2.0)
	print("code changed ", Account.code() not in ["", code])
	await _tap(popup, "Enter")
	await _wait(0.3)
	popup._typed = "AAAA-BBBB-CCCC-DDDD"
	await _tap(popup, "Find")
	await _wait(2.0)
	await _shot("account_4_wrong_code")
	popup._typed = AccountProtocol.pretty_code(Account.code()).to_lower()
	await _tap(popup, "Find")
	await _wait(2.0)
	await _shot("account_5_found")
	await _tap(popup, "UseAccount")
	await _wait(2.5)
	print("after using it -> settings open ", _main._settings_layer != null, ", ", (_main.current_screen().get_script() as Script).get_global_name())
	_main.open_settings()
	await _wait(0.6)
	settings = _main._settings_layer.get_child(0)
	await _tap(settings, "Account")
	await _wait(0.5)
	popup = settings.find_children("*", "AccountPopup", true, false)[0]
	await _tap(popup, "Delete")
	await _wait(0.3)
	await _shot("account_6_delete")
	_main._handle_back()
	print("back from delete: page ", popup._page)
	await _wait(0.2)
	await _tap(popup, "Delete")
	await _wait(0.3)
	await _tap(popup, "Confirm")
	await _wait(2.0)
	await _shot("account_7_deleted")
	_main._handle_back()
	await _wait(0.2)
	print("back: popup open ", is_instance_valid(popup), ", settings open ", _main._settings_layer != null)
	_main.close_settings()
	var other: Dictionary = Account.local_save()
	other["progress"]["coins"] = 12400
	other["progress"]["level"] = 14
	Account.choice = {"rev": 2, "save": other, "saved_at": int(Time.get_unix_time_from_system()) - 9000}
	Account._set_state(Account.State.CHOICE)
	await _wait(0.5)
	await _shot("account_8_choice")
	Account.choice = {}
	_main._handle_back()


## The hero roster for someone part-way through: some heroes won, one
## affordable, one locked by level.
func _do_rarity() -> void:
	var p: PlayerProgress = PlayerProfile.data
	p.level = 8
	p.xp = 300
	p.coins = 4335
	for id: String in ["champ", "tide", "blaze", "frost", "volt", "magnet"]:
		p.owned[id] = true
	GameSettings.player_character = "blaze"
	_main.show_heroes()
	await _wait(2.5)
	await _shot("heroes_owned")
	var select: CharacterSelect = (_main.current_screen() as OnlineFighterScreen).fighter
	for id: String in ["draco", "toxic", "saw"]:
		select._select(id, false)
		await _wait(1.0)
		await _shot("heroes_" + id)
	select._grid_scroll.scroll_vertical = 100000
	await _wait(0.5)
	await _shot("heroes_end")


# --- Scrolling ------------------------------------------------------------------------

## Every list in the menus: swipes from points all over it must scroll it and
## press nothing, taps with a slightly shaky finger must press, and a tap that
## stops a list still gliding must not.
func _do_scroll() -> void:
	get_window().size = Vector2i(2340, 1080)  # headless starts square
	await _wait(0.2)
	var p: PlayerProgress = PlayerProfile.data
	p.level = 8
	p.pass_xp = SeasonCatalog.total_xp(8)
	p.fighter_picks = 1
	PlayerProfile.debug_add_coins(400000)  # so the shop's buttons can be pressed
	GameSettings.dev_tools = true
	for id: String in CharacterRoster.ids().slice(0, 12):  # a collection that needs scrolling
		for prefix: String in ["m5_", "m8_", "m10_"]:
			p.items[prefix + id] = true
	for i: int in ProgressScreen.TABS.size():
		_main.show_progress(i)
		await _check_lists("progress " + ProgressScreen.TABS[i])
	for i: int in ShopScreen.TABS.size():
		_main.show_shop()
		await _wait(1.0)
		(_main.current_screen() as ShopScreen).show_tab(i)
		await _check_lists("shop " + ShopScreen.TABS[i])
	for i: int in ProfileScreen.TABS.size():
		_main.show_profile()
		await _wait(1.0)
		(_main.current_screen() as ProfileScreen).show_tab(i)
		await _check_lists("profile " + ProfileScreen.TABS[i])
	_main.show_gifts()
	await _check_lists("gifts")
	_main.show_season()
	await _check_lists("season pass")
	_main.show_heroes()
	await _check_lists("heroes")
	_main.show_setup(MatchSetup.Step.FIGHTER)
	await _check_lists("setup hero")
	_main.show_online()
	await _wait(1.0)
	Online.client.peer_id = 1
	for id: String in CharacterRoster.ids():
		p.owned[id] = true
	(_main.current_screen() as OnlineScreen)._show_lobby({"phase": "pick", "arena": "stone_ruins", "time": 20.0, "players": [
		{"peer": 1, "name": "ANA", "character": "rammer"}, {"peer": 2, "name": "BEN", "character": "boom"}]})
	await _check_lists("hero picks")
	Online.client.peer_id = 0
	_main.show_season()  # where the picker opens; the title screen would lie on top of it
	await _wait(1.0)
	var picker := FighterPickPopup.new()
	_main.current_screen().add_child(picker)
	await _check_lists("pick a hero", picker)
	picker.queue_free()
	var rewards: Array[Dictionary] = []
	for id: String in CharacterRoster.ids():
		rewards.append({"kind": "fighter", "id": id})
	var reveal: RewardReveal = RewardReveal.open(_main.current_screen(), rewards)
	await _wait(0.5)
	reveal._shown_at = -1.0
	reveal._skip()
	await _check_lists("reward tiles", reveal)
	reveal.queue_free()
	_main.open_settings()
	await _check_lists("settings", _main._settings_layer)
	_main.close_settings()


func _check_lists(what: String, root: Node = null) -> void:
	await _wait(1.6)
	if root == null:
		root = _main.current_screen()
	var found: bool = false
	for node: Node in root.find_children("*", "ScrollContainer", true, false):
		var list := node as ScrollContainer
		if list.is_visible_in_tree():
			found = true
			await _check_list(what, list)
	if not found:
		printerr("SCRIPT ERROR: scroll: no list on ", what)


func _check_list(what: String, list: ScrollContainer) -> void:
	var sideways: bool = list.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED
	var bar: ScrollBar = list.get_h_scroll_bar() if sideways else list.get_v_scroll_bar()
	var room: float = bar.max_value - bar.page
	if room < 4.0:
		print("scroll: %s fits, nothing to scroll (max %s page %s, list %s, screen %s)" % [what, bar.max_value, bar.page, list.size, get_viewport().get_visible_rect().size])
		return
	# Count presses instead of buying things
	var presses: Array[String] = []
	var buttons: Array[BaseButton] = []
	for node: Node in list.find_children("*", "BaseButton", true, false):
		var b := node as BaseButton
		for c: Dictionary in b.pressed.get_connections():
			b.pressed.disconnect(c["callable"])
		b.pressed.connect(func() -> void: presses.append(String(b.name)))
		buttons.append(b)
	var area: Rect2 = list.get_global_rect()
	var stuck: Dictionary = {}
	var tries: int = 0
	var scrolled: int = 0
	for gx: int in 9:
		for gy: int in 5:
			bar.value = room / 2.0
			await get_tree().process_frame
			var from: Vector2 = area.position + area.size * Vector2((gx + 0.5) / 9.0, (gy + 0.5) / 5.0)
			var on: Control = _control_at(list, from)
			if on is Range:
				continue  # sliders and scroll bars keep their own drags
			tries += 1
			var before: float = bar.value
			var way: float = 1.0 if (gx + gy) % 2 == 0 else -1.0
			await _swipe(from, (Vector2(180, 0) if sideways else Vector2(0, 180)) * way, true)
			if absf(bar.value - before) >= minf(100.0, room / 2.0 - 2.0):
				scrolled += 1
			else:
				var key: String = "nothing" if on == null else on.get_class()
				stuck[key] = int(stuck.get(key, 0)) + 1
	var by_swipe: int = presses.size()
	await _wait(0.5)
	var squashed: int = buttons.filter(func(b: BaseButton) -> bool: return b.is_visible_in_tree() and not b.scale.is_equal_approx(Vector2.ONE)).size()

	# Taps
	var taps: int = 0
	var missed: int = 0
	var glided: int = 0
	bar.value = 0.0
	await _wait(0.2)
	for b: BaseButton in buttons:
		var at: Vector2 = b.get_global_rect().get_center()
		if b.disabled or not b.is_visible_in_tree() or not area.grow(-30).has_point(at) or taps >= 12:
			continue
		taps += 1
		presses.clear()
		await _swipe(at, Vector2(5, 7), false)
		missed += int(presses.size() != 1)
		await _wait(0.1)
	# A flick, then a finger down while it glides
	for i: int in 3:
		bar.value = 0.0
		await _wait(0.2)
		await _swipe(area.get_center(), Vector2(-300, 0) if sideways else Vector2(0, -300), false)
		await get_tree().process_frame
		var speed: float = bar.value
		await get_tree().process_frame
		speed = bar.value - speed
		presses.clear()
		for b: BaseButton in buttons:
			var at: Vector2 = b.get_global_rect().get_center()
			if speed > 1.0 and b.is_visible_in_tree() and not b.disabled and area.grow(-30).has_point(at):
				_touch(get_viewport().get_screen_transform() * at, true)
				await get_tree().process_frame
				_touch(get_viewport().get_screen_transform() * at, false)
				await get_tree().process_frame
				glided += presses.size()
				break
		await _wait(0.3)
	print("scroll: %s: %d of %d swipes scroll, %d pressed something; %d of %d taps work; %d pressed while gliding; %d left squashed %s" % [
		what, scrolled, tries, by_swipe, taps - missed, taps, glided, squashed, stuck if not stuck.is_empty() else ""])
	if scrolled < tries or by_swipe > 0 or missed > 0 or glided > 0 or squashed > 0:
		printerr("SCRIPT ERROR: scroll: ", what)


## A real finger: down, along in steps, up. `hold` rests before letting go, so
## the list doesn't glide on.
func _swipe(from: Vector2, by: Vector2, hold: bool) -> void:
	var to_screen: Transform2D = get_viewport().get_screen_transform()
	_touch(to_screen * from, true)
	await get_tree().process_frame
	for i: int in 8:
		var e := InputEventScreenDrag.new()
		e.index = 0
		e.position = to_screen * (from + by * (i + 1) / 8.0)
		e.relative = to_screen.basis_xform(by / 8.0)
		Input.parse_input_event(e)
		await get_tree().process_frame
	if hold:
		await _wait(0.2)
	_touch(to_screen * (from + by), false)
	await get_tree().process_frame


## The control a finger at `at` lands on.
func _control_at(root: Control, at: Vector2) -> Control:
	var kids: Array[Node] = root.get_children(true)
	kids.reverse()
	for n: Node in kids:
		var c := n as Control
		if c != null and c.visible:
			var hit: Control = _control_at(c, at)
			if hit != null:
				return hit
	return root if root.mouse_filter != Control.MOUSE_FILTER_IGNORE and root.get_global_rect().has_point(at) else null


## The Google Play build (D-090), with `--store` added: seven taps on the version
## open nothing, old developer settings are ignored, and the shop has no prices in dollars.
## Without `--store` the same taps must open the test tools.
func _do_storebuild() -> void:
	var store: bool = BuildInfo.is_store()
	GameSettings.dev_tools = true
	GameSettings.save_settings()
	GameSettings.load_settings()
	_expect(GameSettings.dev_tools != store, "saved developer tools are %s" % ("ignored" if store else "kept"))
	GameSettings.dev_tools = false
	GameSettings.save_settings()
	_main.open_settings()
	await _wait(0.8)
	var settings: SettingsScreen = _main._settings_layer.get_child(0)
	(settings._version.get_parent().get_parent() as ScrollContainer).ensure_control_visible(settings._version)
	await _wait(0.4)
	var at: Vector2 = get_viewport().get_screen_transform() * settings._version.get_global_rect().get_center()
	for i: int in 7:
		for down: bool in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.position = at
			e.global_position = at
			e.pressed = down
			Input.parse_input_event(e)
			await _wait(0.03)
	await _wait(0.5)
	var texts: PackedStringArray = _texts(settings)
	_expect(GameSettings.dev_tools != store and texts.has("TEST TOOLS (TEST BUILDS ONLY)") != store, "test tools %s" % ("stay shut" if store else "open"))
	await _shot("storebuild_settings")
	GameSettings.dev_tools = false
	GameSettings.save_settings()
	_main.close_settings()
	_main.show_shop()
	await _wait(1.5)
	var shop: ShopScreen = _main.current_screen()
	_expect(shop._tab_buttons.size() == (4 if store else 5), "%d shop tabs" % shop._tab_buttons.size())
	for i: int in shop._tab_buttons.size():
		shop.show_tab(i)
		await _wait(0.4)
		var dollars: bool = false
		for b: Node in shop.find_children("*", "Button", true, false):
			dollars = dollars or (b as Button).text.contains("$")
		_expect(dollars == (i == 4), "%s: %s" % [shop._tab_buttons[i].text, "dollar prices" if dollars else "no dollar prices"])
		await _shot("storebuild_shop_%d" % i)
