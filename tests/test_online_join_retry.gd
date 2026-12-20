extends Node

## Epic'e katılma cevapsız kalırsa oyuncuya hata göstermeden yeniden denenir; son deneme de düşerse zaman aşımı yazılır.

## Hiç CONNECTED olmayan eş: yarıda kalan Epic el sıkışması.
class StuckPeer extends MultiplayerPeerExtension:
	var closed: bool = false
	func _get_connection_status() -> MultiplayerPeer.ConnectionStatus:
		return MultiplayerPeer.CONNECTION_DISCONNECTED if closed else MultiplayerPeer.CONNECTION_CONNECTING
	func _poll() -> void:
		pass
	func _close() -> void:
		closed = true
	func _get_available_packet_count() -> int:
		return 0
	func _get_unique_id() -> int:
		return 2
	func _is_server() -> bool:
		return false


func _begin_join(try_index: int) -> StuckPeer:
	NetworkManager._clear_peer_state()
	var peer := StuckPeer.new()
	NetworkManager._peer = peer
	NetworkManager.is_multiplayer_active = true
	NetworkManager.is_online_session = true
	NetworkManager.is_host = false
	NetworkManager._online_join_host_name = "Test"
	NetworkManager._online_join_try = try_index
	NetworkManager._online_connect_deadline_msec = 1
	return peer


func test_unanswered_attempt_is_retried_and_session_stays_open() -> void:
	var peer: StuckPeer = _begin_join(0)
	await get_tree().create_timer(0.05).timeout
	assert(peer.closed, "cevapsız eş kapatılır")
	assert(NetworkManager.is_multiplayer_active, "oturum açık kalır: katılma katmanı kapanmaz")
	assert(NetworkManager._online_retry_at_msec > 0, "yeni deneme zamanlanır")
	assert(NetworkManager.last_status_message.ends_with("(2/3)"), NetworkManager.last_status_message)
	NetworkManager.disconnect_from_room(false)
	assert(NetworkManager._online_retry_at_msec == 0, "vazgeçilince yeni deneme iptal")


func test_last_unanswered_attempt_reports_timeout() -> void:
	_begin_join(NetworkManager.ONLINE_CONNECT_TRY_MS.size() - 1)
	await get_tree().create_timer(0.05).timeout
	assert(not NetworkManager.is_multiplayer_active, "son deneme de düşünce oturum kapanır")
	assert(NetworkManager.last_status_message.contains("zaman aşımı"), NetworkManager.last_status_message)
