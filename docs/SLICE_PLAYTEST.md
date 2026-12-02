# First playable slice · verification

Baseline `50a824c` on `codex/milestone-1-prototype`. Reviewed and integrated the Claude wreck and trench handoff from `4096c1b`. The dive still instances the wreck at `(-60, -496, 0)`. `Wreck/SurveyPlate` remains the survey marker, and Claude's static layer-1 collision now drives vessel contact, sonar obstruction and creature cover. The supplied wreck and rock checks ran against the integrated scenes. The placeholder creature and procedural audio are original to this project. No separate audio handoff was present in the inspected branches.

Engine `4.7.2.stable.official.ed1daf0bf`, Windows, Jolt, scripted keyboard input at 60 physics ticks/s. The rendered run used Forward+/D3D12, NVIDIA GeForce RTX 3060 Ti and a 1152 × 648 window. Main-route motion was integrated through the normal scene. The test pilot sets heading and detents for some legs to make the route repeatable. Sensor and collision tests set initial poses in the same scene. Human assessment at real speed remains open.

## Run the checks

```powershell
& $godot --headless --path . --import
& $godot --headless --path . --quit-after 120
& $godot --headless --path . --fixed-fps 60 --script res://tests/prototype_smoke.gd
& $godot --headless --path . --fixed-fps 60 --script res://tests/slice_check.gd
& $godot --headless --path . --script res://scenes/wreck/wreck_check.gd
& $godot --headless --path . --script res://scenes/trench/rock_check.gd
```

For rendered evidence, run the slice script without `--headless` and add `--disable-render-loop --resolution 1152x648` before the script option and `-- --capture-dir <absolute-folder>` after it. To isolate behavior checks, use `-- --creature-only` or `-- --power-only`. Follow [PLAYTEST.md](PLAYTEST.md) for the interactive comparison procedures and debug launch scenarios.

## Observed results

| Milestone | Evidence |
| --- | --- |
| 2 · survey and navigation | Fresh launch started at 8 m and reached 475.02 m in 234.45 s from the cruise command. The route crossed above the wreck, entered the drop below 506 m, returned to the shelf, acquired the visible K-07 plate with a 3 s hold, and recovered the survey with 59.41 CU remaining. Wall contact emitted scrape at 0.85 m/s and impact at 4.42 m/s in the final headless run. Holding thrust against the wall caused no repeated impact. |
| 2 · sonar | No pulses while Off or while idling in Manual. Held Q and keyboard echo gave one transmission. Downward Directional hit the shelf and Full Sweep produced echoes. The 0.8 s override produced automatic transmissions at 9.600 and 10.400 s across a coverage change. Switching on a due tick produced no duplicate pulse; Off preserved existing returns until fade and blocked late returns and scheduled/manual shots. The default 6 s interval also appeared in the depletion trace. |
| 3 · sensing and escape | Directional miss produced no hearing event. Repeated hits raised confidence. A heard Full Sweep retained its emission origin as the vessel moved, and both automatic coverages reached the listener under matched conditions. Sprint increased hum and wake and returned to the prior detent on release. All-stop held boost off until release. A physical sprint and coast took the vessel out of sight behind a wreck cover stack. The creature veered from direct headlight, made one actual hull probe in the fixture, and entered search for a remembered location after losing cues behind real wreck geometry. |
| 4 · power and restart | Powered all-stop held depth after coasting. Insufficient charge rejected either trigger. A regular launch exhausted the battery after 21 automatic full sweeps plus propulsion and instruments, at 151.80 s and 299.93 m. Controls and CRT shut down, but the player could stand, pick up the independent torch and reach the oxygen ending. The shelf fixture settled at 498.61 m; the drop fixture ended while sinking at 578.06 m. Restart restored the surface opening and fresh dive state. |

Evidence files in this checkout are under ignored `.godot/`. The main logs are `m2-check.log`, `m3-creature.log`, `m4-power.log`, `slice-final.log`, `slice-render.log`, `slice-wreck.log` and `slice-trench.log`. Captures under `.godot/slice-captures/` include the sonar scope, headlit plate, creature fixture, both endings and both torch setups. Scripted screenshots show the plate and status text legibly at the tested resolution. The editor emitted a Windows safe-save diagnostic in the managed environment. One accelerated rendered run emitted a Jolt job-queue warning and continued.

## Human playtest checklist

- [ ] Start a fresh dive without a preset. Judge surface scale, the long sparse descent and the shelf reveal.
- [ ] Compare the in-world CRT and enlarged scope at your window size. Check the signed depth labels, coverage and firing-state readability.
- [ ] Walk, sit and stand while the hull moves. Judge steering, freelook, impact comfort and native focus handling.
- [ ] Compare a quiet survey against a sustained sonar encounter. Judge whether the beam, probe and loss of contact are understandable in play.
- [ ] Run both blackout presets in headphones. Judge torch pickup in darkness, hull sound and breathing levels, the fade to silence, and restart.

## Implementation limits

The creature uses local ray-based avoidance and bounded observations. The escape check isolates occlusion, state transitions and sprint motion with reproducible poses; a sustained human chase around the wreck is still a manual test. The scope enlarges a copy of the cabin CRT while active. Battery and oxygen use HUD readouts, and the ending uses a procedural audio bed. The survey is a single plate and return marker. Story, combat and deeper regions remain outside the slice.

## Release export

`export_presets.cfg` provides the Windows x64 preset. Attempted `--export-release 'Windows x64' '.\\builds\\Journey to the Abyss.exe'` with Godot 4.7.2. It exited 1 because both `windows_debug_x86_64.exe` and `windows_release_x86_64.exe` were missing under `Godot/export_templates/4.7.2.stable/`. The standard user template directory also had no entries. No executable was produced. See local `.godot/slice-export.log`.
