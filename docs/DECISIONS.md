# Decision Log

Every meaningful decision (design, technical, process) gets an entry. Never delete an entry: if a decision changes, add a new one that **supersedes** the old one and mark the old one's status.

Status values: `Proposed` (awaiting Conor) · `Accepted` · `Superseded by D-xxx` · `Rejected`

Template:

```
## D-xxx: <title>
**Date:** YYYY-MM-DD · **Status:** ... · **Decided by:** ...
**Context:** why this came up
**Decision:** what we chose
**Alternatives considered:** what we didn't choose and why
**Consequences:** what this means for the work
```

---

## D-001: Engine and language
**Date:** 2026-12-20 · **Status:** Accepted · **Decided by:** Conor (brief)
**Context:** The brief specifies Godot 4 and GDScript.
**Decision:** Godot **4.8 stable** (current stable, released 2026-12-10), standard (non-.NET) build, GDScript only, Godot 2D physics. Pin the version in `project.godot`; upgrading minor versions requires a new decision entry.
**Alternatives considered:** C#/.NET build (extra Android export complexity, not in brief).
**Consequences:** All contributors must use the same Godot version to avoid noisy diffs in `.tscn`/`.tres` files.

## D-002: GitHub repo is the single source of truth
**Date:** 2026-12-20 · **Status:** Accepted · **Decided by:** Conor
**Context:** Two Claude accounts and Conor work on the project at different times and do not share memory.
**Decision:** All progress, plans, decisions and code live in this repo. `docs/PROGRESS.md` is updated at the end of every session; decisions go here; work is tracked as Issues within Milestones.
**Consequences:** Anything not written in the repo should be treated as unknown by the next contributor.

## D-003: Branch and pull request workflow
**Date:** 2026-12-20 · **Status:** Accepted · **Decided by:** Claude (setup), per Conor's request for tracked development
**Decision:** No direct commits to `main` (after the initial commit). One branch per issue, named `<type>/<issue#>-<slug>`; PRs reference their issue (`Closes #N`); squash-merge; Conventional Commits style messages. Conor merges PRs unless they say otherwise.
**Consequences:** `main` is always the latest reviewed state.

## D-004: Prototype first, with a simulation that can move server-side
**Date:** 2026-12-20 · **Status:** Accepted · **Decided by:** Conor (brief) + Claude (structure)
**Context:** The brief requires proving the feel before building online infrastructure, and also requires a server-authoritative design later.
**Decision:** M1 is local-only. Gameplay simulation (launch, physics response, damage, elimination) lives in code that takes **launch commands** as input and does not read touch/mouse input or touch UI nodes directly. Input and presentation (aiming UI, VFX, HUD) are separate layers that send commands and read state.
**Alternatives considered:** Building networking from day one (slower to reach a fun-test, risk of building on unproven mechanics).
**Consequences:** In M2 the same simulation code runs on a headless server; clients send the same launch commands over the network.

## D-005: All tuning values in one resource
**Date:** 2026-12-20 · **Status:** Accepted · **Decided by:** Claude
**Decision:** Physics and damage constants (max launch impulse, damping, bounce, stop threshold, damage scale/exponent, health) live in a single tuning `Resource` (`.tres`), not hard-coded. A debug overlay shows live values during playtests.
**Consequences:** Feel can be tuned between playtests without code changes; tuning changes are reviewable diffs.

## D-006: Physics body type for characters
**Date:** 2026-12-20 · **Status:** Proposed · **Decided by:** to be settled in the character physics issue
**Context:** `RigidBody2D` gives realistic bounces for free but is harder to control precisely and to reproduce on a server; `CharacterBody2D` with custom velocity/bounce code is fully controllable and easier to keep consistent between server and client.
**Decision:** Pending. Prototype both quickly if needed and record the choice here.

## D-007: Landscape orientation
**Date:** 2026-12-20 · **Status:** Accepted · **Decided by:** Conor
**Context:** Orientation affects arena shape, camera framing and thumb position while aiming (#15).
**Decision:** The game runs in **landscape** (sensor landscape, so either way up).
**Consequences:** Arenas are designed wider than tall; the Godot project is set to landscape in #1.
