class_name AreaStreamer
extends RefCounted
## Keeps only the areas near the player in the tree. Every area is built once on load,
## then detached and re-attached, so its state survives and coming back costs no
## rebuild. A detached area is not drawn, simulated or heard by sonar.

## Each area is needed while the player's z lies in its range (north is more negative).
## Ranges reach well past the 160 m sonar and put each swap in a stretch where neither
## the area arriving nor the one leaving can be seen.
const RANGES := {
	"UpperShelf": Vector2(-250.0, INF),
	"Crossing": Vector2(-900.0, INF),
	"Cavern": Vector2(-2800.0, -150.0),
	"Forest": Vector2(-INF, -1500.0),
	"Station": Vector2(-INF, -1500.0),
}
## An attached area stays this much longer, so hovering on a boundary does not flicker.
const HYSTERESIS := 50.0

var areas: Dictionary = {}
var _parent: Node


func _init(parent: Node) -> void:
	_parent = parent
	for area_name: String in RANGES:
		areas[area_name] = parent.get_node(area_name)


func update(z: float) -> void:
	for area_name: String in RANGES:
		var node: Node = areas[area_name]
		var attached := node.get_parent() != null
		var margin := HYSTERESIS if attached else 0.0
		var wanted: bool = z >= RANGES[area_name].x - margin and z <= RANGES[area_name].y + margin
		if wanted == attached:
			continue
		if wanted:
			_parent.add_child(node)
		else:
			_parent.remove_child(node)


func is_attached(area_name: String) -> bool:
	return (areas[area_name] as Node).get_parent() != null


## Detached areas are outside the tree, so nothing else will free them.
func release() -> void:
	for node: Node in areas.values():
		if is_instance_valid(node) and node.get_parent() == null:
			node.free()
