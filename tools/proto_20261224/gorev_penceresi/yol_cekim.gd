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


const YOL := [Vector2(746, 402), Vector2(738, 374), Vector2(711, 353), Vector2(683, 343), Vector2(655, 326), Vector2(637, 306), Vector2(616, 288), Vector2(598, 268), Vector2(583, 246), Vector2(574, 226)]


func fr(ci: CanvasItem, tex: Texture2D, w: float, i: int, foot: Vector2, k: float, m: Color = Color.WHITE) -> void:
	var h: float = tex.get_height()
	ci.draw_texture_rect_region(tex, Rect2((foot - Vector2(w * 0.5, h) * k).round(), Vector2(w, h) * k), Rect2(i * w, 0, w, h), m)


func build_a(root: Control) -> void:
	var fl: Texture2D = load("res://assets/fx/gorev/fener.png")
	var st: Texture2D = load("res://assets/shaman/rune_stone/e_tas.png")
	canvas(root, Rect2(0, 0, 1920, 1080), func(c: Tuval) -> void:
		for i in range(9, -1, -1):
			var p: Vector2 = YOL[i] * 2.5
			if i < 3:
				glow(c, p - Vector2(0, 18), 78.0 + sin(c.t * 3.0 + i) * 4.0, Color("4fc3e8"), 0.55)
				fr(c, fl, 20.0, (int(c.t * 9.0) + i * 2) % 6, p + Vector2(0, 14), 2.5)
			else:
				c.draw_texture_rect(st, Rect2((p - Vector2(20, 24)).round(), Vector2(40, 40)), false, Color(0.62, 0.66, 0.8) if i > 3 else Color.WHITE)
				if i == 3:
					var y: float = p.y - 54.0 + roundf(sin(c.t * 2.4) * 2.0) * 2.5
					glow(c, Vector2(p.x, y), 84.0, HT.SOUL, 0.7)
					shard(c, Vector2(p.x, y), 46.0))
	txt(root, "RUH YOLU", Vector2(1500, 930), 280, 48, Color.WHITE, 0, true)
	txt(root, "Ustalık Seviyesi 18", Vector2(1500, 984), 280, 24, HT.DIM)


func build_b(root: Control) -> void:
	canvas(root, Rect2(0, 0, 1920, 1080), func(c: Tuval) -> void:
		var y: float = 946.0 + roundf(sin(c.t * 2.2) * 2.0) * 3.0
		glow(c, Vector2(1536, y), 96.0 + sin(c.t * 2.2) * 5.0, HT.SOUL, 0.6)
		shard(c, Vector2(1536, y), 69.0)
		for i in 6:
			var u: float = fmod(c.t * 0.35 + i * 0.167, 1.0)
			var at := Vector2(1536 + sin(i * 2.4 + u * 3.0) * (14 + i * 6), 990 - u * 120)
			c.draw_rect(Rect2((at / 3.0).floor() * 3.0, Vector2(3, 3)), Color(HT.SOUL, sin(u * PI))))
	txt(root, "RUH YOLU", Vector2(1596, 906), 300, 48, Color.WHITE, 0, true)
	txt(root, "3 sıra seçili · seviye 18", Vector2(1596, 960), 300, 24, HT.DIM)


func build_c(root: Control) -> void:
	var hy: Texture2D = load("res://assets/map/kale_sus/alevli_heykel.png")
	canvas(root, Rect2(0, 0, 1920, 1080), func(c: Tuval) -> void:
		var foot := Vector2(1800, 990)
		glow(c, foot - Vector2(0, 150), 190.0 + sin(c.t * 3.0) * 6.0, Color("3fd8b8"), 0.42)
		c.draw_set_transform(foot - Vector2(0, 8), 0.0, Vector2(1.0, 0.36))
		glow(c, Vector2.ZERO, 66.0, Color.BLACK, 0.85)
		c.draw_set_transform(Vector2.ZERO)
		fr(c, hy, 72.0, int(c.t * 8.0) % 6, foot, 3.0)
		var y: float = foot.y - 226.0 + roundf(sin(c.t * 2.2) * 2.0) * 3.0
		glow(c, Vector2(1800, y), 72.0, HT.SOUL, 0.65)
		shard(c, Vector2(1800, y), 46.0))
	txt(root, "RUH YOLU", Vector2(1440, 906), 280, 48, Color.WHITE, 2, true)
	txt(root, "Ustalık Seviyesi 18", Vector2(1440, 960), 280, 24, HT.DIM, 2)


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
		c.position = Vector2.ZERO
		c.size = Vector2(1920, 1080)
		call("build_" + n, c)
		await wait(20)
		var img: Image = root.get_texture().get_image()
		img.save_png(ProjectSettings.globalize_path(DIR + "yol_%s.png" % n))
		var k: float = img.get_width() / 1920.0
		for f in 16:
			await create_timer(0.09).timeout
			await process_frame
			root.get_texture().get_image().get_region(Rect2i(Vector2i(Vector2(1300, 530) * k), Vector2i(Vector2(620, 550) * k))).save_png(ProjectSettings.globalize_path(DIR + "ykare_%s_%02d.png" % [n, f]))
		c.queue_free()
	print("AK bitti")
	quit()
