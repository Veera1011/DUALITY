extends Node
var current_chapter: int = 1
var ending_points: Dictionary = {"harmony": 0, "dominion": 0, "fracture": 0}
const CHAPTERS := {
	1: {"title": "Chapter 1: First Echo", "boss_id": "", "enemy_type": "striker", "intro_lines": ["Aaren awakens with Veyr.", "Defeat the vanguard sentinel."]},
	2: {"title": "Chapter 2: Ember & Ash", "boss_id": "ignar", "enemy_type": "", "intro_lines": ["IGNAR guards the Furnace Hall.", "Counter HEAT with COLD."]},
	3: {"title": "Chapter 3: Stillwater Vault", "boss_id": "seren", "enemy_type": "", "intro_lines": ["SEREN commands frozen stillness.", "Counter with HEAT."]},
	4: {"title": "Chapter 4: Gravity Well", "boss_id": "drakon", "enemy_type": "", "intro_lines": ["DRAKON crushes with FORCE.", "Counter with REPULSION."]},
	5: {"title": "Chapter 5: Fractured Time", "boss_id": "architect", "enemy_type": "", "intro_lines": ["The ARCHITECT warps time."]},
	6: {"title": "Chapter 6: Duality", "boss_id": "architect", "enemy_type": "", "intro_lines": ["Final confrontation."]},
}
func get_chapter_data(c: int) -> Dictionary: return CHAPTERS.get(clampi(c, 1, 6), CHAPTERS[1])
func advance_chapter() -> void: current_chapter = mini(6, current_chapter + 1)
func resolve_ending() -> String:
	var best_k: String = "harmony"; var best_v: int = -1
	for k in ending_points.keys():
		if int(ending_points[k]) > best_v: best_v = int(ending_points[k]); best_k = str(k)
	return best_k
