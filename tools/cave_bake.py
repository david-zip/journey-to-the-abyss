"""Bakes the cavern and the overhang roof into meshes for scenes/world.

    python tools/cave_bake.py

Run tools/world_map.py first: the mouth is shaped to the seabed it bakes.
Rock and water are described as a 3D distance field (negative is water inside the
cave), then turned into triangles with surface nets. World metres: x east, n north,
y up with the sea surface at 0. Godot z is -n. Needs numpy. All shapes are original.
"""
import json
import pathlib

import numpy as np

DATA = pathlib.Path(__file__).resolve().parent.parent / "scenes" / "world" / "data"
VOXEL = 3.0
CHUNK = 120.0
FAR = 40.0
# Where the rock face of the mouth hands over to the cavern, and the mouth's floor.
MOUTH_SEAM = 2495
MOUTH_FLOOR = -232.0
ROUGH = [(19.0, 2.6, 3), (8.0, 1.2, 4)]
rng = np.random.default_rng(2024)

# Name, centre x, n, radius x, radius n, floor depth, height, floor roughness.
CHAMBERS = [
    ("entrance", -170, 2770, 210, 135, 238, 62, 5.0),
    ("stalagmites", -540, 2975, 190, 135, 262, 66, 6.0),
    ("cathedral", 250, 2945, 210, 150, 318, 128, 9.0),
    ("gallery", -220, 3165, 250, 120, 384, 76, 10.0),
    ("air_pocket", 640, 3070, 95, 72, 178, 48, 4.0),
    ("grotto", -860, 2890, 100, 75, 224, 40, 3.0),
    ("research_base", -200, 3592, 270, 212, 628, 110, 1.5),
]
# The research base on the floor of the last chamber: its centre, and the ground it needs.
BASE = (-200, 3575)
BASE_ROOM = 178.0
# Passages: radius and points (x, centre y, n).
TUNNELS = {
    # Wide and low: about 46 m across and 14 m high.
    "mouth": (23.0, [(-170, -226, 2420), (-170, -226, 2470), (-186, -226, 2540), (-162, -226, 2610), (-170, -226, 2660)], 8.0),
    "to_stalagmites": (13.0, [(-300, -224, 2800), (-360, -234, 2870), (-405, -244, 2900), (-450, -247, 2940)]),
    "to_cathedral": (15.0, [(-20, -224, 2800), (40, -246, 2860), (60, -274, 2885), (110, -298, 2920)]),
    "stalagmites_down": (11.0, [(-500, -246, 3050), (-470, -290, 3130), (-420, -340, 3150), (-380, -362, 3160)]),
    "cathedral_down": (12.0, [(120, -302, 3030), (70, -336, 3110), (10, -360, 3130), (-60, -365, 3150)]),
    "to_air_pocket": (8.0, [(380, -290, 2990), (470, -250, 3060), (520, -200, 3050), (590, -162, 3070)]),
    "to_grotto": (8.0, [(-670, -246, 2950), (-730, -222, 2900), (-800, -208, 2890)]),
    # A low crawl linking the two upper chambers, and a dead end off the cathedral.
    "crawl": (7.0, [(-340, -230, 2720), (-430, -214, 2770), (-520, -238, 2870)]),
    "dead_end": (7.0, [(400, -300, 2880), (470, -318, 2830), (480, -350, 2780), (540, -356, 2760)]),
    # The way down toward the research base, which comes later.
    "descent": (15.0, [(-220, -372, 3210), (-205, -406, 3265), (-193, -470, 3315), (-202, -540, 3362), (-200, -603, 3405), (-200, -610, 3430)]),
}
# The cable's way through: into the mouth, across the entrance hall, through the
# cathedral, down to the gallery and into the descent.
CABLE_ROUTE = [
    # The first point is where the cable on the seabed outside ends.
    (-170, 2422), (-170, 2470), (-186, 2540), (-162, 2610), (-170, 2680), (-150, 2760), (-80, 2790), (-20, 2800),
    (40, 2860), (60, 2885), (110, 2920), (170, 2950), (150, 2990), (120, 3030), (70, 3110), (10, 3130),
    (-60, 3150), (-140, 3165), (-215, 3200), (-210, 3250), (-205, 3265), (-193, 3315), (-202, 3362),
    (-200, 3405), (-200, 3440), (-200, 3466), (-200, 3488),
]
# Where a debug jump puts the sub: name, x, n, heading in degrees.
CAVE_STARTS = [
    ("mouth", -170, 2455, 0), ("entrance", -165, 2680, 0), ("stalagmites", -455, 2945, 290),
    ("cathedral", 184, 2928, 73), ("gallery", -70, 3150, 280), ("grotto", -800, 2890, 270), ("air pocket", 585, 3070, 90), ("the end", -209, 3183, 343), ("research base", -200, 3428, 0),
]


# What was left in the cave: kind, east, north, heading in degrees. Human gear near
# the mouth gives way to older, eldritch stonework further in.
SITES = [
    ("crates", -178, 2532, 20), ("sled", -172, 2566, 340),
    ("work_lamp", -173, 2500, 0), ("work_lamp", -170, 2575, 0), ("work_lamp", -161, 2626, 0),
    ("camp", -212, 2752, 40), ("work_lamp", -203, 2743, 0), ("work_lamp", -150, 2735, 0), ("work_lamp", -125, 2790, 0),
    ("stakes", -478, 2950, 0), ("rack", -470, 2930, 60), ("arch_half", -515, 2972, 110), ("flicker_lamp", -482, 2938, 0),
    ("ring", 250, 2945, 0), ("flicker_lamp", 196, 2926, 0),
    ("fallen", -135, 3183, 70), ("fallen", -292, 3150, 10), ("toppled_gear", -105, 3135, 300), ("arch_half", -330, 3185, 200),
    ("drone", -885, 2888, 80), ("stone", 662, 3072, 250), ("log", 532, 2762, 0),
]
# How much room each kind needs free of stalagmites.
SITE_ROOM = {"ring": 62.0, "arch_half": 24.0, "camp": 20.0, "fallen": 20.0}


def noise3(x, y, z, scale, seed):
    grid = np.random.default_rng(seed).random((32, 32, 32)).astype(np.float32) - 0.5
    out = []
    for v in (x, y, z):
        f = v / scale
        i = np.floor(f).astype(np.int64)
        t = (f - i).astype(np.float32)
        out.append((i % 32, (i + 1) % 32, t * t * (3 - 2 * t)))
    (x0, x1, tx), (y0, y1, ty), (z0, z1, tz) = out
    a = grid[x0, y0, z0] * (1 - tx) + grid[x1, y0, z0] * tx
    b = grid[x0, y1, z0] * (1 - tx) + grid[x1, y1, z0] * tx
    c = grid[x0, y0, z1] * (1 - tx) + grid[x1, y0, z1] * tx
    e = grid[x0, y1, z1] * (1 - tx) + grid[x1, y1, z1] * tx
    return (a * (1 - ty) + b * ty) * (1 - tz) + (c * (1 - ty) + e * ty) * tz


def noise2(x, n, scale, seed):
    return noise3(x, n, np.zeros_like(x), scale, seed)


def chamber_floor(c, x, n):
    """Floor height of a chamber: rolling ground with a few broad terraces."""
    _name, _cx, _cn, _rx, _rn, depth, _h, rough = c
    base = -depth + rough * 2.0 * noise2(x, n, 55.0, depth) + rough * noise2(x, n, 21.0, depth + 1)
    ledge = noise2(x, n, 90.0, depth + 2)
    floor = base + np.where(ledge > 0.12, rough * 1.6, 0.0) * np.clip((ledge - 0.12) * 14, 0, 1)
    if _name == "research_base":
        # Levelled for the domes.
        flat = np.clip((190.0 - np.hypot(x - BASE[0], n - BASE[1])) / 20.0, 0, 1)
        floor = floor * (1 - flat) - depth * flat
    return floor


def chamber_shape(c, x, n):
    """Outline measure (below 1 is inside) and ceiling height."""
    _name, cx, cn, rx, rn, depth, height, _rough = c
    wx = x + 70 * noise2(x, n, 95.0, depth + 3) + 25 * noise2(x, n, 31.0, depth + 4)
    wn = n + 70 * noise2(x, n, 95.0, depth + 5) + 25 * noise2(x, n, 31.0, depth + 6)
    q = np.hypot((wx - cx) / rx, (wn - cn) / rn)
    dome = -depth + height * np.sqrt(np.clip(1.0 - q * q * 0.82, 0.0, 1.0))
    return q, dome + height * 0.35 * noise2(x, n, 42.0, depth + 7)


class Volume:
    def __init__(self, x0, x1, y0, y1, n0, n1):
        self.xs = np.arange(x0, x1 + VOXEL, VOXEL, dtype=np.float32)
        self.ys = np.arange(y0, y1 + VOXEL, VOXEL, dtype=np.float32)
        self.ns = np.arange(n0, n1 + VOXEL, VOXEL, dtype=np.float32)
        self.d = np.full((len(self.xs), len(self.ys), len(self.ns)), FAR, np.float32)

    def box(self, x0, x1, y0, y1, n0, n1):
        """Slices and coordinate arrays for a region."""
        cut = []
        for axis, low, high in ((self.xs, x0, x1), (self.ys, y0, y1), (self.ns, n0, n1)):
            a = max(int((low - axis[0]) / VOXEL), 0)
            b = min(int((high - axis[0]) / VOXEL) + 2, len(axis))
            if b <= a:
                return None
            cut.append(slice(a, b))
        x, y, n = np.meshgrid(self.xs[cut[0]], self.ys[cut[1]], self.ns[cut[2]], indexing="ij")
        return tuple(cut), x, y, n

    def carve(self, region, shape):
        cut = region[0]
        self.d[cut] = np.minimum(self.d[cut], shape.astype(np.float32))

    def fill(self, region, shape):
        """Puts rock where `shape` is negative."""
        cut = region[0]
        self.d[cut] = np.maximum(self.d[cut], (-shape).astype(np.float32))

    def roughen(self, layers):
        """Displaces the surface with noise, only near it."""
        near = np.nonzero(np.abs(self.d) < 14.0)
        x, y, n = self.xs[near[0]], self.ys[near[1]], self.ns[near[2]]
        for scale, strength, seed in layers:
            self.d[near] += strength * 2.0 * noise3(x, y, n, scale, seed)


def segment_distance(x, y, n, a, b):
    ax, ay, an = a
    dx, dy, dn = b[0] - ax, b[1] - ay, b[2] - an
    length = dx * dx + dy * dy + dn * dn
    t = np.clip(((x - ax) * dx + (y - ay) * dy + (n - an) * dn) / length, 0, 1)
    return np.sqrt((x - ax - dx * t) ** 2 + (y - ay - dy * t) ** 2 + (n - an - dn * t) ** 2), ay + dy * t


def tunnel(volume, radius, points, half_height=None):
    """A round passage, or with `half_height` a wide low one with a flat floor."""
    for a, b in zip(points, points[1:]):
        pad = radius * 1.8
        low = [min(a[i], b[i]) - pad for i in range(3)]
        high = [max(a[i], b[i]) + pad for i in range(3)]
        region = volume.box(low[0], high[0], low[1], high[1], low[2], high[2])
        if region is None:
            continue
        _cut, x, y, n = region
        if half_height is not None:
            flat, centre = segment_distance(x, np.zeros_like(y), n, (a[0], 0, a[2]), (b[0], 0, b[2]))
            level = (a[1] + b[1]) / 2.0
            wide = radius * (1.0 + 0.2 * noise3(x, y, n, 26.0, 7))
            oval = (np.hypot(flat / wide, (y - level) / half_height) - 1.0) * half_height
            volume.carve(region, np.maximum(oval, MOUTH_FLOOR - y))
            continue
        distance, centre = segment_distance(x, y, n, a, b)
        swell = 1.0 + 0.5 * noise3(x, y, n, 26.0, 7)
        # Flatter underfoot than overhead.
        volume.carve(region, np.maximum(distance - radius * swell, (centre - radius * 0.72) - y))


def spike(volume, x0, n0, base, tip, radius):
    """A stalagmite (tip above base) or stalactite (tip below)."""
    low, high = min(base, tip), max(base, tip)
    region = volume.box(x0 - radius - 4, x0 + radius + 4, low - 6, high + 6, n0 - radius - 4, n0 + radius + 4)
    if region is None:
        return
    _cut, x, y, n = region
    t = np.clip((y - base) / (tip - base), 0, 1)
    ridged = 1.0 + 0.35 * noise3(x, y, n, 7.0, 11)
    wide = radius * (1.0 - t) ** 1.25 * ridged + 1.1 * (1.0 - t)
    flat = np.hypot(x - x0, n - n0) - wide
    ends = np.maximum((low - (3 if base < tip else 0)) - y, y - (high + (3 if base > tip else 0)))
    volume.fill(region, np.maximum(flat, ends))


def column(volume, x0, n0, bottom, top, radius):
    """Floor to ceiling, waisted in the middle."""
    region = volume.box(x0 - radius * 2, x0 + radius * 2, bottom - 8, top + 8, n0 - radius * 2, n0 + radius * 2)
    _cut, x, y, n = region
    t = np.clip((y - bottom) / (top - bottom), 0, 1)
    wide = radius * (0.55 + 1.1 * (2 * t - 1) ** 4) * (1.0 + 0.45 * noise3(x, y, n, 11.0, 13))
    volume.fill(region, np.maximum(np.hypot(x - x0, n - n0) - wide, np.maximum(bottom - 6 - y, y - top - 6)))


def arch(volume, x0, n0, floor, span, height, thick, angle):
    """A natural bridge of rock rising from the floor."""
    reach = span / 2 + thick * 2
    region = volume.box(x0 - reach, x0 + reach, floor - 8, floor + height + thick * 2, n0 - reach, n0 + reach)
    _cut, x, y, n = region
    u = (x - x0) * np.cos(angle) + (n - n0) * np.sin(angle)
    v = -(x - x0) * np.sin(angle) + (n - n0) * np.cos(angle)
    ring = (np.hypot(u / (span / 2), (y - floor) / height) - 1.0) * min(span / 2, height)
    solid = np.hypot(ring, v) - thick * (1.0 + 0.4 * noise3(x, y, n, 9.0, 17))
    volume.fill(region, np.maximum(solid, floor - 7 - y))


def near_route(x, n, clearance):
    """True when a spot is close to the cable or a passage, which stay open."""
    paths = [CABLE_ROUTE] + [[(p[0], p[2]) for p in passage[1]] for passage in TUNNELS.values()]
    for path in paths:
        for a, b in zip(path, path[1:]):
            d = np.array(b, float) - a
            t = np.clip(np.dot(np.array((x, n), float) - a, d) / np.dot(d, d), 0, 1)
            if np.linalg.norm(np.array(a, float) + d * t - (x, n)) < clearance:
                return True
    if np.hypot(x - BASE[0], n - BASE[1]) < BASE_ROOM:
        return True
    for kind, sx, sn, _heading in SITES:
        if np.hypot(x - sx, n - sn) < SITE_ROOM.get(kind, 9.0) + clearance * 0.3:
            return True
    for _name, sx, sn, _heading in CAVE_STARTS:
        if np.hypot(x - sx, n - sn) < clearance + 6:
            return True
    return False


def spots(c, count, reach=0.85):
    """Random places inside a chamber."""
    _name, cx, cn, rx, rn = c[:5]
    out = []
    while len(out) < count:
        u, v = rng.uniform(-1, 1), rng.uniform(-1, 1)
        if u * u + v * v < reach * reach:
            out.append((cx + u * rx, cn + v * rn))
    return out


def levels(c, x, n):
    """Floor and ceiling heights of a chamber at one spot, or None outside it."""
    ax, an = np.array([x], np.float32), np.array([n], np.float32)
    q, ceiling = chamber_shape(c, ax, an)
    floor = chamber_floor(c, ax, an)
    if q[0] > 0.92 or ceiling[0] - floor[0] < 10:
        return None
    return float(floor[0]), float(ceiling[0])


def furnish(volume, c):
    name = c[0]
    # Stalagmites, stalactites, columns, arches, then how far they keep from the route.
    stalagmites, stalactites, columns = {
        "entrance": (34, 50, 3), "stalagmites": (230, 150, 12), "cathedral": (46, 130, 9),
        "gallery": (60, 90, 5), "air_pocket": (8, 70, 1), "grotto": (30, 40, 3),
        "research_base": (0, 60, 0),
    }[name]
    for x, n in spots(c, stalagmites):
        at = levels(c, x, n)
        if at and not near_route(x, n, 13):
            room = at[1] - at[0]
            # Many stubs, a few towers.
            tall = 2.5 + (min(room * 0.72, 46) - 2.5) * rng.random() ** 2.2
            spike(volume, x, n, at[0] - 1, at[0] + tall, rng.uniform(1.6, 3.4) + tall * 0.13)
    for x, n in spots(c, stalactites):
        at = levels(c, x, n)
        if at:
            room = at[1] - at[0]
            long = 2.0 + (min(room * 0.55, 40) - 2.0) * rng.random() ** 2.2
            if near_route(x, n, 13):
                long = min(long, max(room - 26, 4))
            spike(volume, x, n, at[1] + 4, at[1] - long, rng.uniform(1.3, 3.0) + long * 0.11)
    placed = 0
    for x, n in spots(c, columns * 6, 0.75):
        at = levels(c, x, n)
        if placed < columns and at and not near_route(x, n, 22):
            column(volume, x, n, at[0], at[1], rng.uniform(4.0, 9.0 if name == "cathedral" else 6.0))
            placed += 1
    rubble = {"grotto": 2, "research_base": 0}.get(name, 6)
    for x, n in spots(c, rubble, 0.8):
        at = levels(c, x, n)
        if at:
            for _rock in range(rng.integers(3, 8)):
                bx, bn = x + rng.uniform(-12, 12), n + rng.uniform(-12, 12)
                if not near_route(bx, bn, 12):
                    size = rng.random() ** 2.0
                    spike(volume, bx, bn, at[0] - 2, at[0] + 1.5 + 9.0 * size, 2.0 + 7.0 * size)


def build_cave():
    volume = Volume(-1000, 780, -689, -108, MOUTH_SEAM, 3840)
    for c in CHAMBERS:
        _name, cx, cn, rx, rn, depth, height, rough = c
        region = volume.box(cx - rx * 1.5, cx + rx * 1.5, -depth - rough * 4 - 8, -depth + height * 1.4 + 8, cn - rn * 1.5, cn + rn * 1.5)
        _cut, x, y, n = region
        flat_x, flat_n = x[:, 0, :], n[:, 0, :]
        q, ceiling = chamber_shape(c, flat_x, flat_n)
        floor = chamber_floor(c, flat_x, flat_n)
        side = (q - 1.0) * min(rx, rn)
        volume.carve(region, np.maximum(side[:, None, :], np.maximum(floor[:, None, :] - y, y - ceiling[:, None, :])))
    for passage in TUNNELS.values():
        tunnel(volume, *passage)
    volume.roughen(ROUGH)
    for c in CHAMBERS:
        furnish(volume, c)
    # Set pieces: arches to fly under, and a fallen-in pit rim in the lower gallery.
    for x, n, floor, span, height, thick, angle in [
        (-100, 2735, -240, 70, 30, 6.0, 1.2), (330, 2990, -320, 110, 58, 9.0, 0.4), (200, 2890, -320, 80, 40, 6.5, 2.2),
        (-300, 3170, -386, 90, 38, 8.0, 1.5), (-585, 3020, -264, 60, 30, 5.0, 0.9),
    ]:
        arch(volume, x, n, floor, span, height, thick, angle)
    return volume


def seabed(x, n):
    """The seabed height baked by world_map.py."""
    heights = np.fromfile(DATA / "heights.bin", "<i2").reshape(1351, 1201) * 0.05
    col = np.clip((x + 2600.0) / 4.0, 0, 1199.999)
    row = np.clip((n + 1800.0) / 4.0, 0, 1349.999)
    c, r = col.astype(int), row.astype(int)
    u, v = col - c, row - r
    low = heights[r, c] * (1 - u) + heights[r, c + 1] * u
    high = heights[r + 1, c] * (1 - u) + heights[r + 1, c + 1] * u
    return low * (1 - v) + high * v


def build_portal():
    """The rock face round the cave mouth: ribbed, with a brow jutting out above the
    opening, falling away to the seabed on both sides. It shares the cave's grid."""
    volume = Volume(-301, -40, -245, -128, 2399, MOUTH_SEAM + 6)
    x, y, n = np.meshgrid(volume.xs, volume.ys, volume.ns, indexing="ij")
    dx = x + 170.0
    # The brow is broken and uneven, deeper in some places than others.
    jut = 20.0 + 26.0 * noise3(x, y * 0.4, n * 0.3, 27.0, 67)
    brow = (jut * np.clip((y + 217.0 + 3 * noise3(x, y, n, 16.0, 68)) / 5.0, 0, 1) * np.clip((-188.0 - y) / 14.0, 0, 1)
            * np.clip(1 - (dx / 66.0) ** 2, 0, 1))
    # Ribs run down the face, but not across the opening.
    ribs = 14.0 * np.maximum(noise3(x, y * 0.22, n * 0.3, 21.0, 61), 0) * np.clip((np.abs(dx) - 22.0) / 14.0 + (y + 217.0) / 6.0, 0, 1)
    face = (2437.0 + 22 * noise3(x, y, n, 34.0, 62) + 9 * noise3(x, y, n, 12.0, 63) + 0.32 * (y + 219)
            + 2.2 * np.sin(y * 0.55 + 6 * noise3(x, y, n, 45.0, 64)) - brow - ribs)
    top = -164.0 - (np.abs(dx) / 82.0) ** 2.2 * 64.0 + 20 * noise3(x, y, n, 31.0, 65) + 10 * noise3(x, y, n, 11.0, 66)
    massif = np.minimum(n - face, top - y)
    # The seabed is repeated just out of sight, except in the opening, where it is the floor.
    bed = seabed(x[:, 0, :], n[:, 0, :])[:, None, :]
    opening = (np.abs(dx) < 34.0) & (n > 2418.0)
    ground = np.where(opening, np.minimum(bed, MOUTH_FLOOR), bed - 6.0) - y
    volume.d = np.clip(np.maximum(massif, ground), -FAR, FAR).astype(np.float32)
    tunnel(volume, *TUNNELS["mouth"])
    volume.roughen(ROUGH)
    # Teeth of rock under the brow.
    for _ in range(46):
        sx, sn = rng.uniform(-215, -125), rng.uniform(2420, 2440)
        spike(volume, sx, sn, -212, -218 - rng.uniform(1.0, 4.5), rng.uniform(1.0, 2.0))
    return volume


def surface_nets(volume):
    """Vertices and triangles on the water/rock boundary."""
    d = volume.d
    water = d < 0
    nx, ny, nz = d.shape
    corners = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    count = sum(water[i:nx - 1 + i, j:ny - 1 + j, k:nz - 1 + k].astype(np.int8) for i, j, k in corners)
    cells = np.nonzero((count > 0) & (count < 8))
    values = np.stack([d[cells[0] + i, cells[1] + j, cells[2] + k] for i, j, k in corners], axis=1)
    total = np.zeros((len(cells[0]), 3))
    crossings = np.zeros(len(cells[0]))
    for a in range(8):
        for b in range(a + 1, 8):
            if sum(abs(p - q) for p, q in zip(corners[a], corners[b])) != 1:
                continue
            va, vb = values[:, a], values[:, b]
            hit = (va < 0) != (vb < 0)
            t = va[hit] / (va[hit] - vb[hit])
            total[hit] += np.array(corners[a]) + (np.array(corners[b]) - np.array(corners[a])) * t[:, None]
            crossings[hit] += 1
    local = total / crossings[:, None]
    origin = np.array([volume.xs[0], volume.ys[0], volume.ns[0]])
    positions = origin + (np.stack(cells, axis=1) + local) * VOXEL
    index = np.full((nx - 1, ny - 1, nz - 1), -1, np.int32)
    index[cells] = np.arange(len(cells[0]))
    quads = []
    for axis in range(3):
        u, v = (axis + 1) % 3, (axis + 2) % 3
        low = [slice(None)] * 3
        high = [slice(None)] * 3
        low[axis] = slice(0, -1)
        high[axis] = slice(1, None)
        edges = np.array(np.nonzero(water[tuple(low)] != water[tuple(high)]))
        inside = (edges[u] > 0) & (edges[v] > 0) & (edges[u] < d.shape[u] - 1) & (edges[v] < d.shape[v] - 1)
        edges = edges[:, inside]
        around = []
        for du, dv in ((-1, -1), (0, -1), (0, 0), (-1, 0)):
            cell = edges.copy()
            cell[u] += du
            cell[v] += dv
            around.append(index[cell[0], cell[1], cell[2]])
        quad = np.stack(around, axis=1)
        keep = (quad >= 0).all(axis=1)
        quad = quad[keep]
        # Godot's front faces are clockwise; they must look into the water.
        from_low = water[edges[0], edges[1], edges[2]][keep]
        quad[from_low] = quad[from_low][:, ::-1]
        quads.append(quad)
    quad = np.concatenate(quads)
    triangles = np.concatenate([quad[:, [0, 1, 2]], quad[:, [0, 2, 3]]])
    # To Godot space (z = -n).
    positions[:, 2] *= -1
    a, b, c = (positions[triangles[:, i]] for i in range(3))
    faces = np.cross(c - a, b - a)
    normals = np.zeros_like(positions)
    for corner in range(3):
        np.add.at(normals, triangles[:, corner], faces)
    normals /= np.maximum(np.linalg.norm(normals, axis=1), 1e-6)[:, None]
    return positions.astype(np.float32), normals.astype(np.float32), triangles.astype(np.int32)


def wall_colours(positions, normals):
    """The same bare grey rock as the seabed and far wall, so the face belongs to them."""
    x, y, z = positions.T
    rock = (np.array((92, 92, 94)) / 255.0) ** 2.2
    shade = 1.0 + 0.5 * noise3(x, y, z, 30.0, 71) + 0.16 * np.sin(y * 0.55 + 4 * noise3(x, y, z, 40.0, 72))
    colour = rock[None, :] * shade[:, None]
    alpha = np.where(normals[:, 1] < -0.25, 1.0, 0.0)
    grey = np.clip(np.column_stack([colour, alpha]) * 255, 0, 255)
    # Deeper in, the grey gives way to the cavern's own rock, so no seam shows.
    inward = (np.clip((-z - 2460.0) / (MOUTH_SEAM - 2460.0), 0, 1) * np.clip((-215.0 - y) / 6.0 + 1, 0, 1))[:, None]
    return (grey * (1 - inward) + colours(positions, normals) * inward).astype(np.uint8)


def colours(positions, normals):
    """Banded limestone with paler formations; alpha marks ceilings for the cutaway view."""
    x, y, z = positions.T
    base = np.array((0.16, 0.14, 0.13))
    mottle = 1.0 + 0.9 * noise3(x, y, z, 17.0, 51) + 0.35 * np.sin(y * 0.55 + 4 * noise3(x, y, z, 40.0, 52))
    colour = base[None, :] * mottle[:, None]
    pale = np.clip(noise3(x, y, z, 60.0, 53) * 4, 0, 1)[:, None]
    colour = colour * (1 - pale) + np.array((0.34, 0.29, 0.22))[None, :] * mottle[:, None] * pale
    rust = np.clip((noise3(x, y, z, 75.0, 54) - 0.12) * 6, 0, 1)[:, None]
    colour = colour * (1 - rust) + np.array((0.24, 0.10, 0.05))[None, :] * rust
    colour[normals[:, 1] > 0.75] *= 1.25
    alpha = np.where(normals[:, 1] < -0.25, 1.0, 0.0)
    return np.clip(np.column_stack([colour, alpha]) * 255, 0, 255).astype(np.uint8)


def write_mesh(stream, label, positions, normals, triangles, chunks):
    colour = (wall_colours if label == "portal" else colours)(positions, normals)
    centre = positions[triangles].mean(axis=1)
    keys = np.stack([np.floor(centre[:, 0] / CHUNK), np.floor(centre[:, 2] / CHUNK)], axis=1).astype(int)
    for key in np.unique(keys, axis=0):
        mine = triangles[(keys == key).all(axis=1)]
        used, remapped = np.unique(mine, return_inverse=True)
        offset = stream.tell()
        stream.write(positions[used].astype("<f4").tobytes())
        stream.write(normals[used].astype("<f4").tobytes())
        stream.write(colour[used].tobytes())
        stream.write(remapped.astype("<i4").tobytes())
        chunks.append({"part": label, "offset": offset, "vertices": int(len(used)), "indices": int(remapped.size)})


def floor_under(volume, x, n, from_y):
    """Height of the first rock below a point in the water."""
    if n < volume.ns[0]:
        return MOUTH_FLOOR + 0.4
    i = int(round((x - volume.xs[0]) / VOXEL))
    k = int(round((n - volume.ns[0]) / VOXEL))
    j = int(round((from_y - volume.ys[0]) / VOXEL))
    while j > 0 and volume.d[i, j, k] < 0:
        j -= 1
    return float(volume.ys[j]) + VOXEL * 0.7


def surface_at(volume, x, n, from_y):
    """The floor below a point in the water, found between voxels."""
    if n < volume.ns[0]:
        return MOUTH_FLOOR
    i = int(round((x - volume.xs[0]) / VOXEL))
    k = int(round((n - volume.ns[0]) / VOXEL))
    j = int(round((from_y - volume.ys[0]) / VOXEL))
    while j < len(volume.ys) - 1 and volume.d[i, j, k] >= 0:
        j += 1
    while j > 0 and volume.d[i, j, k] < 0:
        j -= 1
    rock, water = volume.d[i, j, k], volume.d[i, j + 1, k]
    return float(volume.ys[j] + VOXEL * rock / max(rock - water, 1e-6))


def sample(volume, point):
    i, j, k = (int(round((point[a] - axis[0]) / VOXEL)) for a, axis in enumerate((volume.xs, volume.ys, volume.ns)))
    return float(volume.d[i, j, k])


def shaft_writing(volume):
    """Spots on the wall of the way down, closer together the deeper it goes."""
    points = TUNNELS["descent"][1]
    pieces = [(np.array(a, float), np.array(b, float)) for a, b in zip(points, points[1:])]
    total = sum(np.linalg.norm(b - a) for a, b in pieces)
    spots_found, travelled, aim = [], 0.0, 0.0
    for a, b in pieces:
        length = np.linalg.norm(b - a)
        along = (b - a) / length
        side = np.cross(along, (1.0, 0.0, 0.0))
        side /= np.linalg.norm(side)
        other = np.cross(along, side)
        step = 0.0
        while step < length:
            deeper = (travelled + step) / total
            centre = a + along * step
            for _ in range(1 + int(deeper * 4)):
                aim += 2.4
                out = side * np.cos(aim) + other * np.sin(aim)
                reach = 0.0
                while reach < 30.0 and sample(volume, centre + out * reach) < 0:
                    reach += 1.0
                if 3.0 < reach < 30.0:
                    wall = centre + out * (reach - 1.3)
                    spots_found.append([round(float(v), 1) for v in (*wall, *(-out))])
            step += 11.0 - 6.0 * deeper
        travelled += length
    return spots_found


def route_height(x, n):
    """Roughly where the middle of the water is along the route."""
    best, height = 1e9, None
    for passage in TUNNELS.values():
        points = passage[1]
        for a, b in zip(points, points[1:]):
            d = np.array((b[0] - a[0], b[2] - a[2]), float)
            t = np.clip(np.dot((x - a[0], n - a[2]), d) / np.dot(d, d), 0, 1)
            away = np.hypot(a[0] + d[0] * t - x, a[2] + d[1] * t - n)
            if away < best:
                best, height = away, a[1] + (b[1] - a[1]) * t
    if best < 6:
        return height
    for c in CHAMBERS:
        at = levels(c, x, n)
        if at:
            return at[0] + 14
    return height


def lay_cable(cave, portal):
    """The cable every 2 m, lying on whatever floor is there and spanning the dips."""
    flat = []
    for a, b in zip(CABLE_ROUTE, CABLE_ROUTE[1:]):
        steps = max(int(np.ceil(np.hypot(b[0] - a[0], b[1] - a[1]) / 2.0)), 1)
        flat += [(a[0] + (b[0] - a[0]) * t / steps, a[1] + (b[1] - a[1]) * t / steps) for t in range(steps)]
    flat.append(CABLE_ROUTE[-1])
    heights = []
    for x, n in flat:
        volume = portal if n < MOUTH_SEAM else cave
        i, k = int(round((x - volume.xs[0]) / VOXEL)), int(round((n - volume.ns[0]) / VOXEL))
        j = int(round((route_height(x, n) - volume.ys[0]) / VOXEL))
        while j < len(volume.ys) - 2 and volume.d[i, j, k] >= 0:
            j += 1
        while j > 0 and volume.d[i, j, k] < 0:
            j -= 1
        rock, water = volume.d[i, j, k], volume.d[i, j + 1, k]
        floor = float(volume.ys[j] + VOXEL * rock / max(rock - water, 1e-6))
        # Outside the opening the seabed is still there, and the cable lies on it.
        if n < 2424:
            floor = max(floor, float(seabed(np.array(x), np.array(n))))
        heights.append(floor + 0.45)
    heights = np.array(heights)
    # Highest neighbour, then the average of those: never below the floor itself.
    raised = np.array([heights[max(i - 2, 0):i + 3].max() for i in range(len(heights))])
    smooth = np.array([raised[max(i - 2, 0):i + 3].mean() for i in range(len(raised))])
    # Meet the outside half exactly, then settle onto the cave floor.
    first = float(seabed(np.array(flat[0][0]), np.array(flat[0][1]))) + 0.4
    blend = np.clip(np.arange(len(smooth)) / 8.0, 0, 1)
    smooth = first + (smooth - first) * blend
    return [[round(float(x), 2), round(float(y), 2), round(float(n), 2)] for (x, n), y in zip(flat, smooth)]


# --- Bioluminescent growth ---
# Natural life is small, calm and blue-green or warm. The artifacts distort whatever
# grows near them: larger, coiled, the colour of the writing, leaning toward the stone
# and pulsing with it.
ELDRITCH = (0.30, 1.0, 0.50)
# Per space: (kind, surface, patches, per patch, size from, size to, colour)
HABITATS = {
    "entrance": [("polyps", "floor", 46, 12, 0.7, 1.6, (0.15, 0.85, 1.0)), ("anemone", "floor", 14, 6, 0.8, 1.8, (0.20, 1.0, 0.80)),
                 ("strands", "ceiling", 14, 7, 0.8, 2.0, (0.30, 0.90, 1.0))],
    "stalagmites": [("fungus", "floor", 55, 10, 0.8, 2.4, (1.0, 0.55, 0.15)), ("fungus", "wall", 45, 8, 0.6, 1.8, (1.0, 0.35, 0.35)),
                    ("strands", "ceiling", 20, 7, 0.8, 1.8, (1.0, 0.70, 0.30))],
    "cathedral": [("polyps", "floor", 24, 9, 0.6, 1.2, (0.15, 0.80, 1.0)), ("veins", "floor", 40, 6, 1.2, 3.0, ELDRITCH),
                  ("strands", "ceiling", 10, 6, 1.0, 2.2, (0.20, 0.90, 0.80))],
    "gallery": [("pods", "floor", 40, 7, 0.7, 2.2, (0.65, 0.30, 1.0)), ("veins", "wall", 30, 5, 1.0, 2.6, (0.55, 0.25, 0.95)),
                ("polyps", "floor", 12, 8, 0.5, 1.0, (0.35, 0.40, 1.0)), ("strands", "ceiling", 20, 7, 1.0, 2.4, (0.70, 0.45, 1.0))],
    "grotto": [("crystals", "floor", 26, 9, 0.8, 2.4, (0.55, 0.35, 1.0)), ("anemone", "floor", 30, 10, 0.8, 2.0, (0.10, 1.0, 0.75)),
               ("fungus", "wall", 20, 7, 0.6, 1.6, (0.20, 0.75, 1.0)), ("strands", "ceiling", 16, 8, 0.7, 1.6, (0.30, 0.90, 1.0))],
    "research_base": [("veins", "floor", 30, 6, 1.0, 2.6, ELDRITCH), ("polyps", "floor", 20, 8, 0.6, 1.2, (0.15, 0.70, 1.0)),
                      ("strands", "ceiling", 14, 7, 1.0, 2.2, (0.30, 0.85, 1.0))],
    "air_pocket": [("strands", "ceiling", 44, 11, 1.0, 3.2, (1.0, 0.72, 0.20)), ("polyps", "floor", 20, 10, 0.6, 1.4, (1.0, 0.85, 0.35))],
}
# Artifacts: east, height guess, north, reach, how strongly they twist what grows.
SOURCES = [
    (250, -295, 2945, 85.0, 1.0), (-515, -250, 2972, 42.0, 0.85), (-330, -378, 3185, 45.0, 0.8),
    (-135, -378, 3183, 35.0, 0.75), (-292, -378, 3150, 35.0, 0.75), (662, -170, 3072, 30.0, 0.85),
    (532, -355, 2762, 22.0, 0.8),
    # Something has got into the base's far side.
    (-196, -620, 3700, 40.0, 0.75),
]


def influence(point):
    """Strength of the nearest pull on a point (Godot space) and where it comes from."""
    x, y, n = point[0], point[1], -point[2]
    best, source = 0.0, None
    for sx, sy, sn, reach, weight in SOURCES:
        away = np.sqrt((x - sx) ** 2 + ((y - sy) * 1.5) ** 2 + (n - sn) ** 2)
        s = weight * np.exp(-(away / reach) ** 2)
        if s > best:
            best, source = s, np.array((sx, sy + 12.0, -sn))
    if 3195 < n < 3425 and abs(x + 210) < 45 and y < -360:
        # The way down: stronger the deeper it goes.
        s = float(np.clip((-y - 365.0) / 110.0, 0.2, 1.0))
        if s > best:
            best, source = s, np.array((x, y - 20.0, -(n + 10.0)))
    return float(best), source


# The large weird flora, per space: wall mushrooms, branching kelp, lantern stalks.
GIANTS = {
    "entrance": (7, 8, 6), "stalagmites": (22, 12, 10), "cathedral": (20, 34, 16),
    "gallery": (18, 30, 18), "grotto": (14, 16, 10), "air_pocket": (6, 4, 4),
}
GIANT_COLOURS = {"shelf": (0.85, 0.30, 0.75), "kelp": (0.20, 0.55, 0.90), "lantern": (1.0, 0.45, 0.25)}


def headroom(volume, point):
    """How far the water reaches above a point (Godot space)."""
    i = int(round((point[0] - volume.xs[0]) / VOXEL))
    k = int(round((-point[2] - volume.ns[0]) / VOXEL))
    j = int(round((point[1] - volume.ys[0]) / VOXEL)) + 1
    start = j
    while j < len(volume.ys) - 1 and volume.d[i, j, k] < 0:
        j += 1
    return (j - start) * VOXEL


def grow_giants(grown, volume, centre, normal, area, line, gear, claimed_by):
    dice = np.random.default_rng(19)
    taken = []
    for name, counts in GIANTS.items():
        inside = claimed_by == name
        for kind, count in zip(("shelf", "kelp", "lantern"), counts):
            surface = np.abs(normal[:, 1]) < 0.4 if kind == "shelf" else normal[:, 1] > 0.7
            pool = np.nonzero(inside & surface)[0]
            if len(pool) == 0:
                continue
            placed = 0
            for index in dice.choice(pool, count * 12, p=area[pool] / area[pool].sum()):
                if placed >= count:
                    break
                point = centre[index]
                # Well clear of the cable and the gear, and not stacked on each other.
                if np.min(np.hypot(line[:, 0] - point[0], line[:, 2] - point[2])) < (5.0 if kind == "shelf" else 9.0):
                    continue
                if np.min(np.hypot(gear[:, 0] - point[0], gear[:, 1] - point[2])) < 9.0:
                    continue
                if any(np.sum((point - other) ** 2) < 7.0 ** 2 for other in taken):
                    continue
                strength, _source = influence(point)
                mix = min(strength * 1.4, 1.0)
                colour = [GIANT_COLOURS[kind][i] * (1 - mix) + ELDRITCH[i] * mix for i in range(3)]
                if kind == "shelf":
                    size = dice.uniform(2.2, 4.5) * (1.0 + 0.7 * strength)
                    # Caps stay level and point away from the wall.
                    out = np.array((normal[index][0], 0.0, normal[index][2]))
                    up = out / max(np.linalg.norm(out), 1e-6)
                    point = point - up * 0.5
                else:
                    room = headroom(volume, point)
                    tall = dice.uniform(6.0, 13.0) if kind == "kelp" else dice.uniform(3.5, 7.5)
                    size = min(tall * (1.0 + 0.6 * strength), room * 0.65)
                    if size < 3.0:
                        continue
                    up = np.array((0.0, 1.0, 0.0))
                    point = point - up * 0.3
                taken.append(centre[index])
                placed += 1
                grown.setdefault(kind, []).append(
                    [round(float(v), 2) for v in (*point, *up, size, *colour, strength, dice.random())])


# Per space: giant glowing mushrooms, and long curtains hanging from the ceiling.
TOWERS = {
    "entrance": (3, 10), "stalagmites": (9, 22), "cathedral": (8, 20),
    "gallery": (7, 22), "grotto": (7, 14), "air_pocket": (2, 8),
}
TOADSTOOL_COLOURS = [(0.20, 0.80, 1.0), (1.0, 0.50, 0.20), (0.80, 0.35, 1.0), (0.25, 1.0, 0.70)]


def drop(volume, point):
    """How far the water reaches below a point (Godot space)."""
    i = int(round((point[0] - volume.xs[0]) / VOXEL))
    k = int(round((-point[2] - volume.ns[0]) / VOXEL))
    j = int(round((point[1] - volume.ys[0]) / VOXEL)) - 1
    start = j
    while j > 0 and volume.d[i, j, k] < 0:
        j -= 1
    return (start - j) * VOXEL


def grow_towers(grown, volume, centre, normal, area, line, claimed_by):
    dice = np.random.default_rng(53)
    avoid = np.array([(x, -n) for _kind, x, n, _h in SITES] + [(x, -n) for _name, x, n, _h in CAVE_STARTS])
    taken = []
    for name, (stools, curtains) in TOWERS.items():
        inside = claimed_by == name
        for kind, count, surface, apart in (("toadstool", stools, normal[:, 1] > 0.75, 14.0), ("curtain", curtains, normal[:, 1] < -0.6, 8.0)):
            pool = np.nonzero(inside & surface)[0]
            if len(pool) == 0:
                continue
            placed = 0
            for index in dice.choice(pool, count * 30, p=area[pool] / area[pool].sum()):
                if placed >= count:
                    break
                point = centre[index]
                if any(np.hypot(point[0] - other[0], point[2] - other[2]) < apart for other, what in taken if what == kind):
                    continue
                flat = np.hypot(line[:, 0] - point[0], line[:, 2] - point[2])
                strength, _source = influence(point)
                if kind == "toadstool":
                    # Solid, so it stays well off the cable, the jumps and the ruins.
                    if flat.min() < 16.0 or np.min(np.hypot(avoid[:, 0] - point[0], avoid[:, 1] - point[2])) < 14.0:
                        continue
                    if np.hypot(point[0] - 250, -point[2] - 2945) < 52.0:
                        continue
                    size = min(dice.uniform(7.0, 15.0) * (1.0 + 0.3 * strength), headroom(volume, point) * 0.6)
                    if size < 5.0:
                        continue
                    up = np.array((0.0, 1.0, 0.0))
                    point = point - up * 0.5
                    colour = TOADSTOOL_COLOURS[int(dice.integers(len(TOADSTOOL_COLOURS)))]
                else:
                    room = drop(volume, point)
                    size = min(dice.uniform(6.0, 17.0), room * 0.6)
                    # Over the cable they stop well above the sub.
                    if flat.min() < 9.0:
                        size = min(size, room - 18.0)
                    if size < 4.0:
                        continue
                    up = np.array((0.0, -1.0, 0.0))
                    point = point - up * 0.4
                    colour = [(0.30, 0.90, 1.0), (1.0, 0.72, 0.28), (0.70, 0.45, 1.0)][int(dice.integers(3))]
                mix = min(strength * 1.4, 1.0)
                colour = [colour[i] * (1 - mix) + ELDRITCH[i] * mix for i in range(3)]
                taken.append((centre[index], kind))
                placed += 1
                grown.setdefault(kind, []).append(
                    [round(float(v), 2) for v in (*point, *up, size, *colour, strength, dice.random())])


def grow_hybrids(grown, centre, normal, area, line):
    """Half plant, half animal, only at the far end: round the head of the way down
    and on the ledges inside it."""
    dice = np.random.default_rng(31)
    taken = []
    north = -centre[:, 2]
    end = ((np.hypot(centre[:, 0] + 214, north - 3196) < 46) & (centre[:, 1] < -350) & (normal[:, 1] > 0.7))
    down = ((np.abs(centre[:, 0] + 208) < 42) & (north > 3222) & (centre[:, 1] < -362) & (normal[:, 1] > 0.25))
    kinds = ("slumped", "ribcage", "grasper")
    for region, count, low, high in ((end, 18, 2.4, 4.6), (down, 12, 1.8, 3.6)):
        pool = np.nonzero(region)[0]
        placed = 0
        for index in dice.choice(pool, count * 40, p=area[pool] / area[pool].sum()):
            if placed >= count:
                break
            point = centre[index]
            if np.min(np.sum((line - point) ** 2, axis=1)) < 5.0 ** 2:
                continue
            if any(np.sum((point - other) ** 2) < 5.0 ** 2 for other in taken):
                continue
            taken.append(point)
            up = normal[index] + (0.0, 1.2, 0.0)
            up /= np.linalg.norm(up)
            pallor = dice.uniform(0.0, 1.0)
            colour = [(0.95, 0.62, 0.58)[i] * (1 - pallor) + (0.68, 0.82, 0.60)[i] * pallor for i in range(3)]
            grown.setdefault(kinds[placed % 3], []).append(
                [round(float(v), 2) for v in (*point, *up, dice.uniform(low, high), *colour, 1.0, dice.random())])
            placed += 1


def grow(positions, triangles, volume, cable):
    a, b, c = (positions[triangles[:, i]].astype(float) for i in range(3))
    face = np.cross(c - a, b - a)
    area = np.linalg.norm(face, axis=1) / 2.0
    normal = face / np.maximum(np.linalg.norm(face, axis=1), 1e-9)[:, None]
    centre = (a + b + c) / 3.0
    surfaces = {"floor": normal[:, 1] > 0.62, "wall": np.abs(normal[:, 1]) <= 0.5, "ceiling": normal[:, 1] < -0.62}
    line = np.array([(p[0], p[1], -p[2]) for p in cable])
    gear = np.array([(x, -n) for kind, x, n, _h in SITES if kind not in ("ring", "arch_half", "fallen", "stone")])
    grown = {}
    coils = []
    dice = np.random.default_rng(7)

    def place(kind, index, size, colour, hanging):
        u, v = dice.random(2)
        if u + v > 1:
            u, v = 1 - u, 1 - v
        point = a[index] + (b[index] - a[index]) * u + (c[index] - a[index]) * v
        if np.min(np.sum((line - point) ** 2, axis=1)) < 2.6 ** 2 or np.min(np.hypot(gear[:, 0] - point[0], gear[:, 1] - point[2])) < 5.0:
            return
        if np.hypot(point[0] - BASE[0], -point[2] - BASE[1]) < 178.0 and point[1] < -585:
            return
        strength, source = influence(point)
        up = np.array((0.0, -1.0, 0.0)) if hanging else normal[index].copy()
        # Near an artifact most things become the wrong shape.
        if strength > 0.18 and not hanging and dice.random() < strength:
            kind = "veins" if dice.random() < 0.55 else "coil"
        if kind == "coil":
            at = np.array((point[0], point[2]))
            if any(np.hypot(*(at - other)) < 3.4 for other in coils):
                return
            coils.append(at)
            size = max(size, 1.4) * dice.uniform(1.0, 1.8)
        if strength > 0.05:
            mix = min(strength * 1.5, 1.0)
            colour = tuple(colour[i] * (1 - mix) + ELDRITCH[i] * mix for i in range(3))
            size *= 1.0 + 0.9 * strength
            if kind != "veins" and not hanging:
                toward = source - point
                up = up + toward / max(np.linalg.norm(toward), 1e-6) * strength * 0.4
                up /= max(np.linalg.norm(up), 1e-6)
        grown.setdefault(kind, []).append(
            [round(float(v), 2) for v in (*point, *up, size, *colour, strength, dice.random())])

    def patches(inside, surface, count, members, make):
        pool = np.nonzero(inside & surfaces[surface])[0]
        if len(pool) == 0:
            return
        weight = area[pool] / area[pool].sum()
        for start in dice.choice(pool, count, p=weight):
            near = pool[np.sum((centre[pool] - centre[start]) ** 2, axis=1) < 6.0 ** 2]
            for index in dice.choice(near, members):
                make(index)

    claimed = np.zeros(len(triangles), bool)
    claimed_by = np.full(len(triangles), "", dtype=object)
    for name, cx, cn, rx, rn, depth, height, rough in CHAMBERS:
        inside = ((((centre[:, 0] - cx) / (rx * 1.15)) ** 2 + ((-centre[:, 2] - cn) / (rn * 1.15)) ** 2 < 1)
                  & (centre[:, 1] > -depth - rough * 4 - 6) & (centre[:, 1] < -depth + height * 1.4) & ~claimed)
        claimed |= inside
        claimed_by[inside] = name
        for kind, surface, count, members, low, high, colour in HABITATS[name]:
            patches(inside, surface, count, members,
                    lambda i: place(kind, i, dice.uniform(low, high), colour, surface == "ceiling"))
    # A thin scatter along the passages.
    passages = ~claimed & (-centre[:, 2] < 3195)
    patches(passages, "floor", 70, 6, lambda i: place("polyps", i, dice.uniform(0.4, 1.0), (0.12, 0.60, 1.0), False))
    # Crowding round each artifact, and veins creeping up the way down.
    for sx, sy, sn, reach, weight in SOURCES:
        around = (np.sum((centre - (sx, sy, -sn)) ** 2, axis=1) < (reach * 0.65) ** 2) & (centre[:, 1] < sy + 18)
        patches(around, "floor", int(reach * 0.45), 8, lambda i: place("coil", i, dice.uniform(0.6, 1.7), ELDRITCH, False))
    shaft = (-centre[:, 2] > 3195) & (np.abs(centre[:, 0] + 210) < 45) & (centre[:, 1] < -362)
    for surface in ("floor", "wall", "ceiling"):
        patches(shaft, surface, 34, 6, lambda i: place("veins", i, dice.uniform(0.9, 2.2), ELDRITCH, False))
    grow_giants(grown, volume, centre, normal, area, line, gear, claimed_by)
    grow_towers(grown, volume, centre, normal, area, line, claimed_by)
    grow_hybrids(grown, centre, normal, area, line)
    return grown


def main():
    cave = build_cave()
    portal = build_portal()
    chunks = []
    DATA.mkdir(parents=True, exist_ok=True)
    surface = None
    with open(DATA / "cave.bin", "wb") as stream:
        for label, volume in (("cave", cave), ("portal", portal)):
            positions, normals, triangles = surface_nets(volume)
            if label == "portal":
                # Drop what lies unseen under the seabed.
                centre = positions[triangles].mean(axis=1)
                east, north = centre[:, 0], -centre[:, 2]
                buried = (centre[:, 1] < seabed(east, north) - 3.0) & ~((np.abs(east + 170) < 34) & (north > 2418))
                triangles = triangles[~buried]
            if label == "cave":
                surface = (positions, triangles)
            write_mesh(stream, label, positions, normals, triangles, chunks)
            print(label, len(positions), "vertices", len(triangles), "triangles")

    cable = lay_cable(cave, portal)
    starts = []
    for name, x, n, heading in CAVE_STARTS:
        y = floor_under(cave, x, n, route_height(x, n))
        starts.append([name, x, round(y + (18.0 if name == "cathedral" else 6.0), 1), n, heading])

    grown = grow(*surface, cave, cable)
    (DATA / "cave_growth.json").write_text(json.dumps(grown), encoding="utf-8")
    print("growth", {kind: len(items) for kind, items in grown.items()})

    # Soft coloured light in each chamber, so the growth seems to light its rock.
    lamps = []
    for c in CHAMBERS:
        name, cx, cn = c[:3]
        tint = {"entrance": 0, "stalagmites": 1, "cathedral": 0, "gallery": 2, "air_pocket": 1, "grotto": 2, "research_base": 0}[name]
        for x, n in spots(c, 3, 0.6):
            at = levels(c, x, n)
            if at:
                lamps.append([round(x, 1), round(at[0] + (at[1] - at[0]) * 0.45, 1), round(n, 1), tint])

    sites = []
    for kind, x, n, heading in SITES:
        sites.append([kind, x, round(surface_at(cave, x, n, route_height(x, n) + 6.0), 1), n, heading])
    # The ring is large, so each of its stones needs its own footing.
    ring = []
    for index in range(7):
        around = 0.35 + index * 2 * np.pi / 7
        x, n = 250 + 40 * np.cos(around), 2945 + 40 * np.sin(around)
        ring.append([round(float(x), 1), round(surface_at(cave, x, n, -285.0), 1), round(float(n), 1)])

    meta = {
        "base": [BASE[0], round(surface_at(cave, BASE[0], BASE[1], -605.0), 1), BASE[1]],
        "chunks": chunks,
        "sites": sites,
        "ring": ring,
        "writing": shaft_writing(cave),
        # Seabed cells removed so the mouth passes into the far wall: x, x, n, n.
        "mouth": [-196, -144, 2424, 2496],
        "mouth_ceiling": -214.0,
        "cable": cable,
        "starts": starts,
        "chambers": [[c[0], c[1], -c[5], c[2], c[3], c[4], c[6]] for c in CHAMBERS],
        "lamps": lamps,
    }
    (DATA / "cave.json").write_text(json.dumps(meta), encoding="utf-8")
    print("cable points", len(cable), "starts", [(s[0], s[2]) for s in starts])
    print("cave.bin", (DATA / "cave.bin").stat().st_size // 1024, "KB")


main()
