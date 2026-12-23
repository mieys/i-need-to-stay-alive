extends Node

## Sandık ödül görünümü (2026-12-23 "Sandık Ağzı"): HER eşyada statlar solda, pasif sağda; hiçbir yazı eşyanın, düğmelerin ya da ekranın
## üstüne taşmaz. Önce altın saçılır, sonra eşya çıkar; animasyon sırasında ilk basış yalnız sona atlar, seçim yapmaz.

const ChestMenuScene: PackedScene = preload("res://scenes/chest_menu.tscn")
const Loc := preload("res://scripts/localization.gd")
const ItemStatArt := preload("res://scripts/item_stat_art.gd")

const SCREEN := Rect2(0, 0, 1920, 1080)
const ITEM := Rect2(852, 242, 216, 216)
const MISSION_X := 1527.0


func _menu(phone: bool = false, gold: int = 0) -> CanvasLayer:
	var menu: CanvasLayer = ChestMenuScene.instantiate()
	add_child(menu)
	menu._phone = phone
	menu._chest_gold = gold
	menu._chest_gold_released = true
	return menu


func _check(menu: CanvasLayer, key: String, phone: bool) -> void:
	var v: Control = menu._build_view({"type": "item", "key": key})
	v.skip()
	var tag: String = "%s %s%s" % [Loc.current(), key, " (telefon)" if phone else ""]
	var al: Rect2 = Rect2(v.al_button.position, v.al_button.size)
	var sat: Rect2 = Rect2(v.sat_button.position, v.sat_button.size)
	assert(not al.intersects(sat) and SCREEN.encloses(al) and SCREEN.encloses(sat), "düğmeler ekranda ve ayrı: %s" % tag)
	assert(v.stat_rows.size() == ItemStatArt.rows(key).size(), "stat satırı sayısı: %s" % tag)
	for g: Control in v.stat_rows + [v.passive_box]:
		for c: Control in g.get_children():
			var r := Rect2(g.position + c.position, c.size)
			assert(SCREEN.encloses(r), "yazı ekrandan taşıyor %s: %s" % [tag, r])
			assert(not r.intersects(ITEM), "yazı eşyanın üstünde %s: %s" % [tag, r])
			assert(not r.intersects(al) and not r.intersects(sat), "yazı düğmenin üstünde %s: %s" % [tag, r])
			if g == v.passive_box:
				assert(r.end.x <= MISSION_X, "pasif sağdaki görev panelinin altına giriyor %s: %s" % [tag, r])
	v.free()


func test_every_item_fits_on_desktop_and_phone() -> void:
	for lang: String in Loc.codes():
		Loc.apply(lang)
		for phone: bool in [false, true]:
			var menu: CanvasLayer = _menu(phone)
			for key: String in Items.KEYS:
				if Items.kademe(key) <= Items.KADEME_EPIK:
					_check(menu, key, phone)
			menu.free()
	Loc.apply("tr")


func test_every_stat_has_an_icon_and_a_color() -> void:
	for s: String in Items.STAT_LABELS:
		assert(ItemStatArt.ICONS.has(s) and ResourceLoader.exists(ItemStatArt.ICONS[s]), "ikon yok: %s" % s)
		assert(ItemStatArt.INK_KEY.has(s), "renk yok: %s" % s)


func test_gold_scatters_first_then_the_item_comes_out() -> void:
	var menu: CanvasLayer = _menu(false, 156)
	var v: Control = menu._build_view({"type": "item", "key": "kemik_kolye"}, menu.CHEST_GOLD_CARD_DELAY)
	var landed: Array = [0]
	v.landed.connect(func() -> void: landed[0] += 1)
	v._t = 0.9
	v._apply()
	assert(v.gold_row.modulate.a == 1.0 and not v._item.visible, "altın sayılırken eşya henüz yok")
	assert(not v.al_button.is_visible_in_tree() and not v.is_ready_to_choose(), "seçim düğmeleri henüz yok")
	v._t = 1.6
	v._apply()
	assert(v._item.visible and landed[0] == 1, "altından sonra eşya çıkar ve oturur")
	v._t = 3.0
	v._apply()
	assert(v.al_button.is_visible_in_tree() and v.is_ready_to_choose() and landed[0] == 1, "sonunda düğmeler gelir")
	assert(v._gold_label.text == "+156", "altın miktarı sonunda tam yazar: %s" % v._gold_label.text)
	menu.free()


func test_first_press_only_skips_to_the_end() -> void:
	var menu: CanvasLayer = _menu(false, 156)
	menu._view = menu._build_view({"type": "item", "key": "kemik_kolye"}, 1.0)
	var key := InputEventKey.new()
	key.keycode = KEY_2
	key.pressed = true
	menu._unhandled_input(key)
	assert(not menu._has_chosen, "animasyon sürerken 2 tuşu satmaz")
	menu._view._input(key)
	assert(menu._view.is_ready_to_choose() and not menu._has_chosen, "ilk basış yalnız sona atlar")
	menu.free()


func test_elite_chest_without_gold_shows_no_gold_row() -> void:
	var menu: CanvasLayer = _menu()
	var v: Control = menu._build_view({"type": "item", "key": "kemik_kolye"})
	assert(v.gold_row == null, "altın vermeyen sandıkta altın satırı yok")
	menu.free()
