extends Node


const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const SHADER := preload("res://scenes/bataklik_su_ayak.gdshader")
const WaterFxScript := preload("res://scripts/water_fx.gd")
const BataklikTehlike := preload("res://scripts/bataklik_tehlike.gd")
const MUD_LAYER_PATH := "Harita/Yer/Zemin Toprak"
const MUD_DEPTH_SPAN := 0.5
const SWEEP_EVERY := 0.25
const MASK_TEXEL := 2.0
const FLYING_FAMILIES := {"hayalet": true, "yarasa": true, "ucansetan": true, "banshee": true, "rontgen": true, "underground": true,
	"sandworm": true}
const PET_NODES: Array[String] = ["Slime"]
const MELEK_ASCEND_SCENE := "res://scenes/fx_melek_ascend.tscn"
const DEPTH_PLAYER := 5.0
const DEPTH_MIN := 1.0
const DEPTH_CREATURE_RATIO := 0.15
const DEPTH_CREATURE_MAX := 8.0
const CREATURE_SHADOW_PAD := 2.0
const HALF_PLAYER := 7.0
const RING_GROW := 9.0
const RING_LIFE := 0.8
const RING_EVERY_MOVING := 0.38
const RING_EVERY_IDLE := 1.7
const MOVE_EPS := 6.0
const WADE_ENEMY_EVERY := 2
const VIEW_PAD := 64.0
const OVERLAY_NAME := "SuAyakOrtusu"
const SEA_TINT := Color(0.52, 0.76, 0.92, 0.5)
const SEA_TINT_FULL_W := 0.55
const SEA_RING_WATER := Color(0.22, 0.4, 0.52)
const SEA_RING_SHINE := Color(0.78, 0.9, 0.97)

var _mask_img: Image = null
var _mask_tex: Texture2D = null
var _mask_size := Vector2.ONE
var _overlays: Dictionary = {}
var _frame: int = 0
var _main: Node = null
var _sea: bool = MapProfilesScript.creatures_from_sea()
var _swamp: bool = MapProfilesScript.swamp_hazards()
var _mud_tex: Texture2D = null
var _mud: PackedByteArray = PackedByteArray()
var _mud_edge: float = BataklikTehlike.WET_EDGE_DRY
var _mud_mat: ShaderMaterial = null
var _mud_sent := Vector2(-1.0, -1.0)
var _atmosphere: Node = null
var _sweep: Array = []
var _sweep_i: int = 0
var _sweep_left: float = 0.0


class Overlay extends Node2D:
	var owner_node: Node2D = null
	var mat: ShaderMaterial = null
	var half: float = 7.0
	var depth: float = 3.0
	var feet := Vector2.ZERO
	var rings := [Vector2(1.0, 0.0), Vector2(1.0, 0.0)]
	var ring_timer: float = 0.0
	var last_pos := Vector2.INF
	var seen_frame: int = -1
	var shadow: CanvasItem = null
	var vis: CanvasItem = null
	var tint_base: Color = Color.WHITE
	var tinted: bool = false

	func set_sea_tint(k: float) -> void:
		if vis == null or not is_instance_valid(vis):
			return
		if not tinted:
			tint_base = vis.self_modulate
			tinted = true
		vis.self_modulate = tint_base * Color.WHITE.lerp(SEA_TINT, k)

	func set_wading(on: bool) -> void:
		if visible != on:
			visible = on
		if shadow != null and is_instance_valid(shadow):
			shadow.self_modulate.a = 0.0 if on else 1.0
		if not on and tinted:
			tinted = false
			if vis != null and is_instance_valid(vis):
				vis.self_modulate = tint_base

	func _draw() -> void:
		draw_set_transform_matrix(get_global_transform().affine_inverse())
		var rx: float = half + 1.0 + RING_GROW + 1.0
		var ry: float = maxf(2.0, rx * 0.42) + 1.0
		var top: float = feet.y - depth - ry - 1.0
		var bottom: float = feet.y + maxf(ry - depth, 0.0) + 3.0
		draw_rect(Rect2(feet.x - rx - 1.0, top, rx * 2.0 + 3.0, bottom - top), Color.WHITE)


func _ready() -> void:
	name = "WadeFx"
	var path: String = str(MapProfilesScript.current().get("su_maskesi", ""))
	if path == "" or not ResourceLoader.exists(path):
		push_warning("WadeFx: su maskesi yok (%s) - tools/bataklik/gen_bataklik.py --write" % path)
		set_process(false)
		return
	_mask_tex = load(path) as Texture2D
	_mask_img = _mask_tex.get_image() if _mask_tex != null else null
	if _mask_img == null:
		set_process(false)
		return
	if _mask_img.is_compressed():
		_mask_img.decompress()
	_mask_size = Vector2(_mask_img.get_size())
	_load_mud_mask()


func _load_mud_mask() -> void:
	var path: String = str(MapProfilesScript.current().get("camur_islanma", ""))
	if path == "" or not ResourceLoader.exists(path):
		return
	_mud_tex = load(path) as Texture2D
	var img: Image = _mud_tex.get_image() if _mud_tex != null else null
	if img == null:
		return
	if img.is_compressed():
		img.decompress()
	if Vector2(img.get_size()) != _mask_size:
		push_warning("WadeFx: çamur maskesi su maskesiyle aynı boyda değil (%s)" % path)
		return
	img.convert(Image.FORMAT_L8)
	_mud = img.get_data()


func set_mud_wet(wet: float, rain: float) -> void:
	if _mud.is_empty():
		return
	_mud_edge = BataklikTehlike.wet_edge(wet)
	var now := Vector2(snappedf(wet, 0.004), snappedf(rain, 0.02))
	if now == _mud_sent:
		return
	if _mud_mat == null:
		var scene: Node = get_tree().current_scene
		var layer: CanvasItem = scene.get_node_or_null(MUD_LAYER_PATH) as CanvasItem if scene != null else null
		if layer == null or not (layer.material is ShaderMaterial):
			return
		_mud_mat = layer.material
		_mud_mat.set_shader_parameter("islak_maske", _mud_tex)
		var su_cfg: Dictionary = MapProfilesScript.current().get("su_doku", {})
		if su_cfg.has("renk"):
			_mud_mat.set_shader_parameter("su_rengi", su_cfg["renk"])
		var murk: Dictionary = su_cfg.get("bulanik", {})
		if murk.has("bulanik_alfa"):
			_mud_mat.set_shader_parameter("bulanik_alfa", murk["bulanik_alfa"])
	_mud_sent = now
	_mud_mat.set_shader_parameter("islak", now.x)
	_mud_mat.set_shader_parameter("islak_yagmur", now.y)


func _mud_water(tx: int, ty: int) -> float:
	if _mud.is_empty() or _mud_edge >= 1.0:
		return 0.0
	var e: float = _mud[ty * int(_mask_size.x) + tx] / 255.0
	return clampf((e - _mud_edge) / MUD_DEPTH_SPAN, 0.01, 1.0) if e >= _mud_edge else 0.0


func _process_creature_slow(delta: float) -> void:
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		return
	if _sweep_i >= _sweep.size():
		_sweep_left -= delta
		if _sweep_left > 0.0:
			return
		_sweep_left = SWEEP_EVERY
		_sweep = EnemyQueryScript.candidates(get_tree(), Vector2.ZERO, INF).duplicate()
		_sweep_i = 0
	var n: int = mini(_sweep.size(), _sweep_i + maxi(8, ceili(_sweep.size() / 12.0)))
	while _sweep_i < n:
		var v: Variant = _sweep[_sweep_i]
		_sweep_i += 1
		if not is_instance_valid(v) or not (v as Node).has_method("set_wade_slow") or (v as Node).get("is_dead") == true:
			continue
		var e := v as Node2D
		var wet: bool = water_at(_feet_of(e)) > 0.0
		if wet and FLYING_FAMILIES.has(str(e.call("creature_family"))):
			wet = false
		e.call("set_wade_slow", wet)


func water_at(world: Vector2) -> float:
	if _mask_img == null:
		return 0.0
	var tx: int = floori(world.x / MASK_TEXEL)
	var ty: int = floori(world.y / MASK_TEXEL)
	if tx < 0 or ty < 0 or tx >= int(_mask_size.x) or ty >= int(_mask_size.y):
		return 0.0
	var v: float = _mask_img.get_pixel(tx, ty).r
	if v <= 0.002:
		return _mud_water(tx, ty)
	return (v * 255.0 - 1.0) / 254.0 + 0.001


func _feet_of(n: Node2D) -> Vector2:
	var pos: Vector2 = n.global_position
	var fy: float = pos.y
	if _main != null and is_instance_valid(_main) and _main.has_method("_creature_foot_y"):
		fy = float(_main.call("_creature_foot_y", n))
	return Vector2(pos.x, fy).floor()


func is_wading(n: Node2D) -> bool:
	if _mask_img == null or not n.is_inside_tree() or is_airborne(n):
		return false
	return water_at(_feet_of(n)) > 0.0


static func is_airborne(n: Node) -> bool:
	if n.has_method("is_buyucu_airborne") and bool(n.call("is_buyucu_airborne")):
		return true
	for prop: String in ["_vampir_bat_form_active", "_vampir_bat_form", "_cadi_broom_active", "_cadi_broom", "_hadime_q_active", "_hadime_q",
			"_shaman_golem_jumping", "_korsan_airborne", "_matthew_ball_active", "in_limbo", "is_dead"]:
		if n.get(prop) == true:
			return true
	var mb: Variant = n.get("_matthew_ball")
	if mb is int and int(mb) > 0:
		return true
	var ride: Variant = n.get("cadi_ride_host_peer")
	if ride is int and int(ride) != 0:
		return true
	if n.has_method("creature_family") and FLYING_FAMILIES.has(str(n.call("creature_family"))):
		return true
	for c in n.get_children():
		if c.scene_file_path == MELEK_ASCEND_SCENE:
			return true
	return false


func _process(delta: float) -> void:
	_frame += 1
	if _main == null or not is_instance_valid(_main):
		_main = get_tree().current_scene
		if _main == null:
			return
	if _swamp:
		if _atmosphere == null or not is_instance_valid(_atmosphere):
			_atmosphere = get_tree().get_first_node_in_group("atmosphere")
		if _atmosphere != null:
			set_mud_wet(float(_atmosphere.get("mud_wet")), float(_atmosphere.get("rain_intensity")))
		_process_creature_slow(delta)
	var view: Rect2 = _view_rect().grow(VIEW_PAD)
	var tree := get_tree()
	var chars: Array = []
	for g: String in ["player", "remote_players"]:
		for p in tree.get_nodes_in_group(g):
			if p is Node2D:
				chars.append(p)
				for pn: String in PET_NODES:
					var pet: Node = (p as Node).get_node_or_null(pn)
					if pet is Node2D:
						chars.append(pet)
	for a in tree.get_nodes_in_group("player_allies"):
		if a is Node2D and not str((a as Node).get_script().resource_path if (a as Node).get_script() else "").contains("wraith"):
			chars.append(a)
	for n in chars:
		_update(n as Node2D, view, delta, false)
	for p in tree.get_nodes_in_group("player"):
		if p is Node2D and "wade_slow_active" in p:
			p.set("wade_slow_active", is_wading(p as Node2D))
	if _frame % WADE_ENEMY_EVERY == 0 or not _overlays.is_empty():
		var cand: Array = EnemyQueryScript.candidates(tree, view.get_center(), view.size.length() * 0.5)
		var full: bool = _frame % WADE_ENEMY_EVERY == 0
		for e in cand:
			var e2 := e as Node2D
			if e2 == null or not is_instance_valid(e2):
				continue
			if not full and not _overlays.has(e2.get_instance_id()):
				continue
			_update(e2, view, delta, true)
	for id in _overlays.keys():
		var ov_v: Variant = _overlays[id]
		if not is_instance_valid(ov_v) or not is_instance_valid((ov_v as Overlay).owner_node):
			_overlays.erase(id)
			continue
		var ov: Overlay = ov_v
		if ov.seen_frame != _frame and ov.visible:
			ov.set_wading(false)


func _update(n: Node2D, view: Rect2, delta: float, creature: bool) -> void:
	if not n.visible or not n.is_inside_tree():
		return
	var pos: Vector2 = n.global_position
	if not view.has_point(pos):
		return
	var id: int = n.get_instance_id()
	var ov: Overlay = null
	var ov_v: Variant = _overlays.get(id)
	if ov_v != null:
		if is_instance_valid(ov_v):
			ov = ov_v
		else:
			_overlays.erase(id)
	if is_airborne(n) or (creature and n.get("is_dead") == true):
		if ov != null:
			ov.set_wading(false)
		return
	var feet: Vector2 = _feet_of(n)
	var w: float = water_at(feet)
	if w <= 0.0:
		if ov != null:
			ov.last_pos = Vector2.INF
			ov.set_wading(false)
		return
	if ov == null:
		ov = _make_overlay(n)
		if ov == null:
			return
		_overlays[id] = ov
	ov.seen_frame = _frame
	var half: float = HALF_PLAYER
	var depth_max: float = DEPTH_PLAYER
	if creature or not (n.is_in_group("player") or n.is_in_group("remote_players")):
		var body: Vector2 = _creature_body(n)
		half = clampf(body.x * 0.62, 3.0, 26.0)
		depth_max = clampf(body.y * DEPTH_CREATURE_RATIO, 2.0, DEPTH_CREATURE_MAX) + (CREATURE_SHADOW_PAD if creature else 0.0)
	var depth: float = roundf(lerpf(DEPTH_MIN, depth_max, smoothstep(0.0, 1.0, w)))
	var sink: Variant = n.get("wade_sink_px")
	if sink is int and int(sink) > 0:
		depth += float(sink)
	var moving: bool = ov.last_pos != Vector2.INF and ov.last_pos.distance_to(pos) / maxf(delta, 0.0001) > MOVE_EPS
	ov.last_pos = pos
	for i in range(2):
		var r: Vector2 = ov.rings[i]
		if r.x < 1.0:
			r.x = minf(1.0, r.x + delta / RING_LIFE)
			ov.rings[i] = r
	ov.ring_timer -= delta
	if ov.ring_timer <= 0.0:
		ov.ring_timer = RING_EVERY_MOVING if moving else RING_EVERY_IDLE
		var slot: int = 0 if float(ov.rings[0].x) >= float(ov.rings[1].x) else 1
		ov.rings[slot] = Vector2(0.0, 1.0 if moving else 0.45)
	ov.half = roundf(half)
	ov.depth = depth
	ov.feet = feet
	var m: ShaderMaterial = ov.mat
	m.set_shader_parameter("ayak", feet)
	m.set_shader_parameter("yari_genislik", ov.half)
	m.set_shader_parameter("derinlik", depth)
	if not _mud.is_empty():
		m.set_shader_parameter("camur_esik", _mud_edge)
	m.set_shader_parameter("halkalar", Vector4(ov.rings[0].x, ov.rings[0].y, ov.rings[1].x, ov.rings[1].y))
	ov.set_wading(true)
	if creature and _sea:
		ov.set_sea_tint(smoothstep(0.0, SEA_TINT_FULL_W, w))
	ov.queue_redraw()


func _make_overlay(n: Node2D) -> Overlay:
	var vis: Node2D = null
	for cn: String in ["AnimatedSprite2D", "Sprite2D", "Anim", "Sprite"]:
		var c: Node = n.get_node_or_null(cn)
		if c is AnimatedSprite2D or c is Sprite2D:
			vis = c
			break
	if vis == null:
		for c in n.get_children():
			if c is AnimatedSprite2D or c is Sprite2D:
				vis = c
				break
	var ov := Overlay.new()
	ov.name = OVERLAY_NAME
	ov.owner_node = n
	ov.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("maske", _mask_tex)
	m.set_shader_parameter("maske_boyut", _mask_size)
	m.set_shader_parameter("maske_teksel", MASK_TEXEL)
	m.set_shader_parameter("halka_maks", RING_GROW)
	if not _mud.is_empty():
		m.set_shader_parameter("camur_maske", _mud_tex)
	var su_cfg: Dictionary = MapProfilesScript.current().get("su_doku", {})
	if su_cfg.has("renk"):
		m.set_shader_parameter("su_rengi", su_cfg["renk"])
	if su_cfg.has("sirt"):
		m.set_shader_parameter("parilti_rengi", su_cfg["sirt"])
	WaterFxScript.apply_murk(m, su_cfg)
	if _sea:
		m.set_shader_parameter("su_rengi", SEA_RING_WATER)
		m.set_shader_parameter("parilti_rengi", SEA_RING_SHINE)
		m.set_shader_parameter("ortu_ust", 0.0)
		m.set_shader_parameter("ortu_alt", 0.0)
		m.set_shader_parameter("cizgi_alfa", 0.0)
	ov.vis = vis
	ov.mat = m
	ov.material = m
	ov.visible = false
	var sh: Node = n.get_node_or_null("Shadow")
	ov.shadow = sh as CanvasItem
	n.add_child(ov)
	if vis != null and vis.get_parent() == n:
		ov.z_index = vis.z_index
		ov.z_as_relative = vis.z_as_relative
		n.move_child(ov, vis.get_index() + 1)
	return ov


func _creature_body(n: Node2D) -> Vector2:
	if n.has_meta("_wade_body"):
		return n.get_meta("_wade_body")
	var body := Vector2(10.0, 24.0)
	var harita: Node = _main.get_node_or_null("Harita") if _main != null else null
	var depth: Node = harita.get_node_or_null("DepthOccluders") if harita != null else null
	if depth != null and depth.has_method("creature_body"):
		body = depth.call("creature_body", n)
		body = Vector2(body.x / 1.15, body.y / 1.15)
	n.set_meta("_wade_body", body)
	return body


func _view_rect() -> Rect2:
	var vp: Viewport = get_viewport()
	if vp == null:
		return Rect2()
	var inv: Transform2D = vp.get_canvas_transform().affine_inverse()
	return Rect2(inv * Vector2.ZERO, Vector2.ZERO).expand(inv * vp.get_visible_rect().size)
