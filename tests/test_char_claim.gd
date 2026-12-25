extends Node


const CC := preload("res://scripts/char_claim.gd")
const RC := preload("res://scripts/random_character.gd")
const MP := preload("res://scripts/meta_progress.gd")
const Desk := preload("res://scripts/lobby_select_desktop.gd")


func test_holder_and_used() -> void:
	var players: Dictionary = {1: {"char_id": 5}, 2: {"char_id": -7}, 3: {"char_id": 7}, 4: {}}
	assert(CC.holder(players, 5, 2) == 1, "5 numaralı oyuncu 1'de")
	assert(CC.holder(players, 5, 1) == 0, "kendi seçimi kilit sayılmaz")
	assert(CC.holder(players, 7, 1) == 3, "rastgele zarı kimseyi kilitlemez, 7 yalnız 3'te")
	assert(CC.used(players, 0).size() == 2, "yalnız gerçek seçimler: %s" % CC.used(players, 0))


func test_resolve_random_never_duplicates() -> void:
	var out: Dictionary = CC.resolve_random({1: {"char_id": -4}, 2: {"char_id": 4}, 3: {"char_id": -9}, 4: {"char_id": -9}})
	assert(out[2] == 4 and out[3] == 9, "elle seçen korunur, ilk zar tutar: %s" % out)
	var seen: Dictionary = {}
	for pid in out:
		assert(Characters.DEFS.has(out[pid]) and not seen.has(out[pid]), "tekrar var: %s" % out)
		seen[out[pid]] = true
	var again: Dictionary = CC.resolve_random({1: {"char_id": -4}, 2: {"char_id": 4}, 3: {"char_id": -9}, 4: {"char_id": -9}})
	assert(again == out, "herkeste aynı sonuç çıkmalı")


func test_enough_starters_for_full_room() -> void:
	assert((MP.STARTERS[MP.CHAR] as Array).size() >= NetworkManager.MAX_PLAYERS, "dolu odada herkese açık bir karakter kalmalı")


func test_network_refuses_taken_hero() -> void:
	var old_players: Dictionary = NetworkManager.lobby_players.duplicate(true)
	var old_local: int = NetworkManager.local_char_id
	var old_host: bool = NetworkManager.is_host
	var old_game: bool = NetworkManager._is_game_in_progress
	NetworkManager.is_host = true
	NetworkManager._is_game_in_progress = false
	NetworkManager.lobby_players = {1: {"char_id": 1}, 2: {"char_id": 5}, 3: {"char_id": 2}}
	NetworkManager.local_char_id = 1
	var refused: bool = not NetworkManager.update_local_character(5)
	var kept: Array = [NetworkManager.local_char_id, NetworkManager.lobby_players[1]["char_id"]]
	var accepted: bool = NetworkManager.update_local_character(8)
	var holder: int = NetworkManager.char_holder(5)
	NetworkManager.call("_host_refuse_character", 3, 2, 5)
	var other_keeps: int = NetworkManager.lobby_players[3]["char_id"]
	NetworkManager.lobby_players[3] = {"char_id": 5}
	NetworkManager.call("_host_refuse_character", 3, 5, 5)
	var joiner: int = NetworkManager.lobby_players[3]["char_id"]
	NetworkManager._is_game_in_progress = true
	NetworkManager._left_chars = {"giden": 16}
	var reserved: bool = NetworkManager.char_blocked_for(3, 16)
	NetworkManager._left_chars = {}
	NetworkManager.lobby_players = old_players
	NetworkManager.local_char_id = old_local
	NetworkManager.is_host = old_host
	NetworkManager._is_game_in_progress = old_game
	assert(refused and kept == [1, 1], "alınmış karakter verilmemeli: %s" % [kept])
	assert(accepted and holder == 2, "boş karakter alınır")
	assert(other_keeps == 2, "geri çevrilen eski karakterinde kalır")
	assert(joiner != 5 and joiner != 8 and (MP.STARTERS[MP.CHAR] as Array).has(joiner), "yeni gelene boş bir karakter verilir: %d" % joiner)
	assert(reserved, "oyundan düşenin karakteri ona ayrılır")


func test_card_shows_who_took_it() -> void:
	var old_players: Dictionary = NetworkManager.lobby_players.duplicate(true)
	var desk: Control = Desk.new()
	NetworkManager.lobby_players = {1: {"char_id": 1, "name": "Ben"}, 2: {"char_id": 2, "name": "Ayşe"}}
	add_child(desk)
	var card: Button = desk.call("_char_card", 2)
	desk.add_child(card)
	var data: Dictionary = desk.get("_cards")[2]
	var taken_text: String = (data["name"] as Label).text
	var taken_dim: Color = (data["face_box"] as CanvasItem).modulate
	var taken_tip: String = card.tooltip_text
	NetworkManager.lobby_players[2]["char_id"] = 4
	desk.call("_style_card", 2)
	var free_text: String = (data["name"] as Label).text
	var free_dim: Color = (data["face_box"] as CanvasItem).modulate
	NetworkManager.lobby_players = old_players
	desk.queue_free()
	assert(taken_text == "Ayşe" and taken_dim != Color.WHITE and taken_tip.contains("Ayşe"), "alınan kartta sahibi yazar: %s" % taken_text)
	assert(free_text == str(Characters.get_def(2)["name"]) and free_dim == Color.WHITE, "bırakılınca kart eski hâline döner: %s" % free_text)
