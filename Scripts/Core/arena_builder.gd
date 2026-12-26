extends Node2D
class_name ArenaBuilder

const ARENA_FLOOR_Y := 560.0
const ARENA_LEFT_X := 80.0
const ARENA_RIGHT_X := 1200.0

var _embers: Array = []
var _time: float = 0.0
var _accum: float = 0.0

func build(chapter_theme: int = 1) -> void:
	for child in get_children():
		child.queue_free()
	_embers.clear()
	var palette: Dictionary = _theme_colors(chapter_theme)

	var sky := Sprite2D.new()
	sky.texture = VisualFactory.make_gradient_sky_texture(
		160, 90, palette["sky_top"], palette["sky_mid"], palette["sky_bot"],
		palette["sun"], palette["sun_pos"], palette["sun_radius"], chapter_theme
	)
	sky.centered = false
	sky.scale = Vector2(8.0, 8.0)
	sky.z_index = -30
	add_child(sky)

	var far_mtn := Sprite2D.new()
	far_mtn.texture = VisualFactory.make_mountain_ridge_texture(256, 64, palette["mtn_far"], chapter_theme * 3, 4)
	far_mtn.centered = false
	far_mtn.position = Vector2(0, ARENA_FLOOR_Y - 250)
	far_mtn.scale = Vector2(5.0, 4.0)
	far_mtn.z_index = -24
	add_child(far_mtn)

	var near_mtn := Sprite2D.new()
	near_mtn.texture = VisualFactory.make_mountain_ridge_texture(256, 64, palette["mtn_near"], chapter_theme * 7 + 2, 6)
	near_mtn.centered = false
	near_mtn.position = Vector2(0, ARENA_FLOOR_Y - 190)
	near_mtn.scale = Vector2(5.0, 3.1)
	near_mtn.z_index = -20
	add_child(near_mtn)

	for x_pos in [170.0, 640.0, 1110.0]:
		var post := ColorRect.new()
		post.color = Color(0.03, 0.025, 0.035, 0.95)
		post.position = Vector2(x_pos - 10, 70)
		post.size = Vector2(20, ARENA_FLOOR_Y - 70)
		post.z_index = -15
		add_child(post)
		var lantern := ColorRect.new()
		lantern.color = palette["lantern"]
		lantern.position = Vector2(x_pos - 12, 130)
		lantern.size = Vector2(24, 42)
		lantern.z_index = -14
		add_child(lantern)

	var beam := ColorRect.new()
	beam.color = Color(0.025, 0.02, 0.03, 0.98)
	beam.position = Vector2(0, 72)
	beam.size = Vector2(1280, 24)
	beam.z_index = -14
	add_child(beam)

	for i in range(14):
		var ember := ColorRect.new()
		var sz: float = 3.0 + float(i % 2) * 2.0
		ember.size = Vector2(sz, sz)
		ember.color = palette["ember"]
		var bx: float = 60.0 + float((i * 97) % 1160)
		var by: float = 120.0 + float((i * 71) % 410)
		ember.position = Vector2(bx, by)
		ember.z_index = -8
		add_child(ember)
		_embers.append({"node": ember, "base_x": bx, "base_y": by, "speed": 14.0 + float(i % 4) * 6.0, "phase": float(i) * 0.5})

	var floor_body := StaticBody2D.new()
	floor_body.name = "Floor"
	floor_body.position = Vector2(640, ARENA_FLOOR_Y + 80)
	var floor_shape := CollisionShape2D.new()
	var floor_rect := RectangleShape2D.new()
	floor_rect.size = Vector2(1400, 160)
	floor_shape.shape = floor_rect
	floor_body.add_child(floor_shape)
	var floor_vis := ColorRect.new()
	floor_vis.color = Color(0.03, 0.025, 0.035, 1.0)
	floor_vis.position = Vector2(-700, -80)
	floor_vis.size = Vector2(1400, 160)
	floor_body.add_child(floor_vis)
	var rim := ColorRect.new()
	rim.color = palette["rim"]
	rim.position = Vector2(-700, -80)
	rim.size = Vector2(1400, 4)
	floor_body.add_child(rim)
	add_child(floor_body)

	for side_name in ["LeftWall", "RightWall"]:
		var wall := StaticBody2D.new()
		wall.name = side_name
		var is_left: bool = side_name == "LeftWall"
		wall.position = Vector2(ARENA_LEFT_X - 30 if is_left else ARENA_RIGHT_X + 30, 360)
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(60, 760)
		shape.shape = rect
		wall.add_child(shape)
		add_child(wall)

	var cam := Camera2D.new()
	cam.position = Vector2(640, 360)
	cam.enabled = true
	add_child(cam)

func _process(delta: float) -> void:
	_accum += delta
	if _accum < 0.033:
		return
	var step: float = _accum
	_accum = 0.0
	_time += step
	for e in _embers:
		var node: ColorRect = e["node"]
		if is_instance_valid(node):
			var spd: float = e["speed"]
			var phase: float = e["phase"]
			node.position.y -= spd * step
			node.position.x = float(e["base_x"]) + sin(_time * 1.4 + phase) * 20.0
			if node.position.y < 60.0:
				node.position.y = ARENA_FLOOR_Y - 12.0

func _theme_colors(chapter_id: int) -> Dictionary:
	match chapter_id:
		2: return {"sky_top": Color(0.14, 0.03, 0.06), "sky_mid": Color(0.68, 0.16, 0.08), "sky_bot": Color(0.96, 0.48, 0.14), "sun": Color(1.0, 0.78, 0.42), "sun_pos": Vector2(0.50, 0.56), "sun_radius": 0.34, "mtn_far": Color(0.28, 0.07, 0.09), "mtn_near": Color(0.11, 0.03, 0.04), "lantern": Color(1.0, 0.42, 0.12, 0.85), "ember": Color(1.0, 0.55, 0.18, 0.75), "rim": Color(1.0, 0.58, 0.22)}
		3: return {"sky_top": Color(0.03, 0.05, 0.14), "sky_mid": Color(0.14, 0.28, 0.48), "sky_bot": Color(0.45, 0.68, 0.82), "sun": Color(0.82, 0.95, 1.0), "sun_pos": Vector2(0.65, 0.34), "sun_radius": 0.26, "mtn_far": Color(0.08, 0.16, 0.28), "mtn_near": Color(0.04, 0.07, 0.13), "lantern": Color(0.55, 0.90, 1.0, 0.85), "ember": Color(0.75, 0.95, 1.0, 0.65), "rim": Color(0.55, 0.88, 1.0)}
		4: return {"sky_top": Color(0.06, 0.02, 0.12), "sky_mid": Color(0.36, 0.09, 0.34), "sky_bot": Color(0.78, 0.26, 0.22), "sun": Color(1.0, 0.45, 0.65), "sun_pos": Vector2(0.35, 0.44), "sun_radius": 0.30, "mtn_far": Color(0.16, 0.05, 0.19), "mtn_near": Color(0.06, 0.02, 0.08), "lantern": Color(0.95, 0.32, 0.58, 0.85), "ember": Color(0.95, 0.42, 0.68, 0.70), "rim": Color(0.92, 0.36, 0.62)}
		_: return {"sky_top": Color(0.07, 0.05, 0.11), "sky_mid": Color(0.46, 0.20, 0.12), "sky_bot": Color(0.92, 0.56, 0.20), "sun": Color(1.0, 0.84, 0.48), "sun_pos": Vector2(0.50, 0.52), "sun_radius": 0.32, "mtn_far": Color(0.20, 0.10, 0.11), "mtn_near": Color(0.07, 0.04, 0.06), "lantern": Color(1.0, 0.58, 0.18, 0.85), "ember": Color(1.0, 0.68, 0.28, 0.72), "rim": Color(1.0, 0.64, 0.24)}
