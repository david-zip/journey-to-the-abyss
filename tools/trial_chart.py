"""Draw the navigation trial sheet from the checked-in world and cavern bake."""

import json
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

DATA = Path(__file__).resolve().parent.parent / "scenes" / "world" / "data"
PAPER, INK, CABLE, ROUTE = "#eee4cb", "#203c42", "#845622", "#176d79"


def panel(ax, title, xlim, ylim, bar):
    ax.set(title=title, xlim=xlim, ylim=ylim, aspect="equal", facecolor=PAPER)
    ax.tick_params(colors=INK, labelsize=8)
    ax.grid(color=INK, alpha=.12)
    ax.set_xlabel("East grid (m)", color=INK, fontsize=9)
    ax.set_ylabel("North grid (m)", color=INK, fontsize=9)
    x = xlim[0] + (xlim[1] - xlim[0]) * .08
    y = ylim[0] + (ylim[1] - ylim[0]) * .06
    ax.plot([x, x + bar], [y, y], color=INK, lw=2)
    ax.text(x, y, f"{bar} m", color=INK, fontsize=8, va="bottom")
    ax.text(.92, .96, "↑ N", transform=ax.transAxes, color=INK, weight="bold")


def fix(ax, e, n, label, offset=(6, 4)):
    ax.scatter(e, n, s=12, zorder=5, color=INK)
    ax.annotate(label, (e, n), xytext=offset, textcoords="offset points", fontsize=9,
                color=INK, weight="bold", zorder=6,
                bbox={"facecolor": PAPER, "edgecolor": "none", "alpha": .92, "pad": 1.5})


world = json.loads((DATA / "world.json").read_text())
cave = json.loads((DATA / "cave.json").read_text())
nx = world["tiles_x"] * world["tile_cells"] + 1
depth = -np.fromfile(DATA / "heights.bin", dtype="<i2").reshape(-1, nx) * world["height_step"]
east = world["x0"] + np.arange(nx) * world["cell"]
north = world["n0"] + np.arange(depth.shape[0]) * world["cell"]

plt.rcParams.update({"text.color": INK, "axes.labelcolor": INK, "axes.edgecolor": INK})
fig, (reef, crossing, cavern) = plt.subplots(1, 3, figsize=(16, 9), facecolor=PAPER)
fig.subplots_adjust(left=.06, right=.98, top=.88, bottom=.18, wspace=.27)
fig.text(.06, .94, "REEF TO RESEARCH BASE", weight="bold", fontsize=25)
fig.text(.06, .91, "Navigation trial   •   North up   •   Bearings clockwise from north   •   Depths in metres")
panel(reef, "REEF & NEAR SHELF", (-730, 540), (-170, 1810), 250)
panel(crossing, "CHASM & FAR SHELF", (-460, 270), (1590, 2520), 100)
panel(cavern, "CAVERN", (-410, 710), (2380, 3570), 200)

for axis, levels in [(reef, [20, 50, 100, 150, 200, 400]),
                     (crossing, [200, 230, 300, 400, 500, 600, 700])]:
    lines = axis.contour(east, north, depth, levels=levels, colors=INK, linewidths=.55, alpha=.55)
    axis.clabel(lines, fmt="%d", fontsize=7, inline=True)
    for part in ("cable", "far_cable"):
        axis.plot(*np.asarray(world[part]).T, color=CABLE, linewidth=2)

fix(reef, 0, 0, "Ship return • 11 m")
fix(reef, 130, 450, "Rib arch")
fix(reef, -330, 760, "Anchor")
fix(reef, -300, 1360, "Sinkhole", (-55, 6))
fix(reef, -150, 1690, "Cable break", (-68, 4))
fix(crossing, -150, 1690, "Break • 180 m")
fix(crossing, -150, 2225, "Far cable • 220 m")
fix(crossing, -215, 2292, "Great wreck", (-67, 5))
fix(crossing, -170, 2422, "Mouth • 225 m")
crossing.plot([-150, -150], [1740, 2225], color=ROUTE, ls="--")
crossing.text(-138, 1990, "000°  ~535 m\nfrom the break", color=ROUTE, fontsize=9)
crossing.plot([-150, -141, -70, -150], [1727, 1790, 2290, 2290], color=ROUTE, ls=":", alpha=.8)

for name, e, _, n, ew, ns, _ in cave["chambers"]:
    if name in {"stalagmites", "grotto"}:
        continue
    angle = np.linspace(0, 2 * np.pi, 100)
    cavern.plot(e + ew * np.cos(angle), n + ns * np.sin(angle), color=INK, alpha=.28)
cable = np.asarray(cave["cable"])
cavern.plot(cable[:, 0], cable[:, 2], color=CABLE, lw=2)
cavern.plot([170, 230, 340, 380, 470, 520, 590], [2950, 2955, 2980, 2990, 3060, 3050, 3070], color=ROUTE, ls=":")
fix(cavern, -170, 2422, "Mouth • 225 m")
fix(cavern, -165, 2680, "Entrance • 225 m")
fix(cavern, 170, 2950, "Cathedral • 288 m")
fix(cavern, -60, 3150, "Gallery • 377 m")
fix(cavern, -215, 3200, "Shaft • 372 m", (-69, 9))
fix(cavern, -200, 3488, "Base • 628 m floor")
fix(cavern, 585, 3070, "High pocket", (-69, 9))

fig.text(.06, .115, "SHELF   Follow the survey cable close above the bottom. The last beacons fail. The cable ends at the broken winch house.", fontsize=11)
fig.text(.06, .082, "CROSSING   Hold 000° from the break. Descend to 220 m after the drop. Pass east of the wreck, then take 351° toward the mouth at 225 m.", fontsize=11)
fig.text(.06, .049, "CAVERN   Follow the cable through the lit chambers and down the sloping shaft. The dotted lines mark the east miss and the high-pocket branch.", fontsize=11)
fig.savefig(DATA / "trial_chart.png", dpi=120, facecolor=PAPER)
