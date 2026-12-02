extends SceneTree
## ALTIN BUTON prototip yakalaması (2026-11-25). Oyundaki altın "primary" butonların (PixelBox, bg_color = ACCENT) stilleri geçici
## olarak out/tex/<v>_<durum>.png 9 dilim dokusuyla değişir (oyun kodu değişmez). Önce: python gen_altin_buton.py. Çalıştır: run.ps1
## Çıktı CAP_OUT/<v>_<sahne>.png + durumlar.png (tüm varyantlar x normal/hover/basılı) + rects.json (özet kırpması için).

const DK := preload("res://scripts/menu_dark_kit.gd")
const HT := preload("res://scripts/hud_theme.gd")
const VARIANTS := ["simdi", "a", "b", "c", "d"]
const NAMES := {"simdi": "ŞİMDİ", "a": "A  Kalın Blok", "b": "B  Çerçeveli Levha", "c": "C  Pah Kesik", "d": "D  Kurdele"}

var _out: String = OS.get_environment("CAP_OUT")
var _tex_dir: String = OS.get_environment("CAP_TEX")
var _marj: Dictionary = {}
var _cache: Dictionary = {}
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


func _style(v: String, st: String) -> StyleBoxTexture:
	var key: String = v + "|" + st
	if _cache.has(key):
		return _cache[key]
	var m: Array = _marj[v]["tex"]
	var c: Array = _marj[v]["content"]["pressed" if st == "pressed" else "normal"]
	var s := StyleBoxTexture.new()
	s.texture = ImageTexture.create_from_image(Image.load_from_file(_tex_dir.path_join("%s_%s.png" % [v, st])))
	s.texture_margin_left = m[0] * 3
	s.texture_margin_top = m[1] * 3
	s.texture_margin_right = m[2] * 3
	s.texture_margin_bottom = m[3] * 3
	s.content_margin_left = c[0] * 3
	s.content_margin_top = c[1] * 3
	s.content_margin_right = c[2] * 3
	s.content_margin_bottom = c[3] * 3
	_cache[key] = s
	return s


func _is_gold(b: Button) -> bool:
	if b.has_meta(&"_altin"):
		return true
	var s: StyleBox = b.get_theme_stylebox("normal")
	if s == null:
		return false
	var col: Variant = s.get("bg_color")
	return col is Color and (col as Color).is_equal_approx(HT.ACCENT)


func _skin(b: Button, v: String, force_state: String = "") -> void:
	b.set_meta(&"_altin", true)
	if v == "simdi":
		if force_state != "":
			b.add_theme_stylebox_override("normal", b.get_theme_stylebox(force_state))
		return
	var n: String = force_state if force_state != "" else "normal"
	b.add_theme_stylebox_override("normal", _style(v, n))
	b.add_theme_stylebox_override("disabled", _style(v, n))
	b.add_theme_stylebox_override("hover", _style(v, "hover" if force_state == "" else n))
	b.add_theme_stylebox_override("pressed", _style(v, "pressed"))
	b.add_theme_stylebox_override("hover_pressed", _style(v, "pressed"))


func _gold_buttons(n: Node, acc: Array) -> void:
	if n is Button and _is_gold(n as Button) and (n as Button).is_visible_in_tree():
		acc.append(n)
	for c: Node in n.get_children():
		_gold_buttons(c, acc)


func _apply(v: String, scene: String) -> void:
	var list: Array = []
	_gold_buttons(root, list)
	var best: Rect2 = Rect2()
	for b: Button in list:
		_skin(b, v)
		var r: Rect2 = b.get_global_rect()
		if r.get_area() > best.get_area():
			best = r
	print("ALTIN ", scene, " ", list.size(), " buton, en büyük ", best)
	_rects[scene] = [best.position.x, best.position.y, best.size.x, best.size.y]


func _run() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	_marj = JSON.parse_string(FileAccess.get_file_as_string(_tex_dir.path_join("marj.json")))
	for sc: String in ["room_browser", "character_select"]:
		for v: String in VARIANTS:
			change_scene_to_file("res://scenes/%s.tscn" % sc)
			await _wait(2.5)
			_apply(v, sc)
			await _wait(0.2)
			_apply(v, sc) ## sahne kendi düğmesini yeniden boyadıysa (lobi seçimi başlat düğmesi) tekrar
			await _shot("%s_%s" % [v, sc])
	await _board()
	var f := FileAccess.open(_out.path_join("rects.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(_rects))
	f.close()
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
	for v: String in VARIANTS:
		grid.add_child(DK.lbl(NAMES[v], DK.FS_BODY, DK.C_TEXT))
		for st: String in ["normal", "hover", "pressed"]:
			var b := DK.btn("ODAYI KUR", "primary", DK.FS_TITLE, 72, 380)
			grid.add_child(b)
			_skin(b, v, "" if st == "normal" else st)
		var k := DK.btn("KATIL", "primary", DK.FS_BODY, 56, 170)
		grid.add_child(k)
		_skin(k, v)
	await _wait(0.5)
	_rects["board"] = [box.position.x, box.position.y, box.size.x, box.size.y]
	await _shot("durumlar")
