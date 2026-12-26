extends CanvasLayer
class_name CombatHUD
var _player_bar: ProgressBar; var _enemy_bar: ProgressBar; var _combo_label: Label; var _power_label: Label; var _energy_label: Label; var _banner_label: Label
func _ready() -> void:
	var root := Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(root)
	_player_bar = ProgressBar.new(); _player_bar.position = Vector2(36, 28); _player_bar.size = Vector2(400, 26); root.add_child(_player_bar)
	_enemy_bar = ProgressBar.new(); _enemy_bar.position = Vector2(844, 28); _enemy_bar.size = Vector2(400, 26); root.add_child(_enemy_bar)
	_power_label = Label.new(); _power_label.position = Vector2(36, 62); root.add_child(_power_label)
	_energy_label = Label.new(); _energy_label.position = Vector2(844, 62); root.add_child(_energy_label)
	_combo_label = Label.new(); _combo_label.position = Vector2(36, 88); root.add_child(_combo_label)
	var hint := Label.new(); hint.position = Vector2(36, 682); hint.text = "A/D Move  W Jump  J Punch  K Kick  L Block/Parry  Space Dodge  I Cycle Power  U Cast  T Touch UI"; root.add_child(hint)
	_banner_label = Label.new(); _banner_label.set_anchors_preset(Control.PRESET_CENTER); _banner_label.position = Vector2(-260, -20); _banner_label.visible = false; root.add_child(_banner_label)
func _process(_delta: float) -> void:
	if _energy_label == null: return
	var e := get_node_or_null("/root/EnergyManager")
	if e != null:
		_energy_label.text = "ENERGY: %d/%d (%s)" % [e.current_energy, e.MAX_ENERGY, e.format_refill_time()]
func bind_match(player: AarenController, _veyr: VeyrAI, opponent: Node2D) -> void:
	_player_bar.max_value = player.health.max_health; _player_bar.value = player.health.current_health
	var oh: HealthSystem = opponent.get("health")
	if oh != null:
		_enemy_bar.max_value = oh.max_health; _enemy_bar.value = oh.current_health
		if not oh.health_changed.is_connected(_on_enemy_hp): oh.health_changed.connect(_on_enemy_hp)
	if not player.health.health_changed.is_connected(_on_player_hp): player.health.health_changed.connect(_on_player_hp)
	if not player.combo.combo_updated.is_connected(_on_combo): player.combo.combo_updated.connect(_on_combo)
	if not player.combo.combo_reset.is_connected(func() -> void: _combo_label.text = ""): player.combo.combo_reset.connect(func() -> void: _combo_label.text = "")
	if not PowerManager.power_changed.is_connected(_on_power_changed): PowerManager.power_changed.connect(_on_power_changed)
	_on_power_changed(PowerManager.get_active_power())
func _on_player_hp(cur: int, m: int) -> void: _player_bar.max_value = m; _player_bar.value = cur
func _on_enemy_hp(cur: int, m: int) -> void: _enemy_bar.max_value = m; _enemy_bar.value = cur
func _on_combo(count: int, label: String) -> void: _combo_label.text = "%d HIT - %s" % [count, label]
func _on_power_changed(p: String) -> void: _power_label.text = "POWER: %s (Opposite: %s)" % [p.to_upper(), CounterSystem.get_opposite(p).to_upper()]
func show_banner(t: String) -> void: _banner_label.text = t; _banner_label.visible = true
func hide_banner() -> void: _banner_label.visible = false
