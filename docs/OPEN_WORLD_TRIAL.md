# Reef-to-base navigation and battery trial

4 December 2026 · `codex/open-world-trial` · Godot 4.7.2 · Windows

## Launch

In the Godot editor, open `project.godot` and press **F5** to launch the open world. To launch the original trench slice, open `scenes/dive/Dive.tscn` and press **F6**. From PowerShell at the project root, use the console executable:

```powershell
$godot = (Get-ChildItem "$env:USERPROFILE\Downloads\Godot_v4.7.2-stable_win64.exe" -Filter '*_console.exe' | Select-Object -First 1).FullName
& $godot --path .
```

If Godot is installed elsewhere, set `$godot` to the full path to your 4.7.2 console executable. The sub starts beside the simulated research-ship fix at 11 m. Press **F** to sit, **N** to open or close the paper chart, and **Space** to neutral both throttles before reading it. The simulation keeps running while the chart is open.

Tap **W** twice for half-ahead cruise (4 m/s) and once for slow ahead from neutral. Tap **S** to step back toward neutral or astern. Hold **A/D** to steer and use the compass to settle on a bearing. **Shift/Ctrl** step the vertical detent up/down. **H** toggles the headlight. For occasional directional sonar, tap **P** then **Q**, wait for the returns, and tap **P** again. **C** selects Full Sweep (160 m). Directional reaches 100 m. **B** displays the debug map, live pose and local place name. Debug shortcuts include **7** for the chasm area and **9** to step through cavern starts. Keep them off during a timed run.

## Direct route

1. **Reef to break.** Look for the amber return beacon off the port side at departure. Start about **049° for 46 m** to pick up the first cable. Follow the cable and its beacons. In the kelp, judge whether the stalks hide the next leg and whether the anchor and other silhouettes are useful fixes. Use the seabed contours and table when the cable fades. Approach the wrecked winch house at about **180 m**, keeping the hull 10–20 m south of the cable end. Record elapsed time and charge.
2. **Break to wreck.** Set **000°** from the break. Hold 180 m over the near crest for roughly 55–60 m from the winch house, then trim down to **220 m** once over the drop. The far cable end is roughly **535 m** from the break. Look down into the chasm to judge its scale, then look forward for the rising shelf. Note how long the crossing feels without landmarks and what first brings the far side into view.
3. **Wreck to mouth.** Continue north about 60 m from the far cable end to pass the wreck on its east side. Look for the long hull west of the cable and its red lamp. Take about **351° for 130 m** toward the overhang, ease to slow ahead and line up at **225 m**. Look for the low, wide opening and the joining cable. The cockpit, hull and engine refit carry through the mouth.
4. **Mouth to base.** Use the headlight and follow the cable into the entrance hall at about **225 m**. Watch it bend right toward the cathedral at about **288 m**, then left and down through the gallery around **377 m**. Slow down for turns and aim a few metres above the cable. Find the sloping shaft north of the gallery and follow it to the station chamber. The base is on the **628 m** floor. Stop near the cable junction at **619–622 m** on the south approach. Record time and charge, and wait **60 seconds** with the headlight on. Judge the change in scale from the mouth to the cathedral and whether the junction and docking collar read as a destination.
5. **Return.** Retrace the shaft and cable to the far shelf. Turn off the headlight after exiting the mouth. At the far cable end, climb to **205 m** before leaving the shelf and take **180°** back across the gap. Climb to **180 m** well before the near rim. A useful time to start that climb is around **110 m** southbound distance remaining from the break. Record chasm charge and time again at the station. Follow the cable back up the shelf and stop within **8 m** of the ship fix at about 11 m. Record charge, elapsed time and any extra headlight or sonar use. Restart the scene to begin another trial fully charged.

### Near shelf fixes

Bearings and distances are from the previous fix. The depths are approximate sub centre depths. Inspect the local seabed and trim for clearance.

| Fix | Bearing | Distance | Depth |
| --- | ---: | ---: | ---: |
| First cable | 049° | 46 m | 9–11 m |
| First bend | 013° | 236 m | 9–11 m |
| Westbound bend, rib arch east | 328° | 247 m | 9–11 m |
| Kelp bend, anchor northwest | 320° | 234 m | 13 m |
| Northbound clearing | 019° | 244 m | 22 m |
| West bend | 316° | 276 m | 9–11 m |
| East bend, before the sinkhole | 040° | 262 m | 27 m |
| Silt plain bend | 332° | 215 m | 100 m |
| Winch house | 020° | 234 m | 180 m |

## Optional high-pocket detour

Branch off in the cathedral before descending to the gallery. Starting from the cathedral cable fix on the chart, climb to about **262 m** while tracking roughly east. Pass above the ring and growth, then turn toward the east tunnel. Use slow ahead and the following fixes. At the high pocket, look for the amber hanging growth, record charge and retrace your path to the cathedral cable.

| From previous fix | Bearing | Distance | Target depth |
| --- | ---: | ---: | ---: |
| Above the ring | 085° | 60 m | 262 m |
| East end of chamber | 077° | 113 m | 262 m |
| Side passage entrance | 076° | 41 m | 290 m |
| First tunnel turn | 052° | 114 m | 250 m |
| Second tunnel turn | 101° | 51 m | 200 m |
| High pocket entrance | 074° | 73 m | 166 m |

## Deliberate missed approach

Repeat the direct run from the reef. Keep the debug map closed. After clearing the near lip, hold about **008°** across the chasm. At 220 m, continue to the far shelf alongside the wreck. That line delivers you about **80 m east** of the cable. Take one Full Sweep to look for the shelf and large hull. Steer **270°** toward the wreck and the cable, stopping on the east side of the wreck. When you have the cable again, line up on the mouth at about **351°** and **225 m**. Record how you recognized the miss, what produced a reliable fix, and the time, pings and charge used to recover. Use **B** only if you abandon chart-only recovery, and record when you used it.

## Battery configuration

The `OpenWorld` root exposes **Trial Capacity** in charge units (CU), **Refit Load Scale** at **0.80**, and **Refit Trim Speed Scale** at **1.25**. The refit reduces detent power draw on both axes and increases trim speeds to 1.0, 2.5 and 4.375 m/s. Half-ahead stays at 4 m/s. Boost, hotel load, headlight and sonar use the existing rates. The vessel HUD's LOW cue uses **20%** remaining, including on the original 100 CU slice.

The test beacon represents departure and return to the research ship. There is no charging interaction in the trial. The future deep-dive battery and station progression are outside this test.

## Measured battery run

Start at **400 CU** for the human trial. The simulated half-ahead run, with five manual directional pings and the headlight on from the far shelf through the cave and base stop, spent **293.4 CU**. A 25% target gives about 391 CU (293.4 ÷ 0.75). The tested 400 CU setting returned **26.6%** and leaves a small margin for variation. The initial 250 CU trial ran flat on the inbound far shelf. Turning back across that shelf at 220 m also caught the hull in a powered run, so the verified return leg climbs to 205 m before crossing.

| High-pocket run checkpoint | Elapsed | Charge | Reserve |
| --- | ---: | ---: | ---: |
| Simulated ship departure | 0:00 | 400.0 CU | 100% |
| Chasm outbound | 8:54 | 360.6 CU | 90.1% |
| Far shelf | 11:22 | 349.4 CU | 87.4% |
| High pocket | 18:24 | 295.0 CU | 73.8% |
| Base arrival, sub at 619.7 m | 25:43 | 234.1 CU | 58.5% |
| Base departure after the stop and ping | 26:45 | 229.4 CU | 57.4% |
| Chasm inbound | 38:49 | 147.1 CU | 36.8% |
| Ship return fix | 47:47 | 106.6 CU | 26.6% |

The direct script reached the base in **20:50** with **275.5 CU** and returned in **42:53** with **147.9 CU (37.0%)**. The same vessel ran continuously under physics through the mouth, cave and shaft. The script steers toward survey coordinates and uses the vessel's real thrust, collision and debits. It reached each destination while powered. Its contacts were **28, including 8 impacts** on the direct run and **62, including 16 impacts** with the side passage. This verifies traversal and budgeting. Mark any repeatable snag while driving, particularly on the high-pocket turns and on the shaft grade.

The missed-approach script went about **80 m east** of the far cable, fired a Full Sweep and steered west. The recovery leg took **26.8 s** and **2.6 CU**, including the sweep. It reached the base in **21:28** with **273.5 CU** and returned in **43:31** with **146.0 CU (36.5%)**. It recorded 32 contacts, including 12 impacts. The script uses known fixes, so human recognition and sonar interpretation remain to be tested. See `round-trip.log`, `round-direct.log` and `recovery-exact.log`.

## Integration and verification

The working tree began on `extra-docs` at `048c771`, with modifications to `EXPEDITION_DESIGN.md`, `OPEN_WORLD.md`, `OPEN_WORLD_DESIGN.md`, `OPEN_WORLD_HANDOVER.md` and `PROTOTYPE_PLAN.md`. The sole worktree carried all five files into planning commit `d6fc32f` on `codex/open-world-trial`, atop blockout `4506722`. The current design governs this trial. The route and battery measurements are from integration commit `488f3d6`.

Codex reviewed the blockout's N mapping, layer 5, water refactor, heading convention, staggered sonar redraws, reused echo texture and paused-hum hook. The slice and expedition scene contracts still pass their checks. The new chart belongs to the open world. The shared battery multiplier defaults to 1.0 and the scene applies its own refit and capacity at launch. The integration touches:

- `scenes/world/open_world.gd` and `scenes/world/data/trial_chart.png` plus its import sidecar. The map uses original baked terrain and chamber data. `python tools/trial_chart.py` regenerates it with NumPy and Matplotlib.
- `scenes/sub/dive_battery.gd` and `scenes/sub/vessel.gd` for refit draw and the percentage warning.
- `export_presets.cfg` for the baked data include filter.
- `tests/world_trial.gd` and its UID for physics-driven route checks, and `tests/world_perf.gd` for the representative rendered samples.
- `README.md` and this playtest handoff.

### Automated checks

Run from the project root. The console runtime was `4.7.2.stable.official.ed1daf0bf` on Windows build 26300. The local logs are in `.godot/trial/`. The initial sandbox import could not write Godot's user directory. Redirecting `APPDATA` into the workspace permitted the runs. The import exited 0, imported the chart and reported no script parse errors. One editor safe-save message remained in the import log.

```powershell
& $godot --version
& $godot --headless --path . --import
& $godot --headless --path . --quit-after 120 res://scenes/dive/Dive.tscn
foreach ($check in 'prototype_smoke','slice_check','mechanics_check','descent_check','expedition_check','world_check') {
    & $godot --headless --path . --fixed-fps 60 --script "res://tests/$check.gd"
    if ($LASTEXITCODE) { throw "$check failed ($LASTEXITCODE)" }
}
& $godot --headless --path . --fixed-fps 60 --script res://tests/world_trial.gd
& $godot --headless --path . --fixed-fps 60 --script res://tests/world_trial.gd -- --direct
& $godot --headless --path . --fixed-fps 60 --script res://tests/world_trial.gd -- --direct --miss
```

Main scene startup, prototype smoke, slice, mechanics, descent, expedition and world checks exited 0. World check reported **77 passed**, including physical sub clearance along the cave cable and station shell connectivity. The world check's separate streaming probe saw a **39.0 ms** worst streaming step and a queue of 12. This probe is a CPU measurement from the harness. The normal rendered main scene and the CLI station exterior fixture also exited 0.

After the launch switch, `--path . --resolution 1280x720 --quit-after 120 --verbose` loaded `OpenWorld.tscn` on Forward+/D3D12 and exited 0. The explicit trench slice and regenerated pack's default launch also exited 0. See `default-world-launch.log`, `explicit-slice-launch.log` and `default-pack-launch.log`.

### Rendered frame-time checks

```powershell
& $godot --path . --resolution 1280x720 --quit-after 120 res://scenes/dive/Dive.tscn
& $godot --path . --resolution 1280x720 --disable-vsync --script res://tests/world_perf.gd -- --trial-spots
```

Forward+ / D3D12 12_0, RTX 3060 Ti, windowed 1280×720. The performance harness carried the sub for six seconds per region at 4 m/s and scheduled a Full Sweep in each sample. The headlight was on in the cathedral. Rendered inputs also verified N opens the paper chart and B shows the live map independently. See `.godot/trial/perf.log` and `.godot/trial/captures/player-chart.png`.

| Sample | 99th percentile | Worst frame | Frames over 16.7 ms |
| --- | ---: | ---: | ---: |
| Kelp | 2.4 ms | 5.0 ms | 0 |
| Chasm | 1.9 ms | 4.6 ms | 0 |
| Cathedral | 2.2 ms | 5.8 ms | 0 |

### Windows export

```powershell
New-Item -ItemType Directory -Force builds | Out-Null
& $godot --headless --path . --export-release 'Windows x64' 'builds/Journey to the Abyss.exe'
& $godot --headless --path . --export-pack 'Windows x64' 'builds/open-world-trial.pck'
Push-Location builds
try {
    & $godot --headless --main-pack open-world-trial.pck --quit-after 120 res://scenes/world/OpenWorld.tscn
} finally {
    Pop-Location
}
```

**Pack passed.** The Windows preset wrote `heights.bin`, `biomes.bin`, `cave.bin`, `world.json`, `cave.json` and `cave_growth.json` into the pack. Loading OpenWorld directly from the pack in `builds/` exited 0 and reported no data load errors. Logs are `pack.log` and `pack-launch.log`.

**Executable blocked.** The release export exited 1. Godot reported missing `windows_debug_x86_64.exe` and `windows_release_x86_64.exe` under `%APPDATA%\Godot\export_templates\4.7.2.stable\`. See `export.log`. The standalone Windows executable and its audio and gamepad checks are pending.

### Human observations pending

Drive the three routes with the paper chart. Record setup and notes using [the shared playtest procedure](PLAYTEST.md). Judge vastness between reef fixes, the length of the empty crossing, wreck and mouth recognition, chart-only recovery, cave clearance, audio and CRT legibility, and whether the station reads as a destination. Note visible stutters with time and place while driving, especially during streaming transitions and pings. Judge the 20–30% target after actual detour and base-stop habits. The short carried samples do not cover the full human route.

## Station walk handoff

Claude Code acknowledged the handoff for planning baseline `d6fc32fabecd245dba89a805e8fc543c080c9810` before starting station work. Existing exterior launch:

```powershell
& $godot --path . res://scenes/world/OpenWorld.tscn -- --start 'research base'
```

In a separate worktree, Claude owns the new standalone station scene and walk scripts under `scenes/station/`. Add a `WorldBase` child before calling `setup(floor_at: Vector3, cable_end: Vector3)`. A geometry-only fixture can use `Vector3.ZERO` and `Vector3(0, 0, 100)`. The starting transform can use `centre_of("airlock") + Vector3.UP`, with the walker colliding against environment layer 1. In the world, `WorldCave.base` exposes the built shell. Codex owns the shared inputs, vessel, sonar, battery, world integration and export. Coordinate any shared station-shell changes with Codex before editing.
