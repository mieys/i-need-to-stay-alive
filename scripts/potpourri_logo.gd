extends Control


const TEX: Texture2D = preload("res://assets/ui/ana_menu/logo_potpourri.png")
const K := 6.0
const LETTER_W: Array[int] = [8, 8, 8, 8, 8, 8, 8, 8, 2]
const GAP := 2
const PAD := 1
const AMP_ART := 1.0
const STEP_PX := 3.0
const PERIOD := 2.6
const PHASE := 0.65

var _t: float = 0.0
var _cols: Array[Vector2i] = []
var _offs: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var x := PAD
	var total := PAD * 2 + GAP * (LETTER_W.size() - 1)
	for w: int in LETTER_W:
		total += w
	if total == TEX.get_width():
		for w: int in LETTER_W:
			_cols.append(Vector2i(x - 1, w + 2))
			x += w + GAP
	else:
		push_warning("potpourri_logo: doku genişliği %d, beklenen %d - harf dilimleri devre dışı" % [TEX.get_width(), total])
		_cols.append(Vector2i(0, TEX.get_width()))
	_offs.resize(_cols.size())
	_update_offsets()
	custom_minimum_size = Vector2(TEX.get_width(), TEX.get_height() + AMP_ART * 2.0) * K


static func art_top() -> float:
	return AMP_ART * K


func _anim_on() -> bool:
	var ui: Node = get_node_or_null("/root/UISound") if is_inside_tree() else null
	return ui == null or bool(ui.get("ui_anim_enabled"))


func _update_offsets() -> bool:
	var changed := false
	for i in _cols.size():
		var o: float = snappedf(sin(TAU * _t / PERIOD - float(i) * PHASE) * AMP_ART * K, STEP_PX) if _cols.size() > 1 else 0.0
		if o != _offs[i]:
			_offs[i] = o
			changed = true
	return changed


func _process(delta: float) -> void:
	if not _anim_on():
		if _t != 0.0:
			_t = 0.0
			if _update_offsets():
				queue_redraw()
		return
	_t = fmod(_t + delta, PERIOD)
	if _update_offsets():
		queue_redraw()


func _draw() -> void:
	var h: float = TEX.get_height()
	for i in _cols.size():
		var c: Vector2i = _cols[i]
		draw_texture_rect_region(TEX, Rect2(c.x * K, art_top() + _offs[i], c.y * K, h * K), Rect2(c.x, 0, c.y, h))
