# Progress Log

Newest entry first. **Every work session adds an entry before it ends**, whoever did the work (Conor, or either Claude account). Keep entries short and factual.

Template:

```
## YYYY-MM-DD: <short title>
**By:** <who> · **Milestone:** <M#> · **PRs/Issues:** #..
**Done**
- ...
**Decisions** (also add to DECISIONS.md)
- ...
**Next up**
- ...
**Blockers / questions for Conor**
- ...
```

---

## 2026-12-26: Powers work while aiming
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** PR from `claude/project-thread-2vxh7n`

**Done**
- Conor: the power button and moving clash. Cause: a power pressed while lining up the next shot, still rolling, was spent on the old roll. It is now saved for the aimed shot, offline and online.
- An aim the phone interrupts no longer launches by itself. Holding the power or emote button no longer counts as a second press.
- New `--touch-tour` plays a real match with two fingers and checks all of this. Not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- D-100.

**Next up**
- Conor tries the preview build.

**Blockers / questions for Conor**
- None.

---

## 2026-12-25: The crown and your own stone are easy to spot
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #136, into the combined PR #140

**Done**
- After Conor's first go at Crown Rush ("very hectic and hard to see who you or the crown are"): the crown holder shines, with turning rays, gold light over the stone, a gold trail, a bigger crown and a bright gold ring.
- Your own stone is marked in every mode: a white and blue ring with blue light, an arrow over your name, YOU on a blue plate, a blue trail and a blue chip.
- In Crown Rush only you and the holder have a name over the stone. The chips along the edge still say who is who.
- Checked in pictures on all seven arenas with eight players (`--ui-tour --screens=own`), in Crown Rush, and with reduced motion. Not on a phone yet, and not in an online match.

**Decisions** (also add to DECISIONS.md)
- D-099.

**Next up**
- Conor tries the new preview build.

**Blockers / questions for Conor**
- None.

---

## 2026-12-24: Winner poses for all 36 heroes
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** combined PR with IRON BULL, on top of #138

**Done**
- The winner on the victory screen celebrates in Conor's new winner pose. Second and third place keep their standing pose.
- Skins win in their own clothes: IRON BULL has its own drawing, the four recoloured skins got recoloured winner poses.
- Every winner is sized by the body and stands with the soles on the stone, however high the arms go.
- Changed on the art: Void's beam, Quake's floor cracks and faint glows at the border fade out instead of being cut. Three small runes near Void that could be taken for a swastika are painted out, also in Void's standing picture and portrait, which were already in the game.
- Looked at all 41 winners in pictures (`--ui-tour --screens=winners`). Not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- D-098.

**Next up**
- Conor tries the preview build.

**Blockers / questions for Conor**
- None.

---

## 2026-12-24: IRON BULL, the first drawn skin
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** follows #106, goes to main in the combined PR with the winner poses

**Done**
- Conor's IRON BULL for Rammer is in the game: hero picture, portrait, token with all six faces, and its winner pose for the victory screen. Epic, 12,000 Coins or 1,000 Gems, as planned in D-071 and D-073.
- `tools/art/import_skin.py` takes a winner pose as an optional last picture.
- Checked in pictures on HEROES, the shop, the lobby and in battle. Not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- None.

**Next up**
- GOLDEN KING, CACTUS and HAZMAT when Conor's pictures arrive.

**Blockers / questions for Conor**
- None.

## 2026-12-24: Name filter, report and block
**By:** Claude (Conor's main account) · **Milestone:** M4 (release stage R2) · **PRs/Issues:** #81

**Done**
- Rude names, adverts and phone numbers are refused, also with the usual tricks (numbers for letters, spaces, Cyrillic look-alikes). Invisible characters are removed.
- Players agree to short rules once, before choosing a name or playing on our server (Google Play asks for this).
- REPORT and BLOCK on the scoreboard, in the lobby and in Settings. Blocked players are never matched.
- A page for Conor on his own phone: see reports, change a name, ban, lift, give or take back Coins and Gems.
- Three players reporting the same name change it by themselves.
- Tests for the rules; the online rewards test now also reports and blocks for real.
- Drafts updated: player rules, privacy policy, Play Console answers.

**Decisions** (also add to DECISIONS.md)
- D-094.

**Next up**
- With the server: put Conor's player ID in `admins.txt` (docs/ONLINE.md).

**Blockers / questions for Conor**
- None. The report and block buttons show once there is a server; the name filter works now.

---

## 2026-12-24: Weekend event, Crown Rush
**By:** Claude (Conor's main account) · **Milestone:** M4 (release stage R2) · **PRs/Issues:** #136, follow-up #137

**Done**
- **Crown Rush**, open every Friday to Sunday: one crown lies in the middle, whoever holds it scores a second a second, and ramming the holder steals it. First to 20 seconds wins, or the most when the minute is up.
- Four fighters, you against three bots, in Twin Shrines one weekend and Brassworks the next.
- Seconds with the crown add up over the weekend and pay five rewards (Coins, a Drop, Gems, the title CROWN KEEPER). Rewards not collected are handed over on Monday.
- Its own page with a live match, a card on the title screen, red dots, a Friday notification, and progress on the results screen.
- The crown is cut out of Conor's Champion badge, no new art needed.
- Test tool in Settings: WEEKEND EVENT ANY DAY.
- Checked with rule and reward tests, a tour with real taps (`--ui-tour --screens=event`), and simulated matches (docs/BALANCE.md).

**Decisions** (also add to DECISIONS.md)
- D-097.

**Next up**
- Crown Rush against other players once the server is on (#137).

**Blockers / questions for Conor**
- Play a few on the phone: is 20 seconds right, and do the bots fight hard enough for the crown?

---

## 2026-12-24: Crash reports and play counts
**By:** Claude (Conor's main account) · **Milestone:** M4 (release stage R2) · **PRs/Issues:** #79

**Done**
- The game can tell us when it crashes, freezes or runs out of memory, and count things like tutorial steps, battles and players coming back. Off until our server is on.
- Players are asked once, before the first screen. Without a yes nothing is kept or sent. There is a switch in Settings.
- The server adds everything up and prints a report. How to read it: `docs/INSIGHTS.md`.
- The privacy policy, delete-account and Google answer drafts say so too.
- Tested with a real server and copies of the game that were killed in a battle. Not tried on a phone: that needs the server.

**Decisions** (also add to DECISIONS.md)
- D-096. Conor chose to ask each player first.

**Next up**
- When the server is on: crash the game on purpose on a real phone and check that it arrives.

**Blockers / questions for Conor**
- None.

---

## 2026-12-24: Smoother on cheaper phones
**By:** Claude (Conor's main account) · **Milestone:** M4 (release stage R2) · **PRs/Issues:** #82

**Done**
- Battles are much lighter to draw, on every phone, with the same look. Circles, rings and lines now go to the graphics chip together (`Brush`). Names, health bars and player chips are redrawn only when they change.
- The aim line and the bots' shot planning do the same sums about six times faster, with identical results.
- Emote pictures load at the start of a battle, not when first shown.
- Settings has Graphics: AUTO, HIGH, LOW. AUTO starts on HIGH, or LOW on phones with 4 GB of memory or less, and moves to LOW when battles run slowly.
- `tests/perf_bench.gd` measures it all again (how to run it is at the top of the file).

| Measured on our test computer, 8 fighters | Before | After |
|---|---|---|
| Draw calls a frame, calm battle | 336 | 171 |
| Draw calls a frame, everyone using abilities | 1,575 | 275 |
| Time a frame, calm battle (1600x720, no graphics chip) | 35 ms | 26 ms |
| Time a frame, abilities (same) | 75 ms | 46 ms |
| Longest bot shot planning, elimination / capture | 5.1 / 6.5 ms | 1.4 / 2.5 ms |
| Picture memory on the title screen after a long sitting | not measured on the old build | 463 MB on HIGH, 89 MB on LOW |

**Not measured:** a real cheaper phone. Frame rate, heat and battery there are unknown; the times above only compare before with after.

**Decisions** (also add to DECISIONS.md)
- D-095.

**Next up**
- Play one 8-player battle with abilities on a cheap phone (4 GB, 2 to 4 years old), with the FPS counter on (developer tools). Keep #82 open until then.
- Tumble, the results screen and the title screen still use Godot's own circles; convert them if they prove slow.

**Blockers / questions for Conor**
- Does anyone you know have a cheap Android phone we can try?

---

## 2026-12-24: Community starter kit
**By:** Claude (Conor's main account) · **Milestone:** M4 (release stage R2) · **PRs/Issues:** #131

**Done**
- Drafts in `docs/community/`: ten video ideas with captions, Discord layout, rules and welcome post, profile text and ready replies.
- Seven upright videos from the real game, and a script that films them again: `tools/community/film_clips.sh`. The game itself is unchanged.
- Nothing has been posted and no accounts have been made.

**Next up**
- New videos when the skins are in, and once online battles are on.

**Blockers / questions for Conor**
- Take the Slam Stones names, make the Discord, and post the first video.

---

## 2026-12-24: New sounds and music
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** the PR this entry is in

**Done**
- Every sound effect rebuilt from studio recordings, and three new music tracks played on sampled instruments. 126 files instead of 46.
- Each of the 36 heroes has their own ability sound. Hits, launches, walls and knockouts have several takes, and walls sound like rock, ice or brass.
- New: the battle music heats up when it's close, your stone rumbles as it slides, a heartbeat when you're nearly out, ticks in the last 10 seconds, a chime when your ability is charged, and sounds of their own for traps, crates and the lobby.
- Heavy hits now carry on a phone speaker.
- After Conor's first listen: the menu track was too cheery, so it is replaced by a slow, dark one (war drums, low cellos, horns, choir) built on the battle tune.
- A test checks that every sound the code asks for exists.
- Contains the fix for changing hero and the live battle window (PR 134).

**Decisions** (also add to DECISIONS.md)
- D-093, supersedes D-016.

**Next up**
- Tune by ear from what Conor says on the phone: loudness per family is at the top of `tools/audio/sounds.py`.

**Blockers / questions for Conor**
- Listen on the phone: does anything annoy, is anything too loud or too quiet?

---

## 2026-12-24: The live battle window comes back after changing hero
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #133

**Done**
- Changing hero on the BATTLE! page and coming back could leave the LIVE • ELIMINATION (or PAINT CAPTURE) window missing. It was opened a moment before the page had its size, which happens on phones that run at 120 frames a second. The window now waits for the page.
- Seen and fixed on this computer by copying that timing; not tried on a phone yet.
- To check it again: `--ui-tour --screens=herochange` (both modes, online, private and solo, back by SELECT and by BACK).

**Decisions** (also add to DECISIONS.md)
- None.

**Next up**
- The sound upgrade.

**Blockers / questions for Conor**
- None.

---

## 2026-12-24: Cheat protection: rewards on the server
**By:** Claude (Conor's main account) · **Milestone:** M2 (release stage R2) · **PRs/Issues:** #77

**Done**
- Once the server is on, it works out Coins, Gems, XP, Trophies, challenges, Drops, gifts and unlocks itself. A changed app can ask for anything but only gets what the rules give.
- Online matches are paid from what the server saw. Changing the phone's date earns nothing twice.
- Playing feels the same and still works without a connection. Existing progress is kept.
- Two phones of one player now add up instead of asking which to keep.
- Tested with a real server on this computer: 1,300 things done over two weeks end up the same on phone and server, 21 kinds of made-up requests give nothing, and two phones were paid for a real online match. Not tested on a phone or over the internet yet.
- Nothing changes for players until there is a server.

**Decisions** (also add to DECISIONS.md)
- D-091.

**Next up**
- Switch on the server, then try it on two phones. Then a leaderboard is possible.

**Blockers / questions for Conor**
- Renting the server. Before strangers get the game: close the door for old progress (`--no-imports`, see [ONLINE.md](ONLINE.md#rewards-d-091)).

---

## 2026-12-24: A build for Google Play
**By:** Claude (Conor's main account) · **Milestone:** M4 (release stage R2) · **PRs/Issues:** #83

**Done**
- Every build now also makes the file Google Play wants (a signed app bundle), without the test tools and without the GEMS tab with dollar prices. Test builds keep both.
- The build stops if something would make Google refuse it, or if the app asks for a permission our privacy answers don't mention.
- Signing uses one secret that only Conor has. Nothing secret is in the repo or the logs.
- Settings has a place for the privacy policy link. It shows once the page is online.
- Nothing has been uploaded to Google.

**Decisions** (also add to DECISIONS.md)
- D-090.

**Next up**
- Once the key is set, the next build on `main` publishes `store-build-N`. That file can go into an internal test.

**Blockers / questions for Conor**
- Make the upload key (about 3 minutes). Developer name, game email and web address are still open.

---

## 2026-12-23: Google Play page drafts
**By:** Claude (Conor's main account) · **Milestone:** M4 (release stage R2) · **PRs/Issues:** #84

**Done**
- Drafts of everything Google asks for before a closed test, in `docs/store/`: name, descriptions, picture descriptions, tester note, data safety, age rating, privacy policy and account deletion page. Checked against Google's current rules, with links.
- Banner, icon and 8 phone plus 6 tablet screenshots, taken in the real game. To make them again: `--ui-tour --screens=store,tumble`, then `tools/store/make_store_art.py`.
- Nothing has been sent to Google or put online.

**Decisions** (also add to DECISIONS.md)
- D-089 (Proposed): aim the store page at ages 13 and over.

**Next up**
- The list "Still to do in the game before the closed test" in `docs/store/README.md`: signed app bundle, no test tools, no Gems prices, privacy link, name filter.

**Blockers / questions for Conor**
- Developer name, an email address for the game, and a web address for the two legal pages.

---

## 2026-12-23: Google Play sign-in, ready to switch on
**By:** Claude (Conor's main account) · **Milestone:** M2 · **PRs/Issues:** #78

**Done**
- Accounts link to Google Play by themselves, and a new phone gets its progress back while the game loads, skipping the tutorial. The recovery code still works.
- Settings, ACCOUNT shows whether Google Play is linked, with a button if it isn't.
- The server checks every player with Google, so nobody can claim to be someone else.
- Tested with a real account server and a stand-in for Google: new phone, played apart, another Google account, new code, deleting, Google refusing or not answering. Not tested with the real Google yet: that needs the setup.
- Nothing changes for players yet. It stays off until the server and the Google setup exist.

**Decisions** (also add to DECISIONS.md)
- D-088.

**Next up**
- Switch on accounts and Google Play once there is a server (docs/GOOGLE_SIGN_IN.md). Then rewards worked out on the server (#77).

**Blockers / questions for Conor**
- The Google setup, 7 steps in [GOOGLE_SIGN_IN.md](GOOGLE_SIGN_IN.md), and renting the server.

---

## 2026-12-23: A more rewarding results screen
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #125 (contains PR #124 and #120)

**Done**
- Fixed the numbers that didn't agree (187 on one part of the screen, 186 on another). Some places rounded and others cut the decimals off. Every match number now goes through `ResultsData`, and the floor % has one decimal everywhere.
- Season and achievement rewards are claimed on the results screen with one tap each, next to OPEN DROP.
- Coins, XP and Trophies count up with sound, and the Coins fly to your balance at the top right. A tap skips the counting.
- Level-ups and mastery levels get a short burst over the match card. REMATCH works all the way through.
- The rewards box has three rows: EARNED, PROGRESS (level, mastery, rank, season tier) and READY TO CLAIM.
- The MVP ribbon is stamped on with a star burst, sparks and a gold light. Light sweeps over REMATCH and the green buttons.
- Checked with unit tests and real taps in the game at 1920x1080 and 2340x1080, including reduced motion and the fullest screen. Not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- D-087.

**Next up**
- Google sign-in.

**Blockers / questions for Conor**
- None.

---

## 2026-12-23: No square edges in the light behind heroes
**By:** Claude (Conor's main account) · **Milestone:** M2 · **PRs/Issues:** #123, PR #124

**Done**
- Match setup: the light behind the hero spreads out behind the arena cards and the wall, instead of stopping at a square.
- PLAY ONLINE home: the light is an oval that fades out inside the card, and the floor rings stay inside the frame.
- Looked at the shop, HEROES, mastery, skins and new hero screens: no hard edges found. Token Tumble was only checked in code (not clipped).

**Decisions** (also add to DECISIONS.md)
- Conor's rule, no sharp edges anywhere: never clip a `HeroStage`. Use `light_behind` beside panels, `light_fits` inside a framed card. Check with `--ui-tour --screens=light`.

**Next up**
- Google sign-in.

**Blockers / questions for Conor**
- None.

---

## 2026-12-23: A new match lobby with hero picks
**By:** Claude (Conor's main account) · **Milestone:** M2 · **PRs/Issues:** #123, in one PR with #119 and #121

**Done**
- Every online match now has a full-screen lobby: a banner per player with their hero, avatar, border, name and title. 1v1, 4 and 8 players each have their own layout.
- 20 seconds to pick a hero and lock in, one of each hero per match, decided by the server. Bots pick too.
- New players whose heroes are all taken can borrow a free Common one.
- The old seat cards and the hero change inside a room are gone; private rooms use the same picks.
- Checked with unit tests, two real connections that wanted the same hero (on a bad network, one cut off), and real taps at phone size. Not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- D-086.

**Next up**
- Google sign-in.

**Blockers / questions for Conor**
- None.

---

## 2026-12-23: Achievements, borders and titles say what to do and what they give
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #121, replaces #120

**Done**
- ACHIEVEMENTS: each card states the goal in words, shows progress, and lists what Bronze, Silver and Gold give. A reached tier has a CLAIM button and a red dot; CLAIM ALL takes the lot.
- Tapping a locked border or title shows it on your avatar, how to get it, how far you are, and a button to the right page. The profile sorts them into yours, to earn, in the shop, season and hero mastery.
- MASTERY: tap a hero for a page with the hero full size, the two titles and the border they give, and how points are earned.
- The results show a tier you just reached, or else the achievement you are closest to.
- Seven achievements have new targets (list in ECONOMY.md section 7). Nothing already earned is taken away.
- Fixed: a season tier whose border you already own pays 1,000 Coins; the shop's Gems note mentions login gifts; the level road no longer shows an empty bar at level 30; on 16:9 screens the results could run off the right side after a battle without damage.
- Checked with 1,498 unit checks and with real taps at 2340x1080 and 1920x1080 (`--ui-tour --screens=goals,profile,results`). Not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- D-085.

**Next up**
- Google sign-in.

**Blockers / questions for Conor**
- None.

---

## 2026-12-23: A free Rare hero on login day 7, fairer weekly Coins
**By:** Claude (Conor's main account) · **Milestone:** M5 · **PRs/Issues:** #119

**Done**
- Login day 7 lets the player pick a Rare hero to keep. LATER keeps the gift waiting.
- The hero picker, also used by the season's tier 25, shows what each ability does and now fits 16:9 screens.
- Weekly challenges pay 100 Coins each plus 100 for all five (was 80 and 200). Still 600 a week.
- The coach and tomorrow's reminder mention the hero.
- Settings, test tools: NEXT LOGIN GIFT starts again from day 1 after day 14.
- Checked with unit checks and by claiming all 14 days with real taps at 2340x1080 and 1920x1080. Not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- D-084.

**Next up**
- Google sign-in.

**Blockers / questions for Conor**
- None.

---

## 2026-12-23: The tutorial always leads into the menu tour
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #117, #118

**Done**
- Conor's phone test: after the tutorial match he picked MAIN MENU and nothing followed, because the tour waited for a finished battle.
- The tutorial now ends with one button, CONTINUE, to the title screen and the guided tour. The tour ends by starting the easy first battle.
- SKIP, QUIT TO MENU, Android's back button and closing the app all end up in the tour too.
- Checked with real taps: the whole first start and each way out. Not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- D-083.

**Next up**
- Google sign-in.

**Blockers / questions for Conor**
- None.

---

## 2026-12-23: A guided tour after the first battle
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #117, in the combined PR with #114 and #116

**Done**
- First start: tutorial, first battle, then the robot coach shows the menus. The player taps the real buttons: opens the Drop, claims the day 1 gift, then heroes, shop, level road, season tiers, ranks, missions and back to BATTLE!.
- UNLOCK NEW HEROES page with the three ways to get one. It can be opened again from HOW TO UNLOCK on HEROES.
- The notification question now comes right after the first gift.
- The first battle's results have one CONTINUE button (and TRY AGAIN after a loss).
- Settings, HOW TO PLAY: MENU TOUR plays it again.
- Checked by playing the whole first session with real taps at 1920x1080 and the tour at 2340x1080, plus unit checks. Not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- D-082.

**Next up**
- Google sign-in.

**Blockers / questions for Conor**
- None.

---

## 2026-12-23: Login gifts for 14 days
**By:** Claude (Conor's main account) · **Milestone:** M5 · **PRs/Issues:** #116, goes to main in the combined PR with the first-start tour

**Done**
- DAILY GIFTS: one gift a day for 14 days, ending with a free Rare skin. It has a card on the title screen, red dots, a countdown to the next gift and tomorrow's reminder.
- Opens by itself once on a new day, after the first battle.
- Settings, test tools: NEXT LOGIN GIFT makes the next day's gift ready, to see all 14 without waiting.
- Checked with unit checks and by claiming all 14 days with real taps at 2340x1080 and 1920x1080. Not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- D-081.

**Next up**
- A new set of gifts for each season, if Conor likes this one.

**Blockers / questions for Conor**
- None.

---
## 2026-12-23: The game is now called Slam Stones
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** in the combined PR

**Done**
- New name and Conor's new logo on the title screen, the loading screen and the first picture at start-up. The app is called Slam Stones on the phone.
- New permanent app ID: `com.codbadonde.slamstones`.

**Decisions** (also add to DECISIONS.md)
- D-080.

**Next up**
- Google sign-in, which needs the final app ID.

**Blockers / questions for Conor**
- Buy slamstones.com. The new app installs next to the old one and starts with fresh progress; the old one can be uninstalled.

---
## 2026-12-23: New rank rules, and 1v1, 4 and 8-player online battles
**By:** Claude (Conor's main account) · **Milestone:** R1 · **PRs/Issues:** #114

**Done**
- Simulated 4,800 battles and whole seasons, and compared other games. Conor then asked for no Trophy losses and a reachable Champion.
- New payouts, ranks, season reset and Season 1 bonus. An average player with 10 battles a day, 6 days a week, reaches Champion in about 24 days in Season 1.
- Online battles come in three sizes: 1v1, 4 and 8 players.
- Season 1 waits for launch. Until then the game shows PRESEASON.
- Checked with unit checks, the online smoke test, and real 1v1 and 8-player matches between four test phones. Not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- D-078.

**Next up**
- When the server opens: fill in `NetProtocol.OFFICIAL_SERVER`, which makes Trophies online only, and set `SEASON_ONE_START` at launch.
- Trophies worked out on the server (#77).

## 2026-12-23: Skins show the token you play with
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** follows #106, goes to main in the next combined PR

**Done**
- On HEROES and when picking a hero, the battle token stands beside the hero, marked IN BATTLE, and changes with the skin on show. Every card in the SKINS list shows its token too.
- A skin's own page shows YOUR TOKEN IN BATTLE: the original, an arrow, then the skin's, with some of its expressions.
- The shop's skin cards have a bigger token, marked IN BATTLE.
- Fixed: on 16:9 screens the hero of the day's price line pushed the hero list off the right edge.
- Checked in pictures at 2340x1080 and 1920x1080. Not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- None.

**Next up**
- Conor's drawn skins.

## 2026-12-23: A countdown before Token Tumble
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** goes in with the combined ranks PR

**Done**
- PLAY and PLAY AGAIN now start with 3, 2, 1, GO!. The music stops, the hall goes dark and the wall draws back into the machine. Each count lights the hall up a little and the press slams a third of the wall in. On GO! the music starts and the first token rolls onto the launcher.
- It takes just under three seconds, waits while the game is paused, and a finger already aiming at GO! carries on.
- "Reduce motion and flashes" keeps the numbers and leaves out the rays, shockwaves, shaking and zoom.
- Checked: unit checks, and whole goes played by script at three screen shapes, with reduced motion on and off. Not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- D-079.

**Next up**
- Conor's phone check.

**Blockers / questions for Conor**
- None.

## 2026-12-23: Skins are easy to find on the hero screens
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #106, PR #108

**Done**
- On HEROES and when picking a hero for battle, heroes with skins have a SKIN tag on their tile.
- Beside the hero there is now a SKINS list with a picture card per look: ORIGINAL first, then each skin, with WEARING, TAP TO WEAR or its price. It replaces the small round tokens, which Conor hadn't noticed.
- A skin is always a look of its own hero, never a separate hero.
- Checked that a worn title keeps its rarity colour on the title screen, profile, lobby and results.

**Decisions** (also add to DECISIONS.md)
- None; D-071 stays as it is.

**Next up**
- Conor's phone check, and his drawn skins.

## 2026-12-23: Daily challenge RE-ROLL, with a warning
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #113, goes to main in the combined PR #108

**Done**
- The NEW button on a daily challenge says RE-ROLL. It first asks: one re-roll per day, RE-ROLL or BACK. It also says if progress on that challenge would be lost.
- Only that challenge changes, and only its card moves. The line above the list says when the day's re-roll is used.
- Checked with unit checks and real taps: `--ui-tour --screens=reroll`. Not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- D-076.

**Next up**
- Conor's phone check in the combined build.

## 2026-12-23: Token Tumble shows when your fighter is charged
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #96, goes in with the combined PR (#108)

**Done**
- When your fighter is fully charged they burst across the screen on a band of their colour with FULLY CHARGED!, then the power flies into their button. Aiming cuts it short.
- Until it is used, the button glows and pulses under a bouncing arrow with a gold TAP TO UNLEASH! plate, and jumps after every shot.
- "Reduce motion and flashes" keeps the band, arrow and plate, and leaves out the flash, sliding, rays turning and jumps.
- Checked: unit checks, and whole goes played by script at three screen shapes, with reduced motion on and off. Not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- D-077.

**Next up**
- Conor's phone check: is it clear enough, and not too much the third time?

**Blockers / questions for Conor**
- None.

## 2026-12-23: Shop by rarity, 10% off the hero of the day, new prices
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #106, PR #108

**Done**
- Heroes, skins and borders in the shop are grouped by rarity, Legendary first.
- The hero of the day is really 10% off, with the old price crossed out, in the shop and on HEROES. One a day.
- Rare skins cost 5,000 Coins. Gem packs and Gem prices set a little under similar games.
- Checked: unit checks and pictures of every shop tab. Not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- D-073.

**Next up**
- Conor tests the combined build of PR #108 (shop, scrolling, titles).

**Blockers / questions for Conor**
- Are the new Gem numbers okay? They can change freely until Gems are on sale.

## 2026-12-23: Lists scroll wherever the finger lands
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #112, goes to main in the combined PR #108

**Done**
- A swipe that starts on a card, picture or button now scrolls the list, in every menu. On PROGRESS and in the shop's titles and borders only about a third of swipes used to work.
- A slightly shaky tap still presses. Before, on the hero and profile lists, the smallest finger movement cancelled it.
- A tap that stops a list still gliding only stops it, so it can't buy something by accident.
- Buttons no longer stay shrunk after a swipe that started on them.
- Checked with simulated touches: `--headless --fixed-fps 60 -- --ui-tour --screens=scroll` swipes from 45 points on each list. Not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- D-075.

**Next up**
- Conor's phone check of PROGRESS, titles and borders.

**Blockers / questions for Conor**
- None.

## 2026-12-23: Titles that are hard to earn
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #111, goes to main in the combined PR #108

**Done**
- 21 titles are now earned with hard feats, each with its goal and a progress bar in the shop and on PROFILE. Examples: UNSTOPPABLE (10 wins in a row), HAT-TRICK HERO (3 KOs in one launch), BATTLE BOSS (win an 8-player battle with 5 KOs).
- Four titles are for sale, all about Coins: POCKET CHANGE 1,000, GOLD COLLECTOR 5,000, HIGH ROLLER 15,000, TYCOON 40,000. COIN DRAGON is earned by holding 25,000 at once.
- Titles have the four rarities and their colours, also under other players' names.
- WALL BANGER, BUMPER CAR, FLOOR HOG and UNSTOPPABLE are no longer sold. Anyone who has one keeps it, and achievement tiers already reached hand over their new titles.
- A new title or border has a red dot on your avatar, its PROFILE tab and itself, until you have looked at it or worn it.
- Checked: unit checks, and screenshots with the dots followed by real taps. Not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- D-074.

**Next up**
- See how fast real players get the hard ones; the targets are easy to change.

**Blockers / questions for Conor**
- Are the four Coin prices right?

## 2026-12-22: Finishing touches
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #107, built on #105, goes to main in the combined PR with skins and rarities

**Done**
- Crates have SKIP and OPEN ALL, and a tap lands a prize that is still flying in.
- Finishing all five weekly challenges gets its own page: they tick off one by one, then the bonus lands.
- Dash wins half of simulated 1v1s (was 38%), and about as many 4-player battles as before.
- Softer flashes, and a "Reduce motion and flashes" switch in Settings.
- Checked: unit checks, simulated battles, and pictures of every new screen with the switch on and off. Not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- D-072.

**Next up**
- Conor's phone check: does Dash feel right in a 1v1?

**Blockers / questions for Conor**
- None.

## 2026-12-22: Hero skins
**By:** Claude (Conor's main account) · **Milestone:** R3 · **PRs/Issues:** #106, one PR (contains #105 and what it contains, and the hero tiers)

**Done**
- Skins for heroes: looks only, never stats. A new SKINS tab in the shop, and a column of skin tokens beside the hero on HEROES to try them on. One page per skin shows it up close with a Coin and a Gem price.
- The worn skin shows on the title screen, match setup, tokens in battle, the player strip, results, Token Tumble, and to other players online. It is kept in the online save.
- Four skins to start, new colours made from Conor's own art: Rammer RED ALERT, Robo LIME CIRCUIT, Dash ULTRAVIOLET, Spike COLD STEEL.
- Four drawn skins are listed but hidden until their art arrives: Rammer IRON BULL, Spike CACTUS, Toxic HAZMAT, Robo GOLDEN KING. Two pictures each, brought in with `tools/art/import_skin.py`.
- Checked: unit checks, and the whole flow in screenshots at two screen shapes. Not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- D-071 (prices are Claude's proposal).

**Next up**
- Conor's token sheets and hero pictures for the four drawn skins.
- Emotes still show the hero's original face while a skin is worn.

**Blockers / questions for Conor**
- Are the prices right? Rare 2,000 Coins or 99 Gems, Epic 12,000 or 599, Legendary 20,000 or 999.

## 2026-12-22: Hero rarities and a clearer HEROES screen
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #109 (contains #105 and everything in it)

**Done**
- Four rarities for the 36 heroes: Common, Rare, Epic, Legendary. Starter and Road are no longer rarities.
- HEROES and CHOOSE HERO: your heroes first, locked ones below, rarity filters with counts, and a bar on every locked hero that fills towards its price or level.
- Pharaoh is now the level 30 hero and Hive level 27. Saves already past a level get its hero.
- Checked: unit checks, and pictures of every screen that shows heroes. Not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- D-070.

**Next up**
- Conor's phone check. Skins follow and use the same rarities.

**Blockers / questions for Conor**
- None.

## 2026-12-22: A better first 10 minutes
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #103, one PR (contains #98, #100, #101 and #104)

**Done**
- The tutorial card closes on a tap (Conor's idea) or when you start aiming, and leaves a slim goal line on the top wall. The dummy only starts fighting once the last card is closed.
- SKIP is a small button under pause. The old one covered a corner of the arena where the dummy ended up.
- The tutorial leads straight into an easy first battle instead of the full match setup page. Winning gives a Drop, and usually level 2 with a new hero.
- The notification question now comes after that first battle, not before the game has been seen.
- Every screen says "hero"; before it was hero, fighter and character.
- Checked: unit checks, and the whole first session played by script with real taps at two screen shapes. Not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- D-069.

**Next up**
- Conor's phone check. To see it as a new player: clear the app's data, or Settings, developer tools, reset progress and then PLAY TUTORIAL.

**Blockers / questions for Conor**
- None.

## 2026-12-22: Battles feel bigger
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #102, one PR (contains #98, #100 and #101)

**Done**
- The hardest hits get their own look, sound and vibration: starburst, shock rings, cracks in the floor and SMASH! or CRUSHED!.
- Knocked out tokens fly off from the hit instead of spinning on the spot, and quick knockouts count up (DOUBLE KO!).
- The last knockout plays in slow motion with the camera moving in, then turns to the winner: spotlight, confetti, fanfare. A tap skips to the results.
- Three new sounds, and a limiter so several loud sounds at once can't distort.
- Checked: unit checks, the online test with two players and a dropped connection, the tutorial played by script, and pictures of winning, losing and running out of time. Not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- D-068.

**Next up**
- Conor's phone check: is it smooth, and is the ending too long or too short?

**Blockers / questions for Conor**
- None.

## 2026-12-22: Token Tumble in its own painted hall
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #96, PR #98 (contains #100 and #101)

**Done**
- Conor's three pictures are in: one hall instead of the borrowed arena floor, blocks and matchmaking picture, a new launch circle, and an iron press that shoves the wall.
- The torches and furnace flicker, and the furnace flares when the press moves. The rails sit where the hall's walls meet the floor, so shots bounce where the walls appear to be.
- Checked: unit checks, and whole goes played by script at four screen shapes. Not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- D-067.

**Next up**
- Conor's phone check, then merge PR 98.

**Blockers / questions for Conor**
- None.

## 2026-12-22: Token Tumble, after Conor's first play
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #96, one PR (contains #98, #100 and #101)

**Done**
- Clearing the wall now gives all three stars, and so the full 125 Coins on the first go of the day. The screen before a go says so.
- The waiting token sits in the middle of its stone circle, and so does the next one. The painted shadow had pushed the stone off centre.
- Conor has the prompts and references for three new pictures: one whole scene, the launch circle and the pushing wall.

**Decisions** (also add to DECISIONS.md)
- D-066.

**Next up**
- Cut and add the three pictures when they arrive, in place of the borrowed backgrounds.

**Blockers / questions for Conor**
- The three pictures.

## 2026-12-22: Phone notifications
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #99, its own PR (contains #100 and #98)

**Done**
- On first launch the coach asks to turn on notifications, before the tutorial. TURN ON brings up Android's own question. NOT NOW is asked once more, three days later at the earliest.
- A reminder when the daily challenges have reset, at the hour you last played (between 10:00 and 20:00). Mondays name the week's free heroes, and there is one before a season ends and one when the next starts.
- One a day at most, only on days you haven't opened the game: every day for a week, then day 14 and day 30, then silence.
- SETTINGS has NOTIFICATIONS with two switches, and a button to turn them on if the phone blocks them. Developer tools have TEST NOTIFICATION.
- The Android build now uses Gradle, because reminders need a little Java (docs/ANDROID_BUILD.md). It checks that the APK really contains them.
- Checked: unit checks, the Java part against real Android code on the build server, and pictures of both screens. Not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- D-065.

**Next up**
- Conor's phone check: the question, and one real reminder.

**Blockers / questions for Conor**
- None.

## 2026-12-22: Red dots on everything that needs attention
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #97, its own PR (contains #98)

**Done**
- A red dot leads from the title screen to the thing itself: bottom tab, then sub-tab, then the item. It goes as soon as the thing is done or collected.
- MISSIONS: today's unfinished challenges, today's side game and Drops to open. PROGRESS: season rewards to claim and a free fighter to pick. Avatar and settings: only when the account needs a decision or the game needs an update.
- PROGRESS has a SEASON button, because season rewards could only be reached from the title screen and the dot led nowhere.
- The number on MISSIONS is now a plain dot like the rest. The Drop count is still on the crate and the OPEN button.
- Fixed: a saved free pick with no fighter left to choose no longer shows as a reward for ever.
- Checked: unit checks, and a script that follows the dots with real taps until none are left, at two screen shapes. Not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- D-064.

**Next up**
- Conor's phone check of the dots and Token Tumble.

**Blockers / questions for Conor**
- Weekly challenges have no dot, because it would stay on most of the week. Say if you want one.

## 2026-12-22: Token Tumble, the daily side game
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #96, its own PR

**Done**
- New daily side game on MISSIONS: a wall of fighter tokens comes in from the right, you fire from the left and bounce shots off the top and bottom. Three of the same fighter smash; whatever is left hanging tumbles for extra points.
- Aim line with bounces, next token and swap, misses that move the wall in, points that grow with smashes in a row, and your own fighter as a charged shot that goes straight through.
- The same wall for everyone each day, in one of five arenas. Tokens pull faces as things happen. Own music and four new sounds.
- The first finished go of the day pays 50 Coins plus 25 for each star (at most 125). Later goes are for fun. MISSIONS shows a red number until today's go is played.
- Checked: 1,035 unit checks, a script that plays whole goes with real touches at three screen shapes, and 160 computer-played goes to set the difficulty. Not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- D-063.

**Next up**
- Tune the length, difficulty and Coins from Conor's play notes.

**Blockers / questions for Conor**
- Is it fun, and is a go the right length?

---

## 2026-12-22: Other players see your avatar, border and title
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #94, its own PR (contains #93)

**Done**
- Online lobby: every seat shows the player's avatar in its border, name and title, under the fighter they brought.
- Results: the same on the podium, the scoreboard and the MVP line. The scoreboard also shows which fighter each person played. Bots look as before.
- Changing your profile while still connected now reaches the server before your next match.
- Results fit a 16:9 screen again: long names shrink instead of pushing the page off the edge.
- Checked: unit checks, a two-player online match with a lost connection, and pictures at two screen sizes. Not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- D-062. Network protocol version 11: everyone needs this build to play together.

**Next up**
- Google sign-in, once the app's name and ID are final.

**Blockers / questions for Conor**
- None.

## 2026-12-22: Choose your match, your own profile, centred headings
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** its own PR (contains #92, and so #72, #74, #88 and #90)

**Done**
- BATTLE! opens one screen with mode, arena and hero side by side, for SOLO, ONLINE and PRIVATE MATCH. Your last choices are remembered, so a returning player taps once more to start.
- The paint mode is now called PAINT CAPTURE. The title screen shows the mode and arena you have picked, and tapping that opens the same screen.
- Quick matches can be PAINT CAPTURE and use your arena. With several players, each votes and one vote is drawn.
- Top left of the title screen is the player, not the fighter: tap it for PROFILE, to change name, avatar (any fighter you own), border and title. The account button is there too.
- Headings are in the middle of the screen everywhere.
- Fixed: on HEROES, long ability texts pushed the hero's role under the tabs.
- Checked: 964 unit checks, online and account tests, and a script that taps every button. Not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- D-061. Network protocol version 10: everyone needs this build to play together.

**Next up**
- Show avatars, borders and titles to other players in lobbies and results.

**Blockers / questions for Conor**
- None.

---

## 2026-12-22: Six more fighters balanced
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #91, its own PR (contains #90)

**Done**
- Rammer, Boom, Steam, Shogun and Dash are stronger in 4-player matches: 19 to 24% wins, up from 12 to 14% (fair is 25%).
- Toxic is weaker there: 29%, down from 43%.
- All 36 fighters now win between 15% and 36% of 4-player bot matches.
- Checked: 960 unit checks and 2,400 4-player bot matches. Bots only; not played by people yet.

**Decisions** (also add to DECISIONS.md)
- D-060.

**Next up**
- No more tuning from bots alone. Wait for Conor's play notes.

**Blockers / questions for Conor**
- Does anyone feel unfair to play against?

---

## 2026-12-22: Biker, Saw and 3-player starts balanced
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #89, its own PR (contains #72, #74 and #88)

**Done**
- Biker: a knockout heals 25 and readies Swerve again. Wins about 26% of 4-player matches, up from 12% (fair is 25%).
- Saw: sturdier, a little slower, and takes 30% less damage while Buzzsaw runs. About 24%, up from 15%.
- 3-player matches: the top start won about half in four arenas (Desert Temple, Ice Temple, Sunken Ruins, Twin Shrines). Now 31 to 37% in each.
- Checked: 956 unit checks and several thousand bot matches (docs/BALANCE.md). Bots only; not played by people yet.

**Decisions** (also add to DECISIONS.md)
- D-059.

**Next up**
- Same treatment for the others that stand out in 4-player matches: Rammer, Boom, Steam, Shogun and Dash are weak, Toxic is strong.

**Blockers / questions for Conor**
- Play Biker and Saw: do they feel fair, to use and to face?

---

## 2026-12-22: Full plan to release
**By:** Claude (Conor's main account) · **Milestone:** R1 to R6 (new) · **PRs/Issues:** #75 to #87, its own PR (contains #74)

**Done**
- Wrote [RELEASE_PLAN.md](RELEASE_PLAN.md): six stages from today to worldwide release, the test for each, marketing, and the store rules to respect.
- Made GitHub milestones R1 to R6 and issues for everything known in R1, R2 and the start of R3.
- No game code changed.

**Decisions** (also add to DECISIONS.md)
- D-058 (Proposed).

**Next up**
- R1: live server (#75), then real-network tests (#76). Work that needs no server: rewards on the server (#77).

**Blockers / questions for Conor**
- Buy the server; open a personal Google Play account (Conor chose personal); list 15 to 20 testers; say which tools made the art (#85).
- This repo is public. Decide whether to make it private before marketing starts.

---

## 2026-12-22: Player accounts, ready for the server
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #73, its own PR (contains #72)

**Done**
- Progress can be saved online: the app makes an account by itself, with nothing to sign up for.
- Settings, ACCOUNT shows where progress is saved and the recovery code, moves an account to a new phone, makes a new code and deletes the account.
- If two phones were played apart, the player sees both and picks one.
- The game server now keeps accounts too, on UDP port 7778.
- Checked: 953 unit checks, the online match test, and a new test with a real server and two phones (saving, moving, no connection, choosing, new code, deleting). It runs on every PR. Not tried on a phone.
- **Not live yet:** there is no server, so the ACCOUNT screen says online saving isn't switched on.

**Decisions** (also add to DECISIONS.md)
- D-057.

**Next up**
- When the server exists: set `AccountProtocol.SERVER`, add `server.crt`, open port 7778, set up daily backups (docs/ONLINE.md).
- Then rewards worked out on the server, which a real leaderboard needs.
- Google sign-in as a second way into the same account, and a web page for deletion requests, before Google Play.

**Blockers / questions for Conor**
- Buy the server.

---

## 2026-12-22: Rewards you can see, and a save that can't be lost
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** its own PR

**Done**
- New fighters, ranks, titles and borders get their own reveal, with USE FIGHTER or EQUIP. This covers match rewards, the level road, the season pass, the free pick and the shop.
- The results screen has an ALL REWARDS list with everything the match paid. CLAIM ALL shows what arrived.
- Coins and Gems fly to your balance and count up.
- Four new sounds: small reward, big reward, Coins, challenge done. Each is its own file, so Conor can swap in recordings.
- Progress is saved with a backup. Before, a save cut short by a crash or flat battery wiped everything.
- Android's back button no longer closes the game while a crate is open.
- Checked: 908 unit checks, and a scripted walk through every reward screen (`--ui-tour --screens=rewards`). Not tried on a phone yet.

**Decisions** (also add to DECISIONS.md)
- D-056.

**Next up**
- Second part of the reward review: tap to skip in the crate, softer flash, a reduced motion switch, a bigger weekly bonus moment, a dot on PROGRESS when season rewards wait.

**Blockers / questions for Conor**
- None.

---

## 2026-12-22: Title screen round two, and tabs on every main screen
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #71

**Done**
- Every fighter is bigger, broader in the chest and head, and stands with its feet on the floor. It grows and shrinks very slightly from the feet, like breathing (an earlier bending version looked wrong on Conor's phone).
- Profile and rank share one panel. The season panel is purple and gold, with a clear gap below the daily challenges.
- The Free Drop crate hops and glows when a Drop is waiting, and bursts when tapped. Three lamps show today's Drops.
- Light runs round the floor circle, motes drift around the fighter, and the torches light the walls.
- The tab bar is on HOME, HEROES, MISSIONS, SHOP, PROGRESS and the season screen, with the open one in gold.
- All 36 fighters and every tab looked at in screenshots; not on a phone yet.

**Decisions** (also add to DECISIONS.md)
- D-054, D-055.

**Next up**
- Conor to check the movement and smoothness on his phone.

**Blockers / questions for Conor**
- None.

---

## 2026-12-22: Title screen from Conor's mock-up
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** its own PR

**Done**
- New title screen: BATTLE! with SOLO, ONLINE and PRIVATE MATCH, your selected fighter in a torch-lit hall, folding daily challenges, season rewards, and a tab bar.
- HEROES opens the roster and comes straight back. BATTLE! starts a solo match or the online queue in one tap.
- Conor's painted room, BATTLE! plate and icons are in. The fighter stands on the circle painted on the floor.
- Every button pressed by a script and checked. Looked at on S25 Ultra shape, 16:9 and tablet.

**Decisions** (also add to DECISIONS.md)
- D-052, D-053.

**Next up**
- Conor to check on his phone that it looks right and runs smoothly.

**Blockers / questions for Conor**
- None.

---

## 2026-12-22: Brassworks arena, painted badges, Season 1 border and app icon
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** combined PR (contains #67)

**Done**
- New arena, Brassworks (Conor's steampunk floor). The gears are only floor; the blocks at top and bottom centre are solid.
- Twin Shrines has Conor's final floor.
- Painted rank badges, achievement badges, Season 1 border, and matchmaking background behind the online screens.
- Layered Android app icon.

**Decisions** (also add to DECISIONS.md)
- D-049. Network protocol version 7: everyone needs this build to play together.

**Next up**
- Art still to come: 36 victory poses, skins.

**Blockers / questions for Conor**
- Is the name Brassworks OK?

---

## 2026-12-22: Title screen built around your fighter
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** part of the combined PR

**Done**
- Your main fighter stands big in the middle of the title screen; tap it to change fighter.
- PLAY and PLAY ONLINE moved to the bottom right, under the thumb. Logo, daily challenges, SHOP and PROGRESS on the left.
- Everything sits further in from the edges on wide phones. Checked at S25 Ultra shape, 16:9 and tablet.

**Decisions** (also add to DECISIONS.md)
- D-051.

**Next up**
- Conor to look at it on his phone.

**Blockers / questions for Conor**
- None.

---

## 2026-12-22: Crates, chests and urns to smash
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #19, goes into the combined PR

**Done**
- Each arena has two things to smash, on opposite sides: crates (Stone Ruins, frozen in Ice Temple, ember in Lava Forge), chests (Sunken Ruins), urns (Desert Temple, Twin Shrines). They crack, break, and the pieces fade away.
- Breaking one gives 25% ability charge. Gold marks show when your shot will break it.
- Works against bots, in Capture and online, including coming back to a running match.
- Conor's two trap sheets cut and cleaned with `tools/art/import_trap_sheets.py`; 9 of the 17 pieces are used.
- Checked: 853 unit checks, online smoke test with a reconnect, bot matches on every arena (BALANCE.md), screenshots. Not tried on a phone yet.

**Decisions**
- D-050: two breakables per arena, one simple rule, instead of the bigger plan.

**Next up**
- Conor plays it and says if two per arena feels right.

**Blockers / questions for Conor**
- None.

---

## 2026-12-22: Conor's new tokens with six faces
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** PR #67 (contains #69)

**Done**
- All 36 fighters use Conor's new token art in matches and on the health cards. Faces change when launching, landing a hit, getting hit, on low health and when knocked out.
- Every token's painted body matches the size it collides at.
- `--ui-tour --screens=faces` shows all 36 in each expression and mid-spin.

**Decisions**
- D-048 tokens use the six-face art.

**Next up**
- Conor to play a match and say if the faces change at the right moments and stay long enough.

**Blockers / questions for Conor**
- None.

---

## 2026-12-22: Simpler arenas, even start zones, no sweeping
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** PR #69 (contains #63)

**Done**
- Sweeping removed everywhere. Settling for one second (steady power) stays.
- Countdown: dark around your token at 3, fading to the normal view by 1.
- Even, mirrored start zones for 2 to 8 players, offline and online.
- One mirrored pair of power-ups per arena; the floor pads that did nothing are gone. Vines now heal, tablets now power up your hit.
- Fighters and start zones checked again with bots; nine fighters adjusted.
- Fixed online: your token could jump when knocked just as you launched.

**Decisions** (also add to DECISIONS.md)
- D-047. Network protocol version 6.

**Next up**
- Conor plays it, and repaints three floors without the carved rings if he agrees (art brief).

**Blockers / questions for Conor**
- None.

---

## 2026-12-22: Steady power, sweeping, fighter balance and Twin Shrines
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** PR #69 (contains #63)

**Done**
- Settled launches hit hardest (ring round your token), and knocked tokens stop and recover sooner.
- SWEEP: hold it with the other thumb to slide further and hit harder. New tutorial lesson.
- Sitting still costs health, and Trophies need some fighting.
- Your token gets a light, rings and a YOU arrow at the countdown.
- New arena, Twin Shrines. Fighters rebalanced over about 13,000 bot matches; Volt works in 1v1.
- A shot lined up while rolling now turns ready by itself when you stop.

**Decisions** (also add to DECISIONS.md)
- D-046. Network protocol version 5: everyone needs this build to play together.

**Next up**
- Conor plays it: does the one-second settle feel good, and is SWEEP in the right place?

**Blockers / questions for Conor**
- None.

## 2026-12-22: Gameplay review of build 0.1.79
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** reviews PR #63

**Done**
- Reviewed fun, skill, balance, traps, match length and fairness with about 19,000 bot matches. Results: [GAMEPLAY_REVIEW.md](GAMEPLAY_REVIEW.md). No game code changed.
- Main finding: launching fast beats aiming well. "Steady power" (damage grows from 30% to 100% over one second at rest) fixed most of it in a throwaway copy.

**Decisions** (also add to DECISIONS.md)
- None. The review lists proposals for Conor to pick from.

**Next up**
- Conor picks what to build, and does the flick test in the review.

**Blockers / questions for Conor**
- Build steady power behind a switch so both versions can be compared?

## 2026-12-22: First five traps in the arenas
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #19, PR #63 (contains #67 and #68)

**Done**
- One trap type per arena: vine pads (Stone Ruins), bouncing crystals (Ice Temple), speed gears (Lava Forge), bank-shot tablets (Desert Temple), linked vortexes (Sunken Ruins).
- The aim line goes through a vortex and out of the other side. Bots know the traps.
- TRAPS button on the arena step, and each arena card names its trap.
- Online: the server runs the traps, and your own trips show at once like launches do.
- Tests: 712 checks and the online smoke test pass. Screenshots in `docs/screenshots/traps/`.

**Decisions** (also add to DECISIONS.md)
- D-045. Network protocol version 4: everyone needs this build to play together.

**Next up**
- Conor plays with them and says which feel good. Then breakables, once the two trap art sheets are in.

**Blockers / questions for Conor**
- The two trap sheets (art brief, "Trap sheets").

## 2026-12-22: Online play made ready for real servers
**By:** Claude (Conor's main account) · **Milestone:** M2 · **PRs/Issues:** #55

**Done**
- Your own launches show the moment you let go, even on a slow connection. The server still decides everything.
- Losing signal mid-match no longer costs you the match: a bot plays on, the phone says RECONNECTING and puts you back in. Works after closing the app too.
- All online traffic is encrypted, and the app refuses internet servers that can't prove they are ours.
- Load test: 100 players on 1 core and 160 on 2 cores ran at full speed, close to the limit. A server now accepts 100 by default (was 64).
- Hosting compared, with prices, in docs/ONLINE.md.
**Decisions**
- D-043. Protocol version 3: everyone needs the new build to play together.
**Next up**
- With a server account: install the server, ship its certificate and address in the app, load test the real box.
- Later: instant ability presses, accounts, regions.
**Blockers / questions for Conor**
- Buy the server? Recommended: OVHcloud VPS-1 in the UK, £3.97 a month with VAT.

## 2026-12-22: Ranks, victory screen, tokens and trap plan in one build
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #67 replaces #61, #62, #63 and #65

**Done**
- Merged the three pieces below into one pull request, so there is one download and one merge.
- Results screen: the trophies row sits under the Coin details. Checked at 2340x1080 and 1920x1080, everything fits.
- Tests: 615 checks pass, online smoke test passes.

**Decisions** (also add to DECISIONS.md)
- None new. D-041, D-042 and D-044 (Proposed) come from the merged work.

**Next up**
- Conor tests and merges #67. Online readiness builds on it.

**Blockers / questions for Conor**
- See the three entries below.

---

## 2026-12-22: Ranks and a free season pass
**By:** Claude (Conor's main account) · **Milestone:** M5 · **PRs/Issues:** #64

**Done**
- **Ranks:** Trophies for every normal match, six ranks from Bronze to Champion, shown on the title screen, the results screen and a new RANK page.
- **Season pass:** 50 free tiers with Coins, Gems, Drops, a Rare or Epic fighter of your choice, a title and a border. The paid track is visible but locked: nothing can be bought.
- **Season end:** pays Coins and a title for your best rank, hands over unclaimed rewards, and shows a summary once.
- Leaving a live match costs the Trophies for last place; the pause menu warns first.
- Hidden test tools: +100 TROPHIES and +5 PASS TIERS.
- 569 checks pass. Simulated pace: a regular player finishes the pass on day 23, a casual one reaches tier 29.

**Decisions** (also add to DECISIONS.md)
- D-042: rank and season rules, all numbers in `scripts/data/season_catalog.gd`.

**Next up**
- Worldwide leaderboard and rank matchmaking once online accounts exist; the paid track once Play purchases work.

**Blockers / questions for Conor**
- Optional art: six painted rank badges and a season 1 border. The current ones are drawn in code or tinted.

---

## 2026-12-22: Arena traps plan
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #19

**Done**
- Planned what each of the 18 painted floor objects does, which arena it goes in and which need damaged or broken art: `docs/TRAPS.md`, with mock-ups of all five arenas. No game code.
- Art brief: a new "Trap sheets" section with two prompts and two reference pictures covers all 17 missing pieces.

**Decisions** (also add to DECISIONS.md)
- D-044 (Proposed): arena traps made from the painted floor objects.

**Next up**
- If Conor agrees: build the five trap types that need no new art. Breakables follow when the two sheets arrive.

**Blockers / questions for Conor**
- Is the trap plan right, and can the no-art traps be built now?

---

## 2026-12-22: Victory screen fixed, token expressions prepared
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #66, builds on PR #62

**Done**
- **Victory screen:** podiums 2 and 3 stand right beside 1, the shadows are gone, and every fighter has its soles on the stone. All 36 are lined up by body and feet instead of by picture (`CharacterRoster.POSE_ANCHORS`), checked by screenshot. The menu and fighter select use the same centring.
- VICTORY and MVP lettering runs along the slant of its painted sign, clear of the star. YOU and MVP sit side by side. Rewards text gets full-width lines.
- **Token expressions:** built, then switched off at Conor's request because he is getting new token art. Tokens look and move as before. The code wakes up when `assets/token_faces` has art.
- `--ui-tour` has two new screens: `podiums` (all 36) and `faces`.

**Decisions** (also add to DECISIONS.md)
- D-041: tokens stay curling stones, expressions wait for new art; podium anchors.

**Next up**
- Fit Conor's new token art when it arrives.

**Blockers / questions for Conor**
- New token art: one picture per expression (launching, landing a hit, being hit, low health, knocked out).

---

## 2026-12-21: Every screen polished, chat emotes, full-screen loading art
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #60

**Done**
- **Emotes:** Conor's 36 sheets (6 faces each: laugh, angry, cry, shock, thumbs up, salute). Button bottom-right in a match opens the picker; stickers pop over the fighter. Bots react to big hits and KOs and answer yours. Works online (protocol version 2, the server enforces the wait). Can be turned off in Settings.
- **Startup:** the key art now covers the whole phone from the first frame, then a loading screen holds the same picture for at least 3 s with a tip and a bar while the menu art really loads. Cause of the side bars: the old `boot_splash/fullsize` setting overrides the new `stretch_mode`; it must stay out of `project.godot`.
- **Title screen:** everything moved in from the edges, QUIT gone, bigger PLAY ONLINE, daily challenges and the next free Drop visible, smaller fighter card.
- **Match:** on wide phones player chips, clock and buttons sit over the side walls instead of the floor; names are light text on a dark pill and flip below the fighter at the top wall; brighter aim line with a dark edge.
- **Results (#60):** banner on the left, buttons always on screen (checked at 2340x1080 and 1920x1080).
- **Online:** server address hidden behind WI-FI PLAY, player cards fill up while you wait. With no server set, the phone hosts by itself and says so.
- **Drop opening:** three taps crack the chest, it bursts, the prize counts up. Odds stay visible before opening.
- **Shop and Progress:** painted frames, a FIGHTER OF THE DAY.
- **Tutorial:** Conor's robot is the coach.
- Physics sliders and test tools are hidden: tap the version number in Settings 7 times to show them.
- The version on the menu is now the real build number (CI writes it to project.godot too).
- Tests: 477 checks pass, online smoke test passes. New `--ui-tour` takes screenshots of every screen.

**Decisions** (also add to DECISIONS.md)
- D-040: emotes, HUD over the walls, loading screen, hidden developer tools.

**Next up**
- Conor plays it on the S25 Ultra. Only checked on screenshots and automated runs, not on a phone.
- A real internet server (needs Conor's hosting account), then traps (#19).

**Blockers / questions for Conor**
- None for this PR.

---

## 2026-12-21: Honest review of every screen (0.1.70)
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #60

**Done**
- Looked at every screen at 2340x1080 (S25 Ultra shape), plus the tutorial and a real online match on a local server. No code changed. Judged from still screenshots, so not motion, sound or feel.
- Findings, biggest first:
  1. Results: REMATCH / CHARACTERS / MENU are cut off at the bottom on the SUMMARY tab (#60).
  2. Online looks like a developer tool: server address box, plain text player list, mostly empty panel.
  3. In a match, the top player strip and the ability button cover fighters, and coloured names are hard to read on the floor.
  4. Shop, Progress, Online and pause use flat navy boxes; fighter select and results use the painted frames.
  5. Menu: small ONLINE button, nothing about daily challenges or Drops, a QUIT button, and the version always says 0.1.0 (CI sets the version in export_presets.cfg only, the menu reads project.godot).
  6. Drop opening has little build-up or celebration on screen.
  7. Physics sliders and test tools sit in the player settings.

**Decisions** (also add to DECISIONS.md)
- None.

**Next up**
- Fix #60, then whichever of the above Conor picks.

**Blockers / questions for Conor**
- Which of the findings to do after #60.

---

## 2026-12-21: Round 2 art + tutorial + online in one build
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #56, #57, #58 (superseded by this PR)

**Done**
- One combined branch: online multiplayer with its own fighter select (old PR #56), the first-launch tutorial (PR #58) and all of Conor's round 2 art.
- Round 2 art wired in (D-039): 11 avatar borders (shop, menu fighter card; Mastery tinted per character), rarity card frames on every roster tile with the painted price pill, dark/orange/green painted buttons across every screen, victory/defeat banners, painted gold/silver/bronze podiums with medals and trophy, the MVP ribbon, your placing medal, HUD player cards with health bar frames, health bar frames over tokens, the metal ability ring, the riveted frame on the live mode preview, and a painted spawn pad per arena.
- Unused for now: crates, blocks, urns, crystals and the vine/gear/vortex pads, kept for traps (#19).
- New test checks that every border, card, results piece, UI piece and arena pad exists (423 checks pass).
- Art brief updated: delivered items removed; new sections for character emote sheets, victory poses and the rest still missing.

**Decisions** (also add to DECISIONS.md)
- D-039: round 2 art and where each piece goes.

**Next up**
- Conor checks the build on the S25 Ultra; then the next art round (emotes, victory poses).

**Blockers / questions for Conor**
- None.

---

## 2026-12-21: First-launch tutorial match
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #57

**Done**
- A brand-new player now starts in a guided tutorial match instead of the menu. Stone Ruins, your fighter against a practice DUMMY, five steps on a card at the top: aim and launch, bounce off a wall, smash the dummy, use your ability, knock it out. A ghost finger shows the pull-back, rings point at the dummy and the ability button, "NICE!" after each step.
- The dummy stays still until the last step, then fights back on Easy with half health. You can't lose: your health is topped up if it gets low. No stats, Coins or challenges are recorded.
- SKIP TUTORIAL (top left) at any time. Finishing, skipping or quitting marks it as seen (`tutorial_done` in settings.cfg). Settings has a new HOW TO PLAY section with PLAY TUTORIAL to replay it.
- Existing testers (Conor) also see it once on the next launch, since nobody has `tutorial_done` yet.
- Tests: step rules and a full-power hit on the dummy (355 checks pass with the online tests). New `--tutorial-tour` plays the whole tutorial with fake touches and screenshots each step (`godot --path . -- --tutorial --tutorial-tour --shots=DIR` under xvfb). Screenshots in `docs/screenshots/tutorial/`.

**Decisions** (also add to DECISIONS.md)
- D-038: first-launch tutorial match.

**Next up**
- Conor tries it on the S25 Ultra and says if any step is too slow, too wordy or missing something.

**Blockers / questions for Conor**
- None.

---

## 2026-12-21: Online multiplayer groundwork
**By:** Claude (Conor's main account) · **Milestone:** M2 · **PRs/Issues:** #55, see PR

**Done**
- Game server: the same project runs headless (`-- --server`) and owns the real match: physics, damage, abilities, Capture paint, results. Phones only send launches and ability presses.
- Phones draw the server's match smoothly (100 ms behind, interpolated) and replay hits, KOs and ability effects through the normal match code, so everything looks the same as offline.
- ONLINE button on the main menu opens its own fighter select first (Conor: online needs its own player select), then the lobby, which has a CHANGE button to go back to it without leaving your room. Lobby: QUICK MATCH (bots fill empty seats after 8 s), CREATE ROOM with a 5-letter code, JOIN by code, host picks bots and starts. HOST ON THIS PHONE runs the server inside the app for Wi-Fi play.
- A bot takes over if a player drops. Version check, input checks and rate limits on the server.
- Tests: 29 new checks (protocol, room rules, the phone's copy matches the server in Elimination and Capture even with lost snapshots). CI now plays a real two-phone match over UDP every run, and each release includes the server pack. 342 checks pass.
- Fixed: a screen change requested during a transition could be overwritten by the older one.
- Guide: `docs/ONLINE.md`.

**Decisions** (also add to DECISIONS.md)
- D-037: online architecture (headless Godot server, ENet/UDP packets, snapshot interpolation, quick match + room codes, host on phone).

**Next up**
- Conor tries HOST ON THIS PHONE (one phone vs bots, or two phones on the same Wi-Fi).
- Put the server on the internet once Conor has a hosting account (steps in `docs/ONLINE.md`).
- Then: own-fighter prediction if launches feel late on mobile data, encryption, reconnect.

**Blockers / questions for Conor**
- Needs a hosting account in Conor's name (small cloud server, roughly £5 to £10 a month) before people can play over the internet.

---

## 2026-12-21: Seamless wide-phone edges and an elite results screen
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** PR #54

**Done**
- Conor saw the side strips on his 20:9 phone (title, victory, in game). The strips now show mirrored copies of the arena's own outer walls, so the art carries on with no seam.
- Ability button, pause button and Capture clock stay over the arena art on wide screens.
- Results screen rebuilt: headline ribbon, lit podium with full-body top three, medals, trophy, YOU and MVP tags, SUMMARY and SCOREBOARD tabs, big stat tiles, MVP line, rewards, confetti on a win.
- 313 checks pass.

**Decisions** (also add to DECISIONS.md)
- D-036: mirrored edges, buttons follow the arena, results layout and MVP rule.

**Next up**
- Conor checks the new build on the S25 Ultra.

**Blockers / questions for Conor**
- None.

---

## 2026-12-21: Conor's art in the game, new character select
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** see PR

**Done**
- Imported all four art batches: 36 ability icons, 36 full-body poses (plus portrait crops), logo, app icon, key art, coin, gem, star, trophy, padlock, drop chests, button, panel and 3 frames. Cutting scripts in `tools/art/`.
- Character select rebuilt: big pose in a coloured spotlight with rays, floor rings and sparks; switching fighters swipes the old one out and slams the new one in with a flash. Card on Conor's panel with the painted ability icon, stats, mastery (star) and record. Roster = portrait tiles with padlocks and price/level badges.
- Main menu: painted logo, PLAY on the painted button, your fighter shown full-body on a mini stage.
- Ability button shows the painted icon and fills up as it charges. Coin, gem and star icons everywhere. Drops show the chest (rattles while closed, bursts open). Results podium shows the top three full-body with the trophy on the winner's block. Shop borders show the painted frames around your fighter. Achievements show trophies. App icon and boot splash updated.
- New test: every character has a pose, portrait and ability icon, and all UI art exists. 313 checks pass.

**Decisions** (also add to DECISIONS.md)
- D-035: painted art layout and where each piece goes.

**Next up**
- Conor's 9 floor objects (traps, issue #19) when he wants them.
- Adaptive Android icon (needs a version of the icon with space around the bull).

**Blockers / questions for Conor**
- None.

---

## 2026-12-21: Found why Toxic never worked on phones
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #51, PR #52

**Done**
- Ran the real 0.1.58 APK contents (exported scripts and resources) on desktop Godot instead of the editor project. It reproduced Conor's bug at once: the exported `default_tuning` loads with `abilities = null`, so every ability number was missing on phones.
- Effects of that on device: every cooldown fell back to the 15 s default (Conor's "CHARGING 15s"); Toxic set its cooldown and then crashed before dropping waste or showing anything; Tide, Hive, Quake, Frost and others crashed the same way; the "damage charges your ability" step errored on hits. Rammer looked fine because its path fires the effect before reading any number.
- Fix: `SimTuning.abilities` can never be null (setter makes a fresh AbilityTuning), and SimWorld also guards it. Checked by swapping the fixed scripts into the exported APK files: no script errors, Toxic shows 14 s and leaks waste.
- New test: default tuning has ability numbers, can't be cleared, Toxic gets 14 s, every character has a cooldown entry. 191 checks pass.

**Decisions** (also add to DECISIONS.md)
- D-034: nested tuning resources must never be null; device bugs get reproduced on the exported APK files first.

**Next up**
- Consider a CI step that runs the exported build once with `--ability-tour` and fails on any SCRIPT ERROR.

**Blockers / questions for Conor**
- None.

## 2026-12-21: Ability button always answers; Toxic trigger checked
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #51

**Done**
- Conor (third report): pressing Toxic's button does nothing on his phone. Could not reproduce: real touches at 3120x1440 fire Toxic stopped, moving, mid-countdown (rejected correctly) and with a second finger while aiming, in Elimination and Capture.
- A press that can't fire now says why at the centre of the screen (CHARGING 5s, WAIT FOR GO, ALREADY ARMED) with a buzz, instead of only a quiet click.
- Your ability's banner and flash now run before the effects code, so they show even if an effect misbehaves.
- New test: all 36 abilities fire when tapped, stopped or moving; Toxic's tap drops a pool and starts the leak. 151 checks pass.
- Conor then saw "CHARGING 15s" on pressing Toxic with no effect. A rejected press can only show that right after the ability fired, so his phone most likely sends one tap as two touch events: the first fires, the second's CHARGING message covered the name. A second press within 0.5 s of a successful one is now ignored, and your ability's name also pops above your character.

**Next up**
- If Toxic still seems dead on the phone: what does the centre of the screen say when the button is pressed, and a screen recording.

**Blockers / questions for Conor**
- See above.

---

## 2026-12-21: Two modes, low-damage Capture, live mode windows
**By:** Claude (Conor's main account) · **Milestone:** M1 · **PRs/Issues:** #50, PR #53

**Done**
- Paint Brawl dropped from the menus (Conor's pick). Modes: Elimination and Capture.
- Capture damage is now 50% of normal (Conor's round number after trying 45%): a skilled KO-only player beats the 45 s clock in about 2 of 3 1v1s and 1 in 4 games against three rivals. New balance preset `ko_pace`; results in docs/BALANCE.md.
- Mode screen rebuilt: glowing mode buttons on the left, a live bot match of the picked mode in a 16:9 window (real arena at the right ratio, LIVE tag, Capture clock). Switching modes shrinks the window back into its button and bursts the new one out of the tapped button with a flash.
- Merged the latest Toxic fix from PR #52 so one build has everything.
- Live window has rounded corners, glowing border drawn in front of the footage.
- Tests: 149 checks pass (1 new: Capture hits do 50% damage).

**Decisions**
- D-033: two modes, Capture at 50% damage, live mode windows (supersedes D-032's cards).

**Next up**
- Conor tries the new mode screen and a few Capture matches.

**Blockers / questions for Conor**
- None.

---

## 2026-12-21: Mode cards show live mini-battles
**By:** Claude (Conor's main account) · **Milestone:** M1 · **PRs/Issues:** #50

**Done**
- Each mode card now plays a looping example: Elimination (launch, smash, KO, crown), Paint Brawl (trails with live %, then a KO beats the paint leader), Capture (tiles claimed against a 45 s clock, nobody KO'd, biggest colour wins).
- Bold WIN line on every card so the difference is obvious at a glance.
- Fighter card back to its slimmer fixed width (620 px).

**Decisions**
- D-032: mode cards show a live mini-battle and the win condition.

**Next up**
- Conor decides whether Paint Brawl stays, gets reworked, or goes.

**Blockers / questions for Conor**
- Paint Brawl wins exactly like Elimination (paint is only a bonus score). Keep it, give paint a real effect, or drop it?
## 2026-12-21: Ability button works whenever it is charged
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #51

**Done**
- No more dead taps (D-031). Launch-powering abilities tapped mid-flight power the current flight; Nitro, Blink and Swerve tapped while stopped go off the moment you launch. The button only shows a countdown, GO or ARMED.
- Your own ability now flashes its name big in the middle of the screen (e.g. TOXIC LEAK!, DEEP FREEZE READY), on top of the effects from D-028/D-030.
- Checked by pressing the real on-screen button at the S25 Ultra's resolution (3120x1440): effects show for every character tried. `--ability-tour --touch` does this.
- Toxic made unmistakable: its puddles and pool are thick neon goo with a dark edge (so they read on any floor and on Capture paint), bubbles pop in them, the pool has a rotating yellow-and-black hazard ring, and Toxic itself wears a hazard ring while it leaks. Every character's "ability on" ring now has a dark under-stroke for the same reason. Note: Toxic's pool drops where Toxic stands, so near the bottom-left corner it sits under your thumb and the button.
- Tests: 148 checks pass.

**Decisions**
- D-031.

**Next up**
- Conor retests on the phone. If effects still don't show for him, get the version from the menu and a screen recording.
- Art brief for Conor (published page).

**Blockers / questions for Conor**
- None.

---

## 2026-12-21: Every special as loud as the bull's; Toxic leaks waste
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #45 (PR #46, now includes PR #47's match setup)

**Done**
- Checked all 36 specials: each works in the simulation (146 headless checks pass, 3 new for Toxic).
- Toxic's special is now **Toxic Leak**: the acid pool plus 5 s of leaking real acid puddles wherever it moves (they hurt and slow). Conor never noticed the old pool.
- Every character has its own big signature shape while its special is live, not just the bull: jets, armour plates, lightning arcs, flame crowns, ice spikes, drips, vortex, orbiting icons, floor cracks, target reticle. One-shot specials glow for 1.5 s.

**Decisions**
- D-030: Toxic Leak, and a signature look per character.

**Next up**
- Conor plays the full build. Art from Conor that would help most is listed in the thread (ability icons first).

**Blockers / questions for Conor**
- None.

---

## 2026-12-21: Match setup screens, roster scrolling, arena fit
**By:** Claude (Conor's main account) · **Milestone:** M1 · **PRs/Issues:** #44, PR #47 (stacked on #46)

**Done**
- PLAY now opens three steps: MODE (Elimination, Paint Brawl, Capture cards, plus opponents and AI skill), FIGHTER, ARENA (art cards with each arena's twist, plus Random). Each remembers your last pick.
- Roster: swiping from a character now scrolls (a tap still picks), badges no longer cut off on the top row, chunky yellow scroll bar on the right, 4 rows visible.
- Locked characters are greyed out (this never worked before: the dimming ran before the tile was registered) and keep a coloured badge with their level or Coin price.
- Match camera shows the full floor and the wall edge at the top and bottom again; thin side strips on very wide phones are filled with the arena art.
- Tests: 144 checks pass (1 new). Screenshot tour visits all three steps and checks a swipe that starts on a tile scrolls without picking it.

**Decisions**
- D-029: three-step match setup and the new camera fit.

**Next up**
- Conor tries the flow on the S25 and says if the fit or the steps need changing.
## 2026-12-21: Abilities you can see, hear and feel
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #45 (stacked on #43)

**Done**
- New `AbilityFx` layer: every one of the 36 abilities now has a big name callout, a burst, a glowing aura with its own colours and particles while live, speed lines on armed launches, and finisher callouts when it lands.
- Toxic leaks toxic waste (puddles behind it while its pool is down, and a splash when it drops). The bull's Stampede charges behind blazing horns and a bow wave, with a rumble the whole way and a huge TRAMPLED! hit.
- 13 new sounds (power-up, bull roar, zap, freeze, fire, splat, explosion, warp, buzz, heal, magic, metal, wind). Your own ability: double vibration thump, freeze-frame and a colour flash.
- Debug `--ability-tour` screenshots every ability. Tests: 143 checks pass (no sim numbers changed).

**Decisions**
- D-028: how abilities are shown.

**Next up**
- Conor plays with a few characters and says which effects are too much or too little.

**Blockers / questions for Conor**
- None.

---

## 2026-12-21: 18 new characters (Fang to Shark)
**By:** Claude (Conor's main account) · **Milestone:** M1 / M4 · **PRs/Issues:** #42 (stacked on #41)

**Done**
- Conor's two new 3x3 sheets cut into 18 tokens (`assets/characters/`).
- Each has a role, 12 stat points and a new signature ability: Bloodbite, Overpressure, Curse, Tailwind, Brambles, Groove, Dragon Scales, Switcheroo, Bubblegum, Iaido, Tractor Beam, Bulwark, Swarm, Hot Feet, Rewind, Swerve, Airstrike, Frenzy. All in `SimAbilities`, numbers in `AbilityTuning`; bots use them.
- New zones (thorns, bee swarm, airstrike marker) and status effects drawn; select grid now scrolls.
- Economy: 6 on the level road (to level 30), 12 for Coins (4 Rare, 4 Epic, 4 Legendary). ECONOMY.md section 3 updated.
- Tests: 125 checks pass (17 new). 36-character balance sims, 2 tuning rounds.

**Decisions**
- D-027: second wave of 18 characters and where they unlock.

**Next up**
- Conor playtests the new characters and says if any unlock group or ability should change.

**Blockers / questions for Conor**
- None.

---

## 2026-12-21: Character stats and signature abilities built
**By:** Claude (Conor's main account) · **Milestone:** M1 / M4 · **PRs/Issues:** #38

**Done**
- All 18 characters now play differently: Power (damage dealt), Speed (launch speed), Weight (mass) and Toughness (health) from `docs/CHARACTERS.md`, applied in the simulation.
- All 18 signature abilities, in a new `SimAbilities` (pure simulation, server-ready): armed launches (Stampede, Chain Lightning, Fire Trail, Deep Freeze, Singularity, Vanish, Body Slam, Riptide), mid-flight (Nitro, Blink), instant (Spike Shell, Acid Pool, Repair, Detonate, Buzzsaw, Shockwave, Spore Cloud) and Magnet's two-way Polarity.
- Round ability button bottom-left with charge ring, READY/ARMED states; works with a second finger while aiming. Zones (fire, acid, cloud, well, current) and status effects (armed glow, spikes, saw teeth, frozen, stunned, repairing, invisible) are drawn.
- Bots use abilities with simple per-character rules.
- Character select shows the ability name, trigger and one-line description.
- Physics Settings: switches for character stats and for abilities.
- Tests: 108 headless checks pass (38 new). New balance preset `characters` (per-character duel and four-player win rates); 5 tuning rounds.

**Decisions**
- D-026 (supersedes D-022): built with Conor's approval and tuned numbers.

**Next up**
- Conor playtests. Watch Boom in 1v1, Tide in crowds, Champ overall.
- Follow-up PR: Conor's 18 new characters (Fang to Shark) in the same system.

**Blockers / questions for Conor**
- None.

---

## 2026-12-20: Three new arenas (Lava Forge, Desert Temple, Sunken Ruins)
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #39

**Done**
- Added Conor's three arena paintings as playable arenas: Lava Forge (forge diamond in the middle), Desert Temple (square shrine) and Sunken Ruins (octagonal coral well). Collision traced to the walls, chamfered corners and centre obstacle; the hollow centres are closed so they act as one solid block.
- Subtle floor feel: Desert sand grips a bit more (`floor_grip` 1.15, shorter slides), Sunken Ruins glides a bit further (`floor_grip` 0.88), Lava Forge walls kick back a bit harder (new `wall_bounce_scale` 1.12, never above 0.98 bounce).
- Character select: the ARENA picker is now two rows (RUINS, ICE, LAVA / DESERT, OCEAN, RANDOM). Random picks from all five.
- Tests now loop over every arena (bot match finishes, paint mask, spawns clear of walls) plus an id/art check: 88 pass. Screenshot tour shows the three new arenas.

**Decisions**
- D-025 Arena floor feel per arena.

**Next up**
- Conor plays each new arena: do the floor feels read, should any be stronger or removed?

**Blockers / questions for Conor**
- None.

---

## 2026-12-20: Economy Phase A playable (no real money)
**By:** Claude (Conor's main account) · **Milestone:** M5 (early) · **PRs/Issues:** #36

**Done**
- Coins from matches (daily cap 600), first-win bonus, Gems from Drops only. Wallet bar with level and XP on the menu, select, progress and shop screens.
- Characters: 4 starters, 6 from the level road, 8 for Coins. 3 Coin characters free to try each week. Locked tiles are dimmed with their price or level; START becomes UNLOCK.
- Progress screen: 3 daily challenges (one free reroll), 5 weekly with a set bonus, Ricochet Drops (1st, 3rd and 6th win of the day, odds shown before opening), level road 1 to 30, 14 achievements with bronze/silver/gold, mastery for all 18 characters.
- Shop: characters, titles and avatar borders for Coins; Gem packs listed as "coming later". The home card shows your title and border.
- Results screen shows Coins with breakdown, XP bar, mastery, unlocks, and an OPEN DROP button.
- Sim now tracks bank shots (hit after a wall bounce) and KOs in one flight, for challenges and achievements.
- Players from earlier builds keep every character they have played. Settings > Test tools: +5,000 Coins, +1 Drop, reset progress.
- 24 new headless checks (economy rules and bank-shot tracking); 70 pass. Screenshot tour extended to the new screens.

**Decisions**
- D-024 Phase A built on the device.

**Next up**
- Conor tries the loop on the phone: does unlocking feel too slow or too fast, are challenges fun, is the Drop exciting.
- Later phases: skins and effects, the Ricochet Pass, server accounts (M2), Play billing (M3).

**Blockers / questions for Conor**
- None.

---

## 2026-12-20: Economy plan approved and checked against top games
**By:** Claude (Conor's main account) · **Milestone:** M5 (planning) · **PRs/Issues:** #29

**Done**
- Conor approved the 7 economy decisions and asked for a check against top games. Compared with Brawl Stars, Clash Royale, Stumble Guys and Pokémon Unite; added the comparison to `docs/ECONOMY.md` (section 14).
- Four changes: free daily Ricochet Drops (odds shown, never sold), no ads at launch, 4 starter + 6 level-road characters, higher premium skin prices.

**Decisions**
- D-020 marked Accepted; D-023 records the changes.

**Next up**
- Phase A: a no-real-money version on the device (Coins, character locks, daily challenges, Drops, achievements).

**Blockers / questions for Conor**
- None.

---

## 2026-12-20: Character roster draft (stats and abilities)
**By:** Claude (Conor's main account) · **Milestone:** M1 · **PRs/Issues:** #27

**Done**
- New `docs/CHARACTERS.md`: all 18 characters with their token image, a role, four stats (Power, Speed, Weight, Toughness, 1 to 5, 12 points each) and one signature ability with cooldown, how to play it and how to beat it. Balance notes and open questions at the end.
- Same content as a phone-friendly page for Conor: https://claude.ai/artifact/WyUsqSUHfY6qfZDG4yuoRJ (private to Conor).
- Design proposal only, no code changed.

**Decisions**
- D-022 character stats and abilities: Proposed, awaiting Conor.

**Next up**
- Conor reviews the roster. Once approved: stats first (feed the stat card from PR #26 and the sim), then abilities in batches with bot support.

**Blockers / questions for Conor**
- The 5 questions at the end of `docs/CHARACTERS.md` (ability button placement, how abilities charge, show stats on select, build order, any swaps).

---

## 2026-12-20: Economy and progression plan (design draft)
**By:** Claude (Conor's main account) · **Milestone:** M5 (planning) · **PRs/Issues:** #29

**Done**
- Researched how successful mobile PvP games make money (Brawl Stars pass and unlock changes, battle pass practice, Google Play fees and loot box rules).
- Wrote `docs/ECONOMY.md`: Coins and Gems, which characters are locked and how to unlock them, shop items, monthly Ricochet Pass, daily and weekly challenges, ~40 achievements, character mastery, home-screen "main", level road, ranked, optional rewarded ads, build phases and metrics. Simulated Coin earnings for casual, regular and heavy players.
- No code changed.

**Decisions** (also add to DECISIONS.md)
- D-020 Proposed: the whole plan, with the "no pay-to-win" rules.

**Next up**
- Conor answers the 7 questions at the end of ECONOMY.md.
- If approved: Phase A, a local no-real-money version (Coins, locks, challenges, achievements) to test the loop.

**Blockers / questions for Conor**
- The 7 decisions in ECONOMY.md section 13 (selling stat characters, maps, loot boxes, ads, Pass price, starting roster, whether to build Phase A now).

---

## 2026-12-20: Longer matches, no draws, shorter Capture
**By:** Claude (Conor's main account) · **Milestone:** M1 · **PRs/Issues:** #33

**Done**
- New `tests/balance_sim.gd`: headless bot-vs-bot matches over both arenas, all bot levels, 2/4/8 players; reports match length, draws, hits per KO. Results in `docs/BALANCE.md`.
- Found: Normal 1v1 lasted ~15 s, and 10 to 40% of matches were draws (mutual KOs).
- Damage halved (`damage_scale` 0.25): Normal 1v1 now ~40 s, 8 players ~45 to 50 s, about five good hits per KO.
- No more draws: in a simultaneous final KO the player with the most health left survives on 1 HP (then damage dealt, then KOs). 2 new tests (27 checks pass).
- Capture clock 90 s → 45 s, so the floor decides Capture rather than KOs.

**Decisions**
- D-021 longer matches, no draws, 45 s Capture.

**Next up**
- Conor plays the preview: is ~40 s 1v1 the right length, do hits still feel strong, is 45 s Capture right.

**Blockers / questions for Conor**
- None.

---

## 2026-12-20: Your main character on the home screen
**By:** Claude (Conor's main account) · **Milestone:** M4 · **PRs/Issues:** #30

**Done**
- Per-character record now also counts deaths (KO'd in a match). Older saves estimate deaths as losses.
- Main menu card shows "YOUR MAIN": your most played character with matches, wins, KOs and K/D. If another character has the best K/D (3+ matches), a "BEST K/D" line names it.
- Character select record shows K/D too.
- 5 new headless checks for the main / best K/D picks (27 pass).

**Decisions**
- D-019 home screen features your main character.

**Next up**
- Conor checks the card after a few matches. Option later: tap the card to play as that character.

**Blockers / questions for Conor**
- None. Built on top of PR #26 (premium UI); merge #26 first.

---

## 2026-12-20: Premium feel: sound, music, haptics, new menus and results
**By:** Claude (Conor's main account) · **Milestone:** M4 (started early) · **PRs/Issues:** #24, #25

**Done**
- Sound: 15 effects (launch, aim ticks, light/heavy hits, wall, bumper, KO, countdown, GO, victory, defeat, 4 UI sounds) and two music loops (menu, battle), all generated by `tools/audio/generate_audio.py`. Music crossfades between screens and ducks on pause and results.
- Haptics on Android (VIBRATE permission added): aim ticks, launch, your hits, knockouts, GO, wins, button taps.
- Juice: impact flash and star burst, colour shards on hard hits, launch dust puff, wall grit, camera kick and zoom punch on your hits, coloured screen flash on KOs.
- Diamond-wipe transitions between screens; every button squashes, clicks and ticks; screens slide in.
- New main menu (logo, PLAY / SETTINGS / QUIT, your fighter card with lifetime record over the live bot battle).
- Character select: stat card (token, name, tagline, 4 stat bars, your record with that fighter); match options moved under the grid.
- Results: podium for the top three, counting-up standings, awards, light rays on a win. In-match HUD hides behind it.
- Settings: Sound & Vibration section (music volume, sound volume, vibration on/off, strength); on/off switches restyled.
- Lifetime stats per character saved on the device.
- Test for audio files loading (22 checks pass). Screenshot tour updated (adds a transition frame).

**Decisions**
- D-016 audio generated in-house, D-017 haptics rules, D-018 local lifetime stats.

**Next up**
- Conor plays the preview and judges: sound and music (keep generated, or swap for licensed tracks), vibration strength, shake amount.
- Character identity (each token gets its own mass, speed, toughness): the stat card already reads the values.
- Online multiplayer (M2).

**Blockers / questions for Conor**
- Are the generated music loops good enough, or should we license tracks? (D-016)

---

## 2026-12-20: Ice arena, full screen, joystick aiming
**By:** Claude (Conor's main account) · **Milestone:** M1 · **PRs/Issues:** #22

**Done**
- Removed Neon Foundry (Conor: "no good"). Added Ice Temple from Conor's art: walls and centre ice-block diamond traced; slippery floor (70% grip).
- Full screen: the arena now covers the whole phone screen (no side bars); edge-to-edge enabled in the Android export.
- Floating joystick: touch anywhere, a joystick appears under the finger; pull back to aim, release to launch. Shows power arc, launch arrow and %.
- Settings: "Joystick size" replaces "Drag for full power"; saved settings now keep only changed values (old drag value dropped so the new default applies).
- CI: PR builds now publish a "Preview: PR #N" pre-release so the APK can be tested before merging.
- Tests updated for the new arenas (21 pass); screenshot tour re-run.

**Decisions**
- D-013 arenas, D-014 full screen by covering, D-015 floating joystick.

**Next up**
- Conor plays the preview build. Check: joystick size and feel, how slippery the ice should be, whether the trimmed top and bottom wall strips look OK.

**Blockers / questions for Conor**
- None.

---

## 2026-12-20: Floor paint and capture modes
**By:** Claude (Conor's main account) · **Milestone:** M1 · **PRs/Issues:** #20

**Done**
- New match option on character select: FLOOR PAINT OFF / PAINT / CAPTURE (saved on device).
- Travelling paints the floor in the character's colour; driving over rival paint takes it. Live % of floor per player under each health bar, leader marked TOP, and a FLOOR column in results.
- CAPTURE: 90 s clock under the pause button; at time up the survivor with the most floor wins.
- Bots take floor-grabbing shots in paint modes (more in CAPTURE).
- Settings screen: paint trail width and capture match length.
- 10 new headless checks (paint mask per arena, trail painting, stealing, counts, capture timeout and winner). All 21 pass. Screenshot tour extended with a capture match.

**Decisions**
- D-012 floor paint and capture modes.

**Next up**
- Conor tries PAINT and CAPTURE on the phone. Questions to answer: is 90 s right, is the trail too wide or narrow, should paint count toward the win in normal matches.
- Some characters share similar colours (Robo, Quake and Blaze are all orange), which makes paint hard to tell apart in 8-player matches. Possible fix: give each player a distinct paint colour from a fixed palette.

**Blockers / questions for Conor**
- Should CAPTURE become a standard mode, or stay an option? (D-012)

---

## 2026-12-20: First playable test build (you vs AI)
**By:** Claude (Conor's main account) · **Milestone:** M1 · **PRs/Issues:** PR #17, closes #1 to #12 and #18

**Done**
- Godot 4.8 project, landscape, app ID `com.codbadonde.arenaricochet`.
- Conor's art: 18 tokens cut from the two character sheets; two arenas (Neon Foundry, Stone Ruins) resized with walls and obstacles traced into collision data; 9 trap tokens cut into `assets/traps/` for later (#19).
- Simulation (`scripts/sim/`): launch, drag + friction, bounces off walls, obstacles, the centre bumper and each other, complete-stop detection, physics damage, elimination, win/draw.
- Drag-and-release aiming with trajectory dots, first-bounce preview, power ring, cancel dead-zone.
- Tokens animated in code: roll-spin, squash and stretch, breathing, impact wobble, hit flash, low-health pulse, trails, elimination burst. Hit-stop, screen shake, damage numbers, KO feed.
- AI opponents (easy/normal/hard) that take direct and single-bank shots.
- Main menu (bots battle in the background), character select (18, opponents 1 to 7, AI skill, arena), physics settings screen (also in the pause menu, saved on device), pause menu, knocked-out panel, results screen with stats.
- GitHub Actions builds the APK; merges to `main` publish a "Test build" pre-release. See docs/ANDROID_BUILD.md.
- 11 headless simulation tests (run in CI). Screenshot tour used to check every screen.

**Decisions**
- D-008 custom circle simulation (replaces Godot physics bodies), D-009 characters and art, D-010 app ID and test-build delivery, D-011 test build scope.

**Next up**
- Conor installs the test build on the S25 Ultra and plays; feedback goes into issue #13 (prototype review) and new issues.
- Likely tuning areas: launch power, friction, damage amount, bot skill.

**Blockers / questions for Conor**
- None. Optional: add the `ANDROID_DEBUG_KEYSTORE_BASE64` secret so the signing key never changes (docs/ANDROID_BUILD.md).

---

## 2026-12-20: Repository setup
**By:** Claude (Conor's main account) · **Milestone:** M0 · **PRs/Issues:** #14 (setup), #1 to #13 and #15 (M1)

**Done**
- Initial commit on `main`: Godot 4 `.gitignore`, `.gitattributes`.
- Added README, `docs/GAME_DESIGN.md` (from the original brief), `docs/ROADMAP.md`, this progress log, `docs/DECISIONS.md`, and `CLAUDE.md` working conventions.
- Created labels, milestones M0 to M5, and the prototype (M1) issues.

**Decisions**
- D-001 to D-005 recorded in DECISIONS.md (engine version, repo as source of truth, workflow, prototype-first with a separable simulation, tuning in one resource).
- D-007: Conor chose landscape orientation (#15).

**Next up**
- Merge the setup PR.
- Start M1 with #1 (project skeleton), then #11 (tuning), #2 (arena), #3 (character physics) and #4 (aiming input).

**Blockers / questions for Conor**
- First playable APK: waiting on Conor's answers (phone model, package name, first-build scope).
