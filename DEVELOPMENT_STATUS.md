# Development status

## V0.1.5

The ten playable survivors now have distinct occupations, home regions, head shapes, hairstyles, silhouettes, and salvaged outfits. The character picker displays a home region with each backstory. The README is the current game and engineering handoff.

Removed the unused original robot-player factory, its emblem mesh, and the unused human branch of the robot limb builder. The active human and enemy builders remain in the current source.

The editable project and Windows x64 release passed all 44 smoke checks. The rendered roster fixture verified ten unique regions, models, deployment, and first-person viewmodels and exercised all seven animation poses per survivor. The ZIP contains the tested executable.

Moved the five superseded Windows executables and five ZIPs to the Recycle Bin. V0.1.5 is the release in the project folder. An extended manual survival run remains open.

## Unreleased animation and roster iteration

Branch: `fix/animation-switch-roster`. Source changes only; no new executable or runtime pass claimed.

- Delta-based joint blending, phase-continuous gait, aiming pose, and no framebuffer readback on scope switches.
- Ten model-scale and idle-pose variants, revised palettes and preview ring colors. Existing Node3D articulated rig retained; not a Skeleton3D conversion.
- Twenty added smoke assertions for pose blending and gait phase. Existing 44 assertions retained.
- Pending: Godot runtime smoke test, rendered scope switching and roster review, collision/visual scale review, Windows export, silhouette lineup and triangle budget verification.
- Build artifacts are ignored by Git; the execution sandbox lacks Godot and Wine and cannot clone via network. Existing V0.1.5 test report applies only to the previous release.

## V0.1.6 baseline

Main was merged and tagged `v0.1.6` at `0bd7cf5`. The owner reported completion of smoke and visual tests and exported a Windows build; raw smoke logs are not attached to this repository. This remains the rollback checkpoint.

## V0.1.7 — Project Renaissance (in development)

- Initial Digital District art pass: weathered world-space surfaces, warmer shadows, reduced decorative neon, batched windblown overgrowth and litter; no new colliders.
- Shared survivor material cache replaces duplicate material allocation and adds a small original fabric texture to base clothing.
- Source version and export path updated to 0.1.7. Added six regression assertions for decoration presence, batching, collision isolation and other arenas.
- Pending: local import, smoke test, rendered inspection in both views, Windows export and performance measurements. No new runtime result is claimed.
- Future: authored original GLB character and environment assets, Skeleton3D, AnimationTree and natural locomotion. Existing procedural geometry remains the fallback until replacement assets are verified.

### Mission progression checkpoint

Owner supplied a successful headless smoke run and two rendered launches (Godot 4.7.2, ANGLE, Intel HD 530) for the previous art checkpoint `e4419f8`. Added finite arena missions: ten regular kills unlock a single named boss, no subsequent minion spawns, boss death triggers victory. Added green automatic healing stations and HUD indicators. Added nine mission/healing assertions per arena (36 total). New changes remain unverified; run headless and manually play through each boss before merge.
