# Engine and Toolchain Decision Record

**Status:** Pending project-owner approval. This file records verified releases and current proposals; it does not yet lock the toolchain.

## Official Godot release check

Checked against the official Godot release archive on 2026-12-14:

- Godot `4.8-stable` — current latest stable release, published 2026-12-10.
- Godot `4.7.2-stable` — stable release, published 2026-08-18.
- Godot `4.6.3-stable` — latest patch in the 4.6 series, published 2026-05-20.
- Godot `4.6.1-stable` — exists; published 2026-02-16.

Official archive: https://godotengine.org/download/archive/

## Proposed baseline (not yet approved)

- Godot: `4.7.2-stable` is the conservative candidate for the first prototype because it has had additional maintenance releases. Re-evaluate `4.8-stable` with a small compatibility test before locking the version.
- Scripting: GDScript.
- Renderer: Compatibility is the first candidate for the NVIDIA MX330 target; verify by exporting and running a small test scene.
- Primary export target: Windows.
- Future platform: Android, subject to performance and compatibility testing.

## Decisions awaiting approval

1. Exact Godot version.
2. Renderer (Compatibility or Forward Mobile).
3. Visual direction (realistic-stylized / low-poly realistic, or a more realistic approach).
4. Git LFS usage and asset storage policy.

Do not update the engine version after the lock is approved without a documented decision and a tested migration plan.
