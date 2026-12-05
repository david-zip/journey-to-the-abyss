# Research-base walk test

5 December 2026 · `claude/station-walk`, from `codex/open-world-trial` at `604a43f` ·
Godot 4.7.2 · Windows

A standalone walk through the built 22-room base at human scale. The layout is
`WorldBase`'s and the shared script is unchanged. `StationBase` extends it with trial
windows and a power-off look. That, the seabed slab, placeholder hatch, markers, barrier
and work lights are test fixtures in `scenes/station/`.

## Baseline and interface

The interface is the "Station walk handoff" in [OPEN_WORLD_TRIAL.md](OPEN_WORLD_TRIAL.md):
Claude owns `scenes/station/`, builds `WorldBase` with
`setup(Vector3.ZERO, Vector3(0, 0, 100))`, and walks against layer 1. That note names
planning baseline `d6fc32f`. This branch starts from `604a43f`; `world_base.gd`,
`world_cave.gd` and `scenes/expedition/` are identical between the two.

**Codex has not confirmed `604a43f`.** The integration chat was not reachable from this
session.

The walker is `DiverHarness` from `scenes/expedition/diver.gd`, reused as it is: 2.1 m
tall, 0.84 m wide, eyes at 1.8 m, 1.4 m/s, helmet lamp.
`StationDiver` extends it with a lamp switch and a slower 1.1 m/s where submerged (only
outside the station so far). There is no running. It repeats the parent's movement step; a speed variable
in `diver.gd` would remove the copy.

## Launch

This scene exists only in the station worktree. An editor opened on the main checkout
does not have it.

```powershell
$godot = "$env:USERPROFILE\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
$walk = "$env:USERPROFILE\Documents\journey-to-the-abyss-station"
& $godot --headless --path $walk --import    # first time only
& $godot --path $walk res://scenes/station/StationWalk.tscn
```

You start on the seabed south of the docking collar, facing it.

| Key | Action |
| --- | --- |
| WASD, mouse | Walk and look. Esc frees the mouse. |
| T | Helmet lamp on or off |
| N | Floor plan with your position and heading, north up. You can walk with it open. |
| F | Placeholder airlock hatch, in or out |
| P | Station power off or on |
| [ and ] | Dim or brighten plant and window light, in steps of 0.25 |
| 1 / 2 / 0 | Route 1, route 2, free walk. Each restarts outside. |
| R | Restart outside with a fresh clock |
| I | Hide all text, for judging wayfinding |
| J, Shift+J | Jump to the next or previous room (ends the timed run) |
| B | Shut the straight corridor from the airlock to the hub |
| M | Show the proposed places for later story pieces |
| L | Work lights, to inspect the layout and domes |

The clock starts at the hatch. The console prints each room as you enter it with the time
and distance, the survey room time, the return time and any frame over 25 ms (a missed refresh at 60 Hz).

## Route to play (about 7 minutes)

Press **1**. The text at the top left names the next room. Play it once with the text on,
then try it from memory with **I**.

| Leg | Walk | What is there |
| --- | --- | --- |
| In | Airlock → stores → kitchen → **dining hall** | Living area |
| Across | Hub → **wet lab** | Lab |
| Find | **Records and radio** | Stand-in survey room |
| Back | Wet lab → hub → workshop → **generator hall** → workshop → dive locker → airlock | Service side |

There is no room called a survey room. Records and radio stands in for it
(`StationWalk.SURVEY`).

Optional afterwards: from the survey room, the vault and specimen lab; from the hub, the
garden dome and breached wing; from the dining hall, the common room and crew quarters.

### What to judge

1. **Room size.** In the dining hall and a crew quarters, does it read as a room people
   used, or as a hall with furniture round the edge? Is the ceiling too far away to feel
   enclosed at 628 m down?
2. **How the wings connect.** Standing in the hub with text hidden, can you choose the
   door you want? After one loop, can you point back towards the airlock?
3. **Corridors.** Note the first corridor that feels like waiting. Does any one tell you
   where you are?
4. **Lived in.** Where, if anywhere, do you believe someone slept, ate or worked? What
   did you expect to see and miss?
5. **Pace.** Outside is 1.1 m/s, inside 1.4 m/s. Does the water feel heavy, and is the
   dry pace tolerable over these distances?
6. **Plan.** Judge wayfinding before opening it (**N**), then say whether the base needs a
   map. The darkness checks are below.

### Darkness (power off)

Press **P** to cut the station power, then **T** for the helmet lamp. Walk route 1 again.

- Can you get from the airlock to the survey room and back? Where do you stop or guess?
- Is it dark enough? Use **[** and **]** and note the value that feels right (shown top
  left), along with your screen brightness.
- Do the windows read as light from outside, and do you want to look through them?

## Windows and power-off preview

Built in the test only, as trial placements: 23 glazed openings with 1.0 m sills and
lintels at 2.7 m.

| Where | Windows |
| --- | --- |
| Dining hall, common room | Three wide ones each |
| Hub | Two, either side of the way to the airlock |
| Airlock | Two, either side of the hatch |
| Records and radio | One |
| Crew quarters A and B, director's room | One small port each |
| Corridors: airlock to hub, hub to garden, medical bay to breach | Three ports each, one side |

Outside each is a clump of placeholder growth (blue, amber or violet) and a shadow-casting
beam, so the frame shapes the patch of light on the floor. The beam stands in for light
seeping in; the growth alone would not light the room this way.

Power off hides the station lamps, lit panes and screens. Light then comes from the
windows, the garden, wet lab tanks and specimen jars, and the green growth in the vault and
breach. The indoor plant light is added by the test.

Seen in stills with power and helmet lamp off, at x1.00:

- **Readable:** dining hall, common room, airlock, wet lab and garden. Window light gives a
  direction to walk toward.
- **Nearly black:** the hub, with only two faint patches. It is already the hardest
  junction.
- **Black:** the kitchen and most corridor length. Rooms with no window or plant (kitchen,
  cold store, stores, dive locker, workshop, generator hall, washroom, medical bay,
  isolation ward) have nothing to see by. That includes the whole service side.
- The quarters port sits partly behind a bunk.

Getting around by plant and window light alone therefore needs more of one or the other
along the route. Adding them to the shared base is a change to `world_base.gd`, to agree
with Codex. The cavern round the real base will also change what each window shows.

## Automated results

```powershell
& $godot --headless --path $walk --fixed-fps 60 --script res://scenes/station/station_check.gd
```

**71 passed, 0 failed**, exit 0, including both walking speeds (1.1 m/s outside, 1.4 m/s inside), the
lamp switch, the plan, every window glazed and solid, and the power and light keys.
`world_check` still passes 77. One earlier run printed an engine warning, `Jolt Physics job
system exceeded the maximum number of jobs`, while the harness was sampling and walking
at unpaced headless speed. It did not appear in the rendered walk.

The check drives the real walker with real collision along paths planned on a 0.4 m grid
that keeps 0.6 m from obstacles.

### Walking times from the airlock to the survey room, 1.4 m/s

These are shortest paths with no pauses, so a person will take longer.

| Route | Distance | Time |
| --- | ---: | ---: |
| Straight (airlock, hub, wet lab) | 154 m | 1:50 |
| Service side (locker, workshop, hub, wet lab) | 178 m | 2:08 |
| Crew side (stores, kitchen, dining, hub, wet lab) | 233 m | 2:46 |
| Service side with the generator visit | 246 m | 2:56 |
| Avoiding the hub (living wing, garden, breach, medical, isolation) | 383 m | 4:33 |
| Either full loop (out and back) | 470 m | 5:36 |

### Collision and navigation

| Check | Result |
| --- | --- |
| Floors | One level, no stairs. The walker stayed on the deck on every route. Largest step at any doorway: 2 cm. |
| Door and corridor width | At least 3.80 m, for a 0.84 m walker |
| Head clearance | At least 3.32 m, at the glass dome's base frame over the garden doorway, for a 2.1 m walker |
| Reach | All 22 rooms have a person-sized path from the airlock |
| Barrier | Shuts the straight corridor; the crew and service routes are unaffected |

### Frame time

```powershell
& $godot --path $walk --resolution 2560x1440 --disable-vsync --script res://scenes/station/station_perf.gd
```

Forward+ / D3D12 12_0, RTX 3060 Ti, window 2560×1421. Measured on 5 December 2026 with the
windows in and station power on, which is the most lights at once. The real walker walked
all of loop 1, turning to face the way ahead: 171,272 frames over 336 s.

| Mean | 99th percentile | Worst | Frames over 16.7 ms |
| ---: | ---: | ---: | ---: |
| 1.96 ms (510 fps) | 2.68 ms | 5.39 ms | 0 |

Before the windows the same walk was 1.85 ms mean and 4.65 ms worst. The plan was closed
in both. Add `-- --dark` to walk with power and lamp off (not measured).

Timing starts after the scene has loaded and settled, so load hitches are not covered.
The fixture has no cave, terrain streaming or creature. Add `-- --captures` to the command
to save eye-level stills to `.godot/station/`.

With vsync on (the normal launch, 60 Hz display), two 30-second runs standing at the start
logged 3 and 11 frames over 17.5 ms, the worst 33.3 ms, which is one missed refresh. The
vsync-off walk had none over 4.7 ms. The cause is not identified. Watch the slow-frame
count while playing.

## Playtest findings

From the geometry, the walked paths and eye-level stills under the station's own lights.
How the place feels is for a person to judge. None of these was changed.

### Layout

- **Lit, not dark, and no views out.** The shared base has a lamp in every room and
  corridor and solid walls. The intended base is dark and windowed; see the
  [preview](#windows-and-power-off-preview) and [design notes](OPEN_WORLD_DESIGN.md#research-base).
- **A bench blocks the outer hatch.** One airlock suit-up bench stands directly in front
  of the inner face of the hatch. The placeholder hatch puts you on the room side of it.
  A real hatch needs it moved.
- **The two routes are mostly one route.** Crew and service sides both join at the hub,
  then share hub, wet lab and survey room. The only way round the hub is 383 m through
  the north rooms. The earlier design's loop (blocked direct corridor, two real
  alternatives) does not map onto this layout by shutting one corridor.
- **The service route is the better one every time.** It is 55 m and 38 seconds shorter
  than the crew route, so a player who knows the base has no reason to pass the log.
- **The generator hall is a dead end** off the workshop. Visiting it costs 68 m, 48
  seconds.

### Size

Diameters, for a 2.1 m figure:

| Rooms | Across |
| --- | --- |
| Garden dome, vault | 48 m, 42 m |
| Hub, dining hall | 36 m, 34 m |
| Wet lab, common room, breached wing | 26–28 m |
| Workshop, generator hall, crew quarters | 24 m |
| Specimen lab, records, kitchen, medical bay | 22 m |
| Airlock, stores, locker, washroom, director's room, cold store, isolation | 16–18 m |

- **Too large for their use:** crew quarters (about 450 m² each, bunks small against the
  far wall, empty middle), dining hall, common room, airlock (250 m²) and washroom. The
  large glass domes and the hub can carry their size as set pieces.
- Furniture sits round the wall, so most rooms read the same from the door: an open
  floor and a ring of objects.

### Corridors and junctions

- 28 corridors, 524 m in total, all the same width, colour, lamp and window spacing.
- The longest are airlock to hub (39 m, 28 s), medical bay to breached wing (35 m) and
  hub to garden (35 m). Airlock to hub is the first thing a player might walk.
- **The hub is the hardest junction.** Six identical orange doorways (bearings 031, 088,
  134, 180, 265, 327), a round room, a central table and no signs. From the middle,
  nothing says which door leads where, or which one you came in by.
- The common room (four doors) is the next worst. Records (three) and the workshop
  (three) have the same problem at a smaller scale.
- Orange lockers in the crew quarters are door height and door coloured, and can be
  taken for exits.

### Signs of life

- Dining plates, bunks, lockers, shelves and consoles say what each room is for.
- Nothing says anyone left: no chairs pushed back, personal things, notes or mess. Only
  the breached wing and the overgrown garden show that something happened.
- Coffee tables in the common room have no legs and appear to float.

## Where later pieces could sit

Press **M** to see them in place. All are proposals inside the existing layout.

| Piece | Room | Why, and the catch |
| --- | --- | --- |
| Expedition log | Dining hall | On the crew route. Crew quarters A is more personal but is two rooms off any route to the survey room. |
| Generator | Generator hall | Already built as one. A dead end suits an optional errand, and gives the angler one way to catch you looking. |
| Flooded compartment | Breached wing | Already unlit with holes in its roof. Flooding it only cuts the garden to medical bay loop, so it costs the main routes nothing. |
| Blocked direct corridor | Airlock to hub | **B** shows it. It leaves service shorter than crew, so it does not by itself create a choice. |
| Temple chart | Records and radio | Shelves and consoles already read as a survey room. The director's room, 16 m past the quarters, is the alternative if the chart should require crossing the living wing. |

## Still to check by a person

- Everything under "What to judge".
- Mouse look and walking comfort, snags on furniture off the planned paths, and the
  J, B, M, L and I keys in play.
- Whether the doorway slits and dome edges look solid close up.
- Sound: the test has none.
- Whether the north rooms off the loops (garden, medical, isolation, breach) and the west
  rooms feel right: the timed loops do not visit them.
- The base inside the cavern. This fixture has a flat seabed and no cave round it.
- Launch from the Godot editor and an exported build.

Left for later milestones: suit oxygen, airlock simulation, flooding, power, the chart
puzzle, the angler and finished art.
