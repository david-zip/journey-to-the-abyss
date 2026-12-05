class_name StationLayout
extends RefCounted
## The compact base on trial: the owner's room list in four wings round a small hub, with
## an outer ring through the wings. Rooms that work together are neighbours. Keys match
## WorldBase's, so its furnishing and lighting for each kind of room still apply.

## Key: title, east, south (metres from the hub), radius.
const ROOMS: Dictionary = {
	"hub": ["Hub", 0, 0, 12],
	# South: the way in, then utilities side by side.
	"airlock": ["Airlock", 0, 32, 8], "stores": ["Storage", 26, 32, 9], "power": ["Generator room", 52, 32, 10],
	# West: living, with the beds furthest from the generator.
	"dining": ["Dining hall and lounge", -36, 0, 15], "kitchen": ["Kitchen", -36, 30, 9],
	"common": ["Observatory", -36, -36, 14],
	"quarters1": ["Sleeping quarters A", -64, 16, 8], "quarters2": ["Sleeping quarters B", -64, -16, 8],
	# East: science, the lab next to the relics it studies.
	"wetlab": ["Science lab", 34, 0, 12], "vault": ["Relic room", 34, -30, 12],
	# North: command, with the office over the excavation.
	"radio": ["Control room", 0, -32, 10], "director": ["Main office", 0, -62, 9],
}
## What each room is for: the plan colours by this.
const WINGS: Dictionary = {
	"Entry": ["hub", "airlock"], "Utility": ["stores", "power"],
	"Living": ["kitchen", "dining", "common", "quarters1", "quarters2"],
	"Science": ["wetlab", "vault"], "Command": ["radio", "director"],
}
const LINKS: Array = [
	# From the hub, one door to each side.
	["hub", "airlock"], ["hub", "dining"], ["hub", "wetlab"], ["hub", "radio"],
	# The outer ring: living, command, science, utility.
	["airlock", "kitchen"], ["kitchen", "dining"], ["dining", "common"], ["common", "radio"], ["radio", "vault"],
	["vault", "wetlab"], ["wetlab", "power"], ["power", "stores"], ["stores", "airlock"],
	# Dead ends.
	["dining", "quarters1"], ["dining", "quarters2"], ["radio", "director"],
]
## Rooms roofed in glass.
const GLASS_DOMES: Array[String] = ["common", "dining", "wetlab", "vault", "director"]
