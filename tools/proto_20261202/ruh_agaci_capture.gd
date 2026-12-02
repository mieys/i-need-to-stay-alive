extends SceneTree

## Ruh Ağacı (madde 888) GERÇEK mağaza yakalaması: GELİŞTİRMELER sayfası, örnek bir yapı (Can'dan köprüyle Kalkan'a "Kan Büyücüsü") + seçili
## ana taş. Geçici kayıt (user://meta.cfg'ye DOKUNMAZ). Gizli masaüstünde: tools/proto_20261202/ruh_agaci_run.ps1 (çıktı SHOP_CAP_DIR).

const BUILD := ["c1", "c2b", "c2c", "c3", "c4b", "b2s", "b2n", "k2a", "k3", "k4b", "k5", "k6b", "s1", "t1"]

var _dir: String = OS.get_environment("SHOP_CAP_DIR")


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _shot(name: String) -> void:
	await _wait(0.6)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_dir.path_join(name + ".png"))
	print("SHOT ", name)


func _run() -> void:
	await process_frame
	var MP: GDScript = load("res://scripts/meta_progress.gd")
	var MU: GDScript = load("res://scripts/meta_upgrades.gd")
	var tmp: String = _dir.path_join("_meta_agac.cfg")
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "shards", 340)
	cfg.set_value("meta", "total_earned", 9000)
	cfg.set_value("meta", "mastery_xp", int(MU.xp_for_level(34)) + 420)
	cfg.save(tmp)
	MP.set_path_override(tmp)
	for id: String in BUILD:
		var mx: int = int(MU.max_rank(id))
		for i in (1 if id == "c2c" or id == "s1" else mx):
			MU.buy(id)
	var shop: CanvasLayer = (load("res://scripts/soul_shop_screen.gd") as GDScript).new()
	root.add_child(shop)
	await _wait(0.5)
	shop.call("_on_tab_pressed", "upgrades")
	shop.call("_select_upg", "k6b")
	await _shot("ruh_agaci_kan_buyucusu")
	shop.call("_select_upg", "c2a")
	await _shot("ruh_agaci_stat")
	quit()
