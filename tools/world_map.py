"""Single source for the open world: draws the planning map and bakes the terrain.

    python tools/world_map.py

Writes docs/maps/open_world_draft3.png, and the height, biome and map data that
scenes/world loads. World metres: x east, n north, start at 0,0 (Godot z = -n).
Needs numpy and Pillow. All shapes here are original and procedural.
"""
import json
import pathlib

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = pathlib.Path(__file__).resolve().parent.parent
DATA = ROOT / "scenes" / "world" / "data"
rng = np.random.default_rng(11)

X0, X1, N0, N1 = -2650.0, 2250.0, -1850.0, 3640.0
S = 0.36  # pixels per metre
W, H = int((X1 - X0) * S), int((N1 - N0) * S)
PANEL = 640

xs = X0 + (np.arange(W) + 0.5) / S
ns = N1 - (np.arange(H) + 0.5) / S
X, Y = np.meshgrid(xs, ns)


def noise(X, Y, scale, seed):
    grid = np.random.default_rng(seed).random((64, 64))
    fx = (X / scale) % 64
    fy = (Y / scale) % 64
    ix, iy = fx.astype(int) % 64, fy.astype(int) % 64
    tx, ty = fx - ix, fy - iy
    tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
    jx, jy = (ix + 1) % 64, (iy + 1) % 64
    a = grid[iy, ix] * (1 - tx) + grid[iy, jx] * tx
    b = grid[jy, ix] * (1 - tx) + grid[jy, jx] * tx
    return a * (1 - ty) + b * ty - 0.5


def fbm(X, Y, scale, seed):
    return noise(X, Y, scale, seed) + 0.5 * noise(X, Y, scale / 2.3, seed + 1) + 0.25 * noise(X, Y, scale / 5.1, seed + 2)


def smooth(a, b, value):
    t = np.clip((value - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


B = {
    "reef": ("Coral reef", (232, 112, 128)),
    "grass": ("Seagrass meadow", (112, 176, 104)),
    "sand": ("White sand flats", (232, 214, 164)),
    "channel": ("Rock channels", (168, 142, 120)),
    "kelp": ("Kelp forest", (66, 118, 52)),
    "boulder": ("Boulder field and arches", (136, 128, 124)),
    "sponge": ("Sponge gardens and sea fans", (206, 132, 62)),
    "nodule": ("Pink algae nodule beds", (190, 132, 164)),
    "sink": ("Sinkholes", (84, 100, 128)),
    "silt": ("Silt plains", (116, 112, 98)),
    "ridge": ("Bare ridges and canyons", (96, 84, 80)),
    "seep": ("Vents and cold seeps", (170, 84, 48)),
    "mix": ("Mixed sand and rock", (152, 160, 138)),
    "thicket": ("Giant kelp to the surface", (30, 74, 38)),
    "mushroom": ("Giant mushroom grove", (150, 96, 188)),
}
# x, n, long radius, short radius, angle in degrees, biome
SEEDS = [
    (0, 20, 430, 300, 20, "reef"), (-390, 250, 280, 130, 60, "reef"), (520, -330, 300, 150, -30, "reef"),
    (-1050, 380, 230, 120, 10, "reef"), (230, 560, 180, 90, 70, "reef"),
    (-650, -520, 560, 270, -25, "grass"), (820, -900, 380, 260, 35, "grass"), (-1250, 80, 260, 200, 0, "grass"),
    (730, 0, 400, 330, 70, "sand"), (80, -720, 520, 230, 5, "sand"), (-200, -1250, 420, 180, -10, "sand"),
    (-1420, -300, 520, 210, 75, "channel"), (320, -1260, 460, 150, 20, "channel"), (-780, -1100, 260, 190, 0, "channel"),
    (-260, 720, 640, 290, 18, "kelp"), (480, 520, 380, 130, 48, "kelp"), (-960, 940, 380, 190, -38, "kelp"),
    (250, 1130, 330, 200, -15, "kelp"), (-430, 1130, 460, 230, 8, "kelp"), (-1580, 520, 250, 130, 55, "kelp"),
    (720, 800, 360, 280, 0, "boulder"), (-1560, 1220, 350, 220, 30, "boulder"), (1550, -520, 380, 200, -55, "boulder"),
    (1320, 180, 400, 300, 25, "sink"), (-280, 1350, 170, 100, 0, "sink"),
    (1660, 620, 420, 230, 65, "sponge"), (-1230, -880, 430, 300, 15, "mushroom"), (420, 1330, 430, 170, 8, "sponge"),
    (-760, 1380, 480, 180, -12, "nodule"), (1200, 1180, 380, 230, 30, "nodule"),
    (-250, 1550, 520, 150, 5, "silt"), (1320, 1500, 460, 160, -8, "silt"),
    (-1420, 1560, 480, 150, 20, "ridge"), (520, 1620, 440, 130, -15, "ridge"),
    (1420, -1020, 300, 220, -30, "ridge"),
    (-780, 1660, 230, 120, 0, "seep"), (960, 1580, 200, 110, 25, "seep"),
]
keys = list(B)


def fields(X, Y):
    """Depth, biome and region masks at the given positions."""
    shape = X.shape
    south_edge = np.interp(X, [-2000, -1300, -500, 300, 1100, 2000], [-900, -1500, -1650, -1350, -1560, -800]) + 220 * fbm(X, Y, 380, 3)
    west_edge = np.interp(Y, [-1700, -900, 0, 700, 1700], [-1500, -2050, -1800, -2100, -1850]) + 220 * fbm(X, Y, 330, 7)
    east_edge = np.interp(Y, [-1700, -900, 100, 900, 1700], [1450, 2050, 1750, 2100, 1800]) + 220 * fbm(X, Y, 340, 9)
    chasm_near = np.interp(X, [-2250, -1500, -800, -150, 500, 1300, 2250], [1900, 1650, 1780, 1760, 1760, 1620, 1880]) + 120 * fbm(X, Y, 260, 13)
    chasm_far = np.interp(X, [-2250, -1500, -800, -150, 500, 1300, 2250], [2400, 2130, 2300, 2150, 2330, 2200, 2420]) + 120 * fbm(X, Y, 270, 17)
    inner = (X > west_edge) & (X < east_edge) & (Y > south_edge) & (Y < chasm_near)
    # The western edge has no wall: a dense forest runs out past it.
    thicket_edge = 110 * fbm(X, Y, 150, 81)
    thicket = (X < west_edge + 130 + thicket_edge) & (X > -2520 + thicket_edge) \
        & (Y > -620 + 2 * thicket_edge) & (Y < 1250 + 2 * thicket_edge)
    shelf = inner | thicket
    chasm = (Y >= chasm_near) & (Y <= chasm_far)
    far_side = Y > chasm_far

    # A gentle northward fall, averaged over 240 m so the slope bends gradually.
    depth = sum(np.interp(Y + o, [-1700, -900, 0, 500, 900, 1250, 1500, 1750], [8, 12, 16, 24, 33, 50, 135, 220])
                for o in np.linspace(-120, 120, 13)) / 13
    for cx, cn, rx, rn, amount in [
        (1350, 150, 520, 430, 62), (-1300, -850, 520, 340, 36), (-1450, 900, 420, 520, 20),
        (-650, -150, 420, 330, -7), (650, 900, 360, 300, -22), (150, -950, 500, 320, -6), (1420, -1040, 340, 300, 22), (-300, 1250, 300, 220, -35),
    ]:
        depth = depth + amount * np.exp(-(((X - cx) / rx) ** 2 + ((Y - cn) / rn) ** 2))
    depth = depth + 9 * fbm(X, Y, 420, 21) * np.clip((depth - 8) / 25, 0.3, 1)
    # Past the places worth visiting, the ground falls gently away into open water.
    beyond = np.maximum.reduce([west_edge - X, X - east_edge, south_edge - Y, np.zeros(shape)])
    depth = depth + 45 * smooth(0, 600, beyond) * ~thicket * (Y < chasm_near)
    # Under the giant kelp the floor stays shallow enough for it to reach the surface.
    depth = np.where(thicket, np.clip(depth, 24, 40), depth)
    depth = np.clip(depth, 5, 235)

    # Irregular biome patches that interfinger at their edges.
    WX = X + 260 * fbm(X, Y, 520, 31) + 70 * fbm(X, Y, 120, 35)
    WY = Y + 260 * fbm(X, Y, 520, 41) + 70 * fbm(X, Y, 120, 45)
    best = np.full(shape, 9e9)
    second = np.full(shape, 9e9)
    first_id = np.zeros(shape, int)
    second_id = np.zeros(shape, int)
    for cx, cn, a, b, angle, key in SEEDS:
        t = np.radians(angle)
        u = (WX - cx) * np.cos(t) + (WY - cn) * np.sin(t)
        v = -(WX - cx) * np.sin(t) + (WY - cn) * np.cos(t)
        score = np.hypot(u / a, v / b)
        idx = keys.index(key)
        closer = score < best
        next_closer = ~closer & (score < second)
        second = np.where(closer, best, np.where(next_closer, score, second))
        second_id = np.where(closer, first_id, np.where(next_closer, idx, second_id))
        best = np.where(closer, score, best)
        first_id = np.where(closer, idx, first_id)
    mix_id = keys.index("mix")
    first_id = np.where(best > 1.15, mix_id, first_id)
    second_id = np.where((best > 0.8) & (second > 1.25), mix_id, second_id)
    speckle = noise(X, Y, 75, 51) + 0.6 * noise(X, Y, 34, 52)
    blend = ((second - best < 0.35) & (speckle > (second - best) * 1.1)) | ((best > 0.8) & (best <= 1.15) & (speckle > (1.15 - best)))
    biome = np.where(blend, second_id, first_id)
    biome = np.where(thicket, keys.index("thicket"), biome)
    return {"depth": depth, "biome": biome, "shelf": shelf, "chasm": chasm, "far": far_side,
            "chasm_near": chasm_near, "chasm_far": chasm_far, "beyond": beyond}


# Forward outposts as name, east, north, kind.
OUTPOSTS = [
    ("Reef relay", 70, 62, "relay"),
    ("Kelp station", -178, 668, "station"),
    ("Cable station shelter", -178, 1668, "shelter"),
    ("Wreck camp", -92, 2318, "camp"),
    ("Listening post", -1130, -770, "listening"),
]

# --- Terrain bake ---
CELL = 4.0
TILE_CELLS = 50
BAKE_X0, BAKE_N0 = -2600.0, -1800.0
TILES_X, TILES_N = 24, 27
CHASM_FLOOR = 700.0
# Floor colours in the game, and how strongly sand ripples show. Same order as the biomes, then bare rock.
GROUND = {
    "reef": (214, 148, 132, 70), "grass": (106, 160, 62, 90), "sand": (248, 226, 164, 255),
    "channel": (176, 140, 108, 50), "kelp": (128, 116, 48, 60), "boulder": (136, 124, 112, 0),
    "sponge": (214, 140, 62, 50), "nodule": (204, 112, 150, 40), "sink": (92, 104, 120, 60),
    "silt": (124, 118, 102, 150), "ridge": (104, 92, 86, 0), "seep": (146, 90, 62, 30),
    "mix": (170, 160, 122, 130), "thicket": (84, 92, 34, 30), "mushroom": (176, 104, 200, 40),
    "rock": (92, 92, 94, 0),
}


def bake():
    xs = BAKE_X0 + np.arange(TILES_X * TILE_CELLS + 1) * CELL
    ns = BAKE_N0 + np.arange(TILES_N * TILE_CELLS + 1) * CELL
    X, Y = np.meshgrid(xs, ns)
    F = fields(X, Y)
    depth, biome, shelf, chasm, far = F["depth"], F["biome"], F["shelf"], F["chasm"], F["far"]
    near_edge, far_edge = F["chasm_near"], F["chasm_far"]

    def of(key):
        return smooth(0.0, 1.0, (biome == keys.index(key)).astype(float))

    # Small relief that gives each biome its own ground.
    lumps = fbm(X, Y, 38, 101)
    broad = fbm(X, Y, 110, 111)
    relief = 0.8 * fbm(X, Y, 55, 121) + 2.0 * broad
    relief += of("reef") * (7 * np.maximum(lumps, 0) - 1.0)
    relief += of("boulder") * (11 * np.maximum(fbm(X, Y, 26, 131), 0))
    relief += of("channel") * (-8 * smooth(0.16, 0.0, np.abs(fbm(X, Y, 90, 141))))
    relief += of("ridge") * (22 * (0.35 - np.abs(fbm(X, Y, 130, 151))))
    relief += of("sink") * (-24 * smooth(0.12, 0.34, fbm(X, Y, 120, 161)))
    relief += of("seep") * (6 * np.maximum(fbm(X, Y, 30, 171), 0))
    relief += of("sand") * (0.5 * fbm(X, Y, 22, 181) - 0.5 * broad)
    # Soften the steps where one biome's relief meets another's.
    for _ in range(2):
        relief = (relief * 2 + np.roll(relief, 1, 0) + np.roll(relief, -1, 0) + np.roll(relief, 1, 1) + np.roll(relief, -1, 1)) / 6
    floor = -np.clip(depth - relief, 5, 260)
    # Keep the water under the start clear of bumps.
    clear = smooth(60, 25, np.hypot(X, Y))
    floor = floor * (1 - clear) - depth * clear

    # The chasm falls steeply from both lips.
    inset = np.minimum(Y - near_edge, far_edge - Y)
    drop = smooth(0, 130, inset)
    height = np.where(chasm, floor * (1 - drop) + (-CHASM_FLOOR + 40 * fbm(X, Y, 160, 191)) * drop, floor)

    # The far wall: a bare bench for the overhang, then a high rocky mass that will hold the cavern.
    past = Y - far_edge
    bench = smooth(340, 250, np.abs(X + 170)) * smooth(330, 250, past)
    top = -85 + 60 * broad + 18 * lumps
    far_height = top + (-232 + 6 * lumps - top) * bench
    height = np.where(far, far_height, height)
    # In front of the cave mouth the shelf is flat, and the wall starts behind it, so
    # that nothing outside blocks the opening and the rock face joins the wall.
    court = smooth(150.0, 85.0, np.abs(X + 170)) * (far & (past > 25))
    wall = np.minimum(-232.0 + np.maximum(Y - 2462.0, 0) * 3.2, np.maximum(top, -232.0))
    height = height * (1 - court) + wall * court
    lip = far & (past < 25)
    height = np.where(lip, -225 + (height + 225) * smooth(0, 25, past), height)

    # No walls around the map: the seabed simply carries on. Only the chasm and the
    # far wall, which will hold the cavern, break it.
    surface = np.where(chasm | far, len(keys), biome).astype(np.uint8)

    np.round(height * 20).astype("<i2").tofile(DATA / "heights.bin")
    surface.tofile(DATA / "biomes.bin")
    meta = {
        "cell": CELL, "tile_cells": TILE_CELLS, "tiles_x": TILES_X, "tiles_n": TILES_N,
        "x0": BAKE_X0, "n0": BAKE_N0, "height_step": 0.05,
        "biomes": [B[k][0] for k in keys] + ["Bare rock"],
        "ground": [list(GROUND[k]) for k in keys] + [list(GROUND["rock"])],
        "map": {"x0": X0, "n1": N1, "scale": S},
        "landmarks": [[name, x, n] for _letter, x, n, name in LANDMARKS],
        "wrecks": [list(w) for w in WRECKS],
        "outposts": [list(o) for o in OUTPOSTS],
        "cable": [list(p) for p in cable],
        "far_cable": [list(p) for p in far_cable],
    }
    (DATA / "world.json").write_text(json.dumps(meta), encoding="utf-8")
    print("baked", X.shape, "height", round(float(height.min())), round(float(height.max())))


F = fields(X, Y)
depth, biome, shelf, chasm, far_side = F["depth"], F["biome"], F["shelf"], F["chasm"], F["far"]
chasm_near, chasm_far = F["chasm_near"], F["chasm_far"]

# --- Colour: biome, darkened with depth ---
colours = np.array([B[k][1] for k in keys], float)
rgb = colours[biome] * (1.08 - 0.5 * np.clip((depth - 10) / 210, 0, 1))[..., None]
rgb *= (1 + 0.16 * noise(X, Y, 45, 61))[..., None]
# Hill shading from the depth field.
gn, gx = np.gradient(depth)
rgb *= np.clip(1 + (gx - gn) * 0.12, 0.8, 1.2)[..., None]
# Contours every 20 m.
band = (depth // 20).astype(int)
line = np.zeros((H, W), bool)
line[1:, :] |= band[1:, :] != band[:-1, :]
line[:, 1:] |= band[:, 1:] != band[:, :-1]
rgb = np.where((line & shelf)[..., None], rgb * 0.68, rgb)

outside = ~(shelf | chasm | far_side)
open_water = (0.35 + 0.6 * smooth(0, 450, F["beyond"]))[..., None]
rgb = np.where(outside[..., None], rgb * (1 - open_water) + np.array((18, 44, 66)) * open_water, rgb)
into = np.clip(np.minimum(Y - chasm_near, chasm_far - Y) / 190, 0, 1)
rgb = np.where(chasm[..., None], np.array((22, 44, 62)) * (1 - into[..., None]) + np.array((2, 5, 10)) * into[..., None], rgb)
rgb = np.where(far_side[..., None], np.array((52, 56, 66)) * (1 + 0.3 * fbm(X, Y, 140, 73))[..., None], rgb)

img = Image.new("RGB", (W + PANEL, H), (14, 18, 26))
ground = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8))
DATA.mkdir(parents=True, exist_ok=True)
img.paste(ground, (0, 0))
d = ImageDraw.Draw(img, "RGBA")


def font(size, bold=False):
    return ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf" if bold else "C:/Windows/Fonts/segoeui.ttf", size)


def P(x, n):
    return ((x - X0) * S, (N1 - n) * S)


def text(x, n, value, size=17, fill=(255, 255, 255), bold=False, anchor="mm"):
    d.text(P(x, n), value, font=font(size, bold), fill=fill, anchor=anchor, stroke_width=3, stroke_fill=(0, 0, 0))


def blob(cx, cn, rx, rn, fill, seed, outline=(210, 220, 235)):
    r = np.random.default_rng(seed)
    pts = []
    for i in range(22):
        t = i / 22 * 2 * np.pi
        k = 1 + r.uniform(-0.22, 0.22)
        pts.append(P(cx + np.cos(t) * rx * k, cn + np.sin(t) * rn * k))
    d.polygon(pts, fill=fill, outline=outline)


UP = 150
# --- Far side: overhang, grand cavern, way down ---
cave = (18, 34, 48)
d.line([P(-170, 2330), P(-170, 2700)], fill=cave, width=int(70 * S))
for a, b, wide in [((-170, 2600), (-520, 2820), 46), ((-170, 2600), (230, 2790), 46), ((-520, 2820), (-230, 2990), 40),
                   ((230, 2790), (-230, 2990), 40), ((230, 2790), (620, 2900), 28), ((-520, 2820), (-840, 2740), 28),
                   ((-230, 2990), (-200, 3190), 34)]:
    d.line([P(a[0], a[1] + UP), P(b[0], b[1] + UP)], fill=cave, width=int(wide * S))
blob(-170, 2620 + UP, 260, 150, cave, 1)
blob(-540, 2830 + UP, 210, 150, cave, 2)
blob(250, 2800 + UP, 230, 170, cave, 3)
blob(-220, 3010 + UP, 270, 130, cave, 4)
blob(660, 2910 + UP, 110, 80, cave, 5)
blob(-870, 2735 + UP, 100, 75, cave, 6)
for cx, cn, rx, rn, count in [(-170, 2620, 190, 100, 26), (-540, 2830, 150, 100, 60), (250, 2800, 160, 120, 30), (-220, 3010, 200, 85, 28)]:
    for _ in range(count):
        px, py = P(cx + rng.uniform(-rx, rx), cn + UP + rng.uniform(-rn, rn))
        d.polygon([(px - 3, py + 3), (px, py - 5), (px + 3, py + 3)], fill=(170, 180, 190))
# The overhang: a roof of rock over open water.
d.polygon([P(-290, 2465), P(-240, 2420), P(-170, 2405), P(-100, 2420), P(-50, 2465), P(-170, 2490)],
          fill=(120, 110, 100, 205), outline=(235, 220, 190))
mx, my = P(-170, 2520)
d.ellipse([mx - 9, my - 17, mx + 9, my + 17], fill=(255, 205, 40), outline=(255, 255, 255), width=2)
text(-90, 2540, "MINI-SUB, in the mouth tunnel", 17, (255, 225, 120), True, "lm")
text(-90, 2470, "wide, low mouth under a rock brow", 14, (200, 220, 255), anchor="lm")
text(-215, 2335, "GREAT WRECK (1980s submarine)", 17, (255, 225, 170), True)
text(-215, 2260, "bare rock and boulders, no life · walk inside the wreck", 14, (230, 220, 200))
text(-170, 2650 + UP, "Entrance hall · 235 m", 16)
text(-560, 2840 + UP, "Stalagmite forest · 260 m", 16)
text(270, 2810 + UP, "Cathedral · 310 m", 16)
text(-220, 3030 + UP, "Lower gallery · 380 m", 16)
text(690, 2800 + UP, "air pocket · 170 m", 14)
text(-880, 2640 + UP, "grotto · 220 m", 14)
text(-200, 3260 + UP, "▲ down to the research lab (lower level, see inset)", 17, (255, 225, 170), True)
text(1350, 2950, "FAR WALL", 26, (190, 195, 210), True)
text(1350, 2860, "grand cavern inside, about 1.6 km across", 15, (190, 195, 210))
text(1150, 2010, "THE CHASM", 30, (140, 170, 200), True)
text(1150, 1925, "monster below · ruins far beneath", 16, (140, 170, 200))


# --- Survey cable and beacons: the thread to the story ---
cable = [(35, 30), (90, 260), (-40, 470), (-190, 650), (-110, 880), (-300, 1080), (-130, 1280), (-230, 1470), (-150, 1690)]
d.line([P(*p) for p in cable], fill=(255, 214, 60), width=3, joint="curve")
# The far half, snapped at its own lip, passes the great wreck to the cave mouth.
far_cable = [(-150, 2225), (-140, 2290), (-148, 2355), (-164, 2395), (-170, 2422)]
# Past the break it picks up again at the overhang and leads through the cavern to the lab.
d.line([P(*p) for p in far_cable + [(-170, 2500), (-150, 2750), (-230, 2960), (-220, 3160), (-200, 3340)]],
       fill=(255, 214, 60), width=3, joint="curve")
for i, p in enumerate(cable[1:-1]):
    px, py = P(*p)
    lit = i < 4
    d.ellipse([px - 6, py - 6, px + 6, py + 6], fill=(255, 235, 120) if lit else (90, 80, 40), outline=(0, 0, 0))

# --- Landmarks ---
LANDMARKS = [
    ("A", -300, 150, "Standing stone"), ("B", -640, -150, "Tall sea stack"),
    ("C", 130, 450, "Great rib arch"), ("D", -330, 760, "Old anchor and chain"),
    ("E", 660, 880, "Twin rock arches"), ("F", 1320, 130, "The Blue Hole"),
    ("G", -1560, -360, "Cliff window"), ("H", 220, -1050, "Whale bones"),
    ("I", -780, 1640, "Smoking chimneys"), ("J", -300, 1360, "Collapsed sinkhole"),
    ("K", -150, 1690, "Broken cable station"), ("L", -1520, 1150, "Leaning pinnacle"),
    ("M", -1230, -900, "The great mushroom"), ("N", 1420, -1040, "Stone needles"),
]
for letter, x, n, _name in LANDMARKS:
    px, py = P(x, n)
    d.polygon([(px, py - 14), (px + 13, py + 10), (px - 13, py + 10)], fill=(70, 235, 255), outline=(0, 0, 0))
    d.text((px, py + 2), letter, font=font(13, True), fill=(0, 0, 0), anchor="mm")

# --- Forward outposts along the way to the story, and one optional one ---
for name, x, n, _kind in OUTPOSTS:
    px, py = P(x, n)
    d.rectangle([px - 9, py - 9, px + 9, py + 9], fill=(255, 150, 40), outline=(255, 255, 255), width=2)
    text(x, n - 62, name, 14, (255, 190, 120))

# --- Wrecks: sparse and old near the start, newer and closer toward the chasm ---
WRECKS = [
    (-940, -640, 0), (1010, -420, 0), (-120, -1150, 0), (-1650, 420, 0), (560, 150, 0),
    (-620, 520, 1), (1500, 760, 1), (300, 820, 1), (-1150, 1180, 1), (900, 1230, 1),
    (-1500, -1080, 0), (1180, -1180, 1), (1620, -820, 0),
    (-520, 1360, 2), (150, 1480, 2), (-30, 1190, 2), (-1000, 1510, 2), (660, 1440, 2), (-330, 1600, 2),
]
AGE = [(150, 112, 78), (222, 140, 50), (255, 64, 50)]
for x, n, age in WRECKS:
    px, py = P(x, n)
    a = rng.uniform(0, np.pi)
    ux, uy = np.cos(a), np.sin(a)
    length = rng.uniform(11, 17)
    hull = [(px + ux * length, py + uy * length), (px - uy * 5, py + ux * 5), (px - ux * length, py - uy * length), (px + uy * 5, py - ux * 5)]
    d.polygon(hull, fill=AGE[age], outline=(255, 255, 255))

# Start.
px, py = P(0, 0)
d.ellipse([px - 13, py - 13, px + 13, py + 13], fill=(255, 255, 255), outline=(0, 0, 0), width=3)
text(0, -75, "START · research ship above", 18, bold=True)

# Biome names, and depths.
for x, n, name in [
    (210, 90, "Coral reef"), (-760, -520, "Seagrass"), (780, -60, "Sand flats"), (-1430, -170, "Rock channels"),
    (-330, 640, "KELP FOREST"), (-1010, 960, "kelp"), (900, 720, "Boulder field"), (1450, 330, "Sinkholes"),
    (1700, 640, "Sponge gardens"), (-780, 1340, "Nodule beds"), (480, 1330, "Sea fans"), (-250, 1545, "Silt plain"),
    (-1450, 1520, "Ridges and canyons"), (1050, 1560, "Seeps"), (-1230, -740, "Mushroom grove"), (-2150, 330, "GIANT KELP"), (-2150, 230, "to the surface"),
    (1420, -900, "Needles"), (840, -900, "Seagrass"),
    (150, -720, "Sand"),
]:
    text(x, n, name, 16)
for x, n in [(-420, -40), (-760, 330), (420, 700), (-560, 1060), (700, 1420), (1500, 130), (-1330, -980), (-2150, 620), (-50, -1380), (-950, 1720)]:
    i = int(np.clip((x - X0) * S, 0, W - 1))
    j = int(np.clip((N1 - n) * S, 0, H - 1))
    text(x, n, f"{round(depth[j, i] / 5) * 5:.0f} m", 14, (215, 240, 255))

# Scale bar and north.
a, b = P(-2500, -1720), P(-2000, -1720)
d.line([a, b], fill=(255, 255, 255), width=5)
text(-2250, -1650, "500 m · about 70 s at full speed", 15)
text(2080, 3330, "N ▲", 24, bold=True)

# --- Legend ---
x = W + 26
y = 24


def row(value, size=17, bold=False, fill=(228, 232, 240), step=None):
    global y
    d.text((x, y), value, font=font(size, bold), fill=fill)
    y += step or int(size * 1.55)


row("Journey to the Abyss", 28, True)
row("Open-world draft 3", 18, fill=(170, 180, 195))
y += 14
row("Biomes  (darker = deeper)", 20, True)
for key in keys:
    d.rectangle([x, y + 3, x + 30, y + 21], fill=B[key][1])
    d.text((x + 42, y), B[key][0], font=font(17), fill=(228, 232, 240))
    y += 27
y += 14
row("Wrecks", 20, True)
for colour, label in zip(AGE, ["Old, overgrown", "Decades old", "Recent: lamps or debris still fresh"]):
    d.polygon([(x, y + 12), (x + 15, y + 5), (x + 30, y + 12), (x + 15, y + 19)], fill=colour, outline=(255, 255, 255))
    d.text((x + 42, y), label, font=font(17), fill=(228, 232, 240))
    y += 27
y += 14
row("Landmarks", 20, True)
for letter, _x, _n, name in LANDMARKS:
    row(f"{letter}   {name}", 17, step=25)
y += 14
row("Leading you to the story", 20, True)
for line_text in [
    "Yellow line: a survey cable, snapped at the chasm.",
    "Bright dots are working beacons; dark dots",
    "have failed. They die as you near the chasm.",
    "Wrecks get newer and closer together",
    "toward the north.",
    "Sonar reaches 100 m, so landmarks are",
    "too far apart to spot one from the next.",
    "Its other snapped end waits across it.",
    "Away from the cable is free exploring.",
]:
    row(line_text, 16, step=23)
y += 14
row("Depth", 20, True)
for line_text in ["Start about 15 m, gently down to 50 m", "past the kelp, then steeply to about", "200 m at the chasm edge.", "Thin dark lines: every 20 m."]:
    row(line_text, 16, step=23)

# --- Inset: the lower level ---
y += 20
row("Lower level  ·  about 2,000 m down", 20, True)
top = y + 4
iw, ih = PANEL - 52, H - top - 20
d.rectangle([x, top, x + iw, top + ih], fill=(8, 14, 24), outline=(120, 140, 170), width=2)


def Q(u, v):
    return (x + u * iw, top + v * ih)


def note(u, v, value, size=16, fill=(228, 232, 240), bold=False):
    d.text(Q(u, v), value, font=font(size, bold), fill=fill, anchor="mm", stroke_width=3, stroke_fill=(0, 0, 0))


d.polygon([Q(*q) for q in [(0.12, 0.10), (0.46, 0.05), (0.86, 0.12), (0.93, 0.42), (0.82, 0.66), (0.56, 0.72), (0.30, 0.68), (0.07, 0.45)]],
          fill=(30, 56, 62), outline=(110, 150, 150))
for _ in range(150):
    u, v = rng.uniform(0.14, 0.86), rng.uniform(0.13, 0.65)
    if np.hypot((u - 0.62) / 0.15, (v - 0.22) / 0.13) > 1:
        d.line([Q(u, v), Q(u + 0.006, v - 0.032)], fill=(70, 118, 100), width=2)
d.line([Q(0.5, 0.97), Q(0.46, 0.84), Q(0.5, 0.70)], fill=(90, 110, 140), width=10, joint="curve")
d.line([Q(0.5, 0.70), Q(0.48, 0.50), Q(0.60, 0.34), Q(0.62, 0.24)], fill=(205, 190, 200), width=4, joint="curve")
d.line([Q(0.48, 0.50), Q(0.30, 0.30)], fill=(205, 190, 200), width=4)
cx_, cy_ = Q(0.62, 0.22)
d.ellipse([cx_ - 40, cy_ - 34, cx_ + 40, cy_ + 34], outline=(150, 170, 190), width=2)
d.rectangle([cx_ - 17, cy_ - 13, cx_ + 17, cy_ + 13], fill=(255, 190, 80), outline=(255, 255, 255), width=2)
note(0.62, 0.095, "RESEARCH LAB", 19, (255, 220, 150), True)
note(0.20, 0.55, "Deep forest", 17)
note(0.40, 0.46, "pale ridge", 14)
note(0.27, 0.25, "dead end", 14)
note(0.5, 0.80, "passage down from the cavern's lower gallery", 15, (190, 205, 230))
note(0.5, 0.945, "▲ enter here", 15, (190, 205, 230))

(ROOT / "docs" / "maps").mkdir(parents=True, exist_ok=True)
img.save(ROOT / "docs" / "maps" / "open_world_draft3.png")
# The in-game map is the same drawing without the legend.
img.crop((0, 0, W, H)).save(DATA / "map.png")

bake()
print(img.size, "depth", round(float(depth[shelf].min())), round(float(depth[shelf].max())))
ys_, xs_ = np.nonzero(shelf)
print("shelf width m", (xs_.max() - xs_.min()) / S, "south-north m", (ys_.max() - ys_.min()) / S)
print({B[k][0]: round(float((biome[shelf] == i).mean() * 100), 1) for i, k in enumerate(keys)})
