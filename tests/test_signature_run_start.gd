extends Node

## Başlangıç hakları (dirilme / ücretsiz karıştırma / evrim karıştırma) GERÇEK başlangıç yollarında doğru karakter için yeniden
## hesaplanmalı: GameManager.reset() karakter atanmadan ÖNCE çalışır. Karaktere özel ek haklar (madde 677) madde 1009'da kaldırıldı.
## Yollar: karakter seçimi, telefon HIZLI BAŞLA, çok oyunculu başlangıç, geri katılım.

const MP := preload("res://scripts/meta_progress.gd")
const MU := preload("res://scripts/meta_upgrades.gd")
const LOADOUT := "user://last_loadout.cfg"
const TALON := 1
const SHAMAN := 12
const HADIME := 14


## Sahne değiştiren oyun fonksiyonunu çağırır. Test düğümü silinmesin diye geçerli sahne yerine sahte düğüm verilir, bekleyen yeni sahne
## (yükleme ekranı) ağaca girmeden boş sahneyle değiştirilir.
func _run_without_scene_change(fn: Callable) -> void:
	var tree: SceneTree = get_tree()
	var dummy := Node.new()
	tree.root.add_child(dummy)
	tree.current_scene = dummy
	fn.call()
	var blank := Node.new()
	blank.name = "BlankScene"
	var packed := PackedScene.new()
	packed.pack(blank)
	blank.free()
	tree.change_scene_to_packed(packed)
	await tree.process_frame
	await tree.process_frame
	var left: Node = tree.current_scene
	assert(left != null and left.name == "BlankScene", "yükleme ekranı yerine boş sahne gelmeli: %s" % left)
	tree.current_scene = self
	left.free()


## Önceki koşu: verilen karakterle bitmiş bir oyun. Haklar bilerek bozulur: başlangıç yolu yeniden hesaplamazsa yakalanır.
func _previous_run(char_id: int) -> void:
	GameManager.selected_char_id = char_id
	GameManager.reset()
	GameManager.max_revives = 99
	GameManager.revives_remaining = 99
	GameManager.free_rerolls_per_card = 9
	GameManager.free_evo_rerolls_left = 9


## madde 1009: hiçbir karakterin başlangıç ayrıcalığı yok - her karakter taban haklarla başlar.
func _assert_rights(char_id: int, path: String) -> void:
	assert(GameManager.selected_char_id == char_id, "%s: karakter %d" % [path, GameManager.selected_char_id])
	assert(GameManager.selected_character == int(Characters.get_def(char_id)["skill"]), "%s: yetenek %d" % [path, GameManager.selected_character])
	assert(GameManager.max_revives == MU.BASE_REVIVES, "%s (id %d): azami dirilme %d" % [path, char_id, GameManager.max_revives])
	assert(GameManager.revives_remaining == GameManager.max_revives, "%s (id %d): kalan dirilme %d" % [path, char_id, GameManager.revives_remaining])
	assert(GameManager.free_rerolls_per_card == 0, "%s (id %d): ücretsiz karıştırma %d" % [path, char_id, GameManager.free_rerolls_per_card])
	assert(GameManager.free_evo_rerolls_left == MU.BASE_FREE_EVO_REROLLS, "%s (id %d): evrim karıştırma %d" % [path, char_id, GameManager.free_evo_rerolls_left])


func _backup_loadout() -> Dictionary:
	var had: bool = FileAccess.file_exists(LOADOUT)
	return {"had": had, "bytes": FileAccess.get_file_as_bytes(LOADOUT) if had else PackedByteArray(),
		"char": GameManager.selected_char_id, "skill": GameManager.selected_character, "pet": GameManager.selected_pet,
		"weapon": GameManager.selected_start_weapon, "spirit": GameManager.selected_spiritual}


func _restore_loadout(b: Dictionary) -> void:
	if b["had"]:
		var f := FileAccess.open(LOADOUT, FileAccess.WRITE)
		f.store_buffer(b["bytes"])
		f.close()
	elif FileAccess.file_exists(LOADOUT):
		DirAccess.remove_absolute(LOADOUT)
	GameManager.selected_char_id = b["char"]
	GameManager.selected_character = b["skill"]
	GameManager.selected_pet = b["pet"]
	GameManager.selected_start_weapon = b["weapon"]
	GameManager.selected_spiritual = b["spirit"]
	GameManager.reset()


## Tek oyunculu: ana menü reset() -> karakter seçimi karakteri yazar.
func test_character_select_commit() -> void:
	var saved: Dictionary = _backup_loadout()
	var select: Node = (load("res://scripts/character_select.gd") as GDScript).new()
	for pair in [[TALON, HADIME], [HADIME, TALON], [TALON, SHAMAN], [SHAMAN, 3]]:
		_previous_run(pair[0])
		select.call("_commit_character", pair[1])
		_assert_rights(pair[1], "karakter seçimi")
	select.free()
	_restore_loadout(saved)


## Telefon HIZLI BAŞLA: karakter seçimi atlanır; biten koşunun durumu da yeni koşuya taşınmamalı.
func test_phone_quick_start() -> void:
	var saved: Dictionary = _backup_loadout()
	MP.set_unlock_all(true)
	_previous_run(TALON)
	GameManager.gold = 500
	GameManager.game_time = 600.0
	GameManager.is_game_over = true
	GameManager.revives_remaining = 0
	var cfg := ConfigFile.new()
	cfg.set_value("last", "char", HADIME)
	cfg.save(LOADOUT)
	var menu: Control = (load("res://scenes/main_menu.tscn") as PackedScene).instantiate()
	add_child(menu)
	await get_tree().process_frame
	await _run_without_scene_change(Callable(menu, "_on_quick_start_pressed"))
	_assert_rights(HADIME, "hızlı başla")
	## Beklenen kareler boyunca saat sıfırdan biraz ilerler (GameManager._process).
	assert(GameManager.gold == 0 and GameManager.game_time < 5.0 and not GameManager.is_game_over,
		"hızlı başla: eski koşu sızdı (altın %d, süre %.0f, bitti %s)" % [GameManager.gold, GameManager.game_time, GameManager.is_game_over])
	menu.queue_free()
	await get_tree().process_frame
	MP.set_unlock_all(false)
	_restore_loadout(saved)


func _net_backup() -> Dictionary:
	return {"players": NetworkManager.lobby_players.duplicate(true), "local": NetworkManager.local_char_id,
		"in_game": NetworkManager._is_game_in_progress, "rejoin": NetworkManager._is_rejoining_midgame,
		"pending": NetworkManager._pending_rejoin.duplicate(true), "map": GameManager.selected_map}


func _net_restore(b: Dictionary) -> void:
	NetworkManager.lobby_players = b["players"]
	NetworkManager.local_char_id = b["local"]
	NetworkManager._is_game_in_progress = b["in_game"]
	NetworkManager._is_rejoining_midgame = b["rejoin"]
	NetworkManager._pending_rejoin = b["pending"]
	GameManager.selected_map = b["map"]


## Çok oyunculu toplu başlangıç (_rpc_start_game): reset() sonrası karakter lobiden gelir.
func test_multiplayer_start() -> void:
	var saved: Dictionary = _backup_loadout()
	var net: Dictionary = _net_backup()
	_previous_run(TALON)
	var me: int = multiplayer.get_unique_id()
	NetworkManager.lobby_players = {me: {"name": "t", "char_id": HADIME}}
	NetworkManager.local_char_id = HADIME
	await _run_without_scene_change(func() -> void: NetworkManager._rpc_start_game("ana"))
	_assert_rights(HADIME, "çok oyunculu başlangıç")
	assert(GameManager.get_peer_revives(me) == MU.BASE_REVIVES, "kendi kalp sayım: %d" % GameManager.get_peer_revives(me))
	_net_restore(net)
	_restore_loadout(saved)


## Geri katılım: haklar karakterden gelir, anlık görüntüden geri yüklenen koşu durumu (restore_run_state) ezilmez.
func test_rejoin_keeps_restored_run_state() -> void:
	var saved: Dictionary = _backup_loadout()
	var net: Dictionary = _net_backup()
	_previous_run(TALON)
	var me: int = multiplayer.get_unique_id()
	NetworkManager.lobby_players = {me: {"name": "t", "char_id": SHAMAN}}
	NetworkManager.local_char_id = SHAMAN
	NetworkManager._pending_rejoin = {"snap": {"gm": {"gold": 321, "run_kills": 45, "enchant_banish_left": 1}},
		"team_level": 7, "team_xp": 12.0, "team_xp_needed": 99.0}
	await _run_without_scene_change(func() -> void: NetworkManager._rpc_join_in_progress_game("ana"))
	_assert_rights(SHAMAN, "geri katılım")
	assert(GameManager.gold == 321 and GameManager.run_kills == 45 and GameManager.enchant_banish_left == 1, "geri yüklenen koşu durumu ezildi")
	assert(GameManager.team_level == 7 and GameManager.team_xp == 12.0, "takım ilerlemesi ezildi")
	_net_restore(net)
	_restore_loadout(saved)


## Host devri testte gerçek sunucu açar, bu yüzden kaynaktan kilitlenir: koşunun karakterini YALNIZ GameManager yazar (set_run_character);
## doğrudan atama başlangıç haklarını eski karakterde bırakır.
func test_run_character_is_only_written_by_game_manager() -> void:
	var re := RegEx.create_from_string("GameManager\\.selected_char_id\\s*=(?!=)")
	var bad: Array[String] = []
	var dirs: Array[String] = ["res://scripts"]
	while not dirs.is_empty():
		var dir: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(dir):
			dirs.append(dir.path_join(sub))
		for file in DirAccess.get_files_at(dir):
			if file.ends_with(".gd") and re.search(FileAccess.get_file_as_string(dir.path_join(file))) != null:
				bad.append(dir.path_join(file))
	assert(bad.is_empty(), "set_run_character yerine doğrudan atama: %s" % [bad])
