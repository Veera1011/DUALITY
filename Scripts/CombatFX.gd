extends Node2D

var sparks: Array[Dictionary] = []
var rings: Array[Dictionary] = []
var ambient: Array[Dictionary] = []
var is_volcanic: bool = false

func _ready() -> void:
	_seed_ambient()

func set_stage_theme(volcanic: bool) -> void:
	is_volcanic = volcanic

func _seed_ambient() -> void:
	ambient.clear()
	for i in range(22):
		ambient.append({
			"pos": Vector2(randf_range(40.0, 1240.0), randf_range(80.0, 680.0)),
			"vel": Vector2(randf_range(-18.0, 18.0), randf_range(-34.0, -10.0)),
			"size": randf_range(2.0, 4.5),
			"phase": randf_range(0.0, TAU),
		})

func spawn_clash(world_pos: Vector2, color_a: Color, color_b: Color, count: int = 18) -> void:
	rings.append({"pos": world_pos, "r": 10.0, "max_r": 96.0, "life": 0.35, "max_life": 0.35, "col": color_a})
	for i in range(count):
		var ang: float = randf_range(0.0, TAU)
		var spd: float = randf_range(160.0, 460.0)
		var c: Color = color_a if i % 2 == 0 else color_b
		sparks.append({
			"pos": world_pos,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"life": randf_range(0.22, 0.42),
			"max_life": 0.42,
			"col": c,
		})

func _process(delta: float) -> void:
	for p in ambient:
		p["pos"] += p["vel"] * delta
		p["phase"] += delta * 2.2
		if p["pos"].y < 40.0:
			p["pos"] = Vector2(randf_range(40.0, 1240.0), 690.0)
		if p["pos"].x < 0.0:
			p["pos"].x = 1260.0
		elif p["pos"].x > 1280.0:
			p["pos"].x = 20.0

	var i: int = sparks.size() - 1
	while i >= 0:
		var s: Dictionary = sparks[i]
		s["life"] = float(s["life"]) - delta
		s["pos"] += s["vel"] * delta
		s["vel"] *= 0.92
		if float(s["life"]) <= 0.0:
			sparks.remove_at(i)
		i -= 1

	var j: int = rings.size() - 1
	while j >= 0:
		var r: Dictionary = rings[j]
		r["life"] = float(r["life"]) - delta
		var t: float = 1.0 - maxf(0.0, float(r["life"]) / float(r["max_life"]))
		r["r"] = lerpf(12.0, float(r["max_r"]), t)
		if float(r["life"]) <= 0.0:
			rings.remove_at(j)
		j -= 1

	queue_redraw()

func _draw() -> void:
	# Ambient arena wisps / embers
	var amb_base := Color(1.0, 0.48, 0.14) if is_volcanic else Color(0.32, 0.88, 1.0)
	for p in ambient:
		var a: float = 0.22 + 0.18 * sin(float(p["phase"]))
		draw_circle(p["pos"], float(p["size"]), Color(amb_base.r, amb_base.g, amb_base.b, a))

	# Expanding shockwave rings
	for r in rings:
		var a: float = maxf(0.0, float(r["life"]) / float(r["max_life"]))
		var col: Color = r["col"]
		draw_arc(r["pos"], float(r["r"]), 0.0, TAU, 36, Color(col.r, col.g, col.b, a * 0.85), 4.0 * a + 1.0, true)

	# Spark streaks
	for s in sparks:
		var a: float = maxf(0.0, float(s["life"]) / float(s["max_life"]))
		var col: Color = s["col"]
		var pos: Vector2 = s["pos"]
		var vel: Vector2 = s["vel"]
		draw_line(pos, pos - vel * 0.04, Color(col.r, col.g, col.b, a), 3.0, true)
		draw_circle(pos, 2.5, Color(1.0, 1.0, 1.0, a * 0.9))
