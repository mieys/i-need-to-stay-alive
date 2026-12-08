extends Node2D


const BondMath := preload("res://scripts/melek_bond_math.gd")
const RibbonScript := preload("res://scripts/melek_bond_ribbon.gd")
const JointScript := preload("res://scripts/melek_bond_joint.gd")
const CastClock := preload("res://scripts/melek_cast_clock.gd")
const RING_TEX := {
	"heal": preload("res://assets/fx/melek_bond/ring_heal.png"),
	"shield": preload("res://assets/fx/melek_bond/ring_shield.png"),
}
const GLYPH_TEX: Texture2D = preload("res://assets/fx/melek_bond/glyphs.png")
const GLYPH_N := 11
const MAX_LIFETIME := 9.0
const WAIST_ROW := 3.5
const CHEST := Vector2(1.5, -5.5)
const RING_HFRAMES := 39
const RING_LOOP := 12
const RING_BRIGHT0 := 12
const RING_OPEN0 := 24
const RING_CLOSE0 := 26
const RING_CLOSE_N := 6
const RING_ECHO0 := 32
const RING_ECHO_N := 7
const GLYPH_LIFE := 8.0 / BondMath.PROTO_FPS
const STAR_LIFE := 4.0 / BondMath.PROTO_FPS
const BUBBLE_JOINT_ENABLED := true
const BUBBLE_RIM_PX := 10.5
const BUBBLE_GROW_R := [3.0, 5.0, 9.0, 10.0, 10.0, 11.0, 11.0, 11.0, 11.0, 11.0]
const CONTACT_AIM_UP := 30.0
const RIPPLE_TIME := 0.42
const POUR_TIME := 0.38
const ARMOR_EVO := "melek_e1"

var kind: String = "heal"
var caster: Node2D = null
var glow_color: Color:
	get:
		return BondMath.palette(kind)[3]

var pulses_received: int = 0
var _t: float = 0.0
var _connected: bool = false
var _stopping: bool = false
var _stop_t: float = 0.0
var _bright_until: float = -1.0
var _pulses: Array[float] = []
var _echoes: Array[float] = []
var _glyphs: Array = []
var _ring_back: Sprite2D
var _ring_front: Sprite2D
var _echo_back: Sprite2D
var _echo_front: Sprite2D
var _ribbon: Node2D = null
var _bubble_mode: bool = false
var _conn_t: float = -1.0
var _pour_t: float = -10.0
var _ripples: Array[float] = []
var _joint: Node2D = null
var _clock: RefCounted = CastClock.new()


static func pulse_on(target: Node, p_kind: String) -> bool:
	if target == null or not is_instance_valid(target) or not ("_ally_aura_fx" in target):
		return false
	var reg: Dictionary = target.get("_ally_aura_fx")
	var b: Variant = reg.get(p_kind, null)
	if b == null or not is_instance_valid(b) or not (b as Object).has_method("pulse"):
		return false
	(b as Object).call("pulse")
	return true


func setup(p_kind: String, p_caster: Node2D, hand_code: int = 0) -> void:
	kind = "shield" if p_kind == "shield" else "heal"
	caster = p_caster
	_clock.setup(hand_code)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var tex: Texture2D = RING_TEX[kind]
	_ring_back = _make_ring_sprite(tex, -1)
	_ring_front = _make_ring_sprite(tex, 0)
	_echo_back = _make_ring_sprite(tex, -1)
	_echo_front = _make_ring_sprite(tex, 0)
	if caster != null and is_instance_valid(caster):
		_ribbon = RibbonScript.new()
		_ribbon.setup(self, kind)
		var scene_root: Node = get_tree().current_scene if get_tree().current_scene != null else get_tree().root
		scene_root.add_child(_ribbon)
	_bubble_mode = _decide_bubble_mode()
	if _bubble_mode:
		_joint = JointScript.new()
		_joint.set("bond", self)
		add_child(_joint)
		_notify_bubble()
	_update_ring_position()
	_update_ring_frames()


func _exit_tree() -> void:
	if _ribbon != null and is_instance_valid(_ribbon):
		_ribbon.queue_free()
	_ribbon = null


func _make_ring_sprite(tex: Texture2D, z: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.hframes = RING_HFRAMES
	s.vframes = 2
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.z_index = z
	s.visible = false
	add_child(s)
	return s


func pulse() -> void:
	if _stopping or not _connected:
		return
	pulses_received += 1
	if _ribbon == null or not is_instance_valid(_ribbon):
		_arrive("plus" if kind == "heal" else "crystal")
		return
	_pulses.append(_t)


func stop_aura() -> void:
	if _stopping:
		return
	_stopping = true
	_stop_t = _t
	_notify_bubble()


func is_connected_bond() -> bool:
	return _connected


func is_stopping() -> bool:
	return _stopping


func pulse_count() -> int:
	return _pulses.size()


func time_alive() -> float:
	return _t


func head_time() -> float:
	return BondMath.CAST_FLIGHT if _clock.active() else BondMath.HEAD_TIME


func form_time() -> float:
	return _t - (BondMath.CAST_SEND if _clock.active() else 0.0)


func in_halo() -> bool:
	return _clock.landed(_t)


func halo_side_point(toward: Vector2) -> Vector2:
	if in_halo() or caster == null or not is_instance_valid(caster):
		return toward
	return caster.global_position + Vector2(BondMath.cast_side(_clock.code) * 1000.0, 0.0)


func root_world(halo: Vector2) -> Vector2:
	return _clock.root(caster, _t, halo)


func dissolve_amount() -> float:
	return 0.0 if not _stopping else clampf((_t - _stop_t) / BondMath.DISSOLVE_TIME, 0.0, 1.0)


func packets_at(total: float, head: float) -> Array:
	var out: Array = []
	for t0: float in _pulses:
		var c: float = (_t - t0) * BondMath.WAVE_SPEED
		if c >= -6.0 and c <= total + 10.0:
			out.append(Vector2(c, 1.0))
	var since: float = form_time() - head_time()
	if since >= -2.0 / BondMath.PROTO_FPS and since < 1.0 / BondMath.PROTO_FPS:
		out.append(Vector2(minf(head, total), 0.8))
	if _clock.active() and in_halo():
		var settle: float = (_t - _clock.land_t) * BondMath.WAVE_SPEED
		if settle <= total + 10.0:
			out.append(Vector2(settle, 0.9))
	return out


func _process(delta: float) -> void:
	_t += delta
	if not _stopping and (_t >= MAX_LIFETIME or (caster != null and not is_instance_valid(caster))):
		stop_aura()
	_clock.update(caster, _t)
	if not _connected and not _stopping and form_time() >= head_time():
		_connected = true
		_conn_t = _t
		_arrive("plus_big" if kind == "heal" else "star")
	var total: float = float(_ribbon.get("last_total")) if _ribbon != null and is_instance_valid(_ribbon) else 0.0
	for i in range(_pulses.size() - 1, -1, -1):
		if total > 0.0 and (_t - _pulses[i]) * BondMath.WAVE_SPEED >= total:
			_pulses.remove_at(i)
			_arrive("plus" if kind == "heal" else "crystal")
	for i in range(_ripples.size() - 1, -1, -1):
		if _t - _ripples[i] > RIPPLE_TIME:
			_ripples.remove_at(i)
	_update_ring_position()
	_update_ring_frames()
	_update_glyphs()
	var done_t: float = maxf(BondMath.DISSOLVE_TIME, float(RING_CLOSE_N + 1) / BondMath.PROTO_FPS)
	if _stopping and _t - _stop_t >= done_t and _glyphs.is_empty() and _echoes.is_empty():
		queue_free()


func _arrive(glyph: String) -> void:
	_bright_until = _t + BondMath.BRIGHT_TIME
	_echoes.append(_t)
	_spawn_glyph(glyph)
	if _bubble_mode:
		_ripples.append(_t)
		if glyph != "star":
			_pour_t = _t
			var sv: Node = _shield_visual()
			if sv != null and sv.has_method("pour"):
				sv.call("pour")


func _body_sprite() -> Node2D:
	var p: Node = get_parent()
	if p == null:
		return null
	return p.get_node_or_null("AnimatedSprite2D") as Node2D


func _body_local(rel: Vector2) -> Vector2:
	var s: Node2D = _body_sprite()
	if s == null:
		return Vector2.ZERO
	var off: Variant = s.get("offset")
	return s.position + ((off as Vector2) if off is Vector2 else Vector2.ZERO) * s.scale + rel * s.scale


func _local_px_scale() -> float:
	var p: Node2D = get_parent() as Node2D
	var gs: float = absf(p.global_scale.x) if p != null else 1.0
	return BondMath.TEXEL_W / maxf(gs, 0.0001)


func _update_ring_position() -> void:
	var w: Vector2 = _body_local(Vector2(0.0, WAIST_ROW))
	var sc := Vector2.ONE * _local_px_scale()
	for s: Sprite2D in [_ring_back, _ring_front, _echo_back, _echo_front]:
		s.position = w
		s.scale = sc


func ring_world_center() -> Vector2:
	return to_global(_body_local(Vector2(0.0, WAIST_ROW)))


func ring_frame_now() -> int:
	if not _connected:
		return -1
	if _stopping:
		var k: int = int((_t - _stop_t) * BondMath.PROTO_FPS)
		return -1 if k >= RING_CLOSE_N else RING_CLOSE0 + k
	var since: float = form_time() - head_time()
	if since < 2.0 / BondMath.PROTO_FPS:
		return RING_OPEN0 + clampi(int(since * BondMath.PROTO_FPS), 0, 1)
	var loop_i: int = int(_t * BondMath.PROTO_FPS) % RING_LOOP
	return (RING_BRIGHT0 if _t < _bright_until else 0) + loop_i


func _update_ring_frames() -> void:
	var f: int = ring_frame_now()
	_ring_back.visible = f >= 0
	_ring_front.visible = f >= 0
	if f >= 0:
		_ring_back.frame = f
		_ring_front.frame = RING_HFRAMES + f
	for i in range(_echoes.size() - 1, -1, -1):
		if int((_t - _echoes[i]) * BondMath.PROTO_FPS) >= RING_ECHO_N:
			_echoes.remove_at(i)
	_echo_back.visible = not _echoes.is_empty()
	_echo_front.visible = not _echoes.is_empty()
	if not _echoes.is_empty():
		var k: int = clampi(int((_t - _echoes[_echoes.size() - 1]) * BondMath.PROTO_FPS), 0, RING_ECHO_N - 1)
		_echo_back.frame = RING_ECHO0 + k
		_echo_front.frame = RING_HFRAMES + RING_ECHO0 + k
	if _bubble_mode:
		for s: Sprite2D in [_ring_back, _ring_front, _echo_back, _echo_front]:
			s.visible = false


func _spawn_glyph(glyph: String) -> void:
	var s := Sprite2D.new()
	s.texture = GLYPH_TEX
	s.hframes = GLYPH_N
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.z_index = 60
	add_child(s)
	_glyphs.append([s, _t, glyph])
	_update_glyphs()


func glyph_count() -> int:
	return _glyphs.size()


func _update_glyphs() -> void:
	var sc: float = _local_px_scale()
	var base: Vector2 = _body_local(CHEST)
	for i in range(_glyphs.size() - 1, -1, -1):
		var e: Array = _glyphs[i]
		var s: Sprite2D = e[0]
		var glyph: String = e[2]
		var age: float = _t - float(e[1])
		var life: float = STAR_LIFE if glyph == "star" else GLYPH_LIFE
		if age >= life or not is_instance_valid(s):
			if is_instance_valid(s):
				s.queue_free()
			_glyphs.remove_at(i)
			continue
		var k: int = int(age * BondMath.PROTO_FPS)
		s.frame = BondMath.glyph_frame(glyph, k)
		s.scale = Vector2.ONE * sc
		var dy: float = 1.0 if glyph == "star" else -float(k) * (1.2 if glyph == "crystal" else 1.3)
		s.position = base + Vector2(0.0, dy) * sc


func _decide_bubble_mode() -> bool:
	if not BUBBLE_JOINT_ENABLED or kind != "shield" or caster == null or not is_instance_valid(caster):
		return false
	var p: Node = get_parent()
	if p == null or p.get_node_or_null("ShieldVisual/BubbleSprite") == null:
		return false
	var m: Variant = p.get("item_shield_max")
	return m != null and float(m) > 0.0


func holds_bubble() -> bool:
	return _bubble_mode and not _stopping


func is_bubble_mode() -> bool:
	return _bubble_mode


func armor_wrap() -> bool:
	if caster == null or not is_instance_valid(caster) or not caster.has_method("has_evo"):
		return false
	return bool(caster.call("has_evo", ARMOR_EVO))


func _notify_bubble() -> void:
	var p: Node = get_parent()
	if p != null and p.has_method("refresh_bond_bubble"):
		p.call_deferred("refresh_bond_bubble")


func _shield_visual() -> Node:
	var p: Node = get_parent()
	return p.get_node_or_null("ShieldVisual") if p != null else null


func _bubble_sprite() -> AnimatedSprite2D:
	var p: Node = get_parent()
	return p.get_node_or_null("ShieldVisual/BubbleSprite") as AnimatedSprite2D if p != null else null


func bubble_rim_px() -> float:
	var b: AnimatedSprite2D = _bubble_sprite()
	if b != null and b.animation == &"grow":
		return float(BUBBLE_GROW_R[clampi(b.frame, 0, BUBBLE_GROW_R.size() - 1)]) - 0.5
	return BUBBLE_RIM_PX


func contact_world() -> Vector2:
	var b: AnimatedSprite2D = _bubble_sprite()
	if b == null:
		return ring_world_center()
	var c: Vector2 = b.global_position
	var aim: Vector2 = c + Vector2(-1.0, -0.4)
	if caster != null and is_instance_valid(caster):
		aim = caster.global_position - Vector2(0.0, CONTACT_AIM_UP)
	var dir: Vector2 = (aim - c).normalized() if aim.distance_squared_to(c) > 0.01 else Vector2.LEFT
	return c + dir * (bubble_rim_px() - 0.5) * absf(b.global_scale.x)


func rope_end_world() -> Variant:
	if not _bubble_mode or caster == null or not is_instance_valid(caster):
		return null
	return contact_world()


func joint_state() -> Dictionary:
	var b: AnimatedSprite2D = _bubble_sprite()
	if not _bubble_mode or b == null:
		return {}
	var c: Vector2 = to_local(b.global_position)
	var g: float = clampf(1.0 - (_t - _pour_t) / POUR_TIME, 0.0, 1.0)
	var own: float = maxf(absf(global_scale.x), 0.0001)
	return {
		"c": c,
		"bp": absf(b.global_scale.x) / own,
		"rim": bubble_rim_px(),
		"a0": (to_local(contact_world()) - c).angle(),
		"tx": _local_px_scale(),
		"t": _t,
		"conn_t": _conn_t,
		"stop_t": _stop_t if _stopping else -1.0,
		"glow": g * g,
		"ripples": _ripples,
		"wrap": armor_wrap(),
	}
