extends Control

@onready var bg_rect: TextureRect = $Backdrop
@onready var energy_label: Label = $Panel/VBox/HeaderRow/EnergyLabel
@onready var info_label: Label = $Panel/VBox/InfoLabel
@onready var back_btn: Button = $Panel/VBox/NavRow/BackHomeBtn
@onready var armory_btn: Button = $Panel/VBox/NavRow/ArmoryBtn
@onready var play_btn: Button = $Panel/VBox/NavRow/PlayChapterBtn

@onready var chapter_nodes: Array[PanelContainer] = [
	$Panel/VBox/PathRow/Node1,
	$Panel/VBox/PathRow/Node2,
	$Panel/VBox/PathRow/Node3,
	$Panel/VBox/PathRow/Node4,
]

@onready var chapter_thumbs: Array[TextureRect] = [
	$Panel/VBox/PathRow/Node1/VBox/Thumb,
	$Panel/VBox/PathRow/Node2/VBox/Thumb,
	$Panel/VBox/PathRow/Node3/VBox/Thumb,
	$Panel/VBox/PathRow/Node4/VBox/Thumb,
]

@onready var chapter_btns: Array[Button] = [
	$Panel/VBox/PathRow/Node1/VBox/Btn,
	$Panel/VBox/PathRow/Node2/VBox/Btn,
	$Panel/VBox/PathRow/Node3/VBox/Btn,
	$Panel/VBox/PathRow/Node4/VBox/Btn,
]

var _feedback: String = ""
var _tick_timer: float = 0.0

func _ready() -> void:
	for i in range(4):
		var s_id: int = i + 1
		chapter_btns[i].pressed.connect(func(): _on_select_chapter(s_id))

	back_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://Scenes/Home.tscn"))
	armory_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://Scenes/FighterSelect.tscn"))
	play_btn.pressed.connect(_on_play_chapter)

	var bag_path: String = "res://Assets/Icons/bag_icon.png"
	if ResourceLoader.exists(bag_path):
		armory_btn.icon = load(bag_path)
		armory_btn.expand_icon = true

	SaveManager.stats_updated.connect(_on_stats_updated)
	SaveManager.refresh_energy()
	_sync_ui()

func _exit_tree() -> void:
	if SaveManager.stats_updated.is_connected(_on_stats_updated):
		SaveManager.stats_updated.disconnect(_on_stats_updated)

func _on_stats_updated(_data: Dictionary) -> void:
	_sync_ui()

func _process(delta: float) -> void:
	_tick_timer += delta
	if _tick_timer >= 0.5:
		_tick_timer = 0.0
		SaveManager.refresh_energy()
		_sync_ui()

func _on_select_chapter(s_id: int) -> void:
	if SaveManager.set_stage(s_id):
		_feedback = ""
	else:
		_feedback = "Locked! Defeat Chapter %d Boss to unlock." % (s_id - 1)
	_sync_ui()

func _sync_ui() -> void:
	energy_label.text = SaveManager.get_energy_status_text()

	var cur_id: int = clampi(SaveManager.selected_stage, 1, 4)
	var cur_data: Dictionary = SaveManager.STAGES[cur_id]
	if ResourceLoader.exists(str(cur_data["bg"])):
		bg_rect.texture = load(str(cur_data["bg"]))

	for i in range(4):
		var s_id: int = i + 1
		var st: Dictionary = SaveManager.STAGES[s_id]
		var unlocked: bool = (s_id <= SaveManager.unlocked_stage)
		var selected: bool = (cur_id == s_id)
		var bg_p: String = str(st["bg"])
		if ResourceLoader.exists(bg_p):
			chapter_thumbs[i].texture = load(bg_p)
		chapter_thumbs[i].modulate = Color.WHITE if unlocked else Color(0.35, 0.35, 0.4, 0.75)

		chapter_btns[i].button_pressed = selected
		if unlocked:
			var status_tag: String = "[CLEARED]" if s_id < SaveManager.unlocked_stage else "[CURRENT]"
			chapter_btns[i].text = "%s\n%s\nBoss: %s (%.1fx)\n%s" % [
				st["chapter"], st["name"], st["boss"], float(st["ai_mult"]), status_tag
			]
			chapter_nodes[i].modulate = Color(0.65, 0.98, 1.0, 1.0) if selected else Color.WHITE
		else:
			chapter_btns[i].text = "LOCKED: %s\n%s\nDefeat Ch.%d Boss" % [st["chapter"], st["name"], s_id - 1]
			chapter_nodes[i].modulate = Color(0.62, 0.64, 0.7, 0.78)

	if _feedback != "":
		info_label.text = _feedback
	else:
		info_label.text = "Selected: %s — %s  |  Fighter: %s (%s)" % [
			cur_data["chapter"], cur_data["name"], SaveManager.selected_fighter, SaveManager.selected_weapon
		]

	play_btn.disabled = SaveManager.energy <= 0

func _on_play_chapter() -> void:
	if SaveManager.energy <= 0:
		_feedback = "Out of energy! Wait for +1 refill."
		_sync_ui()
		return
	var err: Error = get_tree().change_scene_to_file("res://Scenes/main.tscn")
	if err != OK:
		_feedback = "Could not open arena (err %d)" % err
		_sync_ui()
