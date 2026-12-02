extends Node

## Geri katılım / host devri yaşam durumu (madde 872): oyundan çıkıp dönmek kalpleri, ölü / yerde olmayı ve evrim karıştırma hakkını
## SIFIRLAMAZ. Kalpler peer id'ye bağlı, geri katılan yeni peer id alır: host durumu kalıcı kimlikle saklar (network_manager.gd
## _life_by_uid). Gerçek iki süreçli ağ akışı burada yok; host ve istemci tarafının fonksiyonları tek süreçte çağrılır.

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const MU := preload("res://scripts/meta_upgrades.gd")
const MigrationScript := preload("res://scripts/net/host_migration.gd")
const SHAMAN := 12
const OLD_ID := 111
const NEW_ID := 222
const UID := "uid_kopan"

const NET_FIELDS: Array[String] = ["is_multiplayer_active", "is_host", "lobby_players", "local_char_id", "_is_game_in_progress",
	"_is_rejoining_midgame", "_pending_rejoin", "_peer_uid", "_game_roster_uids", "_game_peers", "_main_ready_peers",
	"_confirmed_dead_peers", "_migration_roster", "_migration_resume_gm", "_life_by_uid", "_awaiting_return", "_host_peer"]

var _saved: Dictionary = {}


class FakeRemote extends Node2D:
	var peer_id: int = 0
	var is_dead: bool = false
	var is_downed: bool = false


func _begin_net(host: bool) -> void:
	_saved = {"map": GameManager.selected_map, "char": GameManager.selected_char_id}
	for f in NET_FIELDS:
		var v: Variant = NetworkManager.get(f)
		_saved[f] = v.duplicate(true) if v is Dictionary or v is Array else v
	NetworkManager.is_multiplayer_active = true
	NetworkManager.is_host = host
	NetworkManager._is_game_in_progress = true
	NetworkManager._host_peer = 0 ## doğrudan çağrılan "host'tan gelen" RPC'lerde gönderen 0
	for f in ["_peer_uid", "_game_roster_uids", "_game_peers", "_main_ready_peers", "_confirmed_dead_peers", "_life_by_uid", "_awaiting_return",
			"_pending_rejoin", "lobby_players"]:
		(NetworkManager.get(f) as Dictionary).clear()
	GameManager.set_run_character(1)
	GameManager.reset()


func _end_net() -> void:
	for f in NET_FIELDS:
		NetworkManager.set(f, _saved.get(f))
	GameManager.selected_map = _saved["map"]
	GameManager.set_run_character(_saved["char"])
	GameManager.reset()


## Host + bir istemci oyunda.
func _host_with_client() -> void:
	_begin_net(true)
	NetworkManager.lobby_players = {1: {"name": "host", "char_id": 1}, OLD_ID: {"name": "k", "char_id": SHAMAN}}
	NetworkManager._peer_uid = {OLD_ID: UID}
	NetworkManager._game_roster_uids = {UID: true}
	NetworkManager._game_peers = {1: true, OLD_ID: true}
	NetworkManager._main_ready_peers = {1: true, OLD_ID: true}


func _remote(peer_id: int, dead: bool, downed: bool) -> FakeRemote:
	var r := FakeRemote.new()
	r.peer_id = peer_id
	r.is_dead = dead
	r.is_downed = downed
	add_child(r)
	r.add_to_group("remote_players")
	return r


func test_host_restores_hearts_under_new_peer_id() -> void:
	_host_with_client()
	NetworkManager._consume_revive_authoritative(OLD_ID)
	NetworkManager._consume_revive_authoritative(OLD_ID)
	GameManager.apply_revive_regen_sync(OLD_ID, 123.0)
	NetworkManager._on_peer_disconnected(OLD_ID)
	var life: Dictionary = NetworkManager._life_by_uid.get(UID, {})
	assert(int(life.get("hearts", -1)) == 1 and str(life.get("state")) == "alive", "ayrılanın durumu saklanır: %s" % [life])
	NetworkManager._host_apply_life(NEW_ID, UID)
	assert(GameManager.get_peer_revives(NEW_ID) == 1, "geri katılanın kalbi: %d" % GameManager.get_peer_revives(NEW_ID))
	assert(is_equal_approx(float(GameManager._revive_regen_left.get(NEW_ID, -1.0)), 123.0), "yenilenme sayacı kaldığı yerden")
	assert(not NetworkManager._confirmed_dead_peers.has(NEW_ID))
	## Kalıcı "Dirilme Hakkı" ilanı kaydı olan oyuncunun kalbini DOLDURMAZ, yalnız yenilenme tavanını yükseltir.
	NetworkManager._host_apply_meta_revive_bonus(NEW_ID, 1)
	assert(GameManager.get_peer_revives(NEW_ID) == 1, "ilan kalp doldurmamalı")
	assert(GameManager._revive_cap_for(NEW_ID, 1) == MU.BASE_REVIVES + 1, "tavan: %d" % GameManager._revive_cap_for(NEW_ID, 1))
	_end_net()


func test_dead_player_comes_back_dead_even_after_dropping_while_loading() -> void:
	_host_with_client()
	for i in 3:
		NetworkManager._consume_revive_authoritative(OLD_ID)
	var corpse: FakeRemote = _remote(OLD_ID, true, false)
	NetworkManager._mark_peer_permanently_dead(OLD_ID)
	NetworkManager._on_peer_disconnected(OLD_ID)
	corpse.free()
	assert(str(NetworkManager._life_by_uid[UID]["state"]) == "dead")
	NetworkManager.lobby_players[NEW_ID] = {"name": "k", "char_id": SHAMAN}
	NetworkManager._peer_uid[NEW_ID] = UID
	NetworkManager._game_peers[NEW_ID] = true
	NetworkManager._host_apply_life(NEW_ID, UID)
	assert(NetworkManager._confirmed_dead_peers.has(NEW_ID), "ölü dönen, herkes-öldü kararında ölü sayılır")
	assert(GameManager.get_peer_revives(NEW_ID) == 0)
	## Yükleme ekranındayken (Main hazır olmadan) tekrar koptu: saklı "ölü" durumu "yaşıyor" ile ezilmez.
	NetworkManager._on_peer_disconnected(NEW_ID)
	assert(str(NetworkManager._life_by_uid[UID]["state"]) == "dead", "%s" % [NetworkManager._life_by_uid[UID]])
	_end_net()


func test_downed_player_is_stored_as_downed() -> void:
	_host_with_client()
	NetworkManager._consume_revive_authoritative(OLD_ID)
	var body: FakeRemote = _remote(OLD_ID, false, true)
	NetworkManager._on_peer_disconnected(OLD_ID)
	body.free()
	assert(str(NetworkManager._life_by_uid[UID]["state"]) == "downed" and int(NetworkManager._life_by_uid[UID]["hearts"]) == 2)
	_end_net()


## Sahne değiştiren oyun fonksiyonunu çağırır (bkz. test_signature_run_start.gd).
func _run_without_scene_change(fn: Callable) -> void:
	var tree: SceneTree = get_tree()
	var dummy := Node.new()
	tree.root.add_child(dummy)
	tree.current_scene = dummy
	fn.call()
	var blank := Node.new()
	var packed := PackedScene.new()
	packed.pack(blank)
	blank.free()
	tree.change_scene_to_packed(packed)
	await tree.process_frame
	await tree.process_frame
	var left: Node = tree.current_scene
	tree.current_scene = self
	if left != null:
		left.free()


func test_client_rejoin_keeps_hearts_and_evolution_rerolls() -> void:
	## Çıkmadan önce: evrim karıştırma hakkı harcanmış.
	_begin_net(false)
	GameManager.set_run_character(SHAMAN)
	GameManager.free_evo_rerolls_left = 0
	var gm_state: Dictionary = GameManager.capture_run_state()
	var me: int = multiplayer.get_unique_id()
	NetworkManager.lobby_players = {me: {"name": "k", "char_id": SHAMAN}}
	NetworkManager.local_char_id = SHAMAN
	NetworkManager._rpc_receive_rejoin_snapshot({"gm": gm_state}, 5, 1.0, 50.0, {"hearts": 1, "state": "alive", "regen": 80.0})
	await _run_without_scene_change(func() -> void: NetworkManager._rpc_join_in_progress_game("ana"))
	assert(GameManager.free_evo_rerolls_left == 0, "evrim karıştırma doldu: %d" % GameManager.free_evo_rerolls_left)
	assert(GameManager.get_peer_revives(me) == 1, "kalp: %d" % GameManager.get_peer_revives(me))
	assert(float(GameManager.get_local_revive_regen_left()) > 70.0, "yenilenme sayacı HUD'a gelir")
	assert(str((NetworkManager._pending_rejoin.get("life", {}) as Dictionary).get("state")) == "alive", "Main uygulayacak")
	_end_net()


## Host devrinde yeni host'un kaydı yok (boş anlık görüntü): kendi görüntüm korunur, yaşam durumu host'tan gelir.
func test_empty_snapshot_keeps_own_snapshot_and_takes_host_life() -> void:
	_begin_net(false)
	NetworkManager._pending_rejoin = {"snap": {"level": 4}, "team_level": 4, "team_xp": 0.0, "team_xp_needed": 10.0, "life": {"hearts": 2, "state": "alive"}}
	NetworkManager._rpc_receive_rejoin_snapshot({}, 6, 0.0, 20.0, {"hearts": 0, "state": "dead"})
	assert(int(NetworkManager._pending_rejoin["snap"]["level"]) == 4 and int(NetworkManager._pending_rejoin["team_level"]) == 6)
	assert(str(NetworkManager._pending_rejoin["life"]["state"]) == "dead")
	NetworkManager._rpc_receive_rejoin_snapshot({}, 6, 0.0, 20.0)
	assert(str(NetworkManager._pending_rejoin["life"]["state"]) == "dead", "boş yaşam durumu eldekini silmez")
	_end_net()


func _spawn_player() -> Node:
	var p: Node = PlayerScene.instantiate()
	add_child(p)
	p.set_process(false)
	p.set_physics_process(false)
	return p


func test_player_applies_dead_and_downed_state() -> void:
	_begin_net(false)
	NetworkManager.is_multiplayer_active = false
	var p: Node = _spawn_player()
	var deaths: Array = [0]
	p.died.connect(func() -> void: deaths[0] += 1)
	p.restore_life_state("alive")
	assert(not p.is_dead and not p.is_downed and p.health > 0.0)
	p.restore_life_state("dead")
	assert(p.is_dead and not p.is_downed and p.health == 0.0 and deaths[0] == 1, "ölü döner ve died sinyali Main'e gider")
	await get_tree().process_frame
	p.queue_free()
	var q: Node = _spawn_player()
	GameManager.revives_remaining = 2
	q.restore_life_state("downed")
	assert(q.is_downed and q.is_dead and q.health == 0.0, "yerde döner")
	assert(GameManager.revives_remaining == 2, "kalp yeniden harcanmaz")
	## Arkadaşlar henüz yükleniyor olabilir: kurtarıcısız kalıcı ölüm ek süre kadar geç gelir.
	NetworkManager.is_multiplayer_active = true
	q._process_downed(q.DOWNED_NO_RESCUER_GRACE + 1.0)
	assert(q.is_downed, "ek süre dolmadan kalıcı ölmez")
	NetworkManager.is_multiplayer_active = false
	q.queue_free()
	await get_tree().process_frame
	_end_net()


## Devirde reset() kalp aynasını siler: önce herkesin durumu kimlikle saklanır (roster peer id taşır).
func test_migration_captures_everyones_life_before_reset() -> void:
	var roster: Array = MigrationScript.build_roster({1: {}, 7: {}}, {1: "h", 7: "b"}, {}, {}, ["h", "b"], [1, 7])
	assert(int(roster[0].get("peer", 0)) == 1 and int(roster[1].get("peer", 0)) == 7, "roster peer id: %s" % [roster])
	_begin_net(false)
	var mine: String = NetworkManager.local_player_uid
	NetworkManager._migration_roster = [{"uid": "h", "peer": 1}, {"uid": mine, "peer": 7}, {"uid": "c", "peer": 9}]
	NetworkManager._life_by_uid = {"d": {"hearts": 0, "state": "dead", "regen": -1.0}} ## devirden önce ayrılmış biri
	GameManager.peer_revives = {1: 2, 7: 0}
	var host_body: FakeRemote = _remote(1, false, true)
	var third: FakeRemote = _remote(9, true, false)
	var me: Node = _spawn_player()
	me.is_dead = true
	me.health = 0.0
	NetworkManager._capture_migration_resume()
	GameManager.reset()
	var life: Dictionary = NetworkManager._life_by_uid
	assert(int(life["h"]["hearts"]) == 2 and str(life["h"]["state"]) == "downed", "%s" % [life])
	assert(int(life[mine]["hearts"]) == 0 and str(life[mine]["state"]) == "dead", "%s" % [life])
	assert(int(life["c"]["hearts"]) == MU.BASE_REVIVES and str(life["c"]["state"]) == "dead", "%s" % [life])
	assert(str(life["d"]["state"]) == "dead", "önceden ayrılanın kaydı korunur")
	assert(NetworkManager._pending_rejoin.get("life", {}) == life[mine], "kendi durumum devirden sonra uygulanır")
	host_body.free()
	third.free()
	me.free()
	_end_net()


## Yeni host ölü dönse bile, henüz geri gelmemiş yaşayan oyuncu varken oyun bitmez.
func test_new_host_waits_for_living_players_before_game_over() -> void:
	_begin_net(true)
	NetworkManager.lobby_players = {1: {"name": "yeni host", "char_id": 1}}
	NetworkManager._life_by_uid = {"canli": {"hearts": 2, "state": "alive"}, "olu": {"hearts": 0, "state": "dead"}}
	NetworkManager._begin_awaiting_return([{"uid": NetworkManager.local_player_uid}, {"uid": "canli"}, {"uid": "olu"}], false)
	assert(NetworkManager._awaiting_return.keys() == ["canli"], "yalnız yaşayanlar beklenir: %s" % [NetworkManager._awaiting_return])
	NetworkManager._mark_peer_permanently_dead(1)
	assert(not GameManager.is_game_over, "beklenen oyuncu varken bitmez")
	NetworkManager._on_awaiting_return_expired()
	assert(GameManager.is_game_over, "süre dolunca karar yeniden verilir")
	_end_net()
