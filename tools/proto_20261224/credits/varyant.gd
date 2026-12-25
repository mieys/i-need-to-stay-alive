extends Control

const DK := preload("res://scripts/menu_dark_kit.gd")
const FM := preload("res://scripts/fire_menu_kit.gd")
const HT := preload("res://scripts/hud_theme.gd")
const Data := preload("res://scripts/credits_data.gd")
const Scr := preload("res://scripts/credits_screen.gd")
const EN := "res://assets/enemies/"
const ART := {
	"Öykü Ağırbaş": ["f:res://assets/characters/oyku_frames.tres:idle_down"],
	"Talha Kızılkaya": ["f:res://assets/characters/talha_frames.tres:idle_down"],
	"CraftPix.net": ["t:res://assets/items/barbar_kralin_migferi.png"],
	"Sleeping Robot Games": ["f:res://assets/characters/matthew_frames.tres:idle_down"],
	"Clockwork Raven Studios": ["t:res://assets/ui/stat_icons/damage.png"],
	"Akari21": ["s:" + EN + "minotaur/minotaur_idle.png"],
	"Barely Apes": ["f:res://assets/pets/necro_iskelet/captain_frames.tres:idle_s"],
	"finalbossblues": ["f:res://assets/pets/penguen/penguen_frames.tres:idle_down"],
	"The Game Smith": ["f:res://assets/pets/dog/dog_frames.tres:walk_left"],
	"Stephen Challener": ["f:res://assets/pets/araknea/araknea_frames.tres:idle_down"],
	"Fabzy": ["f:res://assets/pets/uzayli/uzayli_frames.tres:idle_down"],
	"Haruko Meyer": ["t:res://assets/ui/status/bleed.png"],
	"FriedSpin": ["t:res://assets/ui/house_bar/heart_small_red_100.png"],
	"Eris Esra": ["f:res://assets/npc/bebek/bebek_frames.tres:idle_down"],
}

var mode: String = "a"


func _ready() -> void:
	theme = DK.theme()
	size = Vector2(1920, 1080)
	match mode:
		"a": _akan()
		"b": _sergi()
		"c": _kamp()


func _tex(who: String) -> Texture2D:
	for k: String in ART:
		if who.begins_with(k):
			var spec: PackedStringArray = str(ART[k][0]).split(":")
			var path: String = "res:" + spec[2]
			var img: Image
			if spec[0] == "f":
				var fr: SpriteFrames = load(path)
				var an: String = spec[3]
				if not fr.has_animation(an):
					print("AK anim yok ", path, " ", an, " ", fr.get_animation_names())
					an = fr.get_animation_names()[0]
				img = _img(fr.get_frame_texture(an, 0))
			else:
				img = _img(load(path))
				if spec[0] == "s":
					img = img.get_region(Rect2i(0, 0, img.get_width() / 4, img.get_height() / 4))
			return ImageTexture.create_from_image(img.get_region(img.get_used_rect()))
	return null


func _img(t: Texture2D) -> Image:
	var i: Image = t.get_image()
	if i.is_compressed():
		i.decompress()
	i.convert(Image.FORMAT_RGBA8)
	return i


func _pic(t: Texture2D, box: float) -> Control:
	var c := CenterContainer.new()
	c.custom_minimum_size = Vector2(box, box)
	var r := TextureRect.new()
	var k: float = clampf(floorf((box - 12.0) / maxf(t.get_width(), t.get_height())), 1.0, 6.0)
	r.texture = t
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.custom_minimum_size = t.get_size() * k
	c.add_child(r)
	return c


func _short(who: String) -> String:
	if who == "assetciler":
		return Scr.WHO[who]
	if who.begins_with("Stephen"):
		return "Stephen Challener, William.ThompsonJ, Svetlana Kushnariova, Jordan Irwin"
	return who


func _lines(row: Dictionary) -> String:
	var o := PackedStringArray()
	if row.has("works"):
		o.append("  ·  ".join(PackedStringArray(row["works"])))
	if row.has("what"):
		o.append(str(Scr.WHAT[row["what"]]))
	return "\n".join(o)


func _c(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _shade(a: float) -> void:
	var r := ColorRect.new()
	r.color = Color(HT.DEEP, a)
	r.size = size
	add_child(r)


func _mail_row(btn_w: float) -> HBoxContainer:
	var h := DK.h(16)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(DK.glyph(FM.G_DIAMOND, HT.ACCENT, 3))
	h.add_child(DK.lbl(Data.CONTACT_MAIL, 32, HT.ACCENT))
	h.add_child(DK.btn("ADRESİ KOPYALA", "primary", 32, 56.0, btn_w))
	return h


func _akan() -> void:
	_shade(0.82)
	var clip := Control.new()
	clip.clip_contents = true
	clip.position = Vector2(360, 0)
	clip.size = Vector2(1200, 920)
	add_child(clip)
	var v := DK.v(6)
	v.custom_minimum_size.x = 1200
	v.position.y = 90
	clip.add_child(v)
	v.add_child(_c(DK.lbl("POTPOURRI", 96, HT.ACCENT)))
	v.add_child(DK.sp(0, 24))
	var two := DK.h(120)
	two.alignment = BoxContainer.ALIGNMENT_CENTER
	for i: int in 2:
		var row: Dictionary = Data.SECTIONS[0]["rows"][i]
		var one := DK.v(4)
		one.add_child(_pic(_tex(row["who"]), 176))
		one.add_child(_c(DK.lbl(row["who"], 48, HT.TEXT)))
		one.add_child(_c(DK.lbl(Scr.WHAT[row["what"]], 32, HT.DIM)))
		two.add_child(one)
	v.add_child(two)
	v.add_child(DK.sp(0, 30))
	v.add_child(_c(DK.lbl(Scr.WHO["assetciler"], 48, HT.TEXT)))
	v.add_child(_c(DK.wrap(Scr.WHAT["assetciler"], 32, HT.DIM, 1200)))
	for si: int in range(1, 3):
		v.add_child(DK.sp(0, 40))
		v.add_child(_c(DK.lbl(Scr.SECTION_TITLES[Data.SECTIONS[si]["id"]], 32, HT.ACCENT)))
		for row: Dictionary in Data.SECTIONS[si]["rows"]:
			v.add_child(DK.sp(0, 8))
			v.add_child(_c(DK.lbl(_short(row["who"]), 48, HT.TEXT)))
			v.add_child(_c(DK.wrap(_lines(row), 32, HT.DIM, 1200)))
	var bar := ColorRect.new()
	bar.color = Color(HT.DEEP, 0.92)
	bar.position = Vector2(0, 930)
	bar.size = Vector2(1920, 150)
	add_child(bar)
	var ask := DK.h(28)
	ask.position = Vector2(64, 950)
	ask.add_child(DK.lbl(Scr.ASK_TITLE, 32, HT.TEXT))
	ask.add_child(_mail_row(320))
	add_child(ask)
	var hint := FM.hint([["W/S", "hızlandır"], ["BOŞLUK", "durdur"], ["ESC", "geri"]])
	hint.position = Vector2(64, 1024)
	add_child(hint)


func _card(row: Dictionary, w: float, t: Texture2D) -> Control:
	var p := DK.box(Color(HT.WIN_PANEL, 0.96), HT.WIN_LINE, 12, 3, 6)
	p.custom_minimum_size = Vector2(w, 156)
	var h := DK.h(16)
	var well := DK.box(HT.WIN_INSET, Color(0, 0, 0, 0), 0, 0, 6)
	well.add_child(_pic(t, 128))
	h.add_child(well)
	var v := DK.v(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var tw: float = w - 188.0
	v.add_child(DK.wrap(_short(row["who"]).get_slice(",", 0) + (" ve diğerleri" if str(row["who"]).begins_with("Stephen") else ""), 32, HT.TEXT, tw))
	v.add_child(DK.wrap(str(Scr.WHAT[row["what"]]), 32, HT.DIM, tw))
	h.add_child(v)
	p.add_child(h)
	return p


func _sergi() -> void:
	_shade(0.72)
	var t := DK.lbl("EMEĞİ GEÇENLER", 72, HT.ACCENT)
	t.position = Vector2(64, 40)
	add_child(t)
	var m := _mail_row(320)
	var mv := DK.v(4)
	mv.add_child(DK.lbl(Scr.ASK_TITLE, 32, HT.TEXT))
	mv.add_child(m)
	mv.position = Vector2(1060, 36)
	add_child(mv)
	var clip := Control.new()
	clip.clip_contents = true
	clip.position = Vector2(64, 160)
	clip.size = Vector2(1792, 840)
	add_child(clip)
	var v := DK.v(16)
	v.custom_minimum_size.x = 1792
	clip.add_child(v)
	for si: int in [0, 2]:
		v.add_child(_sec(Scr.SECTION_TITLES[Data.SECTIONS[si]["id"]]))
		var g := GridContainer.new()
		g.columns = 2 if si == 0 else 3
		g.add_theme_constant_override("h_separation", 16)
		g.add_theme_constant_override("v_separation", 16)
		for row: Dictionary in Data.SECTIONS[si]["rows"]:
			var tx: Texture2D = _tex(row["who"])
			if tx:
				g.add_child(_card(row, 888 if si == 0 else 586, tx))
		v.add_child(g)
	var hint := FM.hint([["W/S", "kaydır"], ["ENTER", "adresi kopyala"], ["ESC", "geri"]])
	hint.position = Vector2(64, 1020)
	add_child(hint)


func _sec(title: String) -> HBoxContainer:
	var h := DK.h(12)
	h.add_child(DK.glyph(FM.G_DIAMOND, HT.ACCENT, 3))
	h.add_child(DK.lbl(title, 32, HT.ACCENT))
	var ln := DK.hline(3.0)
	ln.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ln.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ln)
	return h


func _kamp() -> void:
	add_child(FM.left_shade())
	var logo := FM.title_block("EMEĞİ GEÇENLER", null)
	logo.position = FM.TITLE_POS
	add_child(logo)
	var y: float = 270.0
	for sec: Dictionary in Data.SECTIONS:
		var on: bool = sec["id"] == "gorsel"
		var h := DK.h(18)
		h.position = Vector2(72 if on else 48, y)
		h.add_child(DK.glyph(FM.G_DIAMOND, HT.ACCENT if on else HT.WIN_LINE_HI, 3))
		h.add_child(DK.lbl(Scr.SECTION_TITLES[sec["id"]], 48, HT.ACCENT if on else HT.TEXT))
		add_child(h)
		y += 72.0
	var ask := DK.v(8)
	ask.position = Vector2(48, 740)
	ask.add_child(DK.lbl(Scr.ASK_TITLE, 32, HT.ACCENT))
	var mh := DK.h(16)
	mh.add_child(DK.glyph(FM.G_DIAMOND, HT.ACCENT, 3))
	mh.add_child(DK.lbl(Data.CONTACT_MAIL, 32, HT.TEXT))
	ask.add_child(mh)
	ask.add_child(DK.btn("ADRESİ KOPYALA", "primary", 32, 60.0, 440))
	add_child(ask)
	var hint := FM.hint([["W/S", "bölüm seç"], ["ENTER", "adresi kopyala"], ["ESC", "geri"]])
	hint.position = Vector2(64, 984)
	add_child(hint)
	var p := DK.box(Color(HT.WIN_PANEL, 0.95), HT.WIN_LINE_HI, 24, 3, 6)
	p.position = Vector2(1240, 56)
	p.custom_minimum_size = Vector2(632, 968)
	add_child(p)
	var clip := Control.new()
	clip.clip_contents = true
	p.add_child(clip)
	var v := DK.v(0)
	v.custom_minimum_size.x = 584
	clip.add_child(v)
	v.add_child(DK.lbl(Scr.SECTION_TITLES["gorsel"], 48, HT.ACCENT))
	v.add_child(DK.hline(3.0))
	for row: Dictionary in Data.SECTIONS[2]["rows"]:
		v.add_child(DK.sp(0, 14))
		v.add_child(DK.wrap(_short(row["who"]), 32, HT.TEXT, 584))
		v.add_child(DK.wrap(str(Scr.WHAT[row["what"]]), 32, HT.DIM, 584))
