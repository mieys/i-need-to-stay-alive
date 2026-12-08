extends Node

## Rastgele karakter kartı (scripts/random_character.gd, 2026-12-01) + vitrin önizlemesinin çerçeveyi doldurması.
## Seçim ekranı bir kez açılır ve en sonda kapatılır (test_lobby_pet_display notu: ikinci kez açmak sahte hata veriyordu).

const RC := preload("res://scripts/random_character.gd")
const MP := preload("res://scripts/meta_progress.gd")
const Preview := preload("res://scripts/menu_character_preview.gd")
const LOADOUT := "user://last_loadout.cfg"


static func _find(n: Node, node_name: String) -> Node:
	if n.name == node_name and not n.is_queued_for_deletion():
		return n
	for c in n.get_children():
		var f: Node = _find(c, node_name)
		if f != null:
			return f
	return null


func test_pick_and_resolve() -> void:
	MP.set_unlock_all(true)
	var seen: Dictionary = {}
	for i in 400:
		var id: int = RC.pick()
		assert(Characters.DEFS.has(id), "zar gerçek bir karakter vermeli: %d" % id)
		seen[id] = true
	assert(seen.size() == Characters.DEFS.size(), "her karakter çıkabilmeli: %d / %d" % [seen.size(), Characters.DEFS.size()])
	var token: int = RC.net_token()
	assert(token < 0 and RC.is_random(token) and Characters.DEFS.has(-token), "ağ değeri eksi gizli zar: %d" % token)
	assert(RC.resolve(token) == -token and RC.resolve(7) == 7 and Characters.DEFS.has(RC.resolve(RC.ID)), "resolve")
	assert(RC.display_name(token) == RC.NAME and RC.display_name(2) == str(Characters.get_def(2)["name"]), "ad")
	MP.set_unlock_all(false)


## Çok oyunculu: oyun başlarken lobideki eksi kimlikler herkesin elindeki aynı veriden açılır.
func test_network_resolves_lobby_picks() -> void:
	var old_players: Dictionary = NetworkManager.lobby_players.duplicate(true)
	var old_local: int = NetworkManager.local_char_id
	NetworkManager.lobby_players = {1: {"char_id": -9}, 2: {"char_id": 4}, 3: {"char_id": -15}}
	NetworkManager.local_char_id = -9
	NetworkManager.call("_resolve_random_characters")
	var got: Array = [NetworkManager.lobby_players[1]["char_id"], NetworkManager.lobby_players[2]["char_id"],
		NetworkManager.lobby_players[3]["char_id"], NetworkManager.local_char_id]
	NetworkManager.lobby_players = old_players
	NetworkManager.local_char_id = old_local
	assert(got == [9, 4, 15, 9], "eksi kimlikler açılmalı: %s" % [got])


func test_select_screen_card_and_preview_fit() -> void:
	var had_file: bool = FileAccess.file_exists(LOADOUT)
	var backup: PackedByteArray = FileAccess.get_file_as_bytes(LOADOUT) if had_file else PackedByteArray()
	var old_char: int = GameManager.selected_char_id
	var scene: Control = (load("res://scenes/character_select.tscn") as PackedScene).instantiate()
	add_child(scene)
	await get_tree().process_frame
	await get_tree().process_frame
	var desk: Node = scene.get("_desk")
	var cards: Dictionary = desk.get("_cards")
	assert(cards.has(RC.ID), "rastgele düğmesi yok")
	var btn: Button = cards[RC.ID]["btn"]
	## 2026-12-05: "?" ızgarada DEĞİL, başlık satırında (kullanıcı: "karakter seçim kısmında olmasın").
	var in_grid: bool = false
	var p: Node = btn.get_parent()
	while p != null and p != desk:
		in_grid = in_grid or p is GridContainer
		p = p.get_parent()
	assert(not in_grid, "rastgele düğmesi karakter ızgarasının dışında")
	for id in cards:
		assert(int(id) == RC.ID or (cards[id]["btn"] as Node).get_parent() is GridContainer, "karakter kartı ızgarada")
	assert(_find(btn, "RandomIcon") != null, "düğmede soru işareti")

	## Vitrin: her karakter kutunun içinde, kenarlara değmeden ve kutunun en az üçte ikisini dolduracak boyda.
	var preview: Control = desk.get("_preview")
	for id in Characters.DEFS.keys():
		preview.call("setup", Characters.get_def(int(id)), 1, 0.0)
		var span: Vector2 = preview.call("content_span")
		var h: float = preview.size.y
		assert(span.x >= 8.0 and span.y <= h - 8.0, "karakter %d kenara değiyor: %s / %f" % [id, span, h])
		assert(span.y - span.x >= h * 0.66, "karakter %d çerçevede küçük: %s / %f" % [id, span, h])

	btn.pressed.emit()
	await get_tree().process_frame
	assert(scene.get("selected_char") == RC.ID, "kart seçildi")
	assert(preview.get("still") != null, "vitrinde soru işareti")
	assert((desk.get("_char_name") as Label).text == RC.NAME)
	assert(_find(desk, "RandomNote") != null and (desk.get("_stats") as Node).get_child_count() == 0, "stat yerine açıklama")
	assert(not (desk.get("_start_btn") as Button).disabled, "rastgele seçiliyken başlatılabilir")

	## OYUNU BAŞLAT: harita ekranı açıkken karakter henüz belli DEĞİL (sahne değişmesin diye ekran yerine sahte düğüm).
	GameManager.selected_char_id = 5
	var fake_map := Control.new()
	scene.set("_world_map", fake_map)
	scene.call("_on_start_pressed")
	assert(GameManager.selected_char_id == 5, "karakter oyun gerçekten başlamadan belirlenmemeli")
	scene.set("_world_map", null)
	fake_map.free()

	## Başka karta dönünce eski görünüm geri gelir.
	desk.get("_cards")[1]["btn"].pressed.emit()
	await get_tree().process_frame
	assert(preview.get("still") == null and (desk.get("_stats") as Node).get_child_count() > 0, "normal karta dönüş")

	scene.queue_free()
	await get_tree().process_frame
	GameManager.selected_char_id = old_char
	if had_file:
		var f := FileAccess.open(LOADOUT, FileAccess.WRITE)
		f.store_buffer(backup)
		f.close()
	elif FileAccess.file_exists(LOADOUT):
		DirAccess.remove_absolute(LOADOUT)
