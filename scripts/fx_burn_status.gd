extends Node2D

const FIRE_FRAMES := preload("res://assets/fx/burn/minik_alev_frames.tres")
const FxPixelGlow := preload("res://scripts/fx_pixel_glow.gd")
const IceFreeze := preload("res://scripts/fx_ice_freeze_status.gd")
const FLAME_WORLD_PX := 0.903
const FLAME_CELL := Vector2(13.0, 22.0)
const FLAME_ANCHOR_OFFSET := Vector2(0.0, -7.0)
const FLAME_SPOTS: Array[Vector2] = [Vector2(0.5, 0.07), Vector2(0.78, 0.52), Vector2(0.33, 0.70)]
const SIDE_FRAME_START: Array[int] = [0, 18]
const FLAME_FALLBACK_BODY := Rect2(-8.0, -14.0, 16.0, 24.0)
const OLD_FIRE_FRAME_H := 124.0
const SMOKE_VARIANTS := [
	preload("res://assets/fx/yer_tutucu/fx_burn_smoke_a_frames.tres"),
	preload("res://assets/fx/yer_tutucu/fx_burn_smoke_b_frames.tres"),
	preload("res://assets/fx/yer_tutucu/fx_burn_smoke_c_frames.tres"),
]

const FIRE_OPACITY := 1.0
const FIRE_BRIGHTNESS := 1.2
const SMOKE_OPACITY := 0.33

const EFFECT_SCALE := 0.729

const VERTICAL_OFFSET := -12.0

const FIRE_ONLY_SCALE := 0.5
const SMOKE_ONLY_SCALE := 0.9

@onready var _smoke: AnimatedSprite2D = $Smoke
@onready var _fire: AnimatedSprite2D = $Fire

const AllyFxDensity := preload("res://scripts/ally_fx_density.gd")
const BURN_GROUP := &"burn_status_fx"
const BUDGET_EVERY := 0.25
const RANK_STALE_MSEC := 200
const KEEP_BONUS := 0.85
static var _rank_msec: int = -1000000
static var _flames_ok: Dictionary = {}
var _timer: Timer = null
var _flame_on: bool = true
var _side_flames: Array[AnimatedSprite2D] = []
var _host_flip: int = -1


static func reset_rank() -> void:
	_rank_msec = -1000000
	_flames_ok.clear()


static func _rank(tree: SceneTree, cap: int) -> void:
	var now: int = Time.get_ticks_msec()
	if now - _rank_msec < RANK_STALE_MSEC:
		return
	_rank_msec = now
	_flames_ok.clear()
	var cam: Camera2D = tree.root.get_viewport().get_camera_2d()
	var center: Vector2 = cam.get_screen_center_position() if cam != null else Vector2.ZERO
	var arr: Array = []
	for n: Node in tree.get_nodes_in_group(BURN_GROUP):
		if not (n is Node2D) or not is_instance_valid(n):
			continue
		var d: float = (n as Node2D).global_position.distance_to(center)
		if bool(n.get("_flame_on")):
			d *= KEEP_BONUS
		arr.append([d, n.get_instance_id()])
	arr.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for i in mini(cap, arr.size()):
		_flames_ok[int(arr[i][1])] = true


func _budget_tick() -> void:
	if _timer != null:
		_timer.wait_time = BUDGET_EVERY
	var flip: int = _read_host_flip()
	if flip != _host_flip:
		_host_flip = flip
		_place_flame()
	var cap: int = AllyFxDensity.burn_flame_cap()
	var on: bool = true
	if cap > 0 and is_inside_tree():
		_rank(get_tree(), cap)
		on = _flames_ok.has(get_instance_id())
	if on != _flame_on:
		_flame_on = on
		_fire.visible = on
		if on:
			_fire.play("burn")
			for s: AnimatedSprite2D in _side_flames:
				s.play("burn_aralikli")
		else:
			_fire.pause()
			for s: AnimatedSprite2D in _side_flames:
				s.pause()


func _ready() -> void:
	add_to_group(BURN_GROUP)
	_timer = Timer.new()
	_timer.wait_time = BUDGET_EVERY
	_timer.timeout.connect(_budget_tick)
	add_child(_timer)
	_timer.start(randf_range(0.02, BUDGET_EVERY))
	position = Vector2(0.0, VERTICAL_OFFSET)
	scale = Vector2(EFFECT_SCALE, EFFECT_SCALE)

	_smoke.sprite_frames = SMOKE_VARIANTS[randi() % SMOKE_VARIANTS.size()]
	_smoke.modulate.a = SMOKE_OPACITY
	_smoke.play("burn")
	_fire.sprite_frames = FIRE_FRAMES
	_fire.modulate = Color.WHITE
	_fire.offset = FLAME_ANCHOR_OFFSET
	_fire.material = FxPixelGlow.material(FLAME_CELL)
	_fire.animation_finished.connect(_on_fire_anim_finished)
	_fire.play("ignite")
	for i in SIDE_FRAME_START.size():
		var s := AnimatedSprite2D.new()
		s.name = "Fire%d" % (i + 2)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.sprite_frames = FIRE_FRAMES
		s.offset = FLAME_ANCHOR_OFFSET
		s.material = _fire.material
		_fire.add_child(s)
		s.play("burn_aralikli")
		s.frame = SIDE_FRAME_START[i]
		_side_flames.append(s)
	_host_flip = _read_host_flip()
	_place_flame()
	_smoke.scale = Vector2(SMOKE_ONLY_SCALE, SMOKE_ONLY_SCALE)

	var smoke_tex: Texture2D = _smoke.sprite_frames.get_frame_texture("burn", 0)
	if smoke_tex:
		var smoke_h: float = smoke_tex.get_size().y * SMOKE_ONLY_SCALE
		var fire_h: float = OLD_FIRE_FRAME_H * FIRE_ONLY_SCALE
		_smoke.position.y = (fire_h - smoke_h) * 0.5


func _read_host_flip() -> int:
	var host: Node = get_parent()
	if host == null:
		return 0
	var s: Node = host.get_node_or_null("Sprite2D")
	if s == null or not (s as CanvasItem).visible:
		s = host.get_node_or_null("AnimatedSprite2D")
	if s == null:
		return 0
	var row: int = (s as Sprite2D).frame_coords.y if s is Sprite2D else (hash(String((s as AnimatedSprite2D).animation)) & 0xffff)
	return (1 if bool(s.get("flip_h")) else 0) + 2 * row


func _on_fire_anim_finished() -> void:
	if _fire.animation == &"ignite" and _flame_on:
		_fire.play("burn")


func _place_flame() -> void:
	var gs: Vector2 = global_scale
	_fire.scale = Vector2(FLAME_WORLD_PX / maxf(absf(gs.x), 0.001), FLAME_WORLD_PX / maxf(absf(gs.y), 0.001))
	var host: Node2D = get_parent() as Node2D
	var host_spots: Array[Vector2] = silhouette_spots(host)
	if host_spots.is_empty():
		var body: Rect2 = FLAME_FALLBACK_BODY
		if host != null:
			var r: Rect2 = IceFreeze.body_rect(host)
			if r.size.x > 1.0 and r.size.y > 1.0:
				body = r
		for f: Vector2 in FLAME_SPOTS:
			host_spots.append(body.position + body.size * f)
	var spots: Array[Vector2] = []
	for p: Vector2 in host_spots:
		spots.append((p - position) / scale)
	_fire.position = spots[0]
	for i in _side_flames.size():
		_side_flames[i].position = (spots[i + 1] - _fire.position) / _fire.scale


static var _spot_cache: Dictionary = {}
const SPOT_SHOULDER_Y := 0.45
const SPOT_HIP_Y := 0.68


static func silhouette_spots(host: Node2D) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if host == null:
		return out
	var node: Node2D = null
	var tex: Texture2D = null
	var region := Rect2i()
	var centered := true
	var offset := Vector2.ZERO
	var flip_h := false
	var flip_v := false
	var spr: Sprite2D = host.get_node_or_null("Sprite2D") as Sprite2D
	if spr != null and spr.visible and spr.texture != null and not spr.region_enabled:
		node = spr
		tex = spr.texture
		var cs := Vector2i(tex.get_size() / Vector2(maxi(spr.hframes, 1), maxi(spr.vframes, 1)))
		region = Rect2i(Vector2i(0, spr.frame_coords.y) * cs, cs)
		centered = spr.centered
		offset = spr.offset
		flip_h = spr.flip_h
		flip_v = spr.flip_v
	else:
		var anim: AnimatedSprite2D = host.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if anim == null or anim.sprite_frames == null or not anim.sprite_frames.has_animation(anim.animation):
			return out
		var t: Texture2D = anim.sprite_frames.get_frame_texture(anim.animation, 0)
		if t == null:
			return out
		node = anim
		if t is AtlasTexture and (t as AtlasTexture).atlas != null:
			tex = (t as AtlasTexture).atlas
			region = Rect2i((t as AtlasTexture).region)
		else:
			tex = t
			region = Rect2i(Vector2i.ZERO, Vector2i(t.get_size()))
		centered = anim.centered
		offset = anim.offset
		flip_h = anim.flip_h
		flip_v = anim.flip_v
	var tkey: String = tex.resource_path if tex.resource_path != "" else str(tex.get_rid())
	var key: String = "%s|%s" % [tkey, region]
	var local: Array = []
	if _spot_cache.has(key):
		local = _spot_cache[key]
	else:
		local = _frame_spots(tex, region)
		_spot_cache[key] = local
	if local.is_empty():
		return out
	var sc: Vector2 = node.scale.abs()
	var cell := Vector2(region.size)
	for p: Vector2 in local:
		var q: Vector2 = p
		if flip_h:
			q.x = -q.x
		if flip_v:
			q.y = -q.y
		q += offset
		if not centered:
			q += cell * 0.5
		out.append(node.position + q * sc)
	return out


static func _frame_spots(tex: Texture2D, region: Rect2i) -> Array:
	var img: Image = tex.get_image()
	if img == null:
		return []
	if img.is_compressed():
		img.decompress()
	region = region.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if region.size.x < 4 or region.size.y < 4:
		return []
	for thr: float in [0.98, 0.5]:
		var top := -1
		var bottom := -1
		for y in region.size.y:
			for x in region.size.x:
				if img.get_pixel(region.position.x + x, region.position.y + y).a >= thr:
					if top < 0:
						top = y
					bottom = y
					break
		if top < 0 or bottom - top < 6:
			continue
		var h: int = bottom - top
		var head_xs: Array[int] = []
		for y in range(top, mini(top + 3, bottom + 1)):
			head_xs.append_array(_row_xs(img, region, y, thr))
		if head_xs.is_empty():
			continue
		var hx: float = 0.0
		for x: int in head_xs:
			hx += float(x)
		hx /= float(head_xs.size())
		var sh := _row_run_end(img, region, top + roundi(h * SPOT_SHOULDER_Y), thr, 1)
		var hip := _row_run_end(img, region, top + roundi(h * SPOT_HIP_Y), thr, -1)
		if sh.x < 0 or hip.x < 0:
			continue
		var half := Vector2(region.size) * 0.5
		return [Vector2(hx + 0.5, float(top) + 1.5) - half, sh + Vector2(0.5, 0.5) - half, hip + Vector2(0.5, 0.5) - half]
	return []


static func _row_xs(img: Image, region: Rect2i, y: int, thr: float) -> Array[int]:
	var xs: Array[int] = []
	for x in region.size.x:
		if img.get_pixel(region.position.x + x, region.position.y + y).a >= thr:
			xs.append(x)
	return xs


static func _row_run_end(img: Image, region: Rect2i, y: int, thr: float, dir: int) -> Vector2:
	var xs := _row_xs(img, region, y, thr)
	if xs.is_empty():
		return Vector2(-1, -1)
	var x: int = xs[xs.size() / 2]
	while x + dir >= 0 and x + dir < region.size.x and img.get_pixel(region.position.x + x + dir, region.position.y + y).a >= thr:
		x += dir
	if xs.size() > 2:
		x -= dir
	return Vector2(x, y)
