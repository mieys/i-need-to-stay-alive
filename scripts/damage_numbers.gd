extends Node2D


const VisionFogScript := preload("res://scripts/vision_fog.gd")
const PhysicsInterp := preload("res://scripts/physics_interp.gd")
const VIS_META := VisionFogScript.VIS_META
const MIN_VISIBILITY := VisionFogScript.SIDE_ELEMENT_MIN_VISIBILITY

const RISE := 20.0
const RISE_TIME := 0.6
const POP_SCALE := 1.3
const POP_TIME := 0.14
const LIFT_SMOOTH := 16.0
const LIFETIME := 0.7
const FADE_IN_DURATION := 0.08
const HOLD := LIFETIME * 0.4
const FADE_OUT := LIFETIME * 0.6
const TOTAL_TIME := FADE_IN_DURATION + HOLD + FADE_OUT
const HudTheme := preload("res://scripts/hud_theme.gd")
const OUTLINE_COLOR := HudTheme.OUTLINE

const KIND_HIT := 0
const KIND_CRIT := 1
const KIND_DOT := 2
const MERGE_WINDOW := 0.15
const HIT_SCATTER := Vector2(8.0, 3.0)
static var separate_hits: bool = false
const SEPARATE_SCATTER := Vector2(15.0, 8.0)
const SEPARATE_MAX_LIVE := 14
const KIND_LIFE: Array[float] = [0.7, 1.0, 0.55]
const KIND_RISE: Array[float] = [1.0, 1.3, 0.6]
const KIND_POP: Array[bool] = [false, true, false]
const SMALL_HIT_FRACTION := 0.04
const SMALL_ALPHA := 0.65
const DOT_ALPHA := 0.7
const SCREEN_BUDGET := 24
const OVERLAP_W := 16.0
const OVERLAP_H := 9.0
const OVERLAP_TRIES := 3
const BUDGET_DIST_NORM := 600.0
const OUTLINE_OFFSETS: Array[Vector2] = [Vector2(0, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(0, 1)]
const BOX_POS := Vector2(-80.0, -22.0)
const BOX_WIDTH := 160.0
const FONT_SIZE := 16
const FREE_MAX := 256

static var follow_targets: bool = true


static func set_follow_targets(value: bool) -> void:
	follow_targets = value

static var _instance: Node2D = null

var _font: Font = null
var _next_id: int = 1
var _entries: Dictionary = {}
var _list: Array[Entry] = []
var _line_cache: Dictionary = {}
const LINE_CACHE_MAX := 512
var _free: Dictionary = {}
var _free_count: int = 0
var _delayed: Array = []


class Entry:
	var ci: RID
	var id: int = 0
	var slot: int = 0
	var key: String = ""
	var target = null
	var offset: Vector2
	var origin: Vector2
	var follow: bool = true
	var rise_t: float = 0.0
	var fade_t: float = 0.0
	var lift: float = 0.0
	var lift_target: float = 0.0
	var fade_from: float = 0.0
	var shown: bool = true
	var alpha: float = -1.0
	var kind: int = -1
	var value: int = 0
	var tscale: float = 1.0
	var rise_mul: float = 1.0
	var pop: bool = true
	var alpha_mul: float = 1.0
	var age: float = 0.0
	var dirty: bool = false
	var max_hp: float = 0.0
	var dot_src: String = ""


static func get_instance(tree: SceneTree) -> Node2D:
	if _instance != null and is_instance_valid(_instance) and not _instance.is_queued_for_deletion():
		return _instance
	if tree == null or tree.current_scene == null:
		return null
	var n := Node2D.new()
	n.set_script(load("res://scripts/damage_numbers.gd"))
	n.name = "DamageNumbers"
	tree.current_scene.add_child.call_deferred(n)
	_instance = n
	return n


const UiHideScript := preload("res://scripts/ui_hide.gd")


const ABOVE_WEAPON_FX_Z := 28


func _init() -> void:
	z_index = ABOVE_WEAPON_FX_Z
	var th: Theme = ThemeDB.get_project_theme()
	if th != null and th.has_font("font", "Label"):
		_font = th.get_font("font", "Label")
	if _font == null:
		_font = ThemeDB.fallback_font


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for e in _list:
			RenderingServer.free_rid(e.ci)
		_list.clear()
		_entries.clear()
		for key in _free:
			for ci: RID in _free[key]:
				RenderingServer.free_rid(ci)
		_free.clear()
		_free_count = 0


func spawn(target: Node2D, offset: Vector2, text: String, color: Color) -> int:
	return _spawn_entry(target, offset, target.global_position + offset if is_instance_valid(target) else Vector2.ZERO, true, text, color)


func spawn_fixed(target: Node2D, world_pos: Vector2, text: String, color: Color) -> int:
	return _spawn_at(target, world_pos, text, color)


func _spawn_at(target: Node2D, world_pos: Vector2, text: String, color: Color) -> int:
	if follow_targets and target != null and is_instance_valid(target):
		return _spawn_entry(target, world_pos - PhysicsInterp.visual_position(target), world_pos, true, text, color)
	return _spawn_entry(target, Vector2.ZERO, world_pos, false, text, color)


func spawn_fixed_capped(target: Node2D, world_pos: Vector2, text: String, color: Color, ids: Array[int], max_live: int) -> void:
	var w: int = 0
	for i in range(ids.size()):
		var id: int = ids[i]
		if _entries.has(id):
			ids[w] = id
			w += 1
	if w != ids.size():
		ids.resize(w)
	while not ids.is_empty() and ids.size() >= max_live:
		remove(ids.pop_front())
	ids.append(_spawn_at(target, world_pos, text, color))


static func color_for(kind: int, dot_src: String = "") -> Color:
	if kind == KIND_CRIT:
		return HudTheme.DMG_CRIT
	if kind == KIND_DOT:
		var s: String = dot_src.trim_prefix("dot:")
		if s == "zehir" or s == "ari_zehri":
			return HudTheme.DMG_DOT_POISON
		if s == "yanma" or s == "shaman_pasif":
			return HudTheme.DMG_DOT_BURN
		if s == "kanama":
			return HudTheme.DMG_DOT_BLEED
		return HudTheme.DMG_DOT
	return HudTheme.DMG_HIT


static func alpha_mul_for(kind: int, value: int, max_hp: float) -> float:
	if kind == KIND_DOT:
		return DOT_ALPHA
	if kind == KIND_HIT and max_hp > 0.0 and float(value) < max_hp * SMALL_HIT_FRACTION:
		return SMALL_ALPHA
	return 1.0


func spawn_hit(target: Node2D, anchor: Vector2, amount: int, kind: int, ids: Array[int], max_live: int, max_hp: float = 0.0, dot_src: String = "") -> void:
	amount = maxi(1, amount)
	var w: int = 0
	for i in range(ids.size()):
		var id: int = ids[i]
		if _entries.has(id):
			ids[w] = id
			w += 1
	if w != ids.size():
		ids.resize(w)
	var sep: bool = separate_hits
	if sep:
		max_live = maxi(max_live, SEPARATE_MAX_LIVE)
	if kind != KIND_CRIT and not sep and not ids.is_empty():
		var last: Entry = _entries.get(ids[ids.size() - 1])
		if last != null and last.kind == kind and last.age < MERGE_WINDOW and last.dot_src == dot_src:
			last.value += amount
			last.alpha_mul = alpha_mul_for(kind, last.value, last.max_hp)
			last.alpha = -1.0
			last.dirty = true
			return
	var new_mul: float = alpha_mul_for(kind, amount, max_hp)
	var sc: Vector2 = SEPARATE_SCATTER if sep else HIT_SCATTER
	var jitter := Vector2(randf_range(-sc.x, sc.x), randf_range(-sc.y, sc.y))
	var spot: Vector2 = _free_spot(anchor + jitter)
	if _spot_blocked and new_mul < 1.0 and kind != KIND_CRIT and not sep:
		return
	if _list.size() >= SCREEN_BUDGET and not _make_room(kind, new_mul):
		return
	while not ids.is_empty() and ids.size() >= max_live:
		remove(ids.pop_front())
	var k: int = clampi(kind, 0, KIND_LIFE.size() - 1)
	var id: int = _spawn_at(target, spot, str(amount), color_for(kind, dot_src))
	var e: Entry = _entries[id]
	e.kind = kind
	e.value = amount
	e.tscale = LIFETIME / KIND_LIFE[k]
	e.rise_mul = KIND_RISE[k]
	e.pop = KIND_POP[k]
	e.max_hp = max_hp
	e.dot_src = dot_src
	e.alpha_mul = new_mul
	e.alpha = -1.0
	_apply(e)
	ids.append(id)


var _spot_blocked: bool = false


func _free_spot(pos: Vector2) -> Vector2:
	_spot_blocked = false
	for t in range(OVERLAP_TRIES + 1):
		var hit: bool = false
		for e in _list:
			if not e.shown or e.fade_t > TOTAL_TIME * 0.85:
				continue
			var p: Vector2 = e.origin - Vector2(0.0, _rise_of(e.rise_t, e.rise_mul) + e.lift)
			if absf(p.x - pos.x) < OVERLAP_W and absf(p.y - pos.y) < OVERLAP_H:
				hit = true
				break
		if not hit:
			return pos
		if t < OVERLAP_TRIES:
			pos.y -= OVERLAP_H
	_spot_blocked = true
	return pos


func _make_room(kind: int, new_mul: float) -> bool:
	if new_mul < 1.0 and kind != KIND_CRIT:
		return false
	var center := Vector2.INF
	var vp := get_viewport()
	if vp != null:
		var cam := vp.get_camera_2d()
		if cam != null:
			center = cam.get_screen_center_position()
	var victim: Entry = null
	var best: float = -1.0
	var oldest_crit: Entry = null
	for e in _list:
		var score: float = e.fade_t / TOTAL_TIME
		if e.kind == KIND_CRIT:
			if oldest_crit == null or e.fade_t > oldest_crit.fade_t:
				oldest_crit = e
			continue
		if center != Vector2.INF:
			score += e.origin.distance_to(center) / BUDGET_DIST_NORM
		if e.alpha_mul < 1.0:
			score += 1.0
		if score > best:
			best = score
			victim = e
	if victim == null and kind == KIND_CRIT:
		victim = oldest_crit
	if victim == null:
		return false
	_release(victim)
	return true


func _spawn_entry(target: Node2D, offset: Vector2, origin: Vector2, follow: bool, text: String, color: Color) -> int:
	var id: int = _next_id
	_next_id += 1
	var e := Entry.new()
	e.id = id
	e.target = target
	e.offset = offset
	e.origin = origin
	e.follow = follow
	e.key = text if color == Color.WHITE else "%s|%d" % [text, color.to_rgba32()]
	var pooled: Variant = _free.get(e.key)
	if pooled != null and not (pooled as Array).is_empty():
		e.ci = (pooled as Array).pop_back()
		_free_count -= 1
		RenderingServer.canvas_item_set_parent(e.ci, get_canvas_item())
		RenderingServer.canvas_item_set_visible(e.ci, true)
	else:
		e.ci = RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_parent(e.ci, get_canvas_item())
		_paint(e.ci, text, color)
	_apply(e)
	_entries[id] = e
	e.slot = _list.size()
	_list.append(e)
	return id


func is_alive(id: int) -> bool:
	return _entries.has(id)


func call_later(delay: float, c: Callable) -> void:
	_delayed.append([maxf(delay, 0.0), c])


func _run_delayed(delta: float) -> void:
	var i: int = 0
	while i < _delayed.size():
		var item: Array = _delayed[i]
		var left: float = float(item[0]) - delta
		if left > 0.0:
			item[0] = left
			i += 1
			continue
		_delayed.remove_at(i)
		var c: Callable = item[1]
		if c.is_valid():
			c.call()


func push_up(id: int, amount: float) -> void:
	var e: Entry = _entries.get(id)
	if e != null:
		e.lift_target += amount


func remove(id: int) -> void:
	var e: Entry = _entries.get(id)
	if e == null:
		return
	_release(e)


func _release(e: Entry) -> void:
	var last: Entry = _list.pop_back()
	if last != e:
		_list[e.slot] = last
		last.slot = e.slot
	_entries.erase(e.id)
	if _free_count < FREE_MAX:
		RenderingServer.canvas_item_set_visible(e.ci, false)
		var arr: Variant = _free.get(e.key)
		if arr == null:
			arr = []
			_free[e.key] = arr
		(arr as Array).append(e.ci)
		_free_count += 1
	else:
		RenderingServer.free_rid(e.ci)


func update_text(id: int, text: String, color: Color) -> void:
	var e: Entry = _entries.get(id)
	if e == null:
		return
	RenderingServer.canvas_item_clear(e.ci)
	_paint(e.ci, text, color)
	e.key = text if color == Color.WHITE else "%s|%d" % [text, color.to_rgba32()]
	e.fade_from = _alpha_of(e.fade_t, e.fade_from)
	e.fade_t = 0.0


func _paint(ci: RID, text: String, color: Color) -> void:
	var tl: TextLine = _line_cache.get(text)
	if tl == null:
		if _line_cache.size() >= LINE_CACHE_MAX:
			_line_cache.clear()
		tl = TextLine.new()
		tl.add_string(text, _font, FONT_SIZE)
		tl.width = BOX_WIDTH
		tl.alignment = HORIZONTAL_ALIGNMENT_CENTER
		_line_cache[text] = tl
	for off in OUTLINE_OFFSETS:
		tl.draw(ci, BOX_POS + off, OUTLINE_COLOR)
	tl.draw(ci, BOX_POS, color)


static func _alpha_of(t: float, a0: float) -> float:
	if t < FADE_IN_DURATION:
		return a0 + (1.0 - a0) * (t / FADE_IN_DURATION)
	t -= FADE_IN_DURATION
	if t < HOLD:
		return 1.0
	t -= HOLD
	if t < FADE_OUT:
		return cos((t / FADE_OUT) * PI * 0.5)
	return 0.0


static func _rise_of(rise_t: float, mul: float) -> float:
	var u: float = minf(1.0, rise_t / (LIFETIME * RISE_TIME))
	var v: float = 1.0 - u
	return RISE * mul * (1.0 - v * v * v)


static func _key_of(text: String, color: Color) -> String:
	return text if color == Color.WHITE else "%s|%d" % [text, color.to_rgba32()]


func _repaint(e: Entry) -> void:
	e.dirty = false
	var text: String = str(e.value)
	var color: Color = color_for(e.kind, e.dot_src)
	RenderingServer.canvas_item_clear(e.ci)
	_paint(e.ci, text, color)
	e.key = _key_of(text, color)


func _apply(e: Entry) -> void:
	var visible_now: bool = e.target == null or VisionFogScript.fog_visibility_of(e.target) >= VisionFogScript.SIDE_ELEMENT_MIN_VISIBILITY
	if visible_now != e.shown:
		e.shown = visible_now
		RenderingServer.canvas_item_set_visible(e.ci, visible_now)
	if visible_now:
		_place(e)


func _place(e: Entry) -> void:
	var rise_t: float = e.rise_t
	var sc: float = 1.0
	if e.pop and rise_t < POP_TIME:
		var k: float = 1.0 - rise_t / POP_TIME
		sc = 1.0 + (POP_SCALE - 1.0) * k * k
	RenderingServer.canvas_item_set_transform(e.ci, Transform2D(0.0, Vector2(sc, sc), 0.0, e.origin - Vector2(0.0, _rise_of(rise_t, e.rise_mul) + e.lift)))
	var a: float = _alpha_of(e.fade_t, e.fade_from)
	if a != e.alpha:
		e.alpha = a
		RenderingServer.canvas_item_set_modulate(e.ci, Color(1, 1, 1, a * e.alpha_mul))


func _process(delta: float) -> void:
	if not _delayed.is_empty():
		_run_delayed(delta)
	var n: int = _list.size()
	if n == 0:
		return
	var i: int = 0
	while i < n:
		var e: Entry = _list[i]
		var d: float = delta * e.tscale
		var fade_t: float = e.fade_t + d
		e.fade_t = fade_t
		if fade_t >= TOTAL_TIME:
			_release(e)
			n -= 1
			continue
		e.age += delta
		e.rise_t = minf(e.rise_t + d, LIFETIME)
		if e.dirty:
			_repaint(e)
		if e.lift != e.lift_target:
			e.lift = move_toward(e.lift, e.lift_target, maxf(0.5, absf(e.lift_target - e.lift) * LIFT_SMOOTH * delta))
		var tgt = e.target
		if tgt != null:
			if not is_instance_valid(tgt):
				e.target = null
				tgt = null
			elif e.follow:
				e.origin = PhysicsInterp.visual_position(tgt) + e.offset
		var visible_now: bool = tgt == null or float(tgt.get_meta(VIS_META, 1.0)) >= MIN_VISIBILITY
		if visible_now != e.shown:
			e.shown = visible_now
			RenderingServer.canvas_item_set_visible(e.ci, visible_now)
		if visible_now:
			_place(e)
		i += 1
