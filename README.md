# Arena Ricochet

**Arena Ricochet** is a mobile-first, online multiplayer, physics-based arena game. 2 to 8 players drag and release to launch their characters across a top-down arena, ricochet off walls and obstacles, and smash into each other. Damage comes from the physics of each impact. The last player standing wins.

| | |
|---|---|
| Genre | 2D top-down multiplayer physics combat |
| Platform | Android (mobile first) |
| Engine | Godot 4.8, GDScript, Godot 2D physics |
| Players | 2 to 8, online, simultaneous real-time |
| Style | Competitive arcade, skill-based PvP |
| Current phase | **Milestone 1: Playable prototype** (see [Roadmap](docs/ROADMAP.md)) |

## How it plays

1. Touch and hold anywhere to start aiming.
2. Drag away from your character: direction sets the launch angle, distance sets the power. A trajectory indicator shows the shot.
3. Release to launch. Your character keeps its momentum and bounces off walls, obstacles and other players.
4. You can launch again only once your character has come to a complete stop.
5. Fast, direct hits deal far more damage than glancing ones. Reach zero health and you are out.

## Documentation

Everything about this project lives in this repository. Start here:

| Document | What it is |
|---|---|
| [docs/GAME_DESIGN.md](docs/GAME_DESIGN.md) | Game design document: the full concept, controls, damage, multiplayer, arenas, visuals |
| [docs/ROADMAP.md](docs/ROADMAP.md) | Milestones from prototype to competitive features, with exit criteria |
| [docs/PROGRESS.md](docs/PROGRESS.md) | Running log of every work session: what was done, what is next |
| [docs/DECISIONS.md](docs/DECISIONS.md) | Decision log: what was decided, why, and what was rejected |
| [CLAUDE.md](CLAUDE.md) | Working conventions for anyone (human or Claude) contributing |

Work is tracked as [GitHub Issues](../../issues), grouped into [Milestones](../../milestones).

## Getting started (development)

1. Install [Godot 4.8 stable](https://godotengine.org/download) (standard build, not .NET).
2. Clone this repo and open `project.godot` in the Godot editor (the Godot project is created in the first prototype issue).
3. Read [CLAUDE.md](CLAUDE.md) and the latest entry in [docs/PROGRESS.md](docs/PROGRESS.md) before starting work.

## Repository layout

```
.
├── CLAUDE.md            Working conventions
├── README.md            This file
├── docs/                Design, roadmap, progress and decisions
└── (Godot project)      Added in Milestone 1, see docs/ROADMAP.md
```
