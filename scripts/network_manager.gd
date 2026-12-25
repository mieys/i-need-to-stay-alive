extends Node
const Loc := preload("res://scripts/localization.gd")

const VampirMathScript := preload("res://scripts/vampir_math.gd")
const EventSfx := preload("res://scripts/event_sfx.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const HitchLogScript := preload("res://scripts/hitch_log.gd")
const AudioBuses := preload("res://scripts/audio_buses.gd")
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")
const GoldRewardFx := preload("res://scripts/gold_reward_fx.gd")
const KillGold := preload("res://scripts/kill_gold.gd")
const HadimeMathScript := preload("res://scripts/hadime_math.gd")
const PembeWallScript := preload("res://scripts/pembe_wall.gd")
const CadiMathScript := preload("res://scripts/cadi_math.gd")
const AssasinUltFxScript := preload("res://scripts/assasin_ult_fx.gd")
const EvoAreaScript := preload("res://scripts/evo_area.gd")
const PixelDrawScript := preload("res://scripts/pixel_draw.gd")
const EnchantFxScript := preload("res://scripts/enchant_fx.gd")
const SpiritualSkillsScript := preload("res://scripts/spiritual_skills.gd")


signal lobby_updated
signal connection_status_changed(status_text: String)
signal game_started
signal server_disconnected
signal host_left_game
signal player_left_game(player_name: String, peer_id: int)
signal game_over_synced
signal became_host
signal peer_needs_game_catchup(peer_id: int)

var is_multiplayer_active: bool = false
var offline_root: Node = null


func net_active(n: Node) -> bool:
	if not is_multiplayer_active:
		return false
	if offline_root == null or n == null or not n.is_inside_tree() or not is_instance_valid(offline_root):
		return true
	return n != offline_root and not offline_root.is_ancestor_of(n)


func net_active_scene() -> bool:
	var t: SceneTree = get_tree()
	return net_active(t.current_scene if t != null else null)
var room_code: String = ""
var is_host: bool = false
var local_player_name: String = "Oyuncu"
var local_char_id: int = 1

const PLAYER_NAME_CONFIG_PATH := "user://player_settings.cfg"
const SecurityGuardScript := preload("res://scripts/security/security_guard.gd")

func _save_local_player_name() -> void:
	if SecurityGuardScript.dev_env("LILSLAYERS_UID") != "":
		return
	var config := ConfigFile.new()
	config.set_value("player", "name", local_player_name)
	config.save(PLAYER_NAME_CONFIG_PATH)


const PLAYER_IDENTITY_PATH := "user://player_identity.cfg"
var local_player_uid: String = ""
var _local_player_secret: String = ""
var _uid_verifier: Dictionary = {}


func _load_or_create_player_uid() -> void:
	var env_uid: String = SecurityGuardScript.dev_env("LILSLAYERS_UID")
	if env_uid != "":
		local_player_uid = env_uid
		_local_player_secret = "dev|" + env_uid
		return
	var config := ConfigFile.new()
	var dirty: bool = false
	if config.load(PLAYER_IDENTITY_PATH) == OK:
		local_player_uid = str(config.get_value("player", "uid", ""))
		_local_player_secret = str(config.get_value("player", "secret", ""))
	var crypto := Crypto.new()
	if local_player_uid == "":
		local_player_uid = crypto.generate_random_bytes(12).hex_encode()
		config.set_value("player", "uid", local_player_uid)
		dirty = true
	if _local_player_secret == "":
		_local_player_secret = crypto.generate_random_bytes(24).hex_encode()
		config.set_value("player", "secret", _local_player_secret)
		dirty = true
	if dirty:
		config.save(PLAYER_IDENTITY_PATH)


func local_player_proof() -> String:
	return ("proof|" + _local_player_secret).sha256_text()


static func identity_proof_ok(proof: String, expected_verifier: String) -> bool:
	if proof.length() != 64 or not proof.is_valid_hex_number(false):
		return false
	return expected_verifier == "" or proof.sha256_text() == expected_verifier


func _expected_verifier(uid: String) -> String:
	if uid == local_player_uid:
		return local_player_proof().sha256_text()
	return str(_uid_verifier.get(uid, ""))


func _load_saved_player_name() -> void:
	var config := ConfigFile.new()
	if config.load(PLAYER_NAME_CONFIG_PATH) == OK:
		var saved: String = str(config.get_value("player", "name", "")).strip_edges()
		if not saved.is_empty():
			local_player_name = saved

var lobby_players: Dictionary = {}

var _loading_done: Dictionary = {}

var _peer: MultiplayerPeer = null

const MAX_PLAYERS := 8

const ROOM_MIN_PLAYERS := 2
const LOBBY_PROTOCOL := "lobi-79"
const AUTH_TIMEOUT_MS := 10000

const CH_COMBAT := 1
const CH_ENEMY_FX := 2
const CH_STATE := 3
const PHASE_ROOM := "room"
const PHASE_SELECT := "select"
const REJECT_PASSWORD_NEEDED := 1
const REJECT_PASSWORD_WRONG := 2
const REJECT_FULL := 3
const REJECT_KICKED := 4
const REJECT_VERSION := 5
const REJECT_IDENTITY := 6

signal room_entered
signal room_join_rejected(code: int, message: String)
signal lobby_phase_changed(phase: String)

var room_name: String = ""
var room_password: String = ""
var room_max_players: int = MAX_PLAYERS
var join_password: String = ""
var lobby_phase: String = PHASE_ROOM
var last_status_message: String = ""
var lobby_chat_log: Array = []
const LOBBY_CHAT_KEEP := 50
var _auth_nonce: Dictionary = {}
var _admitted: Dictionary = {}
var _kicked_uids: Dictionary = {}
var _auth_deadline_msec: int = 0
var _rejected_message: String = ""


func configure_room(p_name: String, password: String, max_players: int, map_id: String = "") -> void:
	room_name = p_name.strip_edges().replace("|", " ").left(32)
	room_password = password
	room_max_players = clampi(max_players, ROOM_MIN_PLAYERS, MAX_PLAYERS)
	if map_id != "":
		GameManager.selected_map = map_id if MapProfilesScript.has_profile(map_id) else MapProfilesScript.DEFAULT_ID


func _default_room_name() -> String:
	return Loc.t("%s odası") % local_player_name


func _room_has_space() -> bool:
	return lobby_players.size() < room_max_players


static func password_proof(nonce: String, password: String) -> String:
	return "" if password.is_empty() else (nonce + password).sha256_text()


static func build_key() -> String:
	return "%s/%d" % [LOBBY_PROTOCOL, BalanceLogScript.BALANCE_REV]


func _begin_hosted_room() -> void:
	if room_name.is_empty():
		room_name = _default_room_name()
	lobby_phase = PHASE_SELECT
	_admitted.clear()
	_auth_nonce.clear()
	_kicked_uids.clear()


func _on_chat_for_lobby_log(_peer_id: int, player_name: String, text: String) -> void:
	lobby_chat_log.append({"name": player_name, "text": text})
	while lobby_chat_log.size() > LOBBY_CHAT_KEEP:
		lobby_chat_log.pop_front()


func _begin_peer_auth(peer_id: int) -> void:
	var nonce: String = Crypto.new().generate_random_bytes(16).hex_encode()
	_auth_nonce[peer_id] = {"nonce": nonce, "deadline": Time.get_ticks_msec() + AUTH_TIMEOUT_MS}
	_rpc_auth_challenge.rpc_id(peer_id, nonce, not room_password.is_empty())


@rpc("any_peer", "reliable")
func _rpc_auth_challenge(nonce: String, _locked: bool) -> void:
	if is_host or not _from_host():
		return
	_rpc_auth_response.rpc_id(_host_peer_id(), password_proof(nonce, join_password), build_key(), local_player_uid)


@rpc("any_peer", "reliable")
func _rpc_auth_response(proof: String, protocol: String, uid: String) -> void:
	if not is_host:
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if not _auth_nonce.has(sender_id):
		return
	var nonce: String = str(_auth_nonce[sender_id]["nonce"])
	_auth_nonce.erase(sender_id)
	var code: int = 0
	if protocol != build_key():
		_net_log("sürüm farkı: peer %d, host %s, istemci %s" % [sender_id, build_key(), protocol.left(32)])
		code = REJECT_VERSION
	elif _kicked_uids.has(uid):
		code = REJECT_KICKED
	elif not room_password.is_empty() and proof != password_proof(nonce, room_password):
		code = REJECT_PASSWORD_NEEDED if proof.is_empty() else REJECT_PASSWORD_WRONG
	elif not _room_has_space():
		code = REJECT_FULL
	if code != 0:
		_reject_peer(sender_id, code)
		return
	_admitted[sender_id] = true
	_rpc_auth_accepted.rpc_id(sender_id, room_name, room_max_players, not room_password.is_empty(), lobby_phase)
	var my_info: Dictionary = lobby_players.get(multiplayer.get_unique_id(), {"name": local_player_name, "char_id": local_char_id})
	_rpc_sync_player_info.rpc_id(sender_id, my_info["name"], my_info["char_id"], true)
	_rpc_sync_player_loadout.rpc_id(sender_id, GameManager.selected_start_weapon, GameManager.selected_spiritual, _local_pet())


static func reject_message(code: int) -> String:
	match code:
		REJECT_PASSWORD_NEEDED:
			return "Bu oda şifreli. Şifreyi girip tekrar dene."
		REJECT_PASSWORD_WRONG:
			return "Şifre yanlış. Tekrar dene."
		REJECT_FULL:
			return "Oda dolu."
		REJECT_KICKED:
			return "Host seni bu odadan çıkardı."
		REJECT_VERSION:
			return "Oyun sürümleriniz farklı. İkiniz de en yeni sürümü kurun."
		REJECT_IDENTITY:
			return "Kimlik doğrulanamadı."
	return "Odaya girilemedi."


func _reject_peer(peer_id: int, code: int) -> void:
	_net_log("odaya alınmadı: peer %d, kod %d (%s)" % [peer_id, code, reject_message(code)])
	_rpc_auth_rejected.rpc_id(peer_id, code, reject_message(code))
	_disconnect_peer_later(peer_id)


func _disconnect_peer_later(peer_id: int) -> void:
	await get_tree().create_timer(0.6).timeout
	if is_host and _peer != null and multiplayer.get_peers().has(peer_id):
		_peer.disconnect_peer(peer_id)


@rpc("any_peer", "reliable")
func _rpc_auth_rejected(code: int, message: String) -> void:
	if is_host or not _from_host():
		return
	_auth_deadline_msec = 0
	_rejected_message = message
	connection_status_changed.emit(message)
	room_join_rejected.emit(code, message)


@rpc("any_peer", "reliable")
func _rpc_auth_accepted(p_room_name: String, p_max: int, _locked: bool, phase: String) -> void:
	if is_host or not _from_host():
		return
	_auth_deadline_msec = 0
	room_name = p_room_name
	room_max_players = clampi(p_max, ROOM_MIN_PLAYERS, MAX_PLAYERS)
	room_password = join_password
	lobby_phase = phase if phase in [PHASE_ROOM, PHASE_SELECT] else PHASE_ROOM
	_complete_admission()
	room_entered.emit()


func pending_join_count() -> int:
	if not is_host or not is_multiplayer_active:
		return 0
	return _auth_nonce.size()


func _from_unadmitted_peer() -> bool:
	if not is_host or not is_multiplayer_active:
		return false
	var sender: int = multiplayer.get_remote_sender_id()
	return sender > 1 and not _admitted.has(sender)


func kick_player(peer_id: int) -> void:
	if not is_host or peer_id == multiplayer.get_unique_id() or not lobby_players.has(peer_id):
		return
	var uid: String = str(_peer_uid.get(peer_id, ""))
	if uid != "":
		_kicked_uids[uid] = true
	_reject_peer(peer_id, REJECT_KICKED)


func set_lobby_phase(phase: String) -> void:
	if not is_host or not is_multiplayer_active or not (phase in [PHASE_ROOM, PHASE_SELECT]):
		return
	_rpc_set_lobby_phase.rpc(phase)


@rpc("any_peer", "call_local", "reliable")
func _rpc_set_lobby_phase(phase: String) -> void:
	if not _from_host() or not (phase in [PHASE_ROOM, PHASE_SELECT]):
		return
	lobby_phase = phase
	for pid in lobby_players.keys():
		lobby_players[pid]["is_ready"] = (int(pid) == _host_peer_id())
	lobby_updated.emit()
	lobby_phase_changed.emit(phase)


func _process_room_auth() -> void:
	var now: int = Time.get_ticks_msec()
	if is_host and not _auth_nonce.is_empty():
		for pid in _auth_nonce.keys():
			if now > int(_auth_nonce[pid]["deadline"]):
				_auth_nonce.erase(pid)
				if _peer != null and multiplayer.get_peers().has(int(pid)):
					_peer.disconnect_peer(int(pid))
	if not is_host and _auth_deadline_msec > 0 and now > _auth_deadline_msec:
		_auth_deadline_msec = 0
		_clear_peer_state()
		connection_status_changed.emit("Oda cevap vermedi (sürüm farkı olabilir). Listeyi yenileyip tekrar dene.")
		server_disconnected.emit()

var _host_peer: int = 0

var _last_broadcast_at: Dictionary = {}

const THROTTLE_SWEEP_INTERVAL := 30.0
const THROTTLE_STALE_MS := 15000
var _throttle_sweep_timer: float = 0.0

func _sweep_stale_throttle_keys() -> void:
	if _last_broadcast_at.is_empty():
		return
	var now: int = Time.get_ticks_msec()
	var stale_keys: Array = []
	for key in _last_broadcast_at.keys():
		if now - int(_last_broadcast_at[key]) > THROTTLE_STALE_MS:
			stale_keys.append(key)
	for key in stale_keys:
		_last_broadcast_at.erase(key)

func should_throttle(key: String, min_interval_sec: float) -> bool:
	var now: int = Time.get_ticks_msec()
	var last: int = _last_broadcast_at.get(key, 0)
	if now - last < int(min_interval_sec * 1000.0):
		return true
	_last_broadcast_at[key] = now
	return false


var _pending_xp_sync: bool = false
var _xp_sync_timer: float = 0.0
const XP_SYNC_INTERVAL := 0.08
var _pending_removed_drops: Array = []
var _drop_remove_timer: float = 0.0
const DROP_REMOVE_INTERVAL := 0.05

func _ready() -> void:
	_load_saved_player_name()
	_load_or_create_player_uid()
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	lobby_updated.connect(_sync_online_lobby_state)
	connection_status_changed.connect(func(t: String) -> void: last_status_message = t)
	chat_message_received.connect(_on_chat_for_lobby_log)
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	update_level_up_timer(delta)
	update_chest_countdown(delta)
	update_mini_shop_timer(delta)
	update_restart_vote_timer(delta)
	update_surrender_vote_timer(delta)
	update_soul_path_timer(delta)
	update_world_map_vote_timer(delta)

	_throttle_sweep_timer += delta
	if _throttle_sweep_timer >= THROTTLE_SWEEP_INTERVAL:
		_throttle_sweep_timer = 0.0
		_sweep_stale_throttle_keys()

	if is_multiplayer_active and is_host:
		_process_batched_syncs(delta)
		_dot_credit_timer += delta
		if _dot_credit_timer >= DOT_CREDIT_INTERVAL:
			_dot_credit_timer = 0.0
			flush_dot_credit()
	elif not _dot_credit.is_empty():
		_dot_credit.clear()
	_process_team_gold(delta)
	_process_online_session()
	_process_room_auth()
	_process_host_heartbeat(delta)
	_process_link_quality(delta)
	_process_silence_log(Time.get_ticks_msec())
	_process_migration()

	if _discovery_send_peer != null:
		_discovery_beacon_timer += delta
		if _discovery_beacon_timer >= DISCOVERY_BEACON_INTERVAL:
			_discovery_beacon_timer = 0.0
			_send_lan_beacon()
	_poll_lan_discovery()


func host_lan(port: int = 7777, player_name: String = "Oyuncu", char_id: int = 1) -> bool:
	disconnect_from_room(false)
	is_multiplayer_active = true
	_set_local_identity(player_name, char_id)
	is_host = true
	_host_peer = 1
	var detected_ip: String = get_local_lan_ip()
	room_code = "%s:%d" % [detected_ip, port] if detected_ip != "" else "LAN:%d" % port

	var peer := ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(port, MAX_PLAYERS)
	if err != OK:
		is_multiplayer_active = false
		connection_status_changed.emit(Loc.t("LAN Sunucu başlatılamadı: %s") % error_string(err))
		return false

	_peer = peer
	multiplayer.multiplayer_peer = _peer

	lobby_players[1] = {
		"name": local_player_name,
		"char_id": local_char_id,
		"is_ready": true,
		"is_host": true,
		"weapon": GameManager.selected_start_weapon,
		"spirit": GameManager.selected_spiritual,
		"pet": _local_pet(),
	}

	_begin_hosted_room()
	connection_status_changed.emit(Loc.t("LAN Sunucu Kuruldu! Port: %d") % port)
	lobby_updated.emit()
	stop_lan_discovery_listen()
	_start_lan_beacon(port)
	room_entered.emit()
	return true


func join_lan(ip: String = "127.0.0.1", port: int = 7777, player_name: String = "Oyuncu", char_id: int = 1) -> bool:
	disconnect_from_room(false)
	is_multiplayer_active = true
	_set_local_identity(player_name, char_id)
	is_host = false
	_host_peer = 1
	room_code = "%s:%d" % [ip, port]
	_rejected_message = ""

	var peer := ENetMultiplayerPeer.new()
	var err: Error = peer.create_client(ip, port)
	if err != OK:
		is_multiplayer_active = false
		connection_status_changed.emit(Loc.t("LAN Sunucuya bağlanılamadı: %s") % error_string(err))
		return false

	_peer = peer
	multiplayer.multiplayer_peer = _peer
	connection_status_changed.emit(Loc.t("LAN Sunucuya bağlanılıyor (%s:%d)...") % [ip, port])
	stop_lan_discovery_listen()
	return true


const FragmentPeerScript := preload("res://scripts/net/fragment_peer.gd")
## Epic P2P el sıkışması bazen yarıda kalıyor (bağlantı kuruluyor ama oyun tarafı hiç CONNECTED olmuyor); yeni bir
## istemciyle tekrar denemek hemen giriyor. Her eleman bir denemenin süresi.
const ONLINE_CONNECT_TRY_MS: Array[int] = [8000, 8000, 12000]
const ONLINE_RETRY_PAUSE_MS := 1000

var is_online_session: bool = false
var _online_attempt: int = 0
var _online_connect_deadline_msec: int = 0
var _online_join_host_id: String = ""
var _online_join_host_name: String = ""
var _online_join_try: int = 0
var _online_retry_at_msec: int = 0


func is_online_available() -> bool:
	return EosOnline.is_configured()


func host_online(player_name: String = "Oyuncu", char_id: int = 1) -> void:
	HitchLogScript.mark("host_online_basladi")
	disconnect_from_room(false)
	_online_attempt += 1
	var attempt: int = _online_attempt
	_set_local_identity(player_name, char_id)
	connection_status_changed.emit("Epic'e bağlanılıyor...")
	var err: String = await EosOnline.ensure_ready_async(local_player_name)
	HitchLogScript.mark("eos_hazir")
	if attempt != _online_attempt:
		return
	if not err.is_empty():
		connection_status_changed.emit(err)
		return
	var eos_peer := EOSGMultiplayerPeer.new()
	if eos_peer.create_server(EosOnline.SOCKET_ID) != OK:
		connection_status_changed.emit("İnternet odası kurulamadı (Epic P2P).")
		return
	connection_status_changed.emit("İnternet odası ilan ediliyor...")
	if room_name.is_empty():
		room_name = _default_room_name()
	var listed: bool = await EosOnline.host_lobby_async(local_player_name, room_max_players, room_name, not room_password.is_empty(), GameManager.selected_map)
	if attempt != _online_attempt:
		eos_peer.close()
		EosOnline.close_lobby_async()
		return
	if not listed:
		eos_peer.close()
		connection_status_changed.emit("Epic oda ilanı oluşturulamadı.")
		return

	HitchLogScript.mark("eos_ilan_tamam")
	is_multiplayer_active = true
	is_online_session = true
	is_host = true
	_host_peer = 1
	room_code = Loc.t("İnternet (Epic) - %s") % local_player_name
	_peer = _wrap_eos_peer(eos_peer)
	multiplayer.multiplayer_peer = _peer
	lobby_players[1] = {
		"name": local_player_name,
		"char_id": local_char_id,
		"is_ready": true,
		"is_host": true,
		"weapon": GameManager.selected_start_weapon,
		"spirit": GameManager.selected_spiritual,
		"pet": _local_pet(),
	}
	stop_lan_discovery_listen()
	_begin_hosted_room()
	HitchLogScript.mark("oda_kuruldu_room_entered")
	connection_status_changed.emit("İnternet odası kuruldu! Arkadaşların listede görüp katılabilir.")
	lobby_updated.emit()
	room_entered.emit()


func join_online(host_id: String, host_name: String, player_name: String = "Oyuncu", char_id: int = 1) -> void:
	disconnect_from_room(false)
	_online_attempt += 1
	var attempt: int = _online_attempt
	_set_local_identity(player_name, char_id)
	connection_status_changed.emit("Epic'e bağlanılıyor...")
	var err: String = await EosOnline.ensure_ready_async(local_player_name)
	if attempt != _online_attempt:
		return
	if not err.is_empty():
		connection_status_changed.emit(err)
		return
	_online_join_host_id = host_id
	_online_join_host_name = host_name
	_online_join_try = 0
	_rejected_message = ""
	if not _open_online_client():
		connection_status_changed.emit("Odaya bağlanılamadı (Epic P2P).")
		return
	stop_lan_discovery_listen()
	connection_status_changed.emit(Loc.t("%s odasına bağlanılıyor...") % host_name)


func _open_online_client() -> bool:
	var eos_peer := EOSGMultiplayerPeer.new()
	if eos_peer.create_client(EosOnline.SOCKET_ID, _online_join_host_id) != OK:
		return false
	is_multiplayer_active = true
	is_online_session = true
	is_host = false
	_host_peer = 1
	room_code = Loc.t("İnternet (Epic) - %s") % _online_join_host_name
	_peer = _wrap_eos_peer(eos_peer)
	multiplayer.multiplayer_peer = _peer
	_online_connect_deadline_msec = Time.get_ticks_msec() + ONLINE_CONNECT_TRY_MS[_online_join_try]
	return true


## Cevapsız denemeyi kapatır; oturum (is_multiplayer_active) açık kalır ki "katılınıyor" katmanı kapanmasın.
func _schedule_online_retry() -> void:
	_net_log("katılma denemesi %d/%d cevapsız, yeniden deneniyor" % [_online_join_try + 1, ONLINE_CONNECT_TRY_MS.size()])
	var old_peer: MultiplayerPeer = _peer
	_peer = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	old_peer.close()
	_online_retry_at_msec = Time.get_ticks_msec() + ONLINE_RETRY_PAUSE_MS
	connection_status_changed.emit(Loc.t("%s odasına bağlanılıyor...") % _online_join_host_name
		+ " (%d/%d)" % [_online_join_try + 2, ONLINE_CONNECT_TRY_MS.size()])


func _set_local_identity(player_name: String, char_id: int) -> void:
	local_player_name = player_name.strip_edges()
	if local_player_name.is_empty():
		local_player_name = "Oyuncu"
	_save_local_player_name()
	local_char_id = char_id


func _process_online_session() -> void:
	if not is_online_session or not _migration.is_empty():
		return
	if _online_retry_at_msec > 0:
		if Time.get_ticks_msec() < _online_retry_at_msec:
			return
		_online_retry_at_msec = 0
		_online_join_try += 1
		if not _open_online_client():
			_clear_peer_state()
			connection_status_changed.emit("Odaya bağlanılamadı (Epic P2P).")
		return
	if _peer == null:
		return
	if not is_host and _online_connect_deadline_msec > 0:
		if _peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			_online_connect_deadline_msec = 0
		elif Time.get_ticks_msec() > _online_connect_deadline_msec:
			_online_connect_deadline_msec = 0
			if _online_join_try + 1 < ONLINE_CONNECT_TRY_MS.size():
				_schedule_online_retry()
				return
			_net_log("katılma zaman aşımı: %d deneme de cevapsız" % ONLINE_CONNECT_TRY_MS.size())
			_clear_peer_state()
			connection_status_changed.emit("Odaya bağlanılamadı (zaman aşımı). Oda kapanmış olabilir, listeyi yenile.")


func _sync_online_lobby_state() -> void:
	if is_online_session and is_host:
		EosOnline.set_lobby_state(lobby_players.size(), _is_game_in_progress)


const DISCOVERY_PORT := 7778
const DISCOVERY_MAGIC := "INSA_LAN_v2"
const DISCOVERY_BEACON_INTERVAL := 1.0
const DISCOVERY_STALE_SEC := 4.0

signal lan_games_updated

var _discovery_send_peer: PacketPeerUDP = null
var _discovery_beacon_timer: float = 0.0
var _discovery_hosting_port: int = 0

var _discovery_listen_peer: PacketPeerUDP = null
var _discovery_listening: bool = false
var _discovered_games: Dictionary = {}


static func get_local_lan_ip() -> String:
	for addr in IP.get_local_addresses():
		if _is_private_lan_ipv4(addr):
			return addr
	return ""


static func _is_private_lan_ipv4(ip: String) -> bool:
	if ip.count(".") != 3:
		return false
	if ip.begins_with("192.168.") or ip.begins_with("10."):
		return true
	if ip.begins_with("172."):
		var parts: PackedStringArray = ip.split(".")
		if parts.size() == 4 and parts[1].is_valid_int():
			var second: int = int(parts[1])
			return second >= 16 and second <= 31
	return false


func _start_lan_beacon(port: int) -> void:
	_discovery_hosting_port = port
	_discovery_beacon_timer = 0.0
	var peer := PacketPeerUDP.new()
	peer.set_broadcast_enabled(true)
	_discovery_send_peer = peer
	_send_lan_beacon()


func _stop_lan_beacon() -> void:
	_discovery_send_peer = null
	_discovery_hosting_port = 0


func _send_lan_beacon() -> void:
	if _discovery_send_peer == null:
		return
	var safe_name: String = local_player_name.replace("|", " ")
	var payload: PackedByteArray = ("%s|%s|%d|%s|%d|%d|%d|%d|%s" % [DISCOVERY_MAGIC, safe_name, _discovery_hosting_port, room_name.replace("|", " "),
		maxi(1, lobby_players.size()), room_max_players, 1 if not room_password.is_empty() else 0, 1 if _is_game_in_progress else 0,
		GameManager.selected_map]).to_utf8_buffer()
	var peer: PacketPeerUDP = _discovery_send_peer
	peer.set_dest_address("255.255.255.255", DISCOVERY_PORT)
	peer.put_packet(payload)
	var subnet_bcast: String = _guess_subnet_broadcast(get_local_lan_ip())
	if subnet_bcast != "":
		peer.set_dest_address(subnet_bcast, DISCOVERY_PORT)
		peer.put_packet(payload)


static func _guess_subnet_broadcast(local_ip: String) -> String:
	if local_ip == "" or local_ip.count(".") != 3:
		return ""
	var parts: PackedStringArray = local_ip.split(".")
	return "%s.%s.%s.255" % [parts[0], parts[1], parts[2]]


func start_lan_discovery_listen() -> void:
	if _discovery_listening:
		return
	var peer := PacketPeerUDP.new()
	var err: Error = peer.bind(DISCOVERY_PORT)
	if err != OK:
		return
	_discovery_listen_peer = peer
	_discovery_listening = true
	_discovered_games.clear()


func stop_lan_discovery_listen() -> void:
	_discovery_listen_peer = null
	_discovery_listening = false
	_discovered_games.clear()


func get_discovered_lan_games() -> Array:
	var out: Array = _discovered_games.values()
	out.sort_custom(func(a, b): return String(a["name"]) < String(b["name"]))
	return out


func _poll_lan_discovery() -> void:
	if not _discovery_listening or _discovery_listen_peer == null:
		return
	var peer: PacketPeerUDP = _discovery_listen_peer
	var changed: bool = false
	while peer.get_available_packet_count() > 0:
		var buf: PackedByteArray = peer.get_packet()
		var parts: PackedStringArray = buf.get_string_from_utf8().split("|")
		if parts.size() >= 8 and parts[0] == DISCOVERY_MAGIC and parts[2].is_valid_int():
			var ip: String = peer.get_packet_ip()
			var g_port: int = int(parts[2])
			var key: String = "%s:%d" % [ip, g_port]
			_discovered_games[key] = {"ip": ip, "port": g_port, "name": parts[1], "room_name": parts[3], "players": int(parts[4]),
				"max_players": int(parts[5]), "locked": parts[6] == "1", "in_game": parts[7] == "1", "last_seen_msec": Time.get_ticks_msec(),
				"map": parts[8] if parts.size() > 8 else MapProfilesScript.DEFAULT_ID}
			changed = true
	var now: int = Time.get_ticks_msec()
	for key in _discovered_games.keys():
		if now - int(_discovered_games[key]["last_seen_msec"]) > int(DISCOVERY_STALE_SEC * 1000.0):
			_discovered_games.erase(key)
			changed = true
	if changed:
		lan_games_updated.emit()


func disconnect_from_room(show_status: bool = true) -> void:
	_clear_peer_state()
	if show_status:
		connection_status_changed.emit("Bağlantı kesildi.")


func _clear_peer_state() -> void:
	_net_log("_clear_peer_state (oturum kapanıyor / tek oyunculuya dönüş) çağıran: %s" % str(get_stack().slice(1, 4)))
	_link.reset()
	_soul_path_reset()
	world_map_open = false
	_world_map_reset_votes()
	if _peer:
		_peer.close()
		_peer = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	is_multiplayer_active = false
	_online_attempt += 1
	_online_connect_deadline_msec = 0
	_online_retry_at_msec = 0
	if is_online_session:
		EosOnline.close_lobby_async()
	is_online_session = false
	is_host = false
	_host_peer = 0
	room_code = ""
	lobby_players.clear()
	_last_broadcast_at.clear()
	_pending_xp_sync = false
	_xp_sync_timer = 0.0
	_pending_removed_drops.clear()
	_drop_remove_timer = 0.0
	chest_busy_peers.clear()
	_chest_turn_last_peer = 0
	level_up_busy_peers.clear()
	level_up_timer_active = false
	chest_countdown_active = false
	_flow_clock_carry = false
	_is_game_in_progress = false
	_is_rejoining_midgame = false
	_peer_uid.clear()
	_uid_verifier.clear()
	_peer_addr.clear()
	_peer_eos.clear()
	_roster_order.clear()
	_migration_roster = []
	_migration_known_uids = []
	_migration_known_ver = {}
	host_handover = {}
	migration_handover = {}
	_last_atmosphere_state = {}
	_migration = {}
	_game_roster_uids.clear()
	_game_peers.clear()
	_main_ready_peers.clear()
	_ready_roster = []
	_ready_roster_known = false
	_rejoin_snapshots.clear()
	_left_chars.clear()
	_clear_life_states()
	_join_blocked_by_game = false
	_denied_by_game = false
	_pending_rejoin = {}
	_admitted.clear()
	_auth_nonce.clear()
	_kicked_uids.clear()
	_auth_deadline_msec = 0
	_rejected_message = ""
	lobby_phase = PHASE_ROOM
	lobby_chat_log.clear()
	restart_vote_pending = false
	restart_vote_responses.clear()
	_restart_vote_timer = 0.0
	mini_shop_pending_peers.clear()
	mini_shop_timer_active = false
	_mini_shop_first_close_happened = false
	_stop_lan_beacon()


func _on_connected_to_server() -> void:
	_host_chars.clear()
	is_host = false
	_host_peer = 1
	_tune_enet_peer(1)
	if not _migration.is_empty():
		_migration["status"] = "joining"
	_auth_deadline_msec = Time.get_ticks_msec() + AUTH_TIMEOUT_MS
	connection_status_changed.emit("Bağlanıldı, oda onayı bekleniyor...")


func _complete_admission() -> void:
	var my_id: int = multiplayer.get_unique_id()
	lobby_players[my_id] = {
		"name": local_player_name,
		"char_id": local_char_id,
		"is_ready": is_host,
		"is_host": is_host,
		"weapon": GameManager.selected_start_weapon,
		"spirit": GameManager.selected_spiritual,
		"pet": _local_pet(),
	}

	connection_status_changed.emit(Loc.t("Odaya girildi: %s") % room_name)
	lobby_updated.emit()

	_rpc_register_uid.rpc_id(1, local_player_uid, EosOnline.local_user_id() if is_online_session else "", local_player_proof())

	_rpc_sync_player_info.rpc(local_player_name, local_char_id, is_host)
	_rpc_sync_player_loadout.rpc(GameManager.selected_start_weapon, GameManager.selected_spiritual, _local_pet())


func _real_peers() -> Array:
	var out: Array = []
	if not multiplayer.has_multiplayer_peer():
		return out
	for p in multiplayer.get_peers():
		out.append(int(p))
	return out


func _refresh_host(_include_self_floor: bool = true) -> void:
	if not multiplayer.has_multiplayer_peer():
		return
	var was_host: bool = is_host
	var me: int = multiplayer.get_unique_id()
	_host_peer = 1
	is_host = (me == 1)
	if lobby_players.has(me):
		lobby_players[me]["is_host"] = is_host
	if is_host and not was_host:
		_on_became_host()


func _on_became_host() -> void:
	var max_drop_id: int = 0
	for group_name in ["xp_orbs", "gold_drops", "food_drops", "magnet_drops", "chest_drops", "weapon_shard_drops", "shield_orb_drops"]:
		for n: Node in get_tree().get_nodes_in_group(group_name):
			if is_instance_valid(n):
				max_drop_id = max(max_drop_id, int(n.get_meta("drop_network_id", 0)))
	for id in _visual_drops.keys():
		max_drop_id = max(max_drop_id, int(id))
	_next_drop_id = max_drop_id + 1
	became_host.emit()


@rpc("any_peer", "reliable")
func _rpc_set_player_ready(is_ready: bool) -> void:
	var sender_id: int = multiplayer.get_remote_sender_id()
	if lobby_players.has(sender_id):
		lobby_players[sender_id]["is_ready"] = is_ready
		lobby_updated.emit()


func set_local_ready(is_ready: bool) -> void:
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if my_id <= 0:
		return
	if lobby_players.has(my_id):
		lobby_players[my_id]["is_ready"] = is_ready
		lobby_updated.emit()
		_rpc_set_player_ready.rpc(is_ready)
	if is_ready and _is_game_in_progress and not is_host and not _is_rejoining_midgame:
		request_join_in_progress_game.rpc_id(_host_peer_id())


func update_local_player_name(new_name: String) -> void:
	var trimmed: String = new_name.strip_edges()
	if trimmed.is_empty():
		return
	local_player_name = trimmed
	_save_local_player_name()
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if my_id > 0 and lobby_players.has(my_id):
		lobby_players[my_id]["name"] = trimmed
		lobby_updated.emit()
	if is_multiplayer_active and multiplayer.has_multiplayer_peer():
		_rpc_sync_player_info.rpc(local_player_name, local_char_id, is_host)


func all_players_ready() -> bool:
	if lobby_players.is_empty():
		return false
	for info: Dictionary in lobby_players.values():
		if not info.get("is_ready", false):
			return false
	return true


func mark_local_loading_done() -> void:
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	_loading_done[my_id] = true
	if is_multiplayer_active and multiplayer.has_multiplayer_peer():
		_rpc_mark_loading_done.rpc()


@rpc("any_peer", "reliable")
func _rpc_mark_loading_done() -> void:
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id > 0:
		_loading_done[sender_id] = true


func is_host_loading_done() -> bool:
	if not is_multiplayer_active or is_host or _is_rejoining_midgame:
		return true
	return bool(_loading_done.get(_host_peer_id(), false))


func all_players_loading_done() -> bool:
	if not is_multiplayer_active:
		return true
	if _is_rejoining_midgame:
		return true
	if lobby_players.is_empty():
		return true
	for pid in lobby_players.keys():
		if not _loading_done.get(pid, false):
			return false
	return true


var restart_vote_pending: bool = false
var restart_vote_responses: Dictionary = {}
const RESTART_VOTE_TIMEOUT := 20.0
var _restart_vote_timer: float = 0.0

signal restart_request_received
signal restart_vote_result(approved: bool, rejecter_name: String)


func request_restart_vote() -> void:
	if not is_host or not is_multiplayer_active or restart_vote_pending:
		return
	restart_vote_pending = true
	restart_vote_responses.clear()
	_restart_vote_timer = RESTART_VOTE_TIMEOUT
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if my_id > 0:
		restart_vote_responses[my_id] = true
	_rpc_request_restart_vote.rpc()


@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_restart_vote() -> void:
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id != _host_peer_id():
		return
	restart_request_received.emit()


func submit_restart_vote(approved: bool) -> void:
	if not is_multiplayer_active or is_host:
		return
	_rpc_submit_restart_vote.rpc_id(_host_peer_id(), multiplayer.get_unique_id(), approved)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_submit_restart_vote(peer_id: int, approved: bool) -> void:
	if not is_host or not restart_vote_pending or _from_unadmitted_peer():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id != peer_id:
		return
	restart_vote_responses[peer_id] = approved
	if not approved:
		_finish_restart_vote(peer_id)
		return
	_check_restart_vote_complete()


func _check_restart_vote_complete() -> void:
	if not restart_vote_pending:
		return
	for pid in lobby_players.keys():
		if not restart_vote_responses.has(pid):
			return
	_finish_restart_vote(0)


func _finish_restart_vote(rejecter_peer_id: int) -> void:
	if not restart_vote_pending:
		return
	restart_vote_pending = false
	var all_approved: bool = rejecter_peer_id <= 0
	if all_approved:
		for approved in restart_vote_responses.values():
			if not approved:
				all_approved = false
				break
	var rejecter_name: String = get_player_names([rejecter_peer_id]) if rejecter_peer_id > 0 else ""
	_rpc_broadcast_restart_vote_result.rpc(all_approved, rejecter_name)


@rpc("any_peer", "call_local", "reliable")
func _rpc_broadcast_restart_vote_result(approved: bool, rejecter_name: String) -> void:
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id != 0 and sender_id != _host_peer_id():
		return
	restart_vote_pending = false
	restart_vote_result.emit(approved, rejecter_name)
	if approved:
		_return_to_lobby_for_restart()


var restart_returned_to_lobby: bool = false


func _reset_for_restart_lobby() -> void:
	get_tree().paused = false
	GameManager.reset()
	restart_vote_pending = false
	restart_vote_responses.clear()
	_restart_vote_timer = 0.0
	reset_surrender_vote()
	_loading_done.clear()
	_soul_path_reset()
	world_map_open = false
	_world_map_reset_votes()
	_is_game_in_progress = false
	_is_rejoining_midgame = false
	_game_roster_uids.clear()
	_game_peers.clear()
	_main_ready_peers.clear()
	_rejoin_snapshots.clear()
	_left_chars.clear()
	_clear_life_states()
	_join_blocked_by_game = false
	chest_busy_peers.clear()
	_chest_turn_last_peer = 0
	chest_countdown_active = false
	_flow_clock_carry = false
	level_up_busy_peers.clear()
	level_up_timer_active = false
	mini_shop_pending_peers.clear()
	mini_shop_timer_active = false
	_mini_shop_first_close_happened = false
	_confirmed_dead_peers.clear()
	_pending_revive_responses.clear()
	_pending_removed_drops.clear()
	_visual_drops.clear()
	_pending_xp_sync = false
	for pid in lobby_players.keys():
		lobby_players[pid]["is_ready"] = (int(pid) == _host_peer_id())
	lobby_phase = PHASE_SELECT
	restart_returned_to_lobby = true


func is_closing_for_quit() -> bool:
	return _closing_for_quit


func _change_scene(path: String) -> void:
	var current: Node = get_tree().current_scene
	if current != null and current.has_method("leave_to"):
		current.call("leave_to", path)
	else:
		GameManager.change_scene_file(path)


func _return_to_lobby_for_restart() -> void:
	_reset_for_restart_lobby()
	lobby_updated.emit()
	_change_scene("res://scenes/lobby_menu.tscn")


func update_restart_vote_timer(delta: float) -> void:
	if not restart_vote_pending or not is_host:
		return
	_restart_vote_timer -= delta
	if _restart_vote_timer <= 0.0:
		for pid in lobby_players.keys():
			if not restart_vote_responses.has(pid):
				restart_vote_responses[pid] = false
		_finish_restart_vote(0)


const SURRENDER_VOTE_TIMEOUT := 30.0
const SURRENDER_VOTE_COOLDOWN := 120.0
const _SURRENDER_CLIENT_GRACE := 3.0
var surrender_vote_active: bool = false
var surrender_vote_initiator: int = 0
var surrender_votes: Dictionary = {}
var surrender_voters: PackedInt32Array = PackedInt32Array()
var _surrender_time_left: float = 0.0
var _surrender_cooldown_until_msec: int = 0
var _surrender_my_vote: int = -1
var _surrender_announced: bool = false

signal surrender_vote_started(initiator: int)
signal surrender_vote_changed
signal surrender_vote_ended(passed: bool, yes_count: int, total: int)
signal surrender_passed


func surrender_time_left() -> float:
	return maxf(_surrender_time_left, 0.0)


func surrender_cooldown_left() -> float:
	return maxf(0.0, float(_surrender_cooldown_until_msec - Time.get_ticks_msec()) / 1000.0)


func my_surrender_vote() -> int:
	var me: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if surrender_votes.has(me):
		return 1 if bool(surrender_votes[me]) else 0
	return _surrender_my_vote


func surrender_block_reason() -> String:
	if GameManager.is_game_over:
		return "Oyun bitti"
	if surrender_vote_active:
		return "" if my_surrender_vote() < 0 else "Oy verdin"
	var cd: float = surrender_cooldown_left()
	if cd > 0.0:
		return Loc.t("Yeni oylama %d sn sonra") % ceili(cd)
	return ""


func request_surrender_vote() -> void:
	if GameManager.is_game_over:
		return
	if not is_multiplayer_active:
		_apply_surrender()
		return
	if surrender_vote_active:
		submit_surrender_vote(true)
		return
	if is_host:
		_host_start_surrender_vote(multiplayer.get_unique_id())
	else:
		_rpc_request_surrender_vote.rpc_id(_host_peer_id())


@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_surrender_vote() -> void:
	if not is_host or _from_unadmitted_peer():
		return
	_host_start_surrender_vote(multiplayer.get_remote_sender_id())


func _host_start_surrender_vote(initiator: int) -> void:
	if not is_host or GameManager.is_game_over or surrender_vote_active or initiator <= 0:
		return
	if not lobby_players.has(initiator) or surrender_cooldown_left() > 0.0:
		return
	surrender_vote_active = true
	surrender_vote_initiator = initiator
	surrender_votes.clear()
	surrender_votes[initiator] = true
	_surrender_time_left = SURRENDER_VOTE_TIMEOUT
	if not _check_surrender_vote_complete():
		_broadcast_surrender_vote()


func submit_surrender_vote(yes: bool) -> void:
	if not is_multiplayer_active or not surrender_vote_active or my_surrender_vote() >= 0:
		return
	if is_host:
		_host_record_surrender_vote(multiplayer.get_unique_id(), yes)
		return
	_surrender_my_vote = 1 if yes else 0
	surrender_vote_changed.emit()
	_rpc_submit_surrender_vote.rpc_id(_host_peer_id(), yes)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_submit_surrender_vote(yes: bool) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	_host_record_surrender_vote(multiplayer.get_remote_sender_id(), yes)


func _surrender_eligible() -> Array:
	return lobby_players.keys()


func _host_record_surrender_vote(pid: int, yes: bool) -> void:
	if not is_host or not surrender_vote_active or not lobby_players.has(pid) or surrender_votes.has(pid):
		return
	if not _surrender_eligible().has(pid):
		return
	surrender_votes[pid] = yes
	if not yes:
		_finish_surrender_vote(false)
		return
	if not _check_surrender_vote_complete():
		_broadcast_surrender_vote()


func _check_surrender_vote_complete() -> bool:
	if not surrender_vote_active:
		return false
	for pid in _surrender_eligible():
		if not bool(surrender_votes.get(pid, false)):
			return false
	_finish_surrender_vote(true)
	return true


func _broadcast_surrender_vote() -> void:
	var ids: Array = _surrender_eligible()
	ids.sort()
	var voters := PackedInt32Array()
	var yes := PackedInt32Array()
	var no := PackedInt32Array()
	for pid in ids:
		voters.append(int(pid))
		if surrender_votes.has(pid):
			if bool(surrender_votes[pid]):
				yes.append(int(pid))
			else:
				no.append(int(pid))
	_rpc_surrender_vote_state.rpc(surrender_vote_initiator, voters, yes, no, _surrender_time_left)


@rpc("any_peer", "call_local", "reliable")
func _rpc_surrender_vote_state(initiator: int, voters: PackedInt32Array, yes: PackedInt32Array, no: PackedInt32Array, time_left: float) -> void:
	if not _from_host() or GameManager.is_game_over:
		return
	var fresh: bool = not _surrender_announced
	_surrender_announced = true
	surrender_vote_active = true
	surrender_vote_initiator = initiator
	surrender_voters = voters
	if not is_host:
		if fresh:
			_surrender_my_vote = -1
		surrender_votes.clear()
		for p in yes:
			surrender_votes[p] = true
		for p in no:
			surrender_votes[p] = false
		_surrender_time_left = time_left
	if fresh:
		surrender_vote_started.emit(initiator)
	surrender_vote_changed.emit()


func _finish_surrender_vote(passed: bool) -> void:
	if not is_host or not surrender_vote_active:
		return
	var yes_n: int = 0
	var eligible: Array = _surrender_eligible()
	for pid in eligible:
		if bool(surrender_votes.get(pid, false)):
			yes_n += 1
	_rpc_surrender_vote_result.rpc(passed, yes_n, eligible.size())


@rpc("any_peer", "call_local", "reliable")
func _rpc_surrender_vote_result(passed: bool, yes_n: int, total: int) -> void:
	if not _from_host():
		return
	_clear_surrender_vote_state()
	if not passed:
		_surrender_cooldown_until_msec = Time.get_ticks_msec() + int(SURRENDER_VOTE_COOLDOWN * 1000.0)
	surrender_vote_ended.emit(passed, yes_n, total)
	if passed:
		_apply_surrender()


func _apply_surrender() -> void:
	if GameManager.is_game_over:
		return
	GameManager.run_surrendered = true
	GameManager.is_game_over = true
	surrender_passed.emit()


func _clear_surrender_vote_state() -> void:
	surrender_vote_active = false
	surrender_vote_initiator = 0
	surrender_votes.clear()
	surrender_voters = PackedInt32Array()
	_surrender_time_left = 0.0
	_surrender_my_vote = -1
	_surrender_announced = false


func reset_surrender_vote() -> void:
	_clear_surrender_vote_state()
	_surrender_cooldown_until_msec = 0


func update_surrender_vote_timer(delta: float) -> void:
	if not surrender_vote_active:
		return
	if GameManager.is_game_over or not is_multiplayer_active:
		_clear_surrender_vote_state()
		surrender_vote_ended.emit(false, 0, 0)
		return
	_surrender_time_left -= delta
	if is_host:
		if _surrender_time_left <= 0.0:
			_finish_surrender_vote(false)
	elif _surrender_time_left <= -_SURRENDER_CLIENT_GRACE:
		_clear_surrender_vote_state()
		surrender_vote_ended.emit(false, 0, 0)


func _on_surrender_voter_left() -> void:
	if not is_host or not surrender_vote_active:
		return
	if not _check_surrender_vote_complete():
		_broadcast_surrender_vote()


func close_room() -> void:
	if not is_host:
		return
	_rpc_close_room.rpc()
	disconnect_from_room()


@rpc("any_peer", "call_local", "reliable")
func _rpc_close_room() -> void:
	var sender_id: int = multiplayer.get_remote_sender_id()
	_net_log("_rpc_close_room alındı, gönderen %d" % sender_id)
	if sender_id != 0 and sender_id != _host_peer_id():
		return
	if sender_id != 0:
		if _try_begin_host_migration():
			return
		host_left_game.emit()
	disconnect_from_room()


const MAX_NAME_LEN := 32
const MAX_CHAT_LEN := 240
var _redirect_bonds: Dictionary = {}


func note_redirect_bond(target_peer_id: int, percent: float, duration: float) -> void:
	if percent > 0.0:
		_redirect_bonds[target_peer_id] = Time.get_ticks_msec() + int((maxf(duration, 0.0) + 3.0) * 1000.0)
	else:
		_redirect_bonds.erase(target_peer_id)
const MAX_REQUEST_DAMAGE := 1.0e9
const MAX_REQUEST_KNOCKBACK := 600.0
const MAX_REQUEST_FORCE := 2000.0
const MAX_REQUEST_PARAM := 1.0e9
const MAX_PEER_ID := 2147483647.0
const MAX_REQUEST_CONTROL_SEC := 60.0
const CONTROL_EFFECTS: Array[String] = ["stun", "freeze", "fear", "fear_wander", "taunt", "taunt_ally", "taunt_ayi", "root", "madness", "pembe_prison"]


static func _sane_f(v: float, lo: float, hi: float) -> float:
	if is_nan(v):
		return lo
	return clampf(v, lo, hi)
const _DENIED_SCENE_NAMES: Array[String] = ["main", "main_menu", "character_select", "loading_screen", "lobby_menu", "pause_menu", "room_browser", "room_lobby", "chest_menu"]

func _vfx_scene_ok(path: String) -> bool:
	if not path.begins_with("res://scenes/") or not path.ends_with(".tscn") or path.contains(".."):
		return false
	if path.contains("/zindan/") or path.contains("/creatures/"):
		return false
	var base: String = path.get_file().get_basename()
	if base.ends_with("_baked") or _DENIED_SCENE_NAMES.has(base):
		return false
	return ResourceLoader.exists(path)

func _sender_may_act_for(peer_id: int) -> bool:
	if not multiplayer.has_multiplayer_peer():
		return true
	var sender: int = multiplayer.get_remote_sender_id()
	return sender == 0 or sender == peer_id or sender == 1 or sender == _host_peer_id()


func _from_host() -> bool:
	if not is_multiplayer_active:
		return true
	var sender: int = multiplayer.get_remote_sender_id()
	return sender == 0 or sender == _host_peer_id()


func _host_peer_id() -> int:
	return _host_peer


var _game_peers: Dictionary = {}


func game_player_count() -> int:
	if not is_multiplayer_active:
		return 1
	if is_host and not _game_peers.is_empty():
		return maxi(1, _game_peers.size())
	return maxi(1, lobby_players.size())


var _main_ready_peers: Dictionary = {}
var _ready_roster: Array = []
var _ready_roster_known: bool = false


func main_rpc_targets() -> Array:
	if not _migration.is_empty():
		return []
	if not is_multiplayer_active or not multiplayer.has_multiplayer_peer():
		return [0]
	if not _ready_roster_known:
		return [0]
	var me: int = multiplayer.get_unique_id()
	var connected: PackedInt32Array = multiplayer.get_peers()
	var out: Array = []
	for pid in _ready_roster:
		if int(pid) != me and connected.has(int(pid)):
			out.append(int(pid))
	return out


func _publish_ready_roster() -> void:
	if not is_host or not is_multiplayer_active or not multiplayer.has_multiplayer_peer() or _peer == null:
		return
	var list: Array = []
	for pid in _main_ready_peers.keys():
		list.append(int(pid))
	list.sort()
	_ready_roster = list
	_ready_roster_known = true
	for pid in multiplayer.get_peers():
		_rpc_ready_roster.rpc_id(int(pid), list)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_ready_roster(list: Array) -> void:
	if is_host or not _from_host():
		return
	_ready_roster = list
	_ready_roster_known = true


func game_ready_peers() -> Array:
	var out: Array = []
	if not is_multiplayer_active or not multiplayer.has_multiplayer_peer():
		return out
	var local_id: int = multiplayer.get_unique_id()
	if _game_peers.is_empty():
		for pid in lobby_players.keys():
			if int(pid) > 0 and int(pid) != local_id:
				out.append(int(pid))
		return out
	for pid in _game_peers.keys():
		if int(pid) != local_id and _main_ready_peers.has(int(pid)):
			out.append(int(pid))
	return out


func _on_connection_failed() -> void:
	if not is_multiplayer_active:
		return
	if not _migration.is_empty():
		_migration["failed"] = true
		return
	_clear_peer_state()
	connection_status_changed.emit("Sunucuya bağlanılamadı. IP/port doğru mu ve host sunucuyu kurdu mu?")


var net_log_path: String = "user://net_log.txt"


func _net_log(msg: String) -> void:
	if not is_multiplayer_active and not msg.begins_with("!"):
		return
	var path: String = net_log_path
	var mode: FileAccess.ModeFlags = FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE
	var f := FileAccess.open(path, mode)
	if f == null:
		return
	if f.get_length() > 1048576:
		f.close()
		f = FileAccess.open(path, FileAccess.WRITE)
		if f == null:
			return
	f.seek_end()
	var who: String = "host" if is_host else "istemci"
	f.store_line("[%s] %s | %s peer=%d host_peer=%d online=%s oyunda=%s devir=%s | %s" % [Time.get_datetime_string_from_system(), "t=%.0f" % (Time.get_ticks_msec() / 1000.0),
		who, multiplayer.get_unique_id() if (multiplayer.has_multiplayer_peer() and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED) else -1, _host_peer, str(is_online_session), str(_is_game_in_progress), str(not _migration.is_empty()), msg])
	f.close()


func _on_server_disconnected() -> void:
	_net_log("server_disconnected sinyali; son host mesajından beri %d ms" % (Time.get_ticks_msec() - _last_host_msg_msec))
	if not is_multiplayer_active:
		return
	if not _migration.is_empty():
		return
	if _try_begin_host_migration():
		return
	var was_denied: bool = _denied_by_game
	var rejected: String = _rejected_message
	_clear_peer_state()
	if not rejected.is_empty():
		connection_status_changed.emit(rejected)
		server_disconnected.emit()
		return
	if was_denied:
		connection_status_changed.emit("Bu oyun başlamış - sadece oyundan düşen oyuncular geri katılabilir.")
		return
	connection_status_changed.emit("Sunucu bağlantısı koptu.")
	server_disconnected.emit()


func _on_peer_connected(peer_id: int) -> void:
	_net_log("peer_connected: %d" % peer_id)
	_tune_enet_peer(peer_id)
	if is_host and _peer is ENetMultiplayerPeer:
		var enet_peer: ENetPacketPeer = (_peer as ENetMultiplayerPeer).get_peer(peer_id)
		if enet_peer != null:
			_peer_addr[peer_id] = enet_peer.get_remote_address()
	if is_host:
		_begin_peer_auth(peer_id)
		return
	if not lobby_players.has(multiplayer.get_unique_id()):
		return
	var my_info: Dictionary = lobby_players.get(multiplayer.get_unique_id(), {
		"name": local_player_name,
		"char_id": local_char_id,
		"is_ready": is_host,
		"is_host": is_host
	})
	_rpc_sync_player_info.rpc_id(peer_id, my_info["name"], my_info["char_id"], my_info.get("is_host", false))
	_rpc_sync_player_loadout.rpc_id(peer_id, GameManager.selected_start_weapon, GameManager.selected_spiritual, _local_pet())


func _on_peer_disconnected(peer_id: int) -> void:
	_net_log("peer_disconnected: %d (oyun peer'i: %s)" % [peer_id, str(_game_peers.has(peer_id))])
	_link.forget(peer_id)
	_stash_leaver_life(peer_id)
	_admitted.erase(peer_id)
	_auth_nonce.erase(peer_id)
	var was_game_peer: bool = _game_peers.erase(peer_id)
	_peer_addr.erase(peer_id)
	_peer_eos.erase(peer_id)
	if _main_ready_peers.erase(peer_id):
		_publish_ready_roster()
	if was_game_peer and is_host:
		_publish_migration_roster.call_deferred()
	var left_name: String = ""
	if lobby_players.has(peer_id):
		left_name = str(lobby_players[peer_id].get("name", "Bir oyuncu"))
		var left_uid: String = str(_peer_uid.get(peer_id, ""))
		if was_game_peer and is_host and _is_game_in_progress and left_uid != "":
			_left_chars[left_uid] = int(lobby_players[peer_id].get("char_id", 0))
		lobby_players.erase(peer_id)
		_check_all_players_dead()
		_on_surrender_voter_left()
		_on_soul_path_player_left(peer_id)
		_on_world_map_voter_left(peer_id)
	if level_up_busy_peers.has(peer_id):
		level_up_busy_peers.erase(peer_id)
		if level_up_busy_peers.is_empty():
			level_up_timer_active = false
		level_up_busy_state_changed.emit()
	if chest_busy_peers.has(peer_id):
		chest_busy_peers.erase(peer_id)
		if chest_busy_peers.is_empty():
			chest_countdown_active = false
			_flow_clock_carry = false
		chest_busy_state_changed.emit()
	if mini_shop_pending_peers.has(peer_id):
		mini_shop_pending_peers.erase(peer_id)
		_check_all_mini_shop_closed()
	_refresh_host()
	lobby_updated.emit()
	if is_multiplayer_active:
		player_left_game.emit(left_name, peer_id)


@rpc("any_peer", "reliable")
func _rpc_sync_player_info(p_name: String, p_char_id: int, p_is_host: bool) -> void:
	if _from_unadmitted_peer():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	var prev_ready: bool = false
	if lobby_players.has(sender_id):
		prev_ready = lobby_players[sender_id].get("is_ready", false)
	else:
		prev_ready = (sender_id == _host_peer)
	var info: Dictionary = lobby_players.get(sender_id, {})
	var prev_char: int = int(info.get("char_id", p_char_id))
	info["name"] = p_name
	info["char_id"] = p_char_id if is_host or sender_id == _host_peer else int(_host_chars.get(sender_id, p_char_id))
	info["is_ready"] = prev_ready
	info["is_host"] = (sender_id == _host_peer)
	lobby_players[sender_id] = info
	if is_host:
		_host_send_characters(sender_id)
		if char_blocked_for(sender_id, p_char_id):
			_host_refuse_character(sender_id, prev_char, p_char_id)
			return
		_host_publish_character(sender_id)
	lobby_updated.emit()


var level_up_busy_peers: Dictionary = {}
var level_up_timer_active: bool = false
var level_up_countdown: float = 25.0

signal level_up_busy_state_changed
signal multiplayer_level_up_timer_tick(remaining: float)


func set_level_up_busy(busy: bool) -> void:
	if not is_multiplayer_active:
		return
	_rpc_set_level_up_busy.rpc(multiplayer.get_unique_id(), busy)


@rpc("any_peer", "call_local", "reliable")
func _rpc_set_level_up_busy(peer_id: int, busy: bool) -> void:
	if not _sender_may_act_for(peer_id):
		return
	if busy:
		level_up_busy_peers[peer_id] = true
	else:
		level_up_busy_peers.erase(peer_id)
		if level_up_busy_peers.is_empty():
			level_up_timer_active = false
	level_up_busy_state_changed.emit()


func is_any_level_up_busy() -> bool:
	return not level_up_busy_peers.is_empty()


func start_level_up_countdown() -> void:
	if is_multiplayer_active:
		_rpc_start_level_up_countdown.rpc()
	else:
		_begin_shared_wait_clock()


const SHARED_WAIT_SECONDS: float = 25.0
var _flow_clock_carry: bool = false


func _begin_shared_wait_clock() -> void:
	level_up_timer_active = true
	level_up_countdown = SHARED_WAIT_SECONDS
	_flow_clock_carry = true


@rpc("any_peer", "call_local", "reliable")
func _rpc_start_level_up_countdown() -> void:
	if level_up_timer_active and not level_up_busy_peers.is_empty():
		return
	_begin_shared_wait_clock()


const MAX_MARKET_EXTEND := 30.0


func extend_level_up_countdown(sec: float) -> void:
	if is_multiplayer_active:
		_rpc_extend_level_up_countdown.rpc(sec)


@rpc("any_peer", "call_local", "reliable")
func _rpc_extend_level_up_countdown(sec: float) -> void:
	if level_up_timer_active:
		level_up_countdown = maxf(level_up_countdown, clampf(sec, 0.0, MAX_MARKET_EXTEND))


func stop_level_up_countdown() -> void:
	if is_multiplayer_active:
		_rpc_stop_level_up_countdown.rpc()
	else:
		level_up_timer_active = false


@rpc("any_peer", "call_local", "reliable")
func _rpc_stop_level_up_countdown() -> void:
	level_up_timer_active = false


func get_player_names(peer_ids: Array) -> String:
	var names: Array = []
	for pid in peer_ids:
		var pname: String = "Oyuncu"
		if lobby_players.has(pid):
			pname = str(lobby_players[pid].get("name", "Oyuncu"))
		names.append(pname)
	return ", ".join(names)


func get_level_up_busy_names() -> String:
	return get_player_names(level_up_busy_peers.keys())


func get_mini_shop_pending_names() -> String:
	var pending: Array = []
	for pid in mini_shop_pending_peers.keys():
		if not mini_shop_pending_peers[pid]:
			pending.append(pid)
	return get_player_names(pending)


func get_chest_busy_names() -> String:
	return get_player_names(chest_busy_peers.keys())


func update_level_up_timer(delta: float) -> void:
	if not level_up_timer_active:
		return
	level_up_countdown = max(0.0, level_up_countdown - delta)
	multiplayer_level_up_timer_tick.emit(level_up_countdown)


var mini_shop_pending_peers: Dictionary = {}
var mini_shop_timer_active: bool = false
var mini_shop_countdown: float = 30.0
const MINI_SHOP_WAIT_AFTER_FIRST_CLOSE := 30.0
var _mini_shop_first_close_happened: bool = false

signal multiplayer_mini_shop_timer_tick(remaining: float)
signal multiplayer_mini_shop_all_closed


func start_team_mini_shop_waiting() -> void:
	if not is_multiplayer_active:
		return
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	for pid in lobby_players.keys():
		if not mini_shop_pending_peers.has(pid):
			mini_shop_pending_peers[pid] = false
	if my_id >= 1 and not mini_shop_pending_peers.has(my_id):
		mini_shop_pending_peers[my_id] = false
	_mini_shop_first_close_happened = false
	if not mini_shop_timer_active:
		mini_shop_timer_active = true
		mini_shop_countdown = MINI_SHOP_WAIT_AFTER_FIRST_CLOSE


func _begin_mini_shop_waiting_after_first_close() -> void:
	if _mini_shop_first_close_happened:
		return
	_mini_shop_first_close_happened = true
	mini_shop_timer_active = true
	mini_shop_countdown = MINI_SHOP_WAIT_AFTER_FIRST_CLOSE


func is_mini_shop_wait_started() -> bool:
	return _mini_shop_first_close_happened


func mark_local_mini_shop_closed() -> void:
	if not is_multiplayer_active:
		return
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	mini_shop_pending_peers[my_id] = true
	_rpc_peer_closed_mini_shop.rpc(my_id)


@rpc("any_peer", "call_local", "reliable")
func _rpc_peer_closed_mini_shop(p_id: int) -> void:
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id != 0 and sender_id != p_id:
		return
	mini_shop_pending_peers[p_id] = true
	_begin_mini_shop_waiting_after_first_close()
	_check_all_mini_shop_closed()


func _check_all_mini_shop_closed() -> void:
	if not is_host:
		return
	for pid in lobby_players.keys():
		if not mini_shop_pending_peers.has(pid):
			mini_shop_pending_peers[pid] = false
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if my_id >= 1 and not mini_shop_pending_peers.has(my_id):
		mini_shop_pending_peers[my_id] = false

	if mini_shop_pending_peers.is_empty():
		return
	var all_done: bool = true
	for pid in mini_shop_pending_peers.keys():
		if not mini_shop_pending_peers[pid]:
			all_done = false
			break
	if all_done:
		mini_shop_timer_active = false
		mini_shop_pending_peers.clear()
		_rpc_broadcast_mini_shop_all_closed.rpc()


func update_mini_shop_timer(delta: float) -> void:
	if not mini_shop_timer_active:
		return
	mini_shop_countdown = max(0.0, mini_shop_countdown - delta)
	multiplayer_mini_shop_timer_tick.emit(mini_shop_countdown)
	if mini_shop_countdown <= 0.0:
		if is_host:
			mini_shop_timer_active = false
			mini_shop_pending_peers.clear()
			_rpc_broadcast_mini_shop_all_closed.rpc()
		else:
			mini_shop_timer_active = false


@rpc("any_peer", "call_local", "reliable")
func _rpc_broadcast_mini_shop_all_closed() -> void:
	mini_shop_timer_active = false
	mini_shop_pending_peers.clear()
	multiplayer_mini_shop_all_closed.emit()


signal mini_shop_decision_received(open_shop: bool)


func broadcast_mini_shop_decision(open_shop: bool) -> void:
	if not is_multiplayer_active or not multiplayer.has_multiplayer_peer():
		return
	_rpc_mini_shop_decision.rpc(open_shop)


@rpc("any_peer", "reliable")
func _rpc_mini_shop_decision(open_shop: bool) -> void:
	if multiplayer.get_remote_sender_id() != _host_peer_id():
		return
	mini_shop_decision_received.emit(open_shop)


var chest_busy_peers: Dictionary = {}

signal chest_busy_state_changed


func set_chest_busy(busy: bool) -> void:
	if not is_multiplayer_active:
		return
	_rpc_set_chest_busy.rpc(multiplayer.get_unique_id(), busy)


@rpc("any_peer", "call_local", "reliable")
func _rpc_set_chest_busy(peer_id: int, busy: bool) -> void:
	if not _sender_may_act_for(peer_id):
		return
	if busy:
		chest_busy_peers[peer_id] = true
	else:
		chest_busy_peers.erase(peer_id)
		if chest_busy_peers.is_empty():
			chest_countdown_active = false
			_flow_clock_carry = false
	chest_busy_state_changed.emit()


func is_any_chest_busy() -> bool:
	return not chest_busy_peers.is_empty()


var chest_countdown_active: bool = false
var chest_countdown: float = 25.0

signal chest_countdown_tick(remaining: float)


func start_chest_countdown() -> void:
	if is_multiplayer_active:
		_rpc_start_chest_countdown.rpc()
	else:
		_begin_chest_phase_clock()


func _begin_chest_phase_clock() -> void:
	chest_countdown_active = true
	chest_countdown = clampf(level_up_countdown, 0.0, SHARED_WAIT_SECONDS) if _flow_clock_carry else SHARED_WAIT_SECONDS


@rpc("any_peer", "call_local", "reliable")
func _rpc_start_chest_countdown() -> void:
	if chest_countdown_active and not chest_busy_peers.is_empty():
		return
	_begin_chest_phase_clock()


func stop_chest_countdown() -> void:
	if is_multiplayer_active:
		_rpc_stop_chest_countdown.rpc()
	else:
		chest_countdown_active = false


@rpc("any_peer", "call_local", "reliable")
func _rpc_stop_chest_countdown() -> void:
	chest_countdown_active = false


func update_chest_countdown(delta: float) -> void:
	if not chest_countdown_active:
		return
	chest_countdown = max(0.0, chest_countdown - delta)
	chest_countdown_tick.emit(chest_countdown)


@rpc("any_peer", "call_remote", "unreliable")
func broadcast_weapon_attack(source_pos: Vector2, target_pos: Vector2, shop_key: String, _weapon_type: String) -> void:
	if not _has_world_scene():
		return
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if not local_player:
		return
	var slash_scene: PackedScene = null
	match shop_key:
		"dagger": slash_scene = load("res://scenes/fx_assasin_slash.tscn")
		"pence": slash_scene = load("res://scenes/fx_pence_slash.tscn")
		"uzunkilic": slash_scene = load("res://scenes/fx_uzunkilic_slash.tscn")
		"topuz": slash_scene = load("res://scenes/fx_topuz_slash.tscn")
		_: slash_scene = load("res://scenes/fx_assasin_slash.tscn")

	if slash_scene:
		var slash: Node2D = slash_scene.instantiate() as Node2D
		get_tree().current_scene.add_child(slash)
		var dir: Vector2 = (target_pos - source_pos).normalized()
		slash.global_position = target_pos - dir * 18.0
		slash.rotation = dir.angle()
		slash.scale *= (local_player as Node2D).scale
		AllyFxDensity.soften(slash, null)


@rpc("any_peer", "call_remote", "unreliable")
func broadcast_projectile(scene_path: String, spawn_pos: Vector2, direction: Vector2, proj_speed: float, proj_scale: Vector2, target_pos: Vector2, player_id: int = 0, look: Dictionary = {}) -> void:
	if not _has_world_scene():
		return
	if not _vfx_scene_ok(scene_path):
		return
	var proj_scene: PackedScene = load(scene_path) as PackedScene
	if not proj_scene:
		return
	var proj: Node2D = proj_scene.instantiate() as Node2D
	get_tree().current_scene.add_child(proj)
	proj.global_position = spawn_pos
	if "direction" in proj:
		proj.direction = direction
	if proj_speed > 0.0 and "speed" in proj:
		proj.speed = proj_speed
	if proj_scale != Vector2.ZERO:
		proj.scale = proj_scale
	if target_pos != Vector2.ZERO and "target_position" in proj:
		proj.target_position = target_pos
	if "face_direction" in proj and proj.face_direction:
		proj.rotation = direction.angle()
	proj.set_meta("network_spawned", true)
	if not look.is_empty():
		EnchantFxScript.apply_projectile_look(proj, look)
	AllyFxDensity.soften(proj, _find_remote_player(player_id) if player_id > 0 else null, "proj")
	if player_id > 0 and "player_node" in proj:
		var rp: RemotePlayer = _find_remote_player(player_id)
		if rp:
			proj.player_node = rp
			if "return_anchor" in proj and rp.has_method("weapon_icon_for_key"):
				proj.return_anchor = rp.weapon_icon_for_key("boomerang")
	if player_id > 0 and "return_callback_target" in proj:
		var rp2: RemotePlayer = _find_remote_player(player_id)
		if rp2:
			proj.return_callback_target = rp2


var _next_drop_id: int = 1
var _visual_drops: Dictionary = {}

func _gen_drop_id() -> int:
	var id := _next_drop_id
	_next_drop_id += 1
	return id

@rpc("any_peer", "call_remote", "reliable")
func broadcast_drop(drop_type: String, pos: Vector2, amount: int, network_id: int, real_xp_value: float = -1.0) -> void:
	if not _has_world_scene():
		return
	if not _from_host():
		return
	_spawn_visual_drop(drop_type, pos, amount, network_id, real_xp_value)


func _spawn_visual_drop(drop_type: String, pos: Vector2, amount: int, network_id: int, real_xp_value: float = -1.0) -> void:
	if _visual_drops.has(network_id) and is_instance_valid(_visual_drops[network_id]):
		return
	var drop_scene: PackedScene = null
	match drop_type:
		"xp":
			drop_scene = load("res://scenes/xp_orb.tscn")
		"gold":
			drop_scene = load("res://scenes/gold_drop.tscn")
		"food":
			drop_scene = load("res://scenes/food_drop.tscn")
		"chest", "elite_chest":
			drop_scene = load("res://scenes/chest_drop.tscn")
		"weapon_shard":
			drop_scene = load("res://scenes/weapon_shard_drop.tscn")
		"magnet":
			drop_scene = load("res://scenes/magnet_drop.tscn")
		"shield_orb":
			drop_scene = load("res://scenes/shield_orb_drop.tscn")
		_:
			return
	if not drop_scene:
		return
	var drop: Node2D = drop_scene.instantiate() as Node2D
	if "amount" in drop:
		drop.amount = amount
	if drop_type == "xp" and "xp_tier" in drop:
		drop.xp_tier = amount
	if drop_type == "xp" and real_xp_value >= 0.0 and "xp_value" in drop:
		drop.xp_value = real_xp_value
	if (drop_type == "food" or drop_type == "shield_orb") and "tier" in drop:
		drop.tier = amount
	if drop_type == "elite_chest":
		drop.set("is_elite", true)
	if get_tree().current_scene == null:
		drop.queue_free()
		return
	get_tree().current_scene.add_child(drop)
	drop.global_position = pos
	drop.set_meta("network_spawned", true)
	drop.set_meta("drop_network_id", network_id)
	_visual_drops[network_id] = drop
	var drop_ref: WeakRef = weakref(drop)
	var timer: SceneTreeTimer = get_tree().create_timer(300.0)
	timer.timeout.connect(func():
		var d: Object = drop_ref.get_ref()
		if d != null and is_instance_valid(d):
			if _visual_drops.get(network_id) == d:
				_visual_drops.erase(network_id)
			(d as Node).queue_free()
	)


func host_force_game_over() -> void:
	if not is_host or GameManager.is_game_over:
		return
	GameManager.is_game_over = true
	game_over_synced.emit()
	sync_game_over.rpc()


@rpc("any_peer", "call_remote", "reliable")
func sync_game_over() -> void:
	if not _from_host():
		return
	GameManager.is_game_over = true
	game_over_synced.emit()


var _confirmed_dead_peers: Dictionary = {}

@rpc("any_peer", "reliable")
func report_player_permanently_dead() -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id == 0:
		return
	_mark_peer_permanently_dead(sender_id)


func report_self_permanently_dead() -> void:
	if not is_multiplayer_active:
		return
	if is_host:
		var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
		if my_id > 0:
			_mark_peer_permanently_dead(my_id)
	else:
		report_player_permanently_dead.rpc_id(_host_peer_id())


func _mark_peer_permanently_dead(peer_id: int) -> void:
	_confirmed_dead_peers[peer_id] = true
	_check_all_players_dead()


@rpc("any_peer", "reliable")
func report_player_alive_again() -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id == 0:
		return
	_confirmed_dead_peers.erase(sender_id)


func report_self_alive_again() -> void:
	if not is_multiplayer_active:
		return
	if is_host:
		var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
		if my_id > 0:
			_confirmed_dead_peers.erase(my_id)
	else:
		report_player_alive_again.rpc_id(_host_peer_id())


func _check_all_players_dead() -> void:
	if not is_host or GameManager.is_game_over or lobby_players.is_empty():
		return
	if _is_awaiting_return():
		return
	for pid in lobby_players.keys():
		if not _confirmed_dead_peers.has(pid):
			return
	GameManager.is_game_over = true
	game_over_synced.emit()
	sync_game_over.rpc()


signal match_stats_received(peer_id: int, player_name: String, damage_dealt: float, damage_taken: float, kills: int)

@rpc("any_peer", "call_local", "reliable")
func sync_match_stats(peer_id: int, player_name: String, damage_dealt: float, damage_taken: float, kills: int = 0) -> void:
	if not _sender_may_act_for(peer_id):
		return
	match_stats_received.emit(peer_id, player_name.left(MAX_NAME_LEN), damage_dealt, damage_taken, kills)


signal match_detail_received(peer_id: int, report: Dictionary)

@rpc("any_peer", "call_local", "reliable")
func sync_match_detail(peer_id: int, report: Dictionary) -> void:
	if not _sender_may_act_for(peer_id):
		return
	match_detail_received.emit(peer_id, (load("res://scripts/match_report.gd") as GDScript).call("sanitize", report))


var _balance_records_by_peer: Dictionary = {}

@rpc("any_peer", "call_remote", "reliable")
func submit_balance_record(json_text: String) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if sender <= 0 or int(_balance_records_by_peer.get(sender, 0)) >= 20:
		_net_log("balans: istemci kaydı REDDEDİLDİ (peer %d): peer başına 20 kayıt sınırı ya da geçersiz gönderen" % sender)
		return
	if BalanceLogScript.ingest_remote(json_text, sender):
		_balance_records_by_peer[sender] = int(_balance_records_by_peer.get(sender, 0)) + 1
		_net_log("balans: istemci kaydı alındı (peer %d, %d karakter)" % [sender, json_text.length()])
	else:
		_net_log("balans: istemci kaydı REDDEDİLDİ (peer %d, %d karakter): %s" % [sender, json_text.length(), BalanceLogScript.last_ingest_reason])


@rpc("any_peer", "call_remote", "unreliable")
func sync_game_time(time: float) -> void:
	if not _from_host():
		return
	GameManager.game_time = time


signal chat_message_received(peer_id: int, player_name: String, text: String)

@rpc("any_peer", "call_local", "reliable")
func broadcast_chat_message(peer_id: int, player_name: String, text: String) -> void:
	if not _sender_may_act_for(peer_id):
		return
	chat_message_received.emit(peer_id, player_name.left(MAX_NAME_LEN), text.left(MAX_CHAT_LEN))


signal debug_action_announced(player_name: String, text: String)

func announce_debug_action(text: String) -> void:
	if not is_multiplayer_active:
		return
	broadcast_debug_action.rpc(local_player_name, text)


@rpc("any_peer", "call_local", "reliable")
func broadcast_debug_action(player_name: String, text: String) -> void:
	GameManager.run_debug_used = true
	debug_action_announced.emit(player_name.substr(0, 24), text.substr(0, 120))


signal merchant_spawned(pos: Vector2, stock: Array)
signal merchant_departed()

@rpc("any_peer", "call_local", "reliable")
func broadcast_merchant_spawned(pos: Vector2, stock: Array) -> void:
	if not _from_host():
		return
	merchant_spawned.emit(pos, stock)

@rpc("any_peer", "call_local", "reliable")
func broadcast_merchant_departed() -> void:
	if not _from_host():
		return
	merchant_departed.emit()


signal creature_tier_reached(tier: int)

@rpc("any_peer", "call_local", "reliable")
func broadcast_creature_tier_reached(tier: int) -> void:
	if not _from_host():
		return
	creature_tier_reached.emit(tier)


signal castle_wave_changed(wave: int, quiet: bool)
signal team_boon_granted(id: String, tier: int, times: int, source: String)

@rpc("any_peer", "call_local", "reliable")
func broadcast_castle_wave(wave: int, ends_at: float, quiet: bool) -> void:
	if not _from_host():
		return
	GameManager.castle_wave = maxi(wave, 1)
	GameManager.castle_wave_ends_at = ends_at
	castle_wave_changed.emit(GameManager.castle_wave, quiet)


@rpc("any_peer", "call_local", "reliable")
func broadcast_team_boon(id: String, tier: int, times: int, source: String = "") -> void:
	if not _from_host():
		return
	team_boon_granted.emit(id, tier, times, source)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_rune_state(data: PackedFloat32Array) -> void:
	if not _from_host() or not is_inside_tree():
		return
	var m: Node = get_tree().get_first_node_in_group(&"rune_pads_mgr")
	if m != null:
		m.call("apply_state", data)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_kamp_state(data: PackedFloat32Array) -> void:
	if not _from_host() or not is_inside_tree():
		return
	var m: Node = get_tree().get_first_node_in_group(&"kale_kampi_mgr")
	if m != null:
		m.call("apply_state", data)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _rpc_ordu_state(data: PackedFloat32Array) -> void:
	if not _from_host() or not is_inside_tree():
		return
	var m: Node = get_tree().get_first_node_in_group(&"kale_ordu_mgr")
	if m != null:
		m.call("apply_state", data)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_kamp_request(act: int) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var m: Node = get_tree().get_first_node_in_group(&"kale_kampi_mgr")
	if m != null:
		m.call("host_request", act)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_lane_war_state(data: Dictionary) -> void:
	if not _has_world_scene() or not _from_host():
		return
	var m: Node = get_tree().get_first_node_in_group(&"koridor_savasi")
	if m != null:
		m.call("apply_state", data)


@rpc("any_peer", "call_remote", "unreliable")
func _rpc_lane_war_anim(index: int, anim: String, duration: float, row: int) -> void:
	if not _has_world_scene() or not _from_host():
		return
	var m: Node = get_tree().get_first_node_in_group(&"koridor_savasi")
	if m != null:
		m.call("play_anim", index, anim, duration, clampi(row, 0, 3))


@rpc("any_peer", "call_remote", "reliable")
func _rpc_lane_war_notice(kind: String, who: int, value: int) -> void:
	if not _has_world_scene() or not _from_host():
		return
	var m: Node = get_tree().get_first_node_in_group(&"koridor_savasi")
	if m != null:
		m.call("show_notice", kind, who, value)


@rpc("any_peer", "call_remote", "unreliable")
func _rpc_ally_tower_shot(index: int, at: Vector2) -> void:
	if not _has_world_scene() or not _from_host():
		return
	for t: Node in get_tree().get_nodes_in_group(&"ally_towers"):
		if int(t.get("index")) == index:
			t.call("play_shot", at)


signal victory_reached(elapsed: float)
signal endless_started
signal endless_layer_reached(layer: int)

@rpc("any_peer", "call_local", "reliable")
func broadcast_victory(elapsed: float) -> void:
	if not _from_host():
		return
	GameManager.victory_reached = true
	victory_reached.emit(elapsed)


@rpc("any_peer", "call_local", "reliable")
func broadcast_endless_started() -> void:
	if not _from_host():
		return
	GameManager.endless_active = true
	GameManager.endless_layer = 1
	endless_started.emit()


@rpc("any_peer", "call_local", "reliable")
func broadcast_endless_layer(layer: int) -> void:
	if not _from_host():
		return
	GameManager.endless_layer = layer
	endless_layer_reached.emit(layer)


@rpc("any_peer", "call_remote", "reliable")
func sync_run_phase_state(victory: bool, endless: bool, layer: int, max_tier: int) -> void:
	if not _from_host():
		return
	GameManager.run_max_tier = maxi(GameManager.run_max_tier, max_tier)
	GameManager.victory_reached = victory
	GameManager.endless_active = endless
	GameManager.endless_layer = layer if endless else 0
	if endless:
		endless_layer_reached.emit(layer)
	elif victory:
		victory_reached.emit(0.0)


signal atmosphere_state_received(state: Dictionary)

@rpc("any_peer", "call_remote", "reliable")
func broadcast_atmosphere_state(state: Dictionary) -> void:
	if not _from_host():
		return
	_last_atmosphere_state = state
	atmosphere_state_received.emit(state)


signal lightning_strike_received(pos: Vector2)

@rpc("any_peer", "call_local", "reliable")
func broadcast_lightning_strike(pos: Vector2) -> void:
	if not _from_host():
		return
	lightning_strike_received.emit(pos)


signal world_event_started(mission_id: int, kind: String, pos: Vector2, radius: float, duration: float, extra: Dictionary)
signal world_event_progress(mission_id: int, value: float, target: float)
signal world_event_completed(mission_id: int, kind: String, success: bool)

@rpc("any_peer", "call_local", "reliable")
func broadcast_world_event_started(mission_id: int, kind: String, pos: Vector2, radius: float, duration: float, extra: Dictionary) -> void:
	if not _from_host():
		return
	world_event_started.emit(mission_id, kind, pos, radius, duration, extra)

@rpc("any_peer", "call_local", "reliable")
func broadcast_world_event_progress(mission_id: int, value: float, target: float) -> void:
	if not _from_host():
		return
	world_event_progress.emit(mission_id, value, target)

@rpc("any_peer", "call_local", "reliable")
func broadcast_world_event_completed(mission_id: int, kind: String, success: bool) -> void:
	if not _from_host():
		return
	world_event_completed.emit(mission_id, kind, success)

signal world_event_cancelled(mission_id: int)

@rpc("any_peer", "call_local", "reliable")
func broadcast_world_event_cancelled(mission_id: int) -> void:
	if not _from_host():
		return
	world_event_cancelled.emit(mission_id)

signal world_event_item_collected(mission_id: int, item_index: int)

@rpc("any_peer", "call_local", "reliable")
func broadcast_world_event_item_collected(mission_id: int, item_index: int) -> void:
	world_event_item_collected.emit(mission_id, item_index)


signal world_event_catchup(mission_id: int, kind: String, label: String, pos: Vector2, radius: float, remaining: float, extra: Dictionary,
		progress: float, target: float, collected: Array)

@rpc("any_peer", "call_remote", "reliable")
func broadcast_world_event_catchup(mission_id: int, kind: String, label: String, pos: Vector2, radius: float, remaining: float,
		extra: Dictionary, progress: float, target: float, collected: Array) -> void:
	if not _from_host():
		return
	world_event_catchup.emit(mission_id, kind, label, pos, radius, remaining, extra, progress, target, collected)

signal world_event_copy_state(mission_id: int, copy_index: int, pos: Vector2, alive: bool, health_ratio: float, shield_ratio: float)

@rpc("any_peer", "call_local", "unreliable")
func broadcast_world_event_copy_state(mission_id: int, copy_index: int, pos: Vector2, alive: bool, health_ratio: float = 1.0, shield_ratio: float = 0.0) -> void:
	if not _from_host():
		return
	world_event_copy_state.emit(mission_id, copy_index, pos, alive, health_ratio, shield_ratio)

signal world_event_copy_damage_requested(mission_id: int, copy_index: int, amount: float)

@rpc("any_peer", "call_remote", "reliable", CH_COMBAT)
func request_world_event_copy_damage(mission_id: int, copy_index: int, amount: float) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	world_event_copy_damage_requested.emit(mission_id, copy_index, _sane_f(amount, 0.0, MAX_REQUEST_DAMAGE))

signal world_event_copy_knockback_requested(mission_id: int, copy_index: int, dir: Vector2, distance: float)

@rpc("any_peer", "call_remote", "reliable")
func request_world_event_copy_knockback(mission_id: int, copy_index: int, dir: Vector2, distance: float) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	world_event_copy_knockback_requested.emit(mission_id, copy_index, dir, distance)

signal world_event_copy_swing(mission_id: int, copy_index: int, slot: int, dir: Vector2, target_pos: Vector2, crit: bool)

@rpc("any_peer", "call_remote", "unreliable")
func broadcast_world_event_copy_swing(mission_id: int, copy_index: int, slot: int, dir: Vector2, target_pos: Vector2, crit: bool) -> void:
	if not _from_host():
		return
	world_event_copy_swing.emit(mission_id, copy_index, clampi(slot, 0, 31), dir, target_pos, crit)

@rpc("any_peer", "call_remote", "unreliable")
func broadcast_world_event_copy_bolt(from_pos: Vector2, to_pos: Vector2, weapon_key: String = "") -> void:
	if not _from_host():
		return
	load("res://scripts/mission_player_copy.gd").spawn_bolt(from_pos, to_pos, 0.0, null, true, weapon_key)


signal world_event_target_state(mission_id: int, target_index: int, pos: Vector2, health_ratio: float, shield_ratio: float)
signal world_event_target_dead(mission_id: int, target_index: int, vanished: bool)
signal world_event_target_damage_requested(mission_id: int, target_index: int, amount: float)

@rpc("any_peer", "call_remote", "unreliable")
func broadcast_world_event_target_state(mission_id: int, target_index: int, pos: Vector2, health_ratio: float, shield_ratio: float) -> void:
	if not _from_host():
		return
	world_event_target_state.emit(mission_id, target_index, pos, health_ratio, shield_ratio)

@rpc("any_peer", "call_remote", "reliable")
func broadcast_world_event_target_dead(mission_id: int, target_index: int, vanished: bool = false) -> void:
	if not _from_host():
		return
	world_event_target_dead.emit(mission_id, target_index, vanished)

@rpc("any_peer", "call_remote", "reliable", CH_COMBAT)
func request_world_event_target_damage(mission_id: int, target_index: int, amount: float) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	world_event_target_damage_requested.emit(mission_id, target_index, _sane_f(amount, 0.0, MAX_REQUEST_DAMAGE))


@rpc("any_peer", "call_remote", "reliable")
func remove_drop(network_id: int) -> void:
	if not _from_host():
		return
	if _visual_drops.has(network_id):
		var drop = _visual_drops[network_id]
		_visual_drops.erase(network_id)
		if is_instance_valid(drop):
			drop.queue_free()


@rpc("any_peer", "call_remote", "reliable")
func remove_drops_batch(drop_ids: Array) -> void:
	if not _from_host():
		return
	for drop_id in drop_ids:
		var net_id: int = int(drop_id)
		if _visual_drops.has(net_id):
			var drop = _visual_drops[net_id]
			_visual_drops.erase(net_id)
			if is_instance_valid(drop):
				drop.queue_free()


func discard_visual_drop(network_id: int) -> void:
	_visual_drops.erase(network_id)


func queue_remove_drop(drop_network_id: int) -> void:
	if not is_host or drop_network_id <= 0:
		return
	if not _pending_removed_drops.has(drop_network_id):
		_pending_removed_drops.append(drop_network_id)


func _process_batched_syncs(delta: float) -> void:
	if _pending_xp_sync:
		_xp_sync_timer += delta
		if _xp_sync_timer >= XP_SYNC_INTERVAL:
			_xp_sync_timer = 0.0
			_pending_xp_sync = false
			sync_team_xp.rpc(GameManager.team_xp, GameManager.team_xp_needed, GameManager.team_level)

	if not _pending_removed_drops.is_empty():
		_drop_remove_timer += delta
		if _drop_remove_timer >= DROP_REMOVE_INTERVAL or _pending_removed_drops.size() >= 15:
			_drop_remove_timer = 0.0
			var batch_to_send: Array = _pending_removed_drops.duplicate()
			_pending_removed_drops.clear()
			if batch_to_send.size() == 1:
				remove_drop.rpc(int(batch_to_send[0]))
			elif batch_to_send.size() > 1:
				remove_drops_batch.rpc(batch_to_send)


@rpc("any_peer", "call_remote", "reliable")
func broadcast_wave_fx(from_pos: Vector2, target_node_path: String, wave_type: String, caster_peer_id: int = 0, target_peer_id: int = 0) -> void:
	if not _has_world_scene():
		return
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	var caster: Node2D = _find_remote_player(caster_peer_id) if caster_peer_id > 0 else null
	var target: Node2D = null
	if target_peer_id > 0:
		if my_id == target_peer_id:
			target = get_tree().get_first_node_in_group("player") as Node2D
		else:
			target = _find_remote_player(target_peer_id)
	if target == null:
		target = get_tree().root.get_node_or_null(target_node_path) as Node2D
	if wave_type == "heal" or wave_type == "shield":
		MelekBondScript.pulse_on(target, wave_type)
		return
	var wave_scene: PackedScene = load("res://scenes/fx_wave_beam.tscn")
	if wave_scene:
		var wave: Node2D = wave_scene.instantiate() as Node2D
		get_tree().current_scene.add_child(wave)
		if wave.has_method("setup"):
			wave.setup(from_pos, target, wave_type, caster)


func _resolve_aura_target(target_peer_id: int) -> Node2D:
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if target_peer_id <= 0:
		return null
	if my_id == target_peer_id:
		return get_tree().get_first_node_in_group("player") as Node2D
	return _find_remote_player(target_peer_id)


@rpc("any_peer", "call_remote", "reliable")
func broadcast_ally_aura_start(caster_peer_id: int, target_peer_id: int, aura_type: String, hand_code: int = 0) -> void:
	var target: Node2D = _resolve_aura_target(target_peer_id)
	if target and target.has_method("start_ally_aura_fx"):
		var caster: Node2D = _find_remote_player(caster_peer_id) if caster_peer_id > 0 else null
		target.start_ally_aura_fx(aura_type, caster, hand_code)


@rpc("any_peer", "call_remote", "reliable")
func broadcast_ally_aura_stop(target_peer_id: int, aura_type: String) -> void:
	var target: Node2D = _resolve_aura_target(target_peer_id)
	if target and target.has_method("stop_ally_aura_fx"):
		target.stop_ally_aura_fx(aura_type)


var _enemies_by_net_id: Dictionary = {}


func register_enemy_net_id(enemy: Node, network_id: int) -> void:
	if network_id <= 0 or enemy == null:
		return
	_enemies_by_net_id[network_id] = enemy
	enemy.tree_exited.connect(_on_registered_enemy_exited.bind(network_id, enemy.get_instance_id()), CONNECT_ONE_SHOT)


func _on_registered_enemy_exited(network_id: int, instance_id: int) -> void:
	var cur: Variant = _enemies_by_net_id.get(network_id)
	if cur == null or not is_instance_valid(cur) or (cur as Object).get_instance_id() == instance_id:
		_enemies_by_net_id.erase(network_id)


func find_enemy_by_net_id(network_id: int) -> Node:
	if network_id <= 0:
		return null
	var e: Variant = _enemies_by_net_id.get(network_id)
	if e != null and is_instance_valid(e) and (e as Node).is_inside_tree():
		return e as Node
	return null


const DamageNumbersRef := preload("res://scripts/damage_numbers.gd")


@rpc("any_peer", "call_remote", "reliable", CH_COMBAT)
func request_enemy_damage(network_id: int, amount: float, is_crit: bool, shield_pen_percent: float, sep: bool = false, ally: bool = false, cut: int = 0) -> void:
	if not is_host or get_tree().paused or _from_unadmitted_peer():
		return
	amount = _sane_f(amount, 0.0, MAX_REQUEST_DAMAGE)
	shield_pen_percent = _sane_f(shield_pen_percent, 0.0, 100.0)
	var target_enemy: Node = find_enemy_by_net_id(network_id)
	if target_enemy and is_instance_valid(target_enemy) and target_enemy.has_method("take_damage_host"):
		var attacker_id: int = multiplayer.get_remote_sender_id()
		DamageNumbersRef.separate_hits = sep
		Enemy.ally_hit_next = ally
		Enemy.cut_hit_next = clampi(cut, 0, 2)
		target_enemy.take_damage_host(amount, is_crit, shield_pen_percent, attacker_id)
		Enemy.ally_hit_next = false
		Enemy.cut_hit_next = 0
		DamageNumbersRef.separate_hits = false


@rpc("any_peer", "call_remote", "unreliable")
func request_enemy_knockback(network_id: int, dir: Vector2, distance: float) -> void:
	if not is_host or get_tree().paused or _from_unadmitted_peer():
		return
	var target_enemy: Node = find_enemy_by_net_id(network_id)
	if target_enemy and is_instance_valid(target_enemy) and target_enemy.has_method("apply_knockback_distance"):
		target_enemy.apply_knockback_distance(dir, _sane_f(distance, 0.0, MAX_REQUEST_KNOCKBACK))


@rpc("any_peer", "call_remote", "unreliable")
func request_rift_pull(at: Vector2) -> void:
	if not is_host or get_tree().paused or _from_unadmitted_peer() or not at.is_finite():
		return
	load("res://scripts/rift_pull.gd").start(get_tree(), at)


@rpc("any_peer", "call_remote", "unreliable")
func request_enemy_knockback_force(network_id: int, dir: Vector2, force: float) -> void:
	if not is_host or get_tree().paused or _from_unadmitted_peer():
		return
	var target_enemy: Node = find_enemy_by_net_id(network_id)
	if target_enemy and is_instance_valid(target_enemy) and target_enemy.has_method("apply_knockback_force"):
		target_enemy.apply_knockback_force(dir, _sane_f(force, 0.0, MAX_REQUEST_FORCE))


@rpc("any_peer", "call_remote", "reliable", CH_COMBAT)
func request_enemy_skill_push(network_id: int, dir: Vector2, distance: float) -> void:
	if not is_host or get_tree().paused or _from_unadmitted_peer():
		return
	var target_enemy: Node = find_enemy_by_net_id(network_id)
	if target_enemy and is_instance_valid(target_enemy) and target_enemy.has_method("apply_skill_push"):
		target_enemy.apply_skill_push(dir, clampf(distance, 0.0, 400.0), true)


@rpc("any_peer", "call_remote", "reliable")
func request_enemy_launch(network_id: int, dir: Vector2, push: float, hop: float) -> void:
	if not is_host or get_tree().paused or _from_unadmitted_peer():
		return
	var target_enemy: Node = find_enemy_by_net_id(network_id)
	if target_enemy and is_instance_valid(target_enemy) and target_enemy.has_method("apply_launch") and dir.is_finite():
		target_enemy.apply_launch(dir, _sane_f(push, 0.0, 60.0), _sane_f(hop, 0.0, 24.0))


@rpc("any_peer", "call_remote", "reliable")
func notify_kill_passive(is_boss_kill: bool, death_pos: Vector2 = Vector2.ZERO, cut: int = 0) -> void:
	if not _from_host():
		return
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if local_player and local_player.has_method("on_enemy_killed_remote"):
		local_player.on_enemy_killed_remote(is_boss_kill, death_pos, cut)


@rpc("any_peer", "call_remote", "reliable", CH_COMBAT)
func request_enemy_element(network_id: int, kind: String, params: Dictionary) -> void:
	if not is_host or get_tree().paused or _from_unadmitted_peer():
		return
	var target_enemy: Node = find_enemy_by_net_id(network_id)
	if target_enemy and is_instance_valid(target_enemy) and target_enemy.has_method("apply_element_host"):
		target_enemy.apply_element_host(kind, params, multiplayer.get_remote_sender_id())


@rpc("any_peer", "call_remote", "reliable")
func enchant_event(event: String, data: Dictionary) -> void:
	if not _from_host():
		return
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if local_player and local_player.has_method("on_enchant_event"):
		local_player.on_enchant_event(event, data)


@rpc("any_peer", "call_remote", "unreliable")
func broadcast_enchant_fx(kind: String, pos: Vector2, data: Dictionary) -> void:
	if not _has_world_scene():
		return
	EnchantFxScript.spawn(get_tree(), kind, pos, data)


const BLEED_MAX_PER_MSG := 64
const BleedWoundFxScript := preload("res://scripts/bleed_wound_fx.gd")


@rpc("any_peer", "call_remote", "reliable")
func broadcast_bleed_wounds(ids: PackedInt32Array, info: PackedByteArray) -> void:
	apply_bleed_wounds(ids, info, multiplayer.get_remote_sender_id())


func apply_bleed_wounds(ids: PackedInt32Array, info: PackedByteArray, source: int) -> void:
	if get_tree().current_scene == null or ids.size() > BLEED_MAX_PER_MSG or info.size() != ids.size() * 3:
		return
	for i in ids.size():
		var e: Node = find_enemy_by_net_id(ids[i])
		if e != null:
			BleedWoundFxScript.show_on(e, info[i * 3], float(info[i * 3 + 1]) / 10.0, source, float(info[i * 3 + 2]) / 10.0, true)


@rpc("any_peer", "call_remote", "reliable")
func broadcast_enchant_area(kind: String, pos: Vector2, data: Dictionary) -> void:
	if not _has_world_scene():
		return
	EnchantFxScript.spawn(get_tree(), kind, pos, data)


@rpc("any_peer", "call_remote", "reliable", CH_COMBAT)
func request_enemy_effect(network_id: int, effect_type: String, param1: float, param2: float, param3: float) -> void:
	if not is_host or get_tree().paused or _from_unadmitted_peer():
		return
	var target_enemy: Node = find_enemy_by_net_id(network_id)
	if not target_enemy or not is_instance_valid(target_enemy):
		return
	var peer_param: int = int(_sane_f(param2, 0.0, MAX_PEER_ID))
	param1 = _sane_f(param1, -MAX_REQUEST_PARAM, MAX_REQUEST_PARAM)
	param2 = _sane_f(param2, -MAX_REQUEST_PARAM, MAX_REQUEST_PARAM)
	param3 = _sane_f(param3, -MAX_REQUEST_PARAM, MAX_REQUEST_PARAM)
	if CONTROL_EFFECTS.has(effect_type):
		param1 = clampf(param1, 0.0, MAX_REQUEST_CONTROL_SEC)
	var prev_applier: int = Enemy.dot_applier
	Enemy.dot_applier = multiplayer.get_remote_sender_id()
	match effect_type:
		"poison":
			if target_enemy.has_method("apply_poison"):
				target_enemy.apply_poison(param1, param2, param3)
		"burn":
			if target_enemy.has_method("apply_burn"):
				target_enemy.apply_burn(param1, param3)
		"bleed":
			if target_enemy.has_method("apply_bleed"):
				target_enemy.apply_bleed(param1, int(param2), int(param3))
		"chill":
			if target_enemy.has_method("apply_chill"):
				target_enemy.apply_chill(int(param1))
		"mark":
			if target_enemy.has_method("apply_mark_stack"):
				target_enemy.apply_mark_stack(int(param1))
		"slow":
			if target_enemy.has_method("apply_slow"):
				target_enemy.apply_slow(param1, param2, param3 > 0.5)
		"madness":
			if target_enemy.has_method("apply_madness"):
				target_enemy.apply_madness(param1)
		"root":
			if target_enemy.has_method("apply_root"):
				target_enemy.apply_root(param1, int(param2))
		"bee_poison":
			if target_enemy.has_method("apply_bee_poison"):
				target_enemy.apply_bee_poison(param1, param2 > 0.5)
		"stun":
			if target_enemy.has_method("apply_stun"):
				target_enemy.apply_stun(param1)
		"freeze":
			if target_enemy.has_method("apply_freeze_full"):
				target_enemy.apply_freeze_full(param1, param2 > 0.5)
		"shield_drain":
			if target_enemy.has_method("drain_item_shield"):
				target_enemy.drain_item_shield(clampf(param1, 0.0, 0.5))
		"pembe_prison":
			if target_enemy.has_method("apply_pembe_prison"):
				target_enemy.apply_pembe_prison(param1, maxf(param2, 0.0))
		"fear":
			if target_enemy.has_method("apply_fear"):
				target_enemy.apply_fear(Vector2(param2, param3), param1)
		"fear_wander":
			if target_enemy.has_method("apply_fear_wander"):
				target_enemy.apply_fear_wander(param1, param2 > 0.5)
		"taunt":
			if target_enemy.has_method("apply_taunt"):
				var taunter_peer: int = peer_param
				var taunter: Node = _find_player_by_peer_id(taunter_peer) if taunter_peer > 0 else null
				target_enemy.apply_taunt(param1, taunter as Node2D)
		"taunt_ally":
			if target_enemy.has_method("apply_taunt") and peer_param > 0:
				var owner_rp: RemotePlayer = _find_remote_player(peer_param)
				var golem: Node2D = owner_rp.get_newest_golem_visual() if owner_rp != null else null
				if golem != null:
					target_enemy.apply_taunt(param1, golem)
		"taunt_ayi":
			if target_enemy.has_method("apply_taunt") and peer_param > 0:
				var bear_rp: RemotePlayer = _find_remote_player(peer_param)
				var bear: Node2D = bear_rp.ensure_ayi_pet() if bear_rp != null else null
				if bear != null and bear.get("taunt_closed") != true and bear.can_pull(target_enemy, bear):
					target_enemy.apply_taunt(param1, bear)
	Enemy.dot_applier = prev_applier


@rpc("any_peer", "call_remote", "unreliable", CH_ENEMY_FX)
func broadcast_enemy_vfx_fast(network_id: int, vfx_type: String, extra_data: Dictionary = {}) -> void:
	broadcast_enemy_vfx(network_id, vfx_type, extra_data)


const DOT_CREDIT_INTERVAL := 1.0
var _dot_credit: Dictionary = {}
var _dot_credit_timer: float = 0.0


func queue_dot_credit(peer_id: int, source: String, amount: float) -> void:
	var by_source: Dictionary = _dot_credit.get(peer_id, {})
	var row: Array = by_source.get(source, [0.0, 0])
	row[0] = float(row[0]) + amount
	row[1] = int(row[1]) + 1
	by_source[source] = row
	_dot_credit[peer_id] = by_source


func flush_dot_credit() -> void:
	if _dot_credit.is_empty():
		return
	if is_multiplayer_active and is_host and multiplayer.has_multiplayer_peer():
		var connected: PackedInt32Array = multiplayer.get_peers()
		for peer_id in _dot_credit:
			if connected.has(int(peer_id)):
				receive_dot_credit.rpc_id(int(peer_id), _dot_credit[peer_id])
	_dot_credit.clear()


@rpc("any_peer", "call_remote", "reliable", CH_COMBAT)
func receive_dot_credit(by_source: Dictionary) -> void:
	if not _from_host():
		return
	apply_dot_credit(by_source)


func apply_dot_credit(by_source: Dictionary) -> void:
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if local_player == null or not ("match_damage_dealt" in local_player):
		return
	for source in by_source:
		var row: Variant = by_source[source]
		if not (row is Array) or (row as Array).size() < 2:
			continue
		var amount: float = float(row[0])
		if not is_finite(amount) or amount <= 0.0:
			continue
		local_player.match_damage_dealt += amount
		BalanceLogScript.on_hit(str(source), amount, false, maxi(1, int(row[1])))


@rpc("any_peer", "call_remote", "reliable", CH_ENEMY_FX)
func broadcast_enemy_vfx(network_id: int, vfx_type: String, extra_data: Dictionary = {}) -> void:
	if not _from_host():
		return
	var target_enemy: Node = find_enemy_by_net_id(network_id)
	if not target_enemy or not is_instance_valid(target_enemy):
		return
	match vfx_type:
		"launch":
			if target_enemy.has_method("show_launch"):
				target_enemy.show_launch(clampf(float(extra_data.get("h", 0.0)), 0.0, 24.0))
		"shock_start":
			if target_enemy.has_method("_spawn_shock_status_fx"):
				target_enemy._spawn_shock_status_fx()
		"shock_stop":
			if target_enemy.has_method("_remove_shock_status_fx"):
				target_enemy._remove_shock_status_fx()
		"poison_start":
			if target_enemy.has_method("_spawn_poison_status_fx"):
				target_enemy._spawn_poison_status_fx()
		"poison_stop":
			if target_enemy.has_method("_remove_poison_status_fx"):
				target_enemy._remove_poison_status_fx()
		"pembe_prison":
			if target_enemy.has_method("show_pembe_prison"):
				target_enemy.show_pembe_prison(float(extra_data.get("duration", 3.0)))
		"pembe_prison_stop":
			if target_enemy.has_method("hide_pembe_prison"):
				target_enemy.hide_pembe_prison()
		"freeze_start":
			if target_enemy.has_method("_spawn_freeze_status_fx"):
				var freeze_duration: float = float(extra_data.get("duration", 5.0))
				target_enemy._spawn_freeze_status_fx(freeze_duration)
		"freeze_stop":
			if target_enemy.has_method("_remove_freeze_status_fx"):
				target_enemy._remove_freeze_status_fx()
		"stun_start":
			if target_enemy.has_method("_spawn_stun_status_fx"):
				var duration: float = float(extra_data.get("duration", 3.0))
				target_enemy._spawn_stun_status_fx(duration)
		"stun_stop":
			if target_enemy.has_method("_remove_stun_status_fx"):
				target_enemy._remove_stun_status_fx()
		"fear_start":
			if target_enemy.has_method("_spawn_fear_status_fx"):
				target_enemy._spawn_fear_status_fx(float(extra_data.get("duration", 3.0)))
		"fear_stop":
			if target_enemy.has_method("_remove_fear_status_fx"):
				target_enemy._remove_fear_status_fx()
		"boss_retreat":
			if target_enemy.has_method("_mark_retreating"):
				target_enemy._mark_retreating()
		"taunt_start":
			if target_enemy.has_method("_spawn_taunt_status_fx"):
				target_enemy._spawn_taunt_status_fx(float(extra_data.get("duration", 5.0)))
		"taunt_stop":
			if target_enemy.has_method("_remove_taunt_status_fx"):
				target_enemy._remove_taunt_status_fx()
		"brush_search_start":
			if target_enemy.has_method("_spawn_brush_search_fx"):
				target_enemy._spawn_brush_search_fx()
		"brush_search_stop":
			if target_enemy.has_method("_remove_brush_search_fx"):
				target_enemy._remove_brush_search_fx()
		"brush_alert":
			if target_enemy.has_method("_spawn_brush_alert_fx"):
				target_enemy._spawn_brush_alert_fx()
		"root_start":
			if target_enemy.has_method("_spawn_entangle_fx"):
				target_enemy._spawn_entangle_fx(float(extra_data.get("duration", 4.0)), int(extra_data.get("style", 0)))
		"root_stop":
			if target_enemy.has_method("_remove_entangle_fx"):
				target_enemy._remove_entangle_fx()
		"burn_start":
			if target_enemy.has_method("_spawn_burn_status_fx"):
				target_enemy._spawn_burn_status_fx()
		"burn_stop":
			if target_enemy.has_method("_remove_burn_status_fx"):
				target_enemy._remove_burn_status_fx()
		"mad_start":
			if target_enemy.has_method("_spawn_mad_status_fx"):
				target_enemy._spawn_mad_status_fx(float(extra_data.get("duration", 4.0)))
		"mad_stop":
			if target_enemy.has_method("_remove_mad_status_fx"):
				target_enemy._remove_mad_status_fx()
		"slow_start":
			if target_enemy.has_method("_spawn_slow_status_fx"):
				var slow_fx_duration: float = float(extra_data.get("duration", 1.5))
				target_enemy._spawn_slow_status_fx(slow_fx_duration)
		"slow_stop":
			if target_enemy.has_method("_remove_slow_status_fx"):
				target_enemy._remove_slow_status_fx()
		"frost_slow_start":
			if target_enemy.has_method("_spawn_frost_chill_fx"):
				target_enemy._spawn_frost_chill_fx(float(extra_data.get("duration", 6.0)), bool(extra_data.get("tint_only", false)))
		"bleed":
			if target_enemy.has_method("_spawn_bleed_fx"):
				target_enemy._spawn_bleed_fx()
		"rage_start":
			if target_enemy.has_method("_enter_rage_mode"):
				target_enemy._enter_rage_mode()
		"ghost_vanish", "ghost_reveal", "vampire_blink", "surge":
			if target_enemy.has_method("on_ability_vfx"):
				target_enemy.on_ability_vfx(vfx_type, extra_data)
		"minotaur_pose", "minotaur_impact":
			if target_enemy.has_method("on_ability_vfx"):
				target_enemy.on_ability_vfx(vfx_type, extra_data)
		"worm_setup", "worm_pose", "worm_face", "worm_strike", "worm_rumble", "worm_growl", "worm_ambient", "boss_event":
			if target_enemy.has_method("on_ability_vfx"):
				target_enemy.on_ability_vfx(vfx_type, extra_data)
		"chill_tint":
			if target_enemy.has_method("_refresh_chill_tint"):
				target_enemy._refresh_chill_tint()
		"damage_number":
			if target_enemy.has_method("_spawn_floating_text"):
				var dmg_val: float = float(extra_data.get("amount", 0.0))
				var dmg_crit: bool = extra_data.get("is_crit", false)
				DamageNumbersRef.separate_hits = bool(extra_data.get("sep", false))
				target_enemy._spawn_floating_text(dmg_val, dmg_crit, String(extra_data.get("dot", "")))
				DamageNumbersRef.separate_hits = false
		"attack_state":
			if target_enemy.has_method("_enter_state_networked"):
				target_enemy._enter_state_networked()
		"hit_flash":
			if target_enemy.has_method("_play_hit_flash_networked"):
				target_enemy._play_hit_flash_networked()
		"death_state":
			if extra_data.has("q"):
				if target_enemy.has_method("dismiss_without_reward"):
					target_enemy.dismiss_without_reward()
			elif target_enemy.has_method("die"):
				if "_gib_hint" in target_enemy:
					target_enemy._gib_hint = int(extra_data.get("g", 0))
				target_enemy.die()


@rpc("any_peer", "call_remote", "reliable")
func broadcast_pet_spawn(player_id: int, pet_scene: String, instance_id: String) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	var attempts: int = 0
	while not rp and attempts < 5:
		await get_tree().create_timer(0.5).timeout
		if not is_inside_tree():
			return
		rp = _find_remote_player(player_id)
		attempts += 1
	if not rp:
		return
	if rp.has_method("_spawn_pet_visual"):
		rp._spawn_pet_visual(pet_scene, instance_id)


@rpc("any_peer", "call_remote", "reliable")
func broadcast_pet_despawn(player_id: int, instance_id: String) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	if not rp:
		return
	if rp.has_method("_despawn_pet_visual"):
		rp._despawn_pet_visual(instance_id)


@rpc("any_peer", "call_remote", "unreliable")
func broadcast_pet_state(player_id: int, instance_id: String, pos: Vector2, is_attacking: bool, health_ratio: float = -1.0, shield_ratio: float = -1.0, sprite_row: int = -1, teleport: bool = false) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	if not rp:
		return
	if rp.has_method("_update_pet_visual_state"):
		rp._update_pet_visual_state(instance_id, pos, is_attacking, health_ratio, shield_ratio, sprite_row, teleport)


@rpc("any_peer", "call_remote", "reliable")
func broadcast_oakley_vine_spawn(player_id: int, instance_id: String, from_pos: Vector2, toward: Vector2, delay: float) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	if not rp:
		return
	if rp.has_method("_spawn_vine_visual"):
		rp._spawn_vine_visual(instance_id, from_pos, toward, delay)


@rpc("any_peer", "call_remote", "reliable")
func broadcast_oakley_vine_despawn(player_id: int, instance_id: String) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	if not rp:
		return
	if rp.has_method("_despawn_vine_visual"):
		rp._despawn_vine_visual(instance_id)


@rpc("any_peer", "call_remote", "unreliable")
func broadcast_oakley_vine_state(player_id: int, instance_id: String, pos: Vector2) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	if not rp:
		return
	if rp.has_method("_update_vine_visual_state"):
		rp._update_vine_visual_state(instance_id, pos)


const NecroFxScript := preload("res://scripts/necro_fx.gd")


const RELIABLE_PLAYER_VFX := {
	"skill_scene": true, "skill_ring": true, "skill_burst": true, "teleport_snap": true, "speed_line": true,
	"beam_start": true, "beam_stop": true, "weapon_icon_visibility": true,
	"rbeam_start": true, "rbeam_stop": true,
	"oakley_flower_spawn": true, "oakley_flower_bond": true, "spirit_blink": true, "house_door": true,
	"weapon_reload": true,
	"weapon_ascend": true,
	"cadi_fx": true,
	"talon_shatter": true,
	"cadi_throw": true,
	"necro_order": true,
	"korsan_bomb": true,
	"korsan_gemi": true,
	"yildiz_kusagi": true,
	"shaman_kaya": true,
	"assasin_blink": true,
	"assasin_knot": true,
	"ninja": true,
	"assasin_passive": true,
	"oakley_tree": true,
	"oakley_tree_root": true,
	"oakley_revive": true,
	"kemik_charges": true,
	"gib": true,
}
const FxMelekSparkleScript := preload("res://scripts/fx_melek_heal_sparkle.gd")
const AllyFxDensity := preload("res://scripts/ally_fx_density.gd")
const FxSovalyeEchoScript := preload("res://scripts/fx_sovalye_echo.gd")
const MelekBondScript := preload("res://scripts/melek_bond_fx.gd")


func send_player_vfx(player_id: int, vfx_type: String, pos: Vector2, extra_data: Dictionary) -> void:
	if RELIABLE_PLAYER_VFX.has(vfx_type):
		broadcast_player_vfx_reliable.rpc(player_id, vfx_type, pos, extra_data)
	else:
		broadcast_player_vfx.rpc(player_id, vfx_type, pos, extra_data)


@rpc("any_peer", "call_remote", "reliable")
func broadcast_player_vfx_reliable(player_id: int, vfx_type: String, pos: Vector2, extra_data: Dictionary) -> void:
	broadcast_player_vfx(player_id, vfx_type, pos, extra_data)


@rpc("any_peer", "call_remote", "unreliable")
func broadcast_player_vfx(player_id: int, vfx_type: String, pos: Vector2, extra_data: Dictionary) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	if not rp:
		return
	if extra_data.has("mc") and (vfx_type.begins_with("beam_") or vfx_type.begins_with("rbeam_")):
		rp._mirror_beam_vfx(vfx_type, pos, extra_data)
		return
	match vfx_type:
		"talon_shatter":
			var shards: Variant = extra_data.get("s", [])
			if shards is Array:
				(load("res://scripts/fx_talon_shatter.gd") as GDScript).call("spawn", get_tree(), shards)
		"house_door":
			var house: Node = get_tree().current_scene.get_node_or_null("HouseInterior") if get_tree().current_scene != null else null
			if house != null and house.has_method("play_remote_door"):
				house.call("play_remote_door", int(extra_data.get("m", 1)))
		"gib":
			var gd: Variant = extra_data.get("d", Vector2.ZERO)
			rp.apply_gib(StringName(str(extra_data.get("a", ""))), int(extra_data.get("f", 0)), int(extra_data.get("s", 0)),
				gd if gd is Vector2 else Vector2.ZERO)
		"melek_sparkle":
			var my_id: int = multiplayer.get_unique_id()
			for pid in (extra_data.get("peers", []) as Array):
				var host_node: Node = get_tree().get_first_node_in_group("player") if int(pid) == my_id else _find_remote_player(int(pid))
				if host_node != null and is_instance_valid(host_node):
					host_node.add_child(FxMelekSparkleScript.new())
		"muzzle_flash":
			var scene_path: String = str(extra_data.get("scene_path", ""))
			if scene_path.is_empty():
				return
			if not _vfx_scene_ok(scene_path):
				return
			var fx_scene: PackedScene = load(scene_path) as PackedScene
			if not fx_scene:
				return
			var fx: Node2D = fx_scene.instantiate() as Node2D
			get_tree().current_scene.add_child(fx)
			fx.global_position = pos
			fx.rotation = float(extra_data.get("rotation", 0.0))
			AllyFxDensity.soften(fx, rp)
		"speed_line":
			var sl_scene_path: String = str(extra_data.get("scene_path", ""))
			if sl_scene_path.is_empty() or not _vfx_scene_ok(sl_scene_path):
				return
			var sl_scene: PackedScene = load(sl_scene_path) as PackedScene
			if not sl_scene:
				return
			var sl_fx: Node2D = sl_scene.instantiate() as Node2D
			get_tree().current_scene.add_child(sl_fx)
			sl_fx.global_position = pos
			if sl_fx.has_method("setup"):
				sl_fx.setup(Vector2(extra_data.get("direction", Vector2.LEFT)), Color(extra_data.get("color", Color(1.0, 0.9, 0.2, 0.8))))
		"skill_burst":
			if rp.has_method("_spawn_burst_vfx"):
				rp._spawn_burst_vfx(float(extra_data.get("radius", 80.0)), Color(extra_data.get("color", Color.WHITE)))
		"skill_ring":
			if rp.has_method("_spawn_ring_vfx"):
				rp._spawn_ring_vfx(float(extra_data.get("radius", 120.0)), Color(extra_data.get("color", Color.WHITE)))
		"skill_scene":
			var scene_path: String = str(extra_data.get("scene_path", ""))
			if scene_path.is_empty() or not _vfx_scene_ok(scene_path):
				return
			var skill_scene: PackedScene = load(scene_path) as PackedScene
			if not skill_scene:
				return
			var skill_fx: Node = skill_scene.instantiate()
			var skill_props: Dictionary = extra_data.get("props", {})
			for prop_key in skill_props:
				skill_fx.set(prop_key, skill_props[prop_key])
			rp.add_child(skill_fx)
			if "position" in extra_data:
				skill_fx.set("position", Vector2(extra_data["position"]))
			if AllyFxDensity.is_personal_scene(scene_path):
				AllyFxDensity.soften(skill_fx, rp)
		"kemik_charges":
			for c in rp.get_children():
				if c.has_method("set_charges"):
					c.call("set_charges", int(extra_data.get("n", 0)))
		"yildiz_kusagi":
			(load("res://scripts/yildiz_kusagi_fx.gd") as GDScript).call("show_remote", rp, int(extra_data.get("n", 0)))
		"yinyang_idle":
			var yy: GDScript = preload("res://scripts/yinyang_book.gd")
			yy.spawn_idle_light(get_tree(), pos, yy.node_for_peer(get_tree(), int(extra_data.get("rcp", 0))), rp)
		"hitscan_impact":
			var scene_path: String = str(extra_data.get("scene_path", ""))
			if scene_path.is_empty() or not _vfx_scene_ok(scene_path):
				return
			var impact_scene: PackedScene = load(scene_path) as PackedScene
			if not impact_scene:
				return
			var impact_fx: Node2D = impact_scene.instantiate() as Node2D
			impact_fx.set_meta(&"cs_remote_copy", true)
			if extra_data.has("rotation"):
				impact_fx.rotation = float(extra_data["rotation"])
			if extra_data.has("fx_scale"):
				impact_fx.scale = Vector2.ONE * float(extra_data["fx_scale"])
			if extra_data.has("hit_mult"):
				impact_fx.scale *= float(extra_data["hit_mult"])
				preload("res://scripts/weapon_hit_fx.gd").apply(impact_fx)
			if bool(extra_data.get("no_crater", false)):
				impact_fx.set("leave_crater", false)
			if bool(extra_data.get("meteor_sfx", false)):
				impact_fx.set("play_sfx", true)
			get_tree().current_scene.add_child(impact_fx)
			impact_fx.global_position = pos
			if extra_data.has("modulate"):
				impact_fx.modulate = Color(extra_data["modulate"])
			if impact_fx.has_method("setup"):
				if bool(extra_data.get("setup_pos", false)):
					impact_fx.call("setup", pos)
				elif extra_data.has("radius"):
					impact_fx.call("setup", float(extra_data.get("radius", 80.0)), Color(extra_data.get("color", Color.WHITE)))
			if AllyFxDensity.is_personal_scene(scene_path):
				AllyFxDensity.soften(impact_fx, rp)
		"oakley_flower_spawn":
			var flower_scene: Script = load("res://scripts/oakley_flower.gd")
			if not flower_scene:
				return
			var flower := Node2D.new()
			flower.set_script(flower_scene)
			flower.set_meta(&"limbo_peer", player_id)
			get_tree().current_scene.add_child(flower)
			flower.global_position = pos
			if flower.has_method("setup"):
				flower.call("setup", float(extra_data.get("caster_damage_bonus", 0.0)), str(extra_data.get("flower_id", "")), float(extra_data.get("caster_heal_mult", 1.0)))
				flower.call("delay_birth")
		"oakley_flower_bond":
			var bond_scene: Script = load("res://scripts/fx_oakley_flower_bond.gd")
			if not bond_scene:
				return
			var bond := Node2D.new()
			bond.set_script(bond_scene)
			get_tree().current_scene.add_child(bond)
			if bond.has_method("setup"):
				bond.call("setup", pos, Vector2(extra_data.get("end_pos", pos)), _find_remote_player(player_id) if bool(extra_data.get("from_body", true)) else null)
		"chain_lightning":
			var chain_scene: PackedScene = load("res://scenes/fx_lightning_chain.tscn") as PackedScene
			if not chain_scene:
				return
			var chain_fx: Node2D = chain_scene.instantiate() as Node2D
			get_tree().current_scene.add_child(chain_fx)
			if chain_fx.has_method("setup_positions"):
				chain_fx.setup_positions(Vector2(extra_data.get("from_pos", pos)), pos)
			AllyFxDensity.soften(chain_fx, rp)
		"necro_fx":
			match str(extra_data.get("t", "")):
				"arrow":
					NecroFxScript.spawn_arrow(get_tree(), pos, Vector2(extra_data.get("to", pos)), bool(extra_data.get("g", false)))
				"fire":
					NecroFxScript.spawn_fire(get_tree(), pos, true)
				"reborn":
					NecroFxScript.spawn_reborn(get_tree(), pos)
		"necro_order":
			if rp.has_method("necro_order_visual"):
				rp.necro_order_visual(extra_data)
		"arcane_skull_bounce":
			var skull_scene: PackedScene = load("res://scenes/fx_arcane_skull_bounce.tscn") as PackedScene
			if not skull_scene:
				return
			var skull_fx: Node2D = skull_scene.instantiate() as Node2D
			skull_fx.scale = Vector2.ONE * float(extra_data.get("fx_scale", 1.0))
			skull_fx.set("hop", int(extra_data.get("hop", 0)))
			skull_fx.set("blast", bool(extra_data.get("blast", false)))
			get_tree().current_scene.add_child(skull_fx)
			if skull_fx.has_method("setup_positions"):
				skull_fx.setup_positions(Vector2(extra_data.get("from_pos", pos)), pos)
			AllyFxDensity.soften(skull_fx, rp)
		"melee_hit":
			var scene_path: String = str(extra_data.get("scene_path", ""))
			if scene_path.is_empty() or not _vfx_scene_ok(scene_path):
				return
			var hit_scene: PackedScene = load(scene_path) as PackedScene
			if not hit_scene:
				return
			var hit_fx: Node2D = hit_scene.instantiate() as Node2D
			get_tree().current_scene.add_child(hit_fx)
			hit_fx.global_position = pos
			hit_fx.rotation = float(extra_data.get("rotation", 0.0))
			var scale_mult: float = float(extra_data.get("scale_mult", 1.0))
			if scale_mult != 1.0:
				hit_fx.scale *= scale_mult
			AllyFxDensity.soften(hit_fx, rp)
			if bool(extra_data.get("hit_mult", false)):
				preload("res://scripts/weapon_hit_fx.gd").apply(hit_fx)
			var hit_sound_path: String = str(extra_data.get("sound_path", ""))
			if not hit_sound_path.is_empty() and ResourceLoader.exists(hit_sound_path):
				var hit_sound_res: AudioStream = load(hit_sound_path) as AudioStream
				if hit_sound_res:
					var hit_asp: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
					get_tree().current_scene.add_child(hit_asp)
					hit_asp.global_position = pos
					hit_asp.stream = hit_sound_res
					hit_asp.pitch_scale = float(extra_data.get("pitch", 1.0))
					hit_asp.volume_db = float(extra_data.get("volume_db", -10.0)) + AudioBuses.remote_weapon_db()
					hit_asp.max_distance = 900.0
					hit_asp.attenuation = 1.6
					hit_asp.finished.connect(hit_asp.queue_free)
					hit_asp.play()
		"beam_start":
			if rp.has_method("_start_beam_vfx"):
				rp._start_beam_vfx(str(extra_data.get("beam_type", "")), pos, extra_data)
		"beam_stop":
			if rp.has_method("_stop_beam_vfx"):
				rp._stop_beam_vfx()
		"beam_hit":
			if rp.has_method("_beam_hit_sfx"):
				rp._beam_hit_sfx(pos, extra_data)
		"beam_update":
			if rp.has_method("_update_beam_vfx"):
				var origin_pos: Vector2 = Vector2(extra_data.get("from_pos", Vector2.ZERO))
				rp._update_beam_vfx(pos, origin_pos)
		"rbeam_start":
			rp._start_rbeam_vfx(pos, extra_data)
		"rbeam_update":
			rp._update_rbeam_vfx(pos, extra_data)
		"rbeam_hit":
			rp._rbeam_hit(extra_data)
		"rbeam_stop":
			rp._stop_rbeam_vfx(true)
		"weapon_sound":
			var chain: Variant = extra_data.get("chain", null)
			if chain is Array:
				var rim_c: bool = bool(extra_data.get("rim", false))
				for st: Variant in (chain as Array).slice(0, 4):
					if not st is Dictionary:
						continue
					var sd: Dictionary = st
					var args: Array = [rp, str(sd.get("sound_path", "")), float(sd.get("pitch", 1.0)), float(sd.get("volume_db", -10.0)), rim_c, pos]
					var delay: float = clampf(float(sd.get("delay", 0.0)), 0.0, 1.5)
					if delay <= 0.0:
						callv("_play_remote_weapon_sound", args)
					else:
						get_tree().create_timer(delay).timeout.connect(Callable(self, "_play_remote_weapon_sound").bindv(args))
			var snd_path: String = str(extra_data.get("sound_path", ""))
			if not snd_path.is_empty():
				_play_remote_weapon_sound(rp, snd_path, float(extra_data.get("pitch", 1.0)), float(extra_data.get("volume_db", -10.0)),
						bool(extra_data.get("rim", false)), pos, float(extra_data.get("from", 0.0)))
		"kalkan_block":
			if rp.has_method("kalkan_block_remote"):
				rp.kalkan_block_remote(pos, Vector2(float(extra_data.get("dx", 0.0)), float(extra_data.get("dy", 0.0))))
		"weapon_recoil":
			if rp.has_method("_animate_weapon_recoil"):
				rp._animate_weapon_recoil(int(extra_data.get("slot_index", 0)))
		"weapon_icon_visibility":
			if rp.has_method("_set_weapon_icon_visible"):
				rp._set_weapon_icon_visible(int(extra_data.get("slot_index", -1)), bool(extra_data.get("visible", true)))
		"weapon_ascend":
			if rp.has_method("play_weapon_ascend"):
				rp.play_weapon_ascend(int(extra_data.get("slot_index", -1)), clampi(int(extra_data.get("t", 1)), 1, 5))
		"weapon_reload":
			if rp.has_method("_start_weapon_reload"):
				rp._start_weapon_reload(int(extra_data.get("slot_index", -1)), float(extra_data.get("d", 0.0)), int(extra_data.get("n", -1)))
		"weapon_fire":
			if rp.has_method("_animate_weapon_fire_full"):
				rp._animate_weapon_fire_full(extra_data)
			elif rp.has_method("_animate_weapon_fire"):
				var fire_dir: Vector2 = Vector2(float(extra_data.get("direction_x", 0.0)), float(extra_data.get("direction_y", -1.0)))
				rp._animate_weapon_fire(int(extra_data.get("slot_index", 0)), fire_dir, bool(extra_data.get("is_melee", false)), float(extra_data.get("attack_range", 100.0)))
		"paladin_barrier_flash":
			if rp._barrier_visual and is_instance_valid(rp._barrier_visual) and rp._barrier_visual.has_method("flash_from_angle"):
				rp._barrier_visual.flash_from_angle(float(extra_data.get("angle", 0.0)))
		"sovalye_echo":
			var echo_k: int = int(extra_data.get("k", 0))
			var echo_knight: Node2D = null
			if echo_k > 0 and echo_k == multiplayer.get_unique_id():
				echo_knight = get_tree().get_first_node_in_group("player") as Node2D
			elif echo_k > 0:
				echo_knight = _find_remote_player(echo_k)
			if echo_knight == null:
				return
			var echo_fx := FxSovalyeEchoScript.new()
			get_tree().current_scene.add_child(echo_fx)
			echo_fx.setup(rp, echo_knight, float(extra_data.get("a", PI)), bool(extra_data.get("b", false)))
		"shield_hit_flash":
			var flash_angle: float = float(extra_data.get("angle", 0.0))
			if bool(extra_data.get("with_ring", false)):
				var mfx: Node = rp.get_node_or_null("ManaShieldFx")
				if mfx and mfx.has_method("hit"):
					mfx.hit(flash_angle, bool(extra_data.get("broke", false)))
				var ob: Variant = rp.get("overhead_bar")
				if ob is Node and is_instance_valid(ob) and (ob as Node).has_method("guard_hit"):
					(ob as Node).call("guard_hit")
			elif rp.shield_visual and rp.shield_visual.has_method("flash"):
				rp.shield_visual.flash(flash_angle)
		"spirit_blink":
			var blink := Node2D.new()
			blink.set_script(load("res://scripts/fx_spirit_blink.gd"))
			get_tree().current_scene.add_child(blink)
			blink.call("setup", str(extra_data.get("kind", "streak")), pos, Vector2(extra_data.get("to", pos)), rp)
		"spirit_tank_zap":
			for c: Node in rp.get_children():
				if c.has_method("zap"):
					c.call("zap", pos)
					break
		"teleport_snap":
			if rp.has_method("snap_to_network_position"):
				rp.snap_to_network_position(pos)
		"pixel_burst":
			PixelDrawScript.spawn_burst(get_tree().current_scene, pos, str(extra_data.get("palette", "fire")), int(extra_data.get("count", 14)), float(extra_data.get("speed", 140.0)), float(extra_data.get("life", 0.5)))
		"vampir_fx":
			var vampir_kind: String = str(extra_data.get("kind", "hit"))
			var vampir_opts: Dictionary = {}
			if vampir_kind == "drain":
				vampir_opts["points"] = extra_data.get("points", PackedVector2Array())
				vampir_opts["sink"] = rp
				vampir_opts["face"] = str(extra_data.get("face", ""))
				var vampir_targets: Array = []
				for vampir_nid: int in extra_data.get("ids", PackedInt32Array()):
					vampir_targets.append(find_enemy_by_net_id(vampir_nid) if vampir_nid > 0 else null)
				vampir_opts["targets"] = vampir_targets
			elif vampir_kind == "bat_in" or vampir_kind == "bat_out" or vampir_kind == "r_open" or vampir_kind == "r_final":
				vampir_opts["follow"] = rp
			VampirMathScript.spawn_fx(get_tree().current_scene, vampir_kind, pos, vampir_opts)
		"cadi_fx":
			var cadi_kind: String = str(extra_data.get("kind", ""))
			if cadi_kind == "smoke":
				CadiMathScript.spawn_smoke(get_tree().current_scene, pos, false, {
					"life": float(extra_data.get("life", CadiMathScript.SMOKE_LIFE)),
					"size": float(extra_data.get("size", 1.0)),
					"owner_peer": player_id,
					"vert": bool(extra_data.get("vert", false)),
				})
			elif cadi_kind == "poof":
				CadiMathScript.spawn_poof(get_tree().current_scene, pos)
		"oakley_tree":
			OakleyTree.spawn(get_tree().current_scene, pos, null, {
				"dur": float(extra_data.get("dur", OakleyTree.DURATION)),
				"zone": float(extra_data.get("zone", 1.0)),
			})
		"oakley_revive":
			if int(extra_data.get("target", 0)) == multiplayer.get_unique_id():
				var revive_me: Node = get_tree().get_first_node_in_group("player")
				if revive_me != null and revive_me.has_method("receive_oakley_revive"):
					revive_me.call("receive_oakley_revive")
		"oakley_tree_root":
			OakleyTree.spawn_root_visuals(get_tree().current_scene, pos, PackedVector2Array(extra_data.get("to", PackedVector2Array())))
		"oakley_bee_charge":
			var bee_target: Node = find_enemy_by_net_id(int(extra_data.get("e", 0)))
			for c in rp.get_children():
				if c is OakleyBeeGuard and not c.is_queued_for_deletion():
					(c as OakleyBeeGuard).remote_charge(PackedInt32Array(extra_data.get("b", PackedInt32Array())), bee_target, pos)
		"shaman_kaya":
			rp.shaman_boulder_event(str(extra_data.get("op", "")), int(extra_data.get("id", 0)), pos, extra_data)
		"korsan_bomb":
			rp.korsan_bomb_event(str(extra_data.get("op", "")), int(extra_data.get("id", 0)), pos, int(extra_data.get("f", 0)))
		"korsan_gemi":
			rp.korsan_ship_event(str(extra_data.get("op", "")), int(extra_data.get("id", 0)), pos, extra_data)
		"cadi_throw":
			CadiMathScript.spawn_bottle(get_tree().current_scene, clampi(int(extra_data.get("potion", 0)), 0, CadiMathScript.POTION_COUNT - 1), pos,
					Vector2(extra_data.get("to", pos)), Callable(), {
				"duration": float(extra_data.get("duration", CadiMathScript.ZONE_DURATION)),
				"size": float(extra_data.get("size", 1.0)),
				"owner_peer": player_id,
			})
		"ninja":
			NinjaFxScript.remote_event(rp, str(extra_data.get("op", "")), pos, extra_data)
		"assasin_knot":
			rp.assasin_knot_event(str(extra_data.get("op", "")), extra_data)
		"assasin_blink":
			AssasinUltFxScript.spawn_blink(get_tree().current_scene, pos, bool(extra_data.get("vanish", true)))
		"assasin_passive":
			var asa_t: float = clampf(float(extra_data.get("t", 3.0)), 0.1, 30.0)
			if bool(extra_data.get("cap", false)):
				AssasinUltFxScript.cap_passive(rp, asa_t)
			else:
				AssasinUltFxScript.trigger_passive(rp, asa_t)
		"hadime_fx":
			var hadime_kind: String = str(extra_data.get("kind", ""))
			if hadime_kind == "curse":
				HadimeMathScript.spawn_fx(get_tree().current_scene, "curse", {
					"from": pos,
					"to": Vector2(extra_data.get("to", pos)),
					"target": find_enemy_by_net_id(int(extra_data.get("net_id", 0))),
				})
			elif hadime_kind == "ritual":
				HadimeMathScript.spawn_ritual(rp, str(extra_data.get("f", "down")), pos, clampf(float(extra_data.get("r", 1.0)), 0.5, 3.0))


func _has_world_scene() -> bool:
	var scene: Node = get_tree().current_scene
	return scene != null and not scene is Control


func _find_remote_player(player_id: int) -> RemotePlayer:
	if player_id < 0:
		var sm: Node = WeaponStandsScript.get_mgr(get_tree(), false)
		return (sm.call("puppet_for", -player_id) if sm != null else null) as RemotePlayer
	var main_node: Node = get_tree().current_scene
	if main_node and main_node.has_method("_get_or_spawn_remote_player"):
		return main_node._get_or_spawn_remote_player(player_id)
	if main_node and main_node.has_method("_get_remote_player"):
		return main_node._get_remote_player(player_id)
	if main_node == null:
		return null
	for child: Node in main_node.get_children():
		if child is RemotePlayer and child.peer_id == player_id:
			return child
	return null


var _hadime_holes: Dictionary = {}


@rpc("any_peer", "call_remote", "reliable")
func broadcast_hadime_black_hole(player_id: int, pos: Vector2, opts: Dictionary = {}) -> void:
	if not _has_world_scene():
		return
	var hole: Node2D = HadimeMathScript.spawn_black_hole(get_tree().current_scene, pos, false, is_host, Callable(), {
		"radius_mult": float(opts.get("r", 1.0)),
		"moving": bool(opts.get("mv", false)),
		"front_low": bool(opts.get("fl", false)),
		"owner_peer": player_id,
	})
	if hole != null:
		_hadime_holes[player_id] = hole


@rpc("any_peer", "call_remote", "unreliable")
func broadcast_hadime_hole_pos(player_id: int, pos: Vector2) -> void:
	var hole: Variant = _hadime_holes.get(player_id)
	if hole == null or not is_instance_valid(hole):
		_hadime_holes.erase(player_id)
		return
	if (hole as Node).has_method("set_net_target"):
		(hole as Node).call("set_net_target", pos)


@rpc("any_peer", "call_remote", "reliable")
func broadcast_pembe_wall(player_id: int, wall_id: int, dir: Vector2, feet: Vector2, hp_max: float, explode: bool, amp: bool, reach: float) -> void:
	if not _has_world_scene():
		return
	spawn_pembe_wall(get_tree().current_scene, player_id, wall_id, dir, feet, hp_max, false, is_host, Callable(), explode, Callable(), amp, reach)


@rpc("any_peer", "call_remote", "reliable")
func request_pembe_mass_fear(origin: Vector2, duration: float) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	pembe_mass_fear(origin, clampf(duration, 0.0, 5.0))


func pembe_mass_fear(origin: Vector2, duration: float) -> void:
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e.get("is_dead") != true and e.has_method("apply_fear"):
			e.call("apply_fear", origin, duration)


func spawn_pembe_wall(parent: Node, player_id: int, wall_id: int, dir: Vector2, feet: Vector2, hp_max: float, authoritative: bool,
		block_authority: bool, on_sweep_hit: Callable = Callable(), explode: bool = false, on_end: Callable = Callable(), amp: bool = false,
		reach: float = 0.0) -> Node2D:
	if parent == null or not is_instance_valid(parent):
		return null
	var w: Node2D = PembeWallScript.new()
	w.name = "PembeWall_%d_%d" % [player_id, wall_id]
	w.set("owner_peer", player_id)
	w.set("wall_id", wall_id)
	w.set("dir", dir)
	w.set("caster_feet", feet)
	w.set("hp_max", maxf(1.0, hp_max))
	w.set("authoritative", authoritative)
	w.set("block_authority", block_authority)
	w.set("on_sweep_hit", on_sweep_hit)
	w.set("explode", explode)
	w.set("on_end", on_end)
	w.set("amp", amp)
	w.set("reach", reach)
	if block_authority:
		w.set("on_hit_event", _on_pembe_wall_hit_event)
		w.set("on_break", _on_pembe_wall_break_event)
	parent.add_child(w)
	return w


func _find_pembe_wall(player_id: int, wall_id: int) -> Node:
	for w: Node in get_tree().get_nodes_in_group("pembe_walls"):
		if is_instance_valid(w) and int(w.get("owner_peer")) == player_id and int(w.get("wall_id")) == wall_id:
			return w
	return null


func _on_pembe_wall_hit_event(wall: Node, hp_frac: float, art: Vector2) -> void:
	if is_multiplayer_active and is_instance_valid(wall):
		for pid in main_rpc_targets():
			broadcast_pembe_wall_hit.rpc_id(pid, int(wall.get("owner_peer")), int(wall.get("wall_id")), hp_frac, art)


func _on_pembe_wall_break_event(wall: Node) -> void:
	if is_multiplayer_active and is_instance_valid(wall):
		broadcast_pembe_wall_break.rpc(int(wall.get("owner_peer")), int(wall.get("wall_id")))


@rpc("any_peer", "call_remote", "unreliable")
func broadcast_pembe_wall_hit(player_id: int, wall_id: int, hp_frac: float, art: Vector2) -> void:
	if not _from_host():
		return
	var w: Node = _find_pembe_wall(player_id, wall_id)
	if w != null and w.has_method("show_hit"):
		w.call("show_hit", clampf(hp_frac, 0.0, 1.0), art)


@rpc("any_peer", "call_remote", "reliable")
func broadcast_pembe_wall_break(player_id: int, wall_id: int) -> void:
	if not _from_host():
		return
	var w: Node = _find_pembe_wall(player_id, wall_id)
	if w != null and w.has_method("shatter"):
		w.call("shatter")


@rpc("any_peer", "call_remote", "reliable")
func broadcast_player_fx_stop(player_id: int, scene_path: String) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	if not rp:
		return
	for child in rp.get_children():
		if child.scene_file_path == scene_path and child.has_method("stop"):
			child.call("stop")


@rpc("any_peer", "call_remote", "reliable")
func share_gold(_amount: int) -> void:
	return


@rpc("any_peer", "call_remote", "reliable")
func spend_gold(_amount: int) -> void:
	return


@rpc("any_peer", "call_remote", "reliable", CH_COMBAT)
func forward_special_damage_to_peer(amount: float, enemy_net_id: int, kind: String) -> void:
	if not _from_host():
		return
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if not local_player or not is_instance_valid(local_player):
		return
	var enemy_node: Node2D = find_enemy_by_net_id(enemy_net_id) as Node2D
	if local_player.has_method("take_special_damage"):
		local_player.take_special_damage(amount, enemy_node, kind)
	elif local_player.has_method("take_damage"):
		local_player.take_damage(amount, enemy_node)


@rpc("any_peer", "call_remote", "reliable", CH_COMBAT)
func forward_player_fling_to_peer(dir: Vector2, distance: float) -> void:
	if not _from_host():
		return
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if local_player and is_instance_valid(local_player) and local_player.has_method("apply_boss_fling"):
		local_player.apply_boss_fling(dir, distance)


@rpc("any_peer", "call_remote", "reliable", CH_ENEMY_FX)
func broadcast_enemy_ability_fx(kind: String, pos: Vector2, data: Dictionary) -> void:
	if not _has_world_scene():
		return
	if not _from_host():
		return
	var abilities_script: GDScript = load("res://scripts/enemy_abilities.gd")
	abilities_script.spawn_world_fx(get_tree(), kind, pos, data, false)


@rpc("any_peer", "call_remote", "reliable", CH_COMBAT)
func forward_damage_to_peer(amount: float, enemy_net_id: int, is_barrier_damage: bool) -> void:
	if not _from_host():
		return
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if not local_player or not is_instance_valid(local_player):
		return
	var enemy_node: Node2D = find_enemy_by_net_id(enemy_net_id) as Node2D
	if is_barrier_damage:
		if local_player.has_method("take_paladin_barrier_damage"):
			local_player.take_paladin_barrier_damage(amount, enemy_node)
	else:
		if local_player.has_method("take_damage"):
			local_player.take_damage(amount, enemy_node)


@rpc("any_peer", "call_remote", "reliable", CH_COMBAT)
func forward_decoy_damage(amount: float) -> void:
	if not _from_host() or is_nan(amount) or amount <= 0.0:
		return
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if is_instance_valid(local_player) and local_player.has_method("assasin_decoy_take_forwarded"):
		local_player.assasin_decoy_take_forwarded(amount)


@rpc("any_peer", "call_remote", "reliable")
func open_chest_for_peer(chest_tier: int) -> void:
	if not _from_host():
		return
	GameManager.add_pending_chest(chest_tier)


func get_reward_participants(for_peer: int = 0, include_dead: bool = false) -> Array:
	return _all_reward_participants(include_dead)


func _all_reward_participants(include_dead: bool = false) -> Array:
	var out: Array = []
	var local_p: Node = get_tree().get_first_node_in_group("player")
	if local_p and is_instance_valid(local_p) and (include_dead or local_p.get("is_dead") != true):
		out.append({"peer_id": multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1, "node": local_p})
	for rp: Node in get_tree().get_nodes_in_group("remote_players"):
		if not is_instance_valid(rp) or (not include_dead and rp.get("is_dead") == true) or not ("peer_id" in rp) or int(rp.peer_id) <= 0:
			continue
		out.append({"peer_id": int(rp.peer_id), "node": rp})
	return out


const ChestPassFxScript := preload("res://scripts/chest_pass_fx.gd")
var _chest_turn_last_peer: int = 0


func host_award_chest(chest_tier: int, picker_peer_id: int = 0) -> int:
	if not is_host:
		return 0
	var participants: Array = get_reward_participants(picker_peer_id, true)
	if participants.is_empty():
		return 0
	var candidate_ids: Array = []
	for p: Dictionary in participants:
		candidate_ids.append(int(p["peer_id"]))
	var winner_id: int = advance_chest_turn(candidate_ids)
	if winner_id == (multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1):
		GameManager.add_pending_chest(chest_tier)
	else:
		open_chest_for_peer.rpc_id(winner_id, chest_tier)
	_rpc_announce_chest_winner.rpc(picker_peer_id, winner_id)
	return winner_id


func advance_chest_turn(candidate_ids: Array) -> int:
	var winner_id: int = next_chest_turn(candidate_ids, _chest_turn_last_peer)
	if winner_id != 0:
		_chest_turn_last_peer = winner_id
	return winner_id


static func next_chest_turn(peer_ids: Array, last_peer_id: int) -> int:
	if peer_ids.is_empty():
		return 0
	var sorted_ids: Array = peer_ids.duplicate()
	sorted_ids.sort()
	for pid in sorted_ids:
		if int(pid) > last_peer_id:
			return int(pid)
	return int(sorted_ids[0])


func host_award_weapon_shards(amount: int) -> int:
	if not is_host or amount <= 0:
		return 0
	var participants: Array = get_reward_participants(0, true)
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
	for p: Dictionary in participants:
		var pid: int = int(p["peer_id"])
		if pid == local_id:
			GameManager.add_weapon_shards(amount)
			show_weapon_shard_text(amount)
		else:
			grant_weapon_shards.rpc_id(pid, amount)
	return participants.size()


@rpc("any_peer", "call_remote", "reliable")
func grant_weapon_shards(amount: int) -> void:
	if not is_multiplayer_active or multiplayer.get_remote_sender_id() != _host_peer_id() or amount <= 0 or amount > 1000:
		return
	GameManager.add_weapon_shards(amount)
	show_weapon_shard_text(amount)


func show_weapon_shard_text(amount: int) -> void:
	var local_p: Node = get_tree().get_first_node_in_group("player")
	if local_p == null or not (local_p is Node2D) or get_tree().current_scene == null:
		return
	var ft_scene: PackedScene = load("res://scenes/floating_text.tscn") as PackedScene
	if ft_scene == null:
		return
	var ft: Node2D = ft_scene.instantiate() as Node2D
	get_tree().current_scene.add_child(ft)
	ft.global_position = (local_p as Node2D).global_position + Vector2(14, -34)
	if ft.has_method("setup"):
		ft.call("setup", Loc.t("+%d Silah Parçacığı") % amount, preload("res://scripts/hud_theme.gd").SHARD)


func host_award_elite_chest(picker_peer_id: int = 0) -> int:
	if not is_host:
		return 0
	var participants: Array = get_reward_participants(picker_peer_id, true)
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
	for p: Dictionary in participants:
		var pid: int = int(p["peer_id"])
		if pid == local_id:
			GameManager.add_pending_elite_chest()
		else:
			open_elite_chest_for_peer.rpc_id(pid)
	if not participants.is_empty():
		_rpc_announce_elite_chest.rpc(picker_peer_id)
	return participants.size()


@rpc("any_peer", "call_remote", "reliable")
func open_elite_chest_for_peer() -> void:
	if not _from_host():
		return
	GameManager.add_pending_elite_chest()


@rpc("any_peer", "call_remote", "reliable")
func queue_chest_gold(elite: bool, amount: int) -> void:
	if not _from_host():
		return
	GameManager.add_pending_chest_gold(elite, amount)


@rpc("any_peer", "call_local", "reliable")
func _rpc_announce_elite_chest(picker_id: int) -> void:
	if not _from_host():
		return
	var local_p: Node = get_tree().get_first_node_in_group("player")
	if local_p == null or not (local_p is Node2D):
		return
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	var text: String = "+1 ELİT SANDIK" if picker_id == local_id or picker_id <= 0 else Loc.t("+1 ELİT SANDIK (%s)") % get_player_names([picker_id])
	var ft_scene: PackedScene = load("res://scenes/floating_text.tscn") as PackedScene
	if ft_scene == null or get_tree().current_scene == null:
		return
	var ft: Node2D = ft_scene.instantiate() as Node2D
	get_tree().current_scene.add_child(ft)
	ft.global_position = (local_p as Node2D).global_position + Vector2(-20, -52)
	if ft.has_method("setup"):
		ft.call("setup", text, Color(0.85, 0.6, 1.0))


static func compute_gold_shares(amount: int, peer_ids: Array, picker_id: int) -> Dictionary:
	var shares: Dictionary = {}
	if peer_ids.is_empty() or amount <= 0:
		return shares
	var count: int = peer_ids.size()
	@warning_ignore("integer_division")
	var base_share: int = amount / count
	var remainder: int = amount - base_share * count
	for pid in peer_ids:
		shares[int(pid)] = base_share
	var remainder_to: int = picker_id if shares.has(picker_id) else int(peer_ids[0])
	shares[remainder_to] = int(shares[remainder_to]) + remainder
	return shares


@rpc("any_peer", "call_local", "reliable")
func _rpc_announce_chest_winner(picker_id: int, winner_id: int) -> void:
	if not _from_host():
		return
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if picker_id > 0 and picker_id != winner_id:
		ChestPassFxScript.play_between_peers(get_tree(), picker_id, winner_id, local_id)
	var node: Node = _find_player_by_peer_id(winner_id)
	if node == null or not is_instance_valid(node) or not (node is Node2D):
		return
	var passed: bool = picker_id > 0 and picker_id != winner_id
	var text: String
	if winner_id == local_id:
		text = "SANDIK SENİN! (sıra sende)" if passed else "SANDIK SENİN!"
	else:
		text = Loc.t("%s sandığı aldı (sıra onda)") % get_player_names([winner_id]) if passed else Loc.t("%s sandığı aldı") % get_player_names([winner_id])
	var ft_scene: PackedScene = load("res://scenes/floating_text.tscn") as PackedScene
	if ft_scene == null or get_tree().current_scene == null:
		return
	var ft: Node2D = ft_scene.instantiate() as Node2D
	get_tree().current_scene.add_child(ft)
	ft.global_position = (node as Node2D).global_position + Vector2(0, -52)
	if ft.has_method("setup"):
		ft.call("setup", text, Color(1.0, 0.85, 0.3))


@rpc("any_peer", "call_local", "reliable")
func _rpc_spirit_team_buff(caster_id: int) -> void:
	var local_p: Node = get_tree().get_first_node_in_group("player")
	if local_p and is_instance_valid(local_p) and local_p.has_method("apply_spirit_can_buff"):
		local_p.apply_spirit_can_buff()
	var is_caster: bool = multiplayer.has_multiplayer_peer() and caster_id == multiplayer.get_unique_id()
	if is_caster:
		report_support_all()
		for rp: Node in get_tree().get_nodes_in_group("remote_allies"):
			if not is_instance_valid(rp) or rp.get("is_dead") == true or rp.get("is_downed") == true \
					or not rp.has_method("show_support_number"):
				continue
			rp.show_support_number(float(rp.get("max_health")) * SpiritualSkillsScript.CAN_HEAL_PERCENT, false)
			rp.show_support_number(float(rp.get("item_shield_max")) * SpiritualSkillsScript.CAN_SHIELD_PERCENT, true)
	var scene: PackedScene = load("res://scenes/fx_spirit_can.tscn") as PackedScene
	if scene == null:
		return
	for rp: Node in get_tree().get_nodes_in_group("remote_allies"):
		if is_instance_valid(rp) and rp.get("is_dead") != true:
			rp.add_child(scene.instantiate())


const FxSpiritHucumScript := preload("res://scripts/fx_spirit_hucum.gd")


@rpc("any_peer", "call_local", "reliable")
func _rpc_spirit_team_haste(caster_id: int) -> void:
	var is_caster: bool = multiplayer.has_multiplayer_peer() and caster_id == multiplayer.get_unique_id()
	var local_p: Node = get_tree().get_first_node_in_group("player")
	if local_p and is_instance_valid(local_p) and local_p.has_method("apply_spirit_hucum_buff"):
		local_p.apply_spirit_hucum_buff(is_caster)
	if is_caster:
		report_support_all()
	for rp: Node in get_tree().get_nodes_in_group("remote_players"):
		if not is_instance_valid(rp) or rp.get("is_dead") == true or rp.get("is_downed") == true or not ("peer_id" in rp):
			continue
		FxSpiritHucumScript.apply_to(rp, int(rp.get("peer_id")) == caster_id)


const EnemyTimeScript := preload("res://scripts/enemy_time.gd")
const FxSpiritZamanScript := preload("res://scripts/fx_spirit_zaman.gd")


@rpc("any_peer", "call_local", "reliable")
func _rpc_spirit_time_break(caster_id: int) -> void:
	EnemyTimeScript.begin(get_tree(), SpiritualSkillsScript.ZAMAN_DURATION, 1.0 - SpiritualSkillsScript.ZAMAN_SLOW)
	var mine: bool = multiplayer.has_multiplayer_peer() and caster_id == multiplayer.get_unique_id()
	var caster: Node = get_tree().get_first_node_in_group("player") if mine else _remote_player_of(caster_id)
	if caster == null:
		caster = get_tree().get_first_node_in_group("player")
	if caster != null and is_instance_valid(caster):
		FxSpiritZamanScript.apply_to(caster, mine)


const PixieMath := preload("res://scripts/pixie_math.gd")
const PixieFxScript := preload("res://scripts/pixie_fx.gd")
const NinjaFxScript := preload("res://scripts/ninja_fx.gd")


func _remote_player_of(peer: int) -> Node:
	for rp: Node in get_tree().get_nodes_in_group("remote_players"):
		if is_instance_valid(rp) and "peer_id" in rp and int(rp.get("peer_id")) == peer:
			return rp
	return null


@rpc("any_peer", "call_local", "reliable")
func _rpc_pixie_buff(kind: int, power: float, duration: float, peers: PackedInt32Array) -> void:
	if kind < 0 or kind >= PixieMath.KINDS or not multiplayer.has_multiplayer_peer():
		return
	var me: int = multiplayer.get_unique_id()
	var sender: int = multiplayer.get_remote_sender_id()
	var caster_id: int = sender if sender > 0 else me
	power = _sane_f(power, 0.0, 1000000.0)
	duration = _sane_f(duration, 0.0, 30.0)
	var local_p: Node = get_tree().get_first_node_in_group("player")
	var caster: Node = local_p if caster_id == me else _remote_player_of(caster_id)
	if kind == PixieMath.WISH_FORM:
		if caster == null or not is_instance_valid(caster):
			return
		if caster_id == me:
			caster.call("apply_pixie_buff", kind, power, duration, true)
		elif caster.get("is_dead") != true and caster.get("is_downed") != true:
			PixieFxScript.show_buff(caster, caster, kind, duration)
		return
	if (caster_id == me or peers.has(me)) and local_p != null and is_instance_valid(local_p) and local_p.has_method("apply_pixie_buff"):
		local_p.apply_pixie_buff(kind, power, duration, caster_id == me)
		if caster_id != me and local_p.get("is_dead") != true and local_p.get("is_downed") != true:
			PixieFxScript.show_buff(caster, local_p, kind, duration)
	if caster_id == me:
		for peer_id: int in peers:
			report_support(peer_id)
	for rp: Node in get_tree().get_nodes_in_group("remote_players"):
		if not is_instance_valid(rp) or rp.get("is_dead") == true or rp.get("is_downed") == true or not ("peer_id" in rp):
			continue
		var peer: int = int(rp.get("peer_id"))
		if not peers.has(peer):
			continue
		PixieFxScript.show_buff(caster, rp, kind, duration)
		if kind == PixieMath.WISH_POWER:
			PixieMath.note_team_damage(peer, PixieMath.team_damage(power), duration)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_pixie_wish(on: bool) -> void:
	var rp: Node = _remote_player_of(multiplayer.get_remote_sender_id())
	if rp != null and rp.get("is_dead") != true:
		PixieFxScript.of(rp).call("open_wish" if on else "close_wish")


func host_share_boss_gold(amount: int, from_pos: Vector2, picker: Node) -> bool:
	if not is_host or amount <= 0:
		return false
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
	var picker_id: int = local_id
	if picker != null and is_instance_valid(picker) and not picker.is_in_group("player") and "peer_id" in picker:
		picker_id = int(picker.peer_id)
	var participants: Array = get_reward_participants(picker_id, true)
	if participants.size() <= 1:
		return false
	var peer_ids: Array = []
	for p: Dictionary in participants:
		peer_ids.append(int(p["peer_id"]))
	var shares: Dictionary = compute_gold_shares(amount, peer_ids, picker_id)
	for pid in shares.keys():
		var share: int = int(shares[pid])
		if share <= 0:
			continue
		if int(pid) == local_id:
			grant_personal_gold(share)
		else:
			grant_personal_gold.rpc_id(int(pid), share)
	var fx_shares: Dictionary = {}
	for pid in shares.keys():
		if int(shares[pid]) > 0:
			fx_shares[pid] = shares[pid]
	_rpc_gold_share_fx.rpc(from_pos, fx_shares)
	return true


const GoldShareFxScript: GDScript = preload("res://scripts/fx_gold_share.gd")
const TEAM_GOLD_FLUSH_INTERVAL := 0.25
var _team_gold_pending: Dictionary = {}
var _team_gold_flush_left: float = 0.0


func host_split_creature_gold(amount: int, from_pos: Vector2, picker: Node) -> int:
	if not is_host or not is_multiplayer_active or amount <= 0:
		return amount
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
	var picker_id: int = local_id
	if picker != null and is_instance_valid(picker) and not picker.is_in_group("player") and "peer_id" in picker:
		picker_id = int(picker.peer_id)
	var peer_ids: Array = []
	for p: Dictionary in get_reward_participants(picker_id, true):
		peer_ids.append(int(p["peer_id"]))
	if peer_ids.size() <= 1 or not peer_ids.has(picker_id):
		return amount
	var shares: Dictionary = KillGold.split_shares(amount, peer_ids, picker_id)
	for pid in shares.keys():
		var share: int = int(shares[pid])
		if int(pid) == picker_id or share <= 0:
			continue
		var row: Array = _team_gold_pending.get(int(pid), [0, from_pos])
		row[0] = int(row[0]) + share
		row[1] = from_pos
		_team_gold_pending[int(pid)] = row
	return int(shares.get(picker_id, 0))


func _process_team_gold(delta: float) -> void:
	if _team_gold_pending.is_empty():
		return
	if not (is_multiplayer_active and is_host):
		_team_gold_pending.clear()
		return
	_team_gold_flush_left -= delta
	if _team_gold_flush_left > 0.0:
		return
	_team_gold_flush_left = TEAM_GOLD_FLUSH_INTERVAL
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
	var connected: PackedInt32Array = multiplayer.get_peers() if multiplayer.has_multiplayer_peer() else PackedInt32Array()
	var pending: Dictionary = _team_gold_pending
	_team_gold_pending = {}
	for pid in pending.keys():
		var row: Array = pending[pid]
		if int(pid) == local_id:
			_receive_team_gold(int(row[0]), row[1])
		elif connected.has(int(pid)):
			grant_team_gold.rpc_id(int(pid), int(row[0]), row[1])


func host_split_equal_gold(total: int, from_pos: Vector2) -> int:
	var online: bool = net_active(self) and multiplayer.has_multiplayer_peer()
	if online and not is_host:
		return 0
	var peers: PackedInt32Array = multiplayer.get_peers() if online else PackedInt32Array()
	var share: int = (load("res://scripts/kale_kampi.gd") as GDScript).call("share_of", total, peers.size() + 1)
	if share <= 0:
		return 0
	_receive_team_gold(share, from_pos)
	for pid: int in peers:
		grant_team_gold.rpc_id(pid, share, from_pos)
	return share


@rpc("any_peer", "call_remote", "reliable")
func grant_team_gold(amount: int, from_pos: Vector2) -> void:
	if not _from_host() or amount <= 0:
		return
	_receive_team_gold(amount, from_pos)


func _receive_team_gold(amount: int, from_pos: Vector2) -> void:
	GameManager.gold += amount
	BalanceLogScript.on_kill_gold(amount, KillGold.TEAM_KIND)
	var lp: Node = get_tree().get_first_node_in_group("player")
	var root: Node = get_tree().current_scene
	if lp == null or not is_instance_valid(lp) or not (lp is Node2D) or root == null:
		return
	var fx := Node2D.new()
	fx.set_script(GoldShareFxScript)
	root.add_child(fx)
	fx.call("setup", from_pos, lp, 0, true)


@rpc("any_peer", "call_local", "reliable")
func _rpc_gold_share_fx(from_pos: Vector2, shares: Dictionary) -> void:
	if not _from_host():
		return
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	var index: int = 0
	for pid in shares.keys():
		var target: Node = _find_player_by_peer_id(int(pid))
		if target == null or not is_instance_valid(target) or not (target is Node2D):
			continue
		var fx := Node2D.new()
		fx.set_script(load("res://scripts/fx_gold_share.gd"))
		root.add_child(fx)
		fx.call("setup", from_pos, target, index, int(pid) == local_id)
		index += 1


@rpc("any_peer", "call_remote", "unreliable")
func broadcast_kelebek_ruhu(player_id: int, target: Vector2, shot: bool) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	if rp and rp.has_method("kelebek_ruhu_event"):
		rp.kelebek_ruhu_event(target, shot)


@rpc("any_peer", "call_remote", "reliable")
func broadcast_peri(player_id: int, cast: bool) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	if rp and rp.has_method("peri_event"):
		rp.peri_event(cast)


@rpc("any_peer", "call_remote", "reliable")
func broadcast_pet_perch(player_id: int, kind: String, perch: bool) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	if rp and rp.has_method("pet_perch_event"):
		rp.pet_perch_event(kind, perch)


@rpc("any_peer", "call_remote", "reliable")
func broadcast_slime(player_id: int, cast: bool) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	if rp and rp.has_method("slime_event"):
		rp.slime_event(cast)


@rpc("any_peer", "call_remote", "reliable")
func broadcast_simple_pet(player_id: int, kind: String) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	if rp and rp.has_method("simple_pet_event"):
		rp.simple_pet_event(kind)


@rpc("any_peer", "call_remote", "reliable")
func broadcast_simple_pet_act(player_id: int, kind: String, code: int, pos: Vector2, val: float) -> void:
	if not pos.is_finite() or not is_finite(val):
		return
	var rp: RemotePlayer = _find_remote_player(player_id)
	if rp and rp.has_method("simple_pet_act"):
		rp.simple_pet_act(kind, code, pos, val)


@rpc("any_peer", "call_remote", "reliable")
func broadcast_ayi(player_id: int, state: int, pos: Vector2, code: int, hp: float, hedef: Vector2, from: Vector2, extra: int, param: float, t: float) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	var bear: Node2D = rp.ensure_ayi_pet() if rp else null
	if bear:
		bear.apply_remote_event(state, pos, code, hp, hedef, from, extra, param, t)


@rpc("any_peer", "call_remote", "unreliable")
func broadcast_ayi_pos(player_id: int, pos: Vector2, code: int, hp: float) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	if rp and is_instance_valid(rp.ayi_pet):
		rp.ayi_pet.apply_remote_pos(pos, code, hp)


@rpc("any_peer", "call_remote", "reliable")
func broadcast_dovuscu(player_id: int, state: int, pos: Vector2, to: Vector2, code: int, dur: float, speed: float) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	var cat: Node2D = rp.ensure_dovuscu_pet() if rp else null
	if cat:
		cat.apply_remote_event(state, pos, to, code, dur, speed)


@rpc("any_peer", "call_remote", "unreliable")
func broadcast_dovuscu_pos(player_id: int, pos: Vector2, code: int) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	if rp and is_instance_valid(rp.dovuscu_pet):
		rp.dovuscu_pet.apply_remote_pos(pos, code)


@rpc("any_peer", "call_remote", "reliable")
func broadcast_hayalet(player_id: int, cover: bool) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	if rp and rp.has_method("hayalet_event"):
		rp.hayalet_event(cover)


@rpc("any_peer", "call_remote", "reliable")
func grant_personal_gold(amount: int) -> void:
	if not _from_host():
		return
	if amount <= 0:
		return
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if local_player and is_instance_valid(local_player) and local_player is Node2D:
		KillGold.credit(get_tree(), amount, (local_player as Node2D).global_position)
	else:
		GameManager.gold += amount


func report_support(target_peer_id: int, _hold: float = 0.0) -> void:
	if not is_multiplayer_active or target_peer_id <= 0 or not multiplayer.has_multiplayer_peer():
		return
	var me: int = multiplayer.get_unique_id()
	if target_peer_id == me or should_throttle("support_%d" % target_peer_id, 1.0):
		return
	BalanceLogScript.note_support_sent()


func report_support_all(hold: float = 0.0) -> void:
	for p: Dictionary in get_reward_participants():
		report_support(int(p["peer_id"]), hold)


@rpc("any_peer", "call_remote", "reliable")
func grant_light_guard_buff(duration: float) -> void:
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if local_player and local_player.has_method("apply_light_guard_buff"):
		local_player.apply_light_guard_buff(duration)


@rpc("any_peer", "call_remote", "reliable")
func report_revive_item_rate(rate: float) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	GameManager._revive_item_rate[multiplayer.get_remote_sender_id()] = _sane_f(rate, 1.0, 2.0)


@rpc("any_peer", "call_remote", "reliable")
func grant_breeze_buff(duration: float) -> void:
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if local_player and local_player.has_method("apply_breeze_buff"):
		local_player.apply_breeze_buff(_sane_f(duration, 0.0, 30.0))


@rpc("any_peer", "call_remote", "reliable")
func grant_reward_gold(amount: int, from_pos: Vector2, kind: String) -> void:
	if not _from_host():
		return
	if amount <= 0:
		return
	if kind == "mission":
		GoldRewardFx.hold(get_tree(), amount, &"mission")
		return
	GoldRewardFx.give(get_tree(), amount, from_pos)
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if local_player and is_instance_valid(local_player) and get_tree().current_scene:
		var ft_scene: PackedScene = load("res://scenes/floating_text.tscn") as PackedScene
		if ft_scene:
			var ft = ft_scene.instantiate()
			get_tree().current_scene.add_child(ft)
			ft.global_position = local_player.global_position + Vector2(14, -34)
			if ft.has_method("setup"):
				ft.setup(Loc.t("+%d altın") % amount, Color(1.0, 0.85, 0.25))


func request_give_gold(to_player_id: int, amount: int) -> bool:
	if not is_multiplayer_active or amount <= 0 or to_player_id <= 0:
		return false
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if to_player_id == my_id:
		return false
	if GameManager.gold < amount:
		return false
	GameManager.gold -= amount
	receive_gold_gift.rpc_id(to_player_id, local_player_name, amount)
	_rpc_announce_gold_gift.rpc(to_player_id, amount)
	gold_gift_announced.emit(my_id, to_player_id, amount)
	return true


signal gold_gift_announced(from_peer: int, to_peer: int, amount: int)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_announce_gold_gift(to_peer: int, amount: int) -> void:
	var from_peer: int = multiplayer.get_remote_sender_id()
	if from_peer <= 0 or to_peer <= 0 or from_peer == to_peer or amount <= 0 or amount > 100000000:
		return
	gold_gift_announced.emit(from_peer, to_peer, amount)


@rpc("any_peer", "call_remote", "reliable")
func receive_gold_gift(from_name: String, amount: int) -> void:
	if amount <= 0:
		return
	EventSfx.play(get_tree(), &"gold_gift")
	var local_player: Node = get_tree().get_first_node_in_group("player")
	var sender: Node = _find_player_by_peer_id(multiplayer.get_remote_sender_id())
	GoldRewardFx.give_direct(get_tree(), amount)
	var main_node: Node = get_tree().current_scene
	if main_node and main_node.has_method("show_gift_notice"):
		var sender_char: int = int(sender.get("char_id")) if sender != null and is_instance_valid(sender) and "char_id" in sender else 0
		main_node.call("show_gift_notice", from_name, amount, sender_char)
	if local_player and is_instance_valid(local_player):
		if local_player.has_method("play_heart_fx"):
			local_player.play_heart_fx()
		var ft_scene: PackedScene = load("res://scenes/floating_text.tscn") as PackedScene
		if ft_scene:
			var ft = ft_scene.instantiate()
			get_tree().current_scene.add_child(ft)
			ft.global_position = local_player.global_position + Vector2(14, -34)
			if ft.has_method("setup"):
				ft.setup(Loc.t("%s'ten +%d altın hediye!") % [from_name, amount], Color(1.0, 0.85, 0.25))


@rpc("any_peer", "call_remote", "reliable")
func sync_ally_heal(target_peer_id: int, amount: float) -> void:
	if amount <= 0.0:
		return
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if local_id != target_peer_id:
		return
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if local_player and local_player.has_method("heal"):
		local_player.heal(amount, false)


@rpc("any_peer", "call_remote", "reliable")
func sync_ally_shield_heal(target_peer_id: int, amount: float) -> void:
	if amount <= 0.0:
		return
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if local_id != target_peer_id:
		return
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if local_player and local_player.has_method("heal_shield"):
		if local_player.has_method("show_received_shield_number"):
			local_player.show_received_shield_number(amount)
		local_player.heal_shield(amount, true, false)


@rpc("any_peer", "call_remote", "reliable")
func sync_damage_redirect_buff(target_peer_id: int, source_peer_id: int, percent: float, duration: float) -> void:
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if local_id != target_peer_id:
		return
	var buff_sender: int = multiplayer.get_remote_sender_id()
	if buff_sender > 1 and buff_sender != source_peer_id:
		return
	percent = _sane_f(percent, 0.0, 1.0)
	duration = _sane_f(duration, 0.0, 120.0)
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if not local_player or not ("damage_redirect_percent" in local_player):
		return
	if percent > 0.0:
		local_player.damage_redirect_percent = percent
		local_player.damage_redirect_peer_id = source_peer_id
		local_player.damage_redirect_timer = duration
	else:
		local_player.damage_redirect_percent = 0.0
		local_player.damage_redirect_peer_id = 0


@rpc("any_peer", "call_remote", "reliable")
func sync_evo_buff(target_peer_id: int, key: String, value: float, duration: float) -> void:
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if local_id != target_peer_id:
		return
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if local_player and local_player.has_method("apply_evo_buff"):
		local_player.apply_evo_buff(key, value, duration)


@rpc("any_peer", "call_remote", "reliable")
func broadcast_evo_area(kind: String, pos: Vector2, params: Dictionary) -> void:
	if not _has_world_scene():
		return
	EvoAreaScript.spawn(get_tree(), kind, pos, params, false)


@rpc("any_peer", "call_remote", "reliable")
func broadcast_evo_area_end(area_id: int, pos: Vector2) -> void:
	EvoAreaScript.end_remote(area_id, pos)


@rpc("any_peer", "call_remote", "reliable")
func sync_oakley_bond_buff(target_peer_id: int, heal_per_hit: float, shield_per_hit: float, reduction: float, duration: float) -> void:
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if local_id != target_peer_id:
		return
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if not local_player or not ("oakley_bond_active" in local_player):
		return
	local_player.oakley_bond_active = true
	local_player.oakley_bond_heal_per_hit = heal_per_hit
	local_player.oakley_bond_shield_per_hit = shield_per_hit
	local_player.oakley_bond_damage_reduction = reduction
	local_player.oakley_bond_timer = duration
	if local_player.has_method("ensure_oakley_leaf_barrier"):
		local_player.ensure_oakley_leaf_barrier()


@rpc("any_peer", "call_remote", "reliable", CH_COMBAT)
func sync_redirected_damage(target_peer_id: int, amount: float) -> void:
	if is_nan(amount) or amount <= 0.0:
		return
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if local_id != target_peer_id:
		return
	var redirect_sender: int = multiplayer.get_remote_sender_id()
	if redirect_sender > 1 and Time.get_ticks_msec() > int(_redirect_bonds.get(redirect_sender, 0)):
		return
	amount = _sane_f(amount, 0.0, MAX_REQUEST_DAMAGE)
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if local_player and local_player.has_method("take_redirected_damage"):
		local_player.take_redirected_damage(amount)
	elif local_player and local_player.has_method("take_damage"):
		local_player.take_damage(amount)


@rpc("any_peer", "call_remote", "reliable")
func sync_kalkan_bagi_bond(target_peer_id: int, source_peer_id: int, active: bool) -> void:
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if local_id != target_peer_id:
		return
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if local_player and local_player.has_method("receive_kalkan_bagi_bond"):
		local_player.receive_kalkan_bagi_bond(source_peer_id, active)


@rpc("any_peer", "call_remote", "reliable")
func sync_kalkan_bagi_shield_delta(target_peer_id: int, delta_amount: float) -> void:
	kalkan_bagi_pulse_visual(multiplayer.get_remote_sender_id(), target_peer_id, delta_amount)
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if local_id != target_peer_id:
		return
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if local_player and local_player.has_method("receive_kalkan_bagi_shield_delta"):
		local_player.receive_kalkan_bagi_shield_delta(delta_amount)


func kalkan_bagi_pulse_visual(src_peer: int, dst_peer: int, amount: float) -> void:
	if absf(amount) < 1.0 or src_peer <= 0 or dst_peer <= 0:
		return
	for pid: int in [src_peer, dst_peer]:
		var n: Node = _kalkan_bagi_node_for(pid)
		if n == null:
			continue
		var fx: Variant = n.get("_kalkan_bagi_link_fx")
		if fx is Node and is_instance_valid(fx) and (fx as Node).has_method("pulse_from"):
			(fx as Node).call("pulse_from", src_peer)


func _kalkan_bagi_node_for(pid: int) -> Node:
	if multiplayer.has_multiplayer_peer() and pid == multiplayer.get_unique_id():
		return get_tree().get_first_node_in_group("player")
	for rp: Node in get_tree().get_nodes_in_group("remote_players"):
		if is_instance_valid(rp) and "peer_id" in rp and int(rp.get("peer_id")) == pid:
			return rp
	return null


func host_collect_xp(amount: float, collector_peer: int = 0) -> void:
	if not is_host:
		return
	var old_level: int = GameManager.team_level
	GameManager.add_team_xp(amount)
	if GameManager.team_level > old_level:
		_pending_xp_sync = false
		_xp_sync_timer = 0.0
		sync_team_xp.rpc(GameManager.team_xp, GameManager.team_xp_needed, GameManager.team_level)
	else:
		_pending_xp_sync = true


@rpc("any_peer", "call_remote", "reliable")
func sync_team_xp(current_xp: float, needed_xp: float, current_level: int) -> void:
	if not _from_host():
		return
	GameManager.set_team_xp_state(current_xp, needed_xp, current_level)


@rpc("any_peer", "call_local", "reliable")
func sync_revive_consumed(peer_id: int, new_remaining: int) -> void:
	if not _from_host():
		return
	GameManager.peer_revives[peer_id] = new_remaining
	if peer_id == multiplayer.get_unique_id():
		GameManager.revives_updated.emit(new_remaining)


signal brush_state_received(peer_key: int, state: int)

@rpc("authority", "call_remote", "reliable")
func sync_brush_state(peer_key: int, state: int) -> void:
	if not _from_host():
		return
	brush_state_received.emit(peer_key, state)


signal brush_reveal_requested(peer_key: int)

@rpc("any_peer", "call_remote", "reliable")
func request_brush_reveal() -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if sender <= 0:
		return
	brush_reveal_requested.emit(sender)


signal mine_state_received(broken: Array)
signal mine_hit_requested(site: int)
signal tree_state_received(broken: Array)
signal tree_chop_requested(idx: int)

@rpc("authority", "call_remote", "reliable")
func sync_tree_state(broken: Array) -> void:
	if not _has_world_scene() or not _from_host():
		return
	tree_state_received.emit(broken)


@rpc("any_peer", "call_remote", "reliable")
func request_tree_chop(idx: int) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	tree_chop_requested.emit(idx)


@rpc("authority", "call_remote", "reliable")
func sync_mine_state(broken: Array) -> void:
	if not _from_host():
		return
	mine_state_received.emit(broken)


@rpc("any_peer", "call_remote", "reliable")
func request_mine_hit(site: int) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	mine_hit_requested.emit(site)


@rpc("authority", "call_remote", "reliable")
func sync_revive_regen(peer_id: int, seconds_left: float, rate: float = 1.0) -> void:
	GameManager.apply_revive_regen_sync(peer_id, seconds_left, rate)


signal local_player_granted_revive_invulnerability(duration: float)

@rpc("any_peer", "reliable")
func grant_revive_invulnerability(duration: float) -> void:
	local_player_granted_revive_invulnerability.emit(duration)


var _pending_revive_responses: Dictionary = {}
var _revive_request_seq: int = 0

func try_use_revive() -> bool:
	if not is_multiplayer_active or is_host:
		return _consume_revive_authoritative(multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0)

	_revive_request_seq += 1
	var request_id: int = _revive_request_seq
	request_use_revive.rpc_id(_host_peer_id(), request_id)

	var waited: float = 0.0
	while not _pending_revive_responses.has(request_id) and waited < 3.0:
		await get_tree().process_frame
		waited += get_process_delta_time()

	if _pending_revive_responses.has(request_id):
		var granted: bool = _pending_revive_responses[request_id]
		_pending_revive_responses.erase(request_id)
		return granted

	push_warning("[NetworkManager] Revive isteğine host'tan yanıt gelmedi, yerel yedek kullanıldı.")
	return _consume_revive_authoritative(multiplayer.get_unique_id())


func try_buy_revive() -> bool:
	if not is_multiplayer_active or is_host:
		return _grant_bought_revive(multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0)
	_revive_request_seq += 1
	var request_id: int = _revive_request_seq
	request_buy_revive.rpc_id(_host_peer_id(), request_id)
	var waited: float = 0.0
	while not _pending_revive_responses.has(request_id) and waited < 3.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
	var granted: bool = bool(_pending_revive_responses.get(request_id, false))
	_pending_revive_responses.erase(request_id)
	return granted


@rpc("any_peer", "reliable")
func request_buy_revive(request_id: int) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	_respond_use_revive.rpc_id(sender_id, request_id, _grant_bought_revive(sender_id))


func _grant_bought_revive(peer_id: int) -> bool:
	if not is_multiplayer_active:
		if GameManager.revives_remaining >= GameManager.max_revives:
			return false
		GameManager.revives_remaining += 1
		return true
	var hearts: int = GameManager.get_peer_revives(peer_id)
	if hearts >= GameManager._revive_cap_for(peer_id, hearts):
		return false
	sync_revive_consumed.rpc(peer_id, hearts + 1)
	return true


func _consume_revive_authoritative(peer_id: int) -> bool:
	if not is_multiplayer_active:
		if GameManager.revives_remaining <= 0:
			return false
		GameManager.revives_remaining -= 1
		GameManager.revives_updated.emit(GameManager.revives_remaining)
		return true
	var remaining: int = GameManager.get_peer_revives(peer_id)
	if remaining <= 0:
		return false
	remaining -= 1
	GameManager.peer_revives[peer_id] = remaining
	sync_revive_consumed.rpc(peer_id, remaining)
	return true


func announce_meta_revive_bonus() -> void:
	if not is_multiplayer_active:
		return
	var bonus: int = GameManager.max_revives - GameManager.MetaUpgradesScript.BASE_REVIVES
	if bonus == 0:
		return
	if is_host:
		_host_apply_meta_revive_bonus(multiplayer.get_unique_id(), bonus)
	else:
		request_meta_revive_bonus.rpc_id(1, bonus)


@rpc("any_peer", "reliable")
func request_meta_revive_bonus(bonus: int) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	_host_apply_meta_revive_bonus(multiplayer.get_remote_sender_id(), bonus)


func _host_apply_meta_revive_bonus(peer_id: int, bonus: int) -> void:
	var extra: int = clampi(bonus, 0,
			int(GameManager.MetaUpgradesScript.max_bonus("revive")))
	if extra == 0:
		return
	var cap: int = GameManager.MetaUpgradesScript.BASE_REVIVES + extra
	if GameManager.peer_revives.has(peer_id):
		GameManager._revive_peak[peer_id] = maxi(int(GameManager._revive_peak.get(peer_id, 0)), cap)
		return
	sync_revive_consumed.rpc(peer_id, cap)


@rpc("any_peer", "reliable")
func request_use_revive(request_id: int) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	var granted: bool = _consume_revive_authoritative(sender_id)
	_respond_use_revive.rpc_id(sender_id, request_id, granted)


@rpc("any_peer", "reliable")
func _respond_use_revive(request_id: int, granted: bool) -> void:
	if not _from_host():
		return
	_pending_revive_responses[request_id] = granted


const CharClaimScript := preload("res://scripts/char_claim.gd")

signal character_refused

var _left_chars: Dictionary = {}
var _host_chars: Dictionary = {}


func char_holder(char_id: int) -> int:
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	return CharClaimScript.holder(lobby_players, char_id, my_id)


func _chars_taken_for(peer_id: int) -> Dictionary:
	var taken: Dictionary = CharClaimScript.used(lobby_players, peer_id)
	if is_host and _is_game_in_progress:
		var own_uid: String = str(_peer_uid.get(peer_id, ""))
		for uid in _left_chars:
			if str(uid) != own_uid and int(_left_chars[uid]) > 0:
				taken[int(_left_chars[uid])] = -1
	return taken


func char_blocked_for(peer_id: int, char_id: int) -> bool:
	return char_id > 0 and _chars_taken_for(peer_id).has(char_id)


func update_local_character(char_id: int) -> bool:
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if lobby_players.has(my_id) and char_blocked_for(my_id, char_id):
		return false
	local_char_id = char_id
	if lobby_players.has(my_id):
		lobby_players[my_id]["char_id"] = char_id
		lobby_updated.emit()
		if is_host:
			_host_publish_character(my_id)
		else:
			_rpc_update_character.rpc_id(_host_peer_id(), char_id)
	return true


@rpc("any_peer", "reliable")
func _rpc_update_character(char_id: int) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if not lobby_players.has(sender_id):
		return
	if char_blocked_for(sender_id, char_id):
		_host_refuse_character(sender_id, int(lobby_players[sender_id].get("char_id", char_id)), char_id)
		return
	lobby_players[sender_id]["char_id"] = char_id
	lobby_updated.emit()
	_host_publish_character(sender_id)


func _character_listeners() -> Array:
	return _real_peers().filter(func(p: int) -> bool: return _admitted.has(p))


func _host_publish_character(owner_id: int) -> void:
	var char_id: int = int(lobby_players[owner_id].get("char_id", 1))
	for p: int in _character_listeners():
		if p != owner_id:
			_rpc_assign_character.rpc_id(p, owner_id, char_id)


func _host_send_characters(to_peer: int) -> void:
	if not _character_listeners().has(to_peer):
		return
	for pid in lobby_players:
		if int(pid) != to_peer:
			_rpc_assign_character.rpc_id(to_peer, int(pid), int(lobby_players[pid].get("char_id", 1)))


func _host_refuse_character(peer_id: int, keep: int, refused: int) -> void:
	if keep > 0 and (keep == refused or char_blocked_for(peer_id, keep)):
		keep = CharClaimScript.free_starter(_chars_taken_for(peer_id), peer_id)
	lobby_players[peer_id]["char_id"] = keep
	lobby_updated.emit()
	if _character_listeners().has(peer_id):
		_rpc_character_refused.rpc_id(peer_id, keep, refused)
	_host_publish_character(peer_id)


@rpc("any_peer", "reliable")
func _rpc_assign_character(peer_id: int, char_id: int) -> void:
	if not _from_host():
		return
	_host_chars[peer_id] = char_id
	if lobby_players.has(peer_id):
		lobby_players[peer_id]["char_id"] = char_id
		lobby_updated.emit()


@rpc("any_peer", "reliable")
func _rpc_character_refused(char_id: int, refused: int) -> void:
	if not _from_host() or local_char_id != refused:
		return
	local_char_id = char_id
	var my_id: int = multiplayer.get_unique_id()
	if lobby_players.has(my_id):
		lobby_players[my_id]["char_id"] = char_id
	lobby_updated.emit()
	character_refused.emit()


func update_local_loadout() -> void:
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if not lobby_players.has(my_id):
		return
	lobby_players[my_id]["weapon"] = GameManager.selected_start_weapon
	lobby_players[my_id]["spirit"] = GameManager.selected_spiritual
	lobby_players[my_id]["pet"] = _local_pet()
	lobby_updated.emit()
	_rpc_sync_player_loadout.rpc(GameManager.selected_start_weapon, GameManager.selected_spiritual, _local_pet())


const PetCatalogScript := preload("res://scripts/pet_catalog.gd")


func _local_pet() -> String:
	return PetCatalogScript.selected()


@rpc("any_peer", "reliable")
func _rpc_sync_player_loadout(weapon: String, spirit: String, pet: String) -> void:
	if _from_unadmitted_peer():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	var info: Dictionary = lobby_players.get(sender_id, {})
	info["weapon"] = weapon
	info["spirit"] = spirit
	info["pet"] = pet if PetCatalogScript.is_valid(pet) else PetCatalogScript.DEFAULT_KEY
	lobby_players[sender_id] = info
	lobby_updated.emit()


func start_multiplayer_game() -> void:
	if not is_host or not all_players_ready():
		return
	world_map_open = false
	_world_map_reset_votes()
	GameManager.difficulty = mini(GameManager.difficulty, int((load("res://scripts/meta_progress.gd") as GDScript).call("highest_open_difficulty", GameManager.selected_map)))
	_rpc_start_game.rpc(GameManager.selected_map, GameManager.difficulty)


const SOUL_PATH_TIMEOUT := 30.0
const SOUL_PATH_MAX := 16
var soul_path_open: bool = false
var soul_path_time_left: float = 0.0
var soul_path_ready: Dictionary = {}
var _soul_path_live: bool = false

signal soul_path_changed(open: bool)
signal soul_path_ready_changed
signal soul_path_finished


func host_begin_soul_path() -> bool:
	if not world_map_vote_needed():
		return false
	_soul_path_reset()
	soul_path_open = true
	_soul_path_live = true
	soul_path_time_left = SOUL_PATH_TIMEOUT
	_rpc_soul_path.rpc(true, soul_path_time_left)
	soul_path_changed.emit(true)
	return true


func host_close_soul_path() -> void:
	if not is_host or not soul_path_open:
		return
	_soul_path_reset()
	if is_multiplayer_active:
		_rpc_soul_path.rpc(false, 0.0)
	soul_path_changed.emit(false)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_soul_path(open: bool, time_left: float) -> void:
	if not _from_host() or is_host:
		return
	_soul_path_reset()
	soul_path_open = open
	soul_path_time_left = clampf(time_left, 0.0, SOUL_PATH_TIMEOUT)
	soul_path_changed.emit(open)


func set_soul_path_ready(on: bool) -> void:
	if not is_multiplayer_active or not soul_path_open:
		return
	var me: int = multiplayer.get_unique_id()
	if is_host:
		_host_record_soul_path_ready(me, on)
		return
	if on:
		soul_path_ready[me] = true
	else:
		soul_path_ready.erase(me)
	soul_path_ready_changed.emit()
	_rpc_soul_path_ready.rpc_id(_host_peer_id(), on)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_soul_path_ready(on: bool) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	_host_record_soul_path_ready(multiplayer.get_remote_sender_id(), on)


func _host_record_soul_path_ready(pid: int, on: bool) -> void:
	if not is_host or not _soul_path_live or not lobby_players.has(pid) or soul_path_ready.has(pid) == on:
		return
	if on:
		soul_path_ready[pid] = true
	else:
		soul_path_ready.erase(pid)
	soul_path_ready_changed.emit()
	if not _check_soul_path_complete():
		_broadcast_soul_path_ready()


func _check_soul_path_complete() -> bool:
	if not _soul_path_live or lobby_players.is_empty():
		return false
	for pid in lobby_players.keys():
		if not soul_path_ready.has(pid):
			return false
	_finish_soul_path()
	return true


func _broadcast_soul_path_ready() -> void:
	var pids := PackedInt32Array()
	for pid in soul_path_ready.keys():
		pids.append(int(pid))
	_rpc_soul_path_ready_list.rpc(pids, soul_path_time_left)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_soul_path_ready_list(pids: PackedInt32Array, time_left: float) -> void:
	if not _from_host() or is_host or not soul_path_open:
		return
	var me: int = multiplayer.get_unique_id()
	var mine: bool = soul_path_ready.has(me)
	soul_path_ready.clear()
	for i in mini(pids.size(), SOUL_PATH_MAX):
		soul_path_ready[int(pids[i])] = true
	if mine:
		soul_path_ready[me] = true
	else:
		soul_path_ready.erase(me)
	soul_path_time_left = clampf(time_left, 0.0, SOUL_PATH_TIMEOUT)
	soul_path_ready_changed.emit()


func _finish_soul_path() -> void:
	if not is_host or not _soul_path_live:
		return
	_soul_path_live = false
	soul_path_time_left = 0.0
	soul_path_finished.emit()


func _on_soul_path_player_left(peer_id: int) -> void:
	if not is_host or not _soul_path_live:
		return
	soul_path_ready.erase(peer_id)
	soul_path_ready_changed.emit()
	if not _check_soul_path_complete():
		_broadcast_soul_path_ready()


func _soul_path_reset() -> void:
	soul_path_open = false
	soul_path_time_left = 0.0
	soul_path_ready.clear()
	_soul_path_live = false


func update_soul_path_timer(delta: float) -> void:
	if not is_multiplayer_active or not soul_path_open:
		return
	if not is_host:
		soul_path_time_left = maxf(0.0, soul_path_time_left - delta)
		return
	if _soul_path_live:
		soul_path_time_left -= delta
		if soul_path_time_left <= 0.0:
			_finish_soul_path()


signal world_map_changed(open: bool, map_id: String)
var world_map_open: bool = false
var world_map_pick: String = ""
var world_map_open_ids: Array = []


func broadcast_world_map(open: bool, map_id: String = "") -> void:
	if not is_host or not is_multiplayer_active:
		return
	if not open:
		_world_map_reset_votes()
	world_map_open = open
	world_map_pick = map_id
	world_map_open_ids = MapProfilesScript.open_ids()
	_rpc_world_map.rpc(open, map_id, PackedStringArray(world_map_open_ids))


@rpc("any_peer", "call_remote", "reliable")
func _rpc_world_map(open: bool, map_id: String, open_ids: PackedStringArray) -> void:
	if not _from_host():
		return
	if not open or not world_map_open:
		_world_map_reset_votes()
	world_map_open = open
	world_map_pick = map_id if MapProfilesScript.has_profile(map_id) else MapProfilesScript.DEFAULT_ID
	world_map_open_ids = []
	for id: String in open_ids:
		if MapProfilesScript.is_selectable(id) and not world_map_open_ids.has(id):
			world_map_open_ids.append(id)
	if world_map_open_ids.is_empty():
		world_map_open_ids = [MapProfilesScript.fallback_id()]
	world_map_changed.emit(open, world_map_pick)


const WORLD_MAP_VOTE_TIMEOUT := 10.0
const WORLD_MAP_RESULT_HOLD := 2.5
const WORLD_MAP_VOTE_MAX := 16
var world_map_votes: Dictionary = {}
var world_map_vote_time_left: float = 0.0
var world_map_vote_winner: String = ""
var world_map_vote_tie: bool = false
var _world_map_vote_live: bool = false
var _world_map_hold_left: float = -1.0
var _world_map_my_vote: String = ""

signal world_map_votes_changed
signal world_map_vote_resolved(map_id: String, tie: bool)
signal world_map_vote_finished(map_id: String)


func world_map_vote_needed() -> bool:
	return is_host and is_multiplayer_active and lobby_players.size() >= 2


static func world_map_tally(votes: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for pid in votes.keys():
		var id: String = str(votes[pid])
		out[id] = int(out.get(id, 0)) + 1
	return out


static func world_map_decide(votes: Dictionary, fallback: String, roll: int) -> Array:
	var tally: Dictionary = world_map_tally(votes)
	if tally.is_empty():
		return [fallback, false]
	var best: int = 0
	for id: String in tally:
		best = maxi(best, int(tally[id]))
	var tied: Array[String] = []
	for id: String in MapProfilesScript.selectable_ids():
		if int(tally.get(id, 0)) == best:
			tied.append(id)
	if tied.is_empty():
		return [fallback, false]
	if tied.size() == 1:
		return [tied[0], false]
	return [tied[absi(roll) % tied.size()], true]


func my_world_map_vote() -> String:
	var me: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	return str(world_map_votes.get(me, _world_map_my_vote))


func host_begin_world_map_vote(initial_map: String) -> void:
	if not world_map_vote_needed():
		return
	_world_map_reset_votes()
	_world_map_vote_live = true
	world_map_vote_time_left = WORLD_MAP_VOTE_TIMEOUT
	broadcast_world_map(true, initial_map)
	_broadcast_world_map_votes()
	world_map_votes_changed.emit()


func cast_world_map_vote(map_id: String) -> void:
	if not is_multiplayer_active or not world_map_open or world_map_vote_winner != "":
		return
	if not MapProfilesScript.selectable_ids().has(map_id):
		return
	var me: int = multiplayer.get_unique_id()
	if is_host:
		_host_record_world_map_vote(me, map_id)
		return
	_world_map_my_vote = map_id
	world_map_votes[me] = map_id
	world_map_votes_changed.emit()
	_rpc_cast_world_map_vote.rpc_id(_host_peer_id(), map_id)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_cast_world_map_vote(map_id: String) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	_host_record_world_map_vote(multiplayer.get_remote_sender_id(), map_id)


func _host_record_world_map_vote(pid: int, map_id: String) -> void:
	if not is_host or not _world_map_vote_live or not lobby_players.has(pid):
		return
	if not MapProfilesScript.open_ids().has(map_id) or str(world_map_votes.get(pid, "")) == map_id:
		return
	world_map_votes[pid] = map_id
	world_map_votes_changed.emit()
	if not _check_world_map_vote_complete():
		_broadcast_world_map_votes()


func _check_world_map_vote_complete() -> bool:
	if not _world_map_vote_live or lobby_players.is_empty():
		return false
	for pid in lobby_players.keys():
		if not world_map_votes.has(pid):
			return false
	_finish_world_map_vote()
	return true


func _broadcast_world_map_votes() -> void:
	var pids := PackedInt32Array()
	var maps := PackedStringArray()
	for pid in world_map_votes.keys():
		pids.append(int(pid))
		maps.append(str(world_map_votes[pid]))
	_rpc_world_map_votes.rpc(pids, maps, world_map_vote_time_left)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_world_map_votes(pids: PackedInt32Array, maps: PackedStringArray, time_left: float) -> void:
	if not _from_host() or is_host or world_map_vote_winner != "":
		return
	world_map_votes.clear()
	for i in mini(mini(pids.size(), maps.size()), WORLD_MAP_VOTE_MAX):
		if MapProfilesScript.selectable_ids().has(maps[i]):
			world_map_votes[int(pids[i])] = maps[i]
	if _world_map_my_vote != "":
		world_map_votes[multiplayer.get_unique_id()] = _world_map_my_vote
	world_map_vote_time_left = maxf(time_left, 0.0)
	world_map_votes_changed.emit()


func _finish_world_map_vote() -> void:
	if not is_host or not _world_map_vote_live:
		return
	_world_map_vote_live = false
	var open: Array = MapProfilesScript.open_ids()
	var fallback: String = GameManager.selected_map if open.has(GameManager.selected_map) \
			else MapProfilesScript.next_open_id(open)
	var res: Array = world_map_decide(world_map_votes, fallback, randi())
	_broadcast_world_map_votes()
	_world_map_hold_left = WORLD_MAP_RESULT_HOLD
	_rpc_world_map_vote_result.rpc(str(res[0]), bool(res[1]))


@rpc("any_peer", "call_local", "reliable")
func _rpc_world_map_vote_result(map_id: String, tie: bool) -> void:
	if not _from_host():
		return
	world_map_vote_winner = map_id if MapProfilesScript.has_profile(map_id) else MapProfilesScript.DEFAULT_ID
	world_map_vote_tie = tie
	world_map_vote_time_left = 0.0
	world_map_vote_resolved.emit(world_map_vote_winner, tie)


func _on_world_map_voter_left(peer_id: int) -> void:
	if not is_host or not _world_map_vote_live:
		return
	world_map_votes.erase(peer_id)
	world_map_votes_changed.emit()
	if not _check_world_map_vote_complete():
		_broadcast_world_map_votes()


func _world_map_reset_votes() -> void:
	world_map_votes.clear()
	world_map_vote_time_left = 0.0
	world_map_vote_winner = ""
	world_map_vote_tie = false
	_world_map_vote_live = false
	_world_map_hold_left = -1.0
	_world_map_my_vote = ""


func update_world_map_vote_timer(delta: float) -> void:
	if not is_multiplayer_active or not world_map_open:
		return
	if not is_host:
		if world_map_vote_winner == "":
			world_map_vote_time_left = maxf(0.0, world_map_vote_time_left - delta)
		return
	if _world_map_vote_live:
		world_map_vote_time_left -= delta
		if world_map_vote_time_left <= 0.0:
			_finish_world_map_vote()
	elif _world_map_hold_left >= 0.0:
		_world_map_hold_left -= delta
		if _world_map_hold_left < 0.0:
			_world_map_hold_left = -1.0
			world_map_vote_finished.emit(world_map_vote_winner)


const RandomCharacterScript := preload("res://scripts/random_character.gd")


func _resolve_random_characters() -> void:
	_host_chars.clear()
	var picks: Dictionary = CharClaimScript.resolve_random(lobby_players)
	for pid in picks:
		lobby_players[pid]["char_id"] = picks[pid]
	if local_char_id < 0:
		var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
		local_char_id = int(picks[my_id]) if picks.has(my_id) else RandomCharacterScript.resolve(local_char_id)


@rpc("any_peer", "call_local", "reliable")
func _rpc_start_game(map_id: String = "dort_kose", difficulty: int = 2) -> void:
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id != 0 and sender_id != _host_peer_id():
		return

	_is_rejoining_midgame = false
	_soul_path_reset()
	world_map_open = false
	_world_map_reset_votes()
	_resolve_random_characters()
	GameManager.reset()
	GameManager.selected_map = map_id if MapProfilesScript.has_profile(map_id) else MapProfilesScript.DEFAULT_ID
	GameManager.difficulty = difficulty
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if lobby_players.has(my_id):
		GameManager.set_run_character(lobby_players[my_id]["char_id"])
	else:
		GameManager.set_run_character(local_char_id)

	_loading_done.clear()
	_clear_life_states()

	if is_host:
		_game_roster_uids.clear()
		_rejoin_snapshots.clear()
		_left_chars.clear()
		_game_peers.clear()
		_main_ready_peers.clear()
		for pid in lobby_players:
			_game_peers[int(pid)] = true
			var uid_here: String = str(_peer_uid.get(int(pid), ""))
			if uid_here != "":
				_game_roster_uids[uid_here] = true
		_game_roster_uids[local_player_uid] = true
	_join_blocked_by_game = false
	_ready_roster = []
	_ready_roster_known = false
	_is_game_in_progress = true
	_last_host_msg_msec = Time.get_ticks_msec()
	if is_host:
		_roster_order.clear()
		_publish_migration_roster()
	_sync_online_lobby_state()
	game_started.emit()
	_change_scene("res://scenes/loading_screen.tscn")


var _is_game_in_progress: bool = false
var _is_rejoining_midgame: bool = false
var _catchup_requested: bool = false


@rpc("any_peer", "reliable")
func _rpc_join_in_progress_game(map_id: String = "dort_kose", difficulty: int = 2) -> void:
	if not _from_host():
		return
	if not _migration.is_empty():
		_migration = {}
		GameManager.run_record_suppressed = true
		get_tree().paused = false
		host_migration_state.emit("", true)
	_last_host_msg_msec = Time.get_ticks_msec()
	GameManager.reset()
	GameManager.selected_map = map_id if MapProfilesScript.has_profile(map_id) else MapProfilesScript.DEFAULT_ID
	GameManager.difficulty = difficulty
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if local_char_id < 0:
		var pick: int = RandomCharacterScript.resolve(local_char_id)
		if not update_local_character(pick):
			update_local_character(CharClaimScript.free_starter(_chars_taken_for(my_id), pick))
	if lobby_players.has(my_id):
		GameManager.set_run_character(lobby_players[my_id]["char_id"])
	else:
		GameManager.set_run_character(local_char_id)
	_apply_rejoin_game_state()
	_is_rejoining_midgame = true
	_catchup_requested = false
	game_started.emit()
	_change_scene("res://scenes/loading_screen.tscn")


const HostMigrationScript := preload("res://scripts/net/host_migration.gd")

signal host_migration_state(text: String, done: bool)

var _roster_order: Array = []
var _peer_addr: Dictionary = {}
var _peer_eos: Dictionary = {}
var _migration_roster: Array = []
var _migration_known_uids: Array = []
var _migration_known_ver: Dictionary = {}
var _migration_port: int = 0
var host_handover: Dictionary = {}
var migration_handover: Dictionary = {}
var _last_atmosphere_state: Dictionary = {}
var _last_host_msg_msec: int = 0
var _heartbeat_timer: float = 0.0
var _last_process_msec: int = 0
var _migration: Dictionary = {}
var _migration_resume_gm: Dictionary = {}


func is_host_migrating() -> bool:
	return not _migration.is_empty()


const QUIT_GRACE_SEC := 0.6
var _closing_for_quit: bool = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_graceful_quit_if_hosting()
		_flush_balance_then_quit_if_client()


const BALANCE_FLUSH_SEC := 0.35


func flush_balance_before_leave() -> void:
	if is_host:
		_flush_own_balance_record()
		await collect_client_balance_records()
		return
	if not is_multiplayer_active or _peer == null:
		return
	var main: Node = get_tree().current_scene
	if main != null and main.has_method("flush_run_record_before_leave") and bool(main.call("flush_run_record_before_leave")):
		await get_tree().create_timer(BALANCE_FLUSH_SEC, true, false, true).timeout


func _flush_own_balance_record() -> void:
	if not is_host or not is_multiplayer_active:
		return
	var main: Node = get_tree().current_scene
	if main != null and main.has_method("flush_run_record_before_leave"):
		main.call("flush_run_record_before_leave")


const BALANCE_COLLECT_TIMEOUT_SEC := 2.0
const BALANCE_COLLECT_POLL_SEC := 0.05
var _balance_ack_pending: Dictionary = {}
var _balance_collecting: bool = false


func collect_client_balance_records() -> void:
	if _balance_collecting or not is_host or not is_multiplayer_active or _peer == null or not _is_game_in_progress:
		return
	_balance_ack_pending.clear()
	var connected: Array = multiplayer.get_peers()
	for pid in game_ready_peers():
		if connected.has(int(pid)):
			_balance_ack_pending[int(pid)] = true
	if _balance_ack_pending.is_empty():
		return
	_balance_collecting = true
	_rpc_request_balance_flush.rpc()
	var waited: float = 0.0
	while not _balance_ack_pending.is_empty() and waited < BALANCE_COLLECT_TIMEOUT_SEC:
		await get_tree().create_timer(BALANCE_COLLECT_POLL_SEC, true, false, true).timeout
		waited += BALANCE_COLLECT_POLL_SEC
		var still: Array = multiplayer.get_peers() if multiplayer.has_multiplayer_peer() else []
		for pid in _balance_ack_pending.keys():
			if not still.has(int(pid)):
				_balance_ack_pending.erase(pid)
	_net_log("balans toplama bitti: bekleyen=%d, süre=%.2f sn" % [_balance_ack_pending.size(), waited])
	_balance_ack_pending.clear()
	_balance_collecting = false


@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_balance_flush() -> void:
	if is_host or not _from_host() or multiplayer.get_remote_sender_id() == 0:
		return
	var main: Node = get_tree().current_scene
	if main != null and main.has_method("flush_run_record_before_leave"):
		main.call("flush_run_record_before_leave")
	var host_id: int = _host_peer_id()
	if host_id > 0 and multiplayer.get_peers().has(host_id):
		_rpc_balance_flush_ack.rpc_id(host_id)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_balance_flush_ack() -> void:
	if not is_host or _from_unadmitted_peer():
		return
	_balance_ack_pending.erase(multiplayer.get_remote_sender_id())


func _flush_balance_then_quit_if_client() -> void:
	if _closing_for_quit or is_host or not is_multiplayer_active or _peer == null or not _is_game_in_progress:
		return
	var main: Node = get_tree().current_scene
	if main == null or not main.has_method("flush_run_record_before_leave"):
		return
	_closing_for_quit = true
	get_tree().auto_accept_quit = false
	if bool(main.call("flush_run_record_before_leave")):
		await get_tree().create_timer(BALANCE_FLUSH_SEC, true, false, true).timeout
	_quit_app()


func _hosting_online_game() -> bool:
	return is_host and is_multiplayer_active and is_online_session and _is_game_in_progress and _peer != null


func _graceful_quit_if_hosting() -> void:
	if _closing_for_quit or not _hosting_online_game():
		return
	_closing_for_quit = true
	get_tree().auto_accept_quit = false
	_flush_own_balance_record()
	await collect_client_balance_records()
	close_room()
	await get_tree().create_timer(QUIT_GRACE_SEC, true, false, true).timeout
	_quit_app()


func _quit_app() -> void:
	var current: Node = get_tree().current_scene
	while current != null and is_instance_valid(current) and current.has_method("is_loader_busy") and bool(current.call("is_loader_busy")):
		await get_tree().process_frame
	get_tree().quit()


func _publish_migration_roster() -> void:
	if not is_host or not is_multiplayer_active or not multiplayer.has_multiplayer_peer() or not _is_game_in_progress or _peer == null:
		return
	var local_id: int = multiplayer.get_unique_id()
	_peer_uid[local_id] = local_player_uid
	_roster_order.erase(local_player_uid)
	_roster_order.insert(0, local_player_uid)
	var connected: Array = _game_peers.keys()
	for pid in connected:
		var uid: String = str(_peer_uid.get(int(pid), ""))
		if uid != "" and not _roster_order.has(uid):
			_roster_order.append(uid)
	_migration_roster = HostMigrationScript.build_roster(lobby_players, _peer_uid, _peer_addr, _peer_eos, _roster_order, connected)
	_migration_port = HostMigrationScript.parse_port(room_code)
	_migration_known_uids = _game_roster_uids.keys()
	_uid_verifier[local_player_uid] = local_player_proof().sha256_text()
	_migration_known_ver = _uid_verifier.duplicate()
	for pid in connected:
		if int(pid) != local_id:
			_rpc_migration_roster.rpc_id(int(pid), _migration_roster, _migration_port, _migration_known_uids, _migration_known_ver, _life_by_uid)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_migration_roster(entries: Array, port: int, known_uids: Array = [], known_ver: Dictionary = {}, life: Dictionary = {}) -> void:
	if is_host or not _from_host():
		return
	_life_by_uid = life
	_migration_roster = entries
	_migration_port = port
	_migration_known_uids = known_uids
	_migration_known_ver = known_ver


func publish_host_handover(data: Dictionary) -> void:
	if not is_host or not is_multiplayer_active:
		return
	host_handover = data.duplicate(true)
	for pid in game_ready_peers():
		_rpc_host_handover.rpc_id(int(pid), host_handover)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_host_handover(data: Dictionary) -> void:
	if is_host or not _from_host():
		return
	host_handover = data


@rpc("any_peer", "call_remote", "unreliable")
func _rpc_host_heartbeat() -> void:
	if is_host or not _from_host():
		return
	_last_host_msg_msec = Time.get_ticks_msec()


func _process_host_heartbeat(delta: float) -> void:
	var now: int = Time.get_ticks_msec()
	var stalled: bool = _last_process_msec > 0 and now - _last_process_msec > 3000
	_last_process_msec = now
	if not is_multiplayer_active or not _is_game_in_progress or not multiplayer.has_multiplayer_peer() or _peer == null:
		return
	if is_host:
		_heartbeat_timer += delta
		if _heartbeat_timer >= HostMigrationScript.HEARTBEAT_INTERVAL_SEC:
			_heartbeat_timer = 0.0
			var local_id: int = multiplayer.get_unique_id()
			for pid in _game_peers.keys():
				if int(pid) != local_id:
					_rpc_host_heartbeat.rpc_id(int(pid))
		return
	if not _migration.is_empty() or _last_host_msg_msec <= 0:
		return
	if stalled:
		_last_host_msg_msec = now
	elif now - _last_host_msg_msec > HostMigrationScript.HOST_SILENCE_LIMIT_MSEC:
		_net_log("KALP ATIŞI SESSİZLİĞİ: %d ms host'tan ses yok (limit %d) -> host düşmüş sayılıyor" % [now - _last_host_msg_msec, HostMigrationScript.HOST_SILENCE_LIMIT_MSEC])
		_last_host_msg_msec = now
		_on_server_disconnected()


func _can_migrate() -> bool:
	if not is_multiplayer_active or is_host or not _is_game_in_progress or _migration_roster.is_empty():
		return false
	var scene: Node = get_tree().current_scene
	if scene == null or scene.name != "Main" or GameManager.is_game_over:
		return false
	return not (scene.has_method("has_victory_screen") and bool(scene.call("has_victory_screen")))


func _try_begin_host_migration() -> bool:
	if not _migration.is_empty():
		return true
	if not _can_migrate():
		return false
	var cands: Array = HostMigrationScript.candidates(_migration_roster, HostMigrationScript.host_uid(_migration_roster))
	if HostMigrationScript.index_of(cands, local_player_uid) < 0:
		return false
	_net_log("HOST DEVRİ BAŞLIYOR: aday sayısı %d, ben %d. sıradayım" % [cands.size(), HostMigrationScript.index_of(cands, local_player_uid)])
	_capture_migration_resume()
	_migration = {"cands": cands, "idx": 0, "t0": Time.get_ticks_msec(), "attempt_start": 0, "status": "idle", "last_try": 0, "failed": false,
		"online": is_online_session}
	if _peer:
		_peer.close()
		_peer = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	is_host = false
	lobby_players.clear()
	_loading_done.clear()
	_visual_drops.clear()
	_pending_removed_drops.clear()
	chest_busy_peers.clear()
	level_up_busy_peers.clear()
	mini_shop_pending_peers.clear()
	_confirmed_dead_peers.clear()
	_game_peers.clear()
	_main_ready_peers.clear()
	_ready_roster = []
	_ready_roster_known = false
	_is_rejoining_midgame = false
	_catchup_requested = false
	_join_blocked_by_game = false
	_denied_by_game = false
	get_tree().paused = true
	host_migration_state.emit("Host ayrıldı. Yeni host belirleniyor...", false)
	return true


func _capture_migration_resume() -> void:
	var snap: Dictionary = {}
	var pl: Node = get_tree().get_first_node_in_group("player")
	if pl != null and pl.has_method("get_rejoin_snapshot"):
		snap = pl.call("get_rejoin_snapshot")
	_pending_rejoin = {"snap": snap, "team_level": GameManager.team_level, "team_xp": GameManager.team_xp, "team_xp_needed": GameManager.team_xp_needed}
	for e in _migration_roster:
		var uid: String = str((e as Dictionary).get("uid", ""))
		var pid: int = int((e as Dictionary).get("peer", 0))
		if uid == "" or pid <= 0:
			continue
		var stored: Dictionary = _life_by_uid.get(uid, {})
		_life_by_uid[uid] = _capture_life(pid, uid == local_player_uid, str(stored.get("state", LIFE_ALIVE)))
	if _life_by_uid.has(local_player_uid):
		_pending_rejoin["life"] = _life_by_uid[local_player_uid]
	_migration_resume_gm = {"game_time": GameManager.game_time, "victory": GameManager.victory_reached, "endless": GameManager.endless_active,
		"layer": GameManager.endless_layer, "max_tier": GameManager.run_max_tier, "castle_wave": GameManager.castle_wave, "castle_ends": GameManager.castle_wave_ends_at,
		"banked": GameManager.run_shards_banked, "victory_given": GameManager.run_victory_shards_given,
		"earned": GameManager.run_shards_earned, "marks": GameManager.run_shard_marks.duplicate()}


func _apply_migration_resume_gm() -> void:
	if _migration_resume_gm.is_empty():
		return
	GameManager.game_time = float(_migration_resume_gm.get("game_time", 0.0))
	GameManager.victory_reached = bool(_migration_resume_gm.get("victory", false))
	GameManager.endless_active = bool(_migration_resume_gm.get("endless", false))
	GameManager.endless_layer = int(_migration_resume_gm.get("layer", 0))
	GameManager.castle_wave = maxi(int(_migration_resume_gm.get("castle_wave", 1)), 1)
	GameManager.castle_wave_ends_at = float(_migration_resume_gm.get("castle_ends", -1.0))
	GameManager.run_max_tier = maxi(GameManager.run_max_tier, int(_migration_resume_gm.get("max_tier", 1)))
	GameManager.run_shards_banked = maxi(GameManager.run_shards_banked, int(_migration_resume_gm.get("banked", 0)))
	GameManager.run_victory_shards_given = GameManager.run_victory_shards_given or bool(_migration_resume_gm.get("victory_given", false))
	GameManager.run_shards_earned = maxi(GameManager.run_shards_earned, int(_migration_resume_gm.get("earned", 0)))
	var marks: Dictionary = _migration_resume_gm.get("marks", {})
	if not marks.is_empty() and int(marks.get("min", 0)) >= int(GameManager.run_shard_marks.get("min", 0)):
		GameManager.run_shard_marks = marks.duplicate()
	_migration_resume_gm = {}


const LinkQualityScript := preload("res://scripts/net/link_quality.gd")
const LINK_PING_INTERVAL := 1.0
const LINK_LOG_INTERVAL := 30.0
var _link = LinkQualityScript.new()
var _link_ping_timer: float = 0.0
var _link_last_msec: int = 0
const DEAD_LINK_DROP_MSEC := 15000
const RECONNECT_NOTICE_MSEC := 4000
var _link_log_timer: float = 0.0


const SilenceLogScript := preload("res://scripts/net/silence_log.gd")
const SILENCE_REPORT_MAX := 20
var silence_log = SilenceLogScript.new()
var _silence_reports_by_peer: Dictionary = {}


func _process_silence_log(now: int) -> void:
	var client_game: bool = is_multiplayer_active and _is_game_in_progress and not is_host
	if not client_game and not silence_log.active:
		silence_log.idle()
		return
	var player: Node = get_tree().get_first_node_in_group("player")
	var ult_on: bool = player != null and str(player.get("skill3_state")) == "active"
	silence_log.step(now, ult_on)
	var warn: bool = client_game and not GameManager.is_game_over and is_reconnecting()
	if warn:
		if silence_log.active:
			silence_log.track(link_silence_ms())
		else:
			_net_log("!uyarı " + silence_log.begin(now, link_silence_ms(), ult_on, _silence_context(now)))
		return
	if not silence_log.active:
		return
	var recovered: bool = client_game and _migration.is_empty() and link_silence_ms() < RECONNECT_NOTICE_MSEC
	var line: String = silence_log.finish(now, recovered)
	_net_log("!uyarı " + line)
	if recovered and multiplayer.has_multiplayer_peer() and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED \
			and _host_peer_id() != multiplayer.get_unique_id():
		_rpc_client_silence_report.rpc_id(_host_peer_id(), line)


func _silence_context(now: int) -> String:
	var host_id: int = _host_peer_id()
	var s: Dictionary = link_stats(host_id)
	return "karakter=%d fps=%d ping=%.0f ms jitter=%.0f kayıp=%%%.0f heartbeat=%d ms pong=%d ms yaratık=%d" % [GameManager.selected_char_id,
		int(Engine.get_frames_per_second()), float(s["rtt"]), float(s["jitter"]), float(s["loss"]) * 100.0,
		now - _last_host_msg_msec if _last_host_msg_msec > 0 else 0, _link.silent_ms(host_id, now), get_tree().get_nodes_in_group("enemies").size()]


@rpc("any_peer", "call_remote", "reliable")
func _rpc_client_silence_report(text: String) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	var count: int = int(_silence_reports_by_peer.get(sender, 0))
	if sender <= 0 or count >= SILENCE_REPORT_MAX:
		return
	_silence_reports_by_peer[sender] = count + 1
	var who: String = str((lobby_players.get(sender, {}) as Dictionary).get("name", "?"))
	_net_log("UYARI RAPORU peer %d (%s): %s" % [sender, who, text.left(500).replace("\n", " ")])


func _wrap_eos_peer(eos_peer: MultiplayerPeer) -> MultiplayerPeer:
	for sig in ["peer_connection_established", "peer_connection_interrupted", "peer_connection_closed"]:
		if eos_peer.has_signal(sig):
			eos_peer.connect(sig, _on_eos_connection_event.bind(sig))
	return FragmentPeerScript.new(eos_peer)


func _on_eos_connection_event(a: Variant = null, b: Variant = null) -> void:
	var sig: String = str(b) if b is String else str(a)
	var data: Variant = a if a is Dictionary else (b if b is Dictionary else {})
	var parts: PackedStringArray = []
	if data is Dictionary:
		for k in (data as Dictionary).keys():
			var v: String = str((data as Dictionary)[k])
			if str(k).ends_with("user_id") or str(k).ends_with("_id"):
				v = v.left(8)
			parts.append("%s=%s" % [str(k), v])
	_net_log("ağ: Epic %s %s" % [sig, ", ".join(parts)])


func _tune_enet_peer(pid: int) -> void:
	if not (_peer is ENetMultiplayerPeer) or (not is_host and pid != 1):
		return
	var pp: ENetPacketPeer = (_peer as ENetMultiplayerPeer).get_peer(pid)
	if pp != null:
		pp.throttle_configure(5000, ENetPacketPeer.PACKET_THROTTLE_SCALE, 0)


func _process_link_quality(delta: float) -> void:
	if not is_multiplayer_active or _peer == null or not multiplayer.has_multiplayer_peer() \
			or multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED or not _migration.is_empty():
		return
	_link_ping_timer += delta
	var frame_now: int = Time.get_ticks_msec()
	if _link_last_msec > 0 and frame_now - _link_last_msec > 3000:
		_link.forgive(frame_now)
	_link_last_msec = frame_now
	if _link_ping_timer >= LINK_PING_INTERVAL:
		_link_ping_timer = 0.0
		var now: int = Time.get_ticks_msec()
		if is_host and _is_game_in_progress:
			_drop_dead_links(now)
		var targets: Array = []
		if is_host:
			for pid in multiplayer.get_peers():
				if lobby_players.has(int(pid)):
					targets.append(int(pid))
		elif lobby_players.has(multiplayer.get_unique_id()):
			targets.append(_host_peer_id())
		for pid in targets:
			_rpc_net_ping.rpc_id(pid, _link.next_ping(pid, now), now)
	if not _is_game_in_progress:
		return
	_link_log_timer += delta
	if _link_log_timer >= LINK_LOG_INTERVAL:
		_link_log_timer = 0.0
		_log_link_summary()


func _drop_dead_links(now: int) -> void:
	for pid in multiplayer.get_peers():
		var p: int = int(pid)
		if p == 1 or not _game_peers.has(p):
			continue
		var quiet: int = _link.silent_ms(p, now)
		if quiet >= DEAD_LINK_DROP_MSEC:
			_net_log("ÖLÜ BAĞLANTI: peer %d'den %d ms cevap yok -> bağlantı kapatılıyor (istemci kendini yeniden bağlar)" % [p, quiet])
			_link.forget(p)
			multiplayer.multiplayer_peer.disconnect_peer(p)


func link_silence_ms() -> int:
	if not is_multiplayer_active or is_host or not multiplayer.has_multiplayer_peer():
		return 0
	var now: int = Time.get_ticks_msec()
	var beat: int = now - _last_host_msg_msec if _last_host_msg_msec > 0 else 0
	var pong: int = _link.silent_ms(_host_peer_id(), now)
	return mini(beat, pong) if pong > 0 and beat > 0 else maxi(beat, pong)


func is_reconnecting() -> bool:
	if not is_multiplayer_active or not _is_game_in_progress:
		return false
	if not _migration.is_empty():
		return true
	return link_silence_ms() >= RECONNECT_NOTICE_MSEC


func _log_link_summary() -> void:
	var now: int = Time.get_ticks_msec()
	var parts: PackedStringArray = []
	for pid in _link.peers():
		var s: Dictionary = _link.stats(int(pid), now)
		var line: String = "peer %d rtt=%.0f jitter=%.0f kayıp=%%%.0f" % [int(pid), float(s["rtt"]), float(s["jitter"]), float(s["loss"]) * 100.0]
		if _peer is ENetMultiplayerPeer:
			var pp: ENetPacketPeer = (_peer as ENetMultiplayerPeer).get_peer(int(pid))
			if pp != null:
				line += " (enet rtt=%d kayıp=%%%.1f)" % [int(pp.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)),
						pp.get_statistic(ENetPacketPeer.PEER_PACKET_LOSS) / float(ENetPacketPeer.PACKET_LOSS_SCALE) * 100.0]
		parts.append(line)
	_net_log("ağ: fps=%d fizik=%.1fms | %s" % [int(Engine.get_frames_per_second()), Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, " | ".join(parts)])


func link_stats(pid: int) -> Dictionary:
	return _link.stats(pid, Time.get_ticks_msec())


func host_rtt_ms() -> int:
	if not is_multiplayer_active or is_host:
		return -1
	var r: float = float(link_stats(_host_peer_id())["rtt"])
	return roundi(r) if r >= 0.0 else -1


@rpc("any_peer", "call_remote", "unreliable")
func _rpc_net_ping(seq: int, t_sent: int) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if sender == 0 or (not is_host and not _from_host()) or (is_host and not lobby_players.has(sender)):
		return
	_rpc_net_pong.rpc_id(sender, seq, t_sent)


@rpc("any_peer", "call_remote", "unreliable")
func _rpc_net_pong(seq: int, t_sent: int) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if sender == 0:
		return
	_link.on_pong(sender, seq, t_sent, Time.get_ticks_msec())


func _process_migration() -> void:
	if _migration.is_empty():
		return
	if str(_migration.get("status", "")) != "hosting" and not get_tree().paused:
		get_tree().paused = true
	var now: int = Time.get_ticks_msec()
	var online: bool = bool(_migration.get("online", false))
	var total_sec: float = HostMigrationScript.TOTAL_TIMEOUT_ONLINE_SEC if online else HostMigrationScript.TOTAL_TIMEOUT_SEC
	var window_sec: float = HostMigrationScript.ATTEMPT_WINDOW_ONLINE_SEC if online else HostMigrationScript.ATTEMPT_WINDOW_SEC
	if now - int(_migration["t0"]) > int(total_sec * 1000.0):
		_abort_migration("zaman aşımı")
		return
	var cands: Array = _migration["cands"]
	var idx: int = int(_migration["idx"])
	if idx >= cands.size():
		_abort_migration("sıradaki aday kalmadı")
		return
	var cand: Dictionary = cands[idx]
	var status: String = str(_migration["status"])
	var window_over: bool = now - int(_migration["attempt_start"]) > int(window_sec * 1000.0)
	match status:
		"idle":
			_migration["attempt_start"] = now
			if str(cand.get("uid", "")) == local_player_uid:
				_migration["status"] = "hosting"
				_migration_host_start()
			else:
				_migration["status"] = "connecting"
				host_migration_state.emit(Loc.t("Yeni host: %s - bağlanılıyor...") % str(cand.get("name", "Oyuncu")), false)
				_migration_try_connect(cand)
		"connecting":
			if window_over:
				_migration_next_candidate()
			elif bool(_migration["failed"]) and now - int(_migration["last_try"]) >= int(HostMigrationScript.RETRY_INTERVAL_SEC * 1000.0):
				_migration_try_connect(cand)
			elif online and now - int(_migration["last_try"]) >= int(HostMigrationScript.ONLINE_RETRY_SEC * 1000.0):
				_migration_try_connect(cand)
		"joining":
			if window_over:
				_migration_next_candidate()
		"hosting":
			if window_over:
				_migration_next_candidate()


func _migration_next_candidate() -> void:
	if _peer:
		_peer.close()
		_peer = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_migration["idx"] = int(_migration["idx"]) + 1
	_migration["status"] = "idle"
	_migration["failed"] = false
	lobby_players.clear()


func _migration_try_connect(cand: Dictionary) -> void:
	if _peer:
		_peer.close()
		_peer = null
	_migration["last_try"] = Time.get_ticks_msec()
	_migration["failed"] = false
	var online: bool = bool(_migration.get("online", false))
	if online:
		var eos_id: String = str(cand.get("eos", ""))
		if eos_id == "":
			_migration["failed"] = true
			return
		var eos_peer := EOSGMultiplayerPeer.new()
		if eos_peer.create_client(EosOnline.SOCKET_ID, eos_id) != OK:
			_migration["failed"] = true
			return
		_peer = _wrap_eos_peer(eos_peer)
		is_online_session = true
	else:
		var addr: String = HostMigrationScript.usable_addr(str(cand.get("addr", "")))
		var enet := ENetMultiplayerPeer.new()
		if enet.create_client(addr, _migration_port if _migration_port > 0 else 7777) != OK:
			_migration["failed"] = true
			return
		_peer = enet
		room_code = "%s:%d" % [addr, _migration_port]
	is_multiplayer_active = true
	is_host = false
	_host_peer = 1
	multiplayer.multiplayer_peer = _peer


func _migration_host_start() -> void:
	_net_log("YENİ HOST OLUYORUM (devir): sunucu kuruluyor")
	var online: bool = bool(_migration.get("online", false))
	var new_peer: MultiplayerPeer = null
	if online:
		var err: String = await EosOnline.ensure_ready_async(local_player_name)
		if _migration.is_empty():
			return
		var eos_peer := EOSGMultiplayerPeer.new()
		if not err.is_empty() or eos_peer.create_server(EosOnline.SOCKET_ID) != OK:
			_migration["status"] = "idle"
			_migration["idx"] = int(_migration["idx"]) + 1
			return
		new_peer = _wrap_eos_peer(eos_peer)
	else:
		var enet := ENetMultiplayerPeer.new()
		var port: int = _migration_port if _migration_port > 0 else 7777
		if enet.create_server(port, MAX_PLAYERS) != OK:
			_migration["status"] = "idle"
			_migration["idx"] = int(_migration["idx"]) + 1
			return
		new_peer = enet
	var cands: Array = _migration["cands"]
	_peer = new_peer
	multiplayer.multiplayer_peer = _peer
	is_multiplayer_active = true
	is_online_session = online
	is_host = true
	_host_peer = 1
	if not online:
		var ip: String = get_local_lan_ip()
		room_code = "%s:%d" % [ip, _migration_port] if ip != "" else "LAN:%d" % _migration_port
	else:
		room_code = Loc.t("İnternet (Epic) - %s") % local_player_name
	lobby_players = {1: {"name": local_player_name, "char_id": local_char_id, "is_ready": true, "is_host": true,
		"weapon": GameManager.selected_start_weapon, "spirit": GameManager.selected_spiritual, "pet": _local_pet()}}
	_peer_uid = {1: local_player_uid}
	_uid_verifier = _migration_known_ver.duplicate()
	_peer_addr.clear()
	_peer_eos.clear()
	_game_roster_uids.clear()
	for known_uid in _migration_known_uids:
		_game_roster_uids[str(known_uid)] = true
	_roster_order = [local_player_uid]
	for e in cands:
		var uid: String = str((e as Dictionary).get("uid", ""))
		_game_roster_uids[uid] = true
		if uid != local_player_uid:
			_roster_order.append(uid)
	_rejoin_snapshots.clear()
	_begin_awaiting_return(cands, online)
	_game_peers = {1: true}
	_main_ready_peers.clear()
	_ready_roster = []
	_ready_roster_known = false
	_chest_turn_last_peer = 0
	_is_game_in_progress = true
	_is_rejoining_midgame = true
	_catchup_requested = false
	migration_handover = {"migrated": true, "spawner": host_handover.get("spawner", {}), "atmosphere": _last_atmosphere_state.duplicate(true)}
	_migration = {}
	_admitted.clear()
	_auth_nonce.clear()
	if online:
		_advertise_migrated_room()
	else:
		_start_lan_beacon(_migration_port)
	get_tree().paused = false
	GameManager.run_record_suppressed = true
	GameManager.reset()
	GameManager.set_run_character(local_char_id)
	_apply_rejoin_game_state()
	_apply_migration_resume_gm()
	_last_host_msg_msec = Time.get_ticks_msec()
	host_migration_state.emit("Yeni host sensin! Oyun yeniden kuruluyor...", true)
	lobby_updated.emit()
	_change_scene("res://scenes/loading_screen.tscn")


## İlan host_lobby_async bitmeden yok: durum ondan ÖNCE yazılırsa kaybolur, oda listede "Lobide" görünür (eski host "Oyunda" odasını bulamaz).
func _advertise_migrated_room() -> void:
	await EosOnline.host_lobby_async(local_player_name, room_max_players, room_name, not room_password.is_empty(), GameManager.selected_map)
	_sync_online_lobby_state()


func _abort_migration(reason: String) -> void:
	_net_log("HOST DEVRİ İPTAL: %s" % reason)
	_migration = {}
	_pending_rejoin = {}
	_migration_resume_gm = {}
	get_tree().paused = false
	_clear_peer_state()
	connection_status_changed.emit(Loc.t("Host ayrıldı ve yeni host kurulamadı (%s).") % reason)
	host_migration_state.emit("", true)
	host_left_game.emit()


func peek_migration_handover() -> Dictionary:
	return migration_handover


var _peer_uid: Dictionary = {}
var _game_roster_uids: Dictionary = {}
var _rejoin_snapshots: Dictionary = {}
var _join_blocked_by_game: bool = false
var _denied_by_game: bool = false
var _pending_rejoin: Dictionary = {}
var _last_reported_snapshot_hash: int = 0
var _last_report_msec: int = 0


const LIFE_ALIVE := "alive"
const LIFE_DOWNED := "downed"
const LIFE_DEAD := "dead"
var _life_by_uid: Dictionary = {}
var _awaiting_return: Dictionary = {}
var _awaiting_return_until_msec: int = 0


func _clear_life_states() -> void:
	_life_by_uid.clear()
	_awaiting_return.clear()
	_confirmed_dead_peers.clear()


func _capture_life(peer_id: int, is_me: bool, fallback_state: String = LIFE_ALIVE) -> Dictionary:
	var node: Node = null
	if is_me:
		node = get_tree().get_first_node_in_group("player")
	else:
		for rp: Node in get_tree().get_nodes_in_group("remote_players"):
			if is_instance_valid(rp) and int(rp.get("peer_id")) == peer_id:
				node = rp
				break
	var state: String = fallback_state if node == null else LIFE_ALIVE
	if node != null and node.get("is_downed") == true:
		state = LIFE_DOWNED
	elif _confirmed_dead_peers.has(peer_id) or (node != null and node.get("is_dead") == true):
		state = LIFE_DEAD
	var base: int = GameManager.max_revives if is_me else GameManager.MetaUpgradesScript.BASE_REVIVES
	return {"hearts": int(GameManager.peer_revives.get(peer_id, base)), "state": state,
		"regen": float(GameManager._revive_regen_left.get(peer_id, -1.0)), "peak": int(GameManager._revive_peak.get(peer_id, 0))}


func _stash_leaver_life(peer_id: int) -> void:
	if not is_host or not _is_game_in_progress or not _game_peers.has(peer_id):
		return
	var uid: String = str(_peer_uid.get(peer_id, ""))
	if uid == "" or not _game_roster_uids.has(uid):
		return
	if _life_by_uid.has(uid) and not _main_ready_peers.has(peer_id):
		return
	_life_by_uid[uid] = _capture_life(peer_id, false)


func _host_apply_life(peer_id: int, uid: String) -> void:
	_awaiting_return.erase(uid)
	var life: Dictionary = _life_by_uid.get(uid, {})
	if life.is_empty():
		return
	if str(life.get("state", LIFE_ALIVE)) == LIFE_DEAD:
		_confirmed_dead_peers[peer_id] = true
	if int(life.get("peak", 0)) > 0:
		GameManager._revive_peak[peer_id] = int(life["peak"])
	GameManager.apply_revive_regen_sync(peer_id, float(life.get("regen", -1.0)))
	sync_revive_consumed.rpc(peer_id, int(life.get("hearts", GameManager.MetaUpgradesScript.BASE_REVIVES)))


func _begin_awaiting_return(cands: Array, online: bool) -> void:
	_awaiting_return.clear()
	for e in cands:
		var uid: String = str((e as Dictionary).get("uid", ""))
		if uid != "" and uid != local_player_uid and str((_life_by_uid.get(uid, {}) as Dictionary).get("state", LIFE_ALIVE)) != LIFE_DEAD:
			_awaiting_return[uid] = true
	if _awaiting_return.is_empty():
		return
	var wait: float = HostMigrationScript.TOTAL_TIMEOUT_ONLINE_SEC if online else HostMigrationScript.TOTAL_TIMEOUT_SEC
	_awaiting_return_until_msec = Time.get_ticks_msec() + int(wait * 1000.0)
	get_tree().create_timer(wait + 0.1).timeout.connect(_on_awaiting_return_expired)


func _is_awaiting_return() -> bool:
	return not _awaiting_return.is_empty() and Time.get_ticks_msec() < _awaiting_return_until_msec


func _on_awaiting_return_expired() -> void:
	_awaiting_return.clear()
	_check_all_players_dead()


@rpc("any_peer", "reliable")
func _rpc_register_uid(uid: String, eos_id: String = "", proof: String = "") -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id <= 0:
		return
	uid = uid.left(64)
	eos_id = eos_id.left(128)
	if uid != "":
		var expected: String = _expected_verifier(uid)
		if not identity_proof_ok(proof, expected):
			_net_log("kimlik REDDEDİLDİ: peer %d uid %s... kanıt %s" % [sender_id, uid.left(6), "yok" if proof.length() != 64 else "uyuşmuyor"])
			_reject_peer(sender_id, REJECT_IDENTITY)
			return
		if expected == "":
			_uid_verifier[uid] = proof.sha256_text()
	if uid != "":
		for old_id in _peer_uid.keys():
			if int(old_id) != sender_id and str(_peer_uid[old_id]) == uid:
				_net_log("aynı kimlikle yeni bağlantı: eski peer %d temizleniyor (yeni %d)" % [int(old_id), sender_id])
				_stash_leaver_life(int(old_id))
				_peer_uid.erase(old_id)
				if _peer != null and multiplayer.get_peers().has(int(old_id)):
					_peer.disconnect_peer(int(old_id))
				elif lobby_players.has(int(old_id)) or _game_peers.has(int(old_id)):
					_on_peer_disconnected(int(old_id))
	_peer_uid[sender_id] = uid
	if eos_id != "":
		_peer_eos[sender_id] = eos_id
	if _is_game_in_progress:
		var allowed: bool = _game_roster_uids.has(uid)
		_rpc_game_in_progress_state.rpc_id(sender_id, true, allowed)
		if not allowed:
			_kick_stranger_later(sender_id)


const STRANGER_KICK_DELAY := 2.0


func _kick_stranger_later(peer_id: int) -> void:
	await get_tree().create_timer(STRANGER_KICK_DELAY).timeout
	if not is_host or _peer == null or not multiplayer.get_peers().has(peer_id):
		return
	var uid: String = str(_peer_uid.get(peer_id, ""))
	if _is_game_in_progress and not _game_roster_uids.has(uid):
		_peer.disconnect_peer(peer_id)


@rpc("any_peer", "reliable")
func _rpc_game_in_progress_state(in_progress: bool, allowed: bool) -> void:
	var sender_id: int = multiplayer.get_remote_sender_id()
	if is_host or (sender_id != 0 and sender_id != _host_peer_id()):
		return
	_is_game_in_progress = in_progress and allowed
	_join_blocked_by_game = in_progress and not allowed
	_denied_by_game = _join_blocked_by_game
	lobby_updated.emit()
	if _join_blocked_by_game:
		if not _migration.is_empty():
			_migration_next_candidate()
			return
		connection_status_changed.emit("Bu oyun başlamış - sadece oyundan düşen oyuncular geri katılabilir.")
		return
	if not _migration.is_empty() and _is_game_in_progress:
		set_local_ready(true)
		return
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if _is_game_in_progress and not _is_rejoining_midgame and lobby_players.get(my_id, {}).get("is_ready", false):
		request_join_in_progress_game.rpc_id(_host_peer_id())


func is_room_game_in_progress() -> bool:
	return _is_game_in_progress and not is_host


func is_join_blocked_by_game() -> bool:
	return _join_blocked_by_game and not is_host


@rpc("any_peer", "reliable")
func _rpc_join_denied(message: String) -> void:
	if not _from_host():
		return
	if is_host:
		return
	_join_blocked_by_game = true
	connection_status_changed.emit(message)
	set_local_ready(false)
	lobby_updated.emit()


func report_rejoin_snapshot(snapshot: Dictionary) -> void:
	if not is_multiplayer_active or is_host or snapshot.is_empty() or not multiplayer.has_multiplayer_peer():
		return
	var h: int = rejoin_snapshot_signature(snapshot)
	var now: int = Time.get_ticks_msec()
	if h == _last_reported_snapshot_hash and now - _last_report_msec < REJOIN_REPORT_REFRESH_MSEC:
		return
	_last_reported_snapshot_hash = h
	_last_report_msec = now
	_rpc_report_rejoin_snapshot.rpc_id(_host_peer_id(), snapshot)


const REJOIN_REPORT_REFRESH_MSEC := 30000
const REJOIN_VOLATILE_KEYS: Array[String] = ["pos", "hp", "shield", "indoors", "dmg_dealt", "dmg_taken"]
const REJOIN_VOLATILE_GM_KEYS: Array[String] = ["gold", "run_kills"]


static func rejoin_snapshot_signature(snapshot: Dictionary) -> int:
	var stable: Dictionary = snapshot.duplicate()
	for k in REJOIN_VOLATILE_KEYS:
		stable.erase(k)
	if stable.get("gm") is Dictionary:
		var gm: Dictionary = (stable["gm"] as Dictionary).duplicate()
		for k in REJOIN_VOLATILE_GM_KEYS:
			gm.erase(k)
		stable["gm"] = gm
	return hash(stable)


@rpc("any_peer", "reliable")
func _rpc_report_rejoin_snapshot(snapshot: Dictionary) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var uid: String = str(_peer_uid.get(multiplayer.get_remote_sender_id(), ""))
	if uid != "" and _game_roster_uids.has(uid):
		_rejoin_snapshots[uid] = snapshot


@rpc("any_peer", "reliable")
func _rpc_receive_rejoin_snapshot(snapshot: Dictionary, team_level: int, team_xp: float, team_xp_needed: float, life: Dictionary = {}) -> void:
	if is_host or multiplayer.get_remote_sender_id() != _host_peer_id():
		return
	if snapshot.is_empty() and not _pending_rejoin.is_empty():
		_pending_rejoin["team_level"] = team_level
		_pending_rejoin["team_xp"] = team_xp
		_pending_rejoin["team_xp_needed"] = team_xp_needed
		if not life.is_empty():
			_pending_rejoin["life"] = life
		return
	_pending_rejoin = {"snap": snapshot, "team_level": team_level, "team_xp": team_xp, "team_xp_needed": team_xp_needed, "life": life}


func has_pending_rejoin() -> bool:
	return not _pending_rejoin.is_empty()


func take_pending_rejoin() -> Dictionary:
	var out: Dictionary = _pending_rejoin
	_pending_rejoin = {}
	return out


func _apply_rejoin_game_state() -> void:
	if _pending_rejoin.is_empty():
		return
	GameManager.team_level = int(_pending_rejoin.get("team_level", 1))
	GameManager.team_xp = float(_pending_rejoin.get("team_xp", 0.0))
	GameManager.team_xp_needed = float(_pending_rejoin.get("team_xp_needed", GameManager.team_xp_needed))
	GameManager.team_xp_changed.emit(GameManager.team_xp, GameManager.team_xp_needed)
	var gm_state: Dictionary = (_pending_rejoin.get("snap", {}) as Dictionary).get("gm", {})
	GameManager.restore_run_state(gm_state)
	var life: Dictionary = _pending_rejoin.get("life", {})
	if not life.is_empty():
		var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
		GameManager.peer_revives[my_id] = int(life.get("hearts", GameManager.max_revives))
		GameManager.apply_revive_regen_sync(my_id, float(life.get("regen", -1.0)))


@rpc("any_peer", "reliable")
func request_join_in_progress_game() -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id <= 0:
		return
	var uid: String = str(_peer_uid.get(sender_id, ""))
	if uid == "" or not _game_roster_uids.has(uid):
		_rpc_join_denied.rpc_id(sender_id, "Bu oyun başlamış - sadece oyundan düşen oyuncular geri katılabilir.")
		return
	_game_peers[sender_id] = true
	_publish_migration_roster()
	var rejoin_xp: Array = [GameManager.team_level, GameManager.team_xp, GameManager.team_xp_needed]
	_host_apply_life(sender_id, uid)
	_rpc_receive_rejoin_snapshot.rpc_id(sender_id, _rejoin_snapshots.get(uid, {}), rejoin_xp[0], rejoin_xp[1], rejoin_xp[2], _life_by_uid.get(uid, {}))
	_rpc_join_in_progress_game.rpc_id(sender_id, GameManager.selected_map, GameManager.difficulty)
	for pid in _game_peers:
		if int(pid) != sender_id and GameManager.peer_revives.has(int(pid)):
			sync_revive_consumed.rpc_id(sender_id, int(pid), int(GameManager.peer_revives[int(pid)]))


func notify_main_ready_for_catchup() -> void:
	if not is_multiplayer_active or not multiplayer.has_multiplayer_peer():
		return
	if is_host:
		_main_ready_peers[multiplayer.get_unique_id()] = true
		_publish_ready_roster()
		migration_handover = {}
		return
	_rpc_main_ready.rpc_id(_host_peer_id(), _is_rejoining_midgame)
	if _is_rejoining_midgame and not _catchup_requested:
		_catchup_requested = true
		request_game_catchup.rpc_id(_host_peer_id())


@rpc("any_peer", "reliable")
func _rpc_main_ready(rejoining: bool) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id <= 0 or not _game_peers.has(sender_id):
		return
	_main_ready_peers[sender_id] = true
	_publish_ready_roster()
	if not rejoining and GameManager.game_time > 1.0:
		peer_needs_game_catchup.emit(sender_id)
		_send_drop_catchup(sender_id)


@rpc("any_peer", "reliable")
func request_game_catchup() -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id <= 0 or not _game_peers.has(sender_id):
		return
	_main_ready_peers[sender_id] = true
	_publish_ready_roster()
	peer_needs_game_catchup.emit(sender_id)
	_send_drop_catchup(sender_id)


const DROP_CATCHUP_BATCH := 30
const DROP_CATCHUP_GROUPS := ["xp_orbs", "gold_drops", "food_drops", "magnet_drops", "chest_drops", "weapon_shard_drops", "shield_orb_drops"]


func _send_drop_catchup(peer_id: int) -> void:
	var entries: Array = collect_drop_catchup()
	for i in range(0, entries.size(), DROP_CATCHUP_BATCH):
		_rpc_drop_catchup.rpc_id(peer_id, entries.slice(i, i + DROP_CATCHUP_BATCH))


func collect_drop_catchup() -> Array:
	var entries: Array = []
	for group_name in DROP_CATCHUP_GROUPS:
		for n: Node in get_tree().get_nodes_in_group(group_name):
			if not is_instance_valid(n) or n.is_queued_for_deletion() or bool(n.get_meta("network_spawned", false)):
				continue
			var drop_id: int = int(n.get_meta("drop_network_id", 0))
			if drop_id <= 0 or not (n is Node2D):
				continue
			var kind: String = ""
			var amount: int = 0
			var real_xp: float = -1.0
			match group_name:
				"xp_orbs":
					kind = "xp"
					amount = int(n.get("xp_tier"))
					real_xp = float(n.get("xp_value"))
				"gold_drops":
					kind = "gold"
					amount = int(n.get("amount"))
				"food_drops":
					kind = "food"
					amount = int(n.get("tier"))
				"magnet_drops":
					kind = "magnet"
				"chest_drops":
					kind = "elite_chest" if n.get("is_elite") == true else "chest"
					amount = int(n.get("chest_tier"))
				"weapon_shard_drops":
					kind = "weapon_shard"
					amount = int(n.get("amount"))
				"shield_orb_drops":
					kind = "shield_orb"
					amount = int(n.get("tier"))
			if kind != "":
				entries.append([kind, (n as Node2D).global_position, amount, drop_id, real_xp])
	return entries


@rpc("any_peer", "call_remote", "reliable")
func _rpc_drop_catchup(entries: Array) -> void:
	if not _has_world_scene():
		return
	if not _from_host():
		return
	for e in entries:
		if e is Array and (e as Array).size() >= 5:
			_spawn_visual_drop(str(e[0]), e[1] as Vector2, int(e[2]), int(e[3]), float(e[4]))


@rpc("any_peer", "call_remote", "unreliable")
func broadcast_tower_shot(idx: int, peer: int, at: Vector2) -> void:
	if not _has_world_scene() or not _from_host():
		return
	var t: Node = (load("res://scripts/base_tower.gd") as GDScript).call("find", get_tree(), idx)
	if t != null:
		t.call("play_shot", at, t.call("resolve_target", peer, at))


@rpc("any_peer", "call_remote", "unreliable")
func broadcast_enemy_projectile(spawn_pos: Vector2, direction: Vector2, is_homing: bool, proj_tint: Color, enemy_net_id: int, style: int = 0) -> void:
	if not _has_world_scene():
		return
	if not _from_host():
		return
	var proj_scene: PackedScene = load("res://scenes/enemy_projectile.tscn") as PackedScene
	if not proj_scene or get_tree().current_scene == null:
		return
	var proj: Node2D = proj_scene.instantiate() as Node2D
	if "direction" in proj:
		proj.direction = direction
	if "homing" in proj:
		proj.homing = is_homing
	if "tint" in proj:
		proj.tint = proj_tint
	if "style" in proj:
		proj.style = style
	proj.set_meta("network_spawned", true)
	proj.position = spawn_pos
	get_tree().current_scene.add_child(proj)
	proj.global_position = spawn_pos
	if enemy_net_id > 0 and "source" in proj:
		var src: Node = find_enemy_by_net_id(enemy_net_id)
		if src:
			proj.source = src


@rpc("any_peer", "call_remote", "reliable")
func request_drop_pickup(drop_network_id: int, drop_type: String) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var real_drop: Node = null
	match drop_type:
		"xp":
			for orb: Node in get_tree().get_nodes_in_group("xp_orbs"):
				if is_instance_valid(orb) and int(orb.get_meta("drop_network_id", -1)) == drop_network_id:
					real_drop = orb
					break
		"gold":
			for g: Node in get_tree().get_nodes_in_group("gold_drops"):
				if is_instance_valid(g) and int(g.get_meta("drop_network_id", -1)) == drop_network_id:
					real_drop = g
					break
		"food":
			for f: Node in get_tree().get_nodes_in_group("food_drops"):
				if is_instance_valid(f) and int(f.get_meta("drop_network_id", -1)) == drop_network_id:
					real_drop = f
					break
		"magnet":
			for m: Node in get_tree().get_nodes_in_group("magnet_drops"):
				if is_instance_valid(m) and int(m.get_meta("drop_network_id", -1)) == drop_network_id:
					real_drop = m
					break
		"chest":
			for c: Node in get_tree().get_nodes_in_group("chest_drops"):
				if is_instance_valid(c) and int(c.get_meta("drop_network_id", -1)) == drop_network_id:
					real_drop = c
					break
		"weapon_shard":
			for ws: Node in get_tree().get_nodes_in_group("weapon_shard_drops"):
				if is_instance_valid(ws) and int(ws.get_meta("drop_network_id", -1)) == drop_network_id:
					real_drop = ws
					break
		"shield_orb":
			for so: Node in get_tree().get_nodes_in_group("shield_orb_drops"):
				if is_instance_valid(so) and int(so.get_meta("drop_network_id", -1)) == drop_network_id:
					real_drop = so
					break

	if real_drop and is_instance_valid(real_drop):
		if real_drop.get_meta("claimed", false):
			return
		real_drop.set_meta("claimed", true)
		var sender_id: int = multiplayer.get_remote_sender_id()
		match drop_type:
			"food":
				var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
				var eater_is_host: bool = sender_id == local_id or sender_id == 0
				var eater: Node = get_tree().get_first_node_in_group("player") if eater_is_host else _find_remote_player(sender_id)
				var eater_max: float = float(eater.max_health) if (eater != null and "max_health" in eater) else 100.0
				var heal_amount: float = (real_drop.get_heal_amount(eater_max) if real_drop.has_method("get_heal_amount") else 0.16 * eater_max) * PetCatalogScript.consumable_mult(eater)
				if eater_is_host:
					if eater and eater.has_method("heal"):
						eater.heal(heal_amount)
				else:
					sync_food_heal.rpc(heal_amount, sender_id)
				real_drop.queue_free()
			"shield_orb":
				var orb_local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
				if sender_id == orb_local_id or sender_id == 0:
					if real_drop.has_method("apply_to_local_player"):
						real_drop.apply_to_local_player(get_tree().get_first_node_in_group("player"))
				else:
					var orb_puppet: Node = _find_remote_player(sender_id)
					var orb_max: float = float(orb_puppet.item_shield_max) if (orb_puppet != null and "item_shield_max" in orb_puppet) else 0.0
					var orb_amount: float = (real_drop.get_shield_amount(orb_max) if real_drop.has_method("get_shield_amount") else 0.0) * PetCatalogScript.consumable_mult(orb_puppet)
					if orb_amount > 0.0:
						sync_ally_shield_heal.rpc(sender_id, orb_amount)
				real_drop.queue_free()
			"magnet":
				get_tree().call_group("xp_orbs", "attract_to_player", sender_id)
				get_tree().call_group("gold_drops", "attract_to_player", sender_id)
				sync_magnet_pickup.rpc(sender_id)
				real_drop.queue_free()
			"chest":
				var sender_player: Node = _find_player_by_peer_id(sender_id)
				if sender_player and is_instance_valid(sender_player):
					if real_drop.has_method("_open_for_player"):
						real_drop._open_for_player(sender_player)
					elif real_drop.has_method("_on_body_entered"):
						real_drop._on_body_entered(sender_player)
			"xp":
				if "merged_count" in real_drop:
					grant_orb_extra(sender_id, int(real_drop.merged_count) - 1)
				if "xp_value" in real_drop:
					var xp_local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
					var xp_collector: Node = get_tree().get_first_node_in_group("player") if (sender_id == xp_local_id or sender_id == 0) else _find_remote_player(sender_id)
					var xp_mult: float = real_drop.gain_mult_for(xp_collector) if real_drop.has_method("gain_mult_for") else 1.0
					host_collect_xp(real_drop.xp_value * xp_mult, sender_id if sender_id > 0 else xp_local_id)
				real_drop.queue_free()
			_:
				if real_drop.has_method("_on_body_entered"):
					var sender_player: Node = _find_player_by_peer_id(sender_id)
					if sender_player and is_instance_valid(sender_player):
						real_drop._on_body_entered(sender_player)
				elif real_drop.has_method("_collect"):
					real_drop._collect()
	queue_remove_drop(drop_network_id)


func grant_orb_extra(collector_peer_id: int, extra: int) -> void:
	if extra <= 0:
		return
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if collector_peer_id <= 0 or collector_peer_id == local_id:
		var lp: Node = get_tree().get_first_node_in_group("player")
		if lp != null and lp.has_method("on_xp_collected_extra"):
			lp.on_xp_collected_extra(extra)
	elif is_host:
		sync_orb_extra.rpc_id(collector_peer_id, extra)


@rpc("any_peer", "call_remote", "reliable")
func sync_orb_extra(extra: int) -> void:
	if not _from_host():
		return
	var lp: Node = get_tree().get_first_node_in_group("player")
	if lp != null and lp.has_method("on_xp_collected_extra"):
		lp.on_xp_collected_extra(clampi(extra, 0, 64))


@rpc("any_peer", "call_remote", "reliable")
func sync_food_heal(heal_amount: float, target_peer_id: int) -> void:
	if not _from_host():
		return
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if local_id != target_peer_id:
		return
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if local_player and local_player.has_method("heal"):
		local_player.heal(heal_amount)


@rpc("any_peer", "call_remote", "reliable")
func sync_magnet_pickup(target_peer_id: int = -1) -> void:
	if not _from_host():
		return
	get_tree().call_group("xp_orbs", "attract_to_player", target_peer_id)
	get_tree().call_group("gold_drops", "attract_to_player", target_peer_id)


const ToplayiciScript := preload("res://scripts/toplayici.gd")
const SpiritualForToplayici := preload("res://scripts/spiritual_skills.gd")
var _toplayici_last_msec: Dictionary = {}


func toplayici_pull_local(collector: Node2D) -> void:
	if collector == null or not is_instance_valid(collector):
		return
	if not is_multiplayer_active:
		ToplayiciScript.apply(ToplayiciScript.pick(get_tree(), collector.global_position), -1)
		return
	if is_host:
		_toplayici_host_pull(multiplayer.get_unique_id(), collector.global_position)
	else:
		request_toplayici_pull.rpc_id(_host_peer_id())


@rpc("any_peer", "call_remote", "reliable")
func request_toplayici_pull() -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	var rp: RemotePlayer = _find_remote_player(sender)
	if rp == null or rp.get("is_dead") == true:
		return
	_toplayici_host_pull(sender, rp.global_position)


func _toplayici_host_pull(collector_peer: int, center: Vector2) -> void:
	var now: int = Time.get_ticks_msec()
	var min_gap: int = int(SpiritualForToplayici.TOPLAYICI_COOLDOWN * 800.0)
	if _toplayici_last_msec.has(collector_peer) and now - int(_toplayici_last_msec[collector_peer]) < min_gap:
		return
	_toplayici_last_msec[collector_peer] = now
	var orbs: Array = ToplayiciScript.pick(get_tree(), center)
	ToplayiciScript.apply(orbs, collector_peer)
	var ids: PackedInt32Array = ToplayiciScript.ids_of(orbs)
	if not ids.is_empty():
		sync_toplayici_pull.rpc(collector_peer, ids)


@rpc("any_peer", "call_remote", "reliable")
func sync_toplayici_pull(collector_peer: int, ids: PackedInt32Array) -> void:
	if not _from_host():
		return
	var orbs: Array = []
	for id in ids:
		var d: Variant = _visual_drops.get(id)
		if d != null and is_instance_valid(d) and (d as Node).is_in_group("xp_orbs"):
			orbs.append(d)
	ToplayiciScript.apply(orbs, collector_peer)


@rpc("any_peer", "call_remote", "reliable")
func broadcast_flower_picked(flower_id: String) -> void:
	for f: Node in get_tree().get_nodes_in_group("oakley_flowers"):
		if is_instance_valid(f) and str(f.get("flower_id")) == flower_id:
			if f.has_method("remove_remotely"):
				f.call("remove_remotely")
			break


@rpc("any_peer", "call_remote", "reliable")
func request_chest_open(drop_network_id: int, player_peer_id: int) -> void:
	if not is_host or get_tree().paused or _from_unadmitted_peer():
		return
	var real_chest: Node = null
	for c: Node in get_tree().get_nodes_in_group("chest_drops"):
		if is_instance_valid(c) and int(c.get_meta("drop_network_id", -1)) == drop_network_id:
			real_chest = c
			break
	if not real_chest or not is_instance_valid(real_chest):
		return
	var opener_id: int = multiplayer.get_remote_sender_id()
	if opener_id <= 0:
		opener_id = player_peer_id
	var player: Node = _find_player_by_peer_id(opener_id)
	if not player or not is_instance_valid(player):
		return
	if real_chest.get_meta("claimed", false):
		return
	real_chest.set_meta("claimed", true)


	if real_chest.has_method("_open_for_player"):
		real_chest._open_for_player(player)
	remove_drop.rpc(drop_network_id)


func _find_player_by_peer_id(peer_id: int) -> Node:
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if peer_id == local_id or peer_id == 0:
		return get_tree().get_first_node_in_group("player")
	var main_node: Node = get_tree().current_scene
	if main_node and main_node.has_method("_get_remote_player"):
		return main_node._get_remote_player(peer_id)
	for child: Node in get_tree().current_scene.get_children():
		if child is RemotePlayer and child.peer_id == peer_id:
			return child
	return null

func _play_remote_weapon_sound(rp: Node, snd_path: String, pitch: float, volume_db: float, rim: bool, pos: Vector2, from: float = 0.0) -> void:
	if not is_instance_valid(rp) or snd_path.is_empty() or not ResourceLoader.exists(snd_path):
		return
	var snd_res: AudioStream = load(snd_path) as AudioStream
	if snd_res == null:
		return
	var asp: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
	rp.add_child(asp)
	asp.stream = snd_res
	asp.volume_db = volume_db + AudioBuses.remote_weapon_db()
	asp.max_distance = 900.0
	asp.attenuation = 1.6
	asp.pitch_scale = clampf(pitch, 0.5, 2.0)
	if rim:
		asp.global_position = pos
		AudioBuses.route_rim_sound(asp, true)
	asp.finished.connect(asp.queue_free)
	asp.play(clampf(from, 0.0, 1.0))


const WeaponStandsScript := preload("res://scripts/weapon_stands.gd")


@rpc("any_peer", "call_remote", "reliable")
func _rpc_stand_request_weapon(id: int, key: String, tier: int) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var m: Node = WeaponStandsScript.get_mgr(get_tree(), false)
	if m != null:
		m.host_set_weapon(multiplayer.get_remote_sender_id(), id, key, tier)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_stand_request_clear(id: int) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var m: Node = WeaponStandsScript.get_mgr(get_tree(), false)
	if m != null:
		m.host_clear(multiplayer.get_remote_sender_id(), id)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_stand_weapon(id: int, w_owner: int, key: String, tier: int) -> void:
	if not _from_host():
		return
	var m: Node = WeaponStandsScript.get_mgr(get_tree(), false)
	if m != null:
		m.apply_weapon(id, w_owner, key, tier)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_stand_reject(reason: String, id: int) -> void:
	if not _from_host():
		return
	var m: Node = WeaponStandsScript.get_mgr(get_tree(), false)
	if m != null:
		m.apply_reject(reason, id)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_stand_request_snapshot() -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var m: Node = WeaponStandsScript.get_mgr(get_tree(), false)
	if m != null:
		_rpc_stand_snapshot.rpc_id(multiplayer.get_remote_sender_id(), m.snapshot())


@rpc("any_peer", "call_remote", "reliable")
func _rpc_stand_snapshot(list: Array) -> void:
	if not _from_host():
		return
	var m: Node = WeaponStandsScript.get_mgr(get_tree(), false)
	if m != null:
		m.apply_snapshot(list)
