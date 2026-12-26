extends Control

@onready var bg_rect: TextureRect = $Backdrop
@onready var rank_label: Label = $TopBar/RankPill/RankLabel
@onready var points_icon: TextureRect = $TopBar/PointsPill/Row/Icon
@onready var points_label: Label = $TopBar/PointsPill/Row/PointsLabel
@onready var energy_icon: TextureRect = $TopBar/EnergyPill/Row/Icon
@onready var energy_label: Label = $TopBar/EnergyPill/Row/EnergyLabel
@onready var fighter_preview: Node2D = $HeroStage/PreviewAnchor/FighterPreview
@onready var loadout_label: Label = $HeroStage/FighterBadge/LoadoutLabel
@onready var record_label: Label = $HeroStage/StatsGrid/RecordTile/RecordLabel
@onready var streak_label: Label = $HeroStage/StatsGrid/StreakTile/StreakLabel
@onready var combo_label: Label = $HeroStage/StatsGrid/ComboTile/ComboLabel
@onready var stage_label: Label = $HeroStage/StatsGrid/StageTile/StageLabel
@onready var fight_button: Button = $BottomDock/Actions/FightButton
@onready var select_button: Button = $BottomDock/Actions/FighterSelectButton
@onready var chapters_button: Button = $BottomDock/Actions/ChaptersButton
@onready var online_pvp_button: Button = $BottomDock/Actions/OnlinePvpButton
@onready var howto_button: Button = $TopBar/HowToPlayButton
@onready var settings_button: Button = $TopBar/SettingsButton
@onready var howto_modal: PanelContainer = $HowToModal
@onready var close_howto_btn: Button = $HowToModal/ModalVBox/CloseModalBtn

@onready var settings_modal: PanelContainer = $SettingsModal
@onready var name_edit: LineEdit = $SettingsModal/VBox/NameRow/NameEdit
@onready var music_toggle: CheckButton = $SettingsModal/VBox/AudioRow/MusicToggle
@onready var sfx_toggle: CheckButton = $SettingsModal/VBox/AudioRow/SfxToggle
@onready var cloud_toggle: CheckButton = $SettingsModal/VBox/AudioRow/CloudToggle
@onready var sync_status_label: Label = $SettingsModal/VBox/SyncStatusLabel
@onready var save_settings_btn: Button = $SettingsModal/VBox/BottomRow/SaveSettingsBtn
@onready var close_settings_btn: Button = $SettingsModal/VBox/BottomRow/CloseSettingsBtn

@onready var status_label: Label = $BottomDock/StatusLabel
@onready var menu_theme: AudioStreamPlayer = $Audio/MenuTheme

var _tick_timer: float = 0.0

func _ready() -> void:
	var music_path: String = "res://Assets/Audio/arena_theme.mp3"
	if ResourceLoader.exists(music_path):
		var stream = load(music_path)
		if stream is AudioStreamMP3:
			(stream as AudioStreamMP3).loop = true
		menu_theme.stream = stream
		if SaveManager.music_enabled:
			menu_theme.play()

	var bag_path: String = "res://Assets/Icons/bag_icon.png"
	if ResourceLoader.exists(bag_path):
		select_button.icon = load(bag_path)
		select_button.expand_icon = true

	var pvp_icon: String = "res://Assets/Icons/ui_pvp.png"
	if ResourceLoader.exists(pvp_icon):
		online_pvp_button.icon = load(pvp_icon)
		online_pvp_button.expand_icon = true

	var set_icon: String = "res://Assets/Icons/ui_settings.png"
	if ResourceLoader.exists(set_icon):
		settings_button.icon = load(set_icon)
		settings_button.expand_icon = true

	if ResourceLoader.exists("res://Assets/Icons/ui_star.png"):
		points_icon.texture = load("res://Assets/Icons/ui_star.png")
	if ResourceLoader.exists("res://Assets/Icons/ui_energy.png"):
		energy_icon.texture = load("res://Assets/Icons/ui_energy.png")

	fight_button.pressed.connect(_on_fight_pressed)
	select_button.pressed.connect(_on_fighter_select_pressed)
	chapters_button.pressed.connect(func(): get_tree().change_scene_to_file("res://Scenes/ChapterSelect.tscn"))
	online_pvp_button.pressed.connect(func(): get_tree().change_scene_to_file("res://Scenes/OnlineLobby.tscn"))
	howto_button.pressed.connect(func(): howto_modal.visible = true)
	close_howto_btn.pressed.connect(func(): howto_modal.visible = false)

	settings_button.pressed.connect(_open_settings)
	close_settings_btn.pressed.connect(func(): settings_modal.visible = false)
	save_settings_btn.pressed.connect(_save_settings)

	SaveManager.stats_updated.connect(_on_stats_updated)
	SaveManager.cloud_sync_finished.connect(_on_cloud_sync_finished)
	SaveManager.refresh_energy()
	_refresh_ui()

func _exit_tree() -> void:
	if SaveManager.stats_updated.is_connected(_on_stats_updated):
		SaveManager.stats_updated.disconnect(_on_stats_updated)
	if SaveManager.cloud_sync_finished.is_connected(_on_cloud_sync_finished):
		SaveManager.cloud_sync_finished.disconnect(_on_cloud_sync_finished)

func _on_stats_updated(_data: Dictionary) -> void:
	_refresh_ui()

func _on_cloud_sync_finished(_ok: bool, message: String) -> void:
	sync_status_label.text = message

func _open_settings() -> void:
	name_edit.text = SaveManager.player_name
	music_toggle.button_pressed = SaveManager.music_enabled
	sfx_toggle.button_pressed = SaveManager.sfx_enabled
	cloud_toggle.button_pressed = SaveManager.cloud_sync_enabled
	sync_status_label.text = SaveManager.cloud_status_text
	settings_modal.visible = true

func _save_settings() -> void:
	var n: String = name_edit.text.strip_edges()
	if n != "":
		SaveManager.player_name = n
	SaveManager.music_enabled = music_toggle.button_pressed
	SaveManager.sfx_enabled = sfx_toggle.button_pressed
	SaveManager.cloud_sync_enabled = cloud_toggle.button_pressed
	SaveManager.sync_now()
	if SaveManager.music_enabled and not menu_theme.playing:
		menu_theme.play()
	elif not SaveManager.music_enabled and menu_theme.playing:
		menu_theme.stop()
	_refresh_ui()

func _process(delta: float) -> void:
	_tick_timer += delta
	if _tick_timer >= 0.25:
		_tick_timer = 0.0
		SaveManager.refresh_energy()
		_refresh_ui()

func _refresh_ui() -> void:
	var s_id: int = clampi(SaveManager.selected_stage, 1, 4)
	var s_data: Dictionary = SaveManager.STAGES.get(s_id, SaveManager.STAGES[1])
	var stage_name: String = str(s_data["name"])
	if ResourceLoader.exists(str(s_data["bg"])):
		bg_rect.texture = load(str(s_data["bg"]))
	bg_rect.modulate = Color.WHITE

	rank_label.text = "%s - %s" % [SaveManager.player_name.to_upper(), SaveManager.get_rank_title()]
	points_label.text = "PTS: %d" % SaveManager.points
	energy_label.text = SaveManager.get_energy_status_text()

	var f_data: Dictionary = SaveManager.FIGHTERS.get(SaveManager.selected_fighter, SaveManager.FIGHTERS["Aaren"])
	fighter_preview.fighter_name = SaveManager.selected_fighter
	fighter_preview.weapon_name = SaveManager.selected_weapon
	fighter_preview.armor_name = SaveManager.selected_armor
	fighter_preview.is_cyan = (int(f_data["polarity"]) == 0)
	fighter_preview.facing = 1.0

	loadout_label.text = "%s  |  %s  |  %s" % [SaveManager.selected_fighter.to_upper(), SaveManager.selected_weapon, SaveManager.selected_armor]
	record_label.text = "RECORD\n%d W  /  %d L  (%d Matches)" % [SaveManager.wins, SaveManager.defeats, SaveManager.total_matches]
	streak_label.text = "WIN STREAK\n%d  (BEST %d)" % [SaveManager.current_streak, SaveManager.highest_streak]
	combo_label.text = "BEST COMBO\n%d HITS" % SaveManager.best_combo
	stage_label.text = "%s\n%s" % [str(s_data["chapter"]), stage_name]

	var no_energy: bool = (SaveManager.energy <= 0)
	fight_button.disabled = no_energy
	if no_energy:
		status_label.text = "Out of energy! Wait for +1 refill to fight."
	elif status_label.text == "Out of energy! Wait for +1 refill to fight.":
		status_label.text = ""

func _on_fight_pressed() -> void:
	if SaveManager.energy <= 0:
		status_label.text = "Out of energy! Wait for +1 refill to fight."
		_refresh_ui()
		return
	var err: Error = get_tree().change_scene_to_file("res://Scenes/main.tscn")
	if err != OK:
		status_label.text = "Could not open arena (err %d)" % err

func _on_fighter_select_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/FighterSelect.tscn")
