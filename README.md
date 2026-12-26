# Vertical Climb — Movement Lab

A quality-focused, original Roblox speedrunning experiment. The repository name is not the game's final title.

## Windows playtest

Install [Roblox Studio](https://create.roblox.com/) once and clone/download this repository. Double-click `Playtest.bat`. For a clean main Git checkout with Git on PATH, it fast-forwards to the current source; release ZIPs build the included version. The script provisions a pinned, checksum-verified Rojo release, builds the local place, and opens it in Roblox Studio. Press **Play** in Studio. No MCP, paid APIs or Roblox credentials are required by the script.

- WASD: movement; Space or mouse wheel: jump. Mouse look is locked during play; Tab unlocks the cursor for the HUD.
- R or Reset: return to your station.
- E near the three spawn selectors: visit runway, gaps or pad station.
- Controls: bind keys and toggle scroll jump for the current test.
- CSV log: dump rolling local telemetry to Studio Output; when the button says CSV logged, double-click `ExportTelemetry.bat` to extract just the marked CSV from your local Studio log. No network upload.

Version 0.1.1 isolates the custom movement controller from default Roblox locomotion and displays commanded versus measured velocity. The Movement Lab benchmarks horizontal momentum, air strafing, ordinary hops and pad timing. This is a first prototype, not a finished level or verified match to the original game. See [reference and acceptance gates](docs/REFERENCE.md).

## Development

Reusable numeric movement modules are vendored from [Roblox-Framework](https://github.com/w0uFF/Roblox-Framework). The pinned snapshot is independent of the Roblox session. Run `rojo build default.project.json -o build/MovementLab.rbxlx` and `luau tests/movement.test.luau`. Generated files and installed tools are excluded from Git.

Roblox Studio playtesting remains required to validate the controller, collisions, UI and timing. No publishing is performed by the BAT.

The checked-in `ci/github-actions.yml` is a CI workflow template. GitHub rejected
workflow creation with the current credential's scope; activate it under
`.github/workflows/ci.yml` when workflow permission is available.
