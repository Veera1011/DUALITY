extends Node

enum GameState { BOOT, MENU, STORY_INTRO, PLAYING, PAUSED, ROUND_OVER, VICTORY }

signal state_changed(new_state: GameState)
signal match_mode_changed(mode: String)

var current_state: GameState = GameState.BOOT
var current_mode: String = "chapter"
var current_chapter: int = 1
var selected_boss_id: String = "ignar"
var touch_controls_enabled: bool = false

func _ready() -> void:
	var os_name: String = OS.get_name()
	if os_name == "Android" or os_name == "iOS":
		touch_controls_enabled = true

func set_state(new_state: GameState) -> void:
	if current_state == new_state:
		return
	current_state = new_state
	state_changed.emit(new_state)

func set_mode(mode: String) -> void:
	current_mode = mode
	match_mode_changed.emit(mode)
