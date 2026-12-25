extends Node

const MetaProgressScript: GDScript = preload("res://scripts/meta_progress.gd")
const SoulShopScript: GDScript = preload("res://scripts/soul_shop_screen.gd")
const EggOpenView: GDScript = preload("res://scripts/egg_open_view.gd")
const PetCatalog: GDScript = preload("res://scripts/pet_catalog.gd")
const PARTS: Texture2D = preload("res://assets/ui/ruh_magaza/pet_egg_parts.png")

var _tmp: String = ""
var _anim: bool = true


func _begin(shards: int) -> CanvasLayer:
	_tmp = "user://test_egg_view_%d.cfg" % Time.get_ticks_usec()
	MetaProgressScript.set_path_override(_tmp)
	MetaProgressScript.set_unlock_all(false)
	_anim = UISound.ui_anim_enabled
	UISound.ui_anim_enabled = true
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "shards", shards)
	cfg.set_value("meta", "total_earned", shards)
	cfg.save(_tmp)
	var shop: CanvasLayer = SoulShopScript.new()
	add_child(shop)
	shop.call("_on_tab_pressed", "pet")
	return shop


func _end(shop: Node) -> void:
	if is_instance_valid(shop):
		shop.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_tmp))
	MetaProgressScript.set_path_override("")
	UISound.ui_anim_enabled = _anim


func _buy(shop: Node) -> Node:
	shop.call("_on_buy_pressed", "pet", MetaProgressScript.PET_EGG)
	assert(shop.get("_egg_view") == null, "ilk basış yalnız onay ister")
	shop.call("_on_buy_pressed", "pet", MetaProgressScript.PET_EGG)
	return shop.get("_egg_view")


func _run_to(view: Node, t: float) -> void:
	while float(view.get("_t")) < t:
		view.call("_process", 1.0 / 60.0)


func _key(view: Node, code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	view.call("_input", ev)


func test_hatch_plays_then_offers_buttons() -> void:
	var shop: CanvasLayer = _begin(300)
	var view: Node = _buy(shop)
	assert(view != null and MetaProgressScript.shards() == 150, "yumurta alındı, açılış ekranı geldi")
	assert(MetaProgressScript.is_unlocked("pet", str(view.get("pet_key"))), "evcil animasyondan önce kaydedildi")
	assert(not (view.get("ok_button") as Button).is_visible_in_tree(), "düğmeler başta yok")
	(view.get("ok_button") as Button).pressed.emit()
	assert(shop.get("_egg_view") == view, "açılış bitmeden kapanmaz")
	_run_to(view, 1.7)
	assert((view.get("_hole") as Control).visible and not (view.get("_pet") as Node2D).visible, "delik açıldı, evcil henüz yok")
	_run_to(view, float(EggOpenView.DONE_AT))
	assert((view.get("_pet") as Node2D).visible and not (view.get("_egg") as Control).visible, "evcil çıktı")
	assert(bool(view.call("is_ready_to_choose")) and (view.get("ok_button") as Button).is_visible_in_tree(), "düğmeler geldi")
	assert(not (view.get("again_button") as Button).disabled, "ikinci yumurtaya yeter")
	var got: String = str(view.get("pet_key"))
	(view.get("ok_button") as Button).pressed.emit()
	assert(shop.get("_egg_view") == null and str((shop.get("_sel") as Dictionary)["pet"]) == got, "kapanınca çıkan evcil seçili")
	_end(shop)


func test_again_opens_a_different_pet_and_blocks_without_shards() -> void:
	var shop: CanvasLayer = _begin(300)
	var first: Node = _buy(shop)
	var a: String = str(first.get("pet_key"))
	first.call("skip")
	(first.get("again_button") as Button).pressed.emit()
	(first.get("again_button") as Button).pressed.emit()
	var second: Node = shop.get("_egg_view")
	assert(second != first and str(second.get("pet_key")) != a, "yeni yumurtadan başka evcil çıktı")
	assert(MetaProgressScript.shards() == 0, "tek basış tek yumurta: %d" % MetaProgressScript.shards())
	assert((second.get("again_button") as Button).disabled, "kıymık yokken BİR DAHA kapalı")
	_end(shop)


func test_first_press_skips_and_cancel_closes_only_the_egg() -> void:
	var shop: CanvasLayer = _begin(150)
	var view: Node = _buy(shop)
	_key(view, KEY_ESCAPE)
	assert(bool(view.call("is_ready_to_choose")) and shop.get("_egg_view") == view, "ilk tuş yalnız atlar")
	_key(view, KEY_ESCAPE)
	assert(shop.get("_egg_view") == null and not shop.is_queued_for_deletion(), "ikinci Esc yumurtayı kapatır, mağaza açık kalır")
	_end(shop)


func test_every_pet_fits_the_nest_on_desktop_and_phone() -> void:
	for phone: bool in [false, true]:
		for key: String in PetCatalog.playable_keys():
			var view: Node = EggOpenView.new()
			add_child(view)
			view.call("setup", key, 18, 18, 150, "HEPSİ ÇIKTI", phone)
			view.call("skip")
			var count: Label = view.get("count_label")
			assert(count.position.y + count.size.y <= 1080.0, "%s: yazı ekrandan taşıyor (telefon %s): %s" % [key, phone, count.position.y])
			var head: Label = view.get("name_label")
			assert((view.get("_pet") as Node2D).position.y > head.position.y - 200.0, "%s: evcil ekranda" % key)
			view.free()


func test_parts_sheet_covers_every_region() -> void:
	var whole := Rect2(Vector2.ZERO, PARTS.get_size())
	for part: Array in EggOpenView.SHELLS + [EggOpenView.PLATE]:
		assert(whole.encloses(part[0]), "kabuk parçası sayfanın dışında: %s" % part[0])
