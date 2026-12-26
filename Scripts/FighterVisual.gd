extends Node2D

const AAREN_SHEET := preload("res://Assets/Characters/aaren_sheet.png")
const VEYR_SHEET := preload("res://Assets/Characters/veyr_sheet.png")
const KAELEN_SHEET := preload("res://Assets/Characters/kaelen_sheet.png")
const RHIAN_SHEET := preload("res://Assets/Characters/rhian_sheet.png")

var fighter_name: String = "Aaren"
var weapon_name: String = "Kinetic Katana"
var armor_name: String = "Initiate Mantle"
var facing: float = 1.0
var is_cyan: bool = true
var anim_time: float = 0.0
var attack_flash: float = 0.0
var heavy_attack: bool = false
var parry_active: bool = false
var telegraph_active: bool = false
var hit_flash: float = 0.0
var dash_flash: float = 0.0
var move_amount: float = 0.0
var lunge_offset: float = 0.0

func _process(delta: float) -> void:
	anim_time += delta * (10.0 if absf(move_amount) > 0.1 else 4.2)
	attack_flash = maxf(0.0, attack_flash - delta * 3.1)
	hit_flash = maxf(0.0, hit_flash - delta * 5.2)
	dash_flash = maxf(0.0, dash_flash - delta * 3.6)
	lunge_offset = lerpf(lunge_offset, 0.0, minf(1.0, delta * 12.0))
	queue_redraw()

func trigger_attack(is_heavy: bool) -> void:
	attack_flash = 1.0
	heavy_attack = is_heavy
	lunge_offset = 32.0 if is_heavy else 18.0

func trigger_hit() -> void:
	hit_flash = 1.0
	lunge_offset = -16.0

func trigger_dash() -> void:
	dash_flash = 1.0

func _is_2x2_sheet() -> bool:
	return fighter_name == "Kaelen" or fighter_name == "Rhian"

func _uses_aaren_sheet() -> bool:
	return fighter_name == "Aaren" or fighter_name == "Kaelith"

func _get_weapon_accent() -> Color:
	match weapon_name:
		"Twin Ember Blades":
			return Color(1.0, 0.42, 0.12, 1.0)
		"Void Edge":
			return Color(0.68, 0.28, 1.0, 1.0)
		"Astral Twin-Fang":
			return Color(1.0, 0.84, 0.3, 1.0)
		_:
			if fighter_name == "Kaelen":
				return Color(0.2, 0.96, 0.65, 1.0)
			if fighter_name == "Rhian":
				return Color(0.75, 0.35, 1.0, 1.0)
			return Color(0.22, 0.88, 1.0, 1.0) if is_cyan else Color(1.0, 0.38, 0.12, 1.0)

func _get_fighter_tint() -> Color:
	match fighter_name:
		"Kaelith":
			return Color(0.78, 0.96, 1.15, 1.0)
		"Ignar":
			return Color(1.15, 0.72, 0.62, 1.0)
		_:
			return Color(1.0, 1.0, 1.0, 1.0)

func _get_frame_coords() -> Vector2i:
	if _is_2x2_sheet():
		if parry_active:
			return Vector2i(1, 1)
		if dash_flash > 0.1 or absf(move_amount) > 0.1:
			return Vector2i(1, 0)
		if attack_flash > 0.05:
			return Vector2i(0, 1) if (heavy_attack or attack_flash > 0.45) else Vector2i(1, 0)
		return Vector2i(0, 0)

	if _uses_aaren_sheet():
		if parry_active:
			return Vector2i(0, 3)
		if dash_flash > 0.1:
			return Vector2i(2, 1)
		if attack_flash > 0.05:
			if heavy_attack:
				if attack_flash > 0.68:
					return Vector2i(2, 2)
				elif attack_flash > 0.34:
					return Vector2i(3, 2)
				else:
					return Vector2i(1, 3)
			else:
				return Vector2i(0, 2) if attack_flash > 0.55 else Vector2i(1, 2)
		if absf(move_amount) > 0.1:
			return Vector2i(int(floor(anim_time)) % 3, 1)
		return Vector2i(int(floor(anim_time * 0.6)) % 3, 0)
	else:
		if parry_active:
			return Vector2i(0, 2)
		if dash_flash > 0.1:
			return Vector2i(1, 0)
		if attack_flash > 0.05:
			if heavy_attack:
				if attack_flash > 0.68:
					return Vector2i(1, 1)
				elif attack_flash > 0.34:
					return Vector2i(0, 3)
				else:
					return Vector2i(2, 3)
			else:
				return Vector2i(0, 1) if attack_flash > 0.55 else Vector2i(2, 1)
		if absf(move_amount) > 0.1:
			return Vector2i(1, 0) if int(floor(anim_time)) % 2 == 0 else Vector2i(2, 2)
		return Vector2i(0, 0) if int(floor(anim_time * 0.6)) % 2 == 0 else Vector2i(1, 3)

func _draw() -> void:
	var accent: Color = _get_weapon_accent()
	var sheet: Texture2D = AAREN_SHEET
	if fighter_name == "Kaelen":
		sheet = KAELEN_SHEET
	elif fighter_name == "Rhian":
		sheet = RHIAN_SHEET
	elif not _uses_aaren_sheet():
		sheet = VEYR_SHEET

	var bob: float = sin(anim_time * 1.15) * (3.5 if absf(move_amount) < 0.1 else 5.5)
	var lean: float = (0.065 * signf(move_amount) * facing if absf(move_amount) > 0.1 else 0.0) + (0.10 * attack_flash) - (0.08 * hit_flash)
	var size_mult: float = 1.08 if fighter_name == "Ignar" else (0.96 if fighter_name == "Kaelith" else 1.0)
	var scale_y: float = size_mult * (1.0 + sin(anim_time * 1.15) * 0.02)

	# Ground shadow
	draw_set_transform(Vector2(lunge_offset * facing, 0.0), 0.0, Vector2(facing * size_mult, 0.25))
	draw_circle(Vector2(0, 20), 56.0, Color(0.0, 0.0, 0.0, 0.52))
	draw_set_transform(Vector2(lunge_offset * facing, bob), lean * facing, Vector2(facing * size_mult, scale_y))

	# Armor Visual Reflection (visible right on the character!)
	if armor_name == "Duality Crest":
		var rot: float = anim_time * 0.45
		draw_arc(Vector2(0, -112), 92.0, rot, rot + PI * 0.9, 28, Color(0.22, 0.88, 1.0, 0.52), 4.0, true)
		draw_arc(Vector2(0, -112), 92.0, rot + PI, rot + PI * 1.9, 28, Color(1.0, 0.42, 0.12, 0.52), 4.0, true)
	elif armor_name == "Kinetic Brigandine":
		draw_arc(Vector2(0, -108), 84.0, -0.8, 2.4, 24, Color(0.32, 0.88, 1.0, 0.42), 3.5, true)

	if telegraph_active:
		draw_arc(Vector2(0, -108), 96.0, 0.0, TAU, 32, Color(1.0, 0.22, 0.12, 0.9), 4.5, true)

	var frame: Vector2i = _get_frame_coords()
	var cell_w: float = 512.0 if _is_2x2_sheet() else (256.0 if _uses_aaren_sheet() else 342.0)
	var cell_h: float = 512.0 if _is_2x2_sheet() else 256.0
	var src_rect := Rect2(frame.x * cell_w, frame.y * cell_h, cell_w, cell_h)
	var draw_w: float = 280.0 if _is_2x2_sheet() else (268.0 if _uses_aaren_sheet() else 318.0)
	var draw_h: float = 280.0 if _is_2x2_sheet() else 268.0
	var dst_rect := Rect2(-draw_w * 0.5, -draw_h + 26.0, draw_w, draw_h)

	# Dash afterimage trail
	if dash_flash > 0.08:
		for g in range(2):
			var off := -36.0 * (g + 1)
			var ghost_rect := Rect2(dst_rect.position + Vector2(off, 0.0), dst_rect.size)
			draw_texture_rect_region(sheet, ghost_rect, src_rect, Color(accent.r, accent.g, accent.b, dash_flash * (0.36 - g * 0.12)))

	var base_tint: Color = _get_fighter_tint()
	var tint: Color = base_tint.lerp(Color(1.0, 0.52, 0.48, 1.0), hit_flash * 0.8)
	draw_texture_rect_region(sheet, dst_rect, src_rect, tint)

	# Floating Weapon Energy Aura Orb (reflects equipped weapon visually)
	if weapon_name != "Kinetic Katana":
		var orb_pos := Vector2(46.0 + cos(anim_time * 1.4) * 10.0, -110.0 + sin(anim_time * 1.8) * 14.0)
		draw_circle(orb_pos, 11.0, Color(accent.r, accent.g, accent.b, 0.25))
		draw_circle(orb_pos, 4.5, Color(1.0, 1.0, 1.0, 0.85))

	# Multi-layered Glowing Energy Slash Arc (like reference image!)
	if attack_flash > 0.18:
		var arc_alpha: float = (attack_flash - 0.18) / 0.82
		var arc_r: float = 128.0 if heavy_attack else 102.0
		var arc_w: float = 18.0 if heavy_attack else 10.0
		var a0: float = -1.35 + (1.0 - arc_alpha) * 0.5
		var a1: float = 1.05
		draw_arc(Vector2(36, -105), arc_r + 6.0, a0, a1, 24, Color(accent.r, accent.g, accent.b, arc_alpha * 0.30), arc_w * 1.5, true)
		draw_arc(Vector2(36, -105), arc_r, a0, a1, 24, Color(accent.r, accent.g, accent.b, arc_alpha * 0.88), arc_w, true)
		draw_arc(Vector2(36, -105), arc_r - 3.0, a0 + 0.15, a1 - 0.1, 20, Color(1.0, 1.0, 1.0, arc_alpha * 0.82), arc_w * 0.30, true)

	if parry_active:
		draw_arc(Vector2(42, -105), 68.0, -1.25, 1.25, 22, Color(0.55, 0.95, 1.0, 0.95), 6.0, true)
		draw_arc(Vector2(42, -105), 76.0, -1.1, 1.1, 20, Color(0.3, 0.88, 1.0, 0.4), 3.0, true)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
