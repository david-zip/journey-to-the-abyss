# Wreck scene notes

## Instancing

Unchanged from Milestone 1: `Dive.tscn` instances `res://scenes/wreck/Wreck.tscn` at `(-60, -496, 0)` with identity rotation. The shelf floor is wreck-local `y = -4`.

## Exposed to integration

| Node | Meaning |
| --- | --- |
| `Wreck/SurveyPlate` (`Marker3D`) | Local `(4.5, 11, 1.68)`, world `(-55.5, -485, 1.68)`. Local +Z is the outward normal. |
| `Wreck/Hull`, `SternSection`, `BowSection`, `Debris`, `Cover` (`StaticBody3D`) | Collision and future sonar/perception blockers. Layer 1, mask 0. |

No groups, signals or scripts. `PlateDetail` is visual only; its collider is `Hull/PlateShape`.

## Cover (wreck-local x, z)

- Midsection and sail separate the +Z approach side from the drop side.
- Rock stacks: west `(-34, 15)` and `(-39, 6)`, drop side `(-21, -22)`, `(-12, -24)` and `(18, -23)`, east `(32, 15)` and `(39, 5)`.
- The bow break near `x = 16` passes the sub along Z with under 1 m to spare per side at its tightest.

## Check

```powershell
& $godot --headless --path . --import
& $godot --headless --path . --script res://scenes/wreck/wreck_check.gd
& $godot --path . --script res://scenes/wreck/wreck_check.gd -- --capture-dir <absolute-folder>
```

The captures use a stand-in spotlight (28 m, 14°). Recheck readability once the sub has its headlight.

## Assets

Original Godot primitives, materials and text label authored for this repository by Claude Code. No third-party assets. "K-07" is a fictional designation.
