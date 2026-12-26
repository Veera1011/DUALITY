extends Node
class_name VeyrPersonality
@export_range(0.0, 1.0) var aggression: float = 0.60
@export_range(0.0, 1.0) var cooperation: float = 0.75
@export_range(0.0, 1.0) var caution: float = 0.55
func choose_action(distance_to_enemy: float, ally_hp_ratio: float) -> String:
	if ally_hp_ratio < 0.35 and cooperation > 0.5 and distance_to_enemy < 180.0: return "assist_attack"
	if distance_to_enemy < 115.0:
		var r: float = randf()
		if r < aggression: return "strike"
		if r < aggression + caution * 0.5: return "dodge_back"
		return "guard"
	return "flank"
