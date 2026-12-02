extends Node
## Madde 840: ölen oyuncular altın ve silah parçacığı paylaşımlarından faydalanır; ölüler sandık sırasında da yer alır.

const KillGold := preload("res://scripts/kill_gold.gd")

class Peer:
	extends Node2D
	var peer_id: int = 0
	var is_dead: bool = false


func _ids(list: Array) -> Array:
	var out: Array = []
	for e: Dictionary in list:
		out.append(int(e["peer_id"]))
	out.sort()
	return out


func test_dead_players_share_gold_and_shards() -> void:
	var was_active: bool = NetworkManager.is_multiplayer_active
	var was_host: bool = NetworkManager.is_host
	var gold_before: int = GameManager.gold
	var shards_before: int = GameManager.weapon_shards
	NetworkManager.is_multiplayer_active = true
	NetworkManager.is_host = true
	KillGold.reset_pool()
	var me := Peer.new()
	me.is_dead = true ## yerel oyuncu ölü
	me.add_to_group("player")
	add_child(me)
	var mate := Peer.new()
	mate.peer_id = 77
	mate.add_to_group("remote_players")
	add_child(mate)
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1

	assert(_ids(NetworkManager.get_reward_participants()) == [77], "varsayılan liste (destek sayacı) ölüyü dışarıda bırakır")
	assert(_ids(NetworkManager.get_reward_participants(0, true)) == [my_id, 77], "altın / parçacık listesi ölüyü de sayar")

	## Takım arkadaşı yerden toplar: ölü oyuncunun payı (100'ün 40'ı) cüzdanına girer.
	var keep: int = NetworkManager.host_split_creature_gold(100, Vector2.ZERO, mate)
	assert(keep == 60, "toplayanın payı 60: %d" % keep)
	NetworkManager._process_team_gold(NetworkManager.TEAM_GOLD_FLUSH_INTERVAL + 0.01)
	assert(GameManager.gold == gold_before + 40, "ölü oyuncu takım payını alır: %d" % (GameManager.gold - gold_before))

	## Sandık sırası: ölü oyuncuya da gelir (host kendi kuyruğuna ekler); uzak katılımcı burada listeden çıkarılır (RPC).
	mate.remove_from_group("remote_players")
	var chests_before: Array = GameManager.pending_chest_tiers.duplicate()
	var elite_before: int = GameManager.pending_elite_chests
	var last_before: int = NetworkManager._chest_turn_last_peer
	NetworkManager._chest_turn_last_peer = 0
	assert(NetworkManager.host_award_chest(1) == my_id, "ölü oyuncu normal sandık alır")
	assert(GameManager.pending_chest_tiers.size() == chests_before.size() + 1, "sandık kuyruğa girdi")
	assert(NetworkManager.host_award_elite_chest() == 1, "ölü oyuncu elit sandık alır")
	assert(GameManager.pending_elite_chests == elite_before + 1, "elit sandık sayacı arttı")
	GameManager.pending_chest_tiers = chests_before
	GameManager.pending_elite_chests = elite_before
	NetworkManager._chest_turn_last_peer = last_before

	## Silah parçacığı: iki katılımcı (uzak olan ölü olsa da sayılır; tek süreçte RPC yalnız yerel yol için sınanır).
	var n: int = NetworkManager.host_award_weapon_shards(5)
	assert(n == 1 and GameManager.weapon_shards == shards_before + 5, "ölü oyuncu parçacığı alır: n=%d" % n)

	GameManager.gold = gold_before
	GameManager.weapon_shards = shards_before
	NetworkManager.is_multiplayer_active = was_active
	NetworkManager.is_host = was_host
	KillGold.reset_pool()
	me.remove_from_group("player")
	me.free()
	mate.free()
