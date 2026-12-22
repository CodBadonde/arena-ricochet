# Arena Ricochet

**Arena Ricochet** is a mobile-first, online multiplayer, physics-based arena game. 2 to 8 players drag and release to launch their characters across a top-down arena, ricochet off walls and obstacles, and smash into each other. Damage comes from the physics of each impact. The last player standing wins.

| | |
|---|---|
| Genre | 2D top-down multiplayer physics combat |
| Platform | Android (mobile first) |
| Engine | Godot 4.8, GDScript (custom physics simulation, see D-008) |
| Players | 2 to 8, online, simultaneous real-time |
| Style | Competitive arcade, skill-based PvP |
| Current phase | **Milestone 1: Playable prototype** (see [Roadmap](docs/ROADMAP.md)) |

## How it plays

1. Touch and hold anywhere to start aiming.
2. Drag away from your character: direction sets the launch angle, distance sets the power. A trajectory indicator shows the shot.
3. Release to launch. Your character keeps its momentum and bounces off walls, obstacles and other players.
4. You can launch again only once your character has come to a complete stop.
5. Fast, direct hits deal far more damage than glancing ones. Reach zero health and you are out.

## Play the test build

On your Android phone, open [Releases](../../releases), download the newest **Test build** `.apk` and install it. Details: [docs/ANDROID_BUILD.md](docs/ANDROID_BUILD.md).

The test build has a main menu, 18 characters to choose from, two arenas, 1 to 7 AI opponents (easy, normal, hard), and a physics settings screen (also in the pause menu) for tuning the feel.

## Documentation

Everything about this project lives in this repository. Start here:

| Document | What it is |
|---|---|
| [docs/GAME_DESIGN.md](docs/GAME_DESIGN.md) | Game design document: the full concept, controls, damage, multiplayer, arenas, visuals |
| [docs/RELEASE_PLAN.md](docs/RELEASE_PLAN.md) | The stages from today to release, marketing included |
| [docs/ROADMAP.md](docs/ROADMAP.md) | Milestones from prototype to competitive features, with exit criteria |
| [docs/PROGRESS.md](docs/PROGRESS.md) | Running log of every work session: what was done, what is next |
| [docs/DECISIONS.md](docs/DECISIONS.md) | Decision log: what was decided, why, and what was rejected |
| [docs/ANDROID_BUILD.md](docs/ANDROID_BUILD.md) | Installing test builds, the APK pipeline, local builds |
| [CLAUDE.md](CLAUDE.md) | Working conventions for anyone (human or Claude) contributing |

Work is tracked as [GitHub Issues](../../issues), grouped into [Milestones](../../milestones).

## Getting started (development)

1. Install [Godot 4.8 stable](https://godotengine.org/download) (standard build, not .NET).
2. Clone this repo and open `project.godot` in the Godot editor. Press F5 to play (mouse emulates touch).
3. Run the simulation tests: `godot --headless --path . -s res://tests/run_tests.gd`
4. Read [CLAUDE.md](CLAUDE.md) and the latest entry in [docs/PROGRESS.md](docs/PROGRESS.md) before starting work.

## Repository layout

```
.
├── CLAUDE.md                 Working conventions
├── project.godot             Godot 4.8 project (main scene: scenes/main.tscn)
├── export_presets.cfg        Android export preset
├── assets/                   characters/ (18 tokens), arenas/ (Stone Ruins, Ice Temple), traps/ (9, unused yet), fonts/
├── resources/                default_tuning.tres (all gameplay numbers)
├── scripts/
│   ├── sim/                  Simulation: world, bodies, tuning, bots (no nodes, no input)
│   ├── data/                 Character roster, arena collision layout
│   ├── game/                 Match, token animation, aiming, effects, HUD
│   ├── ui/                   Menu, character select, settings, shared UI kit
│   └── autoload/             GameSettings (live tuning + saved settings)
├── tests/                    Headless sim tests, screenshot tour
├── docs/                     Design, roadmap, progress, decisions, Android builds
└── .github/workflows/        APK build
```
