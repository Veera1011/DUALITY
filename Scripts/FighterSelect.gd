extends Control

const WEAPON_ORDER := ["Kinetic Katana", "Twin Ember Blades", "Void Edge", "Astral Twin-Fang"]
const ARMOR_ORDER := ["Initiate Mantle", "Kinetic Brigandine", "Duality Crest"]

@onready var bg_rect: TextureRect = $Backdrop
@onready var points_label: Label = $Panel/VBox/HeaderRow/PointsLabel
@onready var fighter_preview: Node2D = $Panel/VBox/ContentHBox/PreviewBox/PreviewAnchor/FighterPreview
@onready var stats_summary: Label = $Panel/VBox/ContentHBox/PreviewBox/StatsSummary

@onready var tab_fighters: Button = $Panel/VBox/TabRow/TabFighters
@onready var tab_weapons: Button = $Panel/VBox/TabRow/TabWeapons
@onready var tab_armor: Button = $Panel/VBox/TabRow/TabArmor

@onready var fighters_grid: GridContainer = $Panel/VBox/ContentHBox/TabPages/FightersGrid
@onready var weapons_grid: GridContainer = $Panel/VBox/ContentHBox/TabPages/WeaponsGrid
@onready var armor_perk_vbox: VBoxContainer = $Panel/VBox/ContentHBox/TabPages/ArmorPerkVBox

@onready var aaren_btn: Button = $Panel/VBox/ContentHBox/TabPages/FightersGrid/AarenBtn
@onready var veyr_btn: Button = $Panel/VBox/ContentHBox/TabPages/FightersGrid/VeyrBtn
@onready var kaelith_btn: Button = $Panel/VBox/ContentHBox/TabPages/FightersGrid/KaelithBtn
@onready var ignar_btn: Button = $Panel/VBox/ContentHBox/TabPages/FightersGrid/IgnarBtn
@onready var kaelen_btn: Button = $Panel/VBox/ContentHBox/TabPages/FightersGrid/KaelenBtn
@onready var rhian_btn: Button = $Panel/VBox/ContentHBox/TabPages/FightersGrid/RhianBtn

@onready var weapon_btns: Array[Button] = [
	$Panel/VBox/ContentHBox/TabPages/WeaponsGrid/W1Btn,
	$Panel/VBox/ContentHBox/TabPages/WeaponsGrid/W2Btn,
	$Panel/VBox/ContentHBox/TabPages/WeaponsGrid/W3Btn,
	$Panel/VBox/ContentHBox/TabPages/WeaponsGrid/W4Btn,
]

@onready var armor_btns: Array[Button] = [
	$Panel/VBox/ContentHBox/TabPages/ArmorPerkVBox/ArmorGrid/A1Btn,
	$Panel/VBox/ContentHBox/TabPages/ArmorPerkVBox/ArmorGrid/A2Btn,
	$Panel/VBox/ContentHBox/TabPages/ArmorPerkVBox/ArmorGrid/A3Btn,
]

@onready var swift_btn: Button = $Panel/VBox/ContentHBox/TabPages/ArmorPerkVBox/PerkRow/SwiftBtn
@onready var gravity_btn: Button = $Panel/VBox/ContentHBox/TabPages/ArmorPerkVBox/PerkRow/GravityBtn
@onready var summary_label: Label = $Panel/VBox/SummaryLabel
@onready var enter_btn: Button = $Panel/VBox/NavRow/EnterArenaBtn
@onready var back_btn: Button = $Panel/VBox/NavRow/BackHomeBtn

var _active_tab: int = 0
var _feedback: String = ""
var _tick_timer: float = 0.0

func _ready() -> void:
	tab_fighters.pressed.connect(func(): _set_tab(0))
	tab_weapons.pressed.connect(func(): _set_tab(1))
	tab_armor.pressed.connect(func(): _set_tab(2))

	aaren_btn.pressed.connect(func(): _select_fighter("Aaren"))
	veyr_btn.pressed.connect(func(): _select_fighter("Veyr"))
	kaelith_btn.pressed.connect(func(): _select_fighter("Kaelith"))
	ignar_btn.pressed.connect(func(): _select_fighter("Ignar"))
	kaelen_btn.pressed.connect(func(): _select_fighter("Kaelen"))
	rhian_btn.pressed.connect(func(): _select_fighter("Rhian"))

	for i in range(WEAPON_ORDER.size()):
		var w_name: String = WEAPON_ORDER[i]
		var icon_p: String = "res://Assets/Icons/weapon_%d.png" % i
		if ResourceLoader.exists(icon_p):
			weapon_btns[i].icon = load(icon_p)
			weapon_btns[i].expand_icon = true
		weapon_btns[i].pressed.connect(func():
			_feedback = SaveManager.unlock_or_equip_weapon(w_name)
			_sync_ui()
		)

	for i in range(ARMOR_ORDER.size()):
		var a_name: String = ARMOR_ORDER[i]
		var icon_p: String = "res://Assets/Icons/armor_%d.png" % i
		if ResourceLoader.exists(icon_p):
			armor_btns[i].icon = load(icon_p)
			armor_btns[i].expand_icon = true
		armor_btns[i].pressed.connect(func():
			_feedback = SaveManager.unlock_or_equip_armor(a_name)
			_sync_ui()
		)

	swift_btn.pressed.connect(func(): _select_perk("Light Swiftness"))
	gravity_btn.pressed.connect(func(): _select_perk("Gravity Force"))
	enter_btn.pressed.connect(_on_enter_arena)
	back_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://Scenes/Home.tscn"))

	SaveManager.stats_updated.connect(_on_stats_updated)
	SaveManager.refresh_energy()
	_set_tab(0)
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

func _set_tab(idx: int) -> void:
	_active_tab = idx
	fighters_grid.visible = (idx == 0)
	weapons_grid.visible = (idx == 1)
	armor_perk_vbox.visible = (idx == 2)
	tab_fighters.button_pressed = (idx == 0)
	tab_weapons.button_pressed = (idx == 1)
	tab_armor.button_pressed = (idx == 2)

func _select_fighter(fighter: String) -> void:
	_feedback = "Selected " + fighter
	SaveManager.set_loadout(fighter, SaveManager.selected_perk)
	_sync_ui()

func _select_perk(perk: String) -> void:
	_feedback = "Perk: " + perk
	SaveManager.set_loadout(SaveManager.selected_fighter, perk)
	_sync_ui()

func _sync_ui() -> void:
	var s_data: Dictionary = SaveManager.STAGES.get(SaveManager.selected_stage, SaveManager.STAGES[1])
	if ResourceLoader.exists(str(s_data["bg"])):
		bg_rect.texture = load(str(s_data["bg"]))

	points_label.text = "PTS: %d" % SaveManager.points

	var f: String = SaveManager.selected_fighter
	var p: String = SaveManager.selected_perk
	var f_data: Dictionary = SaveManager.FIGHTERS[f]
	var w_data: Dictionary = SaveManager.WEAPONS[SaveManager.selected_weapon]
	var a_data: Dictionary = SaveManager.ARMORS[SaveManager.selected_armor]

	fighter_preview.fighter_name = f
	fighter_preview.weapon_name = SaveManager.selected_weapon
	fighter_preview.armor_name = SaveManager.selected_armor
	fighter_preview.is_cyan = (int(f_data["polarity"]) == 0)
	fighter_preview.facing = 1.0

	var total_hp: int = int(float(f_data["hp"]) + float(a_data["hp_bonus"]))
	var total_dmg: int = int(round(float(f_data["dmg_mult"]) * float(w_data["dmg_mult"]) * 100.0))
	stats_summary.text = "%s\nHP: %d  |  DMG: %d%%  |  SPD: %d" % [
		str(f_data["title"]), total_hp, total_dmg, int(f_data["speed"])
	]

	var fighter_btns: Dictionary = {"Aaren": aaren_btn, "Veyr": veyr_btn, "Kaelith": kaelith_btn, "Ignar": ignar_btn, "Kaelen": kaelen_btn, "Rhian": rhian_btn}
	for fname in fighter_btns.keys():
		var btn: Button = fighter_btns[fname]
		var fd: Dictionary = SaveManager.FIGHTERS[fname]
		var is_selected: bool = (f == fname)
		btn.button_pressed = is_selected
		btn.text = "%s%s\n%s\nHP %d | SPD %d" % [
			"[ACTIVE] " if is_selected else "",
			str(fname).to_upper(),
			str(fd["title"]),
			int(fd["hp"]),
			int(fd["speed"]),
		]
		btn.modulate = Color(0.55, 0.96, 1.0, 1.0) if is_selected else Color(0.85, 0.88, 0.94, 0.92)

	for i in range(WEAPON_ORDER.size()):
		var w_name: String = WEAPON_ORDER[i]
		var w: Dictionary = SaveManager.WEAPONS[w_name]
		var owned: bool = (w_name in SaveManager.unlocked_weapons)
		var equipped: bool = (SaveManager.selected_weapon == w_name)
		if equipped:
			weapon_btns[i].text = "[EQUIPPED] %s\n(%s)" % [w_name, w["desc"]]
			weapon_btns[i].modulate = Color(0.45, 0.95, 1.0, 1.0)
		elif owned:
			weapon_btns[i].text = "%s\nEQUIP (%s)" % [w_name, w["desc"]]
			weapon_btns[i].modulate = Color.WHITE
		else:
			weapon_btns[i].text = "LOCKED: %s\n%d PTS (%s)" % [w_name, w["cost"], w["desc"]]
			weapon_btns[i].modulate = Color(1.0, 0.82, 0.45, 0.95)

	for i in range(ARMOR_ORDER.size()):
		var a_name: String = ARMOR_ORDER[i]
		var a: Dictionary = SaveManager.ARMORS[a_name]
		var owned: bool = (a_name in SaveManager.unlocked_armors)
		var equipped: bool = (SaveManager.selected_armor == a_name)
		if equipped:
			armor_btns[i].text = "[EQUIPPED] %s\n(%s)" % [a_name, a["desc"]]
			armor_btns[i].modulate = Color(0.45, 0.95, 1.0, 1.0)
		elif owned:
			armor_btns[i].text = "%s\n(%s)" % [a_name, a["desc"]]
			armor_btns[i].modulate = Color.WHITE
		else:
			armor_btns[i].text = "LOCKED: %s\n%d PTS (%s)" % [a_name, a["cost"], a["desc"]]
			armor_btns[i].modulate = Color(1.0, 0.82, 0.45, 0.95)

	swift_btn.button_pressed = (p == "Light Swiftness")
	gravity_btn.button_pressed = (p == "Gravity Force")
	swift_btn.modulate = Color(0.55, 0.96, 1.0, 1.0) if p == "Light Swiftness" else Color.WHITE
	gravity_btn.modulate = Color(1.0, 0.72, 0.45, 1.0) if p == "Gravity Force" else Color.WHITE

	var status: String = _feedback if _feedback != "" else SaveManager.get_energy_status_text()
	summary_label.text = "%s • %s • %s • %s" % [f, SaveManager.selected_weapon, SaveManager.selected_armor, status]
	enter_btn.disabled = SaveManager.energy <= 0

func _on_enter_arena() -> void:
	if SaveManager.energy <= 0:
		_sync_ui()
		return
	get_tree().change_scene_to_file("res://Scenes/main.tscn")
