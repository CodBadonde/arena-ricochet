# Progress Log

Newest entry first. **Every work session adds an entry before it ends**, whoever did the work (Conor, or either Claude account). Keep entries short and factual.

Template:

```
## YYYY-MM-DD: <short title>
**By:** <who> · **Milestone:** <M#> · **PRs/Issues:** #..
**Done**
- ...
**Decisions** (also add to DECISIONS.md)
- ...
**Next up**
- ...
**Blockers / questions for Conor**
- ...
```

---

## 2026-12-20: Repository setup
**By:** Claude (Conor's main account) · **Milestone:** M0 · **PRs/Issues:** #14 (setup), #1 to #13 and #15 (M1)

**Done**
- Initial commit on `main`: Godot 4 `.gitignore`, `.gitattributes`.
- Added README, `docs/GAME_DESIGN.md` (from the original brief), `docs/ROADMAP.md`, this progress log, `docs/DECISIONS.md`, and `CLAUDE.md` working conventions.
- Created labels, milestones M0 to M5, and the prototype (M1) issues.

**Decisions**
- D-001 to D-005 recorded in DECISIONS.md (engine version, repo as source of truth, workflow, prototype-first with a separable simulation, tuning in one resource).
- D-007: Conor chose landscape orientation (#15).

**Next up**
- Merge the setup PR.
- Start M1 with #1 (project skeleton), then #11 (tuning), #2 (arena), #3 (character physics) and #4 (aiming input).

**Blockers / questions for Conor**
- First playable APK: waiting on Conor's answers (phone model, package name, first-build scope).
