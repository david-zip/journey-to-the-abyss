# Journey to the Abyss

A first-person submarine horror prototype for Windows. Milestone 1 starts inside a small sub at 8 m and ends at a playable graybox approach to the trench shelf and wreck.

## Launch

Open `project.godot` in Godot 4.7.2 and press **F5**. To check the full route as a current scene, open `scenes/dive/Dive.tscn` and press **F6**. Open `scenes/sub/Submarine.tscn` and press **F6** for the standalone cabin and piloting scene.

From PowerShell at the project root, set `$godot` to your Godot console executable and run `& $godot --path .`.

## Controls

| Context | Inputs |
| --- | --- |
| Walking | **WASD** moves. **Mouse** looks. **F** sits when near the seat. |
| Seated | Tap **W/S** to step ahead/astern and **Shift/Ctrl** to step up/down. Throttle settings stay latched on release. Hold **A/D** to turn. Hold **Alt** and move the mouse to look without steering. **F** stands and leaves both throttles active. |
| All-stop | **Space** clears both throttles when seated or near the controls. The sub coasts before settling. |
| Mouse capture | **Esc** releases the mouse. Click the game window to recapture. |

For the standard route, sit with **F**, tap **Ctrl** twice, and leave the longitudinal lever neutral. Hold **Alt** and look up at the surface, then watch the depth gauge through open water. At **475 m**, press **Space** and look down toward the shelf. Use slow ahead to approach the wreck. The cruise takes about four minutes. Change `vertical_speeds.y` in `resources/PrototypeTuning.tres` to tune half-down speed.

See the [shared playtest procedure](docs/PLAYTEST.md) and [Milestone 1 evidence and wreck handoff](docs/MILESTONE_1.md).
