# Milestone 1 · playable baseline and handoff

## Checkout and setup

- Base branch `main`, commit `6af0fbf`. Implementation verified in the local working tree, with the existing untracked coordination and planning files preserved.
- Godot `4.7.2.stable.official.ed1daf0bf`, Jolt, 60 physics ticks/s. Rendered checks used Windows, Forward+/D3D12 and an NVIDIA GeForce RTX 3060 Ti at 1152 × 648. Default tuning, no gameplay overlays and scripted input. No audio judgement was made.
- New assets are original graybox primitives and a procedural surface shader authored for this repository. See [README](../README.md) for launch and controls and [PLAYTEST.md](PLAYTEST.md) for the routes.

## Automated results

```powershell
& $godot --headless --path . --import
& $godot --headless --path . --quit-after 120
& $godot --headless --path . --quit-after 120 res://scenes/sub/Submarine.tscn
& $godot --headless --path . --fixed-fps 60 --script res://tests/prototype_smoke.gd
```

The configured main scene and the standalone cabin loaded and ran. The test harness passed walking and seating, keyboard echo and key release, opposite inputs, blocked exit, retaking the seat with a held throttle key, and latched motion through focus and seat changes. It also passed freelook and held-turn suppression, camera alignment in the moving cabin, reverse and ascent, surface clearance, and collision with the shelf below the gate. Space cleared both latches while the sub coasted from 17.42 m to a steady hover at 19.30 m in the scripted control test.

| Half-down cruise from 8 m | Depth | Vertical speed |
| --- | ---: | ---: |
| 60 s | 126.08 m | −2.0 m/s |
| 120 s | 246.11 m | −2.0 m/s |
| 180 s | 366.08 m | −2.0 m/s |
| 234.48 s | 475.02 m | −2.0 m/s |

Both headless and rendered runs reached the gate inside the planned 240 ± 15 s tolerance. Local logs are under `.godot/` (`m1-import-final.log`, `m1-main.log`, `m1-main-rendered.log`, `m1-cabin.log`, `m1-smoke.log`, `m1-rendered.log`). The editor import completed with a safe-save diagnostic in the managed environment. The headless and rendered normal entry points and the script runs then completed. An accelerated rendered run emitted one Jolt job-queue warning and completed its assertions.

## Rendered observations

The scripted Forward+/D3D12 session captured a visible rippling surface, nearly empty midwater, readable depth and detents, and a recognizable shelf and wreck from the pilot seat. Local frames are in `.godot/m1-captures/` (`surface.png`, `midwater.png`, `shelf.png`, `wreck-approach.png`). To reproduce, use the smoke script in a window with `--disable-render-loop --fixed-fps 60` and append `-- --capture-dir <absolute-output-folder>`.

Human checks still to run are the four-minute pacing at real speed, continuous cabin/camera comfort while walking and turning, and native keyboard and mouse feel. The wreck is a silhouette for the approach. Inspection and return gameplay begin in Milestone 2. No export was attempted for Milestone 1.

## Wreck scene contract for Claude Code

- Own `scenes/wreck/Wreck.tscn` and any original or licensed assets in `scenes/wreck/`. Use a separate worktree after the integration baseline is available to branch from. Codex owns `Dive.tscn`, `Trench.tscn`, the sub/cabin, and shared settings. Send proposed placement or shared-resource changes back to Codex.
- Keep the `Node3D` scene root. `Dive.tscn` instances it at `(-60, -496, 0)` with identity rotation. Units are metres, +Y up, with the approach from +Z. Build a roughly 55 m wreck along local X and keep its footprint clear of the path past the shelf lip.
- Keep a root child named `SurveyPlate` of type `Marker3D` at the visible plate, near local `(4.5, 11, 1.68)` in the placeholder. Local **+Z** is the outward normal. Keep the marker just ahead of the exterior collider, accessible from the near side around depth 485 m. Codex will wire inspection through the marker in Milestone 2.
- Put solid hull pieces on physics layer 1 (`Exterior geometry`) with static collision shapes. The vessel already queries this layer for collisions. Future sonar and perception can query the same shapes for obstruction. Verify in `Dive.tscn` and report branch/commit, changed paths, dependencies, reproduction steps and evidence.
