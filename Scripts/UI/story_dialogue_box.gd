extends CanvasLayer
class_name StoryDialogueBox
var _panel: Panel; var _title_lbl: Label; var _body_lbl: Label; var _lines: Array = []; var _idx: int = 0; var _on_done: Callable
func _ready() -> void:
	visible = false
	_panel = Panel.new(); _panel.position = Vector2(180, 460); _panel.size = Vector2(920, 190); add_child(_panel)
	_title_lbl = Label.new(); _title_lbl.position = Vector2(24, 18); _panel.add_child(_title_lbl)
	_body_lbl = Label.new(); _body_lbl.position = Vector2(24, 56); _body_lbl.size = Vector2(720, 110); _body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _panel.add_child(_body_lbl)
	var btn := Button.new(); btn.text = "Next"; btn.position = Vector2(770, 120); btn.size = Vector2(120, 44); btn.pressed.connect(_advance); _panel.add_child(btn)
func show_lines(t: String, lines: Array, on_done: Callable) -> void:
	_title_lbl.text = t; _lines = lines; _idx = 0; _on_done = on_done; visible = true; _show_current()
func _show_current() -> void:
	if _idx < _lines.size(): _body_lbl.text = str(_lines[_idx])
	else: visible = false; if _on_done.is_valid(): _on_done.call()
func _advance() -> void: _idx += 1; _show_current()
