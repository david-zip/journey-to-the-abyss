class_name DiveBattery
extends RefCounted

const AXIS_LOAD := [0.0, 2.0, 4.0, 7.0]
var base_load_per_minute := 0.9
var propulsion_load_scale := 1.0
var capacity := 100.0
var charge := 100.0


func spend(amount: float) -> bool:
	if charge <= 0.0 or amount > charge + 0.000001:
		return false
	charge = maxf(0, charge - amount)
	if charge < 0.000001:
		charge = 0.0
	return true


func drain(delta: float, fore: int, trim: int, boost: bool, light: bool, sonar: bool) -> void:
	var per_minute: float = base_load_per_minute + float(AXIS_LOAD[absi(trim)]) * propulsion_load_scale
	per_minute += 24.0 if boost else float(AXIS_LOAD[absi(fore)]) * propulsion_load_scale
	per_minute += 3.0 if light else 0.0
	per_minute += 1.0 if sonar else 0.0
	charge = maxf(0, charge - per_minute * delta / 60.0)
