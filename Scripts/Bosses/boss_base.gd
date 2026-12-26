extends CharacterBody2D
class_name BossBase
@export var boss_name: String = "Boss"; @export var active_power: String = "heat"; @export var facing: int = -1
var target: Node2D = null; var health: HealthSystem; var movement: MovementComponent; var combat: CombatComponent; var phase: int = 1
var _rig: Node2D; var _is_blocking := false; var _decision_timer := 0.42; var _anim_time := 0.0
var _body_color: Color = Color(1.0, 0.3, 0.1); var _accent_color: Color = Color(1.0, 0.75, 0.35)
func _ready() -> void:
	var shape := CollisionShape2D.new(); var rect := RectangleShape2D.new(); rect.size = Vector2(72, 140); shape.shape = rect; add_child(shape)
	_rig = VisualFactory.create_fighter_rig("boss", _body_color, _accent_color, 1.25); add_child(_rig)
	health = HealthSystem.new(); health.max_health = 240; health.current_health = 240
	movement = MovementComponent.new(); movement.move_speed = 410.0
	combat = CombatComponent.new(); combat.attack_cooldown = 0.62
	add_child(health); add_child(movement); add_child(combat)
	health.health_changed.connect(func(cur: int, m: int) -> void:
		if phase == 1 and float(cur) / float(m) <= 0.5:
			phase = 2; combat.attack_cooldown *= 0.78; movement.move_speed *= 1.18
	)
func _physics_process(delta: float) -> void:
	_anim_time += delta
	if GameManager.current_state != GameManager.GameState.PLAYING or target == null:
		velocity = Vector2.ZERO; move_and_slide(); VisualFactory.animate_rig(_rig, _anim_time, false, false, false, 0.0); return
	combat.tick(delta)
	var dx: float = target.global_position.x - global_position.x; facing = 1 if dx > 0.0 else -1
	_decision_timer -= delta; var move_dir: float = 0.0
	if _decision_timer <= 0.0:
		_decision_timer = randf_range(0.28, 0.58); _is_blocking = false
		if absf(dx) > 155.0: move_dir = float(facing)
		else:
			var r: float = randf()
			if r < 0.62:
				var th: HealthSystem = target.get("health"); var tb: bool = bool(target.get("_is_blocking"))
				var tp: bool = bool(target.call("is_parrying")) if target.has_method("is_parrying") else false
				var ti: bool = bool(target.call("is_invulnerable")) if target.has_method("is_invulnerable") else false
				var tpow: String = str(target.get("active_power")) if target.get("active_power") != null else ""
				combat.try_attack("power" if (phase == 2 and randf() < 0.4) else "kick", self, facing, target, th, tb, tp, ti, null, active_power, tpow)
			elif r < 0.80: _is_blocking = true
			else: movement.start_dodge(-facing)
	movement.step_physics(self, move_dir, false, not _is_blocking and not combat.is_attacking(), delta)
	_rig.scale.x = float(facing) * 1.25
	VisualFactory.animate_rig(_rig, _anim_time, combat.is_attacking(), _is_blocking, movement.is_dodging(), velocity.x)
func is_invulnerable() -> bool: return movement.is_dodging()
func is_parrying() -> bool: return false
