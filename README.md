# Journey to the Abyss

A first-person submarine horror prototype for Windows. Start at 8 m, descend to the first trench shelf, survey the K-07 wreck and return to the recovery marker. Thrust, light and sonar share one battery. If power fails, the sub keeps sinking and you can leave the seat and use the independent torch.

## Launch

Open `project.godot` in Godot 4.7.2 and press **F5**. To check the full route as a current scene, open `scenes/dive/Dive.tscn` and press **F6**. Open `scenes/sub/Submarine.tscn` and press **F6** for the standalone cabin and piloting scene.

From PowerShell at the project root, set `$godot` to your Godot console executable and run `& $godot --path .`.

## Expedition blockout

The larger connected map is a separate scene; **F5** still runs the slice above. Open `scenes/expedition/Expedition.tscn` and press **F6**, or run `& $godot --path . res://scenes/expedition/Expedition.tscn`. Piloting controls match the table below, plus **N** for charts and **E** to interact. Debug builds jump with **F1–F7** (surface, shelf, cliff, wreck, passage, forest, base), or append `-- --start cliff`. See the [layout](docs/EXPEDITION_BLOCKOUT.md) and [playtest record](docs/EXPEDITION_PLAYTEST.md).

## Open world

Open `scenes/world/OpenWorld.tscn` and press **F6** for the reef-to-base trial. Press **N** for the survey chart and **B** for the live map in debug builds. See the [launch commands and playtest routes](docs/OPEN_WORLD_TRIAL.md) and the [original blockout notes](docs/OPEN_WORLD.md).

## Controls

| Context | Inputs |
| --- | --- |
| Walking | **WASD** moves. **Mouse** looks. **F** sits when near the seat. |
| Seated | Tap **W/S** to step ahead/astern and **Shift/Ctrl** to step up/down. Throttle settings stay latched on release. Hold **A/D** to steer and move the **mouse** to look around independently. **F** stands and leaves both throttles active. |
| All-stop | **Space** clears both throttles when seated or near the controls. The sub coasts before settling. |
| Ship systems | **H** toggles the headlight. **P** powers sonar, **M** selects Manual or Automatic, and **C** selects Directional or Full Sweep. Hold **right mouse** and move to aim the cone. Tap **Q** once per Manual pulse. Hold **R** to boost. |
| Survey | While seated, settle within 12 m and face the K-07 plate. Hold **E** for three seconds when prompted. Follow the return cue and stop in range of the blinking marker. |
| Blackout | **F** leaves the seat. Near the clip beside it, **E** picks up the torch and **T** toggles it. Use **Enter** or **Restart dive** after either outcome. |
| Mouse capture | **Esc** releases the mouse. Click the game window to recapture. |

For the standard route, sit with **F**, tap **Ctrl** twice, and leave forward thrust neutral. Use the mouse to look up at the surface, and look back up as you sink. Switch on the headlight in the dark and watch the depth gauge. Near **475 m**, press **Space**, or trim to slow down and stop when the headlight catches rock. Trim to about **485 m** and use slow ahead near the plate. Switch on the headlight within range. After recording, ascend to **455 m** and follow the return cue. To see the drop, hold around **475 m** and pass above the wreck toward the far shelf edge before trimming deeper. The descent takes about four minutes.

To reproduce a battery failure in open water, enable Automatic Full Sweep at the surface. Descend to 475 m at half-down, then select half-up and leave sonar running. After power cuts, the torch works independently and vision gradually fades. For repeatable debug setups, append `-- --scenario encounter`, `-- --scenario blackout_shelf`, or `-- --scenario blackout_drop` to the CLI launch. The Windows x64 export preset targets `builds/Journey to the Abyss.exe` and requires matching Godot export templates.

See the [mechanics and AI milestone](docs/MECHANICS_PLAYTEST.md), the [shared playtest procedure](docs/PLAYTEST.md), [slice verification and remaining human checks](docs/SLICE_PLAYTEST.md), [first-descent pacing](docs/DESCENT_PACING.md), and [Milestone 1 handoff](docs/MILESTONE_1.md).
