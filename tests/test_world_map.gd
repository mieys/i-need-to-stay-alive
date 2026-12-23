extends Node

## DÜNYA HARİTASI seçim ekranı ("D Sisli Keşif", madde 1068; eski "B Atlas Defteri" madde 606): paket parçalarından dizilmiş harita,
## haritalar sırayla açılır (ada -> çöl -> bataklık -> dağ), kilitli bölge bulut altında + adı yok, YOLA ÇIK sinyali,
## çok oyunculu OYLAMA kipi (madde 620); host->istemci RPC'sinin gövdesi.

const MapProfiles := preload("res://scripts/map_profiles.gd")
const MetaProgress := preload("res://scripts/meta_progress.gd")
const Screen := preload("res://scripts/world_map_screen.gd")
const META_TMP := "user://test_world_map_meta.cfg"


func _meta_tmp(all_open: bool) -> void:
	MetaProgress.set_path_override(META_TMP)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_TMP))
	MetaProgress.set_path_override(META_TMP)
	MetaProgress.set_unlock_all(all_open)


func _meta_reset() -> void:
	MetaProgress.set_unlock_all(false)
	MetaProgress.set_path_override("")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_TMP))


func test_every_selectable_map_has_marker_and_cloud() -> void:
	## Yeni harita seçilebilir yapıldıysa: tools/dunya_haritasi/d_harita.py (IDS / CLOUD_PLACE) + Screen.MARKERS + MapProfiles.UNLOCK_ORDER.
	assert(Screen.map_ids() == MapProfiles.selectable_ids())
	for id: String in MapProfiles.selectable_ids():
		assert(Screen.MARKERS.has(id), "haritada işaret yok: " + id)
		assert(MapProfiles.UNLOCK_ORDER.has(id), "açılma sırasında yok: " + id)
		if MapProfiles.UNLOCK_ORDER.find(id) > 0:
			assert(load(Screen.ART_DIR + "d_bulut_%s.png" % id) != null, "bulut örtüsü yok: " + id)
	assert(Screen.MAP_TEX.get_size() == Vector2(Screen.ART_SIZE), "kara dokusu 640x360")


func test_unlock_order_follows_cleared_maps() -> void:
	_meta_tmp(false)
	assert(MapProfiles.open_ids() == ["dort_kose"], "yeni kayıt: yalnız ada")
	assert(MapProfiles.next_open_id(MapProfiles.open_ids()) == "dort_kose")
	MetaProgress.mark_map_cleared("dort_kose")
	assert(MapProfiles.open_ids() == ["dort_kose", "col_ada"])
	assert(MapProfiles.next_open_id(MapProfiles.open_ids()) == "col_ada", "sıradaki: bitmemiş ilk açık harita")
	MetaProgress.mark_map_cleared("bataklik_ada")
	assert(MapProfiles.is_open("kis_ada") and not MapProfiles.is_open("bataklik_ada"), "dağ yalnız bataklığın bitmesine bakar")
	MetaProgress.set_path_override("")
	MetaProgress.set_path_override(META_TMP)
	assert(MetaProgress.map_cleared("dort_kose") and MetaProgress.map_cleared("bataklik_ada"), "kayıt diske yazıldı")
	MetaProgress.set_unlock_all(true)
	assert(MapProfiles.open_ids() == MapProfiles.selectable_ids(), "kilit açık modu: hepsi")
	_meta_reset()


func test_screen_selects_and_confirms() -> void:
	_meta_tmp(true)
	var s: Control = Screen.new()
	s.initial_map = "dort_kose"
	add_child(s)
	await get_tree().process_frame
	assert(s.call("get_pick") == "dort_kose")
	assert(s.size == s.get_viewport_rect().size, "ekran tüm görüntüyü kaplamalı, yoksa fare alttaki karakter seçimine geçer: " + str(s.size))
	assert(s.find_child("Back", true, false) != null and s.find_child("Go", true, false) != null)
	var nm: Label = s.find_child("MapName", true, false)
	assert(nm.text.begins_with("1."), nm.text)
	(s.find_child("Row_col_ada", true, false) as Button).pressed.emit()
	assert(s.call("get_pick") == "col_ada")
	assert(nm.text.begins_with("2."), nm.text)
	var ids: Array[String] = Screen.map_ids()
	var down := InputEventAction.new()
	down.action = "ui_down"
	down.pressed = true
	s.call("_select", ids[0], false)
	s.call("_input", down)
	assert(s.call("get_pick") == ids[1])
	s.call("_select", ids[0], false)
	var up := InputEventAction.new()
	up.action = "ui_up"
	up.pressed = true
	s.call("_input", up)
	assert(s.call("get_pick") == ids[0])
	var got: Array = []
	s.connect("chosen", func(id: String) -> void: got.append(id))
	s.call("_select", ids.back(), true)
	s.call("_confirm")
	assert(got == [ids.back()])
	s.queue_free()
	await get_tree().process_frame
	_meta_reset()


## Kullanıcı 2026-12-08: "açılmamış bölgelerin ismi yazmasın" -> kilitli bölge: bulut, anahtar, adı yok (haritada da şeritte de), seçilemez.
func test_locked_regions_hidden_and_unselectable() -> void:
	_meta_tmp(false)
	var s: Control = Screen.new()
	s.initial_map = "col_ada"
	add_child(s)
	await get_tree().process_frame
	assert(s.call("get_pick") == "dort_kose", "kilitli ilk harita yerine açık olana düşer")
	for id: String in ["col_ada", "bataklik_ada", "kis_ada"]:
		assert(s.find_child("Cloud_" + id, true, false) != null, "bulut: " + id)
		assert(s.find_child("Key_" + id, true, false) != null, "anahtar: " + id)
		assert(s.find_child("Name_" + id, true, false) == null, "kilitli bölgenin adı yazmaz: " + id)
		assert((s.find_child("StepName_" + id, true, false) as Label).text == "???", "şeritte de adı yok: " + id)
		assert((s.find_child("Row_" + id, true, false) as Button).disabled)
	assert(s.find_child("Name_dort_kose", true, false) != null)
	(s.find_child("Row_col_ada", true, false) as Button).pressed.emit()
	assert(s.call("get_pick") == "dort_kose", "kilitli bölge seçilemez")
	var got: Array = []
	s.connect("chosen", func(id: String) -> void: got.append(id))
	var right := InputEventAction.new()
	right.action = "ui_right"
	right.pressed = true
	s.call("_input", right)
	s.call("_confirm")
	assert(got == [MapProfiles.KALE_ID], "ok tuşu kilitliye geçmez, açık Kale Kuşatması rozetine geçer")
	assert(s.find_child("Row_" + MapProfiles.KALE_ID, true, false) is Button, "kale kuşatması haritada numaralı rozet")
	assert(s.find_child("CastleMode", true, false) == null, "eski isim düğmesi yok")
	s.queue_free()
	await get_tree().process_frame
	## ada bitti -> çöl açık, bulutu ilk girişte dağılır (bir kez)
	MetaProgress.mark_map_cleared("dort_kose")
	s = Screen.new()
	add_child(s)
	await get_tree().process_frame
	assert(s.call("get_pick") == "col_ada", "sıradaki bitmemiş harita odakta")
	assert(s.find_child("Name_col_ada", true, false) != null and s.find_child("Key_col_ada", true, false) == null)
	assert(s.find_child("Cloud_col_ada", true, false) != null, "yeni açılan bölgenin bulutu dağılmak için görünür")
	assert(MetaProgress.map_revealed("col_ada"), "dağılma bir kez")
	assert(not (s.find_child("MapStatus", true, false) as Label).visible, "bitmemiş haritada TAMAMLANDI yok")
	s.call("_select", "dort_kose", false)
	assert((s.find_child("MapStatus", true, false) as Label).visible, "bitmiş harita: TAMAMLANDI")
	s.queue_free()
	await get_tree().process_frame
	s = Screen.new()
	add_child(s)
	await get_tree().process_frame
	assert(s.find_child("Cloud_col_ada", true, false) == null, "ikinci girişte bulut yok")
	s.queue_free()
	await get_tree().process_frame
	_meta_reset()


## OYLAMA kipi (madde 620): işaret tıklaması = oy (`voted`), YOLA ÇIK yok, oy yüzleri + sayaç, kazanan gösterimi sonrası oy kapanır.
func test_voting_screen_votes_and_shows_winner() -> void:
	_meta_tmp(true)
	NetworkManager.lobby_players = {1: {"char_id": 4}, 2: {"char_id": 1}, 3: {"char_id": 7}}
	var s: Control = Screen.new()
	s.voting = true
	s.can_cancel = false
	s.initial_map = "dort_kose"
	add_child(s)
	await get_tree().process_frame
	assert(s.find_child("Back", true, false) == null and s.find_child("Go", true, false) == null, "oylamada YOLA ÇIK / istemcide GERİ yok")
	assert(s.find_child("VoteHead", true, false) != null and s.find_child("VoteSub", true, false) != null)
	var votes: Array = []
	var chosen: Array = []
	var cancelled: Array = []
	s.connect("voted", func(id: String) -> void: votes.append(id))
	s.connect("chosen", func(id: String) -> void: chosen.append(id))
	s.connect("cancelled", func() -> void: cancelled.append(true))
	(s.find_child("Row_dort_kose", true, false) as Button).pressed.emit()
	assert(votes == ["dort_kose"] and s.call("get_pick") == "dort_kose", "işaret tıklaması oy verir")
	s.call("_confirm")
	assert(chosen.is_empty(), "oylamada YOLA ÇIK yok")
	var ids: Array[String] = Screen.map_ids()
	var down := InputEventAction.new()
	down.action = "ui_down"
	down.pressed = true
	s.call("_input", down)
	assert(votes == ["dort_kose"] and s.call("get_pick") == ids[1], "ok tuşu oy vermez")
	var accept := InputEventAction.new()
	accept.action = "ui_accept"
	accept.pressed = true
	s.call("_input", accept)
	assert(votes.size() == 2 and votes[1] == ids[1], "ui_accept odaktaki haritaya oy verir")
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	s.call("_input", esc)
	assert(cancelled.is_empty())
	s.call("set_votes", {1: "col_ada", 2: "col_ada", 3: "dort_kose"}, 1, 3)
	assert((s.find_child("Votes_col_ada", true, false) as Control).get_child_count() == 2)
	assert((s.find_child("Votes_dort_kose", true, false) as Control).get_child_count() == 1)
	assert(s.find_child("Votes_ana", true, false) == null, "pasif harita haritada yok (madde 937)")
	assert(str((s.find_child("VoteSub", true, false) as Label).text).contains("3 / 3"), "sayaç: " + str((s.find_child("VoteSub", true, false) as Label).text))
	s.call("set_time_left", 17.2)
	assert(str((s.find_child("VoteHead", true, false) as Label).text).contains("18"), "kalan süre yukarı yuvarlanır")
	s.call("show_winner", "dort_kose", true)
	assert(s.call("get_winner") == "dort_kose" and s.call("get_pick") == "dort_kose")
	votes.clear()
	(s.find_child("Row_col_ada", true, false) as Button).pressed.emit()
	assert(votes.is_empty(), "kazanan belli olunca oy verilemez")
	s.queue_free()
	NetworkManager.lobby_players = {}
	await get_tree().process_frame
	_meta_reset()


func test_voting_screen_host_can_cancel() -> void:
	var s: Control = Screen.new()
	s.voting = true
	s.can_cancel = true
	s.initial_map = "ana"
	add_child(s)
	await get_tree().process_frame
	assert(s.find_child("Back", true, false) != null, "host oylamayı iptal edebilir")
	var cancelled: Array = []
	s.connect("cancelled", func() -> void: cancelled.append(true))
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	s.call("_input", esc)
	assert(cancelled.size() == 1)
	s.queue_free()
	await get_tree().process_frame


func test_world_map_rpc_updates_state_and_signal() -> void:
	## Tekli oyunda _from_host() true: istemcinin alacağı RPC'nin gövdesi doğrudan sınanır.
	var got: Array = []
	var cb := func(open: bool, id: String) -> void: got.append([open, id])
	NetworkManager.world_map_changed.connect(cb)
	NetworkManager.call("_rpc_world_map", true, "col_ada", PackedStringArray(["dort_kose", "col_ada"]))
	assert(NetworkManager.world_map_open and NetworkManager.world_map_pick == "col_ada")
	assert(NetworkManager.world_map_open_ids == ["dort_kose", "col_ada"])
	NetworkManager.call("_rpc_world_map", true, "yok_boyle", PackedStringArray(["dort_kose"]))
	assert(NetworkManager.world_map_pick == MapProfiles.DEFAULT_ID, "bilinmeyen harita ana haritaya düşer")
	NetworkManager.call("_rpc_world_map", false, "", PackedStringArray())
	assert(not NetworkManager.world_map_open)
	assert(got.size() == 3 and got[0] == [true, "col_ada"] and got[2][0] == false)
	NetworkManager.world_map_changed.disconnect(cb)
	NetworkManager.world_map_open_ids = []
	## host olmayan tekli oyunda yayın hiçbir şey göndermez
	NetworkManager.broadcast_world_map(true, "ana")
	assert(not NetworkManager.world_map_open)
