extends TotemBase
class_name TotemAttack

const VisionFogScript: GDScript = preload("res://scripts/vision_fog.gd")
const PembeWall := preload("res://scripts/pembe_wall.gd")

const ATTACK_POWER_RATIO := 1.0

const BOLT_ORIGIN_OFFSET := Vector2(-1, -10)

const TotemFireBolt := preload("res://scripts/fx_totem_fire_bolt.gd")
var _visual_shot_timer: float = 0.0

const EVO_BURN_RATIO := 0.10
const EVO_BURN_TIME := 3.0
const EVO_BLAST_RADIUS := 90.0
const EVO_BLAST_RATIO := 0.5


func _init() -> void:
	totem_kind = "attack"
	totem_color = Color(1.0, 0.55, 0.25)
	totem_radius = 260.0
	rune_center = BOLT_ORIGIN_OFFSET


func _process(delta: float) -> void:
	super(delta)
	if not _is_network_visual:
		return
	_visual_shot_timer -= delta
	if _visual_shot_timer > 0.0:
		return
	_visual_shot_timer += _current_tick_interval()
	if HouseSiege.muted(caster, self):
		return
	var vis_target: Node2D = _find_nearest_enemy()
	if vis_target:
		TotemFireBolt.spawn(get_tree().current_scene, global_position + BOLT_ORIGIN_OFFSET + _stone_hover(), vis_target, totem_color, _blast_radius())
		_on_fired(vis_target)


func _on_fired(target: Node2D) -> void:
	_flare_stone()
	if _totem_sprite and _totem_sprite.has_method("kick") and is_instance_valid(target):
		_totem_sprite.call("kick", target.global_position - (global_position + BOLT_ORIGIN_OFFSET))


func _blast_radius() -> float:
	return EVO_BLAST_RADIUS if _caster_has_evo("shaman_qf") else 0.0


func _tick() -> void:
	if HouseSiege.muted(caster, self):
		return
	if not ("damage_bonus" in caster):
		return
	var target: Node2D = _find_nearest_enemy()
	if not target:
		return
	var dmg: float = float(caster.damage_bonus) * ATTACK_POWER_RATIO
	var is_crit: bool = false
	if caster.has_method("_roll_ability_crit"):
		is_crit = caster._roll_ability_crit()
	if caster.has_method("_apply_ability_crit"):
		dmg = caster._apply_ability_crit(dmg, is_crit)
	if target.has_method("take_damage"):
		var hit_pos: Vector2 = target.global_position
		var evo_ls: float = float(caster.call("get_shaman_totem_lifesteal")) if caster.has_method("get_shaman_totem_lifesteal") else 0.0
		if evo_ls > 0.0 and "evo_hit_lifesteal" in caster:
			caster.set("evo_hit_lifesteal", evo_ls)
		dmg *= PembeWall.skill_amp(get_tree(), global_position + BOLT_ORIGIN_OFFSET, hit_pos)
		BalanceLogScript.tag(&"s:shaman_totem")
		target.call("take_damage", dmg, is_crit)
		if evo_ls > 0.0 and "evo_hit_lifesteal" in caster:
			caster.set("evo_hit_lifesteal", 0.0)
		if _caster_has_evo("shaman_q2") and is_instance_valid(target) and target.get("is_dead") != true and target.has_method("apply_burn"):
			target.call("apply_burn", float(caster.damage_bonus) * EVO_BURN_RATIO, EVO_BURN_TIME)
		var blast: float = _blast_radius()
		if blast > 0.0:
			_explode(target, hit_pos, dmg * EVO_BLAST_RATIO, blast)
		TotemFireBolt.spawn(get_tree().current_scene, global_position + BOLT_ORIGIN_OFFSET + _stone_hover(), target, totem_color, blast)
		_on_fired(target)


func _explode(hit_target: Node2D, center: Vector2, blast_dmg: float, radius: float) -> void:
	if blast_dmg <= 0.0:
		return
	for e in EnemyQueryScript.candidates(get_tree(), center, radius + 1.0):
		if e == hit_target or not is_instance_valid(e) or e.get("is_dead") == true or not (e is Node2D):
			continue
		if center.distance_to((e as Node2D).global_position) > radius:
			continue
		if e.has_method("take_damage"):
			BalanceLogScript.tag(&"s:shaman_totem")
			e.call("take_damage", blast_dmg, false, 0.0, true)


func _current_tick_interval() -> float:
	if is_instance_valid(caster) and ("fire_rate_mult" in caster):
		return max(0.05, TICK_INTERVAL * float(caster.fire_rate_mult))
	return TICK_INTERVAL


func _find_nearest_enemy() -> Node2D:
	var nearest: Node2D = null
	var nearest_dist: float = totem_radius
	for e in EnemyQueryScript.candidates(get_tree(), global_position, totem_radius + 1.0):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if not (e is Node2D):
			continue
		if not VisionFogScript.can_target(e):
			continue
		var d: float = global_position.distance_to((e as Node2D).global_position)
		if d <= nearest_dist:
			nearest_dist = d
			nearest = e as Node2D
	return nearest
