# NEVAR: BLACKOUT

**Project status:** Phase 4 — first procedural city-block prototype.

NEVAR: BLACKOUT is a planned single-player open-world crime, mystery, and drama game set in the fictional coastal city of Nevar. The initial development target is a small, playable neighborhood prototype for Windows, built with Godot and designed to run on the project's target laptop. The full game vision is intentionally being developed in stages; the features described in the design brief are not claims about implemented functionality.

## Current development priorities

1. Establish a clean and reproducible GitHub-based workflow.
2. Build and validate a small Windows prototype.
3. Expand the world in isolated, testable phases.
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

## If the game does not start on the graphics card

Run the executable from CMD with these parameters:

```cmd
NevarBlackout.exe --rendering-method gl_compatibility --rendering-driver opengl3
```
