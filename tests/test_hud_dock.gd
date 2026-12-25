extends Node

## Alt panel "Şu An+ Sade" (2026-12-22): portre, stat düğmesi, silah / eşya yuvası yok; can ve kalkan evin çubuklarıyla çizilir.

const Hud := preload("res://scripts/hud.gd")
const PixelBar := preload("res://scripts/hud_pixel_bar.gd")
const HouseBar := preload("res://scripts/house_hp_bar.gd")
const Hearts := preload("res://scripts/revive_hearts_hud.gd")


class FakePlayer extends Node2D:
	var mana_shield_on := false


func _make_hud() -> Node:
	var hud: Node = (load("res://scenes/hud.tscn") as PackedScene).instantiate()
	add_child(hud)
	return hud


func _rect(c: Control) -> Rect2:
	return Rect2(c.get_global_position(), c.size * c.get_global_transform().get_scale())


func test_removed_parts_are_gone() -> void:
	var hud: Node = _make_hud()
	for n: String in ["DockLegend", "DockStats", "DockStatsToggle"]:
		assert(hud.get_node_or_null(n) == null, "HUD'da olmamalı: %s" % n)
	for n: String in ["PortraitFrame", "PortraitClip", "LevelBadge"]:
		assert(not (hud.get_node("CharacterCluster/" + n) as CanvasItem).visible, "gizli olmalı: %s" % n)
	hud.free()


func test_everything_sits_inside_the_panel_without_overlap() -> void:
	var hud: Node = _make_hud()
	await get_tree().process_frame
	var panel: Rect2 = _rect(hud.get_node("DockFrame") as Control).grow(UIKit.DOCK_TRAY_GROW)
	assert(panel.size == Hud.DOCK_SIZE, "panel boyu: %s" % panel)
	var parts: Array = []
	for icon: Control in [hud.skill_icon, hud.skill2_icon, hud.skill3_icon, hud.spirit_icon, hud.passive_icon]:
		if icon != null and icon.visible:
			parts.append([icon.name, _rect(icon)])
	parts.append(["Pet", _rect(hud.get_node("DockPet") as Control)])
	for n: String in ["LevelBox", "DockHpBar", "DockShieldBar"]:
		parts.append([n, _rect(hud.get_node("CharacterCluster/" + n) as Control)])
	for i in parts.size():
		var r: Rect2 = parts[i][1]
		assert(panel.grow(-9.0).encloses(r), "%s panelin içinde: %s / %s" % [parts[i][0], r, panel])
		assert(r.position == r.position.round(), "%s tam piksele oturur: %s" % [parts[i][0], r])
		for j in range(i + 1, parts.size()):
			assert(not r.intersects(parts[j][1]), "%s ile %s çakışıyor" % [parts[i][0], parts[j][0]])
	hud.free()


func test_skill_slots_have_key_plates_and_pixel_perfect_icons() -> void:
	var hud: Node = _make_hud()
	await get_tree().process_frame
	for icon: Control in [hud.skill_icon, hud.skill2_icon, hud.skill3_icon]:
		assert(bool(icon.get("slot_mode")) and icon.size == Vector2.ONE * Hud.DOCK_SKILL_PX, "yuva boyu: %s" % icon.size)
		assert(icon.get_global_transform().get_scale() == Vector2.ONE, "ikon ölçeksiz (net piksel)")
		assert(not (icon.get_node("KeyLabel") as CanvasItem).visible, "eski tuş yazısı gizli")
		var plate: Control = icon.get("key_plate")
		assert(plate.visible and str(plate.get("key")) != "", "tuş plakası dolu")
		assert(absf(_rect(plate).get_center().x - _rect(icon).get_center().x) <= 1.0, "plaka ortada")
	var ic: Control = hud.skill_icon
	ic.call("update_state", 0.4, false, 5.0, 0.0)
	assert(bool((ic.get("key_plate") as Control).get("down")), "beklemede plaka basılı")
	ic.call("update_state", 1.0, false, 0.0, 0.0)
	assert(not bool((ic.get("key_plate") as Control).get("down")), "hazırken plaka kalkık")
	ic.call("set_locked_level", 6)
	assert(not (ic.get("key_plate") as Control).visible, "kilitli yetenekte plaka yok")
	hud.free()


func test_slot_icons_are_never_cropped() -> void:
	var skill_icon_script: GDScript = load("res://scripts/skill_icon.gd")
	for c: Array in [[Hud.DOCK_SKILL_PX, 2.0], [Hud.DOCK_SMALL_PX, 1.0]]:
		var inner: Rect2 = Rect2(0.0, 0.0, c[0], c[0]).grow(-6.0)
		for art: float in [32.0, 48.0]:
			var r: Rect2 = skill_icon_script.call("slot_icon_rect", inner, Vector2(art, art), c[1])
			assert(inner.encloses(r), "ikonun tamamı kutunun içinde: %s / %s" % [r, inner])
		var full: Rect2 = skill_icon_script.call("slot_icon_rect", inner, Vector2(48.0, 48.0), c[1])
		assert(full == inner, "48'lik ikon kutuyu doldurur: %s / %s" % [full, inner])


func test_key_hint_setting_hides_the_plates() -> void:
	var hud: Node = _make_hud()
	var old: bool = UISound.key_hints_enabled
	UISound.key_hints_enabled = false
	hud.call("_refresh_key_labels")
	assert((hud.skill_icon.get("key_plate") as Control).self_modulate.a == 0.0, "ipucu kapalıysa plaka görünmez")
	UISound.key_hints_enabled = true
	hud.call("_refresh_key_labels")
	assert((hud.skill_icon.get("key_plate") as Control).self_modulate.a == 1.0, "ipucu açıksa plaka görünür")
	UISound.key_hints_enabled = old
	hud.free()


func test_bars_use_the_house_bar_art() -> void:
	assert(PixelBar.FRAME_TEX == HouseBar.FRAME_TEX and PixelBar.SHIELD_TEX == HouseBar.SHIELD_TEX, "evin çubuk görselleri")
	assert(PixelBar.HP_TEX.resource_path.ends_with("fill_long_hp_green.png") and PixelBar.HEART_ICON.resource_path.ends_with("heart_small_green_100.png"), "oyuncu canı yeşil")
	var hud: Node = _make_hud()
	var hp: Control = hud.get("dock_hp_bar")
	var sh: Control = hud.get("dock_shield_bar")
	assert(not bool(hp.get("shield")) and bool(sh.get("shield")), "can kırmızı, kalkan mavi")
	assert(hp.size.y == 24.0 and sh.size.y == 24.0, "3 kat piksel: 24 px")
	hud.call("update_health", 30.0, 120.0)
	assert(str(hp.get("text")) == "30/120" and is_equal_approx(float(hp.get("ratio")), 0.25), "can değeri")
	hud.free()
	assert(PixelBar.fill_px(126, 0.0) == 0 and PixelBar.fill_px(126, 0.0001) == 1 and PixelBar.fill_px(126, 1.0) == 126, "dolum: boş 0, az can en az 1 piksel, dolu tam")


func test_shield_key_plate_follows_the_toggle() -> void:
	var p := FakePlayer.new()
	var old: String = GameManager.shield_enchant
	GameManager.shield_enchant = ""
	var hud: Node = _make_hud()
	hud.set("player", p)
	var plate: Control = hud.get("dock_shield_key")
	var bar: Control = hud.get("dock_shield_bar")
	hud.call("_refresh_shield_row")
	assert(not plate.visible and bar.size.x == Hud.DOCK_BAR_W and not bool(bar.get("dim")), "kalkan yokken tuş yok, çubuk tam boy")
	GameManager.shield_enchant = "shield_kale"
	hud.call("_refresh_shield_row")
	assert(plate.visible and bool(plate.get("down")) and bool(bar.get("dim")), "kalkan kapalı: plaka basılı, çubuk sönük")
	assert(_rect(bar).end.x < _rect(plate).position.x, "plaka çubuğun ucunu kapatmaz")
	assert(is_equal_approx(_rect(plate).end.x, _rect(hud.get("dock_hp_bar") as Control).end.x), "plaka can çubuğuyla aynı hizada biter")
	assert(bar.tooltip_text.contains("Kale"), "kalkan ipucu: %s" % bar.tooltip_text)
	p.mana_shield_on = true
	hud.call("_refresh_shield_row")
	assert(not bool(plate.get("down")) and not bool(bar.get("dim")), "kalkan açık: plaka kalkık, çubuk parlak")
	GameManager.shield_enchant = old
	hud.free()
	p.free()


func test_level_text_fits_the_box() -> void:
	var hud: Node = _make_hud()
	for lv: int in [1, 42, 128, 999]:
		hud.call("update_level", lv)
		var lbl: Label = hud.get("level_label")
		var w: float = lbl.get_theme_font("font").get_string_size(lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, lbl.get_theme_font_size("font_size")).x
		assert(w <= Hud.DOCK_LEVEL_SIZE.x - 12.0, "seviye %d sığmıyor: %.0f" % [lv, w])
	hud.free()


func test_revive_heart_fill_steps() -> void:
	assert(Hearts.HEART_TEX.size() == 5, "5 dolum karesi")
	assert(Hearts.heart_step(0.0) == 0 and Hearts.heart_step(0.3) == 1 and Hearts.heart_step(0.6) == 2 and Hearts.heart_step(0.99) == 3, "dolmadan tam kalp gösterilmez")


func test_status_row_moves_above_the_evolution_ears() -> void:
	var hud: Node = _make_hud()
	hud.set("_status_lifted", false)
	hud.call("_update_status_bar_layout")
	var bar: Control = hud.get("status_bar")
	var low: float = _rect(bar).end.y
	var top: float = _rect(hud.get_node("DockFrame") as Control).position.y - UIKit.DOCK_TRAY_GROW
	assert(low <= top, "durum satırı panelin üstünde: %s / %s" % [low, top])
	hud.set("_status_lifted", true)
	hud.call("_update_status_bar_layout")
	assert(is_equal_approx(low - _rect(bar).end.y, Hud.DOCK_EAR_LIFT), "evrim oku varken satır yukarı kayar")
	hud.free()


func test_dock_shrinks_to_whole_screen_pixels() -> void:
	assert(is_equal_approx(Hud.dock_scale_for(2560.0 / 1920.0), 0.75), "1440p: 0,75")
	assert(Hud.dock_scale_for(1.0) == 1.0 and Hud.dock_scale_for(2.0) == 1.0, "tam katta küçülmez")
	assert(Hud.dock_scale_for(1366.0 / 1920.0) == 1.0, "küçük ekranda büyütülmez")
	assert(Hud.dock_scale_for(1.6667) == 1.0, "%25'ten fazla küçültmek gerekirse dokunulmaz")


## Can/kalkan ikonları panel ölçeğinden bağımsız, ekran pikseliyle çizilir: panel birimi = ekran pikseli iken de aralarında boşluk kalmalı.
func test_bar_icons_do_not_touch() -> void:
	var gap: float = Hud.DOCK_BAR_STEP + PixelBar.SHIELD_RECT.position.y - PixelBar.HEART_RECT.end.y
	assert(gap >= 6.0, "can ile kalkan ikonu arası: %s" % gap)


func test_dock_bars_scale_with_the_panel() -> void:
	var hud: Node = _make_hud()
	for bar: Control in [hud.dock_hp_bar, hud.dock_shield_bar]:
		assert(bool(bar.get("panel_space")), "alt panel çubuğu panelle ölçeklenir: %s" % bar.name)
	hud.free()
