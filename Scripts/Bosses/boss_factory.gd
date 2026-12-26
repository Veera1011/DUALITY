extends Node
class_name BossFactory
static func create_boss(boss_id: String) -> BossBase:
	var b := BossBase.new()
	match boss_id.to_lower():
		"ignar": b.boss_name = "IGNAR"; b.active_power = "heat"; b._body_color = Color(1.0, 0.30, 0.12); b._accent_color = Color(1.0, 0.82, 0.35)
		"seren": b.boss_name = "SEREN"; b.active_power = "cold"; b._body_color = Color(0.20, 0.72, 1.0); b._accent_color = Color(0.75, 0.98, 1.0)
		"drakon": b.boss_name = "DRAKON"; b.active_power = "force"; b._body_color = Color(0.68, 0.25, 0.92); b._accent_color = Color(0.95, 0.65, 1.0)
		"architect": b.boss_name = "ARCHITECT"; b.active_power = "deceleration"; b._body_color = Color(0.82, 0.86, 0.96); b._accent_color = Color(0.40, 0.95, 1.0)
		_: b.boss_name = "IGNAR"; b.active_power = "heat"; b._body_color = Color(1.0, 0.30, 0.12); b._accent_color = Color(1.0, 0.82, 0.35)
	return b
