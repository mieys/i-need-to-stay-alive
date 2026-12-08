extends SceneTree

## Ruh Ağacı ana menü kartı (madde 889) GERÇEK yakalaması: puan bekleyen kart + karta basınca açılan ağaç ekranı. Geçici kayıt.
## Gizli masaüstünde: tools/proto_20261202/ruh_agaci_run.ps1 -Script menu

var _dir: String = OS.get_environment("SHOP_CAP_DIR")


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


func _run() -> void:
	await process_frame
	var MP: GDScript = load("res://scripts/meta_progress.gd")
	var MU: GDScript = load("res://scripts/meta_upgrades.gd")
	var tmp: String = _dir.path_join("_meta_menu.cfg")
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "shards", 340)
	cfg.set_value("meta", "total_earned", 9000)
	cfg.set_value("meta", "mastery_xp", int(MU.xp_for_level(12)) + 260)
	cfg.save(tmp)
	MP.set_path_override(tmp)
	for id: String in ["c1", "c2b", "s1", "s1"]:
		MU.buy(id)
	var menu: Node = (load("res://scenes/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await _wait(1.5)
	await _shot("menu_kart")
	var card: Button = menu.get("_tree_card")
	card.grab_focus() ## üstüne gelme / odak: kart yerinde kalmalı (ilk sürüm sola kayıyordu)
	card.mouse_entered.emit()
	await _shot("menu_kart_odak")
	menu.call("_on_tree_pressed")
	await _wait(0.6)
	await _shot("menu_agac_ekrani")
	var sh: Node = menu.get_children().filter(func(c: Node) -> bool: return c.get("tree_only") == true).back()
	sh.call("_select_upg", "s1")
	await _shot("menu_agac_stat")
	sh.call("_select_upg", "s6a")
	await _shot("menu_agac_anatas")
	var view: Control = sh.get("_list") ## düğüm ipucu levhası (2026-12-03)
	view.call("_show_tip", view.call("button", "k4b"))
	await _shot("menu_agac_ipucu")
	view.call("_show_tip", view.call("button", "k2a"))
	await _shot("menu_agac_ipucu_stat")
	quit()
