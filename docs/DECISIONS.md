# Decision Log

Every meaningful decision (design, technical, process) gets an entry. Never delete an entry: if a decision changes, add a new one that **supersedes** the old one and mark the old one's status.

Status values: `Proposed` (awaiting Conor) · `Accepted` · `Superseded by D-xxx` · `Rejected`

Template:

```
## D-xxx: <title>
**Date:** YYYY-MM-DD · **Status:** ... · **Decided by:** ...
**Context:** why this came up
**Decision:** what we chose
**Alternatives considered:** what we didn't choose and why
**Consequences:** what this means for the work
```

---

## D-001: Engine and language
**Date:** 2026-12-20 · **Status:** Accepted · **Decided by:** Conor (brief)
**Context:** The brief specifies Godot 4 and GDScript.
**Decision:** Godot **4.8 stable** (current stable, released 2026-12-10), standard (non-.NET) build, GDScript only, Godot 2D physics. Pin the version in `project.godot`; upgrading minor versions requires a new decision entry.
**Alternatives considered:** C#/.NET build (extra Android export complexity, not in brief).
**Consequences:** All contributors must use the same Godot version to avoid noisy diffs in `.tscn`/`.tres` files.

## D-002: GitHub repo is the single source of truth
**Date:** 2026-12-20 · **Status:** Accepted · **Decided by:** Conor
**Context:** Two Claude accounts and Conor work on the project at different times and do not share memory.
**Decision:** All progress, plans, decisions and code live in this repo. `docs/PROGRESS.md` is updated at the end of every session; decisions go here; work is tracked as Issues within Milestones.
**Consequences:** Anything not written in the repo should be treated as unknown by the next contributor.

## D-003: Branch and pull request workflow
**Date:** 2026-12-20 · **Status:** Accepted · **Decided by:** Claude (setup), per Conor's request for tracked development
**Decision:** No direct commits to `main` (after the initial commit). One branch per issue, named `<type>/<issue#>-<slug>`; PRs reference their issue (`Closes #N`); squash-merge; Conventional Commits style messages. Conor merges PRs unless they say otherwise.
**Consequences:** `main` is always the latest reviewed state.

## D-004: Prototype first, with a simulation that can move server-side
**Date:** 2026-12-20 · **Status:** Accepted · **Decided by:** Conor (brief) + Claude (structure)
**Context:** The brief requires proving the feel before building online infrastructure, and also requires a server-authoritative design later.
**Decision:** M1 is local-only. Gameplay simulation (launch, physics response, damage, elimination) lives in code that takes **launch commands** as input and does not read touch/mouse input or touch UI nodes directly. Input and presentation (aiming UI, VFX, HUD) are separate layers that send commands and read state.
**Alternatives considered:** Building networking from day one (slower to reach a fun-test, risk of building on unproven mechanics).
**Consequences:** In M2 the same simulation code runs on a headless server; clients send the same launch commands over the network.

## D-005: All tuning values in one resource
**Date:** 2026-12-20 · **Status:** Accepted · **Decided by:** Claude
**Decision:** Physics and damage constants (max launch impulse, damping, bounce, stop threshold, damage scale/exponent, health) live in a single tuning `Resource` (`.tres`), not hard-coded. A debug overlay shows live values during playtests.
**Consequences:** Feel can be tuned between playtests without code changes; tuning changes are reviewable diffs.

## D-006: Physics body type for characters
**Date:** 2026-12-20 · **Status:** Superseded by D-008 · **Decided by:** to be settled in the character physics issue
**Context:** `RigidBody2D` gives realistic bounces for free but is harder to control precisely and to reproduce on a server; `CharacterBody2D` with custom velocity/bounce code is fully controllable and easier to keep consistent between server and client.
**Decision:** Pending. Prototype both quickly if needed and record the choice here.

## D-007: Landscape orientation
**Date:** 2026-12-20 · **Status:** Accepted · **Decided by:** Conor
**Context:** Orientation affects arena shape, camera framing and thumb position while aiming (#15).
**Decision:** The game runs in **landscape** (sensor landscape, so either way up).
**Consequences:** Arenas are designed wider than tall; the Godot project is set to landscape in #1.

## D-008: Custom circle simulation instead of Godot physics bodies
**Date:** 2026-12-20 · **Status:** Accepted (revisit at prototype review) · **Decided by:** Claude
**Context:** D-006 was open. Characters are circles; walls and obstacles can be described as capsules (segments with thickness) and circles. The game needs exact control over bounces, a clean "complete stop", pre-impact velocities for damage, and code that can later run unchanged on a server.
**Decision:** Gameplay physics is a small GDScript simulation (`scripts/sim/sim_world.gd`): circles vs circles, capsules, circles and the boundary rectangle, 4 substeps per 60 Hz tick, exponential drag plus constant friction, restitution per surface type. Godot's 2D physics engine is not used for gameplay; Godot is used for rendering, input, UI and export.
**Alternatives considered:** `RigidBody2D` (damage needs pre-impact velocities, which are awkward to get from contact callbacks; less predictable stopping; harder to keep identical between server and client). `CharacterBody2D` + `move_and_collide` (workable, but still couples simulation to scene nodes).
**Consequences:** The brief's "Godot 2D physics" line is replaced by this. Arena collision shapes are data (`scripts/data/arena_layout.gd`) traced from the arena art. Simulation is unit-tested headlessly (`tests/run_tests.gd`).

## D-009: Characters and art for the test build
**Date:** 2026-12-20 · **Status:** Accepted · **Decided by:** Conor
**Context:** Conor supplied two 3x3 sheets of 18 named character tokens, two arena images and a sheet of 9 trap tokens.
**Decision:** Tokens are cut into circles (`assets/characters/<id>.png`, 256 px). Names show on character select; in a match only the token is shown (plus the name tag over the health bar). All 18 characters share identical stats for now. Tokens are animated in code (spin, squash and stretch, breathing, impact wobble, hit flash, elimination). Arenas: `assets/arenas/arena_01.jpg` "Neon Foundry" (many walls, centre bumper) and `arena_02.jpg` "Stone Ruins" (open floor, solid stone ring in the middle), both 2560x1440 downscaled from the originals, with collision traced in `arena_layout.gd`. The arena is chosen on character select (Foundry, Ruins or Random). Trap art is cut into `assets/traps/` but not used yet (#19).
**Consequences:** Character-specific attributes (mass, damage, etc.) are a later decision.

## D-010: App ID and how test builds reach the phone
**Date:** 2026-12-20 · **Status:** Accepted · **Decided by:** Conor (app ID), Claude (pipeline)
**Decision:** Android package ID `com.codbadonde.arenaricochet`. GitHub Actions (`.github/workflows/android.yml`) builds a debug APK on every PR (downloadable as a workflow artifact) and on every push to `main` publishes it as a **pre-release** named "Test build 0.1.N" on the Releases page, so Conor can download and install it directly on the phone (Galaxy S25 Ultra). Version code = workflow run number so new builds install over old ones.
**Consequences:** Builds are signed with a debug key kept in the Actions cache (or the `ANDROID_DEBUG_KEYSTORE_BASE64` secret if Conor adds one). If the cache is ever lost the key changes, and the old app must be uninstalled once before installing the new one. Release signing comes in M3.

## D-011: First test build scope expanded beyond the bare prototype
**Date:** 2026-12-20 · **Status:** Accepted · **Decided by:** Conor
**Decision:** The first APK is a "full test build": main menu, character select (18), you vs AI (1 to 7 opponents, 3 skill levels), and an in-game physics settings screen so the feel can be tuned on the phone. Delivered as one PR covering issues #1 to #12 and #18, as an exception to one-PR-per-issue.

## D-012: Floor paint and capture modes
**Date:** 2026-12-20 · **Status:** Accepted (try it at prototype review, #13) · **Decided by:** Conor (feature), Claude (rules and details)
**Context:** Conor asked for an option where a character's travelled path paints the floor in its colour, with a percentage-covered score, to encourage defensive play and arena capture (#20).
**Decision:** A match option on character select with three settings. OFF (default, unchanged game). PAINT: trails paint the floor, live % per player, knockouts still decide the winner. CAPTURE: as PAINT, plus a match clock; at time up the survivor with the most floor wins. Painting over rival paint takes it. Paint lives in the simulation (`scripts/sim/sim_paint.gd`, a 16 px cell grid stamped every substep), so a server can own it later; `scripts/game/paint_view.gd` only draws it. New tuning values: `paint_width`, `paint_cell_size`, `capture_time` (paint width and capture length are on the settings screen).
**Alternatives considered:** Paint as a pure score with no win condition (kept as PAINT, but alone it would not change how anyone plays). Paint only while a character is fast (more complex, harder to read). Paint fading over time (possible later tuning if the floor fills up too fast).
**Consequences:** Capture adds a second way to win, which changes the game's goal, so it stays an option until Conor decides after playtesting whether it becomes a standard mode. Network sync (M2) will need to send paint changes (cell lists) as well as positions.

## D-013: Neon Foundry removed, Ice Temple added
**Date:** 2026-12-20 · **Status:** Accepted · **Decided by:** Conor
**Context:** Conor didn't like the neon arena and supplied an ice arena.
**Decision:** Neon Foundry (art and layout) is removed. Arenas are now Stone Ruins and Ice Temple (`assets/arenas/arena_03.jpg`). Ice Temple has a solid diamond of ice blocks in the centre and a slippery floor: `floor_grip` 0.7 scales friction and drag (Claude's addition to match the art; set `floor_grip` to 1.0 in `arena_layout.gd` to remove). Arenas carry their own `floor_grip`; aim preview and bots account for it.
**Consequences:** No arena has a bumper now; the bumper code stays, and the "Centre bumper boost" setting is hidden until an arena uses one.

## D-014: Full screen by covering, not letterboxing
**Date:** 2026-12-20 · **Status:** Accepted · **Decided by:** Conor (full screen), Claude (method)
**Decision:** The match camera zooms so the 16:9 arena covers the whole screen on any aspect ratio. On phones wider than 16:9 (S25 Ultra is 19.5:9) a thin strip of the top and bottom wall art is cut off; the playable floor stays fully visible. Android export also has immersive mode and edge-to-edge on (draws under the camera cutout).
**Alternatives considered:** Letterboxing (black side bars, what 0.1.4 did); stretching (distorts circles).

## D-015: Floating joystick for aiming
**Date:** 2026-12-20 · **Status:** Accepted · **Decided by:** Conor
**Decision:** Aiming works as before (pull back, launch goes the opposite way, distance = power), but touching anywhere now spawns a visible joystick under the finger: base ring, knob that follows the finger up to the joystick radius, power arc, launch arrow and %. Drag is measured in screen units, so the joystick is the same size whatever the camera zoom. Default joystick radius 190 (setting "Joystick size", replaces "Drag for full power"), dead-zone 28.
**Consequences:** Settings files now store only values the player changed, with a version number; old saved drag distances are dropped so the new joystick default applies.

## D-016: Audio generated in-house by a script
**Date:** 2026-12-20 · **Status:** Accepted (Conor to judge the sound on the phone) · **Decided by:** Claude (Conor asked for sound effects and music)
**Decision:** Every sound effect and both music loops are synthesised by `tools/audio/generate_audio.py` and committed as Ogg Vorbis in `assets/audio/`. No samples or third-party packs, so there are no licences to track and no attribution needed. Sounds play through "Music" and "SFX" buses with volume settings.
**Alternatives considered:** CC0 packs (e.g. Kenney): good quality, but the download hosts aren't reachable from the build sandbox and each file's licence must be tracked. Can still be swapped in later, file for file, if Conor prefers.
**Consequences:** Changing a sound means editing the script and re-running it. If the generated music isn't good enough, replace the two `music_*.ogg` files with licensed tracks and record them in `assets/audio/CREDITS.md`.

## D-017: Haptics and player-facing feedback rules
**Date:** 2026-12-20 · **Status:** Accepted · **Decided by:** Claude
**Decision:** Vibration (Android `VIBRATE` permission) only for things that happen to you: your launch, your hits, your knockouts, a win, button taps and aim power steps. Other players' collisions only make sound (quieter). The menu backdrop battle makes no sound and no vibration. Requests closer than 60 ms are dropped unless stronger, so a pile-up doesn't buzz constantly.

## D-018: Lifetime player stats on the device
**Date:** 2026-12-20 · **Status:** Accepted · **Decided by:** Claude
**Decision:** Finished matches update a local record per character (matches, wins, KOs, damage, best hit) in `user://stats.cfg`, shown on the main menu and the character stat card. Matches quit from the pause menu don't count. Online accounts and server-side stats are M5.

## D-019: Home screen features your main character
**Date:** 2026-12-20 · **Status:** Accepted · **Decided by:** Conor (asked for it), Claude (rules)
**Decision:** The main menu card shows the character you have played most (ties: more wins), with its matches, wins, KOs and K/D. If a different character has the best K/D, it gets its own line under the stats. A character needs 3 matches before it can be "best K/D". Deaths are now tracked per character (a match where you were knocked out); for records saved before this, deaths start as losses. K/D with no deaths equals the KO count. Before any match is played, the card shows the selected fighter.
**Consequences:** The character select record also shows K/D. This local record is a stand-in until online accounts (M5).

## D-021: Longer matches, no draws, 45 s Capture clock
**Date:** 2026-12-20 · **Status:** Accepted (Conor asked for it; values from simulations) · **Decided by:** Conor (goal), Claude (values)
**Decision:** `damage_scale` 0.5 → 0.25 (health stays 100, exponent 1.5), roughly doubling match length (Normal bots 1v1 ~15 s → ~40 s). Mutual KOs no longer draw: the last player with the most health before going under survives on 1 HP, then most damage dealt, then most knockouts. Capture clock 90 s → 45 s so the floor decides Capture instead of KOs. Evidence and how to re-run: docs/BALANCE.md (`tests/balance_sim.gd`).
**Alternatives considered:** health 200 with the same damage (same result, but the bar no longer reads as a %); lower exponent 1.3 (longer but flattens the reward for clean hard hits); sudden-death or replay for draws (slower, and mutual KOs were 10 to 40% of matches).

## D-020: Economy and progression plan (no pay-to-win)
**Date:** 2026-12-20 · **Status:** Accepted, adjusted by D-023 · **Decided by:** Conor ("7 decisions seem good"), drafted by Claude, issue #29
**Context:** Conor wants to plan Arena Ricochet as a top-grossing PvP game: locked characters (some free, some paid), currency from matches, challenges and purchases, daily challenges, achievements.
**Decision (proposed):** Two currencies (Coins earned, Gems bought). 6 starter characters, 4 from the level road, 8 unlocked with Coins or Gems; no character is ever paid-only. Money buys cosmetics and time only: no upgrade levels, boosts, paid maps/modes or loot boxes. Revenue from a monthly Ricochet Pass ($4.99 / Plus $9.99), a direct-purchase cosmetics shop, Gem packs and a starter pack; rewarded-only ads optional after launch. Daily/weekly challenges, achievements, character mastery, level road and ranked seasons for retention. Full plan in `docs/ECONOMY.md`, including seven open questions for Conor.
**Alternatives considered:** All characters free (cosmetics-only, fairest, less to sell); loot boxes (rejected: Brazil under-18 ban from 2026, Belgium ban, Play odds rules, trust); paid maps (rejected: splits matchmaking).
**Consequences:** Building it needs server accounts (M2) and Play billing (M3); a local no-money trial can come first. Economy stays outside the simulation (D-004); prices and rewards live in data (D-005 idea).

## D-022: Character stats and signature abilities
**Date:** 2026-12-20 · **Status:** Superseded by D-026 · **Decided by:** awaiting Conor
**Context:** Conor asked for a draft of all 18 characters with stats and abilities (#27). Today every character has identical stats.
**Proposal:** See `docs/CHARACTERS.md`. Four stats (Power, Speed, Weight, Toughness), 1 to 5 each, 12 points per character, mapped to damage dealt, launch speed, mass and max health. One signature ability per character on a single ability button that recharges on a 12 to 18 s timer (faster when dealing damage). Abilities never allow a launch before the character stops. All values go in the tuning resource (D-005).
**Alternatives considered:** Stats only, no abilities (simpler, less identity); abilities charged only by hitting (more aggressive, harder for beginners).

## D-023: Economy plan adjusted after checking top games
**Date:** 2026-12-20 · **Status:** Accepted · **Decided by:** Claude, at Conor's request to "check against what top apps would do"
**Context:** Conor approved D-020's seven recommendations and asked for a comparison with top games in the category (Brawl Stars, Clash Royale, Stumble Guys, Pokémon Unite).
**Decision:** Keep D-020, with four changes: (1) free daily Ricochet Drops for the 1st, 3rd and 6th win, odds shown, never sold; (2) no ads at launch; (3) 4 starter characters and 6 from the level road (levels 2, 3, 5, 7, 10, 15) instead of 6 and 4; (4) premium skins 299 / 599 / 999 Gems. Power upgrades, which top games sell, stay out on purpose. Comparison table in `docs/ECONOMY.md` section 14.
**Alternatives considered:** Copying Brawl Stars' power levels (rejected: pay-to-win, see Pokémon Unite backlash).

## D-024: Economy Phase A built on the device
**Date:** 2026-12-20 · **Status:** Accepted · **Decided by:** Conor ("Do it", building Phase A), details by Claude
**Context:** D-020/D-023 approved; Conor asked for the no-real-money version to try on the phone (issue #36).
**Decision:** Coins, Gems (earned from Drops only), levels, character locks, daily and weekly challenges, Ricochet Drops, achievements, mastery and a Coin shop for titles and avatar borders are saved on the device in `user://progress.cfg` by the `PlayerProfile` autoload. Rules live in `PlayerProgress` (pure logic, tested headless) and every number in `EconomyCatalog` (a data script, like `CharacterRoster`). The sim only gained bank-shot and KOs-per-flight counters; it never reads the economy (D-004). Three Coin characters are free to try each week. Anyone who played a character before this update keeps it. Settings has test-only tools (+5,000 Coins, +1 Drop, reset progress).
**Consequences:** Progress is local and can be edited or lost with the app data; it moves to the server with accounts (M2). The test tools must be removed or hidden before a store release.

## D-025: Five arenas, each with a subtle floor feel
**Date:** 2026-12-20 · **Status:** Accepted · **Decided by:** Conor (new arenas, "keep it subtle"), values by Claude
**Context:** Conor supplied three more arenas (#39). Ice Temple already has a slippery floor (D-013).
**Decision:** Arenas are Stone Ruins, Ice Temple, Lava Forge, Desert Temple and Sunken Ruins. Each arena carries `floor_grip` (friction and drag) and a new `wall_bounce_scale` (walls and solid obstacles, not bumpers; capped so bounce stays below 0.98). Lava Forge: walls 1.12x bouncier. Desert Temple: grip 1.15. Sunken Ruins: grip 0.88. Stone Ruins and Ice Temple unchanged. Values live in `arena_layout.gd`; set them to 1.0 to remove a feel.
**Alternatives considered:** No floor feels (less variety); hazards like lava damage or currents (bigger change, belongs with traps in #19).
**Consequences:** Aim preview and bots already read `floor_grip`. The balance sim (`tests/balance_sim.gd`) now runs all five arenas.

## D-026: Character stats and abilities built (supersedes D-022)
**Date:** 2026-12-21 · **Status:** Accepted · **Decided by:** Conor ("Go with all your recommendations"), Claude (numbers)
**Decision:** Build D-022 as drafted with the recommended answers: one round ability button bottom-left (opposite pause, works with a second finger while aiming), per-ability cooldowns that also charge 1 s per 10 damage dealt, abilities start half charged, stats shown on the select card. Stat steps and all ability numbers live in `SimTuning` / `AbilityTuning`; Physics Settings has switches to turn character stats or abilities off.
**Changes from the draft after balance sims (bots, 6 duels per pair and 540 four-player matches per level):** weight and toughness ranges narrowed (mass 0.8 to 1.15, health 85 to 115), speed range widened at the top (up to 1.2x); Champ 4/2/5/1 → 3/2/5/2 and Tide 2/4/3/3 → 3/4/3/2; Robo Repair 18 → 10 HP (22 s); Boom 20 → 14 damage, self-damage 8; Champ slam 2x → 1.5x, wall bonus 15 → 8; Toxic acid 5 → 3.5 dps for 5 s; Blaze burn 4 → 3 dps; Spore heal 3 → 2/s; Volt chain 8 → 10; Saw grind 10 → 14 dps; Dash and Void cooldowns 8 s; Tide current stronger, 12 s.
**Consequences:** Duel win rates 37 to 71% (Normal bots), 37 to 67% (Hard); four-player 10 to 37%. Watch Boom (duels), Tide (crowds) and Champ in playtests. Bots under-use speed and mobility, so human play will shift these.

## D-027: Second wave of 18 characters (Fang to Shark)
**Date:** 2026-12-21 · **Status:** Accepted · **Decided by:** Conor (sent the art: "18 more characters"), Claude (stats, abilities, unlock placement)
**Decision:** Add Fang, Steam, Pharaoh, Storm, Thorn, Disco, Draco, Jester, Candy, Shogun, Alien, Knight, Hive, Chilli, Wizard, Biker, Target and Shark in the same system as D-026: 12 stat points each and one new signature ability each (none copies a first-wave ability; full list in `docs/CHARACTERS.md`). Unlocks: 6 join the level road (Candy 12, Knight 18, Storm 21, Thorn 24, Pharaoh 27, Hive 30), 12 are Coin unlocks (Rare: Fang, Jester, Chilli, Target; Epic: Steam, Disco, Alien, Biker; Legendary: Draco, Shogun, Wizard, Shark). The select grid scrolls (3 rows visible).
**Consequences:** Collecting all 36 takes a regular player about 6 months (docs/ECONOMY.md). Balance tuned with the 36-character sim; numbers in `AbilityTuning`. Conor can move any character between groups or swap an ability.

## D-028: Every ability is loud on screen, in sound and in the hand
**Date:** 2026-12-21 · **Status:** Accepted · **Decided by:** Conor ("They need to look super obvious they're used"), Claude (how)
**Decision:** A new presentation layer, `AbilityFx` (`scripts/game/ability_fx.gd`), gives all 36 abilities: a big name callout and burst when used (armed ones also say "ARMED: LAUNCH TO USE" and shout again on launch, e.g. the bull's "CHARGE!"), a glowing aura, spinning ring and a themed particle stream for as long as the ability is live, speed lines on armed launches, finisher callouts when an ability lands (TRAMPLED!, FROZEN!, ZAPPED!, CRITICAL!...), screen shake, and a freeze-frame plus colour flash for your own. Toxic leaks puddles of toxic waste while its pool is down; the bull charges behind blazing horns and a bow wave and the phone rumbles the whole way. 13 new synthesised sounds (`ab_*`, from `tools/audio/generate_audio.py` with their own random seed) and new haptics (double thump on use, rumble during charges). Colours, particle type and sound per character live in `AbilityFx.STYLES`.
**Consequences:** Presentation only (D-004): the simulation just emits three extra effect signals (iaido, ambush, overpressure), no gameplay numbers changed. Shadow's Vanish shows no aura or launch callout to opponents. Visual check: `godot --path . -- --ability-tour --shots=DIR` screenshots every ability.

## D-029: Three-step match setup and a camera that shows the whole floor
**Date:** 2026-12-21 · **Status:** Accepted · **Decided by:** Conor (asked for a series of screens, roster fixes, and the old fit back "slightly"), Claude (layout)
**Decision:** PLAY opens MODE → FIGHTER → ARENA, each step remembering the last choice (like Brawl Stars and Stumble Guys, where the last setup is kept so starting again is one tap per step). Match options moved off the character screen. The match camera (refines D-014) still zooms towards "cover", but never so far that the playable floor plus `camera_edge_margin` (24 world units, tuning) is cut off at the top or bottom; on phones wider than about 2:1 that leaves thin side strips, filled with a darker enlarged copy of the arena art.
**Alternatives considered:** One lobby screen with a mode button next to PLAY (fewer taps, but hides the arena choice); full letterboxing (black bars).
**Consequences:** The results screen's CHARACTERS button opens the FIGHTER step. If online matchmaking arrives, the ARENA step becomes a map vote or rotation.

## D-030: Toxic leaks real toxic waste, and every special gets a signature look
**Date:** 2026-12-21 · **Status:** Accepted · **Decided by:** Conor ("Toxic to leak toxic waste", "all characters having fully implemented specials"), Claude (numbers, looks)
**Decision:** Toxic's Acid Pool becomes **Toxic Leak**: the pool as before, plus 4 s of leaking, where moving drops acid puddles (radius 62, 2.5 s, 1.5 damage/s, slow like the pool; overlapping puddles don't stack). Numbers in `AbilityTuning` (leak_*). On top of D-028, every character now has a bold signature shape drawn while its special is live (`sig` in `AbilityFx.STYLES`): horns, jets, armour plates, lightning arcs, flame crowns, ice spikes, drips, vortex, orbiting icons, floor cracks or a target reticle. One-shot specials keep their glow for 1.5 s.
**Consequences:** One gameplay change (Toxic); everything else is presentation. Toxic duel win rate vs all 35 others (bots, 105 duels): 39% without the leak, 60% at 5 s / 3 dmg, 48% at the shipped 4 s / 1.5 dmg / 2.5 s puddles.

## D-031: Every ability button works whenever it is charged
**Date:** 2026-12-21 · **Status:** Accepted · **Decided by:** Conor ("Some dont activate whilst still"), Claude (how)
**Decision:** No more dead taps. Armed-launch abilities tapped mid-flight power up the current flight; mid-flight abilities (Nitro, Blink, Swerve) tapped while stopped are queued and go off the moment you launch. The button never shows STOP or WAIT, only a countdown, GO or ARMED. Your own ability also flashes its name in big letters at the centre of the screen.
**Consequences:** Select-screen trigger labels now read POWERS YOUR LAUNCH / BOOST IN FLIGHT / ANY TIME. Bots keep their old timing rules.

## D-032: Mode cards show a live mini-battle and say how you win
**Date:** 2026-12-21 · **Status:** Accepted · **Decided by:** Conor (mode screen "underwhelming", wanted battle examples), Claude (content)
**Decision:** Each mode card plays a looping scripted mini-battle (`ModePreview`, presentation only) and has one bold WIN line: Elimination (launch, smash, KO, crown; "WIN: LAST ONE STANDING"), Paint Brawl (two trails with live %, then a KO beats the paint leader; "WIN: LAST ONE STANDING"), Capture (tiles claimed against a 45 s clock, light hits, nobody KO'd, biggest colour wins; "WIN: MOST FLOOR AT 0:45"). The fighter card is back to a fixed 620 px width.
**Consequences:** The previews make it plain that Paint Brawl wins the same way as Elimination. Whether to keep, rework or drop it is an open question for Conor.

## D-033: Two modes, Capture with low damage, live mode windows
**Date:** 2026-12-21 · **Status:** Accepted · **Decided by:** Conor (drop Paint Brawl, low-damage Capture where KOs only come near the clock, live arena windows with transitions), Claude (numbers, layout)
**Decision:** The menus offer two modes: Elimination and Capture. Paint Brawl is dropped for now (code kept; old saved settings fall back to Elimination). Capture keeps its 45 s clock and floor win, and all damage is multiplied by `capture_damage` = 0.5 (SimWorld.start_capture; Conor asked for a round 50% after trying 45%), so a skilled KO-only player beats the clock in about 2 of 3 1v1s and 1 in 4 games against three rivals (docs/BALANCE.md). The live window has rounded corners with its glowing border drawn in front. The mode screen shows each mode as a live bot match in a 16:9 window that flies in and out of the glowing mode buttons. Supersedes the mini-battle cards of D-032.
**Consequences:** A third mode, if wanted, should have its own way to win.

## D-034: Tuning sub-resources are never null; reproduce device bugs on the exported build
**Status:** Accepted · **Date:** 2026-12-21 · **By:** Claude

The Android export loaded `default_tuning.tres` with `abilities = null` (the editor and tests filled in the script default, so nothing caught it). On phones every cooldown fell back to 15 s and most INSTANT abilities, Toxic first, crashed before their effect. `SimTuning.abilities` now has a setter that replaces null with a fresh `AbilityTuning`, and `SimWorld` guards it too. When Conor reports something that can't be reproduced in the editor, unzip the APK and run its `assets/` folder with the same Godot version (`--path <assets> -- --ability-tour`, tests copied in) before guessing.


## D-035: Conor's painted art replaces the placeholder UI art
**Date:** 2026-12-21 · **Status:** Accepted · **Decided by:** Conor ("use everything to create an epic upgrade", art batches 1 to 4), Claude (where each piece goes, layout)
**Decision:** Conor's art is cut into `assets/abilities/` (36 round ability icons, 256 px), `assets/poses/` (36 full-body poses, up to 1100 px tall, lossy WebP import with mipmaps), `assets/portraits/` (head-and-shoulders crops of the poses) and `assets/ui/` (logo, splash, key art, coin, gem, star, trophy, lock, closed/open drop chest, button, panel, blue/purple/gold frames). `GameArt` is the only place that knows the paths and falls back to the old token art. The in-arena tokens stay as they are (they read well top-down). Character select becomes a three-part showcase: `HeroStage` (pose in a spotlight with turning rays, floor rings, sparks, swipe-out/slam-in with a flash), the fighter card on the painted panel with the ability icon, and a portrait roster with padlocks. The painted button is used for every gold primary button; the app icon and boot splash use Conor's icon and key art with the logo. Avatar borders show as painted frames (steel/ice/ricochet = blue, neon/collector = purple, the rest = gold, tinted by the border colour).
**Consequences:** The APK grows by about 15 MB (portraits, icons and UI art use lossy WebP; the key art itself is kept out of the APK and only appears inside the boot splash). Conor's 9 floor objects (traps) are not used yet. Adaptive (shaped) Android icons are not set up, so the launcher shows the square icon.

## D-036: Seamless edges on wide phones, buttons over the arena, elite results screen
**Date:** 2026-12-21 · **Status:** Accepted · **Decided by:** Conor (side strips noticeable on his 20:9 S25 Ultra; "make the victory screen look more elite"), Claude (how)
**Decision:** The darker, enlarged copy of the arena art behind the side strips is replaced by mirrored copies of the art's outer 30% on the left and right, so the walls continue with no seam (the darker copy stays far behind, for tablets). The ability button, pause button and Capture clock follow the arena art's screen edge (`Match.arena_screen_rect`), so they never sit over the strips. The results screen follows the pattern of the big mobile PvP games: a slanted headline ribbon, the top three full-body on lit podium blocks (spotlights, medals, trophy on the winner, YOU and MVP tags), a SUMMARY tab (your placement medal, fighter, big count-up stat tiles, MVP, awards) and a SCOREBOARD tab (full standings), rewards underneath, confetti on a win. MVP = damage + 30 per KO (+ 300 × floor share in Capture). Supersedes the side-strip part of D-029.
**Consequences:** Presentation only; the simulation is unchanged.

## D-037: Online multiplayer architecture (M2 groundwork)
**Date:** 2026-12-21 · **Status:** Accepted · **Decided by:** Conor (approved starting online groundwork; hosting account later), Claude (how)
**Decision:** Server-authoritative, one Godot project. The server is the same project run headless (`-- --server`, or the exported "Linux Server" pack on the stock Godot 4.8 binary). Transport is ENet over UDP (port 7777) using raw packets (`var_to_bytes` arrays, objects never decoded), not RPCs, so client and server need no matching scene trees. `NetRoom` owns the authoritative `SimWorld` and bots, steps it at 60 Hz, and sends snapshots (every 3 ticks, unreliable) plus events, Capture paint changes and the final result (reliable). Phones send only hello/lobby commands, launches (direction + power, clamped) and ability presses. `NetMirror` keeps a never-stepped `SimWorld` on the phone, draws it 100 ms behind the newest snapshot with interpolation, and replays server events on the world's normal signals, so `Match` and all views are unchanged. ONLINE opens its own fighter select (the normal roster screen with CONFIRM) before the lobby, and the lobby can reopen it; a fighter change in a room is sent to the server. Lobby: quick match per mode (starts at 4 players or after 8 s, bots fill to 4 seats), private rooms with 5-character codes (no 0/O/1/I), host picks bots and starts. A player who drops is replaced by a bot. Online uses default tuning only. "Host on this phone" runs the server inside the app for Wi-Fi play and testing before hosting exists. Basic protection now: protocol version check, packet size limit, per-phone command rate limit, input validation.
**Consequences:** No hosting cost until Conor creates a provider account (docs/ONLINE.md). Launches online feel about one round trip + 100 ms later than offline; own-fighter prediction is the next step if that feels slow on mobile data. Not yet encrypted (ENet DTLS or a TLS relay needed before accounts or purchases go online). The Android app now has the INTERNET permission. Every CI run plays a real two-phone match over UDP (`tools/net/smoke_test.sh`) and releases include the server pack.

## D-038: First-launch tutorial match
**Date:** 2026-12-21 · **Status:** Accepted · **Decided by:** Conor ("need a tutorial match on first load of game"), Claude (steps and rules)
**Decision:** On first launch (no `tutorial_done` in `user://settings.cfg`) the app opens a tutorial `Match` (`Match.tutorial`) instead of the menu: Stone Ruins, the player's fighter at the bottom-left spawn and one practice DUMMY (Robo, or Rammer if the player is Robo) at the bottom-middle, Elimination. `TutorialSteps` (pure rules, tested) holds five steps, each finished by one event: launch → wall bounce at 250+ speed from a launch made in that step → 3+ damage dealt → ability used (left out when abilities are off) → win. `TutorialCoach` shows the card, the ghost-finger and ring pointers, and sets up each step (ability charged for step 4; at step 5 the dummy starts thinking, on Easy, with at most half health). The player is topped up to 70% health below 35%, so the tutorial can't be lost. It plays on a copy of the tuning (Easy bot, abilities on) and records no stats or progress. Finishing, skipping or leaving marks it seen; Settings → HOW TO PLAY → PLAY TUTORIAL replays it. The `--tutorial` command-line flag forces it (for tours).
**Consequences:** Existing installs see the tutorial once too. Two small presentation hooks in `Match` (`tutorial`, `bots_active`) and `MatchHud` (`ability_button_rect`, hint hidden in the tutorial). Online play (D-037) is not affected.

## D-039: Round 2 art: borders, rarity cards, painted buttons, results and HUD art, spawn pads
**Date:** 2026-12-21 · **Status:** Accepted · **Decided by:** Conor (painted all 32 pieces from the art brief's Round 2 list, "combine it all"), Claude (where each piece goes)
**Decision:** Conor's round 2 art is cut by `tools/art/import_round2.py` into `assets/ui/borders` (11 avatar borders, 512 px; Mastery is lightened to white and tinted with the character's accent in code), `assets/ui/cards` (Starter/Road/Rare/Epic/Legendary card frames), `assets/ui/results` (gold/silver/bronze podiums, 3 medals, victory/defeat banners, MVP tag), `assets/ui` (dark and green buttons, price pill, window frame, HUD card, ability ring, health bar frame) and `assets/props` (18 floor objects). `GameArt` stays the only place with paths: `frame_for_border` now maps each border cosmetic to its own art (`border_none` = Classic, `border_wall` = Ricochet, `m8_*` = Mastery), `avatar()` builds portrait + border, `card_frame(rarity)`, `results_art()`, `prop()`, `slice()` (9-slice with optional downscale for small widgets). Uses: theme buttons are the dark glass button, pressed/toggled ones the orange button; green call-to-action buttons use the green art; roster tiles use the rarity card frame and the price pill; shop border previews and the menu fighter card show the real border; results use the banner art, painted podiums with medals/trophy, the medal for your placing and the MVP ribbon; the HUD player chips use the HUD card and health bar frame, tokens use the health bar frame, the ability button sits in the metal ring; the live mode window uses the riveted frame. Each arena gets its own painted pad under every spawn point (Stone/Ice/Desert/Sunken pads, the lava rune circle). Crates, blocks, urns, crystals, the vine/gear/vortex pads wait for traps (issue #19). All large art imports lossy WebP with mipmaps.
**Consequences:** Every piece falls back to the old code-drawn look if its file is missing. APK grows by about 3 MB.

## D-040: Emotes, HUD over the walls, a real loading screen, developer tools hidden
**Date:** 2026-12-21 · **Status:** Accepted · **Decided by:** Conor ("Do everything", emote sheets, title screen notes, brighter aim line), Claude (how)
**Decision:**
- **Emotes:** six per fighter, free for everyone, cut by `tools/art/import_emotes.py` into `assets/emotes/<id>.webp` (3x2 sheet; order in `Emotes`). `EmoteBank` (pure, tested) owns the 2.5 s wait and the bots' reactions; the offline match and `NetRoom` both use it, so online the server decides. `NetProtocol.VERSION` is 2. Fixed faces only, no typed chat, so there is nothing to moderate. Settings can hide them.
- **HUD (refines D-014, D-029):** the left and right walls are never playable, so when they are at least 146 px wide the chips, clock, pause, ability and emote buttons live there. Narrower screens keep the top row. Round buttons fade when a fighter is under them.
- **Startup:** boot splash uses Cover, followed by `LoadingScreen` with the same picture, at least 3 s, while menu art loads on a thread.
- **Online with no server address:** the phone hosts automatically and the screen says worldwide servers are not open yet. The address lives in WI-FI PLAY.
- **Drops:** three taps to open. The prize is rolled when it opens; taps change nothing, and the odds are shown first (D-020, D-023 unchanged).
- **Fighter of the day:** one unowned Coin fighter, same price as always, no discount or countdown pressure.
- **Developer tools:** physics sliders and test tools need 7 taps on the version number in Settings. They must still be removed for the store release (D-024).
**Consequences:** Phones on older builds cannot join newer ones (version check). Emote art adds about 6 MB. The tuning resource is unchanged.

## D-041: Tokens stay curling stones, expressions wait for new art; podium fighters stand by body, not picture
**Date:** 2026-12-22 · **Status:** Accepted · **Decided by:** Conor (no full-body fighters in the arena; tokens will react to what happens, but "shouldn't change yet as I'll get new token art"; victory screen notes), Claude (how)
**Decision:**
- The arena keeps the round tokens exactly as painted for now.
- `TokenFace` (pure, tested) already picks an expression: angry when aiming or launching, laugh after winning a hit or the match, shock when hit or knocked out, cry below 30% health. It shows nothing until `assets/token_faces/<id>.webp` exists. A version cut from the emote sheets was tried in test builds 0.1.75 and 0.1.76 and taken out; `tools/art/make_token_faces.py` can recreate it.
- It is presentation only (D-004): nothing in the simulation or network protocol changed.
- `CharacterRoster.POSE_ANCHORS` holds where each pose stands (body centre, soles). The podium and `HeroStage` use it. New pose art needs a new anchor.
**Consequences:** When Conor's token art arrives, the disc layout in `TokenView` may need adapting to it.

## D-042: Ranks by Trophies and the free season pass, on the device
**Date:** 2026-12-22 · **Status:** Accepted · **Decided by:** Conor ("Ranks and season pass is great addition. We should add"), Claude (numbers and rules)
**Decision:**
- **Numbers live in `SeasonCatalog`**, state and rules in `PlayerProgress` (pure, tested). The simulation knows nothing about them (D-004).
- **Seasons:** 30 days each, season 1 began 2026-12-21. A season only ever moves forwards, so changing the phone's clock back does nothing.
- **Trophies:** the top half of a match gains, the bottom half loses. A win pays 8 in a 1v1 up to 20 with 8 fighters; Easy bots pay half, Hard bots a quarter more. Losses grow with rank and are zero in Bronze. You can't fall out of a rank during a season. Private rooms don't count. Leaving a live match counts as last place (the pause menu says so); leaving after a knockout counts your real place.
- **Ranks:** Bronze, Silver, Gold, Platinum, Diamond, Champion. Coins the first time you reach each one, Coins at season end for your best rank, and a dated title from Gold up. Trophies above 300 are halved for the next season.
- **Season pass:** 50 tiers filled by the same XP as the account level, free rewards claimed by tapping. Anything unclaimed is handed over when the season ends. After tier 50, 500 Coins every 3,000 XP.
- **Paid track:** shown locked as "planned", with no price and no way to buy. It never contains Drops (a paid Drop is a loot box, D-020).
- **No leaderboard yet.** Ranks are saved on the phone and the RANK page says so; no invented players.
**Consequences:** Trophies are earned mostly against bots and can be edited on the phone, so they must restart (or be re-checked) when accounts move to a server. The season border reuses the white mastery border with a tint until Conor paints one. `NetRoom` now tells phones whether a match is a quick match; the protocol version is unchanged.

## D-044: Arena traps made from the painted floor objects
**Date:** 2026-12-22 · **Status:** Proposed · **Decided by:** Conor asked for the thinking (traps "need some thought and possibly broken versions"); plan by Claude, waiting for Conor
**Context:** 13 of the 18 floor objects from round 2 (D-039) are unused. Issue #19 also holds nine older sci-fi traps.
**Decision:** Two or three trap types per arena, as listed in [TRAPS.md](TRAPS.md): breakable crates, blocks, urns and chests, bouncing crystals, a sliding frozen crate, a bursting ember crate, magma plates, gear springs, scarab tablets, vines and paired vortex pads. Hit speed decides whether things break, breaking gives ability charge, traps never knock anyone out, and nothing is random. The five spawn pads keep their job. The sci-fi traps wait for a future industrial arena.
**Alternatives considered:** Using the sci-fi traps now (clashes with the temple arenas); health or random power-up drops from crates (luck decides matches); traps that can KO (takes the win away from players).
**Consequences:** 17 new art pieces on two sheets. Trap state must be synced online. D-040 to D-043 are used by work in other open branches.

## D-043: Instant launches, reconnect, encryption and server capacity
**Date:** 2026-12-22 · **Status:** Accepted (hosting provider: Proposed) · **Decided by:** Conor (asked for online work that needs no server account), Claude (how)
**Decision:**
- **Instant launches:** `NetPredictor` runs your own flight on the phone in a private `SimWorld` and plays it at 60 to 100% speed until the server's flight has caught up. Every snapshot corrects it. Hits, damage and KOs are never predicted; the body waits at the contact point. The server answers a launch it can't allow with `S_REFUSED` and the body slides back. Chosen over full rollback of all fighters, which would show hits that then un-happen.
- **Reconnect:** each phone gets a random 128-bit ticket in the welcome. A phone lost mid-match keeps its seat while a bot plays, and gets the whole match state back when it returns with the ticket, even if the server hasn't noticed the old connection is dead. The phone retries for 45 s and saves the ticket, so closing the app also works (3 minutes). A match with nobody connected closes after 60 s. LEAVE MATCH gives the seat up.
- **Encryption:** DTLS always on. Internet servers must match the certificate shipped in the app (or a public certificate authority until one is shipped). Wi-Fi hosts are encrypted but not verified. No unencrypted fallback.
- **Protection:** 30 packets a second per phone, 5 s to say hello, a "server full" message.
- **Capacity:** rooms run on all cores; wall checks skip walls out of reach and bodies that haven't moved (24 seeded matches gave bit-identical results, so balance is unchanged). Default limit 100 players per server, 16 when a phone hosts. Measurements in docs/ONLINE.md.
- **Hosting (Proposed):** OVHcloud VPS-1, UK. Conor to confirm and buy.
**Consequences:** `NetProtocol.VERSION` is 3; older builds can't connect. The server's private key must be backed up and never committed. Ability presses still take a round trip. In Capture your own paint appears just behind you during the catch-up. CI's two-phone match now runs through a 120 ms lossy connection and cuts one phone off for 9 seconds.

## D-045: First five traps built, D-044 approved to start
**Date:** 2026-12-22 · **Status:** Accepted · **Decided by:** Conor (chose "Build those five now"), details by Claude
**Decision:** Vine pads, gear springs, scarab tablets, vortex pads and bouncing crystals are in, one type per arena, two of each. Traps are on by default, with a TRAPS button on the arena step; online matches always have them and the tutorial never does. Pads react only when a moving token rolls onto them. Gear and crystal boosts stop at a full-power launch. Vines multiply grip by 4, gears rest 3 s, vortexes close for 2 s.
**Alternatives considered:** Waiting for the breakable art (nothing to play yet); letting people switch traps off online (splits quick match).
**Consequences:** Network protocol version 4. Bots aim through open vortexes, hit harder across vines and see solid traps, but don't seek out gears. Match length moved by a few seconds in most setups; Ice Temple 1v1 grew most, from 36 s to 46 s (docs/BALANCE.md).

## D-046: Steady power, sweeping, no hiding, Twin Shrines
**Date:** 2026-12-22 · **Status:** Accepted · **Decided by:** Conor ("1 to 4 should be built in. Make sweeping easy to understand and use", plus a big effect round your own token at the countdown), numbers by Claude
**Context:** [GAMEPLAY_REVIEW.md](GAMEPLAY_REVIEW.md) found that launching fast beat aiming well. Conor loses mainly when knocked around and unable to answer, so the fix must not make that worse.
**Decision:**
- **Steady power:** a launch does 20% damage straight after stopping, 100% after 1 s at rest. Only your own launch spends it.
- **Recovery:** a knocked token grips twice as hard and settles at half speed while sliding, so being hit costs less time than before.
- **Sweeping:** one hold button for the other thumb; up to 0.8 s per launch at a tenth of the floor grip. It never needs the aiming thumb.
- **Hiding:** after 8 s without launching, 6 health a second. Trophies only go up if you dealt 25 damage, knocked someone out or painted 10% of the floor.
- **Damage scale** 0.25 to 0.2, to keep match length. Flat ability damage was trimmed to match, weak abilities got damage or arrive settled. Volt's bolt works in duels.
- **Arena:** Twin Shrines, open in the middle.
- **Countdown:** the arena dims around a light on your own token.
**Alternatives considered:** A minimum wait before launching (feels like lag); steady power without recovery (a full-strength answer after a knock took about 2.6 s instead of 1); swiping to sweep (fights the aiming thumb).
**Consequences:** Network protocol version 5. Every number is in `SimTuning` and `AbilityTuning`; the hidden test tools can switch each rule off. Results in [BALANCE.md](BALANCE.md).

## D-047: No sweeping, even start zones, simpler arenas
**Date:** 2026-12-22 · **Status:** Accepted, supersedes the sweeping, vine and tablet parts of D-046 and D-045, and the spawn pads of D-039 · **Decided by:** Conor after playing 0.1.81; numbers by Claude
**Context:** Conor was not sure about sweeping, found the arenas too complicated (including floor circles that do nothing), and asked for symmetrical, evenly parted start zones and a countdown that lightens to normal by "1". The one-second wait felt okay and stays.
**Decision:**
- **Sweeping is gone** everywhere: button, sound, lesson, bots and network message.
- **Countdown:** dark at 3, fading steadily, normal view when the count shows 1.
- **Start zones:** 2 west and east; 4 add north and south; 8 add one between each. 3, 5, 6 and 7 are mirrored left and right and as evenly parted as the arena allows. Shuffled every match, the same online.
- **Arenas:** solid cover plus one mirrored pair of the same power-up. The spawn pads are gone. Vines heal instead of slowing, and tablets make the flight hit harder, so every object on the floor is worth going for.
- **Bots** no longer always pick the same target or wall when two are equally good; it made one start zone win too often.
- **Online:** when you are knocked away just as you launch, your token now slides to the right place instead of jumping.
**Alternatives considered:** A close 3-player triangle, which is more even in distance, but the north start won 42% to 45% of bot matches; the wide one gives 36%.
**Consequences:** Network protocol version 6. The carved rings in Stone Ruins, Ice Temple and Lava Forge are part of the paintings, so they stay until Conor repaints those floors (prompt in the art brief). Results in [BALANCE.md](BALANCE.md).

## D-048: Tokens use Conor's six-face art
**Date:** 2026-12-22 · **Status:** Accepted (the art part of D-041 is done) · **Decided by:** Conor ("Lock them in", with sheets for all 36 fighters), Claude (how)
**Decision:**
- Each fighter has `assets/token_faces/<id>.webp`, a strip of six whole tokens cut from the sheets by `tools/art/import_token_sheets.py`.
- Every fighter is scaled so its painted round body matches its hit circle. Horns, spikes and fuses stick out past it and are only decoration.
- The ring spins while the middle stays upright. Spore, Draco, Jester, Shogun, Knight, Chilli and Biker spin as one piece, because a hat, sword or handlebar crosses the rim (`TokenFace.SPINS_WHOLE`).
- The health cards at the side show the new tokens too.
**Alternatives considered:** Spinning every token whole (faces unreadable while sliding); never spinning (loses the feel of a sliding stone).
**Consequences:** Presentation only, nothing in the simulation or network protocol. Adds about 5 MB. The old single tokens in `assets/characters` stay as a fallback.

## D-049: Brassworks arena, painted badges and app icon
**Date:** 2026-12-22 · **Status:** Accepted, supersedes the drawn rank shields of D-042 and the generated Twin Shrines floor of D-046 · **Decided by:** Conor (painted the art; "the gears are just art on the floor, they do nothing"), Claude (name, start zones, power-up, where each piece goes)
**Decision:**
- **Brassworks** is the seventh arena: rounded corners and a solid block at top and bottom centre. The painted gears are floor. Its power-up is a pair of linked vortexes in the hubs of the two big gears; speed gears would look like the painted ones that do nothing.
- **Its own start zones,** because the blocks stand where the usual north and south starts are. 2: west and east. 4: one in each quarter. 8: two rows of four. All mirrored and as evenly parted as the rest (D-047).
- **Twin Shrines** uses Conor's painted floor, traced to the same collision shape as before.
- **Badges:** the six rank badges replace the drawn shield, with the division pips on a small plate below. Platinum is tinted teal, because it looked like Silver when small. Each achievement has its own badge, dark until the first tier.
- **Season 1 border** is painted; later seasons use the tinted frame until they get their own (`border_season_<n>.png`).
- **Matchmaking background** is behind every online screen.
- **App icon** is a layered Android icon, plus a one-colour version for phones that tint icons.
**Alternatives considered:** Speed gears in Brassworks (see above); starts at north and south below the blocks (only 400 apart, facing each other).
**Consequences:** Network protocol version 7. Everything was cut by `tools/art/import_round3.py`. The two new floors use lossy import, about 0.6 MB each instead of 3.

## D-050: Two breakables per arena, simplified from the trap plan
**Date:** 2026-12-22 · **Status:** Accepted · **Decided by:** Conor (sent the two art sheets, "We good to build now?"), rules and numbers by Claude
**Context:** The plan in D-044 had up to six breakable objects per arena with different rules each. Conor has since asked for simpler arenas (D-047).
**Decision:**
- **Two per arena**, on opposite sides, the same when the arena is turned upside down. Crates in Stone Ruins, Ice Temple (frozen) and Lava Forge (ember), chests in Sunken Ruins, urns in Desert Temple and Twin Shrines.
- **One rule everywhere:** a solid hit (700 px/s head-on) cracks it, the next breaks it; a near full-power hit (1800) goes straight through. Urns break on the first solid hit. The breaker keeps 70% of its speed and gets 25% ability charge; in Capture it also gets a paint splash.
- **One twist:** ember crates push everyone else nearby away, without damage.
- The pieces fade after a second and nothing grows back, so arenas open up as the match goes on.
- Gold marks round it while aiming mean "this shot breaks it".
- Bots shoot hard at a crate that is in their way.
**Alternatives considered:** Four per arena, which mirrors left and right as well (too busy next to the power-ups); regrowing or sliding crates, a fuse, and slowing sand patches (more rules to learn).
**Consequences:** Network protocol version 7; damage travels in the snapshot flags, so rejoining phones get it too. Cracked blocks, broken crystals, the cooled lava pad and the sand patch are painted but unused; `tools/art/import_trap_sheets.py ... all` cuts them when wanted. Brassworks (D-049) has no entry in `ArenaLayout.BREAKABLES`, so it has none. Results in [BALANCE.md](BALANCE.md).

## D-051: Title screen built around your fighter
**Date:** 2026-12-22 · **Status:** Accepted, supersedes the title screen part of D-040 · **Decided by:** Conor (the middle is too empty, bring things in, look at top apps), Claude (how)
**Context:** Everything sat in two groups at the sides with an empty arena between them, and the fighter was a small card near the right edge. Brawl Stars and Free Fire both put the player's character in the centre, the profile top left, and the shop on the left; their play button is the largest thing at the bottom.
**Decision:**
- Your main (D-019) stands full size in the middle, and tapping it opens the fighter select.
- PLAY is the biggest button, bottom right where the right thumb rests, with PLAY ONLINE above it. The logo, daily challenges, SHOP and PROGRESS are on the left.
- The layout is at most 1,960 units wide, so wide phones get space at the sides instead of a gap in the middle.
- The battle behind is darker, and a shade under the top bar keeps names and health bars from showing through the Coins.
**Alternatives considered:** Only moving the two groups closer together (still nothing to look at in the middle); PLAY in the centre under the fighter (covers the art, further from the thumb).
**Consequences:** Presentation only. `--ui-tour --screens=home` shows differently shaped fighters and checks that taps land.

## D-052: Title screen from Conor's mock-up, with one BATTLE! button
**Date:** 2026-12-22 · **Status:** Accepted, supersedes the layout of D-051 and the home screen part of D-019 · **Decided by:** Conor (mock-up, brief, and ONLINE as the default), Claude (details)
**Decision:**
- One big BATTLE! button with SOLO, ONLINE and PRIVATE MATCH under it. ONLINE is the default; the last choice is remembered.
- SOLO starts at once with the last mode, arena and bots, shown on a line under the picker; tapping that line opens the match setup. ONLINE goes straight into the quick match queue. PRIVATE MATCH opens the rooms.
- Until there is a public server, ONLINE says so on the screen and bots fill the match after the usual 8 seconds.
- The big fighter is the selected one, not the most played, so changing fighter shows at once. The room's light takes that fighter's colour.
- Tab bar: HOME, HEROES (the roster, straight back to the title screen), MISSIONS (challenges), SHOP, PROGRESS (level road). The red number on MISSIONS is Drops waiting.
- Finished daily challenges fold down to a count. CLAIM shows only when season rewards are really waiting. The mock-up's "+100 next milestone" is replaced by real progress: the weekly bonus and the next season reward.
- The live bot battle behind the title screen is gone: a standing fighter needs a room seen from the front.
**Alternatives considered:** SOLO as the default until a server exists (Conor prefers the finished behaviour now); keeping the three setup steps before every solo match (slower to start).
**Consequences:** The live battle no longer runs behind the menu. `--ui-tour --screens=home,taps` shows the screen and presses every button.

## D-053: Conor's painted title screen art, fighter on the room's own circle
**Date:** 2026-12-22 · **Status:** Accepted · **Decided by:** Conor (art, and that the platform's angle does not match the room), Claude (how)
**Decision:**
- The painted room, blank BATTLE! plate and six silver icons are in the game, cut by `tools/art/import_lobby.py`.
- The separate stone platform is left out. Its top is about 3.5 times wider than tall and the room's floor circle about 5.6 times, so it looked tilted. The fighter stands on the painted circle instead, and its grooves light up in the fighter's colour.
- `LobbyScene` places the picture so the circle is under the fighter on every screen shape, so the top of the banners is cropped on wide phones.
**Alternatives considered:** Squashing the platform to match (its carved sides would look too thin); centring the picture (the fighter stands right of centre, off the circle).
**Consequences:** A new room picture needs its circle, grooves and torch positions updated in `LobbyScene`.

## D-054: Tabs on every main screen, and a painted fighter that moves
**Date:** 2026-12-22 · **Status:** Accepted · **Decided by:** Conor (what to improve), Claude (how)
**Decision:**
- `LobbyTabs` sits in the same place on HOME, HEROES, MISSIONS, SHOP, PROGRESS and the season screen, which lights PROGRESS. Match setup, online rooms, matchmaking, matches and results don't have it, so a stray tap can't leave them.
- MISSIONS and PROGRESS are now separate: MISSIONS holds challenges and Drops; PROGRESS holds the level road, achievements and mastery.
- There is one painted pose per fighter, so `HeroStage` bends that picture as a grid: breathing, weight shift, head sway and a flex every 5.5 seconds. Points at floor level never move, which keeps the feet planted. This is used wherever a fighter stands on a stage.
- On the title screen the chest and head are drawn up to 10% wider than the legs, and the name covers the feet.
**Alternatives considered:** Bobbing the whole picture (that was the floating Conor saw); cutting 36 fighters into jointed parts (needs new art for what is behind each limb).
**Consequences:** Arms can't move on their own. That would need extra poses or layered art. New main screens call `LobbyTabs.attach()`.

## D-055: Fighters breathe by scaling, not bending
**Date:** 2026-12-22 · **Status:** Accepted · **Decided by:** Conor
**Decision:** Replaces the bending in D-054, which looked wrong on a phone. The whole picture grows and shrinks by about 1% from the soles, so the feet stay locked and the head rises and falls slightly. No sway, weight shift or flex.
**Alternatives considered:** Smaller bends (still bends armour and weapons).
**Consequences:** The size, lower position and broader chest from D-054 stay.

## D-056: One reward reveal, and progress saved with a backup
**Date:** 2026-12-22 · **Status:** Proposed (Conor approves with the PR) · **Decided by:** Claude, after a reviewer's reward brief that Conor asked to compare with the game
**Decision:**
- `RewardReveal` shows every new fighter, rank, title and border on a page of its own, then the rest as tiles. SKIP goes to the tiles, so nothing is missed.
- A reward is always paid and saved before it is shown. Big ones wait in `PlayerProgress.unseen` until shown, so leaving early or closing the app can't hide them.
- One season tier that pays only Coins or Gems skips the reveal: they fly straight to the balance (`Purse`).
- The crate plays the big sound only for prizes with odds under 15%, matching the odds on screen.
- `SafeFile` writes a new save beside the old one, reads it back, swaps it in and keeps the previous one as a backup.
- No reward amounts or odds changed.
**Alternatives considered:** A CLAIM button on daily challenges (they pay by themselves, a button only adds a chore); rarity labels on crate prizes (they have no rarity); a full-screen moment for every season tier (there are 50).
**Consequences:** Rewards that need a page are listed in `PlayerProgress.BIG_REWARDS`. Every popup joins the "popup" group and has `handle_back()` for Android's back button. Server-checked rewards still wait for accounts.

## D-057: Accounts made by themselves, moved with a code
**Date:** 2026-12-22 · **Status:** Proposed (Conor approves with the PR) · **Decided by:** Conor (build accounts so progress is saved online), Claude (how)
**Decision:**
- The app makes an account by itself: a random id and a secret key kept on the phone. A 16-character recovery code brings it to a new phone. No name, email or password is asked for or stored.
- Our own server keeps the accounts, one file each, in the same program as the matches but on its own port (7778). It stores keys and codes only as hashes.
- The phone's save stays the working copy, so playing never waits for the server. A save is only taken from a phone that has seen the latest one; otherwise the player picks between the two.
- DELETE ACCOUNT is in the game, as Google Play requires.
- Accounts are off until `AccountProtocol.SERVER` is set. Until then nothing is created or sent.
**Alternatives considered:** Google sign-in now (needs Conor's Google Play or Cloud account; can be added as a second way into the same account); email and password (more personal data, resets to run); Firebase or similar (a second service and bill); merging two saves (can duplicate spent Coins).
**Consequences:** A player who loses both the phone and the code loses the account until Google sign-in exists. The server's accounts folder needs daily backups. Rewards are still worked out on the phone, so a leaderboard and purchases need server-side rewards first (D-020).

## D-058: Release in six stages, each with a test
**Date:** 2026-12-22 · **Status:** Proposed (awaiting Conor) · **Decided by:** Claude, after Conor asked for a full roadmap to release that makes money
**Decision:**
- Stages R1 to R6 in [RELEASE_PLAN.md](RELEASE_PLAN.md), each with its own GitHub milestone. A stage opens when the test before it is passed.
- A small release in two or three countries, for at least two monthly seasons, before Android worldwide. Android first, iPhone after.
- No paid adverts at scale until a new player earns back more than they cost.
**Alternatives considered:** Launching worldwide as soon as the shop works (quicker, but a first impression can't be repeated); both stores at once (twice the store work before we know if players stay).
**Consequences:** Server-side rewards, safety tools and store requirements now come before new content. The dates assume no fixed launch date or budget, because none has been set.

## D-059: Biker, Saw and the 3-player starts evened out
**Date:** 2026-12-22 · **Status:** Accepted · **Decided by:** Conor (fix these), Claude (how and numbers)
**Context:** Biker and Saw won 12 to 15% of 4-player matches (fair is 25%). With 3 players the north start won about half in Desert Temple, and also in Ice Temple, Sunken Ruins and Twin Shrines.
**Decision:**
- **Biker:** each knockout heals 25 and readies Swerve again. A duel ends with the knockout, so duels stay as they were.
- **Saw:** one point moves from Speed to Toughness (4/2/3/3), and Buzzsaw also means 30% less damage taken.
- **3-player starts:** in those four arenas the two southern starts move up, so all three rivals find each other equally soon. Still mirrored. Brassworks moved a little too, with no clear change.
**Alternatives considered:** Shorter cooldowns and stronger abilities (no effect in tests); more Toughness for Biker (would have cost its speed).
**Consequences:** Network protocol version 8. Saw now wins 61% of duels, on the high side. Rammer, Boom, Steam, Shogun and Dash are still weak in 4-player matches and Toxic is strong (about 43%); not touched here. Results in [BALANCE.md](BALANCE.md).

## D-060: Balance, round two
**Date:** 2026-12-22 · **Status:** Accepted · **Decided by:** Claude (easy to undo; follows Conor's yes to D-059)
**Context:** Rammer, Boom, Steam, Shogun and Dash won 12 to 14% of 4-player matches, Toxic 43% (fair is 25%). Tests showed that weak fighters were knocked out early, not hitting too softly.
**Decision:** (stats are Power/Speed/Weight/Toughness, still 12 points)
- **Rammer:** a knockout heals 15 and readies Stampede again, like Biker.
- **Boom:** 4/3/2/3. Detonate reaches wider (280, was 210) for less damage (8, was 11), and every rival caught after the first gives 10 health back.
- **Steam:** 3/4/2/3, and 15% less damage taken during an Overpressure flight.
- **Shogun:** 4/3/2/3.
- **Dash:** 2/4/2/4, and a Nitro flight hits 40% harder.
- **Toxic:** 2/3/3/4.
**Alternatives considered:** Weaker acid for Toxic (hardly changed 4-player wins, lost duels); Stampede through every rival and less damage taken (too strong in duels).
**Consequences:** Network protocol version 9. Dash still loses most duels. Frost and Shadow are now the weakest in 4-player matches, Target and Gravity the strongest; differences that small should be judged by people playing. Results in [BALANCE.md](BALANCE.md).

## D-061: Choose the match before every battle, and a player profile
**Date:** 2026-12-22 · **Status:** Accepted · **Decided by:** Conor (what), Claude (how)
**Context:** BATTLE! started at once with the last settings (D-052), so Conor couldn't see how to pick a hero, arena or mode, or find paint. The top left showed the selected fighter as if it were the player.
**Decision:**
- BATTLE! opens `MatchSetup`, now one page instead of three steps (replaces D-029's steps): mode with its live window, arena, hero, and one start button. It serves solo, quick match and private room. REMATCH still starts straight away.
- Capture is shown as PAINT CAPTURE.
- A quick match takes an arena vote from each player and draws one. Players are only split by mode, so queues stay full.
- The player has a name, avatar, border and title of their own, on a PROFILE screen. Any owned fighter's portrait can be the avatar; free-week fighters can't. Name and avatar are in `PlayerProgress`, so they move with the account. Existing players keep their name and start with their current fighter as avatar; new players are named PLAYER and four digits.
**Alternatives considered:** Starting at once with a mode button beside BATTLE! (one tap fewer, but it is what Conor missed); one queue per arena (would spread few players too thin).
**Consequences:** Network protocol version 10. Other players don't see avatars, borders or titles yet.

## D-062: Other players see your avatar, border and title
**Date:** 2026-12-22 · **Status:** Accepted · **Decided by:** Conor (what), Claude (how)
**Context:** D-061 gave each player an avatar, border and title, but only they could see them. Conor asked for them in the lobbies and on the results.
**Decision:**
- Phones send ids (`PlayerLook`: avatar, border, title) with the hello, and again (`C_PROFILE`) if the profile changes while connected. The server passes them on in the lobby and in the match start message, so a phone that reconnects has them too.
- The server only passes on ids the game knows; anything else becomes the plain look. Nobody can put their own text or pictures on other screens this way.
- Lobby seats and the podium show avatar, border, name and title on one plate (`NamePlate`), with the fighter above. The scoreboard shows them too, plus the fighter played. Bots have no plate, so people and bots are easy to tell apart.
**Alternatives considered:** Showing them during the match (the arena is busy enough); a server check that the player owns each item (needs rewards worked out on the server, which is planned).
**Consequences:** Network protocol version 11. Until rewards are worked out on the server, a changed app could show an item its player hasn't earned. That gives no advantage in a match.

## D-063: Token Tumble, a daily side game
**Date:** 2026-12-22 · **Status:** Accepted · **Decided by:** Conor (what), Claude (name, rules and numbers; easy to change)
**Context:** Conor wanted a side game with our tokens for a daily reward, to mix things up. That kind of game is usually upright, and ours is landscape.
**Decision:**
- A match-three shooter on its side. `TumbleBoard` holds the rules with no nodes or input (as D-004), `TumbleField` draws, `TumbleScreen` has the touch, HUD and results, `TumbleCatalog` has every number.
- Two ways to aim, told apart by where the finger lands: point at the wall, as in other games of this kind, or pull back on the launcher, as in battle.
- The wall and the shots come from the date, so everyone gets the same ones. One fighter from each of six colour groups, so no two look alike.
- Half of new tokens are one that already has a pair waiting, so bad luck rarely decides a go.
- The player's selected fighter is a charged shot. It works the same for every fighter, so owning more gives no advantage.
- Pays once a day: 50 Coins, plus 25 a star. That is about two to three matches' worth, and can't be farmed. No XP, Trophies or challenge progress. Ending a go early after firing counts as finished.
**Alternatives considered:** Turning the phone upright (every other screen is landscape); paying for every go (farming); a countdown clock (the wall already gives the pressure).
**Consequences:** A daily player can earn up to 875 more Coins a week, on top of the roughly 4,800 of a regular player. Nothing online changed.

## D-064: Red dots lead to anything that needs attention
**Date:** 2026-12-22 · **Status:** Accepted · **Decided by:** Conor (what), Claude (which things count)
**Context:** Conor asked for a red dot on anything not completed or waiting to be collected: on the menu, then the right sub-menu, then the item, until it is dealt with.
**Decision:**
- `Attention` (pure rules, tested) says what counts; `RedDot.put()` shows it and updates itself. A tab, its sub-tab and the item ask the same rules, so they can't disagree.
- Counts: today's challenges, today's side game, Drops, season rewards, free fighter picks, and an account that needs a decision or an update.
- Doesn't count: weekly challenges, achievements, levels and mastery (their rewards pay by themselves, and a dot would hardly ever go away), and fighters you can afford (a nudge to spend, not something to collect).
- PROGRESS gets a SEASON button, so the dot on that tab leads somewhere.
**Alternatives considered:** Numbers instead of dots (MISSIONS had one; it can't say whether it counts Drops or challenges).
**Consequences:** Anything new to collect must be added to `Attention`.

## D-065: Reminders planned on the phone
**Date:** 2026-12-22 · **Status:** Accepted · **Decided by:** Conor (notifications, asked for on first install, daily challenge reset), Claude (how, texts and timing)
**Context:** Conor wants notifications like the top games: ask on first install, then a daily reminder that challenges have reset. There is no server yet.
**Decision:**
- The phone plans its own reminders. `ReminderPlan` (pure rules, tested) decides texts and days, the `Reminders` autoload hands them over, and a small Java library (`tools/android/reminders`) sets the alarm and shows them. No Firebase, no data leaves the phone.
- Challenges reset at midnight, but the reminder comes at the hour the player last played, from 10:00 to 20:00. Android may be up to an hour late; exact alarms need a permission meant for clocks and calendars.
- One a day at most, never on a day the game was opened, and fewer the longer someone stays away (days 1 to 7, 14, 30).
- Our own page asks before Android's question, on first launch. Android lets a game ask only twice, so NOT NOW on our page keeps that chance.
- Nothing depends on the app's name or ID.
**Alternatives considered:** Firebase push (needs an account, a server and a privacy entry; worth it later for things the phone can't know, such as a friend's invite); a ready-made plugin (more than we need, and one more thing to keep up with Godot versions); asking after the first match or first reward, which Google's guidelines and one studio's published test favour, but Conor asked for first install.
**Consequences:** The Android export uses Gradle, so builds need the build template and `tools/android/build_reminders.sh` first. iPhone needs its own small library later.

## D-066: Clearing the wall gives all three stars
**Date:** 2026-12-22 · **Status:** Accepted · **Decided by:** Conor (completion should feel fully rewarded), Claude (how)
**Context:** Conor cleared the wall in Token Tumble and didn't get three stars, because stars came from points alone. It took away from the win.
**Decision:** Clearing the wall gives all three stars, and their Coins, whatever the score (adds to D-063). The points for one, two and three stars now only matter when the wall isn't cleared. Points still count for the best score.
**Alternatives considered:** Lower points for three stars (a slow clear could still miss out); a bigger clear bonus (the same).
**Consequences:** More players get the full 125 Coins a day. The most anyone can earn is unchanged.

## D-067: One painted hall for Token Tumble
**Date:** 2026-12-22 · **Status:** Accepted · **Decided by:** Conor (new art), Claude (how it is used)
**Context:** The side game borrowed an arena floor, arena blocks and the matchmaking picture, and Conor saw the joins.
**Decision:**
- One painted scene (his art) fills the screen every day. It replaces the five daily arena looks of D-063; only the colour of the light still changes with the day.
- `assets/tumble/`: `hall.jpg`, `pad.png` (launcher and NEXT) and `press.jpg`, cut by `tools/art/import_tumble.py`. `TumbleField` holds the hall's floor corner, scale, torches and furnace.
- Only the iron face of the wall picture is used, because the hall already shows the machine behind it.
**Alternatives considered:** The whole wall picture (its gears would show twice); a hall for each arena (five times the art).
**Consequences:** On squarish screens the hall fades to dark above and below.

## D-068: Big hits, the last knockout and the winner's moment
**Date:** 2026-12-22 · **Status:** Accepted · **Decided by:** Conor (battles should feel epic), Claude (how)
**Context:** Every hit looked much alike, and a match stopped dead after the last knockout before jumping to the results.
**Decision:**
- Presentation only. Physics, damage, balance and the network protocol are unchanged. `BattleFeel` (pure rules, tested) decides sizes and timing; the numbers are in the tuning resource under Feel.
- A hit of 11 or more damage is a SMASH, 18 or more is CRUSHED. In bot matches that is about 1 hit in 15 and 1 in 100. Only your own big hits freeze the picture for longer, so crowds don't stutter.
- Slow motion comes only after the match is decided, about 1.3 seconds of it, and each phone plays it by itself. Online nobody can be put out of step, because there is nothing left to send. Mid-match knockouts keep the short slow-mo they had.
- The winner's token, not a painted fighter, gets the spotlight in the arena.
- Winning takes about 3.5 seconds from the last hit to the results, losing 3. It was 1.6. A tap skips it once the winner is on screen.
**Alternatives considered:** Slowing the whole game with `Engine.time_scale` (a phone hosting a Wi-Fi match would slow everyone's server); slow motion just before the last hit (can't be known offline).
**Consequences:** Anything new drawn on the arena floor should follow the `speed` that Match sets, or it will run at full speed in slow motion.

## D-069: The first session: tutorial, easy battle, then everything else
**Date:** 2026-12-22 · **Status:** Accepted · **Decided by:** Conor (improve the first 10 minutes; tap to close the tutorial bubble), Claude (how)
**Context:** Conor found the tutorial card in the way when finishing the battle. Played as a new player, the game also asked about notifications before showing anything, hid the dummy under the card and the SKIP button, and went from the tutorial to the full match setup page and Normal bots. Bot against bot, an average player wins about 18% of those.
**Decision:**
- The tutorial card closes on a tap, or on the touch that starts an aim. A slim goal line stays on the top wall and opens the card again. The dummy of the last step waits until the card is closed. SKIP sits under pause, on the wall.
- A player with no finished battles goes from the tutorial (finished or skipped) straight into a first battle: the other three starter heroes on Easy with half health, in Stone Ruins. It pays and counts like any other. REMATCH stays easy until it is won.
- The notification question comes on the title screen after the first battle, not on first launch (changes D-065).
- Everything on screen says "hero", never "fighter" or "character".
**Alternatives considered:** Closing the card by itself after some seconds (people read at different speeds); two opponents (just as winnable, but not what a match looks like); setting all early matches to Easy (hidden, and wrong when real players join).
**Consequences:** An Easy bot in the player's seat wins about 85% of first battles, a Normal one nearly all. A win gives the day's first Drop and usually level 2 with its new hero, so the first rewards come within minutes.

## D-070: Four hero rarities, and locked heroes shown apart
**Date:** 2026-12-22 · **Status:** Accepted · **Decided by:** Conor (asked for it, picked it from pictures), Claude (how)
**Context:** Conor wanted heroes split by rarity and shown locked or unlocked the way games like Raid: Shadow Legends do. Ours used STARTER and ROAD as rarities, which say how a hero is unlocked, gold meant Rare, and locked heroes were mixed in with owned ones.
**Decision:**
- Common, Rare, Epic, Legendary in green, blue, purple and gold: 10, 10, 9 and 7 heroes. Coin prices are unchanged.
- Rarity is looks, price and how hard a hero is to get. It never makes a hero stronger, and there are no paid random draws.
- The level road climbs through the rarities. Pharaoh and Hive swap places (30 and 27) so it ends on a free Legendary. A save past a level always owns that level's hero.
- HEROES lists owned heroes first and locked ones below, with rarity filters and counts, and a bar showing how close each locked hero is.
- The painted Road frame is used for Common and the Starter frame, turned blue, for Rare. The gold star frame is spare.
- The season's free pick still offers only the Rare and Epic heroes sold for Coins.
**Alternatives considered:** Grey for Common, as in Raid (looks locked); a fifth, Mythic rarity (thin with 36 heroes); only changing the screen.
**Consequences:** Skins use the same names and colours from `EconomyCatalog`.

## D-071: Hero skins
**Date:** 2026-12-22 · **Status:** Accepted, prices Proposed · **Decided by:** Claude (how it works, prices), Conor (skins are on the list; he makes the drawings)
**Context:** Skins are meant to be one of the main earners (D-020), but Gems can't be bought until the Play Store release. Players still need something to save for, and the system has to be proven before more art is made.
**Decision:**
- A skin belongs to one hero and changes the hero picture, the portrait and the token with its six expressions. Never stats. Trails, floor paint and abilities keep the hero's own colour, so rivals can still tell who they face.
- Tiers share the heroes' names and colours: RARE is new colours, EPIC a new costume, LEGENDARY a showpiece.
- Either currency buys any skin, at the same rate as heroes (20 Coins to a Gem): RARE 2,000 Coins or 99 Gems, EPIC 12,000 or 599, LEGENDARY 20,000 or 999. This replaces Rare at 299 Gems and basic recolours at 2,000 Coins in D-020 and D-023.
- A skin needs its hero first. Buying one puts it on. Each hero remembers its own skin.
- Other players see it: the skin id travels with the avatar, border and title (D-062), and unknown ids are dropped. Bots wear none.
- A skin listed in SkinCatalog stays out of the game until its three art files exist.
**Alternatives considered:** Gems only (nobody could buy one before release); skins that recolour trails and paint too (hides who is who); waiting for drawn skins before building (nothing to test).
**Consequences:** Once Gems are on sale, Coin prices for EPIC and LEGENDARY need a second look, as they compete with purchases. The server trusts the phone about which skins are owned until rewards are worked out there (#77).

## D-072: Finishing touches: crates, the finished week, Dash, less motion
**Date:** 2026-12-22 · **Status:** Accepted · **Decided by:** Claude (on the list Conor was offered; easy to undo)
**Context:** Every crate took three taps and a wait. The bonus for all five weekly challenges was one line in a list. Dash, a starter, won 38% of simulated 1v1s. Opening a crate flashed the whole screen almost white.
**Decision:**
- Crates: SKIP goes straight to the prize, OPEN ALL opens every waiting Drop and adds up the prizes, and a tap lands a prize that is still arriving. The odds are still on screen before any of them. For 0.45 s after opening nothing closes the prize, so a double tap can't lose it.
- The finished week gets its own page (kind "weekly" in RewardReveal). The amount is unchanged.
- Dash is 3/4/2/3 (was 2/4/2/4) and Nitro boosts to 80% of full launch speed (was 70%).
- Full-screen flashes are weaker and tinted. Settings has "Reduce motion and flashes": no shake, camera moves, full-screen flashes, flying Coins or confetti, and screens fade. Slow motion stays.
**Alternatives considered:** For Dash, a shorter cooldown (no gain) or a harder Nitro hit (hardly any); 90% Nitro speed (56% of 1v1s, too strong). Following the phone's own animation setting: battery savers switch that too, so the game would lose its effects without the player asking.
**Consequences:** Network protocol version 12. New full-screen flashes, shakes and slides must check `GameSettings.reduced_motion`; `UiKit.animate_in` already does. Results in [BALANCE.md](BALANCE.md).

## D-073: Shop by rarity, a real hero of the day, and new prices
**Date:** 2026-12-23 · **Status:** Accepted, Gem numbers Proposed · **Decided by:** Conor (rarity order, 10% off, Rare skins at 5,000 Coins, Gem prices like other games or slightly lower), Claude (the exact Gem numbers)
**Context:** Rarity made the HEROES screen clearer and Conor wants the shop to follow it. The hero of the day was a spotlight at the normal price. Gem prices had been guessed low.
**Decision:**
- Heroes, skins and borders are grouped under a heading per rarity, Legendary first. Inside a group: what you can buy, then what you can earn, then what you own.
- The hero of the day costs 10% less, in the shop and on the HEROES screen, and that is what `PlayerProgress.unlock` charges. It is picked once a day and saved, so buying it doesn't bring up a second discount the same day. This replaces the "spotlight, not a sale" rule.
- Rare skins cost 5,000 Coins (was 2,000, D-071). Epic 12,000 and Legendary 20,000 stay.
- Gem packs: 100 / 550 / 1,300 / 2,700 / 7,000 / 15,000 at the same dollar prices. Skins: 500 / 1,000 / 1,900 Gems. In real money that is a little under Brawl Stars (ECONOMY section 14). Heroes: 10 Coins to a Gem, so 300 / 600 / 900.
**Alternatives considered:** Lowest rarity first, as on HEROES (the shop would open on ten Commons that can't be bought); a new hero of the day after each purchase (everything would be 10% off in turn).
**Consequences:** Gems still can't be bought or spent on heroes. When they can, the 10% should apply there too. Moving the phone's clock changes the hero of the day until the server decides it (#77).

## D-075: One rule makes every list scroll
**Date:** 2026-12-23 · **Status:** Accepted · **Decided by:** Conor (the problem), Claude (how)
**Context:** Conor struggled to scroll the menus. Godot's panels and buttons keep a touch to themselves, so a swipe only worked if it started in a gap. Where that had been fixed by hand, any movement at all turned a tap into a scroll.
**Decision:** `TouchScroll.adopt` (called from main.gd for every new node) passes touches from anything inside a ScrollContainer on to the list. Sliders, scroll bars and text boxes keep their own drags. A finger can wander 18 units (about 1.2 mm on Conor's phone) before a tap becomes a scroll. A touch that stops a gliding list presses nothing.
**Alternatives considered:** Setting it card by card, as before: easy to forget on each new screen.
**Consequences:** New lists need only a plain ScrollContainer. Add new menus with a list to the `scroll` tour in tests/ui_tour.gd.

## D-074: Titles are earned with hard feats; the ones for sale are about Coins
**Date:** 2026-12-23 · **Status:** Accepted, targets and prices Proposed · **Decided by:** Conor (mostly hard gameplay unlocks, a few to buy that relate to Coins), Claude (the list, targets and prices)
**Context:** Four of nine titles were sold for 500 to 1,500 Coins, so a title said little about the player. Half of the achievements gave no title or border.
**Decision:**
- Silver and gold achievement tiers give titles, and five titles have a goal of their own (DEATH DEFIER, COIN DRAGON, HAT-TRICK HERO, BATTLE BOSS, FULL HOUSE). Each shows its goal and progress.
- Only money titles are sold: POCKET CHANGE 1,000, GOLD COLLECTOR 5,000, HIGH ROLLER 15,000, TYCOON 40,000. The price is the statement. COIN DRAGON is the opposite: hold 25,000 without spending.
- Titles have the heroes' four rarities, for how hard they are to get, and are drawn in that colour everywhere.
- Win streaks, full-health wins, 8-player wins and the battle feats count only in fair battles: Normal bots or better, not private rooms. Others leave a streak as it was; walking out of a fair battle ends it.
- Nothing is taken away: titles bought before stay, and counters keep their value.
- New titles and borders get a red dot until looked at or worn (D-064).
**Alternatives considered:** Titles at gold only: in 180 simulated battles with Normal bots nobody won on full health and hardly anyone scored two KOs in one launch, so 50 of either would be out of reach; those titles sit on silver (10). Unlocking money titles by Coins earned in total: that comes with playing anyway.
**Consequences:** Targets are in `EconomyCatalog` (ITEMS and ACHIEVEMENTS). The phone still decides what is earned until rewards are worked out on the server (#77).

## D-076: One re-roll a day, asked first
**Date:** 2026-12-23 · **Status:** Accepted · **Decided by:** Conor (the name, the warning, swapping one challenge), Claude (one a day in total)
**Context:** The button said NEW, which didn't tell the player what it did, and one tap spent the day's only swap.
**Decision:** The button says RE-ROLL and opens a question with RE-ROLL and BACK. There is one re-roll a day in total, not one per challenge. It swaps only the challenge it was pressed on, for one that isn't on today's list.
**Alternatives considered:** One re-roll per challenge: a player could swap all three until the day is easy.
**Consequences:** The number is `EconomyCatalog.FREE_REROLLS_PER_DAY`; the texts follow it.

## D-077: A full charge in Token Tumble takes over the screen
**Date:** 2026-12-23 · **Status:** Accepted · **Decided by:** Conor (a big effect), Claude (how)
**Context:** Conor didn't notice for a while that his fighter was fully charged. The button only glowed, in a corner, while he watched the wall.
**Decision:** `ChargeMoment` shows the fighter across the screen for about a second and a half, every time the charge fills. It never blocks touches, and aiming cuts it short. After that the button keeps calling until it is tapped, and jumps after each shot. It respects reduced motion.
**Alternatives considered:** Only a louder button (still in the corner of the eye); showing it only the first time (the charge fills several times a go, and each is worth using).
**Consequences:** None online. Uses the fighter's pose, or their skin's.

## D-078: Ranks reward online play, and nobody loses Trophies
**Date:** 2026-12-23 · **Status:** Accepted · **Decided by:** Conor (online only with bots filling seats; 1v1, 4 and 8 players; no losses; Champion within reach; bigger 8-player rewards; an easier Season 1), Claude (numbers)
**Context:** Solo battles paid full Trophies, so Champion could be farmed with easy 1v1 wins. In 4,800 simulated battles a good player won 80% of 1v1s but 16% of 8-player battles, which paid them less. An average player could not reach Champion at all. Conor saw those figures and asked for no losses.
**Decision:** Changes D-042.
- Every battle you fight in pays Trophies, and none are taken away: 1v1 12/1, 4 players 18/7/3/1, 8 players 36/14/8/5/4/3/2/1. Leaving while still in, or not fighting, pays nothing.
- Ranks: Silver 100, Gold 300, Platinum 650, Diamond 1,200, Champion 2,000.
- A new season starts two ranks lower, but not below Silver. Without losses, halving would let everyone drift up to Champion.
- Season 1 pays 25% more. It has no date yet (`SeasonCatalog.season_one_start` is empty): until launch it is the preseason, which pays the same and ends with everyone at zero.
- A season reward and title need 10 ranked battles.
- Quick match has three sizes: 1v1, 4 and 8 players, in both modes. Bots fill empty seats.
- Once `NetProtocol.OFFICIAL_SERVER` is filled in, only quick matches there pay Trophies. From Platinum they count by the share of real rivals, at least a quarter (half in Season 1). Until then solo battles count, so testers can rank up.
**Alternatives considered:** Small losses (Conor said no); real players only (long waits while the game is new); keeping 1,600 for Champion (too quick without losses).
**Consequences:** Rank now shows time played as well as skill, so a leaderboard should compare Trophies beyond Champion. Network protocol VERSION 13. Titles and win streaks still count in solo battles. Trophies are still worked out on the phone (#77). The figures come from computer players: check them after launch.

## D-079: Token Tumble starts with a countdown
**Date:** 2026-12-23 · **Status:** Accepted · **Decided by:** Conor (3, 2, 1, GO! that builds suspense), Claude (how)
**Context:** A go started the moment PLAY was tapped, with no build-up.
**Decision:** `TumbleCountdown` keeps time and draws the numbers; `TumbleField` slams the wall in by thirds and holds back shots until GO!. It runs before every go, also PLAY AGAIN, and takes just under three seconds. Leaving during it doesn't use up the day's go.
**Alternatives considered:** Only numbers over a finished wall (no suspense); a shorter one for PLAY AGAIN (the wall slamming in is worth seeing each time, and it is short already).
**Consequences:** None for rules, pay or online.

## D-080: The game is called Slam Stones
**Date:** 2026-12-23 · **Status:** Accepted · **Decided by:** Conor · **Supersedes:** the app ID in D-010
**Context:** Several games on Google Play already use "Ricochet", which is also a registered US trademark for video games. The app ID can't change after the first upload to Google Play, so the name had to be settled first.
**Decision:** The game is Slam Stones, two words, with Conor's new logo on the title and loading screens. The Android app ID is `com.codbadonde.slamstones`. The bull app icon stays.
**Alternatives considered:** Keeping Arena Ricochet; Slamlings; Bash Bulls.
**Consequences:** Phones treat it as a new app: it installs next to Arena Ricochet and starts with fresh progress. The repo, the APK file names and the server's file, service and certificate names still say `arena-ricochet`, so download links and scripts keep working; players never see them. Older log entries keep the old name.

## D-081: Fourteen days of login gifts
**Date:** 2026-12-23 · **Status:** Accepted · **Decided by:** Conor (14 days of gifts: Coins, small Gem amounts, a basic skin on day 14), Claude (amounts and rules)
**Context:** Nothing rewarded simply coming back the next day. Conor sent another game's 14-day gift screen as the example.
**Decision:** `LoginGifts` holds the list: 1,700 Coins, 50 Gems and 5 Drops over 13 days, then a free Rare skin.
- One gift a day, from local midnight, in order. A missed day loses nothing: the next gift waits (`PlayerProgress.gift_ready`).
- Once per player; the card leaves the title screen after day 14. Existing players get it too.
- Day 14 is the first Rare skin the player doesn't have, for a hero they own, and goes straight on. Someone with all of them gets 2,500 Coins.
- DAILY GIFTS (`GiftScreen`) opens from a card on the title screen, and by itself once on a new day, after the first battle. It has red dots on the card, the HOME tab and the gift.
- Tomorrow's reminder names the waiting gift.
**Alternatives considered:** Losing the streak after a missed day (punishes the players we most want back); a calendar that repeats for ever (would hand out every Rare skin; a new list each season is a better follow-up); letting the player pick the skin (nothing to look forward to on the card).
**Consequences:** Moving the phone's date claims gifts early, like the other daily rewards, until rewards are worked out on the server (#77).

## D-082: A guided tour of the menus after the first battle
**Date:** 2026-12-23 · **Status:** Accepted · **Decided by:** Conor (straight to battle, then a tour with the day 1 gift, how to get heroes, season tiers and the menus), Claude (how it works, order and words)
**Context:** New players landed on a full title screen after their first battle with nothing explaining it.
**Decision:** `Tour` dims the screen and lights one thing at a time; the robot coach explains it. Steps, order and words are data in `TourSteps`.
- The player taps the real buttons, and only the lit one works. The bubble never covers something to tap.
- Order: Drop, daily gift, notification question, heroes, shop, level road and season, ranks, missions, BATTLE!. SKIP TOUR is always there.
- It starts once a battle has been finished. Finished chapters are saved, so it carries on after a restart. Existing players don't get it; Settings, MENU TOUR replays it.
- A step whose target isn't there is left out, so the tour can't get stuck.
- The notification question moves from the title screen (D-069) to right after the first gift, when "come back tomorrow" means something.
**Alternatives considered:** Picture pages to swipe through (nobody reads them, and nothing is learnt by doing); one hint the first time each screen opens (players may never open them, and miss the gift).
**Consequences:** A menu change that moves or renames a button the tour points at must keep its node name; `--tutorial --tutorial-tour` fails if a step goes missing.

## D-083: The guided tour comes straight after the tutorial
**Date:** 2026-12-23 · **Status:** Accepted, changes when D-082's tour starts · **Decided by:** Conor (force the player home after the tutorial match, then go on through the menus), Claude (details)
**Context:** The tutorial ended with FIRST BATTLE! or MAIN MENU. The tour only started after a finished battle, so MAIN MENU led to a title screen with no guidance.
**Decision:** The tutorial ends with one button, CONTINUE, to the title screen, where the tour starts.
- The tour is due once the tutorial has been finished, skipped or left, until it is finished or skipped.
- Its last step is BATTLE!, which starts the easy first battle (D-069). The free Drop comes from winning that.
- Finishing the tutorial again from Settings also shows the tour again.
**Alternatives considered:** Keeping the first battle before the tour and removing MAIN MENU (quitting that battle would still skip the tour).
**Consequences:** `--tutorial --tutorial-tour --leave=skip|quit|back|restart` checks each way out.

## D-084: A free Rare hero on day 7, and weekly Coins spread over the challenges
**Date:** 2026-12-23 · **Status:** Accepted · **Decided by:** Conor (both changes), Claude (amounts and details)
**Context:** By our estimates casual players unlock heroes slowly once the free ones run out: about two weeks of saving for a Rare. A third of the weekly Coins came only from finishing all five challenges, which they rarely do.
**Decision:** Changes D-081 and the weekly amounts.
- Login day 7 is a Rare hero of the player's choice, from the ones sold for Coins they don't own. LATER leaves the gift unclaimed, so nothing is lost and the next day's gift waits too. Someone who owns all seven gets 2,000 Coins, like the season's pick.
- The 20 Gems that were on day 7 moved to days 3 and 11, so the 14 days still give 50 Gems.
- Weekly challenges pay 100 Coins each, plus 100 for all five. The week still pays 600.
**Alternatives considered:** Saving an unused pick for later (more to track, and the waiting gift already does it); offering level road Rares too (they come free anyway); 110 each plus 50 (finishing the set would hardly feel like a bonus).
**Consequences:** Hero prices stay as they are until there are real players to learn from.

## D-085: Achievements are claimed, and every border and title says how to get it
**Date:** 2026-12-23 · **Status:** Accepted · **Decided by:** Conor (clear screens and fairer goals), Claude (targets and details)
**Context:** Conor couldn't tell what achievements asked for, what they gave, or what borders needed. Cards never stated the goal, locked borders only named a tier, and the 108 mastery titles and borders weren't listed anywhere. Some goals were out of reach: in 3,760 simulated bot battles no hit reached 45 damage (Big One Silver was 45), a full-health win came about once in 750, and 1,000,000 damage takes about 10,000 battles.
**Decision:**
- Achievement tiers are claimed by hand, with a red dot until they are. Changes D-074, where they were given automatically. Titles for single feats and mastery are still given at once.
- Every locked look answers three questions in one tap: how, how far, and where to go.
- New targets: Big One 20 / 30 / 40, Heavy Hitter 10,000 / 50,000 / 250,000, Bank Shot 10 / 50 / 250, Survivor 10 / 100 / 500, Painter 500 / 2,500 / 10,000, Collector 10 / 20 / 30. Untouchable asks for a win with half health or more (was full health), 1 / 10 / 25 times.
- Tiers and items already earned stay earned. Full-health wins count towards the new Untouchable.
- A season border the player already owns pays 1,000 Coins.
**Alternatives considered:** Clearer screens with the old targets (several would still be out of reach); one long collection page for everything (more to scroll, and it hides where each thing is earned).
**Consequences:** `PlayerProgress.achievements` now holds the tiers claimed, not reached. A new achievement needs a goal in words in `EconomyCatalog`. Collector Gold is harder than before (30 heroes, was 18), because there are now 36. The targets come from bots, so check them again against real players.

## D-086: Heroes are picked in the match lobby, one of each per match
**Date:** 2026-12-23 · **Status:** Accepted · **Decided by:** Conor (a banner per player, a timer, one of each hero), Claude (times and details)
**Context:** Conor wants the online lobby to look amazing for 1v1, 4 and 8 players, with a marked area per player and hero picks against a clock "like Dota 2". Before this, people came with a hero and two could bring the same one.
**Decision:**
- Finding players and picking heroes are two steps. The picks last 20 seconds, less once everyone has locked in, then 3.5 seconds to see the line-up.
- Everyone picks at the same time. The first to lock in gets the hero, as the server sees it, and that is final. Bots count too.
- Nobody goes without: time up gives you the hero on show, and someone whose heroes are all taken borrows a free Common one. Bots leave alone what players may need.
- A pick is for that match only. The hero on the title screen stays the same.
- A lost connection during the picks keeps the seat.
**Alternatives considered:** Taking turns as in Dota (up to 8 turns is too long for a match of a minute or two); holding a hero as soon as it is tapped (people could block others by tapping around); banning heroes.
**Consequences:** Network protocol 14: older apps can't join. Solo battles are unchanged; their bots already never repeat a hero.

## D-087: Rewards are counted and claimed on the results screen
**Date:** 2026-12-23 · **Status:** Accepted · **Decided by:** Conor (the five changes), Claude (details)
**Context:** An outside review asked for a more exciting victory screen. Most of it was in the game already. What was missing: rewards could only be claimed elsewhere, Coins and Trophies just appeared, and a level-up was one line of text. Conor also found that the numbers didn't agree.
**Decision:**
- CLAIM on the results takes everything waiting, not only what this match earned.
- Everything is paid and saved before any animation, so skipping it, or leaving, loses nothing. Amounts are unchanged.
- Nothing blocks REMATCH. Level-up moments don't take touches, and a tap on the match card ends the show. New hero and rank pages come after it.
- Match numbers are always rounded to the nearest whole one, in one place (`ResultsData`).
**Alternatives considered:** Animations per hero (36 heroes with one painted pose each; Conor's winner poses will do this), tappable award badges (they explain themselves), a longer intro (the slow-motion knockout has just played).
**Consequences:** Season and achievement claims go through `RewardClaims` on every screen. Never format a match number with "%d": it cuts the decimals off.

## D-088: Google Play links to our account and brings it back
**Date:** 2026-12-23 · **Status:** Proposed (Conor approves with the PR) · **Decided by:** Conor (Google Play should be the account), Claude (how)
**Decision:**
- Our own account (D-057) stays the account. Google Play is a second way into it, linked silently when the game opens. The recovery code stays as a backup.
- The server asks Google who the player is, using Play Games Services v2 with a one-time code. It keeps only a hash of the player ID.
- One Google player has one account. Nothing played is replaced, and no link is moved, without the player choosing.
- A new recovery code also lets go of Google Play, so whoever had the old code can't stay in through their own Google account.
- Linking never holds up saving or playing. A new phone waits at most 12 seconds, on the loading screen, for its progress.
- Google's own prompt to make a Play Games profile is left on, so more players end up linked.
**Alternatives considered:** Google's Recall API (meant for games without their own account server; Google keeps the link); the "Sign in with Google" button (a tap and a page for every player, and it shares name and email); making Google the only account (shuts out phones without Google Play and iPhones).
**Consequences:** Off until Conor does the Google setup and the server exists ([GOOGLE_SIGN_IN.md](GOOGLE_SIGN_IN.md)). The app gains Google's Play Games library. The store version needs its own signing key registered. A phone restored by Google Play doesn't know the recovery code, because the server can't read it; the player can make a new one.

## D-089: The store page is aimed at ages 13 and over
**Date:** 2026-12-23 · **Status:** Proposed · **Decided by:** awaiting Conor
**Context:** Google asks for a target age before a closed test. Any group under 13 brings in its Families rules.
**Decision:** Tick 13 to 15, 16 to 17, and 18 and over. Store pictures lead with battles and armoured heroes, nothing that looks made for young children.
**Alternatives considered:** Including under 13s (Families rules, more limits on accounts and later on purchases); 18 and over only (shuts out many likely players).
**Consequences:** Google can still refuse the page if it thinks the pictures appeal to children. Teenagers are covered by the UK Children's Code, so a risk check is needed before real online play (#84).

## D-090: Test builds and the Google Play build are the same code with one switch
**Date:** 2026-12-24 · **Status:** Accepted · **Decided by:** Conor (go ahead), Claude (how)
**Context:** Google Play needs a signed app bundle without test tools or prices that don't work. Conor still tests with APKs that need those tools. The repo is public.
**Decision:**
- The export feature `store` marks the Google Play build. `BuildInfo.is_store()` is the only place that asks for it.
- Both builds come from the same workflow run and have the same version number.
- Google keeps the key that signs what players install. We only hold an upload key, as one GitHub secret that Conor makes personally. Claude never sees it.
- The build never uploads anything. Conor does that by hand.
**Alternatives considered:** Deleting the test tools (Conor uses them); a second export preset (two lists of settings that drift apart); a keystore file plus passwords as secrets (three things to copy, and hard to make on a phone); uploading from the workflow (needs a powerful Google key in GitHub).
**Consequences:** Anything unfinished or for testing only must check `BuildInfo.is_store()`. A new Android permission fails the build until `docs/store` is updated.

## D-091: The server works out rewards from what players did
**Date:** 2026-12-24 · **Status:** Accepted · **Decided by:** Conor (go ahead with cheat protection), Claude (how), issue #77
**Context:** Accounts (D-057) kept whatever Coins, Gems, Trophies and unlocks the phone sent, so a changed app could make them up. That has to end before a leaderboard or purchases.
**Decision:**
- Phones send a list of what the player did (`Ledger`). The server applies the same rules to its own copy, and its result counts. Amounts and prices are unchanged.
- The phone still does everything at once and works without a connection. Drops and new challenges follow a number from the server, so both sides get the same result.
- Online matches are paid from the result the server wrote down itself. The server also decides which heroes and looks an account may use online.
- Dates are held to what can be true, and never go back: one real day pays once.
- Battles against bots can't be proven. They are limited to what is possible and to 300 a day, and give no Trophies once the server is open (as in D-078).
- Two phones played apart now add up, instead of asking which one to keep.
- Progress from before the server is brought along until `--no-imports` is set. Conor decides when; the suggestion is before the game opens to strangers.
- Nothing changes while there is no server.
**Alternatives considered:** Only online matches pay (hurts everyone who plays without a connection); playing every bot battle again on the server (phones and servers round numbers differently, and it costs processor time); asking the server before every purchase or Drop (slow, and useless without a connection).
**Consequences:** The server must be updated before the app when rewards change. Test tools stop working on accounts unless the server runs with `--test-tools`.

## D-093: Sounds are mixed from free studio recordings and real instruments
**Date:** 2026-12-24 · **Status:** Accepted (Conor asked to "go elite on sounds"; he judges the result by ear) · **Decided by:** Claude
**Supersedes:** D-016 (everything synthesised from scratch).
**Decision:** Every effect is rebuilt as a mix of several recordings, and the music is new, original and played on sampled instruments. Only material that may be sold in a game and sit in a public repo is used: CC0 recordings (kept in `tools/audio/sources/`) and an MIT orchestra. Each of the 36 heroes gets an ability sound of their own, often-heard sounds get several takes, and the battle music gets a second layer for close fights. How it works: `docs/AUDIO.md`.
**Why:** The old sounds were bare tones and noise, and the heavy ones were mostly bass that a phone speaker cannot play (the big explosion lost 13 dB there).
**Consequences:** Nothing to pay and no credit needed on screen; sources are listed in `assets/audio/CREDITS.md`. A new hero needs an `ab_<id>` recipe. If Conor later wants music by a composer, only the `music_*.ogg` files change; the two battle layers must stay equally long.

## D-094: Players can report and block, and Conor handles it from his phone
**Date:** 2026-12-24 · **Status:** Accepted · **Decided by:** Conor (go ahead), Claude (how), issue #81
**Context:** Google Play wants rules, reporting and blocking wherever players see something other players made. For us that is only the player name: chat stays set emotes. Conor works alone and mostly on a phone.
**Decision:**
- A name filter on the phone and the server. A refused name leaves the old one in place.
- Rules are agreed to once, before choosing a name or playing on our server.
- Every account has a public player ID, which can't be turned back into the account.
- Reports count only for people who really met, once per player. Three for the same name change it at once; everything else waits for Conor.
- Conor's tools are inside the game, only for player IDs listed in a file on the server, and the server checks every request.
- Matches on our server need an account. Bans stop online play, not play against bots, and follow the Google Play account.
**Alternatives considered:** A paid moderation service (cost, and names would leave our server); banning by phone (needs a device ID, which we don't collect); a web page for the desk (one more thing to secure); automatic bans (too easy to abuse).
**Consequences:** `NetProtocol.VERSION` is 16. No filter catches everything, so somebody has to look at the reports. Anything new that players can write or draw needs the same treatment.

## D-095: One look for every phone, made cheaper, with a LOW setting as the safety net
**Date:** 2026-12-24 · **Status:** Accepted, except 32-bit phones (Proposed) · **Decided by:** Conor (go ahead), Claude (how), issue #82
**Context:** Everything was tuned on a top phone. A busy battle needed over 1,500 draw calls a frame, and the game held on to every big picture it had ever shown.
**Decision:**
- Make the full look cheaper first. Shapes in battles are drawn with `Brush`, not `draw_circle`, `draw_arc` or smooth `draw_line`, which each cost a draw call.
- Graphics is AUTO, HIGH or LOW. LOW halves sparks and smoke, stops at 60 pictures a second on 120 Hz screens, draws the live window in the match menu at half size, and lets go of big pictures that aren't on screen. Nothing a player needs to read is ever left out.
- AUTO chooses LOW for phones with 4 GB or less, and after about 16 seconds of battle under 45 pictures a second. Choosing AUTO again gives the phone a fresh chance.
- Phones under about 6 GB let go of big pictures on any setting.
- Proposed: no 32-bit version for now. Google Play only insists on 64-bit, and 32-bit would be a second build to test on phones we don't have.
**Alternatives considered:** Drawing battles at a lower resolution (Godot can't do that for 2D without blurring names and buttons); compressed textures (visibly worse on the painted art); more levels (nobody could tell them apart).
**Consequences:** New battle effects should use `Brush` and `Graphics.sparks()`. The limits are guesses until a real cheaper phone is tried.

## D-096: Crash reports and play counts, only with a yes and never per player
**Date:** 2026-12-24 · **Status:** Accepted · **Decided by:** Conor (go ahead, and to ask each player once), Claude (how), issue #79
**Context:** Before strangers play we need to see crashes and where players stop. Players can be 13. UK guidance allows usage counts without asking if there is a way to switch them off, but it isn't clear that crash reports are covered, and EU countries are often stricter.
**Decision:**
- The game asks once, before the first screen, with two equal buttons. Before a yes nothing is written down or sent. The switch stays in Settings.
- Nothing at all happens until our server is on.
- Our own server collects it. It keeps daily totals and a list of problems, and nothing that tells one player from another. Phones work out themselves whether a player came back.
- Values are cut out of error messages, so no player's name can slip through.
**Alternatives considered:** On from the start with a switch (more data, riskier outside the UK); a ready-made service such as Firebase or Sentry (nicer charts, but another company gets the data); only Google Play's own figures (nothing about the tutorial or battles).
**Consequences:** We only see players who say yes, so the figures are shares and not totals, and we can't follow one player's path. Mistakes in our scripts are only reported by test builds, because Godot leaves those checks out of the Google Play build. How to read it: `docs/INSIGHTS.md`.

## D-097: The weekend event is Crown Rush
**Date:** 2026-12-24 · **Status:** Accepted (Conor asked for a weekend event; Claude chose the idea and numbers, which are to be tuned from play) · **Decided by:** Conor (build one), Claude (what)
**Context:** Players need a reason to come back every week. It has to work with the art there is, and against bots until the server is on. Conor put the race mode aside until after launch.
**Decision:**
- Friday to Sunday, local time, every week. One crown: hold it to score, ram the holder to steal it. 20 seconds wins, a match lasts a minute at most, and damage is halved so the crown decides.
- A steal needs a real hit (the same speed that counts as a knock) by the faster side, and can't be answered for 0.8 seconds.
- Only arenas with an open middle: Twin Shrines and Brassworks take turns.
- Rewards follow the seconds held over the weekend, not wins, so every match counts and nobody has to win. A step reached is never lost.
- It pays Trophies, Coins and XP like any battle of four, and counts as neither Elimination nor Paint Capture for achievements about those.
- The rules live in the simulation (`SimCrown`), so the server can run them later.
**Alternatives considered:** A race (Conor: not now); a boss battle (needs new art); double rewards on a normal mode (nothing new to play).
**Consequences:** About 300 Coins, a Drop, 10 Gems and once a title for roughly an hour of play each weekend. New `event` and `crown` fields in battle summaries, so the server must be updated before the app.

## D-098: Only the winner gets a winner pose, sized by the body
**Date:** 2026-12-24 · **Status:** Accepted · **Decided by:** Conor (the art), Claude (how)
**Context:** Conor painted a winner pose for all 36 heroes and for IRON BULL. Raised arms, swords and glows make the pictures much taller than the hero, and some effects ran into the border.
**Decision:**
- First place shows the winner pose; second and third stay as they were, so the winner stands out.
- `CharacterRoster.WINNER_STANCES` holds the feet, head and highest point of each pose. The podium sizes the winner by body height, limited by the highest point so tags stay clear of the banner.
- Pictures keep their whole canvas and fade before the border, so nothing ends in a straight edge. Effects on the ground stay, as in the standing poses.
- A skin shows its own winner pose, or its standing picture if it has none, never the plain hero's.
- No symbol that can be taken for a swastika, in any art. Three of Void's runes are painted over.
**Consequences:** New winner art goes through `tools/art/import_win_poses.py` (heroes) or `import_skin.py` (skins) and needs a row in `WINNER_STANCES`. Check with `--ui-tour --screens=winners`. The app grows by the 41 new pictures.

## D-099: Blue means you, gold means the crown
**Date:** 2026-12-25 · **Status:** Accepted · **Decided by:** Conor (both must stand out, your own stone in all modes), Claude (how)
**Context:** Conor lost track of himself and of the crown in a busy Crown Rush. YOU was written in the same gold as the crown, and every token had a ring in its own colour.
**Decision:**
- Your own token has one fixed mark in every mode, whatever the hero: a white and blue ring, blue light, an arrow and a blue name plate (`OwnMark`). No other token gets that ring or arrow, so it also works for blue heroes.
- The crown holder shines in gold (`CrownView`). Holding it yourself shows both, the gold ring outside the blue one.
- In Crown Rush the other fighters have no name over the token.
- All light fades to nothing, never a straight edge. Reduced motion stops the turning, pulsing and bobbing.
**Consequences:** New rings and effects on tokens should stay clear of white and blue rings around the whole token.

## D-100: A power pressed while aiming belongs to the shot being aimed
**Date:** 2026-12-26 · **Status:** Accepted · **Decided by:** Conor ("I'd like to activate whilst aiming"), Claude (how)
**Context:** Players line up the next shot while still rolling. A power pressed then was spent on the end of the old roll (D-031), so the aimed shot left without it.
**Decision:**
- While a shot is being aimed, launch powers and flight powers (Nitro, Blink, Swerve) are saved for that shot, moving or not. The button shows ARMED.
- Without an aim, a tap in mid-roll still boosts the current roll. Instant powers always go off at once.
- A touch the phone takes away (a system swipe) drops the aim instead of launching.
- A finger held on a round button is one press, although Android reports it twice.
**Alternatives considered:** Keep flight powers immediate while aiming (two rules to learn, and the boost goes the old way, not where you aim).
**Consequences:** Amends D-031. To boost the current roll, tap before starting to aim. The ability message carries the choice, so the protocol is now 17 and the server must be updated with the app. Check with `--touch-tour`.
