extends Control

## Silah göstergesi yerleşim prototipi (oyuna bağlı DEĞİL). Gerçek HUD'un üstüne, gerçek DockFrame / DockLegend
## kutularına göre çizer. variant: "A" Sol Kanat, "B" Üst Raf, "C" Köşe Listesi, "D" Ek Sütun, "B2" Kalkan Boyu Raf, "B3" İnce Raf.

const PixelIcons := preload("res://scripts/hud_pixel_icons.gd")
const HudTheme := preload("res://scripts/hud_theme.gd")
const UIKit := preload("res://scripts/ui_kit.gd")
const HudTrayFrame := preload("res://scripts/hud_tray_frame.gd")
const SWORD: Array[String] = ["......XX", ".....XXX", "....XXX.", "X..XXX..", ".XXXX...", "..XX....", ".X.XX...", "X...X..."]
const WeaponCatalog := preload("res://scripts/weapon_catalog.gd")
const NUM_FONT: FontFile = preload("res://assets/fonts/PixeloidSans-Bold.ttf")
const TXT_FONT: FontFile = preload("res://assets/fonts/m5x7.ttf")
const SLOT := 40.0
const ROWS_Y: Array[float] = [8.0, 50.0, 92.0]
const RING := HudTheme.ACCENT_SOFT
const EMPTY_RING := HudTheme.RIM_LO

var variant: String = "A"
var _box: StyleBox = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_box = UIKit.panel_style("dock_side_legend")


func _process(_d: float) -> void:
	queue_redraw()


func _node(n: String) -> Control:
	for c in get_tree().root.find_children(n, "", true, false):
		return c as Control
	return null


static func _rect_of(c: Control) -> Rect2:
	var xf: Transform2D = c.get_global_transform_with_canvas()
	return Rect2(xf.origin, c.size * xf.get_scale())


func _weapons() -> Array:
	var out: Array = []
	for w in get_tree().root.get_node("GameManager").get("owned_weapons"):
		out.append(w)
	return out


func _draw() -> void:
	var df: Control = _node("DockFrame")
	var dl: Control = _node("DockLegend")
	if df == null or dl == null:
		return
	var s: float = dl.get_global_transform_with_canvas().get_scale().x
	var rf: Rect2 = _rect_of(df)
	var rl: Rect2 = _rect_of(dl)
	match variant:
		"A":
			_draw_column(Vector2(rf.position.x - 58.0 * s, rl.position.y), s, 62.0)
		"B":
			_draw_shelf(rf, s)
		"C":
			_draw_list(Vector2(20, 160), 1.0)
		"D":
			_draw_column(Vector2(rl.end.x - 4.0 * s, rl.position.y), s, 62.0)
		"B2":
			_draw_crowns(rf, (dl.call("_crown_px") as Dictionary)["slot"])
		"B3":
			_draw_plank(rf, (dl.call("_crown_px") as Dictionary)["slot"])


func _plate(r: Rect2) -> void:
	draw_rect(r, HudTheme.OUTLINE)
	draw_rect(r.grow(-3.0), HudTheme.RIM)
	draw_rect(Rect2(r.position + Vector2(3, 3), Vector2(r.size.x - 6.0, 3.0)), HudTheme.RIM_HI)
	draw_rect(Rect2(r.position.x + 3.0, r.end.y - 6.0, r.size.x - 6.0, 3.0), HudTheme.RIM_LO)


func _tex(e: Dictionary) -> Texture2D:
	return load(str(WeaponCatalog.ICONS.get(str(e.get("key", "")), ""))) as Texture2D


func _draw_crowns(rf: Rect2, crown: Rect2) -> void:
	var ws: Array = _weapons()
	var sz: float = crown.size.x
	var x0: float = roundf(rf.position.x + 10.0)
	for i in 3:
		var e: Dictionary = ws[i] if i < ws.size() else {}
		var slot := Rect2(Vector2(x0 + i * (sz + 6.0), crown.position.y), Vector2(sz, sz))
		draw_rect(slot.grow(-8.0), HudTheme.DOCK_INSET)
		if e.is_empty():
			PixelIcons.draw_flat(self, SWORD, slot.position + Vector2(sz * 0.5 - 12.0, sz * 0.5 - 12.0), 3.0, HudTheme.DOCK_MARK)
			HudTrayFrame.draw_local(self, slot, 2.0, HudTheme.RIM_LO)
			continue
		draw_texture_rect(_tex(e), Rect2(slot.position + Vector2(8, 8), Vector2(64, 64)), false)
		HudTrayFrame.draw_local(self, slot, 2.0, HudTheme.ACCENT_SOFT)
		var t: String = str(int(e.get("level", 1)))
		var badge := Rect2(Vector2(slot.end.x - 26.0, slot.position.y - 6.0), Vector2(28, 28))
		_plate(badge)
		var tw: float = NUM_FONT.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		draw_string(NUM_FONT, Vector2(roundf(badge.get_center().x - tw * 0.5), badge.position.y + 21.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, HudTheme.ACCENT)


func _draw_plank(rf: Rect2, crown: Rect2) -> void:
	var ws: Array = _weapons()
	var cs: float = 48.0
	var w: float = 14.0 + 3.0 * cs + 2.0 * 8.0 + 14.0
	var h: float = 10.0 + cs + 6.0 + 9.0 + 12.0
	var bottom: float = roundf(rf.position.y + 6.0)
	var o := Vector2(roundf(rf.position.x + 10.0), bottom - h)
	_plate(Rect2(o, Vector2(w, h)))
	draw_rect(Rect2(o + Vector2(6, 6), Vector2(w - 12.0, h - 12.0)), HudTheme.PLANK)
	for i in 3:
		var e: Dictionary = ws[i] if i < ws.size() else {}
		var slot := Rect2(o + Vector2(14.0 + i * (cs + 8.0), 10.0), Vector2(cs, cs))
		draw_rect(slot.grow(-4.0), HudTheme.DOCK_INSET)
		if e.is_empty():
			PixelIcons.draw_flat(self, SWORD, slot.position + Vector2(12, 12), 3.0, HudTheme.DOCK_MARK)
			HudTrayFrame.draw_local(self, slot, 1.0, HudTheme.RIM_LO)
		else:
			draw_texture_rect(_tex(e), Rect2(slot.position + Vector2(8, 8), Vector2(32, 32)), false)
			HudTrayFrame.draw_local(self, slot, 1.0, HudTheme.ACCENT_SOFT)
		var lv: int = 0 if e.is_empty() else int(e.get("level", 1))
		for k in 5:
			var r := Rect2(Vector2(slot.position.x + 2.0 + k * 9.0, slot.end.y + 6.0), Vector2(8, 8))
			draw_rect(r, HudTheme.OUTLINE)
			draw_rect(r.grow(-2.0), HudTheme.ACCENT if k < lv else HudTheme.DOCK_MARK)


func _draw_column(o: Vector2, s: float, w: float) -> void:
	draw_set_transform(o, 0.0, Vector2(s, s))
	draw_style_box(_box, Rect2(Vector2.ZERO, Vector2(w, 140)))
	var ws: Array = _weapons()
	for i in 3:
		_cell(Vector2((w - SLOT) * 0.5, ROWS_Y[i]), ws[i] if i < ws.size() else {})
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_shelf(rf: Rect2, s: float) -> void:
	var w: float = 3.0 * SLOT + 2.0 * 6.0 + 20.0
	var h: float = SLOT + 18.0
	var o := Vector2(rf.position.x + 14.0 * s, rf.position.y - h * s + 8.0 * s)
	draw_set_transform(o, 0.0, Vector2(s, s))
	draw_style_box(_box, Rect2(Vector2.ZERO, Vector2(w, h)))
	var ws: Array = _weapons()
	for i in 3:
		_cell(Vector2(10.0 + i * (SLOT + 6.0), 7.0), ws[i] if i < ws.size() else {})
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_list(o: Vector2, s: float) -> void:
	var w: float = 300.0
	var rows: int = 3
	var h: float = 12.0 + rows * (SLOT + 10.0) + 2.0
	draw_set_transform(o, 0.0, Vector2(s, s))
	draw_style_box(_box, Rect2(Vector2.ZERO, Vector2(w, h)))
	var ws: Array = _weapons()
	for i in rows:
		var y: float = 12.0 + i * (SLOT + 10.0)
		var e: Dictionary = ws[i] if i < ws.size() else {}
		_cell(Vector2(12, y), e, false)
		if e.is_empty():
			draw_string(TXT_FONT, Vector2(64, y + 26), "Boş silah yuvası", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, HudTheme.DIM)
			continue
		var key: String = str(e.get("key", ""))
		draw_string(TXT_FONT, Vector2(64, y + 20), WeaponCatalog.display_name(key), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, HudTheme.TEXT)
		_pips(Vector2(64, y + 28), int(e.get("level", 1)))
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _pips(p: Vector2, level: int) -> void:
	for k in 5:
		var r := Rect2(p + Vector2(k * 12, 0), Vector2(9, 9))
		draw_rect(r, HudTheme.OUTLINE)
		draw_rect(r.grow(-1.0), HudTheme.ACCENT if k < level else HudTheme.DOCK_MARK)


func _cell(p: Vector2, e: Dictionary, with_level: bool = true) -> void:
	PixelIcons.draw_plate(self, Rect2(p, Vector2(SLOT, SLOT)), HudTheme.DOCK_INSET)
	var filled: bool = not e.is_empty()
	var ring: Color = RING if filled else EMPTY_RING
	draw_rect(Rect2(p + Vector2(2, 2), Vector2(36, 2)), ring)
	draw_rect(Rect2(p + Vector2(2, 2), Vector2(2, 36)), ring)
	draw_rect(Rect2(p + Vector2(2, 36), Vector2(36, 2)), ring.darkened(0.25))
	draw_rect(Rect2(p + Vector2(36, 2), Vector2(2, 36)), ring.darkened(0.25))
	if not filled:
		PixelIcons.draw_flat(self, PixelIcons.DIAMOND, p + Vector2(15, 15), 2.0, HudTheme.DOCK_MARK)
		return
	var key: String = str(e.get("key", ""))
	var tex: Texture2D = load(str(WeaponCatalog.ICONS.get(key, ""))) as Texture2D
	if tex:
		draw_texture_rect(tex, Rect2(p + Vector2(4, 4), Vector2(32, 32)), false)
	if with_level:
		var t: String = str(int(e.get("level", 1)))
		var tp: Vector2 = p + Vector2(28, 36)
		for d in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(1, 1)]:
			draw_string(NUM_FONT, tp + d, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, HudTheme.OUTLINE)
		draw_string(NUM_FONT, tp, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, HudTheme.ACCENT)
