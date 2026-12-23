extends Node2D


const EnemyTime := preload("res://scripts/enemy_time.gd")
const PaladinDome := preload("res://scripts/paladin_dome.gd")
const PembeWall := preload("res://scripts/pembe_wall.gd")
const KalkanGuard := preload("res://scripts/kalkan_guard.gd")
const AbilitiesScript := preload("res://scripts/enemy_abilities.gd")
const ShieldBubbleHit := preload("res://scripts/shield_bubble_hit.gd")
const FxUtil := preload("res://scripts/boss_fx_util.gd")
const SHEET := "res://assets/fx/demon/fire_shot.png"
const WALL_IGNORE_TIME := 0.06
const COVER_GRACE := 0.3

var data: Dictionary = {}
var authoritative: bool = false
var source: Node2D = null
var damage: float = 0.0

var _dir: Vector2 = Vector2.RIGHT
var _speed: float = 300.0
const ProjectileRangeScript := preload("res://scripts/projectile_range.gd")
var _max_life: float = 3.0
var _radius: float = 9.0
var _blast: float = 44.0
var _life: float = 0.0
var _done: bool = false
var _range: float = 0.0
var _traveled: float = 0.0
var _left_cover: bool = false


func _ready() -> void:
	add_to_group(KalkanGuard.GROUP)
	z_index = 11
	_dir = Vector2(data.get("dir", Vector2.RIGHT))
	if _dir.length() < 0.01:
		_dir = Vector2.RIGHT
	_dir = _dir.normalized()
	_speed = float(data.get("speed", 300.0))
	_max_life = float(data.get("life", 3.0))
	_radius = float(data.get("radius", 9.0))
	_blast = float(data.get("blast", 44.0))
	_range = float(data.get("range", 0.0))
	rotation = _dir.angle()
	var sp := Sprite2D.new()
	sp.texture = load(SHEET) as Texture2D
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.hframes = 4
	sp.frame = 0
	sp.scale = Vector2.ONE * 1.3
	sp.offset = Vector2(-8.0, 0.0)
	add_child(sp)


func _physics_process(delta: float) -> void:
	delta = EnemyTime.dt(delta)
	if _done:
		return
	_life += delta
	if _life >= _max_life:
		queue_free()
		return
	if _range > 0.0:
		if _traveled >= _range:
			queue_free()
			return
	elif not ProjectileRangeScript.within(self):
		queue_free()
		return
	if _traveled <= 0.0:
		_left_cover = not GameManager.is_position_blocked_by_forest(global_position)
	var prev_pos: Vector2 = global_position
	global_position += _dir * _speed * delta
	_traveled += _speed * delta
	var pw: Node2D = PembeWall.shot_blocker(get_tree(), prev_pos, global_position, _radius, _dir, _life <= delta)
	if pw != null:
		PembeWall.absorb_shot(pw, self, damage, authoritative)
		_explode(false)
		return
	if _life >= WALL_IGNORE_TIME:
		var blocked: bool = GameManager.is_position_blocked_by_forest(global_position)
		if not _left_cover:
			if not blocked:
				_left_cover = true
			elif _life >= COVER_GRACE:
				_explode()
				return
		elif blocked:
			_explode()
			return
	if GameManager.merchant_zone_active and global_position.distance_to(GameManager.merchant_zone_pos) <= GameManager.MERCHANT_ZONE_RADIUS:
		_explode()
		return
	if HouseSiege.absorb_shot(global_position, damage, authoritative):
		_explode()
		return
	for p in AbilitiesScript.shot_targets(get_tree()):
		var pn := p as Node2D
		if PaladinDome.node_contains(pn, global_position):
			if authoritative:
				PaladinDome.absorb_ranged_hit(pn, damage, source)
			_explode(false)
			return
		KalkanGuard.guard_shot(pn, self)
		if pn.has_method("get_talon_ward_radius"):
			var ward_r: float = float(pn.call("get_talon_ward_radius"))
			if ward_r > 0.0 and global_position.distance_to(pn.global_position) <= ward_r:
				_explode(false)
				return
		if ShieldBubbleHit.touches(pn, global_position, _radius):
			ShieldBubbleHit.impact(pn, global_position)
			_explode()
			return
		if global_position.distance_to(pn.global_position) <= _radius + AbilitiesScript.TARGET_BODY_RADIUS:
			_explode()
			return


func _explode(damaging: bool = true) -> void:
	_done = true
	if authoritative and damaging:
		for p in AbilitiesScript.shot_targets(get_tree()):
			if global_position.distance_to((p as Node2D).global_position) <= _blast + AbilitiesScript.TARGET_BODY_RADIUS:
				AbilitiesScript.deal_special_damage(p, damage, source, "demonfire")
	FxUtil.play_once(get_tree().current_scene, global_position, FxUtil.frames_from_strip(SHEET, 32, 24, &"burst", 14.0, false, 1, 3), &"burst", 2.2)
	queue_free()
