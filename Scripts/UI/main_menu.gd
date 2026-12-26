extends CanvasLayer
class_name MainMenu
signal start_chapter_requested(chapter: int)
signal boss_rush_requested(boss_id: String)
signal training_requested
var _energy_lbl: Label
func _ready() -> void:
	var bg := ColorRect.new(); bg.color = Color(0.05, 0.06, 0.10, 0.92); bg.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(bg)
	var vbox := VBoxContainer.new(); vbox.set_anchors_preset(Control.PRESET_CENTER); vbox.position = Vector2(-150, -180); vbox.custom_minimum_size = Vector2(300, 360); vbox.add_theme_constant_override("separation", 10); add_child(vbox)
	var title := Label.new(); title.text = "DUALITY"; title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; vbox.add_child(title)
	_energy_lbl = Label.new(); _energy_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; vbox.add_child(_energy_lbl)
	var btn_story := Button.new(); btn_story.text = "Play Story (Chapter %d)" % StoryManager.current_chapter
	btn_story.pressed.connect(func() -> void: start_chapter_requested.emit(StoryManager.current_chapter)); vbox.add_child(btn_story)
	for boss_id in ["ignar", "seren", "drakon", "architect"]:
		var b := Button.new(); b.text = "Boss: %s (1 Energy)" % boss_id.to_upper()
		b.pressed.connect(func() -> void: boss_rush_requested.emit(boss_id)); vbox.add_child(b)
	var btn_train := Button.new(); btn_train.text = "Training Arena (Free / 1v1)"
	btn_train.pressed.connect(func() -> void: training_requested.emit()); vbox.add_child(btn_train)
	var btn_refill := Button.new(); btn_refill.text = "Refill Energy (Ad)"
	btn_refill.pressed.connect(func() -> void:
		var e := get_node_or_null("/root/EnergyManager")
		if e != null: e.refill_energy(1)
	); vbox.add_child(btn_refill)
func _process(_delta: float) -> void:
	if _energy_lbl == null: return
	var e := get_node_or_null("/root/EnergyManager")
	if e != null:
		_energy_lbl.text = "ENERGY: %d/%d  (%s)" % [e.current_energy, e.MAX_ENERGY, e.format_refill_time()]
