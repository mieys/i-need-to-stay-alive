extends Node2D

const BuyucuFxScript := preload("res://scripts/buyucu_fx.gd")
const WeaponHitFx := preload("res://scripts/weapon_hit_fx.gd")
const AudioBuses := preload("res://scripts/audio_buses.gd")

const PhysicsInterp := preload("res://scripts/physics_interp.gd")
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")
const EnchantFx := preload("res://scripts/enchant_fx.gd")
const BackMountScript := preload("res://scripts/weapon_back_mount.gd")

signal fired(direction: Vector2)

@export var projectile_scene: PackedScene
@export var fire_rate: float = 1.0
@export var flat_hit_share: float = 1.0
@export var damage: float = 10.0
@export var crit_chance: float = 0.05
@export var crit_damage: float = 1.5

@export var attack_range: float = 0.0

@export var hitscan: bool = false
@export var impact_scene: PackedScene

@export var continuous_beam: bool = false
@export var beam_scene: PackedScene
@export var beam_tick_interval: float = 0.3333333
@export var beam_tick_ratio: float = BEAM_TICK_DAMAGE_RATIO
@export var beam_net_kind: String = "beam"
@export var beam_tremor: bool = true
var chain_jump_count: int = 0
var chain_damage_percent: float = 0.5
const VisionFogScript: GDScript = preload("res://scripts/vision_fog.gd")
const HideBrushScript: GDScript = preload("res://scripts/hide_brush.gd")


func _owner_hidden_in_brush(owner_node: Node) -> bool:
	return owner_node != null and HideBrushScript.is_hidden(owner_node)


func _can_target(e: Node) -> bool:
	if not VisionFogScript.can_target(e):
		return false
	var owner_char: Node2D = get_parent() as Node2D
	if owner_char == null or not (e is Node2D):
		return true
	if HideBrushScript.is_hidden(owner_char):
		return false
	var tree: SceneTree = get_tree()
	if not HideBrushScript.contains(tree, owner_char.global_position + Vector2(0.0, HideBrushScript.FEET_OFFSET)):
		return true
	return HideBrushScript.contains(tree, (e as Node2D).global_position + Vector2(0.0, 6.0))
const WeaponTargetPriorityScript := preload("res://scripts/weapon_target_priority.gd")
const TuftufTargetingScript: GDScript = preload("res://scripts/tuftuf_targeting.gd")

const CHAIN_JUMP_RANGE := 220.0

const FxLightningChainScene := preload("res://scenes/fx_lightning_chain.tscn")

var _beam_target: Node2D = null
var _beam_fx: Node = null
var _beam_interval: float = 0.5
var _beam_tick_timer: float = 0.0
var _beam_extra_targets: Array = []
var _beam_end: Vector2 = Vector2.ZERO
var _beam_hit: Node2D = null
var _beam_tip: Node2D = null
const BEAM_HIT_RADIUS := 14.0
const BEAM_PIERCE_RADIUS := 23.0
const RBEAM_SPLASH_RATIO := 0.5
const RBEAM_SPLASH_RADIUS := 60.0
const RBEAM_SPLASH_MAX := 3
const BEAM_RELAUNCH_MSEC := 300
var _beam_last_end_msec: int = -100000
const ProjectileRangeScript := preload("res://scripts/projectile_range.gd")

@export var muzzle_flash_scene: PackedScene
@export var muzzle_flash_offset: float = 0.0
@export var fire_from_barrel_tip: bool = false
@export var muzzle_flash_at_tip: bool = false

@export var target_highest_health: bool = false

@export var target_prefer_unfrozen: bool = false

var _claimed_frost_target: Node2D = null

var chill_stacks_per_hit: int = 0

var burn_on_hit_tick_damage: float = 0.0

@export var poison_tick_damage: float = 0.0
@export var poison_max_stacks: int = 0
@export var poison_duration: float = 0.0

@export var always_true_damage: bool = false

@export var tier_icon_textures: Array[Texture2D] = []
@export var tier_dart_textures: Array[Texture2D] = []
var _current_tier: int = 1

var max_ammo: int = 0
var current_ammo: int = 0
var is_reloading: bool = false
var _mag_key: String = ""
var _reload_progress: float = 0.0
var _reload_fx: Node = null
var _mag_idle_t: float = 0.0

var weapon_shield_pen_bonus: float = 0.0

const SHIELD_PEN_CAP := 0.40


static func cap_shield_pen(pen: float, true_damage: bool = false) -> float:
	if true_damage:
		return 1.0
	return clampf(pen, 0.0, SHIELD_PEN_CAP)

const TRUE_DAMAGE_ATTACK_SPEED_BONUS := 0.30


func _elara_true_damage_active() -> bool:
	return _player_flag("elara_true_damage_active")


func _effective_fire_wait() -> float:
	var wait: float = fire_rate * minf(fire_rate_multiplier, _rim_spin_fire_mult)
	if _elara_true_damage_active():
		if _player_flag("elara_focus_total") or _base_fire_rate <= 0.0:
			wait /= 1.0 + TRUE_DAMAGE_ATTACK_SPEED_BONUS
		else:
			wait = 1.0 / (1.0 / maxf(0.01, wait) + TRUE_DAMAGE_ATTACK_SPEED_BONUS / _base_fire_rate)
	if is_instance_valid(enchant_behavior):
		wait /= 1.0 + enchant_behavior.attack_speed_bonus()
		if _is_uzunkilic:
			wait *= enchant_behavior.orbit_cd_mult()
	var owner_p: Node = get_parent()
	if owner_p and owner_p.has_method("enchant_haste_value"):
		wait /= 1.0 + float(owner_p.enchant_haste_value())
	if _base_fire_rate > 0.0:
		wait = maxf(wait, _base_fire_rate * _shop_fire_rate_mult / (1.0 + GameManager.ATTACK_SPEED_CAP_PERCENT / 100.0))
	return wait / GameManager.WEAPON_ATTACK_SPEED_MULT

static func kalkan_softened_wait(wait: float, ref: float) -> float:
	if ref <= 0.0 or wait <= 0.0 or wait >= ref:
		return wait
	return ref / (1.0 + (ref / wait - 1.0) * KALKAN_HASTE_EFFECT)


const ELARA_DOUBLE_FIRE_DAMAGE_MULT := 0.7

const DOUBLE_FIRE_VISUAL_DELAY := 0.16
const ITEM_DOUBLE_FIRE_VISUAL_DELAY := 0.32


func _fire_at_delayed(target: Node2D, delay: float, echo: bool = false) -> void:
	await get_tree().create_timer(delay).timeout
	if not is_instance_valid(self) or not is_inside_tree():
		return
	if not is_instance_valid(target) or target.get("is_dead") == true:
		return
	_elara_echo_shot = echo
	_fire_at(target)
	_elara_echo_shot = false


var _burst_left: int = 0
var _burst_gap: float = 0.07
var _burst_wait: float = 0.0


func reset_attack_cooldown() -> void:
	if continuous_beam or fire_timer == null or is_reloading:
		return
	if draw_before_fire:
		if _draw_ready or not icon_sprite:
			return
		if icon_sprite is AnimatedSprite2D and icon_sprite.sprite_frames and icon_sprite.sprite_frames.has_animation("draw"):
			if icon_sprite.animation_finished.is_connected(_on_draw_finished):
				icon_sprite.animation_finished.disconnect(_on_draw_finished)
			icon_sprite.frame = maxi(0, icon_sprite.sprite_frames.get_frame_count("draw") - 1)
			icon_sprite.pause()
		if draw_sound and draw_sound.playing:
			draw_sound.stop()
		_draw_ready = true
		return
	var gap: float = maxf(0.05, _effective_fire_wait())
	if max_ammo > 0:
		gap = maxf(0.05, _mag_next_gap(gap))
	fire_timer.start(0.01)
	fire_timer.wait_time = gap


func fire_burst(count: int, gap: float) -> void:
	if continuous_beam or count <= 0:
		return
	_burst_left = maxi(_burst_left, count)
	_burst_gap = maxf(0.0, gap)
	_burst_wait = 0.0


func _burst_target() -> Node2D:
	if (fire_in_facing_direction or _rim_spin) and icon_sprite:
		var t: Node2D = _make_facing_direction_target()
		if melee and (t == null or not t.has_method("take_damage")):
			return null
		return t
	return _get_target_enemy()


func _process_burst(delta: float) -> void:
	if _burst_left <= 0:
		return
	_burst_wait -= delta
	while _burst_left > 0 and _burst_wait <= 0.0:
		var t: Node2D = _burst_target()
		if t == null:
			_burst_wait = 0.0
			return
		_fire_at(t)
		_burst_left -= 1
		_burst_wait += _burst_gap
		if _burst_gap <= 0.0:
			_burst_wait = 0.0


var _elara_echo_shot: bool = false


func _player_flag(stat_name: String) -> bool:
	var parent := get_parent()
	if parent and stat_name in parent:
		return bool(parent.get(stat_name))
	return false

var mark_max_stacks: int = 0

var bleed_tick_damage_per_stack: float = 0.0
var bleed_stacks_per_hit: int = 1
var bleed_max_stacks: int = 0

var lifesteal_percent: float = 0.0

@export var pierce_count: int = 0
@export var pierce_damage_percent: float = 0.3
@export var muzzle_flash_rotation_offset: float = 0.0

@export var melee: bool = false
@export var melee_aoe_radius: float = 60.0
@export var melee_aoe_damage_percent: float = 0.5
@export var melee_hit_segments: int = 1
@export var melee_hit_segment_delay: float = 0.1

@export var hit_impact_scene: PackedScene
@export var hit_impact_scale_mult: float = 1.0
@export var hit_impact_rotation_offset: float = 0.0

@export var melee_icon_rest_rotation_deg: float = 0.0

const MELEE_RANGE_BONUS_FACTOR := 0.35

const MELEE_ZIGZAG_SPREAD := 24.0

@export var ranged_projectile_rotation_offset: float = 0.0
@export var ranged_projectile_scale_mult: float = 1.0
var melee_slash_fx_scale_mult: float = 1.0

@export var hover_offset: Vector2 = Vector2(0, -100)
@export var fan_radius: float = 46.0
@export var sprite_forward_angle_deg: float = -48.5
@export var recoil_distance: float = 10.0

@export var mirror_icon_when_aiming_left: bool = false

@export var draw_before_fire: bool = false
@export var draw_anim_base_duration: float = 0.0
@export var draw_anim_speed_scale_max: float = 8.0
@export var draw_sound_base_duration: float = 0.0
@export var draw_sound_pitch_scale_max: float = 3.0
@onready var draw_sound: AudioStreamPlayer2D = get_node_or_null("DrawSound")
@onready var held_arrow: Node2D = get_node_or_null("Icon/HeldArrow")
@export var held_arrow_offsets: Array[float] = []
var _draw_ready: bool = false
var _frame_changed_connected: bool = false

var yay_multishot_bonus: int = 0
var _yay_attack_counter: int = 0
const YAY_MULTISHOT_TRIGGER_EVERY := 3
const YAY_MULTISHOT_VISUAL_DELAY := 0.09
var _pure_yay_multishot: int = 0

func set_yay_multishot_bonus(bonus: int) -> void:
	_pure_yay_multishot = max(0, bonus)
	yay_multishot_bonus = 0 if (is_instance_valid(enchant_behavior) and enchant_behavior.overrides_multishot()) else _pure_yay_multishot


var enchant_behavior: Node = null
const WeaponTraitsScript := preload("res://scripts/weapon_traits/weapon_traits.gd")
var enchant_stats: Dictionary = {}
var _enchant_extra_shot: bool = false
var _shot_damage_mult: float = 1.0
var _shot_angle_offset: float = 0.0


func set_enchant(ench: Dictionary) -> void:
	if is_instance_valid(enchant_behavior):
		remove_child(enchant_behavior)
		enchant_behavior.queue_free()
	enchant_behavior = null
	enchant_stats = {}
	for prop in _enchant_orig_props:
		set(prop, _enchant_orig_props[prop])
	_enchant_orig_props.clear()
	if not ench.is_empty():
		enchant_stats = EnchantDefs.resolve(ench, str(get_meta("shop_key", "")))
		var ench_id: String = str(ench.get("id", ""))
		var path: String = WeaponTraitsScript.script_path(ench_id) if WeaponTraitsScript.is_trait(ench_id) else "res://scripts/enchants/%s.gd" % ench_id
		if not ResourceLoader.exists(path):
			path = "res://scripts/enchant_behavior.gd"
		if not enchant_stats.is_empty():
			var b := Node.new()
			b.set_script(load(path))
			b.name = "EnchantBehavior"
			add_child(b)
			b.setup(self, enchant_stats)
			enchant_behavior = b
	yay_multishot_bonus = 0 if (is_instance_valid(enchant_behavior) and enchant_behavior.overrides_multishot()) else _pure_yay_multishot
	_recompute_attack_range()
	_mag_refresh_capacity()
	enchant_glow_tier = EnchantGlowScript.tier_for(ench)
	var stat_tier: int = enchant_glow_tier + EnchantDefs.plus_count(ench)
	set_tier_damage_mult(tier_damage_mult_for(WeaponTierArt.key_from_scene(scene_file_path), stat_tier))
	set_shop_fire_rate_mult(tier_fire_rate_mult(stat_tier))
	if icon_sprite:
		EnchantGlowScript.attach(icon_sprite, enchant_glow_tier)


const TIER_DAMAGE_PER_STEP := 0.12
const TIER_FIRE_RATE_PER_STEP := 0.05
const TIER_LINEAR_STEPS := 4


static func tier_damage_mult(tier: int) -> float:
	return 1.0 + TIER_DAMAGE_PER_STEP * float(maxi(0, tier - 1))


static func tier_ap_step(key: String) -> int:
	var base: int = WeaponCatalogScript.base_ap_pct(key)
	return maxi(1, roundi(float(base) * TIER_DAMAGE_PER_STEP)) if base > 0 else 0


static func tier_ap_pct(key: String, tier: int) -> int:
	return WeaponCatalogScript.base_ap_pct(key) + tier_ap_step(key) * maxi(0, tier - 1)


static func tier_damage_mult_for(key: String, tier: int) -> float:
	var base: int = WeaponCatalogScript.base_ap_pct(key)
	if base <= 0:
		return tier_damage_mult(tier)
	return float(tier_ap_pct(key, tier)) / float(base)


static func tier_fire_rate_mult(tier: int) -> float:
	var steps: int = maxi(0, tier - 1)
	var linear: int = mini(steps, TIER_LINEAR_STEPS)
	return (1.0 - TIER_FIRE_RATE_PER_STEP * float(linear)) / (1.0 + TIER_FIRE_RATE_PER_STEP * float(steps - linear))


const EnchantGlowScript := preload("res://scripts/enchant_weapon_glow.gd")
const WeaponCatalogScript := preload("res://scripts/weapon_catalog.gd")
var enchant_glow_tier: int = 0
const WeaponTierArt := preload("res://scripts/weapon_tier_art.gd")
const WeaponTipScript := preload("res://scripts/weapon_tip.gd")
const StaffTipFxScript := preload("res://scripts/staff_tip_fx.gd")
var _tier_art_key: String = ""
var _fixed_art_applied: bool = false


func _apply_fixed_art() -> void:
	if icon_sprite == null or _tier_art_key == "" or _fixed_art_applied:
		return
	if not WeaponTierArt.set_art(icon_sprite, _tier_art_key):
		return
	_fixed_art_applied = true
	var parent_scale: float = absf((get_parent() as Node2D).scale.x) if get_parent() is Node2D else WeaponTierArt.OWNER_ROOT_SCALE
	icon_sprite.scale = Vector2.ONE * WeaponTierArt.WORLD_PX * WeaponTierArt.size_mult(_tier_art_key) / (maxf(0.01, parent_scale) * _wand_scale_mult())
	_icon_base_scale = icon_sprite.scale
	sprite_forward_angle_deg = WeaponTierArt.FORWARD[_tier_art_key]
	if WeaponTierArt.REST.has(_tier_art_key):
		melee_icon_rest_rotation_deg = WeaponTierArt.REST[_tier_art_key]
	_icon_pixel_size = _measure_icon_pixel_size()
	if icon_sprite is Sprite2D:
		var tip: Vector2 = WeaponTipScript.tip_in_icon(icon_sprite, sprite_forward_angle_deg)
		if muzzle:
			muzzle.position = tip
		if muzzle_flash_offset > 0.0:
			muzzle_flash_offset = tip.length() * WeaponTierArt.WORLD_PX * WeaponTierArt.size_mult(_tier_art_key)


func _barrel_tip_global() -> Vector2:
	if icon_sprite is Sprite2D and (icon_sprite as Sprite2D).texture != null:
		return WeaponTipScript.tip_global(icon_sprite as Sprite2D, sprite_forward_angle_deg)
	return global_position


func _wand_scale_mult() -> float:
	var is_wand: bool = _type_src.containsn("arcane") or _type_src.containsn("fire") or _type_src.containsn("lightning") or _type_src.containsn("buz")
	if not is_wand:
		return 1.0
	return 0.255 if _is_arcane else 0.3


var _enchant_orig_props: Dictionary = {}


func set_enchant_prop(prop: String, value: Variant) -> void:
	if not _enchant_orig_props.has(prop):
		_enchant_orig_props[prop] = get(prop)
	set(prop, value)


func fire_enchant_shot(target: Node2D, delay: float, dmg_mult: float = 1.0, angle: float = 0.0) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
		if not is_instance_valid(self) or not is_inside_tree():
			return
	if not is_instance_valid(target) or target.get("is_dead") == true:
		return
	var prev_extra: bool = _enchant_extra_shot
	_enchant_extra_shot = true
	_shot_damage_mult = dmg_mult
	_shot_angle_offset = angle
	_fire_at(target)
	_enchant_extra_shot = prev_extra
	_shot_damage_mult = 1.0
	_shot_angle_offset = 0.0


var _last_shot_damage: float = 0.0
var _last_shot_crit: bool = false
var _last_shot_shield_pen: float = 0.0


func fire_pellets(target: Node2D, angles: Array, dmg_mult: float = 1.0, shot: Dictionary = {}) -> void:
	if projectile_scene == null or not is_inside_tree() or get_tree().current_scene == null:
		return
	var base_damage: float = float(shot.get("damage", _last_shot_damage))
	var base_crit: bool = bool(shot.get("crit", _last_shot_crit))
	var base_dir: Vector2 = Vector2(shot.get("dir", _last_shot_dir))
	if base_damage <= 0.0 or (base_dir == Vector2.ZERO or shot.is_empty()) and not is_instance_valid(target):
		return
	if base_dir == Vector2.ZERO:
		base_dir = (EnemyAim.point(target) - global_position).normalized()
	var configure: bool = bool(shot.get("configure", false)) and is_instance_valid(enchant_behavior)
	var char_scale: Vector2 = Vector2.ONE
	var owner_char: Node = get_parent()
	if owner_char is Node2D:
		char_scale = (owner_char as Node2D).scale
	var offsets: Array = shot.get("offsets", [])
	for i in angles.size():
		var dir: Vector2 = base_dir.rotated(float(angles[i]))
		var from_pos: Vector2 = global_position
		if i < offsets.size():
			from_pos += Vector2(offsets[i]).rotated(base_dir.angle())
		var proj = projectile_scene.instantiate()
		_pembe_tint(proj)
		get_tree().current_scene.add_child(proj)
		proj.global_position = from_pos
		proj.direction = dir
		if "face_direction" in proj and proj.face_direction:
			proj.rotation = dir.angle() + ranged_projectile_rotation_offset
		if ranged_projectile_scale_mult != 1.0:
			proj.scale *= ranged_projectile_scale_mult
		proj.scale *= char_scale
		proj.damage = base_damage * dmg_mult
		proj.is_crit = base_crit
		proj.shield_pen_percent = _last_shot_shield_pen
		if "knockback_force" in proj:
			proj.knockback_force = _player_stat("knockback_force")
		if "source_weapon" in proj:
			proj.source_weapon = self
		if "slow_percent" in proj:
			proj.slow_percent = _player_stat("item_enemy_slow_percent")
		var look: Dictionary = {}
		if configure:
			enchant_behavior.configure_projectile(proj, target, true)
			look = enchant_behavior.projectile_look(proj)
			if not look.is_empty():
				EnchantFx.apply_projectile_look(proj, look)
		if NetworkManager.net_active(self):
			NetworkManager.broadcast_projectile.rpc(projectile_scene.resource_path, from_pos, dir,
				float(proj.get("speed")) if "speed" in proj else 0.0, proj.scale, Vector2.ZERO, multiplayer.get_unique_id(), _net_look(look))


func spawn_enchant_projectile(from_pos: Vector2, dir: Vector2, dmg: float, exclude: Array = [], look: Dictionary = {}, metas: Dictionary = {}) -> void:
	call_deferred("_spawn_enchant_projectile_now", from_pos, dir, dmg, exclude, look, metas)


func _spawn_enchant_projectile_now(from_pos: Vector2, dir: Vector2, dmg: float, exclude: Array, look: Dictionary, metas: Dictionary) -> Node2D:
	if not projectile_scene or not is_inside_tree() or get_tree().current_scene == null:
		return null
	var proj = projectile_scene.instantiate()
	_pembe_tint(proj)
	get_tree().current_scene.add_child(proj)
	proj.global_position = from_pos
	proj.direction = dir.normalized()
	if "face_direction" in proj and proj.face_direction:
		proj.rotation = dir.angle() + ranged_projectile_rotation_offset
	var owner_char: Node = get_parent()
	if owner_char is Node2D:
		proj.scale *= (owner_char as Node2D).scale
	proj.damage = dmg
	proj.is_crit = false
	if "source_weapon" in proj:
		proj.source_weapon = self
	if "_hit_bodies" in proj:
		for e in exclude:
			if is_instance_valid(e):
				proj._hit_bodies.append(e)
	for m in metas:
		proj.set_meta(m, metas[m])
	if not look.is_empty():
		EnchantFx.apply_projectile_look(proj, look)
	if NetworkManager.net_active(self):
		NetworkManager.broadcast_projectile.rpc(projectile_scene.resource_path, from_pos, proj.direction,
			float(proj.get("speed")) if "speed" in proj else 0.0, proj.scale, Vector2.ZERO, multiplayer.get_unique_id(), _net_look(look))
	return proj


func broadcast_projectile_redirect(proj: Node2D, dir: Vector2, look: Dictionary) -> void:
	if not NetworkManager.net_active(self) or projectile_scene == null or not is_instance_valid(proj):
		return
	var lk: Dictionary = look.duplicate()
	lk["pierce"] = int(lk.get("pierce", 0)) + 1
	NetworkManager.broadcast_projectile.rpc(projectile_scene.resource_path, proj.global_position, dir.normalized(),
		float(proj.get("speed")) if "speed" in proj else 0.0, proj.scale, Vector2.ZERO, multiplayer.get_unique_id(), _net_look(lk))


static func _net_look(look: Dictionary) -> Dictionary:
	if not look.has("scale"):
		return look
	var d: Dictionary = look.duplicate()
	d.erase("scale")
	return d


func enchant_on_projectile_hit(proj: Node2D, body: Node, dmg: float, is_primary: bool) -> void:
	if is_instance_valid(enchant_behavior):
		enchant_behavior.on_hit(body, dmg, is_primary, proj)


func on_enchant_skill_used() -> void:
	if is_instance_valid(enchant_behavior):
		enchant_behavior.on_skill_used()


var _surge_pending_mult: float = 1.0
var _surge_shot: bool = false


func arcane_surge(dmg_mult: float) -> void:
	_surge_pending_mult = maxf(_surge_pending_mult, dmg_mult)
	var owner_node: Node = get_parent()
	if owner_node == null or owner_node.get("is_dead") == true or owner_node.get("is_downed") == true 			or _holstered(owner_node) or not can_process():
		return
	var target: Node2D = _get_target_enemy() if continuous_beam else 			(_make_facing_direction_target() if ((fire_in_facing_direction or _rim_spin) and icon_sprite) else _get_target_enemy())
	if continuous_beam:
		_beam_tick_timer = 0.0
		return
	if is_reloading or (single_active_projectile and _projectiles_in_flight >= max_active_projectiles) or target == null:
		return
	if fire_timer and not draw_before_fire:
		fire_timer.start()
	_fire_at(target)
	_item_on_attack(target)
	_mag_spend()


func _take_surge_mult() -> float:
	if _surge_pending_mult <= 1.0 or _enchant_extra_shot:
		return 1.0
	var m: float = _surge_pending_mult
	_surge_pending_mult = 1.0
	BalanceLogScript.on_util("s:buyucu_pasif", "surge", 1.0)
	return m


func on_enchant_event(event: String, data: Dictionary) -> void:
	if is_instance_valid(enchant_behavior):
		enchant_behavior.on_event(event, data)


func _enchant_aoe_mult() -> float:
	return enchant_behavior.aoe_mult() if is_instance_valid(enchant_behavior) else 1.0


func _process_yay_multishot_passive(target: Node2D) -> void:
	if yay_multishot_bonus <= 0 or not target or not is_instance_valid(target):
		return
	_yay_attack_counter += 1
	if _yay_attack_counter < YAY_MULTISHOT_TRIGGER_EVERY:
		return
	_yay_attack_counter = 0
	for i in range(yay_multishot_bonus):
		fire_enchant_shot(target, YAY_MULTISHOT_VISUAL_DELAY * float(i + 1))

var rage_multiplier: float = 1.0
var fire_rate_multiplier: float = 1.0
var aoe_radius_multiplier: float = 1.0
var _fan_angle_deg: float = 0.0
var _icon_flipped: bool = false

var _base_attack_range: float = 0.0
var _base_damage: float = 0.0
var _base_fire_rate: float = 0.0
var _base_crit_chance: float = 0.0
var _base_crit_damage: float = 0.0

var _card_damage_bonus: float = 0.0
var _shop_damage_bonus: float = 0.0
var _card_fire_rate_mult: float = 1.0
var _shop_fire_rate_mult: float = 1.0

@export var card_damage_bonus_ratio: float = 1.0

var _tier_damage_mult: float = 1.0

@onready var fire_timer: Timer = $FireTimer
@onready var icon_sprite = get_node_or_null("Icon")
var shadow_sprite: Sprite2D
var stand_mode: bool = false
var _icon_base_scale: Vector2 = Vector2.ONE
var _punch_tween: Tween = null
var _icon_pixel_size: Vector2 = Vector2(64.0, 64.0)


func _measure_icon_pixel_size() -> Vector2:
	var tex: Texture2D = null
	if icon_sprite is Sprite2D and icon_sprite.texture:
		tex = icon_sprite.texture
	elif icon_sprite is AnimatedSprite2D and icon_sprite.sprite_frames:
		var anim_name: StringName = icon_sprite.animation
		if anim_name != &"" and icon_sprite.sprite_frames.has_animation(anim_name):
			tex = icon_sprite.sprite_frames.get_frame_texture(anim_name, icon_sprite.frame)
	if not tex:
		return Vector2(64.0, 64.0)
	var img: Image = tex.get_image()
	if img:
		var used: Rect2i = img.get_used_rect()
		if used.size.x > 0 and used.size.y > 0:
			return Vector2(used.size)
	return tex.get_size()


@onready var muzzle: Node2D = get_node_or_null("Icon/Muzzle")


var _is_arcane: bool = false
var _is_uzunkilic: bool = false
var _is_katana: bool = false
const KATANA_RANGE := 115.0
const KATANA_SOUND_PEAK := 0.196
const KATANA_CRIT_SHAKE := 0.14
const KatanaSwing := preload("res://scripts/katana_swing.gd")
var _katana_plan: Dictionary = {}
const KatanaTassel := preload("res://scripts/katana_tassel.gd")
const SWORD_AP_RATIO := 1.2
const SwordSwingMath := preload("res://scripts/sword_swing_math.gd")
const SwordHitFxScene := preload("res://scenes/fx_sword_hit.tscn")
var _is_dagger: bool = false
const DaggerStabMath := preload("res://scripts/dagger_stab_math.gd")
var _is_topuz: bool = false
const TopuzSlamMath := preload("res://scripts/topuz_slam_math.gd")
var _is_pence: bool = false
const TirpanReapMath := preload("res://scripts/tirpan_reap_math.gd")
var _is_mizrak: bool = false
const MizrakThrustMath := preload("res://scripts/mizrak_thrust_math.gd")
const MIZRAK_RANGE := 150.0
var _is_mincika: bool = false
const MincikaMath := preload("res://scripts/mincika_math.gd")
const MincikaRig := preload("res://scripts/mincika_rig.gd")
var _is_kalkan: bool = false
var _is_yinyang: bool = false
const YinYangBookScript := preload("res://scripts/yinyang_book.gd")
const KalkanBashMath := preload("res://scripts/kalkan_bash_math.gd")
const KalkanGuard := preload("res://scripts/kalkan_guard.gd")
var _kalkan_threat: Vector2 = Vector2.ZERO
const KALKAN_RANGE := 110.0
const KALKAN_HASTE_EFFECT := 0.5


var _type_src: String = ""


func _ready() -> void:
	_type_src = scene_file_path if scene_file_path != "" else String(name)
	_is_uzunkilic = _type_src.containsn("uzunkilic") or _type_src.containsn("kılıç") or _type_src.containsn("kilic")
	_is_katana = _type_src.get_file().get_basename() == "weapon_katana"
	if _is_katana:
		melee = true
		attack_range = KATANA_RANGE
	_is_dagger = _type_src.get_file().get_basename() == "weapon_dagger"
	if _is_dagger:
		melee = true
	_is_topuz = _type_src.get_file().get_basename() == "weapon_topuz"
	if _is_topuz:
		melee = true
	_is_pence = _type_src.get_file().get_basename() == "weapon_pence"
	if _is_pence:
		melee = true
	_is_mizrak = _type_src.get_file().get_basename() == "weapon_mizrak"
	if _is_mizrak:
		melee = true
		attack_range = MIZRAK_RANGE
	_is_yinyang = _type_src.get_file().get_basename() == "weapon_yinyang"
	_is_mincika = _type_src.get_file().get_basename() == "weapon_mincika"
	if _is_mincika:
		melee = true
		attack_range = MincikaMath.RANGE
	_is_kalkan = _type_src.get_file().get_basename() == "weapon_kalkan"
	if _is_kalkan:
		melee = true
		attack_range = KALKAN_RANGE
	if _is_uzunkilic:
		card_damage_bonus_ratio = SWORD_AP_RATIO
		melee = true
		attack_range = 115.0
		hit_impact_scene = SwordHitFxScene
		hit_impact_scale_mult = 1.0
		hit_impact_rotation_offset = 0.0
	_is_arcane = _type_src.containsn("arcane")
	if _type_src.containsn("yay") or _type_src.containsn("bow"):
		fire_rate = fire_rate / 0.85

	if not melee and not _is_uzunkilic:
		attack_range *= 0.9

	_base_attack_range = attack_range
	_base_damage = damage
	_base_fire_rate = fire_rate
	_base_crit_chance = crit_chance
	_base_crit_damage = crit_damage
	fire_timer.wait_time = fire_rate
	fire_timer.timeout.connect(_on_fire_timer_timeout)
	if icon_sprite:
		_tier_art_key = WeaponTierArt.key_from_scene(_type_src)
		var fixed_art: bool = WeaponTierArt.has_art(_tier_art_key)
		if _type_src.containsn("arcane"):
			if not fixed_art:
				icon_sprite.texture = load("res://assets/weapons/arcane/icon_v3.png")
			icon_sprite.scale = Vector2(0.99, 0.99)
		elif _type_src.containsn("fire"):
			if not fixed_art:
				icon_sprite.texture = load("res://assets/weapons/fire/firestaff_icon_v3.png")
			icon_sprite.scale = Vector2(0.99, 0.99)
		elif _type_src.containsn("lightning"):
			if not fixed_art:
				icon_sprite.texture = load("res://assets/weapons/lightning/icon_v3.png")
			icon_sprite.scale = Vector2(0.99, 0.99)
		elif _type_src.containsn("buz"):
			if not fixed_art:
				icon_sprite.texture = load("res://assets/weapons/buz_asasi/icon_v3.png")
			icon_sprite.scale = Vector2(0.99, 0.99)
		else:
			icon_sprite.scale *= 0.9
		icon_sprite.scale *= WeaponOrbitMath.ICON_SIZE_MULT
		_icon_base_scale = icon_sprite.scale
		_apply_fixed_art()
		if icon_sprite is Sprite2D:
			StaffTipFxScript.attach(icon_sprite, _tier_art_key)

		top_level = true
		_target_local_offset = hover_offset + _fan_offset()
		_wf_shadow_y = _target_local_offset.y
		var parent = get_parent()
		if parent and parent is Node2D:
			global_position = parent.global_position + _target_local_offset
		else:
			position = _target_local_offset
		_hover_bob_phase = randf_range(0.0, TAU)

		shadow_sprite = Sprite2D.new()
		shadow_sprite.set_script(preload("res://scripts/shadow_blob.gd"))
		shadow_sprite.top_level = true
		const SHADOW_TRANSPARENCY := 0.6
		shadow_sprite.modulate = Color(1, 1, 1, 1.0 - SHADOW_TRANSPARENCY)
		_attach_shadow_under_owner.call_deferred()
		if not stand_mode:
			_spirit_hand = SpiritHandScript.attach(self, icon_sprite, _tier_art_key, parent as Node2D, _wf_vis)
		if _is_mincika:
			_mincika_setup(parent as Node2D)
		if _is_katana:
			KatanaTassel.attach(self, icon_sprite)
		_icon_pixel_size = _measure_icon_pixel_size()

		if melee_icon_rest_rotation_deg != 0.0:
			icon_sprite.rotation = deg_to_rad(melee_icon_rest_rotation_deg)
	_mag_setup()
	if draw_before_fire:
		_start_draw_cycle()
	PhysicsInterp.opt_in(self, func(c: Node) -> bool: return c == shadow_sprite)


var _temp_range_mult: float = 1.0
var _last_range_bonus: float = 0.0


func set_range_bonus(bonus: float) -> void:
	_last_range_bonus = bonus
	_recompute_attack_range()


func set_temp_range_mult(mult: float) -> void:
	_temp_range_mult = mult
	_recompute_attack_range()


var _pet_range_mult: float = 1.0


func set_pet_range_mult(mult: float) -> void:
	if is_equal_approx(mult, _pet_range_mult):
		return
	_pet_range_mult = mult
	_recompute_attack_range()


func _recompute_attack_range() -> void:
	if _base_attack_range <= 0.0:
		return
	var effective_bonus: float = _last_range_bonus * (MELEE_RANGE_BONUS_FACTOR if melee else 1.0)
	var enchant_range: float = enchant_behavior.range_mult() if is_instance_valid(enchant_behavior) else 1.0
	attack_range = _base_attack_range * (1.0 + effective_bonus) * _temp_range_mult * _pet_range_mult * enchant_range


func set_damage_bonus(bonus: float) -> void:
	_card_damage_bonus = bonus * card_damage_bonus_ratio
	_recompute_damage()


func set_fire_rate_mult(mult: float) -> void:
	_card_fire_rate_mult = mult
	fire_rate = max(0.15, _base_fire_rate * _card_fire_rate_mult * _shop_fire_rate_mult)


func set_shop_damage_bonus(bonus: float) -> void:
	_shop_damage_bonus = bonus
	_recompute_damage()


func set_tier_damage_mult(mult: float) -> void:
	_tier_damage_mult = mult
	_recompute_damage()


const WEAPON_DAMAGE_MULT := 1.0
const MELEE_EXTRA_DAMAGE_MULT := 1.4


func damage_stat_mult() -> float:
	var src: String = scene_file_path if scene_file_path != "" else String(name)
	if src.containsn("dagger") or src.containsn("pence") or src.containsn("topuz"):
		return WEAPON_DAMAGE_MULT * MELEE_EXTRA_DAMAGE_MULT
	return WEAPON_DAMAGE_MULT


func _recompute_damage() -> void:
	damage = (_base_damage + _card_damage_bonus + _shop_damage_bonus) * _tier_damage_mult * damage_stat_mult()


func set_shop_fire_rate_mult(mult: float) -> void:
	_shop_fire_rate_mult = mult
	fire_rate = max(0.15, _base_fire_rate * _card_fire_rate_mult * _shop_fire_rate_mult)


var weapon_crit_chance_bonus: float = 0.0
var weapon_crit_damage_bonus: float = 0.0

func set_crit_chance_bonus(bonus: float) -> void:
	crit_chance = clamp(_base_crit_chance + bonus + weapon_crit_chance_bonus, 0.0, 1.0)


func set_crit_damage_bonus(bonus: float) -> void:
	crit_damage = _base_crit_damage + bonus + weapon_crit_damage_bonus


@export var single_active_projectile: bool = false
@export var max_active_projectiles: int = 1
const THROW_ICON_BACK := 0.3
var _projectiles_in_flight: int = 0
var _last_throw_msec: int = -100000
var _throw_retry_queued: bool = false

@export var icon_faces_target: bool = true

var fire_in_facing_direction: bool = false

@export var hide_icon_while_projectile_flying: bool = false
var _flying_projectile_count: int = 0


func _on_ranged_projectile_landed() -> void:
	_flying_projectile_count = max(0, _flying_projectile_count - 1)
	if _flying_projectile_count == 0 and icon_sprite:
		icon_sprite.visible = true
		_broadcast_weapon_icon_visibility(true)


var projectile_speed_mult: float = 1.0
const BOOMERANG_BASE_SPEED_MULT := 0.65


func enchant_on_boomerang_apex(proj: Node2D) -> void:
	if is_instance_valid(enchant_behavior):
		enchant_behavior.on_boomerang_apex(proj)


func enchant_on_boomerang_caught(proj: Node2D) -> void:
	if is_instance_valid(enchant_behavior):
		enchant_behavior.on_boomerang_caught(proj)


func enchant_on_boomerang_bounce(proj: Node2D, from_body: Node, to_body: Node) -> void:
	if is_instance_valid(enchant_behavior):
		enchant_behavior.on_boomerang_bounce(proj, from_body, to_body)


func enchant_on_explode(proj: Node2D, pos: Vector2) -> void:
	if is_instance_valid(enchant_behavior):
		enchant_behavior.on_explode(proj, pos)


func enchant_on_owner_damaged(amount: float, source: Node) -> float:
	if not is_instance_valid(enchant_behavior):
		return amount
	return enchant_behavior.on_owner_damaged(amount, source)


func enchant_block_chance() -> float:
	return enchant_behavior.block_chance() if is_instance_valid(enchant_behavior) else 0.0


func enchant_on_blocked(amount: float, source: Node) -> void:
	if is_instance_valid(enchant_behavior):
		enchant_behavior.on_blocked(amount, source)


func enchant_on_dodge() -> void:
	if is_instance_valid(enchant_behavior):
		enchant_behavior.on_dodge()


func enchant_cheat_death() -> bool:
	return is_instance_valid(enchant_behavior) and enchant_behavior.cheat_death()


func enchant_on_boomerang_saw(proj: Node2D, dur: float) -> void:
	if is_instance_valid(enchant_behavior):
		enchant_behavior.on_boomerang_saw(proj, dur)


func boomerang_haste() -> float:
	if _base_fire_rate <= 0.0:
		return 1.0
	return maxf(1.0, _base_fire_rate / maxf(0.01, _effective_fire_wait()) / GameManager.WEAPON_ATTACK_SPEED_MULT)


func _on_boomerang_returned() -> void:
	_projectiles_in_flight = max(0, _projectiles_in_flight - 1)
	_show_thrown_icon_if_free()
	if max_active_projectiles > 1 and is_inside_tree():
		var since: float = float(Time.get_ticks_msec() - _last_throw_msec) / 1000.0
		_queue_throw_retry(maxf(throw_wait_left(), maxf(0.0, _effective_fire_wait() - since)))


func _show_thrown_icon_if_free() -> void:
	if _projectiles_in_flight >= max_active_projectiles or icon_sprite == null or icon_sprite.visible:
		return
	icon_sprite.visible = true
	_broadcast_weapon_icon_visibility(true)


func throw_wait_left() -> float:
	if _projectiles_in_flight >= max_active_projectiles:
		return INF
	if _projectiles_in_flight <= 0 or not is_instance_valid(enchant_behavior):
		return 0.0
	return maxf(0.0, enchant_behavior.throw_gap() - float(Time.get_ticks_msec() - _last_throw_msec) / 1000.0)


func _queue_throw_retry(sec: float) -> void:
	if _throw_retry_queued or not is_finite(sec):
		return
	_throw_retry_queued = true
	get_tree().create_timer(sec + 0.01, false).timeout.connect(_on_throw_retry)


func _on_throw_retry() -> void:
	_throw_retry_queued = false
	if can_process():
		_on_fire_timer_timeout()


var splash_radius_mult: float = 1.0


func set_weapon_tier(tier: int) -> void:
	_current_tier = max(1, tier)
	if not tier_icon_textures.is_empty() and icon_sprite:
		var idx: int = clamp(_current_tier - 1, 0, tier_icon_textures.size() - 1)
		icon_sprite.texture = tier_icon_textures[idx]


func _vfx_peer() -> int:
	if stand_mode and get_parent() != null:
		var v: Variant = get_parent().get("net_vfx_id")
		if v is int and int(v) < 0:
			return int(v)
	return multiplayer.get_unique_id()


func _player_stat(stat_name: String) -> float:
	var parent := get_parent()
	if parent and stat_name in parent:
		return parent.get(stat_name)
	return 0.0


func set_fan_angle(angle_deg: float) -> void:
	_fan_angle_deg = angle_deg
	if icon_sprite:
		_target_local_offset = hover_offset + _fan_offset()
		var parent = get_parent()
		if parent:
			global_position = parent.global_position + _target_local_offset
		else:
			position = _target_local_offset


func _fan_offset() -> Vector2:
	var angle_rad: float = deg_to_rad(_fan_angle_deg)
	return Vector2(sin(angle_rad), -cos(angle_rad)) * fan_radius


func set_icon_offset(offset: Vector2) -> void:
	if icon_sprite:
		_target_local_offset = offset
		_wf_shadow_y = offset.y
		var parent = get_parent()
		if parent and parent is Node2D:
			global_position = parent.global_position + _target_local_offset
		else:
			position = _target_local_offset


var form_scale_mult: float = 1.0
const HOVER_BOB_AMPLITUDE := WeaponFollowMath.BOB_AMPLITUDE
const HOVER_BOB_SPEED := WeaponFollowMath.BOB_SPEED
var _target_local_offset: Vector2 = Vector2.ZERO
var _hover_bob_time: float = 0.0
var _hover_bob_phase: float = 0.0

var _rim_active: bool = false
var _rim_world_pos: Vector2 = Vector2.ZERO
var _rim_aim_pos: Variant = null
var _rim_blend: float = 0.0
const RIM_BLEND_TIME := 0.45
const RIM_FOLLOW_RATE := 14.0
const RIM_Z_INDEX := 21
const RIM_BACK_Z_INDEX := 19
var _rim_z_on: bool = false
var _rim_front: bool = true
var _rim_z_value: int = 0


func set_rim_target(world_pos: Variant, aim_pos: Variant = null, front: bool = true) -> void:
	if world_pos == null:
		_rim_active = false
		_rim_aim_pos = null
		set_rim_spin(null)
		return
	_rim_active = true
	_rim_world_pos = world_pos
	_rim_aim_pos = aim_pos
	_rim_front = front


func _set_rim_z(on: bool) -> void:
	var z: int = (RIM_Z_INDEX if _rim_front else RIM_BACK_Z_INDEX) if on else 0
	if on == _rim_z_on and z == _rim_z_value:
		return
	_rim_z_on = on
	_rim_z_value = z
	z_as_relative = not on
	z_index = z


var _rim_spin: bool = false
var _rim_spin_fire_mult: float = 1.0
var _rim_spin_penalty: float = 0.0


func set_rim_spin(angle: Variant, fire_mult: float = 1.0, damage_penalty: float = 0.0) -> void:
	if angle == null:
		_rim_spin = false
		_rim_spin_fire_mult = 1.0
		_rim_spin_penalty = 0.0
		return
	_rim_spin = true
	_rim_spin_fire_mult = fire_mult
	_rim_spin_penalty = damage_penalty
	if icon_sprite:
		var pose: Dictionary = TalonFormationMath.compute_icon_pose(float(angle), deg_to_rad(sprite_forward_angle_deg), mirror_icon_when_aiming_left)
		icon_sprite.rotation = pose["rotation"]
		if mirror_icon_when_aiming_left:
			icon_sprite.flip_h = pose["flip_h"]
			_icon_flipped = pose["flip_h"]


func is_rim_spinning() -> bool:
	return _rim_spin


func is_on_dome_rim() -> bool:
	return _rim_active and _rim_blend >= 0.5 and not _owner_gone
var _floaty_global_pos: Vector2 = Vector2.ZERO
var _last_bob: float = 0.0

var _owner_gone: bool = false


func _owner_incapacitated() -> bool:
	var owner_node: Node = get_parent()
	return owner_node != null and (owner_node.get("is_dead") == true or owner_node.get("is_downed") == true)

func _update_hover_follow(delta: float) -> void:
	if not icon_sprite:
		return
	_hover_bob_time += delta
	var bob: float = sin(_hover_bob_time * HOVER_BOB_SPEED + _hover_bob_phase) * HOVER_BOB_AMPLITUDE
	_last_bob = bob
	var parent_node: Node = get_parent()
	if parent_node and parent_node is Node2D:
		var is_wand: bool = _type_src.containsn("arcane") or _type_src.containsn("fire") or _type_src.containsn("lightning") or _type_src.containsn("buz")
		if is_wand:
			var wand_scale: float = 0.255 if _is_arcane else 0.3
			scale = parent_node.scale * wand_scale * form_scale_mult
		else:
			scale = parent_node.scale * form_scale_mult

		var target_global_pos = parent_node.global_position + (_target_local_offset + Vector2(0, bob)) * parent_node.scale

		if (_rim_active or _rim_blend > 0.0) and not _owner_gone:
			_rim_blend = move_toward(_rim_blend, 1.0 if _rim_active else 0.0, delta / RIM_BLEND_TIME)
			_set_rim_z(_rim_blend >= 0.5)
			var rim_target: Vector2 = target_global_pos.lerp(_rim_world_pos + Vector2(0, bob), smoothstep(0.0, 1.0, _rim_blend))
			if _floaty_global_pos == Vector2.ZERO or _floaty_global_pos.distance_to(rim_target) > 400.0 or (_rim_spin and _rim_blend >= 1.0):
				_floaty_global_pos = rim_target
			else:
				_floaty_global_pos = _floaty_global_pos.lerp(rim_target, 1.0 - exp(-RIM_FOLLOW_RATE * delta))
			global_position = _floaty_global_pos.round()
			_wf_force_shown()
			return

		_floaty_global_pos = target_global_pos
		_wf_update(parent_node as Node2D, bob, delta)
	else:
		position = _target_local_offset + Vector2(0, bob)


var _wf_w: Vector2 = Vector2.ZERO
var _wf_v: Vector2 = Vector2.ZERO
var _wf_vis: Dictionary = {}
var _wf_alpha: float = 1.0
var _wf_owner_prev: Vector2 = Vector2.INF
var _wf_owner_vel: Vector2 = Vector2.ZERO
var _wf_prev_speed: float = 0.0
var _wf_glint_cd: float = 0.0
var _wf_reveal_glinted: bool = false
var _wf_shadow_y: float = 0.0
var _wf_leap: float = 0.0
var _wf_has_target: bool = false
var _wf_back: Sprite2D = null
var _ascend_request: int = 0
const SpiritHandScript := preload("res://scripts/spirit_hand.gd")
var _spirit_hand: Node2D = null


func play_ascend() -> void:
	_ascend_request = maxi(1, enchant_glow_tier)


func _release_ascend() -> void:
	if _ascend_request <= 0 or _owner_gone or GameManager.is_any_blocking_panel_open():
		return
	WeaponFollowMath.queue_ascend(_wf_vis, _ascend_request)
	var owner_player: Node = get_parent()
	if NetworkManager.net_active(self) and owner_player != null and owner_player.has_method("_get_weapon_index"):
		var slot_idx: int = owner_player._get_weapon_index(self)
		if slot_idx >= 0:
			NetworkManager.send_player_vfx(_vfx_peer(), "weapon_ascend", global_position, {"slot_index": slot_idx, "t": _ascend_request})
	_ascend_request = 0


func _wf_update(owner_node: Node2D, bob: float, delta: float) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	var op: Vector2 = owner_node.global_position
	if _wf_owner_prev == Vector2.INF or delta <= 0.0 or op.distance_to(_wf_owner_prev) > 200.0:
		_wf_owner_vel = Vector2.ZERO
	else:
		_wf_owner_vel = (op - _wf_owner_prev) / delta
	_wf_owner_prev = op
	var kind: int = WeaponFollowMath.slot_kind(_target_local_offset)
	if _spirit_hand != null:
		_spirit_hand.set("kind", kind)
	var r: Array = WeaponFollowMath.spring_step(_wf_w, _wf_v, WeaponFollowMath.move_target(_wf_owner_vel),
			WeaponFollowMath.spring_w(kind), WeaponFollowMath.SPRING_ZETA, delta)
	_wf_w = r[0]
	_wf_v = r[1]
	var b: float = bob * WeaponFollowMath.bob_scale(_wf_w)
	_last_bob = b
	var home: Vector2 = _target_local_offset + WeaponFollowMath.charge_offset(kind, _wf_w) + Vector2(0.0, b)
	var warded: bool = HouseSiege.sheltered(owner_node)
	var force: bool = (not icon_faces_target or stand_mode) and not _owner_gone and not warded
	var sc: Dictionary = WeaponFollowMath.scan(owner_node)
	if _is_kalkan and not _owner_gone:
		var th: Array = KalkanGuard.threat(owner_node)
		_kalkan_threat = th[0]
		_kalkan_threat_d = float(th[1])
	else:
		_kalkan_threat = Vector2.ZERO
		_kalkan_threat_d = INF
	if _is_kalkan:
		home = _kalkan_cover_home(home, owner_node, delta)
	_release_ascend()
	if _owner_gone or warded:
		WeaponFollowMath.cancel_ascend(_wf_vis)
	var want: bool = (bool(sc["seen"]) or _wf_has_target or _is_mincika or _kalkan_threat != Vector2.ZERO or WeaponFollowMath.is_ascending(_wf_vis)) and not _owner_gone and not warded and not HideBrushScript.is_hidden(owner_node)
	WeaponFollowMath.step_visibility(_wf_vis, want, force, now, kind, _owner_gone or warded)
	if _is_kalkan:
		_kalkan_publish_guard(owner_node)
	var mount: Dictionary = {}
	if not _owner_gone and not force and icon_sprite != null:
		mount = BackMountScript.pose(kind, BackMountScript.face_of(owner_node), _wf_owner_vel, now, _tier_art_key)
	var root_scale: Vector2 = scale
	var p: Dictionary = WeaponFollowMath.pose(_wf_vis, now, kind, home, mount)
	var st: int = int(_wf_vis["s"])
	var asc: Dictionary = WeaponFollowMath.step_ascend(_wf_vis, now, kind)
	scale *= float(p["scale"]) * float(asc["scale"])
	rotation = float(p["spin"])
	var fwd_rad: float = deg_to_rad(sprite_forward_angle_deg)
	if float(p["blend"]) > 0.0:
		rotation = lerp_angle(rotation, BackMountScript.root_rotation(mount, icon_sprite, fwd_rad), float(p["blend"]))
	var leap: float = KorsanLeap.host_lift(owner_node)
	global_position = WeaponFollowMath.snap_half(op + ((p["pos"] as Vector2) + Vector2(0.0, leap + float(asc["lift"]))) * owner_node.scale)
	_wf_shadow_y = (p["pos"] as Vector2).y - b
	_wf_leap = leap
	var u: float = float(p["u"])
	var flash: float = 0.0
	if st == WeaponFollowMath.REVEAL and u >= WeaponFollowMath.GLINT_REVEAL_AT:
		flash = 0.6 * clampf(1.0 - (u - WeaponFollowMath.GLINT_REVEAL_AT) / 0.12, 0.0, 1.0)
	_wf_set_alpha(float(p["alpha"]), flash, float(p["shadow"]), float(p.get("dim", 0.0)))
	if float(asc["flash"]) > 0.0:
		modulate = WeaponFollowMath.ascend_color(modulate, float(asc["flash"]))
	if bool(asc["glint"]):
		_wf_glint()
	var on_back: bool = not mount.is_empty() and float(p["alpha"]) < 0.01 and is_visible_in_tree() and leap == 0.0
	if on_back or _wf_back != null:
		_wf_back = BackMountScript.ensure_sprite(owner_node, _wf_back)
		var owner_s: Vector2 = owner_node.scale if owner_node.scale.x != 0.0 else Vector2.ONE
		BackMountScript.place(_wf_back, owner_node, icon_sprite, mount, root_scale * _icon_base_scale / owner_s, fwd_rad, on_back)
	_wf_glint_cd = maxf(0.0, _wf_glint_cd - delta)
	var speed: float = _wf_owner_vel.length()
	if WeaponFollowMath.has_glint(WeaponTierArt.clamp_tier(enchant_glow_tier)):
		if st == WeaponFollowMath.REVEAL and not _wf_reveal_glinted and u >= WeaponFollowMath.GLINT_REVEAL_AT:
			_wf_reveal_glinted = true
			_wf_glint()
		elif st == WeaponFollowMath.SHOWN and _wf_glint_cd <= 0.0 and WeaponFollowMath.just_stopped(_wf_prev_speed, speed):
			_wf_glint()
	if st != WeaponFollowMath.REVEAL:
		_wf_reveal_glinted = false
	_wf_prev_speed = speed


func _wf_glint() -> void:
	_wf_glint_cd = WeaponFollowMath.GLINT_STOP_COOLDOWN
	WeaponFollowFx.spawn_glint(self, icon_sprite, sprite_forward_angle_deg)


func _wf_set_alpha(a: float, flash: float = 0.0, shadow_a: float = -1.0, dim: float = 0.0) -> void:
	_wf_alpha = a
	var c: Color = BackMountScript.dim_color(dim) * (1.0 + flash)
	modulate = Color(c.r, c.g, c.b, a)
	if shadow_sprite and is_instance_valid(shadow_sprite):
		shadow_sprite.modulate.a = 0.4 * (a if shadow_a < 0.0 else shadow_a)


func _wf_force_shown() -> void:
	_wf_vis["s"] = WeaponFollowMath.SHOWN
	if _wf_back != null and is_instance_valid(_wf_back):
		_wf_back.visible = false
	_wf_shadow_y = _target_local_offset.y
	_wf_owner_prev = Vector2.INF
	rotation = 0.0
	if _wf_alpha != 1.0 or modulate != Color.WHITE:
		_wf_set_alpha(1.0)


func _wf_update_facing(delta: float) -> void:
	var owner_node := get_parent() as Node2D
	if owner_node == null or icon_sprite == null:
		return
	if mirror_icon_when_aiming_left and melee and _melee_swing_tween and _melee_swing_tween.is_running():
		return
	if _is_mincika and not _mincika_external():
		return
	if _is_kalkan and _kalkan_threat != Vector2.ZERO:
		_kalkan_threat_break_bash()
	var sc: Dictionary = WeaponFollowMath.scan(owner_node)
	var focus_dir: Vector2 = ((sc["focus"] as Vector2) - global_position) if sc["seen"] else Vector2.ZERO
	var t: float = clampf(delta * WeaponFollowMath.TURN_RATE, 0.0, 1.0)
	if melee and sc["seen"] and attack_range > 0.0 and _attack_origin().distance_to(sc["focus"] as Vector2) <= attack_range:
		if _is_kalkan:
			_kalkan_face((sc["focus"] as Vector2) - global_position)
			return
		var rp: Array = TirpanReapMath.rest_pose(deg_to_rad(melee_icon_rest_rotation_deg), mirror_icon_when_aiming_left,
			(sc["focus"] as Vector2).x < global_position.x)
		if bool(rp[1]) != _icon_flipped:
			icon_sprite.flip_h = bool(rp[1])
			_icon_flipped = bool(rp[1])
			icon_sprite.rotation = float(rp[0])
		icon_sprite.rotation = lerp_angle(icon_sprite.rotation, float(rp[0]), t)
		return
	if _is_kalkan and _kalkan_threat != Vector2.ZERO:
		_kalkan_face(_kalkan_threat)
		return
	var dir: Vector2 = WeaponFollowMath.idle_facing_dir(_wf_owner_vel, focus_dir)
	if dir == Vector2.ZERO:
		return
	_face_dir(dir, t)


func _face_dir(dir: Vector2, t: float, max_step: float = 0.0) -> void:
	if _is_yinyang:
		return
	if _is_kalkan:
		_kalkan_face(dir)
		return
	var forward: float = deg_to_rad(sprite_forward_angle_deg)
	var r: Array = WeaponFollowMath.face_rotation(dir, forward, mirror_icon_when_aiming_left)
	if not mirror_icon_when_aiming_left:
		icon_sprite.rotation = WeaponFollowMath.turn_angle(icon_sprite.rotation, float(r[0]), t, max_step)
		return
	var flip: bool = r[1]
	if max_step > 0.0:
		var cur: float = WeaponFollowMath.current_aim(icon_sprite.rotation, _icon_flipped, forward)
		var next_aim: float = WeaponFollowMath.turn_angle(cur, dir.angle(), t, max_step)
		var nr: Array = WeaponFollowMath.face_rotation(Vector2.from_angle(next_aim), forward, true)
		if bool(nr[1]) != _icon_flipped:
			icon_sprite.flip_h = nr[1]
			_icon_flipped = nr[1]
		icon_sprite.rotation = float(nr[0])
		return
	if flip != _icon_flipped:
		icon_sprite.rotation = float(r[0])
		icon_sprite.flip_h = flip
		_icon_flipped = flip
		return
	icon_sprite.rotation = lerp_angle(icon_sprite.rotation, float(r[0]), t)


const AIM_EASE_RATE := 12.0

func _physics_process(delta: float) -> void:
	_owner_gone = _owner_incapacitated()
	if _owner_gone and _rim_blend != 0.0:
		_rim_blend = 0.0
		_set_rim_z(false)
	_update_hover_follow(delta)
	_update_icon_shadow()


static func _holstered(o: Node) -> bool:
	return o.get("is_in_merchant_zone") == true or HouseSiege.sheltered(o)


func _update_icon_shadow() -> void:
	if not (shadow_sprite and is_instance_valid(shadow_sprite)):
		return
	if stand_mode or not WeaponFollowMath.WEAPON_SHADOWS:
		shadow_sprite.visible = false
		return
	if not icon_sprite:
		shadow_sprite.visible = false
		return
	shadow_sprite.visible = icon_sprite.visible
	if not shadow_sprite.visible:
		return

	var bob_norm: float = _last_bob / max(0.001, HOVER_BOB_AMPLITUDE)
	var owner_scale: float = (get_parent() as Node2D).scale.y if get_parent() is Node2D else 1.0
	var gap: float = (WeaponOrbitMath.hover_shadow_gap(_wf_shadow_y) + bob_norm * 3.0 - _wf_leap) * owner_scale
	var bob_factor: float = 1.0 - bob_norm * 0.05

	const SHADOW_FLATTEN := 0.55
	const SHADOW_SHRINK := 0.8
	var effective_width: float = _icon_pixel_size.x * icon_sprite.scale.x * scale.x
	var effective_height: float = _icon_pixel_size.y * icon_sprite.scale.y * scale.y
	var half_w: float = max(3.5, effective_width * 0.30 * bob_factor * SHADOW_SHRINK)
	var half_h: float = max(2.5, effective_height * 0.30 * SHADOW_FLATTEN * bob_factor * SHADOW_SHRINK)

	shadow_sprite.scale = Vector2(half_w, half_h)
	shadow_sprite.global_position = icon_sprite.global_position + Vector2(0, gap)

const PembeMathW := preload("res://scripts/pembe_math.gd")
const KorsanLeap := preload("res://scripts/korsan_leap.gd")
var _pembe_glow_on: bool = false
var _pembe_glow_t: float = 0.0


func _pembe_glow() -> bool:
	var o: Node = get_parent()
	return o != null and o.has_method("pembe_weapon_glow") and bool(o.call("pembe_weapon_glow"))


func _pembe_tint(n: Variant) -> void:
	if n is CanvasItem and _pembe_glow():
		(n as CanvasItem).modulate *= PembeMathW.WEAPON_GLOW


func _process_pembe_glow(delta: float) -> void:
	var g: bool = _pembe_glow()
	if not g and not _pembe_glow_on:
		return
	_pembe_glow_on = g
	if icon_sprite == null or not is_instance_valid(icon_sprite):
		return
	if g:
		_pembe_glow_t += delta
		var c: Color = PembeMathW.WEAPON_GLOW
		c.a = clampf(c.a + 0.1 * sin(_pembe_glow_t * 5.0), 0.0, 1.0)
		icon_sprite.self_modulate = c
	else:
		icon_sprite.self_modulate = Color.WHITE


func _process(delta: float) -> void:
	_process_pembe_glow(delta)
	var owner_node := get_parent()
	if owner_node and (owner_node.get("is_dead") == true or owner_node.get("is_downed") == true):
		if continuous_beam:
			_end_beam()
		_cancel_reload()
		_burst_left = 0
		return
	if owner_node and _holstered(owner_node):
		if continuous_beam:
			_end_beam()
		return
	if _owner_hidden_in_brush(owner_node):
		if continuous_beam:
			_end_beam()
		return
	if continuous_beam:
		if icon_sprite and not _beam_facing_mode():
			_wf_has_target = _update_aim(delta)
			if not _wf_has_target and icon_faces_target and not _rim_spin and not _rim_active:
				_wf_update_facing(delta)
		_process_continuous_beam(delta)
		if beam_tremor:
			_apply_beam_tremor()
		return

	_apply_ult_tremor()
	_process_burst(delta)
	var target_wait: float = max(0.05, _effective_fire_wait())
	var timer_wait: float = maxf(0.05, _mag_next_gap(target_wait)) if max_ammo > 0 else target_wait
	if abs(fire_timer.wait_time - timer_wait) > 0.01:
		fire_timer.wait_time = timer_wait

	if draw_before_fire and icon_sprite and draw_anim_base_duration > 0.0 \
			and icon_sprite is AnimatedSprite2D and icon_sprite.sprite_frames \
			and icon_sprite.sprite_frames.has_animation("draw"):
		icon_sprite.speed_scale = clamp(draw_anim_base_duration / target_wait, GameManager.WEAPON_ATTACK_SPEED_MULT, draw_anim_speed_scale_max)

	if draw_before_fire and _draw_ready:
		var draw_target: Node2D = _make_facing_direction_target() if ((fire_in_facing_direction or _rim_spin) and icon_sprite) else _get_target_enemy()
		if draw_target:
			_fire_at(draw_target)
			if _player_flag("elara_double_fire_active"):
				_fire_at_delayed(draw_target, DOUBLE_FIRE_VISUAL_DELAY, true)
			if randf() < _player_stat("item_double_fire_chance"):
				_fire_at_delayed(draw_target, ITEM_DOUBLE_FIRE_VISUAL_DELAY)
			_item_on_attack(draw_target)
			_process_yay_multishot_passive(draw_target)

	if max_ammo > 0:
		_mag_process(delta, target_wait)

	if icon_sprite and not is_reloading and icon_faces_target and not _rim_spin and not _rim_active:
		if not melee:
			_wf_has_target = _update_aim(delta)
			if not _wf_has_target:
				_wf_update_facing(delta)
		elif icon_sprite.visible:
			_wf_update_facing(delta)


const EnemyAim := preload("res://scripts/enemy_aim.gd")


func _update_aim(delta: float) -> bool:
	var target: Node2D = null
	if is_instance_valid(enchant_behavior):
		target = enchant_behavior.aim_target()
	if target == null:
		target = _get_target_enemy()
	if not target:
		return false
	var dir: Vector2 = (EnemyAim.point(target) - global_position).normalized()
	var t: float = clampf(delta * AIM_EASE_RATE, 0.0, 1.0)
	var max_step: float = 0.0 if fire_in_facing_direction else deg_to_rad(WeaponFollowMath.AIM_MAX_TURN_DEG) * delta
	if max_step > 0.0:
		var now_ms: int = Time.get_ticks_msec()
		if now_ms - _aim_angle_msec > AIM_ANGLE_STALE_MSEC:
			_aim_angle = WeaponFollowMath.current_aim(icon_sprite.rotation, mirror_icon_when_aiming_left and icon_sprite.get("flip_h") == true,
					deg_to_rad(sprite_forward_angle_deg))
		_aim_angle = WeaponFollowMath.turn_angle(_aim_angle, dir.angle(), t, max_step)
		_aim_angle_msec = now_ms
	_face_dir(dir, t, max_step)
	return true


const AIM_ANGLE_STALE_MSEC := 250
var _aim_angle: float = 0.0
var _aim_angle_msec: int = -100000
var _last_shot_dir: Vector2 = Vector2.ZERO


func _shot_follows_icon() -> bool:
	return icon_sprite != null and is_instance_valid(icon_sprite) and icon_faces_target and not melee and not hitscan \
			and not fire_in_facing_direction and not _rim_spin and not _rim_active \
			and not _is_yinyang and not _is_kalkan


func _shot_base_dir(target: Node2D, from: Variant = null) -> Vector2:
	var origin: Vector2 = global_position if from == null else (from as Vector2)
	var to_target: Vector2 = (EnemyAim.point(target) - origin).normalized()
	if not _shot_follows_icon() or Time.get_ticks_msec() - _aim_angle_msec > AIM_ANGLE_STALE_MSEC:
		return to_target
	return WeaponFollowMath.shot_dir(Vector2.from_angle(_aim_angle), to_target, deg_to_rad(WeaponFollowMath.AIM_SHOT_TOLERANCE_DEG))


func _start_draw_cycle() -> void:
	if not draw_before_fire or not icon_sprite:
		return
	_draw_ready = false
	var target_wait: float = max(0.05, _effective_fire_wait())
	if held_arrow:
		held_arrow.visible = true
		held_arrow.position.x = 0.0
	if icon_sprite is AnimatedSprite2D and icon_sprite.sprite_frames and icon_sprite.sprite_frames.has_animation("draw"):
		if draw_anim_base_duration > 0.0:
			icon_sprite.speed_scale = clamp(draw_anim_base_duration / target_wait, GameManager.WEAPON_ATTACK_SPEED_MULT, draw_anim_speed_scale_max)
		if not _frame_changed_connected:
			icon_sprite.frame_changed.connect(_on_draw_frame_changed)
			_frame_changed_connected = true
		if icon_sprite.animation_finished.is_connected(_on_draw_finished):
			icon_sprite.animation_finished.disconnect(_on_draw_finished)
		icon_sprite.animation_finished.connect(_on_draw_finished, CONNECT_ONE_SHOT)
		icon_sprite.stop()
		icon_sprite.play("draw")
	else:
		_draw_ready = true
	if draw_sound:
		if draw_sound_base_duration > 0.0:
			draw_sound.pitch_scale = clamp(draw_sound_base_duration / target_wait, 1.0, draw_sound_pitch_scale_max)
		draw_sound.play()


func _on_draw_finished() -> void:
	_draw_ready = true


func _on_draw_frame_changed() -> void:
	if not held_arrow or held_arrow_offsets.is_empty():
		return
	var idx: int = icon_sprite.frame
	if idx >= 0 and idx < held_arrow_offsets.size():
		held_arrow.position.x = held_arrow_offsets[idx]


func _on_fire_timer_timeout() -> void:
	var owner_node := get_parent()
	if owner_node and (owner_node.get("is_dead") == true or owner_node.get("is_downed") == true):
		return
	if owner_node and owner_node.get("is_stunned") == true:
		return
	if owner_node and _holstered(owner_node):
		return
	if _owner_hidden_in_brush(owner_node):
		return
	if continuous_beam:
		return
	if is_reloading or draw_before_fire:
		return
	if single_active_projectile:
		var throw_wait: float = throw_wait_left()
		if throw_wait > 0.0:
			_queue_throw_retry(throw_wait)
			return
	var target: Node2D = _make_facing_direction_target() if ((fire_in_facing_direction or _rim_spin) and icon_sprite) else _get_target_enemy()
	if target and _kalkan_postpone_bash():
		return
	if target:
		_fire_at(target)
		if _player_flag("elara_double_fire_active"):
			_fire_at_delayed(target, DOUBLE_FIRE_VISUAL_DELAY, true)
		if randf() < _player_stat("item_double_fire_chance"):
			_fire_at_delayed(target, ITEM_DOUBLE_FIRE_VISUAL_DELAY)
		_item_on_attack(target)
		_mag_spend()
		_ramp_retime()
	elif _is_yinyang:
		YinYangBookScript.idle_shot(self)


var _item_attack_count: int = 0


func _item_on_attack(target: Node2D) -> void:
	var p: Node = get_parent()
	if p == null or not p.has_method("has_passive"):
		return
	_item_attack_count += 1
	if p.has_passive("ilidaricin_kilici") and _item_attack_count % maxi(1, int(Items.val("ilidaricin_kilici", "every"))) == 0 and is_instance_valid(target):
		_fire_at_delayed(target, ITEM_DOUBLE_FIRE_VISUAL_DELAY)
	p.item_on_weapon_attack()


func _passive_crit_bonus() -> float:
	var p := get_parent()
	return float(p.assasin_ambush_crit_bonus()) if p != null and p.has_method("assasin_ambush_crit_bonus") else 0.0


func _item_first_hit(target: Node) -> bool:
	var p: Node = get_parent()
	if p == null or not p.has_method("item_first_hit") or not p.item_first_hit(target):
		return false
	var scene: PackedScene = load("res://scenes/fx_item_azrail_mark.tscn") as PackedScene if ResourceLoader.exists("res://scenes/fx_item_azrail_mark.tscn") else null
	if scene and is_instance_valid(target) and get_tree().current_scene:
		var fx: Node2D = scene.instantiate() as Node2D
		_pembe_tint(fx)
		get_tree().current_scene.add_child(fx)
		fx.global_position = (target as Node2D).global_position
		if NetworkManager.net_active(self):
			NetworkManager.send_player_vfx(_vfx_peer(), "muzzle_flash", fx.global_position,
				{"scene_path": "res://scenes/fx_item_azrail_mark.tscn"})
	return true


func _item_hit_bonus(target: Node, first_hit: bool) -> float:
	var p: Node = get_parent()
	if p == null or not p.has_method("has_passive"):
		return 0.0
	var bonus: float = 0.0
	if p.has_passive("canavarlastirma_ozutu") and is_instance_valid(target) and "health" in target:
		var extra: float = maxf(0.0, float(target.get("health"))) * Items.frac("canavarlastirma_ozutu", "percent")
		if Items.is_big_target(target):
			extra = minf(extra, Items.val("canavarlastirma_ozutu", "cap"))
		bonus += extra
	if first_hit:
		bonus += maxf(0.0, _player_stat("damage_bonus")) * Items.frac("azrailin_gozu", "ap")
	if p.has_method("item_kemik_take_bonus"):
		bonus += p.item_kemik_take_bonus()
	return bonus


func _item_class_mult() -> float:
	return _player_stat("item_melee_mult_bonus") if melee else _player_stat("item_ranged_mult_bonus")


func _item_notify_crit(crit_damage: float) -> void:
	var p: Node = get_parent()
	if p != null and p.has_method("item_on_crit"):
		p.item_on_crit(crit_damage)


const GunMagMath := preload("res://scripts/gun_mag_math.gd")
const GunReloadFx := preload("res://scripts/gun_reload_fx.gd")
const ShellCasingFx := preload("res://scripts/shell_casing_fx.gd")
var _reload_scale: float = 1.0


func _mag_setup() -> void:
	_mag_key = WeaponTierArt.key_from_scene(scene_file_path)
	max_ammo = _mag_capacity()
	current_ammo = max_ammo
	is_reloading = false
	_ramp_shots = 0


func _mag_capacity() -> int:
	var n: int = GunMagMath.mag_size(_mag_key)
	if n > 0 and is_instance_valid(enchant_behavior):
		n += maxi(0, enchant_behavior.n("mag_add"))
	return n


func _mag_refresh_capacity() -> void:
	if _mag_key == "" or max_ammo <= 0:
		return
	var cap: int = _mag_capacity()
	if cap == max_ammo:
		return
	var d: int = cap - max_ammo
	max_ammo = cap
	if not is_reloading:
		current_ammo = clampi(current_ammo + d, 0, cap)


var _ramp_shots: int = 0


func _reload_cut_mult() -> float:
	return clampf(1.0 - enchant_behavior.f("reload_cut"), 0.3, 1.0) if is_instance_valid(enchant_behavior) else 1.0


func _ramp_on() -> bool:
	return max_ammo > 0 and GunMagMath.has_ramp(_mag_key)


func _ramp_hot() -> int:
	return maxi(0, enchant_behavior.n("hot_start")) if is_instance_valid(enchant_behavior) else 0


func _ramp_floor_mult() -> float:
	return clampf(enchant_behavior.f("ramp_floor_mult", 1.0), 0.3, 1.0) if is_instance_valid(enchant_behavior) else 1.0


func _ramp_next_k() -> int:
	var sp: float = 1.0 + (maxf(0.0, enchant_behavior.f("ramp_speed")) if is_instance_valid(enchant_behavior) else 0.0)
	return int(round(float(maxi(0, _ramp_shots - 1)) * sp)) + _ramp_hot()


func _mag_next_gap(avg_wait: float) -> float:
	if GunMagMath.has_ramp(_mag_key):
		return GunMagMath.ramp_gap(_mag_key, avg_wait, _ramp_next_k(), _ramp_floor_mult())
	return GunMagMath.burst_wait(_mag_key, avg_wait)


func ramp_at_top() -> bool:
	if not _ramp_on() or _ramp_shots <= 0:
		return false
	return GunMagMath.ramp_at_top(_mag_key, _ramp_shots - 1 + _ramp_hot(), _ramp_floor_mult())


func ramp_heat() -> float:
	if not _ramp_on() or _ramp_shots <= 0:
		return 0.0
	return GunMagMath.ramp_heat(_mag_key, _ramp_shots - 1 + _ramp_hot(), _ramp_floor_mult())


func _ramp_retime() -> void:
	if not _ramp_on() or is_reloading or fire_timer == null or fire_timer.is_stopped():
		return
	var carry: float = minf(0.0, fire_timer.time_left - fire_timer.wait_time)
	var gap: float = maxf(0.05, _mag_next_gap(maxf(0.05, _effective_fire_wait())))
	fire_timer.start(maxf(0.01, gap + carry))
	fire_timer.wait_time = gap


func _mag_spend() -> void:
	if max_ammo <= 0:
		return
	_mag_idle_t = 0.0
	current_ammo = maxi(0, current_ammo - 1)
	_ramp_shots += 1
	if current_ammo <= 0:
		_start_reload()


func _mag_process(delta: float, avg_wait: float) -> void:
	if is_reloading:
		var dur: float = maxf(0.05, GunMagMath.reload_time(_mag_key, avg_wait) * _reload_scale * _reload_cut_mult())
		_reload_progress += delta / dur
		if is_instance_valid(_reload_fx):
			_reload_fx.set_progress(_reload_progress)
		if _reload_progress >= 1.0:
			_finish_reload((_reload_progress - 1.0) * dur)
		return
	if current_ammo < max_ammo and not _wf_has_target:
		_mag_idle_t += delta
		if _mag_idle_t >= GunMagMath.IDLE_RELOAD_DELAY:
			_start_reload()
	else:
		_mag_idle_t = 0.0


func _start_reload() -> void:
	if is_reloading or max_ammo <= 0:
		return
	is_reloading = true
	if is_instance_valid(enchant_behavior):
		enchant_behavior.on_reload()
	_reload_progress = 0.0
	_mag_idle_t = 0.0
	_reload_scale = clampf(float(max_ammo - current_ammo) / float(max_ammo), 0.2, 1.0)
	var dur: float = maxf(0.05, GunMagMath.reload_time(_mag_key, maxf(0.05, _effective_fire_wait())) * _reload_scale * _reload_cut_mult())
	var shells: int = max_ammo - current_ammo
	_reload_fx = null
	if icon_sprite and icon_faces_target and not _rim_spin and not _rim_active:
		_reload_fx = GunReloadFx.begin(self, icon_sprite, _mag_key, dur, get_parent() as Node2D, {
			"base_pos": Vector2.ZERO, "base_scale": _icon_base_scale, "forward_deg": sprite_forward_angle_deg,
			"external": true, "kill_tweens": _kill_punch_tween, "shells": shells})
	_broadcast_reload(dur, shells)


func _finish_reload(overshoot: float = 0.0) -> void:
	is_reloading = false
	current_ammo = max_ammo
	_ramp_shots = 0
	_reload_progress = 0.0
	if is_instance_valid(_reload_fx):
		_reload_fx.finish()
	_reload_fx = null
	if fire_timer == null:
		return
	if icon_sprite and icon_faces_target and not _rim_spin and not _rim_active and not fire_in_facing_direction:
		var tg: Node2D = _get_target_enemy()
		if tg:
			_face_dir((EnemyAim.point(tg) - global_position).normalized(), 1.0)
	_on_fire_timer_timeout()
	var burst: float = maxf(0.05, _mag_next_gap(maxf(0.05, _effective_fire_wait())))
	fire_timer.start(maxf(0.02, burst - overshoot))


func refill_magazine() -> void:
	if max_ammo <= 0:
		return
	if is_reloading:
		_cancel_reload()
		_ramp_shots = 0
		if icon_sprite and icon_faces_target and not _rim_spin and not _rim_active and not fire_in_facing_direction:
			var tg: Node2D = _get_target_enemy()
			if tg:
				_face_dir((EnemyAim.point(tg) - global_position).normalized(), 1.0)
	current_ammo = max_ammo
	_mag_idle_t = 0.0


func _cancel_reload() -> void:
	if not is_reloading:
		return
	is_reloading = false
	_reload_progress = 0.0
	if is_instance_valid(_reload_fx):
		_reload_fx.abort()
	_reload_fx = null
	_broadcast_reload(0.0)


func _kill_punch_tween() -> void:
	if _punch_tween and _punch_tween.is_valid():
		_punch_tween.kill()


func _broadcast_reload(dur: float, shells: int = -1) -> void:
	if not NetworkManager.net_active(self):
		return
	var owner_player: Node = get_parent()
	if not owner_player or not owner_player.has_method("_get_weapon_index"):
		return
	var slot_idx: int = owner_player._get_weapon_index(self)
	if slot_idx < 0:
		return
	NetworkManager.send_player_vfx(_vfx_peer(), "weapon_reload", global_position, {
		"slot_index": slot_idx, "d": dur, "n": shells})


func get_nearest_enemy() -> Node2D:
	return _get_nearest_enemy()


func _attack_origin() -> Vector2:
	var owner_node := get_parent() as Node2D
	if owner_node == null:
		return global_position
	if is_on_dome_rim():
		return _rim_aim_pos if _rim_aim_pos != null else global_position
	return WeaponTargetPriorityScript.range_center(owner_node.global_position, global_position)


const EnemyWorldBridgeScript := preload("res://scripts/enemy_world/enemy_world_bridge.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const CrowdGuardScript := preload("res://scripts/crowd_guard.gd")

func _get_nearest_enemy() -> Node2D:
	var ew: Object = EnemyWorldBridgeScript.fog_world(get_tree())
	if ew != null:
		var o: Vector2 = _attack_origin()
		var best: Node2D = ew.call("query_nearest", o, VisionFogScript.TARGETABLE_MIN_VISIBILITY) as Node2D
		var best_d: float = o.distance_to(best.global_position) if best != null else INF
		for c in get_tree().get_nodes_in_group("mission_copies"):
			if not is_instance_valid(c) or not c.is_in_group("enemies") or c.get("is_dead") == true:
				continue
			if not _can_target(c):
				continue
			var dc: float = o.distance_to((c as Node2D).global_position)
			if dc < best_d:
				best_d = dc
				best = c
		if best == null or (attack_range > 0.0 and best_d > attack_range):
			return null
		return best
	var enemies := get_tree().get_nodes_in_group("enemies")
	if enemies.is_empty():
		return null
	var origin: Vector2 = _attack_origin()
	var nearest: Node2D = null
	var nearest_dist := INF
	for e in enemies:
		if not is_instance_valid(e):
			continue
		if e.get("is_dead") == true:
			continue
		if not _can_target(e):
			continue
		var d := origin.distance_to(e.global_position)
		if d < nearest_dist:
			nearest_dist = d
			nearest = e
	if nearest == null:
		return null
	if attack_range > 0.0 and nearest_dist > attack_range:
		return null
	return nearest


var _facing_direction_target: Node2D = null

const FACING_MELEE_RAY_MARGIN := 24.0

func _find_enemy_on_facing_ray(origin: Vector2, dir: Vector2, reach: float, margin: float = FACING_MELEE_RAY_MARGIN) -> Node2D:
	var ray_end: Vector2 = origin + dir * reach
	var best: Node2D = null
	var best_along: float = INF
	for e in EnemyQueryScript.candidates(get_tree(), origin, reach + EnemyQueryScript.BODY_PAD + margin):
		if not is_instance_valid(e) or e.get("is_dead") == true or not (e is Node2D):
			continue
		if not _can_target(e):
			continue
		var epos: Vector2 = (e as Node2D).global_position
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(epos, origin, ray_end)
		var body_radius: float = float(e._body_radius) if "_body_radius" in e else 20.0
		if epos.distance_to(closest) > body_radius + margin:
			continue
		var along: float = origin.distance_to(closest)
		if along < best_along:
			best_along = along
			best = e
	return best


func _icon_facing_dir() -> Vector2:
	var forward: float = deg_to_rad(sprite_forward_angle_deg)
	var base_rot: float = icon_sprite.rotation
	var facing_angle: float = base_rot + forward
	if mirror_icon_when_aiming_left and icon_sprite.get("flip_h") == true:
		facing_angle = base_rot + PI - forward
	return Vector2(cos(facing_angle), sin(facing_angle))


func _make_facing_direction_target() -> Node2D:
	if not _facing_direction_target:
		_facing_direction_target = Node2D.new()
	var facing_dir: Vector2 = _icon_facing_dir()
	var reach: float = attack_range if attack_range > 0.0 else 400.0
	if melee:
		reach = _salvo_melee_reach()
		var back: float = TalonFormationMath.SALVO_MELEE_BACK
		var on_blade: Node2D = _find_enemy_on_facing_ray(global_position - facing_dir * back, facing_dir, reach + back,
				TalonFormationMath.SALVO_MELEE_MARGIN)
		if on_blade:
			return on_blade
		if fire_in_facing_direction:
			return null
	_facing_direction_target.position = global_position + facing_dir * reach
	return _facing_direction_target


func _salvo_melee_reach() -> float:
	var grow_ratio: float = attack_range / _base_attack_range if _base_attack_range > 0.0 else 1.0
	return TalonFormationMath.SALVO_MELEE_REACH * maxf(0.25, grow_ratio * aoe_radius_multiplier * _enchant_aoe_mult())


func _salvo_melee_contact_active() -> bool:
	return melee and fire_in_facing_direction and icon_sprite != null


func cancel_melee_swing() -> void:
	if not melee or icon_sprite == null:
		return
	if _is_mincika:
		if _mincika_rig != null and is_instance_valid(_mincika_rig):
			_mincika_rig.call("cancel")
		return
	if _melee_swing_tween and _melee_swing_tween.is_valid():
		_melee_swing_tween.kill()
		icon_sprite.position = Vector2.ZERO
		icon_sprite.scale = _icon_base_scale
	_melee_swing_tween = null


func _get_target_enemy() -> Node2D:
	if is_instance_valid(enchant_behavior):
		var picked: Node2D = enchant_behavior.pick_target()
		if is_instance_valid(picked):
			return picked
	var priority: Node2D = WeaponTargetPriorityScript.nearest_priority_target(get_tree(), _attack_origin(), attack_range,
			func(e: Node) -> bool: return _can_target(e))
	if priority != null:
		if target_prefer_unfrozen:
			_claimed_frost_target = priority
		return priority
	if target_highest_health:
		return _get_highest_health_enemy()
	if target_prefer_unfrozen:
		return _get_nearest_unfrozen_enemy()
	return _get_nearest_enemy()


const PREFER_UNFROZEN_MAX_EXTRA_DIST := 80.0

func _get_sibling_frost_targets() -> Array:
	var claimed: Array = []
	var owner_char: Node = get_parent()
	if not owner_char:
		return claimed
	for w in owner_char.get_children():
		if w == self or not (w is Node) or not w.has_method("get_claimed_frost_target"):
			continue
		var t = w.get_claimed_frost_target()
		if t:
			claimed.append(t)
	return claimed


func get_claimed_frost_target() -> Node2D:
	return _claimed_frost_target if target_prefer_unfrozen else null


func _get_nearest_unfrozen_enemy() -> Node2D:
	var enemies: Array = EnemyQueryScript.candidates(get_tree(), _attack_origin(), attack_range + 1.0 if attack_range > 0.0 else INF)
	if enemies.is_empty():
		_claimed_frost_target = null
		return null
	var origin: Vector2 = _attack_origin()
	var claimed_by_siblings: Array = _get_sibling_frost_targets()
	var nearest: Node2D = null
	var nearest_dist := INF
	var nearest_unfrozen: Node2D = null
	var nearest_unfrozen_dist := INF
	var nearest_unfrozen_unclaimed: Node2D = null
	var nearest_unfrozen_unclaimed_dist := INF
	for e in enemies:
		if not is_instance_valid(e):
			continue
		if e.get("is_dead") == true:
			continue
		if not _can_target(e):
			continue
		var d := origin.distance_to(e.global_position)
		if d < nearest_dist:
			nearest_dist = d
			nearest = e
		if e.get("is_frozen") != true:
			if d < nearest_unfrozen_dist:
				nearest_unfrozen_dist = d
				nearest_unfrozen = e
			var is_claimed_by_sibling: bool = e.get("is_boss") != true and claimed_by_siblings.has(e)
			if not is_claimed_by_sibling and d < nearest_unfrozen_unclaimed_dist:
				nearest_unfrozen_unclaimed_dist = d
				nearest_unfrozen_unclaimed = e
	if nearest == null:
		_claimed_frost_target = null
		return null
	if attack_range > 0.0 and nearest_dist > attack_range:
		_claimed_frost_target = null
		return null
	var result: Node2D
	if nearest_unfrozen_unclaimed and (nearest.get("is_frozen") != true or nearest_unfrozen_unclaimed_dist <= nearest_dist + PREFER_UNFROZEN_MAX_EXTRA_DIST) \
			and (attack_range <= 0.0 or nearest_unfrozen_unclaimed_dist <= attack_range):
		result = nearest_unfrozen_unclaimed
	elif nearest.get("is_frozen") != true:
		result = nearest
	elif nearest_unfrozen and nearest_unfrozen_dist <= nearest_dist + PREFER_UNFROZEN_MAX_EXTRA_DIST \
			and (attack_range <= 0.0 or nearest_unfrozen_dist <= attack_range):
		result = nearest_unfrozen
	else:
		result = nearest
	var final_target: Node2D = _pick_random_nearby_unfrozen(result, claimed_by_siblings)
	_claimed_frost_target = final_target
	return final_target


func _pick_random_nearby_unfrozen(preferred: Node2D, claimed_by_siblings: Array) -> Node2D:
	if not is_instance_valid(preferred) or preferred.get("is_frozen") == true:
		return preferred
	var pool: Array = [preferred]
	for e in EnemyQueryScript.candidates(get_tree(), preferred.global_position, PREFER_UNFROZEN_MAX_EXTRA_DIST + 1.0):
		if e == preferred or not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if not _can_target(e):
			continue
		if e.get("is_frozen") == true:
			continue
		if e.get("is_boss") != true and claimed_by_siblings.has(e):
			continue
		if preferred.global_position.distance_to(e.global_position) <= PREFER_UNFROZEN_MAX_EXTRA_DIST:
			pool.append(e)
	return pool[randi() % pool.size()]


func _get_highest_health_enemy() -> Node2D:
	var enemies: Array = EnemyQueryScript.candidates(get_tree(), _attack_origin(), attack_range + 1.0 if attack_range > 0.0 else INF)
	if enemies.is_empty():
		return null
	return TuftufTargetingScript.pick(enemies, _attack_origin(), attack_range, func(e: Node) -> bool: return _can_target(e))


func _process_continuous_beam(delta: float) -> void:
	var facing: bool = _beam_facing_mode()
	var target: Node2D = _make_facing_direction_target() if facing else _get_target_enemy()
	if not target or not is_instance_valid(target):
		_end_beam(true)
		return
	var rate_ratio: float = _effective_fire_wait() / _base_fire_rate if _base_fire_rate > 0.0 else 1.0
	if _player_flag("elara_double_fire_active"):
		rate_ratio *= 0.5
	var effective_tick_interval: float = max(0.05, beam_tick_interval * rate_ratio)
	_beam_interval = effective_tick_interval
	if target != _beam_target and _beam_fx and is_instance_valid(_beam_fx) and _beam_fx.has_method("retarget") and not _beam_fx.get("_releasing"):
		_beam_target = target
		_beam_tick_timer = effective_tick_interval
	elif target != _beam_target:
		var launch: bool = not (_beam_fx and is_instance_valid(_beam_fx)) and Time.get_ticks_msec() - _beam_last_end_msec > BEAM_RELAUNCH_MSEC
		_end_beam()
		_beam_target = target
		_beam_tick_timer = effective_tick_interval
		if beam_scene:
			var origin_node: Node2D = muzzle if muzzle else (icon_sprite if icon_sprite else self)
			_ensure_beam_tip()
			_update_beam_reach(target, origin_node, facing)
			_beam_fx = beam_scene.instantiate()
			_pembe_tint(_beam_fx)
			get_tree().current_scene.add_child(_beam_fx)
			if _beam_fx.has_method("setup"):
				_beam_fx.setup(origin_node, _beam_tip)
			if _beam_fx.has_method("set_launch"):
				_beam_fx.set_launch(launch)
			if _beam_fx.has_method("play_strike_sfx"):
				_beam_fx.play_strike_sfx(_beam_end, get_instance_id())
			_update_beam_reach(target, origin_node, facing)
			if NetworkManager.net_active(self):
				var start_data: Dictionary = _beam_net_data(origin_node)
				if beam_net_kind == "beam":
					start_data["beam_type"] = "lightning"
				else:
					start_data["ln"] = launch
				NetworkManager.send_player_vfx(_vfx_peer(), beam_net_kind + "_start", _beam_net_end(target), _beam_mirror_tag(start_data))
	var origin_now: Node2D = muzzle if muzzle else (icon_sprite if icon_sprite else self)
	_update_beam_reach(target, origin_now, facing)
	if NetworkManager.net_active(self) and not NetworkManager.should_throttle("%s_%d_%d" % [beam_net_kind, _vfx_peer(),
			get_instance_id() if has_meta("mirror_src") else 0], 0.05):
		NetworkManager.send_player_vfx(_vfx_peer(), beam_net_kind + "_update", _beam_net_end(target),
				_beam_mirror_tag(_beam_net_data(origin_now)))
	_beam_tick_timer -= delta
	if _beam_tick_timer <= 0.0:
		_beam_tick_timer += effective_tick_interval
		var hit_positions: Array = []
		if _beam_hit != null and is_instance_valid(_beam_hit) and _beam_hit.get("is_dead") != true:
			hit_positions.append(EnemyAim.point(_beam_hit))
			_deal_beam_tick(_beam_hit)
		for e in _beam_extra_targets:
			if is_instance_valid(e) and e.get("is_dead") != true:
				hit_positions.append(EnemyAim.point(e as Node2D))
				_deal_beam_tick(e, true)
		if not hit_positions.is_empty() and _beam_fx and is_instance_valid(_beam_fx) and _beam_fx.has_method("play_tick"):
			_beam_fx.play_tick(hit_positions)
			if NetworkManager.net_active(self):
				NetworkManager.send_player_vfx(_vfx_peer(), beam_net_kind + "_hit", hit_positions[0], _beam_mirror_tag({"ps": hit_positions}))


func _update_beam_reach(target: Node2D, origin_node: Node2D, facing: bool = false) -> void:
	_beam_extra_targets.clear()
	_beam_hit = null
	var ench: Node = enchant_behavior if is_instance_valid(enchant_behavior) else null
	var pierce: bool = ench != null and ench.flag("beam_pierce")
	var a: Vector2 = origin_node.global_position
	var has_target: bool = is_instance_valid(target)
	var aim: Vector2 = EnemyAim.point(target) if has_target else a
	var to_target: Vector2 = aim - a
	var dir: Vector2 = _icon_facing_dir() if facing else (_shot_base_dir(target, a) if has_target else Vector2.RIGHT)
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT
	var locked: bool = not facing and (not has_target or to_target == Vector2.ZERO or absf(dir.angle_to(to_target)) < 0.001)
	if locked and has_target:
		_beam_hit = target
	if pierce and (has_target or facing):
		var owner_node: Node2D = get_parent() as Node2D
		var center: Vector2 = owner_node.global_position if owner_node != null else a
		var edge: Vector2 = ProjectileRangeScript.vision_edge_along(a, dir, center, get_tree())
		var reach: float = a.distance_to(edge)
		if locked:
			reach = maxf(reach, a.distance_to(aim) + 12.0)
		_beam_end = a + dir * reach
		var line: Array = _collect_pierce_targets(a, _beam_end, _beam_hit)
		if _beam_hit == null and not line.is_empty():
			line.sort_custom(func(x: Node, y: Node) -> bool:
				return a.distance_squared_to((x as Node2D).global_position) < a.distance_squared_to((y as Node2D).global_position))
			_beam_hit = line.pop_front() as Node2D
		_beam_extra_targets = line
	elif locked and has_target:
		_beam_end = aim
	else:
		var reach_len: float = attack_range if attack_range > 0.0 else maxf(to_target.length() if not facing else 400.0, 1.0)
		var far: Vector2 = a + dir * reach_len
		var hits: Array = _beam_ray_hits(a, far, BEAM_HIT_RADIUS)
		if hits.is_empty():
			_beam_end = far
		else:
			_beam_hit = hits[0] as Node2D
			_beam_end = a + dir * clampf((EnemyAim.point(_beam_hit) - a).dot(dir), 0.0, reach_len)
	if _beam_tip != null and is_instance_valid(_beam_tip):
		_beam_tip.global_position = _beam_end
	if _beam_fx and is_instance_valid(_beam_fx):
		if _beam_fx.has_method("set_end"):
			_beam_fx.set_end(_beam_end, pierce)
		if _beam_fx.has_method("set_glow"):
			_beam_fx.set_glow(ench.beam_glow(_beam_hit) if ench != null else 0.0)
		if _beam_fx.has_method("set_hit"):
			var touching: bool = _beam_hit != null and is_instance_valid(_beam_hit)
			_beam_fx.set_hit(touching, EnemyAim.point(_beam_hit as Node2D) if touching else null)


func _beam_facing_mode() -> bool:
	return (fire_in_facing_direction or _rim_spin) and icon_sprite != null


func _ensure_beam_tip() -> void:
	if _beam_tip != null and is_instance_valid(_beam_tip):
		return
	_beam_tip = Node2D.new()
	_beam_tip.name = "BeamTip"
	get_tree().current_scene.add_child(_beam_tip)
	_beam_tip.global_position = _beam_end


func _beam_ray_hits(a: Vector2, b: Vector2, radius: float) -> Array:
	var out: Array = []
	var half: float = a.distance_to(b) * 0.5
	for e in EnemyQueryScript.candidates(get_tree(), (a + b) * 0.5, half + radius + EnemyAim.MAX_LIFT):
		if not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("take_damage") or not _can_target(e):
			continue
		if EnemyAim.segment_distance(e as Node2D, a, b) <= radius:
			out.append(e)
	out.sort_custom(func(x: Node, y: Node) -> bool:
		return a.distance_squared_to((x as Node2D).global_position) < a.distance_squared_to((y as Node2D).global_position))
	return out


func _collect_pierce_targets(a: Vector2, b: Vector2, primary: Node2D) -> Array:
	var out: Array = []
	var half: float = a.distance_to(b) * 0.5
	for e in EnemyQueryScript.candidates(get_tree(), (a + b) * 0.5, half + BEAM_PIERCE_RADIUS + EnemyAim.MAX_LIFT):
		if e == primary or not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("take_damage"):
			continue
		if not _can_target(e):
			continue
		if EnemyAim.segment_distance(e as Node2D, a, b) <= BEAM_PIERCE_RADIUS:
			out.append(e)
	return out


func _apply_beam_splash(center: Vector2, primary: Node2D, tick_damage: float, is_crit: bool, shield_pen: float) -> void:
	var picks: Array = []
	for e in EnemyQueryScript.candidates(get_tree(), center, RBEAM_SPLASH_RADIUS):
		if e == primary or not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("take_damage"):
			continue
		if _beam_extra_targets.has(e) or not _can_target(e):
			continue
		var d2: float = center.distance_squared_to((e as Node2D).global_position)
		if d2 <= RBEAM_SPLASH_RADIUS * RBEAM_SPLASH_RADIUS:
			picks.append([d2, e])
	picks.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	for i in range(mini(RBEAM_SPLASH_MAX, picks.size())):
		var e: Node = picks[i][1]
		BalanceLogScript.tag_weapon(self)
		CrowdGuardScript.strike(e, true, tick_damage * RBEAM_SPLASH_RATIO, is_crit, shield_pen)


func beam_targets() -> Array:
	var out: Array = []
	if _beam_hit != null and is_instance_valid(_beam_hit) and _beam_fx != null and is_instance_valid(_beam_fx):
		out.append(_beam_hit)
		for e in _beam_extra_targets:
			if is_instance_valid(e) and e.get("is_dead") != true:
				out.append(e)
	return out


func _beam_net_end(target: Node2D) -> Vector2:
	if _beam_tip != null and is_instance_valid(_beam_tip):
		return _beam_end
	if _beam_fx and is_instance_valid(_beam_fx) and _beam_fx.get("pierce") == true:
		return _beam_end
	return EnemyAim.point(target)


func _beam_net_data(origin_node: Node2D) -> Dictionary:
	var d: Dictionary = {"from_pos": origin_node.global_position}
	if beam_net_kind == "rbeam" and _beam_fx and is_instance_valid(_beam_fx):
		d["pi"] = _beam_fx.get("pierce") == true
		d["h"] = snappedf(float(_beam_fx.get("glow")), 0.05)
		d["ht"] = _beam_hit != null and is_instance_valid(_beam_hit)
		if d["pi"] and _beam_hit != null and is_instance_valid(_beam_hit):
			d["sp"] = EnemyAim.point(_beam_hit)
	return d


func _beam_mirror_tag(d: Dictionary) -> Dictionary:
	if has_meta("mirror_src"):
		d["mc"] = get_instance_id()
		var p: Node = get_parent()
		if p != null and p.has_method("get_weapon_net_slot"):
			d["ws"] = p.get_weapon_net_slot(self)
	return d


func _end_beam(soft: bool = false) -> void:
	if _beam_fx and is_instance_valid(_beam_fx):
		_beam_last_end_msec = Time.get_ticks_msec()
		if soft and _beam_fx.has_method("release"):
			_beam_fx.release()
		else:
			_beam_fx.queue_free()
	_beam_fx = null
	_beam_target = null
	_beam_hit = null
	_beam_extra_targets.clear()
	if _beam_tip != null and is_instance_valid(_beam_tip):
		_beam_tip.queue_free()
	_beam_tip = null
	_stop_beam_tremor()
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(_vfx_peer(), beam_net_kind + "_stop", Vector2.ZERO, _beam_mirror_tag({}))


var _beam_tremor_on: bool = false


func _apply_beam_tremor() -> void:
	if not icon_sprite or not _beam_fx or not is_instance_valid(_beam_fx):
		return
	if _punch_tween and _punch_tween.is_valid():
		return
	icon_sprite.position = WeaponJuice.tremor_offset(Time.get_ticks_msec() / 1000.0)
	_beam_tremor_on = true


var _ult_tremor_on: bool = false


func _apply_ult_tremor() -> void:
	if not icon_sprite:
		return
	var owner_char: Node = get_parent()
	var on: bool = owner_char != null and owner_char.get("elara_double_fire_active") == true and owner_char.get("is_dead") != true and not melee
	if _punch_tween and _punch_tween.is_valid():
		return
	if on:
		icon_sprite.position = WeaponJuice.tremor_offset(Time.get_ticks_msec() / 1000.0 + float(get_index()) * 0.37)
		_ult_tremor_on = true
	elif _ult_tremor_on:
		icon_sprite.position = Vector2.ZERO
		_ult_tremor_on = false


func _stop_beam_tremor() -> void:
	if _beam_tremor_on and icon_sprite:
		icon_sprite.position = Vector2.ZERO
	_beam_tremor_on = false


func _attach_shadow_under_owner() -> void:
	if not (shadow_sprite and is_instance_valid(shadow_sprite)) or shadow_sprite.get_parent() != null:
		return
	var shadow_host: Node = get_parent()
	var foot_shadow: Node = shadow_host.get_node_or_null("Shadow") if shadow_host != null else null
	if foot_shadow != null:
		shadow_host.add_child(shadow_sprite)
		shadow_host.move_child(shadow_sprite, foot_shadow.get_index() + 1)
		shadow_sprite.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	else:
		add_child(shadow_sprite)
		move_child(shadow_sprite, 0)
	shadow_sprite.queue_redraw()


func _exit_tree() -> void:
	if continuous_beam:
		_end_beam()
	if _wf_back != null and is_instance_valid(_wf_back):
		_wf_back.queue_free()
	_wf_back = null
	if shadow_sprite and is_instance_valid(shadow_sprite) and shadow_sprite.get_parent() != self:
		if shadow_sprite.get_parent() == null:
			shadow_sprite.free()
		else:
			shadow_sprite.queue_free()


const BEAM_TICK_DAMAGE_RATIO := 0.33

func _deal_beam_tick(target: Node2D, is_pierce: bool = false) -> void:
	if not target.has_method("take_damage"):
		return
	var hit_pos: Vector2 = target.global_position
	var final_damage: float = damage * beam_tick_ratio * rage_multiplier
	final_damage *= 1.0 if is_pierce else _take_surge_mult()
	final_damage *= 1.0 + _player_stat("talon_damage_bonus")
	final_damage *= 1.0 - maxf(_player_stat("talon_salvo_damage_penalty"), _rim_spin_penalty)
	var first_hit: bool = _item_first_hit(target)
	var is_crit: bool = first_hit or randf() < crit_chance + _passive_crit_bonus()
	if is_crit:
		final_damage *= crit_damage + _player_stat("item_crit_damage_bonus")
		if icon_sprite and not is_pierce and not fire_in_facing_direction:
			WeaponCritAnim.play_ranged(self, icon_sprite, _crit_key(), (target.global_position - global_position), Vector2.ZERO,
				_icon_base_scale, recoil_distance)
			if NetworkManager.net_active(self):
				_broadcast_weapon_fire_anim(target.global_position - global_position, Vector2.ZERO, 0.0, {"crit": true})
	var shield_pen: float = weapon_shield_pen_bonus
	if _player_flag("elara_double_fire_active"):
		final_damage *= ELARA_DOUBLE_FIRE_DAMAGE_MULT
	final_damage += _player_stat("item_flat_hit_damage") + _item_hit_bonus(target, first_hit)
	final_damage *= 1.0 + _player_stat("item_damage_mult_bonus") + _item_class_mult()
	if is_crit:
		_item_notify_crit(final_damage)
	shield_pen += _player_stat("shield_pen_percent")
	var ench: Node = enchant_behavior if is_instance_valid(enchant_behavior) else null
	if ench:
		final_damage = ench.modify_damage(final_damage * (1.0 + GameManager.enchant_damage_percent), target)
		shield_pen += ench.extra_shield_pen()
	shield_pen = cap_shield_pen(shield_pen, always_true_damage)
	BalanceLogScript.tag_weapon(self)
	target.take_damage(final_damage, is_crit, shield_pen)
	if not is_pierce and _beam_fx and is_instance_valid(_beam_fx) and _beam_fx.has_method("play_tick_sfx"):
		var snd: Dictionary = _beam_fx.play_tick_sfx(hit_pos, is_crit, _beam_interval)
		if NetworkManager.net_active(self):
			NetworkManager.send_player_vfx(_vfx_peer(), "beam_hit", hit_pos, _beam_mirror_tag(snd))
	if ench and is_instance_valid(target):
		ench.on_beam_tick(target, final_damage)
	var _shaman_burn_applied: bool = false
	if target.has_method("try_shaman_weapon_burn"):
		_shaman_burn_applied = target.try_shaman_weapon_burn()
	var jumps: int = chain_jump_count + (ench.chain_bonus() if ench else 0)
	var chain_pct: float = ench.chain_pct(chain_damage_percent) if ench else chain_damage_percent
	if jumps > 0 and not is_pierce and is_instance_valid(target):
		_apply_chain_jumps(target, final_damage * chain_pct, is_crit, shield_pen, _shaman_burn_applied, jumps)
	if not is_pierce and beam_net_kind == "rbeam":
		_apply_beam_splash(hit_pos, target, final_damage, is_crit, shield_pen)
	if not is_pierce:
		fired.emit((target.global_position - global_position).normalized())
	_apply_item_slow_on_hit(target)
	_evo_on_hit(target, final_damage, (target.global_position - global_position).normalized())


func _apply_chain_jumps(primary: Node2D, chain_damage: float, is_crit: bool, shield_pen: float, shaman_burn_applied: bool = false, jumps: int = -1) -> void:
	if jumps < 0:
		jumps = chain_jump_count
	var ench: Node = enchant_behavior if is_instance_valid(enchant_behavior) else null
	var jump_range: float = CHAIN_JUMP_RANGE * (ench.chain_range_mult() if ench else 1.0)
	var candidates: Array = []
	for e in EnemyQueryScript.candidates(get_tree(), primary.global_position, jump_range + 1.0):
		if e == primary or not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if not e.has_method("take_damage"):
			continue
		if not _can_target(e):
			continue
		if primary.global_position.distance_to(e.global_position) > jump_range:
			continue
		candidates.append(e)
	candidates.sort_custom(func(a, b):
		return primary.global_position.distance_to(a.global_position) < primary.global_position.distance_to(b.global_position))
	var n: int = min(jumps, candidates.size())
	var chain_from: Node2D = primary
	for i in range(n):
		var chain_to: Node2D = candidates[i]
		BalanceLogScript.tag_weapon(self)
		chain_to.take_damage(chain_damage, is_crit, shield_pen, true)
		if not shaman_burn_applied and chain_to.has_method("try_shaman_weapon_burn"):
			shaman_burn_applied = chain_to.try_shaman_weapon_burn()
		_spawn_chain_lightning_fx(chain_from, chain_to)
		if ench:
			ench.on_hit(chain_to, chain_damage, false, null)
		chain_from = chain_to
	if ench:
		ench.on_chain(primary, candidates.slice(0, n), chain_damage)


func _spawn_chain_lightning_fx(from_node: Node2D, to_node: Node2D) -> void:
	if not FxLightningChainScene or not is_instance_valid(from_node) or not is_instance_valid(to_node):
		return
	var fx: Node2D = FxLightningChainScene.instantiate() as Node2D
	_pembe_tint(fx)
	get_tree().current_scene.add_child(fx)
	if fx.has_method("setup"):
		fx.setup(from_node, to_node)
	if NetworkManager.net_active(self) and not NetworkManager.should_throttle("chain_%d" % _vfx_peer(), 0.05):
		NetworkManager.send_player_vfx(_vfx_peer(), "chain_lightning", EnemyAim.point(to_node), {
			"from_pos": EnemyAim.point(from_node),
		})


func _apply_item_slow_on_hit(target: Node2D) -> void:
	var slow_percent: float = _player_stat("item_enemy_slow_percent")
	if slow_percent > 0.0 and is_instance_valid(target) and target.has_method("apply_slow"):
		target.apply_slow(slow_percent, 5.0)


func _evo_on_hit(target: Node2D, dmg: float, dir: Vector2) -> void:
	var owner_p: Node = get_parent()
	if owner_p and owner_p.has_method("evo_weapon_hit") and is_instance_valid(target):
		owner_p.evo_weapon_hit(self, target, dmg, dir)


func evo_on_projectile_hit(body: Node, dmg: float, dir: Vector2) -> void:
	if body is Node2D:
		_evo_on_hit(body as Node2D, dmg, dir)


func _fire_at(target: Node2D) -> void:
	if _owner_hidden_in_brush(get_parent()):
		return
	var _shaman_burn_applied: bool = false

	if draw_before_fire and held_arrow:
		held_arrow.visible = false

	var ench: Node = enchant_behavior if is_instance_valid(enchant_behavior) else null
	if ench:
		ench.on_fire(target, _enchant_extra_shot)
		if ench.replaces_shot():
			return
	var final_damage: float = damage * rage_multiplier
	final_damage *= 1.0 + _player_stat("talon_damage_bonus")
	final_damage *= 1.0 - maxf(_player_stat("talon_salvo_damage_penalty"), _rim_spin_penalty)
	var first_hit: bool = _item_first_hit(target)
	var is_crit: bool = first_hit or randf() < crit_chance + _passive_crit_bonus() + (ench.crit_bonus(target) if ench else 0.0)
	if is_crit:
		final_damage *= crit_damage + (ench.crit_damage_bonus(target) if ench else 0.0) + _player_stat("item_crit_damage_bonus")
	final_damage *= _shot_damage_mult * (1.0 + GameManager.enchant_damage_percent)
	var surge_mult: float = _take_surge_mult()
	_surge_shot = surge_mult > 1.0
	final_damage *= surge_mult
	if ench:
		final_damage = ench.modify_damage(final_damage, target)
	var direction: Vector2 = _shot_base_dir(target)
	_last_shot_dir = direction
	if _shot_angle_offset != 0.0:
		direction = direction.rotated(_shot_angle_offset)
	var target_pos_at_attack: Vector2 = target.global_position
	_aim_lift = EnemyAim.lift(target)
	var aim_pos: Vector2 = EnemyAim.point(target)
	var melee_at_position: Vector2 = aim_pos
	if melee and melee_lunge_range_ratio > 0.0:
		melee_at_position = global_position + direction * (attack_range * melee_lunge_range_ratio)
	var melee_effect_hold: float = 0.0
	var fire_extra: Dictionary = {}
	if is_crit:
		fire_extra["crit"] = true
	var salvo_contact: bool = _salvo_melee_contact_active()
	if salvo_contact:
		pass
	elif melee and (_is_uzunkilic or _is_katana):
		_start_sword_swing(direction, aim_pos, is_crit, target)
	elif melee and _is_dagger:
		_start_dagger_stab(direction, aim_pos, is_crit)
	elif melee and _is_topuz:
		_start_topuz_slam((target_pos_at_attack - global_position).normalized(), target_pos_at_attack, is_crit)
	elif melee and _is_pence:
		_start_tirpan_reap(direction, aim_pos, is_crit)
	elif melee and _is_mizrak:
		_start_mizrak_thrust(direction, target_pos_at_attack, is_crit)
	elif melee and _is_mincika:
		_start_mincika(direction, aim_pos)
	elif melee and _is_kalkan:
		_start_kalkan_bash(direction, target_pos_at_attack, is_crit)
	elif melee:
		var fx_speed: float = _melee_effect_speed_scale()
		var slash_fx_node: Node2D = _spawn_slash_fx(direction, melee_at_position, fx_speed)
		var hit_fx_node: Node2D = _spawn_melee_hit_fx(direction, aim_pos, fx_speed)
		if NetworkManager.net_active(self):
			var s_key: String = String(get_meta("shop_key", "dagger"))
			NetworkManager.broadcast_weapon_attack.rpc(global_position, aim_pos, s_key, "melee")
		melee_effect_hold = max(
			_fx_playback_duration(slash_fx_node, fx_speed),
			_fx_playback_duration(hit_fx_node, fx_speed))
		_do_melee_swing(direction, melee_at_position, melee_effect_hold, is_crit)
		if NetworkManager.net_active(self):
			_broadcast_weapon_fire_anim(direction, melee_at_position, melee_effect_hold, fire_extra)
	else:
		_do_recoil(direction, is_crit)
		_spawn_muzzle_flash(direction)
		if max_ammo > 0:
			GunReloadFx.on_shot(icon_sprite, _mag_key, direction, get_parent() as Node2D)
		if NetworkManager.net_active(self):
			_broadcast_weapon_fire_anim(direction, Vector2.ZERO, 0.0, fire_extra)

	var shield_pen: float = weapon_shield_pen_bonus

	if always_true_damage:
		shield_pen = 1.0

	if _player_flag("elara_double_fire_active"):
		final_damage *= ELARA_DOUBLE_FIRE_DAMAGE_MULT

	final_damage += (_player_stat("item_flat_hit_damage") + _item_hit_bonus(target, first_hit)) * flat_hit_share
	final_damage *= 1.0 + _player_stat("item_damage_mult_bonus") + _item_class_mult()
	if is_crit:
		_item_notify_crit(final_damage)
	shield_pen += _player_stat("shield_pen_percent")
	if ench:
		shield_pen += ench.extra_shield_pen()
	shield_pen = cap_shield_pen(shield_pen, always_true_damage)

	if melee:
		if salvo_contact:
			if _is_pence and target.has_method("take_damage"):
				_play_hit_sound()
			_melee_strike(target, target.global_position, target.has_method("take_damage"), final_damage, is_crit, shield_pen)
		elif _is_uzunkilic or _is_katana:
			get_tree().create_timer(_sword_contact_delay(), false).timeout.connect(
				_sword_contact.bind(target, target_pos_at_attack, target.has_method("take_damage"), final_damage, is_crit, shield_pen, direction))
		elif _is_dagger:
			var d_speed: float = _melee_effect_speed_scale()
			get_tree().create_timer(DaggerStabMath.contact_delay(0, d_speed), false).timeout.connect(
				_dagger_contact.bind(target, target_pos_at_attack, target.has_method("take_damage"), final_damage, is_crit, shield_pen,
					DaggerStabMath.segment_gap(d_speed)))
		elif _is_topuz:
			get_tree().create_timer(TopuzSlamMath.contact_delay(_melee_effect_speed_scale()), false).timeout.connect(
				_topuz_contact.bind(target, target_pos_at_attack, target.has_method("take_damage"), final_damage, is_crit, shield_pen, direction))
		elif _is_pence:
			var p_speed: float = _melee_effect_speed_scale()
			get_tree().create_timer(TirpanReapMath.contact_delay(0, p_speed), false).timeout.connect(
				_pence_contact.bind(target, target_pos_at_attack, target.has_method("take_damage"), final_damage, is_crit, shield_pen,
					TirpanReapMath.segment_gap(p_speed), direction))
		elif _is_mizrak:
			var m_speed: float = _melee_effect_speed_scale()
			var m_plan: Dictionary = _mizrak_plan
			var m_delay: float = MizrakThrustMath.throw_contact_delay(m_plan, m_speed) if bool(m_plan.get("throw", false)) \
				else MizrakThrustMath.contact_delay(m_speed)
			get_tree().create_timer(m_delay, false).timeout.connect(
				_mizrak_contact.bind(target, target_pos_at_attack, target.has_method("take_damage"), final_damage, is_crit, shield_pen,
					direction, m_plan, m_speed))
		elif _is_mincika:
			_mincika_contacts(target, final_damage, is_crit, shield_pen, direction)
		elif _is_kalkan:
			get_tree().create_timer(KalkanBashMath.contact_delay(_melee_effect_speed_scale()), false).timeout.connect(
				_kalkan_contact.bind(target, target_pos_at_attack, target.has_method("take_damage"), final_damage, is_crit, shield_pen,
					direction, _kalkan_plan))
		else:
			_melee_strike(target, target.global_position, target.has_method("take_damage"), final_damage, is_crit, shield_pen)
		fired.emit(direction)
		if not _is_kalkan and (not salvo_contact or target.has_method("take_damage")):
			_play_attack_sound()
		if ench:
			ench.after_fire(target, _enchant_extra_shot)
		return

	if hitscan:
		if target.has_method("take_damage"):
			BalanceLogScript.tag_weapon(self)
			target.take_damage(final_damage, is_crit, shield_pen)
			_apply_knockback(target)
			_apply_item_slow_on_hit(target)
			_evo_on_hit(target, final_damage, direction)
			if target.has_method("try_shaman_weapon_burn"):
				_shaman_burn_applied = target.try_shaman_weapon_burn()
		if impact_scene:
			var fx = impact_scene.instantiate()
			_pembe_tint(fx)
			get_tree().current_scene.add_child(fx)
			if fx.has_method("setup"):
				var origin_node: Node2D = muzzle if muzzle else (icon_sprite if icon_sprite else self)
				fx.setup(origin_node, target)
			else:
				fx.global_position = aim_pos
				if fx is Node2D:
					(fx as Node2D).scale *= WeaponHitFx.SCALE
				WeaponHitFx.apply(fx)
			if NetworkManager.net_active(self) and not NetworkManager.should_throttle("hitscan_%d" % _vfx_peer(), 0.08):
				NetworkManager.send_player_vfx(_vfx_peer(), "hitscan_impact", aim_pos, {
					"scene_path": impact_scene.resource_path,
					WeaponHitFx.NET_KEY: 1.0 if fx.has_method("setup") else WeaponHitFx.SCALE
				})
		fired.emit(direction)
		_play_attack_sound()
		return

	if not projectile_scene:
		return
	var proj = projectile_scene.instantiate()
	_pembe_tint(proj)
	get_tree().current_scene.add_child(proj)
	var spawn_pos: Vector2 = global_position + (ElaraFx.ECHO_OFFSET if _elara_echo_shot else Vector2.ZERO)
	if fire_from_barrel_tip and not _elara_echo_shot:
		spawn_pos = _barrel_tip_global()
		var to_t: Vector2 = aim_pos - spawn_pos
		if to_t.length() > 12.0:
			direction = to_t.normalized().rotated(_shot_angle_offset)
	proj.global_position = spawn_pos
	proj.direction = direction
	if "face_direction" in proj and proj.face_direction:
		proj.rotation = direction.angle() + ranged_projectile_rotation_offset
	if ranged_projectile_scale_mult != 1.0:
		proj.scale *= ranged_projectile_scale_mult
	var char_scale: Vector2 = Vector2.ONE
	var owner_char: Node = get_parent()
	if owner_char and owner_char is Node2D:
		char_scale = (owner_char as Node2D).scale
	proj.scale *= char_scale
	proj.damage = final_damage
	proj.is_crit = is_crit
	proj.shield_pen_percent = shield_pen
	_last_shot_damage = final_damage
	_last_shot_crit = is_crit
	_last_shot_shield_pen = shield_pen
	if "knockback_force" in proj:
		proj.knockback_force = _player_stat("knockback_force")
	if "source_weapon" in proj:
		proj.source_weapon = self
	if "slow_percent" in proj:
		proj.slow_percent = _player_stat("item_enemy_slow_percent")
	if not tier_dart_textures.is_empty() and proj.has_node("Bullet"):
		var idx: int = clamp(_current_tier - 1, 0, tier_dart_textures.size() - 1)
		proj.get_node("Bullet").texture = tier_dart_textures[idx]
	if poison_tick_damage > 0.0 and "poison_tick_damage" in proj:
		proj.poison_tick_damage = poison_tick_damage
		proj.poison_max_stacks = poison_max_stacks
		proj.poison_duration = poison_duration
	if pierce_count > 0 and "pierce_count" in proj:
		proj.pierce_count = pierce_count
		proj.pierce_damage_percent = pierce_damage_percent
	if mark_max_stacks > 0 and "mark_max_stacks" in proj:
		proj.mark_max_stacks = mark_max_stacks
	if chill_stacks_per_hit > 0 and "chill_stacks" in proj:
		proj.chill_stacks = chill_stacks_per_hit
	if burn_on_hit_tick_damage > 0.0 and "burn_on_hit_tick_damage" in proj:
		proj.burn_on_hit_tick_damage = burn_on_hit_tick_damage
	if "target_position" in proj:
		proj.target_position = target_pos_at_attack
		var aim_dir: Vector2 = (aim_pos - global_position).normalized()
		if _shot_follows_icon() and not _last_shot_dir.is_equal_approx(aim_dir):
			proj.target_position = global_position + (target_pos_at_attack - global_position).rotated(aim_dir.angle_to(_last_shot_dir))
	if splash_radius_mult != 1.0 and "splash_radius" in proj:
		proj.splash_radius *= splash_radius_mult
	if projectile_speed_mult != 1.0 and "speed" in proj:
		proj.speed *= projectile_speed_mult
	if single_active_projectile:
		if "speed" in proj:
			proj.speed *= BOOMERANG_BASE_SPEED_MULT * boomerang_haste()
		_projectiles_in_flight += 1
		_last_throw_msec = Time.get_ticks_msec()
		if max_active_projectiles > 1:
			get_tree().create_timer(THROW_ICON_BACK, false).timeout.connect(_show_thrown_icon_if_free)
		if "return_callback_target" in proj:
			proj.return_callback_target = self
		if "player_node" in proj:
			proj.player_node = get_parent()
		if "return_anchor" in proj:
			proj.return_anchor = self
		if icon_sprite:
			if is_crit and WeaponCritAnim.kind_of(_crit_key()) == "throw":
				get_tree().create_timer(WeaponCritAnim.THROW_DURATION, false).timeout.connect(_hide_icon_if_still_flying)
			else:
				icon_sprite.visible = false
				_broadcast_weapon_icon_visibility(false)
	if hide_icon_while_projectile_flying:
		_flying_projectile_count += 1
		if icon_sprite:
			if is_crit and WeaponCritAnim.kind_of(_crit_key()) == "throw":
				get_tree().create_timer(WeaponCritAnim.THROW_DURATION, false).timeout.connect(_hide_icon_if_still_flying)
			else:
				icon_sprite.visible = false
				_broadcast_weapon_icon_visibility(false)
		if "return_callback_target" in proj:
			proj.return_callback_target = self
	var look: Dictionary = {}
	if ench:
		ench.configure_projectile(proj, target, _enchant_extra_shot)
		look = ench.projectile_look(proj)
		if not look.is_empty():
			EnchantFx.apply_projectile_look(proj, look)
	var elara_mode: int = ElaraFx.projectile_mode(self, _elara_echo_shot)
	if elara_mode > 0:
		look = look.duplicate()
		look["elara"] = elara_mode
		ElaraFx.style_projectile(proj, elara_mode)
	if _surge_shot and not _enchant_extra_shot:
		look = look.duplicate()
		look["surge"] = true
		BuyucuFxScript.style_surge_projectile(proj)
	if is_crit and "spin_speed_deg" in proj:
		proj.spin_speed_deg *= CRIT_SPIN_MULT
		look["spin_mult"] = CRIT_SPIN_MULT
	if NetworkManager.net_active(self):
		var scene_path: String = projectile_scene.resource_path
		var proj_speed: float = proj.get("speed") if "speed" in proj else 0.0
		var proj_scale: Vector2 = proj.scale
		var target_pt: Vector2 = proj.get("target_position") if "target_position" in proj else Vector2.ZERO
		NetworkManager.broadcast_projectile.rpc(scene_path, spawn_pos, direction, proj_speed, proj_scale, target_pt, multiplayer.get_unique_id(), _net_look(look))
	fired.emit(direction)
	_play_attack_sound()
	if draw_before_fire and not _enchant_extra_shot:
		_start_draw_cycle()
	if ench:
		ench.after_fire(target, _enchant_extra_shot)


var melee_slash_fx_scene: String = ""
var melee_slash_fx_offset: float = 95.0
var melee_slash_fx_above_offset: float = 0.0
var melee_slash_fx_rotation_offset: float = 0.0
var melee_slash_fx_fixed_rotation: bool = false
var melee_slash_fx_mirror: bool = false

var melee_lunge_range_ratio: float = 0.0


func _melee_strike(target: Node2D, center: Vector2, real_hit: bool, final_damage: float, is_crit: bool, shield_pen: float, seg_gap: float = -1.0) -> void:
	if not is_inside_tree():
		return
	var ench: Node = enchant_behavior if is_instance_valid(enchant_behavior) else null
	var _shaman_burn_applied: bool = false
	if target != null and target.has_method("take_damage"):
		_apply_knockback(target)
		_deal_melee_damage(target, final_damage, is_crit, shield_pen, seg_gap)
		_apply_item_slow_on_hit(target)
		_evo_on_hit(target, final_damage, (target.global_position - global_position).normalized())
		if bleed_max_stacks > 0 and target.has_method("apply_bleed"):
			target.apply_bleed(bleed_tick_damage_per_stack, bleed_stacks_per_hit, bleed_max_stacks)
		if lifesteal_percent > 0.0:
			_apply_weapon_lifesteal(final_damage)
		if target.has_method("try_shaman_weapon_burn"):
			_shaman_burn_applied = target.try_shaman_weapon_burn()
		if ench:
			ench.on_hit(target, final_damage, true, null)
	var aoe_victims: Array = Enemy.get_enemies_near(get_tree(), center, melee_aoe_radius * aoe_radius_multiplier * _enchant_aoe_mult()) if real_hit else []
	for e in aoe_victims:
		if e == target:
			continue
		if e.has_method("take_damage"):
			BalanceLogScript.tag_weapon(self)
			e.take_damage(final_damage * melee_aoe_damage_percent, false, shield_pen, true)
			_apply_knockback(e)
			_apply_item_slow_on_hit(e)
			if bleed_max_stacks > 0 and e.has_method("apply_bleed"):
				e.apply_bleed(bleed_tick_damage_per_stack, bleed_stacks_per_hit, bleed_max_stacks)
			if not _shaman_burn_applied and e.has_method("try_shaman_weapon_burn"):
				_shaman_burn_applied = e.try_shaman_weapon_burn()
			if ench:
				ench.on_hit(e, final_damage * melee_aoe_damage_percent, false, null)


var _sword_side: float = 1.0
var _aim_lift: float = 0.0


func _hit_fx_point(target: Node2D, center: Vector2) -> Vector2:
	return EnemyAim.point(target) if target != null else center - Vector2(0.0, _aim_lift)


func _sword_size_mult() -> float:
	var grow_ratio: float = attack_range / _base_attack_range if _base_attack_range > 0.0 else 1.0
	return grow_ratio * aoe_radius_multiplier * _enchant_aoe_mult()


func _katana_aim(fallback: Vector2, ref: WeakRef) -> Vector2:
	var t: Node2D = ref.get_ref() as Node2D
	return EnemyAim.point(t) if t != null and t.is_inside_tree() else fallback


func _sword_contact_delay() -> float:
	var sp: float = _melee_effect_speed_scale()
	return KatanaSwing.contact_delay(sp) if _is_katana else SwordSwingMath.contact_delay(sp)


func _start_sword_swing(direction: Vector2, target_pos: Vector2, is_crit: bool = false, target: Node2D = null) -> void:
	if not icon_sprite or not is_inside_tree():
		return
	var size: float = _sword_size_mult()
	var owner_node: Node = get_parent()
	var owner_scale: float = (owner_node as Node2D).scale.x if owner_node is Node2D else 1.0
	var speed: float = _melee_effect_speed_scale()
	var hold: float = _melee_chain_hold(speed)
	if _melee_swing_tween and _melee_swing_tween.is_valid():
		_melee_swing_tween.kill()
	if _is_katana:
		_sword_side = -_sword_side
		_katana_plan = KatanaSwing.make_plan(direction, target_pos, _sword_side, size, owner_scale, is_crit)
		_melee_swing_tween = KatanaSwing.play(self, icon_sprite, _katana_plan, deg_to_rad(sprite_forward_angle_deg), Vector2.ZERO,
			deg_to_rad(melee_icon_rest_rotation_deg), speed, get_tree().current_scene, hold, false, _katana_aim.bind(weakref(target)))
	elif is_crit:
		var stab: Dictionary = SwordSwingMath.make_stab_plan(direction, target_pos, size, owner_scale)
		_melee_swing_tween = SwordSwingMath.play_stab(self, icon_sprite, stab, deg_to_rad(sprite_forward_angle_deg), Vector2.ZERO,
			deg_to_rad(melee_icon_rest_rotation_deg), speed, hold)
	else:
		_sword_side = -_sword_side
		var plan: Dictionary = SwordSwingMath.make_plan(direction, target_pos, _sword_side, size, owner_scale)
		_melee_swing_tween = SwordSwingMath.play(self, icon_sprite, plan, deg_to_rad(sprite_forward_angle_deg), Vector2.ZERO,
			deg_to_rad(melee_icon_rest_rotation_deg), speed, get_tree().current_scene, hold)
	if NetworkManager.net_active(self):
		var sword_extra: Dictionary = {"sword_side": _sword_side, "sword_size": size, "sword_speed": speed, "chain_hold": hold}
		if is_crit:
			sword_extra["crit"] = true
		_broadcast_weapon_fire_anim(direction, target_pos, 0.0, sword_extra)


func _sword_contact(target_v: Variant, center: Vector2, real_hit: bool, final_damage: float, is_crit: bool, shield_pen: float, direction: Vector2) -> void:
	if not is_inside_tree():
		return
	var owner_node: Node = get_parent()
	if owner_node and (owner_node.get("is_dead") == true or owner_node.get("is_downed") == true or _holstered(owner_node)):
		return
	var target: Node2D = null
	if is_instance_valid(target_v) and target_v is Node2D and (target_v as Node2D).get("is_dead") != true:
		target = target_v as Node2D
		center = target.global_position
	if real_hit:
		_spawn_melee_hit_fx(direction, _hit_fx_point(target, center), _melee_effect_speed_scale())
		if _is_katana and not is_crit and not _katana_plan.is_empty():
			KatanaSwing.spawn_mark(get_tree().current_scene, _hit_fx_point(target, center), _katana_plan)
		if _is_katana and is_crit:
			(load("res://scripts/camera_shake.gd") as GDScript).call("add_limited", "katana_crit", KATANA_CRIT_SHAKE, 0.2, center)
	var ench: Node = enchant_behavior if is_instance_valid(enchant_behavior) else null
	if ench:
		ench.on_revolution(center)
	_melee_strike(target, center, real_hit, final_damage, is_crit, shield_pen)


func _dagger_size_mult() -> float:
	var grow_ratio: float = attack_range / _base_attack_range if _base_attack_range > 0.0 else 1.0
	return grow_ratio * melee_slash_fx_scale_mult * aoe_radius_multiplier


func _start_dagger_stab(direction: Vector2, target_pos: Vector2, is_crit: bool = false) -> void:
	if not icon_sprite or not is_inside_tree():
		return
	var size: float = _dagger_size_mult()
	var owner_node: Node = get_parent()
	var owner_scale: float = (owner_node as Node2D).scale.x if owner_node is Node2D else 1.0
	var speed: float = _melee_effect_speed_scale()
	if _melee_swing_tween and _melee_swing_tween.is_valid():
		_melee_swing_tween.kill()
	var plan: Dictionary = DaggerStabMath.make_plan(direction, target_pos, size, owner_scale)
	var hold: float = _melee_chain_hold(speed)
	_melee_swing_tween = DaggerStabMath.play(self, icon_sprite, plan, deg_to_rad(sprite_forward_angle_deg), Vector2.ZERO,
		deg_to_rad(melee_icon_rest_rotation_deg), _icon_base_scale, speed, is_crit, get_tree().current_scene, hold)
	if NetworkManager.net_active(self):
		var d_extra: Dictionary = {"dagger_size": size, "dagger_speed": speed, "chain_hold": hold}
		if is_crit:
			d_extra["crit"] = true
		_broadcast_weapon_fire_anim(direction, target_pos, 0.0, d_extra)


func _dagger_contact(target_v: Variant, center: Vector2, real_hit: bool, final_damage: float, is_crit: bool, shield_pen: float, seg_gap: float) -> void:
	if not is_inside_tree():
		return
	var owner_node: Node = get_parent()
	if owner_node and (owner_node.get("is_dead") == true or owner_node.get("is_downed") == true or _holstered(owner_node)):
		return
	var target: Node2D = null
	if is_instance_valid(target_v) and target_v is Node2D and (target_v as Node2D).get("is_dead") != true:
		target = target_v as Node2D
		center = target.global_position
	_melee_strike(target, center, real_hit, final_damage, is_crit, shield_pen, seg_gap)


func _topuz_size_mult() -> float:
	return melee_slash_fx_scale_mult * aoe_radius_multiplier * _enchant_aoe_mult()


func _start_topuz_slam(direction: Vector2, target_pos: Vector2, is_crit: bool = false) -> void:
	if not icon_sprite or not is_inside_tree():
		return
	var size: float = _topuz_size_mult()
	var owner_node: Node = get_parent()
	var owner_scale: float = (owner_node as Node2D).scale.x if owner_node is Node2D else 1.0
	var speed: float = _melee_effect_speed_scale()
	if _melee_swing_tween and _melee_swing_tween.is_valid():
		_melee_swing_tween.kill()
	var plan: Dictionary = TopuzSlamMath.make_plan(direction, target_pos, size, owner_scale)
	var hold: float = _melee_chain_hold(speed)
	_melee_swing_tween = TopuzSlamMath.play(self, icon_sprite, plan, deg_to_rad(sprite_forward_angle_deg), Vector2.ZERO,
		deg_to_rad(melee_icon_rest_rotation_deg), _icon_base_scale, speed, is_crit, get_tree().current_scene, hold)
	if NetworkManager.net_active(self):
		var t_extra: Dictionary = {"topuz_size": size, "topuz_speed": speed, "chain_hold": hold}
		if is_crit:
			t_extra["crit"] = true
		_broadcast_weapon_fire_anim(direction, target_pos, 0.0, t_extra)


func _topuz_contact(target_v: Variant, center: Vector2, real_hit: bool, final_damage: float, is_crit: bool, shield_pen: float, direction: Vector2) -> void:
	if not is_inside_tree():
		return
	var owner_node: Node = get_parent()
	if owner_node and (owner_node.get("is_dead") == true or owner_node.get("is_downed") == true or _holstered(owner_node)):
		return
	var target: Node2D = null
	if is_instance_valid(target_v) and target_v is Node2D and (target_v as Node2D).get("is_dead") != true:
		target = target_v as Node2D
		center = target.global_position
	if real_hit and target != null:
		_spawn_melee_hit_fx(direction, center, _melee_effect_speed_scale())
	_melee_strike(target, center, real_hit, final_damage, is_crit, shield_pen)


func _pence_size_mult() -> float:
	return _dagger_size_mult()


func _start_tirpan_reap(direction: Vector2, target_pos: Vector2, is_crit: bool = false) -> void:
	if not icon_sprite or not is_inside_tree():
		return
	var size: float = _pence_size_mult()
	var owner_node: Node = get_parent()
	var owner_scale: float = (owner_node as Node2D).scale.x if owner_node is Node2D else 1.0
	var speed: float = _melee_effect_speed_scale()
	if _melee_swing_tween and _melee_swing_tween.is_valid():
		_melee_swing_tween.kill()
	var plan: Dictionary = TirpanReapMath.make_plan(direction, target_pos, size, owner_scale)
	var hold: float = _melee_chain_hold(speed)
	_melee_swing_tween = TirpanReapMath.play(self, icon_sprite, plan, deg_to_rad(sprite_forward_angle_deg), Vector2.ZERO,
		deg_to_rad(melee_icon_rest_rotation_deg), _icon_base_scale, speed, is_crit, get_tree().current_scene, hold)
	_icon_flipped = float(plan["side"]) < 0.0
	if NetworkManager.net_active(self):
		var p_extra: Dictionary = {"pence_size": size, "pence_speed": speed, "chain_hold": hold}
		if is_crit:
			p_extra["crit"] = true
		_broadcast_weapon_fire_anim(direction, target_pos, 0.0, p_extra)


func _pence_contact(target_v: Variant, center: Vector2, real_hit: bool, final_damage: float, is_crit: bool, shield_pen: float, seg_gap: float, direction: Vector2) -> void:
	if not is_inside_tree():
		return
	var owner_node: Node = get_parent()
	if owner_node and (owner_node.get("is_dead") == true or owner_node.get("is_downed") == true or _holstered(owner_node)):
		return
	var target: Node2D = null
	if is_instance_valid(target_v) and target_v is Node2D and (target_v as Node2D).get("is_dead") != true:
		target = target_v as Node2D
		center = target.global_position
	if real_hit and target != null:
		_spawn_melee_hit_fx(direction, _hit_fx_point(target, center), _melee_effect_speed_scale())
		_play_hit_sound()
	_melee_strike(target, center, real_hit, final_damage, is_crit, shield_pen, seg_gap)


var _mizrak_plan: Dictionary = {}


func _mizrak_size_mult() -> float:
	return _dagger_size_mult()


func _mizrak_throw_params() -> Dictionary:
	var ench: Node = enchant_behavior if is_instance_valid(enchant_behavior) else null
	if ench == null or not ench.has_method("wants_throw") or not bool(ench.wants_throw()):
		return {}
	var p: Dictionary = ench.throw_params()
	var owner_node: Node2D = get_parent() as Node2D
	p["from"] = owner_node.global_position if owner_node else global_position
	return p


func _start_mizrak_thrust(direction: Vector2, target_pos: Vector2, is_crit: bool = false) -> void:
	var size: float = _mizrak_size_mult()
	var owner_node: Node = get_parent()
	var owner_scale: float = (owner_node as Node2D).scale.x if owner_node is Node2D else 1.0
	var speed: float = _melee_effect_speed_scale()
	if owner_node is Node2D and (target_pos - (owner_node as Node2D).global_position).length() > 4.0:
		direction = (target_pos - (owner_node as Node2D).global_position).normalized()
	var plan: Dictionary = MizrakThrustMath.make_plan(direction, target_pos, size, owner_scale, _mizrak_throw_params())
	_mizrak_plan = plan
	if not icon_sprite or not is_inside_tree():
		return
	if _melee_swing_tween and _melee_swing_tween.is_valid():
		_melee_swing_tween.kill()
	var on_release: Callable = _mizrak_release.bind(plan) if bool(plan["throw"]) else Callable()
	var hold: float = _melee_chain_hold(speed)
	_melee_swing_tween = MizrakThrustMath.play(self, icon_sprite, EnemyAim.lifted_plan(plan, _aim_lift), deg_to_rad(sprite_forward_angle_deg), Vector2.ZERO,
		deg_to_rad(melee_icon_rest_rotation_deg), _icon_base_scale, speed, is_crit, get_tree().current_scene, on_release, hold)
	if NetworkManager.net_active(self):
		var m_extra: Dictionary = {"mizrak_size": size, "mizrak_speed": speed, "chain_hold": hold, "aim_lift": _aim_lift}
		if bool(plan["throw"]):
			m_extra["mizrak_travel"] = float(plan["travel"])
			m_extra["mizrak_fly"] = float(plan["fly_speed"])
		if is_crit:
			m_extra["crit"] = true
		_broadcast_weapon_fire_anim(plan["dir"], target_pos, 0.0, m_extra)


func _mizrak_release(plan: Dictionary) -> void:
	if not is_inside_tree():
		return
	var ench: Node = enchant_behavior if is_instance_valid(enchant_behavior) else null
	if ench and ench.has_method("release_cirit"):
		ench.release_cirit(MizrakThrustMath.release_point(plan), plan["dir"], float(plan["travel"]), float(plan["fly_speed"]), float(plan["k"]))
	MizrakThrustMath.schedule_hit_stars(self, plan, MizrakThrustMath.throw_victims(get_tree(), plan), 0.0, get_tree().current_scene, 1.0)


func _mizrak_contact(target_v: Variant, center: Vector2, real_hit: bool, final_damage: float, is_crit: bool, shield_pen: float,
		direction: Vector2, plan: Dictionary, speed: float, show_fx: bool = true) -> void:
	if not is_inside_tree() or not real_hit:
		return
	var owner_node: Node = get_parent()
	if owner_node and (owner_node.get("is_dead") == true or owner_node.get("is_downed") == true or _holstered(owner_node)):
		return
	var target: Node2D = null
	if is_instance_valid(target_v) and target_v is Node2D and (target_v as Node2D).get("is_dead") != true:
		target = target_v as Node2D
	if plan.is_empty():
		var o_scale: float = (owner_node as Node2D).scale.x if owner_node is Node2D else 1.0
		plan = MizrakThrustMath.make_plan(direction, center, _mizrak_size_mult(), o_scale)
	var is_throw: bool = bool(plan.get("throw", false))
	var victims: Array = MizrakThrustMath.line_victims(get_tree(), plan, target)
	if not victims.is_empty():
		_play_hit_sound()
	for v in victims:
		var delay: float = 0.0
		if v != target:
			if is_throw:
				delay = maxf(0.0, MizrakThrustMath.local_x(plan, (v as Node2D).global_position)) * float(plan["k"]) / float(plan["fly_speed"])
			else:
				delay = MizrakThrustMath.pass_delay(plan, (v as Node2D).global_position) / maxf(0.01, speed)
		if delay <= 0.001:
			_mizrak_hit_one(v, final_damage, is_crit, shield_pen, v == target, direction)
		else:
			get_tree().create_timer(delay, false).timeout.connect(_mizrak_hit_one.bind(v, final_damage, is_crit, shield_pen, false, direction))
	if not is_throw and show_fx:
		MizrakThrustMath.schedule_hit_stars(self, plan, victims, 0.0, get_tree().current_scene, speed)


func _mizrak_hit_one(e_v: Variant, amount: float, is_crit: bool, shield_pen: float, is_primary: bool, direction: Vector2) -> void:
	if not is_instance_valid(e_v) or not (e_v is Node2D) or not (e_v as Node).has_method("take_damage") or (e_v as Node).get("is_dead") == true:
		return
	var owner_node: Node = get_parent()
	if owner_node and _holstered(owner_node):
		return
	var e: Node2D = e_v as Node2D
	var ench: Node = enchant_behavior if is_instance_valid(enchant_behavior) else null
	if not is_primary and ench and ench.has_method("vuln_mult"):
		amount *= float(ench.vuln_mult(e))
	_apply_knockback(e)
	BalanceLogScript.tag_weapon(self)
	e.take_damage(amount, is_crit, shield_pen, not is_primary)
	_apply_item_slow_on_hit(e)
	if is_primary:
		_evo_on_hit(e, amount, direction)
		if e.has_method("try_shaman_weapon_burn"):
			e.try_shaman_weapon_burn()
	if ench:
		ench.on_hit(e, amount, is_primary, null)


var _mincika_rig: Node2D = null
var _mincika_plan: Dictionary = {}
var _mincika_combo: int = 0
var _mincika_last_msec: int = -100000
const MINCIKA_COMBO_RESET_MSEC := 3500


func _mincika_setup(owner_node: Node2D) -> void:
	_mincika_rig = MincikaRig.attach(self, icon_sprite, owner_node, Vector2.ZERO, _mincika_external)
	if _mincika_rig != null and not stand_mode:
		_mincika_rig.call("add_sound", false, _mincika_idle_level, is_on_dome_rim)


func _mincika_idle_level() -> int:
	var owner_node: Node2D = get_parent() as Node2D
	if owner_node == null or not owner_node.is_in_group("player") or _mincika_owner_out() or _owner_gone:
		return -1
	for c: Node in owner_node.get_children():
		if c.get("_is_mincika") == true and not c.is_queued_for_deletion():
			if c != self:
				return -1
			break
	return 1 if bool(WeaponFollowMath.scan(owner_node)["seen"]) else 0


func _mincika_external() -> bool:
	return fire_in_facing_direction or _rim_active or _rim_blend > 0.0 or _rim_spin


func _mincika_dragon() -> bool:
	return is_instance_valid(enchant_behavior) and enchant_behavior.has_method("dragon_chain") and bool(enchant_behavior.dragon_chain())


func _start_mincika(direction: Vector2, aim: Vector2) -> void:
	var now: int = Time.get_ticks_msec()
	if now - _mincika_last_msec > MINCIKA_COMBO_RESET_MSEC:
		_mincika_combo = 0
	_mincika_last_msec = now
	var k: int = _mincika_combo % 3
	_mincika_combo += 1
	var owner_node: Node2D = get_parent() as Node2D
	var from: Vector2 = owner_node.global_position if owner_node != null else global_position
	var size: float = _sword_size_mult()
	var dragon: bool = _mincika_dragon()
	var plan: Dictionary = MincikaMath.make_plan(k, 1.0, from, aim, direction, size, dragon)
	_mincika_plan = plan
	var speed: float = _melee_effect_speed_scale()
	var gap: float = maxf(0.05, _effective_fire_wait()) - MincikaMath.busy_duration(speed, k, dragon)
	var hold: float = gap + 0.05 if gap < 0.25 else 0.0
	if _mincika_rig != null and is_instance_valid(_mincika_rig):
		_mincika_rig.call("play", plan, speed, hold)
	if NetworkManager.net_active(self):
		_broadcast_weapon_fire_anim(plan["dir"], aim, 0.0, {"mk": k, "mk_size": size, "mk_speed": speed, "mk_dragon": dragon, "chain_hold": hold})


func _mincika_contacts(target: Node2D, final_damage: float, is_crit: bool, shield_pen: float, direction: Vector2) -> void:
	var plan: Dictionary = _mincika_plan
	if plan.is_empty():
		return
	var primary: Variant = target if target.has_method("take_damage") else null
	var on_hit := func(e_v: Variant, window: int, order: int) -> void:
		_mincika_hit_one(e_v, final_damage, is_crit, shield_pen, direction, plan, window, order, primary)
	MincikaMath.schedule(self, plan, _melee_effect_speed_scale(), primary, on_hit)


func _mincika_owner_out() -> bool:
	var owner_node: Node = get_parent()
	return owner_node == null or owner_node.get("is_dead") == true or owner_node.get("is_downed") == true or _holstered(owner_node)


func _mincika_hit_one(e_v: Variant, final_damage: float, is_crit: bool, shield_pen: float, direction: Vector2, plan: Dictionary,
		window: int, order: int, primary: Variant) -> void:
	if not is_instance_valid(e_v) or not (e_v is Node2D) or not (e_v as Node).has_method("take_damage") or (e_v as Node).get("is_dead") == true:
		return
	if _mincika_owner_out():
		return
	var e: Node2D = e_v as Node2D
	var is_primary: bool = is_instance_valid(primary) and e == primary
	var amount: float = final_damage * float((plan["hits"] as Array)[window]["share"])
	var ench: Node = enchant_behavior if is_instance_valid(enchant_behavior) else null
	if order < MincikaMath.HIT_FX_MAX:
		MincikaMath.spawn_hit_fx(get_tree().current_scene, e, plan)
	if _mincika_rig != null and is_instance_valid(_mincika_rig) and _mincika_plan == plan:
		_mincika_rig.call("impact", bool(plan["big"]), window)
	if e.has_method("apply_launch") and e.get("is_boss") != true:
		var push: float = float(plan["push"]) * (float(ench.push_mult()) if ench != null and ench.has_method("push_mult") else 1.0)
		e.apply_launch(MincikaMath.push_dir(plan, e.global_position), push, float(plan["hop"]))
		if ench != null and ench.has_method("on_launch"):
			ench.on_launch(e, plan)
	BalanceLogScript.tag_weapon(self)
	e.take_damage(amount, is_crit, shield_pen, not is_primary)
	_apply_item_slow_on_hit(e)
	if is_primary and window == 0:
		_evo_on_hit(e, final_damage, direction)
		if e.has_method("try_shaman_weapon_burn"):
			e.try_shaman_weapon_burn()
	if ench:
		ench.on_hit(e, amount, is_primary, null)


var _kalkan_plan: Dictionary = {}


func _kalkan_publish_guard(owner_node: Node2D) -> void:
	var st: int = int(_wf_vis.get("s", WeaponFollowMath.HIDDEN))
	if _owner_gone or icon_sprite == null or st == WeaponFollowMath.HIDDEN or st == WeaponFollowMath.RETRACT:
		KalkanGuard.clear(owner_node)
		return
	var sector: int = int(icon_sprite.get_meta(KalkanBashMath.META_SECTOR, -1))
	if sector < 0:
		return
	if not _kalkan_react_cb.is_valid():
		_kalkan_react_cb = Callable(self, "_kalkan_block_react")
	KalkanGuard.publish(owner_node, KalkanGuard.sector_dir(sector), _kalkan_react_cb, kalkan_guard_reduction())


func kalkan_guard_reduction() -> float:
	var ench: Node = enchant_behavior if is_instance_valid(enchant_behavior) else null
	if ench != null and ench.has_method("guard_reduction"):
		return float(ench.call("guard_reduction"))
	return KalkanGuard.DAMAGE_REDUCTION


var _kalkan_react_cb: Callable = Callable()
var _kalkan_recoil_tween: Tween = null
var _kalkan_release_msec: int = 0


var _kalkan_cover: Dictionary = {}
var _kalkan_threat_d: float = INF
var _kalkan_postpone_msec: int = -1


func _kalkan_cover_home(home: Vector2, owner_node: Node2D, delta: float) -> Vector2:
	if not _kalkan_bash_running():
		KalkanGuard.cover_step(_kalkan_cover, _kalkan_threat, delta)
	var e: float = KalkanGuard.cover_blend(_kalkan_cover)
	if e <= 0.0:
		return home
	var s: Vector2 = owner_node.scale
	if absf(s.x) < 0.0001 or absf(s.y) < 0.0001:
		return home
	return home.lerp(KalkanGuard.cover_world(_kalkan_cover) / s, e)


func _kalkan_postpone_bash() -> bool:
	if not _is_kalkan or _kalkan_threat_d > KalkanGuard.IMMINENT_DIST:
		_kalkan_postpone_msec = -1
		return false
	var now: int = Time.get_ticks_msec()
	if _kalkan_postpone_msec < 0:
		_kalkan_postpone_msec = now
	elif now - _kalkan_postpone_msec > KalkanGuard.POSTPONE_MAX_MSEC:
		_kalkan_postpone_msec = -1
		return false
	var gap: float = maxf(0.05, _effective_fire_wait())
	fire_timer.start(0.08)
	fire_timer.wait_time = gap
	return true


func _kalkan_block_react(to_shot: Vector2) -> void:
	KalkanGuard.cover_hit(_kalkan_cover, to_shot)
	if icon_sprite == null or not icon_sprite.is_inside_tree():
		return
	if _kalkan_bash_running():
		if Time.get_ticks_msec() < _kalkan_release_msec:
			return
		_kalkan_threat_break_bash()
	if _kalkan_recoil_tween and _kalkan_recoil_tween.is_valid():
		_kalkan_recoil_tween.kill()
	_kalkan_recoil_tween = KalkanGuard.recoil(self, icon_sprite, to_shot, Vector2.ZERO, _kalkan_rest_scale())


func _kalkan_rest_scale() -> Vector2:
	return Vector2(absf(_icon_base_scale.x), absf(_icon_base_scale.y))


func _kalkan_bash_running() -> bool:
	return _melee_swing_tween != null and _melee_swing_tween.is_valid() and _melee_swing_tween.is_running()


func _kalkan_threat_break_bash() -> void:
	if not _kalkan_bash_running() or Time.get_ticks_msec() < _kalkan_release_msec:
		return
	_melee_swing_tween.kill()
	_melee_swing_tween = null
	if _kalkan_recoil_tween and _kalkan_recoil_tween.is_valid():
		_kalkan_recoil_tween.kill()
	_kalkan_recoil_tween = create_tween()
	_kalkan_recoil_tween.tween_property(icon_sprite, "position", Vector2.ZERO, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_kalkan_recoil_tween.parallel().tween_property(icon_sprite, "scale", _kalkan_rest_scale(), 0.12)


func _kalkan_tier() -> int:
	return 1


func _kalkan_face(dir: Vector2) -> void:
	if icon_sprite == null or _kalkan_bash_running():
		return
	if _kalkan_threat != Vector2.ZERO:
		dir = _kalkan_threat
	KalkanBashMath.face(icon_sprite, _kalkan_tier(), dir)


func _start_kalkan_bash(direction: Vector2, target_pos: Vector2, is_crit: bool = false) -> void:
	var size: float = _dagger_size_mult()
	var owner_node: Node = get_parent()
	var owner_scale: float = (owner_node as Node2D).scale.x if owner_node is Node2D else 1.0
	var owner_pos: Vector2 = (owner_node as Node2D).global_position if owner_node is Node2D else global_position
	if owner_node is Node2D and (target_pos - owner_pos).length() > 4.0:
		direction = (target_pos - owner_pos).normalized()
	var ench: Node = enchant_behavior if is_instance_valid(enchant_behavior) else null
	var wall: bool = ench != null and ench.has_method("wants_wall") and bool(ench.wants_wall())
	var plan: Dictionary = KalkanBashMath.make_plan(direction, target_pos, size, owner_scale, wall, owner_pos)
	_kalkan_plan = plan
	if not icon_sprite or not is_inside_tree():
		return
	if _melee_swing_tween and _melee_swing_tween.is_valid():
		_melee_swing_tween.kill()
	var speed: float = _melee_effect_speed_scale()
	var hold: float = _melee_chain_hold(speed)
	if _kalkan_recoil_tween and _kalkan_recoil_tween.is_valid():
		_kalkan_recoil_tween.kill()
	_kalkan_release_msec = Time.get_ticks_msec() + int(KalkanBashMath.settle_delay(speed) * 1000.0)
	_melee_swing_tween = KalkanBashMath.play(self, icon_sprite, EnemyAim.lifted_plan(plan, _aim_lift), _kalkan_tier(), Vector2.ZERO, _icon_base_scale, speed, is_crit,
		get_tree().current_scene, hold)
	if NetworkManager.net_active(self):
		var k_extra: Dictionary = {"kalkan_size": size, "kalkan_speed": speed, "kalkan_tier": _kalkan_tier(), "chain_hold": hold, "aim_lift": _aim_lift}
		if wall:
			k_extra["kalkan_wall"] = true
		if is_crit:
			k_extra["crit"] = true
		_broadcast_weapon_fire_anim(plan["dir"], target_pos, 0.0, k_extra)


func _kalkan_contact(target_v: Variant, center: Vector2, real_hit: bool, final_damage: float, is_crit: bool, shield_pen: float,
		direction: Vector2, plan: Dictionary, show_fx: bool = true) -> void:
	if not is_inside_tree() or not real_hit:
		return
	var owner_node: Node = get_parent()
	if owner_node and (owner_node.get("is_dead") == true or owner_node.get("is_downed") == true or _holstered(owner_node)):
		return
	var target: Node2D = null
	if is_instance_valid(target_v) and target_v is Node2D and (target_v as Node2D).get("is_dead") != true:
		target = target_v as Node2D
	if plan.is_empty():
		var o_scale: float = (owner_node as Node2D).scale.x if owner_node is Node2D else 1.0
		plan = KalkanBashMath.make_plan(direction, center, _dagger_size_mult(), o_scale)
	if owner_node is Node2D:
		plan["owner"] = (owner_node as Node2D).global_position
	var ench: Node = enchant_behavior if is_instance_valid(enchant_behavior) else null
	var amount: float = final_damage
	if ench and ench.has_method("bash_damage_mult"):
		amount *= float(ench.bash_damage_mult(bool(plan.get("wall", false))))
	var victims: Array = KalkanBashMath.victims(get_tree(), plan, target)
	for v in victims:
		_kalkan_hit_one(v, amount, is_crit, shield_pen, v == target, direction, plan)
	if ench and ench.has_method("on_bash"):
		ench.on_bash(victims, bool(plan.get("wall", false)))
	if show_fx:
		KalkanBashMath.spawn_rings(get_tree().current_scene, victims, plan)
	_play_attack_sound()


func _kalkan_hit_one(e_v: Variant, amount: float, is_crit: bool, shield_pen: float, is_primary: bool, direction: Vector2,
		plan: Dictionary) -> void:
	if not is_instance_valid(e_v) or not (e_v is Node2D) or not (e_v as Node).has_method("take_damage") or (e_v as Node).get("is_dead") == true:
		return
	var e: Node2D = e_v as Node2D
	_apply_knockback(e)
	if e.has_method("apply_skill_push"):
		var push_mult: float = 1.0
		if is_instance_valid(enchant_behavior) and enchant_behavior.has_method("bash_push_mult"):
			push_mult = float(enchant_behavior.bash_push_mult())
		e.apply_skill_push(KalkanBashMath.push_dir(plan, e.global_position), KalkanBashMath.push_distance(plan) * push_mult)
	BalanceLogScript.tag_weapon(self)
	e.take_damage(amount, is_crit, shield_pen, not is_primary)
	_apply_item_slow_on_hit(e)
	if is_primary:
		_evo_on_hit(e, amount, direction)
		if e.has_method("try_shaman_weapon_burn"):
			e.try_shaman_weapon_burn()
	var ench: Node = enchant_behavior if is_instance_valid(enchant_behavior) else null
	if ench:
		ench.on_hit(e, amount, is_primary, null)


func _deal_melee_damage(target: Node, total_damage: float, is_crit: bool, shield_pen: float, seg_gap: float = -1.0) -> void:
	if melee_hit_segments <= 1:
		BalanceLogScript.tag_weapon(self)
		target.take_damage(total_damage, is_crit, shield_pen)
		return
	var gap: float = melee_hit_segment_delay if seg_gap < 0.0 else seg_gap
	var per_hit: float = total_damage / float(melee_hit_segments)
	for i in range(melee_hit_segments):
		if i == 0:
			BalanceLogScript.tag_weapon(self)
			target.take_damage(per_hit, is_crit, shield_pen)
		else:
			get_tree().create_timer(i * gap).timeout.connect(
				_apply_delayed_segment.bind(target, per_hit, is_crit, shield_pen))


func _apply_delayed_segment(target, amount: float, is_crit: bool, shield_pen: float) -> void:
	var owner_node := get_parent()
	if owner_node and _holstered(owner_node):
		return
	if is_instance_valid(target) and target.has_method("take_damage"):
		BalanceLogScript.tag_weapon(self)
		target.take_damage(amount, is_crit, shield_pen)


func _apply_weapon_lifesteal(amount: float) -> void:
	var parent := get_parent()
	if not parent or not ("health" in parent) or not ("max_health" in parent):
		return
	if parent.get("is_dead") == true:
		return
	var cur_health: float = parent.get("health")
	var max_hp: float = parent.get("max_health")
	if cur_health >= max_hp or amount <= 0.0:
		return
	var new_health: float = min(max_hp, cur_health + amount * lifesteal_percent)
	parent.set("health", new_health)
	if parent.has_signal("health_changed"):
		parent.emit_signal("health_changed", new_health, max_hp)


func configure_melee(range_px: float, aoe_radius: float, aoe_percent: float,
		sound_paths: Array = [], slash_fx: String = "", slash_fx_offset: float = 95.0,
		slash_fx_rotation_offset: float = 0.0, hit_segments: int = 1,
		slash_fx_scale_mult: float = 1.0, sound_volume_db: float = -12.0,
		slash_fx_fixed_rotation: bool = false, slash_fx_mirror: bool = false,
		lunge_range_ratio: float = 0.0) -> void:
	melee = true
	attack_range = range_px
	_base_attack_range = range_px
	melee_aoe_radius = aoe_radius
	melee_aoe_damage_percent = aoe_percent
	melee_slash_fx_scene = slash_fx
	melee_slash_fx_offset = slash_fx_offset
	melee_slash_fx_rotation_offset = slash_fx_rotation_offset
	melee_hit_segments = max(1, hit_segments)
	melee_slash_fx_scale_mult = slash_fx_scale_mult
	melee_slash_fx_fixed_rotation = slash_fx_fixed_rotation
	melee_slash_fx_mirror = slash_fx_mirror
	melee_lunge_range_ratio = lunge_range_ratio
	if not sound_paths.is_empty() and get_node_or_null("AttackSound") == null:
		var s := Node2D.new()
		s.name = "AttackSound"
		s.set_script(load("res://scripts/melee_swing_sound.gd"))
		add_child(s)
		s.setup(sound_paths, sound_volume_db)


func _melee_final_swing_offset(direction: Vector2) -> Vector2:
	var reps: int = max(1, melee_hit_segments)
	var last_side: float = 1.0 if (reps - 1) % 2 == 0 else -1.0
	var perp: Vector2 = Vector2(-direction.y, direction.x)
	return perp * MELEE_ZIGZAG_SPREAD * last_side


func _spawn_slash_fx(direction: Vector2, at_position: Vector2, speed_scale: float = 1.0) -> Node2D:
	var fx: Node2D
	var is_image_fx := melee_slash_fx_scene != "" and ResourceLoader.exists(melee_slash_fx_scene)
	if is_image_fx:
		fx = (load(melee_slash_fx_scene) as PackedScene).instantiate()
		_pembe_tint(fx)
	else:
		fx = Node2D.new()
		fx.set_script(load("res://scripts/fx_slash.gd"))

	get_tree().current_scene.add_child(fx)

	var parent_node = get_parent()
	var parent_global_pos = parent_node.global_position if parent_node is Node2D else global_position

	var grow_ratio: float = attack_range / _base_attack_range if _base_attack_range > 0.0 else 1.0
	if is_image_fx:
		fx.global_position = at_position - direction * melee_slash_fx_offset \
			+ Vector2(0, -melee_slash_fx_above_offset) + _melee_final_swing_offset(direction)
	else:
		fx.global_position = parent_global_pos
	fx.rotation = melee_slash_fx_rotation_offset if melee_slash_fx_fixed_rotation \
		else direction.angle() + melee_slash_fx_rotation_offset
	var p_scale = parent_node.scale if parent_node is Node2D else Vector2.ONE
	fx.scale *= grow_ratio * melee_slash_fx_scale_mult * aoe_radius_multiplier * p_scale
	if melee_slash_fx_mirror:
		fx.set("flip_h", direction.x < 0.0)
		fx.set("flip_v", direction.y < 0.0)
	if "speed_scale" in fx:
		fx.speed_scale = speed_scale
	if is_image_fx and fx.has_method("align_to_swing"):
		fx.align_to_swing(-_melee_final_swing_offset(direction))
	return fx


func _spawn_melee_hit_fx(direction: Vector2, target_pos: Vector2, speed_scale: float = 1.0, scene: PackedScene = null) -> Node2D:
	var own: bool = scene == null or scene == hit_impact_scene
	var fx_scene: PackedScene = hit_impact_scene if scene == null else scene
	if not fx_scene:
		return null
	var fx = fx_scene.instantiate()
	_pembe_tint(fx)
	get_tree().current_scene.add_child(fx)
	fx.global_position = target_pos
	fx.rotation = direction.angle() + (hit_impact_rotation_offset if own else 0.0)
	if own and hit_impact_scale_mult != 1.0:
		fx.scale *= hit_impact_scale_mult
	fx.scale *= aoe_radius_multiplier * WeaponHitFx.SCALE
	WeaponHitFx.apply(fx)
	if "speed_scale" in fx:
		fx.speed_scale = speed_scale
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(_vfx_peer(), "melee_hit", target_pos, {
			"scene_path": fx_scene.resource_path,
			"rotation": fx.rotation,
			"scale_mult": aoe_radius_multiplier * WeaponHitFx.SCALE,
			WeaponHitFx.NET_KEY: true
		})
	return fx


func _fx_playback_duration(fx: Node2D, speed_scale: float) -> float:
	if fx == null or not is_instance_valid(fx) or not ("sprite_frames" in fx):
		return 0.0
	var frames: SpriteFrames = fx.get("sprite_frames")
	if not frames:
		return 0.0
	var anim_name: StringName = &"play"
	var current: Variant = fx.get("animation")
	if current != null and frames.has_animation(StringName(str(current))) and fx.has_method("is_playing") and fx.call("is_playing"):
		anim_name = StringName(str(current))
	if not frames.has_animation(anim_name):
		return 0.0
	var fps: float = frames.get_animation_speed(anim_name)
	if fps <= 0.0:
		return 0.0
	var count: int = frames.get_frame_count(anim_name)
	return (count / fps) / max(0.01, speed_scale)


const MELEE_EFFECT_SPEED_SCALE_MAX := 3.0
const MeleeChainMath := preload("res://scripts/melee_chain_math.gd")

func _melee_effect_speed_scale() -> float:
	if _melee_busy(1.0) > 0.0:
		return MeleeChainMath.fit_speed(_melee_busy, maxf(0.05, _effective_fire_wait()))
	if _base_fire_rate <= 0.0 or fire_rate <= 0.0:
		return 1.0
	return clamp(_base_fire_rate / fire_rate, 1.0, MELEE_EFFECT_SPEED_SCALE_MAX)


func _melee_busy(speed: float) -> float:
	if not melee:
		return 0.0
	if _is_katana:
		return KatanaSwing.busy_duration(speed)
	if _is_uzunkilic:
		return SwordSwingMath.busy_duration(speed)
	if _is_dagger:
		return DaggerStabMath.busy_duration(speed)
	if _is_topuz:
		return TopuzSlamMath.busy_duration(speed)
	if _is_pence:
		return TirpanReapMath.busy_duration(speed)
	if _is_mizrak:
		return MizrakThrustMath.busy_duration(speed)
	if _is_mincika:
		return MincikaMath.busy_duration(speed, MincikaMath.FINISHER, _mincika_dragon())
	if _is_kalkan:
		return KalkanBashMath.busy_duration(speed)
	return 0.0


func _melee_chain_hold(speed: float) -> float:
	return MeleeChainMath.hold_time(_melee_busy(speed), maxf(0.05, _effective_fire_wait()))


func _play_attack_sound() -> void:
	var s: Node = get_node_or_null("AttackSound")
	if s == null:
		return
	var on_rim: bool = is_on_dome_rim()
	if _is_katana:
		s.set("start_at", maxf(0.0, KATANA_SOUND_PEAK - _sword_contact_delay()))
	if s.has_method("play_swing"):
		if s.has_method("set_rim_muffled"):
			s.set_rim_muffled(on_rim)
		var played: Variant = s.play_swing()
		if played is AudioStreamPlayer2D:
			_broadcast_attack_sound(played as AudioStreamPlayer2D, on_rim)
		elif played is Array and not (played as Array).is_empty():
			_broadcast_attack_chain(played as Array, on_rim)
	elif s is AudioStreamPlayer2D:
		AudioBuses.route_rim_sound(s, on_rim)
		s.pitch_scale = randf_range(0.88, 1.12) * float(s.get_meta("pitch_base", 1.0))
		if _ramp_on():
			s.pitch_scale = randf_range(0.95, 1.05) * (1.0 + 0.08 * ramp_heat())
		s.play()
		_broadcast_attack_sound(s, on_rim)


func _play_hit_sound() -> void:
	var s: Node = get_node_or_null("HitSound")
	if s == null or not s.has_method("play_swing"):
		return
	var on_rim: bool = is_on_dome_rim()
	if s.has_method("set_rim_muffled"):
		s.set_rim_muffled(on_rim)
	var played: Variant = s.play_swing()
	if played is AudioStreamPlayer2D:
		_broadcast_attack_sound(played as AudioStreamPlayer2D, on_rim)


func _broadcast_attack_sound(s: AudioStreamPlayer2D, on_rim: bool) -> void:
	if not NetworkManager.net_active(self) or s.stream == null or s.stream.resource_path == "":
		return
	NetworkManager.send_player_vfx(_vfx_peer(), "weapon_sound", global_position, {
		"sound_path": s.stream.resource_path,
		"pitch": s.pitch_scale,
		"rim": on_rim,
		"volume_db": s.volume_db,
		"from": KATANA_SOUND_PEAK - _sword_contact_delay() if _is_katana else 0.0,
	})


func _broadcast_attack_chain(steps: Array, on_rim: bool) -> void:
	if not NetworkManager.net_active(self):
		return
	var chain: Array = []
	for st: Variant in steps:
		if st is Dictionary and str((st as Dictionary).get("sound_path", "")) != "":
			chain.append(st)
	if chain.is_empty():
		return
	NetworkManager.send_player_vfx(_vfx_peer(), "weapon_sound", global_position, {"chain": chain, "rim": on_rim})


func _apply_knockback(target: Node2D) -> void:
	var force: float = min(_player_stat("knockback_force"), 400.0)
	if force <= 0.0 or not is_instance_valid(target):
		return
	var dir: Vector2 = (target.global_position - global_position).normalized()
	if target.has_method("apply_knockback_distance"):
		target.apply_knockback_distance(dir, force)
	elif target.has_method("apply_knockback_force"):
		target.apply_knockback_force(dir, force)
	else:
		target.global_position += dir * force


func _spawn_muzzle_flash(direction: Vector2) -> void:
	if not muzzle_flash_scene:
		return
	var fx = muzzle_flash_scene.instantiate()
	_pembe_tint(fx)
	get_tree().current_scene.add_child(fx)
	fx.global_position = _barrel_tip_global() if fire_from_barrel_tip or muzzle_flash_at_tip else global_position + direction * muzzle_flash_offset
	fx.rotation = direction.angle() + muzzle_flash_rotation_offset
	if NetworkManager.net_active(self):
		var player_id: int = _vfx_peer()
		if not NetworkManager.should_throttle("muzzle_%d" % player_id, 0.05):
			NetworkManager.send_player_vfx(player_id, "muzzle_flash", fx.global_position, {
				"scene_path": muzzle_flash_scene.resource_path,
				"rotation": fx.rotation
			})


func _broadcast_weapon_icon_visibility(is_visible: bool) -> void:
	if icon_sprite != null:
		icon_sprite.set_meta(SpiritHandScript.META_THROWN, not is_visible)
	if not NetworkManager.net_active(self):
		return
	var owner_player: Node = get_parent()
	if not owner_player or not owner_player.has_method("_get_weapon_index"):
		return
	var slot_idx: int = owner_player._get_weapon_index(self)
	if slot_idx < 0:
		return
	NetworkManager.send_player_vfx(_vfx_peer(), "weapon_icon_visibility", global_position, {
		"slot_index": slot_idx,
		"visible": is_visible,
	})


const CRIT_SPIN_MULT := 1.6


func _crit_key() -> String:
	return String(get_meta("shop_key", ""))


func _hide_icon_if_still_flying() -> void:
	if icon_sprite and (_flying_projectile_count > 0 or _projectiles_in_flight >= max_active_projectiles or (_projectiles_in_flight > 0 and Time.get_ticks_msec() - _last_throw_msec < int(THROW_ICON_BACK * 900.0))):
		icon_sprite.visible = false
		_broadcast_weapon_icon_visibility(false)


func _do_recoil(direction: Vector2, is_crit: bool = false) -> void:
	if not icon_sprite:
		return
	if fire_in_facing_direction:
		return
	if is_crit and WeaponCritAnim.kind_of(_crit_key()) != "":
		if _punch_tween and _punch_tween.is_valid():
			_punch_tween.kill()
		_punch_tween = WeaponCritAnim.play_ranged(self, icon_sprite, _crit_key(), direction, Vector2.ZERO, _icon_base_scale, recoil_distance)
		return
	if _punch_tween and _punch_tween.is_valid():
		_punch_tween.kill()
	if WeaponJuice.has_ranged_recoil(_crit_key()):
		_punch_tween = WeaponJuice.ranged_recoil(self, icon_sprite, _crit_key(), direction, Vector2.ZERO, _icon_base_scale, recoil_distance)
	else:
		var kick: Vector2 = -direction * recoil_distance
		var tw := create_tween()
		tw.tween_property(icon_sprite, "position", kick, 0.04)
		tw.tween_property(icon_sprite, "position", Vector2.ZERO, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_punch_tween = WeaponJuice.fire_punch(self, icon_sprite, _icon_base_scale)
	if NetworkManager.net_active(self):
		var owner_player: Node = get_parent()
		if owner_player and owner_player.has_method("_get_weapon_index"):
			var slot_idx: int = owner_player._get_weapon_index(self)
			if slot_idx >= 0 and not NetworkManager.should_throttle("recoil_%d_%d" % [_vfx_peer(), slot_idx], 0.05):
				NetworkManager.send_player_vfx(_vfx_peer(), "weapon_recoil", global_position, {
					"slot_index": slot_idx,
				})


func _broadcast_weapon_fire_anim(fire_direction: Vector2, melee_target_pos: Vector2 = Vector2.ZERO, hold_dur: float = 0.0, extra: Dictionary = {}) -> void:
	var owner_player: Node = get_parent()
	if not owner_player or not owner_player.has_method("_get_weapon_index"):
		return
	var slot_idx: int = owner_player._get_weapon_index(self)
	if slot_idx < 0:
		return
	if not extra.get("crit", false) \
			and NetworkManager.should_throttle("wfire_%d_%d" % [_vfx_peer(), slot_idx], 0.05):
		return
	var payload: Dictionary = {
		"slot_index": slot_idx,
		"direction_x": fire_direction.x,
		"direction_y": fire_direction.y,
		"target_pos_x": melee_target_pos.x,
		"target_pos_y": melee_target_pos.y,
		"hold_duration": hold_dur,
	}
	payload.merge(extra)
	NetworkManager.send_player_vfx(_vfx_peer(), "weapon_fire", global_position, payload)


var _melee_swing_tween: Tween = null

func _do_melee_swing(direction: Vector2, at_position: Vector2, hold_duration: float = 0.0, is_crit: bool = false) -> void:
	if not icon_sprite:
		return
	var reps: int = max(1, melee_hit_segments)
	var distance_to_target: float = global_position.distance_to(at_position)
	var strike_center: Vector2 = direction * max(0.0, distance_to_target - melee_slash_fx_offset) + Vector2(0, -melee_slash_fx_above_offset)
	var forward: float = deg_to_rad(sprite_forward_angle_deg)

	if is_crit and WeaponCritAnim.is_melee_kind(_crit_key()):
		if _melee_swing_tween and _melee_swing_tween.is_valid():
			_melee_swing_tween.kill()
		_melee_swing_tween = WeaponCritAnim.play_melee(self, icon_sprite, _crit_key(), direction, Vector2.ZERO, strike_center,
			forward, deg_to_rad(melee_icon_rest_rotation_deg), _icon_base_scale, hold_duration)
		return

	var perp: Vector2 = Vector2(-direction.y, direction.x)
	var points: Array[Vector2] = []
	for i in range(reps):
		var side: float = 1.0 if i % 2 == 0 else -1.0
		points.append(strike_center + perp * MELEE_ZIGZAG_SPREAD * side)

	if _melee_swing_tween and _melee_swing_tween.is_valid():
		_melee_swing_tween.kill()

	var tw := create_tween()
	_melee_swing_tween = tw
	var prev_pos: Vector2 = Vector2.ZERO
	for i in range(points.size()):
		var p: Vector2 = points[i]
		var seg_dir: Vector2 = p - prev_pos
		var seg_rotation: float = (seg_dir.angle() - forward) if seg_dir.length() > 1.0 else (direction.angle() - forward)
		var dur: float = 0.12 if i == 0 else 0.09
		tw.tween_property(icon_sprite, "position", p, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(icon_sprite, "rotation", seg_rotation, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		prev_pos = p

	if hold_duration > 0.0:
		tw.tween_interval(hold_duration)

	tw.tween_property(icon_sprite, "position", Vector2.ZERO, 0.26).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(icon_sprite, "rotation", deg_to_rad(melee_icon_rest_rotation_deg), 0.26).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
