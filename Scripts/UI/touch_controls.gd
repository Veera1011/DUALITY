extends CanvasLayer
class_name TouchControls
func _ready() -> void:
	_add_btn("LEFT", Vector2(36, 560), Vector2(88, 72), "move_left")
	_add_btn("RIGHT", Vector2(138, 560), Vector2(88, 72), "move_right")
	_add_btn("JUMP", Vector2(86, 476), Vector2(88, 68), "jump")
	_add_btn("PUNCH", Vector2(980, 560), Vector2(84, 68), "punch")
	_add_btn("KICK", Vector2(1076, 560), Vector2(84, 68), "kick")
	_add_btn("PWR", Vector2(1172, 560), Vector2(76, 68), "power_cast")
	_add_btn("BLOCK", Vector2(980, 480), Vector2(84, 64), "block")
	_add_btn("DODGE", Vector2(1076, 480), Vector2(84, 64), "dodge")
	_add_btn("CYC", Vector2(1172, 480), Vector2(76, 64), "power_cycle")
func _add_btn(lbl: String, pos: Vector2, sz: Vector2, act: String) -> void:
	var b := Button.new(); b.text = lbl; b.position = pos; b.size = sz
	b.button_down.connect(func() -> void: Input.action_press(act))
	b.button_up.connect(func() -> void: Input.action_release(act))
	add_child(b)
