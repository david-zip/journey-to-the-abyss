class_name StationLayout
extends RefCounted
## The compact base on trial: the owner's room list around a small hub, with two ways
## from the airlock to the control room that share nothing. Keys match WorldBase's, so
## its furnishing and lighting for each kind of room still apply.

## Key: title, east, south (metres from the hub), radius.
const ROOMS: Dictionary = {
	"hub": ["Hub", 0, 0, 12], "airlock": ["Airlock", 0, 32, 8],
	"stores": ["Storage", -24, 30, 9], "power": ["Generator room", 28, 30, 10],
	"dining": ["Dining and galley", -36, 0, 15], "wetlab": ["Science lab", 34, 0, 12],
	"quarters1": ["Sleeping quarters A", -62, 22, 8], "quarters2": ["Sleeping quarters B", -62, -22, 8],
	"common": ["Observatory", -30, -36, 14], "radio": ["Control room", 0, -32, 10],
	"vault": ["Relic room", 36, -34, 12], "director": ["Main office", 0, -62, 9],
}
const LINKS: Array = [
	# The straight way in.
	["hub", "airlock"], ["hub", "radio"],
	# West: storage, dining, observatory.
	["airlock", "stores"], ["stores", "dining"], ["dining", "common"], ["common", "radio"],
	# East: generator, lab, relic.
	["airlock", "power"], ["power", "wetlab"], ["wetlab", "vault"], ["vault", "radio"],
	# Spurs and cross-links.
	["hub", "dining"], ["hub", "wetlab"], ["dining", "quarters1"], ["dining", "quarters2"], ["radio", "director"],
]
## Rooms roofed in glass.
const GLASS_DOMES: Array[String] = ["common", "dining", "wetlab", "vault", "director"]
