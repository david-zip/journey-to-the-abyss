# Expedition blockout · layout sketch and dimensions

Working layout for the geometry pass described in the [expedition design](EXPEDITION_DESIGN.md). Every number here is provisional. World coordinates are metres, surface at `y = 0`, depth = `-y`. Heading `000°` is world `-Z` and `090°` is world `+X`. The source of truth for coordinates is `scenes/expedition/layout.gd`.

## Overhead (north up, heading 000°)

```
          x=-520              x=-180        x=-40        x=160
 z=-3200   +-----------------------------------------------+
           |                 DEEP FOREST ~2,000 m          |
           |        \     /          [STATION]             |
           |         \   /          (clearing)             |   forked ridge, base
           |          \ /                                  |   north-east of the fork
           |           |                                   |
 z=-2515   +---------[exit]--- mini-sub just inside -------+
                       |
                       |   deeper passage, 1,780 m of run,
                       |   505 m -> 1,970 m deep, two bends
                       |
 z=-690            [passage mouth]
                  ( cavern 170 x 210 )   large wreck, old chart in the bow break
 z=-480     ======[ MOUTH x=-170 ]=============================== far wall
                         .
                          .        open water, 524 m on heading 341°
                           .       (leviathan volume and ruins far below)
 z=0        ----------------.-[ANVIL x=0]----------------------- cliff edge
            |                 :                                |
            |    kelp         : coral trail        sand flats  |
  west      |    forest       :                     chimneys   |  east
  slab      |   (rib arch)    :  * arrival (0,470)  whale fall |  boulder
  ridge     |                                                  |  field
            |                  standing stone                  |
 z=1000     +------------------ south headwall ----------------+
           x=-550                                            x=550
```

## Side elevation (looking east, north to the left)

```
 depth
    8 m                                                        o start
  ~170 m  surface light gone
  320 m                              +====== upper shelf (1,000 m) ======|  headwall
                                     |cliff
  450 m        ______cavern_____    .|
  483 m       |  wreck    mouth <. .     <- 524 m of open water, descend 163 m
  510 m  ____/|_______________|      |
  ...    passage                     |
         /                           |
        /                            |      reserved: leviathan (~90 m)
 1,970 / mini-sub                    |
 2,000 m [forest + station]          |
  ...                                |
 3,500 m                             |....... [RUINS] directly below the crossing
```

## Provisional dimensions

| Item | Value |
| --- | --- |
| Current sub (hull) | 2.96 W × 2.78 H × 5.82 L m |
| Assumed larger sub | 5.0 W × 4.5 H × 11.0 L m, turns in place inside a 12.1 m circle |
| Diving suit (walker) | 0.84 m wide, 2.1 m tall, eye 1.8 m, 1.4 m/s |
| Upper shelf | 1,100 m east-west × 1,000 m north-south, floor 312–328 m |
| Arrival point | `(0, 470)`, 456 m south of the cliff landmark |
| Cliff landmark | "The Anvil", 26 m tall, at `(0, 14)` |
| Crossing | Anvil to cavern mouth: 524 m horizontal on 341°, shelf 320 m down to 483 m |
| Cavern mouth | 56 W × 36 H m (465–501 m deep), two fang rocks, a central pillar and a hanging tooth |
| Kelp forest | 320 × 480 m oval, 5,341 giant kelp about 4.3 m apart, 13–31 m tall, two 10 m lanes, rock mounds, undergrowth, plume growth, glow points and drifting specks; its own dim teal water. Only the mounds have collision and sonar returns |
| Area streaming | `area_streamer.gd`: all areas built on load; only those near the player are attached |
| Cavern | about 170 W × 210 L × 62 H m, floor 510 m |
| Large wreck | existing `Wreck.tscn`, about 55 m long, origin at 506 m depth |
| Passage | 32 W × 28 H m minimum, widening to 68 × 56 m at the mini-sub, about 40° slope |
| Forest | 680 × 685 m, floor about 2,000 m |
| Station clearing | 26 m radius, parked sub about 45 m from the airlock |
| Ruins | marker at 3,500 m, under the middle of the crossing |

## Pacing the sketch predicts

At half speed (4 m/s ahead, 2 m/s vertical):

| Leg | Distance | Time |
| --- | --- | --- |
| 8 m start to shelf | 312 m down | about 2.6 min |
| Arrival to Anvil, direct | 456 m | about 1.9 min |
| Shelf detour loop (arch, kelp, chimneys, Anvil) | about 1,800 m | about 7.5 min |
| Crossing | 524 m | about 2.2 min, of which about 1.9 min has neither cliff nor cavern within the 28 m headlight |
| Crossing with Full Sweep (160 m) | | about 0.9 min with neither in range |
| Passage descent | 1,465 m down | about 7 min at full trim, about 12 min at half trim |
| Passage exit to base | about 420 m | about 1.8 min |

Measured values are in the [expedition playtest record](EXPEDITION_PLAYTEST.md).

The crossing distance follows from the blind interval: long enough that the player has to trust a heading and a depth for well over a minute, short enough that a missed mouth can be searched.
