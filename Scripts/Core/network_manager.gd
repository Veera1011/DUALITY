extends Node

const GAME_PORT := 7777
const DISCOVERY_PORT := 7778

signal lobby_status(msg: String)
signal room_created(room_code: String)
signal match_ready
signal opponent_disconnected

var is_online_match: bool = false
var is_host: bool = false
var active_room_code: String = ""
var opponent_name: String = "Challenger"
var opponent_fighter: String = "Veyr"
var opponent_weapon: String = "Kinetic Katana"
var opponent_max_hp: float = 100.0

var _udp_broadcaster: PacketPeerUDP = null
var _udp_listener: PacketPeerUDP = null
var _broadcast_timer: float = 0.0
var _searching_code: String = ""
var _quick_match_mode: bool = false
var _search_timeout: float = 0.0

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func _process(delta: float) -> void:
	if is_host and is_online_match and _udp_broadcaster != null:
		_broadcast_timer += delta
		if _broadcast_timer >= 0.8:
			_broadcast_timer = 0.0
			var payload: String = JSON.stringify({"code": active_room_code, "host": SaveManager.player_name})
			_udp_broadcaster.set_dest_address("255.255.255.255", DISCOVERY_PORT)
			_udp_broadcaster.put_packet(payload.to_utf8_buffer())

	if _udp_listener != null and not is_host:
		_search_timeout -= delta
		while _udp_listener.get_available_packet_count() > 0:
			var pkt: PackedByteArray = _udp_listener.get_packet()
			var sender_ip: String = _udp_listener.get_packet_ip()
			var parsed: Variant = JSON.parse_string(pkt.get_string_from_utf8())
			if parsed is Dictionary:
				var d: Dictionary = parsed
				var code: String = str(d.get("code", "")).to_upper()
				if _quick_match_mode or (code != "" and code == _searching_code):
					_stop_discovery()
					_connect_to_host(sender_ip)
					return
		if _search_timeout <= 0.0:
			_stop_discovery()
			if _quick_match_mode:
				# No open room found — create one automatically!
				host_room()
			else:
				lobby_status.emit("Room %s not found nearby. Check the code and retry." % _searching_code)

func host_room() -> String:
	close_connection()
	var peer := ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(GAME_PORT, 1)
	if err != OK:
		lobby_status.emit("Could not start match room. Please retry.")
		return ""
	multiplayer.multiplayer_peer = peer
	is_host = true
	is_online_match = true
	active_room_code = "DUAL-%04d" % (randi() % 9000 + 1000)

	_udp_broadcaster = PacketPeerUDP.new()
	_udp_broadcaster.set_broadcast_enabled(true)
	room_created.emit(active_room_code)
	lobby_status.emit("Room %s active. Waiting for challenger..." % active_room_code)
	return active_room_code

func join_by_code(code: String) -> void:
	close_connection()
	_searching_code = code.strip_edges().to_upper()
	if _searching_code == "":
		lobby_status.emit("Enter a Room Code first.")
		return
	_quick_match_mode = false
	_start_listener("Searching for Room %s..." % _searching_code)

func quick_match() -> void:
	close_connection()
	_searching_code = ""
	_quick_match_mode = true
	_start_listener("Searching for nearby opponents...")

func _start_listener(msg: String) -> void:
	_udp_listener = PacketPeerUDP.new()
	var err: Error = _udp_listener.bind(DISCOVERY_PORT)
	if err != OK:
		_udp_listener = null
		if _quick_match_mode:
			host_room()
		else:
			lobby_status.emit("Discovery busy. Try again in a moment.")
		return
	_search_timeout = 3.5
	lobby_status.emit(msg)

func _connect_to_host(ip: String) -> void:
	var peer := ENetMultiplayerPeer.new()
	var err: Error = peer.create_client(ip, GAME_PORT)
	if err != OK:
		lobby_status.emit("Could not join room. Please retry.")
		return
	multiplayer.multiplayer_peer = peer
	is_host = false
	is_online_match = true
	lobby_status.emit("Joining arena...")

func _stop_discovery() -> void:
	if _udp_broadcaster != null:
		_udp_broadcaster.close()
		_udp_broadcaster = null
	if _udp_listener != null:
		_udp_listener.close()
		_udp_listener = null

func close_connection() -> void:
	_stop_discovery()
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	is_online_match = false
	is_host = false
	active_room_code = ""

func _on_peer_connected(id: int) -> void:
	_stop_discovery()
	lobby_status.emit("Opponent joined! Syncing fighters...")
	var f_data: Dictionary = SaveManager.FIGHTERS.get(SaveManager.selected_fighter, SaveManager.FIGHTERS["Aaren"])
	var a_data: Dictionary = SaveManager.ARMORS.get(SaveManager.selected_armor, SaveManager.ARMORS["Initiate Mantle"])
	var my_hp: float = float(f_data["hp"]) + float(a_data["hp_bonus"])
	_rpc_exchange_profile.rpc_id(id, SaveManager.player_name, SaveManager.selected_fighter, SaveManager.selected_weapon, my_hp)

func _on_connected_to_server() -> void:
	lobby_status.emit("Connected! Preparing arena...")

func _on_connection_failed() -> void:
	is_online_match = false
	lobby_status.emit("Connection failed. Please retry.")

func _on_peer_disconnected(_id: int) -> void:
	if is_online_match:
		is_online_match = false
		opponent_disconnected.emit()
		lobby_status.emit("Opponent left the match.")

func _on_server_disconnected() -> void:
	if is_online_match:
		is_online_match = false
		opponent_disconnected.emit()
		lobby_status.emit("Match host disconnected.")

@rpc("any_peer", "reliable")
func _rpc_exchange_profile(p_name: String, fighter: String, weapon: String, max_hp: float) -> void:
	opponent_name = p_name
	opponent_fighter = fighter if SaveManager.FIGHTERS.has(fighter) else "Veyr"
	opponent_weapon = weapon
	opponent_max_hp = maxf(60.0, max_hp)
	if is_host:
		_rpc_start_pvp_match.rpc()
		match_ready.emit()

@rpc("authority", "reliable")
func _rpc_start_pvp_match() -> void:
	match_ready.emit()
