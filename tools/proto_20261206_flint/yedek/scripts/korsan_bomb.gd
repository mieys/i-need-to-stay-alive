extends Node2D
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")


const KorsanFxMath := preload("res://scripts/korsan_fx_math.gd")
const EXPLOSION_FX_SCENE := preload("res://scenes/fx_korsan_explosion.tscn")
const BOMB_FRAMES := preload("res://assets/fx/korsan/bomb_frames.tres")
const WORLD_TEXEL := 0.65
const SHEET_OFFSET := Vector2(3.5, -35.5)

var damage: float = 20.0
var radius: float = KorsanFxMath.BOMB_RADIUS
var _is_detonated: bool = false

var owner_player: Node2D = null
var stun_time: float = 0.0
var gold_on_kill: bool = false

@onready var sprite: Sprite2D = $Sprite2D
var _anim: AnimatedSprite2D = null


func _ready() -> void:
	if sprite:
		sprite.visible = false
	_anim = AnimatedSprite2D.new()
	_anim.sprite_frames = BOMB_FRAMES
	_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_anim.scale = Vector2.ONE * WORLD_TEXEL
	_anim.offset = SHEET_OFFSET
	add_child(_anim)
	_anim.play("drop")
	_anim.animation_finished.connect(func() -> void:
		if is_instance_valid(_anim) and _anim.animation == &"drop":
			_anim.play("idle"))


func detonate() -> void:
	if _is_detonated:
		return
	_is_detonated = true
	var is_crit: bool = false
	var dmg: float = damage
	if owner_player and is_instance_valid(owner_player) and owner_player.has_method("_roll_ability_crit"):
		is_crit = owner_player._roll_ability_crit()
		dmg = owner_player._apply_ability_crit(dmg, is_crit)
	for e in EnemyQueryScript.candidates(get_tree(), global_position, radius):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if global_position.distance_to(e.global_position) <= radius and e.has_method("take_damage"):
			if gold_on_kill and e.has_method("apply_element"):
				e.apply_element("evo_gold", {"dur": 0.6})
			BalanceLogScript.tag(&"s:korsan_bomba")
			e.take_damage(dmg, is_crit, 0.0, true)
			if stun_time > 0.0 and e.has_method("apply_stun"):
				BalanceLogScript.on_cc("s:korsan_bomba", "stun", e, stun_time)
				e.apply_stun(stun_time)
	_spawn_explosion_fx()
	queue_free()


func _spawn_explosion_fx() -> void:
	var fx := EXPLOSION_FX_SCENE.instantiate()
	get_tree().current_scene.add_child(fx)
	fx.global_position = global_position
	if fx.has_method("setup"):
		fx.setup(radius, Color(1.0, 0.6, 0.2))
