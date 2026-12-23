extends Area2D

const PhysicsInterp := preload("res://scripts/physics_interp.gd")
const WeaponHitFx := preload("res://scripts/weapon_hit_fx.gd")
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")
const ProjectileRangeScript := preload("res://scripts/projectile_range.gd")
const EnemyAim := preload("res://scripts/enemy_aim.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const CrowdGuardScript := preload("res://scripts/crowd_guard.gd")

@export var speed: float = 400.0
@export var impact_scene: PackedScene
@export var impact_offset: Vector2 = Vector2.ZERO
@export var splash_radius: float = 0.0
@export var face_direction: bool = false
@export var impact_rotation_flip: bool = false
@export var impact_face_direction: bool = false

@export var impact_sounds: Array[AudioStream] = []
@export var impact_sound_volume_db: float = -8.79

var direction: Vector2 = Vector2.RIGHT
var damage: float = 10.0
var is_crit: bool = false
var shield_pen_percent: float = 0.0
var knockback_force: float = 0.0
var slow_percent: float = 0.0
var slow_duration: float = 5.0

var poison_tick_damage: float = 0.0
var poison_max_stacks: int = 0
var poison_duration: float = 0.0

var pierce_count: int = 0
var pierce_damage_percent: float = 0.3
var _hit_bodies: Array = []

var mark_max_stacks: int = 0

var chill_stacks: int = 0

var burn_on_hit_tick_damage: float = 0.0
const BURN_ON_HIT_DURATION := 3.0

var _shaman_burn_used: bool = false

var source_weapon: Node = null

@onready var color_rect: ColorRect = get_node_or_null("ColorRect")
@onready var anim: AnimatedSprite2D = get_node_or_null("Anim")

var _impacted: bool = false

const TrailFrames := preload("res://assets/fx/trails/trail_frames.tres")
const TRAIL_COLORS := {
	"arrow_projectile": Color(1.0, 0.95, 0.84),
	"tufek_projectile": Color(1.0, 0.93, 0.6),
	"tabanca_projectile": Color(1.0, 0.85, 0.55),
	"dart_projectile": Color(0.74, 1.0, 0.66),
}
const TRAIL_CRIT_COLOR := Color(1.0, 0.72, 0.52)
const ParticleTrail := preload("res://scripts/fx_particle_trail.gd")
const PARTICLE_TRAILS := {
	"fire_projectile": "fire",
	"ice_bolt_projectile": "buz_c",
}
const PoisonDripFx := preload("res://scripts/poison_drip_fx.gd")
const POISON_DRIP_SCENES := ["dart_projectile"]
var _poison_drip: bool = false
var _drip_acc: float = 0.0
var _drip_dist: float = 0.0
var _hit_feet: Vector2 = Vector2.INF
const TRAIL_SCALE := 1.212
var _trail: AnimatedSprite2D = null
var _trail_oriented: bool = false
var _trail_scale: float = TRAIL_SCALE
const ProjectileArt := preload("res://scripts/projectile_art.gd")
var _art_body: Node2D = null
var _art_rotates: bool = true
var _muzzle_path: String = ""
var _impact_on_body: bool = false


func _setup_trail() -> void:
	var key: String = scene_file_path.get_file().get_basename()
	if ProjectileArt.has_art(key):
		var parts: Dictionary = ProjectileArt.apply(self, key, TRAIL_CRIT_COLOR if is_crit else Color.WHITE)
		_art_body = parts["body"]
		_trail = parts["trail"]
		_trail_scale = ProjectileArt.world_px(key)
		_art_rotates = ProjectileArt.rotates(key)
		_muzzle_path = ProjectileArt.muzzle_path(key)
		_impact_on_body = ProjectileArt.impact_on_body(key)
		return
	if not TRAIL_COLORS.has(key):
		return
	_trail = AnimatedSprite2D.new()
	_trail.sprite_frames = TrailFrames
	_trail.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_trail.show_behind_parent = true
	_trail.centered = true
	_trail.offset = Vector2(-16.0, 0.0)
	var col: Color = TRAIL_CRIT_COLOR if is_crit else TRAIL_COLORS[key]
	_trail.modulate = Color(col.r, col.g, col.b, 0.9)
	_trail.visible = false
	add_child(_trail)
	_trail.play("launch")
	_trail.animation_finished.connect(func() -> void:
		if is_instance_valid(_trail) and _trail.animation == &"launch":
			_trail.play("fly"))


func _ready() -> void:
	PhysicsInterp.opt_in(self)
	body_entered.connect(_on_body_entered)
	get_tree().create_timer(2.0).timeout.connect(_on_life_timeout)
	if is_crit:
		if color_rect:
			color_rect.color = Color(1.0, 0.35, 0.15, 1.0)
		scale *= 1.4

	_setup_trail()
	_poison_drip = scene_file_path.get_file().get_basename() in POISON_DRIP_SCENES
	var particle_style: String = str(PARTICLE_TRAILS.get(scene_file_path.get_file().get_basename(), ""))
	if particle_style != "":
		ParticleTrail.attach(self, particle_style)
	if anim and anim.sprite_frames and anim.sprite_frames.has_animation("appear"):
		anim.animation_finished.connect(_on_appear_finished, CONNECT_ONE_SHOT)
		anim.play("appear")
	elif anim and anim.sprite_frames and anim.sprite_frames.has_animation("fly"):
		anim.play("fly")


var _extra_life: float = 0.0


func _on_life_timeout() -> void:
	if not is_instance_valid(self) or not is_inside_tree():
		return
	if _extra_life > 0.0:
		var more: float = _extra_life
		_extra_life = 0.0
		get_tree().create_timer(more).timeout.connect(_on_life_timeout)
		return
	queue_free()


func _on_appear_finished() -> void:
	if _impacted:
		return
	if anim and anim.sprite_frames and anim.sprite_frames.has_animation("fly"):
		anim.play("fly")


func _physics_process(delta: float) -> void:
	if _impacted:
		if _trail and _trail.visible:
			_trail.visible = false
		return
	if _trail and not _trail_oriented:
		_trail_oriented = true
		_trail.global_rotation = direction.angle()
		_trail.global_scale = Vector2.ONE * _trail_scale
		_trail.visible = true
	if _art_body:
		_art_body.global_rotation = direction.angle() if _art_rotates else 0.0
		if _trail:
			_trail.global_rotation = direction.angle()
		if not _art_body.visible:
			_art_body.visible = true
			_spawn_muzzle()
	if not ProjectileRangeScript.within(self):
		queue_free()
		return
	_net_homing(delta)
	position += direction * speed * delta
	if max_travel > 0.0:
		_travelled += speed * delta
		if _travelled >= max_travel:
			queue_free()
			return
	if _poison_drip:
		_drip_dist += speed * delta
		_drip_acc += PoisonDripFx.PUFF_RATE * delta
		while _drip_acc >= 1.0:
			_drip_acc -= 1.0
			PoisonDripFx.trail_puff(get_tree(), global_position - direction * PoisonDripFx.PUFF_BACK)
	_ew_poll_hits()


const IMPACT_BODY := 10.0


func impact_point() -> Vector2:
	var feet: Vector2 = _hit_feet if _hit_feet != Vector2.INF else global_position
	var o: Vector2 = global_position
	if o.y > feet.y - IMPACT_BODY * 0.6:
		o.y = feet.y - IMPACT_BODY
	return o


static var _muzzle_cache: Dictionary = {}


func _spawn_muzzle() -> void:
	if _muzzle_path == "" or get_tree().current_scene == null:
		return
	if not _muzzle_cache.has(_muzzle_path):
		_muzzle_cache[_muzzle_path] = load(_muzzle_path) if ResourceLoader.exists(_muzzle_path) else null
	var ps: PackedScene = _muzzle_cache[_muzzle_path]
	if ps == null:
		return
	var fx: Node2D = ps.instantiate() as Node2D
	get_tree().current_scene.add_child(fx)
	fx.global_position = global_position


const EnemyWorldHits := preload("res://scripts/enemy_world/enemy_world_hits.gd")
var _ew_hits: RefCounted = null


func _ew_poll_hits() -> void:
	var w: Object = EnemyWorldHits.world(get_tree())
	if w == null:
		return
	if _ew_hits == null:
		_ew_hits = EnemyWorldHits.new()
	for e in _ew_hits.poll(w, global_position, EnemyWorldHits.shape_radius(self) + SHOT_QUERY_EXTRA, _shot_hits):
		if _impacted:
			break
		if is_instance_valid(e):
			_shot_checked = true
			_on_body_entered(e)
			_shot_checked = false
	_ew_hits.mark(global_position)


const SHOT_QUERY_EXTRA := 28.0
var _shot_checked: bool = false


func _shot_hits(e: Object, a: Vector2, b: Vector2) -> bool:
	if not (e is Node2D) or not e.has_method("get_shot_radius"):
		return true
	var reach: float = float(e.call("get_shot_radius")) + EnemyWorldHits.shape_radius(self)
	return EnemyAim.segment_distance(e as Node2D, a, b) <= reach


const NET_HOMING_TURN := 9.0
var _home_target: Node2D = null
var _home_checked: bool = false


func _net_homing(delta: float) -> void:
	if not _home_checked:
		_home_checked = true
		if get_meta("network_spawned", false) and int(get_meta("home_id", 0)) > 0:
			_home_target = NetworkManager.find_enemy_by_net_id(int(get_meta("home_id"))) as Node2D
	if _home_target == null:
		return
	if not is_instance_valid(_home_target) or _home_target.get("is_dead") == true:
		_home_target = null
		return
	var want: Vector2 = (EnemyAim.point(_home_target) - global_position).normalized()
	direction = direction.slerp(want, clampf(NET_HOMING_TURN * delta, 0.0, 1.0)).normalized()
	if face_direction:
		rotation = direction.angle()


func _on_body_entered(body: Node) -> void:
	if _impacted:
		return
	if not _shot_checked and body.is_in_group("enemies") and EnemyWorldHits.world(get_tree()) != null and not _shot_hits(body, global_position - direction * speed * get_physics_process_delta_time(), global_position):
		return
	if get_meta("network_spawned", false):
		if body is Node2D and is_instance_valid(body):
			_hit_feet = (body as Node2D).global_position
		_spawn_impact()
		_play_impact_sound()
		var visual_pierce: int = int(get_meta("visual_pierce", 0))
		if visual_pierce > 0 and is_instance_valid(body) and body.is_in_group("enemies"):
			if not _hit_bodies.has(body):
				_hit_bodies.append(body)
			if _hit_bodies.size() <= visual_pierce:
				return
		_finish_or_play_impact()
		return
	if not is_instance_valid(body) or not (body.is_in_group("enemies") and body.has_method("take_damage")):
		return
	if _hit_bodies.has(body):
		return
	_hit_bodies.append(body)
	if body is Node2D:
		_hit_feet = (body as Node2D).global_position
		global_position = EnemyAim.point(body as Node2D)
	var is_primary_hit: bool = _hit_bodies.size() == 1
	var hit_damage: float = damage if is_primary_hit else damage * pierce_damage_percent
	if mark_max_stacks > 0 and body.has_method("get_mark_damage_mult"):
		hit_damage *= body.get_mark_damage_mult()
	BalanceLogScript.tag_weapon(source_weapon)
	DamageNumbersScript.separate_hits = separate_damage_numbers
	CrowdGuardScript.strike(body, not is_primary_hit, hit_damage, is_crit, shield_pen_percent)
	DamageNumbersScript.separate_hits = false
	if mark_max_stacks > 0 and body.has_method("apply_mark_stack"):
		body.apply_mark_stack(mark_max_stacks)
	if chill_stacks > 0 and body.has_method("apply_chill"):
		body.apply_chill(chill_stacks)
	if poison_tick_damage > 0.0 and body.has_method("apply_poison"):
		body.apply_poison(poison_tick_damage, float(poison_max_stacks), poison_duration)
	if slow_percent > 0.0 and body.has_method("apply_slow"):
		body.apply_slow(slow_percent, slow_duration)
	if burn_on_hit_tick_damage > 0.0 and body.has_method("apply_burn"):
		body.apply_burn(burn_on_hit_tick_damage, BURN_ON_HIT_DURATION)
	if not _shaman_burn_used and body.has_method("try_shaman_weapon_burn"):
		_shaman_burn_used = body.try_shaman_weapon_burn()
	_apply_knockback(body)
	if is_instance_valid(source_weapon) and source_weapon.has_method("evo_on_projectile_hit"):
		source_weapon.evo_on_projectile_hit(body, hit_damage, direction)
	if splash_radius > 0.0:
		_apply_splash_damage(body)
	if is_instance_valid(source_weapon) and source_weapon.has_method("enchant_on_projectile_hit"):
		source_weapon.enchant_on_projectile_hit(self, body, hit_damage, is_primary_hit)
	_spawn_impact()
	_play_impact_sound()
	if _hit_bodies.size() <= pierce_count:
		return
	_finish_or_play_impact()


func _apply_knockback(target: Node2D) -> void:
	if knockback_force <= 0.0 or not is_instance_valid(target):
		return
	var dir: Vector2 = direction.normalized() if direction.length() > 0.001 else Vector2.RIGHT
	if target.has_method("apply_knockback_distance"):
		target.apply_knockback_distance(dir, min(knockback_force, 400.0))
	elif target.has_method("apply_knockback_force"):
		target.apply_knockback_force(dir, min(knockback_force, 400.0))
	else:
		target.global_position += dir * min(knockback_force, 400.0)


func _apply_splash_damage(direct_hit: Node) -> void:
	var center: Vector2 = _hit_feet if _hit_feet != Vector2.INF else global_position
	for e in EnemyQueryScript.candidates(get_tree(), center, splash_radius):
		if e == direct_hit or not is_instance_valid(e):
			continue
		if not e.has_method("take_damage"):
			continue
		if center.distance_to(e.global_position) <= splash_radius:
			BalanceLogScript.tag_weapon(source_weapon)
			e.take_damage(damage, is_crit, shield_pen_percent, true)
			if is_instance_valid(source_weapon) and source_weapon.has_method("enchant_on_projectile_hit"):
				source_weapon.enchant_on_projectile_hit(self, e, damage, false)
			if burn_on_hit_tick_damage > 0.0 and e.has_method("apply_burn"):
				e.apply_burn(burn_on_hit_tick_damage, BURN_ON_HIT_DURATION)
			if not _shaman_burn_used and e.has_method("try_shaman_weapon_burn"):
				_shaman_burn_used = e.try_shaman_weapon_burn()


@export var impact_max_alive: int = 0
@export var max_travel: float = 0.0
@export var separate_damage_numbers: bool = false
const DamageNumbersScript := preload("res://scripts/damage_numbers.gd")
var _travelled: float = 0.0
@export var impact_scale: float = 1.0


func _spawn_impact() -> void:
	if has_meta("buyucu_surge"):
		preload("res://scripts/buyucu_fx.gd").surge_impact(self)
	if not impact_scene:
		return
	var budget_group: StringName = &""
	if impact_max_alive > 0:
		budget_group = StringName("impact_fx_" + impact_scene.resource_path.get_file())
		if get_tree().get_node_count_in_group(budget_group) >= impact_max_alive:
			return
	var fx = impact_scene.instantiate()
	get_tree().current_scene.add_child(fx)
	if budget_group != &"":
		(fx as Node).add_to_group(budget_group)
	if fx is Node2D:
		(fx as Node2D).scale *= impact_scale * WeaponHitFx.SCALE
	WeaponHitFx.apply(fx)
	fx.global_position = impact_point() if _impact_on_body else global_position + impact_offset
	if impact_face_direction and fx is Node2D and direction.length() > 0.001:
		fx.rotation = direction.angle()


func _play_impact_sound() -> void:
	if impact_sounds.is_empty():
		return
	if NetworkManager.should_throttle("projectile_impact_sound", 0.025):
		return
	var s := AudioStreamPlayer2D.new()
	s.stream = impact_sounds[randi_range(0, impact_sounds.size() - 1)]
	s.volume_db = impact_sound_volume_db
	s.pitch_scale = randf_range(0.92, 1.08)
	s.max_distance = 1500.0
	s.global_position = global_position
	get_tree().current_scene.add_child(s)
	s.play()
	s.finished.connect(s.queue_free)


func _finish_or_play_impact() -> void:
	if anim and anim.sprite_frames and anim.sprite_frames.has_animation("impact"):
		_impacted = true
		set_deferred("monitoring", false)
		if color_rect:
			color_rect.visible = false
		if impact_rotation_flip:
			anim.rotation += PI
		anim.animation_finished.connect(queue_free)
		anim.play("impact")
	else:
		queue_free()
