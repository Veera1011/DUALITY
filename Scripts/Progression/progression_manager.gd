extends Node
const WEAPON_DAMAGE := {"fists": 0, "twin_blades": 4, "flux_staff": 7, "eclipse_katana": 11}
var level: int = 1; var xp: int = 0; var coins: int = 0
var equipped_weapon: String = "fists"; var unlocked_weapons: Array = ["fists"]
var skill_levels: Dictionary = {"vitality": 0, "power": 0}
func add_xp(amount: int) -> void:
	xp += maxi(0, amount)
	var needed: int = level * 150
	while xp >= needed: xp -= needed; level += 1; needed = level * 150
func add_coins(amount: int) -> void: coins += maxi(0, amount)
func get_weapon_damage_bonus() -> int: return int(WEAPON_DAMAGE.get(equipped_weapon, 0)) + int(skill_levels.get("power", 0)) * 2
func get_skill_bonus(skill_name: String) -> int: return int(skill_levels.get(skill_name, 0)) * 15
