extends Control

@onready var bg_rect: TextureRect = $Backdrop
@onready var loadout_info: Label = $Panel/MainHBox/LeftVBox/LoadoutInfo
@onready var tier_info: Label = $Panel/MainHBox/LeftVBox/TierInfo
@onready var quick_btn: Button = $Panel/MainHBox/LeftVBox/ActionRow/QuickMatchBtn
@onready var create_btn: Button = $Panel/MainHBox/LeftVBox/ActionRow/CreateRoomBtn
@onready var code_edit: LineEdit = $Panel/MainHBox/LeftVBox/JoinRow/CodeEdit
@onready var join_btn: Button = $Panel/MainHBox/LeftVBox/JoinRow/JoinBtn
@onready var status_label: Label = $Panel/MainHBox/LeftVBox/StatusLabel
@onready var back_btn: Button = $Panel/MainHBox/LeftVBox/BackBtn
@onready var rank_list: VBoxContainer = $Panel/MainHBox/BoardPanel/BoardVBox/RankList

func _ready() -> void:
	var bg_path: String = "res://Assets/Backgrounds/twilight_sanctum.jpg"
	if ResourceLoader.exists(bg_path):
		bg_rect.texture = load(bg_path)

	loadout_info.text = "Fighter: %s (%s)  |  Account: %s" % [
		SaveManager.selected_fighter, SaveManager.selected_weapon, SaveManager.player_name
	]
	tier_info.text = "TIER: %s  |  PTS: %d  |  PVP WIN: +120 PTS" % [
		SaveManager.get_competitive_tier(), SaveManager.points
	]

	_populate_rankings()

	quick_btn.pressed.connect(func(): NetworkManager.quick_match())
	create_btn.pressed.connect(func(): NetworkManager.host_room())
	join_btn.pressed.connect(func(): NetworkManager.join_by_code(code_edit.text))
	back_btn.pressed.connect(_on_back_pressed)

	NetworkManager.lobby_status.connect(_on_lobby_status)
	NetworkManager.match_ready.connect(_on_match_ready)

func _populate_rankings() -> void:
	for child in rank_list.get_children():
		child.queue_free()
	var board: Array[Dictionary] = SaveManager.get_leaderboard()
	for i in range(board.size()):
		var row_data: Dictionary = board[i]
		var lbl := Label.new()
		lbl.text = "#%d  %-16s  %4d PTS  (%d W)" % [
			i + 1, str(row_data["name"]), int(row_data["pts"]), int(row_data["wins"])
		]
		lbl.add_theme_font_size_override("font_size", 17)
		if bool(row_data["is_you"]):
			lbl.add_theme_color_override("font_color", Color(0.35, 0.95, 1.0, 1.0))
		elif i == 0:
			lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.35, 1.0))
		else:
			lbl.add_theme_color_override("font_color", Color(0.86, 0.9, 0.96, 0.92))
		rank_list.add_child(lbl)

func _exit_tree() -> void:
	if NetworkManager.lobby_status.is_connected(_on_lobby_status):
		NetworkManager.lobby_status.disconnect(_on_lobby_status)
	if NetworkManager.match_ready.is_connected(_on_match_ready):
		NetworkManager.match_ready.disconnect(_on_match_ready)

func _on_lobby_status(msg: String) -> void:
	status_label.text = msg

func _on_match_ready() -> void:
	get_tree().change_scene_to_file("res://Scenes/main.tscn")

func _on_back_pressed() -> void:
	NetworkManager.close_connection()
	get_tree().change_scene_to_file("res://Scenes/Home.tscn")
