extends SceneTree

## Seviye pazarı görsel kontrolü (madde 1230): EŞYALAR (3 efsanevi sütun) / SİLAH & KALKAN / GELİŞTİRME (silah başına 3 satır,
## kombo + kalkan kutusu) gerçek çizicide. Kullanım: tools/pazar_gorsel/pazar_run.ps1  (PAZAR_DIR = çıktı klasörü)

const SCREEN := "res://scripts/level_market_screen.gd"

var _dir: String = OS.get_environment("PAZAR_DIR")


class ShotPlayer extends Node2D:
	var level: int = 14
	var luck: float = 0.0
	var max_health: float = 300.0
	var is_chat_typing: bool = false

	func get_upgrade_count(_id: String) -> int:
		return 0

	func get_max_owned_weapons() -> int:
		return 3

	func get_max_item_slots() -> int:
		return 9

	func buy_weapon_copy(_key: String, _level: int) -> bool:
		return true

	func apply_enchant_choice(card: Dictionary) -> void:
		load("res://scripts/shield_enchant_defs.gd").call("apply", card)
		if str(card.get("type", "")) == "wgroup":
			var gm: Node = (Engine.get_main_loop() as SceneTree).root.get_node("GameManager")
			load("res://scripts/enchant_defs.gd").call("add_group", (gm.get("owned_weapons") as Array)[int(card["slot"])]["enchant"], int(card["g"]))

	func acquire_item(key: String, plan: Dictionary = {}, _paid: int = 0) -> bool:
		var items: Array = (Engine.get_main_loop() as SceneTree).root.get_node("GameManager").get("owned_items")
		for idx in (plan.get("consume", []) as Array).duplicate():
			items.remove_at(int(idx))
		items.append({"key": key})
		return true


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _shot(name: String) -> void:
	await _wait(0.8)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_dir.path_join("pazar_" + name + ".png"))
	print("SHOT ", name)


func _run() -> void:
	await process_frame
	var MP = load("res://scripts/meta_progress.gd")
	MP.unlock_all_override = true
	var gm: Node = root.get_node("GameManager")
	gm.set("gold", 2400)
	gm.set("weapon_shards", 40)
	var ED = load("res://scripts/enchant_defs.gd")
	var ws: Array = []
	for k: String in ["fire_staff", "dagger", "lightning_staff"]:
		var e: Dictionary = ED.new_weapon_entry(k, 1, 0)
		ED.ensure_trait(e)
		ws.append(e)
	gm.set("owned_weapons", ws)
	ED.add_group(ws[0]["enchant"], 0)
	gm.set("shield_enchant", "shield_kale")
	gm.set("shield_enchant_ups", [2, 1, 0])
	gm.set("owned_items", [{"key": "kanli_yakut"}, {"key": "ceviklik_yuzugu"}])
	gm.set("market_saved", [])
	gm.set("market_banned", [])
	var p := ShotPlayer.new()
	p.add_to_group("player")
	root.add_child(p)
	var bg := ColorRect.new()
	bg.color = Color(0.16, 0.2, 0.14)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bl := CanvasLayer.new()
	bl.layer = -1
	bl.add_child(bg)
	root.add_child(bl)
	var screen: CanvasLayer = (load(SCREEN) as GDScript).new()
	screen.set("player_ref", p)
	screen.set("level", 14)
	root.add_child(screen)
	var view: Control = screen.get("view")
	var o: Dictionary = view.get("offers")
	if not (o["items"] as Array).is_empty():
		var Market: GDScript = load("res://scripts/level_market.gd")
		Market.call("set_saved", o["items"][1] if (o["items"] as Array).size() > 1 else o["items"][0], true)
		view.call("refresh")
	view.call("_set_tab", "items")
	await _shot("esyalar")
	if OS.get_environment("PAZAR_OLC") != "":
		await _olc(view)
	view.call("_set_tab", "arms")
	await _shot("silah_kalkan")
	view.call("_set_tab", "upgrades")
	await _shot("gelistirme")
	var keys: Array = (load("res://scripts/items.gd").get("DEFS") as Dictionary).keys()
	gm.set("owned_items", keys.slice(0, 22).map(func(k: String) -> Dictionary: return {"key": k}))
	ws[0]["shards_spent"] = 18
	gm.set("peer_revives", {})
	gm.set("revives_remaining", 2)
	view.call("refresh")
	view.call("_set_tab", "trade")
	(view.find_child("SellItem2", true, false) as Button).pressed.emit()
	await _shot("sat")
	quit()


## PAZAR_OLC=1: her efsanevi eşyanın sütun boyu (parçasız + her temel parçadan 1 tane sendeyken) her dilde sayfaya sığıyor mu;
## yalnız taşan / kısalan satırlar yazılır. En kalabalık üç eşya ayrıca görüntülenir.
func _olc(view: Control) -> void:
	var Items: GDScript = load("res://scripts/items.gd")
	var Loc: GDScript = load("res://scripts/localization.gd")
	var gm: Node = root.get_node("GameManager")
	var page: Control = view.find_child("ItemsPage", true, false)
	var start: String = str(Loc.call("current"))
	for lang: String in OS.get_environment("PAZAR_OLC").split(","):
		Loc.call("apply", lang)
		var tall: float = 0.0
		for key: String in Items.get("DEFS"):
			if int(Items.call("kademe", key)) != 3 or bool(Items.call("is_removed", key)):
				continue
			for partial: bool in [false, true]:
				gm.set("owned_items", [])
				if partial:
					var seen: Dictionary = {}
					for c: String in Items.call("recipe", key):
						for s: String in ([c] if (Items.call("recipe", c) as Array).is_empty() else Items.call("recipe", c)):
							seen[s] = true
					gm.set("owned_items", seen.keys().map(func(k: String) -> Dictionary: return {"key": k}))
				view.set("offers", {"arms": [], "items": [{"type": "item", "key": key}], "upgrades": []})
				view.call("refresh")
				for i in 4:
					await process_frame
				var col: Control = view.find_child("ItemColumn0", true, false)
				var l: Label = col.find_child("Passive", true, false)
				var box: Control = col.find_child("PassiveBox", true, false)
				var h: float = col.get_combined_minimum_size().y
				tall = maxf(tall, h)
				var real: int = l.get_line_count() if l.visible else 0
				if h > 590.0 or real > int(box.get_meta("cap")) or mini(real, int(box.get_meta("cap"))) != int(box.get_meta("lines")):
					print("SHOT olc ", lang, " ", key, " sendeli=", partial, " boy=", h, " satir=", real, " tahmin=", box.get_meta("lines"), " tavan=", box.get_meta("cap"))
		print("SHOT olc ", lang, " (", Loc.call("current"), ") en uzun=", tall, " sayfa=", page.size.y)
	Loc.call("apply", start)
	for sets: Array in [["zamanbukenin_eldiveni", "ruhlarin_akisi", "son_felaket_pencesi"], ["esintinin_lutfu", "kanli_bicer", "kabuk_delen"]]:
		gm.set("owned_items", [{"key": "isik_parcacigi"}, {"key": "ceviklik_yuzugu"}, {"key": "tornavida"}])
		view.set("offers", {"arms": [], "items": sets.map(func(k: String) -> Dictionary: return {"type": "item", "key": k}), "upgrades": []})
		view.call("refresh")
		await _shot("uzun_" + str(sets[0]))
