# Journey to the Abyss · shared playtest procedure

Use this procedure for agent checks and human playtests. The [prototype plan](PROTOTYPE_PLAN.md) owns design, bindings, tuning, placement and acceptance. Commands that reference a main scene, harness, debug fixtures or export preset become usable once the corresponding milestone adds them. On the documentation baseline, report those checks as pending implementation.

## Set up and record the build

1. From the repository root, record `git status --short --branch`, `git rev-parse HEAD`, worktree, milestone and any relevant local changes. Use the same revision for comparisons and record all overrides to `PrototypeTuning.tres` or scene markers.
2. Record full Godot version, Windows version, renderer/driver, GPU, resolution, window/fullscreen, frame cap or observed FPS, audio output and volume, brightness/gamma, input device, layout and mouse sensitivity. Record the scenario/seed and whether any HUD traces or debug overrides were enabled. For mood and readability runs disable in-world debug aids. Use a repeatable listening setup and an ordinary display setting when assessing contrast.
3. Use the available Godot MCP for inspection. For command-line checks, use a console build and set `$godot` locally to its path or command name. Start each route with a fresh dive. Use the proposed deterministic fixtures where specified. If a required scene or fixture is absent, record the route as pending and run available checks.

```powershell
& $godot --version
& $godot --headless --path . --import
& $godot --headless --path . --quit-after 120
& $godot --headless --path . --quit-after 120 res://scenes/dive/Dive.tscn
& $godot --headless --path . --script res://tests/prototype_smoke.gd
& $godot --headless --path . --fixed-fps 60 --script res://tests/slice_check.gd
& $godot --headless --path . --fixed-fps 60 --script res://tests/mechanics_check.gd
& $godot --path . res://scenes/dive/Dive.tscn
```

Run import before the smoke checks. Record exit codes and inspect stdout/stderr for parse, load, physics and startup errors. `--quit-after` is a launch smoke check. The script is the planned assertion harness and should exit nonzero on failures. A headless run uses a dummy audio driver and gives no visible judgement of rendering or comfort. For the rendered pass, confirm that Windows uses the intended Forward+/D3D12 setup in the startup log or editor and record observed deviations.

## Reproducible routes

Use the original trench slice for the routes below. The project now opens the reef-to-base trial by default. See the [open-world playtest guide](OPEN_WORLD_TRIAL.md) for that route.

| Route | Procedure | Expected observations and evidence |
| --- | --- | --- |
| Surface and cruise · M1+ | Start fresh. Walk around the cabin, sit with F, and use the mouse to look through the viewport up then down. Tap Ctrl twice from neutral. Keep W/S neutral. Time from the half-down selection to depth 475 m. Repeat with a neutral interval and a short ascent, then resume. | Near surface and emptiness below are legible. Depth increases while released controls remain latched. First run reaches gate around 240 ± 15 s. Save start and gate timestamp, depths and actual/requested velocity. Note when the surface ceases to serve as a visual reference. |
| Moving cabin and conflicts · M1+ | While descending, stand, walk a circuit, look around and sit while the sub moves. Press Space mid-descent while seated, then try yaw, opposing keys, reverse and ascent. Look around while holding A to steer. Hold A through a powered Directional RMB aim and release RMB, then release and press A again. Check a held throttle key across seat changes, the blocked exit fixture, focus loss and recapture. When boost exists, use Space with R held, then release and press again. | Cabin stays aligned. Detents persist across seat changes and stop on Space. Motion settles gently. Mouse capture, contextual keys and start/stop precedence follow the plan. Log physical mode, both requests, actual velocity, yaw and active camera. Note view clipping, jumps or discomfort separately. |
| Quiet survey and return · M2+ | Cruise to the gate with headlight and sonar Off. For the one-pulse variant, power on with P, confirm Manual and Directional, aim down with RMB, tap Q once, and switch Off after reading the return. Hover, use H near the shelf, trim to plate depth at 485 m, advance slowly toward the plate and stop. Hold E with plate clearly visible. Approach the lip behind the wreck and look down, then turn back along the shelf and ascend to the blinking marker at 455 m. Enter and settle. Repeat an attempt with plate occluded, then enter the marker without recording a survey. | Plate is readable with deliberate positioning and the recorder confirms only a valid hold. The lip is recognizable as a deeper route. Only a completed survey followed by powered marker dwell wins. In M3+, record any cue, close contact or successful quiet passage. In M4, record charge at gate, inspection and win. |
| Sonar firing and power · M2+ | At the shelf, run the timing and switch checks below while seated. Pilot between automatic pulses. Switch Off once with marks visible and a return pending. | Both modes work with both coverages. Timing, no-repeat and transition checks match the plan. Previous marks fade while Off and late returns do not appear. Save input and emission timestamps and CRT screenshots. |
| Echo and collision comparison · M2+ | Use C to select Directional. Aim up and down with RMB and compare a pulse into open water with one at a known solid. Switch to Full Sweep while moving and compare two snapshots. Try slow contact on the wreck in one run and a deliberate hard terrain impact in another. | Sparse returns show measured bearing, range and depth offsets, stay in their pulse frame and fade. Solids mask returns behind them. Slow scrape and hard jolt are distinct. Save CRT screenshots, echo timing/mask evidence and contact source/speed. |
| Creature cue comparisons · M3+ | Run the quiet route first. Then use fresh instances of the debug `encounter` fixture to compare Manual and Passive (Automatic) at matched emission pose and aim. In each mode test a Directional miss, then repeated Directional hits, then a Full Sweep followed by steady motion. Use deterministic pose and test timing in the harness and re-aim between automatic pulses during rendered play. On separate runs, allow a slow, dark approach and test a pass with direct light. For escape, boost past the wreck, cut the beam, switch sonar Off, and all-stop or turn quietly behind cover. | Both firing modes produce the same creature cue for matching coverage and conditions. A miss produces no cue. Repeated hits build confidence, and every heard full sweep gives the emission position even as the sub moves on. The creature moves toward evidence, veers from direct light and can bump once if the flank is clear. After losing cues it searches the last plausible site. Save pulse IDs, firing mode, coverage, emission pose, hearing and state timeline, and player observations. |
| Power spend · M4 | Run a normal survey and record charge at start, descent gate, survey and return. Compare the tuning ledger with observed loads and route time. On fresh runs compare matched Manual and automatic pulses, and exercise a minute of automatic Full Sweep or extended R. Test low charge and insufficient-charge attempts in both firing modes in the harness. | Gauge low-charge sector is visible. Each transmitted pulse costs the same for matching coverage. Rejected attempts produce no debit, echo or cue. Save per-load charge totals and route timings. |
| Shelf and drop blackout · M4 | Launch each fixture below separately. Allow charge to fall naturally to zero. While drifting and sinking, leave the seat, look for the clip beside it, pick up with E and toggle T. Walk or reseat before oxygen ends. Observe the outcome and restart with Enter or the button. | Powered thrust, headlight and CRT cut together. Forward drift decays. Shelf motion settles on terrain, and the drop can finish midwater. Cabin feet and torch remain usable. Vision starts fading after 18 s, reaches black at 47 s even with the torch on, and stays black until the 50 s outcome. Audio falls toward silence and restart restores the opening. Save charge/depth/speed/oxygen timestamps and a visible or written account of both runs. |

Debug fixture invocations. With the encounter fixture, save its spawn transforms and cue setup alongside results. The normal release start always uses the near-surface spawn.

```powershell
& $godot --path . -- --scenario encounter
& $godot --path . -- --scenario blackout_shelf
& $godot --path . -- --scenario blackout_drop
```

### Sonar timing and switch checks

Record P, M, C and Q input edges, simulation timestamps, firing mode, coverage, emission ID, and CRT arrivals. Use the harness to align inputs with exact deadlines and compare timestamps within one physics tick. Repeat the cadence check with an interval override.

1. Power on with P in Manual. Wait longer than an automatic interval, then press and hold Q across another interval. Expect silence until the press, exactly one transmission while held, and one more only after release and a fresh press. Repeat after choosing the other coverage with C.
2. Press M to select Passive (Automatic). Pilot without touching Q. Expect the first pulse after one full configured interval and subsequent pulses at that interval. Press Q and confirm it adds no pulse. Change coverage with C between deadlines and confirm that the next pulse uses it on the same schedule.
3. Switch to Manual on the tick an automatic pulse is due while pressing or holding Q. Expect no pulse on the switch tick and no queued or held-key pulse afterwards. Release and press Q to fire once. Switch back and verify the fresh automatic schedule starts with a full interval and emits no immediate pulse.
4. Switch Off during Passive (Automatic), including on a due tick in the harness. Press Q while Off with each firing mode selected and wait beyond the old deadline. Expect zero new emissions. Allow existing marks to fade and confirm pending late echoes do not add marks. Power back on and confirm transmission follows the selected firing mode and a fresh automatic deadline if applicable.

## Manual-only observations

Judge the water surface, the scale and pacing of the long descent, the narrow beam and wreck silhouette, analogue gauge and CRT readability, the clarity of controls and survey prompts, and comfort during walking, turning and impacts. Listen for the difference between thruster hum, terrain scrape, creature bump, breathing and silence. Judge whether the creature appears to move and search believably and whether the cabin stays visibly coherent during blackout. Use a separate outcome/restart check in the exported executable when one exists. State which observations came from a person in rendered play.

The [mechanics and AI playtest](MECHANICS_PLAYTEST.md) records the current tuning, measurements and F5 routes. The [slice verification record](SLICE_PLAYTEST.md) records the previous build.

## Windows export

Once `export_presets.cfg` defines the `Windows x64` release preset and version-matched export templates are installed, prepare a local output directory and run the following command. Keep local builds out of the source commit unless the release process explicitly includes them.

```powershell
New-Item -ItemType Directory -Force -Path .\builds | Out-Null
& $godot --headless --path . --export-release 'Windows x64' '.\builds\Journey to the Abyss.exe'
```

Check that the executable and any accompanying data files exist, then launch the packaged build and record a Windows smoke test. For a blocked export, save the exact command, full diagnostic, engine version, preset status and expected template location. At the documentation baseline there is no preset and `%APPDATA%\Godot\export_templates` is empty. No export was attempted. Install official templates matching the verified build when preparing the release, or document the exact missing release template the engine reports at that point.

## Report format

Save logs and captures with stable paths or links in the milestone handoff. Keep automated results and human observations in separate sections. Mark each check Passed, Failed, Blocked or Not run with evidence or a reason.

```text
Milestone / date / tester
Branch, commit, worktree and local changes
Engine, Windows, renderer/driver, GPU and display/audio/input settings
Route or command, scenario/seed, debug settings and tuning/marker overrides
Automated results (status, exit code, assertion/output and log link)
Rendered human observations (status, timestamps/positions, expected vs observed, evidence)
Key measurements (timing, depth, charge, contacts, oxygen, as applicable)
Export status (preset, templates, artifact or exact blocker)
Unresolved issues and reproduction steps
```
