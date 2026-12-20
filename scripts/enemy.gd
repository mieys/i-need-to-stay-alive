extends CharacterBody2D
class_name Enemy

const PhysicsInterp := preload("res://scripts/physics_interp.gd")

@export var speed: float = 90.0
@export var max_health: float = 20.0
@export var contact_damage: float = 8.0
@export var contact_interval: float = 0.75
@export var xp_value: float = 5.0
@export var orb_count: int = 1

@export var gold_chance: float = 0.288
@export var gold_min: int = 1
@export var gold_max: int = 1

@export var food_chance: float = 0.0025

@export var magnet_chance: float = 0.0012

@export var shield_orb_chance: float = 0.0025

@export var is_ranged: bool = false
@export var ranged_range: float = 112.5
@export var ranged_attack_interval: float = 2.2
@export var ranged_damage: float = 0.0
@export var projectile_tint: Color = Color(1.0, 0.55, 0.15, 1.0)
const RANGED_SPELL_DAMAGE_MULT := 0.4
@export var normal_attack_interval: float = 1.15
@export var normal_attack_damage_mult: float = 0.35

var _ranged_timer: float = 0.0:
	get:
		return _ew_world.get_ranged_timer(_ew_slot) if _ew_slot >= 0 else _ranged_timer
	set(v):
		_ranged_timer = v
		if _ew_slot >= 0:
			_ew_world.set_ranged_timer(_ew_slot, v)
const EnemyProjectileScene := preload("res://scenes/enemy_projectile.tscn")
const LichFlame := preload("res://scripts/lich_soul_flame.gd")
var _is_lich: bool = false
const AttackTiming := preload("res://scripts/creature_attack_timing.gd")
var _attack_anim_mult: float = 1.0
var _melee_hit_delay: float = 0.0
var _attack_state_len: float = 0.0
var _melee_hit_pending: bool = false
const SpiritualSkillsScript: GDScript = preload("res://scripts/spiritual_skills.gd")
const BossBarArtScript: GDScript = preload("res://scripts/boss_bar_art.gd")
const CameraShakeScript: GDScript = preload("res://scripts/camera_shake.gd")
const DamageStatsScript: GDScript = preload("res://scripts/damage_stats.gd")
const EndlessMathScript: GDScript = preload("res://scripts/endless_math.gd")
const PembeWallScript := preload("res://scripts/pembe_wall.gd")
const PaladinDomeScript := preload("res://scripts/paladin_dome.gd")

@export var sprite_fps: float = 8.0
@export var cell_size: int = 128
@export var walk_texture: Texture2D
@export var idle_texture: Texture2D
@export var hurt_texture: Texture2D
@export var death_texture: Texture2D
@export var attack_texture: Texture2D
@export var special_textures: Dictionary = {}
var no_body_block: bool = false

var shield_protection: float = 0.0
var item_shield_max: float = 0.0
var item_shield_hp: float = 0.0
var item_shield_regen_delay: float = 0.0
const ITEM_SHIELD_REGEN_DELAY := 14.0
const ITEM_SHIELD_REGEN_RATE := 0.02

var _poison_stack_time: PackedFloat32Array = PackedFloat32Array()
var _poison_stack_dps: PackedFloat32Array = PackedFloat32Array()
var _poison_damage_accum: float = 0.0
var _poison_stack_owner: PackedInt32Array = PackedInt32Array()
var _poison_expired_weights: Dictionary = {}
var _burn_owner: int = 0
var _bleed_owner_weights: Dictionary = {}
var _bee_owner: int = 0
var _dot_number_owner: int = 0
static var dot_applier: int = 0
const POISON_HARD_CAP := 100
const POISON_CHAIN_CAP := 50
const POISON_STEP := 0.099
var _poison_pending_dt: float = 0.0
var _poison_tick_timer: float = 0.0
const POISON_TICK_INTERVAL := 1.0

const PoisonStatusFxScene := preload("res://scenes/fx_poison_status.tscn")
var _poison_status_fx: Node2D = null

const BurnStatusFxScene := preload("res://scenes/fx_burn_status.tscn")
const BurnSfx := preload("res://scripts/burn_sfx.gd")
var _burn_status_fx: Node2D = null
var burn_tick_damage: float = 0.0
var burn_time_left: float = 0.0
var _burn_tick_timer: float = 0.0
const BURN_TICK_INTERVAL := 1.0

var mark_stacks: int = 0
var _mark_timer: float = 0.0
const MARK_DURATION := 20.0
const MARK_PERCENT_PER_STACK := 0.01
const MARK_STACKS_PER_HIT := 2

var bleed_stacks: int = 0
var bleed_tick_damage_per_stack: float = 0.0
var _bleed_tick_timer: float = 0.0
const BLEED_TICK_INTERVAL := 1.0
const BleedWoundFx := preload("res://scripts/bleed_wound_fx.gd")

var chill_stacks: int = 0
var _chill_timer: float = 0.0
const CHILL_DURATION := 3.0
const CHILL_MAX_STACKS := 1

var _boss_chill_stacks: int = 0
var _boss_chill_timer: float = 0.0
const BOSS_CHILL_HITS_REQUIRED := 10
const BOSS_CHILL_FREEZE_DURATION := 1.5

var _slow_percent: float = 0.0
var _slow_timer: float = 0.0
const SlowStatusFxScene := preload("res://scenes/fx_void_slow_status.tscn")
const SLOW_FX_DEFAULT_DURATION := 1.5
const SLOW_FX_BROADCAST_INTERVAL := 1.0
var _slow_status_fx: Node2D = null
var _slow_fx_time_left: float = 0.0
var _slow_fx_broadcast_cooldown: float = 0.0
var is_frozen: bool = false
var _freeze_timer: float = 0.0
const FREEZE_DURATION := 5.0
const FreezeStatusFxScene := preload("res://scenes/fx_ice_freeze_status.tscn")
var _freeze_status_fx: Node2D = null

var is_feared: bool = false
var _fear_timer: float = 0.0
var _fear_source_pos: Vector2 = Vector2.ZERO
const FEAR_DURATION := 4.0
var _fear_wander: bool = false
const FearStatusFxScene := preload("res://scenes/fx_fear_status.tscn")
var _fear_status_fx: Node2D = null

var is_stunned: bool = false
const StunStatusFxScene := preload("res://scenes/fx_stun_stars.tscn")
var _stun_status_fx: Node2D = null

var is_boss: bool = false
var anchored: bool = false

var _current_tier: int = 1

var is_raging: bool = false
const RAGE_HP_THRESHOLD := 0.30
const RAGE_TINT_COLOR := Color(1.3, 0.65, 0.6, 1.0)
const RAGE_SPEED_CUT_2026_09_25 := 0.9 / 1.1
const RAGE_SPEED_MULT := 2.0 * RAGE_SPEED_CUT_2026_09_25
const ORK_RAGE_NERF_2026_10_06 := 0.45
const ORK_RAGE_HP_THRESHOLD := 0.50
const ORK_RAGE_SPEED_MULT := (1.0 + (2.0 - 1.0) * 1.5 * ORK_RAGE_NERF_2026_10_06) * RAGE_SPEED_CUT_2026_09_25

const EnemyAbilitiesScript := preload("res://scripts/enemy_abilities.gd")
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")
const LimboScript := preload("res://scripts/limbo.gd")
const CreatureDeathSound := preload("res://scripts/creature_death_sound.gd")
const FxHitBloodScript := preload("res://scripts/fx_hit_blood.gd")
const CreatureAmbientSound := preload("res://scripts/creature_ambient_sound.gd")
const GHOST_INVISIBLE_ALPHA := 0.25
const UNTARGETABLE_META := &"untargetable"
var _abilities = null
var _abilities_checked: bool = false
var _family_cache: String = ""
var ability_move_lock: float = 0.0
var is_ability_invisible: bool = false


static func family_of_id(creature_id: String) -> String:
	var i: int = creature_id.length()
	while i > 0 and creature_id[i - 1] >= "0" and creature_id[i - 1] <= "9":
		i -= 1
	return creature_id.substr(0, i)


func creature_family() -> String:
	if _family_cache.is_empty() and has_meta("creature_id"):
		_family_cache = family_of_id(str(get_meta("creature_id")))
	return _family_cache


func _init_abilities() -> void:
	_abilities_checked = true
	if not has_meta("creature_id"):
		_abilities_checked = false
		return
	var fam: String = creature_family()
	if EnemyAbilitiesScript.family_has_ability(fam) and not EnemyAbilitiesScript.id_is_without_ability(str(get_meta("creature_id"))):
		_abilities = EnemyAbilitiesScript.new()
		_abilities.setup(self, fam)


func _play_ability_attack_anim() -> void:
	var dur: float = _anim_length_for(State.ATTACK)
	_enter_state(State.ATTACK, dur if dur > 0.0 else 0.4)
	_broadcast_attack_state()


func set_ability_invisible(on: bool) -> void:
	_ew_wake()
	is_ability_invisible = on
	var a: float = GHOST_INVISIBLE_ALPHA if on else 1.0
	for spr: CanvasItem in [anim_sprite, frame_sprite]:
		if spr:
			spr.self_modulate.a = a
	if on:
		set_meta(UNTARGETABLE_META, true)
		if _overhead_bar and is_instance_valid(_overhead_bar):
			_overhead_bar.visible = false
	elif has_meta(UNTARGETABLE_META):
		remove_meta(UNTARGETABLE_META)
		if _overhead_bar_always_visible and _overhead_bar and is_instance_valid(_overhead_bar):
			_overhead_bar.visible = true


func on_ability_vfx(kind: String, data: Dictionary) -> void:
	var scene_root: Node = get_tree().current_scene if is_inside_tree() else null
	match kind:
		"ghost_vanish":
			set_ability_invisible(true)
			if scene_root:
				EnemyAbilitiesScript.FxScript.spawn(scene_root, global_position, EnemyAbilitiesScript.GHOST_FRAMES, &"vanish", 2)
		"ghost_reveal":
			set_ability_invisible(false)
			if scene_root:
				EnemyAbilitiesScript.FxScript.spawn(scene_root, global_position, EnemyAbilitiesScript.GHOST_FRAMES, &"appear", 2)
		"vampire_blink":
			var from: Vector2 = Vector2(data.get("from", global_position))
			var to: Vector2 = Vector2(data.get("to", global_position))
			global_position = to
			_network_target_position = to
			_network_velocity = Vector2.ZERO
			if _ew_slot >= 0 and _ew_puppet:
				_ew_world.set_net_target(_ew_slot, to, Vector2.ZERO)
			if scene_root:
				EnemyAbilitiesScript.FxScript.spawn(scene_root, from, EnemyAbilitiesScript.VAMPIRE_FRAMES, &"blink", 2)
				EnemyAbilitiesScript.FxScript.spawn(scene_root, to, EnemyAbilitiesScript.VAMPIRE_FRAMES, &"blink", 2)
		"surge":
			_ew_wake()
			_show_surge(str(data.get("k", "sprint")), float(data.get("t", 1.0)))
		"minotaur_pose":
			_apply_minotaur_pose(int(data.get("pose", 0)), float(data.get("cap", 0.0)))
			if data.has("w"):
				_play_minotaur_charge_sfx(float(data["w"]))
		"minotaur_impact":
			CameraShakeScript.add(MinotaurMathScript.IMPACT_SHAKE)
			MinotaurDustScript.burst(get_tree() if is_inside_tree() else null, Vector2(data.get("pos", global_position)),
					Vector2(data.get("dir", Vector2.UP)), float(data.get("power", 0.4)))
		"boss_event":
			var bk: String = str(data.get("k", ""))
			if bk == "anim":
				play_special_anim(str(data.get("n", "")), float(data.get("d", 0.0)))
			elif bk == "dismiss":
				dismiss_without_reward()
			elif bk == "sfx":
				BossSfxScript.play_event(self, str(data.get("s", "")), int(data.get("n", 0)), bool(data.get("v", false)))
			elif bk == "netcap":
				_net_speed_cap_override = float(data.get("cap", 0.0))
			elif bk == "warp":
				var wto: Vector2 = Vector2(data.get("to", global_position))
				global_position = wto
				_network_target_position = wto
				_network_velocity = Vector2.ZERO
				if _ew_slot >= 0 and _ew_puppet:
					_ew_world.set_net_target(_ew_slot, wto, Vector2.ZERO)
			elif bk == "blink":
				var to: Vector2 = Vector2(data.get("to", global_position))
				if _ew_slot >= 0 and _ew_puppet:
					global_position = to
					_network_target_position = to
					_network_velocity = Vector2.ZERO
					_ew_world.set_net_target(_ew_slot, to, Vector2.ZERO)
				elif _ew_slot >= 0:
					teleport_to(to)
				else:
					global_position = to
					_network_target_position = to
					_network_velocity = Vector2.ZERO
			elif bk == "pop":
				for spr: CanvasItem in [anim_sprite, frame_sprite]:
					if spr:
						spr.visible = false
				if _overhead_bar and is_instance_valid(_overhead_bar):
					_overhead_bar.visible = false
				dismiss_without_reward()
			else:
				if _abilities == null and is_in_group(&"forest_boss"):
					_init_abilities()
				if _abilities != null and _abilities.has_method("on_boss_event"):
					_abilities.on_boss_event(data)


func emit_ability_vfx(kind: String, data: Dictionary) -> void:
	on_ability_vfx(kind, data)
	if NetworkManager.net_active(self) and NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.broadcast_enemy_vfx.rpc(net_id, kind, data)


const MinotaurDustScript: GDScript = preload("res://scripts/minotaur_dust.gd")
var _pose_override: int = 0
var _net_speed_cap_override: float = 0.0


func send_catchup_to_peer(peer_id: int) -> void:
	if is_dead or _pose_override <= 0 or _pose_override >= 10:
		return
	var net_id: int = int(get_meta("network_enemy_id", 0))
	if net_id > 0:
		NetworkManager.broadcast_enemy_vfx.rpc_id(peer_id, net_id, "minotaur_pose", {"pose": _pose_override, "cap": _net_speed_cap_override})


var _pose_override_prev: int = 0
const MinotaurMathScript: GDScript = preload("res://scripts/minotaur_math.gd")
const BossSfxScript: GDScript = preload("res://scripts/boss_sfx.gd")
const MinotaurStepsScript: GDScript = preload("res://scripts/minotaur_steps.gd")
var _is_minotaur: bool = false


func _play_minotaur_charge_sfx(windup: float) -> void:
	if is_dead:
		return
	BossSfxScript.play(self, MinotaurMathScript.WINDUP_SFX, MinotaurMathScript.WINDUP_SFX_DB)
	BossSfxScript.play(self, MinotaurMathScript.HORN_SFX, MinotaurMathScript.HORN_SFX_DB, maxf(0.0, windup - MinotaurMathScript.HORN_SFX_PEAK))


func _play_attack_sfx() -> void:
	if _is_minotaur and not is_dead:
		BossSfxScript.play(self, MinotaurMathScript.ATTACK_SFX, MinotaurMathScript.ATTACK_SFX_DB, maxf(0.0, _melee_hit_delay - MinotaurMathScript.ATTACK_SFX_PEAK))

func _apply_minotaur_pose(pose: int, cap: float) -> void:
	if is_dead:
		return
	_net_speed_cap_override = cap
	_pose_override = pose
	if pose == 0:
		if _state == State.ATTACK:
			_enter_state(State.WALK)
		return
	MinotaurDustScript.attach(self)
	if pose == MinotaurMathScript.POSE_CHARGE and _pose_override_prev != pose:
		CameraShakeScript.add(MinotaurMathScript.CHARGE_SHAKE)
	_pose_override_prev = pose
	_enter_state(State.ATTACK, 0.0)
	_ew_wake()

const TIER_HEALTH_RAMP_LINEAR := 0.065
const TIER_HEALTH_RAMP_QUAD := 0.011
const TIER_DAMAGE_RAMP_LINEAR := 0.035
const TIER_DAMAGE_RAMP_QUAD := 0.006
const TIER_DAMAGE_RAMP_LATE_LINEAR := 0.0242
const TIER_DAMAGE_RAMP_LATE_QUAD := 0.0037
const TIME_HEALTH_GROWTH_MIN_TIER := 3
const TIME_HEALTH_GROWTH_START := 300.0
const TIME_HEALTH_GROWTH_PER_MIN := 0.0066667
const TIER_SPEED_RAMP_LINEAR := 0.02

signal health_changed(current, max_value)
signal item_shield_changed(current, max_value)

var _overhead_bar: Node2D = null
var _overhead_bar_always_visible: bool = false
var _overhead_bar_hide_timer: float = 0.0
const OVERHEAD_BAR_HIDE_DELAY := 1.0

const ROW_DOWN := 0
const ROW_UP := 1
const ROW_LEFT := 2
const ROW_RIGHT := 3

enum State { WALK, HURT, ATTACK, DEATH, IDLE }

var health: float
var is_dead: bool = false
var last_attacker_peer_id: int = 0

static var _local_savas_frame: int = -1
static var _local_savas_cached: bool = false

func _attacker_has_savas_sevki() -> bool:
	var local_id: int = multiplayer.get_unique_id() if (NetworkManager.net_active(self) and multiplayer.has_multiplayer_peer()) else 0
	if last_attacker_peer_id <= 0 or last_attacker_peer_id == local_id or not NetworkManager.net_active(self):
		var f: int = Engine.get_physics_frames()
		if f != _local_savas_frame:
			_local_savas_frame = f
			var local_p: Node = get_tree().get_first_node_in_group("player")
			_local_savas_cached = local_p != null and local_p.has_method("has_savas_sevki") and local_p.call("has_savas_sevki") == true
		return _local_savas_cached
	for rp in get_tree().get_nodes_in_group("remote_players"):
		if is_instance_valid(rp) and "peer_id" in rp and int(rp.peer_id) == last_attacker_peer_id:
			return rp.get("has_savas_sevki") == true
	return false


var _contact_timer: float = 0.0:
	get:
		return _ew_world.get_contact_timer(_ew_slot) if _ew_slot >= 0 else _contact_timer
	set(v):
		_contact_timer = v
		if _ew_slot >= 0:
			_ew_world.set_contact_timer(_ew_slot, v)
var _player_in_hit_area: Node2D = null
var _frame_time: float = 0.0
var _flip_h: bool = false
var _sprite_row: int = ROW_DOWN

var _state: int = State.WALK
var _state_duration: float = 0.0

const IDLE_SPEED_THRESHOLD := 6.0
const IDLE_ENTER_DELAY := 0.12
const IDLE_SPEED_SMOOTHING := 20.0
var _loco_prev_pos: Vector2 = Vector2.ZERO
var _loco_initialized: bool = false
var _loco_speed: float = 0.0
var _idle_timer: float = 0.0

const DamageNumbersScript := preload("res://scripts/damage_numbers.gd")
const XpOrb := preload("res://scenes/xp_orb.tscn")
const KillGold := preload("res://scripts/kill_gold.gd")
const DropMerge := preload("res://scripts/drop_merge.gd")
const FoodDrop := preload("res://scenes/food_drop.tscn")
const GoldDrop := preload("res://scenes/gold_drop.tscn")
const ShieldOrbDrop := preload("res://scenes/shield_orb_drop.tscn")
const ShieldOrbDropScript := preload("res://scripts/shield_orb_drop.gd")
const ChestDropScene := preload("res://scenes/chest_drop.tscn")
const WeaponShardDropScript := preload("res://scripts/weapon_shard_drop.gd")
const MagnetDrop := preload("res://scenes/magnet_drop.tscn")

const DMG_SPAWN_OFFSET := Vector2(0, -32)
const DMG_MAX_LIVE := 5
var _dmg_ids: Array[int] = []
const DOT_NUMBERS_PER_SEC := 3.0
var _dot_number_interval: float = 0.0
var _dot_number_src: String = ""

@onready var anim_sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D")
@onready var frame_sprite: Sprite2D = get_node_or_null("Sprite2D")
@onready var hit_area: Area2D = get_node_or_null("HitArea")
@onready var body_collision: CollisionShape2D = get_node_or_null("CollisionShape2D")

var _body_radius: float = 20.0
var _network_target_position: Vector2 = Vector2.ZERO
var _network_state_received: bool = false
var _network_velocity: Vector2 = Vector2.ZERO
var _network_time_since_update: float = 0.0

var _taunt_timer: float = 0.0
var _taunt_target: Node2D = null
const TauntStatusFxScene := preload("res://scenes/fx_taunt_status.tscn")
var _taunt_status_fx: Node2D = null


const DIFFICULTY_HEALTH_RAMP := 0.00011333
const DIFFICULTY_DAMAGE_RAMP := 0.00008


func _apply_difficulty_scaling() -> void:
	var t: float = GameManager.game_time
	if t <= 0.0:
		return
	max_health *= 1.0 + t * DIFFICULTY_HEALTH_RAMP
	contact_damage *= 1.0 + t * DIFFICULTY_DAMAGE_RAMP


func apply_taunt(duration: float, taunter: Node2D = null) -> void:
	_ew_wake()
	if is_dead:
		return
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			var taunter_peer: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
			if taunter != null and is_instance_valid(taunter) and "peer_id" in taunter:
				taunter_peer = int(taunter.peer_id)
			var kind: String = "taunt_ally" if (taunter != null and is_instance_valid(taunter) and taunter.has_method("apply_size_evo")) else "taunt"
			if taunter != null and is_instance_valid(taunter) and taunter.get("taunt_only") == true:
				kind = "taunt_ayi"
			NetworkManager.request_enemy_effect.rpc_id(NetworkManager._host_peer_id(), net_id, kind, duration, float(taunter_peer), 0.0)
		return
	if _ew_slot >= 0:
		_taunt_timer = _ew_world.get_taunt_time(_ew_slot)
	_taunt_timer = max(_taunt_timer, duration)
	if taunter != null and is_instance_valid(taunter):
		_taunt_target = taunter
	if _ew_slot >= 0:
		_ew_world.set_taunt(_ew_slot, taunter.get_instance_id() if (taunter != null and is_instance_valid(taunter)) else 0, duration)
	_set_taunt_visual(true, _taunt_timer)


func _set_taunt_visual(on: bool, duration: float = 0.0) -> void:
	if on:
		_spawn_taunt_status_fx(duration)
	else:
		_remove_taunt_status_fx()
	if NetworkManager.net_active(self) and NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			if on:
				NetworkManager.broadcast_enemy_vfx.rpc(net_id, "taunt_start", {"duration": duration})
			else:
				NetworkManager.broadcast_enemy_vfx.rpc(net_id, "taunt_stop")


func _spawn_taunt_status_fx(duration: float) -> void:
	if is_dead:
		return
	if not _taunt_status_fx or not is_instance_valid(_taunt_status_fx):
		_taunt_status_fx = TauntStatusFxScene.instantiate()
		add_child(_taunt_status_fx)
	if _taunt_status_fx.has_method("setup"):
		_taunt_status_fx.setup(duration)


func _remove_taunt_status_fx() -> void:
	if _taunt_status_fx and is_instance_valid(_taunt_status_fx):
		_taunt_status_fx.queue_free()
	_taunt_status_fx = null


const BrushSearchFxScript := preload("res://scripts/fx_brush_search_status.gd")
const HideBrushScript := preload("res://scripts/hide_brush.gd")
var _brush_search_fx: Node2D = null


func set_brush_search_visual(on: bool) -> void:
	if on:
		_spawn_brush_search_fx()
	else:
		_remove_brush_search_fx()
	if NetworkManager.net_active(self) and NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.broadcast_enemy_vfx.rpc(net_id, "brush_search_start" if on else "brush_search_stop")


func show_brush_alert() -> void:
	_spawn_brush_alert_fx()
	if NetworkManager.net_active(self) and NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.broadcast_enemy_vfx.rpc(net_id, "brush_alert")


func _spawn_brush_search_fx() -> void:
	if _brush_search_fx == null or not is_instance_valid(_brush_search_fx):
		var fx: Sprite2D = BrushSearchFxScript.new()
		fx.setup(BrushSearchFxScript.KIND_SEARCH)
		add_child(fx)
		_brush_search_fx = fx


func _remove_brush_search_fx() -> void:
	if _brush_search_fx != null and is_instance_valid(_brush_search_fx):
		_brush_search_fx.queue_free()
	_brush_search_fx = null


func _spawn_brush_alert_fx() -> void:
	_remove_brush_search_fx()
	var fx: Sprite2D = BrushSearchFxScript.new()
	fx.setup(BrushSearchFxScript.KIND_ALERT)
	add_child(fx)


const MELEE_REACH_EXTRA := 12.0
const MELEE_HIT_TOLERANCE := 20.0
const MELEE_RETRY_SECONDS := 0.08


func _setup_attack_timing() -> void:
	_attack_anim_mult = 1.0
	_melee_hit_delay = 0.0
	_attack_state_len = 0.0
	if frame_sprite == null or attack_texture == null or sprite_fps <= 0.0:
		return
	var cols: int = maxi(int(attack_texture.get_width() / float(cell_size)), 1)
	var start: int = LichFlame.FLASH_FRAME if _is_lich else 0
	var hit: int = AttackTiming.hit_frame(scene_file_path, cols)
	_attack_anim_mult = AttackTiming.attack_speed(cols, sprite_fps, hit, start, contact_interval, is_ranged)
	_melee_hit_delay = AttackTiming.hit_delay(hit, start, sprite_fps, _attack_anim_mult)
	_attack_state_len = AttackTiming.state_duration(cols, sprite_fps, _attack_anim_mult, contact_interval)


func _plain_attack_clip() -> bool:
	return _state == State.ATTACK and _special_tex == null and _pose_override == 0


const HIT_MELEE := 0
const HIT_DIRECT := 1
const HIT_BARRIER := 2
const HIT_WARD := 3
const HIT_STRUCTURE := 4
var _structure_damage: float = 0.0
var _pending_hit_target = null
var _ward_next_ms: int = 0
var _pending_hit_kind: int = HIT_MELEE


func _in_melee_windup() -> bool:
	return _melee_hit_pending and _pending_hit_kind == HIT_MELEE


func _melee_whiff() -> void:
	if _ew_slot >= 0 and _ew_world != null:
		_ew_world.set_contact_timer(_ew_slot, MELEE_RETRY_SECONDS)
	if _plain_attack_clip():
		_enter_state(State.WALK)


func _queue_hit(delay: float, target: Node, kind: int) -> void:
	if delay <= 0.0 or _ew_bridge == null or not is_instance_valid(_ew_bridge):
		if kind == HIT_WARD:
			_apply_ward_hit()
		elif kind == HIT_STRUCTURE:
			_apply_structure_hit(target)
		elif kind == HIT_MELEE:
			_schedule_melee_hit(0.0, target)
		else:
			_apply_direct_hit(target, kind == HIT_BARRIER)
		return
	_melee_hit_pending = true
	_pending_hit_target = target
	_pending_hit_kind = kind
	_ew_bridge.schedule_hit(self, delay)


func _ew_resolve_hit() -> void:
	if not _melee_hit_pending:
		return
	_melee_hit_pending = false
	var t = _pending_hit_target
	_pending_hit_target = null
	if _pending_hit_kind == HIT_WARD:
		_apply_ward_hit()
	elif _pending_hit_kind == HIT_STRUCTURE:
		_apply_structure_hit(t)
	elif _pending_hit_kind == HIT_MELEE:
		_apply_melee_hit(t)
	else:
		_apply_direct_hit(t, _pending_hit_kind == HIT_BARRIER)


func is_attacking_now() -> bool:
	return _state == State.ATTACK


func attack_hit_delay() -> float:
	return _melee_hit_delay


func _ward_ready() -> bool:
	var now: int = Time.get_ticks_msec()
	if now < _ward_next_ms:
		return false
	_ward_next_ms = now + int(HouseSiege.creature_gap(self) * 1000.0)
	return true


func strike_ward(center: Vector2) -> bool:
	if is_dead or is_feared or is_frozen or _melee_hit_pending or _state == State.ATTACK:
		return false
	if _abilities != null and _abilities.melee_blocked():
		return false
	if not _ward_ready():
		return false
	_update_facing(center - global_position)
	var dur: float = _anim_length_for(State.ATTACK)
	_enter_state(State.ATTACK, dur if dur > 0.0 else 0.35)
	_broadcast_attack_state()
	_queue_hit(_melee_hit_delay, null, HIT_WARD)
	return true


func strike_structure(target: Node2D, damage: float) -> bool:
	if is_dead or is_feared or is_frozen or is_stunned or _melee_hit_pending or _state == State.ATTACK:
		return false
	_update_facing(target.global_position - global_position)
	var dur: float = _anim_length_for(State.ATTACK)
	_enter_state(State.ATTACK, dur if dur > 0.0 else 0.35)
	_broadcast_attack_state()
	_structure_damage = damage
	_queue_hit(_melee_hit_delay, target, HIT_STRUCTURE)
	return true


func _apply_structure_hit(target) -> void:
	if is_dead or is_feared or is_frozen or not is_instance_valid(target):
		return
	target.take_siege_damage(_structure_damage)


func _apply_ward_hit() -> void:
	if is_dead or is_feared or is_frozen:
		return
	var s: HouseSiege = HouseSiege.live
	if s == null or not is_instance_valid(s) or not s.ward_reach(global_position):
		return
	HouseSiege.absorb_hit(global_position, contact_damage)


func _schedule_melee_hit(delay: float, target_player) -> void:
	await get_tree().create_timer(delay, false).timeout
	_apply_melee_hit(target_player)


func _apply_melee_hit(target_player) -> void:
	if is_dead or not is_instance_valid(target_player):
		return
	if not target_player.has_method("take_damage"):
		return
	if is_feared or is_frozen:
		return
	if target_player.is_in_group("player_allies"):
		return
	var target_is_invisible: bool = (target_player.has_method("is_invisible_now") and target_player.is_invisible_now()) \
		or (target_player.has_method("is_indoors_now") and target_player.is_indoors_now()) \
		or (target_player.has_method("is_in_merchant_zone_now") and target_player.is_in_merchant_zone_now()) 		or target_player.get("in_limbo") == true \
		or BaseZonesScript.shelters(target_player.global_position)
	if target_is_invisible:
		return
	if HouseSiege.guards(target_player, self):
		if _ward_ready():
			_apply_ward_hit()
		return
	var d: float = global_position.distance_to(target_player.global_position)
	var true_contact_separation_now: float = (_body_radius + PLAYER_BODY_RADIUS) * GameManager.BODY_BLOCK_SCALE
	if d > true_contact_separation_now + MELEE_HIT_TOLERANCE:
		_melee_whiff()
		return
	if is_boss and not is_ranged:
		PembeWallScript.smash_path(get_tree(), global_position, target_player.global_position, 2.0)
	if _abilities != null and _abilities.handle_melee_hit(target_player):
		return
	target_player.take_damage(contact_damage, self)
	_apply_mutual_bounce(target_player)


func _apply_direct_hit(target, barrier: bool) -> void:
	if is_dead or is_feared or is_frozen or not is_instance_valid(target):
		return
	if barrier:
		if target.has_method("take_paladin_barrier_damage"):
			target.take_paladin_barrier_damage(PaladinDomeScript.boss_melee_amount(contact_damage, self), self)
	elif target is Node2D and HouseSiege.guards(target, self):
		if _ward_ready():
			_apply_ward_hit()
	elif target.has_method("take_damage"):
		target.take_damage(contact_damage, self)


func _apply_mutual_bounce(target: Node2D) -> void:
	if not is_instance_valid(target):
		return
	var dir: Vector2 = (global_position - target.global_position).normalized()
	if dir.length() < 0.1:
		dir = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
	const BOUNCE_FORCE := 140.0
	apply_knockback_force(dir, BOUNCE_FORCE)


func _apply_melee_recoil(target: Node2D) -> void:
	_apply_mutual_bounce(target)


const BOSS_XP_HEALTH_RATIO := 0.02
const BOSS_GOLD_MIN_HEALTH_RATIO := 0.00336
const BOSS_GOLD_MAX_HEALTH_RATIO := 0.00528

func apply_boss_stats(new_max_health: float, new_damage: float, scale_mult: float, tier: int = -1) -> void:
	_ew_wake()
	is_boss = true
	if tier > 0:
		_current_tier = tier
	max_health = new_max_health
	health = max_health
	contact_damage = new_damage
	if ranged_damage > 0.0 or is_ranged:
		ranged_damage = new_damage
	xp_value = round(new_max_health * BOSS_XP_HEALTH_RATIO)
	gold_min = max(1, int(new_max_health * BOSS_GOLD_MIN_HEALTH_RATIO))
	gold_max = max(gold_min + 1, int(new_max_health * BOSS_GOLD_MAX_HEALTH_RATIO))
	gold_chance = 1.0
	health_changed.emit(health, max_health)
	_scale_body(scale_mult * EntityScale.BOSS_EXTRA)


func _scale_body(scale_mult: float) -> void:
	_ew_wake()
	if frame_sprite:
		frame_sprite.scale *= scale_mult
	if anim_sprite:
		anim_sprite.scale *= scale_mult
	if body_collision and body_collision.shape:
		var shape = body_collision.shape.duplicate()
		shape.radius *= scale_mult
		body_collision.shape = shape
		_body_radius = shape.radius
	if hit_area:
		var hit_collision: CollisionShape2D = hit_area.get_node_or_null("HitCollision")
		if hit_collision and hit_collision.shape:
			var hshape = hit_collision.shape.duplicate()
			hshape.radius *= scale_mult
			hit_collision.shape = hshape
	_ew_hr_wait = 0
	_aim_lift_cache = -1.0
	if _ew_slot >= 0 and _ew_world != null:
		_ew_world.set_aim_lift(_ew_slot, get_aim_lift())


const ELITE_DEFENSE_MULT := 15.0
const ELITE_SHIELD_PROTECTION := 0.8
const ELITE_DAMAGE_MULT := 1.5
const ELITE_SCALE_MULT := 1.5
const ELITE_SPEED_MULT := 0.85
const ELITE_WALK_ANIM_MULT := 0.8
const EliteBarScript := preload("res://scripts/elite_bar.gd")
const ELITE_BAR_GAP := 8.0

var is_elite: bool = false
var _walk_anim_mult: float = 1.0


func make_elite() -> void:
	_ew_wake()
	if is_elite or is_boss:
		return
	is_elite = true
	add_to_group("elite_enemies")
	max_health *= ELITE_DEFENSE_MULT
	health = max_health
	if item_shield_max > 0.0:
		shield_protection = ELITE_SHIELD_PROTECTION
		item_shield_max *= ELITE_DEFENSE_MULT
		item_shield_hp = item_shield_max
		item_shield_changed.emit(item_shield_hp, item_shield_max)
	contact_damage *= ELITE_DAMAGE_MULT
	if ranged_damage > 0.0:
		ranged_damage *= ELITE_DAMAGE_MULT
	speed *= ELITE_SPEED_MULT
	_walk_anim_mult = ELITE_WALK_ANIM_MULT
	_scale_body(ELITE_SCALE_MULT)
	health_changed.emit(health, max_health)
	var vis: Rect2 = _visual_bounds()
	var bar: Node2D = EliteBarScript.new()
	bar.name = "EliteBar"
	add_child(bar)
	bar.setup(self, vis.position.y - ELITE_BAR_GAP)


static var _visual_bounds_cache: Dictionary = {}


const EnemyAimScript := preload("res://scripts/enemy_aim.gd")
const EnemyAimTable := preload("res://scripts/enemy_aim_table.gd")
const EnemyShotTable := preload("res://scripts/enemy_shot_table.gd")
var _aim_lift_cache: float = -1.0


func get_aim_lift() -> float:
	if _aim_lift_cache < 0.0:
		_aim_lift_cache = EnemyAimScript.lift_of_bounds(_aim_bounds()) if frame_sprite != null else 0.0
	return _aim_lift_cache


func _aim_bounds() -> Rect2:
	var tex: Texture2D = walk_texture if walk_texture else frame_sprite.texture
	var rows: Variant = EnemyAimTable.ROWS.get("%s|%d" % [tex.resource_path, cell_size]) if tex != null else null
	if rows == null:
		return _visual_bounds()
	var half: float = cell_size * 0.5 if frame_sprite.centered else 0.0
	var top: float = frame_sprite.offset.y + float((rows as Vector2i).x) - half
	var bottom: float = frame_sprite.offset.y + float((rows as Vector2i).y) - half
	return Rect2(0.0, frame_sprite.position.y + top * frame_sprite.scale.y, 1.0, (bottom - top) * frame_sprite.scale.y)


func _visual_bounds() -> Rect2:
	var fallback := Rect2(-20.0, get_overhead_bar_offset(), 40.0, -get_overhead_bar_offset())
	if frame_sprite == null:
		return fallback
	var tex: Texture2D = walk_texture if walk_texture else frame_sprite.texture
	if tex == null:
		return fallback
	var key: String = "%s|%d" % [tex.resource_path if tex.resource_path != "" else str(tex.get_rid()), cell_size]
	var used_px: Rect2i
	if _visual_bounds_cache.has(key):
		used_px = _visual_bounds_cache[key]
	else:
		var img: Image = tex.get_image()
		if img:
			if img.is_compressed():
				img.decompress()
			var size_i: Vector2i = img.get_size()
			for r in range(maxi(1, size_i.y / cell_size)):
				for c in range(maxi(1, size_i.x / cell_size)):
					var cell := Rect2i(c * cell_size, r * cell_size, cell_size, cell_size).intersection(Rect2i(Vector2i.ZERO, size_i))
					var used: Rect2i = img.get_region(cell).get_used_rect()
					if used.size.x > 0:
						used_px = used if used_px.size.x == 0 else used_px.merge(used)
		_visual_bounds_cache[key] = used_px
	if used_px.size.x == 0:
		return fallback
	var half: Vector2 = Vector2(cell_size, cell_size) * 0.5 if frame_sprite.centered else Vector2.ZERO
	var local := Rect2(frame_sprite.offset + Vector2(used_px.position) - half, Vector2(used_px.size))
	var sc: Vector2 = frame_sprite.scale
	return Rect2(frame_sprite.position + local.position * sc, local.size * sc)


func apply_tier_scaling(tier: int) -> void:
	_ew_wake()
	_current_tier = tier
	var steps: int = max(tier - 1, 0)
	if steps <= 0:
		return
	var health_mult: float = 1.0 + steps * TIER_HEALTH_RAMP_LINEAR + steps * steps * TIER_HEALTH_RAMP_QUAD
	var damage_mult: float = 1.0 + steps * TIER_DAMAGE_RAMP_LINEAR + steps * steps * TIER_DAMAGE_RAMP_QUAD
	var late_steps: int = max(steps - 1, 0)
	damage_mult += late_steps * TIER_DAMAGE_RAMP_LATE_LINEAR + late_steps * late_steps * TIER_DAMAGE_RAMP_LATE_QUAD
	if tier >= TIME_HEALTH_GROWTH_MIN_TIER:
		health_mult *= 1.0 + TIME_HEALTH_GROWTH_PER_MIN * maxf(0.0, GameManager.game_time - TIME_HEALTH_GROWTH_START) / 60.0
	health_mult *= EndlessMathScript.creature_health_mult(tier)
	damage_mult *= EndlessMathScript.creature_damage_mult(tier)
	max_health *= health_mult
	health = max_health
	contact_damage *= damage_mult
	if ranged_damage > 0.0:
		ranged_damage *= damage_mult
	speed *= 1.0 + steps * TIER_SPEED_RAMP_LINEAR
	health_changed.emit(health, max_health)


func enable_item_shield(protection: float, shield_ratio: float) -> void:
	_ew_wake()
	shield_protection = protection
	item_shield_max = max_health * shield_ratio
	item_shield_hp = item_shield_max
	item_shield_changed.emit(item_shield_hp, item_shield_max)


func drain_item_shield(ratio: float) -> float:
	if is_dead or item_shield_hp <= 0.0 or ratio <= 0.0:
		return 0.0
	var amount: float = item_shield_hp * clampf(ratio, 0.0, 1.0)
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.request_enemy_effect.rpc_id(NetworkManager._host_peer_id(), net_id, "shield_drain", ratio, 0.0, 0.0)
		return amount
	_ew_wake()
	item_shield_hp = maxf(0.0, item_shield_hp - amount)
	item_shield_regen_delay = ITEM_SHIELD_REGEN_DELAY
	item_shield_changed.emit(item_shield_hp, item_shield_max)
	_show_overhead_bar()
	return amount


func _process_item_shield(delta: float) -> void:
	if item_shield_max <= 0.0:
		return
	if item_shield_regen_delay > 0.0:
		item_shield_regen_delay -= delta
		return
	if item_shield_hp < item_shield_max:
		item_shield_hp = min(item_shield_max, item_shield_hp + item_shield_max * ITEM_SHIELD_REGEN_RATE * delta)
		item_shield_changed.emit(item_shield_hp, item_shield_max)


func apply_poison(dps_per_stack: float, max_stacks: float, duration: float) -> void:
	_ew_wake()
	if is_dead:
		return
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.request_enemy_effect.rpc_id(NetworkManager._host_peer_id(), net_id, "poison", dps_per_stack, max_stacks, duration)
		return
	var had_elements: Dictionary = {} if _in_element_apply else _element_snapshot()
	_apply_poison_stack(dps_per_stack, max_stacks, duration)
	_legacy_element_touched("zehir", had_elements)


func _dot_owner_now() -> int:
	if not NetworkManager.net_active(self) or not multiplayer.has_multiplayer_peer():
		return 0
	return dot_applier if dot_applier > 0 else multiplayer.get_unique_id()


static func _top_owner(weights: Dictionary) -> int:
	var best: int = 0
	var best_weight: float = -1.0
	for who in weights:
		if float(weights[who]) > best_weight:
			best_weight = float(weights[who])
			best = int(who)
	return best


func _poison_owner_weights() -> Dictionary:
	var weights: Dictionary = _poison_expired_weights.duplicate()
	for i in range(_poison_stack_dps.size()):
		var who: int = _poison_stack_owner[i]
		weights[who] = float(weights.get(who, 0.0)) + _poison_stack_dps[i]
	return weights


func _apply_poison_stack(dps_per_stack: float, max_stacks: float, duration: float) -> void:
	_ew_wake()
	var stack_cap: int = clampi(int(round(max_stacks)), 1, POISON_HARD_CAP)
	var who: int = _dot_owner_now()
	if _poison_stack_time.size() >= stack_cap:
		var oldest: int = 0
		for i in range(1, _poison_stack_time.size()):
			if _poison_stack_time[i] < _poison_stack_time[oldest]:
				oldest = i
		_poison_stack_time[oldest] = duration
		_poison_stack_dps[oldest] = dps_per_stack
		_poison_stack_owner[oldest] = who
	else:
		if _poison_stack_time.is_empty():
			_poison_tick_timer = POISON_TICK_INTERVAL
			_poison_pending_dt = 0.0
			_poison_expired_weights.clear()
		_poison_stack_time.append(duration)
		_poison_stack_dps.append(dps_per_stack)
		_poison_stack_owner.append(who)
	if not _poison_status_fx or not is_instance_valid(_poison_status_fx):
		_poison_status_fx = PoisonStatusFxScene.instantiate()
		_poison_status_fx.position = Vector2(0, get_overhead_bar_offset() * 0.5)
		add_child(_poison_status_fx)
		_apply_poison_fx_budget()
		if NetworkManager.net_active(self) and NetworkManager.is_host:
			var net_id: int = int(get_meta("network_enemy_id", 0))
			if net_id > 0:
				NetworkManager.broadcast_enemy_vfx.rpc(net_id, "poison_start")


func _spawn_poison_status_fx() -> void:
	if not _poison_status_fx or not is_instance_valid(_poison_status_fx):
		_poison_status_fx = PoisonStatusFxScene.instantiate()
		_poison_status_fx.position = Vector2(0, get_overhead_bar_offset() * 0.5)
		add_child(_poison_status_fx)
		_apply_poison_fx_budget()

const POISON_STATUS_FX_MAX := 12


func _apply_poison_fx_budget() -> void:
	var fx: Node2D = _poison_status_fx
	if fx == null or not is_instance_valid(fx):
		return
	if get_tree().get_node_count_in_group(&"poison_status_fx_visible") >= POISON_STATUS_FX_MAX:
		fx.visible = false
		if fx is AnimatedSprite2D:
			(fx as AnimatedSprite2D).stop()
	else:
		fx.add_to_group(&"poison_status_fx_visible")


func _remove_poison_status_fx() -> void:
	if _poison_status_fx and is_instance_valid(_poison_status_fx):
		_poison_status_fx.queue_free()
		_poison_status_fx = null


func _spawn_burn_status_fx() -> void:
	if not _burn_status_fx or not is_instance_valid(_burn_status_fx):
		_burn_status_fx = BurnStatusFxScene.instantiate()
		_burn_status_fx.position = Vector2.ZERO
		add_child(_burn_status_fx)
		var sizzle := Timer.new()
		sizzle.wait_time = BURN_TICK_INTERVAL
		sizzle.autostart = true
		sizzle.timeout.connect(_play_burn_sizzle)
		_burn_status_fx.add_child(sizzle)
		_play_burn_sizzle()


func _play_burn_sizzle() -> void:
	if not is_dead and is_inside_tree() and _burn_status_fx != null and is_instance_valid(_burn_status_fx):
		BurnSfx.ensure_loop(_burn_status_fx)

func _remove_burn_status_fx() -> void:
	if _burn_status_fx and is_instance_valid(_burn_status_fx):
		BurnSfx.release_loop(_burn_status_fx)
		_burn_status_fx.queue_free()
		_burn_status_fx = null


func _spawn_slow_status_fx(_fx_duration: float = SLOW_FX_DEFAULT_DURATION) -> void:
	return

func _remove_slow_status_fx() -> void:
	_slow_fx_time_left = 0.0
	if _slow_status_fx and is_instance_valid(_slow_status_fx):
		_slow_status_fx.queue_free()
		_slow_status_fx = null

func _spawn_freeze_status_fx(duration: float = FREEZE_DURATION) -> void:
	if not _freeze_status_fx or not is_instance_valid(_freeze_status_fx):
		_freeze_status_fx = FreezeStatusFxScene.instantiate()
		add_child(_freeze_status_fx)
	if _freeze_status_fx.has_method("setup"):
		_freeze_status_fx.setup(duration, _body_radius)

func _remove_freeze_status_fx() -> void:
	if _freeze_status_fx and is_instance_valid(_freeze_status_fx):
		_freeze_status_fx.queue_free()
		_freeze_status_fx = null


func _spawn_stun_status_fx(duration: float) -> void:
	if not _stun_status_fx or not is_instance_valid(_stun_status_fx):
		_stun_status_fx = StunStatusFxScene.instantiate()
		add_child(_stun_status_fx)
		if _stun_status_fx.has_method("setup"):
			_stun_status_fx.setup(duration)

func _remove_stun_status_fx() -> void:
	if _stun_status_fx and is_instance_valid(_stun_status_fx):
		_stun_status_fx.queue_free()
		_stun_status_fx = null


func try_shaman_weapon_burn() -> bool:
	_ew_wake()
	var dealer: Node = get_tree().get_first_node_in_group("player")
	if not (dealer and "damage_bonus" in dealer and dealer is Node2D):
		return false
	for totem in get_tree().get_nodes_in_group("shaman_totems"):
		if not is_instance_valid(totem) or not (totem is Node2D):
			continue
		var totem_r: float = float(totem.get("totem_radius")) if "totem_radius" in totem else 0.0
		if totem_r <= 0.0:
			continue
		if (totem as Node2D).global_position.distance_to((dealer as Node2D).global_position) <= totem_r:
			apply_burn(float(dealer.damage_bonus) * 0.10, 3.0, "dot:shaman_pasif")
			return true
	return false


func apply_burn(tick_damage: float, duration: float, bl_tag: String = "") -> void:
	_ew_wake()
	if is_dead or tick_damage <= 0.0:
		return
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.request_enemy_effect.rpc_id(NetworkManager._host_peer_id(), net_id, "burn", tick_damage, 0.0, duration)
		return
	var had_elements: Dictionary = {} if _in_element_apply else _element_snapshot()
	if tick_damage >= burn_tick_damage:
		_burn_bl_tag = bl_tag
		_burn_owner = _dot_owner_now()
	burn_tick_damage = max(burn_tick_damage, tick_damage)
	burn_time_left = max(burn_time_left, duration)
	if _burn_tick_timer <= 0.0:
		_burn_tick_timer = BURN_TICK_INTERVAL
	if not _burn_status_fx or not is_instance_valid(_burn_status_fx):
		_burn_status_fx = BurnStatusFxScene.instantiate()
		_burn_status_fx.position = Vector2.ZERO
		add_child(_burn_status_fx)
		_play_burn_sizzle()
		if NetworkManager.net_active(self) and NetworkManager.is_host:
			var net_id: int = int(get_meta("network_enemy_id", 0))
			if net_id > 0:
				NetworkManager.broadcast_enemy_vfx.rpc(net_id, "burn_start")
	_legacy_element_touched("yanma", had_elements)


func _process_burn(delta: float) -> void:
	if burn_time_left <= 0.0:
		return
	burn_time_left -= delta
	_burn_tick_timer -= delta
	if _burn_tick_timer <= 0.0:
		_burn_tick_timer += BURN_TICK_INTERVAL
		_play_burn_sizzle()
		_take_dot_damage(burn_tick_damage * float(maxi(1, _burn_stacks)), 0.0, _burn_bl_tag if _burn_bl_tag != "" else "dot:yanma", BURN_TICK_INTERVAL, _burn_owner)
	if burn_time_left <= 0.0:
		burn_tick_damage = 0.0
		_burn_stacks = 0
		_burn_boost_n = 0
		_burn_boost_base = 0.0
		_burn_bl_tag = ""
		_burn_owner = 0
		if _burn_status_fx and is_instance_valid(_burn_status_fx):
			BurnSfx.release_loop(_burn_status_fx)
			_burn_status_fx.queue_free()
			_burn_status_fx = null
			if NetworkManager.net_active(self) and NetworkManager.is_host:
				var net_id: int = int(get_meta("network_enemy_id", 0))
				if net_id > 0:
					NetworkManager.broadcast_enemy_vfx.rpc(net_id, "burn_stop")


func get_poison_stack_count() -> int:
	return _poison_stack_time.size()


func is_poisoned() -> bool:
	return _poison_status_fx != null and is_instance_valid(_poison_status_fx)


func _process_poison(delta: float) -> void:
	if _poison_stack_time.is_empty():
		return
	_poison_pending_dt += delta
	if _poison_pending_dt < POISON_STEP and _poison_tick_timer > _poison_pending_dt:
		return
	delta = _poison_pending_dt
	_poison_pending_dt = 0.0
	for i in range(_poison_stack_time.size() - 1, -1, -1):
		var active_dt: float = minf(delta, _poison_stack_time[i])
		_poison_damage_accum += _poison_stack_dps[i] * active_dt
		_poison_stack_time[i] -= delta
		if _poison_stack_time[i] <= 0.0:
			var gone: int = _poison_stack_owner[i]
			_poison_expired_weights[gone] = float(_poison_expired_weights.get(gone, 0.0)) + _poison_stack_dps[i]
			_poison_stack_time.remove_at(i)
			_poison_stack_dps.remove_at(i)
			_poison_stack_owner.remove_at(i)
	_poison_tick_timer -= delta
	var all_expired: bool = _poison_stack_time.is_empty()
	var weights: Dictionary = {}
	if _poison_tick_timer <= 0.0 or all_expired:
		weights = _poison_owner_weights()
		_poison_expired_weights.clear()
	if _poison_tick_timer <= 0.0:
		_poison_tick_timer += POISON_TICK_INTERVAL
		var whole_damage: float = floorf(_poison_damage_accum)
		if whole_damage >= 1.0:
			_poison_damage_accum -= whole_damage
			_take_dot_split(whole_damage, 1.0 if _poison_true else 0.0, "dot:zehir", POISON_TICK_INTERVAL, weights)
	if all_expired:
		var rest_damage: float = roundf(_poison_damage_accum)
		_poison_damage_accum = 0.0
		if rest_damage >= 1.0:
			_take_dot_split(rest_damage, 1.0 if _poison_true else 0.0, "dot:zehir", 0.0, weights)
		if _poison_status_fx and is_instance_valid(_poison_status_fx):
			_poison_status_fx.queue_free()
			_poison_status_fx = null
			if NetworkManager.net_active(self) and NetworkManager.is_host:
				var net_id: int = int(get_meta("network_enemy_id", 0))
				if net_id > 0:
					NetworkManager.broadcast_enemy_vfx.rpc(net_id, "poison_stop")


func apply_mark_stack(max_stacks: int) -> void:
	_ew_wake()
	if is_dead:
		return
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.request_enemy_effect.rpc_id(NetworkManager._host_peer_id(), net_id, "mark", float(max_stacks), 0.0, 0.0)
		mark_stacks = min(mark_stacks + MARK_STACKS_PER_HIT, max_stacks)
		_mark_timer = MARK_DURATION
		return
	mark_stacks = min(mark_stacks + MARK_STACKS_PER_HIT, max_stacks)
	_mark_timer = MARK_DURATION


func get_mark_damage_mult() -> float:
	return 1.0 + mark_stacks * MARK_PERCENT_PER_STACK


func _process_mark(delta: float) -> void:
	if mark_stacks <= 0:
		return
	_mark_timer -= delta
	if _mark_timer <= 0.0:
		mark_stacks = 0


const ElementReactions := preload("res://scripts/element_reactions.gd")
const EnchantFxScript := preload("res://scripts/enchant_fx.gd")
const ShockStatusFxScript := preload("res://scripts/fx_shock_status.gd")
const EnchantAreaScript := preload("res://scripts/enchant_area.gd")
const SHOCK_JUMP_RANGE := 200.0
const SHOCK_JUMP_MIN_INTERVAL_MSEC := 120
const CRACK_DAMAGE_PER_STACK := 0.10

var _reaction_cd: Dictionary = {}
var _reaction_ap: float = 0.0
var _reaction_power: float = 0.0
var _reaction_peer: int = 0
var _in_element_apply: bool = false
var shock_time_left: float = 0.0
var _shock_jump: float = 0.0
var _shock_jumps: int = 1
var _shock_spark: float = 0.0
var _shock_spark_timer: float = 0.0
var _shock_ap: float = 0.0
var _shock_peer: int = 0
var _shock_death_bolt: bool = false
var _shock_fx: Node2D = null
var _shock_last_jump_msec: int = 0
var _sleep_time: float = 0.0
var _sleep_break: bool = true
var _sleep_bonus: float = 0.0
var _sleep_vuln: float = 0.0
var _sleep_wake_slow: float = 0.0
var crack_stacks: int = 0
var _burn_stacks: int = 0
var _burn_boost_n: int = 0
var _burn_boost_base: float = 0.0
var _burn_boost_msec: int = 0
var _burn_bl_tag: String = ""
var _infected: bool = false
var _conductive: bool = false
var _blood_current: bool = false
var _bleed_double_until_msec: int = 0
var _plague: Dictionary = {}
var _plague_cough_timer: float = 2.0
var _death_poison_burst: Dictionary = {}
var _enchant_flags: Dictionary = {}
var _bleed_interval: float = BLEED_TICK_INTERVAL
var _poison_true: bool = false
var _mark_duration: float = MARK_DURATION
var _mark_pct: float = MARK_PERCENT_PER_STACK
var _boss_chill_required: int = BOSS_CHILL_HITS_REQUIRED
var _vuln_pct: float = 0.0
var _shield_break_pct: float = 0.0
var _shield_break_until_msec: int = 0
var _vuln_until_msec: int = 0
var _weaken_pct: float = 0.0
var _weaken_until_msec: int = 0
var _contagious_timer: float = 0.0
var _linger_slow: float = 0.0
var _refreeze_ready_msec: int = 0


func _apply_vuln(pct: float, duration: float) -> void:
	_vuln_pct = maxf(_vuln_pct if Time.get_ticks_msec() < _vuln_until_msec else 0.0, pct)
	_vuln_until_msec = Time.get_ticks_msec() + int(duration * 1000.0)


func apply_element(kind: String, p: Dictionary) -> void:
	_ew_wake()
	if is_dead or is_ability_invisible:
		return
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.request_enemy_element.rpc_id(NetworkManager._host_peer_id(), net_id, kind, p)
		return
	var peer: int = multiplayer.get_unique_id() if (NetworkManager.net_active(self) and multiplayer.has_multiplayer_peer()) else 0
	apply_element_host(kind, p, peer)


func apply_element_host(kind: String, p: Dictionary, attacker_peer: int) -> void:
	_ew_wake()
	if is_dead:
		return
	if p.has("ap"):
		_reaction_ap = float(p["ap"])
		_reaction_power = float(p.get("rp", 0.0))
		_reaction_peer = attacker_peer
	var had: Dictionary = _element_snapshot()
	var element: String = ""
	var prev_applier: int = dot_applier
	if attacker_peer > 0:
		dot_applier = attacker_peer
	_in_element_apply = true
	match kind:
		"poison":
			if bool(p.get("kobra", false)):
				_kobra_strike(attacker_peer)
			var dps: float = float(p.get("dps", 1.0))
			var cap: float = float(p.get("cap", 20.0))
			var dur: float = float(p.get("dur", 10.0))
			for i in range(clampi(int(p.get("stacks", 1)), 1, 50)):
				apply_poison(dps, cap, dur)
			if p.has("plague"):
				_plague = (p["plague"] as Dictionary).duplicate()
				_plague["peer"] = attacker_peer
				_plague["dps"] = dps
				_plague["cap"] = cap
				_plague["dur"] = dur
			if int(p.get("death_burst", 0)) > 0:
				_death_poison_burst = {"stacks": int(p["death_burst"]), "dps": dps, "cap": cap, "dur": dur, "peer": attacker_peer}
			if bool(p.get("true_dmg", false)):
				_poison_true = true
			_store_flag(p, "death_cloud", attacker_peer, {"dps": dps})
			element = "zehir"
		"burn":
			_apply_burn_stack(float(p.get("tick", 1.0)), float(p.get("dur", 3.0)), int(p.get("max_stacks", 1)))
			_store_flag(p, "burn_spread", attacker_peer, {"tick": float(p.get("tick", 1.0)), "dur": float(p.get("dur", 3.0))})
			_store_flag(p, "burn_death_blast", attacker_peer, {})
			if p.has("steam"):
				_enchant_flags["steam"] = (p["steam"] as Dictionary).duplicate()
				_enchant_flags["steam"]["peer"] = attacker_peer
			element = "yanma"
		"bleed":
			var before: int = bleed_stacks
			apply_bleed(float(p.get("tick", 1.0)), int(p.get("stacks", 1)), int(p.get("cap", 10)))
			if bool(p.get("fast", false)):
				_bleed_interval = BLEED_TICK_INTERVAL * 0.5
			_store_flag(p, "bleed_transfer", attacker_peer, {"tick": float(p.get("tick", 1.0)), "cap": int(p.get("cap", 10))})
			_store_flag(p, "bleed_death_blast", attacker_peer, {})
			_store_flag(p, "bleed_kill", attacker_peer, {})
			if bool(p.get("burst", false)) and int(bleed_stacks / 10) > int(before / 10):
				_bleed_burst(attacker_peer, float(p.get("ap", 10.0)) * float(p.get("burst_pct", 0.5)))
			element = "kanama"
		"shock":
			_apply_shock_host(p, attacker_peer)
			element = "sok"
		"freeze":
			var freeze_dur: float = float(p.get("dur", 3.0))
			var lockout: float = float(p.get("lockout", 0.0))
			var locked: bool = lockout > 0.0 and ((is_frozen and not is_stunned) or Time.get_ticks_msec() < _refreeze_ready_msec)
			if not is_boss:
				if not locked:
					apply_freeze_full(freeze_dur)
					if lockout > 0.0:
						_refreeze_ready_msec = Time.get_ticks_msec() + int((freeze_dur + lockout) * 1000.0)
					if float(p.get("vuln", 0.0)) > 0.0:
						_apply_vuln(float(p["vuln"]), freeze_dur)
			elif int(p.get("boss_hits", 0)) > 0:
				_boss_chill_required = mini(_boss_chill_required, int(p["boss_hits"]))
			if float(p.get("linger_slow", 0.0)) > 0.0:
				_linger_slow = float(p["linger_slow"])
			_store_flag(p, "contagious", attacker_peer, {})
			_store_flag(p, "frozen_shards", attacker_peer, {"freeze": bool(p.get("shards_freeze", false))})
			element = "" if locked else "donma"
		"shatter":
			_try_shatter(p, attacker_peer)
		"mark":
			_mark_duration = maxf(_mark_duration, float(p.get("dur", MARK_DURATION)))
			_mark_pct = maxf(_mark_pct, float(p.get("pct", MARK_PERCENT_PER_STACK)))
			var cap_m: int = int(p.get("cap", 20))
			mark_stacks = mini(mark_stacks + int(p.get("stacks", 1)), cap_m)
			_mark_timer = _mark_duration
			_store_flag(p, "decree", attacker_peer, {})
			_store_flag(p, "mark_transfer", attacker_peer, {"cap": cap_m})
			_store_flag(p, "mark_soul", attacker_peer, {})
			_store_flag(p, "mark_death_blast", attacker_peer, {})
			_check_decree()
		"vuln":
			_apply_vuln(float(p.get("pct", 0.2)), float(p.get("dur", 2.0)))
		"weaken":
			_weaken_pct = maxf(_weaken_pct if Time.get_ticks_msec() < _weaken_until_msec else 0.0, clampf(float(p.get("pct", 0.2)), 0.0, 0.9))
			_weaken_until_msec = Time.get_ticks_msec() + int(float(p.get("dur", 3.0)) * 1000.0)
		"shield_break":
			_shield_break_pct = maxf(_shield_break_pct if Time.get_ticks_msec() < _shield_break_until_msec else 0.0, float(p.get("pct", 0.3)))
			_shield_break_until_msec = Time.get_ticks_msec() + int(float(p.get("dur", 1.0)) * 1000.0)
		"evo_gold":
			_enchant_flags["evo_gold"] = {"peer": attacker_peer, "until": Time.get_ticks_msec() + int(float(p.get("dur", 0.6)) * 1000.0)}
		"evo_kill":
			_enchant_flags["evo_kill"] = {"peer": attacker_peer, "event": str(p.get("event", "")),
				"until": Time.get_ticks_msec() + int(float(p.get("dur", 0.6)) * 1000.0)}
		"combo_mark":
			var cm: Dictionary = _enchant_flags.get("combo_marks", {})
			cm["%d:%d" % [attacker_peer, int(p.get("n", 0))]] = {"peer": attacker_peer, "n": int(p.get("n", 0)),
				"until": Time.get_ticks_msec() + int(float(p.get("dur", 3.0)) * 1000.0)}
			_enchant_flags["combo_marks"] = cm
		"chain_bomb":
			_enchant_flags["chain_bomb"] = {"peer": attacker_peer, "ap": float(p.get("ap", 10.0)),
				"until": Time.get_ticks_msec() + int(float(p.get("dur", 0.6)) * 1000.0), "gold": float(p.get("gold", 0.03))}
		"fear":
			apply_fear_wander(float(p.get("dur", 2.0)), false)
		"root":
			if is_boss:
				apply_slow(0.9, float(p.get("dur", 2.0)) * 0.5, true)
			else:
				apply_root(float(p.get("dur", 2.0)))
		"knock":
			apply_knockback_distance(Vector2(p.get("dir", Vector2.RIGHT)), float(p.get("dist", 60.0)))
		"sleep":
			_apply_sleep_host(p)
		"crack":
			crack_stacks += maxi(1, int(p.get("stacks", 1)))
		"combo_pop":
			_combo_pop(p, attacker_peer)
		"combo_amp":
			_combo_amp(p)
		"combo_extend":
			_combo_extend(float(p.get("sec", 0.2)), float(p.get("cap", 2.0)))
		"combo_spread":
			_combo_spread(p, attacker_peer)
		"combo_thaw":
			_end_freeze_now()
			_slow_timer = 0.0
			_slow_percent = 0.0
			_linger_slow = 0.0
			_remove_frost_chill_fx()
		"combo_burn_boost":
			_combo_burn_boost(p)
		"combo_execute":
			_combo_execute(float(p.get("pct", 0.08)), attacker_peer)
		"combo_chain":
			var old_cc: Dictionary = _enchant_flags.get("combo_chain", {})
			if old_cc.is_empty() or Time.get_ticks_msec() > int(old_cc["until"]) or float(old_cc["ap"]) <= float(p.get("ap", 10.0)):
				_enchant_flags["combo_chain"] = {"peer": attacker_peer, "ap": float(p.get("ap", 10.0)), "r": float(p.get("r", 70.0)),
					"depth": int(p.get("depth", 1)), "decay": float(p.get("decay", 0.7)), "fx": str(p.get("fx", "fire")),
					"elem": p.get("elem", {}), "n": int(p.get("n", 0)),
					"until": Time.get_ticks_msec() + int(float(p.get("dur", 1.5)) * 1000.0)}
		"stun":
			apply_stun(float(p.get("dur", 0.5)))
		"slow":
			apply_slow(float(p.get("pct", 0.3)), float(p.get("dur", 2.0)), bool(p.get("boss", false)))
			if bool(p.get("chill", false)) and (not is_boss or bool(p.get("boss", false))):
				_apply_chill_tint_host(float(p.get("dur", 2.0)))
		"frost_slow":
			_apply_frost_slow_host(float(p.get("pct", FROST_SLOW_MAX)), float(p.get("dur", 6.0)))
	_in_element_apply = false
	if element != "" and not bool(p.get("quiet", false)):
		ElementReactions.resolve(self, element, had)
	dot_applier = prev_applier


func _store_flag(p: Dictionary, key: String, peer: int, extra: Dictionary) -> void:
	if not bool(p.get(key, false)):
		return
	var d: Dictionary = extra.duplicate()
	d["peer"] = peer
	d["ap"] = float(p.get("ap", 10.0))
	d["power"] = float(p.get("power", 1.0))
	_enchant_flags[key] = d


func _bleed_burst(peer: int, dmg: float) -> void:
	var tree: SceneTree = get_tree()
	var pos: Vector2 = global_position
	for v in Enemy.get_enemies_near(tree, pos, 60.0):
		if is_instance_valid(v) and not v.is_dead:
			if peer > 0:
				v.last_attacker_peer_id = peer
			v._take_dot_damage(dmg)
	_notify_enchant_owner(peer, "heal", {"amount": dmg * 0.05})
	EnchantFxScript.play(tree, "burst", pos, {"palette": "fire", "count": 14, "speed": 110.0, "life": 0.4})
	EnchantFxScript.play(tree, "ring", pos, {"radius": 60.0, "color": Color(0.9, 0.2, 0.25)})


func _check_decree() -> void:
	if not _enchant_flags.has("decree") or mark_stacks < 50 or is_dead or max_health <= 0.0:
		return
	if health / max_health >= 0.15:
		return
	var f: Dictionary = _enchant_flags["decree"]
	if int(f["peer"]) > 0:
		last_attacker_peer_id = int(f["peer"])
	if is_boss:
		if not bool(f.get("used", false)):
			f["used"] = true
			_take_dot_damage(float(f["ap"]) * 2.0 * float(f["power"]))
		return
	EnchantFxScript.play(get_tree(), "text", global_position, {"text": "İnfaz", "color": Color("#c98cff")})
	_take_dot_damage(health + 1.0)


func _try_shatter(p: Dictionary, peer: int) -> void:
	if is_boss or is_dead or not (is_frozen and not is_stunned) or max_health <= 0.0:
		return
	if health / max_health > float(p.get("th", 0.15)):
		return
	var tree: SceneTree = get_tree()
	var pos: Vector2 = global_position
	var ap: float = float(p.get("ap", 10.0)) * float(p.get("power", 1.0))
	if peer > 0:
		last_attacker_peer_id = peer
	EnchantFxScript.play(tree, "burst", pos, {"palette": "spark", "count": 26, "speed": 210.0, "life": 0.5})
	EnchantFxScript.play(tree, "text", pos, {"text": "Paramparça", "color": Color("#bfe6ff")})
	var shards: int = int(p.get("shards", 0))
	var freeze_r: float = float(p.get("freeze_aoe", 0.0))
	_take_dot_damage(health + 1.0)
	for v in ElementReactions._nearest(tree, self, pos, 140.0, shards):
		if peer > 0:
			v.last_attacker_peer_id = peer
		v._take_dot_damage(ap * 0.4)
		EnchantFxScript.play(tree, "chain", pos, {"to": v.global_position, "color": Color(0.75, 0.9, 1.0)})
	if freeze_r > 0.0:
		for v in Enemy.get_enemies_near(tree, pos, freeze_r):
			if is_instance_valid(v) and not v.is_dead and v != self:
				v.apply_freeze_full(2.0)
	if bool(p.get("throne", false)):
		_notify_enchant_owner(peer, "shatter", {})


func _element_snapshot() -> Dictionary:
	return {
		"yanma": burn_time_left > 0.0,
		"donma": is_frozen and not is_stunned,
		"zehir": not _poison_stack_time.is_empty(),
		"kanama": bleed_stacks > 0,
		"sok": shock_time_left > 0.0,
	}


func _legacy_element_touched(element: String, had: Dictionary) -> void:
	if _in_element_apply or had.is_empty():
		return
	ElementReactions.resolve(self, element, had)


func _reaction_attack_power() -> float:
	if _reaction_ap > 0.0:
		return _reaction_ap
	var p: Node = get_tree().get_first_node_in_group("player")
	return float(p.get("damage_bonus")) if p and "damage_bonus" in p else 10.0


func _reaction_damage(amount: float) -> void:
	if amount <= 0.0 or is_dead:
		return
	if _reaction_peer > 0:
		last_attacker_peer_id = _reaction_peer
	_take_dot_damage(amount)


func _end_freeze_now() -> void:
	if is_frozen and not is_stunned:
		_freeze_timer = 0.0
		_process_freeze(0.0)


func _poison_dps_total() -> float:
	var s: float = 0.0
	for d in _poison_stack_dps:
		s += d
	return s


func _poison_dps_average() -> float:
	return _poison_dps_total() / float(_poison_stack_dps.size()) if _poison_stack_dps.size() > 0 else 0.0


func _extend_poison(seconds: float) -> void:
	_ew_wake()
	if seconds <= 0.0:
		return
	for i in range(_poison_stack_time.size()):
		_poison_stack_time[i] += seconds


var _combo_ext_total: float = 0.0


func combo_dot_left(what: String) -> float:
	if what == "burn":
		if burn_time_left <= 0.0:
			return 0.0
		return burn_tick_damage * float(maxi(1, _burn_stacks)) * ceilf(burn_time_left / BURN_TICK_INTERVAL - 0.001)
	var s: float = _poison_damage_accum
	for i in range(_poison_stack_time.size()):
		s += _poison_stack_dps[i] * maxf(0.0, _poison_stack_time[i])
	return s


func _combo_dot_clear(what: String) -> void:
	if what == "burn":
		if burn_time_left > 0.0:
			burn_time_left = 0.0001
			_burn_tick_timer = BURN_TICK_INTERVAL
		return
	for i in range(_poison_stack_time.size()):
		_poison_stack_time[i] = 0.0001
	_poison_damage_accum = 0.0
	_poison_tick_timer = POISON_TICK_INTERVAL


func _combo_pop(p: Dictionary, peer: int) -> void:
	var what: String = str(p.get("what", "burn"))
	var amount: float = combo_dot_left(what) * float(p.get("pct", 1.0))
	if amount < 1.0:
		return
	_combo_dot_clear(what)
	var pos: Vector2 = global_position
	var splash: int = int(p.get("splash", 0))
	if splash > 0:
		var exclude: Array = [self]
		for i in range(splash):
			var best: Node2D = null
			var best_d: float = INF
			for e in Enemy.get_enemies_near(get_tree(), pos, float(p.get("r", 80.0))):
				if not is_instance_valid(e) or e.get("is_dead") == true or exclude.has(e):
					continue
				var d: float = e.global_position.distance_squared_to(pos)
				if d < best_d:
					best_d = d
					best = e
			if best == null:
				break
			exclude.append(best)
			EnchantFxScript.play(get_tree(), "poison_leap" if what == "poison" else "chain", pos,
				{"to": best.global_position, "time": 0.22, "color": Color(1.0, 0.6, 0.2)})
			best.take_damage_host(amount * float(p.get("splash_pct", 0.5)), false, 0.0, peer)
	take_damage_host(amount, false, 0.0, peer)


func _combo_burn_boost(p: Dictionary) -> void:
	if burn_time_left <= 0.0 or is_dead:
		return
	_ew_wake()
	var now: int = Time.get_ticks_msec()
	if now - _burn_boost_msec < int(float(p.get("gap", 0.5)) * 1000.0) or _burn_boost_n >= int(p.get("cap", 4)):
		return
	_burn_boost_msec = now
	if _burn_boost_n == 0:
		_burn_boost_base = burn_tick_damage
	_burn_boost_n += 1
	burn_tick_damage = maxf(burn_tick_damage, _burn_boost_base * (1.0 + float(p.get("pct", 0.25)) * float(_burn_boost_n)))
	burn_time_left += float(p.get("ext", 0.5))


func _combo_amp(p: Dictionary) -> void:
	var pct: float = float(p.get("pct", 0.2))
	if str(p.get("what", "poison")) == "burn":
		if burn_time_left <= 0.0:
			return
		burn_time_left += float(p.get("ext", 0.0))
		burn_tick_damage *= 1.0 + pct
		return
	if _poison_stack_time.is_empty():
		return
	var dur: float = float(p.get("dur", -1.0))
	var left: float = 0.0
	for t in _poison_stack_time:
		left = maxf(left, t)
	dur = left if dur <= 0.0 else minf(dur, left)
	if dur <= 0.0:
		return
	var added_dps: float = _poison_dps_total() * pct
	if _poison_stack_time.size() >= POISON_CHAIN_CAP:
		var longest: int = 0
		for i in range(1, _poison_stack_time.size()):
			if _poison_stack_time[i] > _poison_stack_time[longest]:
				longest = i
		_poison_stack_dps[longest] += added_dps * dur / maxf(dur, _poison_stack_time[longest])
		return
	_poison_stack_time.append(dur)
	_poison_stack_dps.append(added_dps)
	_poison_stack_owner.append(_dot_owner_now())


func _combo_extend(sec: float, cap: float) -> void:
	if _poison_stack_time.is_empty():
		_combo_ext_total = 0.0
		return
	var add: float = minf(sec, cap - _combo_ext_total)
	if add <= 0.0:
		return
	_combo_ext_total += add
	_extend_poison(add)


func _combo_spread(p: Dictionary, peer: int) -> void:
	if _poison_stack_time.is_empty():
		return
	var left: float = 0.0
	for t in _poison_stack_time:
		left = maxf(left, t)
	var dur: float = left * float(p.get("dur_pct", 0.5))
	var dps: float = _poison_dps_average()
	if dur <= 0.2 or dps <= 0.0:
		return
	var n: int = 0
	for e in Enemy.get_enemies_near(get_tree(), global_position, float(p.get("r", 60.0))):
		if n >= int(p.get("count", 3)):
			break
		if not is_instance_valid(e) or e == self or e.get("is_dead") == true:
			continue
		n += 1
		EnchantFxScript.play(get_tree(), "poison_leap", global_position, {"to": e.global_position, "time": 0.22})
		e.apply_element_host("poison", {"dps": dps, "cap": 1.0, "dur": dur, "stacks": 1, "quiet": true}, peer)


const COMBO_CHAIN_PER_SEC := 18
const ComboBoomScript := preload("res://scripts/combo_boom.gd")
const COMBO_CHAIN_SHEETS := {"fire": "kb_ates", "venom": "zehir_sivi", "arc": "kb_mor", "blood": "kb_kan", "volt": "kb_volt"}
static var _cc_window: int = 0
static var _cc_used: int = 0


static func combo_chain_ok() -> bool:
	var now: int = Time.get_ticks_msec()
	if now - _cc_window >= 1000:
		_cc_window = now
		_cc_used = 0
	if _cc_used >= COMBO_CHAIN_PER_SEC:
		return false
	_cc_used += 1
	return true


static func combo_chain_fx(tree: SceneTree, pos: Vector2, fx: String, r: float) -> void:
	if fx == "ice":
		var sheet: String = "buz_patlama_52" if r <= 52.5 else ("buz_patlama_70" if r <= 70.5 else "buz_patlama_88")
		EnchantFxScript.play(tree, "sprite", pos, {"sheet": sheet, "scale": Vector2.ONE / 1.212})
		return
	var sheet2: String = str(COMBO_CHAIN_SHEETS.get(fx, "kb_ates"))
	EnchantFxScript.play(tree, "sprite", pos, ComboBoomScript.data(ComboBoomScript.sheet_for(sheet2, r), r) if ComboBoomScript.handles(sheet2) else {"sheet": sheet2, "z": 9})


static func combo_chain_burst(tree: SceneTree, pos: Vector2, cc: Dictionary) -> void:
	if tree == null or tree.current_scene == null:
		return
	var r: float = float(cc.get("r", 70.0))
	var fx: String = str(cc.get("fx", "fire"))
	combo_chain_fx(tree, pos, fx, r)
	var peer: int = int(cc.get("peer", 0))
	var depth: int = int(cc.get("depth", 1)) - 1
	var decay: float = float(cc.get("decay", 0.7))
	var dmg: float = float(cc.get("ap", 10.0))
	var elem: Dictionary = cc.get("elem", {})
	var n: int = int(cc.get("n", 0))
	var hit_count: int = 0
	for v in Enemy.get_enemies_near(tree, pos, r):
		if not is_instance_valid(v) or v.is_dead:
			continue
		if depth > 0:
			v.apply_element_host("combo_chain", {"ap": dmg * decay, "r": r, "depth": depth, "decay": decay, "fx": fx, "elem": elem,
				"n": n, "dur": 0.8}, peer)
		if not elem.is_empty():
			v.apply_element_host(str(elem.get("kind", "")), elem.get("p", {}), peer)
		if peer > 0:
			v.last_attacker_peer_id = peer
		v.take_damage_host(dmg, false, 0.0, peer)
		hit_count += 1
	var local_id: int = tree.root.multiplayer.get_unique_id() if (NetworkManager.net_active(tree.current_scene) and tree.root.multiplayer.has_multiplayer_peer()) else 0
	if n > 0 and (not NetworkManager.net_active(tree.current_scene) or peer <= 0 or peer == local_id):
		BalanceLogScript.on_util("c:%d" % n, "tetik", 1.0)
		if hit_count > 0:
			BalanceLogScript.on_util("c:%d" % n, "hasar", dmg * float(hit_count))


func _combo_execute(pct: float, peer: int) -> void:
	if is_boss or is_elite or max_health <= 0.0 or health > max_health * pct:
		return
	EnchantFxScript.play(get_tree(), "sprite", global_position, {"sheet": "crystal_burst", "scale": Vector2(0.8, 0.8)})
	take_damage_host(health + 1.0, false, 1.0, peer)


func _apply_burn_stack(tick: float, duration: float, max_stacks: int) -> void:
	_ew_wake()
	var was_burning: bool = burn_time_left > 0.0
	apply_burn(tick, duration)
	if max_stacks > 1:
		_burn_stacks = mini(max_stacks, (_burn_stacks if was_burning else 0) + 1)
	elif _burn_stacks < 1:
		_burn_stacks = 1


func is_burning() -> bool:
	return _burn_status_fx != null and is_instance_valid(_burn_status_fx)


func is_shocked() -> bool:
	return _shock_fx != null and is_instance_valid(_shock_fx)


func _ew_push_frozen_now() -> void:
	if _ew_slot >= 0 and _ew_world != null and not _ew_puppet:
		_ew_push_state()


func is_incapacitated_now() -> bool:
	return is_frozen or is_stunned or (_freeze_status_fx != null and is_instance_valid(_freeze_status_fx)) 			or (_stun_status_fx != null and is_instance_valid(_stun_status_fx))


func is_frozen_now() -> bool:
	return (_freeze_status_fx != null and is_instance_valid(_freeze_status_fx)) or (is_frozen and not is_stunned)


func _apply_shock_host(p: Dictionary, peer: int) -> void:
	_ew_wake()
	shock_time_left = maxf(shock_time_left, float(p.get("dur", 4.0)))
	_shock_jump = maxf(_shock_jump, float(p.get("jump", 0.25)))
	_shock_jumps = maxi(_shock_jumps, int(p.get("jumps", 1)))
	_shock_spark = maxf(_shock_spark, float(p.get("spark", 0.0)))
	_shock_ap = maxf(_shock_ap, float(p.get("ap", 0.0)))
	if bool(p.get("death_bolt", false)):
		_shock_death_bolt = true
	if peer > 0:
		_shock_peer = peer
	if not is_shocked():
		_spawn_shock_status_fx()
		if NetworkManager.net_active(self) and NetworkManager.is_host:
			var net_id: int = int(get_meta("network_enemy_id", 0))
			if net_id > 0:
				NetworkManager.broadcast_enemy_vfx.rpc(net_id, "shock_start")


func _apply_shock_from(src: Node) -> void:
	if is_dead or not is_instance_valid(src):
		return
	_in_element_apply = true
	_apply_shock_host({"dur": maxf(2.0, float(src.shock_time_left)), "jump": src._shock_jump, "jumps": src._shock_jumps,
		"spark": src._shock_spark, "ap": src._shock_ap}, int(src._shock_peer))
	_in_element_apply = false


func _spawn_shock_status_fx() -> void:
	if is_shocked():
		return
	_shock_fx = Node2D.new()
	_shock_fx.set_script(ShockStatusFxScript)
	_shock_fx.set("radius", _body_radius)
	add_child(_shock_fx)


func _remove_shock_status_fx() -> void:
	if is_shocked():
		_shock_fx.queue_free()
	_shock_fx = null


func _clear_shock() -> void:
	shock_time_left = 0.0
	_shock_jump = 0.0
	_shock_jumps = 1
	_shock_spark = 0.0
	_shock_death_bolt = false
	_conductive = false
	_blood_current = false
	if is_shocked():
		_remove_shock_status_fx()
		if NetworkManager.net_active(self) and NetworkManager.is_host:
			var net_id: int = int(get_meta("network_enemy_id", 0))
			if net_id > 0:
				NetworkManager.broadcast_enemy_vfx.rpc(net_id, "shock_stop")


func _shock_on_direct_hit(amount: float) -> void:
	if _shock_jump <= 0.0 or amount <= 0.0:
		return
	var now: int = Time.get_ticks_msec()
	if now - _shock_last_jump_msec < SHOCK_JUMP_MIN_INTERVAL_MSEC:
		return
	_shock_last_jump_msec = now
	var tree: SceneTree = get_tree()
	for t in ElementReactions._nearest(tree, self, global_position, SHOCK_JUMP_RANGE, _shock_jumps):
		var dmg: float = amount * _shock_jump
		if _blood_current and bleed_stacks > 0:
			dmg *= 1.0 + 0.05 * float(bleed_stacks)
			var prev_bleed: int = dot_applier
			dot_applier = _top_owner(_bleed_owner_weights)
			t.apply_bleed(bleed_tick_damage_per_stack, 1, maxi(t.bleed_stacks + 1, 5))
			dot_applier = prev_bleed
		if _conductive and not _poison_stack_time.is_empty():
			var avg: float = _poison_dps_average()
			var prev_poison: int = dot_applier
			dot_applier = _top_owner(_poison_owner_weights())
			for i in range(mini(_poison_stack_time.size() / 2, POISON_CHAIN_CAP / 2)):
				t.apply_poison(avg, POISON_CHAIN_CAP, 10.0)
			dot_applier = prev_poison
		if last_attacker_peer_id > 0:
			t.last_attacker_peer_id = last_attacker_peer_id
		t._take_dot_damage(dmg)
		EnchantFxScript.play(tree, "chain", global_position, {"to": t.global_position})


func _apply_sleep_host(p: Dictionary) -> void:
	_ew_wake()
	if is_boss or is_dead:
		return
	var dur: float = float(p.get("dur", 1.5))
	apply_stun(dur)
	_sleep_time = maxf(_sleep_time, dur)
	_sleep_break = bool(p.get("break", true))
	_sleep_bonus = maxf(_sleep_bonus, float(p.get("bonus", 0.0)))
	_sleep_vuln = maxf(_sleep_vuln, float(p.get("vuln", 0.0)))
	_sleep_wake_slow = maxf(_sleep_wake_slow, float(p.get("wake_slow", 0.0)))


func _wake_up() -> void:
	if _sleep_time <= 0.0:
		return
	if is_frozen and is_stunned:
		_freeze_timer = 0.0
		_process_freeze(0.0)
	_on_sleep_end()


func _on_sleep_end() -> void:
	_sleep_time = 0.0
	if _sleep_wake_slow > 0.0 and not is_dead:
		apply_slow(_sleep_wake_slow, 3.0)
	_sleep_bonus = 0.0
	_sleep_vuln = 0.0
	_sleep_wake_slow = 0.0
	_sleep_break = true


func outgoing_damage_mult() -> float:
	if _weaken_pct > 0.0 and Time.get_ticks_msec() < _weaken_until_msec:
		return 1.0 - _weaken_pct
	return 1.0


static func damage_mult_of(source: Node) -> float:
	if source != null and is_instance_valid(source) and source.has_method("outgoing_damage_mult"):
		return float(source.call("outgoing_damage_mult"))
	return 1.0


func _damage_taken_mult() -> float:
	var m: float = 1.0
	if crack_stacks > 0:
		m += CRACK_DAMAGE_PER_STACK * float(crack_stacks)
	if _sleep_time > 0.0 and _sleep_vuln > 0.0:
		m += _sleep_vuln
	if _vuln_pct > 0.0 and Time.get_ticks_msec() < _vuln_until_msec:
		m += _vuln_pct
	if mark_stacks > 0 and _mark_pct > 0.0:
		m += _mark_pct * float(mark_stacks)
	return m


func _pre_direct_hit(amount: float) -> float:
	if _sleep_time > 0.0 and _sleep_bonus > 0.0:
		amount *= 1.0 + _sleep_bonus
		_sleep_bonus = 0.0
	return amount


func _post_direct_hit(amount: float) -> void:
	if is_dead:
		return
	if _sleep_time > 0.0 and _sleep_break:
		_wake_up()
	if shock_time_left > 0.0:
		_shock_on_direct_hit(amount)
	if _enchant_flags.has("decree"):
		_check_decree()


func _process_enchant_status(delta: float) -> void:
	if shock_time_left > 0.0:
		shock_time_left -= delta
		if _shock_spark > 0.0:
			_shock_spark_timer -= delta
			if _shock_spark_timer <= 0.0:
				_shock_spark_timer = 1.0
				var near: Array = ElementReactions._nearest(get_tree(), self, global_position, 160.0, 1)
				if not near.is_empty():
					var t: Node = near[0]
					if _shock_peer > 0:
						t.last_attacker_peer_id = _shock_peer
					t._take_dot_damage(_shock_ap * _shock_spark)
					EnchantFxScript.play(get_tree(), "chain", global_position, {"to": t.global_position})
		if shock_time_left <= 0.0:
			_clear_shock()
	if _sleep_time > 0.0:
		_sleep_time -= delta
		if _sleep_time <= 0.0:
			_on_sleep_end()
	if _enchant_flags.has("contagious") and is_frozen and not is_stunned:
		_contagious_timer -= delta
		if _contagious_timer <= 0.0:
			_contagious_timer = 0.5
			for v in Enemy.get_enemies_near(get_tree(), global_position, 34.0 + _body_radius):
				if is_instance_valid(v) and v != self and not v.is_dead and not v.is_frozen:
					v.apply_freeze_full(2.0)
					v._linger_slow = maxf(v._linger_slow, _linger_slow)
	if not _plague.is_empty() and bool(_plague.get("cough", false)) and _poison_stack_time.size() >= 10:
		_plague_cough_timer -= delta
		if _plague_cough_timer <= 0.0:
			_plague_cough_timer = 2.0
			var near_c: Array = ElementReactions._nearest(get_tree(), self, global_position, float(_plague.get("radius", 80.0)), 1)
			if not near_c.is_empty():
				var prev_cough: int = dot_applier
				dot_applier = int(_plague.get("peer", 0))
				near_c[0]._receive_plague(1, float(_plague.get("dps", 1.0)), float(_plague.get("cap", 10.0)), float(_plague.get("dur", 10.0)), _plague)
				dot_applier = prev_cough


func _has_enchant_status() -> bool:
	return shock_time_left > 0.0 or _sleep_time > 0.0 or (not _plague.is_empty() and bool(_plague.get("cough", false)))


func _receive_plague(stacks: int, dps: float, cap: float, dur: float, plague: Dictionary) -> void:
	_ew_wake()
	if is_dead or stacks <= 0:
		return
	var had: Dictionary = _element_snapshot()
	_in_element_apply = true
	for i in range(mini(stacks, 50)):
		apply_poison(dps, cap, dur)
	_plague = plague.duplicate()
	_in_element_apply = false
	ElementReactions.resolve(self, "zehir", had)


func _kobra_strike(peer: int) -> void:
	if _poison_stack_time.size() < 20:
		return
	var dmg: float = _poison_dps_total() * 3.0
	if dmg <= 0.0:
		return
	if peer > 0:
		last_attacker_peer_id = peer
	_take_dot_damage(dmg)
	_notify_enchant_owner(peer, "heal", {"amount": dmg * 0.02})
	EnchantFxScript.play(get_tree(), "text", global_position, {"text": "Kobra", "color": Color("#8fd65a")})


func _notify_enchant_owner(peer: int, event: String, data: Dictionary) -> void:
	var local_id: int = multiplayer.get_unique_id() if (NetworkManager.net_active(self) and multiplayer.has_multiplayer_peer()) else 0
	if not NetworkManager.net_active(self) or peer <= 0 or peer == local_id:
		var p: Node = get_tree().get_first_node_in_group("player")
		if p and p.has_method("on_enchant_event"):
			p.on_enchant_event(event, data)
		return
	NetworkManager.enchant_event.rpc_id(peer, event, data)


func _on_death_enchant_flags(tree: SceneTree, pos: Vector2, poison_stacks: int) -> void:
	if _enchant_flags.is_empty():
		return
	var f: Dictionary = _enchant_flags
	var was_frozen: bool = is_frozen and not is_stunned
	var deferred: Array = []
	if f.has("death_cloud") and poison_stacks > 0:
		var dc: Dictionary = f["death_cloud"]
		EnchantAreaScript.spawn(tree, "poison_cloud", pos, {"radius": 100.0, "duration": 3.0, "dps": float(dc.get("dps", 1.0)),
			"peer": int(dc["peer"]), "ap": float(dc["ap"])}, true)
	if f.has("burn_spread") and burn_time_left > 0.0:
		var bs: Dictionary = f["burn_spread"]
		for v in ElementReactions._nearest(tree, self, pos, 60.0, 6):
			v.apply_element_host("burn", {"tick": float(bs["tick"]), "dur": float(bs["dur"]), "ap": float(bs["ap"]), "quiet": true}, int(bs["peer"]))
	if f.has("burn_death_blast") and burn_time_left > 0.0:
		var bb: Dictionary = f["burn_death_blast"]
		deferred.append([80.0, float(bb["ap"]) * 0.6 * float(bb["power"]), int(bb["peer"]), "explosion", Color(1.0, 0.55, 0.2)])
	if f.has("bleed_transfer") and bleed_stacks > 0:
		var bt: Dictionary = f["bleed_transfer"]
		for v in ElementReactions._nearest(tree, self, pos, 160.0, 1):
			var prev_transfer: int = dot_applier
			dot_applier = _top_owner(_bleed_owner_weights)
			v.apply_bleed(bleed_tick_damage_per_stack, bleed_stacks, maxi(int(bt.get("cap", 10)), bleed_stacks))
			dot_applier = prev_transfer
	if f.has("bleed_death_blast") and bleed_stacks > 0:
		var bd: Dictionary = f["bleed_death_blast"]
		deferred.append([60.0, float(bd["ap"]) * 0.4 * float(bd["power"]), int(bd["peer"]), "burst_blood", Color(0.9, 0.2, 0.25)])
	if f.has("bleed_kill") and bleed_stacks > 0:
		_notify_enchant_owner(int(f["bleed_kill"]["peer"]), "bleed_kill", {})
	if f.has("frozen_shards") and was_frozen:
		var fs: Dictionary = f["frozen_shards"]
		var shard_peer: int = int(fs["peer"])
		for v in ElementReactions._nearest(tree, self, pos, 140.0, 3):
			if shard_peer > 0:
				v.last_attacker_peer_id = shard_peer
			v._take_dot_damage(float(fs["ap"]) * 0.4 * float(fs["power"]))
			if bool(fs.get("freeze", false)):
				v.apply_freeze_full(2.0)
			EnchantFxScript.play(tree, "chain", pos, {"to": v.global_position, "color": Color(0.75, 0.9, 1.0)})
	if f.has("mark_transfer") and mark_stacks > 1:
		for v in ElementReactions._nearest(tree, self, pos, 160.0, 1):
			v.apply_element_host("mark", {"stacks": mark_stacks / 2, "cap": int(f["mark_transfer"].get("cap", 20)),
				"dur": _mark_duration, "pct": _mark_pct, "quiet": true}, int(f["mark_transfer"]["peer"]))
	if f.has("mark_soul") and mark_stacks > 0:
		_notify_enchant_owner(int(f["mark_soul"]["peer"]), "soul", {})
	if f.has("mark_death_blast") and mark_stacks > 0:
		var md: Dictionary = f["mark_death_blast"]
		deferred.append([80.0, float(md["ap"]) * 0.6 * float(md["power"]), int(md["peer"]), "explosion", Color(0.75, 0.45, 1.0)])
	if f.has("evo_gold") and Time.get_ticks_msec() <= int(f["evo_gold"]["until"]):
		_notify_enchant_owner(int(f["evo_gold"]["peer"]), "gold", {"amount": 1})
		EnchantFxScript.play(tree, "text", pos, {"text": "+1", "color": Color("#ffd24a")})
	if f.has("evo_kill") and Time.get_ticks_msec() <= int(f["evo_kill"]["until"]) and str(f["evo_kill"]["event"]) != "":
		_notify_enchant_owner(int(f["evo_kill"]["peer"]), str(f["evo_kill"]["event"]), {})
	if f.has("combo_marks"):
		var by_peer: Dictionary = {}
		for cm in (f["combo_marks"] as Dictionary).values():
			if Time.get_ticks_msec() <= int(cm["until"]):
				var ns: Array = by_peer.get(int(cm["peer"]), [])
				ns.append(int(cm["n"]))
				by_peer[int(cm["peer"])] = ns
		for peer in by_peer:
			_notify_enchant_owner(int(peer), "combo_death", {"pos": pos, "ns": by_peer[peer]})
	if f.has("combo_chain") and Time.get_ticks_msec() <= int(f["combo_chain"]["until"]) and Enemy.combo_chain_ok():
		var cc: Dictionary = f["combo_chain"]
		tree.create_timer(0.08).timeout.connect(func() -> void: Enemy.combo_chain_burst(tree, pos, cc))
	if f.has("chain_bomb") and Time.get_ticks_msec() <= int(f["chain_bomb"]["until"]):
		var cb: Dictionary = f["chain_bomb"]
		deferred.append([60.0, float(cb["ap"]) * 0.6, int(cb["peer"]), "chain_bomb", Color(1.0, 0.7, 0.3)])
		if randf() < float(cb.get("gold", 0.03)):
			_notify_enchant_owner(int(cb["peer"]), "gold", {"amount": 1})
	if deferred.is_empty():
		return
	tree.create_timer(0.06).timeout.connect(func() -> void:
		for d in deferred:
			var radius: float = float(d[0])
			var dmg: float = float(d[1])
			var peer: int = int(d[2])
			var kind: String = str(d[3])
			if kind == "burst_blood":
				EnchantFxScript.play(tree, "burst", pos, {"palette": "fire", "count": 12, "speed": 100.0, "life": 0.4})
			else:
				EnchantFxScript.play(tree, "explosion", pos, {"radius": radius, "color": d[4]})
			for v in Enemy.get_enemies_near(tree, pos, radius):
				if not is_instance_valid(v) or v.is_dead:
					continue
				if kind == "chain_bomb":
					v.apply_element_host("chain_bomb", {"ap": dmg / 0.6, "dur": 0.6, "gold": 0.03}, peer)
				if peer > 0:
					v.last_attacker_peer_id = peer
				v._take_dot_damage(dmg))


func _on_death_elements() -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var pos: Vector2 = global_position
	var stacks: int = _poison_stack_time.size()
	var prev_applier: int = dot_applier
	var poison_owner: int = _top_owner(_poison_owner_weights())
	var bleed_owner: int = _top_owner(_bleed_owner_weights)
	if not _plague.is_empty() and stacks > 0:
		dot_applier = int(_plague.get("peer", poison_owner))
		var n: int = int(round(float(stacks) * float(_plague.get("ratio", 0.5))))
		if n > 0:
			var dur: float = float(_plague.get("dur", 10.0))
			if not bool(_plague.get("refresh", false)) and stacks > 0:
				var rem: float = 0.0
				for t in _poison_stack_time:
					rem += t
				dur = maxf(1.0, rem / float(stacks))
			var infected: int = 0
			for v in ElementReactions._nearest(tree, self, pos, float(_plague.get("radius", 80.0)), 6):
				v._receive_plague(n, float(_plague.get("dps", 1.0)), float(_plague.get("cap", 10.0)), dur, _plague)
				infected += 1
			if infected > 0 and not NetworkManager.should_throttle("plague_ring_fx", 0.15):
				EnchantFxScript.play(tree, "ring", pos, {"radius": minf(float(_plague.get("radius", 80.0)), 22.0), "color": Color(0.55, 0.9, 0.35, 0.9)})
		if bool(_plague.get("final", false)):
			_notify_enchant_owner(int(_plague.get("peer", 0)), "plague_death", {})
	if not _death_poison_burst.is_empty() and stacks > 0:
		dot_applier = int(_death_poison_burst.get("peer", poison_owner))
		for v in ElementReactions._nearest(tree, self, pos, 100.0, 8):
			v._receive_plague(int(_death_poison_burst["stacks"]), float(_death_poison_burst["dps"]), float(_death_poison_burst["cap"]), float(_death_poison_burst["dur"]), {})
		EnchantFxScript.play(tree, "burst", pos, {"palette": "void", "count": 12, "speed": 110.0, "life": 0.4})
	if _infected:
		var avg: float = _poison_dps_average()
		for v in ElementReactions._nearest(tree, self, pos, 150.0, 2):
			if stacks > 1:
				dot_applier = poison_owner
				v._receive_plague(stacks / 2, avg, POISON_CHAIN_CAP, 10.0, {})
			if bleed_stacks > 1:
				dot_applier = bleed_owner
				v.apply_bleed(bleed_tick_damage_per_stack, bleed_stacks / 2, maxi(v.bleed_stacks + bleed_stacks / 2, 5))
	dot_applier = prev_applier
	_on_death_enchant_flags(tree, pos, stacks)
	if _shock_death_bolt and shock_time_left > 0.0:
		var ap: float = _shock_ap
		var peer: int = _shock_peer
		tree.create_timer(0.05).timeout.connect(func() -> void:
			EnchantFxScript.play(tree, "bolt", pos, {})
			for v in Enemy.get_enemies_near(tree, pos, 60.0):
				if is_instance_valid(v) and not v.is_dead:
					if peer > 0:
						v.last_attacker_peer_id = peer
					v._take_dot_damage(ap * 0.5))


func apply_bleed(tick_damage_per_stack: float, stacks_to_add: int, max_stacks: int) -> void:
	_ew_wake()
	if is_dead:
		return
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.request_enemy_effect.rpc_id(NetworkManager._host_peer_id(), net_id, "bleed", tick_damage_per_stack, float(stacks_to_add), float(max_stacks))
		return
	var had_elements: Dictionary = {} if _in_element_apply else _element_snapshot()
	if bleed_stacks <= 0:
		_bleed_owner_weights.clear()
	var who: int = _dot_owner_now()
	_bleed_owner_weights[who] = float(_bleed_owner_weights.get(who, 0.0)) + float(maxi(1, stacks_to_add))
	bleed_tick_damage_per_stack = tick_damage_per_stack
	bleed_stacks = min(bleed_stacks + max(1, stacks_to_add), max_stacks)
	_legacy_element_touched("kanama", had_elements)


func _process_bleed(delta: float) -> void:
	if bleed_stacks <= 0:
		return
	_bleed_tick_timer -= delta
	if _bleed_tick_timer <= 0.0:
		_bleed_tick_timer += _bleed_interval
		var bleed_mult: float = 2.0 if Time.get_ticks_msec() < _bleed_double_until_msec else 1.0
		_take_dot_split(bleed_tick_damage_per_stack * bleed_stacks * bleed_mult, 0.0, "dot:kanama", _bleed_interval, _bleed_owner_weights)
		_spawn_bleed_fx()
		if NetworkManager.net_active(self) and NetworkManager.is_host:
			var net_id: int = int(get_meta("network_enemy_id", 0))
			if net_id > 0:
				NetworkManager.broadcast_enemy_vfx.rpc(net_id, "bleed")


const BLEED_FX_SOURCE := -1
const BLEED_FX_LOOK := 3

func _spawn_bleed_fx() -> void:
	var look: int = maxi(bleed_stacks, BLEED_FX_LOOK)
	BleedWoundFx.show_on(self, look, _bleed_interval + 0.4, BLEED_FX_SOURCE, _bleed_interval, false, true)
	BleedWoundFx.pulse_on(self, look, BLEED_FX_SOURCE)


func apply_chill(_stacks_to_add: int) -> void:
	_ew_wake()
	if is_dead:
		return
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.request_enemy_effect.rpc_id(NetworkManager._host_peer_id(), net_id, "chill", 1.0, 0.0, 0.0)
		return
	if is_boss:
		_boss_chill_stacks += 1
		_boss_chill_timer = CHILL_DURATION
		if _boss_chill_stacks >= _boss_chill_required:
			_boss_chill_stacks = 0
			_start_freeze(BOSS_CHILL_FREEZE_DURATION)
		return
	_start_freeze(CHILL_DURATION)


func _process_boss_chill(delta: float) -> void:
	if _boss_chill_stacks <= 0:
		return
	_boss_chill_timer -= delta
	if _boss_chill_timer <= 0.0:
		_boss_chill_stacks = 0


func _process_chill(delta: float) -> void:
	if chill_stacks <= 0:
		return
	_chill_timer -= delta
	if _chill_timer <= 0.0:
		chill_stacks = 0
		_refresh_chill_tint()


func apply_slow(percent: float, duration: float, allow_boss: bool = false) -> void:
	_ew_wake()
	if is_dead or (is_boss and not allow_boss):
		return
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.request_enemy_effect.rpc_id(NetworkManager._host_peer_id(), net_id, "slow", percent, duration, 1.0 if allow_boss else 0.0)
		return
	_slow_percent = max(_slow_percent, min(percent, 0.80))
	_slow_timer = duration
	_spawn_slow_status_fx(duration)
	if NetworkManager.net_active(self) and NetworkManager.is_host and _slow_fx_broadcast_cooldown <= 0.0:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			_slow_fx_broadcast_cooldown = SLOW_FX_BROADCAST_INTERVAL
			NetworkManager.broadcast_enemy_vfx.rpc(net_id, "slow_start", {"duration": duration})


func _process_slow(delta: float) -> void:
	if _slow_fx_broadcast_cooldown > 0.0:
		_slow_fx_broadcast_cooldown = max(0.0, _slow_fx_broadcast_cooldown - delta)
	if _slow_fx_time_left > 0.0:
		_slow_fx_time_left -= delta
		if _slow_fx_time_left <= 0.0:
			_remove_slow_status_fx()
	if _slow_timer <= 0.0:
		return
	_slow_timer -= delta
	if _slow_timer <= 0.0:
		_slow_percent = 0.0


var is_rooted: bool = false
var _root_timer: float = 0.0

func apply_root(duration: float, style: int = 0) -> void:
	_ew_wake()
	if is_dead or is_boss:
		return
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.request_enemy_effect.rpc_id(NetworkManager._host_peer_id(), net_id, "root", duration, float(style), 0.0)
		return
	is_rooted = true
	_root_timer = max(_root_timer, duration)
	_set_root_visual(true, _root_timer, style)


const MadStatusFxScript := preload("res://scripts/fx_cadi_mad_status.gd")
const MAD_ATTACK_INTERVAL := 1.0
const MAD_SEARCH_RADIUS := 240.0
const MAD_RETARGET := 0.25
const MAD_SPEED_MULT := 1.15
const MAD_REACH := 16.0
var is_mad: bool = false
var _mad_timer: float = 0.0
var _mad_attack_timer: float = 0.0
var _mad_retarget_timer: float = 0.0
var _mad_victim: Node2D = null
var _mad_was_dormant: bool = false
var _mad_status_fx: Node2D = null


func apply_madness(duration: float) -> void:
	_ew_wake()
	if is_dead or is_boss or is_elite or duration <= 0.0:
		return
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.request_enemy_effect.rpc_id(NetworkManager._host_peer_id(), net_id, "madness", duration, 0.0, 0.0)
		return
	if not is_mad:
		is_mad = true
		_mad_attack_timer = 0.35
		_mad_retarget_timer = 0.0
		_mad_victim = null
		if _ew_slot >= 0:
			_mad_was_dormant = _ew_world.is_dormant(_ew_slot)
			_ew_world.set_dormant(_ew_slot, true)
	_mad_timer = maxf(_mad_timer, duration)
	_set_mad_visual(true, _mad_timer)


func _process_madness(delta: float) -> void:
	_mad_timer -= delta
	if _mad_timer <= 0.0 or is_dead:
		_end_madness()
		return
	_mad_retarget_timer -= delta
	if _mad_retarget_timer <= 0.0 or not is_instance_valid(_mad_victim) or _mad_victim.get("is_dead") == true:
		_mad_retarget_timer = MAD_RETARGET
		_mad_victim = _mad_pick_victim()
		if _ew_slot >= 0:
			if _mad_victim != null:
				_ew_world.set_goal(_ew_slot, _mad_victim.global_position.x, _mad_victim.global_position.y, MAD_SPEED_MULT)
			else:
				_ew_world.set_goal(_ew_slot, 0.0, 0.0, 0.0)
	_mad_attack_timer -= delta
	if _mad_attack_timer > 0.0 or _mad_victim == null or is_frozen or is_stunned:
		return
	var victim_body: float = float(_mad_victim.get("_body_radius")) if "_body_radius" in _mad_victim else 20.0
	if global_position.distance_to(_mad_victim.global_position) > _body_radius + victim_body + MAD_REACH:
		return
	_mad_attack_timer = MAD_ATTACK_INTERVAL
	if _mad_victim.has_method("take_damage_host"):
		_mad_victim.take_damage_host(contact_damage, false, 0.0)


func _mad_pick_victim() -> Node2D:
	var best: Node2D = null
	var best_d: float = INF
	for e in get_enemies_near(get_tree(), global_position, MAD_SEARCH_RADIUS):
		if e == self or not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true:
			continue
		var d: float = global_position.distance_squared_to((e as Node2D).global_position)
		if d < best_d:
			best_d = d
			best = e as Node2D
	return best


func _end_madness() -> void:
	if not is_mad:
		return
	is_mad = false
	_mad_timer = 0.0
	_mad_victim = null
	if _ew_slot >= 0:
		_ew_world.set_goal(_ew_slot, 0.0, 0.0, 0.0)
		_ew_world.set_dormant(_ew_slot, _mad_was_dormant)
	_set_mad_visual(false)


func _set_mad_visual(on: bool, duration: float = 0.0) -> void:
	if on:
		_spawn_mad_status_fx(duration)
	else:
		_remove_mad_status_fx()
	if NetworkManager.net_active(self) and NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			if on:
				NetworkManager.broadcast_enemy_vfx.rpc(net_id, "mad_start", {"duration": duration})
			else:
				NetworkManager.broadcast_enemy_vfx.rpc(net_id, "mad_stop")


func _spawn_mad_status_fx(duration: float) -> void:
	if not _mad_status_fx or not is_instance_valid(_mad_status_fx):
		_mad_status_fx = AnimatedSprite2D.new()
		_mad_status_fx.set_script(MadStatusFxScript)
		add_child(_mad_status_fx)
	_mad_status_fx.call("setup", duration)


func _remove_mad_status_fx() -> void:
	if _mad_status_fx and is_instance_valid(_mad_status_fx):
		_mad_status_fx.queue_free()
	_mad_status_fx = null


func _process_root(delta: float) -> void:
	if _root_timer <= 0.0:
		return
	_root_timer -= delta
	if _root_timer <= 0.0:
		_root_timer = 0.0
		is_rooted = false
		_set_root_visual(false)


const EntangleFxScene := preload("res://scenes/fx_oakley_entangle.tscn")
const TreeRootFxScript := preload("res://scripts/fx_oakley_tree_root.gd")
var _entangle_fx: Node2D = null

func _set_root_visual(on: bool, duration: float = 0.0, style: int = 0) -> void:
	if on:
		_spawn_entangle_fx(duration, style)
	else:
		_remove_entangle_fx()
	if NetworkManager.net_active(self) and NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			if on:
				NetworkManager.broadcast_enemy_vfx.rpc(net_id, "root_start", {"duration": duration, "style": style})
			else:
				NetworkManager.broadcast_enemy_vfx.rpc(net_id, "root_stop")


func _spawn_entangle_fx(duration: float, style: int = 0) -> void:
	if is_dead:
		return
	if _entangle_fx and is_instance_valid(_entangle_fx) and not _entangle_fx.is_queued_for_deletion():
		_entangle_fx.refresh(duration)
		return
	if style == 1:
		_entangle_fx = TreeRootFxScript.new()
	else:
		_entangle_fx = EntangleFxScene.instantiate()
	add_child(_entangle_fx)
	_entangle_fx.setup(duration, _body_radius)


func _remove_entangle_fx() -> void:
	if _entangle_fx and is_instance_valid(_entangle_fx):
		_entangle_fx.release()
	_entangle_fx = null


const BEE_POISON_MAX_STACKS := 10
const BEE_POISON_STACK_DURATION := 4.0
const BEE_POISON_TICK_INTERVAL := 1.0
var _bee_poison_stacks: Array = []
var _bee_poison_per_tick_damage: float = 0.0
var _bee_poison_tick_timer: float = 0.0

func apply_bee_poison(tick_damage_per_stack: float, plague: bool = false) -> void:
	_ew_wake()
	if is_dead:
		return
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.request_enemy_effect.rpc_id(NetworkManager._host_peer_id(), net_id, "bee_poison", tick_damage_per_stack, 1.0 if plague else 0.0, 0.0)
		return
	_bee_poison_per_tick_damage = tick_damage_per_stack
	_bee_owner = _dot_owner_now()
	if plague:
		_bee_plague = true
	if _bee_poison_stacks.size() < BEE_POISON_MAX_STACKS:
		_bee_poison_stacks.append(BEE_POISON_STACK_DURATION)


const BEE_PLAGUE_RADIUS := 150.0
const BEE_PLAGUE_MAX_TARGETS := 6
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const BaseZonesScript := preload("res://scripts/pvp/base_zones.gd")
var _bee_plague: bool = false


func _spread_bee_plague() -> void:
	if not is_inside_tree() or _bee_poison_stacks.is_empty():
		return
	var stacks: Array = _bee_poison_stacks.duplicate()
	var cand: Array = []
	for e in EnemyQueryScript.candidates(get_tree(), global_position, BEE_PLAGUE_RADIUS + 1.0):
		if e == self or not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true:
			continue
		if not e.has_method("receive_bee_plague"):
			continue
		var d: float = global_position.distance_to((e as Node2D).global_position)
		if d <= BEE_PLAGUE_RADIUS:
			cand.append([d, e])
	cand.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for i in range(mini(BEE_PLAGUE_MAX_TARGETS, cand.size())):
		(cand[i][1] as Node).call("receive_bee_plague", stacks, _bee_poison_per_tick_damage, _bee_owner)


func receive_bee_plague(stacks: Array, tick_damage_per_stack: float, owner_peer: int = 0) -> void:
	_ew_wake()
	if is_dead:
		return
	if owner_peer > 0:
		_bee_owner = owner_peer
	_bee_plague = true
	_bee_poison_per_tick_damage = maxf(_bee_poison_per_tick_damage, tick_damage_per_stack)
	for life in stacks:
		if _bee_poison_stacks.size() >= BEE_POISON_MAX_STACKS:
			break
		_bee_poison_stacks.append(float(life))


func _process_bee_poison(delta: float) -> void:
	if _bee_poison_stacks.is_empty():
		return
	for i in range(_bee_poison_stacks.size() - 1, -1, -1):
		_bee_poison_stacks[i] -= delta
		if _bee_poison_stacks[i] <= 0.0:
			_bee_poison_stacks.remove_at(i)
	if _bee_poison_stacks.is_empty():
		_bee_plague = false
		return
	_bee_poison_tick_timer -= delta
	if _bee_poison_tick_timer <= 0.0:
		_bee_poison_tick_timer += BEE_POISON_TICK_INTERVAL
		_take_dot_damage(_bee_poison_stacks.size() * _bee_poison_per_tick_damage, 0.0, "dot:ari_zehri", BEE_POISON_TICK_INTERVAL, _bee_owner)


const CHILL_TINT_COLOR := Color(0.62, 0.8, 1.05, 1.0)

func _status_tint_color() -> Color:
	if is_raging or boss_enraged or (_surge_left > 0.0 and _surge_kind == "cry"):
		return RAGE_TINT_COLOR
	if chill_stacks > 0:
		return CHILL_TINT_COLOR
	return FROST_SLOW_TINT_COLOR if _frost_chill_active() else Color(1.0, 1.0, 1.0, 1.0)


const FROST_SLOW_MAX := 0.8
const FROST_SLOW_TINT_COLOR := Color(0.74, 0.88, 1.08, 1.0)
const FROST_CHILL_FX_PATH := "res://scenes/fx_frost_chill_status.tscn"
static var _frost_chill_scene: PackedScene = null
var _frost_chill_fx: Node2D = null


func apply_frost_slow(percent: float, duration: float) -> void:
	apply_element("frost_slow", {"pct": percent, "dur": duration})


func _apply_frost_slow_host(percent: float, duration: float) -> void:
	if is_dead or is_boss or percent <= 0.0 or duration <= 0.0:
		return
	_slow_percent = maxf(_slow_percent, minf(percent, FROST_SLOW_MAX))
	_slow_timer = maxf(_slow_timer, duration)
	_spawn_frost_chill_fx(duration, true)
	if NetworkManager.net_active(self) and NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.broadcast_enemy_vfx.rpc(net_id, "frost_slow_start", {"duration": duration, "tint_only": true})


func _frost_chill_active() -> bool:
	return _frost_chill_fx != null and is_instance_valid(_frost_chill_fx) and not _frost_chill_fx.is_queued_for_deletion()


func _spawn_frost_chill_fx(duration: float, tint_only: bool = false) -> void:
	if is_dead:
		return
	if _frost_chill_active():
		_frost_chill_fx.call("refresh", duration)
		if not tint_only and bool(_frost_chill_fx.get("tint_only")):
			_frost_chill_fx.call("add_layers")
	else:
		if _frost_chill_scene == null and ResourceLoader.exists(FROST_CHILL_FX_PATH):
			_frost_chill_scene = load(FROST_CHILL_FX_PATH) as PackedScene
		if _frost_chill_scene == null:
			_frost_chill_fx = null
		else:
			_frost_chill_fx = _frost_chill_scene.instantiate() as Node2D
			add_child(_frost_chill_fx)
			_frost_chill_fx.call("setup", duration, _body_radius, tint_only)
	_refresh_chill_tint()


func _apply_chill_tint_host(duration: float) -> void:
	if is_dead or duration <= 0.0:
		return
	_spawn_frost_chill_fx(duration, true)
	if NetworkManager.net_active(self) and NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.broadcast_enemy_vfx.rpc(net_id, "frost_slow_start", {"duration": duration, "tint_only": true})


func _on_frost_chill_fx_finished() -> void:
	_frost_chill_fx = null
	_refresh_chill_tint()


func _remove_frost_chill_fx() -> void:
	if _frost_chill_active():
		_frost_chill_fx.queue_free()
	_frost_chill_fx = null
	_refresh_chill_tint()


func _enter_rage_mode() -> void:
	_ew_wake()
	is_raging = true
	_refresh_chill_tint()
	if NetworkManager.net_active(self) and NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.broadcast_enemy_vfx.rpc(net_id, "rage_start")


func _rage_speed_mult() -> float:
	if not is_raging:
		return 1.0
	return ORK_RAGE_SPEED_MULT if creature_family() == "ork" else RAGE_SPEED_MULT


func _rage_hp_threshold() -> float:
	return ORK_RAGE_HP_THRESHOLD if creature_family() == "ork" else RAGE_HP_THRESHOLD


var gate_rush_mult: float = 1.0


func set_gate_rush(mult: float) -> void:
	if is_equal_approx(mult, gate_rush_mult):
		return
	gate_rush_mult = mult
	if _ew_slot >= 0 and _ew_world != null:
		_ew_push_state()


const SurgeFxScript := preload("res://scripts/creature_surge_fx.gd")
var _surge_left: float = 0.0
var _surge_mult: float = 1.0
var _surge_kind: String = ""
var _surge_fx: Node2D = null


func start_surge(kind: String, duration: float, mult: float) -> void:
	if is_dead or duration <= 0.0:
		return
	_ew_wake()
	_surge_mult = maxf(mult, _surge_mult if _surge_left > 0.0 else 1.0)
	_surge_left = maxf(_surge_left, duration)
	_surge_kind = kind
	_show_surge(kind, duration)
	if NetworkManager.net_active(self) and NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.broadcast_enemy_vfx.rpc(net_id, "surge", {"k": kind, "t": duration})
	if _ew_slot >= 0 and _ew_world != null:
		_ew_push_state()


func _show_surge(kind: String, duration: float) -> void:
	_surge_kind = kind
	_surge_left = maxf(_surge_left, duration)
	if _surge_fx == null or not is_instance_valid(_surge_fx):
		_surge_fx = SurgeFxScript.new()
		add_child(_surge_fx)
	_surge_fx.call("restart", kind, duration)
	_refresh_chill_tint()


func _process_surge(delta: float) -> void:
	_surge_left -= delta
	if _surge_left > 0.0:
		return
	_surge_left = 0.0
	_surge_mult = 1.0
	_surge_kind = ""
	_refresh_chill_tint()


func _surge_speed_mult() -> float:
	return _surge_mult if _surge_left > 0.0 else 1.0


func surge_active() -> bool:
	return _surge_left > 0.0


func teleport_to(pos: Vector2) -> void:
	if _ew_slot >= 0 and _ew_world != null:
		_ew_world.set_position(_ew_slot, pos)
		_ew_world.set_knockback(_ew_slot, Vector2.ZERO)
	global_position = pos


var _carry_until_msec: int = 0


func carry_to(pos: Vector2, hold: float) -> void:
	_ew_wake()
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		_carry_until_msec = Time.get_ticks_msec() + int(hold * 1000.0)
		_network_target_position = pos
		_network_velocity = Vector2.ZERO
		if _ew_slot >= 0 and _ew_world != null:
			_ew_world.set_position(_ew_slot, pos)
			_ew_world.set_net_target(_ew_slot, pos, Vector2.ZERO)
		global_position = pos
		return
	teleport_to(pos)
	if not is_frozen:
		is_frozen = true
		is_stunned = true
		velocity = Vector2.ZERO
		_ew_push_frozen_now()
	_freeze_timer = maxf(_freeze_timer, hold)


func _refresh_chill_tint() -> void:
	var target: CanvasItem = null
	if anim_sprite:
		target = anim_sprite
	else:
		target = frame_sprite
	if target:
		target.modulate = _status_tint_color()


func apply_stun(duration: float) -> void:
	_ew_wake()
	if is_dead or is_boss:
		return
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.request_enemy_effect.rpc_id(NetworkManager._host_peer_id(), net_id, "stun", duration, 0.0, 0.0)
		return
	is_frozen = true
	is_stunned = true
	chill_stacks = 0
	_freeze_timer = max(_freeze_timer, duration)
	velocity = Vector2.ZERO
	_ew_push_frozen_now()

	if _freeze_status_fx and is_instance_valid(_freeze_status_fx):
		_freeze_status_fx.queue_free()
		_freeze_status_fx = null
		if NetworkManager.net_active(self) and NetworkManager.is_host:
			var net_id: int = int(get_meta("network_enemy_id", 0))
			if net_id > 0:
				NetworkManager.broadcast_enemy_vfx.rpc(net_id, "freeze_stop")

	if not _stun_status_fx or not is_instance_valid(_stun_status_fx):
		_stun_status_fx = StunStatusFxScene.instantiate()
		add_child(_stun_status_fx)
		if _stun_status_fx.has_method("setup"):
			_stun_status_fx.setup(duration)
		if NetworkManager.net_active(self) and NetworkManager.is_host:
			var net_id: int = int(get_meta("network_enemy_id", 0))
			if net_id > 0:
				NetworkManager.broadcast_enemy_vfx.rpc(net_id, "stun_start", {"duration": duration})


const PembePrisonFxScript := preload("res://scripts/fx_pembe_prison.gd")
const PembeMathScript := preload("res://scripts/pembe_math.gd")
var _pembe_prison_t: float = 0.0
var _pembe_prison_hp: float = 0.0
var _pembe_prison_fx: Node2D = null


func apply_pembe_prison(duration: float, hp: float) -> void:
	_ew_wake()
	if is_dead or duration <= 0.0 or hp <= 0.0:
		return
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.request_enemy_effect.rpc_id(NetworkManager._host_peer_id(), net_id, "pembe_prison", duration, hp, 0.0)
		return
	_pembe_prison_t = duration
	_pembe_prison_hp = hp
	_start_freeze_inner(duration, false)
	show_pembe_prison(duration)
	if NetworkManager.net_active(self) and NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.broadcast_enemy_vfx.rpc(net_id, "pembe_prison", {"duration": duration})


func is_pembe_prisoned() -> bool:
	return _pembe_prison_t > 0.0


func _process_pembe_prison(delta: float) -> void:
	if _pembe_prison_t <= 0.0:
		return
	_pembe_prison_t -= delta
	_pembe_prison_hp -= contact_damage * (PembeMathScript.E_PRISON_BOSS_MULT if is_boss else 1.0) * delta
	if _pembe_prison_t > 0.0 and _pembe_prison_hp > 0.0 and not is_dead:
		return
	_pembe_prison_t = 0.0
	hide_pembe_prison()
	if NetworkManager.net_active(self) and NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.broadcast_enemy_vfx.rpc(net_id, "pembe_prison_stop")
	_end_freeze_now()


func show_pembe_prison(duration: float) -> void:
	if _pembe_prison_fx == null or not is_instance_valid(_pembe_prison_fx):
		_pembe_prison_fx = PembePrisonFxScript.new()
		add_child(_pembe_prison_fx)
	_pembe_prison_fx.call("start", duration)


func hide_pembe_prison() -> void:
	if _pembe_prison_fx != null and is_instance_valid(_pembe_prison_fx):
		_pembe_prison_fx.call("shatter")
	_pembe_prison_fx = null


func apply_freeze_full(duration: float, allow_boss: bool = false) -> void:
	_ew_wake()
	if is_dead or (is_boss and not allow_boss):
		return
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.request_enemy_effect.rpc_id(NetworkManager._host_peer_id(), net_id, "freeze", duration, 1.0 if allow_boss else 0.0, 0.0)
		return
	_start_freeze(max(duration, _freeze_timer if is_frozen else 0.0))


func _start_freeze(duration: float = FREEZE_DURATION) -> void:
	var had_elements: Dictionary = {} if (_in_element_apply or (is_frozen and not is_stunned)) else _element_snapshot()
	_start_freeze_inner(duration)
	_legacy_element_touched("donma", had_elements)


func _start_freeze_inner(duration: float, show_fx: bool = true) -> void:
	_ew_wake()
	is_frozen = true
	is_stunned = false
	chill_stacks = 0
	_freeze_timer = duration
	velocity = Vector2.ZERO
	_ew_push_frozen_now()

	if _stun_status_fx and is_instance_valid(_stun_status_fx):
		_stun_status_fx.queue_free()
		_stun_status_fx = null
		if NetworkManager.net_active(self) and NetworkManager.is_host:
			var net_id: int = int(get_meta("network_enemy_id", 0))
			if net_id > 0:
				NetworkManager.broadcast_enemy_vfx.rpc(net_id, "stun_stop")

	if not show_fx:
		return
	if not _freeze_status_fx or not is_instance_valid(_freeze_status_fx):
		_freeze_status_fx = FreezeStatusFxScene.instantiate()
		add_child(_freeze_status_fx)
	if _freeze_status_fx.has_method("setup"):
		_freeze_status_fx.setup(duration, _body_radius)
	if NetworkManager.net_active(self) and NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.broadcast_enemy_vfx.rpc(net_id, "freeze_start", {"duration": duration})


const AI_THINK_INTERVAL_FRAMES := 3
var _ai_has_decision: bool = false:
	set(v):
		_ai_has_decision = v
		if not v and _ew_slot >= 0:
			_ew_world.force_think(_ew_slot)

const ALLY_AGGRO_RADIUS := 160.0
const ALLY_AGGRO_BIAS := 0.35


func _find_closest_target_player() -> Node2D:
	var closest: Node2D = null
	var min_d: float = INF

	var local_p: Node = get_tree().get_first_node_in_group("player")
	if local_p and is_instance_valid(local_p):
		var is_inv: bool = local_p.has_method("is_invisible_now") and local_p.is_invisible_now()
		var is_indoors: bool = local_p.has_method("is_indoors_now") and local_p.is_indoors_now()
		var is_in_merchant_zone: bool = local_p.has_method("is_in_merchant_zone_now") and local_p.is_in_merchant_zone_now()
		var is_d: bool = (local_p.get("is_dead") if "is_dead" in local_p else false) or local_p.get("in_limbo") == true
		if not is_inv and not is_indoors and not is_in_merchant_zone and not is_d and not BaseZonesScript.shelters(local_p.global_position):
			var d: float = global_position.distance_to(local_p.global_position)
			if d < min_d:
				min_d = d
				closest = local_p as Node2D

	if NetworkManager.net_active(self):
		for rp: Node in get_tree().get_nodes_in_group("remote_players"):
			if not is_instance_valid(rp):
				continue
			var is_d: bool = rp.get("is_dead") if "is_dead" in rp else false
			var is_downed: bool = rp.get("is_downed") if "is_downed" in rp else false
			var is_inv: bool = (rp.get("is_invisible") if "is_invisible" in rp else false) or (rp.has_method("is_leap_untargetable") and rp.is_leap_untargetable())
			var rp_indoors: bool = rp.get("is_indoors") if "is_indoors" in rp else false
			var rp_in_merchant_zone: bool = rp.get("is_in_merchant_zone") if "is_in_merchant_zone" in rp else false
			if not is_inv and not is_d and not is_downed and not rp_indoors and not rp_in_merchant_zone and rp.get("in_limbo") != true \
					and not BaseZonesScript.shelters(rp.global_position):
				var d: float = global_position.distance_to(rp.global_position)
				if d < min_d:
					min_d = d
					closest = rp as Node2D

	for ally: Node in get_tree().get_nodes_in_group("player_allies"):
		if not is_instance_valid(ally) or ally.get("taunt_only") == true:
			continue
		var is_d2: bool = ally.get("is_dead") if "is_dead" in ally else false
		if not is_d2 and not LimboScript.ally_sheltered(ally):
			var d2: float = global_position.distance_to(ally.global_position)
			if d2 <= ALLY_AGGRO_RADIUS:
				d2 *= ALLY_AGGRO_BIAS
			if d2 < min_d:
				min_d = d2
				closest = ally as Node2D

	return closest


static var _zone_owners_cache: Array = []
static var _zone_owners_cache_frame: int = -1

static func reset_zone_owners_cache() -> void:
	_zone_owners_cache = []
	_zone_owners_cache_frame = -1


func _process_freeze(delta: float) -> void:
	if not is_frozen:
		return
	_process_pembe_prison(delta)
	if not is_frozen:
		return
	_freeze_timer -= delta
	if _freeze_timer <= 0.0:
		var was_ice: bool = not is_stunned
		is_frozen = false
		is_stunned = false
		if was_ice and _linger_slow > 0.0 and not is_dead:
			apply_slow(_linger_slow, 3.0)
		if _freeze_status_fx and is_instance_valid(_freeze_status_fx):
			_freeze_status_fx.queue_free()
		_freeze_status_fx = null
		if _stun_status_fx and is_instance_valid(_stun_status_fx):
			_stun_status_fx.queue_free()
		_stun_status_fx = null
		if NetworkManager.net_active(self) and NetworkManager.is_host:
			var net_id: int = int(get_meta("network_enemy_id", 0))
			if net_id > 0:
				NetworkManager.broadcast_enemy_vfx.rpc(net_id, "freeze_stop")
				NetworkManager.broadcast_enemy_vfx.rpc(net_id, "stun_stop")


func apply_fear(source_pos: Vector2, duration: float = FEAR_DURATION) -> void:
	_ew_wake()
	if is_dead or is_boss:
		return
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.request_enemy_effect.rpc_id(NetworkManager._host_peer_id(), net_id, "fear", duration, source_pos.x, source_pos.y)
		return
	var was_feared: bool = is_feared and not _base_repel
	_fear_timer = max(duration, _fear_timer if is_feared else 0.0)
	is_feared = true
	_fear_wander = false
	_base_repel = false
	_fear_source_pos = source_pos
	if _ew_slot >= 0:
		_ew_world.set_fear_source(_ew_slot, source_pos)
	_set_fear_visual(true, _fear_timer, not was_feared)


func apply_fear_wander(duration: float, affect_boss: bool = false) -> void:
	_ew_wake()
	if is_dead or (is_boss and not affect_boss):
		return
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.request_enemy_effect.rpc_id(NetworkManager._host_peer_id(), net_id, "fear_wander", duration, 1.0 if affect_boss else 0.0, 0.0)
		return
	var was_feared: bool = is_feared and not _base_repel
	_fear_timer = max(duration, _fear_timer if is_feared else 0.0)
	is_feared = true
	_fear_wander = true
	_base_repel = false
	_set_fear_visual(true, _fear_timer, not was_feared)


func _process_fear(delta: float) -> void:
	if not is_feared:
		return
	_fear_timer -= delta
	if _fear_timer <= 0.0:
		is_feared = false
		_fear_wander = false
		if _base_repel:
			_base_repel = false
			return
		_set_fear_visual(false)


const BASE_REPEL_SPEED_MULT := 1.5
var _base_repel: bool = false
const SEA_SPEED_MULT := 0.75
const TerrainCollisionScript := preload("res://scripts/terrain_collision.gd")
var _sea_slow_on: bool = preload("res://scripts/map_profiles.gd").creatures_from_sea()
var _sea_wading: bool = false
var _wade_slow: bool = false


func set_wade_slow(on: bool) -> void:
	if on == _wade_slow:
		return
	_wade_slow = on
	if _ew_slot >= 0 and not _ew_puppet:
		_ew_push_speed_mult()


func apply_base_repel(center: Vector2, duration: float) -> void:
	if is_dead:
		return
	if is_feared and not _base_repel:
		return
	_ew_wake()
	_fear_timer = max(duration, _fear_timer if is_feared else 0.0)
	is_feared = true
	_fear_wander = false
	_fear_source_pos = center
	_base_repel = true
	if _ew_slot >= 0:
		_ew_world.set_fear_source(_ew_slot, center)


const RETREAT_SPEED_MULT := 1.4
const RETREAT_FADE_SEC := 0.45
const RETREAT_FEAR_SEC := 60.0
var is_retreating: bool = false
var _retreat_fading: bool = false


func begin_boss_retreat(center: Vector2) -> void:
	if is_dead or is_boss or is_retreating:
		return
	_mark_retreating()
	var away: Vector2 = global_position - center
	if away.length_squared() < 1.0:
		away = Vector2.RIGHT.rotated(randf() * TAU)
	apply_fear(global_position - away.normalized() * 100000.0, RETREAT_FEAR_SEC)
	set_gate_rush(RETREAT_SPEED_MULT)
	if NetworkManager.net_active(self) and NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.broadcast_enemy_vfx.rpc(net_id, "boss_retreat")


func _mark_retreating() -> void:
	_ew_wake()
	is_retreating = true
	add_to_group(&"boss_retreat")
	set_meta(UNTARGETABLE_META, true)
	if _overhead_bar and is_instance_valid(_overhead_bar):
		_overhead_bar.visible = false
	if _ew_slot >= 0 and _ew_world != null:
		_ew_push_state()


func finish_boss_retreat() -> void:
	if _retreat_fading or is_dead:
		return
	if not is_retreating:
		_mark_retreating()
	_retreat_fading = true
	remove_from_group(&"boss_retreat")
	var tw: Tween = create_tween()
	tw.tween_property(self, "modulate:a", 0.0, RETREAT_FADE_SEC)
	tw.tween_callback(queue_free)


const BOSS_RAGE_HP := 0.5
const BOSS_RAGE_SPEED := 1.2
const BOSS_RAGE_DAMAGE := 1.25
var boss_rage_on: bool = false
var boss_enraged: bool = false


func enable_boss_rage() -> void:
	boss_rage_on = true
	if not health_changed.is_connected(_on_boss_rage_health):
		health_changed.connect(_on_boss_rage_health)


func _on_boss_rage_health(_current: Variant, _max_value: Variant) -> void:
	_boss_rage_check()


func _boss_rage_check() -> void:
	if not boss_rage_on or boss_enraged or is_dead or max_health <= 0.0 or health <= 0.0 or health > max_health * BOSS_RAGE_HP:
		return
	_ew_wake()
	boss_enraged = true
	speed *= BOSS_RAGE_SPEED
	contact_damage *= BOSS_RAGE_DAMAGE
	if ranged_damage > 0.0:
		ranged_damage *= BOSS_RAGE_DAMAGE
	set_meta("boss_damage_mult", float(get_meta("boss_damage_mult", 1.0)) * BOSS_RAGE_DAMAGE)
	_refresh_chill_tint()
	if is_inside_tree():
		CameraShakeScript.add_at(global_position, 0.35, 1200.0)
	if _ew_slot >= 0 and _ew_world != null:
		_ew_push_state()


const FEAR_REMOTE_VISUAL_SAFETY := 30.0

func _set_fear_visual(on: bool, duration: float = 0.0, announce: bool = true) -> void:
	if on:
		_spawn_fear_status_fx(duration)
	else:
		_remove_fear_status_fx()
	if (announce or not on) and NetworkManager.net_active(self) and NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			if on:
				NetworkManager.broadcast_enemy_vfx.rpc(net_id, "fear_start", {"duration": FEAR_REMOTE_VISUAL_SAFETY})
			else:
				NetworkManager.broadcast_enemy_vfx.rpc(net_id, "fear_stop")


func _spawn_fear_status_fx(duration: float) -> void:
	if not _fear_status_fx or not is_instance_valid(_fear_status_fx):
		_fear_status_fx = FearStatusFxScene.instantiate()
		add_child(_fear_status_fx)
	if _fear_status_fx.has_method("setup"):
		_fear_status_fx.setup(duration)


func _remove_fear_status_fx() -> void:
	if _fear_status_fx and is_instance_valid(_fear_status_fx):
		_fear_status_fx.queue_free()
	_fear_status_fx = null


func get_overhead_bar_offset() -> float:
	if frame_sprite:
		return -(cell_size * frame_sprite.scale.y * 0.5 + 26.0)
	return -70.0


func get_boss_marker_offset() -> float:
	var head: Variant = BossBarArtScript.head_top_local(frame_sprite)
	if head == null:
		return get_overhead_bar_offset()
	return float(head) - BossBarArtScript.PLATE_GAP - float(BossBarArtScript.PLATE_SIZE)


const GLOBAL_SPEED_SCALE := 0.528

const PLAYER_BODY_RADIUS := 11.4

const MELEE_HIT_RECOIL := 22.0


const ENEMY_SEPARATION_GAP := 2.0
const ENEMY_SEPARATION_CHECK_RADIUS := 100.0
const ENEMY_SEPARATION_SCALE := 0.75

const KNOCKBACK_DECAY := 1400.0
const KNOCKBACK_MAX_SPEED := 400.0
var _knockback_velocity: Vector2 = Vector2.ZERO


const KNOCKBACK_FORCE_RPC_INTERVAL_MSEC := 100
var _pending_net_force: Vector2 = Vector2.ZERO
var _last_net_force_msec: int = -100000

func apply_knockback_force(dir: Vector2, force: float) -> void:
	_ew_wake()
	if force <= 0.0 or anchored:
		return
	var d: Vector2 = dir.normalized() if dir.length() > 0.001 else Vector2.RIGHT
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id <= 0:
			return
		var now_msec: int = Time.get_ticks_msec()
		if now_msec - _last_net_force_msec > KNOCKBACK_FORCE_RPC_INTERVAL_MSEC * 3:
			_pending_net_force = Vector2.ZERO
		_pending_net_force += d * force
		if now_msec - _last_net_force_msec >= KNOCKBACK_FORCE_RPC_INTERVAL_MSEC:
			_last_net_force_msec = now_msec
			var total: Vector2 = _pending_net_force
			_pending_net_force = Vector2.ZERO
			if total.length() > 0.001:
				NetworkManager.request_enemy_knockback_force.rpc_id(NetworkManager._host_peer_id(), net_id, total.normalized(), total.length())
		return
	if _ew_slot >= 0:
		_ew_world.apply_knockback_force(_ew_slot, d, force)
		return
	_knockback_velocity += d * force
	if _knockback_velocity.length() > KNOCKBACK_MAX_SPEED:
		_knockback_velocity = _knockback_velocity.normalized() * KNOCKBACK_MAX_SPEED


const SKILL_PUSH_BOSS_MULT := 0.4
func apply_skill_push(dir: Vector2, distance: float, ult: bool = false) -> void:
	_ew_wake()
	if distance <= 0.0 or is_dead or anchored:
		return
	if is_boss and not ult:
		return
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.request_enemy_skill_push.rpc_id(NetworkManager._host_peer_id(), net_id, dir, distance)
		return
	if _ew_slot >= 0:
		_ew_push_state()
		_ew_world.apply_skill_push(_ew_slot, dir, distance)
		return
	var d: Vector2 = dir.normalized() if dir.length() > 0.001 else Vector2.RIGHT
	var dist: float = distance * (SKILL_PUSH_BOSS_MULT if is_boss else 1.0)
	var v0: float = sqrt(2.0 * KNOCKBACK_DECAY * dist)
	var along: float = _knockback_velocity.dot(d)
	_knockback_velocity += d * maxf(v0 - maxf(along, 0.0), 0.0)


const KNOCKBACK_DISTANCE_MAX := 60.0
const KNOCKBACK_DISTANCE_MULT := 0.20
const KNOCKBACK_REPEAT_WINDOW := 0.7
const KNOCKBACK_REPEAT_MULT := 0.25
var _last_knockback_msec: int = -100000

func apply_knockback_distance(dir: Vector2, distance: float) -> void:
	_ew_wake()
	if distance <= 0.0 or anchored:
		return
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.request_enemy_knockback.rpc_id(NetworkManager._host_peer_id(), net_id, dir, distance)
		return
	if _ew_slot >= 0:
		_ew_world.apply_knockback_distance(_ew_slot, dir, distance)
		return
	var d: Vector2 = dir.normalized() if dir.length() > 0.001 else Vector2.RIGHT
	var now_msec: int = Time.get_ticks_msec()
	var repeat_mult: float = KNOCKBACK_REPEAT_MULT if (now_msec - _last_knockback_msec) < int(KNOCKBACK_REPEAT_WINDOW * 1000.0) else 1.0
	_last_knockback_msec = now_msec
	var v0: float = sqrt(2.0 * KNOCKBACK_DECAY * minf(distance * KNOCKBACK_DISTANCE_MULT * repeat_mult, KNOCKBACK_DISTANCE_MAX))
	var along: float = _knockback_velocity.dot(d)
	if along < v0:
		_knockback_velocity += d * (v0 - maxf(along, 0.0))


static var _forest_layer: TileMapLayer = null
static var _forest_inv: Transform2D = Transform2D.IDENTITY
static var _forest_frame: int = -1

static func _refresh_forest_cache() -> bool:
	var f: int = Engine.get_physics_frames()
	if f != _forest_frame:
		_forest_frame = f
		_forest_layer = GameManager.get_forest_layer()
		if _forest_layer != null:
			_forest_inv = _forest_layer.global_transform.affine_inverse()
	return _forest_layer != null

static func _forest_blocked(world_pos: Vector2) -> bool:
	return _forest_layer.get_cell_source_id(_forest_layer.local_to_map(_forest_inv * world_pos)) != -1


const LOS_SAMPLE_STEP := 10.0
const LOS_END_IGNORE := 10.0
const LOS_CACHE_MSEC := 150
var _los_target_id: int = 0
var _los_until_msec: int = 0
var _los_value: bool = true

func _has_line_of_sight(target: Node2D) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	var now: int = Time.get_ticks_msec()
	var tid: int = target.get_instance_id()
	if tid == _los_target_id and now < _los_until_msec:
		return _los_value
	_los_target_id = tid
	_los_until_msec = now + LOS_CACHE_MSEC
	_los_value = line_of_sight_clear(global_position, target.global_position)
	return _los_value


static func line_of_sight_clear(a: Vector2, b: Vector2) -> bool:
	if not _refresh_forest_cache():
		return true
	var length: float = a.distance_to(b)
	if length <= LOS_END_IGNORE * 2.0:
		return true
	var dir: Vector2 = (b - a) / length
	var d: float = LOS_END_IGNORE
	while d <= length - LOS_END_IGNORE:
		if _forest_blocked(a + dir * d):
			return false
		d += LOS_SAMPLE_STEP
	return true


const SEPARATION_GRID_CELL_SIZE: float = 140.0
static var _sep_cell: float = SEPARATION_GRID_CELL_SIZE
static var _separation_grid: Dictionary = {}
static var _separation_grid_frame: int = -1

static var _flat_positions: PackedVector2Array = PackedVector2Array()
static var _flat_radii: PackedFloat32Array = PackedFloat32Array()
static var _flat_nodes: Array = []
static var _cell_indices: Dictionary = {}

static func _rebuild_separation_grid_if_needed(tree: SceneTree) -> void:
	var frame: int = Engine.get_physics_frames()
	if frame == _separation_grid_frame:
		return
	_separation_grid_frame = frame
	_separation_grid.clear()
	_flat_positions.resize(0)
	_flat_radii.resize(0)
	_flat_nodes.clear()
	_cell_indices.clear()
	var max_r: float = 0.0
	for e in tree.get_nodes_in_group("enemies"):
		if not is_instance_valid(e):
			continue
		var r: float = 20.0
		var en: Enemy = e as Enemy
		if en != null:
			if en.is_dead:
				continue
			r = en._body_radius
		else:
			if e.get("is_dead") == true:
				continue
			var r_variant = e.get("_body_radius")
			if r_variant != null:
				r = float(r_variant)
		_flat_positions.append((e as Node2D).global_position)
		_flat_radii.append(r)
		_flat_nodes.append(e)
		max_r = maxf(max_r, r)
	_sep_cell = clampf((2.0 * max_r) * ENEMY_SEPARATION_SCALE + ENEMY_SEPARATION_GAP, 24.0, SEPARATION_GRID_CELL_SIZE)
	for idx in range(_flat_positions.size()):
		var pos: Vector2 = _flat_positions[idx]
		var cell: Vector2i = Vector2i(floori(pos.x / _sep_cell), floori(pos.y / _sep_cell))
		if not _separation_grid.has(cell):
			_separation_grid[cell] = []
			_cell_indices[cell] = []
		(_separation_grid[cell] as Array).append(_flat_nodes[idx])
		(_cell_indices[cell] as Array).append(idx)


static func get_enemies_near(tree: SceneTree, pos: Vector2, radius: float) -> Array:
	var ew = EnemyWorldBridgeScript.enemies_near(tree, pos, radius)
	if ew != null:
		return ew
	_rebuild_separation_grid_if_needed(tree)
	var result: Array = []
	if radius <= 0.0:
		return result
	var cell_radius: int = maxi(1, ceili(radius / _sep_cell))
	var center_cell: Vector2i = Vector2i(floori(pos.x / _sep_cell), floori(pos.y / _sep_cell))
	var radius_sq: float = radius * radius
	for dx in range(-cell_radius, cell_radius + 1):
		for dy in range(-cell_radius, cell_radius + 1):
			var cell: Vector2i = center_cell + Vector2i(dx, dy)
			if not _separation_grid.has(cell):
				continue
			for e in (_separation_grid[cell] as Array):
				if not is_instance_valid(e):
					continue
				if pos.distance_squared_to(e.global_position) <= radius_sq:
					result.append(e)
	return result


func _pairwise_separation_push(e: Node) -> Vector2:
	if e == self or not is_instance_valid(e) or e.get("is_dead") == true:
		return Vector2.ZERO
	var to_me: Vector2 = global_position - e.global_position
	var dist_sq: float = to_me.length_squared()
	if dist_sq >= ENEMY_SEPARATION_CHECK_RADIUS * ENEMY_SEPARATION_CHECK_RADIUS:
		return Vector2.ZERO
	var d: float = sqrt(dist_sq)
	if d < 0.001:
		to_me = Vector2(randf_range(-0.5, 0.5), randf_range(-0.5, 0.5))
		d = to_me.length()
		if d < 0.001:
			return Vector2.ZERO
	var other_radius: float = 20.0
	var r_variant = e.get("_body_radius")
	if r_variant != null:
		other_radius = float(r_variant)
	var min_gap: float = (_body_radius + other_radius) * ENEMY_SEPARATION_SCALE + ENEMY_SEPARATION_GAP
	if d < min_gap:
		var overlap: float = (min_gap - d) / min_gap
		return (to_me / d) * overlap
	return Vector2.ZERO


func _apply_global_size_scale() -> void:
	var k: float = EntityScale.SIZE * _size_extra()
	if is_equal_approx(k, 1.0):
		return
	if frame_sprite:
		frame_sprite.scale *= k
	if anim_sprite:
		anim_sprite.scale *= k
	EntityScale.shrink_collision(body_collision, k)
	if hit_area:
		EntityScale.shrink_collision(hit_area.get_node_or_null("HitCollision"), k)


func _size_extra() -> float:
	return 1.0


func _ready() -> void:
	PhysicsInterp.opt_in(self)
	add_to_group("enemies")
	CreatureAmbientSound.ensure(get_tree())
	_is_lich = LichFlame.is_lich(self)
	speed *= GLOBAL_SPEED_SCALE * EntityScale.SPEED
	if not is_ranged:
		speed *= 1.05
	_apply_difficulty_scaling()
	health = max_health
	health_changed.emit(health, max_health)

	_apply_global_size_scale()

	if body_collision and body_collision.shape is CircleShape2D:
		_body_radius = body_collision.shape.radius

	if frame_sprite and not walk_texture:
		walk_texture = frame_sprite.texture
	if frame_sprite and idle_texture == null:
		idle_texture = _derive_idle_texture(walk_texture)
	_setup_attack_timing()
	_is_minotaur = scene_file_path.ends_with("enemy_minotaur1.tscn")
	if _is_minotaur:
		add_child(MinotaurStepsScript.new())

	if anim_sprite and anim_sprite.sprite_frames and anim_sprite.sprite_frames.has_animation("walk"):
		anim_sprite.play("walk")

	if hit_area:
		hit_area.body_entered.connect(_on_hit_area_body_entered)
		hit_area.body_exited.connect(_on_hit_area_body_exited)

	_create_overhead_bar()
	_ew_try_register()


func _create_overhead_bar() -> void:
	if not is_boss:
		return
	if _overhead_bar and is_instance_valid(_overhead_bar):
		return
	_overhead_bar = Node2D.new()
	_overhead_bar.set_script(preload("res://scripts/boss_skull_marker.gd"))
	add_child(_overhead_bar)
	_overhead_bar.set_offset(get_boss_marker_offset())
	_overhead_bar.set_health(health, max_health)
	_overhead_bar.set_shield(item_shield_hp, item_shield_max)
	_overhead_bar.visible = _overhead_bar_always_visible


func set_overhead_bar_always_visible() -> void:
	if not is_boss:
		return
	_overhead_bar_always_visible = true
	_create_overhead_bar()
	if _overhead_bar and is_instance_valid(_overhead_bar):
		_overhead_bar.visible = true


func _show_overhead_bar() -> void:
	_ew_wake()
	if not is_boss or not _overhead_bar or not is_instance_valid(_overhead_bar):
		return
	_overhead_bar.set_health(health, max_health)
	_overhead_bar.set_shield(item_shield_hp, item_shield_max)
	_overhead_bar.visible = true


var _interp_prev_pos: Vector2 = Vector2.ZERO:
	get:
		return _ew_world.get_prev_position(_ew_slot) if _ew_slot >= 0 else _interp_prev_pos
var _interp_prev_frame: int = -1:
	get:
		return Engine.get_physics_frames() if _ew_slot >= 0 else _interp_prev_frame


const EnemyWorldConfigScript := preload("res://scripts/enemy_world/enemy_world_config.gd")
const EnemyWorldBridgeScript := preload("res://scripts/enemy_world/enemy_world_bridge.gd")
const EW_F_FROZEN := 1 << 1
const EW_F_ROOTED := 1 << 2
const EW_F_ATTACK_LOCK := 1 << 3
const EW_F_ABILITY_LOCK := 1 << 4
const EW_F_RANGED := 1 << 5
const EW_F_BOSS := 1 << 6
const EW_F_GHOST_INVISIBLE := 1 << 7
const EW_F_FEAR_FLEE := 1 << 10
const EW_F_FEAR_WANDER := 1 << 11
const EW_F_UNTARGETABLE := 1 << 12
const EW_F_PUPPET := 1 << 13
const EW_F_ANCHORED := 1 << 14
const EW_E_MELEE := 0
const EW_E_BARRIER_HIT := 1
const EW_E_GHOST_REVEAL := 2
const EW_E_RANGED_FIRE := 3
const EW_E_HOMING_FIRE := 4
const EW_E_TAUNT_LOST := 5
const EW_E_LOCO := 6
const EW_A_WALK := 0
const EW_A_IDLE := 1
const EW_A_OTHER := 2
const EW_A_HOLD := 3
static var _ew_hold_on: bool = OS.get_environment("EW_HOLD") != "0"

var _ew_slot: int = -1
var _ew_hold: bool = false
var _ew_puppet: bool = false
var _ew_bridge: Node = null
var _ew_world: Object = null
var _ew_awake: bool = false
var _ew_tick_stamp: int = -1
var _ew_sent_flags: int = -1
var _ew_sent_speed: float = -1.0
var _ew_sent_speed_mult: float = -1.0
var _ew_sent_rage_mult: float = -1.0
var _ew_sent_radius: float = -1.0
var _ew_sent_contact_interval: float = -1.0
var _ew_sent_ranged: Vector3 = Vector3(-1.0, -1.0, -1.0)
var _ew_sent_walk_mult: float = -1.0
var _ew_sent_hit_radius: float = -1.0
var _ew_hit_collision: CollisionShape2D = null
var _ew_hr_wait: int = 0
var _ew_hr_cache: float = -1.0
static var _ew_dormancy_on: bool = OS.get_environment("EW_DORMANT") != "0"
const EW_DORM_MIN_TICKS := 4
const EW_DORM_MARGIN_TICKS := 2
var _ew_dormant: bool = false
var _ew_dorm_t0: float = 0.0
var _ew_dorm_idx: int = -1


static var _ew_warned_unregistered: bool = false

func _ew_warn_unregistered() -> void:
	if _ew_warned_unregistered:
		return
	_ew_warned_unregistered = true
	push_warning("Yaratık C++ EnemyWorld'e kaydolamadı (eklenti yüklü mü? %s, current_scene: %s) - kayıtsız yaratıklar hareket etmez"
			% [str(ClassDB.class_exists("EnemyWorld")), str(get_tree().current_scene != null if is_inside_tree() else false)])


func _ew_try_register() -> void:
	if _ew_slot >= 0:
		return
	if not EnemyWorldConfigScript.enabled():
		return
	_ew_puppet = NetworkManager.net_active(self) and not NetworkManager.is_host
	if _ew_puppet and not EnemyWorldConfigScript.puppets_enabled():
		return
	if is_dead or not is_inside_tree():
		return
	_ew_bridge = EnemyWorldBridgeScript.get_or_create(get_tree())
	if _ew_bridge == null:
		return
	_ew_world = _ew_bridge.world
	_ew_hit_collision = hit_area.get_node_or_null("HitCollision") as CollisionShape2D if hit_area else null
	_ew_sent_hit_radius = _ew_hit_radius()
	_ew_slot = _ew_bridge.register(self, frame_sprite, {"hit_radius": _ew_sent_hit_radius, "aim_lift": get_aim_lift(), "radius": _body_radius, "speed": speed,
			"contact_interval": contact_interval, "ranged_range": ranged_range,
			"ranged_interval": ranged_attack_interval, "homing_interval": normal_attack_interval,
			"anim_sprite": anim_sprite, "walking": frame_sprite != null,
			"cols": frame_sprite.hframes if frame_sprite else 1, "fps": sprite_fps, "walk_mult": _walk_anim_mult,
			"idle_tex": idle_texture != null, "flags": EW_F_PUPPET if _ew_puppet else 0})
	if _ew_puppet and _network_state_received:
		_ew_world.set_net_target(_ew_slot, _network_target_position, _network_velocity)
	_ew_sent_flags = -1
	_ew_sent_speed = speed
	_ew_sent_radius = _body_radius
	_ew_sent_contact_interval = contact_interval
	_ew_sent_ranged = Vector3(ranged_range, ranged_attack_interval, normal_attack_interval)
	_ew_sent_walk_mult = _walk_anim_mult
	set_physics_process(false)
	if body_collision:
		body_collision.set_deferred("disabled", true)
	if hit_area:
		hit_area.set_deferred("monitoring", false)
		hit_area.set_deferred("monitorable", false)
	set_notify_transform(false)
	if hit_area:
		hit_area.set_notify_transform(false)
	_ew_awake = false
	_ew_wake()


func _ew_unregister() -> void:
	if _ew_slot < 0:
		return
	if not is_instance_valid(_ew_world):
		_ew_slot = -1
		_ew_world = null
		_ew_dormant = false
		_ew_hold = false
		_ew_awake = false
		return
	_sprite_row = _ew_world.get_facing_row(_ew_slot)
	_flip_h = _ew_world.get_face_left(_ew_slot)
	_interp_prev_pos = global_position
	if _ew_bridge != null and is_instance_valid(_ew_bridge):
		if _ew_dormant:
			_ew_dorm_resume()
		_ew_bridge.unregister(_ew_slot)
	_ew_dormant = false
	_ew_hold = false
	_ew_slot = -1
	_ew_world = null
	_ew_awake = false
	set_notify_transform(true)
	if hit_area:
		hit_area.set_notify_transform(true)
	set_physics_process(true)


func _exit_tree() -> void:
	if _ew_slot >= 0:
		_ew_unregister()


func _ew_wake() -> void:
	if _ew_slot >= 0 and not _ew_awake:
		if _ew_dormant:
			_ew_dorm_resume()
		_ew_awake = true
		_ew_bridge.wake(self)


func _ew_still_active() -> bool:
	if _ew_puppet:
		return _flash_time_left > 0.0 or mark_stacks > 0 or _surge_left > 0.0 or _state_duration > 0.0 or (_state != State.WALK and _state != State.IDLE)
	if _ew_hard_active():
		return true
	return not _ew_dormant and (_abilities != null or (_ew_hold and _state_duration > 0.0) or (item_shield_max > 0.0 and (item_shield_regen_delay > 0.0 or item_shield_hp < item_shield_max)))


func _ew_hard_active() -> bool:
	return _flash_time_left > 0.0 or is_frozen or is_feared or is_stunned or not _abilities_checked \
			or ability_move_lock > 0.0 or _in_melee_windup() or (not _ew_hold and (_state_duration > 0.0 or (_state != State.WALK and _state != State.IDLE))) \
			or (_overhead_bar_hide_timer > 0.0 and _overhead_bar != null and not _overhead_bar_always_visible) \
			or not _poison_stack_time.is_empty() or burn_time_left > 0.0 or mark_stacks > 0 or bleed_stacks > 0 \
			or shock_time_left > 0.0 or _sleep_time > 0.0 or not _plague.is_empty() or not _enchant_flags.is_empty() \
			or chill_stacks > 0 or _boss_chill_stacks > 0 \
			or _slow_timer > 0.0 or _slow_fx_time_left > 0.0 or _slow_fx_broadcast_cooldown > 0.0 \
			or _root_timer > 0.0 or not _bee_poison_stacks.is_empty() or is_mad or _sea_wading or _surge_left > 0.0


func _ew_try_dormant(delta: float) -> bool:
	if not _ew_dormancy_on or is_boss or is_elite or _ew_puppet or _ew_bridge == null or delta <= 0.0:
		return false
	var until: float = INF
	if _abilities != null:
		var rem: float = _abilities.quiet_remaining()
		if rem < 0.0:
			return false
		rem -= EW_DORM_MARGIN_TICKS * delta
		if rem < EW_DORM_MIN_TICKS * delta:
			return false
		until = _ew_bridge._clock + rem
	if _state_duration > 0.0:
		var state_rem: float = _state_duration - EW_DORM_MARGIN_TICKS * delta
		if state_rem < EW_DORM_MIN_TICKS * delta:
			return false
		until = minf(until, _ew_bridge._clock + state_rem)
	_ew_dorm_t0 = _ew_bridge._clock
	_ew_dorm_idx = _ew_bridge.dormant_add(self, until)
	_ew_dormant = true
	return true


func _ew_dorm_sync(to: float) -> void:
	var dt: float = to - _ew_dorm_t0
	if dt <= 0.0:
		return
	_ew_dorm_t0 = to
	if _state_duration > 0.0:
		_state_duration -= dt
	if _abilities != null:
		_abilities.fast_forward(dt)
	if item_shield_max > 0.0:
		var regen_time: float = dt
		if item_shield_regen_delay > 0.0:
			regen_time = maxf(0.0, dt - item_shield_regen_delay)
			item_shield_regen_delay -= dt
		if regen_time > 0.0 and item_shield_hp < item_shield_max:
			item_shield_hp = minf(item_shield_max, item_shield_hp + item_shield_max * ITEM_SHIELD_REGEN_RATE * regen_time)
			item_shield_changed.emit(item_shield_hp, item_shield_max)


func _ew_dorm_resume() -> void:
	_ew_dorm_sync(_ew_bridge._sync_clock)
	_ew_bridge.dormant_remove(_ew_dorm_idx)
	_ew_dorm_idx = -1
	_ew_dormant = false


func _ew_dorm_due(prev_clock: float) -> void:
	_ew_dorm_sync(prev_clock)
	_ew_dorm_idx = -1
	_ew_dormant = false
	if _ew_slot >= 0 and not _ew_awake:
		_ew_awake = true
		_ew_bridge.wake(self)


func shield_now() -> float:
	if _ew_dormant:
		_ew_dorm_sync(_ew_bridge._sync_clock)
	return item_shield_hp


func _melee_too_far(target: Node2D) -> bool:
	if not (target.is_in_group("player") or target.is_in_group("remote_players")):
		return false
	var sep: float = (_body_radius + PLAYER_BODY_RADIUS) * GameManager.BODY_BLOCK_SCALE
	return global_position.distance_to(target.global_position) > sep + MELEE_REACH_EXTRA


func _ew_on_event(type: int, target: Node2D) -> void:
	if is_dead:
		return
	if is_frozen and type in [EW_E_MELEE, EW_E_BARRIER_HIT, EW_E_RANGED_FIRE, EW_E_HOMING_FIRE]:
		return
	match type:
		EW_E_MELEE:
			if target == null:
				return
			if _abilities != null and _abilities.melee_blocked():
				return
			if _melee_hit_pending:
				return
			if not is_ranged:
				if _melee_too_far(target):
					if _ew_slot >= 0 and _ew_world != null:
						_ew_world.set_contact_timer(_ew_slot, MELEE_RETRY_SECONDS)
					return
				var dur: float = _anim_length_for(State.ATTACK)
				_enter_state(State.ATTACK, dur if dur > 0.0 else 0.35)
				_broadcast_attack_state()
				_queue_hit(_melee_hit_delay, target, HIT_MELEE)
			elif target.has_method("take_damage"):
				var dur2: float = _anim_length_for(State.ATTACK)
				_enter_state(State.ATTACK, dur2 if dur2 > 0.0 else 0.35)
				_broadcast_attack_state()
				_queue_hit(_melee_hit_delay, target, HIT_DIRECT)
		EW_E_BARRIER_HIT:
			if _melee_hit_pending:
				return
			if target != null and target.has_method("take_paladin_barrier_damage"):
				var shield_dur: float = _anim_length_for(State.ATTACK)
				_enter_state(State.ATTACK, shield_dur if shield_dur > 0.0 else 0.35)
				_broadcast_attack_state()
				_queue_hit(_melee_hit_delay, target, HIT_BARRIER)
		EW_E_GHOST_REVEAL:
			if _abilities != null:
				_abilities.ghost_reveal(true)
		EW_E_RANGED_FIRE:
			if target != null:
				var to_t: Vector2 = target.global_position - global_position
				_fire_ranged_attack(to_t.normalized() if to_t.length() > 0.1 else Vector2.ZERO, target)
		EW_E_HOMING_FIRE:
			_fire_homing_attack(target)
		EW_E_TAUNT_LOST:
			_taunt_target = null
			_set_taunt_visual(false)


func _ew_on_loco(new_anim_state: int) -> void:
	if is_dead:
		return
	_enter_state(State.IDLE if new_anim_state == EW_A_IDLE else State.WALK)


func _ew_anim_state_changed() -> void:
	var s: int = EW_A_WALK if _state == State.WALK else (EW_A_IDLE if _state == State.IDLE else EW_A_OTHER)
	if s == EW_A_OTHER and _ew_hold_ok():
		s = EW_A_HOLD
	_ew_hold = s == EW_A_HOLD
	_ew_world.set_anim_state(_ew_slot, s, frame_sprite.hframes if frame_sprite else 1,
			sprite_fps * (_attack_anim_mult if _ew_hold else 1.0), _walk_anim_mult, idle_texture != null)
	_ew_sent_walk_mult = _walk_anim_mult
	if s == EW_A_OTHER or s == EW_A_HOLD:
		_ew_wake()


func _ew_hold_ok() -> bool:
	return _ew_hold_on and _state == State.ATTACK and not _ew_puppet and not is_boss and _pose_override == 0 and _special_tex == null and special_textures.is_empty() \
			and not _is_lich


func _ew_tick(delta: float) -> void:
	if _ew_puppet:
		_ew_tick_puppet(delta)
		return
	if _ew_dormant:
		_ew_dorm_resume()
	if _abilities != null and not (_flash_time_left > 0.0 or is_frozen or is_feared or is_stunned or ability_move_lock > 0.0 or _state_duration > 0.0 \
			or _overhead_bar_hide_timer > 0.0 or (item_shield_max > 0.0 and (item_shield_regen_delay > 0.0 or item_shield_hp < item_shield_max)) or burn_time_left > 0.0 or mark_stacks > 0 or bleed_stacks > 0 \
			or shock_time_left > 0.0 or _sleep_time > 0.0 or chill_stacks > 0 or _boss_chill_stacks > 0 or _slow_timer > 0.0 \
			or _slow_fx_time_left > 0.0 or _slow_fx_broadcast_cooldown > 0.0 or _root_timer > 0.0 or is_mad \
			or (_state != State.WALK and _state != State.IDLE) or not _poison_stack_time.is_empty() or not _plague.is_empty() \
			or not _enchant_flags.is_empty() or not _bee_poison_stacks.is_empty() or _sea_wading or _surge_left > 0.0):
		if _abilities.process_fast(delta):
			if _ew_try_dormant(delta):
				_ew_awake = false
			return
	if _flash_time_left > 0.0:
		_tick_hit_flash(delta)
	if _overhead_bar_hide_timer > 0.0 and _overhead_bar and is_instance_valid(_overhead_bar) and not _overhead_bar_always_visible:
		_overhead_bar_hide_timer -= delta
		if _overhead_bar_hide_timer <= 0.0:
			_overhead_bar.visible = false
	if is_frozen:
		_process_freeze(delta)
	if is_feared:
		_process_fear(delta)
	if not _abilities_checked:
		_init_abilities()
	if _abilities != null:
		if not is_frozen and not is_feared and not is_stunned:
			if not _abilities.process_fast(delta):
				var player: Node2D = null
				var dist: float = INF
				var ti: int = _ew_world.get_target(_ew_slot)
				if ti >= 0:
					player = _ew_bridge.target_node(ti)
					dist = _ew_world.get_target_dist(_ew_slot)
				_abilities.process(delta, player, dist)
		elif is_ability_invisible:
			_abilities.ghost_reveal(false)
	if is_dead or _ew_slot < 0:
		return
	if ability_move_lock > 0.0:
		ability_move_lock -= delta
	if item_shield_max > 0.0:
		_process_item_shield(delta)
	if not _poison_stack_time.is_empty():
		_process_poison(delta)
	if burn_time_left > 0.0:
		_process_burn(delta)
	if mark_stacks > 0:
		_process_mark(delta)
	if bleed_stacks > 0:
		_process_bleed(delta)
	if shock_time_left > 0.0 or _sleep_time > 0.0 or not _plague.is_empty() or not _enchant_flags.is_empty():
		_process_enchant_status(delta)
	if chill_stacks > 0:
		_process_chill(delta)
	if _boss_chill_stacks > 0:
		_process_boss_chill(delta)
	if _slow_timer > 0.0 or _slow_fx_time_left > 0.0 or _slow_fx_broadcast_cooldown > 0.0:
		_process_slow(delta)
	if _root_timer > 0.0:
		_process_root(delta)
	if is_mad:
		_process_madness(delta)
	if not _bee_poison_stacks.is_empty():
		_process_bee_poison(delta)
	if _surge_left > 0.0:
		_process_surge(delta)
	if is_dead or _ew_slot < 0:
		return
	if _state_duration > 0.0:
		_update_state_timer(delta)
	if frame_sprite and _state != State.WALK and _state != State.IDLE and not _ew_hold:
		_sprite_row = _ew_world.get_facing_row(_ew_slot)
		_advance_frame_sprite(delta)
	_ew_push_state()
	if _ew_hard_active():
		_ew_awake = true
	elif _abilities == null and not (_ew_hold and _state_duration > 0.0) and not (item_shield_max > 0.0 and (item_shield_regen_delay > 0.0 or item_shield_hp < item_shield_max)):
		_ew_awake = false
	else:
		_ew_awake = not _ew_try_dormant(delta)


func _ew_tick_puppet(delta: float) -> void:
	if _flash_time_left > 0.0:
		_tick_hit_flash(delta)
	if mark_stacks > 0:
		_process_mark(delta)
	if _surge_left > 0.0:
		_process_surge(delta)
	if is_dead or _ew_slot < 0:
		return
	_update_state_timer(delta)
	if frame_sprite and _state != State.WALK and _state != State.IDLE:
		_sprite_row = _ew_world.get_facing_row(_ew_slot)
		_advance_frame_sprite(delta)
	_ew_push_state()
	_ew_awake = _ew_still_active()

func _ew_push_speed_mult() -> void:
	var sm: float = maxf(0.0, 1.0 - chill_stacks * 0.20) * maxf(0.0, 1.0 - _slow_percent)
	if _base_repel:
		sm *= BASE_REPEL_SPEED_MULT
	if _sea_slow_on and not _ew_puppet:
		_sea_wading = TerrainCollisionScript.in_water(global_position)
		if _sea_wading:
			sm *= SEA_SPEED_MULT
	if _wade_slow and not _ew_puppet:
		sm *= SEA_SPEED_MULT
	if sm != _ew_sent_speed_mult:
		_ew_sent_speed_mult = sm
		_ew_world.set_speed_mult(_ew_slot, sm)


func _ew_push_state() -> void:
	var f: int = 0
	if is_frozen:
		f |= EW_F_FROZEN
	if is_rooted:
		f |= EW_F_ROOTED
	if _state == State.ATTACK and not _in_melee_windup():
		f |= EW_F_ATTACK_LOCK
	if ability_move_lock > 0.0:
		f |= EW_F_ABILITY_LOCK
	if is_ranged:
		f |= EW_F_RANGED
	if is_boss:
		f |= EW_F_BOSS
	if is_ability_invisible and _abilities != null:
		f |= EW_F_GHOST_INVISIBLE
	if is_feared:
		f |= EW_F_FEAR_WANDER if _fear_wander else EW_F_FEAR_FLEE
	if is_ability_invisible or is_retreating:
		f |= EW_F_UNTARGETABLE
	if _ew_puppet:
		f |= EW_F_PUPPET
	if anchored:
		f |= EW_F_ANCHORED
	if f != _ew_sent_flags:
		_ew_sent_flags = f
		_ew_world.set_flags(_ew_slot, f)
	if speed != _ew_sent_speed:
		_ew_sent_speed = speed
		_ew_world.set_speed(_ew_slot, speed)
	_ew_push_speed_mult()
	var rm: float = (_rage_speed_mult() if is_raging else 1.0) * gate_rush_mult * _surge_speed_mult()
	if rm != _ew_sent_rage_mult:
		_ew_sent_rage_mult = rm
		_ew_world.set_rage_mult(_ew_slot, rm)
	if _body_radius != _ew_sent_radius:
		_ew_sent_radius = _body_radius
		_ew_world.set_radius(_ew_slot, _body_radius)
	if contact_interval != _ew_sent_contact_interval:
		_ew_sent_contact_interval = contact_interval
		_ew_world.set_contact(_ew_slot, contact_interval, 0.0)
	var rv := Vector3(ranged_range, ranged_attack_interval, normal_attack_interval)
	if rv != _ew_sent_ranged:
		_ew_sent_ranged = rv
		_ew_world.set_ranged(_ew_slot, ranged_range, ranged_attack_interval, normal_attack_interval)
	if _walk_anim_mult != _ew_sent_walk_mult:
		if _ew_hold:
			_ew_sent_walk_mult = _walk_anim_mult
		else:
			_ew_anim_state_changed()
	_ew_hr_wait -= 1
	if _ew_hr_wait <= 0:
		_ew_hr_wait = 15
		_ew_hr_cache = _ew_hit_radius()
	var hr: float = _ew_hr_cache
	if hr != _ew_sent_hit_radius:
		_ew_sent_hit_radius = hr
		_ew_world.set_hit_radius(_ew_slot, hr)


static var _shot_half_px_cache: Dictionary = {}


func get_shot_radius() -> float:
	if frame_sprite == null:
		return _body_radius
	var tex: Texture2D = walk_texture if walk_texture else frame_sprite.texture
	if tex == null:
		return _body_radius
	var key: String = "%s|%d" % [tex.resource_path if tex.resource_path != "" else str(tex.get_rid()), cell_size]
	if not _shot_half_px_cache.has(key):
		_shot_half_px_cache[key] = EnemyShotTable.HALF_PX[key] if EnemyShotTable.HALF_PX.has(key) else shot_half_px(tex, cell_size)
	var half_px: float = float(_shot_half_px_cache[key])
	if half_px <= 0.0:
		return _body_radius
	return half_px * absf(frame_sprite.global_scale.x)


static func shot_half_px(tex: Texture2D, cell: int) -> float:
	var img: Image = tex.get_image()
	if img == null or cell <= 0:
		return 0.0
	if img.is_compressed():
		img.decompress()
	var size_i: Vector2i = img.get_size()
	var widths: Array[int] = []
	for r in range(maxi(1, size_i.y / cell)):
		for c in range(maxi(1, size_i.x / cell)):
			var used: Rect2i = img.get_region(Rect2i(c * cell, r * cell, cell, cell).intersection(Rect2i(Vector2i.ZERO, size_i))).get_used_rect()
			if used.size.x > 0:
				widths.append(used.size.x)
	if widths.is_empty():
		return 0.0
	widths.sort()
	return widths[widths.size() / 2] * 0.5


func _ew_hit_radius() -> float:
	if _ew_hit_collision == null or not (_ew_hit_collision.shape is CircleShape2D):
		return 0.0
	return (_ew_hit_collision.shape as CircleShape2D).radius * absf(_ew_hit_collision.global_scale.x)


func _physics_process(delta: float) -> void:
	_interp_prev_pos = global_position
	_interp_prev_frame = Engine.get_physics_frames()
	if _flash_time_left > 0.0:
		_tick_hit_flash(delta)
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		if _network_state_received and not is_dead:
			_network_time_since_update += delta
			var extrap_time: float = min(_network_time_since_update, 0.7)
			var predicted_target: Vector2 = _network_target_position + _network_velocity * extrap_time
			var to_target: Vector2 = predicted_target - global_position
			if _network_velocity.length() > 15.0 and to_target.length() > 2.0:
				_update_facing(to_target.normalized())
			elif Engine.get_physics_frames() % AI_THINK_INTERVAL_FRAMES == get_instance_id() % AI_THINK_INTERVAL_FRAMES:
				var facing_target: Node2D = null
				if is_instance_valid(GameManager.defend_tree_ref):
					facing_target = GameManager.defend_tree_ref
				else:
					facing_target = _find_closest_target_player()
				if facing_target and is_instance_valid(facing_target):
					var to_facing: Vector2 = facing_target.global_position - global_position
					if to_facing.length() > 2.0:
						_update_facing(to_facing.normalized())
			global_position = global_position.lerp(predicted_target, min(1.0, delta * 18.0))
		_update_locomotion_state(delta)
		_update_state_timer(delta)
		if mark_stacks > 0:
			_process_mark(delta)
		if frame_sprite:
			_advance_frame_sprite(delta)
		return
	if _overhead_bar and is_instance_valid(_overhead_bar) and not _overhead_bar_always_visible and _overhead_bar_hide_timer > 0.0:
		_overhead_bar_hide_timer -= delta
		if _overhead_bar_hide_timer <= 0.0:
			_overhead_bar.visible = false

	if not is_dead:
		if _ew_slot < 0:
			_ew_try_register()
		if _ew_slot >= 0:
			return
		_ew_warn_unregistered()
	_update_locomotion_state(delta)
	_update_state_timer(delta)

	if frame_sprite:
		_advance_frame_sprite(delta)


func _shot_origin() -> Vector2:
	if not _is_lich or frame_sprite == null:
		return global_position
	var row: int = _ew_world.get_facing_row(_ew_slot) if (_ew_slot >= 0 and _ew_world != null) else _sprite_row
	return LichFlame.staff_tip_global(frame_sprite, row)


func _fire_ranged_attack(dir: Vector2, target: Node = null) -> void:
	var dur: float = _anim_length_for(State.ATTACK)
	var attack_dur: float = dur if dur > 0.0 else 0.4
	_enter_state(State.ATTACK, attack_dur)
	_broadcast_attack_state()
	var origin: Vector2 = _shot_origin()
	if origin != global_position and target is Node2D and is_instance_valid(target):
		var to_t: Vector2 = (target as Node2D).global_position - origin
		if to_t.length() > 0.1:
			dir = to_t.normalized()
	var style: int = LichFlame.STYLE_SPELL if _is_lich else LichFlame.STYLE_ORB
	var tint: Color = LichFlame.TINT if _is_lich else projectile_tint
	var proj = EnemyProjectileScene.instantiate()
	proj.global_position = origin
	proj.direction = dir
	proj.style = style
	proj.damage = (ranged_damage if ranged_damage > 0.0 else contact_damage) * RANGED_SPELL_DAMAGE_MULT
	proj.source = self
	proj.tint = tint
	get_tree().current_scene.call_deferred("add_child", proj)

	if NetworkManager.net_active(self) and NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		NetworkManager.broadcast_enemy_projectile.rpc(origin, dir, false, tint, net_id, style)


func _fire_homing_attack(target: Node2D = null) -> void:
	var player: Node2D = target if (target != null and is_instance_valid(target)) else _find_closest_target_player()
	if not player or not is_instance_valid(player):
		return
	if not _has_line_of_sight(player):
		return
	var origin: Vector2 = _shot_origin()
	var proj = EnemyProjectileScene.instantiate()
	proj.global_position = origin
	proj.direction = (player.global_position - origin).normalized()
	proj.damage = (ranged_damage if ranged_damage > 0.0 else contact_damage) * normal_attack_damage_mult
	proj.source = self
	proj.style = LichFlame.STYLE_SMALL if _is_lich else LichFlame.STYLE_ORB
	proj.tint = (LichFlame.TINT if _is_lich else projectile_tint).lightened(0.35)
	get_tree().current_scene.call_deferred("add_child", proj)

	if NetworkManager.net_active(self) and NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		NetworkManager.broadcast_enemy_projectile.rpc(origin, proj.direction, false, proj.tint, net_id, proj.style)


static func _derive_idle_texture(walk: Texture2D) -> Texture2D:
	if walk == null:
		return null
	var path: String = walk.resource_path
	if path.is_empty():
		return null
	for pair: Array in [["_Walk_", "_Idle_"], ["_walk_", "_idle_"], ["Walk", "Idle"], ["walk", "idle"]]:
		if not path.contains(String(pair[0])):
			continue
		var candidate: String = path.replace(String(pair[0]), String(pair[1]))
		if candidate != path and ResourceLoader.exists(candidate):
			return load(candidate) as Texture2D
	return null


func _update_locomotion_state(delta: float) -> void:
	if delta <= 0.0:
		return
	if not _loco_initialized:
		_loco_prev_pos = global_position
		_loco_initialized = true
		return
	var moved_speed: float = global_position.distance_to(_loco_prev_pos) / delta
	_loco_prev_pos = global_position
	_loco_speed = lerpf(_loco_speed, moved_speed, minf(1.0, delta * IDLE_SPEED_SMOOTHING))
	if _loco_speed < IDLE_SPEED_THRESHOLD:
		_idle_timer += delta
	else:
		_idle_timer = 0.0
	if _state == State.WALK and _idle_timer >= IDLE_ENTER_DELAY:
		_enter_state(State.IDLE)
	elif _state == State.IDLE and _idle_timer <= 0.0:
		_enter_state(State.WALK)


func _update_state_timer(delta: float) -> void:
	if _state == State.DEATH:
		return
	if _state_duration > 0.0:
		_state_duration -= delta
		if _state_duration <= 0.0:
			_enter_state(State.WALK)


func _update_facing(dir: Vector2) -> void:
	if dir.length() < 0.1:
		return
	if _ew_slot >= 0:
		_ew_world.set_face(_ew_slot, dir)
		return

	if frame_sprite:
		if abs(dir.x) > abs(dir.y):
			_sprite_row = ROW_RIGHT if dir.x > 0.0 else ROW_LEFT
		else:
			_sprite_row = ROW_DOWN if dir.y > 0.0 else ROW_UP

	if anim_sprite and abs(dir.x) >= 0.15:
		var moving_left: bool = dir.x < 0.0
		if moving_left != _flip_h:
			_flip_h = moving_left
			anim_sprite.flip_h = _flip_h


func _enter_state(new_state: int, duration: float = 0.0) -> void:
	if _state == State.DEATH:
		return
	if _ew_dormant:
		_ew_dorm_sync(_ew_bridge._sync_clock)
	var same_state: bool = _state == new_state
	if _special_tex != null and not _special_setting and (new_state != State.ATTACK or same_state):
		_special_tex = null
		same_state = false
	_state = new_state
	_state_duration = duration
	_frame_time = 0.0
	if _is_lich and new_state == State.ATTACK and _special_tex == null and _pose_override == 0:
		_frame_time = float(LichFlame.FLASH_FRAME)
	if same_state:
		if _ew_slot >= 0:
			_ew_anim_state_changed()
		return

	if frame_sprite:
		var tex: Texture2D = _texture_for_state(new_state)
		if tex:
			frame_sprite.texture = tex
			frame_sprite.hframes = max(int(tex.get_width() / float(cell_size)), 1)
			frame_sprite.vframes = 4

	if anim_sprite and anim_sprite.sprite_frames:
		var anim_name: String = _anim_name_for_state(new_state)
		if anim_sprite.sprite_frames.has_animation(anim_name):
			anim_sprite.play(anim_name)
	if _ew_slot >= 0:
		_ew_anim_state_changed()


func _broadcast_attack_state() -> void:
	_play_attack_sfx()
	if NetworkManager.net_active(self) and NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.broadcast_enemy_vfx.rpc(net_id, "attack_state", {})


func _enter_state_networked() -> void:
	var dur: float = _anim_length_for(State.ATTACK)
	_enter_state(State.ATTACK, dur if dur > 0.0 else 0.4)
	_play_attack_sfx()


var _special_tex: Texture2D = null
var _special_setting: bool = false


func play_special_anim(anim_name: String, duration: float = 0.0) -> void:
	if is_dead or frame_sprite == null:
		return
	var tex: Texture2D = special_textures.get(anim_name) as Texture2D
	if tex == null:
		return
	var cols: int = maxi(int(tex.get_width() / float(cell_size)), 1)
	if duration <= 0.0:
		duration = float(cols) / maxf(sprite_fps, 1.0)
	_special_setting = true
	_special_tex = tex
	_enter_state(State.ATTACK, duration)
	_special_setting = false
	frame_sprite.texture = tex
	frame_sprite.hframes = cols
	frame_sprite.vframes = 4
	_frame_time = 0.0


func _broadcast_hit_flash() -> void:
	if is_boss:
		return
	if NetworkManager.net_active(self) and NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0 and not NetworkManager.should_throttle("hitflash_%d" % net_id, HIT_FLASH_MIN_INTERVAL):
			NetworkManager.broadcast_enemy_vfx_fast.rpc(net_id, "hit_flash", {})


func _broadcast_death_state() -> void:
	if NetworkManager.net_active(self) and NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.broadcast_enemy_vfx.rpc(net_id, "death_state", {})


func _play_hit_flash_networked() -> void:
	_flash()


func _texture_for_state(state: int) -> Texture2D:
	match state:
		State.DEATH:
			return death_texture if death_texture else walk_texture
		State.ATTACK:
			if _special_tex != null:
				return _special_tex
			return attack_texture if attack_texture else walk_texture
		State.IDLE:
			return idle_texture if idle_texture else walk_texture
		_:
			return walk_texture


func _anim_name_for_state(state: int) -> String:
	match state:
		State.DEATH:
			return "death"
		State.ATTACK:
			return "attack1"
		State.IDLE:
			return "idle"
		_:
			return "walk"


func _anim_length_for(state: int) -> float:
	if frame_sprite:
		var tex: Texture2D = _texture_for_state(state)
		if tex:
			var cols: int = max(int(tex.get_width() / float(cell_size)), 1)
			if state == State.ATTACK and tex == attack_texture and _pose_override == 0 and _attack_state_len > 0.0:
				return _attack_state_len
			return cols / max(sprite_fps, 1.0)
	if anim_sprite and anim_sprite.sprite_frames:
		var anim_name: String = _anim_name_for_state(state)
		if anim_sprite.sprite_frames.has_animation(anim_name):
			var frame_count: int = anim_sprite.sprite_frames.get_frame_count(anim_name)
			var anim_speed: float = anim_sprite.sprite_frames.get_animation_speed(anim_name)
			if anim_speed > 0.0:
				return frame_count / anim_speed
	return 0.0


func _advance_frame_sprite(delta: float) -> void:
	var cols: int = max(frame_sprite.hframes, 1)
	if _state == State.WALK:
		_frame_time += delta * sprite_fps * _walk_anim_mult
	elif _plain_attack_clip():
		_frame_time += delta * (sprite_fps * _attack_anim_mult)
	else:
		_frame_time += delta * sprite_fps
	var col: int
	if _state == State.WALK:
		col = int(_frame_time) % cols
	elif _state == State.IDLE:
		col = int(_frame_time) % cols if idle_texture else 0
	elif _state == State.ATTACK and _pose_override > 0 and _pose_override < 10:
		match _pose_override:
			1:
				col = mini(1 + (int(_frame_time / 1.5) % 2), cols - 1)
			2:
				col = int(_frame_time * 1.4) % mini(3, cols)
			_:
				col = mini(3 + int(_frame_time * 0.7), cols - 1)
	else:
		col = min(int(_frame_time), cols - 1)
	frame_sprite.frame = _sprite_row * cols + col


func _on_hit_area_body_entered(body: Node) -> void:
	if is_instance_valid(body) and body.is_in_group("player"):
		_player_in_hit_area = body
		_contact_timer = 0.0


func _on_hit_area_body_exited(body: Node) -> void:
	if body == _player_in_hit_area:
		_player_in_hit_area = null


func update_network_state(net_position: Vector2, net_dead: bool = false, net_health: float = -1.0, net_shield: float = -1.0, net_raging: bool = false, net_chill: int = -1, net_attacker_id: int = 0) -> void:
	if net_attacker_id > 0:
		last_attacker_peer_id = net_attacker_id
	if _carry_until_msec > 0:
		if Time.get_ticks_msec() < _carry_until_msec:
			net_position = global_position
		else:
			_carry_until_msec = 0
	if _ew_slot >= 0:
		_network_time_since_update = _ew_world.get_net_time(_ew_slot)
	if _network_state_received and _network_time_since_update > 0.02:
		var raw_velocity: Vector2 = (net_position - _network_target_position) / _network_time_since_update
		var max_speed: float = maxf(max(speed, 40.0) * 3.5, _net_speed_cap_override)
		if raw_velocity.length() > max_speed:
			raw_velocity = raw_velocity.normalized() * max_speed
		_network_velocity = raw_velocity
	else:
		_network_velocity = Vector2.ZERO
	_network_time_since_update = 0.0
	_network_target_position = net_position
	_network_state_received = true
	if _ew_slot >= 0:
		_ew_world.set_net_target(_ew_slot, net_position, _network_velocity)
	if net_health >= 0.0:
		if health > net_health and health > 0.0:
			_flash()
		health = net_health
		_show_overhead_bar()
	if net_shield >= 0.0:
		if item_shield_hp > net_shield and item_shield_hp > 0.0:
			_flash()
		item_shield_hp = net_shield
		_show_overhead_bar()
	if net_raging and not is_raging:
		_enter_rage_mode()
	_boss_rage_check()
	if net_chill >= 0 and net_chill != chill_stacks:
		chill_stacks = net_chill
		_refresh_chill_tint()
	if net_dead and not is_dead:
		die()


func take_damage(amount: float, is_crit: bool = false, shield_pen_percent: float = 0.0, is_area: bool = false) -> void:
	var _bl_src: String = BalanceLogScript.take_src()
	_ew_wake()
	if is_dead:
		return
	if is_ability_invisible or is_retreating:
		return

	var _dealer: Node = get_tree().get_first_node_in_group("player")
	if HouseSiege.sheltered(_dealer):
		return
	if amount > 0.0 and _bl_src.begins_with("s:") and _dealer and _dealer.has_method("has_passive") and _dealer.has_passive("kralice_andrea_kitabi") \
			and (DamageStatsScript.slot_of(_bl_src) in ["q", "e", "r", "f"]):
		amount *= 1.0 + Items.frac("kralice_andrea_kitabi", "dmg")
	if amount > 0.0 and _bl_src.begins_with("w:") and _dealer and _dealer.has_method("pembe_weapon_true_ratio"):
		var pembe_true: float = amount * float(_dealer.pembe_weapon_true_ratio())
		if pembe_true > 0.0:
			BalanceLogScript.tag(&"s:pembe_silah")
			take_damage(pembe_true, false, 1.0, is_area)
			if is_dead:
				return
	if amount > 0.0 and _dealer and _dealer.has_method("meta_tree_hit"):
		var mt: Array = _dealer.meta_tree_hit(amount, is_crit)
		amount = float(mt[0])
		is_crit = bool(mt[1])
	if amount > 0.0 and _dealer and "match_damage_dealt" in _dealer:
		_dealer.match_damage_dealt += amount
		BalanceLogScript.on_hit(_bl_src, amount, is_crit)
		HideBrushScript.note_skill_hit(get_tree(), _bl_src)
		if _bl_src != "" and not _bl_src.begins_with("w:") and _dealer.has_method("on_skill_hit_enemy"):
			_dealer.on_skill_hit_enemy(self, _bl_src)
	if amount > 0.0 and _dealer and _dealer.has_method("on_dealer_hit"):
		_dealer.on_dealer_hit(amount, is_area)

	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0:
			var host_id: int = NetworkManager._host_peer_id()
			NetworkManager.request_enemy_damage.rpc_id(host_id, net_id, amount, is_crit, shield_pen_percent,
				DamageNumbersScript.separate_hits)
		return

	if NetworkManager.net_active(self):
		last_attacker_peer_id = multiplayer.get_unique_id()
	amount = _pre_direct_hit(amount)
	_apply_damage(amount, is_crit, shield_pen_percent)
	_post_direct_hit(amount)


func _take_dot_split(amount: float, shield_pen: float, bl_src: String, tick_interval: float, weights: Dictionary) -> void:
	var total: float = 0.0
	for who in weights:
		total += float(weights[who])
	if weights.size() <= 1 or total <= 0.0:
		_take_dot_damage(amount, shield_pen, bl_src, tick_interval, _top_owner(weights))
		return
	var owners: Array = weights.keys()
	owners.sort_custom(func(a: int, b: int) -> bool: return float(weights[a]) < float(weights[b]))
	var left: float = amount
	for i in range(owners.size()):
		var part: float = left if i == owners.size() - 1 else floorf(amount * float(weights[owners[i]]) / total)
		left -= part
		if part > 0.0:
			_take_dot_damage(part, shield_pen, bl_src, tick_interval, int(owners[i]))


func _take_dot_damage(amount: float, shield_pen: float = 0.0, bl_src: String = "dot", tick_interval: float = 0.0, owner_peer: int = 0) -> void:
	_ew_wake()
	if is_dead or is_ability_invisible or amount <= 0.0:
		return
	var credit: int = owner_peer if owner_peer > 0 else last_attacker_peer_id
	var local_owner: bool = not NetworkManager.net_active(self) or credit <= 0 \
			or (multiplayer.has_multiplayer_peer() and credit == multiplayer.get_unique_id())
	if not local_owner and NetworkManager.is_host:
		NetworkManager.queue_dot_credit(credit, bl_src, amount)
	if local_owner:
		var dealer: Node = get_tree().get_first_node_in_group("player")
		if dealer and "match_damage_dealt" in dealer:
			dealer.match_damage_dealt += amount
			BalanceLogScript.on_hit(bl_src, amount, false)
		if dealer and dealer.has_method("on_dealer_hit"):
			dealer.on_dealer_hit(amount, false)
	_dot_number_interval = tick_interval
	_dot_number_src = bl_src if bl_src.begins_with("dot:") else ""
	_dot_number_owner = credit
	_apply_damage(amount, false, shield_pen)
	_dot_number_interval = 0.0
	_dot_number_src = ""
	_dot_number_owner = 0


func take_damage_host(amount: float, is_crit: bool, shield_pen_percent: float, attacker_id: int = 0) -> void:
	_ew_wake()
	if is_dead or is_ability_invisible or is_retreating:
		return
	if attacker_id > 0:
		last_attacker_peer_id = attacker_id
	amount = _pre_direct_hit(amount)
	_apply_damage(amount, is_crit, shield_pen_percent)
	_post_direct_hit(amount)


static func dot_number_parts(shown_amount: float, tick_interval: float) -> Array[int]:
	var total: int = maxi(1, int(round(shown_amount)))
	var n: int = clampi(int(tick_interval * DOT_NUMBERS_PER_SEC + 0.001), 1, total)
	var parts: Array[int] = []
	var base: int = floori(float(total) / float(n))
	var extra: int = total - base * n
	for i in range(n):
		parts.append(base + (1 if i < extra else 0))
	return parts


func _show_hit_number(shown_amount: float, is_crit: bool) -> void:
	var dot_src: String = _dot_number_src
	if _dot_number_interval > 0.0:
		var parts: Array[int] = dot_number_parts(shown_amount, _dot_number_interval)
		if parts.size() > 1:
			var dn = DamageNumbersScript.get_instance(get_tree())
			if dn != null:
				for i in range(1, parts.size()):
					dn.call_later(_dot_number_interval * float(i) / float(parts.size()), Callable(self, "_show_hit_number_now").bind(float(parts[i]), is_crit, dot_src, _dot_number_owner))
				shown_amount = float(parts[0])
	_show_hit_number_now(shown_amount, is_crit, dot_src, _dot_number_owner)


func _show_hit_number_now(shown_amount: float, is_crit: bool, dot_src: String = "", number_owner: int = 0) -> void:
	var dmg_owner: int = 0
	if NetworkManager.net_active(self):
		dmg_owner = number_owner if number_owner > 0 else last_attacker_peer_id
	var my_peer: int = multiplayer.get_unique_id() if (NetworkManager.net_active(self) and multiplayer.has_multiplayer_peer()) else 0
	var sep: bool = DamageNumbersScript.separate_hits
	if dmg_owner <= 0 or dmg_owner == my_peer:
		_spawn_floating_text(shown_amount, is_crit, dot_src)
	if NetworkManager.net_active(self) and NetworkManager.is_host and dmg_owner != my_peer:
		var net_id: int = int(get_meta("network_enemy_id", 0))
		if net_id > 0 and (sep or not NetworkManager.should_throttle("dmgnum_%d_%d" % [net_id, dmg_owner], 0.1)):
			var dmg_payload: Dictionary = {"amount": shown_amount, "is_crit": is_crit}
			if sep:
				dmg_payload["sep"] = true
			if dot_src != "":
				dmg_payload["dot"] = dot_src
			if dmg_owner > 0:
				if multiplayer.get_peers().has(dmg_owner):
					NetworkManager.broadcast_enemy_vfx_fast.rpc_id(dmg_owner, net_id, "damage_number", dmg_payload)
			else:
				NetworkManager.broadcast_enemy_vfx_fast.rpc(net_id, "damage_number", dmg_payload)


func _apply_damage(amount: float, is_crit: bool, shield_pen_percent: float) -> void:
	_ew_wake()
	if is_retreating:
		return
	if crack_stacks > 0 or _sleep_vuln > 0.0 or _vuln_pct > 0.0 or mark_stacks > 0:
		amount *= _damage_taken_mult()
	var remaining: float = amount
	if _shield_break_pct > 0.0 and Time.get_ticks_msec() < _shield_break_until_msec:
		shield_pen_percent = 1.0 - (1.0 - clamp(shield_pen_percent, 0.0, 1.0)) * (1.0 - _shield_break_pct)
	var effective_protection: float = shield_protection * (1.0 - clamp(shield_pen_percent, 0.0, 1.0))
	if item_shield_hp > 0.0 and effective_protection > 0.0:
		var absorbed: float = min(item_shield_hp, amount * effective_protection)
		item_shield_hp -= absorbed
		remaining -= absorbed
		item_shield_regen_delay = ITEM_SHIELD_REGEN_DELAY
		item_shield_changed.emit(item_shield_hp, item_shield_max)

	_flash()
	_show_overhead_bar()
	_show_hit_number(max(amount, 1.0), is_crit)

	if remaining <= 0.0:
		return

	var effective_amount: float = max(remaining, 1.0)
	health -= effective_amount
	health_changed.emit(health, max_health)
	_show_overhead_bar()
	if not is_raging and not is_ranged and not is_boss and _current_tier >= 2 \
			and health > 0.0 and health <= max_health * _rage_hp_threshold():
		_enter_rage_mode()
	if health > 0.0 and max_health > 0.0 and _attacker_has_savas_sevki():
		var execute_percent: float = SpiritualSkillsScript.SAVAS_SEVKI_EXECUTE_PERCENT_BOSS if is_boss else SpiritualSkillsScript.SAVAS_SEVKI_EXECUTE_PERCENT
		if (health / max_health) < execute_percent:
			if last_attacker_peer_id <= 0 or not NetworkManager.net_active(self) or last_attacker_peer_id == multiplayer.get_unique_id():
				BalanceLogScript.on_util("s:ruhani_savas_sevki", "execute")
			health = 0.0
	if health <= 0:
		die()
	else:
		_broadcast_hit_flash()


const HitFlashShader: Shader = preload("res://shaders/hit_flash.gdshader")
const HIT_FLASH_DURATION := 0.08
const HIT_FLASH_PEAK := 1.0
var _hit_flash_material: ShaderMaterial = null


const HIT_FLASH_MIN_INTERVAL := 0.06
var _last_flash_msec: int = -100000


func _flash() -> void:
	if is_boss:
		return
	var now_msec: int = Time.get_ticks_msec()
	if float(now_msec - _last_flash_msec) < HIT_FLASH_MIN_INTERVAL * 1000.0:
		return
	_last_flash_msec = now_msec
	_ew_wake()
	var target: CanvasItem = null
	if anim_sprite:
		target = anim_sprite
	else:
		target = frame_sprite
	if not target:
		return
	if not _hit_flash_material:
		_hit_flash_material = ShaderMaterial.new()
		_hit_flash_material.shader = HitFlashShader
		target.material = _hit_flash_material
	_hit_flash_material.set_shader_parameter("flash_amount", HIT_FLASH_PEAK)
	_flash_time_left = HIT_FLASH_DURATION


var _flash_time_left: float = 0.0

func _tick_hit_flash(delta: float) -> void:
	_flash_time_left = maxf(0.0, _flash_time_left - delta)
	if _hit_flash_material:
		_hit_flash_material.set_shader_parameter("flash_amount", hit_flash_amount(_flash_time_left))


static func hit_flash_amount(time_left: float) -> float:
	return HIT_FLASH_PEAK * clampf(time_left / (HIT_FLASH_DURATION * 0.25), 0.0, 1.0)


func die() -> void:
	if is_dead or is_retreating:
		return
	if has_meta(&"gosteri"):
		if is_inside_tree():
			CreatureDeathSound.play(get_tree(), creature_family(), global_position, is_boss, str(get_meta("creature_id", "")))
			FxHitBloodScript.spawn_death(self, EnemyAimScript.point(self))
		dismiss_without_reward()
		return
	is_dead = true
	if _pembe_prison_fx != null:
		_pembe_prison_t = 0.0
		hide_pembe_prison()
	if is_boss:
		BalanceLogScript.note_boss_death(str(get_meta("creature_id", "")))
		if not NetworkManager.net_active(self) or NetworkManager.is_host:
			if _current_tier == 5 and last_attacker_peer_id > 0:
				var pvp_net: Node = NetworkManager.get_node_or_null("PvpNet")
				if pvp_net != null:
					pvp_net.host_boss_defeated(last_attacker_peer_id)
	if _abilities != null:
		_abilities.on_owner_died()
	_ew_unregister()
	if _bee_plague and not _bee_poison_stacks.is_empty() and (not NetworkManager.net_active(self) or NetworkManager.is_host):
		_spread_bee_plague()
	velocity = Vector2.ZERO
	if is_ability_invisible:
		set_ability_invisible(false)
	is_feared = false
	_fear_wander = false
	_base_repel = false
	_remove_fear_status_fx()
	_remove_entangle_fx()
	_remove_frost_chill_fx()
	if is_inside_tree():
		CreatureDeathSound.play(get_tree(), creature_family(), global_position, is_boss, str(get_meta("creature_id", "")))
		FxHitBloodScript.spawn_death(self, EnemyAimScript.point(self))
	if creature_family() == "zombie" and (not NetworkManager.net_active(self) or NetworkManager.is_host) and is_inside_tree():
		EnemyAbilitiesScript.spawn_zombie_acid(get_tree(), global_position, contact_damage, self)
	if EnemyAbilitiesScript.bursts_on_death(str(get_meta("creature_id", ""))) and not is_retreating \
			and (not NetworkManager.net_active(self) or NetworkManager.is_host) and is_inside_tree():
		EnemyAbilitiesScript.spawn_spore_burst(get_tree(), global_position, contact_damage, self)
	GameManager.enemy_died.emit(global_position)
	if is_boss:
		CameraShakeScript.add_at(global_position, 0.6, 1600.0)

	_broadcast_death_state()

	if hit_area:
		hit_area.set_deferred("monitoring", false)
	if body_collision:
		body_collision.set_deferred("disabled", true)

	var is_boss_kill: bool = is_boss
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		pass
	elif NetworkManager.net_active(self) and last_attacker_peer_id > 0 and last_attacker_peer_id != multiplayer.get_unique_id():
		NetworkManager.notify_kill_passive.rpc_id(last_attacker_peer_id, is_boss_kill, global_position)
	else:
		var killer_player := get_tree().get_first_node_in_group("player")
		if killer_player and killer_player.has_method("on_enemy_killed"):
			killer_player.on_enemy_killed(self)

	if not NetworkManager.net_active(self) or NetworkManager.is_host:
		_on_death_elements()

	if not GameManager.debug_no_drops:
		_drop_xp()
		_drop_gold()
		_drop_food()
		_drop_shield_orb()
		_drop_magnet()
		_drop_chest()
		_drop_weapon_shards()
	_enter_state(State.DEATH)

	var death_time: float = _anim_length_for(State.DEATH)
	if death_time <= 0.0:
		death_time = 0.4
	death_time += randf_range(0.0, 0.15)
	get_tree().create_timer(death_time).timeout.connect(_on_death_anim_done)


func dismiss_without_reward() -> void:
	if is_dead:
		return
	is_dead = true
	_ew_unregister()
	velocity = Vector2.ZERO
	if is_ability_invisible:
		set_ability_invisible(false)
	is_feared = false
	_fear_wander = false
	_base_repel = false
	_remove_fear_status_fx()
	_remove_entangle_fx()
	_remove_frost_chill_fx()
	if hit_area:
		hit_area.set_deferred("monitoring", false)
	if body_collision:
		body_collision.set_deferred("disabled", true)
	_enter_state(State.DEATH)
	var death_time: float = _anim_length_for(State.DEATH)
	if death_time <= 0.0:
		death_time = 0.4
	death_time += randf_range(0.0, 0.15)
	get_tree().create_timer(death_time).timeout.connect(_on_death_anim_done)


func _on_death_anim_done() -> void:
	if not is_instance_valid(self):
		return
	var target: CanvasItem = null
	if anim_sprite:
		target = anim_sprite
	else:
		target = frame_sprite
	if target:
		var tw := create_tween()
		tw.tween_property(target, "modulate:a", 0.0, 0.25)
		tw.tween_callback(_free_when_drops_done)
	else:
		_free_when_drops_done()


var _pending_queued_spawns: int = 0

func _free_when_drops_done() -> void:
	if _pending_queued_spawns > 0:
		visible = false
		get_tree().create_timer(0.1).timeout.connect(_free_when_drops_done)
		return
	queue_free()


func _max_orb_tier_for_enemy_tier() -> int:
	if _current_tier <= 2:
		return 1
	elif _current_tier <= 4:
		return 2
	elif _current_tier <= 6:
		return 3
	elif _current_tier <= 8:
		return 4
	else:
		return 5


const ORB_TIER_FALLOFF := 0.35

func _roll_orb_tier() -> int:
	var max_tier: int = _max_orb_tier_for_enemy_tier()
	if max_tier <= 1:
		return 1
	var weights: Array[float] = []
	var total: float = 0.0
	for t in range(1, max_tier + 1):
		var w: float = pow(ORB_TIER_FALLOFF, max_tier - t)
		weights.append(w)
		total += w
	var roll: float = randf() * total
	var acc: float = 0.0
	for i in range(weights.size()):
		acc += weights[i]
		if roll <= acc:
			return i + 1
	return max_tier


const ORB_TIER_XP_MULT := {1: 1.0, 2: 2.0, 3: 2.0, 4: 2.0, 5: 2.0}

static var _drop_spawn_queue: Array[Callable] = []
const DROP_SPAWN_PER_FRAME := 8

static func _queue_drop_spawn(spawn_cb: Callable) -> void:
	var owner_obj: Object = spawn_cb.get_object()
	if owner_obj is Enemy:
		(owner_obj as Enemy)._pending_queued_spawns += 1
	_drop_spawn_queue.append(spawn_cb)

static func drain_drop_spawn_queue() -> void:
	var drained: int = 0
	while drained < DROP_SPAWN_PER_FRAME and not _drop_spawn_queue.is_empty():
		var cb: Callable = _drop_spawn_queue.pop_front()
		if not cb.is_valid():
			continue
		var owner_obj: Object = cb.get_object()
		cb.call()
		if is_instance_valid(owner_obj) and owner_obj is Enemy:
			(owner_obj as Enemy)._pending_queued_spawns -= 1
		drained += 1


func _drop_xp() -> void:
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		return
	var count: int = max(orb_count, 1)
	var per_orb: float = xp_value / float(count)
	if NetworkManager.net_active(self) and _current_tier >= MP_XP_SPLIT_MIN_TIER:
		per_orb /= float(maxi(1, NetworkManager.game_player_count()))
	var scene_root: Node = get_tree().current_scene
	var kill_team: int = preload("res://scripts/toplayici.gd").kill_team_of(last_attacker_peer_id)
	for i in range(count):
		var orb_tier: int = _roll_orb_tier()
		var tiered_value: float = per_orb * float(ORB_TIER_XP_MULT.get(orb_tier, 1.0))
		var drop_pos: Vector2 = global_position + Vector2(randf_range(-14.0, 14.0), randf_range(-14.0, 14.0))
		_queue_drop_spawn(func() -> void:
			if not is_instance_valid(scene_root):
				return
			var guaranteed: bool = i == 0 and DropMerge.count(DropMerge.KIND_XP) < DropMerge.XP_HARD_CAP
			if not guaranteed:
				if DropMerge.absorb_xp(drop_pos, orb_tier, tiered_value, kill_team):
					return
				if DropMerge.xp_over_cap() and DropMerge.credit_xp(scene_root.get_tree(), drop_pos, tiered_value):
					return
			var orb = XpOrb.instantiate()
			orb.xp_value = tiered_value
			orb.xp_tier = orb_tier
			orb.global_position = drop_pos
			if kill_team >= 0:
				orb.set_meta(&"kill_team", kill_team)
			if NetworkManager.net_active(self):
				var drop_id: int = NetworkManager._gen_drop_id()
				orb.set_meta("drop_network_id", drop_id)
				NetworkManager.broadcast_drop.rpc("xp", orb.global_position, orb_tier, drop_id, tiered_value)
			scene_root.call_deferred("add_child", orb)
		)


const LUCK_DROP_MULT_PER_POINT := 0.05
const LUCK_GOLD_MULT_PER_POINT := 0.01
const MP_XP_SPLIT_MIN_TIER := 3


func _killer_node() -> Node:
	var local_p: Node = get_tree().get_first_node_in_group("player")
	if not NetworkManager.net_active(self) or last_attacker_peer_id <= 0:
		return local_p
	if multiplayer.has_multiplayer_peer() and last_attacker_peer_id == multiplayer.get_unique_id():
		return local_p
	for rp in get_tree().get_nodes_in_group("remote_players"):
		if is_instance_valid(rp) and "peer_id" in rp and int(rp.peer_id) == last_attacker_peer_id:
			return rp
	return local_p


func _killer_stat(stat_name: String) -> float:
	var killer: Node = _killer_node()
	if killer and is_instance_valid(killer) and stat_name in killer:
		return float(killer.get(stat_name))
	return 0.0


func _luck_mult(per_point: float) -> float:
	return 1.0 + maxf(0.0, _killer_stat("luck")) * per_point


func _drop_gold() -> void:
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		return
	var chance: float = minf(gold_chance * _luck_mult(LUCK_GOLD_MULT_PER_POINT), 1.0)
	var amount: int = KillGold.scale_amount(KillGold.amount_for(gold_min, gold_max, chance, is_in_group("summons")))
	if amount > 0:
		if not is_boss:
			amount = KillGold.pool_take(amount)
		if amount > 0:
			_spawn_gold_drop(amount)
	if has_meta(&"camp_gold"):
		_spawn_gold_drop(int(get_meta(&"camp_gold")))
	_roll_extra_item_gold()


func _spawn_gold_drop(amount: int) -> void:
	var drop_pos: Vector2 = global_position + Vector2(randf_range(-10.0, 10.0), randf_range(-10.0, 10.0))
	var scene_root: Node = get_tree().current_scene
	_queue_drop_spawn(func() -> void:
		if not is_instance_valid(scene_root):
			return
		if not is_boss:
			if DropMerge.absorb_gold(drop_pos, amount):
				return
			if DropMerge.gold_over_cap() and DropMerge.credit_gold(scene_root.get_tree(), drop_pos, amount):
				return
		var drop = GoldDrop.instantiate()
		drop.amount = amount
		drop.is_boss_gold = is_boss
		drop.global_position = drop_pos
		if NetworkManager.net_active(self):
			var drop_id: int = NetworkManager._gen_drop_id()
			drop.set_meta("drop_network_id", drop_id)
			NetworkManager.broadcast_drop.rpc("gold", drop.global_position, drop.amount, drop_id)
		scene_root.call_deferred("add_child", drop)
	)


func _roll_extra_item_gold() -> void:
	var extra_chance: float = _killer_stat("item_extra_gold_chance")
	if extra_chance <= 0.0 or randf() > extra_chance:
		return
	_spawn_gold_drop(1)


const FOOD_TIER_COUNT := 5
const FOOD_TIER_FALLOFF := 0.85

func _roll_food_tier() -> int:
	var weights: Array[float] = []
	var total: float = 0.0
	for t in range(1, FOOD_TIER_COUNT + 1):
		var w: float = pow(FOOD_TIER_FALLOFF, t - 1)
		weights.append(w)
		total += w
	var roll: float = randf() * total
	var acc: float = 0.0
	for i in range(weights.size()):
		acc += weights[i]
		if roll <= acc:
			return i + 1
	return FOOD_TIER_COUNT


func _drop_food() -> void:
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		return
	var chance: float = food_chance * _luck_mult(LUCK_DROP_MULT_PER_POINT)
	if chance <= 0.0 or randf() > chance:
		return
	var food_tier: int = _roll_food_tier()
	var drop_pos: Vector2 = global_position + Vector2(randf_range(-10.0, 10.0), randf_range(-10.0, 10.0))
	var scene_root: Node = get_tree().current_scene
	_queue_drop_spawn(func() -> void:
		var drop = FoodDrop.instantiate()
		drop.tier = food_tier
		drop.global_position = drop_pos
		if NetworkManager.net_active(self):
			var drop_id: int = NetworkManager._gen_drop_id()
			drop.set_meta("drop_network_id", drop_id)
			NetworkManager.broadcast_drop.rpc("food", drop.global_position, food_tier, drop_id)
		scene_root.call_deferred("add_child", drop)
	)


func _drop_shield_orb() -> void:
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		return
	var chance: float = shield_orb_chance * _luck_mult(LUCK_DROP_MULT_PER_POINT)
	if chance <= 0.0 or randf() > chance:
		return
	var orb_tier: int = ShieldOrbDropScript.roll_tier()
	var drop_pos: Vector2 = global_position + Vector2(randf_range(-10.0, 10.0), randf_range(-10.0, 10.0))
	var scene_root: Node = get_tree().current_scene
	_queue_drop_spawn(func() -> void:
		var drop = ShieldOrbDrop.instantiate()
		drop.tier = orb_tier
		drop.global_position = drop_pos
		if NetworkManager.net_active(self):
			var drop_id: int = NetworkManager._gen_drop_id()
			drop.set_meta("drop_network_id", drop_id)
			NetworkManager.broadcast_drop.rpc("shield_orb", drop.global_position, orb_tier, drop_id)
		scene_root.call_deferred("add_child", drop)
	)


func _drop_magnet() -> void:
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		return
	var chance: float = magnet_chance * _luck_mult(LUCK_DROP_MULT_PER_POINT)
	if chance <= 0.0 or randf() > chance:
		return
	var drop_pos: Vector2 = global_position + Vector2(randf_range(-10.0, 10.0), randf_range(-10.0, 10.0))
	var scene_root: Node = get_tree().current_scene
	_queue_drop_spawn(func() -> void:
		var drop = MagnetDrop.instantiate()
		drop.global_position = drop_pos
		if NetworkManager.net_active(self):
			var drop_id: int = NetworkManager._gen_drop_id()
			drop.set_meta("drop_network_id", drop_id)
			NetworkManager.broadcast_drop.rpc("magnet", drop.global_position, 0, drop_id)
		scene_root.call_deferred("add_child", drop)
	)


const CHEST_DROP_RATE_MULT := 0.25
const EARLY_CHEST_BOOST := 3.0
const EARLY_CHEST_BOOST_UNTIL := 600.0
const EARLY_CHEST_BOOST_FADE := 300.0


static func early_chest_boost(game_time: float) -> float:
	if game_time <= EARLY_CHEST_BOOST_UNTIL:
		return EARLY_CHEST_BOOST
	var t: float = clampf((game_time - EARLY_CHEST_BOOST_UNTIL) / EARLY_CHEST_BOOST_FADE, 0.0, 1.0)
	return lerpf(EARLY_CHEST_BOOST, 1.0, t)
const ELITE_CHEST_MIN_TIER := 7
const ELITE_CHEST_CHANCE := 0.0006


func _drop_chest() -> void:
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		return
	if is_boss:
		_spawn_chest_drop(true)
		return
	if is_elite and not has_meta(&"mission_elite"):
		_spawn_chest_drop(true)
	var base_chance: float = 0.005
	if _current_tier <= 2:
		base_chance = 0.005
	elif _current_tier <= 4:
		base_chance = 0.006
	elif _current_tier <= 6:
		base_chance = 0.007
	elif _current_tier <= 8:
		base_chance = 0.008
	elif _current_tier <= 10:
		base_chance = 0.009
	else:
		base_chance = 0.010

	var luck: float = _luck_mult(LUCK_DROP_MULT_PER_POINT)
	if randf() <= base_chance * luck * CHEST_DROP_RATE_MULT * early_chest_boost(GameManager.game_time):
		_spawn_chest_drop(false)
	if _current_tier >= ELITE_CHEST_MIN_TIER and randf() <= ELITE_CHEST_CHANCE * luck:
		_spawn_chest_drop(true)


const WEAPON_SHARD_CHANCE := 0.005
const WEAPON_SHARD_ELITE_COUNT := 1
const WEAPON_SHARD_BOSS_COUNT := 5


static func weapon_shard_count(boss: bool, elite: bool, roll: float) -> int:
	if boss:
		return WEAPON_SHARD_BOSS_COUNT
	if elite:
		return WEAPON_SHARD_ELITE_COUNT
	return 1 if roll <= WEAPON_SHARD_CHANCE else 0


func _drop_weapon_shards() -> void:
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		return
	var count: int = weapon_shard_count(is_boss, is_elite and not has_meta(&"mission_elite"), randf())
	if count <= 0:
		return
	var tree: SceneTree = get_tree()
	for i in range(count):
		var offset: Vector2 = Vector2(randf_range(-10.0, 10.0), randf_range(-10.0, 10.0))
		if count > 1:
			offset = Vector2.from_angle(TAU * float(i) / float(count) + randf_range(-0.3, 0.3)) * randf_range(26.0, 44.0)
		var drop_pos: Vector2 = global_position + offset
		_queue_drop_spawn(func() -> void: WeaponShardDropScript.spawn(tree, drop_pos, 1))


func _spawn_chest_drop(elite: bool) -> void:
	var chest_tier: int = _get_chest_tier_from_enemy_tier()
	var drop_pos: Vector2 = global_position + Vector2(randf_range(-12.0, 12.0), randf_range(-12.0, 12.0))
	var scene_root: Node = get_tree().current_scene
	_queue_drop_spawn(func() -> void:
		var chest = ChestDropScene.instantiate()
		chest.chest_tier = chest_tier
		chest.is_elite = elite
		chest.global_position = drop_pos
		if NetworkManager.net_active(self):
			var drop_id: int = NetworkManager._gen_drop_id()
			chest.set_meta("drop_network_id", drop_id)
			NetworkManager.broadcast_drop.rpc("elite_chest" if elite else "chest", chest.global_position, chest.chest_tier, drop_id)
		scene_root.call_deferred("add_child", chest)
	)


func _get_chest_tier_from_enemy_tier() -> int:
	return chest_tier_for_enemy_tier(_current_tier)


static func chest_tier_for_enemy_tier(t: int) -> int:
	if t <= 2:
		return 0
	elif t <= 4:
		return 1
	elif t <= 6:
		return 2
	elif t <= 8:
		return 3
	elif t <= 10:
		return 4
	else:
		return 5


func _spawn_floating_text(amount: float, is_crit: bool, dot_src: String = "") -> void:
	if not UISound.damage_number_allowed(is_crit):
		return
	var kind: int = DamageNumbersScript.KIND_CRIT if is_crit else (DamageNumbersScript.KIND_DOT if dot_src != "" else DamageNumbersScript.KIND_HIT)
	var amt: int = int(round(amount))
	var dn = DamageNumbersScript.get_instance(get_tree())
	if dn == null:
		return
	dn.spawn_hit(self, PhysicsInterp.visual_position(self) + DMG_SPAWN_OFFSET, amt, kind, _dmg_ids, DMG_MAX_LIVE, max_health, dot_src)
