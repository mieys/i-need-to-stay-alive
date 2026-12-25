extends SceneTree

const DIR := "res://tools/proto_20261224/gorev_penceresi/out/"
const ICONS := ["s1", "t2a", "c4b", "s2b"]
var DK: GDScript
var HT: GDScript
var WF: GDScript
var QP: GDScript
var TV: GDScript
var RY: GDScript
var MU: GDScript
var glow_tex: GradientTexture2D = null


class Tuval extends Control:
	var fn: Callable
	var t: float = 0.0

	func _process(d: float) -> void:
		t += d
		queue_redraw()

	func _draw() -> void:
		fn.call(self)


func _initialize() -> void:
	create_timer(55.0).timeout.connect(func() -> void: quit(3))
	_run.call_deferred()


func wait(n: int) -> void:
	for i in n:
		await process_frame


func txt(par: Control, t: String, at: Vector2, w: float, fs: int, c: Color, al: int = 0, wood: bool = false) -> void:
	var l: Label = DK.lbl(t, fs, c, al)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	if wood:
		WF.apply_label(l, "gold", fs)
	par.add_child(l)
	l.position = at
	l.size.x = w


func canvas(par: Control, r: Rect2, fn: Callable, clip: bool = false) -> Tuval:
	var c := Tuval.new()
	c.fn = fn
	c.position = r.position
	c.size = r.size
	c.clip_contents = clip
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	par.add_child(c)
	return c


func shard(ci: CanvasItem, mid: Vector2, side: float) -> void:
	DK.ShardIcon.paint(ci, (mid - Vector2(side, side) * 0.5).round(), side)


func glow(ci: CanvasItem, mid: Vector2, r: float, c: Color, a: float) -> void:
	if glow_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.42), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0)])
		glow_tex = GradientTexture2D.new()
		glow_tex.gradient = g
		glow_tex.fill = GradientTexture2D.FILL_RADIAL
		glow_tex.fill_from = Vector2(0.5, 0.5)
		glow_tex.fill_to = Vector2(1.0, 0.5)
		glow_tex.width = 256
		glow_tex.height = 256
	ci.draw_texture_rect(glow_tex, Rect2(mid - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(c, minf(a, 1.0)))


func bar(ci: CanvasItem, r: Rect2, f: float) -> void:
	ci.draw_rect(r, HT.OUTLINE)
	ci.draw_rect(r.grow(-3), HT.DOCK_INSET)
	var w: float = floorf((r.size.x - 6) * f / 3.0) * 3.0
	ci.draw_rect(Rect2(r.position + Vector2(3, 3), Vector2(w, r.size.y - 6)), HT.ACCENT)
	ci.draw_rect(Rect2(r.position + Vector2(3, 3), Vector2(w, 3)), HT.ACCENT.lightened(0.3))


func flame(ci: CanvasItem, foot: Vector2, k: float, t: float) -> void:
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	RY.draw_flame(ci, foot / k, HT.SOUL_FLAME, t)
	ci.draw_set_transform(Vector2.ZERO)


func plate(par: Control, r: Rect2) -> void:
	var p: PanelContainer = QP.wood_plate(Vector2.ZERO)
	par.add_child(p)
	p.position = r.position
	p.size = r.size


func build_a(root: Control) -> void:
	plate(root, Rect2(0, 0, 460, 168))
	txt(root, "RUH YOLU", Vector2(21, 12), 250, 40, Color.WHITE, 0, true)
	txt(root, "Ustalık 18", Vector2(230, 17), 209, 24, HT.TEXT, 2)
	canvas(root, Rect2(0, 0, 460, 168), func(c: Tuval) -> void:
		var pts: Array[Vector2] = []
		for i in 10:
			pts.append(Vector2(41 + i * 42, 84 + (6 if i % 2 == 1 else -6)))
		for i in 9:
			for k in 3:
				var q: Vector2 = pts[i].lerp(pts[i + 1], 0.3 + k * 0.2)
				c.draw_rect(Rect2((q / 3.0).floor() * 3.0, Vector2(3, 3)), HT.ACCENT if i < 3 else HT.PLANK_BTN["lip"])
		for i in 10:
			var r := Rect2((pts[i] - Vector2(18, 18)).round(), Vector2(36, 36))
			if i == 3:
				glow(c, pts[i], 33.0 + sin(c.t * 3.0) * 3.0, HT.ACCENT, 0.7)
			RY.Levha.plaque(c, r, HT.ACCENT if i <= 3 else HT.RIM_LO, HT.WIN_PANEL3 if i < 3 else HT.WIN_INSET)
			if i < 3:
				var tex: Texture2D = TV.icon_texture(str(MU.node(ICONS[i])["icon"]))
				if tex != null:
					c.draw_texture_rect(tex, Rect2(r.position + Vector2(6, 6), Vector2(24, 24)), false)
			elif i == 3:
				flame(c, pts[i] + Vector2(0, 14), 1.8, c.t)
			elif i == 9:
				c.modulate = Color.WHITE
				DK.ShardIcon.paint(c, r.position + Vector2(6, 6), 23.0)
			else:
				for y in 4:
					for x in 5:
						if ["01110", "01010", "11111", "11111"][y][x] == "1":
							c.draw_rect(Rect2(r.position + Vector2(11 + x * 3, 12 + y * 3), Vector2(3, 3)), HT.RIM)
		bar(c, Rect2(21, 129, 290, 15), 0.45))
	txt(root, "650 / 1440", Vector2(300, 120), 139, 24, HT.DIM, 2)


func build_b(root: Control) -> void:
	plate(root, Rect2(0, 0, 460, 168))
	var fire: Texture2D = load("res://assets/ui/ana_menu/gece_kamp_atesi.png")
	canvas(root, Rect2(0, 0, 460, 168), func(c: Tuval) -> void:
		glow(c, Vector2(78, 84), 72.0 + sin(c.t * 5.0) * 3.0, HT.SPOT, 1.3))
	canvas(root, Rect2(0, -60, 460, 228), func(c: Tuval) -> void:
		var f: int = int(c.t * 8.3) % 6
		c.draw_texture_rect_region(fire, Rect2(6, 12, 144, 240), Rect2(f * 48, 0, 48, 80))
		var y: float = 66.0 + roundf(sin(c.t * 2.2) * 2.0) * 3.0
		glow(c, Vector2(76, y), 45.0, HT.SOUL, 0.55)
		shard(c, Vector2(76, y), 46.0)
		for i in 7:
			var u: float = fmod(c.t * 0.45 + i * 0.143, 1.0)
			var at := Vector2(76 + sin(i * 2.4 + u * 4.0) * (12 + i * 5), 150 - u * 140)
			c.draw_rect(Rect2((at / 3.0).floor() * 3.0, Vector2(3, 3)), Color(HT.SOUL_FLAME[2], 1.0 - u)))
	txt(root, "RUH YOLU", Vector2(168, 18), 270, 40, Color.WHITE, 0, true)
	txt(root, "Ustalık Seviyesi 18", Vector2(168, 60), 270, 24, HT.TEXT)
	canvas(root, Rect2(0, 0, 460, 168), func(c: Tuval) -> void:
		bar(c, Rect2(168, 93, 270, 18), 0.45))
	txt(root, "Sonraki seviye: 650 / 1440", Vector2(168, 117), 280, 24, HT.DIM)


func build_c(root: Control) -> void:
	var b: PanelContainer = QP._plate(QP.T_BOARD, 42.0, Vector2.ZERO)
	root.add_child(b)
	b.size = Vector2(460, 168)
	var bg: Texture2D = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(DIR + "tex/yol_gece.png")))
	var sf: SpriteFrames = load("res://assets/characters/talha_frames.tres")
	canvas(root, Rect2(21, 21, 418, 120), func(c: Tuval) -> void:
		c.draw_texture_rect(bg, Rect2(-1, 0, 420, 123), false)
		for i in 12:
			c.draw_rect(Rect2(0, i * 3, 418, 3), Color(HT.DEEP, 0.6 * (1.0 - i / 12.0)))
		var star := Vector2(382, 72 + roundf(sin(c.t * 2.2) * 1.5) * 3.0)
		glow(c, star, 66.0, HT.SOUL, 0.55)
		var hx: float = 40.0 + 0.45 * 300.0
		glow(c, Vector2(hx, 88), 60.0, HT.SPOT, 0.6)
		for i in 10:
			var x: float = 24.0 + i * 34.0
			var on: bool = x < hx
			c.draw_rect(Rect2(x, 105, 9, 9), HT.OUTLINE)
			c.draw_rect(Rect2(x + 3, 108, 3, 3), HT.ACCENT if on else HT.RIM)
		var n: int = sf.get_frame_count("walk_right")
		var tx: Texture2D = sf.get_frame_texture("walk_right", int(c.t * 8.0) % n)
		var s: Vector2 = tx.get_size() * 2.0
		c.draw_texture_rect(tx, Rect2(Vector2(hx - s.x * 0.5, 105 - s.y * 0.88).round(), s), false)
		shard(c, star, 46.0)
		for i in 5:
			var u: float = fmod(c.t * 0.3 + i * 0.2, 1.0)
			var at := star + Vector2(-60.0 * u - 14.0, sin(u * 6.0 + i * 2.0) * 16.0)
			c.draw_rect(Rect2((at / 3.0).floor() * 3.0, Vector2(3, 3)), Color(HT.SOUL, sin(u * PI))), true)
	txt(root, "RUH YOLU", Vector2(33, 27), 250, 30, Color.WHITE, 0, true)
	txt(root, "Ustalık 18", Vector2(240, 27), 186, 24, HT.TEXT, 2)


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	DK = load("res://scripts/menu_dark_kit.gd")
	HT = load("res://scripts/hud_theme.gd")
	WF = load("res://scripts/wood_font.gd")
	QP = load("res://scripts/menu_quest_panel.gd")
	TV = load("res://scripts/ruh_tree_view.gd")
	RY = load("res://scripts/ruh_yolu_screen.gd")
	MU = load("res://scripts/meta_upgrades.gd")
	change_scene_to_file("res://scenes/main_menu.tscn")
	await wait(30)
	load("res://scripts/localization.gd").apply("tr")
	current_scene.find_child("QuestPanel", true, false).show_tab(0)
	await wait(40)
	current_scene.find_child("TreeCard", true, false).visible = false
	for n: String in ["a", "b", "c"]:
		var c := Control.new()
		current_scene.add_child(c)
		c.theme = DK.theme()
		c.position = Vector2(1412, 856)
		c.size = Vector2(460, 168)
		call("build_" + n, c)
		await wait(20)
		var img: Image = root.get_texture().get_image()
		img.save_png(ProjectSettings.globalize_path(DIR + "kart_%s.png" % n))
		var k: float = img.get_width() / 1920.0
		for f in 16:
			await create_timer(0.09).timeout
			await process_frame
			root.get_texture().get_image().get_region(Rect2i(Vector2i(Vector2(1392, 780) * k), Vector2i(Vector2(500, 264) * k))).save_png(ProjectSettings.globalize_path(DIR + "kare_%s_%02d.png" % [n, f]))
		c.queue_free()
	print("AK bitti")
	quit()
