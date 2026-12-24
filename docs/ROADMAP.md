# Roadmap

Each milestone below matches a GitHub milestone. Issues are the unit of work. A milestone is done when its **exit criteria** are met, not just when its issues are closed.

**Getting to release:** M0 to M5 below are the building blocks. The path from here to the stores, with dates, tests and marketing, is stages R1 to R6 in [RELEASE_PLAN.md](RELEASE_PLAN.md) (D-058, Proposed). **Next stage: R1, Switch it on.**

Status key: ✅ done · 🔄 in progress · ⏳ not started

## M0: Project setup ✅

Repository, documentation, conventions, labels, milestones, prototype issues.

**Exit criteria:** docs merged to `main`; prototype issues created and labelled.

## M1: Playable prototype 🔄

Prove that aiming, launching, movement, collisions and damage are **fun** before investing in content or online infrastructure. Local only (no networking), runs on desktop with mouse and on an Android phone with touch.

Scope:
- Godot 4.8 project skeleton and folder structure
- Test arena with walls and obstacles
- Character physics: launch, momentum, bounce, friction, rest detection
- Drag-and-release aiming with trajectory and power indicator
- Launch lockout until the character stops
- Physics-based collision damage, health bars, elimination, last-player-standing win
- Local opponents to test against (simple bots and/or multi-touch hot-seat)
- Impact feedback (hit-stop, shake, damage numbers)
- Tuning resource and debug overlay
- Debug Android build for touch feel testing
- Added at Conor's request (D-011): main menu, 18-character select, second arena, in-game physics settings

**Exit criteria:**
- [x] A full local FFA match (at least 4 characters) can be played start to finish
- [x] Controls work with mouse and touch
- [x] Damage clearly rewards fast, direct hits over glancing ones
- [x] Simulation code is separated from input and rendering (ready to move server-side)
- [ ] Conor has playtested and **approved the prototype** (recorded in DECISIONS.md)

## M2: Online multiplayer 🔄

Groundwork started early at Conor's request (#55, D-037, docs/ONLINE.md): headless server, quick match, private rooms with codes, interpolation, host on a phone. Waiting on a hosting account for internet play.

- Choose networking architecture and hosting (decision record required): architecture done (D-037); hosting provider to pick with Conor
- Headless authoritative server running the simulation ✅
- Client input sending, state sync, interpolation, own-character prediction ✅ (D-043)
- Private rooms with join codes ✅
- Matchmaking (basic queue) ✅
- Match countdown, elimination, spectator mode, results screen ✅ (spectate your own match after a KO)
- Encryption and reconnect to a running match ✅ (D-043)
- Server on the internet: waiting on Conor's hosting account (recommendation in docs/ONLINE.md)

**Exit criteria:** 2 to 8 players on separate devices finish a match over the internet with consistent results.

## M3: Android builds ⏳

- Release export pipeline, signing (keys kept out of the repo), versioning
- Performance on mid-range devices, screen sizes and aspect ratios
- Touch UX polish, app icon, splash
- Internal testing track on Google Play

**Exit criteria:** signed release build installed from the Play internal testing track.

## M4: Arenas and presentation 🔄

Started early at Conor's request (premium feel): SFX, music, haptics, screen transitions and the menu/select/results UI pass are in (#24, #25). Five arenas are in (Stone Ruins, Ice Temple, Lava Forge, Desert Temple, Sunken Ruins, #39). Character identity is in (stats and signature abilities, #38). The first five traps are in (D-045).

- Modular tile set and arena authoring workflow
- 3+ visually distinct arenas designed for ricochets
- Physics obstacles, character art, VFX, SFX and music (VFX, SFX, music done: #24)
- Traps and hazards (plan in [TRAPS.md](TRAPS.md), #19): power-ups (D-045, D-047) and two breakables per arena (D-050) are in
- Menus and UI art pass (done: #25)
- First-launch tutorial match (done: #57)
- Screen polish, chat emotes, loading screen (done: #60, D-040)

**Exit criteria:** 3 polished arenas, consistent art direction, audio in place.

## M5: Competitive features ⏳

- Player accounts: built and tested (D-057), switched on when the server exists. Google Play sign-in: built (D-088), needs the server and the [Google setup](GOOGLE_SIGN_IN.md). Rewards worked out on the server: built (D-091), switched on with the server
- Player statistics online
- Ranks (Trophies) and a free season pass: first version done on the device (D-042). Needs accounts: rank matchmaking, worldwide leaderboard. Needs Play billing: the paid track
- Further candidates from the long-term vision (characters, cosmetics, hazards, power-ups, teams, seasons), prioritised later
- Economy and progression (draft plan in `docs/ECONOMY.md`, D-020 Proposed): server wallet with M2, Play billing with M3, seasons and Pass here

**Exit criteria:** defined when M4 is near completion.
