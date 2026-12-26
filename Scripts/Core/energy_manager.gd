extends Node

const SAVE_PATH := "user://duality_energy.cfg"
const MAX_ENERGY: int = 5
const REFILL_SECONDS: float = 120.0 # 2 minutes per energy point

signal energy_changed(current: int, maximum: int, seconds_to_next: float)
signal out_of_energy

var current_energy: int = MAX_ENERGY
var _recharge_timer: float = 0.0
var _last_timestamp: int = 0
var _emit_accum: float = 0.0

func _ready() -> void:
	load_energy()
	_apply_offline_refill()
	energy_changed.emit(current_energy, MAX_ENERGY, get_seconds_to_next())

func _process(delta: float) -> void:
	if current_energy >= MAX_ENERGY:
		_recharge_timer = 0.0
		return
	_recharge_timer += delta
	_emit_accum += delta
	if _recharge_timer >= REFILL_SECONDS:
		_recharge_timer -= REFILL_SECONDS
		current_energy = mini(MAX_ENERGY, current_energy + 1)
		save_energy()
		_emit_accum = 0.0
		energy_changed.emit(current_energy, MAX_ENERGY, get_seconds_to_next())
	elif _emit_accum >= 0.5:
		_emit_accum = 0.0
		energy_changed.emit(current_energy, MAX_ENERGY, get_seconds_to_next())

func can_start_fight() -> bool:
	return current_energy > 0

func consume_fight_energy(amount: int = 1) -> bool:
	if current_energy < amount:
		out_of_energy.emit()
		return false
	current_energy = maxi(0, current_energy - amount)
	_last_timestamp = int(Time.get_unix_time_from_system())
	save_energy()
	energy_changed.emit(current_energy, MAX_ENERGY, get_seconds_to_next())
	return true

func refill_energy(amount: int = MAX_ENERGY) -> void:
	current_energy = mini(MAX_ENERGY, current_energy + amount)
	if current_energy >= MAX_ENERGY:
		_recharge_timer = 0.0
	save_energy()
	energy_changed.emit(current_energy, MAX_ENERGY, get_seconds_to_next())

func get_seconds_to_next() -> float:
	if current_energy >= MAX_ENERGY:
		return 0.0
	return maxf(0.0, REFILL_SECONDS - _recharge_timer)

func format_refill_time() -> String:
	if current_energy >= MAX_ENERGY:
		return "FULL"
	var sec: int = int(ceil(get_seconds_to_next()))
	return "%02d:%02d" % [sec / 60, sec % 60]

func _apply_offline_refill() -> void:
	if current_energy >= MAX_ENERGY or _last_timestamp <= 0:
		return
	var now: int = int(Time.get_unix_time_from_system())
	var elapsed: float = maxf(0.0, float(now - _last_timestamp))
	var total_sec: float = _recharge_timer + elapsed
	var gained: int = int(floor(total_sec / REFILL_SECONDS))
	if gained > 0:
		current_energy = mini(MAX_ENERGY, current_energy + gained)
		_recharge_timer = fmod(total_sec, REFILL_SECONDS) if current_energy < MAX_ENERGY else 0.0
	else:
		_recharge_timer = total_sec

func save_energy() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("energy", "current", current_energy)
	cfg.set_value("energy", "timer", _recharge_timer)
	cfg.set_value("energy", "timestamp", int(Time.get_unix_time_from_system()))
	cfg.save(SAVE_PATH)

func load_energy() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		current_energy = MAX_ENERGY
		_recharge_timer = 0.0
		_last_timestamp = int(Time.get_unix_time_from_system())
		return
	current_energy = clampi(int(cfg.get_value("energy", "current", MAX_ENERGY)), 0, MAX_ENERGY)
	_recharge_timer = maxf(0.0, float(cfg.get_value("energy", "timer", 0.0)))
	_last_timestamp = int(cfg.get_value("energy", "timestamp", int(Time.get_unix_time_from_system())))
