extends Node
class_name DamageSystem
static func resolve_hit(
	attacker_name: String, defender_health: HealthSystem, base_damage: int,
	is_blocking: bool, is_parrying: bool, is_invulnerable: bool,
	combo_multiplier: float = 1.0, power_multiplier: float = 1.0
) -> Dictionary:
	if is_invulnerable:
		return {"hit": false, "blocked": false, "parried": false, "damage": 0, "attacker": attacker_name}
	if is_parrying:
		return {"hit": true, "blocked": true, "parried": true, "damage": 0, "attacker": attacker_name}
	var final_damage: int = int(round(float(base_damage) * combo_multiplier * power_multiplier))
	var blocked: bool = false
	if is_blocking:
		blocked = true
		final_damage = maxi(1, int(round(float(final_damage) * 0.2)))
	var applied: int = defender_health.apply_damage(final_damage)
	return {"hit": true, "blocked": blocked, "parried": false, "damage": applied, "attacker": attacker_name}
