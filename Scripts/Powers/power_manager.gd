extends Node
const POWERS := ["heat", "cold", "force", "repulsion", "acceleration", "deceleration"]
var active_index: int = 0
signal power_changed(power_id: String)
func get_active_power() -> String: return POWERS[active_index]
func cycle_power() -> String:
	active_index = (active_index + 1) % POWERS.size()
	var p: String = get_active_power()
	power_changed.emit(p)
	return p
func get_power_color(power_id: String) -> Color:
	match power_id:
		"heat": return Color(1.0, 0.35, 0.15)
		"cold": return Color(0.25, 0.78, 1.0)
		"force": return Color(0.95, 0.75, 0.20)
		"repulsion": return Color(0.65, 0.35, 1.0)
		"acceleration": return Color(0.25, 1.0, 0.55)
		"deceleration": return Color(0.55, 0.55, 0.75)
		_: return Color.WHITE
