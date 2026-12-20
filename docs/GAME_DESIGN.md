# Arena Ricochet: Game Design Document

> Living document. When a design detail changes, update this file in the same PR and record the reason in [DECISIONS.md](DECISIONS.md). Items marked **(TBD)** are open and should be settled during the prototype.

## 1. Concept

Arena Ricochet is a mobile-first, online multiplayer, physics-based arena game. Players control individual characters inside a shared arena. Instead of conventional movement and shooting, players aim and launch their characters with a drag-and-release control (in the spirit of slingshot games). Dragging away from the character sets direction and strength; releasing launches the character across the arena.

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

**Open questions (TBD in prototype)**

- Cancel gesture: drag back to the centre (below a dead-zone) cancels the shot?
- Power curve: linear vs eased mapping from drag distance to launch impulse.
- Trajectory preview length: first segment only, or first bounce too? (A longer preview lowers the skill ceiling.)
- "Complete stop" threshold: speed below X for Y ms, or a hard stop when speed drops under a threshold.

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
- **Attacker vs victim (TBD):** should the faster character take less damage than the slower one? Option: weight each side's share by the other's speed along the normal, so the "rammer" wins the exchange.
- **Wall impacts (TBD):** do hard wall hits deal self-damage? Default: no for the prototype.
- All constants live in a single tuning resource so they can be adjusted without code changes.

Health is shown above each character and in a player status interface. A player is eliminated when health reaches zero.

## 5. Multiplayer

- 2 to 8 players per match.
- Online matchmaking.
- Private rooms with join codes.
- Real-time character synchronisation.
- Synchronised collision and damage calculations.
- Match countdown and results screen.
- Player elimination and spectator mode.
- **The server is authoritative** for gameplay physics, damage and match outcomes. Clients send launch inputs (direction + power), the server simulates and broadcasts state; clients interpolate and may predict their own character.

Networking is deliberately deferred until the prototype is approved (see [ROADMAP.md](ROADMAP.md)), but prototype code must keep the **simulation separate from input and presentation** so it can move onto a server later. See [DECISIONS.md](DECISIONS.md) D-004.

## 6. Initial game mode: Free-for-all elimination

- Every player starts with the same health in a shared arena.
- Play continues until one player remains.
- The winner gets a victory screen and match statistics (damage dealt, hits landed, eliminations, biggest hit, launches).
- **Draw rule (TBD):** if the last two players are eliminated by the same collision.
- **Stalemate rule (TBD):** e.g. a shrinking arena or sudden death after N minutes.

## 7. Arena design

- Fixed top-down camera; the whole arena fits on a phone screen in landscape (TBD: portrait vs landscape).
- Enclosed boundaries.
- Obstacles and collision surfaces, including angled walls designed for ricochets.
- Open areas for launching.
- Strategic positioning opportunities (cover, chokepoints, bank-shot lanes).
- Visually distinct environments.
- Built from a modular 2D tile set plus physics-based obstacles (e.g. pushable or bouncy objects).

## 8. Visual direction

- Clean, colourful, modern arcade aesthetic.
- Simple, recognisable, visually distinct characters (strong silhouettes and colours for up to 8 players).
- Modular 2D tile-based arenas with additional physics obstacles.

Visual feedback must clearly communicate:

| Event | Feedback ideas |
|---|---|
| Launch power | Trajectory line length/colour, stretch on the character, power meter |
| Momentum | Motion trail, squash and stretch, speed lines |
| Collision impacts | Hit-stop (a few frames), screen shake scaled by impact, spark particles |
| Damage received | Floating damage numbers, hit flash, health bar drain |
| Elimination | Burst effect, slow-mo moment, kill-feed entry |
| Ready to launch | Clear "ready" indicator when the character has stopped |

## 9. Technology

- Godot 4 (4.8 stable), GDScript, Godot 2D physics (Jolt is 3D only).
- Android export builds.
- GitHub for source control, issues, milestones and all documentation.
- Server-authoritative online multiplayer (technology choice TBD in Milestone 2: Godot high-level multiplayer with a headless Godot server is the default candidate).

## 10. Long-term vision

Possible additions after launch scope: multiple character types, skins and cosmetics, additional arenas, arena hazards, power-ups, team battles, ranked matchmaking, leaderboards, player statistics, seasonal competitions.
