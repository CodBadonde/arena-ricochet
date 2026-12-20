# CLAUDE.md: Working conventions

This repo is worked on by **Conor** and by **two different Claude accounts** at different times. None of us share memory, so **the repo is the only memory**. Follow these rules every session.

## Project in one line

Arena Ricochet: a 2D top-down, drag-and-release, physics combat game for Android, 2 to 8 players online, built in **Godot 4.8 + GDScript**. Full design: `docs/GAME_DESIGN.md`.

## Start of every session

1. `git pull` on `main`.
2. Read the **latest entry** in `docs/PROGRESS.md` (newest is at the top).
3. Skim `docs/DECISIONS.md` for anything `Proposed` or recent.
4. Check open Issues in the current milestone (`docs/ROADMAP.md` says which milestone is active) and any open PRs, so you don't duplicate work in progress.
5. Pick an issue. If it is not already assigned or labelled `status: in progress`, add that label so the other account can see it is taken.

## End of every session (required)

1. Add a new entry at the **top** of `docs/PROGRESS.md` using the template there: what was done, decisions, next up, blockers/questions for Conor.
2. Record any decision in `docs/DECISIONS.md` (new `D-xxx` entry; never edit history, supersede instead).
3. Update `docs/ROADMAP.md` status/exit criteria if a milestone moved.
4. If the design changed, update `docs/GAME_DESIGN.md` in the same PR.
5. Comment on the issue(s) you touched with a short status, and leave work-in-progress pushed to its branch (draft PR if unfinished). Never leave work only on a local machine.

The progress entry goes in the same PR as the work. For sessions with no code change, open a small `docs:` PR for the entry.

## Git workflow

- **Never commit directly to `main`.** Branch per issue: `<type>/<issue#>-<short-slug>`, e.g. `feat/12-drag-aiming`, `fix/30-stuck-at-rest`, `docs/5-update-roadmap`.
- Commit messages: [Conventional Commits](https://www.conventionalcommits.org/): `feat:`, `fix:`, `docs:`, `refactor:`, `test:`, `chore:`, `perf:`. Imperative mood, under ~72 chars for the subject. Example: `feat(input): add drag-and-release aiming`.
- One PR per issue where possible. PR body: what changed, how to test it, `Closes #N`, and screenshots/GIFs for anything visual.
- Squash-merge. Conor merges unless they have said otherwise.
- Keep PRs small enough to review; split big features into sub-issues.

## Issues, labels, milestones

- Milestones `M0` to `M5` match `docs/ROADMAP.md`.
- Labels: one `type:` label, one or more `area:` labels, optionally a `priority:` and `status:` label.
- New work you discover → open an issue (don't silently expand scope). Questions that need Conor → label `status: needs decision` and note them in the progress log.

## Code conventions (Godot / GDScript)

- Godot **4.8 stable**, standard build. Don't open the project in a different version: it rewrites scene files. Upgrades need a decision entry.
- Follow the official [GDScript style guide](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_styleguide.html): `snake_case` files, functions and variables; `PascalCase` classes and nodes; `CONSTANT_CASE` constants.
- Use **static typing** everywhere (`var speed: float = 0.0`, typed function signatures).
- Use `class_name` for reusable scripts. Prefer signals over reaching up the tree.
- **Simulation vs presentation (D-004):** gameplay simulation must not read input or depend on UI/VFX nodes. Input produces launch commands; presentation reads state and listens to signals. This is what lets the simulation run on an authoritative server later.
- **Tuning values (D-005)** go in the tuning resource, never magic numbers in scripts.
- Planned folder layout (create as needed):

```
project.godot
scenes/        .tscn files (main, arena/, character/, ui/)
scripts/       .gd files mirroring scenes/ (sim/, input/, ui/, fx/)
resources/     .tres (tuning, themes)
assets/        art/, audio/, fonts/
tests/         automated tests (GUT or gdUnit4, chosen when first needed)
docs/          design and project docs
```

- Don't commit `.godot/`, build output, APKs or **signing keys / keystores** (see `.gitignore`). Never put credentials in the repo.

## Working with Conor

- Conor approves the prototype and anything that changes the game's goal or scope. Propose, don't assume: add a `Proposed` decision and ask.
- Keep explanations plain; Conor reads the progress log to see where things stand.
