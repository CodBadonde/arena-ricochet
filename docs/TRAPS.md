# Arena traps plan

**Status: built, in a simpler form than planned.** Issue #19. Power-ups are in (D-045, D-047) and each arena has two breakables (D-050). The rules and tables further down are the original plan; where they differ, this section wins.

| Arena | Power-ups (2) | Breakables (2) |
|---|---|---|
| Stone Ruins | Healing springs | Crates |
| Ice Temple | Bouncy crystals | Frozen crates |
| Lava Forge | Speed gears | Ember crates: also push others away |
| Desert Temple | Power blocks | Urns: break on the first solid hit |
| Sunken Ruins | Linked vortexes | Chests |
| Twin Shrines | Speed gears | Urns |

A solid hit cracks a breakable, the next breaks it, a near full-power hit goes straight through. The breaker keeps 70% speed and gains 25% ability charge (and a paint splash in Capture). Broken ones stay broken. Not built: solid blocks that crumble, shattering crystals, burning lava pads, sliding crates, fuses and sand patches.

![Aiming at, and breaking, the crates](screenshots/traps/breakables.jpg)

Twin Shrines (D-046) reuses the gear springs. Built: healing springs (the vine pads), gear springs, power blocks (the scarab tablets), vortex pads, and ice crystals that bounce but don't shatter. **Since D-047 each arena has exactly one mirrored pair, all of them good for you, and players see them as "power-ups".** Conor's copy with one mock-up per arena: [Arena traps plan](https://claude.ai/artifact/C7AkFHxht759mbBEJWmiC8). If Conor changes something there, update this file.

![Mock-ups of all five arenas](screenshots/traps/mockups.jpg)

Traps are made from Conor's 18 painted floor objects in `assets/props/`. All numbers are starting points; they go in the tuning resource (D-005).

## Rules for every trap

- **Power decides.** Below 700 px/s head-on a token just bounces. From 700 px/s ("solid hit") it does one hit of damage to a breakable; from 1800 px/s it counts as two. If the hit breaks it, the token carries on through with 70% of its speed. (A full-power launch, 2600 px/s, is still above 1800 px/s after about 800 px on a normal floor.)
- **Breaking pays.** Smashing a crate or urn gives 15% ability charge; in Capture it also splashes the smasher's paint.
- **Traps never KO.** Trap damage leaves at least 1 HP.
- **Boost ceiling.** A trap never pushes a token past a full-power launch (the larger of 2600 px/s and its own full launch speed).
- **Fair positions.** One pair per arena, mirrored left and right, clear of every start spot (D-047). Nothing is random.
- **Aim preview** includes block bounces and vortex exits.
- **On by default**, with a switch in match setup.

## What each object does

| Arena | Object (`assets/props/`) | Behaviour | New art |
|---|---|---|---|
| Stone Ruins | `stone_crate` x2 | Breaks after 2 hits | damaged, broken |
| Stone Ruins | `stone_block` x2 | Solid cover, crumbles after 3 hits | damaged, broken |
| Stone Ruins | `vine_pad` x2 | Heals 10 if you are hurt, then rests 8 s (slowed tokens before D-047) | none |
| Ice Temple | `ice_crystal` x2 | Bounce 1.15; shatters on the 4th hit, regrows after 10 s once the spot is clear | damaged, broken |
| Ice Temple | `ice_crate` x4 | Slides when hit and hurts whoever it runs into; cracks on its first hard bump, shatters on the next | damaged, broken |
| Lava Forge | `lava_crate` x2 | Solid hit lights a 1 s fuse, then a burst pushes nearby tokens away | about to blow, broken |
| Lava Forge | `lava_pad` x2 | Cold, 1 s warning glow, burns tokens on it for 2 s, repeats | cooled version |
| Lava Forge | `gear_pad` x2 | Speed x1.25 in the current direction; 3 s rest after use | none |
| Desert Temple | `desert_urn` x4 | Bursts on 1 hit, leaves a sand patch that slows for 6 s | broken, sand patch |
| Desert Temple | `desert_tablet` x2 | Unbreakable, bounce 1.0 (no speed lost), and the rest of that flight hits 30% harder | none |
| Sunken Ruins | `vortex_pad` x2 | Linked pair, same exit speed and direction; closed 2 s after use | none |
| Sunken Ruins | `sunken_crate` x2 | Breaks after 3 hits; last hitter gets a full ability charge | damaged, broken |
| Sunken Ruins | `sunken_block` x2 | Solid cover, crumbles after 3 hits | damaged, broken |

`stone_pad`, `ice_pad`, `desert_pad`, `sunken_pad` and `lava_rune` were spawn pads (D-039) until D-047 removed them: circles on the floor that did nothing looked like something to use.

The nine older sci-fi traps in `assets/traps/` (saw wheel, mine, hazard canister, bounce pad, tesla coil, acid grate, turret, black hole, scrap pile) don't match these temples. Proposal: keep them for a future industrial arena.

## Art

17 pieces on two 1536 x 1536 sheets (3 x 3 cells of 512). Prompts and reference pictures are in the [art brief](https://claude.ai/artifact/EubwvCiongfmWvVBZe7JLy), section "Trap sheets". Cells, left to right, top to bottom:

1. `traps_damaged.png`: stone_crate, ice_crate, lava_crate, sunken_crate, stone_block, sunken_block, ice_crystal, lava_pad (cooled), sand patch
2. `traps_broken.png`: stone_crate, ice_crate, lava_crate, sunken_crate, stone_block, sunken_block, ice_crystal, desert_urn, (empty)

In the reference pictures each object is 400 px, centred in its cell, so damaged versions should line up with the originals. Fallback background is magenta, because moss and seaweed are green.

## Build order

1. No new art needed: vine pad, gear pad, scarab tablet, vortex pads, crystals that bounce but don't shatter.
2. When the sheets arrive: crates, blocks, urn, chest, shattering crystals, magma plate.
3. Sliding frozen crate and ember crate burst.

## Technical notes

- Step 1 code: `SimTraps` (rules), `ArenaLayout.TRAPS` / `enable_traps()` (places), the Traps group in `SimTuning` (numbers), `TrapView` (drawing). Solid traps are normal layout obstacles with their own bounce. Pads fire only when a moving token rolls onto them; launching from one does nothing.
- Screenshots: `-- --ui-tour --screens=traps --shots=DIR`. Balance: `balance_sim.gd -- 40 traps`.
- Breakables: `ArenaLayout.BREAKABLES` (places), `SimTraps.smash_through` (rules), the Traps group in `SimTuning` (numbers). Their solids carry a "break" tag, so walls, aiming, bots and paint skip them once broken. Damage is two bits each in the snapshot flags.
- Trap state belongs in `SimWorld` (D-004), so the server owns it. Snapshots need each trap's state, plus position for the frozen crate; bump `NetProtocol.VERSION`.
- `cast_circle` / `_overlap_at` drive the aim preview and the bots, so solid traps must be added there too.
- Squares can use capsules, like the arenas' centre blocks.
- Run `tests/balance_sim.gd` on all arenas before and after.
