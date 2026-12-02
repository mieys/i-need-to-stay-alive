extends SceneTree
## ALTIN BUTON 2. tur yakalaması (2026-11-25): oyundaki altın "primary" butonlar (PixelBox, bg_color = ACCENT) geçici olarak
## out/tema/<v>_<durum>_<W>x<H>.png dokularıyla boyanır (her boy ayrı çizim; gen_tema_buton.py). Oyun kodu değişmez.
## CAP_MODE=sizes -> sahnelerdeki altın buton boylarını out/tema/sizes.json'a yazar. CAP_MODE=shots -> ekran + durum tablosu.
## Çalıştır: run_tema.ps1

const DK := preload("res://scripts/menu_dark_kit.gd")
const HT := preload("res://scripts/hud_theme.gd")
const VARIANTS := ["simdi", "e", "f", "g", "h"]
const NAMES := {"simdi": "ŞİMDİ", "e": "E  Kütük", "f": "F  Tahta Tabela", "g": "G  Kor", "h": "H  Yosunlu Taş"}
const BOARD_SIZES := [Vector2(380, 72), Vector2(170, 56)]

var _out: String = OS.get_environment("CAP_OUT")
var _dir: String = OS.get_environment("CAP_TEX")
var _mode: String = OS.get_environment("CAP_MODE")
var _meta: Dictionary = {}
var _sizes: Dictionary = {}
var _rects: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(_out.path_join(name + ".png"))
	print("SHOT ", name, " ", img.get_size())


func _is_gold(b: Button) -> bool:
	if b.has_meta(&"_altin"):
		return true
	var s: StyleBox = b.get_theme_stylebox("normal")
	if s == null:
		return false
	var col: Variant = s.get("bg_color")
	return col is Color and (col as Color).is_equal_approx(HT.ACCENT)


func _gold_buttons(n: Node, acc: Array) -> void:
	if n is Button and _is_gold(n as Button) and (n as Button).is_visible_in_tree():
		acc.append(n)
	for c: Node in n.get_children():
		_gold_buttons(c, acc)


func _tex_style(v: String, st: String, sz: Vector2i, base_cm: Array) -> StyleBoxTexture:
	var path: String = _dir.path_join("%s_%s_%dx%d.png" % [v, st, sz.x, sz.y])
	if not FileAccess.file_exists(path):
		print("EKSIK ", path)
		return null
	var img := Image.load_from_file(path)
	var tw: int = img.get_width()
	var th: int = img.get_height()
	var s := StyleBoxTexture.new()
	s.texture = ImageTexture.create_from_image(img)
	## Boy 3'ün katı değilse artan 0-2 px tek orta sanat satırına/sütununa gider (çizim neredeyse 1:1).
	s.texture_margin_left = (tw / 3 / 2) * 3
	s.texture_margin_right = tw - s.texture_margin_left - 3
	s.texture_margin_top = (th / 3 / 2) * 3
	s.texture_margin_bottom = th - s.texture_margin_top - 3
	## İçerik payı: dikey toplam bugünkü kutununki kadar kalır (buton BÜYÜMESİN), yazı yalnız kayar (istenen üst/alt farkının yarısı).
	var c: Array = _meta["content"].get("%s|%dx%d" % [v, sz.x, sz.y], [6, 2, 6, 3])
	var dy: int = 1 if st == "pressed" else 0
	var total: float = base_cm[1] + base_cm[3]
	var shift: float = (float(c[1] - c[3]) * 3.0) / 2.0 + dy * 3.0
	s.content_margin_left = c[0] * 3
	s.content_margin_right = c[2] * 3
	s.content_margin_top = clampf(total / 2.0 + shift, 0.0, total)
	s.content_margin_bottom = total - s.content_margin_top
	return s


func _skin(b: Button, v: String, force_state: String = "") -> void:
	b.set_meta(&"_altin", true)
	if v == "simdi":
		if force_state != "":
			b.add_theme_stylebox_override("normal", b.get_theme_stylebox(force_state))
		return
	## İlk boyamada boy + bugünkü içerik payı saklanır (yeniden boyamada butonun kendi değeri kullanılır).
	if not b.has_meta(&"_sz"):
		var o: StyleBox = b.get_theme_stylebox("normal")
		b.set_meta(&"_sz", Vector2i(roundi(b.size.x), roundi(b.size.y)))
		b.set_meta(&"_cm", [o.get_margin(SIDE_LEFT), o.get_margin(SIDE_TOP), o.get_margin(SIDE_RIGHT), o.get_margin(SIDE_BOTTOM)])
	var sz: Vector2i = b.get_meta(&"_sz")
	var cm: Array = b.get_meta(&"_cm")
	var n: String = force_state if force_state != "" else "normal"
	var sn := _tex_style(v, n, sz, cm)
	if sn == null:
		return
	b.add_theme_stylebox_override("normal", sn)
	b.add_theme_stylebox_override("disabled", sn)
	b.add_theme_stylebox_override("hover", _tex_style(v, "hover" if force_state == "" else n, sz, cm))
	b.add_theme_stylebox_override("pressed", _tex_style(v, "pressed", sz, cm))
	b.add_theme_stylebox_override("hover_pressed", _tex_style(v, "pressed", sz, cm))
	var tc: Array = _meta["text"][v]
	var c0 := Color("#" + str(tc[0]))
	var c1 := Color("#" + str(tc[1]))
	if force_state == "hover":
		c0 = c1
	for fc: String in ["font_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(fc, c0)
	b.add_theme_color_override("font_hover_color", c1)


func _apply(v: String, scene: String) -> void:
	var list: Array = []
	_gold_buttons(root, list)
	var best := Rect2()
	for b: Button in list:
		_sizes["%dx%d" % [roundi(b.size.x), roundi(b.size.y)]] = [roundi(b.size.x), roundi(b.size.y)]
		if _mode != "sizes":
			_skin(b, v)
		var r: Rect2 = b.get_global_rect()
		if r.get_area() > best.get_area():
			best = r
	_rects[scene] = [best.position.x, best.position.y, best.size.x, best.size.y]


func _run() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	if _mode != "sizes":
		_meta = JSON.parse_string(FileAccess.get_file_as_string(_dir.path_join("meta.json")))
	var variants: Array = ["simdi"] if _mode == "sizes" else VARIANTS
	for sc: String in ["room_browser", "character_select"]:
		for v: String in variants:
			change_scene_to_file("res://scenes/%s.tscn" % sc)
			await _wait(2.5)
			_apply(v, sc)
			await _wait(0.2)
			_apply(v, sc) ## sahne kendi düğmesini yeniden boyadıysa (lobi seçimi başlat düğmesi) tekrar
			if _mode != "sizes":
				await _shot("t_%s_%s" % [v, sc])
	if _mode == "sizes":
		for s: Vector2 in BOARD_SIZES:
			_sizes["%dx%d" % [int(s.x), int(s.y)]] = [int(s.x), int(s.y)]
		var f := FileAccess.open(_dir.path_join("sizes.json"), FileAccess.WRITE)
		f.store_string(JSON.stringify(_sizes.values()))
		f.close()
		print("SIZES ", _sizes.keys())
		quit(0)
		return
	await _board()
	var f2 := FileAccess.open(_out.path_join("t_rects.json"), FileAccess.WRITE)
	f2.store_string(JSON.stringify(_rects))
	f2.close()
	quit(0)


## Tüm varyantlar x durumlar tek tabloda (gerçek font, gerçek panel dokusu).
func _board() -> void:
	if current_scene != null:
		current_scene.queue_free()
	await _wait(0.3)
	var top := Control.new()
	top.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(top)
	var bg := ColorRect.new()
	bg.color = HT.WIN_INSET
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	top.add_child(bg)
	var box := DK.box(DK.C_PANEL, DK.C_LINE, 24)
	box.position = Vector2(40, 40)
	top.add_child(box)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 22)
	box.add_child(grid)
	for t: String in ["", "normal", "üstüne gelince", "basılı", "küçük (56 px)"]:
		grid.add_child(DK.lbl(t, DK.FS_BODY, DK.C_DIM))
	var pending: Array = []
	for v: String in VARIANTS:
		grid.add_child(DK.lbl(NAMES[v], DK.FS_BODY, DK.C_TEXT))
		for st: String in ["normal", "hover", "pressed"]:
			var b := DK.btn("ODAYI KUR", "primary", DK.FS_TITLE, 72, 380)
			grid.add_child(b)
			pending.append([b, v, "" if st == "normal" else st])
		var k := DK.btn("KATIL", "primary", DK.FS_BODY, 56, 170)
		k.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(k)
		pending.append([k, v, ""])
	await _wait(0.3) ## boylar yerleşsin (doku boya göre seçilir)
	for p: Array in pending:
		_skin(p[0], p[1], p[2])
	await _wait(0.4)
	_rects["board"] = [box.position.x, box.position.y, box.size.x, box.size.y]
	await _shot("t_durumlar")
