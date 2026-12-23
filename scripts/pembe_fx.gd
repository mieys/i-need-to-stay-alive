class_name PembeFx
extends RefCounted


const PembeMath := preload("res://scripts/pembe_math.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const PembeWallScript := preload("res://scripts/pembe_wall.gd")
const PembeTintScript := preload("res://scripts/pembe_screen_tint.gd")
const PxShader: Shader = preload("res://shaders/pembe_px.gdshader")
const BeamShader: Shader = preload("res://shaders/pembe_isin.gdshader")
const GlowShader: Shader = preload("res://shaders/pembe_glow.gdshader")
const DiscShader: Shader = preload("res://shaders/pembe_disk.gdshader")
const TrailShader: Shader = preload("res://shaders/pembe_disk_iz.gdshader")
const FxGlowAuto := preload("res://scripts/fx_glow_auto.gd")
const FxPixelGlow := preload("res://scripts/fx_pixel_glow.gd")
const BladeTex: Texture2D = preload("res://assets/fx/pembe/diken_16.png")
const LightScript := preload("res://scripts/pembe_light.gd")
const LightSegScript := preload("res://scripts/pembe_light_seg.gd")
const PembeSfx := preload("res://scripts/pembe_sfx.gd")

const WT := PembeMath.WORLD_TEXEL
const DRIVER_NAME := "PembeFxDriver"
const FX_Z := 19
const BLADE_CELL := 17
const BLADE_BACK := 7.0
const BLADE_GLOW_HALF := 5.0
const BLADE_ARC_SIDE := 2.5
const BLADE_ARC_LIFT := 1.5
const BLADE_STICK := 0.12
const BLADE_CRUMB := 0.18
const R_CHARGE_T := 0.2
const R_FIRE_T := 0.45
const R_RING_T := 0.32
const R_ROOT_R := 3.6
const R_DIS_MAX := 64
const R_DIS_EDGE_MAX := 24
const R_DIS_VIS := 700.0
const R_DIS_SCAN := 0.1
const R_DIS_RATE := 90.0
const R_DIS_RATE_MIN := 20.0
const R_DIS_BUDGET := 1440.0
const R_DIS_CAP := 700


static func ensure_driver(owner: Node2D) -> Node:
	if owner == null:
		return null
	var d: Node = owner.get_node_or_null(DRIVER_NAME)
	if d == null:
		d = Driver.new()
		d.name = DRIVER_NAME
		owner.add_child(d)
	return d


static func tint(shift: float, a: float) -> Color:
	return Color(0.0, (shift + 0.5) / 1.5, 0.0, clampf(a, 0.0, 1.0))


static func glow_color(c: Color) -> Color:
	if c.r < 0.004 and c.b < 0.004 and c.g > 0.0:
		return Color(PembeMath.C_MID, c.a)
	return c


static func line_px(a: Vector2, b: Vector2) -> Array[Vector2i]:
	var x0: int = roundi(a.x)
	var y0: int = roundi(a.y)
	var x1: int = roundi(b.x)
	var y1: int = roundi(b.y)
	var dx: int = absi(x1 - x0)
	var dy: int = -absi(y1 - y0)
	var sx: int = 1 if x0 < x1 else -1
	var sy: int = 1 if y0 < y1 else -1
	var err: int = dx + dy
	var out: Array[Vector2i] = []
	var guard: int = 0
	while guard < 4096:
		guard += 1
		out.append(Vector2i(x0, y0))
		if x0 == x1 and y0 == y1:
			break
		var e2: int = 2 * err
		if e2 >= dy:
			err += dy
			x0 += sx
		if e2 <= dx:
			err += dx
			y0 += sy
	return out


static var _sil_img: Dictionary = {}
static var _sil_pts: Dictionary = {}
static var _sil_loc: Dictionary = {}


static func sprite_edge_points(spr: Sprite2D) -> PackedVector2Array:
	var tex: Texture2D = spr.texture
	var full := Rect2(Vector2.ZERO, tex.get_size())
	if spr.region_enabled:
		full = spr.region_rect
	var fw: int = int(full.size.x / spr.hframes)
	var fh: int = int(full.size.y / spr.vframes)
	var fc: Vector2i = spr.frame_coords
	var rid: int = tex.get_rid().get_id()
	var key: String = "%d:%d:%d:%d:%d" % [rid, fc.x, fc.y, int(full.position.x), int(full.position.y)]
	if _sil_pts.has(key):
		return _sil_pts[key]
	var img: Image = _sil_img.get(rid, null)
	if img == null:
		img = tex.get_image()
		if img != null and img.is_compressed():
			img.decompress()
		_sil_img[rid] = img
	var pts := PackedVector2Array()
	if img != null:
		var x0: int = int(full.position.x) + fc.x * fw
		var y0: int = int(full.position.y) + fc.y * fh
		for y in fh:
			for x in fw:
				if img.get_pixel(x0 + x, y0 + y).a < 0.5:
					continue
				var edge: bool = false
				for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nx: int = x + o.x
					var ny: int = y + o.y
					if nx < 0 or ny < 0 or nx >= fw or ny >= fh or img.get_pixel(x0 + nx, y0 + ny).a < 0.5:
						edge = true
						break
				if edge:
					pts.append(Vector2(x, y))
	_sil_pts[key] = pts
	return pts


static func sprite_edge_local(spr: Sprite2D) -> Array:
	var rect: Rect2 = spr.get_rect()
	var key: Array = [spr.texture.get_rid(), spr.frame_coords, spr.region_rect if spr.region_enabled else Rect2(), rect, spr.flip_h, spr.flip_v]
	if _sil_loc.has(key):
		return _sil_loc[key]
	var loc := PackedVector2Array()
	var cen := Vector2.ZERO
	for q: Vector2 in sprite_edge_points(spr):
		var lx: float = (rect.size.x - 1.0 - q.x) if spr.flip_h else q.x
		var ly: float = (rect.size.y - 1.0 - q.y) if spr.flip_v else q.y
		var l := rect.position + Vector2(lx + 0.5, ly + 0.5)
		loc.append(l)
		cen += l
	var out: Array = [loc, cen / maxf(1.0, loc.size())]
	_sil_loc[key] = out
	return out


static func dis_rate(targets: int) -> float:
	return clampf(R_DIS_BUDGET / maxf(1.0, targets), R_DIS_RATE_MIN, R_DIS_RATE)


static func make_layer(parent: Node, layer_name: String, z: int) -> Node2D:
	var root := Node2D.new()
	root.name = layer_name
	root.top_level = true
	root.z_as_relative = false
	root.z_index = z
	root.global_position = Vector2.ZERO
	var bbc := BackBufferCopy.new()
	bbc.copy_mode = BackBufferCopy.COPY_MODE_RECT
	root.add_child(bbc)
	var glow := Node2D.new()
	glow.name = "Glow"
	glow.scale = Vector2(WT, WT)
	glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var gmat := ShaderMaterial.new()
	gmat.shader = GlowShader
	gmat.set_shader_parameter("glow", FxPixelGlow.GLOW)
	gmat.set_shader_parameter("breath_speed", FxPixelGlow.BREATH)
	glow.material = gmat
	root.add_child(glow)
	var drawer := Node2D.new()
	drawer.name = "Px"
	drawer.scale = Vector2(WT, WT)
	drawer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var mat := ShaderMaterial.new()
	mat.shader = PxShader
	drawer.material = mat
	root.add_child(drawer)
	parent.add_child(root)
	return root


class Driver extends Node:
	var host: Node2D = null
	var canvas: Node2D = null
	var under: Node2D = null
	var beam_root: Node2D = null
	var beam: Node2D = null
	var beam_mat: ShaderMaterial = null
	var disc: Node2D = null
	var disc_mat: ShaderMaterial = null
	var trail: Node2D = null
	var trail_mat: ShaderMaterial = null
	var disc_light: Node2D = null
	var form_light: Node2D = null
	var beam_light: Node2D = null
	var _t: float = 0.0
	var _e_on: bool = false
	var _r_on: bool = false
	var _r_t: float = -1.0
	var _r_end_t: float = -1.0
	var _r_angle: float = 0.0
	var _r_angle_shown: float = 0.0
	var _hist: Array = []
	var _disc_t: float = 0.0
	var _disc_out: float = 0.0
	var _blades: Array = []
	var _hits: Array = []
	var _dis: Array = []
	var _dis_targets: Array = []
	var _dis_scan: float = 0.0
	var _rng := RandomNumberGenerator.new()
	var _stream_left: float = 0.0
	var _stream_k: int = 0
	var _base_offset: Vector2 = Vector2.INF
	var _jx: int = 0
	var _r_sfx: AudioStreamPlayer2D = null
	var _r_crackle: AudioStreamPlayer2D = null
	var _snd_seq: int = -1
	var aim: Node2D = null
	var _c_on: bool = false
	var _c_t: float = 0.0

	func _ready() -> void:
		host = get_parent() as Node2D
		canvas = PembeFx.make_layer(self, "PembeFxTop", PembeFx.FX_Z)
		under = PembeFx.make_layer(self, "PembeFxUnder", 0)
		(canvas.get_node("Px") as Node2D).draw.connect(_draw_top)
		(under.get_node("Px") as Node2D).draw.connect(_draw_under)
		beam_root = Node2D.new()
		beam_root.name = "PembeBeam"
		beam_root.top_level = true
		beam_root.z_as_relative = false
		beam_root.z_index = PembeFx.FX_Z
		var bbc := BackBufferCopy.new()
		bbc.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
		beam_root.add_child(bbc)
		beam = Node2D.new()
		beam.name = "Beam"
		beam_mat = ShaderMaterial.new()
		beam_mat.shader = PembeFx.BeamShader
		beam_mat.set_shader_parameter("texel", PembeFx.WT)
		beam_mat.set_shader_parameter("glow", PembeFx.FxPixelGlow.GLOW if PembeFx.FxGlowAuto.enabled else 0.0)
		beam_mat.set_shader_parameter("breath_speed", PembeFx.FxPixelGlow.BREATH)
		beam.material = beam_mat
		beam.draw.connect(_draw_beam)
		beam_root.add_child(beam)
		add_child(beam_root)
		move_child(beam_root, 0)
		beam_root.visible = false
		_make_trail()
		disc_light = _make_light(PembeFx.LightScript, 30.0, PembeMath.LIGHT_COLOR)
		form_light = _make_light(PembeFx.LightScript, 46.0, Color(1.0, 0.62, 0.88))
		beam_light = _make_light(PembeFx.LightSegScript, 58.0, Color(1.0, 0.55, 0.85))

	func _make_light(scr: Script, r: float, col: Color) -> Node2D:
		var n := Node2D.new()
		n.set_script(scr)
		n.set("glow_radius", r)
		n.set("glow_color", col)
		n.set("glow_energy", 0.0)
		n.top_level = true
		add_child(n)
		return n

	func _exit_tree() -> void:
		if disc != null and is_instance_valid(disc):
			disc.queue_free()
		_restore_offset()
		_stop_r_sfx()

	func _start_r_sfx() -> void:
		_stop_r_sfx()
		_r_sfx = PembeSfx.play_at(self, PembeSfx.R_BEAM, _feet(), PembeSfx.R_BEAM_DB, 0.0)

	func _stop_r_sfx() -> void:
		if _r_sfx != null and is_instance_valid(_r_sfx):
			PembeSfx.fade_out(_r_sfx)
		_r_sfx = null
		if _r_crackle != null and is_instance_valid(_r_crackle):
			PembeSfx.fade_out(_r_crackle)
		_r_crackle = null

	func _state() -> Array:
		if host != null and is_instance_valid(host) and host.has_method("pembe_fx_state"):
			var s: Variant = host.call("pembe_fx_state")
			if s is Array and (s as Array).size() >= 3:
				return s
		return [false, false, 0.0, false]

	func _is_caster() -> bool:
		return host != null and host.is_in_group("player")

	func _anim() -> AnimatedSprite2D:
		var a: Variant = host.get("anim") if host != null else null
		return a as AnimatedSprite2D if a is AnimatedSprite2D and is_instance_valid(a) else null

	func _facing() -> String:
		var f: Variant = host.get("facing")
		if f is String and str(f) != "":
			return str(f)
		var a := _anim()
		if a != null:
			var an: String = str(a.animation)
			var i: int = an.rfind("_")
			if i >= 0:
				var s: String = an.substr(i + 1)
				if s in ["down", "up", "left", "right"]:
					return s
		return "down"

	func _feet() -> Vector2:
		return host.to_global(PembeMath.FEET_LOCAL)

	func _bob() -> int:
		var a := _anim()
		if a != null and str(a.animation).begins_with(PembeMath.FLY_HOVER_PREFIX):
			return int(PembeMath.FLY_BOB[a.frame % PembeMath.FLY_BOB.size()])
		return 0

	func _fly_world(p: Vector2) -> Vector2:
		var a := _anim()
		if a == null or a.sprite_frames == null or not PembeMath.is_fly_clip(str(a.animation)):
			return _feet() + p * PembeFx.WT
		var fs := Vector2(48.0, 80.0)
		var tex: Texture2D = a.sprite_frames.get_frame_texture(a.animation, a.frame)
		if tex != null:
			fs = tex.get_size()
		var cell: Vector2 = PembeMath.fly_point(p, _bob())
		return a.to_global(a.offset + cell - fs * 0.5)

	func _disc_local() -> Vector2:
		var a := _anim()
		var p: Vector2 = PembeMath.DISC_POS.get(_facing(), PembeMath.DISC_POS["down"])
		if not PembeMath.is_fly_clip(str(a.animation)):
			return a.offset + (a.to_local(_feet()) + p - a.offset - Vector2(0.0, PembeMath.R_HOVER * _hover_k())).round()
		var fs := Vector2(48.0, 80.0)
		var tex: Texture2D = a.sprite_frames.get_frame_texture(a.animation, a.frame)
		if tex != null:
			fs = tex.get_size()
		return a.offset + (PembeMath.fly_point(p, _bob()) - fs * 0.5).round()

	func _ensure_disc(a: AnimatedSprite2D) -> void:
		if disc != null and is_instance_valid(disc):
			return
		disc = Node2D.new()
		disc.name = "PembeDisc"
		disc.show_behind_parent = true
		disc_mat = ShaderMaterial.new()
		disc_mat.shader = PembeFx.DiscShader
		disc_mat.set_shader_parameter("thick", PembeMath.DISC_THICK)
		disc_mat.set_shader_parameter("glow", PembeFx.FxPixelGlow.GLOW if PembeFx.FxGlowAuto.enabled else 0.0)
		disc_mat.set_shader_parameter("breath_speed", PembeFx.FxPixelGlow.BREATH)
		disc.material = disc_mat
		disc.draw.connect(_draw_disc)
		a.add_child(disc)

	func _draw_disc() -> void:
		var h: Vector2 = (PembeMath.DISC_R * 1.2 + Vector2(6.0, 6.0)).ceil()
		disc.draw_rect(Rect2(-h, h * 2.0 + Vector2(0.0, PembeMath.DISC_THICK)), Color.WHITE)

	func _make_trail() -> void:
		trail = Node2D.new()
		trail.name = "PembeDiscTrail"
		trail.top_level = true
		trail.z_as_relative = false
		trail.z_index = 0
		trail.scale = Vector2(PembeFx.WT, PembeFx.WT)
		trail_mat = ShaderMaterial.new()
		trail_mat.shader = PembeFx.TrailShader
		trail_mat.set_shader_parameter("width", PembeMath.DISC_TRAIL_W)
		trail_mat.set_shader_parameter("squash", PembeMath.DISC_TRAIL_SQUASH)
		trail.material = trail_mat
		trail.visible = false
		trail.draw.connect(_draw_trail)
		add_child(trail)

	func _trail_at(ts: float) -> Vector2:
		for i in range(_hist.size() - 1, 0, -1):
			var t0: float = float(_hist[i - 1][0])
			if t0 <= ts:
				var span: float = float(_hist[i][0]) - t0
				return (_hist[i - 1][1] as Vector2).lerp(_hist[i][1], clampf((ts - t0) / span, 0.0, 1.0) if span > 0.0 else 1.0)
		return _hist[0][1]

	func _update_fly_shadow(k: float) -> void:
		var sh: Node = host.get_node_or_null("Shadow")
		if sh != null and sh.has_method("set_fly"):
			sh.call("set_fly", k, PembeMath.DISC_SHADOW_SCALE, PembeMath.DISC_SHADOW_DROP)

	func _draw_trail() -> void:
		trail.draw_rect(trail.get_meta(&"box", Rect2()), Color.WHITE)

	func _update_disc(delta: float) -> void:
		var a := _anim()
		if _e_on:
			_disc_t += delta
			_disc_out = PembeMath.DISC_OUT
		else:
			_disc_out = maxf(0.0, _disc_out - delta)
		var on: bool = _disc_out > 0.0 and a != null and a.sprite_frames != null
		if not on:
			_disc_t = 0.0
			_hist.clear()
			trail.visible = false
			_update_fly_shadow(0.0)
			if disc != null and is_instance_valid(disc):
				disc.visible = false
			return
		_ensure_disc(a)
		var out_k: float = _disc_out / PembeMath.DISC_OUT
		_update_fly_shadow(clampf(_disc_t / PembeMath.DISC_IN, 0.0, 1.0) * out_k)
		disc.visible = true
		disc.position = _disc_local()
		disc_mat.set_shader_parameter("radius", PembeMath.DISC_R * PembeMath.disc_grow(_disc_t) * (0.6 + 0.4 * out_k))
		disc_mat.set_shader_parameter("t", _t)
		disc_mat.set_shader_parameter("alpha_k", out_k)
		disc_mat.set_shader_parameter("flash", maxf(clampf(1.0 - _disc_t / (PembeMath.DISC_IN * 1.5), 0.0, 1.0), 0.7 * (1.0 - out_k)))
		var c: Vector2 = _feet() + (Vector2(PembeMath.DISC_POS["down"].x, PembeMath.DISC_POS["down"].y + PembeMath.DISC_THICK - PembeMath.R_HOVER * _hover_k())) * PembeFx.WT
		_hist.append([_t, c])
		while _hist.size() > 2 and float(_hist[1][0]) < _t - PembeMath.DISC_TRAIL_SPAN:
			_hist.pop_front()
		_update_trail(c, out_k)

	func _update_trail(c: Vector2, out_k: float) -> void:
		var base: Vector2 = (c / PembeFx.WT).floor()
		trail.global_position = base * PembeFx.WT
		trail.visible = true
		var pts := PackedVector2Array()
		var box := Rect2(c / PembeFx.WT - base, Vector2.ZERO)
		for i in PembeMath.DISC_TRAIL_N:
			var p: Vector2 = _trail_at(_t - PembeMath.DISC_TRAIL_SPAN * i / float(PembeMath.DISC_TRAIL_N - 1)) / PembeFx.WT - base
			pts.append(p)
			box = box.expand(p)
		trail_mat.set_shader_parameter("pts", pts)
		trail_mat.set_shader_parameter("alpha_k", out_k * clampf(_disc_t / PembeMath.DISC_IN, 0.0, 1.0))
		trail.set_meta(&"box", box.grow(PembeMath.DISC_TRAIL_W + 2.0))
		trail.queue_redraw()

	func _process(delta: float) -> void:
		if host == null or not is_instance_valid(host):
			return
		_t += delta
		var st: Array = _state()
		var dead: bool = host.get("is_dead") == true
		var e_now: bool = bool(st[0]) and not dead
		var r_now: bool = bool(st[1]) and not dead
		if e_now and not _e_on:
			_hist.clear()
			_disc_t = 0.0
			_pending.clear()
			_stream_left = PembeMath.E_SALVO_FIRST
		elif not e_now and _e_on:
			_pending.clear()
			aim_target = null
		_e_on = e_now
		if r_now and not _r_on:
			_r_t = 0.0
			_r_end_t = -1.0
			_r_angle_shown = float(st[2])
			_start_r_sfx()
		elif not r_now and _r_on:
			_r_end_t = 0.0
			_r_t = -1.0
			_stop_r_sfx()
		_r_on = r_now
		_r_angle = float(st[2])
		if _r_on and host.has_method("has_evo") and bool(host.call("has_evo", "pembe_r3")):
			PembeTintScript.request()
		if _r_on:
			_r_t += delta
			if _r_sfx != null and is_instance_valid(_r_sfx):
				_r_sfx.global_position = _feet()
			if _r_crackle != null and is_instance_valid(_r_crackle):
				_r_crackle.global_position = _feet()
				_r_crackle.volume_db = PembeSfx.crackle_db(_r_t)
			_r_angle_shown = lerp_angle(_r_angle_shown, _r_angle, clampf(delta * 14.0, 0.0, 1.0)) if not _is_caster() else _r_angle
		_c_on = st.size() > 3 and bool(st[3]) and not dead
		_c_t = _c_t + delta if _c_on else 0.0
		_update_aim()
		_process_dis(delta)
		if _r_end_t >= 0.0:
			_r_end_t += delta
			if _r_end_t > 0.6:
				_r_end_t = -1.0
		_update_disc(delta)
		if _e_on:
			_process_stream(delta)
		_process_blades(delta)
		_update_jitter()
		_update_beam()
		_update_lights(st)
		var feet: Vector2 = _feet()
		canvas.visible = _r_on or _c_on or not _blades.is_empty() or not _hits.is_empty() or not _dis.is_empty()
		under.visible = _r_on or _r_end_t >= 0.0
		if canvas.visible:
			var rr: float = PembeMath.E_RANGE + 80.0
			(canvas.get_child(0) as BackBufferCopy).rect = Rect2(feet - Vector2(rr, rr), Vector2(rr, rr) * 2.0)
			(canvas.get_node("Px") as Node2D).queue_redraw()
		if under.visible:
			(under.get_child(0) as BackBufferCopy).rect = Rect2(feet - Vector2(48.0, 40.0), Vector2(96.0, 80.0))
			(under.get_node("Px") as Node2D).queue_redraw()

	var aim_target: Node2D = null
	var _pending: Array = []
	var push_seq: int = 0

	func _stream_interval() -> float:
		if _is_caster() and host.has_method("pembe_salvo_interval"):
			return float(host.call("pembe_salvo_interval"))
		return PembeMath.E_SALVO

	func aim_dir() -> Vector2:
		if not _e_on or aim_target == null or not is_instance_valid(aim_target) or aim_target.get("is_dead") == true:
			return Vector2.ZERO
		return aim_target.global_position - _feet()

	func _fire_point() -> Vector2:
		var hands: Array = PembeMath.HANDS.get(_facing(), PembeMath.HANDS["down"])
		var a := _anim()
		var second: bool = a != null and PembeMath.is_push_clip(str(a.animation)) and a.frame >= 2
		var p: Vector2 = hands[1] if second else hands[0]
		return _fly_world(p)

	func _near_targets() -> Array:
		var feet: Vector2 = _feet()
		var near: Array = []
		for e in EnemyQueryScript.candidates(get_tree(), feet, PembeMath.E_RANGE):
			if not is_instance_valid(e) or e.get("is_dead") == true or not (e as Node2D).is_visible_in_tree():
				continue
			var dd: float = (e as Node2D).global_position.distance_to(feet)
			if dd <= PembeMath.E_RANGE:
				near.append([dd, e])
		near.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
		if host != null and host.has_method("has_evo") and bool(host.call("has_evo", "pembe_q1")):
			var pri: Array = near.filter(func(x: Array) -> bool: return PembeMath.is_priority_target(x[1]))
			if not pri.is_empty():
				near = pri + near.filter(func(x: Array) -> bool: return not PembeMath.is_priority_target(x[1]))
		return near

	func _process_stream(delta: float) -> void:
		_tick_pending(delta)
		_stream_left -= delta
		var guard: int = 0
		while _stream_left <= 0.0 and guard < 4:
			guard += 1
			_stream_left += _stream_interval()
			var near: Array = _near_targets()
			if near.is_empty():
				aim_target = null
				_stream_left = maxf(_stream_left, 0.05)
				break
			aim_target = near[0][1]
			push_seq += 1
			for k in PembeMath.E_SALVO_SHOTS:
				_pending.append({"left": PembeMath.E_PUSH_LEAD + k * PembeMath.E_SALVO_GAP, "target": near[k % near.size()][1], "seq": push_seq})
		_tick_pending(0.0)

	func _tick_pending(delta: float) -> void:
		var keep: Array = []
		for s: Dictionary in _pending:
			s["left"] = float(s["left"]) - delta
			if float(s["left"]) > 0.0:
				keep.append(s)
				continue
			var tgt: Variant = s["target"]
			if tgt == null or not is_instance_valid(tgt) or (tgt as Node2D).get("is_dead") == true:
				continue
			var from: Vector2 = _fire_point()
			if int(s.get("seq", -1)) != _snd_seq:
				_snd_seq = int(s.get("seq", -1))
				PembeSfx.play_at(self, PembeSfx.E_SHOT, from, PembeSfx.E_SHOT_DB, 0.06)
			var to: Vector2 = PembeMath.aim_point(tgt as Node2D)
			_blades.append({"from": from, "target": tgt, "to": to, "t": 0.0, "T": PembeMath.blade_flight_time(from.distance_to(to)),
					"sg": 1.0 if _stream_k % 2 == 0 else -1.0})
			_stream_k += 1
		_pending = keep

	func _process_blades(delta: float) -> void:
		var keep: Array = []
		var echo: bool = host != null and host.has_method("has_evo") and bool(host.call("has_evo", "pembe_q2"))
		var born: Array = []
		for b: Dictionary in _blades:
			var u_prev: float = clampf(float(b["t"]) / maxf(0.001, float(b["T"])), 0.0, 1.0)
			b["t"] = float(b["t"]) + delta
			var tg: Variant = b["target"]
			if tg != null and is_instance_valid(tg) and (tg as Node2D).get("is_dead") != true:
				b["to"] = PembeMath.aim_point(tg as Node2D)
			var track_amp: bool = _is_caster() and not b.get("amp", false)
			var do_echo: bool = echo and not b.get("split", false)
			if track_amp or do_echo:
				var pa: Vector2 = _blade_pos(b, u_prev)
				var pb: Vector2 = _blade_pos(b, clampf(float(b["t"]) / maxf(0.001, float(b["T"])), 0.0, 1.0))
				if track_amp and PembeWallScript.skill_amp(get_tree(), pa, pb) > 1.0:
					b["amp"] = true
				if do_echo and PembeWallScript.any_wall_crossed(get_tree(), pa, pb, PembeMath.EVO_E_ECHO_PAD) != null:
					b["split"] = true
					var t2: Node2D = _echo_target(pb, tg)
					if t2 != null:
						var to2: Vector2 = PembeMath.aim_point(t2)
						born.append({"from": pb, "target": t2, "to": to2, "t": 0.0, "T": PembeMath.blade_flight_time(pb.distance_to(to2)),
								"sg": -float(b["sg"]), "split": true, "amp": b.get("amp", false)})
			if float(b["t"]) >= float(b["T"]):
				var p1: Vector2 = _blade_pos(b, 1.0)
				var p0: Vector2 = _blade_pos(b, 0.9)
				_hits.append({"pos": p1, "ang": (p1 - p0).angle(), "age": 0.0})
				if _is_caster() and tg != null and is_instance_valid(tg) and host.has_method("_pembe_on_blade_hit"):
					host.call("_pembe_on_blade_hit", tg, 1.0 + PembeMath.EVO_Q_AMP if b.get("amp", false) else 1.0)
				continue
			keep.append(b)
		_blades = keep + born
		var hk: Array = []
		for h: Dictionary in _hits:
			h["age"] = float(h["age"]) + delta
			if float(h["age"]) < PembeFx.BLADE_STICK + PembeFx.BLADE_CRUMB:
				hk.append(h)
		_hits = hk

	func _echo_target(p: Vector2, not_this: Variant) -> Node2D:
		var best: Node2D = null
		var bd: float = PembeMath.E_RANGE
		for e in EnemyQueryScript.candidates(get_tree(), p, PembeMath.E_RANGE):
			if not is_instance_valid(e) or e == not_this or e.get("is_dead") == true or not (e as Node2D).is_visible_in_tree():
				continue
			var d: float = (e as Node2D).global_position.distance_to(p)
			if d < bd:
				bd = d
				best = e
		return best

	func _blade_pos(b: Dictionary, u: float) -> Vector2:
		var from: Vector2 = b["from"]
		var to: Vector2 = b["to"]
		var d: Vector2 = to - from
		var l: float = d.length()
		var ud: Vector2 = d / l if l > 0.001 else Vector2.RIGHT
		var off: float = sin(u * PI) * PembeFx.BLADE_ARC_SIDE * float(b["sg"])
		var p: Vector2 = from + d * u
		return p + (Vector2(-ud.y, ud.x) * off - Vector2(0.0, sin(u * PI) * PembeFx.BLADE_ARC_LIFT)) * PembeFx.WT

	func _bk() -> float:
		if _r_t < PembeFx.R_FIRE_T:
			return 0.0
		var left: float = PembeMath.R_DURATION - _r_t
		if left < PembeMath.R_RIN_TIME + PembeMath.R_FADE:
			return clampf((left - PembeMath.R_RIN_TIME) / PembeMath.R_FADE, 0.0, 1.0)
		return 1.0

	func _tick_now() -> bool:
		if _r_t < PembeMath.R_FIRST_TICK:
			return false
		return fmod(_r_t - PembeMath.R_FIRST_TICK, PembeMath.R_TICK) < 0.1

	func _hover_k() -> float:
		if _r_on:
			var left: float = PembeMath.R_DURATION - _r_t
			return clampf(minf(_r_t, left) / PembeMath.R_RIN_TIME, 0.0, 1.0)
		return 0.0

	func _chest() -> Vector2:
		var f: String = PembeMath.facing_of_angle(_r_angle_shown)
		return _feet() + ((PembeMath.CHEST.get(f, Vector2(0, -27)) as Vector2) + Vector2(_jx, 0)) * PembeFx.WT

	func _update_jitter() -> void:
		var a := _anim()
		if a == null:
			return
		var jx: int = 0
		if _r_on and _bk() > 0.0:
			if _tick_now():
				jx = 1 if int(_r_t / 0.04) % 2 else -1
			else:
				var h: int = int(_r_t / 0.08) * 7919
				jx = [-1, 0, 0, 1][absi(h) % 4]
		_jx = jx
		if jx != 0:
			if _base_offset == Vector2.INF:
				_base_offset = a.offset
			a.offset = _base_offset + Vector2(jx, 0)
		else:
			_restore_offset()

	func _restore_offset() -> void:
		if _base_offset == Vector2.INF:
			return
		var a := _anim()
		if a != null:
			a.offset = _base_offset
		_base_offset = Vector2.INF

	func _update_beam() -> void:
		var bk: float = _bk() if _r_on else 0.0
		beam_root.visible = bk > 0.0
		if bk <= 0.0:
			return
		var up: bool = PembeMath.facing_of_angle(_r_angle_shown) == "up"
		beam_root.z_index = 0 if up else PembeFx.FX_Z
		beam_root.global_position = _chest()
		var tick: bool = _tick_now()
		var w: float = (PembeMath.R_BEAM_W + (4.0 if tick else 0.0)) * bk
		var grow: float = clampf((_r_t - PembeFx.R_FIRE_T) / PembeMath.R_GROW, 0.0, 1.0) * PembeMath.R_BEAM_LEN / PembeFx.WT
		beam_mat.set_shader_parameter("dirv", Vector2.from_angle(_r_angle_shown))
		beam_mat.set_shader_parameter("w", w)
		beam_mat.set_shader_parameter("grow", grow)
		beam_mat.set_shader_parameter("t", _t)
		beam.set_meta(&"w", w)
		beam.set_meta(&"grow", grow)
		beam.queue_redraw()

	func _draw_beam() -> void:
		var w: float = float(beam.get_meta(&"w", 0.0))
		var grow: float = float(beam.get_meta(&"grow", 0.0))
		if w <= 0.0 or grow <= 0.0:
			return
		var d := Vector2.from_angle(_r_angle_shown)
		var nrm := Vector2(-d.y, d.x)
		var hw: float = (w * 0.5 + 8.0) * PembeFx.WT
		var l: float = grow * PembeFx.WT + 4.0
		var back: Vector2 = -d * (PembeFx.R_ROOT_R + 2.0) * PembeFx.WT
		beam.draw_colored_polygon(PackedVector2Array([back - nrm * hw, back + d * l - nrm * hw, back + d * l + nrm * hw, back + nrm * hw]), Color.WHITE)

	func _armor_light() -> float:
		var a: Variant = host.get("anim")
		var n: Node = (a as Node).get_node_or_null("PembeArmorFx") if a is Node and is_instance_valid(a) else null
		return n.call("light_strength") if n != null else 0.0

	func _update_lights(st: Array) -> void:
		if not _hist.is_empty():
			disc_light.global_position = _hist[_hist.size() - 1][1]
			disc_light.set("glow_energy", 0.73 * _disc_out / PembeMath.DISC_OUT)
		else:
			disc_light.set("glow_energy", 0.0)
		var hk: float = _hover_k()
		if _r_on:
			form_light.global_position = _feet() - Vector2(0.0, (PembeMath.R_HOVER * hk + 20.0) * PembeFx.WT)
			form_light.set("glow_energy", 0.55 * (1.0 if hk >= 1.0 else 0.6))
		elif _c_on:
			form_light.global_position = _hold_hand()
			form_light.set("glow_energy", 0.35 + 0.3 * _charge_k())
		else:
			var armor_k: float = _armor_light()
			if armor_k > 0.0:
				form_light.global_position = _feet() - Vector2(0.0, 18.0 * PembeFx.WT)
			form_light.set("glow_energy", 0.7 * armor_k)
		var bk: float = _bk() if _r_on else 0.0
		if bk > 0.0:
			var a: Vector2 = _chest()
			var grow_w: float = clampf((_r_t - PembeFx.R_FIRE_T) / PembeMath.R_GROW, 0.0, 1.0) * minf(PembeMath.R_BEAM_LEN, 900.0)
			beam_light.set("seg_a", a)
			beam_light.set("seg_b", a + Vector2.from_angle(_r_angle_shown) * grow_w)
			var fl: float = 1.0 + 0.2 * sin(_t * 23.0) * sin(_t * 7.0)
			beam_light.set("glow_energy", clampf(bk * fl / 1.2, 0.0, 1.0))
		else:
			beam_light.set("glow_energy", 0.0)

	var _glow_rid := RID()

	func _glow_begin(layer: Node2D) -> void:
		var g: Node2D = layer.get_node_or_null("Glow")
		if g == null:
			_glow_rid = RID()
			return
		RenderingServer.canvas_item_clear(g.get_canvas_item())
		_glow_rid = g.get_canvas_item() if FxGlowAuto.enabled else RID()

	func _put(px: Node2D, r: Rect2, col: Color) -> void:
		px.draw_rect(r, col)
		if _glow_rid.is_valid():
			RenderingServer.canvas_item_add_rect(_glow_rid, r, PembeFx.glow_color(col))

	func _draw_top() -> void:
		var px: Node2D = canvas.get_node("Px")
		_glow_begin(canvas)
		for b: Dictionary in _blades:
			_draw_blade(px, b)
		for h: Dictionary in _hits:
			_draw_hit(px, h)
		_draw_dis(px)
		if _r_on:
			_draw_r_top(px)
		elif _c_on:
			_draw_hold_hand(px)
		_glow_rid = RID()

	func _charge_k() -> float:
		return clampf(_c_t / PembeMath.WALL_CHARGE_TIME, 0.0, 1.0)

	func _hold_hand() -> Vector2:
		var f: String = _facing()
		if _e_on:
			return _fly_world((PembeMath.HANDS.get(f, PembeMath.HANDS["down"]) as Array)[0])
		var a := _anim()
		var cell: Vector2 = PembeMath.WALL_HOLD_HAND.get(f, PembeMath.WALL_HOLD_HAND["down"])
		if a == null:
			return _feet() - Vector2(0.0, 18.0) * PembeFx.WT
		return a.to_global(a.offset + cell - Vector2(24.0, 40.0))

	func _draw_hold_hand(px: Node2D) -> void:
		var c: Vector2 = _hold_hand() / PembeFx.WT
		var k: float = _charge_k()
		var beat: float = 0.5 + 0.5 * sin(_t * 9.0)
		var r: float = 2.2 + 0.9 * k
		_ellipse(px, c, r + 2.6 + beat, r + 2.6 + beat, Color(PembeMath.C_LITE, 0.35))
		_ellipse(px, c, r + 0.8, r + 0.8, Color(PembeMath.C_MID, 0.85))
		_ellipse(px, c, r - 0.5, r - 0.5, Color(PembeMath.C_PALE, 0.9))
		if k > 0.35:
			_ellipse(px, c, r - 1.5, r - 1.5, PembeMath.C_WHITE)
		for i in 7:
			var ph: float = fmod(_t * (1.5 + 0.7 * k) + i * 0.37, 1.0)
			var ang: float = i * TAU / 7.0 + ph * 2.2
			var rad: float = lerpf(13.0, 2.5, ph * ph)
			var p: Vector2 = c + Vector2(cos(ang), sin(ang) * 0.85) * rad
			var q: Vector2 = c + Vector2(cos(ang - 0.22), sin(ang - 0.22) * 0.85) * (rad + 1.4)
			_put(px, Rect2(q.floor(), Vector2.ONE), Color(PembeMath.C_MID, 0.75 * minf(1.0, ph * 4.0)))
			_put(px, Rect2(p.floor(), Vector2.ONE), Color(PembeMath.C_WHITE if ph > 0.5 else PembeMath.C_PALE, minf(1.0, ph * 4.0)))
		for i in 2:
			var cyc: float = fmod(_t * 1.7 + i * 0.5, 1.0)
			var seed_i: int = int(_t * 1.7 + i * 0.5) * 2 + i
			var a2: float = seed_i * 2.399
			var sr: int = roundi(sin(cyc * PI) * 2.2)
			if sr > 0:
				_sparkle(px, c + Vector2(cos(a2), sin(a2)) * 6.5, sr, 0.95)

	func _update_aim() -> void:
		var show: bool = _c_on and _is_caster() and host.has_method("pembe_wall_aim")
		if show and aim == null:
			aim = PembeFx.make_layer(self, "PembeAim", 0)
			(aim.get_node("Px") as Node2D).draw.connect(_draw_aim)
		if aim == null:
			return
		aim.visible = show
		if show:
			(aim.get_child(0) as BackBufferCopy).rect = Rect2(_feet(), Vector2.ONE)
			(aim.get_node("Px") as Node2D).queue_redraw()

	func _draw_aim() -> void:
		var px: Node2D = aim.get_node("Px")
		_glow_begin(aim)
		var st: Array = host.call("pembe_wall_aim")
		if st.size() >= 2:
			_draw_aim_path(px, st[0], float(st[1]))
		_glow_rid = RID()

	func _draw_aim_path(px: Node2D, d: Vector2, reach: float) -> void:
		var feet: Vector2 = _feet() / PembeFx.WT
		var n: Vector2 = PembeMath.wall_normal(d)
		var c: Vector2 = feet + d * reach
		var hl: float = PembeMath.WALL_HL1
		for side: float in [-1.0, 1.0]:
			var pts: Array[Vector2i] = PembeFx.line_px(feet + d * PembeMath.WALL_D0 + n * hl * side, c + n * hl * side)
			for i in pts.size():
				if posmod(i - int(_t * 26.0), 9) < 5:
					_put(px, Rect2(Vector2(pts[i]), Vector2.ONE), Color(PembeMath.C_LITE, 0.75))
		var s: float = 16.0 + fmod(_t * 34.0, 20.0)
		while s < reach - 8.0:
			var tip: Vector2 = feet + d * s
			var a: float = 0.85 * clampf((s - 12.0) / 12.0, 0.0, 1.0) * clampf((reach - 8.0 - s) / 10.0, 0.0, 1.0)
			for side: float in [-1.0, 1.0]:
				for o: float in [0.0, 1.0]:
					for q in PembeFx.line_px(tip - d * o, tip - d * (5.0 + o) + n * 6.0 * side):
						_put(px, Rect2(Vector2(q), Vector2.ONE), Color(PembeMath.C_PALE, a * (1.0 - 0.45 * o)))
			s += 20.0
		var box := PackedVector2Array()
		for sa: float in [-1.0, 1.0]:
			for sb: float in [-1.0, 1.0]:
				var p: Vector2 = c + d * (PembeMath.WALL_THICK * 0.5 * sa) + n * (hl * sb)
				box.append(p)
				box.append(p - Vector2(0.0, PembeMath.WALL_H1))
		var hull: PackedVector2Array = Geometry2D.convex_hull(box)
		px.draw_colored_polygon(hull.slice(0, hull.size() - 1), Color(PembeMath.C_MID, 0.2 + 0.05 * sin(_t * 6.0)))
		for i in hull.size() - 1:
			for q in PembeFx.line_px(hull[i], hull[i + 1]):
				_put(px, Rect2(Vector2(q), Vector2.ONE), Color(PembeMath.C_WHITE, 0.9))

	func _draw_under() -> void:
		var px: Node2D = under.get_node("Px")
		_glow_begin(under)
		var feet: Vector2 = _feet() / PembeFx.WT
		if _r_on and _r_t < PembeFx.R_RING_T:
			_ring(px, feet, _r_t / PembeFx.R_RING_T, 1.0)
		if _r_end_t >= 0.0 and _r_end_t < PembeFx.R_RING_T:
			_ring(px, feet, _r_end_t / PembeFx.R_RING_T, 0.7)
		var hk: float = _hover_k()
		if hk > 0.0:
			_ellipse(px, feet, 12.0, 4.2, PembeFx.tint(0.25, 0.35 * hk))
		_glow_rid = RID()

	func _ring(px: Node2D, c: Vector2, k: float, big: float) -> void:
		var rx: float = (4.0 + 16.0 * PembeMath.ease_out(k)) * big
		var ry: float = rx * 0.38
		var a: float = 0.95 if k < 0.45 else (0.6 if k < 0.75 else 0.3)
		var col := Color(PembeMath.C_WHITE, a)
		var x0: int = int(floor(c.x - rx - 1))
		var x1: int = int(ceil(c.x + rx + 1))
		var y0: int = int(floor(c.y - ry - 1))
		var y1: int = int(ceil(c.y + ry + 1))
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				var q := Vector2(x + 0.5 - c.x, y + 0.5 - c.y)
				var o: float = (q.x / rx) * (q.x / rx) + (q.y / ry) * (q.y / ry)
				var irx: float = maxf(0.1, rx - 1.6)
				var iry: float = maxf(0.1, ry - 1.2)
				var i: float = (q.x / irx) * (q.x / irx) + (q.y / iry) * (q.y / iry)
				if o <= 1.0 and i > 1.0:
					_put(px, Rect2(x, y, 1, 1), col)

	func _ellipse(px: Node2D, c: Vector2, rx: float, ry: float, col: Color) -> void:
		for y in range(int(floor(c.y - ry)), int(ceil(c.y + ry)) + 1):
			for x in range(int(floor(c.x - rx)), int(ceil(c.x + rx)) + 1):
				var q := Vector2(x + 0.5 - c.x, y + 0.5 - c.y)
				if (q.x / rx) * (q.x / rx) + (q.y / ry) * (q.y / ry) <= 1.0:
					_put(px, Rect2(x, y, 1, 1), col)

	func _sparkle(px: Node2D, p: Vector2, r: int, a: float) -> void:
		var c := Vector2(roundf(p.x), roundf(p.y))
		if r >= 2:
			for o: Vector2 in [Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1)]:
				_put(px, Rect2(c + o, Vector2.ONE), Color(PembeMath.C_PALE, 0.7 * a))
		var col := Color(PembeMath.C_WHITE, a)
		_put(px, Rect2(c + Vector2(-r, 0), Vector2(2 * r + 1, 1)), col)
		_put(px, Rect2(c + Vector2(0, -r), Vector2(1, 2 * r + 1)), col)

	func _blade_frame(ang: float) -> int:
		return posmod(roundi(ang / (TAU / 16.0)), 16)

	func _put_blade(px: Node2D, p: Vector2, ang: float) -> void:
		var k: int = _blade_frame(ang)
		var c := Vector2(roundf(p.x), roundf(p.y)) - Vector2(8.0, 8.0)
		px.draw_texture_rect_region(PembeFx.BladeTex, Rect2(c, Vector2(PembeFx.BLADE_CELL, PembeFx.BLADE_CELL)),
				Rect2(k * PembeFx.BLADE_CELL, 0, PembeFx.BLADE_CELL, PembeFx.BLADE_CELL))
		if _glow_rid.is_valid():
			var u := Vector2.from_angle(ang) * PembeFx.BLADE_GLOW_HALF
			for q in PembeFx.line_px(p - u, p + u):
				RenderingServer.canvas_item_add_rect(_glow_rid, Rect2(Vector2(q), Vector2.ONE), PembeMath.C_LITE)

	func _draw_blade(px: Node2D, b: Dictionary) -> void:
		var s: float = float(b["t"]) / float(b["T"])
		var p: Vector2 = _blade_pos(b, s) / PembeFx.WT
		var pp: Vector2 = _blade_pos(b, maxf(0.0, s - 0.08)) / PembeFx.WT
		var v: Vector2 = p - pp
		if v.length() < 0.5:
			v = (Vector2(b["to"]) - Vector2(b["from"])) / PembeFx.WT
		var ang: float = v.angle()
		var back: Vector2 = Vector2.from_angle(ang) * PembeFx.BLADE_BACK
		for seg: Array in [[0.0, 0.07, 0.5], [0.07, 0.14, 0.28], [0.14, 0.21, 0.13]]:
			if s - float(seg[0]) <= 0.0:
				break
			var t0: Vector2 = _blade_pos(b, maxf(0.0, s - float(seg[0]))) / PembeFx.WT - back
			var t1: Vector2 = _blade_pos(b, maxf(0.0, s - float(seg[1]))) / PembeFx.WT - back
			var col := Color(PembeMath.C_PALE, float(seg[2]))
			for q in PembeFx.line_px(t0, t1):
				_put(px, Rect2(Vector2(q), Vector2.ONE), col)
		_put_blade(px, p, ang)

	func _draw_hit(px: Node2D, h: Dictionary) -> void:
		var age: float = h["age"]
		var p: Vector2 = Vector2(h["pos"]) / PembeFx.WT
		var ang: float = h["ang"]
		var u := Vector2.from_angle(ang)
		if age < PembeFx.BLADE_STICK:
			_put_blade(px, p - u * 2.0, ang)
			if age < 0.05:
				for q in PembeFx.line_px(p + Vector2(u.y * 2.5 + u.x, -u.x * 2.5 + u.y), p + Vector2(-u.y * 2.5 + u.x, u.x * 2.5 + u.y)):
					_put(px, Rect2(Vector2(q), Vector2.ONE), PembeMath.C_WHITE)
			return
		var k: float = (age - PembeFx.BLADE_STICK) / PembeFx.BLADE_CRUMB
		for i in 2:
			var a: float = ang + PI + (i - 0.5) * 0.9
			var d: float = 2.0 + 8.0 * k
			var b0: Vector2 = p + Vector2(cos(a) * d, sin(a) * d * 0.8 + 9.0 * k * k)
			var col := Color(PembeMath.C_LITE if k < 0.5 else PembeMath.C_MID, 1.0 if k < 0.6 else 0.5)
			for q in PembeFx.line_px(b0, b0 + Vector2(cos(a), sin(a)) * 1.2):
				_put(px, Rect2(Vector2(q), Vector2.ONE), col)

	func _scan_dis_targets() -> void:
		_dis_targets.clear()
		var origin: Vector2 = host.global_position + PembeMath.chest_offset(PembeMath.facing_of_angle(_r_angle_shown))
		var half_w: float = PembeMath.R_BEAM_W * 0.5 * PembeMath.WORLD_TEXEL
		var near: Array = []
		for e in PembeMath.beam_targets(host.get_tree(), origin, _r_angle_shown, half_w):
			var n := e as Node2D
			if n != null and n.global_position.distance_to(origin) <= PembeFx.R_DIS_VIS:
				near.append(n)
		near.sort_custom(func(x: Node2D, y: Node2D) -> bool:
			return x.global_position.distance_squared_to(origin) < y.global_position.distance_squared_to(origin))
		for n2: Node2D in near.slice(0, PembeFx.R_DIS_MAX):
			var entry: Dictionary = {"node": n2, "acc": _rng.randf()}
			var spr := n2.get_node_or_null("Sprite2D") as Sprite2D
			var edge: Array = []
			if spr != null and spr.texture != null:
				edge = PembeFx.sprite_edge_local(spr)
			if not edge.is_empty() and (edge[0] as PackedVector2Array).size() >= 4:
				entry["spr"] = spr
				entry["pts"] = edge[0]
				entry["cen"] = edge[1]
			else:
				var br: float = float(n2.get("_body_radius")) if n2.get("_body_radius") != null else 12.0
				entry["off"] = Vector2(0.0, -br * 0.5)
				entry["r"] = maxf(3.0, br * 0.6)
			_dis_targets.append(entry)

	func _process_dis(delta: float) -> void:
		if _r_on and _bk() > 0.3 and _r_t >= PembeFx.R_FIRE_T + PembeMath.R_GROW:
			_dis_scan -= delta
			if _dis_scan <= 0.0:
				_dis_scan = PembeFx.R_DIS_SCAN
				_scan_dis_targets()
		else:
			_dis_targets.clear()
			_dis_scan = 0.0
		var u := Vector2.from_angle(_r_angle_shown)
		var nrm := Vector2(-u.y, u.x)
		var rate: float = PembeFx.dis_rate(_dis_targets.size())
		for t: Dictionary in _dis_targets:
			var nd: Variant = t["node"]
			if nd == null or not is_instance_valid(nd) or (nd as Node2D).get("is_dead") == true:
				continue
			t["acc"] = float(t["acc"]) + delta * rate
			var sv: Variant = t.get("spr", null)
			var sil: bool = sv != null and is_instance_valid(sv)
			var spr: Sprite2D = sv if sil else null
			var xf: Transform2D = spr.global_transform if sil else Transform2D.IDENTITY
			var gc: Vector2 = xf * Vector2(t["cen"]) if sil else (nd as Node2D).global_position + Vector2(t.get("off", Vector2.ZERO))
			var pts: PackedVector2Array = t.get("pts", PackedVector2Array())
			var tries: int = 0
			while float(t["acc"]) >= 1.0 and _dis.size() < PembeFx.R_DIS_CAP and tries < 64:
				tries += 1
				var g: Vector2
				if sil:
					g = xf * pts[_rng.randi() % pts.size()]
					if (g - gc).dot(u) < 0.0 and _rng.randf() < 0.85:
						continue
				else:
					var a: float = _rng.randf() * TAU
					g = gc + Vector2(cos(a), sin(a)) * float(t["r"]) * sqrt(_rng.randf())
				t["acc"] = float(t["acc"]) - 1.0
				_dis.append({"p": (g / PembeFx.WT).round(), "v": u * _rng.randf_range(4.0, 14.0) + nrm * _rng.randf_range(-2.5, 2.5), "u": u, "n": nrm,
						"acc": _rng.randf_range(140.0, 220.0), "ph": _rng.randf() * TAU, "age": 0.0, "life": _rng.randf_range(0.35, 0.6)})
			t["acc"] = minf(float(t["acc"]), 1.0)
		if _dis.is_empty():
			return
		var keep: Array = []
		for q: Dictionary in _dis:
			q["age"] = float(q["age"]) + delta
			if float(q["age"]) >= float(q["life"]):
				continue
			var v: Vector2 = Vector2(q["v"]) + Vector2(q["u"]) * float(q["acc"]) * delta
			q["v"] = v
			q["p"] = Vector2(q["p"]) + v * delta
			keep.append(q)
		_dis = keep

	func _draw_dis(px: Node2D) -> void:
		var u := Vector2.from_angle(_r_angle_shown)
		for t: Dictionary in _dis_targets.slice(0, PembeFx.R_DIS_EDGE_MAX):
			var sv: Variant = t.get("spr", null)
			var nd: Variant = t["node"]
			if sv == null or not is_instance_valid(sv) or nd == null or not is_instance_valid(nd) or (nd as Node2D).get("is_dead") == true:
				continue
			var xf: Transform2D = (sv as Sprite2D).global_transform
			var gc: Vector2 = xf * Vector2(t["cen"])
			var seen: Dictionary = {}
			for lp: Vector2 in (t["pts"] as PackedVector2Array):
				var g: Vector2 = xf * lp
				if (g - gc).dot(u) <= 0.0:
					continue
				var q := Vector2i((g / PembeFx.WT).round())
				if seen.has(q):
					continue
				seen[q] = true
				_put(px, Rect2(Vector2(q), Vector2.ONE), Color(PembeMath.C_LITE, 0.85))
		for q: Dictionary in _dis:
			var age: float = q["age"]
			var k: float = age / float(q["life"])
			var head: Vector2 = (Vector2(q["p"]) + Vector2(q["n"]) * sin(age * 11.0 + float(q["ph"])) * 1.5 * k).round()
			var v: Vector2 = q["v"]
			var sp: float = v.length()
			var dv: Vector2 = (v / sp if sp > 0.01 else Vector2(q["u"])).round()
			var a: float = 1.0 if k < 0.7 else 0.66
			var tl: int = clampi(int(sp * 0.03) + 1, 1, 4)
			for i in range(tl, 0, -1):
				var tc: Color = PembeMath.C_LITE if k < 0.3 else (PembeMath.C_DEEP if i == tl else PembeMath.C_MID)
				_put(px, Rect2(head - dv * i, Vector2.ONE), Color(tc, a))
			_put(px, Rect2(head, Vector2.ONE), Color(PembeMath.C_WHITE if k < 0.3 else (PembeMath.C_PALE if k < 0.6 else PembeMath.C_LITE), a))

	func _draw_r_top(px: Node2D) -> void:
		var chest: Vector2 = _chest() / PembeFx.WT
		var bk: float = _bk()
		if _r_t >= PembeFx.R_CHARGE_T and _r_t < PembeFx.R_FIRE_T:
			var k: float = (_r_t - PembeFx.R_CHARGE_T) / (PembeFx.R_FIRE_T - PembeFx.R_CHARGE_T)
			for i in 6:
				var a: float = i * TAU / 6.0 + 0.5
				var r: float = 14.0 * (1.0 - k)
				_sparkle(px, chest + Vector2(cos(a) * r, sin(a) * r * 0.8), 1, 1.0)
			_ellipse(px, chest, 0.8 + 2.4 * k, 0.8 + 2.4 * k, PembeMath.C_WHITE)
		if bk > 0.0:
			var tick: bool = _tick_now()
			var rb: float = (7.0 + (1.5 if tick else 0.0) + (1.0 if sin(_t * 8.0) > 0.0 else 0.0)) * bk
			if rb >= 1.0:
				_ellipse(px, chest, rb, rb, PembeFx.tint(0.35, 0.5))
				_ellipse(px, chest, rb * 0.62, rb * 0.62, Color(PembeMath.C_LITE, 0.55))
			var r2: float = (3.5 if tick else 2.8) * bk
			if r2 >= 1.0:
				_ellipse(px, chest, r2 + 0.6, r2 + 0.6, PembeMath.C_LITE)
				_ellipse(px, chest, r2 * 0.7, r2 * 0.7, PembeMath.C_WHITE)
				_sparkle(px, chest, roundi(r2 + 2.0), 0.9)
		if _hover_k() >= 1.0:
			var feet: Vector2 = _feet() / PembeFx.WT
			var i: int = 0
			for ox: float in [-4.0, 3.0, -1.0, 5.0, -6.0]:
				var ph: float = fmod(_t * 1.3 + i / 5.0, 1.0)
				var m := Vector2(feet.x + ox, feet.y - PembeMath.R_HOVER - 1.0 + ph * 13.0)
				var col := Color(PembeMath.C_PALE if ph < 0.5 else PembeMath.C_LITE, 0.95 if ph < 0.6 else 0.5)
				_put(px, Rect2(Vector2(roundf(m.x), roundf(m.y)), Vector2.ONE), col)
				i += 1
