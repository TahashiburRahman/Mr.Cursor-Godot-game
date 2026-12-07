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
