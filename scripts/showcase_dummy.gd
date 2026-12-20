extends "res://scripts/mission_target.gd"

const IDLE_TEX := preload("res://assets/fx/kukla/kukla_idle.png")
const HIT_TEX := preload("res://assets/fx/kukla/kukla_hit.png")
const FRAME := Vector2(80, 48)
const HIT_FRAMES := 7
const HIT_FPS := 16.0
const ROOT_SCALE := 0.5
const SPRITE_SCALE := 2.2368375 * EntityScale.SIZE
const SPRITE_OFFSET := Vector2(0, -20)
const FACE_LEFT := true
const SHADOW_SCALE := Vector2(22, 8)
const ART_HEIGHT := 39.0
const CHEST_FRACTION := 0.55
const ShadowBlobScript := preload("res://scripts/shadow_blob.gd")
const NET_ID := -1304
const BurnFxScene := preload("res://scenes/fx_burn_status.tscn")
const PoisonFxScene := preload("res://scenes/fx_poison_status.tscn")
const FreezeFxScene := preload("res://scenes/fx_ice_freeze_status.tscn")
const StunFxScene := preload("res://scenes/fx_stun_stars.tscn")
const ShockFxScript := preload("res://scripts/fx_shock_status.gd")
const FearFxScene := preload("res://scenes/fx_fear_status.tscn")
const SLIDE_MAX := 40.0
const SLIDE_HOLD := 0.5
const BleedFx := preload("res://scripts/bleed_wound_fx.gd")
const FX_SCALE := 1.0 / ROOT_SCALE
const STATUS_TICK := 0.15
const SLOW_TINT := Color(0.7, 0.85, 1.15)
const DUMMY_HP := 400.0
const REGEN_DELAY := 1.6
const SHAKE_PX := 2.5

static var _frames: SpriteFrames = null

var _spr: AnimatedSprite2D = null
var _since_hit: float = 99.0
var _shock_until_msec: int = 0
var _status_fx: Dictionary = {}
var _status_t: float = 0.0
var _fear_until_msec: int = 0
var _home_pos: Vector2 = Vector2.ZERO
var _slide_tw: Tween = null


func _init() -> void:
	mission_id = NET_ID
	scale = Vector2.ONE * ROOT_SCALE
	_body_radius = 16.0
	bar_offset = -84.0
	dmg_spawn_offset = Vector2(0, -42)
	max_health = DUMMY_HP
	health = DUMMY_HP


func get_aim_lift() -> float:
	return ART_HEIGHT * CHEST_FRACTION * SPRITE_SCALE * ROOT_SCALE


static func frames() -> SpriteFrames:
	if _frames != null:
		return _frames
	var sf := SpriteFrames.new()
	sf.add_animation(&"idle")
	sf.set_animation_loop(&"idle", true)
	sf.add_frame(&"idle", _atlas(IDLE_TEX, 0))
	sf.add_animation(&"hit")
	sf.set_animation_loop(&"hit", false)
	sf.set_animation_speed(&"hit", HIT_FPS)
	for i in range(1, HIT_FRAMES):
		sf.add_frame(&"hit", _atlas(HIT_TEX, i))
	_frames = sf
	return sf


static func _atlas(tex: Texture2D, i: int) -> AtlasTexture:
	var a := AtlasTexture.new()
	a.atlas = tex
	a.region = Rect2(Vector2(FRAME.x * i, 0), FRAME)
	return a


func _build_visual() -> void:
	var sh := Node2D.new()
	sh.name = "Shadow"
	sh.set_script(ShadowBlobScript)
	sh.scale = SHADOW_SCALE
	sh.position = Vector2(0, 2)
	add_child(sh)
	_spr = AnimatedSprite2D.new()
	_spr.flip_h = FACE_LEFT
	_spr.name = "Kukla"
	_spr.sprite_frames = frames()
	_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_spr.scale = Vector2.ONE * SPRITE_SCALE
	_spr.offset = SPRITE_OFFSET
	_spr.animation_finished.connect(func() -> void: _spr.play(&"idle"))
	add_child(_spr)
	_spr.play(&"idle")


func _ready() -> void:
	super()
	_home_pos = position
	_stretch_body_to_chest()


func _stretch_body_to_chest() -> void:
	for c: Node in get_children():
		if c is CollisionShape2D:
			var lift: float = get_aim_lift() / ROOT_SCALE
			var cap := CapsuleShape2D.new()
			cap.radius = _body_radius
			cap.height = lift + _body_radius * 2.0
			(c as CollisionShape2D).shape = cap
			(c as CollisionShape2D).position = Vector2(0.0, -lift * 0.5)
			return


func _physics_process(delta: float) -> void:
	super(delta)
	_status_t -= delta
	if _status_t <= 0.0:
		_status_t = STATUS_TICK
		_sync_status_fx()
	_since_hit += delta
	if _since_hit >= REGEN_DELAY and (health < max_health or shield < max_shield):
		health = max_health
		shield = max_shield
		_refresh_bar()


func apply_element(kind: String, p: Dictionary) -> void:
	match kind:
		"shock":
			_shock_until_msec = maxi(_shock_until_msec, Time.get_ticks_msec() + int(float(p.get("dur", 4.0)) * 1000.0))
		"frost_slow":
			super("slow", {"pct": float(p.get("pct", 0.3)), "dur": float(p.get("dur", 3.0))})
		_:
			super(kind, p)


func apply_fear(_source_pos: Vector2, duration: float = 0.0) -> void:
	_fear_until_msec = maxi(_fear_until_msec, Time.get_ticks_msec() + int(maxf(duration, 1.5) * 1000.0))


func apply_fear_wander(duration: float, _affect_boss: bool = false) -> void:
	apply_fear(Vector2.ZERO, duration)


func is_shocked() -> bool:
	return Time.get_ticks_msec() < _shock_until_msec


func _sync_status_fx() -> void:
	var now: int = Time.get_ticks_msec()
	_set_status_fx("burn", is_burning(), BurnFxScene, Vector2.ZERO, 0.0)
	_set_status_fx("poison", is_poisoned(), PoisonFxScene, Vector2(0.0, bar_offset * 0.5), 0.0)
	_set_status_fx("freeze", is_frozen_now(), FreezeFxScene, Vector2.ZERO, float(_frozen_until_msec - now) / 1000.0)
	_set_status_fx("stun", now < _stun_until_msec, StunFxScene, Vector2.ZERO, float(_stun_until_msec - now) / 1000.0)
	_set_status_fx("shock", is_shocked(), null, Vector2.ZERO, 0.0)
	_set_status_fx("fear", now < _fear_until_msec, FearFxScene, Vector2.ZERO, float(_fear_until_msec - now) / 1000.0)
	if _dots.has("bleed") and int(_dots["bleed"]["until"]) >= now:
		BleedFx.show_on(self, maxi(3, int(_dots["bleed"]["stacks"])), 0.6, -1, 0.3, false, true)
	if _spr != null:
		var slowed: bool = slow_factor() < 1.0 or is_frozen_now()
		_spr.modulate = SLOW_TINT if slowed else Color.WHITE


func _set_status_fx(key: String, on: bool, scene: PackedScene, at: Vector2, dur: float) -> void:
	var fx: Variant = _status_fx.get(key)
	var alive: bool = fx != null and is_instance_valid(fx)
	if not on:
		if alive:
			(fx as Node).queue_free()
		_status_fx.erase(key)
		return
	if alive:
		return
	var n: Node2D
	if scene != null:
		n = scene.instantiate() as Node2D
	else:
		n = Node2D.new()
		n.set_script(ShockFxScript)
		n.set("radius", _body_radius)
	n.position = at
	n.scale = Vector2.ONE * FX_SCALE
	add_child(n)
	if scene != null and dur > 0.0 and n.has_method("setup"):
		if key == "freeze":
			n.call("setup", dur, _body_radius)
		else:
			n.call("setup", dur)
	_status_fx[key] = n


func _on_hit_host(_amount: float) -> void:
	_since_hit = 0.0
	if _spr:
		_spr.play(&"hit")
		_spr.frame = 0


func _die() -> void:
	health = max_health
	_refresh_bar()


func vanish() -> void:
	pass


func _shake(dir: Vector2) -> void:
	if _spr == null:
		return
	var d: Vector2 = dir.normalized() if dir.length() > 0.01 else Vector2.RIGHT
	var tw := _spr.create_tween()
	tw.tween_property(_spr, "position", d * SHAKE_PX / ROOT_SCALE, 0.06)
	tw.tween_property(_spr, "position", Vector2.ZERO, 0.14)
	_on_hit_host(0.0)


func _slide(dir: Vector2, distance: float) -> void:
	_shake(dir)
	if not is_inside_tree():
		return
	var d: Vector2 = dir.normalized() if dir.length() > 0.01 else Vector2.RIGHT
	if _slide_tw != null and _slide_tw.is_valid():
		_slide_tw.kill()
	_slide_tw = create_tween()
	_slide_tw.tween_property(self, "position", _home_pos + d * clampf(distance, 8.0, SLIDE_MAX), 0.12)
	_slide_tw.tween_interval(SLIDE_HOLD)
	_slide_tw.tween_property(self, "position", _home_pos, 0.3)


func apply_skill_push(dir: Vector2, distance: float, _ult: bool = false) -> void:
	_slide(dir, distance)


func apply_knockback_distance(dir: Vector2, distance: float) -> void:
	_slide(dir, distance)


func apply_knockback_force(dir: Vector2, force: float) -> void:
	_slide(dir, force * 0.1)
