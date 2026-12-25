extends Node

## Kullanıcı isteği doğrulaması: "assets/ui/new shop design içindeki Button
## resmini oyunumdaki tüm butonlarla değiştir, boyutlarını bu resmi
## bozmayacak şekilde ayarla... dükkan kategori butonları veya aşırı dar
## olan butonlar için mini button dosyasını kullan." Bu test, DAHA ÖNCE
## UISound.apply_wood_buttons/ShopPanel._apply_wood_button_style'ın HİÇ
## ulaşmadığı panelleri (weapon_select_screen, party_panel,
## main.gd ölüm ekranı) ve global tema güvenlik ağını (theme.tres) kontrol
## eder.

## Kullanıcı isteği (2026-09-21): butonlar piksel UI kitine (assets/ui/kit, scripts/ui_kit.gd) taşındı - eski Button.png/mini button.png yerine.
## 2026-09-24: oyun içi kit assets/ui/game'e taşındı (menülerle aynı bej/ahşap dil) - "wood" varyantı artık "tan" dokusu.
const ButtonPngPath := "res://assets/ui/game/btn_tan_normal.png"
const MiniButtonPngPath := "res://assets/ui/game/btn_mini_tan_normal.png"


func _style_texture_path(btn: Button, style_name: String) -> String:
	var sb: StyleBoxTexture = btn.get_theme_stylebox(style_name) as StyleBoxTexture
	if sb == null or sb.texture == null:
		return ""
	return sb.texture.resource_path


func test_theme_default_uses_new_button_texture() -> void:
	var theme_res: Theme = load("res://assets/fonts/theme.tres")
	var sb: StyleBoxTexture = theme_res.get_stylebox("normal", "Button") as StyleBoxTexture
	assert(sb != null, "Theme Button/normal StyleBoxTexture olmali")
	assert(sb.texture.resource_path == ButtonPngPath,
		"theme.tres hala eski dokuyu kullaniyor: %s" % sb.texture.resource_path)
	assert(not (sb.texture_margin_left < 0.01),
		"texture_margin ayarlanmamis olabilir")


func _find_buttons_recursive(node: Node, out: Array) -> void:
	if node is Button:
		out.append(node)
	for c in node.get_children():
		_find_buttons_recursive(c, out)


## (2026-10-17, madde 234) duraklatma menüsü + tuş atama penceresi testleri kaldırıldı: ESC menüsü ve ayarlar artık ana menünün
## "Ateş Işığı" dilinde (kutusuz, ahşap düğme dokusu yok - fire_menu_kit.gd), keybind_menu.gd silindi (TUŞLAR = settings_screen.gd).
## Yeni ekranların testleri: tests/test_settings_screen.gd.


## (2026-10-03) weapon_select_screen.gd testi kaldırıldı: oyun başındaki silah seçim ekranı silindi (silah artık karakter
## seçiminde - bkz. scripts/weapon_catalog.gd, lobby_select_desktop.gd).


func test_party_panel_gift_buttons_and_dynamic_gold_button() -> void:
	var script: GDScript = load("res://scripts/party_panel.gd")
	var pp: Control = Control.new()
	pp.set_script(script)
	add_child(pp)
	pp._ready()
	## 2026-09-27 ("grup arayüzü diğer panellere benzemeli"): grup paneli ve açılır pencereleri HUD'un geri kalanı gibi
	## küçük ahşap (kit dokulu) butonlar kullanır - eski sade "hud_flat" (StyleBoxFlat) butonlara geri dönülmemeli.
	var cancel_btn: Button = null
	var gift_popup: Control = pp.get_node("GiftPopup")
	for vbox in gift_popup.get_children():
		for child in vbox.get_children():
			if child is Button and child.text == "İptal":
				cancel_btn = child
	assert(cancel_btn != null, "Iptal butonu bulunamadi")
	var cancel_sb: StyleBox = cancel_btn.get_theme_stylebox("normal")
	if cancel_sb.get_script() == preload("res://scripts/grain_box.gd"): ## madde 1051: plaka damar sargısı (GrainBox)
		cancel_sb = cancel_sb.get("inner")
	assert(cancel_sb is StyleBoxTexture, "Iptal butonu ahsap (kit dokulu) stilde olmali")

	var row: RefCounted = pp.call("_create_row", 12345)
	var gold_btn: Button = row.gold_button
	assert(gold_btn != null, "gold_button olusmamis")
	## madde 483: masaüstünde altın düğmesi paneldeki yuva dilinde (koyu kuyu + yuva çerçevesi), telefonda ahşap kit dokusu
	if load("res://scripts/mobile_ui.gd").enabled:
		assert(gold_btn.get_theme_stylebox("normal") is StyleBoxTexture, "gold_button ahsap (kit dokulu) stilde olmali")
	else:
		var gs: StyleBoxFlat = gold_btn.get_theme_stylebox("normal") as StyleBoxFlat
		assert(gs != null and gs.bg_color == load("res://scripts/hud_theme.gd").DOCK_INSET, "gold_button koyu yuva olmali")
	pp.queue_free()
