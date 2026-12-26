extends Node
class_name CombatComponent
signal attack_started(kind: String)
signal attack_landed(kind: String, result: Dictionary)
@export var punch_damage: int = 11
@export var kick_damage: int = 17
@export var power_damage: int = 24
@export var attack_reach: float = 125.0
@export var attack_cooldown: float = 0.24
var _cooldown: float = 0.0
var _active_kind: String = ""
var _active_timer: float = 0.0
func is_attacking() -> bool: return _active_timer > 0.0
func tick(delta: float) -> void:
	if _cooldown > 0.0: _cooldown = maxf(0.0, _cooldown - delta)
	if _active_timer > 0.0:
		_active_timer = maxf(0.0, _active_timer - delta)
		if _active_timer == 0.0: _active_kind = ""
func try_attack(
	kind: String, attacker: Node2D, facing: int, defender: Node2D,
	defender_health: HealthSystem, defender_blocking: bool, defender_parrying: bool,
	defender_invuln: bool, combo: ComboSystem = null, attacker_power: String = "",
	defender_power: String = "", weapon_bonus: int = 0
) -> Dictionary:
	if _cooldown > 0.0 or defender == null or defender_health == null: return {"hit": false}
	_cooldown = attack_cooldown; _active_kind = kind; _active_timer = 0.16
	attack_started.emit(kind)
	var reach: float = attack_reach * (1.8 if kind == "power" else 1.0)
	var dx: float = defender.global_position.x - attacker.global_position.x
	var dy: float = absf(defender.global_position.y - attacker.global_position.y)
	var in_front: bool = (facing > 0 and dx >= -24.0 and dx <= reach) or (facing < 0 and dx <= 24.0 and dx >= -reach)
	if in_front and dy < 120.0:
		var base: int = punch_damage if kind == "punch" else (kick_damage if kind == "kick" else power_damage)
		base += weapon_bonus
		var combo_mult: float = combo.register_hit(kind) if combo != null else 1.0
		var power_mult: float = CounterSystem.get_multiplier(attacker_power, defender_power) if kind == "power" else 1.0
		var res: Dictionary = DamageSystem.resolve_hit(attacker.name, defender_health, base, defender_blocking, defender_parrying, defender_invuln, combo_mult, power_mult)
		attack_landed.emit(kind, res)
		return res
	return {"hit": false}
