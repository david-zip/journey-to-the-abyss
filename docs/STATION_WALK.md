# Research-base walk test

5 December 2026 · `claude/station-walk`, from `codex/open-world-trial` at `604a43f` ·
Godot 4.7.2 · Windows

A standalone walk through a **compact trial base**, drawn to the owner's room list. It
replaces the 22-room layout **in this test only**. `world_base.gd` and the open world are
unchanged. The first walk of the 22-room base and its findings are in this file at commit
`28d97d9`.

## Baseline and interface

The interface is the "Station walk handoff" in [OPEN_WORLD_TRIAL.md](OPEN_WORLD_TRIAL.md):
Claude owns `scenes/station/` and walks against physics layer 1. That note names planning
baseline `d6fc32f`. This branch starts from `604a43f`; `world_base.gd`, `world_cave.gd` and
`scenes/expedition/` are identical between the two.

**Codex has not confirmed `604a43f`.** The integration chat was not reachable from this
session.

| File | What it holds |
| --- | --- |
| `station_layout.gd` | Rooms, corridors and which domes are glass: edit the plan here |
| `station_base.gd` | Builds it from `WorldBase`'s parts, with windows, domes and fittings |
| `station_grounds.gd` | Flora, left-behind gear and the excavation |
| `station_walk.gd`, `station_diver.gd`, `station_map.gd` | The scene, walker and floor plan |

The walker extends `DiverHarness` (2.1 m tall, eyes at 1.8 m, helmet lamp) with a lamp
switch and its own pace: 3.5 m/s dry, 2.8 m/s submerged (only outside so far). No running.
The **-** and **=** keys scale both speeds for trials.
It repeats the parent's movement step; a speed variable in `diver.gd` would remove the copy.

## Launch

This scene exists only in the station worktree. An editor opened on the main checkout
does not have it. In the editor, import the worktree's `project.godot`, open
`scenes/station/StationWalk.tscn` and press **F6**. The 3D view is empty until it runs.

```powershell
$godot = "$env:USERPROFILE\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
$walk = "$env:USERPROFILE\Documents\journey-to-the-abyss-station"
& $godot --headless --path $walk --import    # first time only
& $godot --path $walk res://scenes/station/StationWalk.tscn
```

| Key | Action |
| --- | --- |
| WASD, mouse | Walk and look. Esc frees the mouse. |
| F | Placeholder airlock hatch, in or out |
| T | Helmet lamp on or off |
| P | Station power off or on |
| [ and ] | Dim or brighten plant and window light |
| - and = | Walk slower or faster, in tenths |
| N | Floor plan with your position, north up |
| 1 / 2 / 0 | Route 1, route 2, free walk. Each restarts outside. |
| R, I | Restart outside; hide all text |
| J, Shift+J | Jump to the next or previous room (ends the timed run) |
| B | Shut the straight corridor from the airlock to the hub |
| M, L | Mark proposed places for later pieces; work lights |

## The compact base

12 rooms and 15 corridors, about 120 m by 105 m, on one floor. The 22-room shell was about
300 m by 190 m.

| Room | Across | Glass dome | Notes |
| --- | ---: | --- | --- |
| Airlock | 16 m | | Benches now clear of the hatch |
| Hub | 24 m | | A four-way crossing: airlock south, dining west, lab east, control north |
| Dining and galley | 30 m | yes | Tables, with the galley along the west wall |
| Sleeping quarters A and B | 16 m | | Off the dining room |
| Observatory | 28 m | yes, walls too | Seats facing out |
| Control room | 20 m | | Where both routes meet; stands in for the survey room |
| Main office | 18 m | yes | North end, three windows over the excavation |
| Science lab | 24 m | yes | Specimen tanks |
| Relic room | 24 m | yes | The black stone |
| Storage | 18 m | | |
| Generator room | 20 m | | |

The hub is the one room added to the owner's list, besides the airlock.

**Windows:** 85. Two or three per room, and the walkways glazed down both sides with a pane
about every 4 m. Every other walkway pane carries the shadow-casting beam that throws light
inside. Glass is solid on physics layer 1.

**Outside:** nine kinds of cavern flora (no hybrids), 22 pieces of left-behind gear, and the
excavation north of the office. Plants have no collision apart from giant mushrooms.

## Route to play (about 2 minutes)

Press **F** at the hatch, then **1**. The text names the next room.

| Leg | Walk |
| --- | --- |
| Out, living side | Airlock → storage → dining → observatory → control room |
| Office | → main office and back |
| Back, science side | Relic room → science lab → generator room → airlock |

Then detour to a sleeping quarter, and cross the hub once. Walk it again with **P** (power
off) and **T** (lamp off).

### What to judge

1. **Big but efficient.** Does any room feel too big or too cramped? Is any walk a chore?
2. **Connections.** From the hub with text hidden, can you pick the way you want?
3. **Lived in.** Do the quarters, galley and office feel used?
4. **Walkways.** Is the amount of glass right, and does the light read as coming from outside?
5. **Darkness.** Where do you stop or guess with power and lamp off?
6. **Pace.** Adjust with **-** and **=** until it feels right, and note the speeds shown top
   left. Does the water feel a bit heavier?

## Where later pieces could sit

Press **M** to see them. All are proposals.

| Piece | Room |
| --- | --- |
| Expedition log | Dining room, on the living-side route |
| Generator | Generator room, on the science-side route |
| Flooded compartment | Sleeping quarters B, a dead end, so flooding it costs no route |
| Temple chart | Main office, past the control room |

## Automated results

```powershell
& $godot --headless --path $walk --fixed-fps 60 --script res://scenes/station/station_check.gd
```

**77 passed, 0 failed**, exit 0: every room reachable, every doorway wide and high enough,
walks with the real walker along each route without snagging, both speeds, every window
glazed and solid, the observatory glass all round, the office view of the excavation, flora
and gear placed, and the keys. `world_check` passes 77. Headless runs sometimes print an
engine warning, `Jolt Physics job system exceeded the maximum number of jobs`.

| Route at 3.5 m/s, shortest path | Distance | Time |
| --- | ---: | ---: |
| Straight (airlock, hub, control) | 74 m | 0:21 |
| Living side (storage, dining, observatory, control) | 114 m | 0:33 |
| Science side (generator, lab, relic, control) | 118 m | 0:34 |
| Either full loop, with the office | 271 m | 1:18 |

The two sides share no room before the control room and are within 4 m of each other.

| Collision | Result |
| --- | --- |
| Floors | One level, no stairs; the walker stayed on the deck; largest doorway step 2 cm |
| Width and headroom | At least 3.80 m wide and 3.60 m high |

### Frame time

```powershell
& $godot --path $walk --resolution 2560x1440 --disable-vsync --script res://scenes/station/station_perf.gd
```

Forward+ / D3D12 12_0, RTX 3060 Ti, window 2560×1421, station power on, the real walker
walking all of loop 1: 52,913 frames over 113 s.

| Mean | 99th percentile | Worst | Frames over 16.7 ms |
| ---: | ---: | ---: | ---: |
| 2.14 ms (468 fps) | 3.87 ms | 8.94 ms | 0 |

Load hitches are not covered, nor is the power-off view or play with vsync on.

## Still to check by a person

- Everything under "What to judge".
- Mouse look, snags on furniture off the planned paths, and the toggle keys in play.
- Sound: the test has none.
- The base inside the cavern. This fixture has a flat seabed and no cave round it.
- An exported build.

## Open for integration

- Moving this plan into `world_base.gd` changes the open world and `world_check`'s base
  tests, which expect at least 20 rooms. Agree it with Codex first.
- No washroom, medical bay, garden or flooded wing is in the new list.

Left for later milestones: suit oxygen, airlock simulation, flooding, power, the chart
puzzle, the angler and finished art.
