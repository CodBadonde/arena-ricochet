# Economy and progression plan

> **Status: approved by Conor on 2026-12-20 (D-020), with small changes from a check against top games (D-023, section 14).** Phase A (no real money, on the device) is built (D-024, issue #36): Coins, unlocks, level road, challenges, Drops, achievements, mastery and a Coin shop for titles and borders. Ranks and the free season pass track are built too (D-042). The paid Pass track, skins, effects, Gem purchases and ads are not built yet. All numbers are starting points to tune with real play data.

This is the plan for how Slam Stones earns money and keeps players coming back, written for a competitive mobile PvP game that aims for the top-grossing charts **without being pay-to-win**.

## The short version

- **Two currencies.** **Coins** are earned by playing. **Gems** are bought with real money (plus a small free trickle).
- **Characters:** 4 free at the start, 6 more free from the account level road in the first week or two, the other 8 unlocked with Coins (or Gems as a shortcut). A regular player can unlock every launch character in about 10 weeks without paying. *Second wave (D-027):* 18 more characters; 6 join the level road (up to level 30) and 12 are Coin unlocks, so all 36 take a regular player about 6 months.
- **Money buys looks and time, never power.** No upgrade levels, no stat boosts, no paid maps or modes, no loot boxes.
- **What earns the money:** a monthly **Ricochet Pass** ($4.99, Plus $9.99), a **cosmetics shop** (skins, trails, KO effects, paint styles, borders, titles, emotes), **Gem packs**, and a one-time starter pack. Optional rewarded ads later.
- **What keeps people playing:** daily and weekly challenges, achievements, per-character mastery, account level road, ranked seasons, and a "your main" card on the home screen.
- **When:** a local, no-real-money version (Coins, unlocks, challenges, achievements) can be built now to test the feel. Real payments need online accounts (M2) and Play release builds (M3).

## 1. Fairness rules (the line we never cross)

Skill decides who wins. These rules hold for every feature below:

1. **Money never changes a match.** No character levels, gear, boosts, extra health or ability charge for sale. A character bought today has the same stats as one earned in a month.
2. **Every character can be earned by playing.** Including new ones on launch day: no character is ever paid-only. (Brawl Stars sold its Kaze brawler for $50 as the only way to get him in 2025; Supercell's own year review says the paid-only route, not the price, was the real problem.)
3. **No loot boxes or paid random rewards.** Everything in the shop shows exactly what you get and the price. This avoids Brazil's ban on loot boxes for under-18s (in force from March 2026), Belgium's ban, and Google Play's odds-disclosure rules.
4. **Every map and mode is free for everyone.** Selling maps would split players into separate queues and make matchmaking slower.
5. **Honest selling.** No fake countdown timers, no "only 2 left", clear real-money prices, and a purchase confirmation every time.

The one grey area is that characters have different stats (D-017 proposal). Selling them is still fair because the stats are balanced (12 points each, sidegrades not upgrades) and every one can be earned with Coins. If Conor would rather remove even that, see decision 1 at the end.

## 2. Currencies

| | **Coins** (soft) | **Gems** (hard) |
|---|---|---|
| How you get them | Every match, daily and weekly challenges, achievements, mastery, Pass, level road | Real money; small amounts from the Pass and achievements |
| What they buy | Characters, some cosmetics (borders, titles, basic skins), challenge rerolls | Everything Coins buy (as a shortcut), premium skins and effects, bundles |
| Cap | No cap, but match Coins cap at 600 a day so farming bots isn't worth it | None |

Pass XP is a progress bar, not a currency: you can't spend it.

Why only two: every extra currency (keys, tokens, credits, dust) makes the shop harder to read. Brawl Stars has spent years removing currencies for this reason. One "earned" and one "bought" currency is enough.

### Earning Coins (starting numbers)

| Source | Coins |
|---|---|
| Finish a match | 20 |
| Each KO | 15 |
| Win | 40 |
| Top half of the field (not the winner) | 15 |
| First win of the day | 100 |
| Each daily challenge (3 a day) | 50 |
| Weekly challenges | 100 each, plus 100 for finishing all 5: 600 a week (D-084) |
| Achievements | 50 to 500 each |
| Daily Ricochet Drops (up to 3 a day, see section 6) | ~60 on average |
| Login gifts, 14 days, once per player (D-081) | 1,700 in all, plus 50 Gems, 5 Drops, a Rare hero of your choice on day 7 (D-084) and a Rare skin on day 14 |
| Token Tumble, first go of the day (D-063) | 50, plus 25 for each of three stars (clearing the wall gives all three, D-066) |

An average match pays about 45 Coins. Simulated weekly earnings:

| Player type | Plays | Coins a week | One Epic character (6,000) | All 8 first-wave Coin characters (45,000) | All 20 Coin characters (117,000) |
|---|---|---|---|---|---|
| Casual | 4 matches, 4 days a week | ~1,300 | ~1 month | ~8 months | ~1.7 years |
| Regular | 10 matches, 6 days a week | ~4,800 | ~9 days | ~9 to 10 weeks | ~6 months |
| Grinder | 25 matches, 7 days a week | ~6,500 | ~6 days | ~7 weeks | ~4 months |

With the second wave (D-027) the full collection takes a regular player about 6 months. That suits a live game (Brawl Stars' full roster takes far longer), but when real launches happen the second wave should arrive as release events (free unlocks through challenges, section 3) rather than all at once.

The match cap keeps grinders from racing too far ahead; challenges are where most Coins come from, which rewards coming back every day rather than playing for 6 hours.

### Gems

Roughly 130 Gems = $1. Bigger packs give bonus Gems. The price points are the ones every similar game uses; each pack holds 7 to 10% more Gems than the same pack in Clash of Clans (500 / 1,200 / 2,500 / 6,500 / 14,000 from $4.99 up). Changed in D-073.

| Pack | Price | Gems |
|---|---|---|
| Handful | $0.99 | 100 |
| Pouch | $4.99 | 550 |
| Bag | $9.99 | 1,300 |
| Chest | $19.99 | 2,700 |
| Vault | $49.99 | 7,000 |
| Hoard | $99.99 | 15,000 |

Free Gems: about 150 a month from the free Pass track, achievements and Drops, under a third of a Rare skin, but **not** enough to buy the Pass with Gems (the Pass is sold for real money only, as Brawl Stars changed to in 2024; otherwise one purchase pays for every future Pass).

## 3. Characters: what is locked and how to unlock

36 characters (18 at launch plus Conor's second wave of 18, D-027), sorted into price groups. The groups only set the price; they are **not** power levels (stats and abilities: [CHARACTERS.md](CHARACTERS.md)). Which character goes in which group is up to Conor.

Rarity and how a hero is unlocked are two separate things (D-070). Rarity sets the look and the price:

| Rarity | Colour | Heroes for Coins | Coins | Gems | Free heroes |
|---|---|---|---|---|---|
| Common (10) | Green | – | – | – | Start: Robo, Rammer, Dash, Spike. Levels: Champ (2), Tide (3), Blaze (5), Frost (7), Saw (10), Candy (12) |
| Rare (10) | Blue | Volt, Toxic, Spore, Fang, Jester, Chilli, Target | 3,000 | 300 | Quake (15), Knight (18), Storm (21) |
| Epic (9) | Purple | Magnet, Gravity, Boom, Steam, Disco, Alien, Biker | 6,000 | 600 | Thorn (24), Hive (27) |
| Legendary (7) | Gold | Shadow, Void, Draco, Shogun, Wizard, Shark | 9,000 | 900 | Pharaoh (30) |

The level road climbs through the rarities and ends on a free Legendary.

Other ways in:
- **Login gift, day 7 (once):** pick any Rare sold for Coins that you don't own, or 2,000 Coins if you own them all (D-084).
- **Pass tier 25 (free track):** pick any locked Rare or Epic, or 2,000 Coins if you own them all.
- **Free trial:** every locked character is playable in a weekly "rotation" (3 at a time) in unranked, so you can try before you save up.
- **New characters after launch:** a free release event (challenges that unlock them in about 2 weeks of normal play), plus Gems for anyone who wants them now.

## 4. What Gems and Coins buy (the shop)

All cosmetic. Ideas that fit this game in particular:

| Item | What it is | Typical price |
|---|---|---|
| **Character skins** | Redrawn token art (e.g. Frost "Ember", Robo "Gold Plated"); some animated | Rare (new colours) 500 Gems or 5,000 Coins / Epic 1,000 or 12,000 / Legendary 1,900 or 20,000 (D-071, D-073, built) |
| **Launch trails** | What streams behind you in flight (sparks, bubbles, comet tail) | 99 to 249 Gems |
| **Impact effects** | The burst when you hit someone (stars, confetti, lightning) | 149 to 299 Gems |
| **KO effects** | What happens when you knock someone out (firework, ghost, shatter) | 199 to 499 Gems |
| **Paint styles** | Patterns for Paint and Capture modes (stripes, splats, footprints), always in your own colour | 99 to 249 Gems |
| **Avatar borders** | Frame around your picture in lobbies and results | 1,000 Coins to 299 Gems; best ones earned only |
| **Titles** | Text under your name ("Bank Shot Artist"), coloured by rarity | Mostly earned with hard feats, achievements and mastery; one in the Pass; four money titles for 1,000 to 40,000 Coins (D-074) |
| **Emotes / stickers** | Quick reactions in the lobby, on KO, on the results screen | 49 to 99 Gems |
| **Player card banners** | Background of your profile card | 500 Coins to 149 Gems |
| **Bundles** | Skin + trail + border at a discount | Usually 20 to 30% off |

**Maps are not sold** (fairness rule 4). Instead: new arenas arrive free for everyone, seasonal arena variants (e.g. Ice Temple at night) appear in rotation, and arena-themed cosmetics (an Ice Temple trail, border and banner) can be sold alongside each new arena.

**Built (D-073):** heroes, skins and borders are grouped by rarity, best first. The hero of the day is 10% off, one a day per player.

**Shop layout (plan):** a "Featured" slot (changes weekly), a "Daily deals" row of 4 items (changes each day), the full catalogue browsable at any time, and Gem packs. No timers on items in the main catalogue.

**Starter pack:** one-time, $1.99: 300 Gems, an Epic character of your choice, and a starter border. Shown after the 5th match, not on first launch.

## 5. Ricochet Pass (season pass)

Most top-grossing mobile games run a pass (about 60% of the top 20% by 2022, per GameRefinery), and it is the most reliable money-maker for a skill game because players pay for rewards they earn by playing.

- **Season length:** 30 days (one per month). Short passes sell more often and are fairer to late joiners.
- **50 tiers**, earned with Pass XP from matches and challenges. A regular player finishes in about 3 weeks; a casual player reaches about tier 30.
- **Free track:** Coins, one character pick at tier 25, a border, a few Gems, one emote.
- **Premium track ($4.99):** a new themed skin at tier 1 (instant reward helps it sell), 3 more skins through the season, trails, effects, borders, titles, about 150 Gems in total, and an exclusive legendary skin at tier 50.
- **Pass Plus ($9.99):** premium track + 10 tiers skipped + a colour variant of the tier-50 skin.
- **After tier 50:** a bonus loop of 500 Coins every few tiers so keen players always have something to earn.
- Pass skins come back in the shop about a year later at full price, so missing one is not permanent.
- Each season has a theme (e.g. "Frostbite", "Neon Nights") tied to the new skins, arena variant and challenges.

**Built so far (D-042):** the free track, on the device. Tier 1 needs 300 XP and each later tier 18 more (37,050 for all 50). Simulated: a casual player (4 matches, 4 days a week) ends the season on tier 29, a regular one (10 matches, 6 days a week) finishes on day 23. Free rewards per season: 2,500 Coins, 50 Gems, 4 Drops, a Rare or Epic fighter, a title and a border. Emotes stay free for everyone (D-040), so the planned free emote became a title. The paid track is shown as "planned" and can't be bought. It must never contain Drops, because a paid Drop is a loot box.

Pricing follows the Brawl Stars ladder ($3.48 Pass / $5.23 Plus in mid-2025) set slightly higher for a smaller game; tune with sales data.

**Later idea: a monthly subscription ("Ricochet Club").** Since mid-2026 Google keeps only 10% of subscription payments versus 20% (plus a 5% billing fee) on one-off purchases for new installs in the US, UK and EU. A $4.99 a month subscription that includes the Pass and a daily Gem drip could therefore earn more per dollar. Test it after launch, not at launch.

## 6. Daily and weekly challenges

- **3 daily challenges**, new each day at local midnight. 50 Coins + 150 Pass XP each. One free re-roll a day in total: it swaps the one challenge you press RE-ROLL on, after a warning (D-076). More for 20 Gems is an idea, not built.
- **5 weekly challenges**, harder, new each Monday. 100 Coins + 200 Pass XP each, plus 100 Coins for finishing all five: 600 Coins and 1,000 Pass XP in all. It was 80 each plus 200, which left casual players with too little (D-084). Finishing all five gets its own celebration page (D-072).
- **Login gifts (D-081, D-084, built):** one gift a day for 14 days: Coins 200, Drop, 20 Gems, Coins 200, Drop, Coins 250, a Rare hero you choose, Coins 250, Drop, Coins 300, 30 Gems, 2 Drops, Coins 500, then a free Rare skin. A missed day loses nothing. Once per player. Someone who owns all 7 Rare heroes sold for Coins gets 2,000 Coins on day 7. The Coins, Gems and Drops together are worth about half a Rare skin.
- **Ricochet Drops:** your 1st, 3rd and 6th win each day give a free Drop. Tap to open, SKIP, or OPEN ALL when several wait (D-072): a random reward (mostly Coins and Pass XP, sometimes a cosmetic or a few Gems). The odds are shown on the Drop before you open it. Drops are **never sold** and can't be bought with Gems, so this is a free reward, not a loot box. (Brawl Stars' Starr Drops, Clash Royale's Lucky Drops and Stumble Guys' Stumble Drops all work this way.) Check Brazil's under-18 rules before launch there.
- **Login calendar:** 7-day loop of small rewards. Missing a day pauses it; it never resets to day 1 (no punishment for a day off).

Example challenge pool, built from what the simulation already tracks:

| Daily | Weekly |
|---|---|
| Win a match | Win 5 matches |
| Get 3 KOs | Get 20 KOs |
| Deal 500 damage | KO someone after bouncing off 2 walls |
| Land a hit over 80% power | Win a Capture match with the most floor |
| Paint 30% of the floor in one match | Win with 3 different characters |
| Play 3 matches with a Speed 4+ character | Finish top half in 10 matches |
| Bank a shot off a wall into an opponent | Win without taking more than 50 damage |

### Weekend event (D-097)

Crown Rush pays for seconds with the crown over the whole weekend (`EventCatalog.STEPS`). A match gives 20 at most and about 12 on average.

| Seconds | Reward |
|---|---|
| 20 | 100 Coins |
| 60 | Free Drop |
| 150 | 200 Coins |
| 270 | 10 Gems |
| 400 | Title CROWN KEEPER, or 500 Coins for whoever has it |

## 7. Achievements

Permanent goals with Bronze / Silver / Gold steps. Rewards are Coins, a few Gems, and **titles and borders you can't buy**, which is what makes them worth showing off.

**Built (D-085):** 14 achievements with three tiers each. The player claims each tier in PROGRESS, which shows the goal, the progress and what every tier gives. Current targets are in `EconomyCatalog.ACHIEVEMENTS`; the ones set from simulated battles are Biggest hit 20 / 30 / 40, Damage 10k / 50k / 250k, Wall-bounce KOs 10 / 50 / 250, Wins 10 / 100 / 500, Floor painted 500 / 2,500 / 10,000 %, Heroes owned 10 / 20 / 30, and Wins with half health or more 1 / 10 / 25.

The original plan, about 40 in five groups (targets above replace these):

| Group | Examples (Bronze / Silver / Gold) | Top reward |
|---|---|---|
| **Combat** | KOs: 50 / 500 / 5,000 · Damage dealt: 10k / 100k / 1M · Biggest single hit: 40 / 60 / 80 | "Wrecking Ball" title |
| **Trick shots** | Wall-bounce KOs: 10 / 100 / 1,000 · Triple-bounce hit · KO two players in one launch · KO someone while you have under 10 health | "Bank Shot Artist" title + border |
| **Survival** | Wins: 10 / 100 / 1,000 · Win with full health · Win an 8-player match · Win 5 in a row | "Last One Standing" border |
| **Paint** | Floor painted: 1k / 10k / 100k m² · Capture wins · Steal 50% of a rival's paint in one match | "Painter" title + paint style |
| **Collector** | Own 10 / 15 / all characters · Reach mastery 5 with 5 characters · Complete a Pass | Animated border |

Hidden achievements (e.g. "KO yourself into a wall at full speed and survive") add surprise.

## 8. Character mastery and "your main"

- Each character earns **mastery points** from matches with it (more for wins and KOs). 10 mastery levels.
- Rewards: Coins at each level, a character title ("Rammer Veteran") at 5, a character-specific border at 8, and an **earned-only skin variant** at 10. These can't be bought, so a mastered character shows real time and skill.
- **Home screen "main":** the home screen shows the player's main character: most played by default, with a toggle for best KO/death ratio or win rate (Conor's request). It shows mastery level, wins and best hit, built on the local stats from D-018 (PR #26); the first version of this card is in PR #31.

## 9. Account level road and ranked

- **Account level:** every match gives account XP. Levels 1 to 30 form a "road" of rewards: the 6 free characters (levels 2, 3, 5, 7, 10, 15), Coins, a starter border, and unlocking Ranked at level 8. Front-loaded so new players unlock something nearly every session in week one (Supercell credit early-reward buffs on Brawl Stars' Trophy Road for better early retention).
- **Ranks (D-042, D-078):** Bronze (0), Silver (100), Gold (300), Platinum (650), Diamond (1,200), Champion (2,000 Trophies), each split into III, II, I. Nobody loses Trophies. Quick matches pay by place: 1v1 12/1, 4 players 18/7/3/1, 8 players 36/14/8/5/4/3/2/1, and 25% more in Season 1. Only online quick matches count once the server is open. A new season starts two ranks lower, not below Silver.
- **Ranked (M5):** a rating with leagues (Bronze to Champion). Ranked seasons match Pass seasons. End-of-season rewards are borders, titles and Coins only. Everyone plays with the same balanced stats.

## 10. Ads (optional)

**Launch with no ads.** Brawl Stars and Clash Royale have none, and the top PvP games earn from purchases. Add ads later only if few players ever pay, and then **rewarded ads only**, chosen by the player:
- Watch an ad to double a match's Coins (up to 5 a day), or for a second challenge reroll.
- **Never** forced ads between matches, never banners on screen during play.
- Buying anything at all turns off the "double Coins" ad offer and gives the doubled Coins for free on the first 3 matches a day instead (rewards payers without ads).

Rewarded ads earn useful money from the large majority of players who never pay, but they need consent screens (GDPR) and an ad SDK, so they can come after launch.

## 11. How it gets built (phases)

| Phase | When | What |
|---|---|---|
| **A. Local trial** | Can start now (M1/M4) | Coins earned and spent on the device, character locks, daily challenges, achievements, mastery, home-screen main. No real money. Lets Conor feel the loop. Wiped when accounts arrive. |
| **B. Accounts** | With online play (M2) | Coins, Gems, unlocks and stats move to the server so they can't be edited on the phone. Backend choice (e.g. Nakama, which has wallets, purchase checking, leaderboards and a Godot client) is decided with the M2 networking decision. |
| **C. Store launch** | With Play release builds (M3) | Google Play Billing (official Godot plugin), receipts checked on the server, Gem packs, starter pack, Pass, shop. Privacy policy, age rating, ads consent if ads are used. |
| **D. Live game** | After launch (M5) | Monthly seasons, ranked, events, subscription test, price tests. |

Tech rules for all phases:
- Prices, rewards, challenge lists and shop rotation live in data files (and later remote config), not in code, so they can be tuned without an app update (same idea as D-005).
- The simulation never knows about the economy (D-004). The match reports results; the economy layer turns them into rewards.
- Once accounts exist, the server is the only source of truth for currency and unlocks.

## 12. Numbers to watch

| Metric | What it tells us |
|---|---|
| Day 1 / 7 / 30 retention | Whether people come back (the most important number) |
| Matches per day per player | Whether challenges and the Pass drive play |
| Payer conversion (% who ever pay) | Usually low single digits in F2P; the starter pack is aimed at this |
| Pass purchase rate | The core earner |
| Average revenue per daily user (ARPDAU) | Overall health |
| Time to unlock each character | Whether the Coin prices feel fair |
| Win rate by character, owned vs trial | Early warning if any paid character is too strong |

## 13. Decisions (approved by Conor, 2026-12-20)

Conor approved all seven recommendations and asked for a check against top games in the category. The check (section 14) kept every decision and made four small changes, marked *changed*.

1. **Characters with different stats are sold,** as balanced sidegrades that are all earnable with Coins.
2. **Maps are never sold.** Arena-themed cosmetics instead.
3. **No paid loot boxes.** Direct purchase only. *Changed:* free daily Ricochet Drops with shown odds are added, never sold.
4. **Ads:** *changed:* launch with no ads; rewarded ads only, and only if needed later.
5. **Pass:** $4.99 / Plus $9.99 a month, 50 tiers.
6. **Starting roster:** *changed:* 4 free at the start and 6 from the level road (was 6 and 4). Same 10 free, but new players unlock one every session or two in week one.
7. **Build Phase A** (no real money, on the device) next.

Also *changed:* premium skin prices raised to 299 / 599 / 999 Gems, still well under Brawl Stars.

## 14. How the plan compares with top games

Checked against Brawl Stars and Clash Royale (Supercell), Stumble Guys (Scopely) and Pokémon Unite, the closest top-grossing real-time PvP games on mobile.

| Topic | What top games do | Our plan |
|---|---|---|
| Unlocking characters | Brawl Stars: earned with Credits by rarity (Rare 160 up to Legendary 3,800 since Aug 2026), or Gems. Unite: earned coins or Gems. All sell characters with different stats. | Same model: earn with Coins or buy with Gems. Never paid-only. |
| Power upgrades | Brawl Stars and Clash Royale sell levels and upgrades. Unite's stat-boosting held items were widely called pay-to-win. | **Deliberately not copied.** This is the biggest difference: we give up upgrade revenue to stay skill-based. |
| Random rewards | Free daily drops for wins: Brawl Stars Starr Drops, Clash Royale Lucky Drops (replaced chests in 2025), Stumble Guys Stumble Drops. | *Added:* free Ricochet Drops for wins 1, 3 and 6, odds shown, never sold. |
| Season pass | Brawl Stars Brawl Pass / Plus. Clash Royale Gold $5.99 / Diamond $11.99 (since 2023). Stumble Pass. All monthly-ish with about 50 tiers. | $4.99 / $9.99 a month, 50 tiers. Within the range for a newer game. |
| Skin prices | Brawl Stars (Aug 2026): Epic 149, Mythic 199, Legendary 299 Gems, roughly $8 to $17 at its Gem pack rates. | Rare 500, Epic 1,000, Legendary 1,900 Gems: about $3.80 / $7.70 / $14.60 at our $9.99 pack rate. Brawl Stars at its own $9.99 pack rate: Super Rare 79 Gems is $4.60, Epic $8.80, Legendary $17.60. So ours are 12 to 18% lower (D-073). |
| Maps | None sell maps; all arenas are free. | Same. |
| Ads | Supercell games: none. Stumble Guys' revenue was all purchases in 2022 reporting. | *Changed:* no ads at launch. |
| New players | Brawl Stars starts with one brawler and unlocks more quickly; its early-reward buffs improved retention. | *Changed:* 4 to start, 6 more from levels 2 to 15. |
| Currencies | Stumble Guys merged currencies into Coins; Brawl Stars keeps several; Unite was criticised for too many. | Two (Coins, Gems). |

## Sources

- TopUpList, [Brawl Stars Gem packs, 2026](https://topuplist.com/blogs/detail/brawl-stars-gems-price-best-value-packs-2026), and AxeeTech, [Brawl Stars Gems to USD](https://axeetech.com/brawl-stars-gems-to-usd-calculator/) (November 2026): 80 Gems $4.99, 170 $9.99, 360 $19.99, 950 $49.99, 2,000 $99.99. Third-party lists that agree with each other.
- TopUpList, [Clash of Clans Gem packs, 2026](https://topuplist.com/blogs/detail/clash-of-clans-gems-price-best-value-packs-2026). Third-party list.
- MobileMatters, [Brawl Stars skin rarities](https://mobilematters.gg/brawl-stars/brawl-stars-guide-to-skin-rarities) (2024): Rare 29, Super Rare 79; Epic, Mythic and Legendary match the August 2026 release notes below.
- Supercell, [2025 in review (Brawl Stars)](https://supercell.com/en/games/brawlstars/blog/community/2025-in-review-franks-blog-post): Kaze pricing backlash, Trophy Road early-reward buffs.
- Supercell, [Incoming changes to the Brawl Pass](https://supercell.com/en/games/brawlstars/blog/news/incoming-changes-to-the-brawl-pass/): Pass no longer bought with Gems from 2024.
- Sportskeeda, [Brawl Stars Season 40 Brawl Pass cost](https://www.sportskeeda.com/mobile-games/brawl-stars-season-40-brawl-pass-cost-rewards): $3.48 / $5.23 pricing, 50 tiers.
- Deconstructor of Fun, [Battle passes analysis](https://deconstructoroffun.com/blog/2022/6/4/battle-passes-analysis): pricing, monthly seasons, free-Gem loop pitfall.
- PocketGamer.biz, [GameRefinery: battle passes in top-grossing games](https://www.pocketgamer.biz/news/78958/gamerefinery-battle-pass-implementation-in-top-grossing-mobile-games/).
- Google Play, [service fees (2026 changes)](https://support.google.com/googleplay/android-developer/answer/16954621) and [payments policy (loot box odds)](https://support.google.com/googleplay/android-developer/answer/9858738).
- PC Gamer, [Brazil bans loot box sales to minors](https://www.pcgamer.com/gaming-industry/brazils-president-has-signed-a-ban-on-selling-loot-boxes-to-minors-as-part-of-a-larger-online-child-safety-law).
- Supercell, [Brawl Stars release notes, August 2026](https://supercell.com/en/games/brawlstars/blog/release-notes/release-notes-august-2026): Brawler Blast credit costs, skin Gem prices, daily drops.
- Supercell, [Pass Royale price changes](https://supercell.com/en/games/clashroyale/blog/news/pass-royale-price-changes-2/): Gold $5.99 / Diamond $11.99.
- RoyaleAPI, [Clash Royale replaces chests](https://royaleapi.com/blog/rip-chests-2025-q1-update): Daily Battle Rewards and Lucky Drops.
- Stumble Guys, [Coins, Drops and the Market](https://stumbleguys.helpshift.com/hc/en/4-stumble-guys/faq/265-what-s-new-stumble-coins-drops-the-market).
- PocketGamer.biz, [Stumble Guys revenue](https://www.pocketgamer.biz/news/79986/battle-royale-game-stumble-guys-is-making-almost-half-a-million-dollars-every-day).
- GameSpot, [Pokémon Unite held items backlash](https://www.gamespot.com/articles/pokemon-unite-players-cry-foul-over-expensive-power-boosting-held-items/1100-6494272/).
- Twinfinite, [Brawl Stars Gem packs](https://twinfinite.net/guides/brawl-stars-gem-packs-how-much/) (2018 prices, used only for a rough Gem-to-dollar rate).
