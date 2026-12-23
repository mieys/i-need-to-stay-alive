extends Node2D


const EnemyTime := preload("res://scripts/enemy_time.gd")
const TEXEL := 1.212
const PaladinDome := preload("res://scripts/paladin_dome.gd")
const PembeWall := preload("res://scripts/pembe_wall.gd")
const KalkanGuard := preload("res://scripts/kalkan_guard.gd")
const AbilitiesScript := preload("res://scripts/enemy_abilities.gd")
const ShieldBubbleHit := preload("res://scripts/shield_bubble_hit.gd")
const ProjectileRangeScript := preload("res://scripts/projectile_range.gd")
const LIFETIME := 2.2
const HIT_RADIUS := 6.0
const WALL_IGNORE_TIME := 0.08
const POOF_TIME := 0.2
const SPIT_ACID_DURATION := 2.5

const PALETTES := {
	"spear": [Color8(46, 30, 22), Color8(126, 84, 48), Color8(168, 118, 70), Color8(150, 158, 170), Color8(226, 232, 240)],
	"spit": [Color8(20, 46, 24), Color8(70, 150, 52), Color8(126, 206, 76), Color8(196, 246, 140), Color8(196, 246, 140)],
	"crystal": [Color8(42, 20, 66), Color8(122, 70, 196), Color8(176, 120, 236), Color8(232, 200, 255), Color8(255, 246, 255)],
	"spore": [Color8(34, 40, 18), Color8(84, 112, 34), Color8(134, 172, 52), Color8(198, 230, 108), Color8(246, 255, 196)],
}
const TRAIL_EVERY := 0.035
const TRAIL_LIFE := 0.38
const SHAPES := {
	"spear": [
		"..............33..",
		"11111111111113444.",
		"22222222222223444.",
		"..............33..",
	],
	"spit": [
		"....122..",
		"..112342.",
		"1.123442.",
		"..112222.",
		"....111..",
	],
	"crystal": [
		"...1222...",
		".11223442.",
		"1122334444",
		".11223332.",
		"...1222...",
	],
	"spore": [
		"..2332..",
		".234432.",
		"23444322",
		"23443221",
		"22332211",
		".222111.",
		"..1111..",
	],
}

static var _tex: Dictionary = {}

var data: Dictionary = {}
var authoritative: bool = false
var source: Node2D = null
var damage: float = 0.0

var _style: String = "spear"
var _dir: Vector2 = Vector2.RIGHT
var _speed: float = 240.0
var _max_dist: float = -1.0
var _travelled: float = 0.0
var _life: float = 0.0
var _poof: float = -1.0
var _walled: bool = false
var _sprite: Sprite2D = null
var _trail: Array = []
var _trail_acc: float = 0.0


static func build_image(style: String) -> Image:
	var rows: Array = SHAPES.get(style, SHAPES["spear"])
	var pal: Array = PALETTES.get(style, PALETTES["spear"])
	var h: int = rows.size()
	var w: int = String(rows[0]).length()
	var img := Image.create(w + 2, h + 2, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var filled := func(x: int, y: int) -> bool:
		return x >= 0 and y >= 0 and x < w and y < h and String(rows[y])[x] != "."
	for y in range(h):
		for x in range(w):
			if not filled.call(x, y):
				continue
			for d: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				if not filled.call(x + d.x, y + d.y):
					img.set_pixel(x + 1 + d.x, y + 1 + d.y, pal[0])
	for y in range(h):
		for x in range(w):
			var ch: String = String(rows[y])[x]
			if ch != ".":
				img.set_pixel(x + 1, y + 1, pal[clampi(int(ch), 1, pal.size() - 1)])
	return img


static func texture(style: String) -> Texture2D:
	if not _tex.has(style):
		_tex[style] = ImageTexture.create_from_image(build_image(style))
	return _tex[style]


func _ready() -> void:
	add_to_group(KalkanGuard.GROUP)
	z_index = 11
	_style = str(data.get("style", "spear"))
	_dir = Vector2(data.get("dir", Vector2.RIGHT))
	if _dir.length() < 0.01:
		_dir = Vector2.RIGHT
	_dir = _dir.normalized()
	_speed = float(data.get("speed", 240.0))
	_max_dist = float(data.get("dist", -1.0))
	_sprite = Sprite2D.new()
	_sprite.texture = texture(_style)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.scale = Vector2.ONE * TEXEL * _art_scale()
	add_child(_sprite)
	rotation = _dir.angle()
	if _style == "spore":
		_sprite.rotation = -rotation


func _tick_trail(delta: float, emit: bool) -> void:
	if _style != "spore":
		return
	for i in range(_trail.size() - 1, -1, -1):
		_trail[i]["t"] = float(_trail[i]["t"]) + delta
		if float(_trail[i]["t"]) >= TRAIL_LIFE:
			_trail.remove_at(i)
	if emit:
		_trail_acc += delta
		while _trail_acc >= TRAIL_EVERY:
			_trail_acc -= TRAIL_EVERY
			_trail.append({"p": global_position + Vector2(randf_range(-2.5, 2.5), randf_range(-2.5, 2.5)), "t": 0.0})
	queue_redraw()


func _physics_process(delta: float) -> void:
	delta = EnemyTime.dt(delta)
	if _poof >= 0.0:
		_poof += delta
		_tick_trail(delta, false)
		if _poof >= POOF_TIME and _trail.is_empty():
			queue_free()
		else:
			queue_redraw()
		return
	_life += delta
	_tick_trail(delta, true)
	if _life >= LIFETIME or not ProjectileRangeScript.within(self):
		_land()
		return
	var step: float = _speed * delta
	var prev_pos: Vector2 = global_position
	global_position += _dir * step
	_travelled += step
	var pw: Node2D = PembeWall.shot_blocker(get_tree(), prev_pos, global_position, HIT_RADIUS, _dir, _life <= delta)
	if pw != null:
		PembeWall.absorb_shot(pw, self, damage, authoritative)
		_walled = true
		_break()
		return
	if (_style == "spit" or _style == "spore") and _sprite:
		var k: float = 1.0 + 0.12 * sin(_life * (22.0 if _style == "spit" else 15.0))
		_sprite.scale = Vector2(TEXEL * k, TEXEL / k) * _art_scale()
	if _max_dist > 0.0 and _travelled >= _max_dist:
		_land()
		return
	if _life >= WALL_IGNORE_TIME and GameManager.is_position_blocked_by_forest(global_position):
		_break()
		return
	if GameManager.merchant_zone_active and global_position.distance_to(GameManager.merchant_zone_pos) <= GameManager.MERCHANT_ZONE_RADIUS:
		_break()
		return
	if HouseSiege.absorb_shot(global_position, damage, authoritative):
		_break()
		return
	for p in AbilitiesScript.shot_targets(get_tree()):
		var pn := p as Node2D
		if PaladinDome.node_contains(pn, global_position):
			if authoritative:
				PaladinDome.absorb_ranged_hit(pn, damage, source)
			_break()
			return
		KalkanGuard.guard_shot(pn, self)
		if pn.has_method("get_talon_ward_radius"):
			var ward_r: float = float(pn.call("get_talon_ward_radius"))
			if ward_r > 0.0 and global_position.distance_to(pn.global_position) <= ward_r:
				_break()
				return
		if ShieldBubbleHit.touches(pn, global_position, HIT_RADIUS):
			ShieldBubbleHit.impact(pn, global_position)
			if authoritative:
				AbilitiesScript.deal_special_damage(p, damage, source, _style)
			_land()
			return
		if global_position.distance_to(pn.global_position) <= HIT_RADIUS + AbilitiesScript.TARGET_BODY_RADIUS:
			if authoritative:
				AbilitiesScript.deal_special_damage(p, damage, source, _style)
			_land()
			return


func _art_scale() -> float:
	return 2.0 if _style == "spit" else 1.0


func _land() -> void:
	if _style == "spit" and authoritative and _poof < 0.0:
		var acid_dmg: float = float(data.get("acid", 0.0))
		if acid_dmg > 0.0 and not GameManager.is_position_blocked_by_forest(global_position):
			var pos: Vector2 = global_position
			var adata: Dictionary = {"duration": SPIT_ACID_DURATION}
			AbilitiesScript.spawn_world_fx(get_tree(), "acid", pos, adata, true, source if is_instance_valid(source) else null, acid_dmg)
			AbilitiesScript._broadcast_world_fx("acid", pos, adata)
	_break()


func _break() -> void:
	if _poof >= 0.0:
		return
	_poof = 0.0
	if _sprite:
		_sprite.visible = false
	rotation = 0.0
	queue_redraw()


func _draw() -> void:
	if _style == "spore":
		var pal_s: Array = PALETTES["spore"]
		for q: Dictionary in _trail:
			var u: float = float(q["t"]) / TRAIL_LIFE
			var lp: Vector2 = to_local(Vector2(q["p"]) + Vector2(0.0, -6.0 * u))
			var c: Color = pal_s[3] if u < 0.35 else pal_s[2]
			draw_rect(Rect2(lp - Vector2(TEXEL, TEXEL) * 0.5, Vector2(TEXEL, TEXEL)), Color(c, 0.85 * (1.0 - u)))
	if _poof < 0.0:
		return
	var t: float = clampf(_poof / POOF_TIME, 0.0, 1.0)
	if t >= 1.0:
		return
	var pal: Array = PALETTES.get(_style, PALETTES["spear"])
	var col := Color(pal[3], 1.0 - t)
	var px: float = TEXEL * 2.0
	for i in range(5):
		var a: float = float(i) / 5.0 * TAU + 0.4
		var r: float = 3.0 + 10.0 * t
		var p: Vector2 = (Vector2.from_angle(a) * r / TEXEL).round() * TEXEL
		draw_rect(Rect2(p - Vector2(px, px) * 0.5, Vector2(px, px)), col)
