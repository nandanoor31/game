extends Node
## Main bareng lewat satu WiFi atau hotspot. HP pembuat ruang yang menghitung balapan.

signal room_found(ip: String)
signal friend_changed(here: bool)
signal failed(reason: String)
signal begin(bots: int, golds: Array, map: int, layout: int, kind: int)
signal got_state(data: Array)
signal got_events(events: Array, taken: Array)
signal got_input(kind: String, value: float)

const PORT := 47621
const FIND_PORT := 47622
const VERSION := 10

var is_host := false
var friend := 0             # nomor sambungan teman, 0 = belum ada
var friend_look: Array = ["", "", ""]   # warna, topi, ban milik teman
var udp: PacketPeerUDP
var searching := false
var clock := 0.0


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer)
	multiplayer.peer_disconnected.connect(_on_gone)
	multiplayer.connection_failed.connect(func():
		close()
		failed.emit("Tidak bisa tersambung. Pastikan satu WiFi."))
	multiplayer.server_disconnected.connect(func():
		close()
		failed.emit("Sambungan ke teman terputus."))


func active() -> bool:
	return is_host or friend != 0


func host() -> bool:
	close()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(PORT, 1) != OK:
		return false
	multiplayer.multiplayer_peer = peer
	is_host = true
	udp = PacketPeerUDP.new()
	udp.bind(FIND_PORT)
	udp.set_broadcast_enabled(true)
	return true


func join(ip: String) -> bool:
	close()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(ip.strip_edges(), PORT) != OK:
		return false
	multiplayer.multiplayer_peer = peer
	return true


## Mencari ruang di jaringan yang sama.
func search() -> void:
	close()
	udp = PacketPeerUDP.new()
	udp.bind(0)
	udp.set_broadcast_enabled(true)
	searching = true
	clock = 0.0


func close() -> void:
	is_host = false
	friend = 0
	searching = false
	if udp:
		udp.close()
		udp = null
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()


static func my_ips() -> Array[String]:
	var out: Array[String] = []
	for ip in IP.get_local_addresses():
		if ip.begins_with("192.168.") or ip.begins_with("10.") or (ip.begins_with("172.") and int(ip.get_slice(".", 1)) in range(16, 32)):
			out.append(ip)
	return out


func _process(delta: float) -> void:
	if udp == null:
		return
	if searching:
		clock -= delta
		if clock <= 0.0:
			clock = 1.0
			var targets := ["255.255.255.255"]
			for ip in my_ips():
				targets.append(ip.substr(0, ip.rfind(".")) + ".255")
			for t in targets:
				udp.set_dest_address(t, FIND_PORT)
				udp.put_packet("BERANG?".to_utf8_buffer())
	while udp.get_available_packet_count() > 0:
		var text := udp.get_packet().get_string_from_utf8()
		var ip := udp.get_packet_ip()
		var port := udp.get_packet_port()
		if is_host and text == "BERANG?" and friend == 0:
			udp.set_dest_address(ip, port)
			udp.put_packet("BERANG!".to_utf8_buffer())
		elif searching and text == "BERANG!":
			room_found.emit(ip)


func _on_peer(id: int) -> void:
	if not is_host:
		friend = id
		searching = false
		_hello.rpc_id(1, VERSION, get_meta("look", ["", "", ""]))


func _on_gone(id: int) -> void:
	if is_host and id == friend:
		friend = 0
		friend_changed.emit(false)


@rpc("any_peer", "reliable")
func _hello(version: int, look: Variant) -> void:
	var id := multiplayer.get_remote_sender_id()
	if version != VERSION:
		_refuse.rpc_id(id)
		return
	friend = id
	friend_look = look if look is Array and look.size() == 3 else ["", "", ""]
	_welcome.rpc_id(id)
	friend_changed.emit(true)


@rpc("authority", "reliable")
func _welcome() -> void:
	friend_changed.emit(true)


@rpc("authority", "reliable")
func _refuse() -> void:
	close()
	failed.emit("Versi game beda. Samakan dulu di kedua HP.")


func start_game(bots: int, golds: Array, map: int, layout: int, kind: int) -> void:
	_begin.rpc_id(friend, bots, golds, map, layout, kind)


@rpc("authority", "reliable")
func _begin(bots: int, golds: Array, map: int, layout: int, kind: int) -> void:
	begin.emit(bots, golds, map, layout, kind)


func send_state(data: Array) -> void:
	if friend != 0:
		_state.rpc_id(friend, data)


@rpc("authority", "unreliable_ordered", "call_remote", 1)
func _state(data: Array) -> void:
	got_state.emit(data)


func send_events(events: Array, taken: Array) -> void:
	if friend != 0:
		_events.rpc_id(friend, events, taken)


@rpc("authority", "reliable")
func _events(events: Array, taken: Array) -> void:
	got_events.emit(events, taken)


func send_input(kind: String, value: float) -> void:
	if friend != 0:
		_input_from_friend.rpc_id(1, kind, value)


@rpc("any_peer", "reliable")
func _input_from_friend(kind: String, value: float) -> void:
	if is_host and multiplayer.get_remote_sender_id() == friend:
		got_input.emit(kind, value)
