# Open world design notes

Everything discussed about the world, its look and what comes next, as of 4 December 2026.
Build details are in [OPEN_WORLD.md](OPEN_WORLD.md); code follow-ups are in the
[handover](OPEN_WORLD_HANDOVER.md).

Status words used below:

- **Decided:** the project owner asked for it or agreed to it.
- **Proposed:** suggested by Claude Code and not explicitly confirmed. The owner has said
  they are happy with the build overall; that does not settle these.
- **Open:** still to be decided.

## Setting and pitch

A first-person submarine horror and exploration game set in the 1980s. A research ship
floats above the start. Something keeps causing ships to sink. Research reached into a
cavern across a deep chasm, built a base there, and found things that are changing the
life around them. A monster lives in the chasm, with ruins far beneath it. The horror is
original and **eldritch, not alien**.

## Where this differs from the earlier documents

[EXPEDITION_DESIGN.md](EXPEDITION_DESIGN.md) and [PROTOTYPE_PLAN.md](PROTOTYPE_PLAN.md)
were not rewritten. The open world departs from them as follows, and the planning pass
needs to reconcile them.

| Earlier | Now | Status |
|---|---|---|
| Slow first descent to a shelf near 320 m; surface disappears on the way | Start about 15 m, gentle slope to the chasm at about 200 m | Decided |
| Night at the Mariana Trench | Sunlit, colourful coral shallows at the start | Decided for the look; time of day and named location are open |
| Connected corridor-like areas | A broad open world | Decided |
| Wreck inside a cavern | Great wreck in the open in front of an overhang; cavern behind it | Decided |
| Optional wrecked transport sub on the way to a deep forest | A working two-person mini-sub with supplies waits in the cave mouth | Decided |
| Deep forest at about 2,000 m with the base hidden in it | Cavern, shaft, then a base chamber at 628 m | Decided that the cavern leads to the base; depth open; fate of the deep forest open |
| Small base with one airlock, crew corridor, service wing, survey room | Large 22-room base for exploration | Decided; how the old station loop maps onto it is open |

Not revisited in this round, so still standing until changed: four-floor progression,
three expeditions with the research ship between them, cockpit charts as the way to
navigate, ruins near 3,500 m below the crossing, a leviathan of about 90 m that is heard
more than seen, the angler drawn by the station generator, the old metal diving suit with
its own oxygen, and the log-and-survey chart puzzle.

## World layout (built)

- About 4.6 km west to east and 3.5 km from the south edge to the chasm. **Decided:**
  broad, irregular, mixed; not a square of fixed biomes.
- Gentle, realistic depth change until the chasm, then the drop. **Decided.**
- **No walls** around the map; open water everywhere except the cavern. **Decided.**
- Biomes have irregular shapes and sizes and mix at their edges. **Decided.**
- The kelp forest lies between the start and the chasm, reaching north, and is
  jungle-thick toward the cavern. **Decided.**
- The southern corners need a reason to visit: wrecks and interesting natural shapes.
  **Decided.** Mushroom grove (southwest) and stone needles (southeast) are built.
- Some emptiness is wanted between places, but vastness without enough of interest is a
  stated concern. **Open.**
- Planning map: [maps/open_world_draft3.png](maps/open_world_draft3.png). Its cavern
  drawing is an older sketch and does not match the built cave.

| Depth band | Biomes |
|---|---|
| 10 to 30 m | coral reef (start), seagrass, white sand flats, rock channels |
| 20 to 50 m | kelp forest, boulder field and arches, sand clearings |
| West edge | giant kelp reaching the surface |
| Southwest | giant underwater mushroom grove |
| Southeast | stone needles ("spike valley") |
| East | Blue Hole and sinkholes |
| 50 to 120 m | sponge gardens and sea fans, pink algae nodule beds |
| 120 to 200 m | silt plains, bare ridges and canyons, vents and cold seeps |

### Edges

The player entering the giant kelp should be made to **feel lost and eventually come
back**, by some trick. **Decided** as intent; the trick is **open** and unbuilt. Rules for
the other open edges are **open**.

## Guiding the player

- Landmarks plus a **survey cable** with beacons that fail one by one. **Decided.**
- The cable is **snapped** at the chasm. The crossing has nothing to follow. A second
  snapped end hangs from the far side and leads into the base. **Decided.**
- A broken cable station marks the break. It replaced a tall marker ("the Anvil") that
  did not read as anything. **Decided.**
- Sonar reaches about 100 m (160 m on Full Sweep), so landmarks alone cannot lead the
  player across the map. Forward outposts are also meant to draw them toward the story.

## Wrecks

- Scattered at irregular intervals because something keeps sinking ships. **Decided.**
- Older and sparser near the start, newer and denser toward the chasm. **Proposed**, built.
- Varied types: cruisers, oil tankers, cargo ships, trawlers, large and small research
  vessels, a submarine. Not recoloured copies of one hull. **Decided.**
- **Cause of the sinkings: open.** Ideas offered: the monster surfaces to hunt; gas bursts
  make the water too thin to float on; a signal from the ruins disrupts instruments.

### The great wreck

A large submarine, about 1980s, big enough that the player **leaves their sub and explores
the interior**. It lies in the open in front of the overhang, not under it. **Decided.**
Only the outer hull is built.

## Overhang, mouth and cavern

- Overhang: rocky, boulders, **no life**. **Decided.**
- Mouth: **wide but not tall**, about three or four of the current sub across, large enough
  to have brought base building equipment through. The large sub must not fit.
  **Decided;** the owner likes the built mouth (about 45 m by 14 m).
- Cavern: grand, varying depth, natural shapes, stalagmites, more space to explore.
  **Decided.**
- Spaces: entrance hall (238 m), stalagmite forest (262 m), cathedral (318 m), lower
  gallery (384 m), grotto (224 m), high pocket (178 m), a dead end, a crawl, and the shaft.

### Ruins in the cave

- Broken arches and stones with writing, **not explorable**. Eldritch, not alien.
  **Decided.**
- Who or what made them, and what the writing says: **open.** The current script is random
  strokes.

### Left-behind gear

Only what would realistically survive underwater: water-sealed cases and canisters,
floodlights, steel frames, lift bags. **Decided.**

### Cave life

- **Bioluminescent.** The eldritch artifacts are **causing the unusual growth**.
  **Decided.**
- Bigger strange flora: wall mushrooms, branching kelp, giant glowing mushrooms. The
  hanging flora is liked. **Decided.**
- At the far end: **half-plant, half-animal hybrids**, deformed, looking unable to live.
  **Decided.**

## Research base

**Decided:** large, many branching parts, good for exploration, domes connected to the
ground, a couple of giant glass domes, dining places, kitchen, living quarters.

Built: 22 rooms with loops on one floor, about 300 m by 190 m.

| Wing | Rooms |
|---|---|
| Arrival | airlock and docking collar, dive locker, stores, workshop, generator hall |
| Centre | hub atrium with map table |
| Living | dining hall, kitchen, cold store, common room, two crew quarters, washroom, director's room |
| Science | wet lab, specimen lab, records and radio, glass vault holding a piece of black stone |
| North | glass garden with an overgrown specimen, medical bay, isolation ward, breached wing |

The room list, the vault's contents, the overgrown garden and the breach are **proposed**.
No story, logs, doors, puzzle, power or flooding exists yet.

## Forward outposts

The owner asked for more of them as placeholders. Names, places and purposes are
**proposed**.

| Outpost | Where | Purpose |
|---|---|---|
| Reef relay | near the start | introduces the story |
| Kelp station | edge of the kelp forest | recharge; first logs of things going wrong |
| Cable station shelter | chasm edge | last stop before the crossing |
| Wreck camp | beside the great wreck | staging before the mini-sub |
| Listening post | mushroom grove | optional find |

## Art direction

**Decided:** geometry and layout first with placeholders; **models and textures later.**
Rocks, spikes and growth must **vary in height and size** so the world feels alive.

The concept images below are the owner's references, kept outside the repository in
`Pictures/Journey to the Abyss/`. Their source and licence are not recorded. Do not ship
them; record both before any is used for more than reference. The descriptions are Claude
Code's reading of them.

### Coral (`Coral/Coral 1.png`, `Coral 2.png`)

The owner wants coral **like real coral, with nooks, reefs and things**, and more
interesting shapes and structures eventually. **Decided**, unbuilt.

- The reef is rock architecture: overhangs, arches, tunnels, honeycomb nooks, stacked
  ledges, collapsed blocks, a drop-off, with sand channels winding between.
- Corals: branching staghorn, brain domes, table plates, red and pink sea fans, purple
  tube sponges, anemones, packed densely.
- Light: bright blue water, sun shafts from the surface, caustic patterns on pale sand.
- Life for later: clownfish, banner fish, small orange fish, schools, a turtle, a shark.

### Kelp forest (`Kelp Forest/`, five images)

The owner asked for it **very dense**, with more life; creatures come later.

- Cockpit view through a rounded brass porthole, amber lamps and analogue gauges, a warm
  headlight beam full of drifting particles.
- Towering stalks with long ribbed, holed blades, gas bladders and root-like holdfasts;
  rocky mounds; a sandy lane to steer along.
- Sunlit version: golden light shafts, sea lion, moon jellies, bait ball, orange fish,
  rockfish, octopus, crab, shrimp, urchins, starfish.
- Dark version: near-black teal water, glowing jellies and points of light, pale anemones,
  a very large silhouette passing behind the stalks.

Which of the sunlit or dark treatments belongs where is **open**.

### Deep growth (`Cavern/Bioluminescent Abyssal Forest.png`)

Black silt; tall sparse stalks; hanging amber and green lure bulbs; glass sponges; pale
feathery growth; a dumbo octopus, glass squid, tripod fish, siphonophore and isopods; a
huge anglerfish mouth barely visible. The player sees the lure before knowing what carries
it.

### Technical notes for the model and texture pass

- Everything is generated by code with flat or vertex colours. There are no image textures.
- Most placeholder meshes, including the cavern and base, have **no UVs**: texturing them
  needs triplanar shaders or authored replacement models.
- The ground is a height field. Reef arches, tunnels and nooks need separate meshes with
  their own collision.
- Exterior materials take no ambient light, so everything seen outside is lit by the fill
  light, headlight or placed lamps.
- Anything solid must stay on physics layer 1 so the hull and sonar agree.
- Frame rate matters to the owner and has headroom today; remeasure after each art pass.

## Creatures (later)

- The leviathan in the chasm, with ruins beneath it.
- The angler around the base or deep growth.
- Reef, kelp and deep-water life as above.
- Cave hybrids (placeholder shapes built, no behaviour).
- The prototype stalker exists in the F5 slice only.

## Feedback from earlier play sessions

- The dive was quiet and the giant was never seen.
- Power ran out around 800 m with sonar off.
- Engine sound was only audible at full throttle; fixed and confirmed.
- The surface drops away too much; the owner set it aside for a separate ticket.

## Not built

Walking outside the sub (base, great wreck), a drivable mini-sub, the larger sub, the lost
effect in the giant kelp, edge rules, realistic reefs, more structures and flora, any
creature behaviour, outpost functions, charts in the open world, goals, story text, power
and oxygen budgets for these distances, saving, and finished art or audio.

## Open questions

1. How do the three expeditions run in the open world, and what gates each one?
2. Does the player get cockpit charts here, and what do they show?
3. Base depth: keep 628 m or go toward 2,000 m?
4. Is the deep bioluminescent forest dropped, or is it somewhere below the base?
5. Large sub size, or a throat in the mouth, so that it cannot enter?
6. Why are the ships sinking?
7. Who made the ruins, and what have they done to the base crew?
8. What does each outpost give the player?
9. How does the giant kelp turn the player around, and what stops them elsewhere?
10. Night or day, and is it still the Mariana Trench?
