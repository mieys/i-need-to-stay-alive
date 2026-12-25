extends SceneTree

const T := 3.0
const DIR := "res://tools/proto_20261224/gorev_penceresi/out/"
const INK := Color("#3a2212")
const INK2 := Color("#6e4a2a")
const INK_RED := Color("#8e2a1c")
const Q := [
	{"ad": "USTALIK SINAVI", "is": "Tek koşuda\n12. seviyeye çık", "say": "12 / 12", "f": 1.0, "odul": 15, "hal": 2, "r": "kahraman", "kim": "aldric", "kisi": "Aldric", "soz": "Kılıcın hazır mı?"},
	{"ad": "SÜRÜ AVI", "is": "Toplam 700\nyaratık öldür", "say": "700 / 700", "f": 1.0, "odul": 20, "hal": 1, "r": "goblin", "kim": "oakley", "kisi": "Oakley", "soz": "Ormanı bastılar. Yolu aç."},
	{"ad": "GECEYİ ATLAT", "is": "Tek koşuda\n15 dakika dayan", "say": "9 / 15 dk", "f": 0.6, "odul": 30, "hal": 0, "r": "wendigo", "kim": "lyra", "kisi": "Lyra", "soz": "Karanlıkta bir şey dolaşıyor."},
]
var DK: GDScript
var HT: GDScript
var WF: GDScript
var fix: Array = []


func _initialize() -> void:
	_run.call_deferred()
	create_timer(50.0).timeout.connect(func() -> void: quit(3))


func tex(n: String) -> Texture2D:
	return ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(DIR + "tex/" + n + ".png")))


func pic(par: Control, n: String, at: Vector2, k: float = T) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex(n)
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.size = r.texture.get_size() * k
	r.position = at.round()
	par.add_child(r)
	return r


func rect(par: Control, r: Rect2, c: Color) -> void:
	var n := ColorRect.new()
	n.color = c
	n.position = r.position
	n.size = r.size
	par.add_child(n)


func frame(par: Control, r: Rect2, c: Color, w: float = 3.0) -> void:
	rect(par, Rect2(r.position + Vector2(w, 0), Vector2(r.size.x - 2 * w, w)), c)
	rect(par, Rect2(r.position + Vector2(w, r.size.y - w), Vector2(r.size.x - 2 * w, w)), c)
	rect(par, Rect2(r.position + Vector2(0, w), Vector2(w, r.size.y - 2 * w)), c)
	rect(par, Rect2(r.position + Vector2(r.size.x - w, w), Vector2(w, r.size.y - 2 * w)), c)


func txt(par: Control, t: String, r: Rect2, fs: int, c: Color, al: int = 0, wood: String = "", tight: int = -8) -> Label:
	var l: Label = DK.lbl(t, fs, c, al)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.add_theme_constant_override("line_spacing", tight)
	if wood == "":
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45) if c.v > 0.6 else Color(0, 0, 0, 0))
	else:
		WF.apply_label(l, wood, fs)
	par.add_child(l)
	fix.append([l, r])
	return l


func shard(par: Control, at: Vector2, n: int, c: Color, dim: bool = false) -> void:
	var s: Control = DK.ShardIcon.new(23.0, dim)
	par.add_child(s)
	fix.append([s, Rect2(at, Vector2(23, 23))])
	txt(par, "+%d" % n, Rect2(at + Vector2(28, -5), Vector2(60, 32)), 32, c)


func bar(par: Control, r: Rect2, f: float, fill: Color, back: Color, rim: Color) -> void:
	rect(par, r, back)
	rect(par, Rect2(r.position + Vector2(3, 3), Vector2(floorf((r.size.x - 6) * f / 3.0) * 3.0, r.size.y - 6)), fill)
	frame(par, r, rim)


func gold(par: Control, r: Rect2, t: String, n: int) -> void:
	var b := Panel.new()
	b.add_theme_stylebox_override("panel", DK.sb(HT.ACCENT, HT.ACCENT_DK, 3, 6))
	par.add_child(b)
	fix.append([b, r])
	var l := txt(par, t, Rect2(r.position + Vector2(12, -3), Vector2(r.size.x - 24, r.size.y)), 32, HT.ACCENT_TEXT)
	if n > 0:
		shard(par, Vector2(r.end.x - 74, r.position.y + (r.size.y - 23) * 0.5 - 1), n, HT.ACCENT_TEXT)
	else:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func head(root: Control, w: float, n: String) -> float:
	for x: float in [48.0, w - 48.0 - 24.0]:
		pic(root, "zincir", Vector2(x, -39))
		pic(root, "zincir", Vector2(x, 60))
	pic(root, "tahta_" + n, Vector2(0, 27))
	txt(root, "GÖREV PANOSU", Rect2(24, 27, w - 48, 62), 30, Color.WHITE, 0, "gold")
	txt(root, "14 sa 57 dk", Rect2(24, 24, w - 48, 62), 32, HT.DIM, 2)
	return 111.0


func tabs(root: Control, r: Rect2) -> void:
	var tw: float = floorf((r.size.x - 12) / 3.0)
	for i in 3:
		var b: Button = DK.btn(["GÜNLÜK", "HAFTALIK", "HARİTA"][i], "tile_on" if i == 0 else "tile", 32, r.size.y)
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		root.add_child(b)
		fix.append([b, Rect2(r.position + Vector2(i * (tw + 6), 0), Vector2(tw, r.size.y))])


func build_a() -> Control:
	var root := Control.new()
	var w := 156 * T
	var y: float = head(root, w, "a")
	pic(root, "pano_a", Vector2(0, y))
	tabs(root, Rect2(27, y + 27, w - 54, 45))
	for i in 3:
		var q: Dictionary = Q[i]
		var p := Control.new()
		p.position = Vector2(27, y + 81 + i * 135)
		root.add_child(p)
		var done: bool = q["hal"] == 2
		pic(p, "kagit_a%d" % i, Vector2.ZERO)
		var r := pic(p, "r_" + str(q["r"]), Vector2.ZERO)
		var clip := Control.new()
		clip.clip_contents = true
		clip.position = Vector2(12, 15)
		clip.size = Vector2(90, 96)
		p.add_child(clip)
		rect(clip, Rect2(0, 0, 90, 96), Color("#c5a676"))
		r.reparent(clip, false)
		r.position = Vector2(roundf((90 - r.size.x) / 2.0), 9 if r.size.y > 87 else 93 - r.size.y)
		frame(p, Rect2(12, 15, 90, 96), INK2)
		txt(p, q["ad"], Rect2(114, 9, 290, 30), 30, Color.WHITE, 0, "dark")
		txt(p, str(q["is"]).replace("\n", " "), Rect2(111, 39, 290, 32), 32, INK)
		if q["hal"] == 1:
			gold(p, Rect2(114, 75, 270, 42), "ÖDÜLÜ AL", q["odul"])
		elif done:
			txt(p, "Tamamlandı", Rect2(114, 76, 200, 32), 32, INK_RED)
		else:
			bar(p, Rect2(114, 84, 84, 18), q["f"], INK_RED, Color("#b8986a"), INK2)
			txt(p, q["say"], Rect2(206, 76, 100, 32), 32, INK2)
			shard(p, Vector2(324, 80), q["odul"], INK)
		if done:
			for c: Node in p.get_children():
				(c as CanvasItem).modulate = Color(0.8, 0.78, 0.76)
			pic(p, "muhur", Vector2(342, 66))
		rect(p, Rect2(201, 0, 9, 9), Color("#1a120d"))
		rect(p, Rect2(204, 0, 3, 3), Color("#cfc2ac"))
		rect(p, Rect2(201, 3, 6, 3), Color("#a89a86"))
	root.size = Vector2(w, y + 170 * T)
	return root


func build_b() -> Control:
	var root := Control.new()
	var w := 222 * T
	var y: float = head(root, w, "b")
	pic(root, "pano_b", Vector2(0, y))
	tabs(root, Rect2(27, y + 27, w - 54, 45))
	for i in 3:
		var q: Dictionary = Q[i]
		var p := Control.new()
		p.position = Vector2(27 + i * 207 - (i * 3), y + 78)
		root.add_child(p)
		var done: bool = q["hal"] == 2
		pic(p, "kagit_b%d" % i, Vector2(0, 0), T)
		txt(p, q["ad"], Rect2(0, 12, 192, 30), 30, Color.WHITE, 1, "dark")
		var clip := Control.new()
		clip.clip_contents = true
		clip.position = Vector2(18, 48)
		clip.size = Vector2(156, 114)
		p.add_child(clip)
		rect(clip, Rect2(0, 0, 156, 114), Color("#cdb07f"))
		var r := pic(clip, "s_" + str(q["r"]), Vector2.ZERO)
		r.position = Vector2(roundf((156 - r.size.x) / 2.0), 9 if r.size.y > 105 else 108 - r.size.y)
		if q["r"] == "goblin":
			r.position.x = 48
			for dx: float in [-9.0, 99.0]:
				var g := pic(clip, "s_goblin", Vector2(dx, 21))
				g.modulate = Color(1, 1, 1, 0.55)
				clip.move_child(g, 1)
		frame(p, Rect2(18, 48, 156, 114), INK)
		txt(p, q["is"], Rect2(0, 168, 192, 60), 32, INK, 1)
		if q["hal"] == 1:
			gold(p, Rect2(15, 252, 162, 45), "AL", 0)
			shard(p, Vector2(60, 224), q["odul"], INK)
		elif done:
			txt(p, "Tamamlandı", Rect2(0, 270, 192, 32), 32, INK_RED, 1)
			for c: Node in p.get_children():
				(c as CanvasItem).modulate = Color(0.8, 0.78, 0.76)
			pic(p, "muhur", Vector2(75, 229))
		else:
			shard(p, Vector2(60, 232), q["odul"], INK)
			bar(p, Rect2(24, 261, 144, 15), q["f"], INK_RED, Color("#b8986a"), INK2)
			txt(p, q["say"], Rect2(0, 274, 192, 32), 32, INK2, 1)
		rect(p, Rect2(93, 0, 9, 9), Color("#1a120d"))
		rect(p, Rect2(96, 0, 3, 3), Color("#cfc2ac"))
	root.size = Vector2(w, y + 132 * T)
	return root


func build_c() -> Control:
	var root := Control.new()
	var w := 468.0
	var h := 627.0
	var bg: PanelContainer = DK.box(Color(HT.WIN_PANEL, 0.95), HT.WIN_LINE_HI, 15.0)
	root.add_child(bg)
	bg.position = Vector2(0, 56)
	bg.size = Vector2(w, h)
	txt(root, "KAMPIN İSTEKLERİ", Rect2(18, 68, 300, 32), 30, Color.WHITE, 0, "gold")
	txt(root, "14 sa 57 dk", Rect2(18, 66, w - 36, 32), 32, HT.DIM, 2)
	tabs(root, Rect2(15, 110, w - 30, 45))
	for i in 3:
		var q: Dictionary = Q[i]
		var p: Control = DK.box(HT.WIN_INSET if q["hal"] == 2 else (HT.WIN_PANEL3 if q["hal"] == 1 else HT.WIN_PANEL2), HT.ACCENT if q["hal"] == 1 else HT.WIN_LINE, 0.0)
		root.add_child(p)
		p.position = Vector2(15, 164 + i * 138)
		p.size = Vector2(w - 30, 132)
		var o := Control.new()
		root.add_child(o)
		o.position = p.position
		rect(o, Rect2(12, 12, 84, 84), HT.DOCK_INSET)
		var clip := Control.new()
		clip.clip_contents = true
		clip.position = Vector2(12, 12)
		clip.size = Vector2(84, 84)
		o.add_child(clip)
		var f := pic(clip, "k_" + str(q["kim"]), Vector2.ZERO, 4.0)
		f.position = Vector2(roundf((84 - f.size.x) / 2.0), 6)
		frame(o, Rect2(12, 12, 84, 84), HT.WIN_LINE_HI)
		txt(o, q["kisi"], Rect2(6, 96, 96, 30), 32, HT.ACCENT, 1)
		txt(o, "\"%s\"" % q["soz"], Rect2(108, 8, 322, 32), 32, HT.DIM)
		txt(o, str(q["is"]).replace("\n", " "), Rect2(108, 40, 322, 32), 32, HT.TEXT)
		if q["hal"] == 1:
			gold(o, Rect2(108, 78, 318, 42), "ÖDÜLÜ AL", q["odul"])
		elif q["hal"] == 2:
			var g: Control = DK.glyph(DK.G_CHECK, HT.GOOD, 3)
			o.add_child(g)
			fix.append([g, Rect2(108, 90, 21, 18)])
			txt(o, "Teşekkürler!", Rect2(138, 82, 200, 32), 32, HT.GOOD)
			shard(o, Vector2(356, 87), q["odul"], HT.DIM, true)
		else:
			bar(o, Rect2(108, 90, 138, 18), q["f"], HT.ACCENT, HT.OUTLINE, HT.WIN_LINE_HI)
			txt(o, q["say"], Rect2(254, 82, 100, 32), 32, HT.DIM)
			shard(o, Vector2(356, 87), q["odul"], HT.PRICE)
	var y := 164 + 3 * 138 + 6.0
	rect(root, Rect2(21, y, w - 42, 3), HT.WIN_LINE)
	bar(root, Rect2(18, y + 33, 330, 21), 2.0 / 3.0, HT.ACCENT, HT.OUTLINE, HT.WIN_LINE_HI)
	for k in [1, 2]:
		rect(root, Rect2(18 + k * 110, y + 33, 3, 21), HT.WIN_LINE_HI)
	pic(root, "sandik", Vector2(372, y + 12))
	root.size = Vector2(w, h + 56)
	return root


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	DK = load("res://scripts/menu_dark_kit.gd")
	HT = load("res://scripts/hud_theme.gd")
	WF = load("res://scripts/wood_font.gd")
	for n: String in ["simdi", "a", "b", "c"]:
		change_scene_to_file("res://scenes/main_menu.tscn")
		for i in 20:
			await process_frame
		TranslationServer.set_locale("tr")
		var old: Control = current_scene.find_child("QuestPanel", true, false) as Control
		if n != "simdi":
			var par: Control = old.get_parent() as Control
			old.visible = false
			var c: Control = call("build_" + n)
			c.theme = DK.theme()
			par.add_child(c)
			c.position = Vector2(1920 - 48 - c.size.x, 0)
			for k in 3:
				await process_frame
			for f: Array in fix:
				(f[0] as Control).position = (f[1] as Rect2).position
				(f[0] as Control).size = (f[1] as Rect2).size
				if (f[0] as Control).size.x > (f[1] as Rect2).size.x + 1.0:
					print("AK tasma ", n, " ", f[0].get("text"), " ", (f[0] as Control).size, " > ", (f[1] as Rect2).size)
			fix.clear()
		else:
			old.call("show_tab", 0)
		for i in 40:
			await process_frame
		var img: Image = root.get_texture().get_image()
		img.save_png(ProjectSettings.globalize_path(DIR + "tam_%s.png" % n))
	quit()
