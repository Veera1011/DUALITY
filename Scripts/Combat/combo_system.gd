extends Node
class_name ComboSystem
signal combo_updated(count: int, label: String)
signal combo_reset
@export var combo_window_sec: float = 1.25
var count: int = 0
var _timer: float = 0.0
var _sequence: Array[String] = []
func _process(delta: float) -> void:
	if count > 0:
		_timer -= delta
		if _timer <= 0.0: reset_combo()
func register_hit(attack_type: String) -> float:
	count += 1; _timer = combo_window_sec; _sequence.append(attack_type)
	if _sequence.size() > 4: _sequence.pop_front()
	var multiplier: float = 1.0 + minf(float(count - 1) * 0.1, 0.6)
	var label: String = " > ".join(_sequence) if _sequence.size() >= 2 else attack_type.to_upper()
	if _sequence.slice(maxi(0, _sequence.size() - 3)) == ["punch", "punch", "kick"]:
		multiplier += 0.35; label = "DUAL RUSH"
	elif _sequence.slice(maxi(0, _sequence.size() - 3)) == ["punch", "kick", "power"]:
		multiplier += 0.50; label = "ECLIPSE BREAK"
	combo_updated.emit(count, label)
	return multiplier
func reset_combo() -> void:
	count = 0; _timer = 0.0; _sequence.clear(); combo_reset.emit()
