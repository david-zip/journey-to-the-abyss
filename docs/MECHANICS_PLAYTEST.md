# Journey to the Abyss · mechanics and creature AI playtest

## Build and setup

December 2, 2026. Codex ran the scripted comparisons in the primary worktree on `codex/mechanics-ai`, starting from the reviewed PR #3 merge, `08d7f86`. Five pre-existing untracked skill paths and the two Claude worktrees were preserved. Claude confirmed the trench interface in the original chat. The six convex rock shapes in merged main match `21e7142`; the vessel, sonar and creature use exterior layer 1. Claude's follow-up, `8bcabbd`, adds the seven remaining shelf-rock hulls on the same layer. All 13 visible trench rocks now collide and provide local cover.

Godot `4.7.2.stable.official.ed1daf0bf` on Windows build `26300`, 60 physics ticks/s, Jolt. The rendered capture scripts used Forward+ with D3D12 at 1152 × 648 on an NVIDIA GeForce RTX 3060 Ti. Scripted input used detents and keyboard events. There was no random seed override or player-facing debug overlay. Headless checks and the rendered capture scripts used dummy audio. Real-time FPS, monitor brightness, mouse comfort, and listening settings are pending a human run.

## Changed paths

- Seated mouse look and shared tuning in `project.godot`, `scenes/sub/cabin.gd` and `resources/prototype_tuning.gd`.
- Vessel handling, charge, pings, cue rendering and impact audio in `scenes/sub/vessel.gd`, `dive_battery.gd`, `sonar.gd`, `sonar_display.gd` and `sub_audio.gd`.
- Patrol and blackout in `scenes/creature/Creature.tscn`, `scenes/creature/creature.gd` and `scenes/dive/dive.gd`.
- Checks in `tests/mechanics_check.gd` and its UID, `tests/prototype_smoke.gd` and `tests/slice_check.gd`.
- Remaining shelf-rock collision and route checks in `scenes/trench/Trench.tscn` and `scenes/trench/rock_check.gd`.
- Launch and playtest instructions in `README.md`, `docs/PROTOTYPE_PLAN.md`, `docs/PLAYTEST.md` and this report.

## Commands

Run from the project root with `$godot` set to the Godot 4.7.2 console executable.

```powershell
& $godot --headless --path . --import
& $godot --headless --path . --quit-after 120
& $godot --headless --path . --fixed-fps 60 --script res://tests/prototype_smoke.gd
& $godot --headless --path . --fixed-fps 60 --script res://tests/slice_check.gd
& $godot --headless --path . --fixed-fps 60 --script res://tests/mechanics_check.gd
& $godot --headless --path . --fixed-fps 60 --script res://scenes/trench/rock_check.gd
& $godot --headless --path . --script res://scenes/wreck/wreck_check.gd
& $godot --path . --fixed-fps 60 --audio-driver Dummy --disable-render-loop --resolution 1152x648 --script res://tests/mechanics_check.gd -- --presentation-only --capture-dir .godot/mechanics-captures
& $godot --path . --fixed-fps 60 --audio-driver Dummy --disable-render-loop --resolution 1152x648 --script res://tests/slice_check.gd -- --power-only --capture-dir .godot/mechanics-captures
```

Headless and rendered logs are under the ignored `.godot/` directory with names matching `mechanics-*-final.log`. The first patrol comparison is in `mechanics-ai-before.log`. Captures are in `mechanics-captures/`. The PR follow-up logs use `pr-finish-*.log`. Its rendered control and cruise captures are in `pr-finish-captures/`.

## Automated results

| Check | Status and evidence |
| --- | --- |
| Import and launch | Passed, exit 0. Import logged a Windows safe-save diagnostic. The project loaded and the 120-frame launch completed. |
| Prototype and slice regressions | Passed, exit 0. Default mouse look while steering, Directional aim and release, Full Sweep with RMB held, recapture, and seated blackout look. The slice also checks sonar timing, quiet survey and 64.76 CU recovery, cover and both blackout fixtures. |
| Mechanics and AI comparison | Passed, exit 0. Four signed stopping runs, terrain event counts and camera offsets, both charge budgets and normal-spawn encounter comparison. |
| Wreck and trench | Passed, exit 0. All 13 rocks block rays from above and at floor height. Swept collision, four clear route corridors and a floor-level reachability comparison passed, alongside the wreck plate and cover checks. |
| Forward+/D3D12 captures | Passed, exit 0. The amber cue was distinct on the large scope in `normal-dive-contact.png`. Both full-dark frames contain only black pixels. Accelerated runs reported a recoverable Jolt job warning. The rendered blackout harness also reported a Godot WAV playback reference still live at exit with dummy audio. |

## Handling

The seated camera responds to the mouse by default and retains its angle relative to the cabin. A/D still steers. Holding RMB with powered Directional sonar temporarily freezes the view for aim, and releasing it resumes mouse look at the same angle. Seated mouse look also works during blackout.

Detents retain their steady speeds of 1.5 / 4 / 7 m/s along the hull and 0.8 / 2 / 3.5 m/s vertically, in either direction. Boost is 11 m/s ahead. Signed thrust balances water drag at each of those speeds. Horizontal/vertical effective masses are 10,000/14,000 kg, with linear drag coefficients of 12,500/18,900 N per m/s and quadratic coefficients of 1,000/3,150 N per (m/s)². Neutral trim settles and captures depth inside the existing 0.1 m/s deadband. The unpowered vessel continues to drift and sinks toward 1.5 m/s in open water.

The scripted cruise reached 475 m in 233.98 s from 8 m. The stop comparisons used matched initial speeds, flat heading, open water and a 0.10 m/s threshold along the original direction. Opposite thrust used the half detent.

| Axis and starting speed | Space/coast time and travel | Opposite half thrust time and travel |
| --- | ---: | ---: |
| Ahead and astern, 4 m/s each | 2.717 s / 2.629 m | 0.417 s / 0.720 m |
| Descent and ascent, 2 m/s each | 2.000 s / 1.170 m | 0.367 s / 0.328 m |

## Hull impacts

Firm impacts use a 1.35 m/s closing threshold on floor-like faces and 2.5 m/s on walls. Camera kick and impact sound scale with closing speed. A contact stays latched until the hull clears the collider shape. The scripted floor and wall routes each produced one impact while driven into the surface and one after backing clear and striking again. The first floor hit was 2.00 m/s and the first wall hit 3.88 m/s. Slow wall thrust produced a separate single scrape. The scripted camera kicked up 0.072 m at the first floor hit and back 0.140 m at the first head-on wall hit. Rendered frames show the cockpit at both peaks.

## Battery and exploration

The capacity is 100 charge units. Base draw fell from 1.5 to 0.9 CU/min. Slow/half/full thrust per axis remains 2/4/7 CU/min, boost is 24 CU/min, headlight is 3 CU/min, and powered sonar is 1 CU/min. A Directional pulse costs 0.65 CU (previously 1), and Full Sweep costs 1.10 CU (previously 4). Automatic cadence remains six seconds.

| Automatic Full Sweep, lamp off | Simulation time | Depth | Charge | Sweeps |
| --- | ---: | ---: | ---: | ---: |
| Fresh spawn | 0 s | 8 m | 100.00 CU | 0 |
| Select half-up at approach gate | 234.10 s | 475.00 m | 34.08 CU | 39 |
| Power loss during climb | 356.97 s | 231.39 m | 0.00 CU | 59 |

The vessel covered 52.2% of the distance from the gate to the 8 m spawn depth. The measurement turned directly at the gate and kept the headlight off. It did not require entering the survey return zone.

The second run descended quietly, settled at 485.18 m and stayed on the shelf for 30 minutes. Each minute used 6 s of slow thrust, alternating ahead and astern, and 6 s of headlight at the same time. It coasted or hovered for the other 54 s. Once every five minutes, it powered Manual Directional sonar for one 6 s interval and fired one downward ping. No boost was used. It climbed at half-up with the headlight and sonar off.

| Low-draw profile | Charge |
| --- | ---: |
| Fresh spawn | 100.00 CU |
| Arrive and settle | 80.48 CU |
| 5 min | 72.73 CU |
| 10 min | 64.98 CU |
| 15 min | 57.23 CU |
| 20 min | 49.48 CU |
| 25 min | 41.73 CU |
| 30 min | 33.98 CU |
| Reach 8 m under power | 14.45 CU |

The crew can already fly this profile using the existing controls. Whether a future low-power mode permits movement remains a design decision.

## Blackout

The ship lights and CRT cut at zero charge. The existing oxygen clock still resolves the dive 50 s after power loss. It has no player-visible timer. The viewport stays clear of the vision fade for 18 s, then darkens smoothly and reaches full black at 47 s, even with the torch lit. Both shelf and drop fixtures passed standing, torch pickup, the gradual fade, a fully black view before the outcome, and a fresh restart via Enter. The shelf settled at 498.61 m and the drop ended midwater at 578.06 m.

## Creature and cover

The original patrol center was `(-128, -514, -126)`. With the tuned battery, the baseline run transmitted 51 sweeps and zero came within the 160 m hearing range. The quiet hull never came within 173.78 m of the creature on that route. The failure was at acoustic reach. The revised patrol starts on the shelf at `(-112, -488, 32)` with the same hearing ranges, confidence thresholds and six-second pulse cadence. Early investigation stays within 16 m above the patrol center. Close shadowing uses the existing flank and physical probe behavior. An unoccluded wave crossing queues a two-way creature return as an amber diamond on the CRT, separate from the sparse static terrain samples.

| Normal spawn, same dark route | Emitted / heard | Closest hull-to-creature origin | Close scope returns under 45 m | Hull probes |
| --- | ---: | ---: | ---: | ---: |
| Quiet | 0 / 0 | 41.47 m | 0 | 0 |
| Automatic Full Sweep | 51 / 23 | 7.15 m | 16 | 2 |

The first heard pulse was #29. At 198.28 s the creature began investigating at 104.21 m separation. The first close CRT return arrived at 216.18 s at 33.13 m, followed by shadowing at 217.78 s. Wreck fixtures separately exercise a physical boost behind the cover stack and verify that an occluded stale cue produces a search around the remembered location. All 13 rocks block exterior rays. Contact runs stopped or deflected the hull, and the scripted descent, approach, return and drop-lip corridors are clear. The smaller shelf rocks provide cover close to the floor. How often the player gets a visual glimpse remains open.

## F5 routes and human observations

The editor F5 opening displayed the walking cabin at 8 m. The embedded run did not accept mouse recapture through Windows input automation. Human checks are **Not run**. For a manual control check, look around with the mouse as you steer using A/D, then hold and release RMB with Directional sonar powered. The rendered captures and camera offsets cover presentation at specific frames. Real-time impact feel, blackout pacing, audio and encounter readability still need play.

1. **Handling and floor hit.** Press F5 with no run arguments. Sit with F and tap Ctrl twice. In open water, compare Space with stepping through neutral to half-up using four Shift taps. Compare ahead and reverse similarly. For the landing, keep half-down past the 475 m gate toward the floor around 498.6 m. Leave half-down latched after contact, then clear the floor with trim and land again. Judge vertical kick, sustained silence and the second hit. Hold R through Space once and verify that boost returns only after releasing and pressing R again.
2. **Wall direction and scrape.** On a fresh run, hover near 475 m and turn east with D until facing the wall. Use slow ahead in one approach and half ahead in a separate approach. Hold thrust against it, back clear, and make contact again. Judge kick direction, distinction from the floor jolt, audio and cockpit comfort.
3. **Automatic and quiet encounter.** Run twice from F5. Keep the first dive dark with sonar off. For the second, from the normal spawn enable sonar with P, select Automatic with M and Full Sweep with C. At 475 m press Space, let the sub settle, take slow ahead toward the wreck, and stop with the wreck still ahead. Compare the amber return, any hull knock or glimpse, and the escape behind wreck cover with sonar and headlight off.
4. **Shelf rock contact.** On a fresh dive, continue at half-down until the hull rests at about 498.6 m. Press Space, turn right about 24�, switch on the headlight, and tap W twice. Expect the visible rock ahead to deflect or stop the sub after roughly 11 s.
5. **Blackout pacing.** Launch each fixture with `& $godot --path . -- --scenario blackout_shelf` or `blackout_drop`, or supply the matching arguments in the editor's run settings and press F5. Once power cuts, stand with F, take the torch with E beside the seat, switch it on with T and walk. Observe the dark interval, gradual fade with the torch still on, outcome and restart. Listen on headphones and compare resting on the shelf with sinking in the drop.

## Export

Windows x64 preset present. `& $godot --headless --path . --export-release "Windows x64" ".godot/Journey-mechanics.exe"` exited 1. Export was blocked by missing `windows_debug_x86_64.exe` and `windows_release_x86_64.exe` under the active Godot `export_templates/4.7.2.stable/` directory. The repeat attempt reports the same blocker in `pr-finish-export.log`. Packaged launch and playback remain pending.
