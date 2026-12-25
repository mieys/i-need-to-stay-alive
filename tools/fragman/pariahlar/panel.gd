extends CanvasLayer

const Tema := preload("res://scripts/hud_theme.gd")
const Kutu := preload("res://scripts/pixel_box.gd")
const Loc := preload("res://scripts/localization.gd")
const FONT := preload("res://assets/fonts/m5x7.ttf")
const X := 1344.0
const ADIM := 186.0

var _satir: Dictionary = {}
var _tw: Tween = null


static func duz_ad(s: String) -> String:
	var re := RegEx.new()
	re.compile("\\s*\\((Set|Takım)[^)]*\\)\\s*$")
	return re.sub(s, "")


func _yazi(t: String, boy: int, renk: Color, dis: int) -> Label:
	var l := Label.new()
	var ls := LabelSettings.new()
	ls.font = FONT
	ls.font_size = boy
	ls.font_color = renk
	ls.outline_size = dis
	ls.outline_color = Tema.OUTLINE
	ls.line_spacing = -14.0
	l.label_settings = ls
	l.text = t
	return l


func _cerceve(renk: Color) -> StyleBox:
	var b: StyleBox = Kutu.new()
	b.set("bg_color", Tema.INSET)
	b.set("border_color", renk)
	b.call("set_border_width_all", 6)
	b.call("set_corner_radius_all", 6)
	return b


func kur(id: int) -> void:
	layer = 120
	set_meta("kk_ui", true)
	var def: Dictionary = Characters.get_def(id)
	var g := Gradient.new()
	g.set_color(0, Color(Tema.OUTLINE, 0.0))
	g.set_color(1, Color(Tema.OUTLINE, 0.72))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 256
	gt.height = 4
	var golge := TextureRect.new()
	golge.texture = gt
	golge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	golge.stretch_mode = TextureRect.STRETCH_SCALE
	golge.position = Vector2(1060, 0)
	golge.size = Vector2(860, 1080)
	add_child(golge)
	var ad := _yazi(Loc.t(str(def["name"])), 96, Tema.ACCENT, 18)
	ad.position = Vector2(X, 84)
	add_child(ad)
	var unvan: String = Loc.t(str(def.get("title_name", "")))
	if unvan != "":
		var u := _yazi(unvan, 48, Tema.TEXT, 12)
		u.position = Vector2(X, 178)
		add_child(u)
	var y: float = 268.0
	for r in [["skill", "Q"], ["skill2", "E"], ["skill3", "R"], ["passive", ""]]:
		var pasif: bool = r[1] == ""
		var isim: String = "Passive" if pasif else duz_ad(str(def.get(r[0] + "_name", "")))
		_satir[r[0]] = _satir_kur(Vector2(X, y), isim, str(def.get(r[0] + "_icon", "")), str(r[1]), pasif)
		y += ADIM


func _satir_kur(at: Vector2, isim: String, ikon: String, tus: String, pasif: bool) -> Dictionary:
	var px: float = 96.0 if pasif else 144.0
	var row := Control.new()
	row.position = at
	add_child(row)
	var kuyu := Panel.new()
	kuyu.add_theme_stylebox_override("panel", _cerceve(Tema.RIM))
	kuyu.size = Vector2(px + 12, px + 12)
	row.add_child(kuyu)
	var t := TextureRect.new()
	t.texture = load(ikon)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.size = Vector2(px, px)
	t.position = Vector2(6, 6)
	kuyu.add_child(t)
	if tus != "":
		var k := _yazi(tus, 48, Tema.TEXT, 12)
		k.position = Vector2(px - 18, px - 36)
		kuyu.add_child(k)
	var l := _yazi(isim, 48 if pasif else 64, Tema.DIM if pasif else Tema.TEXT, 12 if pasif else 15)
	l.position = Vector2(px + 36, 0)
	l.size = Vector2(1900.0 - at.x - px - 36.0, px + 12)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	print("SAHNE panel ", isim, " satir=", l.get_line_count())
	return {"row": row, "kuyu": kuyu, "yazi": l, "x": at.x}


func yak(slot: String) -> void:
	if _tw != null:
		_tw.kill()
	_tw = create_tween().set_parallel(true)
	for k: String in _satir:
		if k == "passive":
			continue
		var s: Dictionary = _satir[k]
		var on: bool = k == slot
		(s["kuyu"] as Panel).add_theme_stylebox_override("panel", _cerceve(Tema.ACCENT if on else Tema.RIM))
		(s["yazi"] as Label).label_settings.font_color = Tema.ACCENT if on else Tema.TEXT
		_tw.tween_property(s["row"], "position:x", float(s["x"]) - (24.0 if on else 0.0), 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tw.tween_property(s["row"], "modulate:a", 1.0 if on or slot == "" else 0.5, 0.16)
