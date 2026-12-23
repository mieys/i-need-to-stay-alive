extends Node2D


const EnemyTime := preload("res://scripts/enemy_time.gd")
const TEXEL := 1.212
const PaladinDome := preload("res://scripts/paladin_dome.gd")
const PembeWall := preload("res://scripts/pembe_wall.gd")
const KalkanGuard := preload("res://scripts/kalkan_guard.gd")
const FLY_FRAMES := preload("res://assets/fx/enemy_abilities/fireball_frames.tres")
const IMPACT_FRAMES := preload("res://assets/fx/enemy_abilities/fire_impact_frames.tres")
const FxScript := preload("res://scripts/fx_enemy_ability.gd")
const AbilitiesScript := preload("res://scripts/enemy_abilities.gd")
const ShieldBubbleHit := preload("res://scripts/shield_bubble_hit.gd")
const ProjectileRangeScript := preload("res://scripts/projectile_range.gd")
const LIFETIME := 2.2
const HIT_RADIUS := 9.0
const WALL_IGNORE_TIME := 0.08
const BALL_OFFSET := Vector2(-(21.0 - 15.0), 0.0)

var data: Dictionary = {}
var authoritative: bool = false
var source: Node2D = null
var damage: float = 0.0

var _dir: Vector2 = Vector2.RIGHT
var _speed: float = 230.0
var _life: float = 0.0


func _ready() -> void:
	add_to_group(KalkanGuard.GROUP)
	z_index = 11
	_dir = Vector2(data.get("dir", Vector2.RIGHT))
	if _dir.length() < 0.01:
		_dir = Vector2.RIGHT
	_dir = _dir.normalized()
	_speed = float(data.get("speed", 230.0))
	rotation = _dir.angle()
	var anim := AnimatedSprite2D.new()
	anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	anim.scale = Vector2.ONE * TEXEL
	anim.sprite_frames = FLY_FRAMES
	anim.offset = BALL_OFFSET
	add_child(anim)
	EnemyTime.slow_anim(anim)
	anim.play(&"fly")


func _physics_process(delta: float) -> void:
	delta = EnemyTime.dt(delta)
	_life += delta
	if _life >= LIFETIME:
		queue_free()
		return
	if not ProjectileRangeScript.within(self):
		queue_free()
		return
	var prev_pos: Vector2 = global_position
	global_position += _dir * _speed * delta
	var pw: Node2D = PembeWall.shot_blocker(get_tree(), prev_pos, global_position, HIT_RADIUS, _dir, _life <= delta)
	if pw != null:
		PembeWall.absorb_shot(pw, self, damage, authoritative)
		_explode()
		return
	if _life >= WALL_IGNORE_TIME and GameManager.is_position_blocked_by_forest(global_position):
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
			_explode()
			return
		KalkanGuard.guard_shot(pn, self)
		if pn.has_method("get_talon_ward_radius"):
			var ward_r: float = float(pn.call("get_talon_ward_radius"))
			if ward_r > 0.0 and global_position.distance_to(pn.global_position) <= ward_r:
				_explode()
				return
		if ShieldBubbleHit.touches(pn, global_position, HIT_RADIUS):
			ShieldBubbleHit.impact(pn, global_position)
			if authoritative:
				AbilitiesScript.deal_special_damage(p, damage, source, "fireball")
			_explode()
			return
		if global_position.distance_to(pn.global_position) <= HIT_RADIUS + AbilitiesScript.TARGET_BODY_RADIUS:
			if authoritative:
				AbilitiesScript.deal_special_damage(p, damage, source, "fireball")
			_explode()
			return


func _explode() -> void:
	FxScript.spawn(get_tree().current_scene, global_position, IMPACT_FRAMES, &"play", 12)
	queue_free()
