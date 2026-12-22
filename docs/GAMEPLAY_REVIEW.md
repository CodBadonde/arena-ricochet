# Gameplay review, build 0.1.79 (2026-12-22)

> Conor chose fixes 1 to 4 on 2026-12-22 and they are built: see D-046 in [DECISIONS.md](DECISIONS.md).

Arena Ricochet has a good core and close finishes, but it is not yet a fair competitive game: **launching fast beats launching well**. One rule change fixed most of that in my tests, and I would do it before adding more content.

This covers build 0.1.79 (PR 63). I ran about 19,000 bot matches in a throwaway copy; the game itself is unchanged. Bots are not people, so I say below what only you can judge on your phone. Most win rates are good to about 10 points either way.

## Verdict

| Question | Answer | Basis |
| --- | --- | --- |
| Is the core fun? | Probably, in short bursts | Judgement |
| Does skill beat luck? | In 1v1 yes, but it rewards speed more than aim | Measured |
| Enough to decide between launches? | Not yet: full power at the nearest rival is nearly always right | Both |
| Anything to do while rolling? | Very little | Both |
| Are the fighters balanced? | Mostly, with about ten outliers | Measured |
| Is match length right? | Slightly short when players are good | Both |
| Do traps add choices? | Vortexes and tablets yes, vines not really | Judgement |
| Pay-to-win? | No | Measured |
| Fair online? | Not yet: slow connections would lose | Partly measured |

## The main problem: speed beats aim

I gave one bot a different play style and matched it against careful bots that aim well (about 2.5° off) but take 0.6 to 1.2 seconds to shoot. Everyone played Robo.

| Style | Wins 1v1 (fair is 50%) | Wins against three careful players (fair is 25%) |
| --- | --- | --- |
| Fast and sloppy: full power, 13° off, almost no pause | 98% | 69% |
| Fast and random: full power in any direction | 35% | 60% |

Firing in random directions wins 60% of four-player matches. Three things cause it:

- **Moving is safe.** Whoever is moving into a hit takes much less damage, so constant launching is both attack and defence.
- **It is hard to miss.** With 4 to 8 players, about 9 in 10 launches hit somebody.
- **Full power has no downside.** A bot that always used 100% beat an identical one that matched power to distance 78% of the time.

### The fix I recommend: steady power

A launch fired the instant you stop does 30% damage. That grows to 100% over one second of standing still, shown by a ring filling around the token. You can still launch at any time to escape, but a big hit needs a moment of risk. It also suits the curling stone idea.

| Rule tested | Sloppy masher wins 1v1 | Masher wins, 4 players | Random wins, 4 players | Four careful players, average match |
| --- | --- | --- | --- | --- |
| As built | 98% | 69% | 60% | 39 s |
| Half-second wait after stopping | 53% | 36% | 43% | 31 s |
| Steady power from 50% | 68% | 36% | 35% | 43 s |
| **Steady power from 30%** | **26%** | **14%** | **16%** | **46 s** |

Good aim still wins with it: the accurate bot beat the sloppy one 84% of the time at equal speed. Chilli's ability is about relaunching quickly, so it would need a rethink.

## Other things to fix

**Hiding pays.** A player who never launches finishes in the top half of about 45% of four-player matches and wins 13%. In Silver, against Normal bots, that gains about 1 Trophy a match. Trophies should need some damage dealt, or idle players should start losing health.

**Knockouts often go to the wrong player.** In about half of four-player knockouts, and nearly two thirds with eight players, someone else had done more collision damage. Give assists, with Coins and challenge credit.

**Big matches are luckier.** A Hard bot beats a Normal one 92% of the time in 1v1. It wins 41% against three (fair is 25%) and 23% against seven (fair is 12.5%). That is fine for fun, but I would base ranked on 1v1 and four players and keep eight as a party mode.

**You mostly watch.** A full-power roll lasts 2.5 seconds, and players spend about 65 to 80% of a match rolling. The only thing to do is one ability every 15 seconds or so. An idea worth prototyping is sweeping, as in curling: hold to slide a little further or bend slightly, once per launch.

**Arenas play alike.** All five are the same box with one block in the middle. Floor grip and traps vary them, but a new shape would do more, such as two smaller blocks or a central gap to shoot through.

## Fighters

Fair is 50% in duels and 25% with four players. Each fighter played 210 duels and about 155 four-player matches, so treat gaps under 7 points as noise. Bots use movement abilities badly, so test the weak movers yourself before changing them.

| Watch | Fighter | Duel | Four players |
| --- | --- | --- | --- |
| Strong | Knight | 67% | 29% |
| Strong | Toxic | 51% | 40% |
| Strong | Target | 52% | 39% |
| Strong in duels, weak in crowds | Biker | 65% | 16% |
| Strong in duels, weak in crowds | Steam | 62% | 15% |
| Weak | Tide | 37% | 10% |
| Weak | Void | 36% | 16% |
| Weak | Magnet | 41% | 15% |
| Weak | Disco | 37% | 19% |
| Weak in duels | Storm | 30% | 24% |

- **Volt's ability does nothing in 1v1.** It only hits a second enemy, and there isn't one. It should hit the first target when nobody else is near.
- **Tide, Magnet, Rammer and Storm** did no better with their ability than without it, in a small test of 50 matches each.

## Match length and tension

- Typical matches last about 40 seconds with Normal bots and 27 with Hard ones. I would aim for 45 to 75 seconds between good players; steady power moves that way.
- **Comebacks work.** In 1v1, whoever is ahead when the first player drops to half health wins about 74% of the time. Winners finish with only about 20% health. This is one of the best things in the game.
- Being knocked out first in a four-player match means about 16 seconds of waiting, and you can rematch at once. That is fine.
- **Capture is in decent shape.** With four players, only fighting won 15% and only painting won 41% (fair is 25%), so painting may be slightly too strong.

## Traps

Traps moved match length by up to about 7 seconds and did not clearly change how often the better bot won. They are not adding unfair luck.

- **Best:** vortexes and tablets, because you can plan a shot around them.
- **Weakest:** vines. They only take speed away.
- **Gears:** the boost is useful, but they sit in line with the centre block, so the obvious shot over one hits the block. Try moving them to open lanes.

## Money and online fairness

**Not pay-to-win.** Average win rates by price group are close, and the most expensive fighters are not the strongest.

| Group | Duel | Four players |
| --- | --- | --- |
| Starter | 53% | 24% |
| Level road | 49% | 27% |
| Rare | 48% | 31% |
| Epic | 53% | 21% |
| Legendary | 49% | 22% |

The risk runs the other way: someone who saves 9,000 Coins for Void gets one of the weakest fighters. Fix the weak Epics and Legendaries before selling anything.

**Slow connections would lose.** Adding 0.15 seconds of delay per launch cut a bot's 1v1 win rate from an even 50% to 30%. Steady power only lifts that to 37%, so nearby servers and matching people by connection will still matter.

**Bots have two small advantages over people.** They run on the server with no delay, and their code slightly prefers a human target over another bot. Remove that preference for online matches.

**Ranks can be farmed.** Trophies count in offline matches against Easy bots. Ranks should restart, and count online matches only, once accounts exist.

## What I would do, in order

1. Build steady power, with a switch so you can compare both versions.
2. Stop hiding from earning Trophies, add assists, and fix Volt in 1v1.
3. Tune the ten outlier fighters, after step 1 because it will move the numbers.
4. Prototype sweeping while you roll.
5. Make one arena with a different shape, then the breakable traps.

## What only you can test

1. **The flick test.** Play five 1v1s against Normal, flicking at full power as fast as you can without really aiming. Then play five taking your time. If flicking wins more, the main finding holds on a phone.
2. Does waiting for a roll to end feel tense or boring?
3. Do hits feel good enough that you want another straight away?
4. With eight players, can you always tell which token is yours and who hit you?
5. Do you stop because you are finished or because you are bored? Play against a friend too, since bots can't show whether beating a person is fun.
