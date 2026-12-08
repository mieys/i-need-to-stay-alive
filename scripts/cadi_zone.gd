extends Node2D


const CadiMath := preload("res://scripts/cadi_math.gd")
const EnemyAbilities := preload("res://scripts/enemy_abilities.gd")
const GROUP := "cadi_zones"
const SAFETY_EXTRA := 2.0

var potion: int = CadiMath.POTION_MAD
var duration: float = CadiMath.ZONE_DURATION
var size_mult: float = 1.0
var authoritative: bool = false
var on_scan: Callable = Callable()
var hit_ids: Dictionary = {}
var heal_timer: float = 0.0

var _sprite: AnimatedSprite2D = null
var _t: float = 0.0
var _scan_timer: float = 0.0
var _ending: bool = false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite = AnimatedSprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.sprite_frames = CadiMath.frames(str(CadiMath.ZONE_SHEETS.get(potion, "zone_mad")))
	_sprite.scale = Vector2.ONE * CadiMath.WORLD_TEXEL * size_mult
	_sprite.offset = -CadiMath.ZONE_CENTER_ART
	_sprite.modulate.a = float(CadiMath.ZONE_ALPHA[clampi(potion, 0, CadiMath.ZONE_ALPHA.size() - 1)])
	add_child(_sprite)
	_sprite.animation_finished.connect(_on_animation_finished)
	_sprite.play(&"intro")
	add_to_group(GROUP)
	_place_on_ground.call_deferred()


func _place_on_ground() -> void:
	if is_inside_tree():
		EnemyAbilities.place_on_ground(get_tree(), self)


func _on_animation_finished() -> void:
	if _sprite.animation == &"intro" and not _ending:
		_sprite.play(&"loop")
	elif _sprite.animation == &"outro":
		queue_free()


func radius() -> Vector2:
	return CadiMath.zone_radius(size_mult)


func contains(p: Vector2, margin: float = 0.0) -> bool:
	var r: Vector2 = radius()
	return CadiMath.in_ellipse(p, global_position, r.x + margin, r.y + margin)


func _physics_process(delta: float) -> void:
	_t += delta
	if _t < duration:
		if authoritative and on_scan.is_valid():
			_scan_timer -= delta
			if _scan_timer <= 0.0:
				_scan_timer += CadiMath.ZONE_SCAN_INTERVAL
				on_scan.call(self, CadiMath.ZONE_SCAN_INTERVAL)
		if not _ending and _t >= duration - CadiMath.ZONE_OUTRO_TIME:
			_ending = true
			_sprite.play(&"outro")
	elif _t > duration + SAFETY_EXTRA:
		queue_free()
