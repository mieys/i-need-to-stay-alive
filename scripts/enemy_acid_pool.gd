extends Node2D


const EnemyTime := preload("res://scripts/enemy_time.gd")
const TEXEL := 1.212
const ACID_FRAMES := preload("res://assets/fx/enemy_abilities/acid_frames.tres")
const BURST_FRAMES := preload("res://assets/fx/enemy_abilities/zombie_frames.tres")
const FxScript := preload("res://scripts/fx_enemy_ability.gd")
const AbilitiesScript := preload("res://scripts/enemy_abilities.gd")
const TICK_INTERVAL := 0.5
const TICK_DAMAGE_SCALE := TICK_INTERVAL / 1.0
const FEET_OFFSET := Vector2(0.0, 14.0)
const RADIUS_X := 34.0 * TEXEL
const RADIUS_Y := 16.0 * TEXEL

var data: Dictionary = {}
var authoritative: bool = false
var source: Node2D = null
var damage: float = 0.0

var _anim: AnimatedSprite2D = null
var _duration: float = 4.0
var _t: float = 0.0
var _outro: bool = false
var _next_hit: Dictionary = {}


func _ready() -> void:
	z_index = 0
	_duration = float(data.get("duration", 4.0))
	_anim = AnimatedSprite2D.new()
	_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_anim.scale = Vector2.ONE * TEXEL
	_anim.sprite_frames = ACID_FRAMES
	_anim.modulate.a = float(data.get("alpha", 1.0))
	add_child(_anim)
	EnemyTime.slow_anim(_anim)
	_anim.play(&"intro")
	_anim.animation_finished.connect(_on_anim_finished)
	FxScript.spawn(get_parent(), global_position + Vector2(0.0, -6.0), BURST_FRAMES, &"burst", 3)
	EnemyTime.wait(get_tree(), _duration + 3.0).timeout.connect(func() -> void:
		if is_instance_valid(self):
			queue_free())


func _on_anim_finished() -> void:
	if _anim.animation == &"intro":
		EnemyTime.slow_anim(_anim)
		_anim.play(&"loop")
	elif _anim.animation == &"outro":
		queue_free()


func _process(delta: float) -> void:
	delta = EnemyTime.dt(delta)
	_t += delta
	if _t >= _duration:
		if not _outro:
			_outro = true
			_anim.play(&"outro")
		return
	if not authoritative:
		return
	for p in AbilitiesScript.damageable_players(get_tree()):
		var rel: Vector2 = (p as Node2D).global_position + FEET_OFFSET - global_position
		var rx: float = RADIUS_X + AbilitiesScript.TARGET_BODY_RADIUS
		var ry: float = RADIUS_Y + AbilitiesScript.TARGET_BODY_RADIUS
		if (rel.x / rx) * (rel.x / rx) + (rel.y / ry) * (rel.y / ry) > 1.0:
			continue
		var id: int = p.get_instance_id()
		if _t < float(_next_hit.get(id, 0.0)):
			continue
		_next_hit[id] = _t + TICK_INTERVAL
		AbilitiesScript.deal_special_damage(p, damage * TICK_DAMAGE_SCALE, source, "acid")
