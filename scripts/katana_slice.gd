extends Node2D


const CreatureDeathSound := preload("res://scripts/creature_death_sound.gd")
const Ooze := preload("res://scripts/katana_ooze.gd")
const CUT_HINT := 100
const HOLD := 0.45
const SLIDE := 0.7
const FALL := 0.3
const LOWER_LATE := 0.14
const LOWER_FALL := 0.36
const BOUNCE := 0.45
const REST := 1.0
const FADE := 0.3
const SETTLED := HOLD + SLIDE + LOWER_LATE + LOWER_FALL * (1.0 + BOUNCE)
const TOTAL := SETTLED + REST + FADE
const WIDE_FROM := 1.7
const WIDE_TO := 2.3
const WIDE_TURN := 0.42
const CUT_AT := 0.5
const SLIDE_SHARE := 0.42
const MAX_ACTIVE := 40
const RED := Color(0.72, 0.08, 0.1)

static var active: int = 0

var _tex: Texture2D = null
var _region := Rect2()
var _m := Transform2D.IDENTITY
var _org := Vector2.ZERO
var _flip := Vector2.ONE
var _side: float = 1.0
var _top: float = 0.0
var _cut: float = 0.0
var _bottom: float = 0.0
var _blood: Color = RED
var _cue: Array = []
var _wide: float = 0.0
var _ooze: RefCounted = null
var _t: float = 0.0
var _split_done: bool = false
var _alpha: float = 1.0


static func hint_for(side: float) -> int:
	return CUT_HINT + (1 if side >= 0.0 else 0)


static func is_cut_hint(hint: int) -> bool:
	return hint >= CUT_HINT


static func spawn(enemy: Node2D, spr: Node2D, hint: int, bounds: Rect2, blood: Color, cue: Array = []) -> Node2D:
	if enemy == null or spr == null or not enemy.is_inside_tree() or active >= MAX_ACTIVE or not spr.visible:
		return null
	var tex: Texture2D = null
	var region := Rect2()
	if spr is Sprite2D:
		var s := spr as Sprite2D
		tex = s.texture
		if tex != null:
			var cell: Vector2 = tex.get_size() / Vector2(maxi(1, s.hframes), maxi(1, s.vframes))
			region = Rect2(Vector2(s.frame_coords) * cell, cell)
	elif spr is AnimatedSprite2D:
		var a := spr as AnimatedSprite2D
		if a.sprite_frames != null and a.sprite_frames.has_animation(a.animation):
			tex = a.sprite_frames.get_frame_texture(a.animation, a.frame)
			if tex != null:
				region = Rect2(Vector2.ZERO, tex.get_size())
	if tex == null or region.size.y < 4.0 or absf(spr.scale.y) < 0.001:
		return null
	var fx: Node2D = (load("res://scripts/katana_slice.gd") as GDScript).new()
	fx.call("_setup", enemy, spr, tex, region, hint, bounds, blood, cue)
	enemy.add_sibling(fx)
	fx.transform = enemy.transform
	fx.reset_physics_interpolation()
	return fx


func _setup(enemy: Node2D, spr: Node2D, tex: Texture2D, region: Rect2, hint: int, bounds: Rect2, blood: Color, cue: Array) -> void:
	name = "KatanaSlice"
	_tex = tex
	_region = region
	_m = spr.transform
	_org = Vector2(spr.get("offset")) - (region.size * 0.5 if spr.get("centered") == true else Vector2.ZERO)
	_flip = Vector2(-1.0 if spr.get("flip_h") == true else 1.0, -1.0 if spr.get("flip_v") == true else 1.0)
	_side = 1.0 if hint % 2 == 1 else -1.0
	_top = clampf((bounds.position.y - spr.position.y) / spr.scale.y - _org.y, 0.0, region.size.y - 4.0)
	_bottom = clampf((bounds.end.y - spr.position.y) / spr.scale.y - _org.y, _top + 4.0, region.size.y)
	_cut = clampf(roundf(lerpf(_top, _bottom, CUT_AT)), 1.0, region.size.y - 1.0)
	_blood = RED if blood == Color.WHITE else blood
	_cue = cue
	_wide = maxf(4.0, bounds.size.x / maxf(0.001, absf(spr.scale.x)))
	_ooze = Ooze.new()
	_ooze.call("setup", str(enemy.get_meta("creature_id", "")), _blood, _bottom - _top, _wide, _side)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = enemy.z_index
	z_as_relative = enemy.z_as_relative
	modulate = enemy.modulate * (spr as CanvasItem).modulate
	_alpha = modulate.a
	material = (spr as CanvasItem).material
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var shadow: Node2D = enemy.get_node_or_null("Shadow") as Node2D
	if shadow != null and shadow.visible:
		var copy: Node2D = shadow.duplicate() as Node2D
		copy.show_behind_parent = true
		add_child(copy)


func _enter_tree() -> void:
	active += 1


func _exit_tree() -> void:
	active = maxi(0, active - 1)


func _process(delta: float) -> void:
	var before: float = _t
	_t += delta
	if not _split_done and _t >= HOLD:
		_split_done = true
		if _cue.size() == 3 and is_inside_tree():
			CreatureDeathSound.play(get_tree(), str(_cue[0]), global_position, bool(_cue[1]), str(_cue[2]))
	if before <= 0.0 or (_t >= HOLD and before <= maxf(SETTLED, HOLD + float(_ooze.get("end")))):
		queue_redraw()
	if _t > TOTAL - FADE:
		modulate.a = _alpha * clampf((TOTAL - _t) / FADE, 0.0, 1.0)
	if _t >= TOTAL:
		queue_free()


static func fall_ease(x: float) -> float:
	if x <= 1.0:
		return maxf(0.0, x) * maxf(0.0, x)
	return 1.0 - 0.09 * sin(clampf((x - 1.0) / BOUNCE, 0.0, 1.0) * PI)


static func lying_turn(wide: float, height: float) -> float:
	var ratio: float = wide / maxf(1.0, height * 0.5)
	return lerpf(PI * 0.5, WIDE_TURN, clampf((ratio - WIDE_FROM) / (WIDE_TO - WIDE_FROM), 0.0, 1.0))


static func upper_pose(t: float, side: float, height: float, turn: float = PI * 0.5) -> Transform2D:
	var u: float = clampf((t - HOLD) / SLIDE, 0.0, 1.0)
	var v: float = fall_ease((t - HOLD - SLIDE) / FALL)
	var slide: float = roundf(height * SLIDE_SHARE * u * u * (1.6 - 0.6 * u))
	var off := Vector2(side * (slide + height * 0.3 * v), height * 0.52 * v)
	return Transform2D(side * turn * v, off)


static func lower_pose(t: float, side: float, height: float, turn: float = PI * 0.5) -> Transform2D:
	var v: float = fall_ease((t - HOLD - SLIDE - LOWER_LATE) / LOWER_FALL)
	return Transform2D(-side * turn * v, Vector2(-side * height * 0.1 * v, 0.0))


func _draw() -> void:
	if _tex == null:
		return
	var cx: float = _org.x + _region.size.x * 0.5
	var height: float = _bottom - _top
	var open: bool = _t > HOLD
	var turn: float = lying_turn(_wide, height)
	var foot := Vector2(cx, _org.y + _bottom)
	draw_set_transform_matrix(_m)
	if open:
		_ooze.call("draw_ground", self, foot, _t - HOLD)
	var heel := Vector2(cx - _side * _wide * 0.2, _org.y + _bottom)
	draw_set_transform_matrix(_m * Transform2D(0.0, heel) * lower_pose(_t, _side, height, turn) * Transform2D(0.0, -heel))
	_part(_cut, _region.size.y - _cut, Color.WHITE)
	if open:
		_part(_cut, 1.0, _blood)
		if bool(_ooze.get("drips")):
			_drip(_t - HOLD, height)
	var hinge := Vector2(cx, _org.y + (_top + _cut) * 0.5)
	draw_set_transform_matrix(_m * Transform2D(0.0, hinge) * upper_pose(_t, _side, height, turn) * Transform2D(0.0, -hinge))
	_part(0.0, _cut, Color.WHITE)
	if open:
		_part(_cut - 1.0, 1.0, _blood)
		draw_set_transform_matrix(_m)
		_ooze.call("draw_air", self, foot, _t - HOLD)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _drip(t: float, height: float) -> void:
	var span: float = minf(_wide * 0.6, height * 0.7)
	var n: int = clampi(int(span / 3.0), 2, 7)
	for i in n:
		var h: float = roundf(minf(t * 1.6, 1.0) * height * (0.10 + 0.16 * absf(sin(float(i) * 2.4 + height))))
		var x: float = floorf(_region.size.x * 0.5 - span * 0.5 + span * (float(i) + 0.5) / float(n))
		if h >= 1.0:
			_cell(x, _cut + 1.0, h, _blood)


func _cell(x: float, y: float, h: float, tint: Color) -> void:
	h = minf(h, _region.size.y - y)
	if h <= 0.0 or x < 0.0 or x >= _region.size.x:
		return
	var sx: float = _region.size.x - 1.0 - x if _flip.x < 0.0 else x
	var sy: float = _region.size.y - y - h if _flip.y < 0.0 else y
	draw_texture_rect_region(_tex, Rect2(_org + Vector2(x, y), Vector2(1.0, h * _flip.y)), Rect2(_region.position + Vector2(sx, sy), Vector2(1.0, h)), tint)


func _part(y: float, h: float, tint: Color) -> void:
	if h <= 0.0:
		return
	var src := Rect2(_region.position + Vector2(0.0, y), Vector2(_region.size.x, h))
	if _flip.y < 0.0:
		src.position.y = _region.position.y + _region.size.y - y - h
	var dst := Rect2(_org + Vector2(0.0, y), Vector2(_region.size.x * _flip.x, h * _flip.y))
	draw_texture_rect_region(_tex, dst, src, tint)
