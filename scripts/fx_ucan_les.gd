extends Node2D


const EnemyAimScript := preload("res://scripts/enemy_aim.gd")
const PlayerGibsScript := preload("res://scripts/player_gibs.gd")
const BodyShader := preload("res://shaders/ucan_les.gdshader")
const GROUP := &"ucan_les"
const MAX_ACTIVE := 12
const SPEED := 330.0
const DRAG := 0.55
const SPIN := 13.0
const SPIN_STEP := TAU / 16.0
const BASE_LIFT := 5.0
const ARC := 9.0
const LAND_FPS := 11.0
const HOLD := 0.3
const FADE := 0.25
const GHOST_GAP := 0.045
const GHOST_ALPHA := [0.36, 0.24, 0.14]
const SHADOW_COLOR := Color(40.0 / 255.0, 41.0 / 255.0, 63.0 / 255.0, 0.35)
const PX := 0.9

static var _material: ShaderMaterial = null

var key: String = ""
var _start: Vector2 = Vector2.ZERO
var _dir: Vector2 = Vector2.RIGHT
var _dist: float = 0.0
var _t: float = 0.0
var _landed: float = -1.0
var _center: float = 0.0
var _shadow_w: float = 12.0
var _row: int = 0
var _cols: int = 1
var _land_tex: Texture2D = null
var _fly_tex: Texture2D = null
var _fly_cols: int = 1
var _pivots: Array[Node2D] = []


static func duration(dist: float) -> float:
	return -log(1.0 - DRAG) * maxf(dist, 1.0) / (DRAG * SPEED)


static func travelled(t: float, dist: float) -> float:
	if dist <= 0.0:
		return 0.0
	return minf(dist, dist / DRAG * (1.0 - exp(-DRAG * SPEED * maxf(t, 0.0) / dist)))


static func height(t: float, dist: float) -> float:
	return BASE_LIFT + sin(PI * clampf(travelled(t, dist) / maxf(dist, 1.0), 0.0, 1.0)) * ARC


static func launch(enemy: Node2D, id: String, from: Vector2, dir: Vector2, dist: float) -> Node2D:
	if not is_instance_valid(enemy) or not enemy.is_inside_tree():
		return null
	var spr: Sprite2D = enemy.get("frame_sprite") as Sprite2D
	if spr == null or spr.texture == null or enemy.get_tree().get_nodes_in_group(GROUP).size() >= MAX_ACTIVE:
		return null
	var gib: Variant = enemy.get_meta(&"gib_fx") if enemy.has_meta(&"gib_fx") else null
	if is_instance_valid(gib):
		(gib as Node).queue_free()
	var body: Node2D = (load("res://scripts/fx_ucan_les.gd") as GDScript).new()
	body.call("_build", enemy, spr)
	body.set("key", id)
	body.add_to_group(GROUP)
	PlayerGibsScript.world_parent(enemy).add_child(body)
	spr.visible = false
	var shadow: CanvasItem = enemy.get_node_or_null("Shadow") as CanvasItem
	if shadow:
		shadow.visible = false
	body.call("hop", from, dir, dist)
	return body


static func apply_net(tree: SceneTree, pos: Vector2, data: Dictionary) -> void:
	var id: String = str(data.get("id", ""))
	var dir: Vector2 = Vector2(data.get("dir", Vector2.RIGHT))
	var dist: float = clampf(float(data.get("dist", 0.0)), 0.0, 400.0)
	if bool(data.get("hop", false)):
		for n in tree.get_nodes_in_group(GROUP):
			if str(n.get("key")) == id:
				n.call("hop", pos, dir, dist)
				return
		return
	launch(NetworkManager.find_enemy_by_net_id(int(data.get("net", 0))) as Node2D, id, pos, dir, dist)


func hop(from: Vector2, dir: Vector2, dist: float) -> void:
	_start = from
	_dir = dir.normalized() if dir.length() > 0.001 else Vector2.RIGHT
	_dist = dist
	_t = 0.0
	_landed = -1.0
	modulate.a = 1.0
	for i in _pivots.size():
		_pivots[i].visible = true
		var s: Sprite2D = _pivots[i].get_child(0) as Sprite2D
		s.material = _material
		_wear(s, _fly_tex, _fly_cols, 0)
	_pose()
	queue_redraw()


func _build(enemy: Node2D, spr: Sprite2D) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 3
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = BodyShader
	_cols = maxi(1, spr.hframes)
	_row = clampi(spr.frame / _cols, 0, maxi(0, spr.vframes - 1))
	_land_tex = spr.texture
	_fly_tex = enemy.get("walk_texture") as Texture2D
	var cell: Variant = enemy.get("cell_size")
	if _fly_tex == null or cell == null or int(cell) <= 0:
		_fly_tex = _land_tex
		_fly_cols = _cols
	else:
		_fly_cols = maxi(1, int(float(_fly_tex.get_width()) / float(cell)))
	_center = EnemyAimScript.lift(enemy)
	_shadow_w = clampf(float(enemy.get("_body_radius")) * 0.95, 8.0, 40.0)
	var off: Vector2 = spr.global_position - enemy.global_position
	for i in range(GHOST_ALPHA.size(), -1, -1):
		var pivot := Node2D.new()
		var s := Sprite2D.new()
		s.vframes = spr.vframes
		s.centered = spr.centered
		s.offset = spr.offset
		s.flip_h = spr.flip_h
		s.scale = spr.global_scale
		s.position = off + Vector2(0.0, _center)
		pivot.modulate = spr.modulate
		pivot.modulate.a = 1.0 if i == 0 else float(GHOST_ALPHA[i - 1])
		pivot.add_child(s)
		add_child(pivot)
		_pivots.push_front(pivot)


func _wear(s: Sprite2D, tex: Texture2D, cols: int, col: int) -> void:
	s.frame = 0
	s.texture = tex
	s.hframes = cols
	s.frame = _row * cols + mini(col, cols - 1)


func _process(delta: float) -> void:
	if _landed < 0.0:
		_t += delta
		_pose()
		if _t >= duration(_dist):
			_land()
		return
	_landed += delta
	var anim: float = float(maxi(0, _cols - 2)) / LAND_FPS
	(_pivots[0].get_child(0) as Sprite2D).frame = _row * _cols + mini(_cols - 1, 1 + int(_landed * LAND_FPS))
	if _landed > anim + HOLD:
		modulate.a = clampf(1.0 - (_landed - anim - HOLD) / FADE, 0.0, 1.0)
		if modulate.a <= 0.0:
			queue_free()


func _pose() -> void:
	global_position = _start + _dir * travelled(_t, _dist)
	var turn: float = SPIN * (-1.0 if _dir.x < 0.0 else 1.0)
	for i in _pivots.size():
		var t: float = maxf(0.0, _t - GHOST_GAP * float(i))
		var p: Node2D = _pivots[i]
		p.position = _dir * (travelled(t, _dist) - travelled(_t, _dist)) + Vector2(0.0, -_center - height(t, _dist))
		p.rotation = roundf(turn * t / SPIN_STEP) * SPIN_STEP


func _land() -> void:
	_landed = 0.0
	for i in _pivots.size():
		_pivots[i].visible = i == 0
	_pivots[0].position = Vector2(0.0, -_center)
	_pivots[0].rotation = 0.0
	var s: Sprite2D = _pivots[0].get_child(0) as Sprite2D
	s.material = null
	_wear(s, _land_tex, _cols, 1)
	queue_redraw()


func _draw() -> void:
	if _landed >= 0.0:
		return
	var rows: int = maxi(2, int(round(_shadow_w * 0.36 / PX)))
	for i in rows:
		var q: float = (float(i) + 0.5) / float(rows) * 2.0 - 1.0
		var w: float = roundf(_shadow_w * sqrt(1.0 - q * q) / PX) * PX
		draw_rect(Rect2(-w * 0.5, (float(i) - float(rows) * 0.5) * PX, w, PX), SHADOW_COLOR)
