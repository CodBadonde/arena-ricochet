# Balance: match length, damage and draws

How the damage and Capture defaults were chosen (D-021). Re-run any time the
physics or damage tuning changes:

```
godot --headless --path . -s res://tests/balance_sim.gd -- 30 current   # shipped tuning, all arenas / bot levels / 2-4-8 players
godot --headless --path . -s res://tests/balance_sim.gd -- 20 sweep     # damage_scale x damage_exponent grid
godot --headless --path . -s res://tests/balance_sim.gd -- 20 capture   # when does Capture end by KO vs by the clock
```

All numbers are bots vs bots. Humans take longer to aim than bots, so real
matches run somewhat longer. "Hits/KO" counts every hit of 1+ damage a knocked-out
player took, including small knocks.

## 2026-12-20: before (0.1.8 tuning: health 100, damage_scale 0.5)

Normal bots, median match length: 15 to 17 s in 1v1, 21 to 26 s with 8 players.
Hard bots 1v1: about 10 s. **Draws in 10 to 40% of matches**, all of them
mutual KOs: the final two hit each other and both drop to 0 HP in the same
collision (the attacker still takes ~15% of the hit).

## Sweep (Normal bots, 20 matches per cell, health 100, draw tiebreak on)

| damage_scale | exponent | median s 2p (Stone/Ice) | 4p | 8p | hits/KO |
|---|---|---|---|---|---|
| 0.50 | 1.5 | 18/17 | 21/24 | 25/27 | 9 |
| 0.50 | 1.3 | 32/32 | 34/39 | 35/42 | 15 |
| 0.35 | 1.5 | 26/27 | 30/32 | 35/39 | 13 |
| 0.35 | 1.3 | 42/53 | 49/55 | 51/58 | 19 |
| **0.25** | **1.5** | **38/43** | **39/45** | **45/49** | **17** |
| 0.25 | 1.3 | 63/78 | 68/75 | 67/77 | 22 |
| 0.20 | 1.5 | 43/56 | 50/59 | 52/65 | 18 |
| 0.20 | 1.3 | 75/96 | 83/89 | 83/96 | 25 |

Picked **damage_scale 0.25, exponent 1.5**: roughly 2.3x longer matches, while
the exponent stays at 1.5 so a clean full-power hit is still worth far more than
a glancing knock (skill stays rewarded). Health stays 100 so the bar reads as a
percentage. A full-power head-on hit on a still target now does about 20 damage,
so a KO takes about five good hits.

## After (shipped: health 100, damage_scale 0.25, exponent 1.5), 30 matches per row

| arena | bots | 2p median (p10-p90) | 4p | 8p | draws |
|---|---|---|---|---|---|
| Stone Ruins | Easy | 92 s (56-123) | 73 s | 74 s | 0% |
| Stone Ruins | Normal | 35 s (25-42) | 40 s | 45 s | 0% |
| Stone Ruins | Hard | 21 s (17-32) | 29 s | 30 s | 0% |
| Ice Temple | Easy | 98 s (67-176) | 87 s | 89 s | 0% |
| Ice Temple | Normal | 43 s (28-56) | 45 s | 50 s | 0% |
| Ice Temple | Hard | 26 s (17-39) | 32 s | 36 s | 0% |

Each player gets about 10 launches in a Normal match (was about 5).

## Capture clock

With the new damage, Capture with no clock ends by KO after a median of
85 to 110 s (Normal bots) and 59 to 68 s (Hard). Share of matches the clock
would decide:

| bots | 30 s | 45 s | 60 s | 90 s (old) |
|---|---|---|---|---|
| Easy | 100% | 100% | 100% | 100% |
| Normal | 100% | 95-100% | 90-100% | 30-65% |
| Hard | 90-100% | 75-100% | 40-75% | 0-20% |

Picked **45 s**: Capture becomes a short paint sprint where the floor almost
always decides, and a KO-everyone win is still possible against strong
players. 30 s gave bots only ~6 shots each, which felt too little to swing the
floor.

## Draw rule

The match no longer ends in a draw when the last players go down together:
the one with the most health left before going under (smallest overkill)
survives on 1 HP. Because the attacker takes much less of a hit, this nearly
always rewards whoever made the hit. Further ties: most damage dealt, then most
knockouts. Capture's time-up ranking uses floor, then health. A draw is now
only possible on an exact tie of all of these.

## Capture damage (D-033)

Conor: in Capture a KO-only player should be able to win, but only close to the
clock. Bots in Capture mostly paint, so the KO-only case is measured with
Elimination bots and damage scaled (`balance_sim.gd -- 12 ko_pace`, Stone Ruins,
Ice Temple and Desert Temple, 36 matches per row). Hard bots stand in for a
skilled player.

| damage | players | bots | KO-only median | done by 0:45 |
|---|---|---|---|---|
| 100% | 2 | Hard | 19 s | 100% |
| 100% | 4 | Hard | 26 s | 100% |
| 65% | 2 | Hard | 30 s | 94% |
| 65% | 4 | Hard | 42 s | 78% |
| 45% | 2 | Hard | 48 s | 39% |
| 45% | 4 | Hard | 56 s | 6% |
| **50%** | 2 | Hard | **42 s** | **67%** |
| **50%** | 4 | Hard | **51 s** | **25%** |
| 50% | 2 | Normal | 64 s | 0% |

Shipped at 45%, then Conor asked for a round **50%** (`capture_damage`): a
skilled 1v1 KO-only win lands just before the clock, and against three rivals
it usually needs floor too.

## Traps on and off (D-045)

Median match length in seconds, Normal bots, 40 matches each, all Rammer
(`balance_sim.gd -- 40 traps`). No draws and no one-shot KOs in any row.

| Arena (trap) | 2 players off / on | 4 players off / on | 8 players off / on |
|---|---|---|---|
| Stone Ruins (vines) | 27 / 25 | 40 / 34 | 43 / 37 |
| Ice Temple (crystals) | 36 / 46 | 43 / 46 | 47 / 46 |
| Lava Forge (gears) | 28 / 30 | 38 / 37 | 44 / 41 |
| Desert Temple (tablets) | 32 / 35 | 35 / 37 | 41 / not run |
| Sunken Ruins (vortexes) | 32 / 37 | 38 / 40 | 44 / not run |

## Steady power, recovery and sweeping (D-046, before sweeping was removed)

Bots, all six arenas with traps. "Masher" fires at full power the moment it can,
with sloppy aim; "careful" aims well and waits.

| | before | after |
|---|---|---|
| Masher beats careful, 1v1 | 98% | 20% |
| Masher wins against three careful (fair 25%) | 60 to 69% | 27% |
| Knocked until you can launch, 4 players: usual / worst tenth | 1.6 s / 3.0 s | 0.9 s / 1.5 s |
| Knocked until you can launch, 8 players: usual / worst tenth | 1.5 s / 2.9 s | 0.8 s / 1.4 s |
| Knocked until a strong launch (75% settled), 8 players: usual / worst tenth | 1.5 s / 2.9 s | 1.0 s / 1.6 s |
| Never launching finishes in the top half, 4 players | 23% | 0% |
| Normal 4-player match, average | 48 s | 50 s |

Capture was checked again with `ko_pace`: at 50% damage a skilled knockout-only
player finishes inside 45 s 61% of the time in 1v1 and 22% against three (67% and 25% before).

## Start zones, and life without sweeping (D-047)

The same fighter in every start zone, Normal bots, all six arenas with power-ups,
480 matches per player count. Give or take 4 points in small matches, 3 in big ones.

| Players | Fair | Wins per start zone |
|---|---|---|
| 2 | 50% | 48, 52 |
| 3 | 33% | north 36, the other two 32 |
| 4 | 25% | 21 to 29 |
| 5 | 20% | 18 to 23 |
| 6 | 17% | 16 to 19 |
| 7 | 14% | 13 to 16 |
| 8 | 12.5% | 11 to 16 |

With 3 players the north start does best where a big block sits in the middle
(Desert Temple about half), because the two southern starts see each other first.
That is the least even count; the shuffle spreads it over matches. (Fixed in D-059, below.)

Average match length is 51 to 54 s for 2 to 8 players, about the same as with sweeping.

Brassworks (D-049) has its own start zones. Same test, 320 matches each for 3 and 4 players
(give or take 5 points), 60 for the rest: with 4 players 22 to 28%; with 3 the north start wins 26%
and the two southern ones 33% and 41%. No start stood out at 2, 5, 6, 7 or 8. Matches last 43 to 53 s.

## Breakables (D-050)

Median match length in seconds with power-ups only / with the two breakables too.
Normal bots, all Rammer, 16 matches per cell, so differences of a few seconds are noise.

| Arena | 2 players | 4 players | 8 players | Broken per match (of 2) |
|---|---|---|---|---|
| Stone Ruins | 35 / 42 | 43 / 42 | 47 / 48 | 1.1 to 1.4 |
| Ice Temple | 46 / 49 | 40 / 41 | 46 / 46 | 1.4 to 1.9 |
| Lava Forge | 28 / 37 | 40 / 40 | 42 / 43 | 1.1 to 1.5 |
| Desert Temple | 41 / 40 | 42 / 41 | 45 / 44 | 1.3 to 1.9 |
| Sunken Ruins | 33 / 37 | 42 / 42 | 43 / 49 | 1.1 to 1.8 |
| Twin Shrines | 39 / 40 | 40 / 42 | 42 / 44 | 1.6 to 2.0 |

1v1 gets a little longer where a crate gives cover. The bots only break what is in their way; people will also go for the ability charge.

## Biker, Saw and 3-player starts (D-059)

Normal bots, power-ups and breakables on, all seven arenas unless named.

| | 4-player wins before | after | Duel wins before | after |
|---|---|---|---|---|
| Fair | 25% | 25% | 50% | 50% |
| Biker | 12% | 26 to 28% | 59% | 59% |
| Saw | 15% | 23 to 24% | 38% | 61% |

240 to 400 matches per number for these two, give or take 5 points. Shorter cooldowns, a longer
Buzzsaw and a stronger Swerve changed nothing: both were being knocked out before it mattered.

Wins of each start in a 3-player match, same fighter in all three (fair is 33%). 240 matches
before, 200 to 400 after, so give or take 6 points:

| Arena | Before: north / south-east / south-west | After |
|---|---|---|
| Stone Ruins | 33 / 31 / 36 | not changed |
| Ice Temple | 50 / 21 / 29 | 31 / 37 / 31 |
| Lava Forge | 28 / 36 / 36 | not changed |
| Desert Temple | 53 / 22 / 25 | 36 / 33 / 31 |
| Sunken Ruins | 48 / 25 / 27 | 34 / 31 / 34 |
| Twin Shrines | 46 / 27 / 27 | 37 / 32 / 32 |
| Brassworks | 27 / 35 / 38 | 28 / 37 / 35 |

Twin Shrines is touchy: moving the two southern starts by 10 px of art swings the north start from 29% to 37%.

## Balance, round two (D-060)

Normal bots, all seven arenas, power-ups and breakables on. About 270 4-player matches and 210 duels
per fighter after, so give or take 5 and 7 points. The duels before are the D-047 numbers.

| | 4-player before | after | Duels before | after |
|---|---|---|---|---|
| Fair | 25% | 25% | 50% | 50% |
| Rammer | 12% | 20% | 51% | 57% |
| Boom | 12% | 24% | 63% | 54% |
| Steam | 14% | 22% | 53% | 61% |
| Shogun | 14% | 19% | 56% | 55% |
| Dash | 14% | 21% | 36% | 36% |
| Toxic | 43% | 29% | 51% | 53% |

Across all 36, 4-player wins now run from 15% (Frost) to 36% (Target). Before it was 12% to 43%.

## Dash in 1v1s (D-072)

Same test as above, only Dash changed. 280 to 840 matches per number, give or take 4 to 5 points.

| Dash | 1v1 wins | 4-player wins |
|---|---|---|
| Before: 2/4/2/4, Nitro to 70% | 38% | 23% |
| Nitro ready in 6 s instead of 8 | 35% | 25% |
| Nitro hits 70% harder instead of 40% | 39% | 24% |
| Stats 3/4/2/3 | 45% | 23% |
| Stats 3/4/2/3, Nitro to 90% | 56% | 26% |
| **Now: 3/4/2/3, Nitro to 80%** | **50%** | **24%** |

## Crown Rush (D-097)

Four bots with the same hero, traps on, goal 20 seconds, clock 60 seconds.

| Arena | Bots | Matches | Median length | Won on the goal | Steals per match | KOs per match |
|---|---|---|---|---|---|---|
| Twin Shrines | Easy | 24 | 45 s | 21 | 9 | 0.0 |
| Twin Shrines | Normal | 200 | 50 to 56 s | 145 | 18 | 0.2 |
| Brassworks | Easy | 24 | 55 s | 16 | 12 | 0.0 |
| Brassworks | Normal | 24 | 52 s | 18 | 20 | 0.1 |

A fighter holds the crown about 12 seconds a match on average. In Twin Shrines the two left and right starts won 60% of matches and the top and bottom ones 40%; starts are shuffled, so this evens out.
