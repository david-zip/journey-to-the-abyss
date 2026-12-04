# Expedition blockout · playtest record

2026-12-04. Branch `claude/expedition-blockout` on `main` at `ee32ed7` (PRs #1–#6 merged), main checkout, **uncommitted**. Godot 4.7.2.stable.official.ed1daf0bf, Windows 11 (26300), Forward+ / D3D12, RTX 3060 Ti, i5-10400F, 2560×1440 display at 59 Hz. Dimensions are in the [layout](EXPEDITION_BLOCKOUT.md).

## Changed paths

- New: `scenes/expedition/`, `tests/expedition_check.gd`, `tests/expedition_captures.gd`, `tests/expedition_perf.gd`, `docs/EXPEDITION_BLOCKOUT.md`, this record.
- Shared: `project.godot` (`chart_toggle` on N, physics layer 5 "Diver"), `scenes/dive/dive.gd` (water colouring is now a shared static function), `scenes/sub/vessel.gd` (compass heading; sonar displays redraw at 20 Hz), `scenes/sub/sonar_display.gd` (cheaper echo marks), `scenes/sub/sub_audio.gd` (mute), `docs/EXPEDITION_DESIGN.md` (upper shelf only), `README.md`.

The two sonar display changes also affect the F5 slice.

## Commands

```powershell
& $godot --path . res://scenes/expedition/Expedition.tscn                    # play
& $godot --path . res://scenes/expedition/Expedition.tscn -- --start cliff   # surface shelf cliff wreck passage forest base
& $godot --headless --path . --fixed-fps 60 --script res://tests/expedition_check.gd   # -- --only shelf|crossing|deep|station
& $godot --path . --audio-driver Dummy --resolution 2560x1440 --script res://tests/expedition_perf.gd
& $godot --path . --audio-driver Dummy --resolution 1152x648 --script res://tests/expedition_captures.gd -- --capture-dir <folder>
```

## Automated results

| Check | Result |
| --- | --- |
| Import; each of the seven debug starts launched rendered | Passed, no errors |
| `prototype_smoke` 33, `slice_check` 59, `mechanics_check` 17, `descent_check` 11, `rock_check` 63, `wreck_check` 20 | All passed (203, as on the baseline) |
| `expedition_check` 60: scene contract, larger-sub clearance, debug starts, area streaming, routes below | All passed |

## Routes, measured by autopilot

The autopilot knows every coordinate, so these show that routes fit and how long they take. They say nothing about whether a person can find them.

| Route | Measurement |
| --- | --- |
| Direct to the cliff | Arrival to Anvil 109 s, 423 m, 1 hull contact |
| Optional detour (arch, kelp, coral, chimneys, whale) | 415 s (6.9 min), 1,653 m, no contacts |
| Off course 135° / 225°, 3 min | 712 m from arrival, 27–47 m from two edges; nearest landmark about 410 m |
| Off course 100°, 3 min | Climbed over the east boulders, 96 m past the edge |
| Crossing, half speed, 341° | 133 s. Cliff beyond headlight range at 8 s, cavern first lit at 128 s: 119 s with neither (from ray geometry) |
| Crossing with Full Sweep | Last cliff return 50 s, first far-wall return 98 s: 48 s gap |
| Missed entrance, ±140 m | Far wall stops the hull and the pale seam is present |
| Mouth from the correct depth | Headlight misses it only at 18–20 m off the centre line |
| Wreck to forest, half ahead, full down | 526 s (8.8 min), 2 contacts |
| Mini-sub | Lamp first in clear view at 60 m, passed inside 30 m |
| Forest to base | Ridge lane 117 s, no contacts; east lane 126 s, 1 contact |
| Station hidden | Airlock out of sight from 16 of 16 directions at 110 m |
| Walks | Sub to airlock 32 s; crew corridor 29 s; service wing 33 s; back to sub 32 s |

## Performance

The wreck cavern was far too slow at first: mean 25 ms a frame, 99th percentile about 185 ms, about 220 frames over 16.7 ms in a 30 s leg. Enclosed water returns every sonar ray, and redrawing an antialiased circle per echo on both displays every physics tick took about 16 ms. Marks are now one shared texture, redrawn at 20 Hz on alternate ticks.

After the fix, with the denser kelp forest and area streaming, at 2560×1440 with vsync off, headlight on and Automatic Full Sweep, 8 s at each of the locations: **505–590 fps in the kelp** (about 730,000 triangles) and 718–894 fps elsewhere. Worst single frame 6.0 ms; none over 16.7 ms.

The whole map builds on load in about 2.6 s (shelf with kelp 1.9 s, deep forest 0.3 s, the rest under 50 ms each). The slowest area swap in the headless check took 3.7 ms.

Not profiled: the game launched from the editor with its debugger, weaker hardware, long sessions, and memory use, and a rendered flight through each area swap.

## Judged from rendered stills (agent, not a player)

- Shelf ripples, coral, arch, chimneys, anvil, whale fall and forked ridge read clearly. The kelp forest has long blades, gas bulbs and a visible lane against teal water, with the anchor visible through its clearing. Compared with the concept art it is lower in contrast and has no volumetric headlight shaft.
- Midway across, the window is black. At 26 m only a sliver of the cavern pillar shows; it is clear at 14 m.
- The south headwall and west slabs face away from the fill light and show only by headlight or sonar.

## Not verified

No person has flown or walked the blockout, and audio was not checked. Whether the biomes feel distinct, the crossing feels vast, the charts are enough to navigate by, and the forest atmosphere works all need a human run.

## Kelp forest and streaming

Landscape follows the concept art in `Pictures/Journey to the Abyss/Kelp Forest` (four images supplied by the project owner; used as reference only, not shipped). Creatures are a later pass. The forest's teal glow is local to it: the shelf stays at 320 m, so the bright sunlit variant was not used.

Areas are attached by the player's north-south position (`AreaStreamer.RANGES`). They are built once and kept in memory, so this saves drawing and physics work, not load time or memory.

## Open issues

1. The passage descent is long: about 9 minutes at full trim, about 12 at half.
2. Kelp, undergrowth and fronds have no collision or sonar return. The sub passes through them, and they are hidden inside the hull.
3. Shelf edges can be climbed over. The turn-back rule is still open.
4. Battery is effectively unlimited in this scene.

## Suggested human routes

1. **F6**, follow the chart (N) to the Anvil without detouring.
2. Restart, explore kelp, coral and sand for at least four minutes.
3. Steer about 135° for three minutes, then recover using only the chart.
4. From `--start cliff`, cross once with headlight only and once with sonar.
5. From `--start wreck`, take the old chart and reach the base.
6. From `--start base`, suit up, visit the survey room by both routes and return.
