# MR.CURSOR V0.1.7 — Project Renaissance (development)

**One Mouse. Two Dimensions.**

MR.CURSOR is a single-player, mouse-only arcade survival game set after an infrastructure collapse. You steer a human survivor from an overhead view, then hold right-click to aim and fire in first person. Both views use the same character, enemies, arena, clock, and health. Switching cameras is the central mechanic.

## Play on Windows

The V0.1.7 development branch is not a verified release. Use the previous stable executable until the new build is tested.

Extract `MR-CURSOR-V0.1.5-Windows.zip` and launch `MR.CURSOR.exe`. The Windows x64 release is standalone with embedded game data. It runs offline and is silent.

**Run flow** · Play → choose a survivor → choose an arena → Deploy → defeat ten regular enemies (100 points each) → defeat the arena boss → mission complete. Regular spawning stops at 1,000 points; existing enemies remain. Boss victory awards 1,000 bonus points and ends the run. Green med stations automatically restore up to 36 health when approached in overhead mode within two units and with clear line of sight. Stations recharge in 14 seconds; one is at deployment. At zero health, the defeat screen shows your score. Restart resets the run.

| Mouse input | Overhead exploration | First-person scope |
| --- | --- | --- |
| Move the pointer | Steer toward the cursor. Greater distance means more speed. | Aim |
| Left-click | Use a nearby med station with a clear path | Fire the fictional energy blaster |
| Right button | Hold to enter first person | Release to return overhead |
| Scroll up / down | Zoom out / zoom in | Increase / decrease magnification |
| Middle-click | Dash | Activate a temporary shield |
| Mouse Back | Pause | Pause, if your mouse has this button |

Click **Pause** from the overhead view with a three-button mouse. After returning to overhead or resuming, move the cursor to re-enable steering. Entering first person faces the nearest enemy within 16 units and can grant 0.4 seconds of protection. That protection has a 3-second cooldown.

## Survivors

All ten are adults. Their hometowns, faces, silhouettes, salvaged gear, and short backstories give each a distinct identity. They share the same combat stats, movement and energy blaster. Occupational gear appears in the character model and story.

| Survivor | Home region | Occupation or background |
| --- | --- | --- |
| Mr. Cursor | Dhaka, Bangladesh | Courier |
| Aiko Nakamura | Kyoto, Japan | Samurai and traditional sword practitioner |
| Mateo Reyes | San Antonio, USA | Army veteran |
| Nabil Haddad | Amman, Jordan | Older field archaeologist |
| Luna Costa | Recife, Brazil | Former strip-club dancer |
| Dr. Amara Okafor | Lagos, Nigeria | Doctor |
| Arjun Mehta | Mumbai, India | Construction worker |
| Imani Mwangi | Mombasa, Kenya | Ferry mechanic |
| Inés Rojas | Valparaíso, Chile | Radio technician |
| Solveig Nilsen | Tromsø, Norway | Rescue climber |

## Arenas and threats

Choose a map independently of your survivor. The locations below are the four playable arenas. Survivor hometowns belong to the backstories.

| Arena | Layout | Enemy behavior |
| --- | --- | --- |
| The Digital District | Transit plazas, cargo yards, Data Exchange, and Power Relay | Security robots keep distance and fire energy bolts. |
| Kepler Outpost | Xenobiology lab, payload station, and crashed craft | Alien raiders hold longer sightlines and fire faster plasma. |
| Quarantine Ward | Triage lanes, barricades, and decontamination hall | Zombies swarm at melee range and fall in one hit. |
| Hollow Rift | Stone ruins, resonance ring, and crystalline vault | Rift monsters take three hits and have longer melee reach. |

Bosses: Sentinel Prime (14 HP), Void Commander (16 HP), The Mutant (12 HP), Rift Titan (18 HP). The HUD displays mission progress, boss health and the nearest available med station. Bosses are larger variants of their faction with stronger attacks; final authored boss meshes are planned.

Some interiors hide their roofs when you enter in overhead view. The selection screens show live models of the survivors and enemies and a preview of each arena. The illustrated startup splash also appears during deployment, with the selected map name and an activity indicator.

## Renaissance visual direction

The first Digital District art pass introduces original world-space weathered surfaces, warm directional light, muted decorative neon, wind-swaying perimeter growth, folded litter and shared survivor textile materials. The art pass preserves existing navigation, collision geometry and other arena layouts; the mission update adds finite boss progression and more visible healing. This is a foundation, not a finished art overhaul; modeled and rigged character meshes and authored environment meshes are still planned.

## Development handoff

- **Engine and platform** · Godot 4.7.2, GDScript, Compatibility renderer, and Windows x64. `project.godot` launches `main.tscn`.
- **Gameplay state** · `game.gd` owns the player and active arena. Orthographic and first-person cameras share the same 3D simulation. Keep both views in sync when changing movement, combat, collision, or pause.
- **Input and save data** · The whole play flow works with a mouse. Settings persist in `user://settings.cfg`. Scores live within the current run.
- **Current scope** · Offline arcade survival. There is no campaign, multiplayer, permanent progression, inventory system, or audio. The arenas and models are assembled procedurally, and the boot/loading artwork is a local image.
- **Testing** · Run the smoke test for boot, all ten selections and their regions, map selection, loading, both views and abilities, damage, defeat, restart, and spawning each faction. After visual or animation changes, also check the roster preview and deploy the affected characters in a rendered window.

| File | Responsibility |
| --- | --- |
| `game.gd` | Run lifecycle, input, cameras, health, combat, scoring, map and faction profiles, and smoke tests |
| `art/` | Original surface and foliage shaders, batched district dressing, shared survivor materials |
| `district.gd`, `sectors.gd` | Arena geometry, collisions, navigation, spawns, pickups, and roof visibility |
| `survivor_gear.gd` | Roster names, home regions, bios, palettes, costumes, and props |
| `survivor_base.gd` | Human proportions, face and hair geometry, and articulated body joints |
| `roster.gd`, `models.gd` | Character and faction assembly, first-person viewmodel, energy blaster, and shared poses |
| `interface.gd`, `selection.gd` | Menu flow, settings, HUD, and live 3D previews |
| `loading_screen.gd`, `loading_apocalypse.png` | Deployment overlay and boot/loading art |

The roster and human face profiles use the same index order. Keep their entries in sync. The shared animation expects the `Body` joint with `Head`, `ArmL`, `ArmR`, `LegL`, and `LegR`, plus a `Shin` below each leg. For current verification and open checks, see `TEST_REPORT.md` and `DEVELOPMENT_STATUS.md`.

### Run, test, and export from source

Open `project.godot` in Godot 4.7.2 and press **Run Project**. Install the matching export templates for the Windows release. The following PowerShell commands assume the Godot console executable is available as `godot`.

```powershell
godot --headless --path . --log-file smoke.log -- --smoke-test
New-Item -ItemType Directory -Force Builds/Windows/V0.1.7
godot --headless --path . --export-release "Windows Desktop" Builds/Windows/V0.1.7/MR.CURSOR.exe
```
