# Research-base walk test

5 December 2026 · `claude/station-walk`, from `codex/open-world-trial` at `604a43f` ·
Godot 4.7.2 · Windows

A standalone walk through the built 22-room base at human scale. The layout is
`WorldBase`'s and the shared scripts are unchanged. `StationBase` extends it with trial
windows, a glass observatory and a power-off look, and `StationGrounds` dresses the seabed
round it. Those, the seabed slab, placeholder hatch, markers, barrier and work lights are
test fixtures in `scenes/station/`.

## Baseline and interface

The interface is the "Station walk handoff" in [OPEN_WORLD_TRIAL.md](OPEN_WORLD_TRIAL.md):
Claude owns `scenes/station/`, builds `WorldBase` with
`setup(Vector3.ZERO, Vector3(0, 0, 100))`, and walks against layer 1. That note names
planning baseline `d6fc32f`. This branch starts from `604a43f`; `world_base.gd`,
`world_cave.gd` and `scenes/expedition/` are identical between the two.

**Codex has not confirmed `604a43f`.** The integration chat was not reachable from this
session.

The walker is `DiverHarness` from `scenes/expedition/diver.gd`, reused as it is: 2.1 m
tall, 0.84 m wide, eyes at 1.8 m, helmet lamp. `StationDiver` extends it with a lamp
switch and its own pace: 2.4 m/s dry and 1.9 m/s where submerged (only outside the station
so far). There is no running. It repeats the parent's movement step; a speed variable in
`diver.gd` would remove the copy.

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

## Route to play (about 4 minutes)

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
5. **Pace.** Outside is 1.9 m/s, inside 2.4 m/s. Is the dry pace right now, and does the
   water still feel heavier?
6. **Plan.** Judge wayfinding before opening it (**N**), then say whether the base needs a
   map. The darkness checks are below.

### Darkness (power off)

Press **P** to cut the station power, then **T** for the helmet lamp. Walk route 1 again.

- Can you get from the airlock to the survey room and back? Where do you stop or guess?
- Is it dark enough? Use **[** and **]** and note the value that feels right (shown top
  left), along with your screen brightness.
- Do the windows read as light from outside, and do you want to look through them?

## Windows and power-off preview

Trial placements, built in the test only: 96 glazed openings with 1.0 m sills and lintels
at 2.7 m.

- Two to four windows round every room except the observatory.
- Ports about every 10 m down the corridors, on alternate sides, wherever open seabed lies
  beyond.
- Three in the director's office, side by side, facing west over the excavation.

Each has growth outside and a shadow-casting beam, so the frame shapes the patch of light
on the floor. The beam stands in for light seeping in; the growth alone would not light a
room this way.

Power off hides the station lamps, lit panes and screens. Light then comes from the
windows, the observatory's surrounding growth, the garden, wet lab tanks and specimen jars,
and the green growth in the vault and breach. The owner liked this level of darkness.

Adding any of this to the shared base is a change to `world_base.gd`, to agree with Codex.
The cavern round the real base will change what each window shows.

## Observatory, grounds and excavation

Added on 5 December 2026 at the owner's request. Room choices are proposals.

| Piece | What is there |
| --- | --- |
| Observatory | The **common room**: glass from a low kerb to the crown of its dome, seats facing out, tall growth round it |
| Flora | Nine of the cavern's kinds (`WorldGrowth`): polyps, anemones, fungus, pods, crystals, veins, branching kelp, lantern stalks, coils, and giant mushrooms. No hybrids. |
| Left-behind gear | 22 pieces (`WorldRuins`): winch camp, sled, crates, baskets, lift bags, sample racks, canisters, toppled frames, a drone, stakes, dead floodlights |
| Excavation | West of the **director's room**, standing in as the main office: black arches with pulsing writing, carved stones, a fallen column, survey grid, spoil heaps, scaffold, lifting gear and one failing floodlight |

The office furniture is moved off its west wall, with a desk under the windows. Plants
outside have no collision apart from the giant mushrooms, so the walker passes through
them. The excavation sits on flat ground with no pit.

## Automated results

```powershell
& $godot --headless --path $walk --fixed-fps 60 --script res://scenes/station/station_check.gd
```

**75 passed, 0 failed**, exit 0, including both walking speeds, the lamp switch, the plan,
every window glazed and solid, the observatory glass all round and overhead, an open line
from the office to the excavation, all flora and gear placed, and the power and light keys.
Headless runs sometimes print an engine warning, `Jolt Physics job system exceeded the
maximum number of jobs`. It has not appeared in a rendered run.

The check drives the real walker with real collision along paths planned on a 0.4 m grid
that keeps 0.6 m from obstacles.

### Walking times from the airlock to the survey room, 2.4 m/s

These are shortest paths with no pauses, so a person will take longer.

| Route | Distance | Time |
| --- | ---: | ---: |
| Straight (airlock, hub, wet lab) | 154 m | 1:04 |
| Service side (locker, workshop, hub, wet lab) | 178 m | 1:14 |
| Crew side (stores, kitchen, dining, hub, wet lab) | 233 m | 1:37 |
| Service side with the generator visit | 246 m | 1:43 |
| Avoiding the hub (living wing, garden, breach, medical, isolation) | 383 m | 2:40 |
| Either full loop (out and back) | 470 m | 3:16 |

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
& $godot --path $walk --resolution 2560x1440 --disable-vsync --script res://scenes/station/station_perf.gd -- --spots
```

Forward+ / D3D12 12_0, RTX 3060 Ti, 2560×1440, station power on. Four seconds standing at
each new viewpoint:

| View | Mean | 99th percentile | Worst |
| --- | ---: | ---: | ---: |
| Office | 2.48 ms | 3.22 ms | 32.68 ms |
| Excavation | 1.01 ms | 1.33 ms | 1.57 ms |
| Observatory | 1.68 ms | 2.50 ms | 4.52 ms |
| Observatory, looking up | 1.31 ms | 1.61 ms | 2.05 ms |
| Outside, south | 1.18 ms | 1.78 ms | 4.27 ms |
| Outside, west of the approach | 1.10 ms | 1.57 ms | 2.00 ms |

The office had one 33 ms frame; it was the first view sampled and the cause is not
confirmed. **A walked loop has not been measured with the present windows and grounds.**
Run the command without `-- --spots` for that (about six minutes). The last full walk, with
23 windows and no grounds, averaged 1.96 ms with a worst of 5.39 ms.

With vsync on (60 Hz display), two earlier 30-second runs standing at the start logged 3
and 11 frames over 17.5 ms, the worst 33.3 ms. Watch the slow-frame count while playing.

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
- **The service route is the better one every time.** It is 55 m and 23 seconds shorter
  than the crew route, so a player who knows the base has no reason to pass the log.
- **The generator hall is a dead end** off the workshop. Visiting it costs 68 m, 28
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
- The longest are airlock to hub (39 m, 16 s), medical bay to breached wing (35 m) and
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
