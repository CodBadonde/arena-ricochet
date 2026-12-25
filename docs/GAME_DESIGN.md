# Slam Stones: Game Design Document

> Living document. When a design detail changes, update this file in the same PR and record the reason in [DECISIONS.md](DECISIONS.md). Items marked **(TBD)** are open and should be settled during the prototype.

## 1. Concept

Slam Stones is a mobile-first, online multiplayer, physics-based arena game. Players control individual characters inside a shared arena. Instead of conventional movement and shooting, players aim and launch their characters with a drag-and-release control (in the spirit of slingshot games). Dragging away from the character sets direction and strength; releasing launches the character across the arena.

The objective is to collide with opponents, inflict damage through physical impacts, and eliminate every other player. The final surviving player wins.

**Design pillars**

1. **Simple to learn, hard to master.** One gesture controls everything. Depth comes from angles, timing, positioning and momentum.
2. **Physics is the weapon.** Damage, knockback and ricochets all come from the simulation, so skilful shots feel earned.
3. **Readable chaos.** With up to 8 players moving at once, the player must always be able to read power, momentum, impacts and damage at a glance.
4. **Skill decides the outcome.** No pay-to-win, minimal randomness.

| | |
|---|---|
| Genre | 2D top-down multiplayer physics combat |
| Platform | Android (primary) |
| Engine | Godot 4 (4.8), GDScript, Godot 2D physics |
| Players | 2 to 8 online |
| Match format | Simultaneous real-time combat |

## 2. Core controls

- Touch and hold **anywhere** on the screen to begin aiming.
- Drag away from the character to set launch direction (launch goes opposite to the drag, slingshot style).
- Drag distance sets launch power, clamped to a maximum.
- A trajectory indicator shows the intended launch while dragging.
- Release to launch.
- The character then moves under physics: momentum, friction and collisions.
- A player **cannot launch again until their character has come to a complete stop**.
- Aim and launch in any direction from any position. No fixed lanes or directional restrictions.

**As built in the first test build (all tunable in Settings)**

- Touch down anywhere: a floating joystick appears under the finger (D-015). Pull the knob back from its centre; the launch goes the **opposite** way (slingshot) and the pull distance (up to the joystick radius) sets power.
- Releasing within a small dead-zone cancels the shot.
- Power curve: eased (`power ^ 1.3`), so low power is easier to control.
- Aim line shows ~45% of the predicted travel distance, plus the first bounce (toggle).
- Complete stop: speed below the stop threshold snaps to zero immediately.
- Aiming is allowed while moving (shown as "WAIT"), but a launch only fires once stopped.

**Steady power and recovery (D-046, D-047)**

- **Steady power:** a launch fired the moment you stop does 20% damage, growing to 100% after one second at rest. The ring around your token shows it filling; gold and a click mean full. The first launch of a match is always full.
- **Recovery:** a token knocked by someone else grips the floor twice as hard, so it stops sooner, and it already settles (at half speed) while it slides.
- **Sitting still:** after 8 s of not launching when you could, you lose 6 health a second (with a warning 3 s before).
- **Finding yourself:** at the start of the countdown the arena is mostly dark around a pool of light on your token, with a beam, rings and an arrow. It lightens steadily and is back to normal when the count shows 1.
- **Start zones:** mirrored and evenly parted. 2 players start west and east; 4 add north and south; 8 add one between each. Odd numbers have one at the north. With 3, how far down the two southern ones sit depends on the arena, so all three win about equally (D-059). Who gets which is shuffled every match.

Still open for the prototype review: preview length and bounce preview (skill ceiling), power curve.

## 3. Core gameplay

- All players act simultaneously in real time; each decides independently when to launch, where to aim and how hard.
- Characters keep their momentum and bounce off arena boundaries, obstacles and other players.
- Players weigh their position, remaining momentum, opponent movement and collision opportunities.
- As soon as a character comes to rest, its player can prepare the next launch. Being stationary is therefore a vulnerable moment and a tactical choice.

## 4. Damage system

Damage is calculated dynamically from collision physics. Candidate inputs:

- Relative collision speed
- Impact force (impulse)
- Character mass
- Collision angle (head-on vs glancing)
- Character-specific attributes (future character types)

High-speed direct impacts must deal significantly more damage than glancing blows.

**Starting model for the prototype (to be tuned):**

```
v_rel      = velocity_a - velocity_b
v_normal   = |dot(v_rel, contact_normal)|          # only the head-on part counts
if v_normal < MIN_DAMAGE_SPEED: no damage           # avoids chip damage from nudges
base       = DAMAGE_SCALE * (v_normal - MIN_DAMAGE_SPEED) ^ DAMAGE_EXPONENT
share_a    = mass_b / (mass_a + mass_b)             # lighter body takes more
damage_a   = base * share_a * defense_mult_a
damage_b   = base * (1 - share_a) * defense_mult_b
```

- `DAMAGE_EXPONENT > 1` rewards fast, direct hits disproportionately.
- **Attacker vs victim:** each side's share is weighted by how fast the *other* side was moving into the hit (`attacker_advantage`, default 0.7), so the character doing the ramming takes much less damage. A full-power head-on hit on a still target does about 16 damage (of 100 health), so a knockout takes about six good hits (D-021, `damage_scale` 0.2 since D-046; see [BALANCE.md](BALANCE.md)).
- **Wall impacts:** no self-damage by default (`wall_damage` = 0, tunable).
- All constants live in a single tuning resource so they can be adjusted without code changes.

Health is shown above each character and in a player status interface. A player is eliminated when health reaches zero.

### Characters

36 characters from Conor's art (D-009, D-027): Rammer, Dash, Spike, Volt, Blaze, Frost, Toxic, Robo, Gravity, Boom, Shadow, Magnet, Champ, Saw, Quake, Spore, Tide, Void, then Fang, Steam, Pharaoh, Storm, Thorn, Disco, Draco, Jester, Candy, Shogun, Alien, Knight, Hive, Chilli, Wizard, Biker, Target, Shark. Each has four stats (Power, Speed, Weight, Toughness, 1 to 5, 12 points in total) and one signature ability on a round button bottom-left. Full roster, numbers and balance results: `docs/CHARACTERS.md` (D-026, D-027). The select screen grid scrolls to fit all 36.

## 5. Multiplayer

- 2 to 8 players per match.
- Online matchmaking.
- Private rooms with join codes.
- Real-time character synchronisation.
- Synchronised collision and damage calculations.
- Match countdown and results screen.
- Player elimination and spectator mode.
- **The server is authoritative** for gameplay physics, damage and match outcomes. Clients send launch inputs (direction + power), the server simulates and broadcasts state; clients interpolate and may predict their own character.

The simulation is kept **separate from input and presentation** (D-004), which is what lets it run on the server. The online groundwork (D-037, [ONLINE.md](ONLINE.md)) is built: headless server, quick match for 2, 4 or 8 (bots fill empty seats after 8 to 12 s), private rooms with 5-letter join codes, a bot takes over a fighter whose player drops, and a "host on this phone" option for Wi-Fi play. Online matches use the default physics.

## 6. Initial game mode: Free-for-all elimination

- Every player starts with the same health in a shared arena.
- Play continues until one player remains.
- The winner gets a victory screen and match statistics (damage dealt, hits landed, eliminations, biggest hit, launches).
- **No draws (D-021):** if the last players are eliminated in the same instant (usually a mutual KO), the one with the most health left before going under survives on 1 HP; then most damage dealt, then most knockouts. Only an exact tie on all of these is a draw.
- **Stalemate rule (TBD):** e.g. a shrinking arena or sudden death after N minutes.

### Floor paint option (D-012)

Chosen under MODE in the match setup: **ELIMINATION** (default) or **PAINT CAPTURE** (D-033, D-061). PAINT BRAWL below is not offered at the moment.

- **PAINT** (no longer offered in the menus, D-033)**:** every character paints the floor in its colour wherever it travels (trail width = token width, tunable). Driving over a rival's paint takes it. Each player's share of the paintable floor is shown live as a percentage under their health bar, with the leader marked TOP, and in the results table. Knockouts still decide the match.
- **CAPTURE:** the same, plus a match clock (45 s by default, tunable; D-021) and **all damage at 50% (D-033)**, so a pure knockout game only just finishes near the clock (a strong 1v1 player about two times in three, against three rivals about one in four). If more than one player is still in when time runs out, the survivor with the most floor wins (a floor tie goes to the one with more health); the rest are ranked by floor. Knocking everyone out still wins early. Knocked-out players' paint stays on the floor until someone paints over it.
- Walls, obstacles and areas sealed inside them do not count as floor.
- Bots know about paint: in PAINT they sometimes take a floor-grabbing shot instead of attacking, and in CAPTURE they do so more often.

## 7. Arena design

- Fixed top-down camera; the whole arena fits on a phone screen in **landscape** (D-007).
- Enclosed boundaries.
- Obstacles and collision surfaces, including angled walls designed for ricochets.
- Open areas for launching.
- Strategic positioning opportunities (cover, chokepoints, bank-shot lanes).
- Visually distinct environments.
- Built from a modular 2D tile set plus physics-based obstacles (e.g. pushable or bouncy objects).

**Arenas so far** (art by Conor, collision traced by hand):

| Arena | Layout |
|---|---|
| Stone Ruins | Open floor with chamfered corners and one large solid stone ring in the centre |
| Ice Temple | Slippery floor (70% grip), chamfered corners, a solid diamond of ice blocks in the centre that deflects shots at 45 degrees |
| Lava Forge, Desert Temple, Sunken Ruins | One big block in the middle each: diamond, square, octagon (D-025) |
| Twin Shrines | Open middle between two square shrines, so the centre is a crossroads instead of cover (D-046) |
| Brassworks | Rounded corners, a block pushing in from the top and bottom centre, open middle. The painted gears are only floor. Own start zones (D-049) |

Neon Foundry was removed at Conor's request (D-013). The camera zooms to fill the screen (D-014).

**Traps (planned, art ready, #19):** saw wheel, mine, hazard canister, bounce pad, tesla coil, acid grate, turret, black hole, scrap pile.

**Power-ups (D-044, D-045, D-047):** each arena has solid cover in the middle (Twin Shrines: one shrine each side; Brassworks: one block top and bottom) and one matching pair, mirrored left and right. Healing springs give 10 health if you are hurt, then rest 8 s (Stone Ruins). Crystals bounce you 15% faster (Ice Temple). Gears speed you up 25% (Lava Forge, Twin Shrines). Power blocks make the rest of that flight hit 30% harder (Desert Temple). Paired vortexes carry you across (Sunken Ruins, Brassworks). Nothing else on the floor is an object: no start pads. On by default, POWER-UPS & CRATES button in match setup, always on online, off in the tutorial.

**Breakables (D-050):** two per arena on opposite sides (none in Brassworks): crates, chests or urns. A solid hit cracks one, the next breaks it, and a near full-power hit goes straight through. Whoever breaks it keeps going at 70% speed with 25% more ability charge, plus a paint splash in Capture. Ember crates (Lava Forge) also push others away. They stay broken, and the POWER-UPS & CRATES button switches them off too. More in [TRAPS.md](TRAPS.md).

## 8. Visual direction

- Clean, colourful, modern arcade aesthetic.
- Simple, recognisable, visually distinct characters (strong silhouettes and colours for up to 8 players).
- Modular 2D tile-based arenas with additional physics obstacles.
- Current arenas (D-025): Stone Ruins, Ice Temple (slippery), Lava Forge (bouncier walls), Desert Temple (grippy sand), Sunken Ruins (glides further). Each has one central obstacle and chamfered corners.
- **Tokens (D-041, D-048):** curling stones you throw, never full-body fighters. Each has six painted faces: normal, launching, landing a hit, getting hit, low health and knocked out. The ring spins while the token slides; the face stays upright so it can be read.
- Painted art by Conor (D-035): every character has a round top-down token (used in the arena), a full-body pose (character select, menu, results podium), a portrait crop (roster tiles, shop, lists) and a round ability icon (ability button, select card). The UI uses his logo, coin, gem, star, trophy, padlock, drop chests, button, panel and frames.

Visual feedback must clearly communicate:

| Event | Feedback ideas |
|---|---|
| Launch power | Trajectory line length/colour, stretch on the character, power meter |
| Momentum | Motion trail, squash and stretch, speed lines |
| Collision impacts | Hit-stop (a few frames), screen shake scaled by impact, spark particles |
| Damage received | Floating damage numbers, hit flash, health bar drain |
| Elimination | Burst effect, slow-mo moment, kill-feed entry |
| Ready to launch | Clear "ready" indicator when the character has stopped |

### Game feel, audio and haptics (#24)

What is in the build now, on top of the table above:

| Event | Sound | Vibration | Screen |
|---|---|---|---|
| Aiming | Rising ratchet click at 25/50/75/100% power | Light tick at each step | Joystick, power arc |
| Launch | A slingshot snap and a rush of air, louder and higher with power; your own stone rumbles while it slides | 18 to 40 ms by power | Dust puff behind the token, ring, small camera kick |
| Token hit | Stone on stone, light or heavy (four takes of each) | 25 to 95 ms by strength, only for your hits | Flash and star burst, sparks, colour shards on hard hits, hit-stop, shake, camera kick and zoom punch when you're involved |
| Big hit (11 or more damage; crushing from 18) | A deep slam on top | Hard slam with an echo, for your hits | Wide starburst, two shock rings, cracks in the floor that fade, gold damage number, SMASH! or CRUSHED! when it's yours, and a longer freeze |
| Wall / obstacle | Rock, ice or brass, by arena (bumper: "boing") | Short buzz on hard hits | Grit sprayed off the wall |
| Knockout | Slam, burst and a brass hit | Long buzz if you KO'd or were KO'd | The token flies off from the hit, burst, slow-mo, coloured screen flash, zoom punch; KO!, DOUBLE KO! and up for yours |
| Last knockout (D-068) | Huge slam with a falling rumble, music ducks | Long buzz | Film bars, freeze, slow motion, the camera moves in, K.O.! |
| Winner's moment | Drums and brass when it's you | Three beats when it's you | The winner grows and hops in a spotlight with confetti; LAST ONE STANDING! or the winner's name. A tap goes on to the results |
| Countdown / GO | Big drum with a note, then drums and brass | Buzz on GO | Big numbers |
| Results | Victory or defeat sting, music ducks | Buzz on a win | Podium, counting stats, the MVP ribbon stamped on; Coins, XP and Trophies count up; a burst for a new level or mastery level (D-087) |

- Music: a deep, slow war-drum loop on the menus (D minor, low cellos, horns and choir; Conor asked for "a deeper battle style") and a driving one in matches, with an extra layer that comes in when the fight is close; crossfades between screens and ducks while paused.
- Every hero has their own ability sound. A chime says your ability is charged, a heartbeat that you are nearly out, a tick counts the last 10 seconds.
- How the audio is made and mixed: [AUDIO.md](AUDIO.md) (D-093). Credits: `assets/audio/CREDITS.md`.
- Settings: music volume, sound volume, vibration on/off and strength. Screen shake and hit-stop sliders stay under Feel. "Reduce motion and flashes" turns off shake, camera moves, full-screen flashes and confetti, and makes screens fade (D-072).
- The menu backdrop battle is silent and never vibrates.
- Screens change with a diamond wipe; every button squashes, clicks and gives a light tick when pressed.

### Screens (#25)

- **Loading (D-040):** the key art fills the screen from the first frame and stays at least 3 s with a tip and a loading bar.
- **Main menu (D-052, D-054, D-055, D-061):** a torch-lit stone hall with your selected fighter standing big on the painted floor circle, breathing slightly, lit in their colour (tap for HEROES). Left: logo, BATTLE!, the SOLO / ONLINE / PRIVATE MATCH picker (ONLINE by default), the picked mode and arena, and the free Drop. Right: daily challenges, which fold away, and the season. Top: your avatar, name and title (tap for PROFILE), rank, level, Coins, Gems, settings. Bottom: tabs for HOME, HEROES, MISSIONS, SHOP, PROGRESS, which stay on all of those screens with the open one in gold. At most 2,060 units wide, so it stays clear of the edges on wide phones.
- **Red dots (D-064):** a small red dot sits on the corner of anything to collect or finish today, on every step of the way to it: bottom tab, sub-tab, item. It goes when the thing is done.
- **Match HUD (D-040):** on wide phones everything sits over the side walls: player chips down both sides, ability bottom-left, emotes bottom-right, pause and clock top-right. On 16:9 the chips are a row along the top.
- **Emotes (D-040):** six faces per fighter (laugh, angry, cry, shock, thumbs up, salute) with a 2.5 s wait. Bots use them too.
- **Match setup (D-061):** BATTLE! opens one page with mode (a live window shows it being played), arena and hero side by side, all remembered from last time, and one start button: FIGHT!, FIND MATCH or CREATE ROOM. Solo also has opponents, AI skill and power-ups. In a quick match the arena is a vote and one vote is drawn.
- **Match lobby (D-086):** before every online match each player has their own banner: the hero they picked, full size, and under it their avatar, border, name and title. 1v1 is face to face, 4 stand side by side, 8 in two rows, and you are always first. Everyone has 20 seconds to pick a hero and lock in, and there is only one of each hero in a match. The hero from the match setup is the first choice.
- **Profile (D-061):** the player's name, avatar (any owned fighter), border and title, separate from the fighter they play. Locked ones are sorted by where they come from; a tap shows how to get it, the progress and a button that goes there (D-085). The account is opened from here or from Settings. Everyone else sees them in the online lobby and on the results: podium, scoreboard and MVP line (D-062).
  1. **MODE (D-033):** two glowing mode buttons on the left (Elimination red, Capture green), each with its WIN line; on the right a 16:9 window plays a live bot match of that mode on its own arena (Lava Forge, Stone Ruins) with a LIVE tag and, for Capture, the clock. Tapping the other mode shrinks the window back into its button and bursts the new one out of the tapped button. OPPONENTS (1 to 7) and AI SKILL under the buttons.
  2. **FIGHTER:** the hero stands large on the left, the stat card (tagline, rarity, ability, stat bars, mastery, record) is in the middle and the roster on the right (4 columns, chunky scroll bar; swiping works from anywhere, tiles included). SELECT (or UNLOCK) is under the card. **Rarities (D-070):** Common green, Rare blue, Epic purple, Legendary gold; rarity is looks, price and how hard a hero is to get, never strength. Buttons above the roster filter by rarity and count what you own. YOUR HEROES come first, STILL TO UNLOCK below, lowest rarity first. A locked hero keeps its coloured frame but is dimmed, with a padlock and a bar that fills towards its price or level (green UNLOCK when you can afford it, FREE NOW in its free week). Its card shows the same instead of mastery and record.
  3. **ARENA:** a card per arena with its art, name and twist (Classic bounce, Slippery floor, Grippy floor, Extra bouncy walls), plus RANDOM; a summary line and FIGHT!.
- **Rewards (D-056):** a new fighter, rank, title or border gets a full page with USE FIGHTER or EQUIP; everything else is shown as tiles. Coins and Gems fly to the balance at the top, which counts up.
- **Achievements and mastery (D-085):** each achievement states its goal and what Bronze, Silver and Gold give, and is claimed by hand. Each hero has a mastery page with the hero full size and the two titles and border to earn.
- **Results:** headline (light rays on a win), podium for the top three (first place in their own winner pose, in the skin they wear, D-098), standings with numbers that count up (damage, hits, KOs, biggest hit, floor %), awards (heaviest hit, most damage, most KOs, floor boss), a rewards box, and REMATCH / HEROES / MENU. The box has three rows: EARNED (Coins, XP, Trophies and the full list), PROGRESS (level, mastery, rank, season tier) and READY TO CLAIM (Drops, season tiers, achievements), or the achievement you are closest to when nothing is waiting (D-087).
- Lifetime stats are stored on the device (`user://stats.cfg`), per character.
- **Tutorial (D-038):** the first launch opens a guided match against a practice dummy instead of the menu: aim and launch, bounce off a wall, smash the dummy, use your ability, knock it out. The robot coach explains each step on a card that closes on a tap; a slim goal line stays on the top wall. Skippable; replay from Settings → HOW TO PLAY.
- **Guided tour (D-082, D-083):** straight after the tutorial, however it is left, the robot coach shows the menus, one lit button at a time: claim the day 1 gift, notifications, how to unlock heroes, shop, level road, season tiers, ranks, missions, BATTLE!. Skippable, carries on after a restart, replay from Settings, HOW TO PLAY.
- **First battle (D-069):** the tour ends by starting an easy battle against the other three starter heroes, with no choices first. Winning it earns the first Drop.

## 9. Technology

- Godot 4 (4.8 stable), GDScript. Gameplay physics is a custom circle simulation (D-008); Godot handles rendering, input, UI and export.
- Android export builds.
- GitHub for source control, issues, milestones and all documentation.
- Server-authoritative online multiplayer: the same Godot project run headless, ENet (UDP) packets, snapshot interpolation on phones (D-037).

## 10. Long-term vision

Possible additions after launch scope: multiple character types, skins and cosmetics, additional arenas, arena hazards, power-ups, team battles, ranked matchmaking, leaderboards, player statistics, seasonal competitions.

Monetisation and progression (currencies, character unlocks, season pass, shop, challenges, achievements) are planned in [ECONOMY.md](ECONOMY.md) (draft, D-020 Proposed). Core rule: money buys looks and time, never match power.

## Login gifts (D-081)

One gift a day for 14 days: a Rare hero of your choice on day 7 (D-084), and a free Rare skin at the end. A missed day loses nothing. Amounts: `docs/ECONOMY.md`, section 6.

## Player safety (D-094)

The only thing players write is their name, so there is no chat to police. Names go through a filter on the phone and the server. Before choosing a name or playing on our server, players agree once to short rules. Anyone they met online can be reported (name, cheating, spoiling matches) or blocked, from the scoreboard, the lobby or Settings. Conor deals with reports inside the game.

## Weekend event: Crown Rush (D-097)

Open Friday to Sunday from a card on the title screen. You and three bots; people later (#137).

- The crown starts in the middle. Touch it to pick it up; you score for every second you hold it. Launching with it is fine, and ramming others while you hold it keeps it.
- A real hit on the holder by someone faster takes it. Knocking the holder out takes it too; a holder who falls on their own drops it.
- 20 seconds with the crown wins. After 60 seconds the most crown time wins, then the most health. Being the last one standing also wins.
- The holder shines in gold. Only you and the holder have a name over the stone. Your own stone has a blue ring and an arrow, as in every mode (D-099).
- Damage is at 50%. Abilities, power-ups and the rule against sitting still work as always.
- Arenas: Twin Shrines and Brassworks in turn, a new one every weekend.
- Seconds add up over the weekend and pay at 20, 60, 150, 270 and 400 (ECONOMY.md).

## Daily side game: Token Tumble (D-063)

A quick single-player game on the MISSIONS screen. A wall of fighter tokens moves in from the right; fire tokens from the left, bouncing them off the top and bottom. Three or more of the same fighter smash, and anything left hanging tumbles. Clear the wall to win and get all three stars, whatever the score (D-066); if it reaches the line, the go is over. A new wall every day, the same for everyone. The first go each day pays Coins ([ECONOMY.md](ECONOMY.md)).
