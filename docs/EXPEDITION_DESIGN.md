# Journey to the Abyss · expedition design

This document records the earlier four-floor expedition and station design. Use the
[open-world design](OPEN_WORLD_DESIGN.md) for current layout and progression decisions.

## Development priorities

Journey to the Abyss is a grounded 1980s submarine expedition with original Lovecraftian horror. The research ship is the place the player returns to between expeditions. A researcher aboard helps interpret recovered evidence, and the player upgrades the sub for the next dive.

Build and playtest large-scale geometry, routes, landmarks and cockpit charts before investing in textures or finished assets. Give all four floors signs of life, room to maneuver, worthwhile destinations and a choice of routes. Use nearby landmarks to establish scale, then let the player cross stretches where the headlight reaches neither the previous landmark nor the next one.

Charts give the player a feature to recognize and an area to search. The player uses bearings, depth, terrain silhouettes and sonar to work out a route from the cockpit. Test whether players can recognize a landmark, leave it behind and regain their bearings on the return.

## Four seabed floors

| Floor | Agreed route and destination | Working dimensions and layout |
| --- | --- | --- |
| 1 · Upper shelf | A large but finite seabed with coral outcrops, a kelp forest and open sandy flats to explore before the cliff crossing. Coral leads toward the cliff. The chart points to the cliff crossing. Reaching the wreck cavern requires leaving the cliff face behind and crossing open water. | See [upper shelf](#upper-shelf). Exact shelf depth and dimensions are open. |
| 2 · Wreck shelf | The large submarine wreck remains the second floor's destination. Place it in a cavernous area with enough room to maneuver around the hull. A deeper passage at the far end of the cavern leads toward the forest. | Use the existing wreck and roughly 475 m approach as prototype references. Test what the upper shelf and crossing do to the approach before locking its depth or travel time. |
| 3 · Deep forest and research base | The forest lies beyond the far end of the cavern. An optional wrecked transport sub, launched from the large wreck, connects the two sites and serves as a return landmark. It is unmarked on the recovered chart. Tall growth screens the research base inside the forest. | Approximately 2,000 m. A forked rock ridge is a proposed landmark for orienting the recovered chart. |
| 4 · Ruins | The ruins lie below the open-water crossing. On the third expedition the player descends into water they previously crossed from above. The ruins should feel strongly Lovecraftian and are a future playable area. | Approximately 3,500 m. A future haunting presence is an original amalgamation of a human and an unknown being. Its appearance, lore, behavior and relationship to the prototype stalker are open. |

### Upper shelf

The first seabed is a large but finite upper shelf. The player can explore its coral outcrops, kelp forest and open sandy flats before committing to the cliff crossing. Give the ground gentle rises, dips, sand ripples and occasional rocks, with a simple ground texture or material.

- Aim for at least four minutes of meaningful optional exploration at normal piloting speed. That time is spent among worthwhile places.
- Treat roughly three minutes of travel off course as a test of whether the player can reorient from the chart and landmarks.
- Open: the eventual turn-back mechanic and any limits on fully exploring the shelf.

Use the bioluminescent forest reference for mood and spatial composition. Tall growth creates vertical silhouettes, suspended points of light mark out space, and rare fish and dark gaps keep the forest sparse. The player can see the angler's lure before identifying what carries it. Simple silhouettes and a few lights are sufficient for the geometry pass. The reference image has no repository path in this checkout. These notes carry the visual direction for the blockout.

## Expeditions and chart progression

1. **Upper shelf and wreck.** Explore the upper shelf freely, then use the cockpit chart to find the cliff crossing. Cross open water to the large wreck and recover an old chart from inside it. The chart was used by an earlier research expedition, and its only marked destination is the research base. It may show older contours and a recognizable landmark. It leaves the route through the cavern for the player to work out. Return to the research ship to interpret it with the researcher and unlock the larger sub.
2. **Cavern and forest.** Cross the same open water and navigate the deeper passage. The player may discover the wrecked transport sub along the way. Use the recovered chart, potentially oriented by the forked ridge, to find the base within the forest. Recover the physical ruins chart from inside the base. Return to the research ship to examine it with the researcher and outfit the sub for the final depth.
3. **Descent to the ruins.** Revisit the crossing. The first two expeditions return to the research ship. This expedition changes the direction of travel at the crossing, descending beneath it into the giant leviathan's territory.

On earlier crossings the giant remains below the player. Growls or roars heard through the hull suggest something is watching on repeated trips. A clear sighting is optional. Roughly 90 m is its working length. The station angler and the open-water leviathan are separate creatures.

## Research base visit

- **Approach and entry.** Park in a forest clearing with room for the larger sub to turn. Put on the old metal diving suit inside the sub, then exit and walk a short stretch through the growth to the partly hidden station. Use one working airlock that can cycle with the main generator off.
- **Interior routes.** A blocked direct corridor sends the player through the crew corridor or service wing to the survey room. The crew corridor contains the expedition log. The service wing contains the generator. Both routes work with the main power off. Broken exterior walls have flooded some compartments. Intact bulkheads isolate the flooded rooms and preserve dry chambers elsewhere.
- **Air and light.** The dry rooms have air of unknown quality. Keep the helmet on and breathe from the suit tank for the entire visit. Start with a helmet lamp or handheld torch.
- **Chart puzzle.** Recovering the physical ruins chart requires choosing between following clues in the dark and powering equipment that helps solve the puzzle. The working puzzle matches notes in the expedition log to the correct survey draft in the survey room. With the generator on, lights aid navigation and the survey terminal helps identify the correct sheet, potentially saving time and suit oxygen. With the generator off, paper clues are sufficient. The exact clues and interactions remain open.
- **Angler and exit.** Running the generator draws the angler to the station and gives it a reason to circle outside. After shutdown it investigates where it last heard the station and moves on unless it detects a new cue. Leave through the same airlock and cross the forest back to the sub.
- **Evidence.** The station may contain ambiguous human evidence of the occult, such as recurring handwritten symbols in the survey notes. The actual ruins are a separate destination.

## Prototype references and implementation status

Baseline verified on 2026-12-03 at `main` commit `1689cc3`, matching GitHub `main` and containing PR #5. The current F5 route starts at 8 m, descends to the existing shelf and K-07 wreck, surveys the exterior plate from inside the sub and ends at the return marker. The drop beyond the shelf is available at the lip. The expanded upper shelf, cliff crossing, wreck interior chart, deeper cavern route, forest and base, ruins, expedition charts, research ship visits and refits are future work. The build has the prototype stalker. The leviathan and angler are future encounters.

| Item | Current build and recorded evidence | Carry forward |
| --- | --- | --- |
| First descent | The 8 m start and 2 m/s half-down cruise reach the 475 m gate in 234.02 s, about 3:54. The surface was last measurable at about 170 m, the first downward return at 395.9 m and the first faint headlit rock at 479 m. The scripted sonar-off stop left 12.41 m of floor clearance after a 3 s reaction interval. See [first-descent pacing](DESCENT_PACING.md). | The existing route's downward return band is about 380–420 m. Preserve the long quiet interval after the surface disappears and a faint late headlight reveal with time to ease off without sonar. The four-floor geometry changes those landmarks. Recheck descent pacing, detection and stopping clearance and measure the wreck approach before locking depths or travel times. |
| Handling | Latched thrust and water drag are implemented. Opposite thrust brakes faster than neutral coasting. Powered depth hold engages after vertical motion settles within the deadband. See [mechanics playtest](MECHANICS_PLAYTEST.md). | Preserve the distinction between coasting and active braking and check hold after both on the new route. |
| Impacts and rock collision | Impact sound and camera kick scale with closing speed. The contact latch gives one hit sound per sustained contact with a collider shape, then allows another hit after separation. The shelf rocks and approach spire have collision in this checkout. Earlier contact checks and the spire check are recorded in the [mechanics playtest](MECHANICS_PLAYTEST.md) and [first-descent pacing](DESCENT_PACING.md). | Check reliable vessel contact and sonar occlusion on new rock geometry. |
| Blackout | Power loss cuts ship systems and the vision fade reaches full darkness. A hidden 50 s oxygen countdown still drives the fade and ending. See [mechanics playtest](MECHANICS_PLAYTEST.md). | The agreed ship blackout uses a vision fade without an oxygen countdown. The diving suit's oxygen budget belongs to the base visit. |
| Battery | The low-draw test spent 30 minutes on the seabed with intermittent thrust, light and Manual Directional pings and returned to 8 m with 14.45 CU remaining. Continuous Automatic Full Sweep with the lamp off reached 475 m and covered 52.2% of the climb before power loss. See [mechanics playtest](MECHANICS_PLAYTEST.md). | Aim for about 30 minutes of substantial low-draw seabed exploration. Use a descent plus about half a climb on continuous Automatic Full Sweep as the heavy-use benchmark for the prototype route. Recheck budgets for the longer expedition legs. |

The [prototype plan](PROTOTYPE_PLAN.md) and [slice playtest](SLICE_PLAYTEST.md) preserve the original route and evidence. The four-floor progression supersedes earlier concepts that placed the ruins on the second floor or gave the basin its own survey objective.

## Open decisions and blockout checks

Exact floor widths, upper shelf depth, cavern slope and crossing distance remain provisional. The same applies to the suit oxygen budget, angler search timing, exact chart puzzle clues and interactions, and final ruins gameplay.

Use the [shared playtest procedure](PLAYTEST.md) for baseline and reporting. In the geometry pass, fly both early round trips and the descent below the crossing from the normal F5 entry point as those routes become available. Check that the charts give enough information to find each destination, that the crossing actually loses sight of the cliff, and that the optional transport wreck can be found and recognized on the return. Test turn clearance around the wreck and at the station with the intended hull size. When the station is playable, compare both routes with the generator off, then compare the chart puzzle with and without power. Record route time, suit oxygen and whether the angler moves on after shutdown. These are future checks. The implementation status above comes from source inspection and existing playtest records.
