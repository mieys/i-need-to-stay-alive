extends TotemBase
class_name TotemShield

const SELF_PERCENT := 0.005
const ATTACK_POWER_RATIO := 0.07
const EVO_SHIELD_MULT := 1.5
const EVO_ATTACK_SPEED := 0.15
const EVO_SLOW_PERCENT := 0.7
const EVO_SLOW_TIME := 1.5
const EVO_PUSH_DISTANCE := 34.0
const EVO_BUFF_TIME := 1.6

const LinkRibbonScript := preload("res://scripts/totem_link_ribbon.gd")
const WAVE_MIN_DISTANCE := 40.0
const ORB_ORIGIN_OFFSET := Vector2(-1, -8)

var _wave_timer: float = 0.0
var _links: Dictionary = {}

const AuraBorderScript := preload("res://scripts/totem_aura_border.gd")
const GroundSlotScript := preload("res://scripts/ground_slot.gd")
var _aura_border: Node2D = null


func _ready() -> void:
	super()
	_aura_border = AuraBorderScript.new()
	_aura_border.set("totem", self)
	GroundSlotScript.add_on_floor(_aura_border, self)


func aura_border() -> Node2D:
	return _aura_border if is_instance_valid(_aura_border) else null


func _init() -> void:
	totem_kind = "shield"
	totem_color = Color(0.35, 0.65, 1.0)
	totem_radius = 220.0
	rune_center = ORB_ORIGIN_OFFSET
	area_damage_enabled = true
	show_area_aura = false


func _on_area_enemy_tick(enemy: Node2D) -> void:
	if _caster_has_evo("shaman_e3") and enemy.has_method("apply_slow"):
		BalanceLogScript.on_cc("s:shaman_kalkan_alan", "slow", enemy, EVO_SLOW_TIME)
		enemy.call("apply_slow", EVO_SLOW_PERCENT, EVO_SLOW_TIME)
	if _caster_has_evo("shaman_ef") and enemy.has_method("apply_skill_push"):
		var away: Vector2 = enemy.global_position - global_position
		if away.length() < 1.0:
			away = Vector2.from_angle(randf() * TAU)
		enemy.call("apply_skill_push", away.normalized(), EVO_PUSH_DISTANCE)


func _process(delta: float) -> void:
	super(delta)
	_update_links(delta)
	_wave_timer -= delta
	if _wave_timer > 0.0:
		return
	_wave_timer += TICK_INTERVAL
	_flare_stone()
	ShamanSfx.play_at(get_tree().current_scene, ShamanSfx.SHIELD_PULSE, global_position, -19.0, 0.04)


func _link_targets() -> Array:
	var out: Array = []
	if not is_inside_tree():
		return out
	var pool: Array = get_tree().get_nodes_in_group("player_ally")
	for p in get_tree().get_nodes_in_group("player"):
		if not pool.has(p):
			pool.append(p)
	for target in pool:
		if not is_instance_valid(target) or not (target is Node2D):
			continue
		if not ("item_shield_max" in target):
			continue
		if target.get("is_dead") == true or target.get("is_downed") == true:
			continue
		var dist: float = global_position.distance_to((target as Node2D).global_position)
		if dist > totem_radius or dist < WAVE_MIN_DISTANCE:
			continue
		out.append(target)
	return out


func _update_links(delta: float) -> void:
	var src: Vector2 = global_position + ORB_ORIGIN_OFFSET + _stone_hover()
	var alive: Dictionary = {}
	for target in _link_targets():
		var key: int = (target as Node).get_instance_id()
		alive[key] = true
		var ribbon: Variant = _links.get(key)
		if ribbon == null or not is_instance_valid(ribbon) or ribbon.call("is_releasing"):
			ribbon = LinkRibbonScript.new()
			add_child(ribbon)
			_links[key] = ribbon
		ribbon.call("update_link", src, target, delta)
		if target.has_method("set_shaman_link"):
			target.call("set_shaman_link")
	for key in _links.keys():
		if alive.has(key):
			continue
		var r: Variant = _links[key]
		if is_instance_valid(r):
			r.call("release")
		_links.erase(key)


func link_count() -> int:
	var n: int = 0
	for r in _links.values():
		if is_instance_valid(r) and not r.call("is_releasing"):
			n += 1
	return n


func _tick() -> void:
	if not ("damage_bonus" in caster):
		return
	var flat_bonus: float = float(caster.damage_bonus) * ATTACK_POWER_RATIO
	var evo_shield_mult: float = EVO_SHIELD_MULT if _caster_has_evo("shaman_e4") else 1.0
	var haste_buff: bool = _caster_has_evo("shaman_e2") and caster.has_method("_evo_give_buff")
	if haste_buff and global_position.distance_to(caster.global_position) <= totem_radius:
		caster._evo_give_buff(caster, "atk_speed", EVO_ATTACK_SPEED, EVO_BUFF_TIME)

	if "item_shield_max" in caster and "item_shield_hp" in caster:
		var self_amount: float = (float(caster.item_shield_max) * SELF_PERCENT + flat_bonus) * evo_shield_mult
		if caster.has_method("heal_shield"):
			caster.heal_shield(self_amount, true, true, &"s:shaman_kalkan_totemi")

	for ally in caster.get_tree().get_nodes_in_group("player_ally"):
		if not is_instance_valid(ally):
			continue
		if global_position.distance_to(ally.global_position) > totem_radius:
			continue
		if haste_buff:
			caster._evo_give_buff(ally, "atk_speed", EVO_ATTACK_SPEED, EVO_BUFF_TIME)
		if not ("item_shield_max" in ally):
			continue
		var ally_amount: float = (float(ally.item_shield_max) * SELF_PERCENT + flat_bonus) * evo_shield_mult
		if caster.has_method("_apply_shield_heal_to_ally"):
			caster._apply_shield_heal_to_ally(ally, ally_amount, &"s:shaman_kalkan_totemi")


func _area_balance_tag() -> StringName:
	return &"s:shaman_kalkan_alan"
