# MR.CURSOR V0.1.0

**One Mouse. Two Dimensions.**

MR.CURSOR is an offline, mouse-only survival arcade game set in the Digital District. Explore from above, then hold right-click to aim and fire from the same position in first person.

## Play on Windows

Extract `MR-CURSOR-V0.1.0-Windows.zip` and double-click `MR.CURSOR.exe`. The Windows x64 executable embeds the game resources and runs without a Godot installation.

| Mouse input | 2D exploration | 3D combat |
| --- | --- | --- |
| Move | Steer in any direction. Move the pointer farther away to run. | Aim |
| Left-click | Use a nearby med station | Fire an energy bolt |
| Right mouse button | Hold to enter 3D | Release to return to 2D |
| Scroll up / down | Expand the view / zoom closer | Increase / decrease magnification |
| Middle-click | Dash | Raise an energy shield |

Click **Pause** in 2D to resume, restart, open settings, return to the main menu, or exit. A mouse with a Back button can pause in either view. Movement resumes after you move the pointer following a camera switch or resume.

Each robot defeated earns 100 points. Enemies keep spawning as the run continues. Click a glowing cyan cross from nearby to restore health. Look for open doors into the Data Exchange and Power Relay. Their roofs clear when you enter.

## Edit or rebuild

Open `project.godot` in Godot 4.7.2 and run the main scene. The Windows Desktop export preset targets x86-64 and embeds the game data. Install the matching Windows export templates and create `Builds/Windows` before exporting.

```powershell
godot --headless --path . --export-release "Windows Desktop" Builds/Windows/MR.CURSOR.exe
godot --headless --path . --log-file smoke.log -- --smoke-test
```

| File | Responsibility |
| --- | --- |
| `game.gd` | Input, cameras, physics, combat and survival |
| `district.gd` | Buildings, lighting, collision and routing |
| `models.gd` | Procedural character, robot, and blaster models and animation |
| `interface.gd` | HUD, mouse-operated menus, and saved settings |
