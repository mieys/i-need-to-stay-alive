extends Node2D


const EnemyTime := preload("res://scripts/enemy_time.gd")
const TEXEL := 1.212
const WARN_FRAMES := preload("res://assets/fx/enemy_abilities/thorns_warn_frames.tres")
const THORN_FRAMES := preload("res://assets/fx/enemy_abilities/thorns_frames.tres")
const AbilitiesScript := preload("res://scripts/enemy_abilities.gd")
const ERUPT_HIT_DELAY := 0.14
const THORN_GROUND_OFFSET := Vector2(0.0, -(66.0 - 42.0))

var data: Dictionary = {}
var authoritative: bool = false
var source: Node2D = null
var damage: float = 0.0

var _anim: AnimatedSprite2D = null
var _warn: float = 1.0
var _radius: float = 42.0
var _t: float = 0.0
var _erupted: bool = false
var _hit_done: bool = false


func _ready() -> void:
	z_index = 0
	_warn = float(data.get("warn", 1.0))
	_radius = float(data.get("radius", 42.0))
	_anim = AnimatedSprite2D.new()
	_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_anim.scale = Vector2.ONE * TEXEL
	_anim.sprite_frames = WARN_FRAMES
	add_child(_anim)
	EnemyTime.slow_anim(_anim)
	_anim.play(&"loop")
	EnemyTime.wait(get_tree(), _warn + 3.0).timeout.connect(func() -> void:
		if is_instance_valid(self):
			queue_free())


func _process(delta: float) -> void:
	delta = EnemyTime.dt(delta)
	_t += delta
	if not _erupted:
		if AbilitiesScript.caster_disabled(source, data):
			queue_free()
			return
		if _t < _warn:
			return
		_erupted = true
		z_index = 2
		_anim.sprite_frames = THORN_FRAMES
		_anim.offset = THORN_GROUND_OFFSET
		_anim.play(&"erupt")
		_anim.animation_finished.connect(queue_free)
		return
	if authoritative and not _hit_done and _t - _warn >= ERUPT_HIT_DELAY:
		_hit_done = true
		for p in AbilitiesScript.damageable_players(get_tree()):
			if (p as Node2D).global_position.distance_to(global_position) <= _radius + AbilitiesScript.TARGET_BODY_RADIUS:
				AbilitiesScript.deal_special_damage(p, damage, source, "thorns")
