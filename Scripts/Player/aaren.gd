extends CharacterBody2D
class_name AarenController
@export var facing: int = 1
var opponent: Node2D = null
var health: HealthSystem; var combo: ComboSystem; var movement: MovementComponent; var combat: CombatComponent
var active_power: String = "heat"
var _rig: Node2D; var _is_blocking := false; var _parry_window := 0.0; var _dodge_cooldown := 0.0; var _power_cooldown := 0.0; var _anim_time := 0.0
func _ready() -> void:
	var shape := CollisionShape2D.new(); var rect := RectangleShape2D.new(); rect.size = Vector2(56, 120); shape.shape = rect; add_child(shape)
	_rig = VisualFactory.create_fighter_rig("aaren", Color(0.20, 0.68, 1.0), Color(0.55, 0.95, 1.0), 1.0); add_child(_rig)
	health = HealthSystem.new(); health.max_health = 100 + ProgressionManager.get_skill_bonus("vitality"); health.current_health = health.max_health
	combo = ComboSystem.new(); movement = MovementComponent.new(); combat = CombatComponent.new()
	add_child(health); add_child(combo); add_child(movement); add_child(combat)
	active_power = PowerManager.get_active_power()
	PowerManager.power_changed.connect(func(p: String) -> void: active_power = p)
func _physics_process(delta: float) -> void:
	_anim_time += delta
	if GameManager.current_state != GameManager.GameState.PLAYING:
		velocity = Vector2.ZERO; move_and_slide(); VisualFactory.animate_rig(_rig, _anim_time, false, false, false, 0.0); return
	if _dodge_cooldown > 0.0: _dodge_cooldown = maxf(0.0, _dodge_cooldown - delta)
	if _power_cooldown > 0.0: _power_cooldown = maxf(0.0, _power_cooldown - delta)
	if _parry_window > 0.0: _parry_window = maxf(0.0, _parry_window - delta)
	combat.tick(delta)
	if Input.is_action_just_pressed("power_cycle"): active_power = PowerManager.cycle_power()
	var input_dir: float = Input.get_axis("move_left", "move_right")
	if absf(input_dir) > 0.05 and not combat.is_attacking(): facing = 1 if input_dir > 0.0 else -1
	if Input.is_action_just_pressed("block"): _parry_window = 0.18
	_is_blocking = Input.is_action_pressed("block") and not movement.is_dodging() and not combat.is_attacking()
	if Input.is_action_just_pressed("dodge") and _dodge_cooldown <= 0.0 and not _is_blocking:
		var dodge_dir: int = int(sign(input_dir)) if absf(input_dir) > 0.05 else facing
		movement.start_dodge(dodge_dir); _dodge_cooldown = 0.50
	movement.step_physics(self, input_dir, Input.is_action_just_pressed("jump"), not _is_blocking and not combat.is_attacking(), delta)
	if not _is_blocking and not movement.is_dodging() and opponent != null:
		var oh: HealthSystem = opponent.get("health")
		var ob: bool = bool(opponent.get("_is_blocking"))
		var op: bool = bool(opponent.call("is_parrying")) if opponent.has_method("is_parrying") else false
		var oi: bool = bool(opponent.call("is_invulnerable")) if opponent.has_method("is_invulnerable") else false
		var opow: String = str(opponent.get("active_power")) if opponent.get("active_power") != null else ""
		var wb: int = ProgressionManager.get_weapon_damage_bonus()
		if Input.is_action_just_pressed("punch"):
			combat.try_attack("punch", self, facing, opponent, oh, ob, op, oi, combo, active_power, opow, wb)
		elif Input.is_action_just_pressed("kick"):
			combat.try_attack("kick", self, facing, opponent, oh, ob, op, oi, combo, active_power, opow, wb)
		elif Input.is_action_just_pressed("power_cast") and _power_cooldown <= 0.0:
			_power_cooldown = 1.6
			combat.try_attack("power", self, facing, opponent, oh, ob, op, oi, combo, active_power, opow, wb)
	_rig.scale.x = float(facing)
	var core := _rig.get_node_or_null("Core") as Polygon2D
	if core != null: core.color = PowerManager.get_power_color(active_power)
	VisualFactory.animate_rig(_rig, _anim_time, combat.is_attacking(), _is_blocking, movement.is_dodging(), velocity.x)
func is_invulnerable() -> bool: return movement.is_dodging()
func is_parrying() -> bool: return _parry_window > 0.0
