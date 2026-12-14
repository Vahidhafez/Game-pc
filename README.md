# NEVAR: BLACKOUT

**Project status:** Phase 0 — repository and development scaffolding.

NEVAR: BLACKOUT is a planned single-player open-world crime, mystery, and drama game set in the fictional coastal city of Nevar. The initial development target is a small, playable neighborhood prototype for Windows, built with Godot and designed to run on the project's target laptop. The full game vision is intentionally being developed in stages; the features described in the design brief are not claims about implemented functionality.

## Current development priorities

1. Establish a clean and reproducible GitHub-based workflow.
2. Select and lock the exact Godot version and renderer after a compatibility check.
3. Build a small Windows prototype before expanding the world.
4. Keep the stable branch protected from incomplete experimental work.

## Repository layout

- `.github/workflows/` — automated checks and build workflows.
- `docs/` — design and technical decision records.
- `game/core/` — shared game infrastructure.
- `game/systems/` — gameplay systems.
- `game/world/` — districts, world generation, and streaming.
- `game/data/` — data-driven content such as missions and dialogue.
- `game/assets/` — art, audio, and other game assets.
- `game/tests/` — automated and headless checks.
- `tools/` — project utilities and scripts.

## Branch strategy

- `main` — stable project state.
- `experimental` — integration and testing branch.
- `feature/*` — isolated feature work, merged through pull requests.

## Important

The Godot version, renderer, visual direction, and Git LFS policy are recorded as proposals until the project owner approves them. No playable game build exists yet.
