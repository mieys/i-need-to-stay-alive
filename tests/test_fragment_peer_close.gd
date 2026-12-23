extends Node

## Eski host'un yeni host'a katılamaması (2026-12-23): interneti kopan host kapanırken Epic "bağlantı kapandı" bildirimi göndermiyor;
## EOSG 2.3.1 soket kaydını yalnız peer listesi boşsa sildiği için sonraki create_client "already been registered" ile düşüyordu.

const FragmentPeerScript := preload("res://scripts/net/fragment_peer.gd")


## EOSG 2.3.1'in ilgili davranışı, bildirim HİÇ gelmezken.
class SilentEosPeer extends MultiplayerPeerExtension:
	var peers: Dictionary = {}
	var socket_registered: bool = true
	var active: bool = true

	func join(id: int) -> void:
		peers[id] = true
		peer_connected.emit(id)

	func _get_connection_status() -> ConnectionStatus:
		return CONNECTION_CONNECTED if active else CONNECTION_DISCONNECTED

	func _disconnect_peer(peer: int, force: bool) -> void:
		if force and peers.erase(peer):
			peer_disconnected.emit(peer)

	func _close() -> void:
		active = false
		if peers.is_empty():
			socket_registered = false


func test_close_releases_socket_when_close_notifications_never_arrive() -> void:
	var inner := SilentEosPeer.new()
	var peer: MultiplayerPeer = FragmentPeerScript.new(inner)
	var lost: Array = []
	peer.peer_disconnected.connect(func(id: int) -> void: lost.append(id))
	inner.join(700)
	inner.join(300)
	peer.disconnect_peer(700) ## NetworkManager._drop_dead_links
	peer.close()
	assert(inner.peers.is_empty(), "kapanışta peer kaldı: %s" % str(inner.peers.keys()))
	assert(not inner.socket_registered, "soket kaydı silinmedi - aynı oturumda tekrar katılınamaz")
	assert(lost == [700, 300], "ağ açıkken olduğu gibi her peer oyuna bildirilmeli: %s" % str(lost))


func test_peer_that_already_left_is_not_disconnected_again() -> void:
	var inner := SilentEosPeer.new()
	var peer: MultiplayerPeer = FragmentPeerScript.new(inner)
	var lost: Array = []
	peer.peer_disconnected.connect(func(id: int) -> void: lost.append(id))
	inner.join(700)
	inner.peers.erase(700)
	inner.peer_disconnected.emit(700)
	assert(lost == [700], "oyun sırasında ayrılma iletilmeli: %s" % str(lost))
	peer.close()
	assert(not inner.socket_registered)
	assert(lost == [700])
