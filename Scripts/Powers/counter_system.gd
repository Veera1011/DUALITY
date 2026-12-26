extends Node
class_name CounterSystem
const OPPOSITES := {"heat": "cold", "cold": "heat", "force": "repulsion", "repulsion": "force", "acceleration": "deceleration", "deceleration": "acceleration"}
static func get_opposite(power_id: String) -> String: return str(OPPOSITES.get(power_id.to_lower(), ""))
static func get_multiplier(attacker_power: String, defender_power: String) -> float:
	if attacker_power == "" or defender_power == "": return 1.0
	if get_opposite(attacker_power) == defender_power.to_lower(): return 1.65
	if attacker_power.to_lower() == defender_power.to_lower(): return 0.75
	return 1.0
