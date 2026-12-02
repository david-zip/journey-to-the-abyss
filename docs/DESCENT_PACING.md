# First-descent pacing

The descent should be unsettling with sonar off. The defining moment is looking back up and finding the surface gone while the seabed is still out of sight. Spawn depth, the 2 m/s half-down cruise, the 475 m gate and the wreck are unchanged.

## What happens by depth

| Depth | Behaviour |
| --- | --- |
| 8 to about 170 m | The surface underside and the natural light on the exterior fade together. Looking down is dark from the start. |
| 200 to 380 m | Water is near black. The headlight catches sparse motes that drift up past the glass. A downward ping transmits, runs a ring across the CRT and ends on `NO RETURN`. One hull creak plays at 285 m. |
| About 396 m | A downward ping returns its first mark, from the top of a new rock spire. Later pings read a shorter range. |
| About 479 m | With the headlight on, a thin edge of the spire shows in the left of the front window. |
| 482 to 494 m | A very dim fill opens up the shelf and the wreck. It shows without the headlight from about 484 m. |
| 498.6 m | A sub that never eases off strikes the shelf. |

## Measurements

Both columns come from `tests/descent_check.gd`: fresh `Dive.tscn` instances, scripted input events, 60 ticks per second, RTX 3060 Ti, Forward+/D3D12, 1152×648, dummy audio. "Visible" means at least 40 sampled pixels in the default seated view change by 3 or more 8-bit levels when terrain is hidden. It is a pixel threshold, which says nothing about whether a person notices.

| Measure | Before (`f9e23c4`) | After |
| --- | --- | --- |
| Gate time from half-down to 475 m | 234.02 s | 234.02 s |
| Surface last measurable looking up | about 130 m | 170 m |
| Terrain visible, headlight on | 300 m or shallower (first sample) | 479 m |
| Terrain visible, headlight off | 300 m or shallower (first sample) | 484 m |
| First downward return | 380 m | 395.9 m |
| Nearest range at 402 / 420 / 450 m | 100 / 80 / 50 m (at 400 / 420 / 450) | 79 / 63 / 50 m |
| Unbraked floor contact | 498.61 m | 498.61 m |
| Mean window brightness at 10 m, up / down | 0.381 / 0.075 | 0.381 / 0.038 |

Stopping clearance after the change, headlight on and sonar off: first sighting at 479 m, **Space** 3.0 s later at 485.03 m, hover at 486.20 m. The sub travels 1.17 m after **Space** and keeps **12.41 m** between hull and shelf floor. At half-down, the reaction time left after first sighting before floor contact is about 9 s.

## Tuning changes

| Key | Old | New | Reason |
| --- | --- | --- | --- |
| `directional_range` (new key, was a literal in `sonar.gd`) | 120 m | 100 m | At 120 m the new spire answered at 370 m, ahead of the 380–420 m band. Full Sweep stays at 160 m. |
| `water_dark_depth` | none | 200 m | Water colour reaches near black. |
| `hull_creak_depth` | none | 285 m | The one unprompted sound in the empty stretch. |
| `shelf_light_start_depth` / `shelf_light_full_depth` | none | 482 / 494 m | Opens the shelf after the first headlit rock. |
| `shelf_light_energy` | none | 0.3 | Dim enough that shapes stay silhouettes. |
| Headlight energy / attenuation (`vessel.gd`) | 4.0 / 1.0 | 6.0 / 0.7 | Makes motes and the first rock edge readable. Range and angle are unchanged. |
| `ExteriorFill` energy | 0.92 at every depth | 0.92 near the surface, 0 by `surface_fade_depth` | Terrain was lit at any depth. |

Exterior materials in `Trench.tscn`, `Wreck.tscn` and `Creature.tscn` now ignore ambient light, so the cabin keeps its previous ambient levels.

## Interface changes

- `PrototypeSonar` adds the `returned(echo)` signal, `frame_returns` and `directional_range`.
- `PrototypeDive` adds `creaks`.
- `ExteriorFill` has a unique name, and the environment background is now a sky using `scenes/trench/water_sky.gdshader`.
- `MarineSnow` is created under `Submarine` by `vessel.gd`.
- `StoneScatter/ApproachSpire` is a 23 m rock at `x=-66.5, z=68` with a matching hull in `RockColliders`.

## Reproduce

Open this branch's `project.godot` in Godot 4.7.2 and press **F5**.

**Sonar dive**

1. Press **F** to sit. Move the mouse up to look back at the surface.
2. Tap **Ctrl** twice for half-down and leave forward thrust neutral.
3. Tap **P** for sonar (it starts on Manual and Directional). Hold **right mouse**, pull the mouse down to the aim limit, and release.
4. Look back up now and then. Tap **Q** around 280 m, then at about 390, 400 and 420 m.

**Quiet dive**

1. Restart with a fresh **F5** run. Press **F**, tap **Ctrl** twice, leave sonar off.
2. Tap **H** for the headlight below 200 m.
3. Watch the depth gauge from 460 m. Tap **Space** when you see rock.

**Scripted check** (`$godot` is the Godot console executable):

```powershell
& $godot --headless --path . --fixed-fps 60 --script res://tests/descent_check.gd
& $godot --path . --fixed-fps 60 --audio-driver Dummy --disable-render-loop --resolution 1152x648 --script res://tests/descent_check.gd -- --capture-dir <folder>
```

The headless run covers sonar, timing and stopping. Only the rendered run covers visibility.

## Not verified: needs a human playtest

No one has flown this by hand at real speed, and no audio has been heard.

- Does the surface leave unnoticed, and does looking back up land? Captures show a flat dim field by 100 m, so the ripples may disappear sooner than the 8–180 m band suggests.
- Do the ripples near the surface shimmer in motion? Stills show a fairly regular dotted pattern toward the horizon.
- Is the 200–380 m stretch tense or only empty? Are the motes visible enough on your monitor to convey sinking?
- Are the ping, return blip and creak at the right volume and character?
- Is the 479 m sliver noticeable? It sits in the left of the front window and is deliberately faint.
- Does `NO RETURN` read as "sent, nothing there" without feeling like a prompt?
- The creature and wreck now show only where lit, apart from the dim shelf fill. Is an encounter still readable?
- The return leg at 455 m is darker than before. Is the blinking marker enough?

## Check results · 2026-12-02

Run on Godot 4.7.2.

| Check | Status | Evidence |
| --- | --- | --- |
| Import and 120-frame headless launch | Passed | Exit 0 |
| `tests/prototype_smoke.gd`, headless | Passed | 33 checks |
| `tests/slice_check.gd`, headless | Passed | 59 checks |
| `tests/mechanics_check.gd`, headless | Passed | 17 checks |
| `scenes/trench/rock_check.gd`, headless | Passed | 63 checks, including the new spire |
| `scenes/wreck/wreck_check.gd`, headless | Passed | 20 checks |
| `tests/descent_check.gd`, headless and rendered | Passed | Measurements above |
| `tests/slice_check.gd`, rendered | Passed with a caveat | 70 checks from a temporary copy that ignores window focus loss |
| Hand-flown F5 dives | Not run | Needs a player |
| Audible output | Not run | All runs used headless or dummy audio |

Rendered caveat: the unmodified `slice_check.gd` failed 4 checks in a long windowed run on a desktop in use. Its capture showed the cabin had released mouse capture. A second run that ignored focus loss still failed 3 survey checks, with the capture showing the view turned away from the plate, which the script never does. A third run passed with the view centred. Outside window input is the likely cause. Leave the test window alone, or the desktop idle, when running it rendered.

## Engine hum · playtest follow-up

Playtest report: the engine was inaudible below full power. The loop was a 49 Hz tone with one overtone, played at about -37 dB at slow and -34 dB at half. It now carries partials up to 392 Hz and follows the engine setting (the higher of thrust and trim), easing over about half a second. `SubAudio.step` takes that setting in place of `shaft_effort()`, which still drives what the creature hears.

| Setting | Volume | Pitch scale |
| --- | --- | --- |
| Neutral | -34 dB | 0.85 |
| Slow | -27 dB | 0.95 |
| Half | -22 dB | 1.08 |
| Full | -17 dB | 1.24 |
| Boost | -13 dB | 1.45 |

Levels were read back from the player with a dummy audio driver, except boost, which was not exercised. Whether each step is audible and comfortable is **Not run** and needs a listener.
