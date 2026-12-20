# Characters: stats and signature abilities

> **Status: draft proposal for Conor to review (issue #27).** Nothing here is built yet. All 18 characters currently share the same stats in the game.

## The roster at a glance

P = Power, S = Speed, W = Weight, T = Toughness (1 to 5). Every character has 12 points in total.

| | Name | Role | P | S | W | T | Ability |
|:-:|---|---|:-:|:-:|:-:|:-:|---|
| <img src="../assets/characters/rammer.png" width="48" alt="Rammer"> | **Rammer** | Bruiser | 4 | 2 | 4 | 2 | Stampede (16 s) |
| <img src="../assets/characters/dash.png" width="48" alt="Dash"> | **Dash** | Speedster | 2 | 5 | 2 | 3 | Nitro (12 s) |
| <img src="../assets/characters/spike.png" width="48" alt="Spike"> | **Spike** | Counter | 3 | 2 | 3 | 4 | Spike Shell (14 s) |
| <img src="../assets/characters/volt.png" width="48" alt="Volt"> | **Volt** | Striker | 3 | 4 | 2 | 3 | Chain Lightning (15 s) |
| <img src="../assets/characters/blaze.png" width="48" alt="Blaze"> | **Blaze** | Zoner | 4 | 3 | 2 | 3 | Fire Trail (15 s) |
| <img src="../assets/characters/frost.png" width="48" alt="Frost"> | **Frost** | Control | 2 | 3 | 3 | 4 | Deep Freeze (16 s) |
| <img src="../assets/characters/toxic.png" width="48" alt="Toxic"> | **Toxic** | Attrition tank | 2 | 2 | 3 | 5 | Acid Pool (14 s) |
| <img src="../assets/characters/robo.png" width="48" alt="Robo"> | **Robo** | All-rounder | 3 | 3 | 3 | 3 | Repair (18 s) |
| <img src="../assets/characters/gravity.png" width="48" alt="Gravity"> | **Gravity** | Control | 2 | 3 | 4 | 3 | Singularity (17 s) |
| <img src="../assets/characters/boom.png" width="48" alt="Boom"> | **Boom** | Burst | 5 | 3 | 2 | 2 | Detonate (18 s) |
| <img src="../assets/characters/shadow.png" width="48" alt="Shadow"> | **Shadow** | Assassin | 4 | 4 | 1 | 3 | Vanish (16 s) |
| <img src="../assets/characters/magnet.png" width="48" alt="Magnet"> | **Magnet** | Control | 3 | 3 | 4 | 2 | Polarity (15 s) |
| <img src="../assets/characters/champ.png" width="48" alt="Champ"> | **Champ** | Heavyweight | 4 | 2 | 5 | 1 | Body Slam (16 s) |
| <img src="../assets/characters/saw.png" width="48" alt="Saw"> | **Saw** | Striker | 4 | 3 | 3 | 2 | Buzzsaw (14 s) |
| <img src="../assets/characters/quake.png" width="48" alt="Quake"> | **Quake** | Fortress | 3 | 1 | 5 | 3 | Shockwave (15 s) |
| <img src="../assets/characters/spore.png" width="48" alt="Spore"> | **Spore** | Support tank | 1 | 3 | 3 | 5 | Spore Cloud (16 s) |
| <img src="../assets/characters/tide.png" width="48" alt="Tide"> | **Tide** | Mover | 2 | 4 | 3 | 3 | Riptide (15 s) |
| <img src="../assets/characters/void.png" width="48" alt="Void"> | **Void** | Trickster | 3 | 4 | 1 | 4 | Blink (13 s) |

## What the stats mean

Each stat is 1 to 5. 3 is today's value for everyone.

| Stat | Changes | 1 | 2 | 3 | 4 | 5 |
|---|---|:-:|:-:|:-:|:-:|:-:|
| **POWER** | Damage you deal | ×0.80 | ×0.90 | ×1.00 | ×1.10 | ×1.20 |
| **SPEED** | Full-power launch speed | 2210 | 2405 | 2600 | 2795 | 2990 |
| **WEIGHT** | Mass (shove and how much of a hit you absorb) | ×0.75 | ×0.875 | ×1.00 | ×1.125 | ×1.25 |
| **TOUGHNESS** | Max health | 80 | 90 | 100 | 110 | 120 |

Weight uses the existing damage rule: the lighter body takes the bigger share of a hit, and heavier characters shove others further.

## How abilities work

- Each character has **one signature ability** and one round **ability button** on screen. It fills up over its cooldown; dealing damage fills it faster (1 s per 10 damage).
- When full, the button glows and the character shows a matching glow, so opponents can see it is ready.
- Bots use abilities too.

| Trigger | How it works |
|---|---|
| **Armed launch** | Tap the ability button while aiming or stopped. Your next launch carries the effect. |
| **Mid-flight** | Tap while your character is moving. Triggers immediately. |
| **Instant** | Tap any time it is charged, moving or stopped. Triggers immediately. |
| **Context** | Does something different depending on whether you are stopped or moving. |

## Character details

### Rammer: Bruiser

<img src="../assets/characters/rammer.png" width="96" alt="Rammer">

Power ●●●●○ · Speed ●●○○○ · Weight ●●●●○ · Toughness ●●○○○

**Stampede** (Armed launch, 16 s cooldown): Your next launch plows through the first character it hits instead of bouncing off: you keep 70% of your speed and carry on to the next target.

- **Play it:** Line two enemies up and hit both in one shot.
- **Beat it:** Stay off his line. The glowing horns show it is armed.

### Dash: Speedster

<img src="../assets/characters/dash.png" width="96" alt="Dash">

Power ●●○○○ · Speed ●●●●● · Weight ●●○○○ · Toughness ●●●○○

**Nitro** (Mid-flight, 12 s cooldown): Tap while moving to boost back up to 60% of full launch speed in the direction you are already travelling.

- **Play it:** Fake a short shot, then Nitro into the player who relaxed. Also an escape.
- **Beat it:** Light hits. Bait the Nitro, then punish him when he stops.

### Spike: Counter

<img src="../assets/characters/spike.png" width="96" alt="Spike">

Power ●●●○○ · Speed ●●○○○ · Weight ●●●○○ · Toughness ●●●●○

**Spike Shell** (Instant, 14 s cooldown): Spikes pop out for 3 s. Anyone who hits you takes 50% of the damage they deal straight back, and gets knocked back harder.

- **Play it:** Use it when you have stopped and someone is lining you up.
- **Beat it:** Wait 3 s. Spikes are clearly visible.

### Volt: Striker

<img src="../assets/characters/volt.png" width="96" alt="Volt">

Power ●●●○○ · Speed ●●●●○ · Weight ●●○○○ · Toughness ●●●○○

**Chain Lightning** (Armed launch, 15 s cooldown): The first hit of your next launch arcs to the nearest other enemy within range: 8 damage and they cannot launch for 1 s.

- **Play it:** Best in crowded 6 to 8 player fights.
- **Beat it:** Spread out. Low weight means he gets pushed around.

### Blaze: Zoner

<img src="../assets/characters/blaze.png" width="96" alt="Blaze">

Power ●●●●○ · Speed ●●●○○ · Weight ●●○○○ · Toughness ●●●○○

**Fire Trail** (Armed launch, 15 s cooldown): Your next launch leaves a flame trail for 4 s. Enemies who touch it burn for 4 damage per second for 2 s.

- **Play it:** Cut the arena in half, or circle an enemy who has stopped.
- **Beat it:** Wait it out before crossing. Trail is fixed once drawn.

### Frost: Control

<img src="../assets/characters/frost.png" width="96" alt="Frost">

Power ●●○○○ · Speed ●●●○○ · Weight ●●●○○ · Toughness ●●●●○

**Deep Freeze** (Armed launch, 16 s cooldown): The first enemy your next launch hits is frozen for 1.5 s: they cannot launch and slide with no friction, so they fly much further.

- **Play it:** Freeze them, then knock them into a wall, hazard or another enemy.
- **Beat it:** Don't stop near walls or hazards when he is armed.

### Toxic: Attrition tank

<img src="../assets/characters/toxic.png" width="96" alt="Toxic">

Power ●●○○○ · Speed ●●○○○ · Weight ●●●○○ · Toughness ●●●●●

**Acid Pool** (Instant, 14 s cooldown): Drop a pool of acid where you are for 6 s. Enemies inside take 5 damage per second and are slowed hard.

- **Play it:** Drop it when you stop, so anyone who rams you lands in it.
- **Beat it:** Hit him from a distance with enough speed to pass through.

### Robo: All-rounder

<img src="../assets/characters/robo.png" width="96" alt="Robo">

Power ●●●○○ · Speed ●●●○○ · Weight ●●●○○ · Toughness ●●●○○

**Repair** (Instant, 18 s cooldown): Restore 18 health over 3 s. Taking a hit stops the repair.

- **Play it:** Beginner pick. Repair in a quiet corner, then rejoin.
- **Beat it:** Hit him while he repairs.

### Gravity: Control

<img src="../assets/characters/gravity.png" width="96" alt="Gravity">

Power ●●○○○ · Speed ●●●○○ · Weight ●●●●○ · Toughness ●●●○○

**Singularity** (Armed launch, 17 s cooldown): When your next launch comes to rest, a gravity well opens there for 3 s and pulls nearby characters in, even ones that have stopped.

- **Play it:** Land in the middle of a group, drag them together, then pick one off.
- **Beat it:** Stay outside the swirl, or launch out of it straight away.

### Boom: Burst

<img src="../assets/characters/boom.png" width="96" alt="Boom">

Power ●●●●● · Speed ●●●○○ · Weight ●●○○○ · Toughness ●●○○○

**Detonate** (Instant, 18 s cooldown): Explode: 20 damage and a big knockback to everyone close by. Costs you 8 health.

- **Play it:** Fly into a crowd and blow up mid-flight.
- **Beat it:** Keep your distance. Fragile, so trade hits with him.

### Shadow: Assassin

<img src="../assets/characters/shadow.png" width="96" alt="Shadow">

Power ●●●●○ · Speed ●●●●○ · Weight ●○○○○ · Toughness ●●●○○

**Vanish** (Armed launch, 16 s cooldown): Your next launch is invisible to opponents (a faint shimmer up close) until your first hit or 3 s. That first hit deals +25%.

- **Play it:** Strike players who think they are safe.
- **Beat it:** Lightest character: any solid hit sends him flying.

### Magnet: Control

<img src="../assets/characters/magnet.png" width="96" alt="Magnet">

Power ●●●○○ · Speed ●●●○○ · Weight ●●●●○ · Toughness ●●○○○

**Polarity** (Context, 15 s cooldown): Tap while stopped: repel pulse that pushes everyone nearby away. Tap while moving: attract, pulling the nearest enemy toward your path for 1 s.

- **Play it:** Defend when still, hunt when moving. One ability, two uses.
- **Beat it:** Low toughness. Hit him after he spends it.

### Champ: Heavyweight

<img src="../assets/characters/champ.png" width="96" alt="Champ">

Power ●●●●○ · Speed ●●○○○ · Weight ●●●●● · Toughness ●○○○○

**Body Slam** (Armed launch, 16 s cooldown): The first enemy your next launch hits is thrown with double knockback. If they hit a wall within 1 s they take 15 bonus damage.

- **Play it:** Pin enemies near walls and slam them into it.
- **Beat it:** Lowest health in the game. Chip him down.

### Saw: Striker

<img src="../assets/characters/saw.png" width="96" alt="Saw">

Power ●●●●○ · Speed ●●●○○ · Weight ●●●○○ · Toughness ●●○○○

**Buzzsaw** (Instant, 14 s cooldown): For 3 s, glancing hits count as full head-on hits, and staying in contact grinds 10 damage per second.

- **Play it:** Skim past enemies instead of needing a perfect head-on line.
- **Beat it:** Avoid him for 3 s; low toughness.

### Quake: Fortress

<img src="../assets/characters/quake.png" width="96" alt="Quake">

Power ●●●○○ · Speed ●○○○○ · Weight ●●●●● · Toughness ●●●○○

**Shockwave** (Instant, 15 s cooldown): Slam the ground: everyone nearby is pushed away and cannot launch for 0.8 s.

- **Play it:** Slowest launch, but hard to bully. Answer to being ganged up on.
- **Beat it:** Out-range him. His shots are short.

### Spore: Support tank

<img src="../assets/characters/spore.png" width="96" alt="Spore">

Power ●○○○○ · Speed ●●●○○ · Weight ●●●○○ · Toughness ●●●●●

**Spore Cloud** (Instant, 16 s cooldown): Release a cloud for 5 s. Enemies inside lose their aim line and launch at 75% power. You heal 3 per second inside it.

- **Play it:** Outlast. Make enemies fight blind near you.
- **Beat it:** Lowest power: he needs many hits. Fight him outside the cloud.

### Tide: Mover

<img src="../assets/characters/tide.png" width="96" alt="Tide">

Power ●●○○○ · Speed ●●●●○ · Weight ●●●○○ · Toughness ●●●○○

**Riptide** (Armed launch, 15 s cooldown): Your next launch leaves a water current along its path for 4 s. Anything in it is pushed along your direction of travel.

- **Play it:** Wash enemies into hazards or into each other.
- **Beat it:** Don't stop on his lane.

### Void: Trickster

<img src="../assets/characters/void.png" width="96" alt="Void">

Power ●●●○○ · Speed ●●●●○ · Weight ●○○○○ · Toughness ●●●●○

**Blink** (Mid-flight, 13 s cooldown): Tap while moving to teleport 250 px ahead along your path, keeping your speed. Cannot pass through walls.

- **Play it:** Dodge an incoming hit, or blink past a blocker into your real target.
- **Beat it:** Very light. Track where the blink will land.

## Balance notes

- Every character has exactly 12 stat points (four stats from 1 to 5). Robo is the 3/3/3/3 baseline.
- Nobody is best at everything: high POWER or SPEED is paid for with low WEIGHT or TOUGHNESS.
- Strong abilities have longer cooldowns (Robo, Boom 18 s); small ones are shorter (Dash 12 s, Void 13 s).
- Every ability is visible to opponents (glow, spikes, cloud, trail) and has a clear counter. No hidden one-shot kills: the biggest single burst is Boom at 20 damage.
- No ability lets you launch again before you stop. The core rule stays: being stopped is the vulnerable moment, and several abilities (Spike, Toxic, Quake, Magnet repel) are about defending it.
- All effects are plain simulation (forces, damage, timers), so the server can run them later for online play (D-004). Shadow's Vanish is the one that needs care online: the server hides him from other clients.
- Roles: 4 control (Frost, Gravity, Magnet, Tide), 4 hitters (Rammer, Volt, Saw, Shadow), 3 tanks (Toxic, Quake, Spore), 3 zone/burst (Blaze, Boom, Champ), 4 mobility/utility (Dash, Void, Spike, Robo).
- Numbers are starting points. They will go in the tuning resource (D-005) so they can be tweaked from the settings screen and after playtests.

## Questions for Conor

1. Ability button: one round button in the bottom corner opposite the pause button. Is that OK with the floating joystick, or would you rather trigger abilities with a double-tap on your own character?
2. Charging: each ability recharges on its own timer (12 to 18 s) and dealing damage speeds it up (1 s per 10 damage). Or would you prefer abilities to charge only from hitting people (more aggressive game)?
3. Should the stats (1 to 5 dots) be visible on the character select stat card exactly as listed here?
4. Build order: stats first (quick, and you can feel the difference), then abilities in batches of about 6? Or all at once?
5. Any character whose ability you want swapped for something else? Names and abilities are the easiest thing to change now.
