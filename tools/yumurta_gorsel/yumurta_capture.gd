extends SceneTree

## SÜRPRİZ YUMURTA görsel kontrolü (2026-12-02): Ruh Mağazası evcil sayfası (yumurta seçili / kilitli evcil / yumurta açıldıktan sonra),
## gerçek çizicide, geçici kayıt (user://meta.cfg'ye DOKUNMAZ). Kullanım: tools/yumurta_gorsel/yumurta_run.ps1  (ANAHTAR_DIR = çıktı klasörü)

const SHOP := "res://scripts/soul_shop_screen.gd"

var _dir: String = OS.get_environment("ANAHTAR_DIR")


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _shot(name: String) -> void:
	await _wait(0.9)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_dir.path_join("yumurta_" + name + ".png"))
	print("SHOT ", name)


func _run() -> void:
	await process_frame
	var MP: GDScript = load("res://scripts/meta_progress.gd")
	MP.set_debug_open(false)
	MP.set_unlock_all(false)
	var tmp: String = _dir.path_join("_meta_yumurta.cfg")
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "shards", 400)
	cfg.set_value("meta", "total_earned", 900)
	cfg.set_value("unlocked", "pet", ["papagan"])
	cfg.save(tmp)
	MP.set_path_override(tmp)
	var shop: CanvasLayer = (load(SHOP) as GDScript).new()
	shop.set("_page", "pet")
	shop.set("_sel", {"pet": MP.PET_EGG})
	root.add_child(shop)
	await _shot("1_secili")
	shop.call("_select", {"kind": "pet", "key": "peri"})
	await _shot("2_kilitli")
	shop.set("_sel", {"pet": MP.PET_EGG})
	shop.call("_on_buy_pressed", "pet", MP.PET_EGG)
	shop.call("_on_buy_pressed", "pet", MP.PET_EGG)
	await _shot("3_cikti")
	quit()
