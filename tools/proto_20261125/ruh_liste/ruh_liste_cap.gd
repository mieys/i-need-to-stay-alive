extends SceneTree

## Ruh Mağazası orta liste prototiplerini (ruh_liste_ekran.gd) gerçek çizicide yakalar. Gizli masaüstünde: ruh_liste_run.ps1
## Sahte bakiye + açılmış öğeler + anahtarlar geçici kayıtta (user://meta.cfg'ye DOKUNMAZ). Çıktı: $RL_DIR/<ad>.png (tam ekran).

var _dir: String = OS.get_environment("RL_DIR")
var _only: String = OS.get_environment("RL_ONLY")


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _shot(name: String) -> void:
	await _wait(0.8)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_dir.path_join(name + ".png"))
	print("SHOT ", name)


func _item(shop: Node, kind: String, key: String) -> Dictionary:
	for it: Dictionary in shop.call("_items"):
		if str(it["kind"]) == kind and str(it["key"]) == key:
			return it
	return {}


## Fareyi yuvanın ortasına getirir (oyunun ipucu zamanlayıcısı gerçek fare hareketiyle başlar).
func _hover(shop: Node, sid: String) -> void:
	for b: Node in shop.find_children("*", "Button", true, false):
		if b.has_meta("sid") and str(b.get_meta("sid")) == sid:
			var at: Vector2 = (b as Control).get_global_rect().get_center()
			for k in 3:
				var ev := InputEventMouseMotion.new()
				ev.position = at + Vector2(k, 0)
				ev.global_position = ev.position
				root.push_input(ev, true)
				await process_frame
			await _wait(1.2)
			return
	print("!! düğme yok: ", sid)


func _want(name: String) -> bool:
	return _only == "" or name in _only.split(",")


func _run() -> void:
	await process_frame
	var MP: GDScript = load("res://scripts/meta_progress.gd")
	var tmp: String = _dir.path_join("_meta_rl.cfg")
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "shards", 150)
	cfg.set_value("meta", "total_earned", 1900)
	cfg.set_value("meta", "starter_granted", true)
	cfg.set_value("unlocked", "char", [3])
	cfg.set_value("unlocked", "weapon", ["boomerang", "fire_staff"])
	cfg.set_value("unlocked", "pet", ["papagan"])
	cfg.set_value("unlocked", "spirit", [])
	cfg.set_value("keys", "ana", 1)
	cfg.set_value("keys", "bataklik", 3)
	cfg.save(tmp)
	MP.set_path_override(tmp)
	var shop: CanvasLayer = (load("res://tools/proto_20261125/ruh_liste/ruh_liste_ekran.gd") as GDScript).new()
	root.add_child(shop)
	await _wait(0.6)
	## [sayfa, seçilecek öğe anahtarı]
	var pages: Dictionary = {"silah": ["weapon", "pence"], "kar": ["char", "12"], "evcil": ["pet", "kirpi"]}
	for v: String in ["now", "a", "b", "c", "d"]:
		for pg: String in ["silah", "kar", "evcil"]:
			var name: String = "%s_%s" % [v, pg]
			if not _want(name):
				continue
			shop.set("variant", v)
			shop.call("_on_tab_pressed", str(pages[pg][0]))
			var it: Dictionary = _item(shop, str(pages[pg][0]), str(pages[pg][1]))
			if it.is_empty():
				print("!! öğe yok: ", pages[pg])
			else:
				shop.call("_select", it)
			shop.call("_rebuild_list", true)
			await _shot(name)
			if v == "now" and pg == "silah" and _want("now_ipucu"):
				await _hover(shop, "row:weapon:crossbow")
				await _shot("now_ipucu")
	DirAccess.remove_absolute(tmp)
	quit()
