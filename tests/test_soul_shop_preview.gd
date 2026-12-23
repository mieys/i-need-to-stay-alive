extends Node

## Ruh Mağazası canlı önizlemesi (soul_shop_screen.gd _sync_demo + character_showcase.gd): seçilen karakter / silah / evcil / ruhani
## karakter seçimindeki sahnede oynar; yumurta ve anahtarda sahne yok; ekran kapanınca oturum kapanır.

const MetaProgressScript: GDScript = preload("res://scripts/meta_progress.gd")
const SoulShopScript: GDScript = preload("res://scripts/soul_shop_screen.gd")

var _tmp: String = ""


func _begin() -> CanvasLayer:
	_tmp = "user://test_soul_preview_%d.cfg" % Time.get_ticks_usec()
	MetaProgressScript.set_path_override(_tmp)
	MetaProgressScript.set_unlock_all(false)
	var shop: CanvasLayer = SoulShopScript.new()
	add_child(shop)
	return shop


func _end() -> void:
	if FileAccess.file_exists(_tmp):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_tmp))
	MetaProgressScript.set_path_override("")
	await _frames(4)


func _frames(n: int = 3) -> void:
	for _i in n:
		await get_tree().process_frame


func _pick(shop: Node, kind: String, key: String) -> void:
	if str(shop.get("_page")) != kind:
		shop.call("_on_tab_pressed", kind)
	for it: Dictionary in shop.call("_items"):
		if str(it["kind"]) == kind and str(it["key"]) == key:
			shop.call("_select", it)
			return
	assert(false, "mağazada yok: %s %s" % [kind, key])


func _req(shop: Node) -> Dictionary:
	return (shop.get("_showcase") as Control).get("_req")


func test_preview_follows_selection() -> void:
	var shop := _begin()
	await _frames()
	_pick(shop, "char", "3")
	await _frames()
	var sc: Control = shop.get("_showcase")
	assert(sc.visible and int(_req(shop)["char"]) == 3 and str(_req(shop)["kind"]) == "char", "kilitli karakter de oynar: %s" % _req(shop))
	var slot: Rect2 = (shop.get("_stage_slot") as Control).get_global_rect()
	assert(sc.size.x > 600.0 and slot.encloses(sc.get_global_rect()), "önizleme çerçevenin içinde: %s / %s" % [sc.get_global_rect(), slot])
	shop.call("_on_sk_pressed", 3, "R")
	assert(str(_req(shop)["kind"]) == "skill" and str(_req(shop)["key"]) == "skill3", "sekmeye basınca o yetenek: %s" % _req(shop))
	shop.call("_on_sk_tab", 1)
	assert(str(_req(shop)["key"]) == "skill3", "sekmenin üstüne gelmek sahneyi değiştirmez")
	_pick(shop, "char", "2")
	assert(int(_req(shop)["char"]) == 2 and str(_req(shop)["kind"]) == "char", "başka karakterde baştan: %s" % _req(shop))
	_pick(shop, "weapon", "yay")
	assert(str(_req(shop)["kind"]) == "weapon" and str(_req(shop)["key"]) == "yay", "silah: %s" % _req(shop))
	assert(shop.get("_showcase") == sc, "sayfa yeniden kurulurken aynı sahne yaşar")
	_pick(shop, "pet", MetaProgressScript.PET_EGG)
	assert(not sc.visible, "yumurtada sahne yok")
	_pick(shop, "pet", "kopek")
	assert(sc.visible and str(_req(shop)["key"]) == "kopek")
	shop.call("_on_tab_pressed", "keys")
	assert(not sc.visible, "anahtar sayfasında sahne yok")
	shop.call("_on_close_pressed")
	await _end()


func test_close_ends_session_and_restores_game_state() -> void:
	var old_id: int = GameManager.selected_char_id
	var old_scene: Node = get_tree().current_scene
	var old_mask: int = get_tree().root.canvas_cull_mask
	var shop := _begin()
	_pick(shop, "char", "3" if old_id != 3 else "2")
	var sc: Control = shop.get("_showcase")
	var t0: int = Time.get_ticks_msec()
	while sc.call("demo_player") == null and Time.get_ticks_msec() - t0 < 20000:
		await get_tree().process_frame
	assert(sc.call("demo_player") != null, "sahne kuruldu")
	shop.call("_on_close_pressed")
	assert(GameManager.selected_char_id == old_id, "seçili karakter geri döndü: %d" % GameManager.selected_char_id)
	assert(get_tree().current_scene == old_scene and get_tree().root.canvas_cull_mask == old_mask, "sahne ve maske geri döndü")
	await _end()
