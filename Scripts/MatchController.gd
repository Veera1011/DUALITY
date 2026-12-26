extends Node2D

enum Polarity { CYAN_KINETIC, EMBER_GRAVITY }
enum AIState { IDLE, TELEGRAPH, STRIKE, COMBO_FOLLOW, GUARD, RECOVERY }

const ARENA_FLOOR_Y := 530.0
const ARENA_MIN_X := 110.0
const ARENA_MAX_X := 1170.0
const MATCH_DURATION := 99.0

@onready var bg_rect: TextureRect = $ArenaLayer/Bg
@onready var music_player: AudioStreamPlayer = $Audio/ArenaTheme
@onready var sfx_player: AudioStreamPlayer = $Audio/SFXPlayer
@onready var combat_fx: Node2D = $Actors/CombatFX
@onready var player_body: Node2D = $Actors/Player
@onready var enemy_body: Node2D = $Actors/Enemy

@onready var player_name_label: Label = $HUD/TopBar/PlayerName
@onready var enemy_name_label: Label = $HUD/TopBar/EnemyName
@onready var player_hp_bar: ProgressBar = $HUD/TopBar/PlayerHP
@onready var enemy_hp_bar: ProgressBar = $HUD/TopBar/EnemyHP
@onready var player_pwr_bar: ProgressBar = $HUD/TopBar/PlayerPower
@onready var enemy_pwr_bar: ProgressBar = $HUD/TopBar/EnemyPower
@onready var timer_label: Label = $HUD/TopBar/TimerBadge/TimerLabel
@onready var polarity_badge: Label = $HUD/TopBar/PolarityLabel
@onready var mute_btn: Button = $HUD/TopBar/MuteBtn
@onready var help_btn: Button = $HUD/TopBar/HelpBtn
@onready var home_btn: Button = $HUD/TopBar/HomeBtn

@onready var combo_label: Label = $HUD/ComboLabel
@onready var telegraph_label: Label = $HUD/TelegraphLabel
@onready var end_banner: PanelContainer = $HUD/EndBanner
@onready var end_label: Label = $HUD/EndBanner/EndLabel
@onready var help_modal: PanelContainer = $HUD/HelpModal
@onready var close_help_btn: Button = $HUD/HelpModal/HelpVBox/CloseHelpBtn

@onready var joystick: Control = $HUD/TouchLeft/Joystick
@onready var dash_btn: Button = $HUD/TouchLeft/DashBtn
@onready var dash_right_btn: Button = $HUD/TouchRight/DashRightBtn
@onready var light_btn: Button = $HUD/TouchRight/LightBtn
@onready var heavy_btn: Button = $HUD/TouchRight/HeavyBtn
@onready var parry_btn: Button = $HUD/TouchRight/ParryBtn
@onready var polarity_btn: Button = $HUD/TouchRight/PolarityBtn

var player_fighter: String = "Aaren"
var enemy_fighter: String = "Veyr"
var selected_perk: String = "Light Swiftness"

var player_max_hp: float = 100.0
var enemy_max_hp: float = 100.0
var player_hp: float = 100.0
var enemy_hp: float = 100.0
var player_power: float = 100.0
var enemy_power: float = 100.0
var player_speed: float = 390.0
var player_vel_x: float = 0.0
var player_dmg_mult: float = 1.0
var player_heavy_mult: float = 1.0
var player_atk_speed_mult: float = 1.0
var player_def_mult: float = 1.0
var ai_mult: float = 1.15

var player_polarity: Polarity = Polarity.CYAN_KINETIC
var enemy_polarity: Polarity = Polarity.EMBER_GRAVITY

var move_dir: float = 0.0
var joy_move_dir: float = 0.0
var player_parry_timer: float = 0.0
var player_attack_cd: float = 0.0
var player_dash_cd: float = 0.0
var player_hitstun: float = 0.0
var feedback_timer: float = 0.0
var shake_amount: float = 0.0

var match_timer: float = MATCH_DURATION
var combo_count: int = 0
var max_combo: int = 0
var match_points: int = 0
var match_ended: bool = false
var is_muted: bool = false
var is_paused: bool = false
var is_pvp: bool = false
var _pvp_sync_accum: float = 0.0

var ai_state: AIState = AIState.IDLE
var ai_timer: float = 0.65
var ai_pending_heavy: bool = false

var _sfx_light: AudioStream = preload("res://Assets/Audio/sfx_light.wav")
var _sfx_heavy: AudioStream = preload("res://Assets/Audio/sfx_heavy.wav")
var _sfx_parry: AudioStream = preload("res://Assets/Audio/sfx_parry.wav")
var _sfx_dash: AudioStream = preload("res://Assets/Audio/sfx_dash.wav")
var _sfx_ko: AudioStream = preload("res://Assets/Audio/sfx_ko.wav")

func _ready() -> void:
	is_pvp = NetworkManager.is_online_match
	# Safely consume energy ONLY when the combat scene actually opens!
	if not is_pvp:
		if not SaveManager.consume_energy(1):
			get_tree().call_deferred("change_scene_to_file", "res://Scenes/Home.tscn")
			return

	player_fighter = SaveManager.selected_fighter
	selected_perk = SaveManager.selected_perk

	var f_data: Dictionary = SaveManager.FIGHTERS.get(player_fighter, SaveManager.FIGHTERS["Aaren"])
	var w_data: Dictionary = SaveManager.WEAPONS.get(SaveManager.selected_weapon, SaveManager.WEAPONS["Kinetic Katana"])
	var a_data: Dictionary = SaveManager.ARMORS.get(SaveManager.selected_armor, SaveManager.ARMORS["Initiate Mantle"])
	var s_id: int = clampi(SaveManager.selected_stage, 1, 4)
	var s_data: Dictionary = SaveManager.STAGES.get(s_id, SaveManager.STAGES[1])

	player_polarity = Polarity.CYAN_KINETIC if int(f_data["polarity"]) == 0 else Polarity.EMBER_GRAVITY
	if is_pvp:
		enemy_fighter = NetworkManager.opponent_fighter
		var ef_data: Dictionary = SaveManager.FIGHTERS.get(enemy_fighter, SaveManager.FIGHTERS["Veyr"])
		enemy_polarity = Polarity.CYAN_KINETIC if int(ef_data["polarity"]) == 0 else Polarity.EMBER_GRAVITY
		enemy_max_hp = NetworkManager.opponent_max_hp
		enemy_hp = enemy_max_hp
		enemy_body.weapon_name = NetworkManager.opponent_weapon
	else:
		enemy_fighter = str(s_data["boss"])
		if enemy_fighter == player_fighter:
			enemy_fighter = "Veyr" if player_fighter == "Aaren" else "Aaren"
		enemy_polarity = Polarity.EMBER_GRAVITY if player_polarity == Polarity.CYAN_KINETIC else Polarity.CYAN_KINETIC
		var e_data: Dictionary = SaveManager.FIGHTERS.get(enemy_fighter, SaveManager.FIGHTERS["Veyr"])
		enemy_max_hp = float(e_data["hp"]) * (1.18 + (s_id - 1) * 0.22)
		enemy_hp = enemy_max_hp
		enemy_body.weapon_name = "Twin Ember Blades" if enemy_polarity == Polarity.EMBER_GRAVITY else "Kinetic Katana"
		enemy_body.armor_name = "Duality Crest" if s_id >= 3 else "Initiate Mantle"

	player_max_hp = float(f_data["hp"]) + float(a_data["hp_bonus"])
	player_hp = player_max_hp
	player_speed = float(f_data["speed"]) * (1.2 if selected_perk == "Light Swiftness" else 1.0)
	player_dmg_mult = float(f_data["dmg_mult"]) * float(w_data["dmg_mult"])
	player_heavy_mult = float(w_data["heavy_mult"]) * (1.2 if selected_perk == "Gravity Force" else 1.0)
	player_atk_speed_mult = float(w_data["speed_mult"]) * (1.22 if selected_perk == "Light Swiftness" else 1.0)
	player_def_mult = float(a_data["def_mult"])
	ai_mult = float(s_data["ai_mult"])

	player_hp_bar.max_value = player_max_hp
	enemy_hp_bar.max_value = enemy_max_hp

	# Reflect selected stage background cleanly
	var bg_path: String = str(s_data["bg"])
	if ResourceLoader.exists(bg_path):
		bg_rect.texture = load(bg_path)
	bg_rect.modulate = Color.WHITE
	combat_fx.set_stage_theme(s_id == 2 or s_id == 4)

	# Music with proper WAV loop_end fix
	var music_path: String = "res://Assets/Audio/boss_theme.wav" if (is_pvp or s_id >= 3) else "res://Assets/Audio/arena_theme.mp3"
	if ResourceLoader.exists(music_path):
		var stream = load(music_path)
		if stream is AudioStreamMP3:
			(stream as AudioStreamMP3).loop = true
		elif stream is AudioStreamWAV:
			var wav: AudioStreamWAV = stream
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = int(wav.get_length() * wav.mix_rate)
		music_player.stream = stream
		if SaveManager.music_enabled:
			music_player.play()

	var p_start_x: float = 400.0 if (not is_pvp or NetworkManager.is_host) else 880.0
	var e_start_x: float = 880.0 if (not is_pvp or NetworkManager.is_host) else 400.0
	player_body.position = Vector2(p_start_x, ARENA_FLOOR_Y)
	enemy_body.position = Vector2(e_start_x, ARENA_FLOOR_Y)
	player_body.fighter_name = player_fighter
	player_body.weapon_name = SaveManager.selected_weapon
	player_body.armor_name = SaveManager.selected_armor
	enemy_body.fighter_name = enemy_fighter

	player_name_label.text = player_fighter.to_upper()
	enemy_name_label.text = (NetworkManager.opponent_name.to_upper()) if is_pvp else ("%s  (%s)" % [enemy_fighter.to_upper(), str(s_data["chapter"])])
	end_banner.visible = false
	help_modal.visible = false

	_bind_controls()
	_sync_visuals()
	_sync_hud()

func _bind_controls() -> void:
	joystick.axis_changed.connect(func(x: float): joy_move_dir = x)
	dash_btn.button_down.connect(_perform_dash)
	dash_right_btn.button_down.connect(_perform_dash)
	light_btn.button_down.connect(func(): _perform_player_attack(false))
	heavy_btn.button_down.connect(func(): _perform_player_attack(true))
	parry_btn.button_down.connect(_perform_parry)
	polarity_btn.button_down.connect(_toggle_polarity)
	mute_btn.pressed.connect(_toggle_mute)
	help_btn.pressed.connect(func(): _set_help_open(true))
	close_help_btn.pressed.connect(func(): _set_help_open(false))
	home_btn.pressed.connect(func():
		NetworkManager.close_connection()
		get_tree().change_scene_to_file("res://Scenes/Home.tscn")
	)

	var icon_map: Dictionary = {
		light_btn: "res://Assets/Icons/ui_light.png",
		heavy_btn: "res://Assets/Icons/ui_heavy.png",
		parry_btn: "res://Assets/Icons/ui_parry.png",
		polarity_btn: "res://Assets/Icons/ui_polarity.png",
	}
	for b in icon_map.keys():
		var ip: String = str(icon_map[b])
		if ResourceLoader.exists(ip):
			b.icon = load(ip)
			b.expand_icon = true
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP

func _set_help_open(open: bool) -> void:
	is_paused = open
	help_modal.visible = open

func _unhandled_input(event: InputEvent) -> void:
	if match_ended or is_paused:
		return
	if event.is_action_pressed("punch"):
		_perform_player_attack(false)
	elif event.is_action_pressed("kick"):
		_perform_player_attack(true)
	elif event.is_action_pressed("block"):
		_perform_parry()
	elif event.is_action_pressed("power_cycle"):
		_toggle_polarity()
	elif event.is_action_pressed("dodge"):
		_perform_dash()

func _toggle_mute() -> void:
	is_muted = not is_muted
	music_player.stream_paused = is_muted
	mute_btn.text = "MUTE" if is_muted else "SFX"

func _play_sfx(stream: AudioStream) -> void:
	if is_muted or not SaveManager.sfx_enabled or stream == null:
		return
	sfx_player.stream = stream
	sfx_player.play()

func _toggle_polarity() -> void:
	if match_ended or is_paused:
		return
	player_polarity = Polarity.EMBER_GRAVITY if player_polarity == Polarity.CYAN_KINETIC else Polarity.CYAN_KINETIC
	player_power = maxf(0.0, player_power - 12.0)
	_set_feedback("CYAN / KINETIC" if player_polarity == Polarity.CYAN_KINETIC else "EMBER / GRAVITY", 0.65)
	_sync_visuals()
	_sync_hud()

func _perform_dash() -> void:
	if match_ended or is_paused or player_dash_cd > 0.0 or player_hitstun > 0.0:
		return
	player_dash_cd = 0.68
	var dir: float = move_dir if absf(move_dir) > 0.1 else (1.0 if enemy_body.position.x >= player_body.position.x else -1.0)
	player_body.position.x = clampf(player_body.position.x + dir * 160.0, ARENA_MIN_X, ARENA_MAX_X)
	player_body.trigger_dash()
	_play_sfx(_sfx_dash)
	_set_feedback("DASH", 0.35)

func _perform_parry() -> void:
	if match_ended or is_paused:
		return
	player_parry_timer = 0.44
	_set_feedback("PARRY STANCE", 0.4)

func _clash_point() -> Vector2:
	return (player_body.position + enemy_body.position) * 0.5 + Vector2(0.0, -108.0)

func _perform_player_attack(is_heavy: bool) -> void:
	if match_ended or is_paused or player_attack_cd > 0.0 or player_hitstun > 0.0:
		return
	player_attack_cd = (0.56 if is_heavy else 0.26) / player_atk_speed_mult
	player_body.trigger_attack(is_heavy)
	_play_sfx(_sfx_heavy if is_heavy else _sfx_light)

	var dist: float = absf(enemy_body.position.x - player_body.position.x)
	var reach: float = 250.0 if is_heavy else 210.0
	if dist > reach:
		return

	var cp: Vector2 = _clash_point()
	if ai_state == AIState.GUARD and not is_heavy:
		_trigger_impact(4.5)
		combat_fx.spawn_clash(cp, Color(0.45, 0.92, 1.0), Color(1.0, 1.0, 1.0), 12)
		_set_feedback("ENEMY BLOCKED!", 0.65)
		combo_count = 0
		ai_state = AIState.TELEGRAPH
		ai_pending_heavy = false
		ai_timer = 0.34 / sqrt(ai_mult)
		return

	if ai_state == AIState.TELEGRAPH and is_heavy:
		_trigger_impact(12.0)
		combat_fx.spawn_clash(cp, Color(0.35, 0.92, 1.0), Color(1.0, 0.55, 0.18), 26)
		match_points += 45
		player_power = minf(100.0, player_power + 24.0)
		combo_count += 2
		max_combo = maxi(max_combo, combo_count)
		_damage_enemy(26.0 * player_dmg_mult * player_heavy_mult, "COUNTER! CLASH +45")
		ai_state = AIState.RECOVERY
		ai_timer = 0.7
		return

	var dmg: float = (16.0 * player_heavy_mult if is_heavy else 8.5) * player_dmg_mult
	if ai_state == AIState.GUARD and is_heavy:
		dmg *= 0.65
		_set_feedback("GUARD BREAK!", 0.7)
		ai_state = AIState.RECOVERY
		ai_timer = 0.6

	var advantage: bool = (player_polarity != enemy_polarity)
	if advantage:
		dmg *= 1.35
		match_points += 15

	combo_count += 1
	max_combo = maxi(max_combo, combo_count)
	match_points += 12 if is_heavy else 6
	player_power = minf(100.0, player_power + (14.0 if is_heavy else 8.0))

	combat_fx.spawn_clash(cp, Color(0.28, 0.9, 1.0) if player_polarity == Polarity.CYAN_KINETIC else Color(1.0, 0.45, 0.14), Color(1.0, 0.92, 0.55), 18 if is_heavy else 10)
	_trigger_impact(9.0 if is_heavy else 4.0)
	_damage_enemy(dmg, "POLARITY ADVANTAGE!" if advantage else "")

func _damage_enemy(amount: float, tag: String) -> void:
	enemy_hp = maxf(0.0, enemy_hp - amount)
	enemy_body.trigger_hit()
	if is_pvp:
		_rpc_take_hit.rpc(amount, tag)
	var push_dir: float = signf(enemy_body.position.x - player_body.position.x)
	if push_dir == 0.0:
		push_dir = 1.0
	enemy_body.position.x = clampf(enemy_body.position.x + push_dir * 30.0, ARENA_MIN_X, ARENA_MAX_X)
	if tag != "":
		_set_feedback(tag, 0.8)
	_sync_hud()
	if enemy_hp <= 0.0:
		_finish_match(true)

@rpc("any_peer", "unreliable")
func _rpc_sync_state(x_pos: float, pol: int, is_parrying: bool, mv: float) -> void:
	enemy_body.position.x = lerpf(enemy_body.position.x, x_pos, 0.6)
	enemy_polarity = Polarity.CYAN_KINETIC if pol == 0 else Polarity.EMBER_GRAVITY
	enemy_body.parry_active = is_parrying
	enemy_body.move_amount = mv

@rpc("any_peer", "reliable")
func _rpc_take_hit(raw_dmg: float, tag: String) -> void:
	if match_ended:
		return
	if player_parry_timer > 0.0:
		_play_sfx(_sfx_parry)
		combat_fx.spawn_clash(_clash_point(), Color(0.5, 0.95, 1.0), Color(1.0, 1.0, 1.0), 20)
		_set_feedback("PERFECT PARRY!", 0.8)
		return
	var final_dmg: float = raw_dmg * player_def_mult
	player_hp = maxf(0.0, player_hp - final_dmg)
	player_body.trigger_hit()
	player_hitstun = 0.20
	_trigger_impact(7.0)
	if tag != "":
		_set_feedback(tag, 0.6)
	if player_hp <= 0.0:
		_finish_match(false)

func _set_feedback(text: String, duration: float) -> void:
	telegraph_label.text = text
	feedback_timer = duration

func _trigger_impact(strength: float) -> void:
	shake_amount = maxf(shake_amount, strength)

func _process(delta: float) -> void:
	if match_ended or is_paused:
		return

	if shake_amount > 0.2:
		$Actors.position = Vector2(randf_range(-shake_amount, shake_amount), randf_range(-shake_amount * 0.6, shake_amount * 0.6))
		shake_amount = lerpf(shake_amount, 0.0, minf(1.0, delta * 18.0))
	else:
		$Actors.position = Vector2.ZERO
		shake_amount = 0.0

	match_timer = maxf(0.0, match_timer - delta)
	if match_timer <= 0.0:
		_finish_match(player_hp >= enemy_hp)
		return

	player_attack_cd = maxf(0.0, player_attack_cd - delta)
	player_dash_cd = maxf(0.0, player_dash_cd - delta)
	player_hitstun = maxf(0.0, player_hitstun - delta)
	player_parry_timer = maxf(0.0, player_parry_timer - delta)
	player_power = minf(100.0, player_power + delta * 6.0)
	enemy_power = minf(100.0, enemy_power + delta * 6.0)
	feedback_timer = maxf(0.0, feedback_timer - delta)
	if feedback_timer <= 0.0 and ai_state != AIState.TELEGRAPH:
		telegraph_label.text = ""

	var kb_dir: float = 0.0
	if Input.is_action_pressed("move_left"):
		kb_dir -= 1.0
	if Input.is_action_pressed("move_right"):
		kb_dir += 1.0
	move_dir = joy_move_dir if absf(joy_move_dir) > 0.1 else kb_dir

	# Smooth accelerated movement for fluid fighting feel
	var target_vx: float = move_dir * player_speed if player_hitstun <= 0.0 else 0.0
	player_vel_x = move_toward(player_vel_x, target_vx, 2800.0 * delta)
	player_body.position.x = clampf(player_body.position.x + player_vel_x * delta, ARENA_MIN_X, ARENA_MAX_X)

	if is_pvp:
		_pvp_sync_accum += delta
		if _pvp_sync_accum >= 0.033:
			_pvp_sync_accum = 0.0
			_rpc_sync_state.rpc(player_body.position.x, int(player_polarity), player_parry_timer > 0.0, move_dir)
	else:
		_update_ai(delta)
	_sync_visuals()
	_sync_hud()

func _update_ai(delta: float) -> void:
	ai_timer -= delta
	var dx: float = player_body.position.x - enemy_body.position.x
	var dist: float = absf(dx)
	enemy_body.move_amount = 0.0

	match ai_state:
		AIState.IDLE:
			if dist > 175.0:
				var chase_spd: float = 255.0 * ai_mult
				enemy_body.position.x = clampf(enemy_body.position.x + signf(dx) * chase_spd * delta, ARENA_MIN_X, ARENA_MAX_X)
				enemy_body.move_amount = signf(dx)
				if dist > 360.0 and ai_timer <= 0.15 and randf() < 0.35:
					enemy_body.position.x = clampf(enemy_body.position.x + signf(dx) * 120.0, ARENA_MIN_X, ARENA_MAX_X)
					enemy_body.trigger_dash()
			elif ai_timer <= 0.0:
				if player_attack_cd > 0.05 and randf() < 0.38:
					ai_state = AIState.GUARD
					ai_timer = 0.48
					return
				if randf() < 0.65:
					enemy_polarity = player_polarity
				else:
					enemy_polarity = Polarity.EMBER_GRAVITY if player_polarity == Polarity.CYAN_KINETIC else Polarity.CYAN_KINETIC
				ai_pending_heavy = randf() < 0.48
				ai_state = AIState.TELEGRAPH
				ai_timer = (0.50 if ai_pending_heavy else 0.30) / sqrt(ai_mult)
				telegraph_label.text = "! HEAVY TELEGRAPH !" if ai_pending_heavy else "! STRIKE !"
				feedback_timer = ai_timer + 0.1
		AIState.GUARD:
			if ai_timer <= 0.0:
				ai_state = AIState.TELEGRAPH
				ai_pending_heavy = randf() < 0.5
				ai_timer = 0.36 / sqrt(ai_mult)
				telegraph_label.text = "! COUNTER !"
				feedback_timer = ai_timer + 0.1
		AIState.TELEGRAPH:
			if ai_timer <= 0.0:
				ai_state = AIState.STRIKE
				ai_timer = 0.12
		AIState.STRIKE:
			enemy_body.trigger_attack(ai_pending_heavy)
			if dist <= 220.0:
				if player_parry_timer > 0.0:
					_trigger_impact(11.0)
					_play_sfx(_sfx_parry)
					combat_fx.spawn_clash(_clash_point(), Color(0.42, 0.94, 1.0), Color(1.0, 0.85, 0.35), 22)
					combo_count += 1
					max_combo = maxi(max_combo, combo_count)
					match_points += 35
					player_power = minf(100.0, player_power + 22.0)
					_set_feedback("PERFECT PARRY! +35", 0.9)
					ai_state = AIState.RECOVERY
					ai_timer = 0.85
					return
				var dmg: float = (12.0 if ai_pending_heavy else 6.5) * sqrt(ai_mult) * player_def_mult
				player_hp = maxf(0.0, player_hp - dmg)
				player_body.trigger_hit()
				combat_fx.spawn_clash(_clash_point(), Color(1.0, 0.38, 0.12), Color(1.0, 0.9, 0.45), 14)
				player_hitstun = 0.22
				combo_count = 0
				_trigger_impact(9.0 if ai_pending_heavy else 5.0)
				if player_hp <= 0.0:
					_finish_match(false)
					return
				if not ai_pending_heavy and randf() < 0.55:
					ai_state = AIState.COMBO_FOLLOW
					ai_timer = 0.22 / sqrt(ai_mult)
					return
			ai_state = AIState.RECOVERY
			ai_timer = 0.68 / sqrt(ai_mult)
		AIState.COMBO_FOLLOW:
			if ai_timer <= 0.0:
				enemy_body.trigger_attack(true)
				if dist <= 225.0 and player_parry_timer <= 0.0:
					var dmg2: float = 8.5 * sqrt(ai_mult) * player_def_mult
					player_hp = maxf(0.0, player_hp - dmg2)
					player_body.trigger_hit()
					_trigger_impact(8.0)
					if player_hp <= 0.0:
						_finish_match(false)
						return
				elif dist <= 225.0 and player_parry_timer > 0.0:
					_play_sfx(_sfx_parry)
					combat_fx.spawn_clash(_clash_point(), Color(0.45, 0.94, 1.0), Color(1.0, 1.0, 1.0), 18)
					_set_feedback("PARRY! +35", 0.8)
					match_points += 35
				ai_state = AIState.RECOVERY
				ai_timer = 0.62 / sqrt(ai_mult)
		AIState.RECOVERY:
			if ai_timer <= 0.0:
				ai_state = AIState.IDLE
				ai_timer = 0.30 / sqrt(ai_mult)

func _sync_visuals() -> void:
	var p_to_e: float = enemy_body.position.x - player_body.position.x
	player_body.facing = 1.0 if p_to_e >= 0.0 else -1.0
	enemy_body.facing = -player_body.facing

	player_body.is_cyan = (player_polarity == Polarity.CYAN_KINETIC)
	enemy_body.is_cyan = (enemy_polarity == Polarity.CYAN_KINETIC)
	player_body.parry_active = (player_parry_timer > 0.0)
	enemy_body.parry_active = (ai_state == AIState.GUARD)
	enemy_body.telegraph_active = (ai_state == AIState.TELEGRAPH)
	player_body.move_amount = move_dir

func _finish_match(player_won: bool) -> void:
	if match_ended:
		return
	match_ended = true
	$Actors.position = Vector2.ZERO
	_play_sfx(_sfx_ko)

	var stage_bonus: int = SaveManager.selected_stage * 25
	var pvp_bonus: int = 120 if (is_pvp and player_won) else 0
	var bonus: int = ((75 + stage_bonus + pvp_bonus) if player_won else 15)
	var final_points: int = match_points + bonus + (max_combo * 5)
	SaveManager.record_match_result(player_won, final_points, max_combo)

	end_label.text = ("VICTORY +%d PTS\nNEXT CHAPTER READY!" % final_points) if player_won else ("DEFEAT +%d PTS" % final_points)
	end_banner.visible = true

	await get_tree().create_timer(2.0, true, false, true).timeout
	if is_pvp:
		NetworkManager.close_connection()
		get_tree().change_scene_to_file("res://Scenes/OnlineLobby.tscn")
	elif player_won:
		get_tree().change_scene_to_file("res://Scenes/ChapterSelect.tscn")
	else:
		get_tree().change_scene_to_file("res://Scenes/Home.tscn")

func _sync_hud() -> void:
	player_hp_bar.value = player_hp
	enemy_hp_bar.value = enemy_hp
	player_pwr_bar.value = player_power
	enemy_pwr_bar.value = enemy_power
	timer_label.text = "%d" % int(ceil(match_timer))
	polarity_badge.text = "%s vs %s" % [
		"CYAN/KINETIC" if player_polarity == Polarity.CYAN_KINETIC else "EMBER/GRAVITY",
		"EMBER/GRAVITY" if enemy_polarity == Polarity.EMBER_GRAVITY else "CYAN/KINETIC",
	]
	combo_label.text = "%d HIT COMBO!" % combo_count if combo_count > 1 else ""
