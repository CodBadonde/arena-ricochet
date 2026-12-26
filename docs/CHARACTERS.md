# Characters: stats and signature abilities

> **Status: built.** First 18 characters: issue #38, D-026 (Conor approved the draft in issue #27 with the recommended answers). Second wave of 18, Fang to Shark, from Conor's art: issue #42, D-027. Numbers below are the shipped defaults after balance sims; they all live in `SimTuning` and `AbilityTuning` (D-005).

![Second-wave abilities: thorns, bee swarm, airstrike marker, Disco's groove ring, Knight's Bulwark](screenshots/abilities_second_wave.jpg)

![Abilities in a match: acid pool, spore cloud, gravity well, fire trail, riptide current, spike shell, frozen token and the ability button bottom-left](screenshots/abilities_match.jpg)

## The roster at a glance

P = Power, S = Speed, W = Weight, T = Toughness (1 to 5). Every character has 12 points in total.

| | Name | Role | P | S | W | T | Ability |
|:-:|---|---|:-:|:-:|:-:|:-:|---|
| <img src="../assets/characters/rammer.png" width="48" alt="Rammer"> | **Rammer** | Bruiser | 4 | 2 | 4 | 2 | Stampede (13 s) |
| <img src="../assets/characters/dash.png" width="48" alt="Dash"> | **Dash** | Speedster | 3 | 4 | 2 | 3 | Nitro (8 s) |
| <img src="../assets/characters/spike.png" width="48" alt="Spike"> | **Spike** | Counter | 3 | 2 | 3 | 4 | Spike Shell (14 s) |
| <img src="../assets/characters/volt.png" width="48" alt="Volt"> | **Volt** | Striker | 3 | 4 | 2 | 3 | Chain Lightning (15 s) |
| <img src="../assets/characters/blaze.png" width="48" alt="Blaze"> | **Blaze** | Zoner | 4 | 3 | 2 | 3 | Fire Trail (15 s) |
| <img src="../assets/characters/frost.png" width="48" alt="Frost"> | **Frost** | Control | 2 | 3 | 3 | 4 | Deep Freeze (16 s) |
| <img src="../assets/characters/toxic.png" width="48" alt="Toxic"> | **Toxic** | Attrition tank | 2 | 3 | 3 | 4 | Toxic Leak (14 s) |
| <img src="../assets/characters/robo.png" width="48" alt="Robo"> | **Robo** | All-rounder | 3 | 3 | 3 | 3 | Repair (22 s) |
| <img src="../assets/characters/gravity.png" width="48" alt="Gravity"> | **Gravity** | Control | 2 | 3 | 4 | 3 | Singularity (17 s) |
| <img src="../assets/characters/boom.png" width="48" alt="Boom"> | **Boom** | Burst | 4 | 3 | 2 | 3 | Detonate (18 s) |
| <img src="../assets/characters/shadow.png" width="48" alt="Shadow"> | **Shadow** | Assassin | 4 | 4 | 1 | 3 | Vanish (16 s) |
| <img src="../assets/characters/magnet.png" width="48" alt="Magnet"> | **Magnet** | Control | 3 | 3 | 4 | 2 | Polarity (15 s) |
| <img src="../assets/characters/champ.png" width="48" alt="Champ"> | **Champ** | Heavyweight | 3 | 2 | 5 | 2 | Body Slam (18 s) |
| <img src="../assets/characters/saw.png" width="48" alt="Saw"> | **Saw** | Striker | 4 | 2 | 3 | 3 | Buzzsaw (14 s) |
| <img src="../assets/characters/quake.png" width="48" alt="Quake"> | **Quake** | Fortress | 3 | 1 | 5 | 3 | Shockwave (15 s) |
| <img src="../assets/characters/spore.png" width="48" alt="Spore"> | **Spore** | Support tank | 1 | 3 | 3 | 5 | Spore Cloud (16 s) |
| <img src="../assets/characters/tide.png" width="48" alt="Tide"> | **Tide** | Mover | 3 | 4 | 3 | 2 | Riptide (10 s) |
| <img src="../assets/characters/void.png" width="48" alt="Void"> | **Void** | Trickster | 3 | 4 | 1 | 4 | Blink (6 s) |
| <img src="../assets/characters/fang.png" width="48" alt="Fang"> | **Fang** | Duelist | 4 | 3 | 2 | 3 | Bloodbite (15 s) |
| <img src="../assets/characters/steam.png" width="48" alt="Steam"> | **Steam** | Rocket | 3 | 4 | 2 | 3 | Overpressure (14 s) |
| <img src="../assets/characters/pharaoh.png" width="48" alt="Pharaoh"> | **Pharaoh** | Hexer | 2 | 3 | 3 | 4 | Curse (15 s) |
| <img src="../assets/characters/storm.png" width="48" alt="Storm"> | **Storm** | Drifter | 3 | 4 | 2 | 3 | Tailwind (10 s) |
| <img src="../assets/characters/thorn.png" width="48" alt="Thorn"> | **Thorn** | Trapper | 3 | 2 | 3 | 4 | Brambles (15 s) |
| <img src="../assets/characters/disco.png" width="48" alt="Disco"> | **Disco** | Disruptor | 2 | 4 | 2 | 4 | Groove (16 s) |
| <img src="../assets/characters/draco.png" width="48" alt="Draco"> | **Draco** | Juggernaut | 4 | 2 | 4 | 2 | Dragon Scales (18 s) |
| <img src="../assets/characters/jester.png" width="48" alt="Jester"> | **Jester** | Trickster | 3 | 3 | 2 | 4 | Switcheroo (10 s) |
| <img src="../assets/characters/candy.png" width="48" alt="Candy"> | **Candy** | Bouncer | 2 | 4 | 3 | 3 | Bubblegum (14 s) |
| <img src="../assets/characters/shogun.png" width="48" alt="Shogun"> | **Shogun** | Blade | 4 | 3 | 2 | 3 | Iaido (15 s) |
| <img src="../assets/characters/alien.png" width="48" alt="Alien"> | **Alien** | Abductor | 2 | 3 | 2 | 5 | Tractor Beam (17 s) |
| <img src="../assets/characters/knight.png" width="48" alt="Knight"> | **Knight** | Defender | 3 | 2 | 4 | 3 | Bulwark (17 s) |
| <img src="../assets/characters/hive.png" width="48" alt="Hive"> | **Hive** | Harasser | 1 | 5 | 2 | 4 | Swarm (16 s) |
| <img src="../assets/characters/chilli.png" width="48" alt="Chilli"> | **Chilli** | Tempo | 3 | 4 | 2 | 3 | Hot Feet (15 s) |
| <img src="../assets/characters/wizard.png" width="48" alt="Wizard"> | **Wizard** | Escape artist | 3 | 3 | 1 | 5 | Rewind (12 s) |
| <img src="../assets/characters/biker.png" width="48" alt="Biker"> | **Biker** | Hunter | 3 | 5 | 3 | 1 | Swerve (7 s) |
| <img src="../assets/characters/target.png" width="48" alt="Target"> | **Target** | Artillery | 2 | 2 | 4 | 4 | Airstrike (15 s) |
| <img src="../assets/characters/shark.png" width="48" alt="Shark"> | **Shark** | Finisher | 4 | 4 | 2 | 2 | Frenzy (17 s) |

## What the stats mean

Each stat is 1 to 5. 3 is today's value for everyone.

| Stat | Changes | 1 | 2 | 3 | 4 | 5 |
|---|---|:-:|:-:|:-:|:-:|:-:|
| **POWER** | Damage you deal | ×0.80 | ×0.90 | ×1.00 | ×1.10 | ×1.20 |
| **SPEED** | Full-power launch speed | 2210 | 2405 | 2600 | 2860 | 3120 |
| **WEIGHT** | Mass (shove and how much of a hit you absorb) | ×0.80 | ×0.90 | ×1.00 | ×1.10 | ×1.20 |
| **TOUGHNESS** | Max health | 85 | 92 | 100 | 107 | 115 |

Weight uses the existing damage rule: the lighter body takes the bigger share of a hit, and heavier characters shove others further.

## How abilities work

- Each character has **one signature ability** and one round **ability button** on screen. It fills up over its cooldown; dealing damage fills it faster (1 s per 10 damage).
- When full, the button glows and the character shows a matching glow, so opponents can see it is ready.
- Bots use abilities too.

| Trigger | How it works |
|---|---|
| **Armed launch** | Best tapped while aiming or stopped: your next launch carries the effect. Tapped while already moving, the current flight carries it (D-031), unless you are aiming: then it waits for the shot you are lining up (D-100). |
| **Mid-flight** | Best tapped while moving: triggers immediately. Tapped while stopped, or while aiming, it goes off the moment you launch (D-031, D-100). |
| **Instant** | Tap any time it is charged, moving or stopped. Triggers immediately. |
| **Context** | Does something different depending on whether you are stopped or moving. |

## Character details

### Rammer: Bruiser

<img src="../assets/characters/rammer.png" width="96" alt="Rammer">

Power ●●●●○ · Speed ●●○○○ · Weight ●●●●○ · Toughness ●●○○○

**Stampede** (Armed launch, 13 s cooldown): Your next launch plows through the first character it hits instead of bouncing off: you keep 90% of your speed, hit 30% harder and carry on to the next target. Every knockout heals 15 and readies Stampede again.

- **Play it:** Line two enemies up and hit both in one shot.
- **Beat it:** Stay off his line. The glowing horns show it is armed.

### Dash: Speedster

<img src="../assets/characters/dash.png" width="96" alt="Dash">

Power ●●●○○ · Speed ●●●●○ · Weight ●●○○○ · Toughness ●●●○○

**Nitro** (Mid-flight, 8 s cooldown): Tap while moving to boost back up to 80% of full launch speed in the direction you are already travelling. The rest of that flight hits 40% harder than a normal full-strength shot.

- **Play it:** Fake a short shot, then Nitro into the player who relaxed. Also an escape.
- **Beat it:** Light hits. Bait the Nitro, then punish him when he stops.

### Spike: Counter

<img src="../assets/characters/spike.png" width="96" alt="Spike">

Power ●●●○○ · Speed ●●○○○ · Weight ●●●○○ · Toughness ●●●●○

**Spike Shell** (Instant, 14 s cooldown): Spikes pop out for 3 s. Anyone who hits you takes 40% of the damage they deal straight back, and gets knocked back harder.

- **Play it:** Use it when you have stopped and someone is lining you up.
- **Beat it:** Wait 3 s. Spikes are clearly visible.

### Volt: Striker

<img src="../assets/characters/volt.png" width="96" alt="Volt">

Power ●●●○○ · Speed ●●●●○ · Weight ●●○○○ · Toughness ●●●○○

**Chain Lightning** (Armed launch, 15 s cooldown): The first hit of your next launch arcs to the nearest other enemy within range: 8 damage and they cannot launch for 1 s. With nobody else in range (a duel), the one you hit takes 40% of the bolt.

- **Play it:** Best in crowded 6 to 8 player fights.
- **Beat it:** Spread out. Low weight means he gets pushed around.

### Blaze: Zoner

<img src="../assets/characters/blaze.png" width="96" alt="Blaze">

Power ●●●●○ · Speed ●●●○○ · Weight ●●○○○ · Toughness ●●●○○

**Fire Trail** (Armed launch, 15 s cooldown): Your next launch leaves a flame trail for 4 s. Enemies who touch it burn for 2.2 damage per second for 2 s.

- **Play it:** Cut the arena in half, or circle an enemy who has stopped.
- **Beat it:** Wait it out before crossing. Trail is fixed once drawn.

### Frost: Control

<img src="../assets/characters/frost.png" width="96" alt="Frost">

Power ●●○○○ · Speed ●●●○○ · Weight ●●●○○ · Toughness ●●●●○

**Deep Freeze** (Armed launch, 16 s cooldown): The first enemy your next launch hits is frozen for 2 s: they cannot launch and slide with no friction, so they fly much further.

- **Play it:** Freeze them, then knock them into a wall, hazard or another enemy.
- **Beat it:** Don't stop near walls or hazards when he is armed.

### Toxic: Attrition tank

<img src="../assets/characters/toxic.png" width="96" alt="Toxic">

Power ●●○○○ · Speed ●●●○○ · Weight ●●●○○ · Toughness ●●●●○

**Toxic Leak** (Instant, 14 s cooldown): Drop a pool of acid where you are for 5 s, then leak toxic waste for 4 s: every launch leaves a trail of puddles (2.5 s each). Enemies in the pool take 2.6 damage per second, in a puddle 1.2 per second (puddles don't stack), and both slow them hard.

- **Play it:** Drop it, then launch through the crowd so your waste trail cuts them off.
- **Beat it:** Hit him from a distance with enough speed to pass through.

### Robo: All-rounder

<img src="../assets/characters/robo.png" width="96" alt="Robo">

Power ●●●○○ · Speed ●●●○○ · Weight ●●●○○ · Toughness ●●●○○

**Repair** (Instant, 22 s cooldown): Restore 10 health over 3 s. Taking a hit stops the repair.

- **Play it:** Beginner pick. Repair in a quiet corner, then rejoin.
- **Beat it:** Hit him while he repairs.

### Gravity: Control

<img src="../assets/characters/gravity.png" width="96" alt="Gravity">

Power ●●○○○ · Speed ●●●○○ · Weight ●●●●○ · Toughness ●●●○○

**Singularity** (Armed launch, 17 s cooldown): When your next launch comes to rest, a gravity well opens there for 3 s and pulls nearby characters in, even ones that have stopped. Inside it they take 5 damage per second.

- **Play it:** Land in the middle of a group, drag them together, then pick one off.
- **Beat it:** Stay outside the swirl, or launch out of it straight away.

### Boom: Burst

<img src="../assets/characters/boom.png" width="96" alt="Boom">

Power ●●●●○ · Speed ●●●○○ · Weight ●●○○○ · Toughness ●●●○○

**Detonate** (Instant, 18 s cooldown): Explode: 8 damage and a big knockback to everyone in a wide circle. Costs you 6 health, but every rival caught after the first gives you 10 back.

- **Play it:** Fly into a crowd and blow up mid-flight.
- **Beat it:** Keep your distance, and keep apart from the others.

### Shadow: Assassin

<img src="../assets/characters/shadow.png" width="96" alt="Shadow">

Power ●●●●○ · Speed ●●●●○ · Weight ●○○○○ · Toughness ●●●○○

**Vanish** (Armed launch, 16 s cooldown): Your next launch is invisible to opponents (a faint shimmer up close) until your first hit or 3 s. That first hit deals +25%.

- **Play it:** Strike players who think they are safe.
- **Beat it:** Lightest character: any solid hit sends him flying.

### Magnet: Control

<img src="../assets/characters/magnet.png" width="96" alt="Magnet">

Power ●●●○○ · Speed ●●●○○ · Weight ●●●●○ · Toughness ●●○○○

**Polarity** (Context, 15 s cooldown): Tap while stopped: repel pulse that pushes everyone nearby away for 5 damage. Tap while moving: attract, pulling the nearest enemy toward your path for 1 s.

- **Play it:** Defend when still, hunt when moving. One ability, two uses.
- **Beat it:** Low toughness. Hit him after he spends it.

### Champ: Heavyweight

<img src="../assets/characters/champ.png" width="96" alt="Champ">

Power ●●●○○ · Speed ●●○○○ · Weight ●●●●● · Toughness ●●○○○

**Body Slam** (Armed launch, 18 s cooldown): The first enemy your next launch hits is thrown 1.5 times as far. If they hit a wall within 1 s they take 6 bonus damage.

- **Play it:** Pin enemies near walls and slam them into it.
- **Beat it:** Low health. Chip him down.

### Saw: Striker

<img src="../assets/characters/saw.png" width="96" alt="Saw">

Power ●●●●○ · Speed ●●○○○ · Weight ●●●○○ · Toughness ●●●○○

**Buzzsaw** (Instant, 14 s cooldown): For 3 s, glancing hits count as full head-on hits, and staying in contact grinds 18 damage per second, and Saw takes 30% less damage.

- **Play it:** Skim past enemies instead of needing a perfect head-on line.
- **Beat it:** Avoid him for 3 s; he is slow.

### Quake: Fortress

<img src="../assets/characters/quake.png" width="96" alt="Quake">

Power ●●●○○ · Speed ●○○○○ · Weight ●●●●● · Toughness ●●●○○

**Shockwave** (Instant, 15 s cooldown): Slam the ground: everyone nearby takes 3 damage, is pushed away and cannot launch for 0.8 s.

- **Play it:** Slowest launch, but hard to bully. Answer to being ganged up on.
- **Beat it:** Out-range him. His shots are short.

### Spore: Support tank

<img src="../assets/characters/spore.png" width="96" alt="Spore">

Power ●○○○○ · Speed ●●●○○ · Weight ●●●○○ · Toughness ●●●●●

**Spore Cloud** (Instant, 16 s cooldown): Release a cloud for 5 s. Enemies inside lose their aim line and launch at 75% power. You heal 1.6 per second inside it.

- **Play it:** Outlast. Make enemies fight blind near you.
- **Beat it:** Lowest power: he needs many hits. Fight him outside the cloud.

### Tide: Mover

<img src="../assets/characters/tide.png" width="96" alt="Tide">

Power ●●●○○ · Speed ●●●●○ · Weight ●●●○○ · Toughness ●●○○○

**Riptide** (Armed launch, 10 s cooldown): Your next launch leaves a water current along its path for 4 s. Anything in it is pushed along your direction of travel and takes 9 damage per second.

- **Play it:** Wash enemies into hazards or into each other.
- **Beat it:** Don't stop on his lane.

### Void: Trickster

<img src="../assets/characters/void.png" width="96" alt="Void">

Power ●●●○○ · Speed ●●●●○ · Weight ●○○○○ · Toughness ●●●●○

**Blink** (Mid-flight, 6 s cooldown): Tap while moving to teleport 250 px ahead along your path, keeping your speed; the rest of that flight hits 50% harder. Cannot pass through walls.

- **Play it:** Dodge an incoming hit, or blink past a blocker into your real target.
- **Beat it:** Very light. Track where the blink will land.

### Fang: Duelist

<img src="../assets/characters/fang.png" width="96" alt="Fang">

Power ●●●●○ · Speed ●●●○○ · Weight ●●○○○ · Toughness ●●●○○

**Bloodbite** (Armed launch, 15 s cooldown): The first hit of your next launch heals you for 50% of the damage it deals.

- **Play it:** Trade hits you would normally lose.
- **Beat it:** Make him miss: he only heals on a hit.

### Steam: Rocket

<img src="../assets/characters/steam.png" width="96" alt="Steam">

Power ●●●○○ · Speed ●●●●○ · Weight ●●○○○ · Toughness ●●●○○

**Overpressure** (Armed launch, 14 s cooldown): Your next launch leaves 30% faster than a normal full-power shot, and you take 15% less damage until you stop.

- **Play it:** Cross the whole arena for a surprise hit.
- **Beat it:** Fragile: catch him when he stops.

### Pharaoh: Hexer

<img src="../assets/characters/pharaoh.png" width="96" alt="Pharaoh">

Power ●●○○○ · Speed ●●●○○ · Weight ●●●○○ · Toughness ●●●●○

**Curse** (Armed launch, 15 s cooldown): The first enemy your next launch hits is cursed for 5 s: their hits deal 30% less damage.

- **Play it:** Curse the biggest threat, then fight it.
- **Beat it:** Wait out the curse before trading hits.

### Storm: Drifter

<img src="../assets/characters/storm.png" width="96" alt="Storm">

Power ●●●○○ · Speed ●●●●○ · Weight ●●○○○ · Toughness ●●●○○

**Tailwind** (Instant, 10 s cooldown): For 5 s you have almost no friction, so every launch and bounce carries much further and hits 25% harder.

- **Play it:** Chain long bank shots around the arena.
- **Beat it:** He can't stop either: wait for him to drift into you.

### Thorn: Trapper

<img src="../assets/characters/thorn.png" width="96" alt="Thorn">

Power ●●●○○ · Speed ●●○○○ · Weight ●●●○○ · Toughness ●●●●○

**Brambles** (Instant, 15 s cooldown): Drop a thorn patch for 6 s. Enemies who roll into it are stopped hard and take 1.5 damage per second.

- **Play it:** Drop it where enemies will land, or around yourself.
- **Beat it:** Don't launch through the patch.

### Disco: Disruptor

<img src="../assets/characters/disco.png" width="96" alt="Disco">

Power ●●○○○ · Speed ●●●●○ · Weight ●●○○○ · Toughness ●●●●○

**Groove** (Instant, 16 s cooldown): For 4 s, enemies within 300 px of you launch up to 25 degrees off where they aimed and lose 2.5 health per second.

- **Play it:** Dance into a crowd so their shots miss.
- **Beat it:** Move away before launching.

### Draco: Juggernaut

<img src="../assets/characters/draco.png" width="96" alt="Draco">

Power ●●●●○ · Speed ●●○○○ · Weight ●●●●○ · Toughness ●●○○○

**Dragon Scales** (Instant, 18 s cooldown): For 3 s you take 40% less damage from everything.

- **Play it:** Pop it, then dive into a crowd.
- **Beat it:** Back off for 4 s and hit him after.

### Jester: Trickster

<img src="../assets/characters/jester.png" width="96" alt="Jester">

Power ●●●○○ · Speed ●●●○○ · Weight ●●○○○ · Toughness ●●●●○

**Switcheroo** (Instant, 10 s cooldown): Swap places with the nearest enemy, keeping each other's speed. They cannot launch for 1.1 s; you are fully settled.

- **Play it:** Swap an attacker into the path of a hit, or out of a trap.
- **Beat it:** Stay far from him when you are in danger.

### Candy: Bouncer

<img src="../assets/characters/candy.png" width="96" alt="Candy">

Power ●●○○○ · Speed ●●●●○ · Weight ●●●○○ · Toughness ●●●○○

**Bubblegum** (Instant, 14 s cooldown): For 4 s you bounce harder off walls and characters and take 30% less damage.

- **Play it:** Ricochet around a crowded arena safely.
- **Beat it:** Wait it out: low power means small hits.

### Shogun: Blade

<img src="../assets/characters/shogun.png" width="96" alt="Shogun">

Power ●●●●○ · Speed ●●●○○ · Weight ●●○○○ · Toughness ●●●○○

**Iaido** (Armed launch, 15 s cooldown): The first hit of your next launch deals 40% more damage.

- **Play it:** Line up one perfect head-on strike.
- **Beat it:** Fragile and light: hit him first.

### Alien: Abductor

<img src="../assets/characters/alien.png" width="96" alt="Alien">

Power ●●○○○ · Speed ●●●○○ · Weight ●●○○○ · Toughness ●●●●●

**Tractor Beam** (Instant, 17 s cooldown): The nearest enemy takes 3 damage and is held for 1.5 s. Hold someone still, then line up your own shot.

- **Play it:** Hold someone in place for a teammate of chaos or your own shot.
- **Beat it:** Keep your distance; range is limited.

### Knight: Defender

<img src="../assets/characters/knight.png" width="96" alt="Knight">

Power ●●●○○ · Speed ●●○○○ · Weight ●●●●○ · Toughness ●●●○○

**Bulwark** (Instant, 17 s cooldown): For 2.2 s you are three times heavier: hits barely move you and you take a smaller share of the damage.

- **Play it:** Stand your ground when someone launches at you.
- **Beat it:** Don't ram him while it is up.

### Hive: Harasser

<img src="../assets/characters/hive.png" width="96" alt="Hive">

Power ●○○○○ · Speed ●●●●● · Weight ●●○○○ · Toughness ●●●●○

**Swarm** (Instant, 16 s cooldown): A swarm chases the nearest enemy for 4 s and stings them for 2.2 damage per second while it is on them.

- **Play it:** Chip at a runner while you reposition.
- **Beat it:** Outrun it: the swarm is slower than a launch.

### Chilli: Tempo

<img src="../assets/characters/chilli.png" width="96" alt="Chilli">

Power ●●●○○ · Speed ●●●●○ · Weight ●●○○○ · Toughness ●●●○○

**Hot Feet** (Instant, 15 s cooldown): For 3.5 s you launch 10% faster, come to a stop much sooner and settle twice as fast, so you can launch again quickly.

- **Play it:** Fire off several quick shots in a row.
- **Beat it:** Wait for it to end; average stats otherwise.

### Wizard: Escape artist

<img src="../assets/characters/wizard.png" width="96" alt="Wizard">

Power ●●●○○ · Speed ●●●○○ · Weight ●○○○○ · Toughness ●●●●●

**Rewind** (Instant, 12 s cooldown): Jump back to where you were 3 s ago, stopped, fully settled and 5 health better off.

- **Play it:** Launch in deep, then rewind to safety.
- **Beat it:** Lightest character: punish him before he rewinds.

### Biker: Hunter

<img src="../assets/characters/biker.png" width="96" alt="Biker">

Power ●●●○○ · Speed ●●●●● · Weight ●●●○○ · Toughness ●○○○○

**Swerve** (Mid-flight, 7 s cooldown): Tap while moving to turn straight toward the nearest enemy, keeping your speed and hitting 40% harder. Every knockout heals 25 and readies Swerve again.

- **Play it:** Launch fast anywhere, then swerve into a target.
- **Beat it:** Lowest health: one good hit hurts.

### Target: Artillery

<img src="../assets/characters/target.png" width="96" alt="Target">

Power ●●○○○ · Speed ●●○○○ · Weight ●●●●○ · Toughness ●●●●○

**Airstrike** (Instant, 15 s cooldown): Mark where the nearest enemy is. 1.5 s later the spot explodes for 10 damage and a knockback.

- **Play it:** Strike enemies who have stopped or are aiming.
- **Beat it:** Move off the red marker.

### Shark: Finisher

<img src="../assets/characters/shark.png" width="96" alt="Shark">

Power ●●●●○ · Speed ●●●●○ · Weight ●●○○○ · Toughness ●●○○○

**Frenzy** (Instant, 17 s cooldown): For 5 s you launch 10% faster and deal 30% more damage to anyone under 60% health.

- **Play it:** Finish off weakened enemies.
- **Beat it:** Stay healthy around him.

## Balance notes

- Every character has exactly 12 stat points (four stats from 1 to 5). Robo is the 3/3/3/3 baseline.
- Nobody is best at everything: high POWER or SPEED is paid for with low WEIGHT or TOUGHNESS.
- Strong abilities have longer cooldowns (Robo 22 s, Boom and Champ 18 s); small ones are shorter (Dash and Void 8 s).
- Every ability is visible to opponents (glow, spikes, cloud, trail) and has a clear counter. No hidden one-shot kills: the biggest single bursts are Target at 10 damage and Boom at 8.
- No ability lets you launch again before you stop. The core rule stays: being stopped is the vulnerable moment, and several abilities (Spike, Toxic, Quake, Magnet repel) are about defending it.
- All effects are plain simulation (forces, damage, timers), so the server can run them later for online play (D-004). Shadow's Vanish is the one that needs care online: the server hides him from other clients.
- First wave (18): 4 control (Frost, Gravity, Magnet, Tide), 4 hitters (Rammer, Volt, Saw, Shadow), 3 tanks (Toxic, Quake, Spore), 3 zone/burst (Blaze, Boom, Champ), 4 mobility/utility (Dash, Void, Spike, Robo).
- Second wave (18, D-027): 5 hitters (Fang, Steam, Shogun, Biker, Shark), 5 control (Pharaoh, Thorn, Disco, Alien, Target), 4 defenders (Draco, Knight, Candy, Hive), 4 tricksters and tempo (Storm, Jester, Chilli, Wizard). None of the new abilities copies an old one.
- Numbers are starting points. They will go in the tuning resource (D-005) so they can be tweaked from the settings screen and after playtests.

### Balance sims

After D-047 (no sweeping, new start zones and power-ups) all 36 were run again: Normal bots, with power-ups. Duels: 140 each, from D-047, except the eight changed in D-059 and D-060 (210 to 280 each). Dash was run again for D-072. The 4-player column was run again for D-060: all seven arenas with breakables, about 270 matches each. Fair is 50% and 25%; give or take 8 points on duels, 6 on 4-player.

`balance_sim.gd -- 30 characters:1` gives a quicker version. Bots don't play like people (they under-use speed and mobility), so treat this as a check that nobody runs away with it.

| Character | Duel win | 4-player win |
|---|:-:|:-:|
| Alien | 61% | 32% |
| Biker | 59% | 24% |
| Blaze | 59% | 20% |
| Boom | 54% | 24% |
| Candy | 51% | 32% |
| Champ | 60% | 22% |
| Chilli | 68% | 21% |
| Dash | 50% | 24% |
| Disco | 59% | 31% |
| Draco | 52% | 26% |
| Fang | 54% | 22% |
| Frost | 32% | 15% |
| Gravity | 32% | 34% |
| Hive | 51% | 24% |
| Jester | 37% | 24% |
| Knight | 63% | 27% |
| Magnet | 48% | 21% |
| Pharaoh | 39% | 26% |
| Quake | 59% | 25% |
| Rammer | 57% | 20% |
| Robo | 62% | 23% |
| Saw | 61% | 24% |
| Shadow | 36% | 18% |
| Shark | 61% | 21% |
| Shogun | 55% | 18% |
| Spike | 52% | 27% |
| Spore | 29% | 30% |
| Steam | 61% | 22% |
| Storm | 33% | 27% |
| Target | 52% | 36% |
| Thorn | 49% | 34% |
| Tide | 56% | 20% |
| Toxic | 53% | 29% |
| Void | 41% | 23% |
| Volt | 54% | 24% |
| Wizard | 49% | 32% |

Watch in playtests: Chilli, Knight, Robo, Saw and Steam in duels; Target, Gravity and Thorn in crowds. Frost and Shadow rarely win in crowds; Spore, Gravity, Frost and Storm lose most duels.


## Decisions (Conor approved the recommendations)

1. Ability button: one round button bottom-left, opposite the pause button. It works with a second finger while you hold the joystick.
2. Charging: each ability recharges on its own timer (8 to 22 s) and dealing damage speeds it up (1 s per 10 damage). Abilities start half charged.
3. Stats show on the character select card as 1 to 5 bars, with the ability name and what it does underneath.
4. Everything was built at once (stats and all 18 abilities), with switches in Physics Settings to turn character stats or abilities off for testing.
5. No swaps: the roster is as drafted, with numbers tuned by the balance sims below.
