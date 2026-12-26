extends Node
class_name VisualFactory

static var _sky_cache: Dictionary = {}
static var _ridge_cache: Dictionary = {}

static func make_gradient_sky_texture(
	w: int, h: int, top_col: Color, mid_col: Color, bot_col: Color,
	sun_col: Color, sun_pos: Vector2, sun_radius: float, cache_key: int = 0
) -> Texture2D:
	if _sky_cache.has(cache_key):
		return _sky_cache[cache_key]
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	grad.colors = PackedColorArray([top_col, mid_col, bot_col])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = maxi(64, w)
	tex.height = maxi(64, h)
	tex.fill = GradientTexture2D.FILL_LINEAR
	tex.fill_from = Vector2(sun_pos.x, 0.0)
	tex.fill_to = Vector2(sun_pos.x, 1.0)
	var img := tex.get_image()
	if img != null:
		var iw: int = img.get_width()
		var ih: int = img.get_height()
		var rad_px: float = maxf(8.0, sun_radius * float(ih))
		var center := Vector2(sun_pos.x * float(iw), sun_pos.y * float(ih))
		for y in range(ih):
			for x in range(iw):
				var d: float = Vector2(float(x), float(y)).distance_to(center)
				if d < rad_px * 1.35:
					var glow: float = clampf(1.0 - (d / (rad_px * 1.35)), 0.0, 1.0)
					var base: Color = img.get_pixel(x, y)
					img.set_pixel(x, y, base.lerp(sun_col, glow * 0.45))
		var out := ImageTexture.create_from_image(img)
		_sky_cache[cache_key] = out
		return out
	_sky_cache[cache_key] = tex
	return tex

static func make_mountain_ridge_texture(w: int, h: int, col: Color, seed_val: int, peaks: int = 5) -> ImageTexture:
	var key: int = hash([w, h, col.to_rgba32(), seed_val, peaks])
	if _ridge_cache.has(key):
		return _ridge_cache[key]
	var rw: int = 256
	var rh: int = 64
	var img := Image.create(rw, rh, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for x in range(rw):
		var nx: float = float(x) / float(rw - 1)
		var ridge: float = 0.36 + 0.20 * sin(nx * PI * float(peaks) + float(seed_val)) + 0.09 * cos(nx * PI * float(peaks * 2 + 1) - float(seed_val) * 0.7)
		var top_y: int = int(clampf((1.0 - ridge) * float(rh), 0.0, float(rh - 1)))
		for y in range(top_y, rh):
			img.set_pixel(x, y, col.lightened(0.10) if y - top_y < 2 else col)
	var tex := ImageTexture.create_from_image(img)
	_ridge_cache[key] = tex
	return tex

static func _make_tapered_limb(name_str: String, length: float, top_w: float, bot_w: float, col: Color, rim_col: Color) -> Node2D:
	var pivot := Node2D.new()
	pivot.name = name_str
	var poly := Polygon2D.new()
	poly.name = "Shape"
	poly.polygon = PackedVector2Array([
		Vector2(-top_w * 0.5, 0.0),
		Vector2(top_w * 0.5, 0.0),
		Vector2(bot_w * 0.5, length),
		Vector2(-bot_w * 0.5, length),
	])
	poly.color = col
	pivot.add_child(poly)
	var rim := Line2D.new()
	rim.name = "Rim"
	rim.width = 1.4
	rim.default_color = Color(rim_col.r, rim_col.g, rim_col.b, 0.45)
	rim.points = PackedVector2Array([Vector2(top_w * 0.5, 2.0), Vector2(bot_w * 0.5, length - 2.0)])
	pivot.add_child(rim)
	return pivot

static func create_fighter_rig(role: String, _primary_col: Color, accent_col: Color, scale_mult: float = 1.0) -> Node2D:
	var rig := Node2D.new()
	rig.name = "FighterRig"
	rig.scale = Vector2(scale_mult, scale_mult)
	var ink := Color(0.02, 0.018, 0.028, 0.99)
	var rim := accent_col.lightened(0.25)

	var shadow := Polygon2D.new()
	shadow.name = "Shadow"
	shadow.polygon = PackedVector2Array([Vector2(-52, 58), Vector2(0, 65), Vector2(52, 58), Vector2(0, 52)])
	shadow.color = Color(0.0, 0.0, 0.0, 0.65)
	rig.add_child(shadow)

	var scarf_root := Node2D.new()
	scarf_root.name = "ScarfRoot"
	scarf_root.position = Vector2(-6, -34)
	var prev: Node2D = scarf_root
	for i in range(3):
		var seg := Polygon2D.new()
		seg.name = "ScarfSeg%d" % i
		var l: float = 30.0 - float(i) * 5.0
		var w: float = 11.0 - float(i) * 2.5
		seg.polygon = PackedVector2Array([
			Vector2(0.0, -w * 0.5),
			Vector2(-l, -w * 0.25),
			Vector2(-l - 6.0, w * 0.25),
			Vector2(0.0, w * 0.5),
		])
		seg.color = accent_col.darkened(0.22 + float(i) * 0.12)
		if i == 0:
			scarf_root.add_child(seg)
		else:
			seg.position = Vector2(-l + 4.0, 0.0)
			prev.add_child(seg)
		prev = seg
	rig.add_child(scarf_root)

	var hip_b := _make_tapered_limb("HipBack", 25.0, 14.0, 9.0, ink.lightened(0.03), rim)
	hip_b.position = Vector2(-5, 8)
	var knee_b := _make_tapered_limb("KneeBack", 26.0, 9.0, 5.0, ink.lightened(0.02), rim)
	knee_b.position = Vector2(0, 23)
	hip_b.add_child(knee_b)
	rig.add_child(hip_b)

	var hip_f := _make_tapered_limb("HipFront", 25.0, 15.0, 10.0, ink.lightened(0.07), rim)
	hip_f.position = Vector2(6, 8)
	var knee_f := _make_tapered_limb("KneeFront", 26.0, 10.0, 6.0, ink.lightened(0.05), rim)
	knee_f.position = Vector2(0, 23)
	hip_f.add_child(knee_f)
	rig.add_child(hip_f)

	var torso := Polygon2D.new()
	torso.name = "Torso"
	torso.polygon = PackedVector2Array([Vector2(-12, -36), Vector2(18, -35), Vector2(14, -10), Vector2(9, 13), Vector2(-9, 13), Vector2(-14, -10)])
	torso.color = ink
	rig.add_child(torso)

	var core := Polygon2D.new()
	core.name = "Core"
	core.polygon = PackedVector2Array([Vector2(4, -22), Vector2(10, -14), Vector2(4, -6), Vector2(-2, -14)])
	core.color = accent_col
	rig.add_child(core)

	var head_pivot := Node2D.new()
	head_pivot.name = "HeadPivot"
	head_pivot.position = Vector2(2, -37)

	var head := Polygon2D.new()
	head.name = "Head"
	head.polygon = PackedVector2Array([Vector2(-9, -20), Vector2(7, -20), Vector2(13, -10), Vector2(9, -1), Vector2(-8, 1), Vector2(-12, -9)])
	head.color = ink
	head_pivot.add_child(head)

	var crest := Polygon2D.new()
	crest.name = "Crest"
	if role == "boss":
		crest.polygon = PackedVector2Array([Vector2(-8, -16), Vector2(-28, -42), Vector2(0, -22), Vector2(20, -44), Vector2(8, -16)])
	elif role == "veyr":
		crest.polygon = PackedVector2Array([Vector2(-7, -17), Vector2(-24, -34), Vector2(2, -21), Vector2(9, -15)])
	else:
		crest.polygon = PackedVector2Array([Vector2(-9, -14), Vector2(-36, -18), Vector2(-24, -9), Vector2(10, -13)])
	crest.color = accent_col
	head_pivot.add_child(crest)

	var eye := Polygon2D.new()
	eye.name = "Eye"
	eye.polygon = PackedVector2Array([Vector2(4, -12), Vector2(12, -10), Vector2(11, -7), Vector2(4, -9)])
	eye.color = rim
	head_pivot.add_child(eye)
	rig.add_child(head_pivot)

	var shoulder_f := _make_tapered_limb("ShoulderFront", 21.0, 10.0, 6.0, ink.lightened(0.06), rim)
	shoulder_f.position = Vector2(9, -28)
	var elbow_f := Node2D.new()
	elbow_f.name = "ElbowFront"
	elbow_f.position = Vector2(0, 19)
	var blade := Polygon2D.new()
	blade.name = "Blade"
	var blen: float = 66.0 if role == "boss" else (48.0 if role == "veyr" else 56.0)
	blade.polygon = PackedVector2Array([Vector2(0.0, -2.5), Vector2(blen * 0.75, -6.5), Vector2(blen, -1.5), Vector2(blen * 0.72, 3.5), Vector2(0.0, 2.5)])
	blade.color = rim
	elbow_f.add_child(blade)
	shoulder_f.add_child(elbow_f)
	rig.add_child(shoulder_f)

	var guard := Polygon2D.new()
	guard.name = "GuardShield"
	guard.polygon = PackedVector2Array([Vector2(30, -44), Vector2(44, -20), Vector2(44, 22), Vector2(30, 42), Vector2(24, 0)])
	guard.color = Color(accent_col.r, accent_col.g, accent_col.b, 0.30)
	guard.visible = false
	rig.add_child(guard)

	return rig

static func animate_rig(rig: Node2D, time_sec: float, is_attacking: bool, is_blocking: bool, is_dodging: bool, speed_x: float) -> void:
	if rig == null:
		return
	var breath: float = sin(time_sec * 5.2)
	var run_phase: float = sin(time_sec * 12.5)
	rig.position.y = breath * 2.2
	var scarf := rig.get_node_or_null("ScarfRoot") as Node2D
	if scarf != null:
		scarf.rotation = sin(time_sec * 7.5) * 0.12 - clampf(speed_x / 750.0, -0.5, 0.5)
		var s1 := scarf.get_node_or_null("ScarfSeg1") as Node2D
		if s1 != null:
			s1.rotation = cos(time_sec * 9.5) * 0.20
	var hip_b := rig.get_node_or_null("HipBack") as Node2D
	var hip_f := rig.get_node_or_null("HipFront") as Node2D
	var moving: bool = absf(speed_x) > 25.0
	if hip_b != null:
		hip_b.rotation = deg_to_rad(run_phase * 26.0 if moving else -18.0)
	if hip_f != null:
		hip_f.rotation = deg_to_rad(-run_phase * 26.0 if moving else 22.0)
	var head := rig.get_node_or_null("HeadPivot") as Node2D
	if head != null:
		head.rotation = deg_to_rad(-10.0 if is_attacking else breath * 2.0)
	var shoulder := rig.get_node_or_null("ShoulderFront") as Node2D
	if shoulder != null:
		if is_attacking:
			shoulder.rotation = deg_to_rad(-82.0 + sin(time_sec * 36.0) * 26.0)
			shoulder.scale = Vector2(1.22, 1.22)
		elif is_blocking:
			shoulder.rotation = deg_to_rad(-42.0)
			shoulder.scale = Vector2(1.0, 1.0)
		else:
			shoulder.rotation = deg_to_rad(-22.0 + breath * 3.5)
			shoulder.scale = Vector2(1.0, 1.0)
	var guard := rig.get_node_or_null("GuardShield") as Polygon2D
	if guard != null:
		guard.visible = is_blocking
	rig.modulate = Color(0.85, 0.92, 1.0, 0.42) if is_dodging else Color(1, 1, 1, 1)
