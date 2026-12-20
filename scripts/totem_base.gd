extends Node2D
class_name TotemBase
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")

const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")


signal died

const PixelDraw := preload("res://scripts/pixel_draw.gd")
const DepthOccluders := preload("res://scripts/depth_occluders.gd")
const DropShadowScript := preload("res://scripts/drop_shadow.gd")
const ShamanSfx := preload("res://scripts/shaman_sfx.gd")
var totem_kind: String = "shield"

var caster: Node = null
var network_instance_id: String = ""
var duration: float = 30.0
var _is_network_visual: bool = false
var _tick_timer: float = 0.0
const TICK_INTERVAL := 1.0

var totem_color: Color = Color(0.6, 0.8, 1.0)
var totem_radius: float = 220.0

@onready var _totem_sprite: Node2D = get_node_or_null("TotemSprite")
var rune_center: Vector2 = Vector2(-1.0, -10.0)
var _ground_shadow: Node2D = null
const SHADOW_SHRINK := 0.15
const DEPTH_SORT_GROUP := "ysort_props"
const DEPTH_Z := 0
const DEPTH_FRONT_Z := 2
const FOOT_Y := 2.0
const STONE_HALF_W := 12.0
const STONE_HEIGHT := 30.0
const DEPTH_EVERY := 3


func setup_from_player(p_caster: Node) -> void:
	caster = p_caster
	global_position = p_caster.global_position
	_apply_evolutions()


func _caster_has_evo(evo_id: String) -> bool:
	return is_instance_valid(caster) and caster.has_method("has_evo") and bool(caster.call("has_evo", evo_id))


func _apply_evolutions() -> void:
	if totem_kind == "shield" and _caster_has_evo("shaman_e1"):
		totem_radius *= EVO_AREA_MULT
		area_radius *= EVO_AREA_MULT
		if is_instance_valid(_aura):
			_aura.scale *= EVO_AREA_MULT


func mark_as_network_visual() -> void:
	_is_network_visual = true


func _ready() -> void:
	add_to_group("shaman_totems")
	add_to_group(DEPTH_SORT_GROUP)
	set_meta("_foot_visual", self)
	set_meta("_foot_local", FOOT_Y)
	z_index = DEPTH_Z
	get_tree().create_timer(duration).timeout.connect(_on_expire)
	call_deferred("_play_plant_sound")
	if _totem_sprite:
		_ground_shadow = DropShadowScript.attach(self, _totem_sprite, false, 2, Rect2(), true)
	_play_plant_animation()
	if _totem_sprite and "has_evo_func" in _totem_sprite:
		_totem_sprite.set("has_evo_func", _caster_has_evo)
	if area_damage_enabled and show_area_aura:
		_build_area_aura()


const PlantDustScene := preload("res://scenes/fx_totem_plant_dust.tscn")
const CollapseDustScene := preload("res://scenes/fx_totem_collapse_dust.tscn")
const RuneFlashScene := preload("res://scenes/fx_totem_rune_flash.tscn")

const PLANT_RISE_PIXELS := 10.0

func _play_plant_animation() -> void:
	if not _totem_sprite:
		_spawn_dust_child(PlantDustScene)
		return
	var target_y: float = _totem_sprite.position.y
	_totem_sprite.modulate.a = 0.0
	_totem_sprite.position.y = target_y + PLANT_RISE_PIXELS
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_method(func(v: float) -> void:
		_totem_sprite.position.y = roundf(v)
	, target_y + PLANT_RISE_PIXELS, target_y, 0.34) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_totem_sprite, "modulate:a", 1.0, 0.20)
	_spawn_dust_child(PlantDustScene)
	_spawn_rune_flash(rune_center, 0.75)


func _stone_hover() -> Vector2:
	if _totem_sprite and _totem_sprite.has_method("hover_world"):
		return Vector2(0.0, float(_totem_sprite.call("hover_world")))
	return Vector2.ZERO


func _flare_stone() -> void:
	if _totem_sprite and _totem_sprite.has_method("flare"):
		_totem_sprite.call("flare")


func _spawn_rune_flash(offset: Vector2, scale_mult: float) -> void:
	var flash: Node2D = RuneFlashScene.instantiate()
	flash.position = offset
	flash.scale = Vector2(scale_mult, scale_mult)
	if flash.has_method("setup_tint"):
		flash.call("setup_tint", totem_color)
	add_child(flash)


func _spawn_dust_child(scene: PackedScene) -> void:
	var burst: Node2D = scene.instantiate()
	burst.position = Vector2(0, 2)
	add_child(burst)


func _spawn_dust_sibling(scene: PackedScene) -> void:
	var scene_root: Node = get_tree().current_scene
	if scene_root == null or not is_instance_valid(scene_root):
		return
	var burst: Node2D = scene.instantiate()
	scene_root.add_child(burst)
	burst.global_position = global_position + Vector2(0, 2)


func _play_plant_sound() -> void:
	if not is_inside_tree():
		return
	ShamanSfx.play_at(get_tree().current_scene, str(ShamanSfx.PLANT.get(totem_kind, ShamanSfx.PLANT["shield"])), global_position, -4.0)


func _on_expire() -> void:
	died.emit()
	ShamanSfx.play_at(get_tree().current_scene, ShamanSfx.EXPIRE, global_position, -6.0)
	_spawn_dust_sibling(CollapseDustScene)
	queue_free()


func _update_depth() -> void:
	var base_y: float = global_position.y + FOOT_Y
	var top_y: float = base_y - STONE_HEIGHT
	var behind: bool = false
	for c: Vector4 in DepthOccluders.collect_characters(get_tree()):
		if c.y < base_y and c.y > top_y and absf(c.x - global_position.x) < STONE_HALF_W + c.z:
			behind = true
			break
	z_index = DEPTH_FRONT_Z if behind else DEPTH_Z


func _process(delta: float) -> void:
	if (Engine.get_process_frames() + get_instance_id()) % DEPTH_EVERY == 0:
		_update_depth()
	if is_instance_valid(_ground_shadow) and _totem_sprite and _totem_sprite.has_method("lift_frac"):
		_ground_shadow.scale.x = 1.0 - SHADOW_SHRINK * float(_totem_sprite.call("lift_frac"))
	if area_damage_enabled:
		_process_area_visuals(delta)
		_process_area_damage(delta)
	if _is_network_visual:
		return
	if not is_instance_valid(caster):
		return
	if _caster_in_safe_zone():
		return
	_tick_timer -= delta
	if _tick_timer > 0.0:
		return
	_tick_timer += _current_tick_interval()
	_tick()


func _tick() -> void:
	pass


func _current_tick_interval() -> float:
	return TICK_INTERVAL


var area_damage_enabled: bool = false
var area_radius: float = AREA_RADIUS
const EVO_AREA_MULT := 1.3
var show_area_aura: bool = true
const AREA_RADIUS := 180.0
const AREA_DAMAGE_ATTACK_POWER_RATIO := 0.20
const AREA_TICK_INTERVAL := 1.0
const AURA_FRAMES := preload("res://assets/fx/shaman_area/aura_frames.tres")
const PULSE_FRAMES := preload("res://assets/fx/shaman_area/pulse_frames.tres")
const WISP_FRAMES := preload("res://assets/fx/shaman_area/wisp_frames.tres")
const FxSprite := preload("res://scripts/fx_enemy_ability.gd")
const WISP_OFFSET := Vector2(0, -10)
var _aura: AnimatedSprite2D = null
var _area_pulse_timer: float = 0.0
var _area_damage_timer: float = 0.0


func _build_area_aura() -> void:
	_aura = AnimatedSprite2D.new()
	_aura.name = "AreaAura"
	_aura.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_aura.sprite_frames = AURA_FRAMES
	_aura.scale = Vector2.ONE * PixelDraw.TEXEL
	add_child(_aura)
	move_child(_aura, 0)
	_aura.play(&"loop")
	_aura.modulate.a = 0.0
	create_tween().tween_property(_aura, "modulate:a", 1.0, 0.8)


func _process_area_visuals(delta: float) -> void:
	_area_pulse_timer -= delta
	if _area_pulse_timer > 0.0:
		return
	_area_pulse_timer += AREA_TICK_INTERVAL
	var scene: Node = get_tree().current_scene
	if scene == null or not is_instance_valid(scene):
		return
	if show_area_aura:
		var pulse: Node2D = FxSprite.spawn(self, global_position, PULSE_FRAMES, &"play", 0)
		if pulse:
			move_child(pulse, 1)
	ShamanSfx.play_at(scene, ShamanSfx.AREA_PULSE, global_position, -18.0, 0.05)
	if _is_network_visual:
		for e in get_tree().get_nodes_in_group("enemies"):
			if e is Node2D and is_instance_valid(e) and e.get("is_dead") != true and global_position.distance_to((e as Node2D).global_position) <= area_radius:
				_spawn_void_wisp((e as Node2D).global_position)


func _caster_in_safe_zone() -> bool:
	if caster.has_method("is_safe_zone_frozen"):
		return caster.is_safe_zone_frozen()
	return caster.get("is_in_merchant_zone") == true


func _process_area_damage(delta: float) -> void:
	if _is_network_visual or not is_instance_valid(caster):
		return
	if _caster_in_safe_zone() or HouseSiege.muted(caster, self):
		return
	_area_damage_timer -= delta
	if _area_damage_timer > 0.0:
		return
	_area_damage_timer += AREA_TICK_INTERVAL
	if not ("damage_bonus" in caster):
		return
	var dmg: float = float(caster.damage_bonus) * AREA_DAMAGE_ATTACK_POWER_RATIO
	if dmg <= 0.0:
		return
	for e in EnemyQueryScript.candidates(get_tree(), global_position, area_radius + 1.0):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if not (e is Node2D):
			continue
		if global_position.distance_to((e as Node2D).global_position) > area_radius:
			continue
		if not e.has_method("take_damage"):
			continue
		_on_area_enemy_tick(e as Node2D)
		var is_crit: bool = false
		if caster.has_method("_roll_ability_crit"):
			is_crit = caster._roll_ability_crit()
		var hit_dmg: float = dmg
		if caster.has_method("_apply_ability_crit"):
			hit_dmg = caster._apply_ability_crit(dmg, is_crit)
		BalanceLogScript.tag(_area_balance_tag())
		e.call("take_damage", hit_dmg, is_crit)
		_spawn_void_wisp((e as Node2D).global_position)


func _area_balance_tag() -> StringName:
	return &"s:shaman_totem_alan"


func _on_area_enemy_tick(_enemy: Node2D) -> void:
	pass


func _spawn_void_wisp(enemy_pos: Vector2) -> void:
	var scene: Node = get_tree().current_scene
	if scene == null or not is_instance_valid(scene):
		return
	FxSprite.spawn(scene, enemy_pos + WISP_OFFSET, WISP_FRAMES, &"play", 2)
