extends Node
class_name MovementComponent
@export var move_speed: float = 520.0
@export var jump_velocity: float = -650.0
@export var gravity: float = 1650.0
@export var dodge_speed: float = 780.0
@export var dodge_duration: float = 0.20
var _dodge_timer: float = 0.0
var _dodge_dir: int = 1
func is_dodging() -> bool: return _dodge_timer > 0.0
func start_dodge(direction: int) -> void:
	_dodge_dir = -1 if direction < 0 else 1; _dodge_timer = dodge_duration
func step_physics(body: CharacterBody2D, input_dir: float, jump_requested: bool, can_move: bool, delta: float) -> void:
	if not body.is_on_floor(): body.velocity.y += gravity * delta
	if _dodge_timer > 0.0:
		_dodge_timer = maxf(0.0, _dodge_timer - delta)
		body.velocity.x = float(_dodge_dir) * dodge_speed
		body.move_and_slide(); return
	if jump_requested and body.is_on_floor() and can_move: body.velocity.y = jump_velocity
	if can_move: body.velocity.x = input_dir * move_speed
	else: body.velocity.x = move_toward(body.velocity.x, 0.0, move_speed * 6.0 * delta)
	body.move_and_slide()
