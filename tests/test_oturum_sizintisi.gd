extends Node

const FIELDS: Array[String] = ["is_multiplayer_active", "is_host", "lobby_players", "_confirmed_dead_peers", "_host_peer",
	"restart_vote_pending", "restart_vote_responses", "mini_shop_timer_active", "mini_shop_pending_peers"]

var _saved: Dictionary = {}


func _begin() -> void:
	_saved = {}
	for f in FIELDS:
		var v: Variant = NetworkManager.get(f)
		_saved[f] = v.duplicate(true) if v is Dictionary else v
	GameManager.reset()


func _end() -> void:
	for f in FIELDS:
		NetworkManager.set(f, _saved[f])
	GameManager.reset()


func _host_room(other: int) -> void:
	NetworkManager.is_multiplayer_active = true
	NetworkManager.is_host = true
	NetworkManager._host_peer = 1
	NetworkManager.lobby_players = {1: {"name": "host"}, other: {"name": "diger"}}


func test_dead_list_does_not_leak_into_the_next_room() -> void:
	_begin()
	_host_room(111)
	NetworkManager._confirmed_dead_peers = {1: true}
	NetworkManager.disconnect_from_room(false)
	_host_room(222)
	NetworkManager._mark_peer_permanently_dead(222)
	assert(not GameManager.is_game_over, "host yaşıyor: önceki odadaki ölüm yeni koşuyu bitirmemeli")
	_end()


func test_everyone_dead_in_the_new_room_still_ends_the_run() -> void:
	_begin()
	NetworkManager.disconnect_from_room(false)
	_host_room(222)
	NetworkManager._mark_peer_permanently_dead(1)
	NetworkManager._mark_peer_permanently_dead(222)
	assert(GameManager.is_game_over, "herkes ölünce koşu biter")
	_end()


func test_pending_votes_and_shop_wait_close_with_the_room() -> void:
	_begin()
	_host_room(111)
	NetworkManager.restart_vote_pending = true
	NetworkManager.restart_vote_responses = {1: true}
	NetworkManager.mini_shop_timer_active = true
	NetworkManager.mini_shop_pending_peers = {1: false}
	NetworkManager.disconnect_from_room(false)
	assert(not NetworkManager.restart_vote_pending and NetworkManager.restart_vote_responses.is_empty(), "oylama odayla kapanır")
	assert(not NetworkManager.mini_shop_timer_active and NetworkManager.mini_shop_pending_peers.is_empty(), "dükkan beklemesi odayla kapanır")
	_end()
