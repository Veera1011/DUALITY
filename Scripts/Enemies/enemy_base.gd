extends CharacterBody2D
class_name EnemyBase
@export var enemy_type: String = "striker"; @export var facing: int = -1
var target: Node2D = null; var health: HealthSystem; var movement: MovementComponent; var combat: CombatComponent
var active_power: String = "heat"
var _rig: Node2D; var _is_blocking := false; var _decision_timer := 0.45; var _block_timer := 0.0; var _anim_time := 0.0
func _ready() -> void:
	var shape := CollisionShape2D.new(); var rect := RectangleShape2D.new(); rect.size = Vector2(56, 120); shape.shape = rect; add_child(shape)
	health = HealthSystem.new(); movement = MovementComponent.new(); combat = CombatComponent.new()
	var col := Color(0.95, 0.32, 0.38); var acc := Color(1.0, 0.65, 0.45)
	match enemy_type:
		"tank": health.max_health = 160; movement.move_speed = 260.0; combat.punch_damage = 14; active_power = "force"; col = Color(0.65, 0.42, 0.24); acc = Color(1.0, 0.78, 0.32)
		"phantom": health.max_health = 85; movement.move_speed = 460.0; combat.attack_cooldown = 0.55; active_power = "acceleration"; col = Color(0.25, 0.80, 0.72); acc = Color(0.65, 1.0, 0.88)
		_: health.max_health = 110; movement.move_speed = 380.0; combat.attack_cooldown = 0.70; active_power = "heat"
	health.current_health = health.max_health
	_rig = VisualFactory.create_fighter_rig("enemy", col, acc, 1.0)
	add_child(_rig); add_child(health); add_child(movement); add_child(combat)
func _physics_process(delta: float) -> void:
	_anim_time += delta
	if GameManager.current_state != GameManager.GameState.PLAYING or target == null:
		velocity = Vector2.ZERO; move_and_slide(); VisualFactory.animate_rig(_rig, _anim_time, false, false, false, 0.0); return
	combat.tick(delta)
	if _block_timer > 0.0: _block_timer = maxf(0.0, _block_timer - delta); _is_blocking = _block_timer > 0.0
	var dx: float = target.global_position.x - global_position.x; facing = 1 if dx > 0.0 else -1
	_decision_timer -= delta; var move_dir: float = 0.0
	if _decision_timer <= 0.0:
		_decision_timer = randf_range(0.35, 0.72)
		if absf(dx) > 130.0: move_dir = float(facing)
		else:
			var r: float = randf()
			if r < 0.5:
				var th: HealthSystem = target.get("health"); var tb: bool = bool(target.get("_is_blocking"))
				var tp: bool = bool(target.call("is_parrying")) if target.has_method("is_parrying") else false
				var ti: bool = bool(target.call("is_invulnerable")) if target.has_method("is_invulnerable") else false
				var tpow: String = str(target.get("active_power")) if target.get("active_power") != null else ""
				combat.try_attack("kick" if randf() < 0.4 else "punch", self, facing, target, th, tb, tp, ti, null, active_power, tpow)
			elif r < 0.75: _block_timer = 0.45; _is_blocking = true
			else: move_dir = float(-facing)
	movement.step_physics(self, move_dir, false, not _is_blocking and not combat.is_attacking(), delta)
	_rig.scale.x = float(facing)
	VisualFactory.animate_rig(_rig, _anim_time, combat.is_attacking(), _is_blocking, movement.is_dodging(), velocity.x)
func is_invulnerable() -> bool: return false
func is_parrying() -> bool: return false
