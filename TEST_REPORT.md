# V0.1.0 test report

Tested on Windows with Godot 4.7.2 and the Compatibility renderer. The windowed run used ANGLE on Intel HD Graphics 530.

| Check | Result |
| --- | --- |
| Editable Godot project, headless | Passed all 19 smoke assertions |
| Exported Windows executable, headless | Passed all 19 smoke assertions, exit 0 |
| Exported Windows executable, windowed | Passed the same 19 assertions with rendering enabled |
| District routing and collision | Passed 15 spawn-to-pickup routes, roof hide/restore for both buildings, and checks that the doors admit a ray while adjacent walls block it |
| Procedural models | Player, robot, and blaster instantiated. All seven animation poses exercised |
| Release archive | Confirmed Windows x64 PE and verified the archived executable matches the tested file by SHA-256 |

The smoke test injects mouse events for Play, Pause, Resume, and Restart. It exercises the two camera modes, position preservation, mouse look, scroll zoom, dash, shield, projectile launch, score, damage, defeat, and reset. Settings and Controls page construction are covered. A long survival run with a physical mouse, settings persistence across launches, and a formal FPS benchmark were outside the test coverage.

The managed Windows test environment denied writes to the shader cache and editor settings and reported a certificate-store error. Gameplay smoke assertions passed in both display modes.

Executable SHA-256

```
526b67ae949f2bafd37a58dcb4d643a6e0e53e5637e21ab8afd6c9e971da51ca
```
