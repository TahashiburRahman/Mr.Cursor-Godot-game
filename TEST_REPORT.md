# MR.CURSOR V0.1.5 test report

Tested on Windows with Godot 4.7.2 and the Compatibility renderer. The rendered runs used ANGLE on Intel HD Graphics 530.

| Check | Result |
| --- | --- |
| Editable project, headless | 44 smoke assertions passed |
| Standalone Windows x64 executable, headless | 44 smoke assertions passed |
| Standalone Windows x64 executable, windowed | 44 smoke assertions passed |
| Regional roster, rendered | All ten characters selected with distinct home regions and visible previews |
| Character deployment | Each character deployed with the matching body and first-person viewmodel. All seven shared animation poses exercised on every survivor. |
| Release archive | Contains the exact tested executable, verified by comparing SHA-256 hashes |

The smoke test covers boot, controls and settings pages, character and map selection, deployment loading, both play modes and abilities, damage, scoring, defeat, restart, and faction spawning. The roster fixture inspected the visible outfits in the character picker and exercised entry into and exit from first person for every survivor.

Long manual survival runs and performance benchmarking were outside this release's test coverage.

Executable SHA-256

```
b2a324bd9bf6734dd85d08b574d0fc447dc79727126ba097b8aecb26dc82396b
```

## V0.1.6 and V0.1.7

V0.1.6: owner reported smoke and visual tests completed; export log showed packing completed. Raw test logs were not supplied here. V0.1.7: 70 assertions expected (44 baseline + 20 animation + 6 dressing); not executed in the assistant sandbox. Godot and Blender are unavailable there, and direct Git cloning fails DNS resolution. Verify the source and exported build locally before merging.

Owner-provided log for art checkpoint `e4419f8` ends in `MR.CURSOR smoke: PASS`; pasted output omitted two expected per-character assertion lines, so exact assertion count was not independently confirmed. Rendered launch logs show ANGLE compatibility on Intel HD 530, not a full visual acceptance test. The new mission checkpoint adds 36 assertions (106 expected overall), not yet run. Check healing, boss unlock, boss damage, victory, restart and exported executable.
