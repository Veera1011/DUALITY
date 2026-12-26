extends CharacterBody2D
class_name VeyrAI
@export var facing: int = 1
var ally: Node2D = null; var enemy: Node2D = null
var health: HealthSystem; var movement: MovementComponent; var combat: CombatComponent; var personality: VeyrPersonality
var active_power: String = "cold"
var _rig: Node2D; var _is_blocking := false; var _decision_timer := 0.4; var _anim_time := 0.0
func _ready() -> void:
	var shape := CollisionShape2D.new(); var rect := RectangleShape2D.new(); rect.size = Vector2(52, 114); shape.shape = rect; add_child(shape)
	_rig = VisualFactory.create_fighter_rig("veyr", Color(0.55, 0.30, 0.98), Color(0.88, 0.65, 1.0), 0.95); add_child(_rig)
	health = HealthSystem.new(); health.max_health = 120; health.current_health = 120
	movement = MovementComponent.new(); movement.move_speed = 460.0
	combat = CombatComponent.new(); combat.attack_cooldown = 0.65
	personality = VeyrPersonality.new()
	add_child(health); add_child(movement); add_child(combat); add_child(personality)
func _physics_process(delta: float) -> void:
	_anim_time += delta
	if GameManager.current_state != GameManager.GameState.PLAYING or enemy == null:
		velocity = Vector2.ZERO; move_and_slide(); VisualFactory.animate_rig(_rig, _anim_time, false, false, false, 0.0); return
	combat.tick(delta)
	var dx: float = enemy.global_position.x - global_position.x; facing = 1 if dx > 0.0 else -1
	_decision_timer -= delta; var move_dir: float = 0.0
	if _decision_timer <= 0.0:
		_decision_timer = randf_range(0.32, 0.62); _is_blocking = false
		var ally_hp: float = 1.0
		if ally != null:
			var ah: HealthSystem = ally.get("health")
			if ah != null and ah.max_health > 0: ally_hp = float(ah.current_health) / float(ah.max_health)
		match personality.choose_action(absf(dx), ally_hp):
			"strike", "assist_attack":
				var eh: HealthSystem = enemy.get("health"); var eb: bool = bool(enemy.get("_is_blocking"))
				var ei: bool = bool(enemy.call("is_invulnerable")) if enemy.has_method("is_invulnerable") else false
				var ep: String = str(enemy.get("active_power")) if enemy.get("active_power") != null else ""
				combat.try_attack("power" if ally_hp < 0.35 else "punch", self, facing, enemy, eh, eb, false, ei, null, active_power, ep)
			"dodge_back": movement.start_dodge(-facing)
			"guard": _is_blocking = true
			"flank": move_dir = float(facing)
	movement.step_physics(self, move_dir, false, not _is_blocking and not combat.is_attacking(), delta)
	_rig.scale.x = float(facing) * 0.95
	VisualFactory.animate_rig(_rig, _anim_time, combat.is_attacking(), _is_blocking, movement.is_dodging(), velocity.x)
func is_invulnerable() -> bool: return movement.is_dodging()
func is_parrying() -> bool: return false
