extends Node
class_name HealthSystem
signal health_changed(current: int, maximum: int)
signal died
@export var max_health: int = 100
var current_health: int = 100
func _ready() -> void: current_health = max_health
func reset(new_max: int = -1) -> void:
	if new_max > 0: max_health = new_max
	current_health = max_health
	health_changed.emit(current_health, max_health)
func apply_damage(amount: int) -> int:
	var applied: int = maxi(0, amount)
	current_health = maxi(0, current_health - applied)
	health_changed.emit(current_health, max_health)
	if current_health <= 0: died.emit()
	return applied
