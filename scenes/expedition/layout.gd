class_name ExpeditionLayout
extends RefCounted
## Provisional world coordinates for the expedition blockout, in metres.
## Surface is y = 0 and depth is -y. Heading 000 is -Z, 090 is +X.
## Geometry, charts, debug starts and checks all read from here.

# Assumed vessel sizes.
const SUB_SIZE := Vector3(2.96, 2.78, 5.82)
const LARGE_SUB_SIZE := Vector3(5.0, 4.5, 11.0)

# Upper shelf. Its north edge (z = 0) is the cliff.
const SHELF_MIN_X := -550.0
const SHELF_MAX_X := 550.0
const SHELF_NORTH_Z := 0.0
const SHELF_SOUTH_Z := 1000.0
const SHELF_Y := -320.0
const ARRIVAL := Vector2(0, 470)
const ANVIL := Vector2(0, 14)
const RIB_ARCH := Vector2(-300, 620)
const KELP_CENTRE := Vector2(-280, 420)
const KELP_RADIUS := Vector2(160, 240)
const ANCHOR := Vector2(-250, 300)
const SAND_CENTRE := Vector2(300, 400)
const SAND_RADIUS := Vector2(220, 330)
const CHIMNEYS := Vector2(330, 380)
const WHALE_FALL := Vector2(250, 190)
const STANDING_STONE := Vector2(110, 840)
## The coral ridge, from beside the arrival point to the Anvil.
const CORAL_TRAIL: Array[Vector2] = [
	Vector2(34, 520), Vector2(16, 455), Vector2(-26, 390), Vector2(-12, 320),
	Vector2(30, 255), Vector2(22, 185), Vector2(-20, 125), Vector2(-8, 70), Vector2(14, 34),
]

# Crossing and wreck cavern.
const MOUTH_X := -170.0
const FAR_WALL_Z := -480.0
const MOUTH_HALF_WIDTH := 28.0
const MOUTH_BOTTOM_Y := -501.0
const MOUTH_TOP_Y := -465.0
## Offsets from MOUTH_X of the rock that stands in the opening, so a headlight on
## the right line has something to find.
const MOUTH_PILLAR_X := 7.0
const MOUTH_TOOTH_X := -11.0
const APPROACH_DEPTH := 483.0
const CAVERN_FLOOR_Y := -510.0
const WRECK_ORIGIN := Vector3(-170, -506, -600)
## Wreck-local point inside the bow break.
const OLD_CHART_LOCAL := Vector3(16.6, 0, 0)

# Reserved water below the crossing and the future ruins site.
const LEVIATHAN_CENTRE := Vector3(-85, -1800, -240)
const RUINS := Vector3(-85, -3500, -240)

# Cavern and passage cross-sections: centre, half width, half height, floor clip.
const CAVE: Array = [
	[Vector3(-170, -483, -480), 48.0, 36.0, -510.0],
	[Vector3(-170, -480, -520), 62.0, 32.0, -510.0],
	[Vector3(-170, -480, -555), 86.0, 34.0, -510.0],
	[Vector3(-170, -480, -645), 86.0, 34.0, -510.0],
	[Vector3(-170, -482, -690), 56.0, 30.0, -510.0],
	[Vector3(-170, -490, -724), 20.0, 17.0, -510.0],
	[Vector3(-170, -505, -775), 16.0, 14.0, -INF],
	[Vector3(-205, -700, -1010), 16.0, 14.0, -INF],
	[Vector3(-130, -960, -1300), 18.0, 15.0, -INF],
	[Vector3(-150, -1240, -1630), 16.0, 14.0, -INF],
	[Vector3(-230, -1530, -1960), 18.0, 15.0, -INF],
	[Vector3(-190, -1800, -2270), 17.0, 15.0, -INF],
	[Vector3(-180, -1966, -2460), 34.0, 28.0, -INF],
	[Vector3(-180, -1972, -2515), 42.0, 34.0, -2000.0],
]
## Index in CAVE where the large cavern ends and the deeper passage begins.
const PASSAGE_START := 5
## On a ledge near the line a pilot flies out of the passage.
const MINI_SUB := Vector3(-169, -1979.0, -2486)

# Deep forest.
const FOREST_Y := -2000.0
const FOREST_MIN_X := -520.0
const FOREST_MAX_X := 160.0
const FOREST_SOUTH_Z := -2515.0
const FOREST_NORTH_Z := -3200.0
const RIDGE_STEM := Vector2(-180, -2640)
const RIDGE_FORK := Vector2(-180, -2755)
const RIDGE_WEST_TIP := Vector2(-265, -2865)
const RIDGE_EAST_TIP := Vector2(-105, -2860)

# Station clearing and station.
const CLEARING := Vector2(-40, -2885)
const CLEARING_RADIUS := 26.0
## Outer face of the airlock. The station extends north from here.
const AIRLOCK := Vector3(-40, -2000, -2931)
const BASE_FLAT_RADIUS := 90.0


static func heading_to(from: Vector2, to: Vector2) -> float:
	var offset := to - from
	return fposmod(rad_to_deg(atan2(offset.x, -offset.y)), 360.0)


## Cross-section of the cavern or passage at a given z, interpolated between rings.
static func cave_section(z: float) -> Array:
	for index in range(CAVE.size() - 1):
		var near: Array = CAVE[index]
		var far: Array = CAVE[index + 1]
		if z <= near[0].z and z >= far[0].z:
			var t := inverse_lerp(near[0].z, far[0].z, z)
			var floor_clip := lerpf(maxf(near[3], -4000.0), maxf(far[3], -4000.0), t)
			return [(near[0] as Vector3).lerp(far[0], t), lerpf(near[1], far[1], t), lerpf(near[2], far[2], t), floor_clip]
	return []


static func yaw_for_heading(heading: float) -> float:
	return -deg_to_rad(heading)
