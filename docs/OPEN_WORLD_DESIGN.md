# Open world design notes

Current design for the main game, updated 4 December 2026. The [build notes](OPEN_WORLD.md)
and [handover](OPEN_WORLD_HANDOVER.md) describe the existing blockout. The original F5
slice and the separate expedition blockout are still useful references.

Status words used below:

- **Decided:** the project owner asked for it or agreed to it.
- **Proposed:** a working suggestion for discussion or playtest.
- **Open:** still to be decided.

## Setting and pitch

A first-person submarine horror and exploration game set in the 1980s. The research ship
holds position over the shallow reef. Ships investigating the chasm have vanished or
broken apart while surveying above it, so the crew keeps its distance and sends the sub.
Across the chasm, a cavern leads to an abandoned research base. Far below the crossing,
an eldritch temple has been calling the leviathan since before the base existed. The
research expedition follows evidence of the sinkings from the shallows to the temple.

## Where this differs from the earlier documents

Use this plan for the main game's layout and progression. [EXPEDITION_DESIGN.md](EXPEDITION_DESIGN.md)
records the earlier route and station design. [PROTOTYPE_PLAN.md](PROTOTYPE_PLAN.md)
describes the F5 slice and its scene contracts.

| Earlier | Now | Status |
|---|---|---|
| Slow first descent to a shelf near 320 m; surface disappears on the way | Start about 15 m, gentle slope to the chasm at about 200 m | Decided |
| Night at the Mariana Trench | Sunlit, colourful coral shallows at the start | Decided for the look; time of day and named location are open |
| Connected corridor-like areas | A broad open world | Decided |
| Wreck inside a cavern | Great wreck in the open in front of an overhang; cavern behind it | Decided |
| A working mini-sub at the cave mouth in the open-world blockout | A destroyed mini-sub is an optional wreck. The player uses the same upgradeable sub throughout. | Decided |
| Separate deep forest and base at about 2,000 m | The forest is part of the cavern on the approach to the base, which stays at 628 m. | Decided |
| Small base with one airlock, crew corridor, service wing, survey room | Large 22-room base for exploration | Decided; how the old station loop maps onto it is open |
| Wreck chart marks only the base | The great wreck holds an old chart of the cavern that helps the player navigate to the base. The base holds the chart to the final temple. | Decided |
| Earlier deep ruins concept and isolated ruin fragments in the cavern | The cavern contains fragments. The final site is a large explorable temple below the chasm, with the human hybrids confined to it. | Decided |

The continuous open world replaces the older four-floor route. The three expeditions
still provide the progression. The temple remains a working target of about 3,500 m
below the crossing. The roughly 90 m leviathan, the generator attracting the angler,
the old metal diving suit with its own oxygen, and the log-and-survey chart puzzle
remain design references. Fit the base visit to the current room layout before building it.

## Expedition progression and salvage

**Decided:** The player keeps the same sub throughout the game. The engineer aboard
the research ship installs recovered hardware. The player has to recover it in the
world, bring it aboard their sub, and transport it back to the ship.

| Expedition | Main discoveries and progression |
|---|---|
| 1. The great wreck and engine salvage | Explore the wreck's interior for an old cavern chart and loot. The engineer uses estimates from failed expeditions to point the player toward a separate engine salvage site. Return with the chart and hardware. The refit makes long descents and climbs easier to sustain and improves cruising efficiency for the trip to the base. |
| 2. The research base | Use the cave chart to find the base in the same sub. Recover the chart to the final temple and bring the deep-dive power upgrade back to the research ship for installation. A higher-capacity battery recovered at the lab is the working choice. |
| 3. The abyss | With the upgraded engine, deep-dive power upgrade and temple chart, return to the chasm and descend toward the temple. Plan for enough power to make a return trip. The story prevents the return. |

- **Optional salvage:** Scatter fitting rewards among wrecks and outposts. Examples
  include better sub lights and handheld lamps, hull reinforcement, quieter engine
  components, an extra suit tank, more sonar settings, a directional hydrophone,
  flares, and speargun ammunition. A stronger light is optional salvage.
- **Proposed:** The lab battery pack incorporates a piece of eldritch material and
  holds more charge than the crew's test records predict. The player gets dependable
  extra capacity and a hint of the supernatural. The pack's origin and the form of
  that hint are open.
- **Open:** Exact salvage locations, cargo handling and upgrade tuning.

### Sub battery and recharge

- **Decided:** Use one main battery and recharge it at the research ship between
  expeditions. Increase its capacity for the open-world route. The player should be
  able to reach the research base, explore cavern side passages, and return to the
  ship on one charge before recovering the deep-dive battery.
- **Working playtest target:** Start the cavern expedition fully charged with the
  engine refit. Use ordinary cruise, the headlight through most of the cavern and
  occasional sonar. Include time for optional exploration and the stop at the base.
  Aim to return to the research ship with 20–30% charge. Measure elapsed time and
  charge at the chasm, base and ship before choosing the capacity.
- **Proposed fallback:** Consider one optional recharge point at the research base
  if playtesting shows the return is still too restrictive. A switchable reserve
  battery is deferred. Ruined outposts are exploration and salvage sites.
- The lab's deep-dive battery is a later upgrade for the abyss. The open-world scene
  currently overrides battery capacity for the blockout, so its default runs do not
  validate the expedition budget.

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
  drawing and 2,000 m inset are older sketches. Use the current cavern layout and
  628 m base for the playable route.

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

**Decided, unbuilt:** A specific outbound line inside the outer giant kelp starts
disorientation and a gradual fade. At full black, keep the sub at the exact position
and depth where the player passed out. Turn it 180 degrees, clear the old momentum,
and preserve the forward throttle. Fade back into the same kelp without a recognizable
landmark. A player who keeps holding W drives back the way they came without steering.
An inbound crossing leaves the view alone. Keep enough space inside the line to explore
the grove. The exact line and fade timing remain open.

**Open:** Rules for the other edges. A radio bearing back toward the survey area after
the chart runs out of landmarks is one proposal.

## Guiding the player

- Landmarks plus a **survey cable** with beacons that fail one by one. **Decided.**
- The cable is **snapped** at the chasm. The crossing has nothing to follow. A second
  snapped end hangs from the far side and leads into the base. **Decided.**
- A broken cable station marks the break. It replaced a tall marker ("the Anvil") that
  did not read as anything. **Decided.**
- Sonar reaches about 100 m (160 m on Full Sweep), so landmarks alone cannot lead the
  player across the map. Forward outposts are also meant to draw them toward the story.
- **Working chart design:** Give the player paper-style charts with depth contours,
  bearings and recognizable landmarks. Use the live-position map for debugging. At
  the broken cable, the chart gives a bearing, an approach depth and a feature to look
  for on the far side. The compass, depth gauge and sonar help the player correct
  course. Position fixes at known landmarks are a proposal for the first navigation test.

## Wrecks

- Scattered at irregular intervals because something keeps sinking ships. **Decided.**
- Older and sparser near the start, newer and denser toward the chasm. **Proposed**, built.
- Varied types: cruisers, oil tankers, cargo ships, trawlers, large and small research
  vessels, a submarine. Not recoloured copies of one hull. **Decided.**
- **Decided:** The old temple call draws the leviathan toward ships near the chasm.
  The research base was established to investigate the losses. The pattern predates
  the research crew. Recordings of a low sound before the attacks and damage from
  below are proposed ways to reveal the connection.

### The great wreck

A large submarine, about 1980s, big enough that the player **leaves their sub and explores
the interior**. It lies in the open in front of the overhang, not under it. **Decided.**
Only the outer hull is built. The player explores its interior in the diving suit,
finds salvage, and recovers the old cavern chart.

## Overhang, mouth and cavern

- Overhang: rocky, boulders, **no life**. **Decided.**
- Mouth: **wide but not tall**, with the built opening about 45 m by 14 m. Keep it large
  enough for the player's sub to pass before and after its refits. **Decided.**
- **Decided:** A destroyed mini-sub in the cavern is an optional on-foot salvage stop.
  It holds a speargun. The built parked mini-sub placeholder represents an earlier idea.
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
- **Decided:** The bioluminescent forest is part of the cavern on the approach to the
  research base. The human–fish–plant hybrids belong at the final temple only. The
  current cavern hybrid placeholders need revising when the creature and art passes begin.

## Research base

**Decided:** Keep the built depth of 628 m. The base is large and branching, with domes
connected to the ground, a couple of giant glass domes, a dining area, kitchen and crew
quarters. Inside, the player finds the physical chart to the temple and the proposed
battery upgrade to haul back to the research ship.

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

**Decided, previewed in the [station walk](STATION_WALK.md#windows-and-power-off-preview):**
The base is quite dark. With the helmet lamp off the player can still
get around by the light of bioluminescent plants and by outside light seeping in through
windows. Today the station's own lamps are on everywhere and the plants glow without
lighting anything.

**Decided, trial built in the station walk only (5 December 2026):** The base is big but
efficient, replacing the 22-room plan above. It has an observatory, main office, science
lab, control room, relic room, two sleeping quarters, a large dining space with a simple
kitchen, storage and a generator room. It has more glass domes, and more glass along the
walkways because the owner likes the light seeping in. The trial plan adds an airlock and a
small hub: [layout](STATION_WALK.md#the-compact-base). The built shell is not yet changed.

**Decided (same date):** Rooms are placed by what they do. Utility rooms sit together, the
lab sits by the artifacts, and rooms that work together are neighbours. The trial groups
them into entry, utility, living, science and command wings. The dining hall is next to the
kitchen and doubles as the lounge.

**Decided:** There is no running. Dry ground is walked at normal pace. Any submerged place,
outside or a flooded room, carries a speed penalty that makes the player a bit slower. Exact
speeds are open. The owner found 1.4 and then 2.4 m/s too slow; the station walk now tries 3.5 m/s dry and
2.8 m/s submerged.

**Decided, trial built in the station walk only:**

- One dome is full glass, an observatory.
- The ground outside is not empty: the other kinds of flora and left-behind equipment.
- The main office looks out on an excavation site with eldritch ruins like the cavern's.
  **Proposed:** the office at the north end, with the site beyond it.

**Decided, trial placements in the station walk only:** The base has more windows and ways to view the outside (owner,
5 December 2026). The shared base has none to look through: the lit panes sit on the outer faces
of solid walls, and the only views out are up through the garden and vault domes.

**Decided (5 December 2026):** Features come before interiors. Rooms stay blocked in until
the features work, and the interiors are redesigned afterwards.

The shell is `scenes/world/world_base.gd`. Window glass has to stay solid on physics
layer 1. What is lit outside decides whether a window shows anything but black, so judge
it inside the cavern and remeasure frame time. See the [station walk findings](STATION_WALK.md).

The earlier [station visit design](EXPEDITION_DESIGN.md#research-base-visit) is the
reference for the suit, dry and flooded rooms, optional power, the chart puzzle and
the angler. The generator provides useful light and help with the chart while drawing
the angler. After shutdown it checks the last sound location and leaves unless it finds
a new cue. The number and placement of usable airlocks and interior routes need a
layout review against the 22-room shell.

## Forward outposts

**Decided:** All outposts are ruined research sites with walkable interiors. Visiting
them is optional. Give each place traces of its former purpose or the trouble its crew
ran into. Depending on the site, the player might find an upgrade, consumables, a log,
or no usable salvage. No outpost rewards are required for completing the main story.
Names, places and specific rewards are **proposed**.

| Outpost | Where | Purpose |
|---|---|---|
| Reef relay | near the start | early expedition traces or a log |
| Kelp station | edge of the kelp forest | damaged survey equipment or signs of trouble |
| Cable station shelter | chasm edge | context for the cable break and a useful landmark before the crossing |
| Wreck camp | beside the great wreck | traces of a previous salvage attempt |
| Listening post | mushroom grove | possible directional hydrophone salvage or old recordings |

## Final temple and ending

- **Decided:** The final ruins are a large eldritch temple below the chasm. The player
  finds evidence of occult activity and the transformed remains of failed expeditions,
  from the missing base crew back to much older voyages.
- **Decided:** Prolonged exposure to the call causes hallucinations, compulsive
  behaviour and eventual human–fish–plant transformation. The fungal appearance is a
  visual reference for the growth. The short visit exposes the player to early
  symptoms, beginning with sound. Visual hallucinations remain open.
- **Decided:** The hybrids appear still near the entrance. Deeper in the temple they
  begin to move, reveal that some are still alive, and act in recognizable human ways
  while becoming aggressive toward the player. Ritual evidence and hints of lingering
  human habits should help the player understand what became of the crew.
- **Working speargun behaviour:** A clean head hit can kill, a torso hit can hurt or
  stagger, and a leg hit can slow or briefly immobilize. Vary reactions while keeping
  the effects readable. The route should also work for players who skipped the speargun.
- **Decided:** The research ship is destroyed and contact is lost during the final
  expedition. After the player uncovers the secret, an impact breaches the sub. It
  floods and sinks, and the player dies in the abyss. Preserve the playable final
  moments. The power reserve can still be sufficient for the intended climb. Drowning
  or dwindling air drives the ending. The exact attacker, timing, and what the player
  learns of the research ship's fate are open.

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
- Hostile human–fish–plant hybrids at the final temple. Earlier hybrid placeholder
  shapes are still present in the built cavern.
- The prototype stalker exists in the F5 slice only.

## Feedback from earlier play sessions

- The dive was quiet and the giant was never seen.
- Power ran out around 800 m with sonar off.
- Engine sound was only audible at full throttle; fixed and confirmed.
- The surface drops away too much; the owner set it aside for a separate ticket.

## Not built

Walking outside the sub in the open world, interiors for the great wreck and outposts,
the research-ship salvage and refit loop, the kelp turnaround, other edge rules, the
temple and ending, open-world creature behaviour, and finished art or audio. The
open-world scene has a live-position debug map. The player charts, goals, story text,
power and oxygen budgets, and saving remain to be built.

## Open questions

1. Which wrecks or sites hold required and optional hardware, and how does the player
   carry each kind of cargo from the seabed to the research ship?
2. How much navigation help does the player chart need after a missed crossing?
3. How do the current base rooms support the chart puzzle, flooded compartments,
   suit oxygen and optional generator route?
4. Who made the temple, what does the player uncover there, and what breaches the
   sub? Which events does the player witness during the research ship's loss?
5. What story, salvage or supplies belong in each outpost?
6. Where is the western kelp trigger, how long does its fade take, and how do the
   other edges turn the player back?
7. What time of day and named location fit the sunlit opening and later expeditions?

## First playtest targets

- Drive the current open world from the reef to the cave and base. Judge the length
  of empty stretches, the landmarks that draw optional detours, cave-mouth clearance
  with the same sub, and frame-time spikes. The existing performance results are
  script-driven. Use [the shared playtest procedure](PLAYTEST.md) for new evidence.
- Try a chart-only crossing and deliberately miss the cavern mouth. Check whether
  bearings and recognizable terrain let the player recover without the debug map.
- Run the cavern round trip with the blockout battery override disabled in the battery
  test configuration. Record charge and detour time against the target above.
- When a test walker exists, walk the base and great wreck at human scale. Check room
  sizes, the route back to the sub, and whether there is room to retrieve cargo.
- When the kelp turnaround exists, hold W straight across the outbound line and keep
  holding it through the fade. Compare position and depth before and after full black,
  verify the 180-degree turn, and confirm the sub crosses back without another fade.
