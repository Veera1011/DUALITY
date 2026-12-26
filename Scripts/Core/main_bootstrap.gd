extends Node2D
class_name MainBootstrap

var _arena: ArenaBuilder
var _player: AarenController
var _veyr: VeyrAI
var _opponent: CharacterBody2D
var _hud: CombatHUD
var _menu: MainMenu
var _touch_ui: TouchControls
var _story_box: StoryDialogueBox
var _round_over := false

func _ready() -> void:
	SaveManager.load_all()
	_setup_input_fallbacks()

	_arena = ArenaBuilder.new()
	_arena.name = "Arena"
	add_child(_arena)
	_arena.build(StoryManager.current_chapter)

	_hud = CombatHUD.new()
	_hud.name = "CombatHUD"
	add_child(_hud)

	_touch_ui = TouchControls.new()
	_touch_ui.name = "TouchControls"
	_touch_ui.visible = GameManager.touch_controls_enabled
	add_child(_touch_ui)

	_story_box = StoryDialogueBox.new()
	_story_box.name = "StoryDialogueBox"
	add_child(_story_box)

	_menu = MainMenu.new()
	_menu.name = "MainMenu"
	add_child(_menu)
	_menu.start_chapter_requested.connect(_start_chapter)
	_menu.boss_rush_requested.connect(_start_boss_fight)
	_menu.training_requested.connect(_start_training)

	_hud.visible = false
	GameManager.set_state(GameManager.GameState.MENU)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_touch"):
		GameManager.touch_controls_enabled = not GameManager.touch_controls_enabled
		_touch_ui.visible = GameManager.touch_controls_enabled
	if event.is_action_pressed("restart") and _round_over:
		if GameManager.current_mode == "training":
			_start_training()
		elif GameManager.current_mode == "boss_rush":
			_start_boss_fight(GameManager.selected_boss_id)
		else:
			_start_chapter(StoryManager.current_chapter)

func _setup_input_fallbacks() -> void:
	var mappings := {
		"move_left": KEY_A, "move_right": KEY_D, "jump": KEY_W,
		"punch": KEY_J, "kick": KEY_K, "block": KEY_L, "dodge": KEY_SPACE,
		"power_cast": KEY_U, "power_cycle": KEY_I, "toggle_touch": KEY_T, "restart": KEY_R,
	}
	for action_name in mappings:
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		if InputMap.action_get_events(action_name).is_empty():
			var ev := InputEventKey.new()
			ev.physical_keycode = mappings[action_name]
			InputMap.action_add_event(action_name, ev)

func _clear_fighters() -> void:
	for node_name in ["Aaren", "Veyr", "Opponent"]:
		var n := _arena.get_node_or_null(node_name)
		if n != null:
			n.queue_free()
	_player = null
	_veyr = null
	_opponent = null

func _check_and_spend_energy() -> bool:
	var e := get_node_or_null("/root/EnergyManager")
	if e != null and not e.can_start_fight():
		_menu.visible = true
		_hud.visible = true
		_hud.show_banner("OUT OF ENERGY — Refills in %s" % e.format_refill_time())
		return false
	if e != null:
		e.consume_fight_energy(1)
	return true

func _start_chapter(chapter_num: int) -> void:
	if not _check_and_spend_energy():
		return
	StoryManager.current_chapter = clampi(chapter_num, 1, 6)
	GameManager.current_chapter = StoryManager.current_chapter
	GameManager.set_mode("chapter")
	_menu.visible = false
	_arena.build(StoryManager.current_chapter)
	_round_over = false
	_clear_fighters()

	var chapter_data: Dictionary = StoryManager.get_chapter_data(StoryManager.current_chapter)
	_story_box.show_lines(chapter_data["title"], chapter_data["intro_lines"], func() -> void:
		_spawn_match(chapter_data["boss_id"], chapter_data["enemy_type"], true)
	)

func _start_boss_fight(boss_id: String) -> void:
	if not _check_and_spend_energy():
		return
	GameManager.set_mode("boss_rush")
	GameManager.selected_boss_id = boss_id
	_menu.visible = false
	_round_over = false
	_arena.build(2)
	_clear_fighters()
	_spawn_match(boss_id, "", true)

func _start_training() -> void:
	# Training is free (no energy cost) and spawns 1v1 so the screen stays clean
	GameManager.set_mode("training")
	_menu.visible = false
	_round_over = false
	_arena.build(1)
	_clear_fighters()
	_spawn_match("", "striker", false)

func _spawn_match(boss_id: String, enemy_type: String, spawn_veyr: bool) -> void:
	_player = AarenController.new()
	_player.name = "Aaren"
	_player.position = Vector2(400, ArenaBuilder.ARENA_FLOOR_Y - 60)
	_player.facing = 1
	_arena.add_child(_player)

	if spawn_veyr:
		_veyr = VeyrAI.new()
		_veyr.name = "Veyr"
		_veyr.position = Vector2(145, ArenaBuilder.ARENA_FLOOR_Y - 60)
		_veyr.facing = 1
		_veyr.ally = _player
		_arena.add_child(_veyr)

	if boss_id != "":
		var boss := BossFactory.create_boss(boss_id)
		boss.name = "Opponent"
		boss.position = Vector2(960, ArenaBuilder.ARENA_FLOOR_Y - 70)
		boss.facing = -1
		boss.target = _player
		_arena.add_child(boss)
		_opponent = boss
	else:
		var enemy := EnemyBase.new()
		enemy.name = "Opponent"
		enemy.enemy_type = enemy_type if enemy_type != "" else "striker"
		enemy.position = Vector2(940, ArenaBuilder.ARENA_FLOOR_Y - 60)
		enemy.facing = -1
		enemy.target = _player
		_arena.add_child(enemy)
		_opponent = enemy

	_player.opponent = _opponent
	if _veyr != null:
		_veyr.enemy = _opponent

	_hud.visible = true
	_hud.bind_match(_player, _veyr, _opponent)
	_hud.hide_banner()

	if not _player.health.died.is_connected(_on_player_ko):
		_player.health.died.connect(_on_player_ko)
	var opp_health: HealthSystem = _opponent.get("health")
	if opp_health != null and not opp_health.died.is_connected(_on_opponent_ko):
		opp_health.died.connect(_on_opponent_ko)

	GameManager.set_state(GameManager.GameState.PLAYING)

func _on_player_ko() -> void:
	if _round_over:
		return
	_round_over = true
	GameManager.set_state(GameManager.GameState.ROUND_OVER)
	_hud.show_banner("DEFEATED — Press [R] to Retry")
	MonetizationManager.show_interstitial("player_ko")

func _on_opponent_ko() -> void:
	if _round_over:
		return
	_round_over = true
	ProgressionManager.add_xp(120)
	ProgressionManager.add_coins(75)
	SaveManager.save_all()
	GameManager.set_state(GameManager.GameState.VICTORY)
	if GameManager.current_mode == "chapter" and StoryManager.current_chapter < 6:
		StoryManager.advance_chapter()
		_hud.show_banner("VICTORY! +120 XP, +75 Coins — Press [R] for Next Chapter")
	elif GameManager.current_mode == "chapter" and StoryManager.current_chapter == 6:
		var ending: String = StoryManager.resolve_ending()
		_hud.show_banner("STORY COMPLETE: %s ENDING" % ending.to_upper())
	else:
		_hud.show_banner("VICTORY! +120 XP, +75 Coins — Press [R] to Rematch")
