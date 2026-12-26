extends Node

const SAVE_PATH := "user://duality_save.cfg"
const PGS_SNAPSHOT_NAME := "duality_cloud_save"
const MAX_ENERGY := 5
const REFILL_SECONDS := 120

const FIGHTERS := {
	"Aaren": {"title": "Cyan Kinetic Katana", "hp": 100.0, "speed": 380.0, "dmg_mult": 1.0, "polarity": 0},
	"Veyr": {"title": "Ember Gravity Twin Blades", "hp": 110.0, "speed": 345.0, "dmg_mult": 1.15, "polarity": 1},
	"Kaelith": {"title": "Frost Kinetic Glaive", "hp": 95.0, "speed": 415.0, "dmg_mult": 1.05, "polarity": 0},
	"Ignar": {"title": "Obsidian Gravity Greatsword", "hp": 130.0, "speed": 310.0, "dmg_mult": 1.28, "polarity": 1},
	"Kaelen": {"title": "The Gale - Jade Hook Blades", "hp": 98.0, "speed": 430.0, "dmg_mult": 1.10, "polarity": 0},
	"Rhian": {"title": "The Void Master - Void Glaive", "hp": 122.0, "speed": 335.0, "dmg_mult": 1.24, "polarity": 1},
}

const STAGES := {
	1: {
		"chapter": "CHAPTER I",
		"name": "Twilight Gate",
		"arena": "Temple Courtyard",
		"boss": "Veyr",
		"bg": "res://Assets/Backgrounds/temple_courtyard.jpg",
		"tint": Color(1.0, 1.0, 1.0, 1.0),
		"ai_mult": 1.15,
		"req_wins": 0,
		"req_pts": 0,
	},
	2: {
		"chapter": "CHAPTER II",
		"name": "Ember & Ash",
		"arena": "Volcanic Ruined Dojo",
		"boss": "Ignar",
		"bg": "res://Assets/Backgrounds/volcanic_dojo.jpg",
		"tint": Color(1.0, 1.0, 1.0, 1.0),
		"ai_mult": 1.32,
		"req_wins": 1,
		"req_pts": 100,
	},
	3: {
		"chapter": "CHAPTER III",
		"name": "Eclipse of Polarity",
		"arena": "Twilight Sanctum",
		"boss": "Kaelith",
		"bg": "res://Assets/Backgrounds/twilight_sanctum.jpg",
		"tint": Color(1.0, 1.0, 1.0, 1.0),
		"ai_mult": 1.50,
		"req_wins": 2,
		"req_pts": 250,
	},
	4: {
		"chapter": "CHAPTER IV",
		"name": "Obsidian Crucible",
		"arena": "Obsidian Crucible",
		"boss": "Ignar",
		"bg": "res://Assets/Backgrounds/obsidian_crucible.jpg",
		"tint": Color(1.0, 1.0, 1.0, 1.0),
		"ai_mult": 1.72,
		"req_wins": 3,
		"req_pts": 450,
	},
}

const WEAPONS := {
	"Kinetic Katana": {"cost": 0, "dmg_mult": 1.0, "heavy_mult": 1.0, "speed_mult": 1.0, "desc": "Balanced", "icon_idx": 0},
	"Twin Ember Blades": {"cost": 100, "dmg_mult": 1.12, "heavy_mult": 1.1, "speed_mult": 1.05, "desc": "+12% Dmg", "icon_idx": 1},
	"Void Edge": {"cost": 220, "dmg_mult": 1.1, "heavy_mult": 1.28, "speed_mult": 1.0, "desc": "+28% Heavy", "icon_idx": 2},
	"Astral Twin-Fang": {"cost": 380, "dmg_mult": 1.18, "heavy_mult": 1.18, "speed_mult": 1.16, "desc": "+18% Dmg/Spd", "icon_idx": 3},
}

const ARMORS := {
	"Initiate Mantle": {"cost": 0, "hp_bonus": 0.0, "def_mult": 1.0, "desc": "Standard", "icon_idx": 0},
	"Kinetic Brigandine": {"cost": 120, "hp_bonus": 20.0, "def_mult": 0.88, "desc": "+20 HP, -12% Dmg", "icon_idx": 1},
	"Duality Crest": {"cost": 280, "hp_bonus": 35.0, "def_mult": 0.82, "desc": "+35 HP, -18% Dmg", "icon_idx": 2},
}

signal stats_updated(data: Dictionary)
signal cloud_sync_finished(ok: bool, message: String)

var player_name: String = "Duelist"
var account_id: String = ""
var points: int = 0
var wins: int = 0
var defeats: int = 0
var best_combo: int = 0
var current_streak: int = 0
var highest_streak: int = 0
var unlocked_stage: int = 1
var selected_stage: int = 1
var total_matches: int = 0

var selected_fighter: String = "Aaren"
var selected_perk: String = "Light Swiftness"
var selected_weapon: String = "Kinetic Katana"
var selected_armor: String = "Initiate Mantle"
var unlocked_weapons: Array = ["Kinetic Katana"]
var unlocked_armors: Array = ["Initiate Mantle"]

var energy: int = MAX_ENERGY
var energy_last_ts: int = 0

var music_enabled: bool = true
var sfx_enabled: bool = true
var cloud_sync_enabled: bool = true
var cloud_status_text: String = "Local Account Active"

var _pgs: Object = null
var _pgs_signed_in: bool = false

func _ready() -> void:
	load_data()
	refresh_energy()
	_init_play_games()

func _init_play_games() -> void:
	if Engine.has_singleton("GodotPlayGamesServices"):
		_pgs = Engine.get_singleton("GodotPlayGamesServices")
	elif Engine.has_singleton("PlayGamesServices"):
		_pgs = Engine.get_singleton("PlayGamesServices")

	if _pgs != null and cloud_sync_enabled:
		cloud_status_text = "Google Play: Signing in..."
		if _pgs.has_method("init"):
			_pgs.call("init")
		if _pgs.has_method("signIn"):
			_pgs.call("signIn")
		_pgs_signed_in = true
		cloud_status_text = "Google Play Cloud: Connected"
		if _pgs.has_method("loadSnapshot"):
			_pgs.call("loadSnapshot", PGS_SNAPSHOT_NAME)
	else:
		cloud_status_text = "Account Auto-Saved (%s)" % account_id

func sync_now() -> void:
	save_data()
	if _pgs != null and _pgs_signed_in and cloud_sync_enabled:
		if _pgs.has_method("saveSnapshot"):
			var json_bytes: PackedByteArray = JSON.stringify(to_dict()).to_utf8_buffer()
			_pgs.call("saveSnapshot", PGS_SNAPSHOT_NAME, json_bytes, "DUALITY Cloud Save")
			cloud_status_text = "Google Play Cloud: Synced"
			cloud_sync_finished.emit(true, cloud_status_text)
			return
	cloud_status_text = "Account Auto-Saved (%s)" % account_id
	cloud_sync_finished.emit(true, cloud_status_text)

func load_data() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		energy = MAX_ENERGY
		energy_last_ts = int(Time.get_unix_time_from_system())
		account_id = "DUAL-%d" % (randi() % 900000 + 100000)
		save_data()
		return

	player_name = str(cfg.get_value("player", "name", "Duelist"))
	account_id = str(cfg.get_value("player", "account_id", ""))
	if account_id == "":
		account_id = "DUAL-%d" % (randi() % 900000 + 100000)

	points = int(cfg.get_value("stats", "points", 0))
	wins = int(cfg.get_value("stats", "wins", 0))
	defeats = int(cfg.get_value("stats", "defeats", 0))
	best_combo = int(cfg.get_value("stats", "best_combo", 0))
	current_streak = int(cfg.get_value("stats", "current_streak", 0))
	highest_streak = int(cfg.get_value("stats", "highest_streak", 0))
	unlocked_stage = clampi(int(cfg.get_value("stats", "unlocked_stage", 1)), 1, 4)
	selected_stage = clampi(int(cfg.get_value("stats", "selected_stage", unlocked_stage)), 1, unlocked_stage)
	total_matches = int(cfg.get_value("stats", "total_matches", 0))

	var saved_fighter: String = str(cfg.get_value("loadout", "selected_fighter", "Aaren"))
	selected_fighter = saved_fighter if FIGHTERS.has(saved_fighter) else "Aaren"

	var saved_perk: String = str(cfg.get_value("loadout", "selected_perk", "Light Swiftness"))
	selected_perk = saved_perk if saved_perk in ["Light Swiftness", "Gravity Force"] else "Light Swiftness"

	unlocked_weapons = cfg.get_value("equipment", "unlocked_weapons", ["Kinetic Katana"])
	if not (unlocked_weapons is Array) or unlocked_weapons.is_empty():
		unlocked_weapons = ["Kinetic Katana"]
	var saved_w: String = str(cfg.get_value("equipment", "selected_weapon", "Kinetic Katana"))
	selected_weapon = saved_w if saved_w in unlocked_weapons and WEAPONS.has(saved_w) else "Kinetic Katana"

	unlocked_armors = cfg.get_value("equipment", "unlocked_armors", ["Initiate Mantle"])
	if not (unlocked_armors is Array) or unlocked_armors.is_empty():
		unlocked_armors = ["Initiate Mantle"]
	var saved_a: String = str(cfg.get_value("equipment", "selected_armor", "Initiate Mantle"))
	if saved_a == "Shadow Brigandine":
		saved_a = "Kinetic Brigandine"
	if "Shadow Brigandine" in unlocked_armors:
		unlocked_armors.erase("Shadow Brigandine")
		if not ("Kinetic Brigandine" in unlocked_armors):
			unlocked_armors.append("Kinetic Brigandine")
	selected_armor = saved_a if saved_a in unlocked_armors and ARMORS.has(saved_a) else "Initiate Mantle"

	energy = clampi(int(cfg.get_value("energy", "current", MAX_ENERGY)), 0, MAX_ENERGY)
	energy_last_ts = int(cfg.get_value("energy", "last_ts", int(Time.get_unix_time_from_system())))

	music_enabled = bool(cfg.get_value("settings", "music_enabled", true))
	sfx_enabled = bool(cfg.get_value("settings", "sfx_enabled", true))
	cloud_sync_enabled = bool(cfg.get_value("settings", "cloud_sync_enabled", true))

	stats_updated.emit(to_dict())

func save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("player", "name", player_name)
	cfg.set_value("player", "account_id", account_id)

	cfg.set_value("stats", "points", points)
	cfg.set_value("stats", "wins", wins)
	cfg.set_value("stats", "defeats", defeats)
	cfg.set_value("stats", "best_combo", best_combo)
	cfg.set_value("stats", "current_streak", current_streak)
	cfg.set_value("stats", "highest_streak", highest_streak)
	cfg.set_value("stats", "unlocked_stage", unlocked_stage)
	cfg.set_value("stats", "selected_stage", selected_stage)
	cfg.set_value("stats", "total_matches", total_matches)

	cfg.set_value("loadout", "selected_fighter", selected_fighter)
	cfg.set_value("loadout", "selected_perk", selected_perk)

	cfg.set_value("equipment", "unlocked_weapons", unlocked_weapons)
	cfg.set_value("equipment", "selected_weapon", selected_weapon)
	cfg.set_value("equipment", "unlocked_armors", unlocked_armors)
	cfg.set_value("equipment", "selected_armor", selected_armor)

	cfg.set_value("energy", "current", energy)
	cfg.set_value("energy", "last_ts", energy_last_ts)

	cfg.set_value("settings", "music_enabled", music_enabled)
	cfg.set_value("settings", "sfx_enabled", sfx_enabled)
	cfg.set_value("settings", "cloud_sync_enabled", cloud_sync_enabled)

	cfg.save(SAVE_PATH)
	stats_updated.emit(to_dict())

	if _pgs != null and _pgs_signed_in and cloud_sync_enabled and _pgs.has_method("saveSnapshot"):
		var json_bytes: PackedByteArray = JSON.stringify(to_dict()).to_utf8_buffer()
		_pgs.call("saveSnapshot", PGS_SNAPSHOT_NAME, json_bytes, "DUALITY Cloud Save")

func to_dict() -> Dictionary:
	return {
		"player_name": player_name,
		"account_id": account_id,
		"points": points,
		"wins": wins,
		"defeats": defeats,
		"best_combo": best_combo,
		"current_streak": current_streak,
		"highest_streak": highest_streak,
		"unlocked_stage": unlocked_stage,
		"selected_stage": selected_stage,
		"total_matches": total_matches,
		"selected_fighter": selected_fighter,
		"selected_perk": selected_perk,
		"selected_weapon": selected_weapon,
		"selected_armor": selected_armor,
		"unlocked_weapons": unlocked_weapons,
		"unlocked_armors": unlocked_armors,
		"energy": energy,
		"energy_last_ts": energy_last_ts,
	}

func refresh_energy() -> void:
	var now: int = int(Time.get_unix_time_from_system())
	if energy >= MAX_ENERGY:
		if energy_last_ts != now:
			energy_last_ts = now
		return

	if energy_last_ts <= 0 or energy_last_ts > now:
		energy_last_ts = now
		save_data()
		return

	var elapsed: int = now - energy_last_ts
	if elapsed >= REFILL_SECONDS:
		var gained: int = int(elapsed / REFILL_SECONDS)
		energy = mini(MAX_ENERGY, energy + gained)
		if energy >= MAX_ENERGY:
			energy_last_ts = now
		else:
			energy_last_ts += gained * REFILL_SECONDS
		save_data()

func consume_energy(amount: int = 1) -> bool:
	refresh_energy()
	if energy < amount:
		return false
	var was_full: bool = (energy >= MAX_ENERGY)
	energy = maxi(0, energy - amount)
	if was_full:
		energy_last_ts = int(Time.get_unix_time_from_system())
	save_data()
	return true

func get_seconds_to_next_energy() -> int:
	if energy >= MAX_ENERGY:
		return 0
	var now: int = int(Time.get_unix_time_from_system())
	var elapsed: int = maxi(0, now - energy_last_ts)
	var rem: int = REFILL_SECONDS - (elapsed % REFILL_SECONDS)
	return clampi(rem, 0, REFILL_SECONDS)

func get_energy_status_text() -> String:
	if energy >= MAX_ENERGY:
		return "ENERGY %d/%d FULL" % [energy, MAX_ENERGY]
	var sec: int = get_seconds_to_next_energy()
	var mins: int = int(sec / 60)
	var rem_s: int = sec % 60
	return "ENERGY %d/%d (+1 in %d:%02d)" % [energy, MAX_ENERGY, mins, rem_s]

func get_rank_title() -> String:
	if points >= 2000:
		return "DUALITY MASTER"
	if points >= 1000:
		return "KINETIC GRANDMASTER"
	if points >= 500:
		return "KINETIC BLADE"
	if points >= 200:
		return "ARENA ADEPT"
	return "INITIATE"

func get_competitive_tier() -> String:
	if points >= 1500:
		return "GRANDMASTER"
	if points >= 900:
		return "PLATINUM"
	if points >= 450:
		return "GOLD"
	if points >= 180:
		return "SILVER"
	return "BRONZE"

func get_leaderboard() -> Array[Dictionary]:
	var entries: Array[Dictionary] = [
		{"name": "Kaelen", "pts": 1620, "wins": 24, "is_you": false},
		{"name": "Veyr", "pts": 1280, "wins": 19, "is_you": false},
		{"name": "Rhian", "pts": 940, "wins": 15, "is_you": false},
		{"name": "Ignar", "pts": 620, "wins": 11, "is_you": false},
		{"name": "Kaelith", "pts": 340, "wins": 7, "is_you": false},
		{"name": player_name + " (YOU)", "pts": points, "wins": wins, "is_you": true},
	]
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["pts"]) > int(b["pts"])
	)
	return entries

func set_loadout(fighter: String, perk: String) -> void:
	if FIGHTERS.has(fighter):
		selected_fighter = fighter
	if perk in ["Light Swiftness", "Gravity Force"]:
		selected_perk = perk
	save_data()

func set_stage(stage_id: int) -> bool:
	if stage_id < 1 or stage_id > unlocked_stage:
		return false
	selected_stage = stage_id
	save_data()
	return true

func unlock_or_equip_weapon(weapon_name: String) -> String:
	if not WEAPONS.has(weapon_name):
		return "Invalid weapon"
	if weapon_name in unlocked_weapons:
		selected_weapon = weapon_name
		save_data()
		return "Equipped " + weapon_name
	var cost: int = int(WEAPONS[weapon_name]["cost"])
	if points < cost:
		return "Need %d PTS to unlock %s" % [cost, weapon_name]
	points -= cost
	unlocked_weapons.append(weapon_name)
	selected_weapon = weapon_name
	save_data()
	return "Unlocked & equipped " + weapon_name

func unlock_or_equip_armor(armor_name: String) -> String:
	if not ARMORS.has(armor_name):
		return "Invalid armor"
	if armor_name in unlocked_armors:
		selected_armor = armor_name
		save_data()
		return "Equipped " + armor_name
	var cost: int = int(ARMORS[armor_name]["cost"])
	if points < cost:
		return "Need %d PTS to unlock %s" % [cost, armor_name]
	points -= cost
	unlocked_armors.append(armor_name)
	selected_armor = armor_name
	save_data()
	return "Unlocked & equipped " + armor_name

func record_match_result(player_won: bool, match_points: int, max_combo: int) -> void:
	total_matches += 1
	points = maxi(0, points + maxi(0, match_points))
	if max_combo > best_combo:
		best_combo = max_combo

	if player_won:
		wins += 1
		current_streak += 1
		if current_streak > highest_streak:
			highest_streak = current_streak
		if selected_stage >= unlocked_stage and unlocked_stage < 4:
			unlocked_stage += 1
			selected_stage = unlocked_stage
	else:
		defeats += 1
		current_streak = 0

	save_data()

func save_all() -> void:
	save_data()

func load_all() -> void:
	load_data()
