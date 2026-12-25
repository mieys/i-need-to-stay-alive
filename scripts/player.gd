extends CharacterBody2D
const Loc := preload("res://scripts/localization.gd")

const AudioBuses := preload("res://scripts/audio_buses.gd")

const PhysicsInterp := preload("res://scripts/physics_interp.gd")
const PaladinDome := preload("res://scripts/paladin_dome.gd")
const WallSlideScript := preload("res://scripts/wall_slide.gd")
const IceSlideMath := preload("res://scripts/ice_slide_math.gd")
const HideBrushScript := preload("res://scripts/hide_brush.gd")
const DungeonWorldScript := preload("res://scripts/dungeon/dungeon_world.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const IslandSafety := preload("res://scripts/island_safety.gd")
const LevelSpecialCardsScript := preload("res://scripts/level_special_cards.gd")
const BuildAffinityScript := preload("res://scripts/build_affinity.gd")
const DepthOccludersFeet := preload("res://scripts/depth_occluders.gd")
const HouseWarmth := preload("res://scripts/house_warmth.gd")
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")
const CrowdGuardScript := preload("res://scripts/crowd_guard.gd")
const LimboScript := preload("res://scripts/limbo.gd")
const LimboFxScript := preload("res://scripts/limbo_fx.gd")
const ManaShieldFxScript := preload("res://scripts/mana_shield_fx.gd")
const ShieldBubbleHitScript := preload("res://scripts/shield_bubble_hit.gd")
const MetaUpgrades: GDScript = preload("res://scripts/meta_upgrades.gd")
const GoldRewardFx := preload("res://scripts/gold_reward_fx.gd")
const DeathBlood := preload("res://scripts/death_blood.gd")
const LowHpWounds := preload("res://scripts/low_hp_wounds.gd")
const CameraShakeScript: GDScript = preload("res://scripts/camera_shake.gd")

const VisionFogScript: GDScript = preload("res://scripts/vision_fog.gd")
const VampirMath := preload("res://scripts/vampir_math.gd")
const EnemyAimScript := preload("res://scripts/enemy_aim.gd")
const VampirBatSwarmScript: GDScript = preload("res://scripts/vampir_bat_swarm.gd")
const HadimeMath := preload("res://scripts/hadime_math.gd")
const CadiMath := preload("res://scripts/cadi_math.gd")
const PembeMath := preload("res://scripts/pembe_math.gd")
const PembeFxScript := preload("res://scripts/pembe_fx.gd")
const DemirciMath := preload("res://scripts/demirci_math.gd")
const DemirciFxScript := preload("res://scripts/demirci_fx.gd")
const BuldozerPile := preload("res://scripts/buldozer_pile.gd")
const FxDemirciBurstScene := preload("res://scenes/fx_demirci_burst.tscn")
const ArashiMath := preload("res://scripts/arashi_math.gd")
const ArashiTornado := preload("res://scripts/arashi_tornado.gd")
const PixieMath := preload("res://scripts/pixie_math.gd")
const PixieFxScript := preload("res://scripts/pixie_fx.gd")
const NinjaMath := preload("res://scripts/ninja_math.gd")
const NinjaFx := preload("res://scripts/ninja_fx.gd")
const NinjaGas := preload("res://scripts/ninja_gas.gd")
const NinjaRing := preload("res://scripts/ninja_ring.gd")
const FxArashiFistRightScene := preload("res://scenes/fx_arashi_fist_right.tscn")
const FxArashiFistLeftScene := preload("res://scenes/fx_arashi_fist_left.tscn")
const FxArashiClapScene := preload("res://scenes/fx_arashi_clap.tscn")
const FxArashiKickScene := preload("res://scenes/fx_arashi_kick.tscn")
const FxArashiSpinScene := preload("res://scenes/fx_arashi_spin.tscn")
const FxArashiSlamScene := preload("res://scenes/fx_arashi_slam.tscn")
const FxArashiGustScene := preload("res://scenes/fx_arashi_gust.tscn")
const FxArashiFistRightWideScene := preload("res://scenes/fx_arashi_fist_right_genis.tscn")
const FxArashiFistLeftWideScene := preload("res://scenes/fx_arashi_fist_left_genis.tscn")
const FxArashiClapWideScene := preload("res://scenes/fx_arashi_clap_genis.tscn")
const FxArashiSlamWideScene := preload("res://scenes/fx_arashi_slam_genis.tscn")
const PembeArmorFxScript := preload("res://scripts/pembe_armor_fx.gd")
const PembeWallScript := preload("res://scripts/pembe_wall.gd")
const HudThemeScript := preload("res://scripts/hud_theme.gd")
const ShamanGolemMath := preload("res://scripts/shaman_golem_math.gd")
const ShamanFormFx := preload("res://scripts/fx_shaman_donusum.gd")
const MatthewLightning := preload("res://scripts/matthew_lightning.gd")
const CharAnim := preload("res://scripts/char_anim.gd")
const MineSites := preload("res://scripts/mine_sites.gd")
const MineWorld := preload("res://scripts/mine_world.gd")
const MobileUIScript := preload("res://scripts/mobile_ui.gd")
const KelebekRuhuScript := preload("res://scripts/kelebek_ruhu.gd")
const PeriPetScript := preload("res://scripts/peri_pet.gd")
const SlimePetScript := preload("res://scripts/slime_pet.gd")
const HayaletPetScript := preload("res://scripts/hayalet_pet.gd")
const SimplePetScript := preload("res://scripts/simple_pet.gd")
const KaplumbagaKabukScript := preload("res://scripts/kaplumbaga_kabuk.gd")
const AriBalScript := preload("res://scripts/ari_bal.gd")
const AyiPetScript := preload("res://scripts/ayi_pet.gd")
const DovuscuPetScript := preload("res://scripts/dovuscu_kedi_pet.gd")
const SlimeRangeRingScript := preload("res://scripts/slime_range_ring.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const AssasinUltFxScript := preload("res://scripts/assasin_ult_fx.gd")
const AssasinKnotMath := preload("res://scripts/assasin_knot_math.gd")
const AssasinKnotScript: GDScript = preload("res://scripts/assasin_knot.gd")
const KORSAN_CHAR_ID := 9
const ReadingUiWatcher := preload("res://scripts/reading_ui_watcher.gd")
const EventSfx := preload("res://scripts/event_sfx.gd")

const DEFAULT_SKILL_DURATION := 10.0
const DEFAULT_SKILL_COOLDOWN := 20.0
const SKILL_TIMING := {
	1: {"duration": 6.0, "cooldown": 20.0},
	7: {"duration": 6.0, "cooldown": 60.0},
	15: {"duration": 15.0, "cooldown": 120.0},
	36: {"duration": 3.0, "cooldown": 20.0},
	9: {"duration": 15.0, "cooldown": 120.0},
	43: {"duration": 0.35, "cooldown": 10.0},
	11: {"duration": 6.0, "cooldown": 20.0},
	45: {"duration": 6.0, "cooldown": 22.5},
	30: {"duration": 6.0, "cooldown": 22.0},
	18: {"duration": 0.0, "cooldown": KorsanLeap.COOLDOWN},
	19: {"duration": 0.0, "cooldown": NecroArmyMath.ORDER_COOLDOWN},
	3: {"duration": 0.25, "cooldown": 1.0},
	27: {"duration": 0.0, "cooldown": 8.0},
	33: {"duration": 10.0, "cooldown": 20.0},
	40: {"duration": 0.4, "cooldown": 6.0},
	46: {"duration": 9999.0, "cooldown": HadimeMath.Q_COOLDOWN},
	51: {"duration": 9999.0, "cooldown": CadiMath.Q_COOLDOWN},
	55: {"duration": PembeMath.E_DURATION, "cooldown": PembeMath.E_COOLDOWN},
	57: {"duration": DemirciMath.Q_DURATION, "cooldown": DemirciMath.Q_COOLDOWN},
	60: {"duration": ArashiMath.Q_WINDOW, "cooldown": ArashiMath.Q_COOLDOWN},
	63: {"duration": PixieMath.Q_DURATION, "cooldown": PixieMath.Q_COOLDOWN},
	66: {"duration": NinjaMath.Q_DURATION, "cooldown": NinjaMath.Q_COOLDOWN},
}
var _skill_duration: float = DEFAULT_SKILL_DURATION
var _skill_cooldown: float = DEFAULT_SKILL_COOLDOWN

const DEFAULT_SKILL2_DURATION := 5.0
const DEFAULT_SKILL2_COOLDOWN := 15.0
const SKILL2_TIMING := {
	10: {"duration": 6.0, "cooldown": 15.0},
	12: {"duration": ELARA_EVASION_DURATION, "cooldown": 10.0},
	21: {"duration": 6.0, "cooldown": 35.0},
	50: {"duration": 3.0, "cooldown": 20.0},
	29: {"duration": 15.0, "cooldown": 54.0},
	5: {"duration": 0.0, "cooldown": 8.0},
	8: {"duration": 1.0, "cooldown": 20.0},
	38: {"duration": TalonFormationMath.DASH_TIME, "cooldown": 10.0},
	22: {"duration": 0.35, "cooldown": 4.0},
	23: {"duration": 0.5, "cooldown": 35.0},
	24: {"duration": 15.0, "cooldown": 30.0},
	25: {"duration": 3.0, "cooldown": 75.0},
	26: {"duration": 0.0, "cooldown": 45.0},
	20: {"duration": 0.0, "cooldown": NecroArmyMath.ORDER_COOLDOWN},
	41: {"duration": 5.0, "cooldown": 22.0},
	47: {"duration": HadimeMath.HOLE_DURATION, "cooldown": HadimeMath.HOLE_COOLDOWN},
	52: {"duration": CadiMath.E_DURATION, "cooldown": CadiMath.E_COOLDOWN},
	54: {"duration": 0.0, "cooldown": PembeMath.Q_RECHARGE},
	58: {"duration": DemirciMath.E_DURATION, "cooldown": DemirciMath.E_COOLDOWN},
	61: {"duration": 0.0, "cooldown": ArashiMath.E_COOLDOWN},
	64: {"duration": PixieMath.E_DURATION, "cooldown": PixieMath.E_COOLDOWN},
	67: {"duration": NinjaMath.E_SHADOW_TIME, "cooldown": NinjaMath.E_COOLDOWN},
}
var _skill2_duration: float = DEFAULT_SKILL2_DURATION
var _skill2_cooldown: float = DEFAULT_SKILL2_COOLDOWN

const SKILL3_TIMING := {
	49: {"duration": ShamanGolemMath.DURATION, "cooldown": ShamanGolemMath.COOLDOWN},
	31: {"duration": 15.0, "cooldown": 100.0},
	16: {"duration": AssasinKnotMath.DURATION, "cooldown": AssasinKnotMath.COOLDOWN},
	32: {"duration": MELEK_R_ASCEND_TIME, "cooldown": 120.0},
	11: {"duration": 50.0, "cooldown": 108.0},
	39: {"duration": OakleyTree.DURATION, "cooldown": 60.0},
	34: {"duration": 3.5, "cooldown": 90.0},
	37: {"duration": 15.0, "cooldown": 120.0},
	44: {"duration": 0.0, "cooldown": 60.0},
	9: {"duration": 15.0, "cooldown": 120.0},
	42: {"duration": 20.0, "cooldown": 90.0},
	48: {"duration": HadimeMath.R_DURATION, "cooldown": HadimeMath.R_COOLDOWN},
	53: {"duration": 0.0, "cooldown": CadiMath.R_RECHARGE},
	56: {"duration": PembeMath.R_DURATION, "cooldown": PembeMath.R_COOLDOWN},
	59: {"duration": DemirciMath.R_DURATION, "cooldown": DemirciMath.R_COOLDOWN},
	62: {"duration": ArashiMath.R_DURATION, "cooldown": ArashiMath.R_COOLDOWN},
	65: {"duration": PixieMath.R_DURATION, "cooldown": PixieMath.R_COOLDOWN},
	68: {"duration": NinjaMath.R_HANG_TIME, "cooldown": NinjaMath.R_COOLDOWN},
}
var _skill3_duration: float = DEFAULT_SKILL2_DURATION
var _skill3_cooldown: float = DEFAULT_SKILL2_COOLDOWN

var paladin_zone_active: bool = false
var paladin_zone_radius: float = 0.0

var _paladin_movement_locked: bool = false
var _menu_input_locked: bool = false

var is_chat_typing: bool = false

const UI_SKILL_BLOCK_TAIL_MSEC := 150
var _ui_skill_block_until_msec: int = 0


func _refresh_ui_skill_block() -> void:
	if _reading_screen_open or GameManager.is_any_blocking_panel_open():
		_ui_skill_block_until_msec = Time.get_ticks_msec() + UI_SKILL_BLOCK_TAIL_MSEC


var input_override: Object = null


func _in_move() -> Vector2:
	if input_override:
		return input_override.call("move_vector")
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


func _in_just(action: StringName) -> bool:
	if input_override:
		return bool(input_override.call("just_pressed", action))
	return Input.is_action_just_pressed(action)


func _in_held(action: StringName) -> bool:
	if input_override:
		return bool(input_override.call("held", action))
	return Input.is_action_pressed(action)


func _skill_keys_blocked() -> bool:
	return is_chat_typing or is_stunned or evo_ctrl_held() or Time.get_ticks_msec() < _ui_skill_block_until_msec or _matthew_q_dashing or _matthew_daze_left > 0.0 or _korsan_leaping \
			or GameManager.run_surrendered or _pembe_charging or is_vampir_draining() or is_hadime_ritual() or is_melek_bonding() or is_necro_commanding() or is_buyucu_hand_casting() or _golem_unform_left > 0.0
var _chat_bubble: Node2D = null

func show_chat_bubble(text: String) -> void:
	if _chat_bubble and _chat_bubble.has_method("show_message"):
		_chat_bubble.show_message(text)

var is_indoors: bool = false

var in_dungeon: String = ""


var _map_underground: int = -1


func is_underground_now() -> bool:
	if _map_underground < 0:
		_map_underground = 0 if MapProfilesScript.feature("hava") else 1
	return in_dungeon != "" or _map_underground == 1


func play_bounds() -> Rect2:
	if in_dungeon != "":
		return DungeonWorldScript.rect_of(in_dungeon)
	return GameManager.get_map_world_rect()
var intro_seat_face: String = ""


var is_in_merchant_zone: bool = false

func is_in_merchant_zone_now() -> bool:
	return is_in_merchant_zone


func _process_merchant_zone_state() -> void:
	var should_be_in_zone: bool = GameManager.merchant_zone_active \
			and global_position.distance_to(GameManager.merchant_zone_pos) <= GameManager.MERCHANT_ZONE_RADIUS
	if should_be_in_zone == is_in_merchant_zone:
		return
	is_in_merchant_zone = should_be_in_zone
	set_combat_active(not is_in_merchant_zone)


func is_safe_zone_frozen() -> bool:
	return in_limbo or is_in_merchant_zone or HouseSiege.in_smithy(self)


var in_limbo: bool = false
var _limbo_prev_pm: int = Node.PROCESS_MODE_INHERIT
var _limbo_prev_anim_pm: int = Node.PROCESS_MODE_INHERIT


func is_in_limbo_now() -> bool:
	return in_limbo


func set_limbo(on: bool) -> void:
	if on == in_limbo:
		return
	in_limbo = on
	if on:
		velocity = Vector2.ZERO
		_knockback_velocity = Vector2.ZERO
		if has_method("clear_input_state"):
			call("clear_input_state")
		_limbo_prev_pm = int(process_mode)
		process_mode = Node.PROCESS_MODE_DISABLED
		for w in owned_weapon_nodes:
			if is_instance_valid(w):
				w.visible = false
				if w.get("continuous_beam") == true and w.has_method("_end_beam"):
					w._end_beam()
		if is_instance_valid(anim):
			_limbo_prev_anim_pm = int(anim.process_mode)
			anim.process_mode = Node.PROCESS_MODE_ALWAYS
			LimboFxScript.attach(self, anim)
		return
	process_mode = _limbo_prev_pm as Node.ProcessMode
	LimboFxScript.detach(self)
	for w in owned_weapon_nodes:
		if is_instance_valid(w):
			w.visible = not is_in_merchant_zone
	_reading_release_token += 1
	_finish_reading()
	if is_instance_valid(anim):
		anim.process_mode = _limbo_prev_anim_pm as Node.ProcessMode


func _rdelta(delta: float) -> float:
	return 0.0 if is_safe_zone_frozen() else delta


func _cd_delta(state: String, delta: float) -> float:
	if state != "cooldown":
		return delta
	return 0.0 if is_safe_zone_frozen() else delta * _skill_cd_rate()


func _skill_cd_rate() -> float:
	return SpiritualSkillsScript.ZAMAN_SKILL_RATE if spirit_state == "active" and get_spirit_id() == SpiritualSkillsScript.ZAMAN else 1.0


func _quiet_passives_in_safe_zone() -> void:
	if GameManager.selected_char_id == 3 and is_instance_valid(_matthew_trail) and int(_matthew_trail.get("level")) != 0:
		_matthew_trail.set("level", 0)


var _safe_zone_icon_on: bool = false


func _sync_safe_zone_icon() -> void:
	var frozen: bool = is_safe_zone_frozen()
	if frozen == _safe_zone_icon_on:
		return
	_safe_zone_icon_on = frozen
	if overhead_bar != null:
		overhead_bar.set_time_frozen(frozen)


func _process_cooldowns_while_down(delta: float) -> void:
	var d: float = _rdelta(delta)
	if d <= 0.0:
		return
	if skill_state == "cooldown":
		_process_skill(d)
	if skill2_state == "cooldown":
		_process_skill2(d)
	if skill3_state == "cooldown":
		_process_skill3(d)
	_process_assasin_dash2_charges(d)
	_tick_korsan_recharge(d)
	_tick_buyucu_cooldowns(d)
	if _is_cadi():
		_tick_cadi_r_recharge(d)
	_process_pembe_q_charges(d)
	_tick_korsan_leap_charges(d)


func set_menu_input_locked(locked: bool) -> void:
	_menu_input_locked = locked or GameManager.run_surrendered
var _paladin_barrier_instance: Node2D = null
const PALADIN_ULTI_ZONE_RADIUS := 126.0
const PALADIN_ULTI_RANGE_MULT := 1.3
const PALADIN_ULTI_SHIELD_COST_MULT := 0.08
const PALADIN_TAUNT_RADIUS := 500.0
const PALADIN_TAUNT_DURATION := 5.0

@export var speed: float = Characters.BASE_MOVE_SPEED
@export var max_health: float = 100.0
@export var pickup_range: float = 60.0

var exp_gain_percent: float = 0.0
var luck: float = 0.0
var weapon_range_bonus: float = 0.0
const DODGE_CHANCE_CAP := 0.4
var dodge_chance: float = 0.0

const COOLDOWN_REDUCTION_CAP := 0.60
var cooldown_reduction_percent: float = 0.0

func cooldown_reduction_cap() -> float:
	return COOLDOWN_REDUCTION_CAP + (_mt_v("hizli_zihin", "cap") if _mt.has("hizli_zihin") else 0.0)


func get_cooldown_reduction() -> float:
	return clampf(cooldown_reduction_percent, 0.0, cooldown_reduction_cap())


func is_stat_capped(stat_name: String) -> bool:
	match stat_name:
		"dodge_chance":
			return dodge_chance >= dodge_cap() - 0.0001
		"shield_pen_percent":
			return shield_pen_percent >= 1.0 - 0.0001
		"shield_protection_bonus":
			return shield_protection >= SHIELD_PROTECTION_CAP - 0.0001
		"crit_chance_bonus":
			return crit_chance_bonus >= 1.0 - 0.0001
		"cooldown_reduction_percent":
			return cooldown_reduction_percent >= cooldown_reduction_cap() - 0.0001
	return false


func item_has_capped_stat(key: String) -> bool:
	for stat_name in Items.get_def(key).get("stats", {}):
		if is_stat_capped(str(stat_name)):
			return true
	return false

var knockback_force: float = 0.0
var knockback_stat: float = 0.0
var shield_max_percent: float = 0.0
var damage_taken_mult: float = 1.0

var max_item_slots: int = 1

var item_flat_hit_damage: float = 0.0
var item_damage_mult_bonus: float = 0.0
var shield_pen_percent: float = 0.0

var item_fire_rate_percent: float = 0.0
var item_speed_percent: float = 0.0
var speed_card_percent: float = 0.0
var item_pickup_range_percent: float = 0.0
var pickup_range_percent: float = 0.0

var item_double_fire_chance: float = 0.0
var item_enemy_slow_percent: float = 0.0
var item_extra_gold_chance: float = 0.0
var item_xp_heal_chance: float = 0.0
var item_kill_heal_amount: float = 0.0
var item_skill_shield_cost_reduction: float = 0.0

var item_shield_power_flat: float = 0.0
var item_shield_delay_reduction: float = 0.0
var item_shield_regen_percent: float = 0.0

var item_move_dodge_base: float = 0.0
var item_move_dodge_active: float = 0.0

var item_vitamin_regen_bonus: float = 0.0
var item_vitamin_regen_timer: float = 0.0

const SHIELD_PROTECTION_CAP := 0.92
var shield_protection: float = 0.0
var shield_protection_bonus: float = 0.0

const SHIELD_REGEN_DELAY_FLOOR := 1.5

var talon_damage_bonus: float = 0.0

var damage_bonus: float = 10.0
var fire_rate_mult: float = 1.0
var crit_chance_bonus: float = 0.0
var crit_damage_bonus: float = 0.0
const CRIT_DAMAGE_CARD_BASE := 0.06

const ABILITY_BASE_CRIT_CHANCE := 0.05
const ABILITY_BASE_CRIT_DAMAGE := 1.5

func _roll_ability_crit() -> bool:
	return randf() < clamp(ABILITY_BASE_CRIT_CHANCE + crit_chance_bonus, 0.0, 1.0)


func _apply_ability_crit(amount: float, is_crit: bool) -> float:
	if not is_crit:
		return amount
	return amount * (ABILITY_BASE_CRIT_DAMAGE + crit_damage_bonus)

var health: float
var match_damage_dealt: float = 0.0
var match_damage_taken: float = 0.0
var level: int = 1
var xp: float = 0.0
var xp_to_next_level: float = 13.0
var is_dead: bool = false
var is_downed: bool = false
var _downed_time: float = 0.0
var _revive_progress: float = 0.0
const REVIVE_CHANNEL_TIME := 3.0
const REVIVE_RANGE := 90.0
const DOWNED_NO_RESCUER_GRACE := 10.0
const DOWNED_TEAM_WIPE_GRACE := 1.0
var _no_rescuer_time: float = 0.0
const REVIVE_INVULNERABILITY_TIME := 3.0
var is_revive_invulnerable: bool = false
var facing: String = "down"
var house_focus: bool = false

var is_shielded: bool = false
var _bubble_active: bool = false
var _shaman_link_timer: float = 0.0
const SHAMAN_LINK_HOLD := 0.35


func set_shaman_link() -> void:
	_shaman_link_timer = SHAMAN_LINK_HOLD
var _shield_regenerating: bool = false
var _shield_refill_armed: bool = false
const SHIELD_REFILL_FX_BELOW := 0.5
var _damage_flash_timer: float = 0.0
const SHIELD_DAMAGE_FLASH_DURATION := 0.6
var _shield_active_prev_frame: bool = false
var is_invisible: bool = false
var skill_speed_multiplier: float = 1.0
var skill2_speed_multiplier: float = 1.0
var heal_regen_bonus: float = 0.0
const BASE_HEALTH_REGEN_STAT := 1.5
const HEALTH_REGEN_CARD_PER_TIER := 2.0
var heal_regen_card_bonus: float = BASE_HEALTH_REGEN_STAT

var matthew_dome_active: bool = false

var char_base_anim_scale: Vector2 = Vector2(4.2, 4.2)

var skill_state: String = "ready"
var skill_timer: float = 0.0
var skill_total_elapsed: float = 0.0

var skill2_state: String = "ready"
var skill2_timer: float = 0.0
var skill2_total_elapsed: float = 0.0
var skill3_state: String = "ready"
var skill3_timer: float = 0.0
var skill3_total_elapsed: float = 0.0
var is_kalkan_yenileme_active: bool = false

signal health_changed(current, max_value)
signal xp_changed(current, needed)
signal leveled_up(new_level)
signal stats_changed
signal item_shield_changed(current, max_value)
var mana_shield_on: bool = false
var _mana_show_timer: float = 0.0
const ShieldVisualScript := preload("res://scripts/shield_visual.gd")
signal died

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var shield_visual: Node2D = $ShieldVisual
var mana_fx: Node2D = null
@onready var shadow: Node2D = $Shadow
@onready var overhead_bar = $OverheadBar
@onready var downed_timer_label = $DownedTimerLabel
@onready var name_label: Label = $NameLabel
@onready var fire_sound: AudioStreamPlayer2D = $FireSound
@onready var death_camera: Camera2D = get_node_or_null("Camera2D")

const FloatingText := preload("res://scenes/floating_text.tscn")
const DaggerWeaponScene := preload("res://scenes/weapon_dagger.tscn")
const FireWeaponScene := preload("res://scenes/weapon_fire.tscn")
const LightningWeaponScene := preload("res://scenes/weapon_lightning.tscn")
const TabancaWeaponScene := preload("res://scenes/weapon_tabanca.tscn")
const TuftufWeaponScene := preload("res://scenes/weapon_tuftuf.tscn")
const TufekWeaponScene := preload("res://scenes/weapon_tufek.tscn")
const ArcaneWeaponScene := preload("res://scenes/weapon_arcane.tscn")
const YayWeaponScene := preload("res://scenes/weapon_yay.tscn")
const CrossbowWeaponScene := preload("res://scenes/weapon_crossbow.tscn")
const BoomerangWeaponScene := preload("res://scenes/weapon_boomerang.tscn")
const BuzAsasiWeaponScene := preload("res://scenes/weapon_buz_asasi.tscn")
const FisekWeaponScene := preload("res://scenes/weapon_fisek.tscn")
const PenceWeaponScene := preload("res://scenes/weapon_pence.tscn")
const TopuzWeaponScene := preload("res://scenes/weapon_topuz.tscn")
const UzunkilicWeaponScene := preload("res://scenes/weapon_uzunkilic.tscn")
const GokkusagiWeaponScene := preload("res://scenes/weapon_gokkusagi.tscn")
const MizrakWeaponScene := preload("res://scenes/weapon_mizrak.tscn")
const MincikaWeaponScene := preload("res://scenes/weapon_mincika.tscn")
const KatanaWeaponScene := preload("res://scenes/weapon_katana.tscn")
const KalkanWeaponScene := preload("res://scenes/weapon_kalkan.tscn")
const YinYangWeaponScene := preload("res://scenes/weapon_yinyang.tscn")
const PompaliWeaponScene := preload("res://scenes/weapon_pompali.tscn")
const MakineliWeaponScene := preload("res://scenes/weapon_makineli.tscn")
const CiviWeaponScene := preload("res://scenes/weapon_civi.tscn")

const FxOykuHealScene := preload("res://scenes/fx_oyku_heal.tscn")
const FxWaveBeamScene := preload("res://scenes/fx_wave_beam.tscn")
const KorsanFxMath := preload("res://scripts/korsan_fx_math.gd")
const KorsanLeap := preload("res://scripts/korsan_leap.gd")
const PixelDrawScript := preload("res://scripts/pixel_draw.gd")
const KorsanGhostShipScene := preload("res://scenes/korsan_ghost_ship.tscn")
const FxKorsanGemiPatlamaScene := preload("res://scenes/fx_korsan_gemi_patlama.tscn")
const FxTalonDashScene := preload("res://scenes/fx_talon_dash.tscn")
const FxTalonFormScene := preload("res://scenes/fx_talon_form.tscn")
const FxBuyucuFastfireScene := preload("res://scenes/fx_buyucu_fastfire.tscn")
const FxShieldActiveScene := preload("res://scenes/fx_shield_active.tscn")
const FxPaladinCastScene := preload("res://scenes/fx_paladin_cast.tscn")
const FxPaladinShatterScene := preload("res://scenes/fx_paladin_shatter.tscn")
const FxAssasinStealthScene := preload("res://scenes/fx_assasin_stealth.tscn")
const FxKalkanYenilemeScene := preload("res://scenes/fx_kalkan_yenileme.tscn")
const FxSovalyeTauntScene := preload("res://scenes/fx_sovalye_taunt.tscn")
const FxSovalyeGuardScene := preload("res://scenes/fx_sovalye_guard.tscn")
const FxTalhaRageScene := preload("res://scenes/fx_talha_rage.tscn")
const FxMatthewSacrificeScene := preload("res://scenes/fx_matthew_sacrifice.tscn")
const FxMatthewExplosionScene := preload("res://scenes/fx_matthew_explosion.tscn")
const FxMatthewFoxShieldScene := preload("res://scenes/fx_matthew_fox_shield.tscn")
const FxBuyucuTornadoScene := preload("res://scenes/fx_buyucu_tornado.tscn")
const FxArcaneBlastScene := preload("res://scenes/fx_arcane_blast.tscn")
const FxSpeedLineScene := preload("res://scenes/fx_speed_line.tscn")
var _matthew_speed_line_timer: float = 0.0

var regen_display_accum: float = 0.0

const HEALTH_REGEN_TICK_INTERVAL := 1.0
var _health_regen_tick_timer: float = 0.0
var _health_regen_tick_pending: float = 0.0
const STAT_REGEN_INTERVAL := 5.0

var item_shield_hp: float = 0.0
var item_shield_max: float = 0.0
var item_shield_regen_delay: float = 0.0
const SAVAS_COMBAT_WINDOW := 3.0
const SAVAS_COMBAT_REGEN_MULT := 0.5
var _shield_combat_timer: float = 0.0
const ABILITY_SLOW_MULT := 0.8
const ABILITY_SLOW_DURATION := 5.0
var item_shield_ability_slow_timer: float = 0.0
var spray_timer: float = 0.0
var base_modulate: Color = Color(1, 1, 1, 1)

const SHIELD_REGEN_TICK_INTERVAL := 1.0
var _shield_regen_tick_timer: float = 0.0
var _shield_regen_tick_pending: float = 0.0

var _paladin_barrier_dmg_display_accum: float = 0.0

const XP_STREAK_RESET_TIME := 1.0
const XP_STREAK_PITCH_STEP := 0.01
const XP_STREAK_MAX := 50
var xp_pickup_streak: int = 0
var xp_streak_timer: float = 0.0
@onready var xp_pickup_sound: AudioStreamPlayer2D = $XPPickupSound

const XP_SOUND_STAGGER_DELAY := 0.045
var _xp_sound_queue_count: int = 0

const WALK_STEP_INTERVAL := 0.45
const WALK_SPEED_RATIO_MIN := 0.85
const WALK_SPEED_RATIO_MAX := 1.8
const WALK_STEP_INTERVAL_SPEED_INFLUENCE := 0.5
const WALK_SOUND_PITCH_JITTER := 0.04
@onready var _walk_sounds: Array[AudioStreamPlayer2D] = _collect_walk_sounds()
var _walk_step_timer: float = 0.0
@onready var shield_hit_sound: AudioStreamPlayer2D = $ShieldHitSound
@onready var no_shield_damage_sound: AudioStreamPlayer2D = $NoShieldDamageSound
@onready var buyucu_ulti_sound: AudioStreamPlayer2D = $BuyucuUltiSound

var upgrade_counts: Dictionary = {}
var upgrade_log: Array = []


const DESKTOP_CAMERA_CLOSER := 1.0


func get_upgrade_count(id: String) -> int:
	return upgrade_counts.get(id, 0)


func _ready() -> void:
	PhysicsInterp.opt_in(self, func(c: Node) -> bool: return c is Camera2D or c.has_method("_update_hover_follow"))
	add_to_group("player")
	if death_camera:
		var base_zoom: Vector2 = death_camera.zoom * (1.0 if MobileUIScript.enabled else DESKTOP_CAMERA_CLOSER)
		death_camera.zoom = MobileUIScript.camera_zoom(base_zoom)
	var base_stats: Dictionary = Characters.get_base_stats(GameManager.selected_char_id)
	max_health = float(base_stats["hp"])
	speed *= float(base_stats["speed"]) / Characters.BASE_MOVE_SPEED
	damage_bonus = float(base_stats["ap"])
	fire_rate_mult = 1.0
	speed *= EntityScale.SPEED
	health_changed.connect(overhead_bar.set_health)
	item_shield_changed.connect(overhead_bar.set_shield)
	overhead_bar.set_offset(overhead_bar.CHARACTER_Y_OFFSET)
	health = max_health
	health_changed.emit(health, max_health)
	xp_changed.emit(xp, xp_to_next_level)
	_anim_base_speed = speed
	if name_label:
		name_label.text = NetworkManager.local_player_name if NetworkManager.net_active(self) else ""
		name_label.visible = UISound.show_player_names
		UISound.player_names_changed.connect(func() -> void:
			if is_instance_valid(name_label):
				name_label.visible = UISound.show_player_names)
	_load_character_frames()
	_apply_meta_upgrades()
	_apply_entity_size_scale()
	if anim:
		anim.play("idle_down")
	if shield_visual:
		shield_visual.visible = false
		if shield_visual.has_method("set_shield_type"):
			shield_visual.set_shield_type(_owned_shield_type_key())
	mana_fx = ManaShieldFxScript.attach(self, false)
	mana_fx.hit_only = true
	mana_fx.set_shield_type(_owned_shield_type_key())
	_recompute_shield_protection()
	health_changed.emit(health, max_health)
	refresh_shield_stats()


	_chat_bubble = Node2D.new()
	_chat_bubble.set_script(preload("res://scripts/chat_bubble.gd"))
	add_child(_chat_bubble)


	for entry in GameManager.owned_weapons:
		buy_weapon_copy(entry.get("key", ""), entry.get("level", 1), true)

	_reposition_weapon_icons()


const WEAPON_SCENES_BY_KEY := {
	"dagger": DaggerWeaponScene,
	"fire_staff": FireWeaponScene, "lightning_staff": LightningWeaponScene,
	"tabanca": TabancaWeaponScene, "tuftuf": TuftufWeaponScene, "tufek": TufekWeaponScene,
	"arcane": ArcaneWeaponScene, "yay": YayWeaponScene,
	"crossbow": CrossbowWeaponScene, "boomerang": BoomerangWeaponScene,
	"buz_asasi": BuzAsasiWeaponScene, "fisek": FisekWeaponScene,
	"pence": PenceWeaponScene, "topuz": TopuzWeaponScene,
	"uzunkilic": UzunkilicWeaponScene, "mizrak": MizrakWeaponScene, "gokkusagi": GokkusagiWeaponScene,
	"katana": KatanaWeaponScene, "mincika": MincikaWeaponScene, "kalkan": KalkanWeaponScene, "yinyang": YinYangWeaponScene, "pompali": PompaliWeaponScene, "makineli": MakineliWeaponScene, "civi": CiviWeaponScene,
}

const MAX_OWNED_WEAPONS := 3

func get_max_owned_weapons() -> int:
	return MAX_OWNED_WEAPONS

func get_weapon_display_slots() -> int:
	return MAX_OWNED_WEAPONS * 2 if _talon_mirror_form_active else MAX_OWNED_WEAPONS

var owned_weapon_nodes: Array = []


func get_primary_weapon():
	if owned_weapon_nodes.size() > 0 and is_instance_valid(owned_weapon_nodes[0]):
		return owned_weapon_nodes[0]
	return null


func get_displayed_attack_power() -> float:
	var w = get_primary_weapon()
	if w == null:
		return 0.0
	return float(w.damage) * maxf(1.0 + talon_damage_bonus, 0.0)


func get_weapon_net_slot(w: Node) -> int:
	var slot: int = 0
	for node in owned_weapon_nodes:
		if not is_instance_valid(node) or str(node.get_meta("shop_key", "")).is_empty():
			continue
		if node == w:
			return slot
		slot += 1
	return -1


func get_weapon_icon_info(slot: int) -> Array:
	var i: int = 0
	for node in owned_weapon_nodes:
		if not is_instance_valid(node) or str(node.get_meta("shop_key", "")).is_empty():
			continue
		if i == slot:
			var icon: Sprite2D = node.get("icon_sprite") as Sprite2D
			return [icon, float(node.get("sprite_forward_angle_deg"))] if icon else []
		i += 1
	return []


func buy_weapon_copy(key: String, level: int, allow_duplicate: bool = false) -> bool:
	var slot: int = owned_weapon_nodes.size() - _talon_mirror_copies.size()
	if slot >= get_max_owned_weapons():
		return false
	if not allow_duplicate:
		var seen: int = 0
		for n in owned_weapon_nodes:
			if is_instance_valid(n) and str(n.get_meta("shop_key", "")) == key:
				seen += 1
		if seen > 0:
			return false
	return _spawn_weapon_node(key, level, slot) != null


func _spawn_weapon_node(key: String, level: int, slot: int, mirror_of: Node = null) -> Node:
	var scene: PackedScene = WEAPON_SCENES_BY_KEY.get(key)
	if not scene:
		return null
	var w = scene.instantiate()
	add_child(w)
	owned_weapon_nodes.insert(slot, w)
	w.set_meta("shop_key", key)
	if mirror_of != null:
		w.set_meta("mirror_src", mirror_of.get_instance_id())
	if in_limbo:
		w.visible = false
	_configure_melee_for(w, key)
	if w.has_signal("fired"):
		w.fired.connect(_on_weapon_fired.bind(w))
	_apply_weapon_bonuses_to(w)
	apply_owned_weapon_tier(w, key, level)
	_apply_enchant_to_weapon(slot)
	_reposition_weapon_icons()
	if is_indoors or is_in_merchant_zone:
		w.visible = false
		w.process_mode = Node.PROCESS_MODE_DISABLED
	return w


func _mirror_copies_of(w: Node) -> Array:
	return _talon_mirror_copies.filter(func(c: Variant) -> bool:
		return is_instance_valid(c) and int(c.get_meta("mirror_src", 0)) == w.get_instance_id())


func _configure_melee_for(w, key: String) -> void:
	match key:
		"dagger":
			_configure_dagger_melee(w)
		"pence":
			_configure_pence_melee(w)
		"topuz":
			_configure_topuz_melee(w)
		"uzunkilic":
			_configure_uzunkilic_melee(w)
		"katana":
			_configure_katana_melee(w)
		"mizrak":
			_configure_mizrak_melee(w)
		"mincika":
			_configure_mincika_melee(w)
		"kalkan":
			_configure_kalkan_melee(w)


const STAND_WEAPON_OFFSET := Vector2(0, -96)

var stand_weapon_nodes: Array = []


func make_stand_weapon(entry: Dictionary, anchor: Node2D) -> Node:
	var key: String = str(entry.get("key", ""))
	var scene: PackedScene = WEAPON_SCENES_BY_KEY.get(key)
	if scene == null or not is_instance_valid(anchor):
		return null
	var w = scene.instantiate()
	w.set_meta("shop_key", key)
	w.set("stand_mode", true)
	anchor.add_child(w)
	_configure_melee_for(w, key)
	_apply_weapon_bonuses_to(w)
	EnchantDefs.ensure_trait(entry)
	if w.has_method("set_enchant"):
		w.set_enchant(entry.get("enchant", {}))
	if w.has_method("set_icon_offset"):
		w.set_icon_offset(STAND_WEAPON_OFFSET)
	stand_weapon_nodes.append(w)
	return w


func release_stand_weapon(w: Node) -> void:
	stand_weapon_nodes.erase(w)
	if is_instance_valid(w):
		w.queue_free()


func take_weapon_for_stand(index: int) -> Dictionary:
	if index < 0 or index >= owned_weapon_nodes.size() - _talon_mirror_copies.size() or index >= GameManager.owned_weapons.size():
		return {}
	var entry: Dictionary = GameManager.owned_weapons[index]
	var w = owned_weapon_nodes[index]
	if not is_instance_valid(w) or w.has_meta("mirror_src") or str(entry.get("key", "")) != str(w.get_meta("shop_key", "")):
		return {}
	remove_owned_weapon(index)
	GameManager.owned_weapons.remove_at(index)
	return entry


func return_weapon_from_stand(entry: Dictionary) -> bool:
	if owned_weapon_nodes.size() - _talon_mirror_copies.size() >= get_max_owned_weapons():
		return false
	GameManager.owned_weapons.append(entry)
	if not buy_weapon_copy(str(entry.get("key", "")), int(entry.get("level", 1)), true):
		GameManager.owned_weapons.pop_back()
		return false
	return true


func remove_owned_weapon(index: int) -> bool:
	if index < 0 or index >= owned_weapon_nodes.size() - _talon_mirror_copies.size():
		return false
	var w = owned_weapon_nodes[index]
	owned_weapon_nodes.remove_at(index)
	if is_instance_valid(w):
		for c in _mirror_copies_of(w):
			_talon_mirror_copies.erase(c)
			owned_weapon_nodes.erase(c)
			c.queue_free()
			_talon_recompute_damage_bonus()
		w.queue_free()
	_reposition_weapon_icons()
	return true


func get_max_item_slots() -> int:
	return max_item_slots


func _apply_item_stats(key: String, stat_sign: float, power_mult: float = 1.0) -> void:
	var def: Dictionary = Items.get_def(key)
	_honey_capped(false)
	_apply_stat_dict(def.get("stats", {}), stat_sign * power_mult)
	_honey_capped(true)


func _apply_stat_dict(stats: Dictionary, mult: float) -> void:
	for stat_name in stats:
		var delta: float = float(stats[stat_name]) * mult
		match stat_name:
			"dodge_chance":
				dodge_chance = clamp(dodge_chance + delta, 0.0, 1.0)
			"knockback_stat":
				knockback_stat += delta
				knockback_force += delta
			"max_health":
				max_health = max(1.0, max_health + delta)
				if delta > 0.0:
					health += delta
				health = clamp(health, 0.0, max_health)
				health_changed.emit(health, max_health)
			"shield_pen_percent":
				shield_pen_percent = clamp(shield_pen_percent + delta, 0.0, 1.0)
			_:
				if stat_name in self:
					set(stat_name, get(stat_name) + delta)
	_recompute_shield_protection()
	refresh_shield_stats()
	_apply_weapon_bonuses()
	stats_changed.emit()


func remove_owned_item(index: int) -> bool:
	if index < 0 or index >= GameManager.owned_items.size():
		return false
	var entry: Dictionary = GameManager.owned_items[index]
	var key: String = entry.get("key", "")
	var power_mult: float = float(entry.get("power", 1.0))
	_apply_item_stats(key, -1.0, power_mult)
	return true


func set_owned_weapon_level(index: int, level: int) -> void:
	if index < 0 or index >= owned_weapon_nodes.size():
		return
	var w = owned_weapon_nodes[index]
	if not is_instance_valid(w):
		return
	var key: String = w.get_meta("shop_key", "")
	apply_owned_weapon_tier(w, key, level)


func apply_owned_weapon_tier(w, _key: String, _level: int) -> void:
	if not is_instance_valid(w):
		return


const EnchantFxScript := preload("res://scripts/enchant_fx.gd")


func _apply_enchant_to_weapon(index: int) -> void:
	if index < 0 or index >= owned_weapon_nodes.size():
		return
	var w = owned_weapon_nodes[index]
	if not is_instance_valid(w) or not w.has_method("set_enchant"):
		return
	var mirrored: bool = w.has_meta("mirror_src")
	var entry_index: int = index
	if mirrored:
		entry_index = owned_weapon_nodes.find(instance_from_id(int(w.get_meta("mirror_src"))))
	if entry_index < 0 or entry_index >= GameManager.owned_weapons.size():
		return
	var entry: Dictionary = GameManager.owned_weapons[entry_index]
	if str(entry.get("key", "")) != str(w.get_meta("shop_key", "")):
		return
	EnchantDefs.ensure_trait(entry)
	w.set_enchant(entry.get("enchant", {}))
	if not mirrored:
		for c in _mirror_copies_of(w):
			_apply_enchant_to_weapon(owned_weapon_nodes.find(c))


func apply_enchant_choice(choice: Dictionary) -> void:
	var kind: String = str(choice.get("type", ""))
	var slot: int = int(choice.get("slot", -1))
	var entry: Dictionary = GameManager.owned_weapons[slot] if slot >= 0 and slot < GameManager.owned_weapons.size() else {}
	match kind:
		"temel":
			entry["enchant"] = {"id": str(choice["id"]), "ups": [], "final": false}
		"step":
			var ups: Array = (entry["enchant"] as Dictionary).get("ups", [])
			if not ups.has(int(choice.get("up", 0))):
				ups.append(int(choice.get("up", 0)))
			entry["enchant"]["ups"] = ups
		"final":
			entry["enchant"]["final"] = true
		"plus":
			entry["enchant"]["plus"] = EnchantDefs.plus_count(entry["enchant"]) + 1
		"general_rp":
			GameManager.enchant_reaction_power += EnchantDefs.GENERAL_REACTION_POWER
		"general_dmg":
			GameManager.enchant_damage_percent += EnchantDefs.GENERAL_DAMAGE_PERCENT
		"gold":
			if choice.has("fx_direct"):
				GoldRewardFx.give_direct(get_tree(), int(choice.get("gold", 10)))
			else:
				GoldRewardFx.give(get_tree(), int(choice.get("gold", 10)), global_position, true)
		"shield_pick", "shield_up":
			ShieldEnchantDefs.apply(choice)
			refresh_shield_stats()
			var shield_col: Color = ShieldEnchantDefs.TYPES.get(_owned_shield_type_key(), {}).get("color", Color(0.6, 0.8, 1.0))
			EnchantFxScript.play(get_tree(), "ring", global_position, {"radius": 70.0, "color": shield_col, "duration": 0.6})
			EnchantFxScript.play(get_tree(), "burst", global_position, {"palette": "spark", "count": 16, "speed": 120.0, "life": 0.5})
	if slot >= 0 and kind in ["temel", "step", "final", "plus"]:
		_apply_enchant_to_weapon(slot)
		if kind != "temel" and slot < owned_weapon_nodes.size() and is_instance_valid(owned_weapon_nodes[slot]) and owned_weapon_nodes[slot].has_method("play_ascend"):
			owned_weapon_nodes[slot].play_ascend()
		var col: Color = EnchantDefs.element_color(EnchantDefs.element_of(str(choice.get("id", "")), str(entry.get("key", ""))))
		EnchantFxScript.play(get_tree(), "ring", global_position, {"radius": 70.0, "color": col, "duration": 0.6})
		EnchantFxScript.play(get_tree(), "burst", global_position, {"palette": "spark", "count": 16, "speed": 120.0, "life": 0.5})


func on_enchant_event(event: String, data: Dictionary) -> void:
	match event:
		"heal":
			heal(float(data.get("amount", 0.0)))
		"gold":
			GameManager.gold += int(data.get("amount", 1))
		"assasin_dash_kill":
			_assasin_dash2_on_kill()
		_:
			for w in owned_weapon_nodes:
				if is_instance_valid(w) and w.has_method("on_enchant_event"):
					w.on_enchant_event(event, data)


func _notify_enchants_skill_used() -> void:
	for w in owned_weapon_nodes:
		if is_instance_valid(w) and w.has_method("on_enchant_skill_used"):
			w.on_enchant_skill_used()


func _notify_enchants_dodge() -> void:
	for w in owned_weapon_nodes:
		if is_instance_valid(w) and w.has_method("enchant_on_dodge"):
			w.enchant_on_dodge()


const ENCHANT_BLOCK_CAP := 0.35

func _enchant_owner_damaged(amount: float, source: Node) -> float:
	var block: float = 0.0
	for w in owned_weapon_nodes:
		if is_instance_valid(w) and w.has_method("enchant_block_chance"):
			block = maxf(block, float(w.enchant_block_chance()))
	if block > 0.0 and randf() < minf(block, ENCHANT_BLOCK_CAP):
		for w in owned_weapon_nodes:
			if is_instance_valid(w) and w.has_method("enchant_on_blocked"):
				w.enchant_on_blocked(amount, source)
		_spawn_floating_text("ENGEL", Color(0.85, 0.9, 1.0))
		return 0.0
	var out: float = amount
	for w in owned_weapon_nodes:
		if is_instance_valid(w) and w.has_method("enchant_on_owner_damaged"):
			out = float(w.enchant_on_owner_damaged(out, source))
	return out


func _enchant_cheat_death() -> bool:
	for w in owned_weapon_nodes:
		if is_instance_valid(w) and w.has_method("enchant_cheat_death") and w.enchant_cheat_death():
			return true
	return false


func _notify_enchants_kill(is_boss_kill: bool, pos: Vector2) -> void:
	for w in owned_weapon_nodes:
		if is_instance_valid(w) and w.has_method("on_enchant_event"):
			w.on_enchant_event("kill", {"boss": is_boss_kill, "pos": pos})


var _enchant_haste: float = 0.0
var _enchant_haste_until_msec: int = 0

func enchant_haste(pct: float, dur: float) -> void:
	var now: int = Time.get_ticks_msec()
	_enchant_haste = maxf(_enchant_haste if now < _enchant_haste_until_msec else 0.0, pct)
	_enchant_haste_until_msec = maxi(_enchant_haste_until_msec, now + int(dur * 1000.0))


func enchant_haste_value() -> float:
	return (_enchant_haste if Time.get_ticks_msec() < _enchant_haste_until_msec else 0.0) + _evo_buff("atk_speed") + _meta_rage_haste()


func enchant_add_attack_power(amount: float) -> void:
	if amount <= 0.0:
		return
	damage_bonus += amount
	_apply_weapon_bonuses()
	_spawn_floating_text(Loc.t("+%d güç") % int(round(amount)), Color(0.8, 0.55, 1.0))


func enchant_add_max_health(amount: float) -> void:
	if amount <= 0.0:
		return
	max_health += amount
	health = minf(max_health, health + amount)
	health_changed.emit(health, max_health)


var _enchant_invuln_until_msec: int = 0

func enchant_invuln(dur: float) -> void:
	_enchant_invuln_until_msec = maxi(_enchant_invuln_until_msec, Time.get_ticks_msec() + int(dur * 1000.0))


func enchant_dash(target_pos: Vector2, duration: float, hits_fn: Callable = Callable()) -> void:
	if _talon_dashing or is_dead or is_downed:
		return
	var start_pos: Vector2 = global_position
	target_pos = IslandSafety.safe_dash_end(start_pos, target_pos)
	_talon_dashing = true
	_talon_dash_pose_dir = CharAnim.dir_from_vector(target_pos - start_pos)
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.set_trans(Tween.TRANS_QUART)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_method(func(t: float) -> void:
		if not is_instance_valid(self):
			return
		global_position = start_pos.lerp(target_pos, t)
		if hits_fn.is_valid():
			hits_fn.call(t)
	, 0.0, 1.0, duration)
	await tw.finished
	_talon_dashing = false


func enchant_speed_buff(percent: float, duration: float) -> void:
	if _temp_speed_boost_timer > 0.0 and _temp_speed_boost_percent > percent:
		return
	apply_temp_speed_boost(percent, duration, false)


var _enchant_dr: float = 0.0
var _enchant_dr_until_msec: int = 0

func enchant_damage_reduction(percent: float, duration: float) -> void:
	_enchant_dr = clampf(percent, 0.0, 0.9)
	_enchant_dr_until_msec = Time.get_ticks_msec() + int(duration * 1000.0)


func enchant_damage_taken_mult() -> float:
	if _enchant_dr > 0.0 and Time.get_ticks_msec() < _enchant_dr_until_msec:
		return 1.0 - _enchant_dr
	return 1.0


func _all_weapons() -> Array:
	if stand_weapon_nodes.is_empty():
		return owned_weapon_nodes
	var out: Array = owned_weapon_nodes.duplicate()
	for w in stand_weapon_nodes:
		if is_instance_valid(w):
			out.append(w)
	return out


const WEAPON_ICON_SLOTS: Array[Vector2] = preload("res://scripts/weapon_follow_math.gd").SLOTS


func _get_weapon_index(weapon: Node) -> int:
	return owned_weapon_nodes.find(weapon)


func _reposition_weapon_icons() -> void:
	var iconed: Array = []
	for w in owned_weapon_nodes:
		if not is_instance_valid(w):
			continue
		if w.has_method("set_icon_offset") and "icon_sprite" in w and w.icon_sprite != null:
			iconed.append(w)
	for i in range(iconed.size()):
		var slot: Vector2 = WEAPON_ICON_SLOTS[min(i, WEAPON_ICON_SLOTS.size() - 1)]
		var w = iconed[i]
		w.set_icon_offset(slot)
		if w.icon_sprite and not w.is_reloading:
			w.icon_sprite.visible = true


func _apply_weapon_bonuses_to(w) -> void:
	if not is_instance_valid(w):
		return
	if w.has_method("set_range_bonus"):
		w.set_range_bonus(weapon_range_bonus)
	if w.has_method("set_pet_range_mult"):
		w.set_pet_range_mult(_pet_range_mult)
	if w.has_method("set_damage_bonus"):
		w.set_damage_bonus(damage_bonus)
	if w.has_method("set_fire_rate_mult"):
		w.set_fire_rate_mult(get_attack_interval_mult())
	if w.has_method("set_crit_chance_bonus"):
		w.set_crit_chance_bonus(crit_chance_bonus)
	if w.has_method("set_crit_damage_bonus"):
		w.set_crit_damage_bonus(crit_damage_bonus)


func _apply_weapon_bonuses() -> void:
	for w in _all_weapons():
		_apply_weapon_bonuses_to(w)


const DEFAULT_ANIM_SCALE := Vector2(1.27575, 1.27575)
const DEFAULT_ANIM_OFFSET := Vector2(0, -5)


const MAIN_WEAPON_TUNING_ID := 0


func _apply_entity_size_scale() -> void:
	EntityScale.shrink_collision(get_node_or_null("CollisionShape2D"))
	var bubble: Node2D = get_node_or_null("ShieldVisual/BubbleSprite")
	if bubble:
		bubble.scale *= EntityScale.ATTACHED_SIZE


func _load_character_frames() -> void:
	var def: Dictionary = Characters.get_def(GameManager.selected_char_id)
	var path: String = def["frames"]
	if ResourceLoader.exists(path):
		var loaded_frames = load(path)
		if loaded_frames and anim:
			anim.sprite_frames = loaded_frames
	if anim:
		anim.modulate = Color(1, 1, 1, 1)
		base_modulate = anim.modulate
		char_base_anim_scale = def.get("scale", DEFAULT_ANIM_SCALE) * EntityScale.SIZE
		set_meta(DepthOccludersFeet.BASE_SCALE_META, absf(char_base_anim_scale.y))
		anim.scale = char_base_anim_scale * _pet_size_mult
		anim.offset = def.get("offset", DEFAULT_ANIM_OFFSET)
		_hadime_base_offset = anim.offset
		cadi_base_offset = anim.offset
	else:
		base_modulate = Color(1, 1, 1, 1)
		char_base_anim_scale = DEFAULT_ANIM_SCALE * EntityScale.SIZE
	_always_walk = def.get("always_walk", false)
	_run_anim_speed_ratio = float(def.get("run_speed_ratio", RUN_ANIM_SPEED_RATIO))
	if anim and anim.sprite_frames and anim.sprite_frames.has_animation("read_down") and not has_node("ReadingUiWatcher"):
		var reading_watcher := ReadingUiWatcher.new()
		reading_watcher.name = "ReadingUiWatcher"
		add_child(reading_watcher)
	_setup_pet()
	_melee = true
	lifesteal_percent = def.get("lifesteal", 0.0)
	thorns_reflect_percent = def.get("thorns_reflect_percent", 0.0)
	low_hp_damage_reduction = def.get("low_hp_damage_reduction", 0.0)
	low_hp_threshold = def.get("low_hp_threshold", 0.0)
	if shadow:
		if not GroundShadow.apply_to(shadow, def):
			shadow.visible = false


func _configure_dagger_melee(w) -> void:
	if not w.has_method("configure_melee"):
		return
	var mw: Dictionary = Characters.MAIN_WEAPON
	var rot_deg: float = rad_to_deg(mw.get("slash_fx_rotation_offset", 0.0))
	rot_deg = CombatTuning.get_value(MAIN_WEAPON_TUNING_ID, "rotation_offset_deg", rot_deg)
	var scale_mult: float = CombatTuning.get_value(MAIN_WEAPON_TUNING_ID, "scale_mult", 1.0)
	w.configure_melee(
		mw.get("melee_range", 110.0),
		mw.get("melee_aoe_radius", 60.0),
		mw.get("melee_aoe_damage", 0.5),
		mw.get("attack_sounds", []),
		mw.get("slash_fx", ""),
		mw.get("slash_fx_offset", 95.0),
		deg_to_rad(rot_deg),
		mw.get("melee_hit_segments", 1),
		scale_mult,
		mw.get("attack_sound_volume_db", -12.0),
		mw.get("slash_fx_fixed_rotation", false),
		mw.get("slash_fx_mirror", false))


func _configure_pence_melee(w) -> void:
	if not w.has_method("configure_melee"):
		return
	w.configure_melee(110.0, 80.0, 0.35, [], "res://scenes/fx_pence_slash.tscn", 8.0, 0.0, 2, 1.0, -12.0, false, false)


const TOPUZ_AOE_PERCENT := 0.35


func _configure_topuz_melee(w) -> void:
	if not w.has_method("configure_melee"):
		return
	w.configure_melee(120.0, 95.0, TOPUZ_AOE_PERCENT, [], "res://scenes/fx_topuz_slash.tscn", 8.0, 0.0, 1, 1.0, -12.0, true, true)


const UZUNKILIC_AOE_PERCENT := 0.7


func _configure_uzunkilic_melee(w) -> void:
	if not w.has_method("configure_melee"):
		return
	w.configure_melee(115.0, 55.0, UZUNKILIC_AOE_PERCENT, [], "", 8.0, 0.0, 1, 1.0, -12.0, false, false)


const KATANA_AOE_PERCENT := 0.35


func _configure_katana_melee(w) -> void:
	if not w.has_method("configure_melee"):
		return
	w.configure_melee(115.0, 55.0, KATANA_AOE_PERCENT, [], "", 8.0, 0.0, 1, 1.0, -12.0, false, false)


func _configure_mizrak_melee(w) -> void:
	if not w.has_method("configure_melee"):
		return
	w.configure_melee(150.0, 0.0, 0.0, [], "", 8.0, 0.0, 1, 1.0, -10.0, false, false)


func _configure_mincika_melee(w) -> void:
	if not w.has_method("configure_melee"):
		return
	w.configure_melee(95.0, 0.0, 0.0, [], "", 8.0, 0.0, 1, 1.0, -10.0, false, false)


func _configure_kalkan_melee(w) -> void:
	if not w.has_method("configure_melee"):
		return
	w.configure_melee(110.0, 0.0, 0.0, [], "", 8.0, 0.0, 1, 1.0, -8.0, false, false)


var _interp_prev_pos: Vector2 = Vector2.ZERO
var _interp_prev_frame: int = -1


func _physics_process(delta: float) -> void:
	_interp_prev_pos = global_position
	_interp_prev_frame = Engine.get_physics_frames()
	_refresh_ui_skill_block()
	_refresh_korsan_gold_ap()
	_refresh_item_ap_percent()
	_update_balance_windows()
	_update_death_status_fx()
	_update_revive_rewind_fx()
	LowHpWounds.sync(self)
	_process_vampir(delta)
	_process_hadime_visuals(delta)
	_process_cadi_visuals(delta)
	_process_korsan_leap_visual()
	_process_pixie_hover(delta)
	_process_melek_glide_lift(delta)
	_process_pembe(delta)
	_process_paladin_levitate(delta)
	_process_shaman_golem(delta)
	_process_matthew_form(delta)
	_process_spirit(delta)
	_process_stun(delta)
	_process_move_slow(delta)
	_process_creature_cc_immunity(delta)
	_process_wade_sink(delta)
	_process_island_rescue(delta)
	if is_downed or is_dead:
		_hide_combat_visuals_while_dead()
		if not _hadime_ghost_active:
			_process_cooldowns_while_down(delta)
	if is_downed:
		_update_walk_sound(false, delta)
		_process_downed(delta)
		if is_downed and _hadime_ghost_active:
			_process_hadime_ghost(delta)
		return
	if is_dead:
		_update_walk_sound(false, delta)
		_process_permadeath_rise(delta)
		return

	var input_direction := _in_move()
	input_direction = _reading_filter_input(input_direction)
	if _cadi_autorun_left > 0.0:
		if input_direction.length() > 0.2 or cadi_ride_host_peer != 0 or is_dead or is_downed:
			_cadi_autorun_left = 0.0
		else:
			_cadi_autorun_left -= delta
			input_direction = _cadi_autorun_dir
	_update_melek_glide(input_direction, delta)
	var effective_direction: Vector2 = input_direction
	if _cast_root_left > 0.0:
		_cast_root_left = maxf(0.0, _cast_root_left - delta)
	var bull_from: Vector2 = global_position
	if _dmc_e_active:
		effective_direction = _dmc_bull_drive(input_direction, delta)
	elif _paladin_movement_locked or _menu_input_locked or _talon_dashing or _matthew_q_dashing or _evo_dash_lock or (is_buyucu_channeling and not BUYUCU_METEOR_CAN_MOVE) or is_buyucu_airborne() or _buyucu_nova_focus_timer > 0.0 or is_chat_typing \
			or _korsan_leaping or is_golem_transforming() or _shaman_golem_jumping or _melek_ascending() or is_stunned or _matthew_daze_left > 0.0 or (_cast_root_left > 0.0 and not _cadi_broom_active) or _pembe_r_active or _pembe_charging or _oakley_holding:
		velocity = Vector2.ZERO
		effective_direction = Vector2.ZERO
		_ice_vel = Vector2.ZERO
		_ice_active = false
	else:
		velocity = _apply_ice_slide(input_direction * get_effective_move_speed(), delta)

	_pembe_steer(input_direction, delta)
	var cadi_passenger: bool = _cadi_passenger_follow(input_direction, delta)
	if cadi_passenger:
		velocity = Vector2.ZERO
		_knockback_velocity = Vector2.ZERO
		effective_direction = Vector2.ZERO
	else:
		velocity += _knockback_velocity
		var kb_used: Vector2 = _knockback_velocity
		_knockback_velocity = _knockback_velocity.move_toward(Vector2.ZERO, KNOCKBACK_DECAY * delta)

		_block_movement_into_enemies()
		_block_movement_into_blockers()
		_block_movement_into_players()
		_block_movement_into_terrain()
		if _ice_active:
			_ice_vel = velocity - kb_used
		move_and_slide()
		if _dmc_e_active:
			_dmc_bull_moved(bull_from, delta)
		if effective_direction.length() > 0.1 and wall_detour_dir() != Vector2.ZERO:
			effective_direction = wall_detour_dir()
	_clamp_to_map_bounds()

	_update_walk_sound(effective_direction.length() > 0.1 and not _melek_gliding, delta)

	_update_facing(effective_direction)
	_pembe_face_aim()
	_process_mining(delta)
	_update_animation(effective_direction.length() > 0.1 and not _paladin_movement_locked)
	_process_regen(_rdelta(delta))
	_process_enemy_burn(delta)
	_process_enemy_bleed(delta)
	_process_enemy_poison(delta)
	_process_skill(_cd_delta(skill_state, delta))
	_process_skill2(_cd_delta(skill2_state, delta))
	_process_item_shield(_rdelta(delta))
	_process_item_passives(delta)
	_process_kalkan_yenileme(_rdelta(delta))
	_process_healer_heal_tick(_rdelta(delta))
	_process_temp_speed_boost(delta)
	_process_shield_regen_tick(_rdelta(delta))
	_process_house_warmth(_rdelta(delta))
	_process_paladin_ulti(delta)
	_process_elara_evasion(delta)
	_update_shield_bubble(delta)
	_process_spray(delta)
	_process_xp_streak(delta)
	_process_character_passive(delta)
	_process_korsan_bombs(delta)
	_process_pet(delta)
	_process_talon_weapon_salvo(delta)
	_process_talon_mirror_form(delta)
	_process_assasin_dash2_charges(_rdelta(delta))
	_process_pembe_q_charges(_rdelta(delta))
	_tick_korsan_leap_charges(_rdelta(delta))
	_process_necro(delta)
	_process_matthew_speed_lines(delta)
	_process_buyucu(delta)
	_process_assasin_step(delta)
	_process_assasin_vanish(delta)
	_process_hadime(delta)
	_process_cadi(delta)
	_process_demirci(delta)
	_process_arashi(delta)
	_process_pixie(delta)
	_process_ninja(delta)
	_process_evo(delta)
	_process_skill3(_cd_delta(skill3_state, delta))
	_process_oakley_bond(delta)
	_process_damage_redirect_range_check(delta)
	_process_paladin_barrier_roster(delta)
	_refresh_local_barrier_link_visual()
	_process_merchant_zone_state()
	_sync_safe_zone_icon()

	_process_pembe_charge(delta)
	_process_oakley_hold(delta)
	if _pet_kind == "dovuscu":
		_dovuscu_arm_from_input()
	if _in_just("mana_shield") and not _skill_keys_blocked() and not _menu_input_locked:
		toggle_mana_shield()
	if UISound.key_hints_enabled and input_override == null and not _skill_keys_blocked():  # tuş ipucu öğrenme sayacı (madde 1121)
		for hint_action: String in ["skill", "skill2", "skill3", "skill4"]:
			if _in_just(hint_action):
				UISound.note_key_hint_use(hint_action)
	if _in_just("skill") and not _skill_keys_blocked() and not is_in_merchant_zone and _skill_slot_unlocked_or_warn("skill"):
		if _pixie_wish_left > 0.0:
			_pixie_pick_wish(PixieMath.WISH_POWER)
		elif _shaman_golem_active:
			_shaman_golem_try_q()
		elif get_skill_character_id() == SHAMAN_BOULDER_ID:
			_shaman_try_boulder()
		elif get_skill_character_id() == 19:
			_necro_try_warriors()

		elif get_skill_character_id() == HadimeMath.Q_SKILL_ID:
			_hadime_toggle_q()
		elif get_skill_character_id() == CadiMath.Q_SKILL_ID:
			_cadi_toggle_q()
		elif get_skill_character_id() == KorsanLeap.SKILL_ID:
			_korsan_try_leap()
		elif get_skill_character_id() == DemirciMath.Q_SKILL_ID and skill_state == "active" and _dmc_q_active:
			if _toggle_close_allowed("skill"):
				_cancel_active_skill_early()
		elif get_skill_character_id() == NinjaMath.Q_SKILL_ID:
			_ninja_press("skill")
		elif get_skill_character_id() == ArashiMath.Q_SKILL_ID and skill_state == "active":
			_ark_press_q()
		elif get_skill_character_id() == 30 and skill_state == "active":
			if _assasin_clone_ready() and _toggle_close_allowed("skill"):
				_assasin_teleport_to_clone()
		elif skill_state == "ready":
			_activate_skill()
	if _in_just("skill2") and not _skill_keys_blocked() and not is_in_merchant_zone and _skill_slot_unlocked_or_warn("skill2"):
		var skill2_id_pressed: int = get_skill2_id()
		if _pixie_wish_left > 0.0:
			_pixie_pick_wish(PixieMath.WISH_HEAL)
		elif _shaman_golem_active:
			_shaman_golem_try_e()
		elif skill2_id_pressed == 17:
			_korsan_try_place_bomb()
		elif skill2_id_pressed == 5:
			_try_assasin_dash2()
		elif skill2_id_pressed == PembeMath.WALL_SKILL_ID:
			_pembe_begin_charge()
		elif skill2_id_pressed == DemirciMath.E_SKILL_ID:
			_dmc_toggle_e()
		elif skill2_id_pressed == ArashiMath.E_SKILL_ID:
			_ark_try_leap()
		elif skill2_id_pressed == NinjaMath.E_SKILL_ID:
			_ninja_press("skill2")
		elif skill2_id_pressed in BUYUCU_VARIATION_SKILL2_IDS:
			_buyucu_try_activate_variation()
		elif skill2_id_pressed == 41 and _vampir_bat_form_active:
			if _toggle_close_allowed("skill2"):
				_vampir_cancel_bat_form()
		elif skill2_state == "ready" and skill2_id_pressed != 0:
			_activate_skill2()
	if _in_just("skill3") and not _skill_keys_blocked() and not is_in_merchant_zone and get_skill3_id() != 0 and _skill_slot_unlocked_or_warn("skill3"):
		var skill3_id_pressed: int = get_skill3_id()
		if skill3_id_pressed in BUYUCU_VARIATION_SKILL2_IDS:
			_buyucu_try_activate_variation_r()
		elif skill3_id_pressed == CadiMath.R_SKILL_ID:
			_cadi_try_throw()
		elif skill3_id_pressed == PixieMath.R_SKILL_ID:
			_pixie_toggle_wish()
		elif skill3_id_pressed == NinjaMath.R_SKILL_ID:
			_ninja_press("skill3")
		elif skill3_state == "ready" and skill3_id_pressed != 0:
			_activate_skill3()
		elif skill3_state == "active" and skill3_id_pressed == 11:
			if _toggle_close_allowed("skill3"):
				_cancel_paladin_ulti_early()
		elif skill3_state == "active" and skill3_id_pressed == MatthewLightning.R_SKILL_ID and matthew_dome_active:
			if _toggle_close_allowed("skill3"):
				_pop_matthew_dome(true)
		elif skill3_state == "active" and skill3_id_pressed == 42 and _vampir_bats_active:
			if _toggle_close_allowed("skill3"):
				_vampir_release_finale()
	if _in_just("skill4") and not _skill_keys_blocked() and not is_in_merchant_zone:
		_try_spirit_skill()


func get_skill_slot_unlock_level(slot: String) -> int:
	return Characters.skill_unlock_level(GameManager.selected_char_id, slot)


func is_skill_slot_unlocked(slot: String) -> bool:
	return level >= get_skill_slot_unlock_level(slot)


var _skill_lock_warn_until: float = 0.0

const TOGGLE_CLOSE_GUARD_MSEC := 1000
var _toggle_opened_msec: Dictionary = {}


func _toggle_mark_opened(slot: String) -> void:
	_toggle_opened_msec[slot] = Time.get_ticks_msec()


func _toggle_close_allowed(slot: String) -> bool:
	return Time.get_ticks_msec() - int(_toggle_opened_msec.get(slot, -1000000)) >= TOGGLE_CLOSE_GUARD_MSEC


const WARD_SUPPORT_Q: Array[int] = [1, 3, 30, 45]
const WARD_SUPPORT_E: Array[int] = [12, 26, 29, 52]
const WARD_SUPPORT_R: Array[int] = [11, 32, 39]


func ward_allows(slot: String) -> bool:
	if not HouseSiege.sheltered(self):
		return true
	match slot:
		"skill":
			return not _shaman_golem_active and (get_skill_character_id() in WARD_SUPPORT_Q or _hadime_q_active or _cadi_q_active)
		"skill2":
			var id2: int = get_skill2_id()
			return not _shaman_golem_active and (id2 in WARD_SUPPORT_E or (id2 == 10 and GameManager.selected_char_id != 2) or (id2 == 41 and _vampir_bat_form_active))
		"skill3":
			return get_skill3_id() in WARD_SUPPORT_R
		"spirit":
			return get_spirit_id() != SpiritualSkillsScript.ADC
	return true


func _ward_warn() -> void:
	var now_s: float = Time.get_ticks_msec() / 1000.0
	if now_s >= _skill_lock_warn_until:
		_skill_lock_warn_until = now_s + 1.0
		_spawn_floating_text("KALKANDA SALDIRILAMAZ", Color(0.4, 0.7, 1.0))


func is_skill_slot_sealed(slot: String) -> bool:
	return _ark_r_active and (slot == "skill" or slot == "skill2")


func _sealed_warn() -> void:
	var now_s: float = Time.get_ticks_msec() / 1000.0
	if now_s >= _skill_lock_warn_until:
		_skill_lock_warn_until = now_s + 1.0
		_spawn_floating_text("HORTUMDA KULLANILAMAZ", Color(0.4, 0.7, 1.0))


func _skill_slot_unlocked_or_warn(slot: String) -> bool:
	if is_skill_slot_unlocked(slot):
		if not ward_allows(slot):
			_ward_warn()
			return false
		if is_skill_slot_sealed(slot):
			_sealed_warn()
			return false
		return true
	var now_s: float = Time.get_ticks_msec() / 1000.0
	if now_s >= _skill_lock_warn_until:
		_skill_lock_warn_until = now_s + 1.0
		_spawn_floating_text(Loc.t("SEVİYE %d'DE AÇILIR") % get_skill_slot_unlock_level(slot), Color(1.0, 0.75, 0.4))
	return false


const PLAYER_BODY_RADIUS := 11.4

var _knockback_velocity: Vector2 = Vector2.ZERO
const KNOCKBACK_DECAY := 800.0


func apply_knockback_force(dir: Vector2, force: float) -> void:
	if force <= 0.0 or in_limbo or _ghost_cover_timer > 0.0 or _dmc_cc_immune():
		return
	var d: Vector2 = dir.normalized() if dir.length() > 0.001 else Vector2.RIGHT
	_knockback_velocity += d * force
	if _knockback_velocity.length() > 400.0:
		_knockback_velocity = _knockback_velocity.normalized() * 400.0


const MinotaurMathScript: GDScript = preload("res://scripts/minotaur_math.gd")
const BOSS_FLING_MAX_SPEED := 560.0
const BOSS_FLING_WINDOW_MSEC := 600
var _minotaur_hit_msec: int = -100000


func apply_boss_fling(dir: Vector2, distance: float) -> void:
	if is_dead or distance <= 0.0 or dir.length() < 0.001 or _dmc_cc_immune():
		return
	if Time.get_ticks_msec() - _minotaur_hit_msec > BOSS_FLING_WINDOW_MSEC:
		return
	_minotaur_hit_msec = -100000
	if not creature_cc_ready("hard"):
		return
	creature_cc_mark("hard")
	var d: Vector2 = dir.normalized()
	var allowed: float = MinotaurMathScript.clip_fling_distance(global_position, d, distance,
			func(p: Vector2) -> bool: return GameManager.is_position_blocked_by_walls(p))
	if allowed < 6.0:
		apply_stun(MinotaurMathScript.FLING_STUN_TIME)
		return
	_knockback_velocity = d * minf(MinotaurMathScript.fling_speed(allowed, KNOCKBACK_DECAY), BOSS_FLING_MAX_SPEED)
	_cc_flung = true
	apply_stun(MinotaurMathScript.FLING_STUN_TIME)


const CC_HURT_MIN_SPEED := 40.0
var is_stunned: bool = false
var _stun_left: float = 0.0
var _cc_flung: bool = false


func apply_stun(duration: float) -> void:
	if is_dead or is_downed or duration <= 0.0 or in_limbo or _ghost_cover_timer > 0.0:
		return
	if _pembe_r_active or _dmc_cc_immune():
		return
	_stun_left = maxf(_stun_left, duration)
	is_stunned = true


const MOVE_SLOW_MAX := 0.6
var _move_slow_pct: float = 0.0
var _move_slow_left: float = 0.0


func apply_move_slow(pct: float, duration: float) -> void:
	if is_dead or is_downed or duration <= 0.0 or pct <= 0.0 or in_limbo or _ghost_cover_timer > 0.0 or _dmc_cc_immune():
		return
	_move_slow_pct = maxf(_move_slow_pct if _move_slow_left > 0.0 else 0.0, minf(pct, MOVE_SLOW_MAX))
	_move_slow_left = maxf(_move_slow_left, duration)


func _move_slow_mult() -> float:
	return 1.0 - _move_slow_pct if _move_slow_left > 0.0 else 1.0


func _process_move_slow(delta: float) -> void:
	if _move_slow_left <= 0.0:
		return
	_move_slow_left -= delta
	if _move_slow_left <= 0.0 or is_dead or is_downed:
		_move_slow_left = 0.0
		_move_slow_pct = 0.0


const CREATURE_CC_IMMUNE_TIME := 4.0
var _creature_hard_immune: float = 0.0
var _creature_slow_immune: float = 0.0


func creature_cc_ready(kind: String) -> bool:
	return (_creature_hard_immune if kind == "hard" else _creature_slow_immune) <= 0.0


func creature_cc_mark(kind: String) -> void:
	if kind == "hard":
		_creature_hard_immune = CREATURE_CC_IMMUNE_TIME
	_creature_slow_immune = CREATURE_CC_IMMUNE_TIME


func _creature_stun(duration: float, petrify: bool = false) -> void:
	if not creature_cc_ready("hard"):
		return
	if petrify:
		apply_petrify(duration)
	else:
		apply_stun(duration)
	if is_stunned:
		creature_cc_mark("hard")


func _creature_slow(pct: float, duration: float, stone: bool = false) -> void:
	if not creature_cc_ready("slow"):
		return
	if stone:
		apply_stone_slow(pct, duration)
	else:
		apply_move_slow(pct, duration)
	if _move_slow_left > 0.0:
		creature_cc_mark("slow")


func _process_creature_cc_immunity(delta: float) -> void:
	if is_stunned or _cc_flung:
		return
	_creature_hard_immune = maxf(0.0, _creature_hard_immune - delta)
	if _move_slow_left <= 0.0:
		_creature_slow_immune = maxf(0.0, _creature_slow_immune - delta)


func _process_stun(delta: float) -> void:
	if _cc_flung and _knockback_velocity.length() < CC_HURT_MIN_SPEED:
		_cc_flung = false
	if _stone_slow_left > 0.0:
		_stone_slow_left = maxf(0.0, _stone_slow_left - delta)
	if _petrify_left > 0.0:
		_petrify_left = maxf(0.0, _petrify_left - delta)
		if _petrify_left <= 0.0 or not is_stunned or is_dead or is_downed:
			_petrify_left = 0.0
			if is_instance_valid(anim):
				anim.speed_scale = 1.0
	if not is_stunned:
		return
	if is_dead or is_downed:
		_stun_left = 0.0
		is_stunned = false
		return
	if _cc_flung:
		return
	_stun_left -= delta
	if _stun_left <= 0.0:
		_stun_left = 0.0
		is_stunned = false


func _play_cc_anim() -> bool:
	if not (_cc_flung or is_stunned) or _vampir_bat_form_active or _shaman_golem_active or _golem_unform_left > 0.0 or not is_instance_valid(anim) or anim.sprite_frames == null:
		return false
	if _petrify_left > 0.0 and not _cc_flung:
		var stone: String = CharAnim.pick(anim.sprite_frames, ["idle_" + facing])
		if stone != "":
			if String(anim.animation) != stone:
				anim.play(stone)
				anim.frame = 0
			anim.speed_scale = 0.0
			return true
	var clip: String = CharAnim.pick(anim.sprite_frames, ["hurt_" + facing]) if _cc_flung \
			else CharAnim.pick(anim.sprite_frames, ["downed_" + facing, "hurt_" + facing])
	if clip == "":
		return false
	if String(anim.animation) != clip:
		anim.play(clip)
	anim.speed_scale = 1.0
	return true


const PLAYER_PUSH_ENEMY_RATIO := 0.55
const STUCK_ESCAPE_PUSH_FORCE := 220.0

func _block_movement_into_blockers() -> void:
	if velocity.length() < 0.1:
		return
	if _cadi_broom_active and has_evo("cadi_e1"):
		return
	for b: Node in get_tree().get_nodes_in_group("move_blockers"):
		if not (b is Node2D) or not is_instance_valid(b) or not b.has_method("block_center"):
			continue
		var c: Vector2 = b.call("block_center")
		var r: float = float(b.get("block_radius")) + PLAYER_BODY_RADIUS
		var feet: Vector2 = global_position + Vector2(0.0, 12.75)
		var to_b: Vector2 = c - feet
		var dist: float = to_b.length()
		if dist <= 0.001 or dist >= r:
			continue
		var into_dir: Vector2 = to_b / dist
		var approach: float = velocity.dot(into_dir)
		if approach > 0.0:
			velocity -= into_dir * approach


func _block_movement_into_enemies() -> void:
	if is_invisible or _ghost_cover_timer > 0.0 or _assasin_vanish_timer > 0.0:
		return
	if _vampir_bat_form_active:
		return
	if _elara_evasion_timer > 0.0:
		return
	if _hadime_q_active or _dmc_e_active or _ark_r_active:
		return
	if has_passive("ninjanin_el_kitabi"):
		return
	if assasin_passes_bodies():
		return
	if velocity.length() < 0.1:
		return
	var still_overlapping: Array = []
	var block_reach: float = (EnemyQueryScript.BODY_PAD + PLAYER_BODY_RADIUS) * GameManager.BODY_BLOCK_SCALE + 1.0
	for e in EnemyQueryScript.candidates(get_tree(), global_position, block_reach):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if e.get("no_body_block") == true:
			continue
		var enemy_radius: float = e._body_radius if "_body_radius" in e else 20.0
		var required_sep: float = (enemy_radius + PLAYER_BODY_RADIUS) * GameManager.BODY_BLOCK_SCALE
		var hard_radius: float = float(e.get("hard_block_radius")) if "hard_block_radius" in e else 0.0
		if hard_radius > 0.0:
			required_sep = maxf(required_sep, hard_radius + PLAYER_BODY_RADIUS)
		var to_enemy: Vector2 = e.global_position - global_position
		var dist: float = to_enemy.length()
		if dist <= 0.001 or dist >= required_sep:
			continue
		var into_dir: Vector2 = to_enemy / dist
		var approach_speed: float = velocity.dot(into_dir)
		if approach_speed > 0.0:
			velocity -= into_dir * approach_speed
			if hard_radius <= 0.0 and e.has_method("apply_knockback_force"):
				e.apply_knockback_force(into_dir, approach_speed * PLAYER_PUSH_ENEMY_RATIO)
		if hard_radius <= 0.0:
			still_overlapping.append([e, into_dir])
	for entry in still_overlapping:
		var stuck_enemy: Node = entry[0]
		if stuck_enemy.has_method("apply_knockback_force"):
			stuck_enemy.apply_knockback_force(entry[1], STUCK_ESCAPE_PUSH_FORCE)


func _block_movement_into_players() -> void:
	if not NetworkManager.net_active(self) or velocity.length() < 0.1:
		return
	if _hadime_q_active:
		return
	if assasin_passes_bodies():
		return
	if _cadi_broom_active:
		return
	var required_sep: float = (PLAYER_BODY_RADIUS * 2.0) * GameManager.BODY_BLOCK_SCALE
	for rp in get_tree().get_nodes_in_group("remote_players"):
		if not is_instance_valid(rp) or rp.get("is_dead") == true:
			continue
		var to_other: Vector2 = rp.global_position - global_position
		var dist: float = to_other.length()
		if dist <= 0.001 or dist >= required_sep:
			continue
		var into_dir: Vector2 = to_other / dist
		var approach_speed: float = velocity.dot(into_dir)
		if approach_speed > 0.0:
			velocity -= into_dir * approach_speed


func passes_walls() -> bool:
	if in_dungeon != "":
		return false
	return (_vampir_bat_form_active and has_evo("vampir_e2")) or (_cadi_broom_active and has_evo("cadi_e1"))


func _block_movement_into_terrain() -> void:
	if velocity.length() < 0.1 or passes_walls():
		_wall_detour.clear()
		return
	if GameManager.is_position_blocked_by_walls(global_position):
		_wall_detour.clear()
		return
	var occ: Node = get_tree().get_first_node_in_group("depth_occluders")
	_block_movement_into_deck(occ)
	if _knockback_velocity.length_squared() < 4.0 and not _dmc_e_active:
		velocity = WallSlideScript.resolve_detour(global_position, velocity, GameManager.is_position_blocked_by_walls, _wall_detour)
	else:
		_wall_detour.clear()
		velocity = WallSlideScript.resolve(global_position, velocity, GameManager.is_position_blocked_by_walls)
	_block_movement_into_deck(occ)


func _block_movement_into_deck(occ: Node) -> void:
	if occ == null or not occ.has_method("deck_blocks"):
		return
	var feet: Vector2 = global_position + Vector2(0.0, DepthOccludersFeet.FEET_OFFSET)
	if velocity.x != 0.0 and occ.deck_blocks(self, feet + Vector2(sign(velocity.x) * DepthOccludersFeet.DECK_PROBE, 0.0)):
		velocity.x = 0.0
	if velocity.y != 0.0 and occ.deck_blocks(self, feet + Vector2(0.0, sign(velocity.y) * DepthOccludersFeet.DECK_PROBE)):
		velocity.y = 0.0


var _wall_detour: Dictionary = {}
var _ice_vel: Vector2 = Vector2.ZERO
var _ice_active: bool = false


func _apply_ice_slide(target: Vector2, delta: float) -> Vector2:
	if passes_walls() or _hadime_ghost_active or _cadi_broom_active or cadi_ride_host_peer != 0 \
			or not GameManager.is_position_on_ice(global_position + Vector2(0.0, DepthOccludersFeet.FEET_OFFSET)):
		_ice_vel = target
		_ice_active = false
		return target
	_ice_active = true
	_ice_vel = IceSlideMath.step(_ice_vel, target, delta, get_effective_move_speed())
	return _ice_vel


func wall_detour_dir() -> Vector2:
	return _wall_detour.get("side", Vector2.ZERO)


func _process_item_shield(delta: float) -> void:
	_shield_regenerating = false

	if item_shield_ability_slow_timer > 0.0:
		item_shield_ability_slow_timer = max(0.0, item_shield_ability_slow_timer - delta)

	if item_shield_max <= 0:
		return

	var base_regen_rate: float = _shield_passive_regen_rate()

	_shield_combat_timer = maxf(0.0, _shield_combat_timer - delta)
	if item_shield_regen_delay > 0:
		item_shield_regen_delay -= delta
		return

	if item_shield_hp < item_shield_max:
		_shield_regen_tick_pending += base_regen_rate * _shield_regen_live_mult() * delta
		_shield_regenerating = delta > 0.0


func _process_shield_regen_tick(delta: float) -> void:
	_shield_regen_tick_timer += delta
	if _shield_regen_tick_timer < SHIELD_REGEN_TICK_INTERVAL:
		return
	_shield_regen_tick_timer = 0.0
	if _shield_regen_tick_pending <= 0.0:
		return
	var applied: float = min(_shield_regen_tick_pending, item_shield_max - item_shield_hp)
	_shield_regen_tick_pending = 0.0
	if applied > 0.0:
		item_shield_hp = min(item_shield_max, item_shield_hp + applied)
		item_shield_changed.emit(item_shield_hp, item_shield_max)
		_kalkan_bagi_mirror(applied)


var _house_warmth_t: float = 0.0


func _process_house_warmth(delta: float) -> void:
	if not is_indoors or is_downed or is_dead \
			or not HouseWarmth.near_fire(get_tree(), global_position + Vector2(0.0, DepthOccludersFeet.FEET_OFFSET)):
		_house_warmth_t = 0.0
		return
	_house_warmth_t += delta
	if _house_warmth_t < HouseWarmth.TICK:
		return
	_house_warmth_t -= HouseWarmth.TICK
	var hp: float = minf(max_health * HouseWarmth.HEAL_PERCENT_PER_SEC * HouseWarmth.TICK, max_health - health)
	if hp > 0.0:
		heal(hp, false, &"ev_atesi")
	var shield: float = minf(item_shield_max * HouseWarmth.SHIELD_PERCENT_PER_SEC * HouseWarmth.TICK, item_shield_max - item_shield_hp)
	if shield > 0.0:
		show_received_shield_number(shield)
		heal_shield(shield, false, false, &"ev_atesi")


func _process_item_passives(delta: float) -> void:
	if item_move_dodge_base > 0.0:
		var input_direction := _in_move()
		item_move_dodge_active = item_move_dodge_base if input_direction.length() > 0.1 else 0.0

	if item_vitamin_regen_timer > 0.0:
		item_vitamin_regen_timer = max(0.0, item_vitamin_regen_timer - _rdelta(delta))
	_process_new_item_passives(delta)


const KALKAN_YENILEME_PERCENT_PER_SEC := 0.05
const KALKAN_YENILEME_MAX_PERCENT_PER_SEC := 0.05

const OAKLEY_E_TICK_PERCENT := 0.01
const OAKLEY_E_TICK_ATTACK_RATIO := 0.6
const MELEK_E_TICK_ATTACK_RATIO := 0.24
const OAKLEY_E_RANGE := 300.0
const OAKLEY_E_TICK_INTERVAL := 1.0
var _oakley_e_tick_timer: float = 0.0
var _oakley_e_ally_target: Node2D = null

func _process_kalkan_yenileme(delta: float) -> void:
	if not is_kalkan_yenileme_active:
		return
	if GameManager.selected_char_id == 2 or GameManager.selected_char_id == 10:
		_process_healer_shield_tick(delta)
		return
	if item_shield_max <= 0:
		return
	var ability_slow_mult: float = ABILITY_SLOW_MULT if item_shield_ability_slow_timer > 0.0 else 1.0
	var missing_shield: float = item_shield_max - item_shield_hp
	var evo_regen_mult: float = EVO_SOVALYE_Q_REGEN_MULT if has_evo("sovalye_q3") else 1.0
	var regen_amount: float = (missing_shield * KALKAN_YENILEME_PERCENT_PER_SEC + item_shield_max * KALKAN_YENILEME_MAX_PERCENT_PER_SEC) 			* delta * ability_slow_mult * evo_regen_mult * heal_power_mult()
	regen_amount = minf(regen_amount, missing_shield)
	if item_shield_hp < item_shield_max and delta > 0.0:
		_shield_regen_tick_pending += regen_amount
		_shield_regenerating = true
		BalanceLogScript.on_gain("s:sovalye_kiskirtma", 0.0, regen_amount)


func _process_healer_shield_tick(delta: float) -> void:
	var ability_slow_mult: float = ABILITY_SLOW_MULT if item_shield_ability_slow_timer > 0.0 else 1.0
	_oakley_e_tick_timer -= delta
	if _oakley_e_tick_timer > 0.0:
		return
	_oakley_e_tick_timer += OAKLEY_E_TICK_INTERVAL

	var attack_ratio: float = MELEK_E_TICK_ATTACK_RATIO if GameManager.selected_char_id == 10 else OAKLEY_E_TICK_ATTACK_RATIO
	var attack_power_bonus: float = damage_bonus * attack_ratio * ability_slow_mult
	var ally_in_range: bool = _melek_bond_holds(_oakley_e_ally_target, OAKLEY_E_RANGE, "melek_e4") \
			and "item_shield_max" in _oakley_e_ally_target and "item_shield_hp" in _oakley_e_ally_target
	var ally_gets_shield: bool = ally_in_range and float(_oakley_e_ally_target.item_shield_max) > 0.0 \
			and float(_oakley_e_ally_target.item_shield_hp) < float(_oakley_e_ally_target.item_shield_max)
	var self_amount_mult: float = _melek_self_amount_mult(ally_gets_shield)
	var evo_shield_mult: float = EVO_MELEK_SHIELD_MULT if has_evo("melek_e3") else 1.0

	if item_shield_max > 0.0 and item_shield_hp < item_shield_max:
		var self_tick: float = _apply_ability_crit(((item_shield_max * OAKLEY_E_TICK_PERCENT * ability_slow_mult) + attack_power_bonus) * self_amount_mult * evo_shield_mult, _roll_ability_crit()) * heal_power_mult()
		if self_tick > 0.0:
			_shield_regen_tick_pending += self_tick
			_shield_regenerating = true
			BalanceLogScript.on_gain("s:melek_kalkan", 0.0, minf(self_tick, item_shield_max - item_shield_hp))

	_melek_refresh_e_buffs(ally_in_range)
	if ally_in_range:
		var ally_shield_max: float = _oakley_e_ally_target.item_shield_max
		var ally_shield_hp: float = _oakley_e_ally_target.item_shield_hp
		if ally_shield_max > 0.0 and ally_shield_hp < ally_shield_max:
			var ally_tick: float = _apply_ability_crit(((ally_shield_max * OAKLEY_E_TICK_PERCENT * ability_slow_mult) + attack_power_bonus) * evo_shield_mult, _roll_ability_crit())
			if ally_tick > 0.0:
				_apply_shield_heal_to_ally(_oakley_e_ally_target, ally_tick, &"s:melek_kalkan")
				_spawn_wave_beam_to_ally(_oakley_e_ally_target, "shield")
	if ally_in_range and not _melek_shield_ally_aura_on:
		_set_ally_aura(_oakley_e_ally_target, "shield", true)
		_melek_shield_ally_aura_on = true
	elif not ally_in_range and _melek_shield_ally_aura_on:
		_set_ally_aura(_oakley_e_ally_target, "shield", false)
		_melek_shield_ally_aura_on = false


const MELEK_FEAR_RADIUS := MelekHolyScript.RADIUS
const MELEK_FEAR_DURATION := 5.0
const MELEK_R_ASCEND_TIME := MelekAscendScript.LIFE
const MELEK_R_PUSH_DISTANCE := 140.0
const MELEK_R_BOSS_PUSH_DISTANCE := 400.0
const MELEK_R_BOSS_SLOW := 0.80
const MELEK_R_HEAL_SHIELD_RATIO := 1.0

func _melek_ascending() -> bool:
	return skill3_state == "active" and get_skill3_id() == 32


func _skill_melek_fear() -> void:
	var center: Vector2 = global_position
	for e in Enemy.get_enemies_near(get_tree(), center, MELEK_FEAR_RADIUS):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if center.distance_to(e.global_position) > MELEK_FEAR_RADIUS:
			continue
		var dir: Vector2 = e.global_position - center
		if dir.length() < 1.0:
			dir = Vector2.from_angle(randf() * TAU)
		if e.get("is_boss") == true:
			if e.has_method("apply_skill_push"):
				e.apply_skill_push(dir, MELEK_R_BOSS_PUSH_DISTANCE, true)
			if e.has_method("apply_slow"):
				BalanceLogScript.on_cc("s:melek_korku", "slow", e, MELEK_FEAR_DURATION)
				e.apply_slow(MELEK_R_BOSS_SLOW, MELEK_FEAR_DURATION, true)
		else:
			if e.has_method("apply_skill_push"):
				e.apply_skill_push(dir, MELEK_R_PUSH_DISTANCE, true)
			if e.has_method("apply_fear"):
				BalanceLogScript.on_cc("s:melek_korku", "fear", e, MELEK_FEAR_DURATION)
				e.apply_fear(center, MELEK_FEAR_DURATION)
	var is_crit: bool = _roll_ability_crit()
	var amount: float = _apply_ability_crit(damage_bonus * MELEK_R_HEAL_SHIELD_RATIO, is_crit)
	heal(amount, true, &"s:melek_korku")
	heal_shield(amount, true, true, &"s:melek_korku")
	for ally in get_tree().get_nodes_in_group("player_ally"):
		if ally == self or not is_instance_valid(ally) or _ally_is_down(ally) or not (ally is Node2D):
			continue
		if center.distance_to((ally as Node2D).global_position) > MELEK_FEAR_RADIUS:
			continue
		_apply_heal_to_ally(ally as Node2D, amount, &"s:melek_korku")
		_apply_shield_heal_to_ally(ally as Node2D, amount, &"s:melek_korku")
		_set_ally_aura(ally as Node2D, "holy", true)
	for npc: Node in get_tree().get_nodes_in_group(&"healable_npc"):
		if center.distance_to((npc as Node2D).global_position) <= MELEK_FEAR_RADIUS:
			_apply_heal_to_ally(npc as Node2D, amount, &"s:melek_korku")
	if has_evo("melek_rf"):
		_evo_reset_cooldown("skill")
		_evo_reset_cooldown("skill2")
		_play_and_broadcast_skill_fx(FxEvoCooldownResetScene)
	_play_and_broadcast_skill_fx(FxMelekHolyScene)
	_play_and_broadcast_skill_fx(FxMelekAscendScene)
	_play_skill_sfx("melek_ulti")


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_action("mana_shield") and not _skill_keys_blocked() and not _menu_input_locked:
		get_viewport().set_input_as_handled()


func toggle_mana_shield() -> void:
	if not ShieldEnchantDefs.can_toggle():
		return
	if mana_shield_on and not _toggle_close_allowed("mana"):
		return
	if mana_shield_on and _last_stand_timer > 0.0:
		return
	set_mana_shield(not mana_shield_on)


func set_mana_shield(on: bool) -> void:
	if on == mana_shield_on or (on and (item_shield_max <= 0.0 or ShieldEnchantDefs.owned_type() == "")):
		return
	mana_shield_on = on
	if overhead_bar != null:
		overhead_bar.set_mana_guard(on)
	if on:
		_toggle_mark_opened("mana")
	_mana_show_timer = ShieldVisualScript.MANA_SHOW_TIME if on else 0.0
	if shield_visual == null:
		return
	if on:
		_bubble_active = true
		shield_visual.set_shield_type(_owned_shield_type_key())
		shield_visual.open_mana()
	elif not is_shielded:
		_bubble_active = false
		_damage_flash_timer = 0.0
		if mana_fx:
			mana_fx.hide_all()
		shield_visual.close()


func _hide_combat_visuals_while_dead() -> void:
	_bubble_active = false
	if shield_visual and shield_visual.visible and shield_visual.has_method("_hide_now"):
		shield_visual.call("_kill_fade_tween")
		shield_visual.call("_hide_now")
	_damage_flash_timer = 0.0
	_mana_show_timer = 0.0
	if mana_fx:
		mana_fx.suppress()
	if paladin_zone_active and skill3_state == "active":
		_cancel_active_skill3_early()
	if paladin_guard_active:
		paladin_guard_active = false
		_sovalye_e_ap_revert()
		_refresh_paladin_guard_visual()


func _update_shield_refill_armed() -> void:
	if item_shield_max <= 0.0 or item_shield_hp >= item_shield_max:
		_shield_refill_armed = false
	elif item_shield_hp < item_shield_max * SHIELD_REFILL_FX_BELOW:
		_shield_refill_armed = true


func _update_shield_bubble(delta: float) -> void:
	if _damage_flash_timer > 0.0:
		_damage_flash_timer = max(0.0, _damage_flash_timer - delta)
	_shaman_link_timer = maxf(0.0, _shaman_link_timer - delta)
	var shaman_linked: bool = _shaman_link_timer > 0.0

	var owned_type: String = _owned_shield_type_key()
	if shield_visual and shield_visual.has_method("set_shield_type"):
		shield_visual.set_shield_type(owned_type)
	if mana_fx:
		mana_fx.set_shield_type(owned_type)

	var is_combat_shield: bool = owned_type == "shield_savas"
	var bond_bubble: bool = _melek_bond_holds_bubble()
	_mana_show_timer = maxf(0.0, _mana_show_timer - delta)
	_update_shield_refill_armed()
	var regen_show: bool = mana_shield_on and _shield_regenerating and _shield_refill_armed and not is_combat_shield
	bond_bubble = mana_shield_on and bond_bubble
	shaman_linked = mana_shield_on and shaman_linked
	var mana_show: bool = mana_shield_on and (_damage_flash_timer > 0.0 or _mana_show_timer > 0.0)
	var should_show: bool = is_shielded or mana_show or regen_show or bond_bubble or shaman_linked
	var shield_skill_just_ended: bool = _shield_active_prev_frame and not is_shielded

	if should_show and not _bubble_active:
		_bubble_active = true
		if shield_visual:
			if is_shielded or regen_show or bond_bubble or shaman_linked:
				shield_visual.appear()
			else:
				shield_visual.show_instant()
	elif not should_show and _bubble_active:
		_bubble_active = false
		if shield_visual:
			var truly_broke: bool = shield_skill_just_ended or (item_shield_max > 0 and item_shield_hp <= 0.0)
			if truly_broke:
				shield_visual.dismiss()
			else:
				shield_visual.hide_instant()

	_shield_active_prev_frame = is_shielded


func _process_spray(delta: float) -> void:
	if GameManager.spray_level <= 0:
		return
	spray_timer += delta
	if spray_timer >= 10.0:
		spray_timer = 0.0
		_do_repel()


func _do_repel() -> void:
	var radius: float = 150.0 + GameManager.spray_level * 10.0
	var push: float = 70.0 + GameManager.spray_level * 6.0
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e):
			continue
		var d: float = global_position.distance_to(e.global_position)
		if d < radius and d > 0.1:
			var dir: Vector2 = (e.global_position - global_position).normalized()
			if e.has_method("apply_knockback_force"):
				e.apply_knockback_force(dir, push)
			else:
				e.global_position += dir * push
	_spawn_ring(Color(0.55, 0.85, 1.0))


const PetScene := preload("res://scenes/player_pet.tscn")
var _matthew_pet: Node2D = null
var _matthew_pet_instance_id: String = ""

var _matthew_pet_alive: bool = false
var _matthew_respawn_timer: float = 0.0
const MATTHEW_RESPAWN_DELAY := 30.0

const MELEK_PASSIVE_RANGE := 300.0
const MELEK_PASSIVE_ATTACK_POWER_PERCENT := 0.02
const MELEK_PASSIVE_TICK_INTERVAL := 1.0
var _melek_passive_tick_timer: float = 0.0

const TALON_PASSIVE_MAX_STACKS := 5
const TALON_PASSIVE_ATK_PER_STACK := 0.05
const TALON_PASSIVE_DMG_REDUCTION_PER_STACK := 0.04
const TALON_PASSIVE_GRACE_DURATION := 6.0
const TALON_PASSIVE_DECAY_INTERVAL := 2.0
var _talon_passive_stacks: int = 0
var _talon_passive_grace_timer: float = 0.0
var _talon_passive_decay_timer: float = 0.0


func _process_character_passive(delta: float) -> void:
	if is_safe_zone_frozen():
		_quiet_passives_in_safe_zone()
		return
	if GameManager.selected_char_id == 2:
		_process_oakley_passive(delta)
		return
	if GameManager.selected_char_id == 3:
		_passive_matthew(delta)
		return
	if GameManager.selected_char_id == 1:
		_passive_talon(delta)
		return
	match get_skill_character_id():
		1: _passive_melek(delta)
		7: _passive_melek(delta)


func _passive_melek(delta: float) -> void:
	_melek_passive_tick_timer += delta
	if _melek_passive_tick_timer < MELEK_PASSIVE_TICK_INTERVAL:
		return
	_melek_passive_tick_timer -= MELEK_PASSIVE_TICK_INTERVAL

	var passive_heal: float = damage_bonus * MELEK_PASSIVE_ATTACK_POWER_PERCENT
	_melek_sparkle_count += 1
	var sparkle: bool = _melek_sparkle_count % MELEK_SPARKLE_EVERY_TICKS == 0
	var sparkle_peers: Array = []
	if sparkle:
		_spawn_melek_sparkle(self)
		sparkle_peers.append(multiplayer.get_unique_id() if NetworkManager.net_active(self) else 1)
	heal_shield(passive_heal, true, true, &"s:melek_pasif")

	for ally: Node in get_tree().get_nodes_in_group("player_ally"):
		if not is_instance_valid(ally) or _ally_is_down(ally):
			continue
		if global_position.distance_to(ally.global_position) > MELEK_PASSIVE_RANGE:
			continue
		if not ally.has_method("heal_shield"):
			continue
		_apply_shield_heal_to_ally(ally as Node2D, passive_heal, &"s:melek_pasif")
		if sparkle and "peer_id" in ally and int(ally.get("peer_id")) > 0:
			_spawn_melek_sparkle(ally as Node2D)
			sparkle_peers.append(int(ally.get("peer_id")))
	if sparkle and NetworkManager.net_active(self) and not sparkle_peers.is_empty():
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "melek_sparkle", global_position, {"peers": sparkle_peers})


const MelekGlide := preload("res://scripts/melek_glide.gd")
var _melek_gliding: bool = false
var _melek_glide_time: float = 0.0
var _melek_land_left: float = 0.0
var _melek_air: float = 0.0


func _melek_glide_blocked() -> bool:
	return is_dead or is_downed or is_stunned or in_limbo or is_chat_typing or _menu_input_locked or _paladin_movement_locked or _cast_root_left > 0.0 \
			or _melek_ascending() or cadi_ride_host_peer != 0 or is_safe_zone_frozen()


func _melek_glide_ally(dir: Vector2) -> Node2D:
	if dir.length() <= 0.1 or _melek_glide_blocked():
		return null
	for ally: Node in get_tree().get_nodes_in_group("player_ally") + get_tree().get_nodes_in_group(&"healable_npc"):
		if ally == self or not (ally is Node2D) or not MelekGlide.needs_help(ally) or not MelekGlide.same_space(self, ally):
			continue
		if MelekGlide.heading_to(global_position, dir, (ally as Node2D).global_position, _melek_gliding):
			return ally as Node2D
	return null


func _update_melek_glide(dir: Vector2, delta: float) -> void:
	if GameManager.selected_char_id != MelekGlide.CHAR_ID:
		return
	_melek_land_left = maxf(0.0, _melek_land_left - delta)
	var on: bool = _melek_glide_ally(dir) != null
	if on == _melek_gliding:
		_melek_glide_time += delta
		return
	_melek_gliding = on
	_melek_glide_time = 0.0
	if on:
		_melek_land_left = 0.0
		BalanceLogScript.on_util("s:melek_pasif", "glide")
	else:
		_melek_land_left = MelekGlide.TAKEOFF_TIME


func _melek_glide_mult() -> float:
	return MelekGlide.SPEED_MULT if _melek_gliding else 1.0


func _process_melek_glide_lift(delta: float) -> void:
	if GameManager.selected_char_id != MelekGlide.CHAR_ID or not is_instance_valid(anim):
		return
	if is_dead or is_downed:
		_melek_gliding = false
		_melek_land_left = 0.0
	_melek_air = MelekGlide.apply_lift(self, anim, cadi_base_offset, _melek_air, cadi_ride_host_peer != 0, delta)


func drop_melek_glide() -> void:
	_melek_gliding = false
	_melek_land_left = 0.0
	_melek_air = 0.0
	if is_instance_valid(anim):
		MelekGlide.place(self, anim, cadi_base_offset, 0.0)


func _play_melek_glide(is_moving: bool) -> bool:
	if GameManager.selected_char_id != MelekGlide.CHAR_ID or is_dead or is_downed or not is_instance_valid(anim) or anim.sprite_frames == null:
		return false
	var current := String(anim.animation)
	if current.begins_with("eat_") and anim.is_playing():
		return false
	var prefix: String = ""
	if _melek_gliding and is_moving:
		prefix = MelekGlide.TAKEOFF_PREFIX if _melek_glide_time < MelekGlide.TAKEOFF_TIME else MelekGlide.GLIDE_PREFIX
	elif _melek_land_left > 0.0 and not (CharAnim.is_action_anim(current) and anim.is_playing()):
		prefix = MelekGlide.LANDING_PREFIX
	if prefix == "" or not anim.sprite_frames.has_animation(prefix + facing):
		return false
	MelekGlide.play(anim, prefix + facing, _melek_glide_time - (MelekGlide.TAKEOFF_TIME if prefix == MelekGlide.GLIDE_PREFIX else 0.0))
	anim.speed_scale = 1.0
	return true


const MELEK_SPARKLE_EVERY_TICKS := 3
const FxMelekSparkleScript := preload("res://scripts/fx_melek_heal_sparkle.gd")
var _melek_sparkle_count: int = 0


func _spawn_melek_sparkle(target: Node2D) -> void:
	if target == null or not is_instance_valid(target):
		return
	var fx: Node2D = FxMelekSparkleScript.new()
	target.add_child(fx)


const OakleyFlowerBond := preload("res://scripts/fx_oakley_flower_bond.gd")
const OAKLEY_FLOWER_AUTO_INTERVAL := 18.0
const OAKLEY_FLOWER_DROP_RADIUS := 70.0
var _oakley_flower_auto_timer: float = OAKLEY_FLOWER_AUTO_INTERVAL
var _oakley_flower_id_counter: int = 0

func _process_oakley_passive(delta: float) -> void:
	_oakley_flower_auto_timer -= delta
	if _oakley_flower_auto_timer > 0.0:
		return
	_oakley_flower_auto_timer = OAKLEY_FLOWER_AUTO_INTERVAL
	_spawn_oakley_flower_auto()


func _spawn_oakley_flower_auto() -> void:
	var drop_pos: Vector2 = oakley_flower_auto_drop_pos(global_position)
	_spawn_oakley_flower_at(drop_pos, global_position)
	_spawn_burst(Color(1.0, 0.7, 0.85))


const OAKLEY_FLOWER_DROP_TRIES := 8
static func oakley_flower_auto_drop_pos(origin: Vector2) -> Vector2:
	for _i in OAKLEY_FLOWER_DROP_TRIES:
		var angle: float = randf() * TAU
		var dist: float = randf_range(0.0, OAKLEY_FLOWER_DROP_RADIUS)
		var p: Vector2 = origin + Vector2(cos(angle), sin(angle)) * dist
		if not GameManager.is_position_blocked_by_walls(p):
			return p
	return origin


func _talon_add_passive_stack() -> void:
	if GameManager.selected_char_id != 1:
		return
	_talon_passive_stacks = min(TALON_PASSIVE_MAX_STACKS, _talon_passive_stacks + 1)
	_talon_passive_grace_timer = TALON_PASSIVE_GRACE_DURATION
	_talon_passive_decay_timer = 0.0
	_talon_recompute_damage_bonus()


func _passive_talon(delta: float) -> void:
	if _talon_passive_stacks <= 0:
		return
	if _talon_passive_grace_timer > 0.0:
		_talon_passive_grace_timer -= delta
		return
	_talon_passive_decay_timer += delta
	if _talon_passive_decay_timer >= TALON_PASSIVE_DECAY_INTERVAL:
		_talon_passive_decay_timer = 0.0
		_talon_passive_stacks -= 1
		_talon_recompute_damage_bonus()


func _talon_recompute_damage_bonus() -> void:
	var mirror_penalty: float = _talon_mirror_copies.size() * TALON_MIRROR_DMG_PENALTY_PER_COPY
	talon_damage_bonus = (_talon_passive_stacks * TALON_PASSIVE_ATK_PER_STACK) - mirror_penalty


func _talon_passive_damage_taken_mult() -> float:
	return 1.0 - (_talon_passive_stacks * TALON_PASSIVE_DMG_REDUCTION_PER_STACK)


var team_boons: Dictionary = {}


func note_team_boon(id: String, times: int, tier: int = CastleWavesScript.BOON_TIER) -> void:
	var had: Array = team_boons.get(id, [0, 0.0])
	team_boons[id] = [int(had[0]) + 1, float(had[1]) + CastleWavesScript.boon_value(id, tier, times)]


func get_status_effects() -> Array:
	var out: Array = []
	for boon_id: String in team_boons:
		var awards: int = int((team_boons[boon_id] as Array)[0])
		out.append({"id": "team_boon_" + boon_id, "kind": "team_boon", "icon_path": "res://assets/ui/stat_icons/%s.png" % boon_id,
			"is_buff": true, "stacks": awards if awards > 1 else 0, "remaining": -1.0, "duration": -1.0, "boon": boon_id, "gain": float((team_boons[boon_id] as Array)[1])})
	if _talon_passive_stacks > 0:
		var remain: float = _talon_passive_grace_timer if _talon_passive_grace_timer > 0.0 else (TALON_PASSIVE_DECAY_INTERVAL - _talon_passive_decay_timer)
		out.append({"id": "talon_stack", "kind": "talon_stack", "icon_path": str(Characters.get_def_raw(1).get("passive_icon", "")), "is_buff": true, "stacks": _talon_passive_stacks, "remaining": remain, "duration": TALON_PASSIVE_DECAY_INTERVAL})
	if _temp_speed_boost_timer > 0.0:
		out.append({"id": "speed_boost", "kind": "speed", "is_buff": true, "stacks": 0, "remaining": _temp_speed_boost_timer, "duration": maxf(_temp_speed_boost_initial_duration, 0.01)})
	if _spirit_invuln_timer > 0.0:
		out.append({"id": "invuln", "kind": "invuln", "is_buff": true, "stacks": 0, "remaining": _spirit_invuln_timer, "duration": SpiritualSkillsScript.CAN_INVULN_TIME})
	if _hucum_timer > 0.0:
		out.append({"id": "hucum", "kind": "hucum", "icon_path": str(SpiritualSkillsScript.get_def(SpiritualSkillsScript.HUCUM).get("icon", "")), "is_buff": true, "stacks": 0,
			"remaining": _hucum_timer, "duration": SpiritualSkillsScript.HUCUM_DURATION})
	for pk in PixieMath.KINDS:
		if _pixie_left[pk] > 0.0:
			out.append({"id": PixieMath.STATUS[pk], "kind": PixieMath.STATUS[pk], "icon_path": PixieMath.ICONS[pk], "is_buff": true, "stacks": 0,
				"remaining": _pixie_left[pk], "duration": _pixie_full[pk]})
	if _pixie_joy_left > 0.0:
		out.append({"id": "pixie_joy", "kind": "pixie_joy", "icon_path": str(Characters.get_def_raw(PixieMath.CHAR_ID).get("passive_icon", "")), "is_buff": true, "stacks": _pixie_joy_allies,
			"remaining": _pixie_joy_left, "duration": PixieMath.PASSIVE_TIME})
	if _slime_buff_timer > 0.0:
		out.append({"id": "slime_buyu", "kind": "slime_buyu", "icon_path": "res://assets/ui/status/slime_buyu.png", "is_buff": true, "stacks": 0,
			"remaining": _slime_buff_timer, "duration": PetCatalog.SLIME_BUFF_TIME})
	if _honey_timer > 0.0:
		out.append({"id": "ari_bal", "kind": "ari_bal", "icon_path": "res://assets/ui/status/ari_bal.png", "is_buff": true, "stacks": 0,
			"remaining": _honey_timer, "duration": PetCatalog.ARI_HONEY_TIME})
	if _ghost_cover_timer > 0.0:
		out.append({"id": "hayalet_ortu", "kind": "hayalet_ortu", "icon_path": "res://assets/ui/status/hayalet_ortu.png", "is_buff": true, "stacks": 0,
			"remaining": _ghost_cover_timer, "duration": PetCatalog.HAYALET_COVER_TIME})
	if assasin_decoy_alive():
		out.append({"id": "golge_ikizi", "kind": "golge_ikizi", "icon_path": str(Characters.get_def_raw(5).get("passive_icon", "")), "is_buff": true, "stacks": 0,
			"remaining": float(_assasin_decoy.get("lifespan")), "duration": AssasinDecoyScript.LIFETIME})
	if _vampir_bat_form_active:
		out.append({"id": "bat_form", "kind": "bat", "icon_path": str(Characters.get_def_raw(13).get("skill2_icon", "")), "is_buff": true, "stacks": 0, "remaining": -1.0, "duration": -1.0})
	if _shaman_golem_active:
		out.append({"id": "golem_form", "kind": "golem", "icon_path": str(Characters.get_def(ShamanGolemMath.CHAR_ID).get("skill3_icon", "")),
			"is_buff": true, "stacks": 0, "remaining": minf(skill3_timer, ShamanGolemMath.DURATION) if skill3_state == "active" else -1.0, "duration": ShamanGolemMath.DURATION})
	if _enemy_burn_timer > 0.0:
		out.append({"id": "enemy_burn", "kind": "burn", "is_buff": false, "stacks": 0, "remaining": _enemy_burn_timer, "duration": ENEMY_BURN_DURATION})
	if _enemy_bleed_timer > 0.0:
		out.append({"id": "enemy_bleed", "kind": "bleed", "is_buff": false, "stacks": 0, "remaining": _enemy_bleed_timer, "duration": ENEMY_BLEED_DURATION})
	if _enemy_poison_timer > 0.0:
		out.append({"id": "enemy_poison", "kind": "poison", "is_buff": false, "stacks": 0, "remaining": _enemy_poison_timer, "duration": ENEMY_POISON_DURATION})
	if _petrify_left > 0.0:
		out.append({"id": "petrify", "kind": "petrify", "is_buff": false, "stacks": 0, "remaining": _petrify_left, "duration": MEDUSA_PETRIFY_TIME})
	if _stone_slow_left > 0.0:
		out.append({"id": "stone_slow", "kind": "stone_slow", "is_buff": false, "stacks": 0, "remaining": _stone_slow_left, "duration": MEDUSA_SLOW_TIME})
	if item_shield_ability_slow_timer > 0.0:
		out.append({"id": "shield_slow", "kind": "shield_slow", "is_buff": false, "stacks": 0, "remaining": item_shield_ability_slow_timer, "duration": ABILITY_SLOW_DURATION})
	if get_spirit_id() == SpiritualSkillsScript.SAVAS_SEVKI and _savas_sevki_stacks > 0:
		out.append({"id": "savas_sevki", "kind": "savas_sevki", "icon_path": str(SpiritualSkillsScript.get_def(SpiritualSkillsScript.SAVAS_SEVKI).get("icon", "")), "is_buff": true, "stacks": _savas_sevki_stacks, "remaining": -1.0, "duration": -1.0})
	if katana_crit_kills > 0 or katana_crit_gain > 0.0:
		out.append({"id": "katana", "kind": "katana", "icon_path": "res://assets/weapons/katana/ikon.png", "is_buff": true, "stacks": katana_crit_kills, "remaining": -1.0, "duration": -1.0})
	if _kalkan_bagi_active:
		out.append({"id": "kalkan_bagi", "kind": "kalkan_bagi", "icon_path": str(SpiritualSkillsScript.get_def(SpiritualSkillsScript.KALKAN_BAGI).get("icon", "")), "is_buff": true, "stacks": 0, "remaining": -1.0, "duration": -1.0})
	if is_safe_zone_frozen():
		out.append({"id": "time_frozen", "kind": "time_frozen", "is_buff": false, "stacks": 0, "remaining": -1.0, "duration": -1.0})
	var cold_entry: Dictionary = KisSogukScript.status_entry(kis_cold)
	if not cold_entry.is_empty():
		out.append(cold_entry)
	var sand_entry: Dictionary = KumFirtinasiScript.status_entry(kum_firtinasi)
	if not sand_entry.is_empty():
		out.append(sand_entry)
	var snow_entry: Dictionary = KarFirtinasiScript.status_entry(kar_firtinasi)
	if not snow_entry.is_empty():
		out.append(snow_entry)
	var sink_entry: Dictionary = BataklikTehlike.status_entry(_sink_still, _sink_pull)
	if not sink_entry.is_empty():
		out.append(sink_entry)
	if _stun_left > 0.0 and _petrify_left <= 0.0:
		out.append({"id": "stun", "kind": "stun", "is_buff": false, "stacks": 0, "remaining": _stun_left, "duration": _stun_left})
	if _move_slow_left > 0.0 and _stone_slow_left <= 0.0:
		out.append({"id": "slow", "kind": "slow", "is_buff": false, "stacks": 0, "remaining": _move_slow_left, "duration": _move_slow_left})
	if wade_slow_active:
		out.append({"id": "wade", "kind": "wade", "is_buff": false, "stacks": 0, "remaining": -1.0, "duration": -1.0})
	if brush_state == HideBrushScript.STATE_HIDDEN:
		out.append({"id": "brush_hidden", "kind": "brush_hidden", "is_buff": true, "stacks": 0, "remaining": -1.0, "duration": -1.0})
	elif brush_state == HideBrushScript.STATE_SPOTTED:
		out.append({"id": "brush_spotted", "kind": "brush_spotted", "is_buff": false, "stacks": 0, "remaining": -1.0, "duration": -1.0})
	if item_vitamin_regen_timer > 0.0 and item_vitamin_regen_bonus > 0.0:
		out.append({"id": "item_regen", "kind": "item_regen", "is_buff": true, "stacks": 0, "remaining": item_vitamin_regen_timer, "duration": ITEM_VITAMIN_WINDOW})
	if _item_gunes_heal_left > 0.0 and _item_gunes_heal_rate > 0.0:
		out.append({"id": "gunes", "kind": "gunes", "is_buff": true, "stacks": 0, "remaining": _item_gunes_heal_left / _item_gunes_heal_rate, "duration": Items.val("gunesin_iradesi", "time")})
	if _item_invuln_timer > 0.0:
		out.append({"id": "item_invuln", "kind": "item_invuln", "is_buff": true, "stacks": 0, "remaining": _item_invuln_timer, "duration": Items.val("zaman_kiran", "invuln")})
	if _light_guard_timer > 0.0:
		out.append({"id": "light_guard", "kind": "light_guard", "is_buff": true, "stacks": 0, "remaining": _light_guard_timer, "duration": Items.val("isigin_muhafizi", "time")})
	if _breeze_timer > 0.0:
		out.append({"id": "breeze", "kind": "breeze", "is_buff": true, "stacks": 0, "remaining": _breeze_timer, "duration": Items.val("esintinin_lutfu", "time")})
	if _item_urkek_timer > 0.0:
		out.append({"id": "urkek", "kind": "urkek", "is_buff": true, "stacks": 0, "remaining": _item_urkek_timer, "duration": ITEM_URKEK_TIME})
	if _item_kemik_charges > 0 and has_passive("kemik_kolye"):
		out.append({"id": "kemik", "kind": "kemik", "is_buff": true, "stacks": _item_kemik_charges, "remaining": -1.0, "duration": -1.0})
	return out


const KorsanBombScene := preload("res://scenes/korsan_bomb.tscn")
const KORSAN_MAX_BOMB_CHARGES := 3
const KORSAN_BOMB_RECHARGE_TIME := 7.0
const KORSAN_BOMB_DAMAGE_FLAT := 32.0
const KORSAN_BOMB_DAMAGE_POWER_RATIO := 1.0
var korsan_bomb_charges: int = KORSAN_MAX_BOMB_CHARGES
var _korsan_bomb_recharge_timer: float = 0.0
var _korsan_bombs: Array = []
var korsan_leap_charges: int = KorsanLeap.MAX_CHARGES
var _korsan_leap_recharge_timer: float = 0.0
var _korsan_leap_recharge_total: float = 0.0
var _korsan_leaping: bool = false
var _korsan_airborne: bool = false
var _korsan_leap_clip: String = ""
var _korsan_leap_tween: Tween = null
var _korsan_fly_pos: Vector2 = Vector2.ZERO
var leap_lift: float = 0.0

const NecroArmyMath := preload("res://scripts/necro_army_math.gd")
const NecroFxScript := preload("res://scripts/necro_fx.gd")
const NecroWarriorScene := preload("res://scenes/necro_warrior.tscn")
const NecroArcherScene := preload("res://scenes/necro_archer.tscn")
const NecroSoldierScene := preload("res://scenes/necro_soldier.tscn")
const NecroCommanderScene := preload("res://scenes/necro_commander.tscn")
const NecroArmyMageScene := preload("res://scenes/necro_army_mage.tscn")
const NECRO_SOUL_PER_KILL := 1
const NECRO_SOUL_PER_BOSS_KILL := 5
var necro_souls: int = 0
var _necro_active_pets: Array = []
var _necro_army: Array = []
var _necro_commander: Node2D = null
var _necro_army_timer: float = 0.0
var _necro_fallen: Array = []
const NECRO_FALLEN_MAX := 8
const NECRO_FALLEN_TTL := 20.0
const NecroCommand := preload("res://scripts/necro_command.gd")
const NecroRaise := preload("res://scripts/necro_raise.gd")
const ProjectileRangeScript := preload("res://scripts/projectile_range.gd")
const NECRO_KINDS: Array[String] = ["warrior", "archer"]
var _necro_order: Dictionary = {}
var _necro_raise_fx: Node2D = null


func _passive_matthew(delta: float) -> void:
	_process_matthew_lightning(delta)


func _spawn_matthew_pet() -> void:
	var pet = PetScene.instantiate()
	get_tree().current_scene.add_child(pet)
	pet.global_position = global_position
	pet.add_to_group("player_ally")
	if pet.has_method("setup_from_player"):
		pet.setup_from_player(self)
	pet.connect("died", Callable(self, "_on_matthew_pet_died"))
	_matthew_pet = pet
	_matthew_pet_alive = true
	_spawn_burst(Color(0.4, 0.7, 1.0))
	if NetworkManager.net_active(self):
		_matthew_pet_instance_id = str(pet.get_instance_id())
		if "network_instance_id" in pet:
			pet.network_instance_id = _matthew_pet_instance_id
		NetworkManager.broadcast_pet_spawn.rpc(multiplayer.get_unique_id(), "res://scenes/player_pet.tscn", _matthew_pet_instance_id)


func _on_matthew_pet_died() -> void:
	_matthew_pet_alive = false
	_matthew_respawn_timer = MATTHEW_RESPAWN_DELAY
	if NetworkManager.net_active(self) and not _matthew_pet_instance_id.is_empty():
		NetworkManager.broadcast_pet_despawn.rpc(multiplayer.get_unique_id(), _matthew_pet_instance_id)
	_matthew_pet_instance_id = ""


func on_enemy_killed(enemy: Node) -> void:
	GameManager.run_kills += 1
	_meta_tree_on_kill()
	var is_boss_kill: bool = is_instance_valid(enemy) and enemy.get("is_boss") == true
	if is_boss_kill:
		GameManager.run_boss_kills += 1
	_notify_enchants_kill(is_boss_kill, enemy.global_position if is_instance_valid(enemy) else global_position)
	_apply_kill_heal_item()
	_item_on_kill()
	_savas_sevki_on_kill(is_boss_kill)
	_korsan_gold_on_kill()
	if GameManager.selected_char_id == 11:
		_necro_on_kill(is_boss_kill)
	_shaman_golem_on_kill()
	_talon_blood_on_kill()
	_vampir_swarm_on_kill(enemy.global_position if is_instance_valid(enemy) else global_position)
	_ninja_on_kill()
	if is_instance_valid(enemy) and enemy is Enemy:
		_katana_on_kill((enemy as Enemy).cut_kill, (enemy as Enemy).global_position)


func on_enemy_killed_remote(is_boss_kill: bool, death_pos: Vector2 = Vector2.ZERO, cut: int = 0) -> void:
	GameManager.run_kills += 1
	if is_boss_kill:
		GameManager.run_boss_kills += 1
	_meta_tree_on_kill()
	_notify_enchants_kill(is_boss_kill, death_pos)
	_apply_kill_heal_item()
	_item_on_kill()
	_savas_sevki_on_kill(is_boss_kill)
	_korsan_gold_on_kill()
	if GameManager.selected_char_id == 11:
		_necro_on_kill(is_boss_kill)
	_shaman_golem_on_kill()
	_talon_blood_on_kill()
	_vampir_swarm_on_kill(death_pos if death_pos != Vector2.ZERO else global_position)
	_ninja_on_kill()
	_katana_on_kill(cut, death_pos)


const KATANA_NEED := 25
const KATANA_GAIN := 0.01
var katana_crit_kills: int = 0
var katana_crit_gain: float = 0.0


func _katana_weapon() -> Node:
	for w in owned_weapon_nodes:
		if is_instance_valid(w) and str(w.get_meta("shop_key", "")) == "katana":
			return w
	return null


func katana_need() -> int:
	var w: Node = _katana_weapon()
	return maxi(1, int((w.get("enchant_stats") as Dictionary).get("cut_need", KATANA_NEED))) if w != null else KATANA_NEED


func _katana_on_kill(cut: int, pos: Vector2) -> void:
	if cut <= 0:
		return
	var w: Node = _katana_weapon()
	if w != null and w.has_method("on_enchant_event"):
		w.on_enchant_event("katana_kill", {"pos": pos})
	if cut < 2:
		return
	katana_crit_kills += 1
	var need: int = katana_need()
	if katana_crit_kills < need:
		return
	katana_crit_kills -= need
	katana_crit_gain += KATANA_GAIN
	crit_damage_bonus += KATANA_GAIN
	_apply_weapon_bonuses()
	_spawn_floating_text(Loc.t("+%1 kritik hasar"), Color(0.62, 0.95, 1.0))
	BalanceLogScript.on_util("w:katana", "crit_damage", KATANA_GAIN * 100.0)


func _apply_kill_heal_item() -> void:
	if item_kill_heal_amount > 0.0:
		heal(item_kill_heal_amount)


const KORSAN_GOLD_PER_KILL := 1
const KORSAN_GOLD_PER_AP := 30
var _korsan_gold_ap_applied: float = 0.0

func _korsan_gold_on_kill() -> void:
	if GameManager.selected_char_id != KORSAN_CHAR_ID or is_safe_zone_frozen():
		return
	GameManager.gold += KORSAN_GOLD_PER_KILL
	BalanceLogScript.on_util("s:korsan_pasif", "gold", float(KORSAN_GOLD_PER_KILL))


static func korsan_gold_ap(gold: int) -> float:
	return floorf(float(maxi(gold, 0)) / float(KORSAN_GOLD_PER_AP))


func _refresh_korsan_gold_ap() -> void:
	var want: float = korsan_gold_ap(GameManager.gold) if GameManager.selected_char_id == KORSAN_CHAR_ID else 0.0
	if is_equal_approx(want, _korsan_gold_ap_applied):
		return
	damage_bonus += want - _korsan_gold_ap_applied
	_korsan_gold_ap_applied = want
	_apply_weapon_bonuses()


var _savas_sevki_stacks: int = 0
var _savas_sevki_conversions: int = 0

func _savas_sevki_on_kill(is_boss_kill: bool) -> void:
	_savas_sevki_add(SpiritualSkillsScript.SAVAS_SEVKI_BOSS_KILL_STACK if is_boss_kill else SpiritualSkillsScript.SAVAS_SEVKI_KILL_STACK)


func _savas_sevki_add(stacks: int) -> void:
	if get_spirit_id() != SpiritualSkillsScript.SAVAS_SEVKI or is_safe_zone_frozen():
		return
	_savas_sevki_stacks += stacks
	while _savas_sevki_stacks >= SpiritualSkillsScript.savas_sevki_threshold(_savas_sevki_conversions):
		_savas_sevki_stacks -= SpiritualSkillsScript.savas_sevki_threshold(_savas_sevki_conversions)
		_savas_sevki_conversions += 1
		damage_bonus += SpiritualSkillsScript.SAVAS_SEVKI_AP_PER_THRESHOLD
		BalanceLogScript.on_util("s:ruhani_savas_sevki", "ap", SpiritualSkillsScript.SAVAS_SEVKI_AP_PER_THRESHOLD)
		_apply_weapon_bonuses()
		_spawn_floating_text(Loc.t("+%d güç") % int(SpiritualSkillsScript.SAVAS_SEVKI_AP_PER_THRESHOLD), Color(1.0, 0.55, 0.2))


func has_savas_sevki() -> bool:
	return get_spirit_id() == SpiritualSkillsScript.SAVAS_SEVKI


const PetCatalog := preload("res://scripts/pet_catalog.gd")
var _pet_kind: String = ""

func _setup_pet() -> void:
	var kind: String = str(input_override.call("pet_kind")) if input_override else str(GameManager.selected_pet)
	if _pet_kind != "" or not PetCatalog.is_playable(kind):
		return
	_pet_kind = kind
	if kind == "kelebek":
		pet_attack_speed = PetCatalog.KELEBEK_ATTACK_SPEED
		if anim and not has_node("KelebekRuhu"):
			var kelebek: Node2D = KelebekRuhuScript.new()
			add_child(kelebek)
			kelebek.setup(self, anim, false)
	elif kind == "peri":
		if anim and not has_node("Peri"):
			var peri: Node2D = PeriPetScript.new()
			add_child(peri)
			peri.setup(self, anim, false)
	elif kind == "slime":
		if anim and not has_node("Slime"):
			var slime: Node2D = SlimePetScript.new()
			add_child(slime)
			slime.setup(self, anim, false)
	elif kind == "hayalet":
		dodge_chance = clampf(dodge_chance + PetCatalog.HAYALET_DODGE, 0.0, 1.0)
		if anim and not has_node("Hayalet"):
			var ghost: Node2D = HayaletPetScript.new()
			add_child(ghost)
			ghost.setup(self, anim, false)
	elif kind == "ayi":
		_spawn_ayi_pet.call_deferred()
	elif kind == "dovuscu":
		_spawn_dovuscu_pet.call_deferred()
	elif PetCatalog.is_simple(kind):
		if anim and not has_node(SimplePetScript.NODE_NAME):
			var sp: Node2D = SimplePetScript.new()
			add_child(sp)
			sp.setup(self, kind, false)
		_apply_pet_stats.call_deferred(kind)


var ayi_pet: Node2D = null


func _spawn_ayi_pet() -> void:
	if not is_inside_tree() or is_instance_valid(ayi_pet) or _pet_kind != "ayi":
		return
	ayi_pet = AyiPetScript.new()
	get_parent().add_child(ayi_pet)
	ayi_pet.setup(self, false)


var dovuscu_pet: Node2D = null


func _spawn_dovuscu_pet() -> void:
	if not is_inside_tree() or is_instance_valid(dovuscu_pet) or _pet_kind != "dovuscu":
		return
	dovuscu_pet = DovuscuPetScript.new()
	get_parent().add_child(dovuscu_pet)
	dovuscu_pet.setup(self, false)


func _dovuscu_arm_from_input() -> void:
	if not is_instance_valid(dovuscu_pet) or _skill_keys_blocked() or is_in_merchant_zone:
		return
	for act: String in DovuscuPetScript.SLOTS:
		if _in_just(act):
			dovuscu_pet.arm(str(DovuscuPetScript.SLOTS[act]))


func on_skill_hit_enemy(e: Node2D, src: String) -> void:
	if _pet_kind == "dovuscu" and is_instance_valid(dovuscu_pet):
		dovuscu_pet.on_skill_source(e, src)


func _apply_pet_stats(kind: String) -> void:
	if _pet_kind != kind:
		return
	_apply_stat_dict(PetCatalog.stats(kind), 1.0)


func _rescale_charge_timers(cdr_before: float) -> void:
	var f: float = (1.0 - get_cooldown_reduction()) / maxf(0.01, 1.0 - cdr_before)
	if is_equal_approx(f, 1.0):
		return
	_korsan_bomb_recharge_timer *= f
	_korsan_leap_recharge_timer *= f
	_korsan_leap_recharge_total *= f
	_assasin_dash2_recharge_timer *= f
	_cadi_r_recharge_timer *= f
	_cadi_r_recharge_total *= f
	_pembe_q_recharge_timer *= f
	_pembe_q_recharge_total *= f


var pet_ap_percent: float = 0.0
var consumable_bonus: float = 0.0
func get_pet_ult_cd_mult() -> float:
	return 1.0 - PetCatalog.SLIME_ULT_CDR if _pet_kind == "slime" else 1.0
var _slime_buff_timer: float = 0.0
var _slime_hp_add: float = 0.0
var _pet_size_mult: float = 1.0
var _pet_size_own: float = 1.0
var pixie_size: float = 1.0
var _pet_range_mult: float = 1.0
var _slime_range_ring: Node2D = null
var _ghost_cover_timer: float = 0.0


func _pet_on_ult_used() -> void:
	if _pet_kind != "slime":
		return
	var slime: Node = get_node_or_null("Slime")
	if slime and slime.has_method("on_owner_ult"):
		slime.on_owner_ult()


func slime_buff_active() -> bool:
	return _slime_buff_timer > 0.0


func apply_slime_buff() -> void:
	BalanceLogScript.on_util("s:evcil_slime", "uses")
	var p: float = PetCatalog.SLIME_BUFF_PERCENT
	if _slime_buff_timer <= 0.0:
		_slime_hp_add = max_health * p
		max_health += _slime_hp_add
		health = minf(max_health, health + _slime_hp_add)
		health_changed.emit(health, max_health)
		pet_ap_percent = p
		_set_pet_range_mult(1.0 + p)
		_set_pet_size_mult(1.0 + p)
		if _slime_range_ring == null or not is_instance_valid(_slime_range_ring) or _slime_range_ring.is_ending():
			_slime_range_ring = SlimeRangeRingScript.new()
			_slime_range_ring.setup(self)
			add_child(_slime_range_ring)
	_slime_buff_timer = PetCatalog.SLIME_BUFF_TIME


func _end_slime_buff() -> void:
	_slime_buff_timer = 0.0
	if _slime_hp_add > 0.0:
		max_health = maxf(1.0, max_health - _slime_hp_add)
		health = minf(health, max_health)
		_slime_hp_add = 0.0
		health_changed.emit(health, max_health)
	pet_ap_percent = 0.0
	_set_pet_range_mult(1.0)
	_set_pet_size_mult(1.0)
	if _slime_range_ring != null and is_instance_valid(_slime_range_ring):
		_slime_range_ring.finish()
	_slime_range_ring = null


func _set_pet_range_mult(m: float) -> void:
	_pet_range_mult = m
	for w in owned_weapon_nodes:
		if is_instance_valid(w) and w.has_method("set_pet_range_mult"):
			w.set_pet_range_mult(m)


func _set_pet_size_mult(m: float) -> void:
	_pet_size_own = m
	_refresh_body_size()


func set_pixie_size(m: float) -> void:
	pixie_size = m
	_refresh_body_size()


func _refresh_body_size() -> void:
	var m: float = _pet_size_own * pixie_size
	if is_equal_approx(m, _pet_size_mult):
		return
	if anim and is_instance_valid(anim):
		anim.scale = anim.scale * (m / _pet_size_mult)
	_pet_size_mult = m


func get_pet_size_mult() -> float:
	return _pet_size_own


func ghost_cover_active() -> bool:
	return _ghost_cover_timer > 0.0


func start_ghost_cover(duration: float) -> void:
	if _ghost_cover_timer <= 0.0:
		BalanceLogScript.on_util("s:evcil_hayalet", "uses")
	_ghost_cover_timer = maxf(_ghost_cover_timer, duration)


const HONEY_CAPPED: Array[String] = ["crit_chance_bonus", "dodge_chance", "shield_pen_percent", "cooldown_reduction_percent", "shield_protection_bonus"]
const HONEY_FREE: Array[String] = ["max_health", "pet_ap_percent", "item_fire_rate_percent", "item_speed_percent", "weapon_range_bonus", "crit_damage_bonus",
	"shield_max_percent", "item_shield_regen_percent", "heal_regen_card_bonus", "lifesteal_percent", "heal_shield_power", "luck", "exp_gain_percent", "pickup_range_percent", "knockback_stat"]
var _honey_timer: float = 0.0
var _honey: Dictionary = {}


func honey_active() -> bool:
	return _honey_timer > 0.0


func _honey_gain(prop: String) -> float:
	var total: float = float(get(prop))
	match prop:
		"crit_chance_bonus":
			total += ABILITY_BASE_CRIT_CHANCE
		"crit_damage_bonus":
			total += ABILITY_BASE_CRIT_DAMAGE
		"shield_protection_bonus":
			total = shield_protection
		"pet_ap_percent":
			total = 1.0 + item_ap_percent + pet_ap_percent + spirit_ap_percent
		"item_fire_rate_percent":
			total = 1.0 / _item_attack_interval_mult()
		"item_speed_percent":
			total = 1.0 + item_speed_percent + speed_card_percent
		"weapon_range_bonus", "shield_max_percent", "item_shield_regen_percent", "pickup_range_percent":
			total += 1.0
		"heal_regen_card_bonus":
			total += item_health_regen
		"lifesteal_percent":
			total = get_total_lifesteal()
	var gain: float = maxf(0.0, total) * PetCatalog.ARI_HONEY_PERCENT
	if prop in ["crit_chance_bonus", "dodge_chance", "shield_pen_percent"]:
		gain = minf(gain, maxf(0.0, 1.0 - float(get(prop))))
	return gain


func apply_honey_buff() -> void:
	BalanceLogScript.on_util(AriBalScript.SRC, "honey")
	if _honey_timer <= 0.0:
		_honey.clear()
		for prop: String in HONEY_CAPPED + HONEY_FREE:
			_honey[prop] = _honey_gain(prop)
		_apply_stat_dict(_honey, 1.0)
		_refresh_item_ap_percent()
	_honey_timer = PetCatalog.ARI_HONEY_TIME


func _end_honey_buff() -> void:
	_honey_timer = 0.0
	_apply_stat_dict(_honey, -1.0)
	_honey.clear()
	_refresh_item_ap_percent()


func _honey_capped(on: bool) -> void:
	if _honey_timer <= 0.0:
		return
	for prop in HONEY_CAPPED:
		if on:
			_honey[prop] = _honey_gain(prop)
			set(prop, float(get(prop)) + float(_honey[prop]))
		else:
			set(prop, float(get(prop)) - float(_honey[prop]))
			_honey[prop] = 0.0
	_recompute_shield_protection()
	if on:
		_apply_weapon_bonuses()


func _process_pet_buffs(delta: float) -> void:
	if _honey_timer > 0.0:
		_honey_timer -= delta
		if _honey_timer <= 0.0:
			_end_honey_buff()
	if _slime_buff_timer > 0.0:
		_slime_buff_timer -= delta
		if _slime_buff_timer <= 0.0:
			_end_slime_buff()
	if _ghost_cover_timer > 0.0:
		_ghost_cover_timer = maxf(0.0, _ghost_cover_timer - delta)


func _kelebek_on_weapon_hit(weapon: Node, target: Node2D) -> void:
	if _pet_kind != "kelebek" or is_dead or is_safe_zone_frozen() or _get_weapon_index(weapon) < 0:
		return
	if not is_instance_valid(target) or target.get("is_dead") == true or not target.has_method("take_damage"):
		return
	if not _evo_hit_ready(target, "kelebek", PetCatalog.KELEBEK_BOSS_SHOT_INTERVAL if KelebekRuhuScript.is_big(target)
			else PetCatalog.KELEBEK_SHOT_INTERVAL):
		return
	var kelebek: Node = get_node_or_null("KelebekRuhu")
	if kelebek:
		kelebek.fire_at(target)


func _process_pet(delta: float) -> void:
	_process_pet_buffs(delta)
	if _pet_kind != "kopek" or _matthew_pet_alive or not is_inside_tree():
		return
	_matthew_respawn_timer -= _rdelta(delta)
	if _matthew_respawn_timer <= 0.0:
		_spawn_matthew_pet()


func _process_korsan_bombs(delta: float) -> void:
	if get_skill_character_id() != 18:
		return
	_korsan_bombs = _korsan_bombs.filter(func(b): return is_instance_valid(b))
	_tick_korsan_recharge(_rdelta(delta))


func _tick_korsan_recharge(delta: float) -> void:
	if get_skill_character_id() != 18:
		return
	var max_charges: int = get_korsan_max_bomb_charges()
	if korsan_bomb_charges < max_charges:
		_korsan_bomb_recharge_timer -= delta * _skill_cd_rate()
		if _korsan_bomb_recharge_timer <= 0.0:
			korsan_bomb_charges += 1
			_korsan_bomb_recharge_timer = _korsan_bomb_recharge_time() if korsan_bomb_charges < max_charges else 0.0


func get_korsan_max_bomb_charges() -> int:
	return EVO_KORSAN_MAX_BOMB_CHARGES if has_evo("korsan_e1") else KORSAN_MAX_BOMB_CHARGES


func _korsan_bomb_recharge_time() -> float:
	return maxf(0.05, KORSAN_BOMB_RECHARGE_TIME / (EVO_KORSAN_RECHARGE_SPEED_MULT if has_evo("korsan_e2") else 1.0) * (1.0 - get_cooldown_reduction()))


func get_korsan_bomb_charge_fraction() -> float:
	if korsan_bomb_charges >= get_korsan_max_bomb_charges():
		return 1.0
	var recharge: float = _korsan_bomb_recharge_time()
	if recharge <= 0.0:
		return 1.0
	return clamp(1.0 - (_korsan_bomb_recharge_timer / recharge), 0.0, 1.0)


func _korsan_try_place_bomb() -> void:
	if korsan_bomb_charges <= 0:
		_spawn_floating_text("BOMBA YOK", Color(1.0, 0.4, 0.4))
		return
	_korsan_bombs = _korsan_bombs.filter(func(b): return is_instance_valid(b))
	if _korsan_bombs.size() >= KORSAN_MAX_BOMBS_ON_GROUND:
		korsan_explode_bomb(_korsan_bombs[0])
	korsan_bomb_charges -= 1
	if _korsan_bomb_recharge_timer <= 0.0:
		_korsan_bomb_recharge_timer = _korsan_bomb_recharge_time()
	_begin_cast_root(CAST_ROOT_TIME, Vector2.ZERO, KorsanFxMath.PLACE_PREFIX)
	var bomb: Node2D = KorsanBombScene.instantiate() as Node2D
	get_tree().current_scene.add_child(bomb)
	bomb.global_position = global_position + (KorsanFxMath.PLACE_GROUND[facing] as Vector2)
	bomb.call("carry_from", self, facing)
	if "damage" in bomb:
		bomb.damage = _korsan_bomb_damage()
	if "radius" in bomb:
		bomb.radius *= (1.0 + weapon_range_bonus)
	if "owner_player" in bomb:
		bomb.owner_player = self
	_korsan_bombs.append(bomb)
	_korsan_bomb_touchdown(bomb.global_position + Vector2(0.0, KorsanFxMath.BOMB_BOTTOM_Y))
	if NetworkManager.net_active(self):
		_korsan_bomb_seq += 1
		bomb.set_meta(&"korsan_bomb_id", _korsan_bomb_seq)
		_korsan_send_bomb("add", bomb)


func _korsan_bomb_touchdown(pos: Vector2) -> void:
	await get_tree().create_timer(KorsanFxMath.PLACE_GROUND_TIME, false).timeout
	if not is_inside_tree():
		return
	_korsan_pixel_burst(pos, "dust", 12, 95.0, 0.4)
	_play_skill_sfx("korsan_bomb_place")


var _korsan_bomb_seq: int = 0


func _korsan_bomb_damage() -> float:
	return KORSAN_BOMB_DAMAGE_FLAT + damage_bonus * KORSAN_BOMB_DAMAGE_POWER_RATIO


func _korsan_send_bomb(op: String, bomb: Node2D) -> void:
	var id: int = int(bomb.get_meta(&"korsan_bomb_id", 0))
	if NetworkManager.net_active(self) and id > 0:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "korsan_bomb", bomb.global_position, {"op": op, "id": id, "f": KorsanFxMath.PLACE_FACINGS.find(facing)})


func korsan_bomb_lit(bomb: Node2D) -> void:
	_korsan_pixel_burst(bomb.global_position + Vector2(0, -6), "spark", 12, 150.0, 0.4)
	_korsan_send_bomb("lit", bomb)


func korsan_explode_bomb(b: Node2D) -> void:
	_korsan_bombs.erase(b)
	if not is_instance_valid(b) or b.is_queued_for_deletion() or not is_inside_tree():
		return
	if has_evo("korsan_e3"):
		b.radius *= EVO_KORSAN_BOMB_RADIUS_MULT
	if has_evo("korsan_e4"):
		b.stun_time = EVO_KORSAN_BOMB_STUN_TIME
	var bomb_pos: Vector2 = b.global_position
	var bomb_radius: float = float(b.radius)
	_korsan_send_bomb("gone", b)
	b.detonate()
	_korsan_on_bomb_exploded(bomb_pos, bomb_radius)
	_korsan_send_explosion(bomb_pos, bomb_radius)


func _korsan_send_explosion(pos: Vector2, radius: float) -> void:
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "hitscan_impact", pos, {
			"scene_path": "res://scenes/fx_korsan_explosion.tscn",
			"radius": radius,
			"color": Color(1.0, 0.6, 0.2),
		})


func _korsan_chain_bombs(center: Vector2, radius: float) -> void:
	var caught: Array = _korsan_bombs.filter(func(b): return is_instance_valid(b) and center.distance_to(b.global_position) <= radius)
	if caught.is_empty():
		return
	caught.sort_custom(func(x, y): return center.distance_squared_to(x.global_position) < center.distance_squared_to(y.global_position))
	var delays: Array = korsan_chain_delays(caught.map(func(x): return center.distance_to(x.global_position)))
	for i in range(caught.size()):
		var b: Node2D = caught[i]
		get_tree().create_timer(KorsanFxMath.CHAIN_MIN_GAP + float(delays[i]), false).timeout.connect(_korsan_chain_pop.bind(weakref(b)))


func _korsan_chain_pop(ref: WeakRef) -> void:
	var b: Node2D = ref.get_ref() as Node2D
	if b == null or not is_instance_valid(b) or b.is_queued_for_deletion():
		return
	BalanceLogScript.on_util("s:korsan_sicrayis", "bombs", 1.0)
	korsan_explode_bomb(b)


func get_korsan_leap_max_charges() -> int:
	return KorsanLeap.EVO_MAX_CHARGES if has_evo("korsan_q2") else KorsanLeap.MAX_CHARGES


func _korsan_start_leap_recharge() -> void:
	_korsan_leap_recharge_total = maxf(0.05, float(_skill_timing_for(KorsanLeap.SKILL_ID)["cooldown"]) * (1.0 - get_cooldown_reduction()))
	_korsan_leap_recharge_timer = _korsan_leap_recharge_total


func _tick_korsan_leap_charges(delta: float) -> void:
	if get_skill_character_id() != KorsanLeap.SKILL_ID or korsan_leap_charges >= get_korsan_leap_max_charges():
		return
	if _korsan_leap_recharge_timer <= 0.0:
		_korsan_start_leap_recharge()
	_korsan_leap_recharge_timer -= delta * _skill_cd_rate()
	if _korsan_leap_recharge_timer <= 0.0:
		korsan_leap_charges += 1
		_korsan_leap_recharge_timer = 0.0


func get_korsan_leap_charge_state() -> Dictionary:
	if get_skill_character_id() != KorsanLeap.SKILL_ID:
		return {}
	var full: bool = korsan_leap_charges >= get_korsan_leap_max_charges()
	return {
		"charges": korsan_leap_charges,
		"max": get_korsan_leap_max_charges(),
		"fraction": 1.0 if full or _korsan_leap_recharge_total <= 0.0 else clampf(1.0 - _korsan_leap_recharge_timer / _korsan_leap_recharge_total, 0.0, 1.0),
		"remaining": 0.0 if full else _korsan_leap_recharge_timer,
	}


func is_leap_untargetable() -> bool:
	return _korsan_airborne and has_evo("korsan_q3")


func _korsan_try_leap() -> void:
	if _korsan_leaping or cadi_ride_host_peer != 0 or _paladin_movement_locked or _menu_input_locked:
		return
	if korsan_leap_charges <= 0:
		if get_korsan_leap_max_charges() > 1:
			_spawn_floating_text("YÜK YOK", Color(1.0, 0.55, 0.25))
		return
	_activate_skill()


func _skill_korsan_leap() -> void:
	korsan_leap_charges -= 1
	if _korsan_leap_recharge_timer <= 0.0:
		_korsan_start_leap_recharge()
	skill_state = "ready"
	skill_timer = 0.0
	_korsan_leap_sequence()


func _korsan_leap_dir(fallback: Vector2) -> Vector2:
	var v: Vector2 = _in_move()
	return KorsanLeap.snap_dir(v if v.length() > 0.1 and not is_chat_typing else fallback)


func _korsan_leap_alive() -> bool:
	return is_inside_tree() and _korsan_leaping and not is_dead and not is_downed and not in_limbo


func _korsan_set_leap_clip(prefix: String) -> void:
	_korsan_leap_clip = prefix + facing
	if is_instance_valid(anim) and anim.sprite_frames != null and anim.sprite_frames.has_animation(_korsan_leap_clip):
		anim.speed_scale = 1.0
		anim.play(_korsan_leap_clip)
		anim.set_frame_and_progress(0, 0.0)


func _play_korsan_leap_clip() -> bool:
	if not _korsan_leaping or _korsan_leap_clip == "" or anim.sprite_frames == null or not anim.sprite_frames.has_animation(_korsan_leap_clip):
		return false
	if String(anim.animation) != _korsan_leap_clip:
		anim.play(_korsan_leap_clip)
	anim.speed_scale = 1.0
	return true


func _korsan_leap_sequence() -> void:
	_korsan_leaping = true
	_cast_root_left = 0.0
	_knockback_velocity = Vector2.ZERO
	var dir: Vector2 = _korsan_leap_dir(_facing_to_vector(facing))
	facing = CharAnim.facing_of(dir)
	_korsan_set_leap_clip(KorsanLeap.SIT_PREFIX)
	_korsan_spawn_seat()
	_play_skill_sfx("korsan_bomb_place")
	await get_tree().create_timer(KorsanLeap.SIT_TIME, false).timeout
	if not _korsan_leap_alive():
		_korsan_end_leap()
		return
	_korsan_leap_blast(1.0, false)
	var bouncing: bool = has_evo("korsan_qf")
	for i in range(1 + (KorsanLeap.BOUNCES if bouncing else 0)):
		dir = _korsan_leap_dir(dir)
		await _korsan_fly(i, dir)
		if not _korsan_leap_alive():
			_korsan_end_leap()
			return
		if bouncing or has_evo("korsan_q1"):
			_korsan_leap_blast(1.0 if i == 0 else KorsanLeap.BOUNCE_DAMAGE_MULT, has_evo("korsan_q1"))
		else:
			_korsan_pixel_burst(global_position + KorsanLeap.SEAT_FEET, "dust", 12, 95.0, 0.4)
	_korsan_set_leap_clip(KorsanLeap.LAND_PREFIX)
	await get_tree().create_timer(KorsanLeap.LAND_TIME, false).timeout
	_korsan_end_leap()


func _korsan_fly(index: int, dir: Vector2) -> void:
	facing = CharAnim.facing_of(dir)
	var start: Vector2 = global_position
	var end: Vector2 = KorsanLeap.safe_end(start, dir, KorsanLeap.flight_distance(index, has_evo("korsan_q4")))
	_korsan_airborne = true
	_korsan_set_leap_clip(KorsanLeap.FLIGHT_PREFIXES[index])
	var time: float = KorsanLeap.flight_time(index)
	_korsan_leap_tween = create_tween()
	_korsan_leap_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_korsan_leap_tween.tween_method(_korsan_fly_step.bind(start, end), 0.0, 1.0, time)
	_korsan_fly_pos = start
	await get_tree().create_timer(time, false, true).timeout
	_korsan_airborne = false
	if _korsan_leap_tween != null and _korsan_leap_tween.is_valid():
		_korsan_leap_tween.kill()
	if _korsan_leap_alive():
		_korsan_fly_step(1.0, start, end)


func _korsan_fly_step(f: float, start: Vector2, end: Vector2) -> void:
	if _korsan_leaping and not is_dead and not is_downed and not in_limbo:
		if global_position.distance_to(_korsan_fly_pos) > KorsanLeap.TELEPORT_GAP:
			_korsan_end_leap()
			return
		_knockback_velocity = Vector2.ZERO
		global_position = start.lerp(end, f)
		_korsan_fly_pos = global_position


func _korsan_end_leap() -> void:
	_korsan_leaping = false
	_korsan_airborne = false
	_korsan_leap_clip = ""
	if _korsan_leap_tween != null and _korsan_leap_tween.is_valid():
		_korsan_leap_tween.kill()
	_korsan_leap_tween = null


func _korsan_spawn_seat() -> void:
	var pos: Vector2 = global_position + (KorsanLeap.SEAT_POS[facing] as Vector2)
	KorsanLeap.spawn_seat(get_tree().current_scene, pos, facing)
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "korsan_bomb", pos, {"op": "seat", "id": 0, "f": KorsanFxMath.PLACE_FACINGS.find(facing)})


func _korsan_leap_blast(mult: float, push: bool) -> void:
	var center: Vector2 = global_position
	var radius: float = KorsanFxMath.BOMB_RADIUS * (1.0 + weapon_range_bonus)
	var is_crit: bool = _roll_ability_crit()
	var dmg: float = _apply_ability_crit(_korsan_bomb_damage() * mult, is_crit)
	for e in EnemyQueryScript.candidates(get_tree(), center, radius):
		if not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("take_damage"):
			continue
		var off: Vector2 = e.global_position - center
		if off.length() > radius:
			continue
		if push and e.has_method("apply_skill_push"):
			e.apply_skill_push(off if off.length() > 1.0 else Vector2.RIGHT.rotated(randf() * TAU), KorsanLeap.EVO_PUSH)
		BalanceLogScript.tag(&"s:korsan_sicrayis")
		e.take_damage(dmg, is_crit, 0.0, true)
	var fx: Node2D = FxKorsanExplosionScene.instantiate() as Node2D
	get_tree().current_scene.add_child(fx)
	fx.global_position = center + KorsanLeap.SEAT_FEET
	fx.setup(radius, Color(1.0, 0.6, 0.2))
	_korsan_send_explosion(center + KorsanLeap.SEAT_FEET, radius)
	_korsan_chain_bombs(center, radius)


func _process_korsan_leap_visual() -> void:
	if _is_arashi() and is_instance_valid(anim):
		leap_lift = ArashiMath.apply_lift(self, anim, leap_lift)
		return
	if GameManager.selected_char_id != KORSAN_CHAR_ID or not is_instance_valid(anim):
		return
	leap_lift = KorsanLeap.apply_lift(self, anim, cadi_base_offset, leap_lift)


static func korsan_chain_delays(sorted_dists: Array) -> Array:
	var n: int = sorted_dists.size()
	var out: Array = []
	if n == 0:
		return out
	var gap: float = KorsanFxMath.CHAIN_MIN_GAP
	if n > 1:
		gap = clampf(KorsanFxMath.CHAIN_MAX_TOTAL / float(n - 1), KorsanFxMath.CHAIN_MIN_GAP_FLOOR, KorsanFxMath.CHAIN_MIN_GAP)
	var d0: float = float(sorted_dists[0])
	var span: float = (float(sorted_dists[n - 1]) - d0) / KorsanFxMath.CHAIN_WAVE_SPEED
	var wave_scale: float = 1.0
	if span > KorsanFxMath.CHAIN_MAX_TOTAL:
		wave_scale = KorsanFxMath.CHAIN_MAX_TOTAL / span
	var t: float = 0.0
	for i in range(n):
		var wave_t: float = (float(sorted_dists[i]) - d0) / KorsanFxMath.CHAIN_WAVE_SPEED * wave_scale
		t = wave_t if i == 0 else maxf(wave_t, t + gap)
		out.append(t)
	return out


var _korsan_ship_seq: int = 0


func _korsan_ship_radius() -> float:
	return KorsanGhostShip.BLAST_RADIUS * (EVO_KORSAN_SHIP_WIDE_MULT if has_evo("korsan_r1") else 1.0)


func _skill_korsan_ghost_ship() -> void:
	var dir: Vector2 = _korsan_leap_dir(_facing_to_vector(facing))
	_korsan_launch_ship(dir, 1.0)
	if has_evo("korsan_rf"):
		_korsan_launch_ship(dir.rotated(-KorsanGhostShip.FLEET_ANGLE), KorsanGhostShip.FLEET_DAMAGE_MULT)
		_korsan_launch_ship(dir.rotated(KorsanGhostShip.FLEET_ANGLE), KorsanGhostShip.FLEET_DAMAGE_MULT)
	_play_skill_sfx("korsan_gemi")
	_korsan_pixel_burst(global_position + dir * KorsanGhostShip.START_OFFSET, "smoke", 16, 120.0, 0.6)


func _korsan_launch_ship(dir: Vector2, mult: float) -> void:
	var radius: float = _korsan_ship_radius()
	_korsan_ship_seq += 1
	var id: int = _korsan_ship_seq
	var ship: KorsanGhostShip = KorsanGhostShipScene.instantiate() as KorsanGhostShip
	get_tree().current_scene.add_child(ship)
	ship.launch(global_position, dir, radius)
	ship.arrived.connect(_korsan_ship_blast.bind(id, radius, mult))
	_korsan_send_ship("go", id, global_position, {"d": dir})


func _korsan_send_ship(op: String, id: int, pos: Vector2, data: Dictionary) -> void:
	if not NetworkManager.net_active(self):
		return
	data["op"] = op
	data["id"] = id
	NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "korsan_gemi", pos, data)


func _korsan_ship_blast(pos: Vector2, id: int, radius: float, mult: float) -> void:
	if not is_inside_tree():
		return
	var fx: Node2D = FxKorsanGemiPatlamaScene.instantiate() as Node2D
	get_tree().current_scene.add_child(fx)
	fx.global_position = pos
	fx.call("setup", radius)
	_korsan_send_ship("boom", id, pos, {"r": radius})
	var is_crit: bool = _roll_ability_crit()
	var dmg: float = _apply_ability_crit(damage_bonus * KorsanGhostShip.DAMAGE_RATIO * mult, is_crit)
	var waves: Dictionary = {}
	for e in EnemyQueryScript.candidates(get_tree(), pos, radius):
		if not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("take_damage"):
			continue
		var dist: float = pos.distance_to(e.global_position)
		if dist > radius:
			continue
		var step: int = int(dist / KorsanGhostShip.WAVE_SPEED / KorsanGhostShip.WAVE_STEP)
		if not waves.has(step):
			waves[step] = []
		waves[step].append(weakref(e))
	for step: int in waves:
		if step == 0:
			_korsan_ship_hit(waves[step], dmg, is_crit)
		else:
			get_tree().create_timer(float(step) * KorsanGhostShip.WAVE_STEP, false).timeout.connect(_korsan_ship_hit.bind(waves[step], dmg, is_crit))


func _korsan_ship_hit(refs: Array, dmg: float, is_crit: bool) -> void:
	var slows: bool = has_evo("korsan_r2")
	for ref: WeakRef in refs:
		var e: Variant = ref.get_ref()
		if e == null or not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if slows and e.has_method("apply_slow"):
			e.apply_slow(EVO_KORSAN_SHIP_SLOW, EVO_KORSAN_SHIP_SLOW_TIME)
		BalanceLogScript.tag(&"s:korsan_gemi")
		e.take_damage(dmg, is_crit, 0.0, true)


const KORSAN_PUFF_SCENES := {
	"dust": "res://scenes/fx_korsan_puff_dust.tscn",
	"spark": "res://scenes/fx_korsan_puff_spark.tscn",
	"smoke": "res://scenes/fx_korsan_puff_smoke.tscn",
}

func _korsan_pixel_burst(pos: Vector2, palette: String, _count: int, _speed: float, _life: float) -> void:
	var path: String = String(KORSAN_PUFF_SCENES.get(palette, KORSAN_PUFF_SCENES["spark"]))
	var scene: PackedScene = load(path) as PackedScene
	if scene:
		var fx: Node2D = scene.instantiate() as Node2D
		get_tree().current_scene.add_child(fx)
		fx.global_position = pos
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "hitscan_impact", pos, {"scene_path": path})


func _necro_on_kill(is_boss_kill: bool) -> void:
	if is_safe_zone_frozen():
		return
	var gained: int = NECRO_SOUL_PER_BOSS_KILL if is_boss_kill else NECRO_SOUL_PER_KILL
	necro_souls += gained
	BalanceLogScript.on_util("s:necro_ruh", "souls", float(gained))


func _necro_try_warriors() -> void:
	if skill_state != "ready" or not _necro_can_press("warrior"):
		return
	_notify_enchants_skill_used()
	_necro_use("warrior")


func _skill_necro_archers() -> void:
	_necro_use("archer")


func _necro_can_press(kind: String) -> bool:
	if not _necro_order.is_empty():
		return false
	if necro_unit_count(kind) > 0:
		return not _necro_ready_units(kind).is_empty()
	var cost: int = necro_soul_cost(kind)
	if necro_souls < cost:
		_spawn_floating_text(Loc.t("RUH YETERSİZ (%d)") % cost, Color(0.6, 0.9, 0.5))
		return false
	return true


func _necro_use(kind: String) -> void:
	if necro_unit_count(kind) > 0:
		_necro_set_cooldown(kind, NecroArmyMath.ORDER_COOLDOWN)
		_necro_begin_order(kind)
	else:
		_necro_set_cooldown(kind, NecroArmyMath.SQUAD_SUMMON_COOLDOWN)
		_necro_summon_squad(kind)


func _necro_set_cooldown(kind: String, left: float) -> void:
	var total: float = NecroArmyMath.ORDER_COOLDOWN * (1.0 - get_cooldown_reduction())
	var rest: float = clampf(left, 0.0, total)
	var state: String = "cooldown" if rest > 0.0 else "ready"
	if kind == "warrior":
		_skill_duration = 0.0
		_skill_cooldown = total
		skill_state = state
		skill_timer = rest
		skill_total_elapsed = total - rest
	else:
		_skill2_duration = 0.0
		_skill2_cooldown = total
		skill2_state = state
		skill2_timer = rest
		skill2_total_elapsed = total - rest


func _necro_on_unit_lost(kind: String) -> void:
	if not (kind in NECRO_KINDS) or necro_unit_count(kind) > 0:
		return
	var left: float = skill_timer if kind == "warrior" else skill2_timer
	var state: String = skill_state if kind == "warrior" else skill2_state
	if state == "cooldown" and left > NecroArmyMath.SQUAD_SUMMON_COOLDOWN:
		_necro_set_cooldown(kind, NecroArmyMath.SQUAD_SUMMON_COOLDOWN)


func _necro_ready_units(kind: String) -> Array:
	return _necro_active_pets.filter(func(u: Variant) -> bool:
		return is_instance_valid(u) and u.has_method("can_take_order") and str(u.get("kind")) == kind and u.can_take_order())


func necro_soul_cost(kind: String) -> int:
	if kind == "archer":
		return NecroArmyMath.EVO_ARCHER_COST if has_evo("necro_e2") else NecroArmyMath.ARCHER_SOUL_COST
	return NecroArmyMath.EVO_WARRIOR_COST if has_evo("necro_q2") else NecroArmyMath.WARRIOR_SOUL_COST


func necro_unit_cap(kind: String) -> int:
	if kind == "archer":
		return NecroArmyMath.EVO_ARCHER_MAX if has_evo("necro_e1") else NecroArmyMath.ARCHER_MAX
	return NecroArmyMath.EVO_WARRIOR_MAX if has_evo("necro_q1") else NecroArmyMath.WARRIOR_MAX


func necro_unit_count(kind: String) -> int:
	var n: int = 0
	for u in _necro_active_pets:
		if is_instance_valid(u) and u.get("is_dead") != true and str(u.get("kind")) == kind:
			n += 1
	return n


func necro_unit_total() -> int:
	var n: int = _necro_active_pet_count()
	for u in _necro_army:
		if is_instance_valid(u):
			n += 1
	return n


func necro_unit_key(kind: String) -> String:
	match kind:
		"warrior":
			return NecroArmyMath.warrior_unit(has_evo("necro_qf"))
		"archer":
			return "archer"
	return ""


func _necro_evo_count(prefix: String) -> int:
	var n: int = 0
	for i in range(1, 5):
		if has_evo("%s%d" % [prefix, i]):
			n += 1
	return n


func necro_apply_mods(u: Node) -> void:
	if not is_instance_valid(u) or not u.has_method("apply_mods"):
		return
	match str(u.get("kind")):
		"warrior":
			var hp: float = NecroArmyMath.EVO_WARRIOR_HP_MULT if has_evo("necro_q3") else 1.0
			u.apply_mods(hp, 0.0, 1.0, 1.0, 0)
			u.set("riposte", has_evo("necro_qf"))
			u.set("rank_key", NecroArmyMath.warrior_rank(_necro_evo_count("necro_q"), has_evo("necro_qf")))
		"archer":
			var extra_as: float = NecroArmyMath.EVO_ARCHER_AS_PERCENT if has_evo("necro_e3") else 0.0
			var rng: float = NecroArmyMath.EVO_ARCHER_RANGE_MULT if has_evo("necro_e4") else 1.0
			var dmg: float = NecroArmyMath.EVO_ARCHER_DMG_MULT if has_evo("necro_e4") else 1.0
			var prc: int = NecroArmyMath.archer_pierce(_necro_evo_count("necro_e"), has_evo("necro_ef"))
			u.apply_mods(1.0, extra_as, rng, dmg, prc)
			u.set("volley", has_evo("necro_ef"))


const NECRO_STEP := 12.0


func _necro_cast_dir() -> Vector2:
	return _korsan_leap_dir(_facing_to_vector(facing))


func _necro_clear_end(from: Vector2, to: Vector2) -> Vector2:
	var dist: float = from.distance_to(to)
	var dir: Vector2 = (to - from) / maxf(dist, 0.01)
	var last: Vector2 = from
	var d: float = 0.0
	while d < dist:
		d = minf(d + NECRO_STEP, dist)
		var p: Vector2 = from + dir * d
		if GameManager.is_position_blocked_by_walls(p):
			break
		last = p
	return last


func _necro_foot_spot(p: Vector2) -> Vector2:
	var body := Vector2(0.0, HouseSiege.PLAYER_FEET)
	var d: float = 0.0
	while d <= HouseSiege.PLAYER_FEET:
		var q: Vector2 = p + Vector2(0.0, d)
		if not GameManager.is_position_blocked_by_walls(q) and not GameManager.is_position_blocked_by_walls(q - body):
			return q
		d += 2.0
	return p


func _necro_summon_squad(kind: String) -> void:
	var cost: int = necro_soul_cost(kind)
	var count: int = mini(necro_unit_cap(kind), necro_souls / maxi(cost, 1))
	if count <= 0:
		return
	necro_souls -= count * cost
	BalanceLogScript.on_util("s:necro_savasci" if kind == "warrior" else "s:necro_okcu", "summon", float(count))
	var dir: Vector2 = _necro_cast_dir()
	var posed: bool = _necro_raise_pose(NecroCommand.pose_dir(dir, _facing_to_vector(facing)))
	var units: Array = []
	for i in count:
		units.append(_spawn_necro_unit(kind, _necro_foot_spot(_necro_clear_end(global_position, global_position + NecroArmyMath.squad_slot(i, count, dir)))))
	_necro_send_raise(units, posed)
	_play_skill_sfx("necro_skeleton")


func is_necro_raising() -> bool:
	return _cast_root_left > 0.0 and is_instance_valid(anim) and NecroRaise.is_raise_anim(String(anim.animation))


func _necro_raise_pose(face_dir: Vector2) -> bool:
	if cadi_ride_host_peer != 0 or not is_instance_valid(anim):
		return false
	if is_necro_raising():
		anim.stop()
	if is_instance_valid(_necro_raise_fx):
		_necro_raise_fx.queue_free()
	_begin_cast_root(NecroRaise.TIME, face_dir, NecroRaise.CLIP)
	if not is_necro_raising():
		return false
	_necro_raise_fx = NecroFxScript.begin_raise(get_tree(), self)
	return true


func _necro_send_raise(units: Array, posed: bool) -> void:
	if not NetworkManager.net_active(self):
		return
	var ids: Array = []
	var spots: Array = []
	var codes: Array = []
	for u: Node2D in units:
		ids.append(str(u.get("network_instance_id")))
		spots.append(u.global_position)
		codes.append(int(u.call("_net_code")))
	NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "necro_order", global_position,
		{"s": "raise", "ids": ids, "d": Vector2.ZERO, "to": spots, "c": codes, "h": posed})


func is_necro_commanding() -> bool:
	return _cast_root_left > 0.0 and is_instance_valid(anim) and NecroCommand.is_command_anim(String(anim.animation))


func _necro_begin_order(kind: String) -> void:
	var units: Array = _necro_ready_units(kind)
	if units.is_empty():
		return
	var dir: Vector2 = _necro_cast_dir()
	_necro_order = {"kind": kind, "units": units, "dir": dir, "t": 0.0}
	if cadi_ride_host_peer == 0:
		_begin_cast_root(NecroCommand.TIME, NecroCommand.pose_dir(dir, _facing_to_vector(facing)), NecroCommand.CLIP)
	if not is_necro_commanding():
		_necro_release_order()
		return
	_necro_order["fx"] = NecroFxScript.begin_command(get_tree(), self, units, dir)
	_necro_send_order("hold", units, dir, [])
	_play_skill_sfx("necro_skull", 1.3)


func _process_necro_order(delta: float) -> void:
	if _necro_order.is_empty():
		return
	if not is_necro_commanding():
		_necro_cancel_order()
		return
	_necro_order["t"] = float(_necro_order["t"]) + delta
	if float(_necro_order["t"]) >= NecroCommand.RELEASE:
		_necro_release_order()


func _necro_cancel_order() -> void:
	var order: Dictionary = _necro_order
	_necro_order = {}
	for u: Variant in order["units"]:
		if is_instance_valid(u):
			u.end_order()
	_necro_set_cooldown(str(order["kind"]), 0.0)


func _necro_release_order() -> void:
	var order: Dictionary = _necro_order
	_necro_order = {}
	var kind: String = str(order["kind"])
	var dir: Vector2 = order["dir"]
	var units: Array = (order["units"] as Array).filter(func(u: Variant) -> bool: return is_instance_valid(u) and u.get("is_dead") != true)
	var tos: Array = []
	if kind == "warrior":
		for u: Node2D in units:
			var to: Vector2 = _necro_clear_end(u.global_position, u.global_position + dir * NecroArmyMath.CHARGE_DIST)
			tos.append(ProjectileRangeScript.clamp_to_owner_vision(to, global_position, get_tree()))
			if has_evo("necro_q4"):
				u.heal_share(NecroArmyMath.EVO_CHARGE_HEAL)
	NecroFxScript.release_command(order.get("fx"), kind, units, dir, tos)
	_necro_send_order("charge" if kind == "warrior" else "barrage", units, dir, tos)
	BalanceLogScript.on_util("s:necro_savasci" if kind == "warrior" else "s:necro_okcu", "order", 1.0)
	_play_skill_sfx("necro_skeleton", 1.15)


func _necro_send_order(step: String, units: Array, dir: Vector2, tos: Array) -> void:
	if not NetworkManager.net_active(self):
		return
	var ids: Array = units.map(func(u: Node) -> String: return str(u.get("network_instance_id")))
	NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "necro_order", global_position, {"s": step, "ids": ids, "d": dir, "to": tos})


func necro_announce_squads(peer: int) -> void:
	for u: Variant in _necro_active_pets:
		if is_instance_valid(u) and u.has_method("can_take_order") and u.get("is_dead") != true:
			NetworkManager.broadcast_pet_spawn.rpc_id(peer, multiplayer.get_unique_id(), str(u.get("scene_file_path")), str(u.get("network_instance_id")))


func _necro_raise_unit(u: Node2D, scene_path: String) -> void:
	u.reset_physics_interpolation()
	_broadcast_necro_pet_spawn(u, scene_path)
	u.play_rise()


func _spawn_necro_unit(kind: String, at: Vector2) -> Node2D:
	var scene: PackedScene = NecroArcherScene if kind == "archer" else NecroWarriorScene
	var u: Node2D = scene.instantiate() as Node2D
	get_tree().current_scene.add_child(u)
	u.global_position = at
	u.setup_from_owner(self, necro_unit_key(kind), INF)
	necro_apply_mods(u)
	u.set("health", u.get("max_health"))
	u.set("shield", u.get("max_shield"))
	_register_necro_pet(u)
	_necro_raise_unit(u, scene.resource_path)
	return u


func _necro_army_unit_fell(u: Node2D) -> void:
	if not is_instance_valid(u) or bool(u.get("expired")) or bool(u.get("reborn_used")):
		return
	if str(u.get("kind")) != "soldier" or not has_evo("necro_r2") or _necro_army_timer <= 0.0:
		return
	_necro_fallen.append({"pos": u.global_position, "key": str(u.get("unit_key")), "t": Time.get_ticks_msec()})
	while _necro_fallen.size() > NECRO_FALLEN_MAX:
		_necro_fallen.pop_front()


func necro_take_fallen(from: Vector2, radius: float) -> Dictionary:
	if _necro_army_timer <= 0.0:
		return {}
	var now: int = Time.get_ticks_msec()
	for i in range(_necro_fallen.size() - 1, -1, -1):
		var rec: Dictionary = _necro_fallen[i]
		if now - int(rec["t"]) > int(NECRO_FALLEN_TTL * 1000.0):
			_necro_fallen.remove_at(i)
			continue
		if from.distance_to(Vector2(rec["pos"])) <= radius:
			_necro_fallen.remove_at(i)
			return rec
	return {}


func necro_reborn(rec: Dictionary) -> void:
	if is_dead or rec.is_empty() or _necro_army_timer <= 0.0:
		return
	var pos: Vector2 = Vector2(rec["pos"])
	BalanceLogScript.on_util("s:necro_ordu", "reborn", 1.0)
	var u: Node2D = _spawn_necro_army_unit(NecroSoldierScene, str(rec.get("key", "common")), pos, _necro_army_timer)
	u.set("reborn_used", true)
	_necro_army.append(u)
	_necro_send_raise([u], false)
	NecroFxScript.spawn_reborn(get_tree(), pos)
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "necro_fx", pos, {"t": "reborn", "to": pos, "g": false})


func _skill_necro_army() -> void:
	_necro_end_army(false)
	var count: int = NecroArmyMath.EVO_ARMY_SIZE if has_evo("necro_r1") else NecroArmyMath.ARMY_SIZE
	var dur: float = NecroArmyMath.EVO_ARMY_DURATION if has_evo("necro_r1") else NecroArmyMath.ARMY_DURATION
	_necro_army_timer = dur
	var posed: bool = _necro_raise_pose(Vector2.ZERO)
	var keys: Array[String] = NecroArmyMath.army_units(count)
	for i in keys.size():
		var at: Vector2 = global_position + NecroArmyMath.army_slot(i, keys.size())
		if GameManager.is_position_blocked_by_walls(at):
			at = global_position
		_necro_army.append(_spawn_necro_army_unit(NecroSoldierScene, keys[i], _necro_foot_spot(at), dur))
	if has_evo("necro_r2"):
		for i in NecroArmyMath.ARMY_MAGE_COUNT:
			var at: Vector2 = global_position + NecroArmyMath.army_mage_slot(i)
			if GameManager.is_position_blocked_by_walls(at):
				at = global_position
			_necro_army.append(_spawn_necro_army_unit(NecroArmyMageScene, "mage", _necro_foot_spot(at), dur))
	if has_evo("necro_rf"):
		_necro_commander = _spawn_necro_army_unit(NecroCommanderScene, "knight", _necro_foot_spot(_necro_clear_end(global_position, global_position + Vector2(0.0, -26.0))), dur)
		_necro_army.append(_necro_commander)
	_necro_send_raise(_necro_army, posed)
	_enter_shaman_totem_cooldown(3)
	BalanceLogScript.on_util("s:necro_ordu", "summon", float(_necro_army.size()))
	_play_skill_sfx("necro_skull")


func _spawn_necro_army_unit(scene: PackedScene, key: String, at: Vector2, dur: float) -> Node2D:
	var u: Node2D = scene.instantiate() as Node2D
	get_tree().current_scene.add_child(u)
	u.global_position = at
	u.setup_from_owner(self, key, dur + 1.0, true)
	if str(u.get("kind")) == "soldier" and u.has_signal("died"):
		u.died.connect(_necro_army_unit_fell.bind(u), CONNECT_ONE_SHOT)
	if is_indoors:
		u.visible = false
		u.process_mode = Node.PROCESS_MODE_DISABLED
	_necro_raise_unit(u, scene.resource_path)
	return u


func _process_necro_army(delta: float) -> void:
	if _necro_army.is_empty():
		return
	_necro_army_timer -= delta
	if _necro_army_timer > 0.0:
		return
	_necro_end_army(true)


func _necro_end_army(refund: bool) -> void:
	var survivors: int = 0
	for u in _necro_army:
		if is_instance_valid(u) and u.get("is_dead") != true:
			if str(u.get("kind")) == "soldier":
				survivors += 1
			u.call("_expire")
	_necro_army.clear()
	_necro_fallen.clear()
	_necro_commander = null
	if refund and survivors > 0 and has_evo("necro_rf"):
		var gained: int = survivors * NecroArmyMath.EVO_COMMANDER_SOUL_PER_SURVIVOR
		necro_souls += gained
		BalanceLogScript.on_util("s:necro_ordu", "souls", float(gained))


func necro_commander_alive() -> bool:
	return is_instance_valid(_necro_commander) and _necro_commander.get("is_dead") != true


func _process_necro(delta: float) -> void:
	if GameManager.selected_char_id != 11:
		return
	_process_necro_army(delta)
	_process_necro_order(delta)


func _necro_active_pet_count() -> int:
	_necro_active_pets = _necro_active_pets.filter(func(p): return is_instance_valid(p))
	return _necro_active_pets.size()

func _register_necro_pet(pet: Node2D) -> void:
	_necro_active_pets.append(pet)
	if is_indoors:
		pet.visible = false
		pet.process_mode = Node.PROCESS_MODE_DISABLED
	if pet.has_signal("died"):
		pet.died.connect(func() -> void:
			_necro_active_pets.erase(pet)
			_necro_on_unit_lost(str(pet.get("kind")))
		, CONNECT_ONE_SHOT)


func _broadcast_necro_pet_spawn(pet: Node2D, scene_path: String) -> void:
	if not NetworkManager.net_active(self):
		return
	var instance_id: String = str(pet.get_instance_id())
	if "network_instance_id" in pet:
		pet.network_instance_id = instance_id
	NetworkManager.broadcast_pet_spawn.rpc(multiplayer.get_unique_id(), scene_path, instance_id)
	if pet.has_signal("died"):
		pet.died.connect(func() -> void:
			if NetworkManager.net_active(self):
				NetworkManager.broadcast_pet_despawn.rpc(multiplayer.get_unique_id(), instance_id)
		)


const TotemShieldScene := preload("res://scenes/totem_shield.tscn")


func _spawn_shaman_totem(scene: PackedScene, scene_path: String, skill_slot: int) -> void:
	if not scene:
		return
	if not _shaman_golem_active:
		_begin_cast_root(CAST_ROOT_TIME, Vector2.ZERO, "pickup_")
	var totem: Node2D = scene.instantiate() as Node2D
	get_tree().current_scene.add_child(totem)
	if totem.has_method("setup_from_player"):
		totem.setup_from_player(self)
	_broadcast_necro_pet_spawn(totem, scene_path)
	if totem.has_signal("died"):
		totem.died.connect(_enter_shaman_totem_cooldown.bind(skill_slot))


func _enter_shaman_totem_cooldown(skill_slot: int) -> void:
	match skill_slot:
		1:
			if skill_state == "active":
				_end_skill_effects()
				skill_state = "cooldown"
				skill_timer = _skill_cooldown
		2:
			if skill2_state == "active":
				_end_skill2_effects()
				skill2_state = "cooldown"
				skill2_timer = _skill2_cooldown
		3:
			if skill3_state == "active":
				_end_skill3_effects()
				skill3_state = "cooldown"
				skill3_timer = _skill3_cooldown


func _skill_shaman_shield_totem() -> void:
	_spawn_shaman_totem(TotemShieldScene, "res://scenes/totem_shield.tscn", 2)
	_enter_shaman_totem_cooldown(2)


const SHAMAN_BOULDER_ID := 27
const ShamanBoulderScene := preload("res://scenes/shaman_boulder.tscn")
var _shaman_boulder: ShamanBoulder = null


func _shaman_boulder_out() -> bool:
	return is_instance_valid(_shaman_boulder) and _shaman_boulder.is_out()


func _shaman_try_boulder() -> void:
	if _shaman_boulder_out():
		if _shaman_boulder.can_recall() and _toggle_close_allowed("skill"):
			_shaman_boulder.recall()
		return
	if skill_state == "ready":
		_activate_skill()


func _skill_shaman_boulder() -> void:
	var input_dir: Vector2 = _in_move()
	var raw_dir: Vector2 = input_dir if input_dir.length() > 0.1 else _facing_to_vector(facing)
	var dir := Vector2.from_angle(roundf(raw_dir.angle() / (PI / 4.0)) * (PI / 4.0))
	_begin_cast_root(CAST_ROOT_TIME, dir, "pickup_")
	var from: Vector2 = global_position + dir * ShamanBoulder.free_distance(global_position, dir, 20.0)
	var distance: float = ShamanBoulder.free_distance(from, dir, ShamanBoulder.ROLL_DISTANCE)
	var boulder: ShamanBoulder = ShamanBoulderScene.instantiate()
	get_tree().current_scene.add_child(boulder)
	boulder.launch(self, from, dir, distance, has_evo("shaman_q1"))
	_shaman_boulder = boulder
	var id: int = boulder.get_instance_id()
	boulder.on_event = _shaman_boulder_event.bind(id)
	_shaman_boulder_event("add", from, {"d": dir, "l": distance, "b": has_evo("shaman_q1")}, id)
	_toggle_mark_opened("skill")
	_enter_shaman_totem_cooldown(1)


func _shaman_boulder_event(op: String, pos: Vector2, data: Dictionary, id: int) -> void:
	if not NetworkManager.net_active(self):
		return
	var msg: Dictionary = data.duplicate()
	msg["op"] = op
	msg["id"] = id
	NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "shaman_kaya", pos, msg)


func _nearest_ally_in_range(max_range: float) -> Node2D:
	var nearest: Node2D = null
	var nearest_dist: float = max_range
	for ally in get_tree().get_nodes_in_group("player_ally"):
		if not is_instance_valid(ally) or _ally_is_down(ally):
			continue
		var d: float = global_position.distance_to(ally.global_position)
		if d <= nearest_dist:
			nearest_dist = d
			nearest = ally
	return nearest


func _lowest_health_ally_in_range(max_range: float, exclude: Array = []) -> Node2D:
	var best: Node2D = null
	var best_ratio: float = 1.0
	for ally in get_tree().get_nodes_in_group("player_ally") + get_tree().get_nodes_in_group(&"healable_npc"):
		if not is_instance_valid(ally) or not ("max_health" in ally) or not ("health" in ally):
			continue
		if exclude.has(ally) or _ally_is_down(ally):
			continue
		if ally.get("max_health") <= 0.0:
			continue
		if global_position.distance_to(ally.global_position) > max_range:
			continue
		var ratio: float = float(ally.get("health")) / float(ally.get("max_health"))
		if best == null or ratio < best_ratio:
			best = ally
			best_ratio = ratio
	return best


func _lowest_shield_ally_in_range(max_range: float) -> Node2D:
	var best: Node2D = null
	var best_ratio: float = 1.0
	for ally in get_tree().get_nodes_in_group("player_ally"):
		if not is_instance_valid(ally) or not ("item_shield_max" in ally) or not ("item_shield_hp" in ally) or _ally_is_down(ally):
			continue
		if ally.get("item_shield_max") <= 0.0:
			continue
		if global_position.distance_to(ally.global_position) > max_range:
			continue
		var ratio: float = float(ally.get("item_shield_hp")) / float(ally.get("item_shield_max"))
		if best == null or ratio < best_ratio:
			best = ally
			best_ratio = ratio
	return best


func _owned_shield_type_key() -> String:
	return ShieldEnchantDefs.owned_type()


func _active_shield_type_data() -> Dictionary:
	return ShieldEnchantDefs.stats()


func _active_shield_regen_rate() -> float:
	return float(_active_shield_type_data().get("regen", 0.0))


func _shield_hit_regen_delay() -> float:
	var t: Dictionary = _active_shield_type_data()
	if t.is_empty() or bool(t.get("always_regen", false)):
		return 0.0
	return max(SHIELD_REGEN_DELAY_FLOOR, float(t["delay"]) - item_shield_delay_reduction)


func _recompute_shield_protection() -> void:
	var t: Dictionary = _active_shield_type_data()
	var base_absorption: float = float(t.get("absorption", 0.0))
	shield_protection = clamp(base_absorption + shield_protection_bonus, 0.0, SHIELD_PROTECTION_CAP)


func refresh_shield_stats() -> void:
	var t: Dictionary = _active_shield_type_data()
	_recompute_shield_protection()
	if t.is_empty():
		item_shield_max = 0.0
		item_shield_hp = 0.0
		item_shield_changed.emit(0.0, 0.0)
		return
	var new_max: float = (float(t["power"]) + item_shield_power_flat) * (1.0 + shield_max_percent) * (1.0 + pixie_form)
	if has_passive("ahenk_bastiyonu"):
		new_max += max_health * Items.frac("ahenk_bastiyonu", "ratio")
		_bastion_last_max_hp = max_health
	if item_shield_max <= 0:
		item_shield_hp = 0.0
	else:
		item_shield_hp += (new_max - item_shield_max)
	item_shield_hp = clamp(item_shield_hp, 0.0, new_max)
	item_shield_max = new_max
	item_shield_changed.emit(item_shield_hp, item_shield_max)
	if not ShieldEnchantDefs.can_toggle():
		set_mana_shield(true)


func _stat_regen_amount() -> float:
	var stat_regen: float = heal_regen_card_bonus + item_health_regen
	if item_vitamin_regen_timer > 0.0:
		stat_regen += item_vitamin_regen_bonus
	if has_passive("anka_kusunun_kalbi") and health < max_health * Items.frac("anka_kusunun_kalbi", "hp"):
		stat_regen *= Items.val("anka_kusunun_kalbi", "mult")
	if _mt.has("agir_zirh"):
		stat_regen *= 1.0 - _mt_v("agir_zirh", "regen")
	return stat_regen * (1.0 + pixie_form)


func get_health_regen_per_sec() -> float:
	if is_safe_zone_frozen():
		return 0.0
	return (_stat_regen_amount() / STAT_REGEN_INTERVAL + heal_regen_bonus * (1.0 + pixie_form)) * heal_power_mult() + _meta_breath_rate()


func get_shield_regen_per_sec() -> float:
	if item_shield_max <= 0:
		return -1.0
	if is_safe_zone_frozen():
		return 0.0
	return _shield_passive_regen_rate() * _shield_regen_live_mult()


func _shield_passive_regen_rate() -> float:
	var flat_regen: float = item_shield_regen_flat * (0.5 if ShieldEnchantDefs.owned_type() == "shield_savas" else 1.0)
	return (_active_shield_regen_rate() + flat_regen) * (1.0 + item_shield_regen_percent) * (1.0 + pixie_form) * heal_power_mult()


func _shield_regen_live_mult() -> float:
	var ability_slow_mult: float = ABILITY_SLOW_MULT if item_shield_ability_slow_timer > 0.0 else 1.0
	var combat_mult: float = SAVAS_COMBAT_REGEN_MULT if _shield_combat_timer > 0.0 and ShieldEnchantDefs.owned_type() == "shield_savas" else 1.0
	return ability_slow_mult * combat_mult * _meta_shield_regen_mult()


func _process_regen(delta: float) -> void:
	var stat_regen: float = _stat_regen_amount()
	if not _meta_breath_heals.is_empty():
		_health_regen_tick_pending += _meta_breath_step(delta)
	if stat_regen > 0.0 and health < max_health:
		_health_regen_tick_pending += stat_regen / STAT_REGEN_INTERVAL * heal_power_mult() * delta
	var total_regen: float = heal_regen_bonus * (1.0 + pixie_form) * heal_power_mult()
	if total_regen > 0 and health < max_health:
		_health_regen_tick_pending += total_regen * delta

	_health_regen_tick_timer += delta
	if _health_regen_tick_timer < HEALTH_REGEN_TICK_INTERVAL:
		return
	_health_regen_tick_timer = 0.0
	if _health_regen_tick_pending <= 0.0:
		return
	var healed: float = min(_health_regen_tick_pending, max_health - health)
	_health_regen_tick_pending = 0.0
	if healed > 0.0:
		health += healed
		health_changed.emit(health, max_health)


func _process_skill(delta: float) -> void:
	if skill_state != "ready":
		skill_total_elapsed += delta
	if skill_state == "cooldown" and skill_timer <= 0.0:
		skill_timer = 0.01
	if skill_timer <= 0:
		return
	skill_timer -= delta
	if skill_timer > 0:
		return
	if skill_state == "active":
		_end_skill_effects()
		skill_state = "cooldown"
		skill_timer = _skill_cooldown
	elif skill_state == "cooldown":
		skill_state = "ready"
		skill_timer = 0.0
		skill_total_elapsed = _skill_duration + _skill_cooldown


func get_skill_progress() -> float:
	if skill_state == "ready":
		return 1.0
	return clamp(skill_total_elapsed / (_skill_duration + _skill_cooldown), 0.0, 1.0)


func is_skill_active() -> bool:
	return skill_state == "active"


func get_skill_active_fraction() -> float:
	if skill_state != "active" or _skill_duration <= 0.0:
		return 0.0
	return clamp(skill_timer / _skill_duration, 0.0, 1.0)


func get_necro_souls() -> int:
	return necro_souls


func get_skill_character_id() -> int:
	if "selected_character" in GameManager:
		return GameManager.selected_character
	return 1


func _process_skill2(delta: float) -> void:
	if skill2_state != "ready":
		skill2_total_elapsed += delta
	if skill2_state == "cooldown" and skill2_timer <= 0.0:
		skill2_timer = 0.01
	if skill2_timer <= 0:
		return
	skill2_timer -= delta
	if skill2_timer > 0:
		return
	if skill2_state == "active":
		if _oakley_holding and _oakley_renew_hold():
			return
		_end_skill2_effects()
		skill2_state = "cooldown"
		skill2_timer = _skill2_cooldown
	elif skill2_state == "cooldown":
		skill2_state = "ready"
		skill2_timer = 0.0
		skill2_total_elapsed = _skill2_duration + _skill2_cooldown


func get_skill2_progress() -> float:
	if GameManager.selected_char_id == 4:
		var cd: float = float(_skill2_timing_for(get_skill2_id()).get("cooldown", DEFAULT_SKILL2_COOLDOWN))
		if cd <= 0.0:
			return 1.0
		return clamp(1.0 - (_buyucu_variation_cooldowns[buyucu_variation] / cd), 0.0, 1.0)
	if get_skill2_id() == 0:
		return 1.0
	if skill2_state == "ready":
		return 1.0
	return clamp(skill2_total_elapsed / (_skill2_duration + _skill2_cooldown), 0.0, 1.0)


func is_skill2_active() -> bool:
	if GameManager.selected_char_id == 4:
		return BUYUCU_SET_E_VARIATIONS[buyucu_variation_set] == 2 and (_buyucu_cast_kind == 2 or not _buyucu_active_tornadoes.is_empty())
	return skill2_state == "active"


func get_skill2_active_fraction() -> float:
	if GameManager.selected_char_id == 4:
		return 0.0
	if skill2_state != "active" or _skill2_duration <= 0.0:
		return 0.0
	return clamp(skill2_timer / _skill2_duration, 0.0, 1.0)


func get_skill2_id() -> int:
	if GameManager.selected_char_id == 4:
		return BUYUCU_VARIATION_SKILL2_IDS[BUYUCU_SET_E_VARIATIONS[buyucu_variation_set]]
	var def: Dictionary = Characters.get_def(GameManager.selected_char_id)
	return def.get("skill2", 0)


func _process_skill3(delta: float) -> void:
	if skill3_state != "ready":
		skill3_total_elapsed += delta
	if skill3_state == "cooldown" and skill3_timer <= 0.0:
		skill3_timer = 0.01
	if skill3_timer <= 0:
		return
	skill3_timer -= delta
	if skill3_timer > 0:
		return
	if skill3_state == "active":
		_end_skill3_effects()
		skill3_state = "cooldown"
		skill3_timer = _skill3_cooldown
	elif skill3_state == "cooldown":
		skill3_state = "ready"
		skill3_timer = 0.0
		skill3_total_elapsed = _skill3_duration + _skill3_cooldown


func get_skill3_progress() -> float:
	if GameManager.selected_char_id == 4:
		var cd: float = float(_skill2_timing_for(get_skill3_id()).get("cooldown", DEFAULT_SKILL2_COOLDOWN))
		if cd <= 0.0:
			return 1.0
		return clamp(1.0 - (_buyucu_variation_cooldowns[BUYUCU_SET_R_VARIATIONS[buyucu_variation_set]] / cd), 0.0, 1.0)
	if get_skill3_id() == 0:
		return 1.0
	if skill3_state == "ready":
		return 1.0
	return clamp(skill3_total_elapsed / (_skill3_duration + _skill3_cooldown), 0.0, 1.0)


func is_skill3_active() -> bool:
	if GameManager.selected_char_id == 4:
		return BUYUCU_SET_R_VARIATIONS[buyucu_variation_set] == 3 and _buyucu_meteor_channel_active
	return skill3_state == "active"


func get_skill3_active_fraction() -> float:
	if GameManager.selected_char_id == 4:
		if is_skill3_active() and BUYUCU_METEOR_CHANNEL_TIME > 0.0:
			return clamp(_buyucu_meteor_channel_timer / BUYUCU_METEOR_CHANNEL_TIME, 0.0, 1.0)
		return 0.0
	if skill3_state != "active" or _skill3_duration <= 0.0:
		return 0.0
	return clamp(skill3_timer / _skill3_duration, 0.0, 1.0)


func get_skill3_id() -> int:
	if GameManager.selected_char_id == 4:
		return BUYUCU_VARIATION_SKILL2_IDS[BUYUCU_SET_R_VARIATIONS[buyucu_variation_set]]
	var def: Dictionary = Characters.get_def(GameManager.selected_char_id)
	return def.get("skill3", 0)


func get_skill_display() -> String:
	match skill_state:
		"ready":
			return "Ulti: HAZIR (R)"
		"active":
			return Loc.t("Ulti AKTİF (%.0fs)") % skill_timer
		_:
			return Loc.t("Ulti bekleniyor (%.0fs)") % skill_timer


func get_skill2_display() -> String:
	match skill2_state:
		"ready":
			return "Temel: HAZIR (E)"
		"active":
			return Loc.t("Temel AKTİF (%.0fs)") % skill2_timer
		_:
			return Loc.t("Temel bekleniyor (%.0fs)") % skill2_timer


func _update_facing(input_direction: Vector2) -> void:
	facing = CharAnim.steer_facing(facing, input_direction)


const RUN_ANIM_SPEED_RATIO := 1.25
## Koşma/yürüme kuralı (kullanıcı 2026-12-16): son vurduğu/yediği hasardan bu kadar ms sonrasına kadar "savaşta".
const RUN_ANIM_COMBAT_MSEC := 3000
const RUN_ANIM_SPEED_EPS := 0.001
var _run_combat_until_msec: int = 0
var _run_seen_damage_dealt: float = 0.0
var _run_seen_damage_taken: float = 0.0
const WALK_ANIM_SPEED_SCALE_MIN := 0.7
const WALK_ANIM_SPEED_SCALE_MAX := RUN_ANIM_SPEED_RATIO
var _anim_base_speed: float = 300.0
var _always_walk: bool = false
var _run_anim_speed_ratio: float = RUN_ANIM_SPEED_RATIO
var _melee: bool = false
var lifesteal_percent: float = 0.0
var lifesteal_blocked: bool = false
var lifesteal_tick_mult: float = 1.0
var thorns_reflect_percent: float = 0.0
var low_hp_damage_reduction: float = 0.0
var low_hp_threshold: float = 0.0


func _low_hp_passive_active() -> bool:
	return low_hp_damage_reduction > 0.0 and max_health > 0.0 and health / max_health < low_hp_threshold and not is_dead and not is_downed

var damage_redirect_percent: float = 0.0
var damage_redirect_peer_id: int = 0
var damage_redirect_timer: float = 0.0
func has_active_damage_redirect_barrier() -> bool:
	return damage_redirect_percent > 0.0 and damage_redirect_peer_id > 0


var _local_barrier_link_fx: Node2D = null

func _refresh_local_barrier_link_visual() -> void:
	var active: bool = has_active_damage_redirect_barrier()
	if active:
		if not _local_barrier_link_fx or not is_instance_valid(_local_barrier_link_fx):
			_local_barrier_link_fx = Node2D.new()
			_local_barrier_link_fx.set_script(load("res://scripts/fx_paladin_barrier_link.gd"))
			add_child(_local_barrier_link_fx)
	elif _local_barrier_link_fx and is_instance_valid(_local_barrier_link_fx):
		_local_barrier_link_fx.call("dismiss")
		_local_barrier_link_fx = null


const PALADIN_BARRIER_BREAK_RANGE := 400.0
const PALADIN_BARRIER_ALLY_SAFETY_RANGE := 550.0

func _process_damage_redirect_range_check(delta: float) -> void:
	if damage_redirect_peer_id <= 0:
		return
	damage_redirect_timer -= delta
	if damage_redirect_timer <= 0.0:
		damage_redirect_percent = 0.0
		damage_redirect_peer_id = 0
		return
	var source: Node2D = _damage_redirect_knight()
	if source == null or global_position.distance_to(source.global_position) > PALADIN_BARRIER_ALLY_SAFETY_RANGE:
		damage_redirect_percent = 0.0
		damage_redirect_peer_id = 0


func _damage_redirect_knight() -> Node2D:
	for rp in get_tree().get_nodes_in_group("remote_players"):
		if is_instance_valid(rp) and "peer_id" in rp and int(rp.peer_id) == damage_redirect_peer_id:
			return rp
	return null


const SOVALYE_ECHO_MIN_INTERVAL := 0.15
const SOVALYE_ECHO_BIG_RATIO := 0.12
const FxSovalyeEchoScript := preload("res://scripts/fx_sovalye_echo.gd")
var _sovalye_echo_next_msec: int = 0

func _sovalye_echo_fx(source: Node2D, hit_amount: float) -> void:
	var now: int = Time.get_ticks_msec()
	if now < _sovalye_echo_next_msec:
		return
	var knight: Node2D = _damage_redirect_knight()
	if knight == null:
		return
	_sovalye_echo_next_msec = now + int(SOVALYE_ECHO_MIN_INTERVAL * 1000.0)
	var angle: float = (global_position - knight.global_position).angle()
	if source != null and is_instance_valid(source):
		angle = (source.global_position - global_position).angle()
	var big: bool = hit_amount >= max_health * SOVALYE_ECHO_BIG_RATIO
	var fx := FxSovalyeEchoScript.new()
	get_tree().current_scene.add_child(fx)
	fx.setup(self, knight, angle, big)
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	NetworkManager.send_player_vfx(my_id, "sovalye_echo", global_position, {"k": damage_redirect_peer_id, "a": angle, "b": big})


## Yaratık yavaşlatması ya da normal hızın altı -> daima yürü; aksi halde savaşta koş, savaş dışında
## yalnız hız bonusu eşiğin (%15) üstündeyse koş. speed_ratio = anlık hız / karakterin normal hızı.
static func wants_run_anim(speed_ratio: float, in_combat: bool, slowed: bool, bonus_ratio: float) -> bool:
	if slowed or speed_ratio < 1.0 - RUN_ANIM_SPEED_EPS:
		return false
	return in_combat or speed_ratio > bonus_ratio + RUN_ANIM_SPEED_EPS


func _track_run_combat() -> void:
	if match_damage_dealt > _run_seen_damage_dealt or match_damage_taken > _run_seen_damage_taken:
		_run_combat_until_msec = Time.get_ticks_msec() + RUN_ANIM_COMBAT_MSEC
	_run_seen_damage_dealt = match_damage_dealt
	_run_seen_damage_taken = match_damage_taken


func _update_animation(is_moving: bool) -> void:
	_track_run_combat()
	if _play_korsan_leap_clip():
		return
	if _play_cc_anim():
		return
	if _play_matthew_daze_anim():
		return
	if intro_seat_face != "":
		if is_moving or is_dead:
			intro_seat_face = ""
		else:
			var seat_anim: String = CharAnim.pick(anim.sprite_frames, [CadiMath.RIDE_ANIM_PREFIX + intro_seat_face, "idle_" + intro_seat_face])
			if seat_anim != "":
				if anim.animation != seat_anim:
					anim.play(seat_anim)
				anim.speed_scale = 1.0
				return
	if _cadi_broom_active or cadi_ride_host_peer != 0:
		var ride_anim: String = CharAnim.pick(anim.sprite_frames, [CadiMath.RIDE_ANIM_PREFIX + facing, "idle_" + facing])
		if ride_anim != "":
			if anim.animation != ride_anim:
				anim.play(ride_anim)
			anim.speed_scale = 1.0
			return
	if (_pembe_r_active or _pembe_e_active) and not is_dead:
		var pembe_clip: String = _pembe_anim_clip()
		if anim.sprite_frames and anim.sprite_frames.has_animation(pembe_clip):
			var pushing: bool = PembeMath.is_push_clip(pembe_clip)
			if anim.animation != pembe_clip or (pushing and _pembe_push_restart):
				var keep: bool = not pushing and PembeMath.is_fly_clip(str(anim.animation)) and not PembeMath.is_push_clip(str(anim.animation))
				var fr: int = anim.frame
				var prog: float = anim.frame_progress
				anim.play(pembe_clip)
				if pushing:
					anim.set_frame_and_progress(0, 0.0)
				elif keep:
					anim.set_frame_and_progress(fr, prog)
			_pembe_push_restart = false
			anim.speed_scale = PembeMath.push_speed(pembe_salvo_interval()) if pushing and not _pembe_r_active else 1.0
			return
	if _oakley_holding and not is_dead:
		var kok_clip: String = OakleyHandIvy.HOLD_PREFIX + facing
		if anim.sprite_frames and anim.sprite_frames.has_animation(kok_clip):
			if anim.animation != kok_clip:
				anim.play(kok_clip)
			anim.speed_scale = 1.0
			return
	if _pembe_charging and not is_dead:
		var hold_clip: String = PembeMath.WALL_HOLD_PREFIX + facing
		if anim.sprite_frames and anim.sprite_frames.has_animation(hold_clip):
			if anim.animation != hold_clip:
				anim.play(hold_clip)
			anim.speed_scale = 1.0
			return
	if house_focus and not is_moving and not is_dead and not is_downed:
		var odak_anim: String = HouseFocusFx.ANIM_PREFIX + facing
		if anim.sprite_frames and anim.sprite_frames.has_animation(odak_anim):
			if anim.animation != odak_anim:
				anim.play(odak_anim)
			anim.speed_scale = 1.0
			return
	if paladin_zone_active and not is_dead:
		var bariyer_anim: String = PaladinDome.ANIM_PREFIX + facing
		if anim.sprite_frames and anim.sprite_frames.has_animation(bariyer_anim):
			if anim.animation != bariyer_anim:
				anim.play(bariyer_anim)
			anim.speed_scale = 1.0
			return
	if _buyucu_meteor_channel_active and not is_dead and not is_downed and _play_buyucu_meteor_anim(is_moving):
		return
	if _vampir_bat_form_active:
		var bat_anim: String = VampirMath.BAT_ANIM_PREFIX + facing
		if anim.sprite_frames and anim.sprite_frames.has_animation(bat_anim):
			if anim.animation != bat_anim:
				anim.play(bat_anim)
			anim.speed_scale = 1.0
			anim.scale = char_base_anim_scale * VampirMath.BAT_FORM_SCALE_MULT * _pet_size_mult
			return
	if (_shaman_golem_active or _golem_unform_left > 0.0) and _update_shaman_golem_animation(is_moving):
		return
	if _talon_dashing and _play_dash_pose(_talon_dash_pose_dir):
		return
	if Time.get_ticks_msec() < _assasin_dash2_moving_until_msec and _play_dash_pose(_assasin_dash_pose_dir):
		return
	if _matthew_q_dashing and _play_matthew_q_pose():
		return
	if _play_arashi_pose():
		return
	if _play_pixie_fly():
		return
	if _ninja_dashing and _play_dash_pose(facing):
		return
	if _play_melek_glide(is_moving):
		return
	if _dmc_e_active and anim.sprite_frames != null and anim.sprite_frames.has_animation("run_" + facing):
		if anim.animation != "run_" + facing:
			anim.play("run_" + facing)
		anim.speed_scale = DMC_RUN_ANIM_SPEED
		return
	var current := String(anim.animation)
	if CharAnim.is_action_anim(current) and anim.is_playing():
		anim.speed_scale = 1.0
		return
	if _hadime_q_active and _play_hadime_read_anim():
		return
	if _reading_ui_active and not is_moving and _play_reading_anim():
		return
	if _mining_active and _play_mining_anim():
		return
	if chop_face != "" and not is_moving and not is_dead and not is_downed and _play_chop_anim():
		return
	var prefix := "idle_"
	var effective_speed: float = speed
	if is_moving:
		effective_speed = get_effective_move_speed()
		var slowed: bool = _move_slow_left > 0.0 ## yaratık yavaşlatması; taş yavaşlatması da buradan geçer
		var speed_ratio: float = effective_speed / _anim_base_speed
		var matthew_haste_running: bool = is_skill2_active() and get_skill2_id() == 21 and not slowed \
			and speed_ratio >= 1.0 - RUN_ANIM_SPEED_EPS
		var in_combat: bool = Time.get_ticks_msec() < _run_combat_until_msec
		if matthew_haste_running or (not _always_walk and wants_run_anim(speed_ratio, in_combat, slowed, _run_anim_speed_ratio)):
			prefix = "run_"
		else:
			prefix = "walk_"
		if anim.sprite_frames and not anim.sprite_frames.has_animation(prefix + facing):
			prefix = "run_" if prefix == "walk_" else "walk_"
	var target_anim := prefix + facing
	if anim.animation != target_anim:
		anim.play(target_anim)
	anim.speed_scale = clampf(effective_speed / _anim_base_speed, WALK_ANIM_SPEED_SCALE_MIN, WALK_ANIM_SPEED_SCALE_MAX) if prefix == "walk_" else 1.0


func _play_buyucu_meteor_anim(is_moving: bool) -> bool:
	if CharAnim.is_cast_anim(String(anim.animation)) and anim.is_playing() and anim.frame < CharAnim.METEOR_RAISE_FRAME:
		anim.speed_scale = 1.0
		return true
	var clip: String = (CharAnim.METEOR_WALK_PREFIX if is_moving else CharAnim.METEOR_PREFIX) + facing
	if anim.sprite_frames == null or not anim.sprite_frames.has_animation(clip):
		return false
	if anim.animation != clip:
		anim.play(clip)
	anim.speed_scale = clampf(get_effective_move_speed() / _anim_base_speed, WALK_ANIM_SPEED_SCALE_MIN, WALK_ANIM_SPEED_SCALE_MAX) if is_moving else 1.0
	return true


var _paladin_lev_on: bool = false
var _paladin_lev_t: float = 0.0


func _process_paladin_levitate(delta: float) -> void:
	if not is_instance_valid(anim):
		return
	if PaladinDome.is_anim(String(anim.animation)):
		if not _paladin_lev_on:
			_paladin_lev_on = true
			_paladin_lev_t = 0.0
		_paladin_lev_t += delta
		anim.offset = cadi_base_offset + PaladinDome.levitate_offset(_paladin_lev_t)
	elif _paladin_lev_on:
		_paladin_lev_on = false
		anim.offset = cadi_base_offset


const MINE_START_DELAY := 0.3
const MINE_STILL_SPEED := 12.0
const MINE_SOUND := preload("res://assets/audio/gold_pickup.mp3")
const MINE_SOUND_DB := -10.0
var _mining_active: bool = false
var _mine_still_time: float = 0.0
var _mine_site: Dictionary = {}
var _mine_point: Vector2 = Vector2.ZERO
var _mine_last_frame: int = -1


func _mining_possible() -> bool:
	if is_dead or is_downed or not is_instance_valid(anim) or anim.sprite_frames == null:
		return false
	if _cadi_broom_active or cadi_ride_host_peer != 0 or _vampir_bat_form_active or _shaman_golem_active or _golem_unform_left > 0.0 or _matthew_ball_active \
			or _pembe_e_active or _pembe_r_active or _pembe_charging or _oakley_holding:
		return false
	if _hadime_ghost_active or _hadime_q_active or _reading_ui_active or _paladin_movement_locked or _menu_input_locked or is_chat_typing:
		return false
	if _talon_dashing or _matthew_q_dashing or is_buyucu_channeling or is_buyucu_hand_casting() or _buyucu_nova_focus_timer > 0.0 or _melek_ascending() or _knockback_velocity.length() > 20.0:
		return false
	return anim.sprite_frames.has_animation(CharAnim.MINE_ANIM_PREFIX + facing)


func _process_mining(delta: float) -> void:
	var near: Dictionary = {}
	var feet: Vector2 = global_position + Vector2(0.0, DepthOccludersFeet.FEET_OFFSET)
	if _mining_possible() and get_real_velocity().length() < MINE_STILL_SPEED:
		near = MineSites.nearest(GameManager.get_forest_layer(), feet)
	if near.is_empty():
		_mine_still_time = 0.0
		_mining_active = false
		_mine_last_frame = -1
		return
	_mine_still_time += delta
	if _mine_still_time < MINE_START_DELAY:
		return
	_mine_site = near["site"]
	_mine_point = near["point"]
	var to_ore: Vector2 = _mine_point - feet
	if to_ore.length() < 2.0:
		to_ore = (_mine_site["bounds"] as Rect2).get_center() - feet
	if absf(to_ore.x) > absf(to_ore.y) * 1.3:
		facing = "right" if to_ore.x > 0.0 else "left"
	elif absf(to_ore.y) > absf(to_ore.x) * 1.3:
		facing = "up" if to_ore.y < 0.0 else "down"
	_mining_active = true
	if String(anim.animation) == CharAnim.MINE_ANIM_PREFIX + facing:
		if anim.frame == CharAnim.MINE_HIT_FRAME and _mine_last_frame != CharAnim.MINE_HIT_FRAME:
			_mine_hit()
		_mine_last_frame = anim.frame
	else:
		_mine_last_frame = -1


var chop_face: String = ""


func _play_chop_anim() -> bool:
	facing = chop_face
	var clip: String = CharAnim.CHOP_PREFIX + chop_face
	if not (anim.sprite_frames and anim.sprite_frames.has_animation(clip)):
		return false
	if anim.animation != clip or not anim.is_playing():
		anim.play(clip)
	anim.speed_scale = CharAnim.CHOP_SPEED
	return true


func _play_mining_anim() -> bool:
	var clip: String = CharAnim.MINE_ANIM_PREFIX + facing
	if not (anim.sprite_frames and anim.sprite_frames.has_animation(clip)):
		return false
	if anim.animation != clip or not anim.is_playing():
		anim.play(clip)
	anim.speed_scale = CharAnim.MINE_ANIM_SPEED
	return true


func _mine_hit() -> void:
	var amount: int = MineSites.gold_per_hit(_mine_site)
	GameManager.gold += amount
	MineWorld.report_hit(get_tree(), int(_mine_site["index"]))
	var palette: String = "ore_gray" if bool(_mine_site.get("gray", false)) else "ore_copper"
	PixelDrawScript.spawn_burst(get_tree().current_scene, _mine_point, palette, 7, 70.0, 0.35)
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "pixel_burst", _mine_point, {"palette": palette, "count": 7, "speed": 70.0, "life": 0.35})
	var sfx := AudioStreamPlayer2D.new()
	sfx.stream = MINE_SOUND
	sfx.volume_db = MINE_SOUND_DB
	sfx.pitch_scale = randf_range(0.95, 1.1)
	get_tree().current_scene.add_child(sfx)
	sfx.global_position = _mine_point
	sfx.finished.connect(sfx.queue_free)
	sfx.play()


const HURT_ANIM_MIN_INTERVAL_MSEC := 1000
var _last_hurt_anim_msec: int = -999999
var _reading_ui_active: bool = false


func _play_action_anim(clip: String) -> void:
	if oakley_channeling():
		return
	if _golem_unform_left > 0.0 or (_shaman_golem_active and not ShamanGolemMath.is_golem_anim(clip)):
		return
	anim.speed_scale = 1.0
	anim.play(clip)


func _cast_anim_name() -> String:
	if not is_instance_valid(anim):
		return ""
	return CharAnim.pick(anim.sprite_frames, CharAnim.cast_candidates(facing))


func _play_cast_animation() -> void:
	_notify_enchants_skill_used()
	var clip: String = _cast_anim_name()
	if clip != "":
		_play_action_anim(clip)


const CAST_ROOT_TIME := 0.4
var _cast_root_left: float = 0.0


func _begin_cast_root(duration: float, face_dir: Vector2 = Vector2.ZERO, clip: String = "") -> void:
	if is_dead or is_downed:
		return
	if face_dir.length_squared() > 0.0001:
		facing = CharAnim.facing_of(face_dir)
	_cast_root_left = maxf(_cast_root_left, duration)
	velocity = Vector2.ZERO
	if clip == "" or not is_instance_valid(anim):
		return
	var cands: Array = CharAnim.cast_candidates(facing) if clip == "cast" else [clip + facing]
	var clip_name: String = CharAnim.pick(anim.sprite_frames, cands)
	if clip_name == "" and clip != "cast":
		clip_name = CharAnim.pick(anim.sprite_frames, CharAnim.cast_candidates(facing))
	if clip_name != "":
		_play_action_anim(clip_name)


func is_cast_rooted() -> bool:
	return _cast_root_left > 0.0


func _cast_hand_pos(toward: Vector2 = Vector2.ZERO, table: Dictionary = CharAnim.HAND_ART_PX) -> Vector2:
	if not is_instance_valid(anim) or anim.sprite_frames == null:
		return global_position
	var frame_size := Vector2(48.0, 48.0)
	var tex: Texture2D = anim.sprite_frames.get_frame_texture(anim.animation, anim.frame) if anim.sprite_frames.has_animation(anim.animation) else null
	if tex:
		frame_size = tex.get_size()
	var art: Vector2 = CharAnim.hand_art_px(facing, toward.x - global_position.x, table)
	return anim.to_global(anim.offset + art + Vector2(0.5, 0.5) - frame_size * 0.5)


func _play_hurt_animation() -> void:
	if _vampir_bat_form_active or _pembe_e_active or _pembe_r_active or _pembe_charging or _oakley_holding or _korsan_leaping or is_vampir_draining() or is_hadime_ritual() or is_melek_bonding() or is_necro_commanding() or is_necro_raising() or is_buyucu_hand_casting() or _buyucu_meteor_channel_active or not is_instance_valid(anim):
		return
	if is_stunned or _cc_flung:
		return
	var now_msec: int = Time.get_ticks_msec()
	if now_msec - _last_hurt_anim_msec < HURT_ANIM_MIN_INTERVAL_MSEC:
		return
	var clip: String = CharAnim.pick(anim.sprite_frames, ["hurt_" + facing])
	if clip == "":
		return
	_last_hurt_anim_msec = now_msec
	_play_action_anim(clip)


func on_food_picked_up() -> void:
	if is_dead or is_downed or _vampir_bat_form_active or is_vampir_draining() or is_hadime_ritual() or is_melek_bonding() or is_necro_commanding() or is_necro_raising() or is_buyucu_hand_casting() or _buyucu_meteor_channel_active or not is_instance_valid(anim):
		return
	var clip: String = CharAnim.pick(anim.sprite_frames, ["eat_" + facing])
	if clip != "":
		_play_action_anim(clip)


func _play_reading_anim() -> bool:
	if is_dead or is_downed or _vampir_bat_form_active or _shaman_golem_active or _golem_unform_left > 0.0 or not is_instance_valid(anim):
		return false
	var read_name: String = "read_" + facing
	if not (anim.sprite_frames and anim.sprite_frames.has_animation(read_name)):
		return false
	if anim.animation != read_name or not anim.is_playing():
		anim.play(read_name)
	anim.speed_scale = 1.0
	return true


const READ_MIN_MSEC := 1000
const READ_AFTER_CLOSE_MSEC := 500
var _reading_started_msec: int = 0
var _reading_release_token: int = 0
var _reading_screen_open: bool = false


func _reading_filter_input(input_direction: Vector2) -> Vector2:
	if not _reading_ui_active:
		return input_direction
	if _reading_screen_open:
		return Vector2.ZERO
	if input_direction.length() > 0.1:
		_reading_release_token += 1
		_finish_reading()
	return input_direction


func set_reading_ui_active(active: bool) -> void:
	_reading_screen_open = active
	if active:
		_reading_release_token += 1
		if _reading_ui_active:
			return
		_reading_ui_active = true
		_reading_started_msec = Time.get_ticks_msec()
		if not is_instance_valid(anim) or not anim.sprite_frames:
			return
		if _play_reading_anim():
			anim.process_mode = Node.PROCESS_MODE_ALWAYS
		return
	if not _reading_ui_active:
		return
	var remaining_msec: int = maxi(READ_AFTER_CLOSE_MSEC, READ_MIN_MSEC - (Time.get_ticks_msec() - _reading_started_msec))
	if remaining_msec > 0 and is_inside_tree():
		_reading_release_token += 1
		var token: int = _reading_release_token
		get_tree().create_timer(float(remaining_msec) / 1000.0, true).timeout.connect(func() -> void:
			if is_instance_valid(self) and token == _reading_release_token:
				_finish_reading())
		return
	_finish_reading()


func _finish_reading() -> void:
	if not _reading_ui_active:
		return
	_reading_ui_active = false
	if not is_instance_valid(anim) or not anim.sprite_frames:
		return
	anim.process_mode = Node.PROCESS_MODE_INHERIT
	if String(anim.animation).begins_with("read_"):
		var idle_name: String = "idle_" + facing
		if anim.sprite_frames.has_animation(idle_name):
			anim.play(idle_name)


var _fire_sound_home: Vector2 = Vector2.INF


func _on_weapon_fired(_direction: Vector2, weapon: Node = null) -> void:
	if is_dead:
		return
	if _melee:
		return
	var rim_fire: bool = weapon != null and is_instance_valid(weapon) and weapon.has_method("is_on_dome_rim") and weapon.is_on_dome_rim()
	var beam_weapon: bool = weapon != null and is_instance_valid(weapon) and weapon.get("continuous_beam") == true
	if fire_sound and not beam_weapon:
		if _fire_sound_home == Vector2.INF:
			_fire_sound_home = fire_sound.position
		if rim_fire:
			fire_sound.global_position = (weapon as Node2D).global_position
		else:
			fire_sound.position = _fire_sound_home
		AudioBuses.route_rim_sound(fire_sound, rim_fire)
		fire_sound.pitch_scale = randf_range(0.92, 1.08)
		fire_sound.play()

	if anim:
		var tw := create_tween()
		tw.tween_property(anim, "scale", anim.scale * 1.12, 0.06)
		tw.tween_property(anim, "scale", char_base_anim_scale * _pet_size_mult, 0.08)

	if NetworkManager.net_active(self) and not beam_weapon and fire_sound and fire_sound.stream and fire_sound.stream.resource_path != "":
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "weapon_sound", fire_sound.global_position if rim_fire else global_position, {
			"sound_path": fire_sound.stream.resource_path,
			"pitch": fire_sound.pitch_scale,
			"rim": rim_fire,
			"volume_db": fire_sound.volume_db,
		})


var brush_state: int = 0
const BrushRingFxScript := preload("res://scripts/brush_ring_fx.gd")
var _brush_ring: Sprite2D = null


func set_brush_state(state: int) -> void:
	brush_state = state
	_apply_body_alpha()
	if overhead_bar != null:
		overhead_bar.set_brush_state(state)
	if state != 0 and (_brush_ring == null or not is_instance_valid(_brush_ring)):
		_brush_ring = BrushRingFxScript.new()
		add_child(_brush_ring)
	if _brush_ring != null and is_instance_valid(_brush_ring):
		_brush_ring.show_state(state)


var _pet_cover_fade: float = 1.0


func set_pet_cover_fade(f: float) -> void:
	_pet_cover_fade = clampf(f, 0.0, 1.0)
	_apply_body_alpha()


func get_pet_cover_fade() -> float:
	return _pet_cover_fade


func _apply_body_alpha() -> void:
	if anim != null:
		anim.self_modulate.a = HideBrushScript.alpha_for(brush_state) * _pet_cover_fade


func stealth_vision_amount() -> float:
	if is_dead or is_downed:
		return 0.0
	if is_invisible or _ghost_cover_timer > 0.0 or _assasin_vanish_timer > 0.0:
		return 1.0
	return 0.0


func is_invisible_now() -> bool:
	return is_invisible or is_buyucu_airborne() or _ghost_cover_timer > 0.0 or _assasin_vanish_timer > 0.0 or is_leap_untargetable()


func is_indoors_now() -> bool:
	return is_indoors and not GameManager.story_outdoors


func is_untouchable_now() -> bool:
	return is_revive_invulnerable or _item_invuln_timer > 0.0 or _spirit_invuln_timer > 0.0 \
			or Time.get_ticks_msec() < _enchant_invuln_until_msec or _pembe_r_active or is_golem_transforming() \
			or _matthew_q_dashing or _evo_talon_ghost_dash or _ark_dodging()


func set_combat_active(active: bool) -> void:
	var mode: ProcessMode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	for w in owned_weapon_nodes:
		if is_instance_valid(w):
			w.visible = active
			w.process_mode = mode
			if not active and w.get("continuous_beam") == true and w.has_method("_end_beam"):
				w._end_beam()
	if "_necro_active_pets" in self:
		for p in _necro_active_pets + _necro_army:
			if is_instance_valid(p):
				p.visible = active
				p.process_mode = mode


func get_total_lifesteal() -> float:
	return lifesteal_percent + _evo_lifesteal_bonus() + evo_hit_lifesteal + item_extra_lifesteal + _item_kan_damlasi_lifesteal()


func _apply_meta_upgrades() -> void:
	if not MetaUpgrades.active():
		return
	pickup_range_percent += MetaUpgrades.bonus("pickup")
	damage_bonus += MetaUpgrades.bonus("attack")
	fire_rate_mult *= maxf(0.2, 1.0 - MetaUpgrades.bonus("atk_speed"))
	heal_regen_card_bonus += MetaUpgrades.bonus("regen")
	max_health += MetaUpgrades.bonus("health")
	health = max_health
	health_changed.emit(health, max_health)
	lifesteal_percent += MetaUpgrades.bonus("lifesteal")
	speed_card_percent += MetaUpgrades.bonus("speed")
	item_shield_power_flat += MetaUpgrades.bonus("shield_flat")
	item_shield_regen_flat += MetaUpgrades.bonus("shield_regen")
	heal_shield_power += MetaUpgrades.bonus("heal_power")
	crit_chance_bonus = minf(1.0, crit_chance_bonus + MetaUpgrades.bonus("crit_chance"))
	crit_damage_bonus += MetaUpgrades.bonus("crit_damage")
	luck += MetaUpgrades.bonus("luck")
	shield_protection_bonus += MetaUpgrades.bonus("shield_protection")
	cooldown_reduction_percent += MetaUpgrades.bonus("cooldown")
	item_skill_shield_cost_reduction += MetaUpgrades.bonus("skill_cost")
	shield_pen_percent = minf(1.0, shield_pen_percent + MetaUpgrades.bonus("shield_pen"))
	dodge_chance += MetaUpgrades.bonus("dodge")
	weapon_range_bonus += MetaUpgrades.bonus("range")
	exp_gain_percent += MetaUpgrades.bonus("exp_gain")
	_apply_meta_tree_fx()


var _mt: Dictionary = {}
var _meta_dmg_mult: float = 1.0
var all_damage_percent: float = 0.0
var shielded_damage_reduction: float = 0.0
var _meta_rage_stacks: int = 0
var _meta_rage_until_msec: int = 0
var _meta_shield_burst_ready_msec: int = 0
var _meta_breath_heals: Array = []
var _meta_blood_kills: int = 0
var _meta_blood_ap: float = 0.0


func _mt_v(fx: String, key: String) -> float:
	return MetaUpgrades.fx_value(fx, key) * float(_mt.get(fx, 1.0))


func _apply_meta_tree_fx() -> void:
	_mt.clear()
	for fx: String in MetaUpgrades.FX.keys():
		if MetaUpgrades.has_fx(fx):
			_mt[fx] = maxf(1.0, MetaUpgrades.fx_mult(fx))
	if _mt.is_empty():
		return
	if _mt.has("agir_el"):
		fire_rate_mult *= 1.0 + _mt_v("agir_el", "atk_speed")
	if _mt.has("seri_el"):
		fire_rate_mult *= maxf(0.2, 1.0 - _mt_v("seri_el", "atk_speed"))
	_meta_dmg_mult = 1.0
	if _mt.has("agir_el"):
		_meta_dmg_mult *= 1.0 + _mt_v("agir_el", "dmg")
	if _mt.has("seri_el"):
		_meta_dmg_mult *= 1.0 - _mt_v("seri_el", "dmg")
	if _mt.has("cam_top"):
		_meta_dmg_mult *= 1.0 + _mt_v("cam_top", "dmg")
	if _mt.has("ruh_hasadi"):
		_meta_dmg_mult *= 1.0 - _mt_v("ruh_hasadi", "dmg")
	var hp_mult: float = 1.0 + (_mt_v("dev", "hp") if _mt.has("dev") else 0.0) - (_mt_v("cam_top", "hp") if _mt.has("cam_top") else 0.0)
	if not is_equal_approx(hp_mult, 1.0):
		max_health = maxf(1.0, round(max_health * hp_mult))
		health = max_health
		health_changed.emit(health, max_health)
	if _mt.has("dev"):
		speed_card_percent -= _mt_v("dev", "speed")
	if _mt.has("kumarbaz"):
		luck += _mt_v("kumarbaz", "luck")
	if _mt.has("kana_susamis"):
		lifesteal_percent += _mt_v("kana_susamis", "ls")
	if _mt.has("bilge"):
		exp_gain_percent += _mt_v("bilge", "exp")


func meta_tree_hit(amount: float, is_crit: bool) -> Array:
	amount *= 1.0 + all_damage_percent
	if _mt.is_empty():
		return [amount, is_crit]
	var a: float = amount * _meta_dmg_mult
	if _mt.has("katlanilmaz_aci") and item_shield_hp <= 0.0:
		a *= 1.0 + _mt_v("katlanilmaz_aci", "dmg")
	return [a, is_crit]


func _meta_tree_on_kill() -> void:
	if _mt.has("savas_kalkani") and item_shield_max > 0.0 and item_shield_hp < item_shield_max:
		item_shield_hp = minf(item_shield_max, item_shield_hp + _mt_v("savas_kalkani", "shield"))
		item_shield_changed.emit(item_shield_hp, item_shield_max)
	if _mt.has("kizginlik"):
		var now: int = Time.get_ticks_msec()
		if now >= _meta_rage_until_msec:
			_meta_rage_stacks = 0
		_meta_rage_stacks = mini(int(_mt_v("kizginlik", "stacks")), _meta_rage_stacks + 1)
		_meta_rage_until_msec = now + int(_mt_v("kizginlik", "time") * 1000.0)
	if _mt.has("kan_birikimi") and _meta_blood_ap < _mt_v("kan_birikimi", "max"):
		_meta_blood_kills += 1
		if _meta_blood_kills >= int(_mt_v("kan_birikimi", "kills")):
			_meta_blood_kills = 0
			var gain: float = minf(_mt_v("kan_birikimi", "ap"), _mt_v("kan_birikimi", "max") - _meta_blood_ap)
			_meta_blood_ap += gain
			damage_bonus += gain
			_apply_weapon_bonuses()
			_spawn_floating_text(Loc.t("+%d güç") % int(round(gain)), Color(1.0, 0.35, 0.3))


func _meta_rage_haste() -> float:
	if not _mt.has("kizginlik"):
		return 0.0
	if Time.get_ticks_msec() >= _meta_rage_until_msec:
		return -_mt_v("kizginlik", "base")
	return float(_meta_rage_stacks) * _mt_v("kizginlik", "atk_speed")


func _meta_shield_regen_mult() -> float:
	var m: float = 1.0
	if _mt.has("mana_zirhi"):
		m *= 1.0 - _mt_v("mana_zirhi", "regen")
	if _mt.has("sabirli_kalkan") and float(Time.get_ticks_msec() - _last_damage_taken_at_msec) >= _mt_v("sabirli_kalkan", "delay") * 1000.0:
		m *= _mt_v("sabirli_kalkan", "mult")
	return m


func _meta_barrier_mult() -> float:
	return 1.0 - _mt_v("guclu_bariyer", "cut") if _mt.has("guclu_bariyer") else 1.0


func _shield_loss_mult() -> float:
	return maxf(_special_dmg_shield_mult * _meta_barrier_mult(), 0.01)


func meta_gold_mult() -> float:
	return 1.0 + _mt_v("hazine_avcisi", "gold") if _mt.has("hazine_avcisi") else 1.0


func _meta_lifesteal_mult() -> float:
	return _mt_v("kana_susamis", "mult") if _mt.has("kana_susamis") else 1.0


func _meta_overheal(amount: float) -> void:
	if amount <= 0.0 or not _mt.has("tasan_sifa") or item_shield_max <= 0.0 or item_shield_hp >= item_shield_max:
		return
	item_shield_hp = minf(item_shield_max, item_shield_hp + amount)
	item_shield_changed.emit(item_shield_hp, item_shield_max)


func _meta_shield_burst() -> void:
	if not _mt.has("kalkan_patlamasi") or Time.get_ticks_msec() < _meta_shield_burst_ready_msec:
		return
	_meta_shield_burst_ready_msec = Time.get_ticks_msec() + int(_mt_v("kalkan_patlamasi", "cd") * 1000.0)
	var r: float = _mt_v("kalkan_patlamasi", "radius")
	for e in Enemy.get_enemies_near(get_tree(), global_position, r):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		var dir: Vector2 = ((e as Node2D).global_position - global_position).normalized()
		if dir == Vector2.ZERO:
			dir = Vector2.RIGHT
		if e.has_method("apply_skill_push"):
			e.apply_skill_push(dir, _mt_v("kalkan_patlamasi", "push"))
		if e.has_method("apply_stun"):
			e.apply_stun(_mt_v("kalkan_patlamasi", "stun"))
	_spawn_floating_text(Loc.t("Kalkan Patlaması!"), Color(0.55, 0.75, 0.95), true)


func _pet_shielded_cut(amount: float, shield_up: bool) -> float:
	if shielded_damage_reduction <= 0.0 or not shield_up or item_shield_hp <= 0.0:
		return amount
	BalanceLogScript.on_prevented(KaplumbagaKabukScript.SRC, amount * shielded_damage_reduction)
	return amount * (1.0 - shielded_damage_reduction)


func _pet_shield_broke() -> void:
	var sp: Node = get_node_or_null(SimplePetScript.NODE_NAME)
	if sp == null or not is_instance_of(sp.act, KaplumbagaKabukScript) or not sp.act.ready_to_act():
		return
	heal_shield(item_shield_max * PetCatalog.KAPLUMBAGA_SHIELD_RATIO, true, false, StringName(KaplumbagaKabukScript.SRC))
	if item_shield_hp <= 0.0:
		return
	sp.act.on_shield_restored()
	if shield_visual == null:
		return
	_bubble_active = true
	_mana_show_timer = maxf(_mana_show_timer, ShieldVisualScript.SHELL_SHOW_TIME)
	shield_visual.set_shield_type(_owned_shield_type_key())
	shield_visual.open_shell()


func _meta_hit_cap(dmg: float) -> float:
	return minf(dmg, max_health * _mt_v("agir_zirh", "cap")) if _mt.has("agir_zirh") else dmg


func _meta_breath_on_hit() -> void:
	if not _mt.has("ikinci_nefes"):
		return
	if health <= 0.0:
		_meta_breath_heals.clear()
		return
	if health >= max_health * _mt_v("ikinci_nefes", "hp"):
		return
	if _meta_breath_heals.is_empty():
		_spawn_floating_text(Loc.t("İkinci Nefes!"), Color(0.4, 0.9, 0.45), true)
	var time: float = _mt_v("ikinci_nefes", "time")
	_meta_breath_heals.append(Vector2((max_health - health) * _mt_v("ikinci_nefes", "heal") / time, time))


func _meta_breath_step(delta: float) -> float:
	var sum: float = 0.0
	for i in range(_meta_breath_heals.size() - 1, -1, -1):
		var h: Vector2 = _meta_breath_heals[i]
		sum += h.x * minf(delta, h.y)
		h.y -= delta
		if h.y <= 0.0:
			_meta_breath_heals.remove_at(i)
		else:
			_meta_breath_heals[i] = h
	return sum if health < max_health else 0.0


func _meta_breath_rate() -> float:
	var sum: float = 0.0
	for h: Vector2 in _meta_breath_heals:
		sum += h.x
	return sum


func pet_cd_rate() -> float:
	return 1.0 / (1.0 - _mt_v("yoldas_bagi", "cdr")) if _mt.has("yoldas_bagi") else 1.0


func get_pickup_range() -> float:
	return pickup_range * (1.0 + pickup_range_percent) * (1.0 + item_pickup_range_percent)


func get_xp_pickup_range() -> float:
	var r: float = get_pickup_range()
	if get_spirit_id() == SpiritualSkillsScript.TOPLAYICI and not is_safe_zone_frozen():
		r *= 1.0 + SpiritualSkillsScript.TOPLAYICI_XP_RANGE_BONUS
	return r


func heal(amount: float, boost: bool = true, src: StringName = &"", quiet: bool = false) -> void:
	if is_dead or amount <= 0.0 or is_safe_zone_frozen():
		return
	if boost:
		amount *= heal_power_mult()
	var was_full: bool = health >= max_health
	var hp_before: float = health
	health = min(max_health, health + amount)
	health_changed.emit(health, max_health)
	_meta_overheal(hp_before + amount - max_health)
	if src != &"":
		BalanceLogScript.on_gain(String(src), health - hp_before, 0.0)
	if was_full or quiet or int(round(amount)) <= 0:
		return
	_spawn_floating_text("%d" % int(round(amount)), Color(0.4, 0.9, 0.45), true)


func heal_shield(amount: float, mirror: bool = true, boost: bool = true, src: StringName = &"") -> void:
	if is_dead or amount <= 0.0 or item_shield_max <= 0.0 or is_safe_zone_frozen():
		return
	if boost and mirror:
		amount *= heal_power_mult()
	var before: float = item_shield_hp
	if before >= item_shield_max:
		return
	item_shield_hp = min(item_shield_max, item_shield_hp + amount)
	item_shield_changed.emit(item_shield_hp, item_shield_max)
	if src != &"":
		BalanceLogScript.on_gain(String(src), 0.0, item_shield_hp - before)
	if mirror:
		_kalkan_bagi_mirror(item_shield_hp - before)


var _received_shield_display_accum: float = 0.0

func show_received_shield_number(amount: float) -> void:
	if is_dead or amount <= 0.0 or item_shield_max <= 0.0 or item_shield_hp >= item_shield_max:
		return
	_received_shield_display_accum += amount
	if _received_shield_display_accum >= 1.0:
		var shown: int = int(_received_shield_display_accum)
		_received_shield_display_accum -= shown
		_spawn_floating_text("%d" % shown, Color(0.4, 0.7, 1.0), true, -46.0)


var _last_damage_taken_at_msec: int = -999999
const CONTACT_DAMAGE_IFRAME_MS := 150

const FxBloodSplatterScene := preload("res://scenes/fx_blood_splatter.tscn")
const GroundBloodScript := preload("res://scripts/ground_blood.gd")

const ENEMY_LASER_SHIELD_MULT := 2.0
const ENEMY_BURN_DURATION := 3.0
const DEMON_BURN_DPS := 50.0
const ENEMY_BURN_DPS_RATIO := 0.25
const ENEMY_BURN_TICK := 0.5
const FxEnemyBurnScene := preload("res://scenes/fx_enemy_burn_status.tscn")
const FxDemonBurnScene := preload("res://scenes/fx_demon_burn_status.tscn")
const CastleWavesScript := preload("res://scripts/castle_waves.gd")
var _special_dmg_shield_mult: float = 1.0
var _special_dmg_is_dot: bool = false
var _special_dmg_kind: String = ""
const KARDES_FROST_SLOW := 0.4
const KARDES_FROST_TIME := 2.5
const KARDES_SHOCK_STUN := 0.35
var _enemy_burn_timer: float = 0.0
var _enemy_burn_dps: float = 0.0
var _enemy_burn_tick_timer: float = 0.0
var _enemy_burn_fx: Node = null


func take_special_damage(amount: float, source: Node2D, kind: String) -> void:
	if (kind == "laser" or kind == "fireball") and get_talon_ward_radius() > 0.0:
		return
	var gaze_toward: bool = kind == "medusa_gaze" and _moving_toward(source)
	if kind == "medusa_snake" and _petrify_left > 0.0:
		amount *= MEDUSA_SHATTER_MULT
	var before: float = health + item_shield_hp
	_special_dmg_shield_mult = ENEMY_LASER_SHIELD_MULT if kind == "laser" else 1.0
	_special_dmg_is_dot = kind == "burn" or kind == "acid" or kind == "bleed" or kind == "poison"
	BalanceLogScript.set_taken_kind(kind)
	_special_dmg_kind = kind
	take_damage(amount, source)
	_special_dmg_kind = ""
	BalanceLogScript.set_taken_kind("")
	_special_dmg_shield_mult = 1.0
	_special_dmg_is_dot = false
	if kind == "fireball" and not is_dead and health + item_shield_hp < before:
		apply_enemy_burn(amount * ENEMY_BURN_DPS_RATIO)
	if (kind == "firenova" or kind == "ember") and not is_dead and health + item_shield_hp < before:
		apply_enemy_burn(amount * ENEMY_BURN_DPS_RATIO)
	if kind == "demonfire" and not is_dead and health + item_shield_hp < before:
		var burn_scale: float = clampf(amount / CastleWavesScript.FOREST_BURN_FULL_HIT, 0.0, 1.0) if MapProfilesScript.castle_mode() else 1.0
		apply_enemy_burn(DEMON_BURN_DPS * burn_scale, true)
	if kind == "bat_bite" and not is_dead and health + item_shield_hp < before:
		apply_enemy_bleed(ENEMY_BLEED_DPS)
	if kind == "minotaur" and not is_dead and health + item_shield_hp < before:
		_minotaur_hit_msec = Time.get_ticks_msec()
	if (kind == "kardes_cut" or kind == "kardes_spin") and not is_dead and health + item_shield_hp < before:
		var cut_scale: float = clampf(amount / CastleWavesScript.SIBLING_BLEED_FULL_HIT, 0.0, 1.0) if MapProfilesScript.castle_mode() else 1.0
		apply_enemy_bleed(ENEMY_BLEED_DPS * cut_scale)
		if kind == "kardes_spin":
			_minotaur_hit_msec = Time.get_ticks_msec()
	if kind == "kardes_frost" and not is_dead and health + item_shield_hp < before:
		_creature_slow(KARDES_FROST_SLOW, KARDES_FROST_TIME)
	if kind == "kardes_shock" and not is_dead and health + item_shield_hp < before:
		_creature_stun(KARDES_SHOCK_STUN)
	if ENEMY_POISON_BY_KIND.has(kind) and not is_dead and health + item_shield_hp < before:
		apply_enemy_poison(float(ENEMY_POISON_BY_KIND[kind]))
	if kind == "golem_slam" and not is_dead and health + item_shield_hp < before:
		var slam: Dictionary = (load("res://scripts/enemy_abilities.gd") as GDScript).GOLEM_SLAM
		_creature_slow(float(slam["slow"]), float(slam["slow_t"]), true)
	if kind == "medusa_gaze" and not is_dead and health + item_shield_hp < before:
		if gaze_toward:
			_creature_stun(MEDUSA_PETRIFY_TIME, true)
		else:
			_creature_slow(MEDUSA_SLOW_PCT, MEDUSA_SLOW_TIME, true)


const ENEMY_POISON_DURATION := 4.0
const ENEMY_POISON_TICK := 0.5
const ENEMY_POISON_BY_KIND := {"gonca_bite": 10.0, "gonca_seed": 10.0, "gonca_ring": 14.0, "medusa_snake": 30.0, "bitki_spit": 5.0, "gonca_spray": 14.0,
	"spore": 6.0, "spore_burst": 8.0}
var _enemy_poison_timer: float = 0.0
var _enemy_poison_dps: float = 0.0
var _enemy_poison_tick_timer: float = 0.0

const MEDUSA_PETRIFY_TIME := 2.0
const MEDUSA_SLOW_PCT := 0.3
const MEDUSA_SLOW_TIME := 2.0
const MEDUSA_TOWARD_DOT := 0.35
const MEDUSA_MOVE_EPS := 20.0
const MEDUSA_SHATTER_MULT := 2.0
const FxPetrifyScene := preload("res://scenes/fx_petrify.tscn")
var _petrify_left: float = 0.0
var _stone_slow_left: float = 0.0


func apply_enemy_poison(dps: float) -> void:
	if dps <= 0.0 or is_dead or in_limbo:
		return
	_enemy_poison_dps = maxf(_enemy_poison_dps if _enemy_poison_timer > 0.0 else 0.0, dps)
	_enemy_poison_timer = ENEMY_POISON_DURATION
	if _enemy_poison_tick_timer <= 0.0:
		_enemy_poison_tick_timer = ENEMY_POISON_TICK


func _process_enemy_poison(delta: float) -> void:
	if _enemy_poison_timer <= 0.0:
		return
	if is_dead:
		_enemy_poison_timer = 0.0
		return
	_enemy_poison_timer -= delta
	_enemy_poison_tick_timer -= delta
	if _enemy_poison_tick_timer <= 0.0:
		_enemy_poison_tick_timer += ENEMY_POISON_TICK
		take_special_damage(_enemy_poison_dps * ENEMY_POISON_TICK, null, "poison")
	if _enemy_poison_timer <= 0.0:
		_enemy_poison_dps = 0.0
		_enemy_poison_tick_timer = 0.0


func _moving_toward(source: Node2D) -> bool:
	if source == null or not is_instance_valid(source):
		return false
	if velocity.length() <= MEDUSA_MOVE_EPS:
		return false
	var to_src: Vector2 = source.global_position - global_position
	if to_src.length() < 1.0:
		return true
	return velocity.normalized().dot(to_src.normalized()) >= MEDUSA_TOWARD_DOT


func apply_petrify(duration: float) -> void:
	if is_dead or is_downed or duration <= 0.0 or in_limbo or _ghost_cover_timer > 0.0 or _dmc_cc_immune():
		return
	apply_stun(duration)
	_petrify_left = maxf(_petrify_left, duration)
	_play_and_broadcast_skill_fx(FxPetrifyScene, {"duration": duration, "mode": 0})


func apply_stone_slow(pct: float, duration: float) -> void:
	if is_dead or is_downed or duration <= 0.0 or in_limbo or _ghost_cover_timer > 0.0 or _dmc_cc_immune():
		return
	apply_move_slow(pct, duration)
	_stone_slow_left = maxf(_stone_slow_left, duration)
	_play_and_broadcast_skill_fx(FxPetrifyScene, {"duration": duration, "mode": 1})


const ENEMY_BLEED_DURATION := 4.0
const ENEMY_BLEED_DPS := 10.0
const ENEMY_BLEED_TICK := 0.5
var _enemy_bleed_timer: float = 0.0
var _enemy_bleed_dps: float = 0.0
var _enemy_bleed_tick_timer: float = 0.0


func apply_enemy_bleed(dps: float) -> void:
	if dps <= 0.0 or is_dead:
		return
	_enemy_bleed_dps = maxf(_enemy_bleed_dps if _enemy_bleed_timer > 0.0 else 0.0, dps)
	_enemy_bleed_timer = ENEMY_BLEED_DURATION
	if _enemy_bleed_tick_timer <= 0.0:
		_enemy_bleed_tick_timer = ENEMY_BLEED_TICK


func _process_enemy_bleed(delta: float) -> void:
	if _enemy_bleed_timer <= 0.0:
		return
	if is_dead:
		_enemy_bleed_timer = 0.0
		return
	_enemy_bleed_timer -= delta
	_enemy_bleed_tick_timer -= delta
	if _enemy_bleed_tick_timer <= 0.0:
		_enemy_bleed_tick_timer += ENEMY_BLEED_TICK
		take_special_damage(_enemy_bleed_dps * ENEMY_BLEED_TICK, null, "bleed")
	if _enemy_bleed_timer <= 0.0:
		_enemy_bleed_dps = 0.0
		_enemy_bleed_tick_timer = 0.0


func apply_enemy_burn(dps: float, demon: bool = false) -> void:
	if dps <= 0.0 or is_dead or in_limbo:
		return
	_enemy_burn_dps = maxf(_enemy_burn_dps if _enemy_burn_timer > 0.0 else 0.0, dps)
	_enemy_burn_timer = ENEMY_BURN_DURATION
	if _enemy_burn_tick_timer <= 0.0:
		_enemy_burn_tick_timer = ENEMY_BURN_TICK
	if demon or (is_instance_valid(_enemy_burn_fx) and _enemy_burn_fx.is_in_group(&"demon_burn_fx")):
		_enemy_burn_fx = _play_and_broadcast_skill_fx(FxDemonBurnScene)
	elif is_instance_valid(_enemy_burn_fx):
		_enemy_burn_fx.call("refresh")
	else:
		_enemy_burn_fx = _play_and_broadcast_skill_fx(FxEnemyBurnScene)


func _process_enemy_burn(delta: float) -> void:
	if _enemy_burn_timer <= 0.0:
		return
	_enemy_burn_timer -= delta
	_enemy_burn_tick_timer -= delta
	if _enemy_burn_tick_timer <= 0.0:
		_enemy_burn_tick_timer += ENEMY_BURN_TICK
		if not is_dead:
			take_special_damage(_enemy_burn_dps * ENEMY_BURN_TICK, null, "burn")
	if _enemy_burn_timer <= 0.0:
		_enemy_burn_dps = 0.0
		_enemy_burn_tick_timer = 0.0
const FxOakleyLeafBarrierScene := preload("res://scenes/fx_oakley_leaf_barrier.tscn")
const FxOakleyWardCastScene := preload("res://scenes/fx_oakley_ward_cast.tscn")

func _update_balance_windows() -> void:
	BalanceLogScript.set_window("s:elara_gercek_hasar", elara_true_damage_active, true)
	BalanceLogScript.set_window("s:elara_cift_tetik", elara_double_fire_active, true)
	BalanceLogScript.set_window("s:talon_spin", _talon_weapon_salvo_active, true)
	BalanceLogScript.set_window("s:talon_ayna", _talon_mirror_form_active, true)
	BalanceLogScript.set_window("s:assasin_gorunmez", assasin_ambush_active(), true)
	BalanceLogScript.set_window("s:ruhani_adc", spirit_state == "active" and get_spirit_id() == SpiritualSkillsScript.ADC, false)
	BalanceLogScript.set_window("s:ruhani_hucum", _hucum_timer > 0.0 and get_spirit_id() == SpiritualSkillsScript.HUCUM, false)
	BalanceLogScript.set_window("s:ruhani_zaman", spirit_state == "active" and get_spirit_id() == SpiritualSkillsScript.ZAMAN, false)
	BalanceLogScript.set_window("s:evcil_slime", _slime_buff_timer > 0.0, false)
	BalanceLogScript.set_window(AriBalScript.SRC, _honey_timer > 0.0, false)
	BalanceLogScript.set_window("s:hadime_pasif", _hadime_ghost_active, false)


func _note_skill_dodge(amount: float, stat_dodge: float) -> void:
	var parts := {"s:elara_sivisma": _current_elara_evasion_dodge(), "s:assasin_dash2": _assasin_evade_dodge(), "s:cadi_supurge": _cadi_ride_dodge(), "s:assasin_dash": _assasin_knot_dodge()}
	var total: float = stat_dodge
	for k in parts:
		total += float(parts[k])
	if total <= 0.0:
		return
	for k in parts:
		if float(parts[k]) > 0.0:
			BalanceLogScript.on_prevented(k, amount * float(parts[k]) / total)


const SOVALYE_E_MIN_HP_RATIO := 0.25


func take_redirected_damage(amount: float) -> void:
	if max_health > 0.0 and health / max_health < SOVALYE_E_MIN_HP_RATIO:
		return
	BalanceLogScript.on_util("s:sovalye_bariyer", "ally", amount)
	var was_dot: bool = _special_dmg_is_dot
	_special_dmg_is_dot = true
	_skip_early_softening = true
	take_damage(amount, null)
	_skip_early_softening = false
	_special_dmg_is_dot = was_dot


var _skip_early_softening: bool = false


func take_damage(amount: float, source: Node2D = null) -> void:
	if is_dead or in_limbo or GameManager.run_surrendered or not is_inside_tree():
		return
	amount *= Enemy.damage_mult_of(source)
	if not _skip_early_softening:
		amount *= GameManager.early_damage_mult()
	if GameManager.debug_immortal:
		return
	if _item_invuln_timer > 0.0:
		return
	if _spirit_invuln_timer > 0.0:
		return
	if Time.get_ticks_msec() < _enchant_invuln_until_msec:
		return
	if _pembe_r_active:
		return
	if is_golem_transforming():
		BalanceLogScript.on_prevented("s:shaman_golem_alan", amount)
		return
	if not _special_dmg_is_dot:
		var _now_damage_msec: int = Time.get_ticks_msec()
		if _now_damage_msec - _last_damage_taken_at_msec < CONTACT_DAMAGE_IFRAME_MS:
			return
		_last_damage_taken_at_msec = _now_damage_msec
	if is_indoors:
		return
	if is_in_merchant_zone:
		return
	if _ghost_cover_timer > 0.0:
		BalanceLogScript.on_prevented("s:evcil_hayalet", amount)
		return
	if _assasin_vanish_timer > 0.0:
		BalanceLogScript.on_prevented("s:assasin_pasif", amount)
		return
	if is_invisible:
		BalanceLogScript.on_prevented("s:elara_sivisma" if _evo_elara_invis_timer > 0.0 else ("s:ninja_zehir" if _ninja_hidden else "s:assasin_gorunmez"), amount)
		return
	if is_buyucu_airborne():
		BalanceLogScript.on_prevented("s:buyucu_meteor", amount)
		return
	if is_leap_untargetable():
		BalanceLogScript.on_prevented("s:korsan_sicrayis", amount)
		return
	if Time.get_ticks_msec() < _assasin_dash2_moving_until_msec:
		BalanceLogScript.on_prevented("s:assasin_dash2", amount)
		return
	if _matthew_q_dashing:
		BalanceLogScript.on_prevented("s:matthew_simsek_hucumu", amount)
		return
	if _ark_dodging():
		BalanceLogScript.on_prevented("s:arashi_takla", amount)
		return
	if is_revive_invulnerable:
		return
	if _evo_talon_ghost_dash:
		if not _special_dmg_is_dot:
			_spawn_floating_text("SIYRILDI", Color(0.7, 0.95, 1.0))
		BalanceLogScript.on_prevented("s:talon_dash", amount)
		return
	match_damage_taken += amount
	var dmc_raw_hit: float = amount
	BalanceLogScript.on_taken(amount, source)
	if not _special_dmg_is_dot and max_health > 0.0 and amount / max_health >= 0.12:
		CameraShakeScript.add_limited("hit_heavy", clampf(0.2 + amount / max_health * 0.8, 0.25, 0.55), 0.25)
	if _vampir_bat_form_active and has_evo("vampir_e1"):
		BalanceLogScript.on_prevented("s:vampir_yarasa_temas", amount * (1.0 - EVO_VAMPIR_BAT_DAMAGE_TAKEN_MULT))
		amount *= EVO_VAMPIR_BAT_DAMAGE_TAKEN_MULT
	amount *= enchant_damage_taken_mult()
	if _low_hp_passive_active():
		BalanceLogScript.on_prevented("s:sovalye_pasif", amount * low_hp_damage_reduction)
		amount *= 1.0 - low_hp_damage_reduction
	amount *= _evo_damage_taken_mult()
	if _dmc_q_active or _dmc_r_active:
		amount = _dmc_reduce_taken(amount)
	if _matthew_ball_active:
		BalanceLogScript.on_prevented("s:matthew_elektrik_topu", amount * MatthewLightning.BALL_DAMAGE_REDUCTION)
		amount *= 1.0 - MatthewLightning.BALL_DAMAGE_REDUCTION
	if _shaman_golem_active:
		var golem_mult: float = ShamanGolemMath.damage_taken_mult(has_evo("shaman_r1"))
		BalanceLogScript.on_prevented("s:shaman_golem_alan", amount * (1.0 - golem_mult))
		amount *= golem_mult
	if oakley_bond_active:
		if is_instance_valid(_oakley_leaf_fx) and _oakley_leaf_fx.has_method("hit"):
			_oakley_leaf_fx.hit()
		amount *= (1.0 - oakley_bond_damage_reduction)
		if oakley_bond_heal_per_hit > 0.0 and health < max_health:
			health = min(max_health, health + oakley_bond_heal_per_hit)
			health_changed.emit(health, max_health)
		if oakley_bond_shield_per_hit > 0.0 and item_shield_max > 0.0:
			heal_shield(oakley_bond_shield_per_hit)
	if is_shielded:
		if shield_visual:
			var impact_angle: float = randf_range(0.0, TAU)
			if source and is_instance_valid(source):
				impact_angle = (source.global_position - global_position).angle()
			shield_visual.flash(impact_angle)
			if NetworkManager.net_active(self):
				NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "shield_hit_flash", global_position, {
					"angle": impact_angle
				})
		return

	var stat_dodge: float = minf(dodge_cap(), dodge_chance + item_move_dodge_active)
	var effective_dodge: float = clamp(stat_dodge + _current_elara_evasion_dodge() + _assasin_evade_dodge() + _cadi_ride_dodge() + _assasin_knot_dodge(), 0.0, 1.0)
	if not _special_dmg_is_dot and effective_dodge > 0.0 and randf() < effective_dodge:
		_note_skill_dodge(amount, stat_dodge)
		_spawn_floating_text("SIYRILDI", Color(0.7, 0.95, 1.0))
		_notify_enchants_dodge()
		return
	if not _special_dmg_is_dot:
		amount = _enchant_owner_damaged(amount, source)
		if amount <= 0.0:
			return

	_spirit_tank_on_hit(amount, source)
	_item_on_hit_taken()
	if _dmc_q_active:
		_dmc_q_stored += dmc_raw_hit
	if _sovalye_retribution_active:
		_sovalye_retribution_accum += amount
	if damage_redirect_percent > 0.0 and damage_redirect_peer_id > 0 and NetworkManager.net_active(self) 			and not LimboScript.is_peer(damage_redirect_peer_id):
		var redirected_amount: float = amount * damage_redirect_percent
		if redirected_amount > 0.0:
			_sovalye_echo_fx(source, amount)
			amount -= redirected_amount
			NetworkManager.sync_redirected_damage.rpc(damage_redirect_peer_id, redirected_amount)

	if _pembe_e_active and has_evo("pembe_q4"):
		var cut: float = amount * PembeMath.EVO_E_FLY_DR
		BalanceLogScript.on_prevented("s:pembe_kale", cut)
		amount -= cut
	if _pembe_armor > 0.0:
		amount = _pembe_armor_take(amount)
		if amount <= 0.0:
			return

	amount = _pet_shielded_cut(amount, mana_shield_on)
	var remaining: float = amount
	_shield_combat_timer = SAVAS_COMBAT_WINDOW
	var shield_absorbed_hit: bool = false
	var paladin_absorption_penalty: float = 0.10 if paladin_zone_active else 0.0
	var kalkan_bagi_bonus: float = SpiritualSkillsScript.KALKAN_BAGI_ABSORPTION_BONUS if _kalkan_bagi_active else 0.0
	var protection_sum: float = shield_protection - paladin_absorption_penalty + kalkan_bagi_bonus + _evo_absorb_bonus()
	var effective_protection: float = clamp(protection_sum, 0.0, SHIELD_PROTECTION_CAP)
	var evo_over_cap: float = _evo_absorb_over_cap()
	effective_protection = minf(1.0, effective_protection + evo_over_cap)
	effective_protection = _last_stand_protection(amount, effective_protection,
		minf(1.0, clampf(protection_sum + LAST_STAND_ABSORB, 0.0, SHIELD_PROTECTION_CAP) + evo_over_cap))
	if _mt.has("mana_zirhi"):
		effective_protection = 1.0
	if mana_shield_on and item_shield_hp <= 0.0 and _kalkan_bagi_active:
		var borrowed: float = _kalkan_bagi_borrow_absorb(amount, effective_protection)
		if borrowed > 0.0:
			remaining -= borrowed
			shield_absorbed_hit = true
			_spawn_floating_text("%d" % int(round(borrowed)), Color(0.6, 0.85, 1.0))
	if mana_shield_on and item_shield_hp > 0 and effective_protection > 0.0:
		var loss_mult: float = _shield_loss_mult()
		var absorbed: float = min(item_shield_hp / loss_mult, amount * effective_protection)
		var shield_cost_mult: float = PALADIN_ULTI_SHIELD_COST_MULT if paladin_zone_active else 1.0
		var shield_loss: float = absorbed * shield_cost_mult * loss_mult
		item_shield_hp = maxf(0.0, item_shield_hp - shield_loss)
		if item_shield_hp < 0.0001:
			item_shield_hp = 0.0
		if paladin_zone_active:
			BalanceLogScript.on_prevented("s:sovalye_kubbe", absorbed * (1.0 - shield_cost_mult) * _special_dmg_shield_mult)
		if paladin_zone_active and item_shield_hp <= 0.0:
			_paladin_shield_broke = true
		_kalkan_bagi_mirror(-shield_loss)
		remaining -= absorbed
		shield_absorbed_hit = true
		item_shield_regen_delay = _shield_hit_regen_delay()
		item_shield_changed.emit(item_shield_hp, item_shield_max)
		_spawn_floating_text("%d" % int(round(absorbed * _meta_barrier_mult())), Color(1.0, 1.0, 1.0))
		var impact_angle: float = randf_range(0.0, TAU)
		if source and is_instance_valid(source):
			impact_angle = (source.global_position - global_position).angle()
		var shield_broke: bool = item_shield_hp <= 0.0
		if shield_broke:
			_meta_shield_burst()
		var ranged_hit: bool = ShieldBubbleHitScript.is_ranged_kind(_special_dmg_kind)
		if ranged_hit:
			if mana_fx and not shield_broke:
				mana_fx.ranged_hit_if_missing(impact_angle)
		elif mana_fx:
			mana_fx.hit(impact_angle, shield_broke)
		if overhead_bar != null:
			overhead_bar.guard_hit()
		if NetworkManager.net_active(self) and not ranged_hit:
			NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "shield_hit_flash", global_position, {
				"angle": impact_angle,
				"with_ring": true,
				"broke": shield_broke
			})
		if shield_broke:
			_pet_shield_broke()
		shield_hit_sound.pitch_scale = randf_range(0.95, 1.08)
		shield_hit_sound.play()

		if remaining <= 0:
			return

	var talon_mult: float = _talon_passive_damage_taken_mult()
	if _mt.has("kalin_deri"):
		remaining = maxf(1.0, remaining - _mt_v("kalin_deri", "flat"))
	var effective_damage: float = max(remaining, 1.0) * damage_taken_mult * talon_mult
	if talon_mult < 1.0:
		BalanceLogScript.on_prevented("s:talon_pasif", max(remaining, 1.0) * damage_taken_mult * (1.0 - talon_mult))
	effective_damage = _meta_hit_cap(effective_damage)
	health -= effective_damage
	_meta_breath_on_hit()
	health_changed.emit(health, max_health)
	_spawn_floating_text("%d" % int(round(effective_damage)), Color(1.0, 1.0, 1.0))
	MobileUIScript.vibrate_hit(effective_damage / maxf(max_health, 1.0))
	if not shield_absorbed_hit:
		no_shield_damage_sound.pitch_scale = randf_range(0.95, 1.05)
		no_shield_damage_sound.play()
		_play_hurt_animation()
		var blood_dir: Vector2 = GroundBloodScript.dir_from(global_position, source, _special_dmg_is_dot)
		var blood_props: Dictionary = {"hit_power": GroundBloodScript.power_of(effective_damage, max_health)}
		if blood_dir != Vector2.ZERO:
			blood_props["hit_dir"] = blood_dir
		_play_and_broadcast_skill_fx(FxBloodSplatterScene, blood_props)
	if thorns_reflect_percent > 0.0 and source and is_instance_valid(source) and source.has_method("take_damage"):
		var thorns_reflect_amount: float = effective_damage * thorns_reflect_percent
		if thorns_reflect_amount > 0.0:
			BalanceLogScript.tag(&"s:esya_diken")
			source.take_damage(thorns_reflect_amount)
	_item_after_health_damage()
	if health <= 0:
		_note_killing_blow(effective_damage, source)
		die()


var _die_pending: bool = false


func die() -> void:
	if is_downed or is_dead or _die_pending:
		return
	if _enchant_cheat_death():
		return
	CameraShakeScript.add(0.7)
	if _castle_timed_respawn():
		_die_pending = true
		var castle_heart: bool = await NetworkManager.try_use_revive()
		_die_pending = false
		if castle_heart:
			_castle_base_respawn = true
			_go_down()
			return
		_castle_base_respawn = false
		if NetworkManager.net_active(self):
			_go_down()
			return
		_finalize_death()
		return
	_die_pending = true
	if NetworkManager.net_active(self) and GameManager.get_peer_revives(multiplayer.get_unique_id()) > 0:
		var granted_mp: bool = await NetworkManager.try_use_revive()
		_die_pending = false
		if granted_mp:
			_go_down()
			return
		_finalize_death()
		return
	var granted: bool = await NetworkManager.try_use_revive()
	_die_pending = false
	if granted:
		_go_down()
		return

	_finalize_death()


func _has_living_rescuer() -> bool:
	for rp: Node in get_tree().get_nodes_in_group("remote_players"):
		if not is_instance_valid(rp):
			continue
		if rp.get("is_dead") == true or rp.get("is_downed") == true:
			continue
		return true
	return false


func _castle_teammate_respawning() -> bool:
	for rp: Node in get_tree().get_nodes_in_group("remote_players"):
		if is_instance_valid(rp) and rp.get("castle_respawning") == true:
			return true
	return false


func _has_living_teammate() -> bool:
	for rp: Node in get_tree().get_nodes_in_group("remote_players"):
		if is_instance_valid(rp) and rp.get("is_dead") != true:
			return true
	return false


func _whole_team_down() -> bool:
	var seen: bool = false
	for rp: Node in get_tree().get_nodes_in_group("remote_players"):
		if not is_instance_valid(rp):
			continue
		seen = true
		if rp.get("is_dead") != true and rp.get("is_downed") != true:
			return false
	return seen


func _downed_grace() -> float:
	return DOWNED_TEAM_WIPE_GRACE if _whole_team_down() else DOWNED_NO_RESCUER_GRACE


func _nearest_living_ally_for_revive(max_range: float) -> Node2D:
	var nearest: Node2D = null
	var nearest_dist: float = max_range
	for rp: Node in get_tree().get_nodes_in_group("remote_players"):
		if not is_instance_valid(rp):
			continue
		if rp.get("is_dead") == true or rp.get("is_downed") == true:
			continue
		var d: float = _revive_anchor_position().distance_to((rp as Node2D).global_position)
		if d <= nearest_dist:
			nearest_dist = d
			nearest = rp as Node2D
	return nearest


const FxDeathScene := preload("res://scenes/fx_death.tscn")
const FxReviveRewindScene := preload("res://scenes/fx_revive_rewind.tscn")
const FxReviveHeartScene := preload("res://scenes/fx_revive_heart.tscn")
var _death_status_fx: Node = null
var _revive_rewind_fx: Node = null
var _was_downed_for_heart_fx: bool = false

func _update_death_status_fx() -> void:
	DeathBlood.sync(self, is_dead)
	if _death_status_fx and is_instance_valid(_death_status_fx):
		_death_status_fx.queue_free()
		_death_status_fx = null


func _update_revive_rewind_fx() -> void:
	var ratio: float = get_revive_progress_ratio() if is_downed else 0.0
	if is_downed and ratio > 0.0:
		if not _revive_rewind_fx or not is_instance_valid(_revive_rewind_fx):
			_revive_rewind_fx = FxReviveRewindScene.instantiate()
			_death_fx_parent().add_child(_revive_rewind_fx)
		if _revive_rewind_fx.has_method("set_progress"):
			_revive_rewind_fx.set_progress(ratio)
	elif _revive_rewind_fx and is_instance_valid(_revive_rewind_fx):
		_revive_rewind_fx.queue_free()
		_revive_rewind_fx = null

	if _was_downed_for_heart_fx and not is_downed and not is_dead:
		var heart := FxReviveHeartScene.instantiate()
		add_child(heart)
	_was_downed_for_heart_fx = is_downed or is_dead


func play_heart_fx() -> void:
	add_child(FxReviveHeartScene.instantiate())
	if NetworkManager.net_active(self) and not FxReviveHeartScene.resource_path.is_empty():
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "skill_scene", global_position,
			{"scene_path": FxReviveHeartScene.resource_path, "position": Vector2(0.0, -142.0)})


var _timed_death_left: float = 0.0


func _process_timed_downed(delta: float) -> void:
	_downed_time += delta
	_timed_death_left = maxf(0.0, _timed_death_left - delta)
	if overhead_bar:
		overhead_bar.visible = false
	if downed_timer_label:
		downed_timer_label.set_remaining_seconds(_timed_death_left)
	if _timed_death_left <= 0.0:
		_timed_respawn()


func _timed_respawn() -> void:
	_castle_base_respawn = false
	_restore_gibbed_body()
	_hadime_end_ghost(false)
	EventSfx.play(get_tree(), &"revive")
	is_downed = false
	is_dead = false
	_downed_time = 0.0
	_no_rescuer_time = 0.0
	_revive_progress = 0.0
	_timed_death_left = 0.0
	if downed_timer_label:
		downed_timer_label.set_remaining_seconds(0.0)
	if overhead_bar:
		overhead_bar.visible = true
	var col: CollisionShape2D = get_node_or_null("CollisionShape2D")
	if col:
		col.set_deferred("disabled", false)
	_stun_left = 0.0
	is_stunned = false
	_move_slow_left = 0.0
	_move_slow_pct = 0.0
	_creature_hard_immune = 0.0
	_creature_slow_immune = 0.0
	_knockback_velocity = Vector2.ZERO
	health = max_health
	if item_shield_max > 0.0:
		item_shield_hp = item_shield_max
	health_changed.emit(health, max_health)
	item_shield_changed.emit(item_shield_hp, item_shield_max)
	_castle_teleport_home()
	_spawn_floating_text("DOĞDUN!", Color(1.0, 0.8, 0.2))
	_spawn_burst(Color(0.2, 1.0, 0.4))
	grant_revive_invulnerability()
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "skill_burst", global_position, {
			"radius": 100.0,
			"color": Color(0.2, 1.0, 0.4)
		})


func _castle_teleport_home() -> void:
	if not _castle_timed_respawn():
		return
	var home: Vector2 = MapProfilesScript.spawn_position()
	if home != Vector2.INF:
		global_position = home
		reset_physics_interpolation()


func _go_down() -> void:
	_hadime_on_go_down()
	_buyucu_cancel_cast()
	_shaman_golem_on_go_down()
	_oakley_end_hold()
	_dmc_end_e()
	_ark_end_all()
	_ninja_end_all()
	EventSfx.play(get_tree(), &"self_down")
	BalanceLogScript.note_down(false)
	is_downed = true
	is_dead = true
	health = 0
	_downed_time = 0.0
	_no_rescuer_time = 0.0
	_revive_progress = 0.0
	_timed_death_left = MapProfilesScript.castle_respawn_seconds() if _castle_timer_active() else 0.0
	_spawn_floating_text("DÜŞTÜN!", Color(1.0, 0.3, 0.3))
	call_deferred("_try_gib")
	if overhead_bar:
		overhead_bar.visible = false
	if anim:
		var downed_clip: String = CharAnim.pick(anim.sprite_frames, ["death_" + facing, "death", "downed_" + facing, "hurt"])
		if downed_clip != "":
			_play_action_anim(downed_clip)
		anim.modulate = Color.WHITE
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "skill_ring", global_position, {
			"radius": 70.0,
			"color": Color(0.6, 0.15, 0.15)
		})


var _castle_base_respawn: bool = false


func _castle_timed_respawn() -> bool:
	return MapProfilesScript.castle_mode()


func _castle_timer_active() -> bool:
	return _castle_base_respawn and _castle_timed_respawn()


func _process_downed(delta: float) -> void:
	if _castle_timer_active():
		_process_timed_downed(delta)
		return
	_downed_time += delta
	if not _hadime_ghost_active and _is_hadime() and _downed_time >= HadimeMath.GHOST_RISE_DELAY:
		_hadime_rise_ghost()
	if NetworkManager.net_active(self):
		if _yuva_revive_pending() and _downed_time >= Items.val("yuva_feneri", "delay"):
			_yuva_home_revive()
			return
		if _has_living_rescuer() or _castle_teammate_respawning():
			_no_rescuer_time = 0.0
		elif not _yuva_revive_pending():
			_no_rescuer_time += delta
			if _no_rescuer_time >= _downed_grace():
				_finalize_death()
				return
	var rescuer: Node2D = _nearest_living_ally_for_revive(REVIVE_RANGE) if NetworkManager.net_active(self) else null
	if rescuer or (not NetworkManager.net_active(self) and _hadime_sp_revive_allowed()):
		_revive_progress = min(REVIVE_CHANNEL_TIME, _revive_progress + delta)
	else:
		_revive_progress = max(0.0, _revive_progress - delta * 2.0)
	if overhead_bar:
		overhead_bar.visible = false
	if downed_timer_label:
		downed_timer_label.set_remaining_seconds(get_downed_remaining_seconds())
	if _revive_progress >= REVIVE_CHANNEL_TIME:
		_complete_revive()


func _yuva_revive_pending() -> bool:
	return is_downed and has_passive("yuva_feneri") and not _hadime_ghost_active


func _yuva_home_revive() -> void:
	var home: Vector2 = Vector2.INF
	var hi: Node = get_tree().current_scene.get_node_or_null("HouseInterior") if get_tree().current_scene else null
	if hi and hi.has_method("home_respawn_pos"):
		home = hi.call("home_respawn_pos")
	if home == Vector2.INF:
		home = MapProfilesScript.spawn_position()
	if home != Vector2.INF:
		global_position = home
		reset_physics_interpolation()
		_knockback_velocity = Vector2.ZERO
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "teleport_snap", home, {})
	BalanceLogScript.on_util("s:esya_yuva_feneri", "uses")
	_complete_revive()


func get_revive_progress_ratio() -> float:
	if not is_downed or REVIVE_CHANNEL_TIME <= 0.0:
		return 0.0
	return clamp(_revive_progress / REVIVE_CHANNEL_TIME, 0.0, 1.0)


func get_downed_remaining_seconds() -> float:
	if not is_downed:
		return 0.0
	if _castle_timer_active():
		return _timed_death_left
	if NetworkManager.net_active(self) and _yuva_revive_pending():
		return maxf(0.0, Items.val("yuva_feneri", "delay") - _downed_time)
	if _no_rescuer_time <= 0.0:
		return 0.0
	return max(0.0, _downed_grace() - _no_rescuer_time)


const REVIVE_RESTORE_RATIO := 0.5


func _complete_revive() -> void:
	_castle_base_respawn = false
	CameraShakeScript.add(0.25)
	_restore_gibbed_body()
	_hadime_end_ghost(false)
	EventSfx.play(get_tree(), &"revive")
	if overhead_bar:
		overhead_bar.visible = true
	is_downed = false
	is_dead = false
	_downed_time = 0.0
	_no_rescuer_time = 0.0
	_revive_progress = 0.0
	if downed_timer_label:
		downed_timer_label.set_remaining_seconds(0.0)
	health = max_health * REVIVE_RESTORE_RATIO
	if item_shield_max > 0.0:
		item_shield_hp = item_shield_max * REVIVE_RESTORE_RATIO
	health_changed.emit(health, max_health)
	item_shield_changed.emit(item_shield_hp, item_shield_max)
	_spawn_floating_text("CANLANDIN!", Color(1.0, 0.8, 0.2))
	_spawn_burst(Color(0.2, 1.0, 0.4))

	var tw_rev := create_tween()
	anim.modulate = Color(1.0, 1.0, 1.0, 0.4)
	tw_rev.tween_property(anim, "modulate:a", 1.0, 0.8)

	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "skill_burst", global_position, {
			"radius": 100.0,
			"color": Color(0.2, 1.0, 0.4)
		})

	grant_revive_invulnerability()
	var rescuer: Node2D = _nearest_living_ally_for_revive(REVIVE_RANGE)
	if rescuer and is_instance_valid(rescuer) and "peer_id" in rescuer:
		var rescuer_pid: int = int(rescuer.get("peer_id"))
		if rescuer_pid > 0 and NetworkManager.net_active(self):
			NetworkManager.grant_revive_invulnerability.rpc_id(rescuer_pid, REVIVE_INVULNERABILITY_TIME)


func grant_revive_invulnerability(duration: float = REVIVE_INVULNERABILITY_TIME) -> void:
	is_revive_invulnerable = true
	if anim:
		anim.modulate = Color(1.0, 1.0, 1.0, 0.55)
	get_tree().create_timer(duration).timeout.connect(func() -> void:
		is_revive_invulnerable = false
		if anim and is_instance_valid(anim):
			anim.modulate = Color(1.0, 1.0, 1.0, 1.0)
	)


func _finalize_death() -> void:
	_oakley_end_hold()
	if not is_downed:
		_hadime_on_go_down()
		_buyucu_cancel_cast()
		_shaman_golem_on_go_down()
		_dmc_end_e()
		_ark_end_all()
		_ninja_end_all()
	BalanceLogScript.note_down(true)
	if not is_downed:
		EventSfx.play(get_tree(), &"self_down")
	if not is_downed and not _hadime_ghost_active:
		call_deferred("_try_gib", true)
	_hadime_end_ghost(true)
	is_downed = false
	is_dead = true
	health = 0
	_no_rescuer_time = 0.0
	if downed_timer_label:
		downed_timer_label.set_remaining_seconds(0.0)
	var col: CollisionShape2D = get_node_or_null("CollisionShape2D")
	if col:
		col.set_deferred("disabled", true)
	died.emit()
	if death_camera and is_instance_valid(death_camera):
		call_deferred("_detach_death_camera")


var _gib_hit: float = 0.0
var _gib_from: Vector2 = Vector2.INF
var _gib_boss: bool = false
var _gibbed: bool = false
var _gib_node: PlayerGibs = null


func _restore_gibbed_body() -> void:
	if is_instance_valid(_gib_node):
		_gib_node.release()
	_gib_node = null
	if _gibbed:
		_gibbed = false
		PlayerGibs.restore_body(self, anim)


func _note_killing_blow(dmg: float, source: Node2D) -> void:
	_gib_hit = dmg
	_gib_from = source.global_position if source != null and is_instance_valid(source) else Vector2.INF
	_gib_boss = source != null and is_instance_valid(source) and source.get("is_boss") == true


func _try_gib(force := false) -> void:
	var heavy: bool = force or (_gib_hit > 0.0 and PlayerGibs.should_gib(_gib_hit, max_health, _gib_boss, randf()))
	_gib_hit = 0.0
	_gib_boss = false
	if not is_dead or not is_inside_tree() or not heavy or _gibbed or _hadime_ghost_active:
		return
	if not is_instance_valid(anim) or not anim.is_visible_in_tree() or anim.modulate.a < 0.5:
		return
	var pick: Array = PlayerGibs.pick_frame(anim, facing)
	var seed_v: int = randi()
	var dir: Vector2 = global_position - _gib_from if _gib_from != Vector2.INF else Vector2.ZERO
	var gib := PlayerGibs.spawn(anim, pick[0], pick[1], seed_v, dir, PlayerGibs.opts_of(GameManager.selected_char_id),
		PlayerGibs.world_parent(self))
	if gib == null:
		return
	gib.hold_for(self)
	_gib_node = gib
	PlayerGibs.hide_body(self, anim)
	_gibbed = true
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "gib", global_position,
			{"a": String(pick[0]), "f": int(pick[1]), "s": seed_v, "d": dir})


func _detach_death_camera() -> void:
	if not death_camera or not is_instance_valid(death_camera):
		return
	var cam_global_pos: Vector2 = death_camera.global_position
	var cam_zoom: Vector2 = death_camera.zoom
	death_camera.top_level = false
	if death_camera.get_parent() == self:
		remove_child(death_camera)
	if not is_instance_valid(get_tree().current_scene):
		return
	get_tree().current_scene.add_child(death_camera)
	death_camera.global_position = cam_global_pos
	death_camera.zoom = cam_zoom
	death_camera.make_current()
	var death_clip: String = CharAnim.pick(anim.sprite_frames, ["death_" + facing, "death"])
	if death_clip != "" and anim.animation != StringName(death_clip):
		_play_action_anim(death_clip)


func revive_from_permadeath() -> void:
	if not is_dead or is_downed:
		return
	EventSfx.play(get_tree(), &"revive")
	is_downed = false
	is_dead = false
	if overhead_bar:
		overhead_bar.visible = true
	_downed_time = 0.0
	_revive_progress = 0.0
	var col: CollisionShape2D = get_node_or_null("CollisionShape2D")
	if col:
		col.set_deferred("disabled", false)
	health = max_health * REVIVE_RESTORE_RATIO
	if item_shield_max > 0.0:
		item_shield_hp = item_shield_max * REVIVE_RESTORE_RATIO
	health_changed.emit(health, max_health)
	item_shield_changed.emit(item_shield_hp, item_shield_max)
	_spawn_floating_text("CANLANDIN!", Color(1.0, 0.8, 0.2))
	_spawn_burst(Color(0.2, 1.0, 0.4))

	_reattach_death_camera()
	if anim:
		anim.modulate = Color(1.0, 1.0, 1.0, 0.4)
		var tw_rev := create_tween()
		tw_rev.tween_property(anim, "modulate:a", 1.0, 0.8)
	_restore_gibbed_body()

	grant_revive_invulnerability()

	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "skill_burst", global_position, {
			"radius": 100.0,
			"color": Color(0.2, 1.0, 0.4)
		})


func _reattach_death_camera() -> void:
	if death_camera and is_instance_valid(death_camera):
		if death_camera.get_parent() != self:
			var old_parent: Node = death_camera.get_parent()
			if old_parent:
				old_parent.remove_child(death_camera)
			add_child(death_camera)
			death_camera.position = Vector2.ZERO
		death_camera.make_current()


signal rose_from_permadeath
const PERMADEATH_RISE_CHECK_INTERVAL := 0.5
var _permadeath_rise_timer: float = 0.0
var _permadeath_rise_pending: bool = false


func _process_permadeath_rise(delta: float) -> void:
	if _permadeath_rise_pending or is_downed or not NetworkManager.net_active(self) or GameManager.is_game_over:
		return
	_permadeath_rise_timer -= delta
	if _permadeath_rise_timer > 0.0:
		return
	_permadeath_rise_timer = PERMADEATH_RISE_CHECK_INTERVAL
	if not multiplayer.has_multiplayer_peer() or GameManager.get_peer_revives(multiplayer.get_unique_id()) <= 0:
		return
	if not _has_living_rescuer():
		return
	_rise_from_permadeath_to_downed()


func _rise_from_permadeath_to_downed() -> void:
	_permadeath_rise_pending = true
	var granted: bool = await NetworkManager.try_use_revive()
	_permadeath_rise_pending = false
	if not granted or not is_inside_tree():
		return
	if not is_dead or is_downed or GameManager.is_game_over:
		return
	var col: CollisionShape2D = get_node_or_null("CollisionShape2D")
	if col:
		col.set_deferred("disabled", false)
	_restore_gibbed_body()
	_reattach_death_camera()
	_go_down()
	rose_from_permadeath.emit()


func on_damage_dealt(amount: float, is_area: bool = false) -> void:
	if spirit_lifesteal > 0.0 and amount > 0.0 and not is_dead and not lifesteal_blocked and health < max_health:
		heal(amount * spirit_lifesteal * (GameManager.LIFESTEAL_EFFECTIVENESS if is_area else 1.0) * lifesteal_tick_mult, false, &"s:ruhani_adc", true)
	var total_lifesteal: float = get_total_lifesteal()
	if is_dead or lifesteal_blocked or total_lifesteal <= 0.0 or amount <= 0.0:
		return
	if health >= max_health:
		if has_passive("kan_aglayan"):
			var chance_full: float = total_lifesteal * (GameManager.LIFESTEAL_EFFECTIVENESS if is_area else 1.0) * lifesteal_tick_mult
			if randf() < chance_full:
				_item_lifesteal_overflow(GameManager.LIFESTEAL_HEAL * heal_power_mult())
		elif _mt.has("tasan_sifa"):
			if randf() < total_lifesteal * (GameManager.LIFESTEAL_EFFECTIVENESS if is_area else 1.0) * lifesteal_tick_mult:
				_meta_overheal(GameManager.LIFESTEAL_HEAL * heal_power_mult() * _meta_lifesteal_mult())
		return
	var chance: float = total_lifesteal * (GameManager.LIFESTEAL_EFFECTIVENESS if is_area else 1.0) * lifesteal_tick_mult
	if randf() < chance:
		var ls_heal: float = GameManager.LIFESTEAL_HEAL * heal_power_mult() * _meta_lifesteal_mult()
		_meta_overheal(health + ls_heal - max_health)
		health = min(max_health, health + ls_heal)
		health_changed.emit(health, max_health)


func on_xp_collected() -> void:
	if is_dead:
		return
	_play_xp_pickup_sound()
	_xp_orb_item_effects()


func _xp_orb_item_effects() -> void:
	_item_on_xp_orb()
	if item_xp_heal_chance > 0.0 and health < max_health and randf() < item_xp_heal_chance:
		health = min(max_health, health + 1.0)
		health_changed.emit(health, max_health)


func on_xp_collected_extra(extra: int) -> void:
	if is_dead:
		return
	for i in mini(extra, 32):
		_xp_orb_item_effects()


func on_team_leveled_up(new_level: int) -> void:
	level = new_level
	max_item_slots = level
	var gains: Dictionary = Characters.get_level_gains(GameManager.selected_char_id)
	var health_gain: float = float(gains["hp"])
	max_health += health_gain
	health += health_gain
	health_changed.emit(health, max_health)
	damage_bonus += float(gains["ap"])
	heal_regen_card_bonus += float(gains["regen"])
	_apply_weapon_bonuses()


func _process_xp_streak(delta: float) -> void:
	if xp_streak_timer <= 0.0:
		return
	xp_streak_timer -= delta
	if xp_streak_timer <= 0.0:
		xp_pickup_streak = 0


func _play_xp_pickup_sound() -> void:
	xp_pickup_streak = min(xp_pickup_streak + 1, XP_STREAK_MAX)
	xp_streak_timer = XP_STREAK_RESET_TIME
	var pitch: float = 1.0 + xp_pickup_streak * XP_STREAK_PITCH_STEP
	var delay: float = _xp_sound_queue_count * XP_SOUND_STAGGER_DELAY
	_xp_sound_queue_count += 1
	if delay <= 0.0:
		_fire_xp_sound(pitch)
	else:
		get_tree().create_timer(delay).timeout.connect(_fire_xp_sound.bind(pitch))


func _fire_xp_sound(pitch: float) -> void:
	if not is_instance_valid(self):
		return
	_xp_sound_queue_count = max(0, _xp_sound_queue_count - 1)
	if not xp_pickup_sound or not xp_pickup_sound.stream:
		return
	var s := AudioStreamPlayer2D.new()
	s.stream = xp_pickup_sound.stream
	s.volume_db = xp_pickup_sound.volume_db
	s.max_distance = xp_pickup_sound.max_distance
	s.pitch_scale = pitch
	add_child(s)
	s.play()
	s.finished.connect(s.queue_free)


func _update_walk_sound(is_moving: bool, delta: float) -> void:
	if _walk_sounds.is_empty():
		return
	if not is_moving:
		_walk_step_timer = 0.0
		return
	var own_velocity: Vector2 = velocity - _knockback_velocity
	var speed_ratio: float = clampf(own_velocity.length() / maxf(speed, 1.0), WALK_SPEED_RATIO_MIN, WALK_SPEED_RATIO_MAX)
	_walk_step_timer -= delta
	if _walk_step_timer > 0.0:
		return
	var interval_speed_ratio: float = 1.0 + (speed_ratio - 1.0) * WALK_STEP_INTERVAL_SPEED_INFLUENCE
	_walk_step_timer = WALK_STEP_INTERVAL / interval_speed_ratio
	_play_walk_step(speed_ratio)


func _play_walk_step(speed_ratio: float) -> void:
	var available: Array[AudioStreamPlayer2D] = []
	for step_sound in _walk_sounds:
		if not step_sound.playing:
			available.append(step_sound)
	if available.is_empty():
		return
	var chosen: AudioStreamPlayer2D = available.pick_random()
	chosen.pitch_scale = speed_ratio * randf_range(1.0 - WALK_SOUND_PITCH_JITTER, 1.0 + WALK_SOUND_PITCH_JITTER)
	chosen.play()


func _collect_walk_sounds() -> Array[AudioStreamPlayer2D]:
	var out: Array[AudioStreamPlayer2D] = []
	for child in get_children():
		if child is AudioStreamPlayer2D and (String(child.name).begins_with("WalkSound") or child.is_in_group("walk_sounds")):
			out.append(child)
	return out


func _nice_up(value: float, step: float = 0.5) -> float:
	return ceil(value / step) * step


func apply_upgrade(id: String, tier: int = 1) -> void:
	upgrade_counts[id] = upgrade_counts.get(id, 0) + 1
	upgrade_log.append([id, tier])
	_honey_capped(false)
	var tier_mult: float = 1.0 + float(tier - 1) * 0.3
	match id:
		"speed":
			speed_card_percent += 0.04 * tier_mult
		"max_health":
			var health_bonus: float = TierSystem.health_card_for_tier(tier)
			max_health += health_bonus
			health += health_bonus
			health_changed.emit(health, max_health)
		"damage":
			damage_bonus += 6.0 * tier_mult
			_apply_weapon_bonuses()
		"fire_rate":
			var fire_rate_bonus: float = 0.06 * tier_mult
			fire_rate_mult *= (1.0 - fire_rate_bonus)
			_apply_weapon_bonuses()
		"health_regen":
			heal_regen_card_bonus += TierSystem.regen_card_for_tier(tier)
		"shield_protection":
			var protection_bonus: float = 0.04 * tier_mult
			var base_absorption: float = float(_active_shield_type_data().get("absorption", 0.0))
			var uncapped_total: float = base_absorption + shield_protection_bonus + protection_bonus
			if uncapped_total > SHIELD_PROTECTION_CAP:
				var overflow: float = uncapped_total - SHIELD_PROTECTION_CAP
				shield_protection_bonus = SHIELD_PROTECTION_CAP - base_absorption
				shield_max_percent += overflow
				refresh_shield_stats()
			else:
				shield_protection_bonus += protection_bonus
			_recompute_shield_protection()
		"crit_chance":
			var crit_chance_gain: float = _nice_up(0.025 * 1.3, 0.005) * tier_mult
			crit_chance_bonus = min(1.0, crit_chance_bonus + crit_chance_gain)
			_apply_weapon_bonuses()
		"crit_damage":
			crit_damage_bonus += CRIT_DAMAGE_CARD_BASE * tier_mult
			_apply_weapon_bonuses()
		"pickup_range":
			pickup_range_percent += 0.30 * tier_mult
		"shield_pen_percent":
			var shield_pen_gain: float = _nice_up(0.05 * 1.3, 0.005) * tier_mult
			shield_pen_percent = min(1.0, shield_pen_percent + shield_pen_gain)
		"exp_gain":
			exp_gain_percent += 0.05 * tier_mult
		"luck":
			luck += TierSystem.luck_card_for_tier(tier)
		"range":
			weapon_range_bonus += 0.12 * tier_mult
			_apply_weapon_bonuses()
		"dodge":
			var dodge_gain: float = 0.02 * tier_mult
			dodge_chance = min(1.0, dodge_chance + dodge_gain)
		"knockback":
			var knockback_bonus: float = 70.0 * tier_mult
			knockback_stat += knockback_bonus
			knockback_force += knockback_bonus
		"lifesteal":
			lifesteal_percent += TierSystem.lifesteal_percent_for_tier(tier)
		"shield_amount":
			shield_max_percent += 0.045 * tier_mult
			refresh_shield_stats()
		"shield_flat":
			item_shield_power_flat += TierSystem.shield_flat_card_for_tier(tier)
			refresh_shield_stats()
		"shield_regen":
			item_shield_regen_flat += TierSystem.shield_regen_card_for_tier(tier)
		"heal_power":
			heal_shield_power += TierSystem.heal_power_card_for_tier(tier)
		"cooldown_reduction":
			var _cdr_before: float = get_cooldown_reduction()
			if cooldown_reduction_percent < cooldown_reduction_cap():
				cooldown_reduction_percent = min(cooldown_reduction_cap(), cooldown_reduction_percent + 0.04 * tier_mult)
			if skill_state == "cooldown":
				var raw_cd: float = _skill_timing_for(get_skill_character_id()).get("cooldown", DEFAULT_SKILL_COOLDOWN)
				var new_cd: float = raw_cd * (1.0 - get_cooldown_reduction())
				if _skill_cooldown > 0.0:
					skill_timer *= new_cd / _skill_cooldown
				_skill_cooldown = new_cd
			if skill2_state == "cooldown":
				var raw_cd2: float = _skill2_timing_for(get_skill2_id()).get("cooldown", DEFAULT_SKILL2_COOLDOWN)
				var new_cd2: float = raw_cd2 * (1.0 - get_cooldown_reduction())
				if _skill2_cooldown > 0.0:
					skill2_timer *= new_cd2 / _skill2_cooldown
				_skill2_cooldown = new_cd2
			_rescale_charge_timers(_cdr_before)
		_:
			if LevelSpecialCardsScript.is_trade(id):
				_apply_trade_card(id, tier)
	if LevelSpecialCardsScript.has_cost(id) and not LevelSpecialCardsScript.is_trade(id):
		_trade_apply_stat(LevelSpecialCardsScript.cost_stat(id), LevelSpecialCardsScript.cost_value(id, tier), false)
		_apply_weapon_bonuses()
	_honey_capped(true)
	stats_changed.emit()


func _apply_trade_card(id: String, tier: int) -> void:
	_trade_apply_stat(LevelSpecialCardsScript.gain_stat(id), LevelSpecialCardsScript.gain_value(id, tier), true)
	_trade_apply_stat(LevelSpecialCardsScript.cost_stat(id), LevelSpecialCardsScript.cost_value(id, tier), false)
	_apply_weapon_bonuses()


func _trade_apply_stat(stat: String, amount: float, gain: bool) -> void:
	if stat == "" or amount <= 0.0:
		return
	match stat:
		"damage":
			damage_bonus = maxf(0.0, damage_bonus + (amount if gain else -amount))
		"max_health":
			var new_max: float = max_health + amount if gain else maxf(LevelSpecialCardsScript.MIN_MAX_HEALTH, max_health - amount)
			var applied: float = new_max - max_health
			max_health = new_max
			health = clampf(health + maxf(applied, 0.0), 1.0, max_health)
			health_changed.emit(health, max_health)
		"speed":
			speed_card_percent = speed_card_percent + amount if gain else maxf(LevelSpecialCardsScript.MIN_SPEED_CARD, speed_card_percent - amount)
		"fire_rate":
			var f: float = maxf(0.2, 1.0 - amount)
			fire_rate_mult = fire_rate_mult * f if gain else minf(LevelSpecialCardsScript.MAX_INTERVAL_MULT, fire_rate_mult / f)
		"lifesteal":
			lifesteal_percent = maxf(0.0, lifesteal_percent + (amount if gain else -amount))
		"shield":
			shield_max_percent = shield_max_percent + amount if gain else maxf(LevelSpecialCardsScript.MIN_SHIELD_PERCENT, shield_max_percent - amount)
			refresh_shield_stats()
		"crit_chance":
			crit_chance_bonus = clampf(crit_chance_bonus + (amount if gain else -amount), 0.0, 1.0)
		"dodge":
			dodge_chance = clampf(dodge_chance + (amount if gain else -amount), 0.0, 1.0)


const MELEK_CAN_BASMA_COOLDOWN := 26.0

func _skill_timing_for(char_id: int) -> Dictionary:
	if char_id == 1 and GameManager.selected_char_id == 10:
		var base: Dictionary = SKILL_TIMING.get(1, {"duration": DEFAULT_SKILL_DURATION, "cooldown": DEFAULT_SKILL_COOLDOWN})
		return _evo_timing(char_id, {"duration": base.get("duration", DEFAULT_SKILL_DURATION), "cooldown": MELEK_CAN_BASMA_COOLDOWN})
	return _evo_timing(char_id, SKILL_TIMING.get(char_id, {"duration": DEFAULT_SKILL_DURATION, "cooldown": DEFAULT_SKILL_COOLDOWN}))


const SOVALYE_KALKAN_YENILEME_COOLDOWN := 22.5
const OAKLEY_VINES_COOLDOWN := 16.0
const MELEK_KALKAN_YENILEME_COOLDOWN := 10.35

func _skill2_timing_for(skill2_id: int) -> Dictionary:
	if skill2_id == 10:
		var base: Dictionary = SKILL2_TIMING.get(10, {"duration": DEFAULT_SKILL2_DURATION})
		if GameManager.selected_char_id == 7:
			return {"duration": base.get("duration", DEFAULT_SKILL2_DURATION), "cooldown": SOVALYE_KALKAN_YENILEME_COOLDOWN}
		if GameManager.selected_char_id == 2:
			return _evo_timing(skill2_id, {"duration": base.get("duration", DEFAULT_SKILL2_DURATION), "cooldown": OAKLEY_VINES_COOLDOWN})
		if GameManager.selected_char_id == 10:
			return _evo_timing(skill2_id, {"duration": base.get("duration", DEFAULT_SKILL2_DURATION), "cooldown": MELEK_KALKAN_YENILEME_COOLDOWN})
	return _evo_timing(skill2_id, SKILL2_TIMING.get(skill2_id, {"duration": DEFAULT_SKILL2_DURATION, "cooldown": DEFAULT_SKILL2_COOLDOWN}))


func _skill3_timing_for(skill3_id: int) -> Dictionary:
	return _evo_timing(skill3_id, SKILL3_TIMING.get(skill3_id, {"duration": DEFAULT_SKILL2_DURATION, "cooldown": DEFAULT_SKILL2_COOLDOWN}))


const SKILL2_SHIELD_COST_PERCENT_OF_MAX := 0.04
const SKILL2_SHIELD_COST_FLAT := 20.0
const SKILL_SHIELD_COST_PERCENT_OF_MAX := 0.08
const SKILL_SHIELD_COST_FLAT := 40.0

func _has_enough_ability_shield(cost: float) -> bool:
	if pixie_free_skills():
		return true
	return cost <= 0.0 or item_shield_hp + _kalkan_bagi_borrowable_shield() >= cost


func give_shield_to_house(amount: float) -> float:
	var got: float = minf(item_shield_hp, maxf(0.0, amount))
	if got <= 0.0:
		return 0.0
	var before: float = item_shield_hp
	item_shield_hp = maxf(0.0, item_shield_hp - got)
	item_shield_regen_delay = maxf(item_shield_regen_delay, _shield_hit_regen_delay())
	item_shield_changed.emit(item_shield_hp, item_shield_max)
	_kalkan_bagi_mirror(item_shield_hp - before)
	return got


func _spend_ability_shield_cost(amount: float) -> void:
	if amount <= 0.0 or pixie_free_skills():
		return
	var from_own: float = minf(item_shield_hp, amount)
	if from_own > 0.0:
		var before: float = item_shield_hp
		item_shield_hp = max(0.0, item_shield_hp - from_own)
		item_shield_changed.emit(item_shield_hp, item_shield_max)
		_kalkan_bagi_mirror(item_shield_hp - before)
	if amount - from_own > 0.0:
		_kalkan_bagi_borrow_cost(amount - from_own)


func _activate_skill2() -> void:
	var skill2_id: int = get_skill2_id()
	if skill2_id == 0:
		return
	if skill2_id == 20 and not _necro_can_press("archer"):
		return
	var skill2_shield_cost: float = _skill2_base_cost()
	if skill2_id == PembeMath.WALL_SKILL_ID:
		skill2_shield_cost *= PembeMath.wall_cost_mult(_pembe_wall_reach)
	var is_shield_related_skill2: bool = (skill2_id == 10 and GameManager.selected_char_id != 2) or skill2_id == 26 or skill2_id == 22 or skill2_id == 38 or skill2_id == 12 or skill2_id == PixieMath.E_SKILL_ID or _evo_skill_free("skill2")
	if skill2_id == 41:
		if not _vampir_try_pay_health(_vampir_skill_health_cost(VAMPIR_SKILL_COST_PERCENT), true):
			return
	elif not is_shield_related_skill2:
		if not _has_enough_ability_shield(skill2_shield_cost):
			_spawn_floating_text("MANA YETERSİZ", Color(0.4, 0.7, 1.0))
			return
		_spend_ability_shield_cost(skill2_shield_cost)
	item_shield_ability_slow_timer = ABILITY_SLOW_DURATION
	var timing: Dictionary = _skill2_timing_for(skill2_id)
	_skill2_duration = timing["duration"]
	_skill2_cooldown = timing["cooldown"] * (1.0 - get_cooldown_reduction())
	skill2_state = "active"
	skill2_timer = _skill2_duration
	skill2_total_elapsed = 0.0
	_talon_add_passive_stack()
	if skill2_id == 10 and GameManager.selected_char_id == 2:
		_notify_enchants_skill_used()
	elif skill2_id == NinjaMath.E_SKILL_ID:
		_notify_enchants_skill_used()
	elif skill2_id != 41 and skill2_id != 50 and skill2_id != CadiMath.E_SKILL_ID:
		_play_cast_animation()
	match skill2_id:
		38: _skill_talon_dash()
		12: _skill_elara_evasion()
		10: _skill_kalkan_yenileme()
		29: _skill_paladin_barrier()
		21: _skill_matthew_haste()
		50: _skill_matthew_ball()
		26: _skill_shaman_shield_totem()
		41: _skill_vampir_bat_form()
		20: _skill_necro_archers()
		47: _skill_hadime_black_hole()
		52: _skill_cadi_broom()
		54: _skill_pembe_wall()
		64: _skill_pixie_wings()
		67: _skill_ninja_dash()


func _end_skill2_effects() -> void:
	if _oakley_holding:
		_oakley_holding = false
		hold_bar_release()
	if _cadi_broom_active:
		_end_cadi_broom()
	if _dmc_e_active:
		_dmc_bull_finish(false)
	if _vampir_bat_form_active:
		_end_vampir_bat_form()
	if _matthew_ball_active:
		_end_matthew_ball()
	if not (skill_state == "active" and get_skill_character_id() == 45):
		is_kalkan_yenileme_active = false
	if get_skill2_id() == 29:
		_end_paladin_barrier()
	_oakley_e_tick_timer = 0.0
	if _melek_shield_ally_aura_on and is_instance_valid(_oakley_e_ally_target):
		_set_ally_aura(_oakley_e_ally_target, "shield", false)
	_melek_shield_ally_aura_on = false
	stop_self_aura_fx("shield")
	_oakley_e_ally_target = null
	if get_skill2_id() == NinjaMath.E_SKILL_ID:
		_ninja_end_e()
	if not _ninja_hidden:
		is_invisible = false
		modulate.a = 1.0
	if get_skill2_id() == 21:
		skill2_speed_multiplier = 1.0
		for w in owned_weapon_nodes:
			if not is_instance_valid(w):
				continue
			if "fire_rate_multiplier" in w:
				w.fire_rate_multiplier = 1.0


func _activate_skill3() -> void:
	var skill3_id: int = get_skill3_id()
	if skill3_id == 0:
		return
	if skill3_id == 11 and item_shield_max <= 0.0:
		_spawn_floating_text("MANA YETERSİZ", Color(0.4, 0.7, 1.0))
		return
	var use_ulti_tier: bool = true
	var skill3_shield_cost: float = (item_shield_max * (SKILL_SHIELD_COST_PERCENT_OF_MAX if use_ulti_tier else SKILL2_SHIELD_COST_PERCENT_OF_MAX) + (SKILL_SHIELD_COST_FLAT if use_ulti_tier else SKILL2_SHIELD_COST_FLAT)) * (1.0 - item_skill_shield_cost_reduction)
	if skill3_id == AssasinKnotMath.SKILL_ID and assasin_knot_blocked():
		return
	if skill3_id == 42:
		if is_indoors:
			return
	elif skill3_id == DemirciMath.R_SKILL_ID:
		if not _vampir_try_pay_health(_vampir_skill_health_cost(DemirciMath.R_HEALTH_COST), true):
			return
	elif skill3_id != 9 and skill3_id != 11 and not _evo_skill_free("skill3"):
		if not _has_enough_ability_shield(skill3_shield_cost):
			_spawn_floating_text("MANA YETERSİZ", Color(0.4, 0.7, 1.0))
			return
		_spend_ability_shield_cost(skill3_shield_cost)
	if skill3_id != 42:
		item_shield_ability_slow_timer = ABILITY_SLOW_DURATION
	var timing: Dictionary = _skill3_timing_for(skill3_id)
	_skill3_duration = timing["duration"]
	_skill3_cooldown = timing["cooldown"] * (1.0 - get_cooldown_reduction()) * get_pet_ult_cd_mult()
	skill3_state = "active"
	skill3_timer = _skill3_duration
	skill3_total_elapsed = 0.0
	_talon_add_passive_stack()
	_pet_on_ult_used()
	if skill3_id == 32:
		facing = "down"
	if skill3_id == ArashiMath.R_SKILL_ID or skill3_id == NinjaMath.R_SKILL_ID:
		_notify_enchants_skill_used()
	elif skill3_id != PembeMath.R_SKILL_ID and skill3_id != DemirciMath.R_SKILL_ID:
		_play_cast_animation()
	match skill3_id:
		49: _skill_shaman_golem()
		31: _skill_elara_double_fire()
		42: _vampir_start_bats()
		16: _skill_assasin_knot()
		32: _skill_melek_fear()
		11: _skill_paladin_ulti()
		39: _skill_oakley_tree()
		34: _skill_korsan_ghost_ship()
		37: _skill_talon_mirror_form()
		44: _skill_necro_army()
		48: _skill_hadime_nightmare()
		9: _skill_shield_dome()
		56: _skill_pembe_beam()
		59: _skill_demirci_r()
		62: _skill_arashi_tornado()
		65: _skill_pixie_wish()
		68: _skill_ninja_ring()


func _end_skill3_effects() -> void:
	match get_skill3_id():
		59:
			_dmc_end_r()
		62:
			_ark_end_r()
		68:
			_ninja_end_r()
		56:
			if _pembe_r_active:
				_end_pembe_beam()
		16:
			_end_assasin_knot()
		11:
			if paladin_zone_active:
				_paladin_barrier_break()
				_end_paladin_ulti()
		31:
			if elara_double_fire_active:
				_end_elara_double_fire()
		37:
			if _talon_mirror_form_active:
				_end_talon_mirror_form()
		9:
			if matthew_dome_active:
				_pop_matthew_dome(not is_dead and not is_downed, true)
		48:
			if _hadime_nightmare_active:
				_end_hadime_nightmare()
		42:
			if _vampir_bats_active:
				_vampir_stop_bats()
		49:
			if _shaman_golem_active:
				_end_shaman_golem()


func _activate_skill() -> void:
	var char_id: int = get_skill_character_id()
	if char_id == 40 and _vampir_q_targets().is_empty():
		_spawn_floating_text("HEDEF YOK", Color(1.0, 0.4, 0.4))
		return
	var skill_shield_cost: float = (item_shield_max * SKILL2_SHIELD_COST_PERCENT_OF_MAX + SKILL2_SHIELD_COST_FLAT) * (1.0 - item_skill_shield_cost_reduction)
	if char_id == DemirciMath.Q_SKILL_ID:
		if not _vampir_try_pay_health(_vampir_skill_health_cost(DemirciMath.Q_HEALTH_COST), true):
			return
	elif char_id != 3 and char_id != 45 \
			and not _evo_skill_free("skill"):
		if not _has_enough_ability_shield(skill_shield_cost):
			_spawn_floating_text("MANA YETERSİZ", Color(0.4, 0.7, 1.0))
			return
		_spend_ability_shield_cost(skill_shield_cost)
	item_shield_ability_slow_timer = ABILITY_SLOW_DURATION
	var timing: Dictionary = _skill_timing_for(char_id)
	_skill_duration = timing["duration"]
	_skill_cooldown = timing["cooldown"] * (1.0 - get_cooldown_reduction())
	skill_state = "active"
	skill_timer = _skill_duration
	skill_total_elapsed = 0.0
	_talon_add_passive_stack()
	if char_id == ArashiMath.Q_SKILL_ID or char_id == NinjaMath.Q_SKILL_ID or char_id == 3:
		_notify_enchants_skill_used()
	elif char_id != PembeMath.FLIGHT_SKILL_ID and char_id != DemirciMath.Q_SKILL_ID:
		_play_cast_animation()
	match char_id:
		1: _skill_heal()
		3: _skill_buyucu_switch_variation()
		4: _skill_shield()
		36: _skill_talon_weapon_salvo()
		11: _skill_elara_true_damage()
		30: _skill_assasin_invisibility_r()
		27: _skill_shaman_boulder()
		55: _skill_pembe_flight()
		57: _skill_demirci_q()
		60: _skill_arashi_punch()
		63: _skill_pixie_glow()
		66: _skill_ninja_bomb()
		6: _skill_haste()
		7: _skill_heal_aura()
		43: _skill_matthew_lightning_strike()
		45: _skill_sovalye_taunt()
		18: _skill_korsan_leap()
		33: _skill_oakley_bee_swarm()
		40: _skill_vampir_blood_drain()
		_: _skill_heal()


func _end_skill_effects() -> void:
	if _pembe_e_active:
		_end_pembe_flight()
	if _dmc_q_active:
		_dmc_q_burst()
	if _ark_step > 0:
		_ark_close_combo()
	for w in owned_weapon_nodes:
		if not is_instance_valid(w):
			continue
		if "rage_multiplier" in w:
			w.rage_multiplier = 1.0
		if "fire_rate_multiplier" in w:
			w.fire_rate_multiplier = 1.0
		if "aoe_radius_multiplier" in w:
			w.aoe_radius_multiplier = 1.0
	is_shielded = false
	if _evo_elara_invis_timer <= 0.0 and not _ninja_hidden:
		is_invisible = false
	skill_speed_multiplier = 1.0
	heal_regen_bonus = 0.0
	_oakley_q_tick_timer = 0.0
	if _melek_heal_ally_aura_on and is_instance_valid(_oakley_q_ally_target):
		_set_ally_aura(_oakley_q_ally_target, "heal", false)
	_melek_heal_ally_aura_on = false
	if _melek_heal_ally2_aura_on and is_instance_valid(_melek_q_ally_target2):
		_set_ally_aura(_melek_q_ally_target2, "heal", false)
	_melek_heal_ally2_aura_on = false
	_melek_q_ally_target2 = null
	stop_self_aura_fx("heal")
	_oakley_q_ally_target = null
	if not (skill3_state == "active" and get_skill3_id() == 37):
		modulate = Color(1, 1, 1, modulate.a if _ninja_hidden else 1.0)
	knockback_force = knockback_stat
	damage_taken_mult = 1.0
	anim.scale = char_base_anim_scale * _pet_size_mult
	_talon_ulti_active = false
	if get_skill_character_id() == 45:
		is_kalkan_yenileme_active = false
	if _talon_weapon_salvo_active:
		_end_talon_weapon_salvo()
	if GameManager.selected_char_id == 8:
		elara_true_damage_active = false
	if GameManager.selected_char_id == 5:
		_end_assasin_invisibility_r()


func _cancel_active_skill_early() -> void:
	_end_skill_effects()
	skill_state = "cooldown"
	skill_timer = _skill_cooldown


func _cancel_paladin_ulti_early() -> void:
	_cancel_active_skill3_early()


func _cancel_active_skill3_early() -> void:
	if skill3_state != "active":
		return
	_end_skill3_effects()
	skill3_state = "cooldown"
	skill3_timer = _skill3_cooldown


const OAKLEY_Q_INSTANT_PERCENT := 0.15
const OAKLEY_Q_TICK_PERCENT := 0.01
const OAKLEY_Q_TICK_ATTACK_RATIO := 0.60
const MELEK_Q_TICK_ATTACK_RATIO := 0.30
const OAKLEY_Q_RANGE := 300.0
const OAKLEY_Q_TICK_INTERVAL := 1.0
var _oakley_q_tick_timer: float = 0.0
var _oakley_q_ally_target: Node2D = null

const FxMelekHaloScene := preload("res://scenes/fx_melek_halo.tscn")
const MelekBondScript := preload("res://scripts/melek_bond_fx.gd")
const MelekBondMath := preload("res://scripts/melek_bond_math.gd")
const FxMelekHolyScene := preload("res://scenes/fx_melek_holy.tscn")
const MelekHolyScript := preload("res://scripts/fx_melek_holy.gd")
const FxMelekAscendScene := preload("res://scenes/fx_melek_ascend.tscn")
const MelekAscendScript := preload("res://scripts/fx_melek_ascend.gd")
var _ally_aura_fx: Dictionary = {}
var _melek_heal_ally_aura_on: bool = false
var _melek_shield_ally_aura_on: bool = false

func start_ally_aura_fx(aura_type: String, caster: Node2D = null, hand_code: int = 0) -> void:
	if _ally_aura_fx.has(aura_type) and is_instance_valid(_ally_aura_fx[aura_type]):
		return
	var fx: Node = null
	if aura_type == "heal" or aura_type == "shield":
		fx = MelekBondScript.new()
		fx.setup(aura_type, caster, hand_code)
	elif aura_type == "holy":
		fx = FxMelekHolyScene.instantiate()
		fx.set("ring_world_radius", fx.ALLY_RING_RADIUS)
	if fx == null:
		return
	add_child(fx)
	_ally_aura_fx[aura_type] = fx


func stop_ally_aura_fx(aura_type: String) -> void:
	if not _ally_aura_fx.has(aura_type):
		return
	var fx = _ally_aura_fx[aura_type]
	if is_instance_valid(fx) and fx.has_method("stop_aura"):
		fx.call("stop_aura")
	_ally_aura_fx.erase(aura_type)


func _melek_bond_holds_bubble() -> bool:
	var b: Variant = _ally_aura_fx.get("shield")
	if b == null or not is_instance_valid(b) or not (b as Object).has_method("holds_bubble"):
		return false
	return bool((b as Object).call("holds_bubble"))


func stop_self_aura_fx(aura_type: String) -> void:
	stop_ally_aura_fx(aura_type)
	if NetworkManager.net_active(self):
		NetworkManager.broadcast_ally_aura_stop.rpc(multiplayer.get_unique_id(), aura_type)


func _set_ally_aura(ally: Node2D, aura_type: String, on: bool, hand_code: int = 0) -> void:
	if not is_instance_valid(ally):
		return
	if ally.has_method("start_ally_aura_fx") and on:
		ally.start_ally_aura_fx(aura_type, self, hand_code)
	elif ally.has_method("stop_ally_aura_fx") and not on:
		ally.stop_ally_aura_fx(aura_type)
	if NetworkManager.net_active(self) and ("peer_id" in ally):
		var target_peer_id: int = int(ally.peer_id)
		if target_peer_id > 0:
			if on:
				NetworkManager.broadcast_ally_aura_start.rpc(multiplayer.get_unique_id(), target_peer_id, aura_type, hand_code)
			else:
				NetworkManager.broadcast_ally_aura_stop.rpc(target_peer_id, aura_type)


func is_melek_bonding() -> bool:
	return _cast_root_left > 0.0 and is_instance_valid(anim) and MelekBondMath.is_cast_anim(String(anim.animation))


func _melek_begin_bond_cast(allies: Array) -> PackedInt32Array:
	var codes := PackedInt32Array()
	codes.resize(allies.size())
	if GameManager.selected_char_id != 10 or is_dead or is_downed or _melek_ascending() or cadi_ride_host_peer != 0 or not is_instance_valid(anim):
		return codes
	var slots: Array[int] = []
	var dirs := PackedVector2Array()
	for i in range(allies.size()):
		var ally: Variant = allies[i]
		if ally != null and is_instance_valid(ally) and (ally as Node).has_method("start_ally_aura_fx"):
			slots.append(i)
			dirs.append((ally as Node2D).global_position - global_position)
	if dirs.is_empty():
		return codes
	var plan: Dictionary = MelekBondMath.cast_plan(dirs)
	if anim.sprite_frames == null or not anim.sprite_frames.has_animation(MelekBondMath.CAST_PREFIX + str(plan["face"])):
		return codes
	facing = plan["face"]
	_begin_cast_root(MelekBondMath.CAST_TIME, Vector2.ZERO, MelekBondMath.CAST_PREFIX)
	for k in range(slots.size()):
		codes[slots[k]] = (plan["codes"] as PackedInt32Array)[k]
	return codes


func _skill_heal() -> void:
	var is_crit: bool = _roll_ability_crit()
	var q_range: float = OAKLEY_Q_RANGE * (EVO_MELEK_RANGE_MULT if has_evo("melek_q3") else 1.0)
	_oakley_q_ally_target = _lowest_health_ally_in_range(q_range)
	_melek_q_ally_target2 = null
	if has_evo("melek_qf"):
		_melek_q_ally_target2 = _lowest_health_ally_in_range(q_range, [_oakley_q_ally_target])
	var bond_codes: PackedInt32Array = _melek_begin_bond_cast([_oakley_q_ally_target, _melek_q_ally_target2])
	var ally_gets_heal: bool = _ally_has_missing_health(_oakley_q_ally_target) or _ally_has_missing_health(_melek_q_ally_target2)
	var self_amount_mult: float = _melek_self_amount_mult(ally_gets_heal)
	var evo_heal_mult: float = EVO_MELEK_HEAL_MULT if has_evo("melek_q4") else 1.0
	var heal_amount: float = _apply_ability_crit(max_health * OAKLEY_Q_INSTANT_PERCENT * self_amount_mult * evo_heal_mult, is_crit) * heal_power_mult()
	var q_hp_before: float = health
	health = min(max_health, health + heal_amount)
	health_changed.emit(health, max_health)
	BalanceLogScript.on_gain("s:melek_can", health - q_hp_before, 0.0)
	_spawn_floating_text("%d" % int(round(heal_amount)), Color(0.4, 0.9, 0.45), true)

	_melek_heal_ally_aura_on = false
	if _oakley_q_ally_target and is_instance_valid(_oakley_q_ally_target) and "max_health" in _oakley_q_ally_target:
		var ally_heal: float = _apply_ability_crit(_oakley_q_ally_target.max_health * OAKLEY_Q_INSTANT_PERCENT * evo_heal_mult, _roll_ability_crit())
		_apply_heal_to_ally(_oakley_q_ally_target, ally_heal, &"s:melek_can")
		_set_ally_aura(_oakley_q_ally_target, "heal", true, bond_codes[0])
		_melek_heal_ally_aura_on = true
	_melek_heal_ally2_aura_on = false
	if has_evo("melek_qf"):
		if _melek_q_ally_target2 and is_instance_valid(_melek_q_ally_target2) and "max_health" in _melek_q_ally_target2:
			var ally2_heal: float = _apply_ability_crit(_melek_q_ally_target2.max_health * OAKLEY_Q_INSTANT_PERCENT * evo_heal_mult * EVO_MELEK_SECOND_TARGET_RATIO, _roll_ability_crit())
			_apply_heal_to_ally(_melek_q_ally_target2, ally2_heal, &"s:melek_can")
			_set_ally_aura(_melek_q_ally_target2, "heal", true, bond_codes[1])
			_melek_heal_ally2_aura_on = true
	_melek_refresh_q_buffs()

	_oakley_q_tick_timer = OAKLEY_Q_TICK_INTERVAL
	if GameManager.selected_char_id == 10:
		stop_self_aura_fx("heal")
		_ally_aura_fx["heal"] = _play_and_broadcast_skill_fx(FxMelekHaloScene, {"aura_type": "heal", "cast_codes": bond_codes})
		return
	_spawn_burst(Color(0.3, 1.0, 0.4))
	if FxOykuHealScene:
		var fx := FxOykuHealScene.instantiate() as Node2D
		add_child(fx)
	_broadcast_skill_scene("res://scenes/fx_oyku_heal.tscn")


func _ally_is_down(ally: Variant) -> bool:
	return ally != null and is_instance_valid(ally) and (ally.get("is_dead") == true or ally.get("is_downed") == true)


func _apply_heal_to_ally(ally: Node2D, amount: float, src: StringName = &"") -> void:
	if amount <= 0.0 or not is_instance_valid(ally) or _ally_is_down(ally):
		return
	amount *= heal_power_mult()
	_item_light_guard_on_support(ally)
	if src != &"":
		var room: float = (float(ally.get("max_health")) - float(ally.get("health"))) if ally.get("max_health") != null and ally.get("health") != null else amount
		BalanceLogScript.on_gain(String(src), minf(amount, maxf(room, 0.0)), 0.0)
	if "peer_id" in ally:
		var target_peer_id: int = int(ally.peer_id)
		if target_peer_id > 0 and NetworkManager.net_active(self):
			if ally.has_method("show_support_number"):
				ally.show_support_number(amount, false)
			NetworkManager.sync_ally_heal.rpc(target_peer_id, amount)
			NetworkManager.report_support(target_peer_id)
			return
	if ally.has_method("heal"):
		ally.heal(amount)


func _apply_shield_heal_to_ally(ally: Node2D, amount: float, src: StringName = &"") -> void:
	if amount <= 0.0 or not is_instance_valid(ally) or _ally_is_down(ally):
		return
	amount *= heal_power_mult()
	_item_light_guard_on_support(ally)
	if src != &"":
		var room: float = (float(ally.get("item_shield_max")) - float(ally.get("item_shield_hp"))) if ally.get("item_shield_max") != null and ally.get("item_shield_hp") != null else amount
		BalanceLogScript.on_gain(String(src), 0.0, minf(amount, maxf(room, 0.0)))
	if "peer_id" in ally:
		var target_peer_id: int = int(ally.peer_id)
		if target_peer_id > 0 and NetworkManager.net_active(self):
			if ally.has_method("show_support_number"):
				ally.show_support_number(amount, true)
			NetworkManager.sync_ally_shield_heal.rpc(target_peer_id, amount)
			NetworkManager.report_support(target_peer_id)
			return
	if ally.has_method("heal_shield"):
		ally.heal_shield(amount)


func _spawn_wave_beam_to_ally(target: Node2D, wave_type: String) -> void:
	if not is_instance_valid(target):
		return
	if wave_type == "heal" or wave_type == "shield":
		MelekBondScript.pulse_on(target, wave_type)
	elif FxWaveBeamScene:
		var wave: Node2D = FxWaveBeamScene.instantiate() as Node2D
		get_tree().current_scene.add_child(wave)
		if wave.has_method("setup"):
			wave.setup(global_position, target, wave_type, self)
	if NetworkManager.net_active(self):
		var target_path: String = String(target.get_path())
		var target_peer_id: int = int(target.peer_id) if "peer_id" in target else 0
		NetworkManager.broadcast_wave_fx.rpc(global_position, target_path, wave_type, multiplayer.get_unique_id(), target_peer_id)


func _process_healer_heal_tick(delta: float) -> void:
	if skill_state != "active" or get_skill_character_id() != 1:
		return
	_oakley_q_tick_timer -= delta
	if _oakley_q_tick_timer > 0.0:
		return
	_oakley_q_tick_timer += OAKLEY_Q_TICK_INTERVAL

	var attack_ratio: float = MELEK_Q_TICK_ATTACK_RATIO if GameManager.selected_char_id == 10 else OAKLEY_Q_TICK_ATTACK_RATIO
	var evo_heal_mult: float = EVO_MELEK_HEAL_MULT if has_evo("melek_q4") else 1.0
	var attack_power_bonus: float = damage_bonus * attack_ratio
	var ally_in_range: bool = _melek_bond_holds(_oakley_q_ally_target, OAKLEY_Q_RANGE, "melek_q3") \
			and "max_health" in _oakley_q_ally_target
	var ally2_in_range: bool = _melek_bond_holds(_melek_q_ally_target2, OAKLEY_Q_RANGE, "melek_q3") \
			and "max_health" in _melek_q_ally_target2
	var ally_gets_heal: bool = (ally_in_range and _ally_has_missing_health(_oakley_q_ally_target)) \
			or (ally2_in_range and _ally_has_missing_health(_melek_q_ally_target2))
	var self_amount_mult: float = _melek_self_amount_mult(ally_gets_heal)

	var self_tick: float = _apply_ability_crit((max_health * OAKLEY_Q_TICK_PERCENT + attack_power_bonus) * self_amount_mult * evo_heal_mult, _roll_ability_crit()) * heal_power_mult()
	if self_tick > 0.0 and health < max_health:
		var tick_hp_before: float = health
		health = min(max_health, health + self_tick)
		health_changed.emit(health, max_health)
		BalanceLogScript.on_gain("s:melek_can", health - tick_hp_before, 0.0)

	if ally_in_range:
		var ally_tick: float = _apply_ability_crit((_oakley_q_ally_target.max_health * OAKLEY_Q_TICK_PERCENT + attack_power_bonus) * evo_heal_mult, _roll_ability_crit())
		if ally_tick > 0.0:
			_apply_heal_to_ally(_oakley_q_ally_target, ally_tick, &"s:melek_can")
			_spawn_wave_beam_to_ally(_oakley_q_ally_target, "heal")
	if ally2_in_range:
		var ally2_tick: float = _apply_ability_crit((_melek_q_ally_target2.max_health * OAKLEY_Q_TICK_PERCENT + attack_power_bonus) * evo_heal_mult * EVO_MELEK_SECOND_TARGET_RATIO, _roll_ability_crit())
		if ally2_tick > 0.0:
			_apply_heal_to_ally(_melek_q_ally_target2, ally2_tick, &"s:melek_can")
			_spawn_wave_beam_to_ally(_melek_q_ally_target2, "heal")
	if ally2_in_range and not _melek_heal_ally2_aura_on:
		_set_ally_aura(_melek_q_ally_target2, "heal", true)
		_melek_heal_ally2_aura_on = true
	elif not ally2_in_range and _melek_heal_ally2_aura_on:
		_set_ally_aura(_melek_q_ally_target2, "heal", false)
		_melek_heal_ally2_aura_on = false
	_melek_refresh_q_buffs()
	if ally_in_range and not _melek_heal_ally_aura_on:
		_set_ally_aura(_oakley_q_ally_target, "heal", true)
		_melek_heal_ally_aura_on = true
	elif not ally_in_range and _melek_heal_ally_aura_on:
		_set_ally_aura(_oakley_q_ally_target, "heal", false)
		_melek_heal_ally_aura_on = false


const BUYUCU_VARIATION_COUNT := 4
const BUYUCU_VARIATION_SKILL2_IDS: Array[int] = [22, 23, 24, 25]
const BUYUCU_VARIATION_NAMES: Array[String] = [
	"Arcane Lanet", "Don Nova", "Hortum", "Meteor Patlaması",
]

const BUYUCU_ARCANE_BOUNCE_COUNT := 4
const BUYUCU_ARCANE_BOUNCE_RATIO := 0.80
const BUYUCU_ARCANE_BOUNCE_RANGE := 280.0
const BUYUCU_ARCANE_BOUNCE_DELAY := 0.10

const BUYUCU_NOVA_RADIUS := 320.0
const BUYUCU_NOVA_SLOW_PERCENT := 0.8
const BUYUCU_NOVA_SLOW_DURATION := 6.0
const BUYUCU_NOVA_DAMAGE_RATIO := 2.0

const BUYUCU_PASSIVE_SHOT_MULT := 1.6

const BUYUCU_TORNADO_COUNT := 3
const BUYUCU_TORNADO_DURATION := 15.0
const BUYUCU_TORNADO_HIT_RATIO := 0.90
const BUYUCU_TORNADO_HIT_INTERVAL := 1.0
const BUYUCU_TORNADO_RADIUS := 380.0
const BUYUCU_TORNADO_TOUCH_RADIUS := 46.0

const BUYUCU_METEOR_CAN_MOVE := true
const BUYUCU_METEOR_AIM_CHANCE := 0.8
const BUYUCU_METEOR_CHANNEL_TIME := 3.0
const BUYUCU_METEOR_RADIUS := 420.0
const BUYUCU_METEOR_HIT_RATIO := 1.20
const BUYUCU_METEOR_IMPACT_RADIUS := 70.0
const BUYUCU_METEOR_INTERVAL := 0.4
const BUYUCU_METEOR_TELEGRAPH_TIME := 0.5

const FxKorsanExplosionScene := preload("res://scenes/fx_korsan_explosion.tscn")
const FxLightningChainScene := preload("res://scenes/fx_lightning_chain.tscn")
const FxSkillRingScene := preload("res://scenes/fx_skill_ring.tscn")
const FxArcaneSkullBounceScene := preload("res://scenes/fx_arcane_skull_bounce.tscn")
const FxFrostNovaBurstScene := preload("res://scenes/fx_frost_nova_burst.tscn")
const FxFrostNovaBurstScript := preload("res://scripts/fx_frost_nova_burst.gd")
const FxMeteorStrikeScene := preload("res://scenes/fx_meteor_strike.tscn")
const FxBuyucuMeteorChannelScene := preload("res://scenes/fx_buyucu_meteor_channel.tscn")
const FxBuyucuTornadoScript := preload("res://scripts/fx_buyucu_tornado.gd")
const BuyucuCast := preload("res://scripts/buyucu_cast.gd")
const FxBuyucuHandCurseScene := preload("res://scenes/fx_buyucu_el_lanet.tscn")
const FxBuyucuHandWindScene := preload("res://scenes/fx_buyucu_el_hortum.tscn")
const FxBuyucuHandIceScene := preload("res://scenes/fx_buyucu_el_buz.tscn")

var buyucu_variation: int = 0
var buyucu_variation_set: int = 0
const BUYUCU_SET_E_VARIATIONS: Array[int] = [0, 2]
const BUYUCU_SET_R_VARIATIONS: Array[int] = [1, 3]
var _buyucu_variation_cooldowns: Array[float] = [0.0, 0.0, 0.0, 0.0]
var is_buyucu_channeling: bool = false
var _buyucu_meteor_channel_active: bool = false
var _buyucu_meteor_channel_timer: float = 0.0
var _buyucu_meteor_origin: Vector2 = Vector2.ZERO
var _buyucu_meteor_spawn_timer: float = 0.0
var _buyucu_meteor_power: float = 1.0
var _buyucu_active_tornadoes: Array = []
var _buyucu_tornado_stunned: Dictionary = {}
const BuyucuLevitateScript := preload("res://scripts/buyucu_levitate.gd")


func _process_buyucu(delta: float) -> void:
	if GameManager.selected_char_id != 4:
		return
	_tick_buyucu_cooldowns(_rdelta(delta))
	_buyucu_active_tornadoes = _buyucu_active_tornadoes.filter(func(t): return is_instance_valid(t))
	_process_buyucu_meteor(delta)
	_process_buyucu_cast(delta)
	_process_buyucu_nova(delta)


func _tick_buyucu_cooldowns(delta: float) -> void:
	if GameManager.selected_char_id != 4:
		return
	for i in range(BUYUCU_VARIATION_COUNT):
		if _buyucu_variation_cooldowns[i] > 0.0:
			_buyucu_variation_cooldowns[i] = max(0.0, _buyucu_variation_cooldowns[i] - delta * _skill_cd_rate())


func get_buyucu_variation_name() -> String:
	return BUYUCU_VARIATION_NAMES[buyucu_variation]


func get_buyucu_variation_name_r() -> String:
	return BUYUCU_VARIATION_NAMES[BUYUCU_SET_R_VARIATIONS[buyucu_variation_set]]


func _buyucu_variation_desc_for(variation: int, kind: String) -> String:
	var text: String = _buyucu_variation_text(variation)
	var paren: int = text.find(" (")
	return kind + text.substr(paren) if paren > 0 else text


func _buyucu_variation_text(variation: int) -> String:
	match variation:
		0:
			return Loc.t("TEMEL (Arcane Lanet): mana kalkanı harcamaz; yaratıklar arasında %d kez sekip her sekişte gücünün %%%d'ü kadar hasar verir. (%.0fsn bekleme)") % [
				_buyucu_arcane_bounce_count(), int(round(_buyucu_arcane_ratio() * 100.0)), float(SKILL2_TIMING[22]["cooldown"])]
		1:
			return Loc.t("TEMEL (Don Nova): 0.5sn durup odaklanır, sonra yavaşça yayılan buz dalgası değdiği yaratıkları %.0fsn boyunca %%%d yavaşlatır ve gücünün %%%d'ü kadar hasar verir. (%.0fsn bekleme)") % [
				BUYUCU_NOVA_SLOW_DURATION, int(BUYUCU_NOVA_SLOW_PERCENT * 100.0), int(BUYUCU_NOVA_DAMAGE_RATIO * 100.0), float(SKILL2_TIMING[23]["cooldown"])]
		2:
			return Loc.t("ULTİ (Hortum): %.0fsn boyunca dolaşan %d hortum çıkarır, her biri değdiği yaratığa saniyede en fazla 1 kez gücünün %%%d'ü kadar hasar verir. (%.0fsn bekleme)") % [
				BUYUCU_TORNADO_DURATION, _buyucu_tornado_count(), int(round(_buyucu_tornado_ratio() * 100.0)), float(SKILL2_TIMING[24]["cooldown"])]
		3:
			return Loc.t("ULTİ (Meteor Patlaması): %.0fsn odaklanıp (yürüyebilirsin) çevrendeki yaratıkların üstüne gücünün %%%d'ü kadar hasar veren meteorlar yağdırır. (%.0fsn bekleme)") % [
				BUYUCU_METEOR_CHANNEL_TIME, int(BUYUCU_METEOR_HIT_RATIO * 100.0), float(SKILL2_TIMING[25]["cooldown"])]
		_:
			return ""


func _buyucu_variation_short_for(variation: int, kind: String) -> String:
	var fmt: String = ""
	var args: Array = []
	match variation:
		0:
			fmt = Loc.t_short("TEMEL (Arcane Lanet): %d kez seken büyü, her sekişte gücünün %%%d'ü kadar hasar.")
			args = [_buyucu_arcane_bounce_count(), int(round(_buyucu_arcane_ratio() * 100.0))]
		1:
			fmt = Loc.t_short("TEMEL (Don Nova): buz dalgası %.0fsn %%%d yavaşlatır, gücünün %%%d'ü kadar hasar verir.")
			args = [BUYUCU_NOVA_SLOW_DURATION, int(BUYUCU_NOVA_SLOW_PERCENT * 100.0), int(BUYUCU_NOVA_DAMAGE_RATIO * 100.0)]
		2:
			fmt = Loc.t_short("ULTİ (Hortum): %.0fsn dolaşan %d hortum, değdiğine gücünün %%%d'ü kadar hasar.")
			args = [BUYUCU_TORNADO_DURATION, _buyucu_tornado_count(), int(round(_buyucu_tornado_ratio() * 100.0))]
		3:
			fmt = Loc.t_short("ULTİ (Meteor Patlaması): %.0fsn odaklanıp çevreye gücünün %%%d'ü kadar hasar veren meteorlar yağdırır.")
			args = [BUYUCU_METEOR_CHANNEL_TIME, int(BUYUCU_METEOR_HIT_RATIO * 100.0)]
	if fmt == "":
		return _buyucu_variation_desc_for(variation, kind)
	var text: String = fmt % args
	var paren: int = text.find(" (")
	return kind + text.substr(paren) if paren > 0 else text


func get_buyucu_variation_short() -> String:
	return _buyucu_variation_short_for(BUYUCU_SET_E_VARIATIONS[buyucu_variation_set], "TEMEL")


func get_buyucu_variation_short_r() -> String:
	return _buyucu_variation_short_for(BUYUCU_SET_R_VARIATIONS[buyucu_variation_set], "ULTİ")


func get_buyucu_variation_desc() -> String:
	return _buyucu_variation_desc_for(BUYUCU_SET_E_VARIATIONS[buyucu_variation_set], "TEMEL")


func get_buyucu_variation_desc_r() -> String:
	return _buyucu_variation_desc_for(BUYUCU_SET_R_VARIATIONS[buyucu_variation_set], "ULTİ")


func get_buyucu_variation_cooldown_remaining() -> float:
	return _buyucu_variation_cooldowns[buyucu_variation]


func get_buyucu_variation_cooldown_remaining_r() -> float:
	return _buyucu_variation_cooldowns[BUYUCU_SET_R_VARIATIONS[buyucu_variation_set]]


const FxMageSwapScene := preload("res://scenes/fx_mage_swap.tscn")

func _skill_buyucu_switch_variation() -> void:
	buyucu_variation_set = 1 - buyucu_variation_set
	buyucu_variation = BUYUCU_SET_E_VARIATIONS[buyucu_variation_set]
	_spawn_floating_text(BUYUCU_VARIATION_NAMES[buyucu_variation], Color(0.75, 0.45, 1.0))
	_play_and_broadcast_skill_fx(FxMageSwapScene, {"target_set": buyucu_variation_set})
	_play_networked_sound("res://assets/audio/arcane_attack.mp3", randf_range(1.35, 1.55), -4.0)
	if has_evo("buyucu_q1") and item_shield_max > 0.0 and Time.get_ticks_msec() >= _evo_buyucu_q1_ready_msec:
		_evo_buyucu_q1_ready_msec = Time.get_ticks_msec() + int(EVO_BUYUCU_Q1_COOLDOWN * 1000.0)
		heal_shield(item_shield_max * EVO_BUYUCU_Q1_SHIELD_RATIO, true, true, &"s:buyucu_degisim")
		_play_and_broadcast_skill_fx(FxEvoShieldRefillScene)


func _buyucu_try_activate_variation() -> void:
	buyucu_variation = BUYUCU_SET_E_VARIATIONS[buyucu_variation_set]
	if _buyucu_variation_cooldowns[buyucu_variation] > 0.0:
		return
	if buyucu_variation == 0 and not _find_closest_enemy_in_range(global_position, BUYUCU_ARCANE_BOUNCE_RANGE):
		_spawn_floating_text("HEDEF YOK", Color(0.7, 0.5, 1.0))
		return
	var skill2_shield_cost: float = (item_shield_max * SKILL2_SHIELD_COST_PERCENT_OF_MAX + SKILL2_SHIELD_COST_FLAT) * (1.0 - item_skill_shield_cost_reduction) \
			* _buyucu_shield_cost_mult(buyucu_variation)
	if not _has_enough_ability_shield(skill2_shield_cost):
		_spawn_floating_text("MANA YETERSİZ", Color(0.4, 0.7, 1.0))
		return
	_spend_ability_shield_cost(skill2_shield_cost)
	item_shield_ability_slow_timer = ABILITY_SLOW_DURATION
	var timing: Dictionary = _skill2_timing_for(BUYUCU_VARIATION_SKILL2_IDS[buyucu_variation])
	_buyucu_variation_cooldowns[buyucu_variation] = float(timing["cooldown"]) * (1.0 - get_cooldown_reduction())
	_play_cast_animation()
	_buyucu_cast_variation(buyucu_variation, "skill2")


func _buyucu_try_activate_variation_r() -> void:
	var variation: int = BUYUCU_SET_R_VARIATIONS[buyucu_variation_set]
	if _buyucu_variation_cooldowns[variation] > 0.0:
		return
	var skill3_shield_cost: float = (item_shield_max * SKILL_SHIELD_COST_PERCENT_OF_MAX + SKILL_SHIELD_COST_FLAT) * (1.0 - item_skill_shield_cost_reduction) \
			* _buyucu_shield_cost_mult(variation)
	if skill3_shield_cost > 0.0:
		if not _has_enough_ability_shield(skill3_shield_cost):
			_spawn_floating_text("MANA YETERSİZ", Color(0.4, 0.7, 1.0))
			return
		_spend_ability_shield_cost(skill3_shield_cost)
	item_shield_ability_slow_timer = ABILITY_SLOW_DURATION
	var timing: Dictionary = _skill2_timing_for(BUYUCU_VARIATION_SKILL2_IDS[variation])
	_buyucu_variation_cooldowns[variation] = float(timing["cooldown"]) * (1.0 - get_cooldown_reduction()) * get_pet_ult_cd_mult()
	_play_cast_animation()
	_buyucu_cast_variation(variation, "skill3")
	_pet_on_ult_used()


func _spawn_world_explosion_fx(pos: Vector2, fx_scale: float = 1.0) -> void:
	var fx: Node2D = FxArcaneBlastScene.instantiate() as Node2D
	fx.scale = Vector2.ONE * fx_scale
	get_tree().current_scene.add_child(fx)
	fx.global_position = pos
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "hitscan_impact", pos, {
			"scene_path": FxArcaneBlastScene.resource_path,
			"fx_scale": fx_scale,
		})


func _find_closest_enemy_in_range(origin: Vector2, max_range: float, exclude: Array = []) -> Node2D:
	var closest: Node2D = null
	var min_d: float = max_range
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if e in exclude:
			continue
		if not VisionFogScript.can_target(e):
			continue
		var d: float = origin.distance_to(e.global_position)
		if d <= min_d:
			min_d = d
			closest = e
	return closest


func _spawn_ring_sized(radius: float, color: Color) -> void:
	if not FxSkillRingScene:
		return
	var ring: Node2D = FxSkillRingScene.instantiate() as Node2D
	get_tree().current_scene.add_child(ring)
	ring.global_position = global_position
	if ring.has_method("setup"):
		ring.setup(radius, color)
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "skill_ring", global_position, {
			"radius": radius,
			"color": color,
		})


func _spawn_local_telegraph_ring(pos: Vector2, radius: float, color: Color) -> void:
	if not FxSkillRingScene:
		return
	var ring: Node2D = FxSkillRingScene.instantiate() as Node2D
	get_tree().current_scene.add_child(ring)
	ring.global_position = pos
	if ring.has_method("setup"):
		ring.setup(radius, color)
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "hitscan_impact", pos, {
			"scene_path": "res://scenes/fx_skill_ring.tscn",
			"radius": radius,
			"color": color,
		})


func _play_networked_sound(path: String, pitch: float, volume_db: float = 0.0) -> void:
	if not is_inside_tree() or get_tree().current_scene == null or not ResourceLoader.exists(path):
		return
	var stream: AudioStream = load(path) as AudioStream
	if not stream:
		return
	var asp := AudioStreamPlayer2D.new()
	get_tree().current_scene.add_child(asp)
	asp.global_position = global_position
	asp.stream = stream
	asp.pitch_scale = pitch
	asp.volume_db = volume_db
	asp.max_distance = 1500.0
	asp.finished.connect(asp.queue_free)
	asp.play()
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "weapon_sound", global_position, {
			"sound_path": path,
			"pitch": pitch,
			"volume_db": volume_db,
		})


const SKILL_SFX := {
	"talon_dash": -1.5, "talon_salvo": -1.0, "talon_mirror": -4.0,
	"oakley_vines": -3.0, "oakley_bond": -4.5,
	"sovalye_taunt": -2.5, "sovalye_barrier": -4.5,
	"elara_evasion": -1.0,
	"korsan_bomb_place": -2.0, "korsan_gemi": -4.0,
	"melek_ulti": -1.5,
	"necro_skeleton": -2.0, "necro_golem": -5.0, "necro_skull": -3.5,
	"vampir_drain": -4.0, "vampir_bat_form": -3.0, "vampir_bats": -1.0,
	"hadime_q": -4.0, "hadime_q_spell": -4.0, "hadime_curse": -9.0, "hadime_blackhole": -3.0, "hadime_nightmare": -4.5, "hadime_ghost": -3.0,
	"shaman_golem_form": -3.0, "shaman_golem_oto": -12.4, "shaman_golem_q": -0.9, "shaman_golem_e": -0.5,
}


func _play_skill_sfx(key: String, pitch: float = 1.0) -> void:
	if not SKILL_SFX.has(key):
		return
	_play_networked_sound("res://assets/audio/skills/%s.wav" % key, pitch * randf_range(0.97, 1.03), float(SKILL_SFX[key]))


func _skill_buyucu_arcane_curse() -> bool:
	var start: Node2D = _find_closest_enemy_in_range(global_position, BUYUCU_ARCANE_BOUNCE_RANGE)
	if not start:
		_spawn_floating_text("HEDEF YOK", Color(0.7, 0.5, 1.0))
		return false
	var to_start: Vector2 = start.global_position - global_position
	if not _buyucu_begin_pose(BuyucuCast.CURSE_PREFIX, BuyucuCast.CURSE_TIME, to_start):
		_begin_cast_root(CAST_ROOT_TIME, to_start, "cast")
		_run_buyucu_arcane_bounce(start, _buyucu_cast_power, _cast_hand_pos(start.global_position))
		return true
	_buyucu_begin_cast(0, 1)
	_buyucu_cast_target = start
	var hand: Vector2 = BuyucuCast.art_to_global(anim, BuyucuCast.curse_launch(facing))
	_play_and_broadcast_skill_fx(FxBuyucuHandCurseScene, {"face": facing, "aim": (start.global_position - hand).angle()})
	return true


var _buyucu_cast_kind: int = -1
var _buyucu_cast_t: float = 0.0
var _buyucu_cast_out: int = 0
var _buyucu_cast_count: int = 0
var _buyucu_cast_held_power: float = 1.0
var _buyucu_cast_target: Node2D = null


func is_buyucu_hand_casting() -> bool:
	return _buyucu_cast_kind >= 0 or (_cast_root_left > 0.0 and is_instance_valid(anim) and BuyucuCast.is_cast_anim(String(anim.animation)))


func _buyucu_begin_pose(prefix: String, duration: float, face_dir: Vector2 = Vector2.ZERO) -> bool:
	if is_dead or is_downed or _cadi_broom_active or cadi_ride_host_peer != 0 or not is_instance_valid(anim) or anim.sprite_frames == null:
		return false
	var dir: String = CharAnim.facing_of(face_dir) if face_dir.length_squared() > 0.0001 else facing
	if not anim.sprite_frames.has_animation(prefix + dir):
		return false
	facing = dir
	_begin_cast_root(duration, Vector2.ZERO, prefix)
	anim.set_frame_and_progress(0, 0.0)
	return true


func _buyucu_begin_cast(kind: int, count: int) -> void:
	_buyucu_cast_kind = kind
	_buyucu_cast_t = 0.0
	_buyucu_cast_out = 0
	_buyucu_cast_count = count
	_buyucu_cast_held_power = _buyucu_cast_power


func _buyucu_cancel_cast() -> void:
	_buyucu_nova_focus_timer = 0.0
	if _buyucu_cast_kind < 0:
		return
	if _buyucu_cast_out == 0:
		_buyucu_variation_cooldowns[_buyucu_cast_kind] = 0.0
	_buyucu_cast_kind = -1


func _process_buyucu_cast(delta: float) -> void:
	if _buyucu_cast_kind < 0:
		return
	if is_dead or is_downed:
		_buyucu_cancel_cast()
		return
	_buyucu_cast_t += delta
	if _buyucu_cast_kind == 0:
		if _buyucu_cast_out == 0 and _buyucu_cast_t >= BuyucuCast.CURSE_RELEASE:
			_buyucu_cast_out = 1
			_buyucu_throw_curse()
		if _buyucu_cast_t >= BuyucuCast.CURSE_TIME:
			_buyucu_cast_kind = -1
		return
	while _buyucu_cast_out < _buyucu_cast_count and _buyucu_cast_t >= BuyucuCast.wind_release_at(_buyucu_cast_out, _buyucu_cast_count):
		_buyucu_release_tornado(_buyucu_cast_out, _buyucu_cast_held_power, true)
		_buyucu_cast_out += 1
	if _buyucu_cast_t >= BuyucuCast.WIND_TIME:
		_buyucu_cast_kind = -1


func _buyucu_cast_face() -> String:
	var clip: String = String(anim.animation)
	return CharAnim.dir_of(clip) if BuyucuCast.is_cast_anim(clip) else facing


func _buyucu_throw_curse() -> void:
	var target: Node2D = null
	if is_instance_valid(_buyucu_cast_target) and _buyucu_cast_target.get("is_dead") != true:
		target = _buyucu_cast_target
	else:
		target = _find_closest_enemy_in_range(global_position, BUYUCU_ARCANE_BOUNCE_RANGE)
	_buyucu_cast_target = null
	if target == null:
		_buyucu_variation_cooldowns[0] = 0.0
		_spawn_floating_text("HEDEF YOK", Color(0.7, 0.5, 1.0))
		return
	_run_buyucu_arcane_bounce(target, _buyucu_cast_held_power, BuyucuCast.art_to_global(anim, BuyucuCast.curse_launch(_buyucu_cast_face())))


func _run_buyucu_arcane_bounce(first_target: Node2D, power: float = 1.0, launch_from: Vector2 = Vector2.INF) -> void:
	var dmg: float = damage_bonus * _buyucu_arcane_ratio() * power
	var bounce_count: int = _buyucu_arcane_bounce_count()
	var visited: Array = []
	var from_pos: Vector2 = global_position if launch_from == Vector2.INF else launch_from
	var current_target: Node2D = first_target
	for i in range(bounce_count):
		if not is_instance_valid(current_target) or current_target.get("is_dead") == true:
			break
		visited.append(current_target)
		var launch_to: Vector2 = current_target.global_position
		_spawn_arcane_bounce_fx(from_pos, current_target, power, i)
		await get_tree().create_timer(_buyucu_arcane_flight_time(from_pos, launch_to)).timeout
		if not is_instance_valid(self) or not is_inside_tree():
			return
		var alive: bool = is_instance_valid(current_target) and current_target.get("is_dead") != true
		var hit_pos: Vector2 = current_target.global_position if is_instance_valid(current_target) else launch_to
		if alive and current_target.has_method("take_damage"):
			var is_crit: bool = _roll_ability_crit()
			var hit_dmg: float = _apply_ability_crit(dmg, is_crit) * PembeWallScript.skill_amp(get_tree(), from_pos, hit_pos)
			BalanceLogScript.tag(&"s:buyucu_sekme")
			current_target.take_damage(hit_dmg, is_crit)
			if has_evo("buyucu_e1"):
				_buyucu_arcane_explode(hit_pos, hit_dmg * EVO_BUYUCU_ARCANE_BLAST_RATIO, is_crit, current_target, power)
		if alive and has_evo("buyucu_e4") and is_instance_valid(current_target) and current_target.has_method("apply_skill_push"):
			current_target.apply_skill_push(hit_pos - from_pos, EVO_BUYUCU_ARCANE_PUSH)
		from_pos = hit_pos
		if i < bounce_count - 1:
			await get_tree().create_timer(BUYUCU_ARCANE_BOUNCE_DELAY).timeout
			if not is_instance_valid(self) or not is_inside_tree():
				return
			if is_instance_valid(current_target):
				from_pos = current_target.global_position
			var next_target: Node2D = _find_closest_enemy_in_range(from_pos, BUYUCU_ARCANE_BOUNCE_RANGE, visited)
			if not next_target:
				break
			current_target = next_target


static func _buyucu_arcane_flight_time(from: Vector2, to: Vector2) -> float:
	return clampf(from.distance_to(to) / FxArcaneSkullBounce.SPEED, 0.05, 0.6)


func _spawn_arcane_bounce_fx(from_pos: Vector2, to_node: Node2D, fx_scale: float = 1.0, hop: int = 0) -> void:
	if not is_instance_valid(to_node):
		return
	if FxArcaneSkullBounceScene:
		var fx: Node2D = FxArcaneSkullBounceScene.instantiate() as Node2D
		fx.scale = Vector2.ONE * fx_scale
		fx.set("hop", hop)
		fx.set("blast", has_evo("buyucu_e1"))
		get_tree().current_scene.add_child(fx)
		if fx.has_method("setup"):
			fx.setup(from_pos, to_node)
	if NetworkManager.net_active(self) and not NetworkManager.should_throttle("buyucu_chain_%d" % multiplayer.get_unique_id(), 0.05):
		var data: Dictionary = {"from_pos": from_pos}
		if fx_scale != 1.0:
			data["fx_scale"] = fx_scale
		if hop > 0:
			data["hop"] = hop
		if has_evo("buyucu_e1"):
			data["blast"] = true
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "arcane_skull_bounce", to_node.global_position, data)


const BUYUCU_NOVA_FOCUS_TIME := BuyucuCast.NOVA_FOCUS
const BUYUCU_NOVA_WAVE_TIME: float = FxFrostNovaBurstScript.DEFAULT_DURATION
const BUYUCU_NOVA_SOUND := "res://assets/audio/skills/buyucu_don_nova.wav"
const BUYUCU_NOVA_SOUND_DB := -13.3
var _buyucu_nova_focus_timer: float = 0.0
var _buyucu_nova_power: float = 1.0
var _buyucu_nova_wave: Dictionary = {}


func _skill_buyucu_frost_nova() -> void:
	_buyucu_nova_power = _buyucu_cast_power
	_buyucu_nova_focus_timer = BUYUCU_NOVA_FOCUS_TIME
	if _buyucu_begin_pose(BuyucuCast.NOVA_PREFIX, BuyucuCast.NOVA_TIME):
		_play_and_broadcast_skill_fx(FxBuyucuHandIceScene, {"face": facing})
	_play_networked_sound(BUYUCU_NOVA_SOUND, 1.0, BUYUCU_NOVA_SOUND_DB)


func is_buyucu_nova_focusing() -> bool:
	return _buyucu_nova_focus_timer > 0.0


func _process_buyucu_nova(delta: float) -> void:
	if _buyucu_nova_focus_timer > 0.0:
		if is_dead or is_downed:
			_buyucu_nova_focus_timer = 0.0
		else:
			if is_instance_valid(anim) and not anim.is_playing():
				var clip: String = _cast_anim_name()
				if clip != "":
					_play_action_anim(clip)
			_buyucu_nova_focus_timer -= delta
			if _buyucu_nova_focus_timer <= 0.0:
				_buyucu_nova_focus_timer = 0.0
				_buyucu_nova_release()
	if not _buyucu_nova_wave.is_empty():
		_process_buyucu_nova_wave(delta)


func _buyucu_nova_release() -> void:
	var power: float = _buyucu_nova_power
	var radius: float = BUYUCU_NOVA_RADIUS * power
	_buyucu_nova_wave = {
		"o": global_position,
		"t": 0.0,
		"r": radius,
		"dmg": damage_bonus * BUYUCU_NOVA_DAMAGE_RATIO * power,
		"crit": _roll_ability_crit(),
		"push": has_evo("buyucu_r1"),
		"freeze": has_evo("buyucu_rf"),
		"hit": {},
	}
	modulate = Color(0.55, 0.85, 1.0, 1.0)
	get_tree().create_timer(0.3).timeout.connect(func() -> void:
		if is_instance_valid(self):
			modulate = Color(1.0, 1.0, 1.0, 1.0)
	)
	if FxFrostNovaBurstScene:
		var nova_fx: Node2D = FxFrostNovaBurstScene.instantiate() as Node2D
		nova_fx.scale = Vector2.ONE * power
		get_tree().current_scene.add_child(nova_fx)
		nova_fx.global_position = global_position
	if NetworkManager.net_active(self):
		var nova_data: Dictionary = {"scene_path": "res://scenes/fx_frost_nova_burst.tscn"}
		if power != 1.0:
			nova_data["fx_scale"] = power
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "hitscan_impact", global_position, nova_data)
	if bool(_buyucu_nova_wave["push"]):
		_evo_world_fx(FxEvoShockwaveScene, global_position, radius)
	var any_target: bool = false
	for e in Enemy.get_enemies_near(get_tree(), global_position, radius):
		if is_instance_valid(e) and e.get("is_dead") != true and global_position.distance_to(e.global_position) <= radius:
			any_target = true
			break
	if not any_target:
		_spawn_floating_text("HEDEF YOK", Color(0.6, 0.85, 1.0))


func _process_buyucu_nova_wave(delta: float) -> void:
	if is_dead or is_downed or not is_inside_tree():
		_buyucu_nova_wave = {}
		return
	var w: Dictionary = _buyucu_nova_wave
	w["t"] = float(w["t"]) + delta
	var prog: float = clampf(float(w["t"]) / BUYUCU_NOVA_WAVE_TIME, 0.0, 1.0)
	var front: float = float(w["r"]) * FxFrostNovaBurstScript.front_ratio(prog)
	var origin: Vector2 = w["o"]
	var hit: Dictionary = w["hit"]
	for e in Enemy.get_enemies_near(get_tree(), origin, front):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		var id: int = e.get_instance_id()
		if hit.has(id):
			continue
		var d: float = origin.distance_to(e.global_position)
		if d > front:
			continue
		hit[id] = true
		_buyucu_nova_hit(e, d, w)
	if prog >= 1.0:
		_buyucu_nova_wave = {}


func _buyucu_nova_hit(e: Node, d: float, w: Dictionary) -> void:
	var is_crit: bool = bool(w["crit"])
	var radius: float = float(w["r"])
	var origin: Vector2 = w["o"]
	if e.has_method("take_damage"):
		BalanceLogScript.tag(&"s:buyucu_buz_nova")
		e.take_damage(_apply_ability_crit(float(w["dmg"]), is_crit), is_crit, 0.0, true)
	if not is_instance_valid(e) or e.get("is_dead") == true:
		return
	if e.has_method("apply_frost_slow"):
		BalanceLogScript.on_cc("s:buyucu_buz_nova", "slow", e, BUYUCU_NOVA_SLOW_DURATION)
		e.apply_frost_slow(BUYUCU_NOVA_SLOW_PERCENT, BUYUCU_NOVA_SLOW_DURATION)
	var push_time: float = 0.0
	if bool(w["push"]) and e.has_method("apply_skill_push"):
		var dist: float = maxf(EVO_BUYUCU_NOVA_PUSH_MIN, radius + EVO_BUYUCU_NOVA_PUSH_MARGIN - d)
		var dir: Vector2 = (e as Node2D).global_position - origin
		if dir.length() < 1.0:
			dir = Vector2.from_angle(randf() * TAU)
		e.apply_skill_push(dir, dist)
		push_time = sqrt(2.0 * dist / Enemy.KNOCKBACK_DECAY)
	if bool(w["freeze"]):
		var delay: float = minf(push_time, EVO_BUYUCU_NOVA_FREEZE_MAX_DELAY)
		_buyucu_nova_freeze([e], delay, EVO_BUYUCU_NOVA_FREEZE_TIME - delay)


func _buyucu_nova_freeze(targets: Array, delay: float, duration: float) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay, false).timeout
		if not is_instance_valid(self) or not is_inside_tree():
			return
	for e in targets:
		if is_instance_valid(e) and e.get("is_dead") != true and e.has_method("apply_freeze_full"):
			BalanceLogScript.on_cc("s:buyucu_buz_nova", "freeze", e, duration)
			e.apply_freeze_full(maxf(0.1, duration))


func _skill_buyucu_tornado() -> void:
	_buyucu_tornado_stunned.clear()
	var count: int = _buyucu_tornado_count()
	if _buyucu_begin_pose(BuyucuCast.WIND_PREFIX, BuyucuCast.WIND_TIME):
		_buyucu_begin_cast(2, count)
		_play_and_broadcast_skill_fx(FxBuyucuHandWindScene, {"face": facing, "count": count, "size": _buyucu_cast_power})
		return
	for i in range(count):
		_buyucu_release_tornado(i, _buyucu_cast_power, false)


func _buyucu_release_tornado(i: int, power: float, from_hand: bool) -> void:
	var t := FxBuyucuTornadoScene.instantiate() as Node2D
	get_tree().current_scene.add_child(t)
	t.setup(self, global_position, BUYUCU_TORNADO_RADIUS, damage_bonus * _buyucu_tornado_ratio() * power, BUYUCU_TORNADO_HIT_INTERVAL,
		BUYUCU_TORNADO_DURATION, BUYUCU_TORNADO_TOUCH_RADIUS * power)
	t.set_size_mult(power)
	if from_hand and is_instance_valid(anim):
		var palm: Vector2 = BuyucuCast.wind_palm(BuyucuCast.WIND_PREFIX + _buyucu_cast_face(), anim.frame, i % 2)
		t.launch(BuyucuCast.art_to_global(anim, palm), BuyucuCast.feet(anim), BuyucuCast.wind_out(i))
	_buyucu_active_tornadoes.append(t)
	if not NetworkManager.net_active(self):
		return
	var instance_id: String = str(t.get_instance_id()) + ("_e%d" % i if from_hand else "")
	t.network_instance_id = instance_id
	NetworkManager.broadcast_pet_spawn.rpc(multiplayer.get_unique_id(), "res://scenes/fx_buyucu_tornado.tscn", instance_id)
	var send_despawn := func() -> void:
		if NetworkManager.net_active(self) and is_instance_valid(t) and not t.has_meta("despawn_sent"):
			t.set_meta("despawn_sent", true)
			NetworkManager.broadcast_pet_despawn.rpc(multiplayer.get_unique_id(), instance_id)
	t.connect("ending", send_despawn)
	t.tree_exiting.connect(send_despawn)


func _skill_buyucu_meteor() -> void:
	_buyucu_meteor_channel_active = true
	is_buyucu_channeling = true
	_buyucu_meteor_channel_timer = BUYUCU_METEOR_CHANNEL_TIME
	_buyucu_meteor_origin = global_position
	_buyucu_meteor_spawn_timer = 0.0
	_buyucu_meteor_power = _buyucu_cast_power
	_play_and_broadcast_skill_fx(FxBuyucuMeteorChannelScene, {"duration": BUYUCU_METEOR_CHANNEL_TIME, "interval": _buyucu_meteor_interval()})
	_play_networked_sound("res://assets/audio/buyucu_ulti.wav", 1.0, -4.0)
	if has_evo("buyucu_r1"):
		BuyucuLevitateScript.ensure(self, anim, shadow)


func _buyucu_meteor_interval() -> float:
	return BUYUCU_METEOR_INTERVAL / (EVO_BUYUCU_METEOR_RATE_MULT if has_evo("buyucu_r2") else 1.0)


func _process_buyucu_meteor(delta: float) -> void:
	if not _buyucu_meteor_channel_active:
		return
	_buyucu_meteor_channel_timer -= delta
	_buyucu_meteor_spawn_timer -= delta
	if _buyucu_meteor_spawn_timer <= 0.0:
		_buyucu_meteor_spawn_timer = _buyucu_meteor_interval()
		_spawn_buyucu_meteor_strike()
	if _buyucu_meteor_channel_timer <= 0.0:
		_buyucu_meteor_channel_active = false
		is_buyucu_channeling = false
		modulate = Color(1.0, 1.0, 1.0, 1.0)


func _spawn_buyucu_meteor_strike() -> void:
	var power: float = _buyucu_meteor_power
	var impact_radius: float = BUYUCU_METEOR_IMPACT_RADIUS * power
	var origin: Vector2 = global_position if BUYUCU_METEOR_CAN_MOVE else _buyucu_meteor_origin
	var strike_pos: Vector2 = Vector2.INF
	if randf() < BUYUCU_METEOR_AIM_CHANCE:
		var pool: Array = []
		for e in EnemyQueryScript.candidates(get_tree(), origin, BUYUCU_METEOR_RADIUS):
			if is_instance_valid(e) and e.get("is_dead") != true and VisionFogScript.can_target(e) 					and origin.distance_to((e as Node2D).global_position) <= BUYUCU_METEOR_RADIUS:
				pool.append(e)
		if not pool.is_empty():
			strike_pos = (pool[randi() % pool.size()] as Node2D).global_position + Vector2(randf_range(-18.0, 18.0), randf_range(-18.0, 18.0))
	if strike_pos == Vector2.INF:
		var angle: float = randf() * TAU
		strike_pos = origin + Vector2(cos(angle), sin(angle)) * randf_range(0.0, BUYUCU_METEOR_RADIUS)
	if FxMeteorStrikeScene:
		var meteor_fx: Node2D = FxMeteorStrikeScene.instantiate() as Node2D
		meteor_fx.scale = Vector2.ONE * power
		meteor_fx.set("leave_crater", not has_evo("buyucu_rf"))
		meteor_fx.set("play_sfx", true)
		get_tree().current_scene.add_child(meteor_fx)
		if meteor_fx.has_method("setup"):
			meteor_fx.setup(strike_pos)
	if NetworkManager.net_active(self):
		var strike_data: Dictionary = {"scene_path": "res://scenes/fx_meteor_strike.tscn", "setup_pos": true, "meteor_sfx": true}
		if power != 1.0:
			strike_data["fx_scale"] = power
		if has_evo("buyucu_rf"):
			strike_data["no_crater"] = true
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "hitscan_impact", strike_pos, strike_data)
	await get_tree().create_timer(BUYUCU_METEOR_TELEGRAPH_TIME).timeout
	if not is_instance_valid(self) or not is_inside_tree():
		return
	var dmg: float = damage_bonus * BUYUCU_METEOR_HIT_RATIO * power
	var is_crit: bool = _roll_ability_crit()
	for e in Enemy.get_enemies_near(get_tree(), strike_pos, impact_radius):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if strike_pos.distance_to(e.global_position) > impact_radius:
			continue
		if e.has_method("take_damage"):
			BalanceLogScript.tag(&"s:buyucu_meteor")
			e.take_damage(_apply_ability_crit(dmg, is_crit), is_crit, 0.0, true)
	if has_evo("buyucu_rf"):
		EvoAreaScript.spawn(get_tree(), "buyucu_crater", strike_pos, {
			"radius": impact_radius * EVO_BUYUCU_CRATER_RADIUS_RATIO,
			"duration": EVO_BUYUCU_CRATER_TIME,
			"dps": damage_bonus * EVO_BUYUCU_CRATER_DPS_RATIO,
			"burn_time": EVO_BUYUCU_CRATER_BURN_TIME,
			"peer": multiplayer.get_unique_id() if NetworkManager.net_active(self) else 0,
		}, true)


func _skill_shield() -> void:
	is_shielded = true
	_spawn_burst(Color(0.3, 0.6, 1.0))

	if FxShieldActiveScene:
		var fx := FxShieldActiveScene.instantiate() as Node2D
		add_child(fx)
		_broadcast_skill_scene("res://scenes/fx_shield_active.tscn")


var _paladin_shield_broke: bool = false
const PALADIN_ULTI_OPEN_SHIELD := 0.20

func _paladin_open_shield_refill() -> void:
	if item_shield_max <= 0.0:
		return
	var before: float = item_shield_hp
	var gain: float = item_shield_max * PALADIN_ULTI_OPEN_SHIELD
	if before >= item_shield_max:
		item_shield_hp = item_shield_max + gain
	else:
		item_shield_hp = minf(item_shield_max, before + gain)
	if item_shield_hp > before:
		item_shield_changed.emit(item_shield_hp, item_shield_max)
		_kalkan_bagi_mirror(item_shield_hp - before)

func _skill_paladin_ulti() -> void:
	_toggle_mark_opened("skill3")
	_paladin_shield_broke = false
	_paladin_open_shield_refill()
	paladin_zone_active = true
	paladin_zone_radius = PALADIN_ULTI_ZONE_RADIUS
	_paladin_movement_locked = not has_evo("sovalye_rf")
	velocity = Vector2.ZERO
	for w in owned_weapon_nodes:
		if not is_instance_valid(w):
			continue
		if w.has_method("set_temp_range_mult"):
			w.set_temp_range_mult(PALADIN_ULTI_RANGE_MULT)
	if _paladin_barrier_instance == null or not is_instance_valid(_paladin_barrier_instance):
		_paladin_barrier_instance = Node2D.new()
		_paladin_barrier_instance.set_script(load("res://scripts/fx_paladin_barrier.gd"))
		add_child(_paladin_barrier_instance)
	_paladin_barrier_instance.radius = PALADIN_ULTI_ZONE_RADIUS
	_paladin_barrier_instance.active = true
	_spawn_burst(Color(0.35, 0.75, 1.0))

	if FxPaladinCastScene:
		var fx := FxPaladinCastScene.instantiate() as Node2D
		add_child(fx)
		_broadcast_skill_scene("res://scenes/fx_paladin_cast.tscn")


func _end_paladin_ulti() -> void:
	paladin_zone_active = false
	paladin_zone_radius = 0.0
	_paladin_movement_locked = false
	for w in owned_weapon_nodes:
		if not is_instance_valid(w):
			continue
		if w.has_method("set_temp_range_mult"):
			w.set_temp_range_mult(1.0)
	if _paladin_barrier_instance and is_instance_valid(_paladin_barrier_instance):
		_paladin_barrier_instance.active = false
	_paladin_barrier_instance = null


const PALADIN_BARRIER_CAST_RADIUS := 280.0
const PALADIN_BARRIER_REDIRECT_PERCENT := 0.30
const PALADIN_BARRIER_DAMAGE_REDUCTION := 0.30
const PALADIN_BARRIER_DURATION := 15.0

var _barrier_buffed_allies: Array = []
var _barrier_end_msec: int = 0
var _barrier_roster_timer: float = 0.0
const PALADIN_BARRIER_ROSTER_INTERVAL := 0.25

func _process_paladin_barrier_roster(delta: float) -> void:
	if not paladin_guard_active:
		return
	_barrier_roster_timer -= delta
	if _barrier_roster_timer > 0.0:
		return
	_barrier_roster_timer = PALADIN_BARRIER_ROSTER_INTERVAL
	var remaining: float = float(_barrier_end_msec - Time.get_ticks_msec()) / 1000.0
	if remaining <= 0.2:
		return
	var redirect: float = EVO_SOVALYE_E_REDIRECT if has_evo("sovalye_e2") else PALADIN_BARRIER_REDIRECT_PERCENT
	for ally in get_tree().get_nodes_in_group("player_ally"):
		if not is_instance_valid(ally):
			continue
		var buffed: bool = _barrier_buffed_allies.has(ally)
		var dist: float = global_position.distance_to(ally.global_position)
		if buffed:
			if dist > PALADIN_BARRIER_BREAK_RANGE or ally.get("is_dead") == true:
				_apply_damage_redirect_to_ally(ally, 0.0, 0.0)
				_barrier_buffed_allies.erase(ally)
		elif dist <= PALADIN_BARRIER_CAST_RADIUS and ally.get("is_dead") != true:
			_apply_damage_redirect_to_ally(ally, redirect, remaining)
			_barrier_buffed_allies.append(ally)
	for i in range(_barrier_buffed_allies.size() - 1, -1, -1):
		if not is_instance_valid(_barrier_buffed_allies[i]):
			_barrier_buffed_allies.remove_at(i)


func _skill_paladin_barrier() -> void:
	_barrier_buffed_allies.clear()
	_barrier_roster_timer = PALADIN_BARRIER_ROSTER_INTERVAL
	var redirect: float = EVO_SOVALYE_E_REDIRECT if has_evo("sovalye_e2") else PALADIN_BARRIER_REDIRECT_PERCENT
	var barrier_duration: float = float(_skill2_timing_for(29).get("duration", PALADIN_BARRIER_DURATION))
	_barrier_end_msec = Time.get_ticks_msec() + int(barrier_duration * 1000.0)
	for ally in get_tree().get_nodes_in_group("player_ally"):
		if not is_instance_valid(ally) or ally.get("is_dead") == true:
			continue
		if global_position.distance_to(ally.global_position) > PALADIN_BARRIER_CAST_RADIUS:
			continue
		_apply_damage_redirect_to_ally(ally, redirect, barrier_duration)
		_barrier_buffed_allies.append(ally)
	_sovalye_e_ap_revert()
	if has_evo("sovalye_e3"):
		_sovalye_e_ap_bonus = damage_bonus * EVO_SOVALYE_E_DAMAGE_BONUS
		damage_bonus += _sovalye_e_ap_bonus
		_apply_weapon_bonuses()
	if has_evo("sovalye_e4"):
		skill2_speed_multiplier = EVO_SOVALYE_E_MOVE_MULT
	_sovalye_retribution_active = has_evo("sovalye_ef")
	_sovalye_retribution_accum = 0.0
	paladin_guard_active = true
	_refresh_paladin_guard_visual()
	_play_skill_sfx("sovalye_barrier")


var _sovalye_e_ap_bonus: float = 0.0


func _sovalye_e_ap_revert() -> void:
	if _sovalye_e_ap_bonus != 0.0:
		damage_bonus -= _sovalye_e_ap_bonus
		_sovalye_e_ap_bonus = 0.0
		_apply_weapon_bonuses()


func _end_paladin_barrier() -> void:
	for ally in _barrier_buffed_allies:
		if is_instance_valid(ally):
			_apply_damage_redirect_to_ally(ally, 0.0, 0.0)
	_barrier_buffed_allies.clear()
	paladin_guard_active = false
	_sovalye_e_ap_revert()
	_refresh_paladin_guard_visual()
	if has_evo("sovalye_e4"):
		skill2_speed_multiplier = 1.0
	if _sovalye_retribution_active:
		_sovalye_retribution_active = false
		_sovalye_retribution_explode()


var paladin_guard_active: bool = false
var _paladin_guard_fx: Node = null

func _refresh_paladin_guard_visual() -> void:
	if paladin_guard_active and not is_dead:
		if _paladin_guard_fx == null or not is_instance_valid(_paladin_guard_fx):
			_paladin_guard_fx = FxSovalyeGuardScene.instantiate()
			add_child(_paladin_guard_fx)
	elif _paladin_guard_fx != null and is_instance_valid(_paladin_guard_fx):
		_paladin_guard_fx.queue_free()
		_paladin_guard_fx = null


func _apply_damage_redirect_to_ally(ally: Node2D, percent: float, duration: float) -> void:
	if not is_instance_valid(ally) or not ("peer_id" in ally):
		return
	if not NetworkManager.net_active(self) and ally.has_method("set_damage_redirect"):
		ally.call("set_damage_redirect", self, percent, duration)
		return
	var target_peer_id: int = int(ally.peer_id)
	if target_peer_id <= 0 or not NetworkManager.net_active(self):
		return
	var my_peer_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	NetworkManager.note_redirect_bond(target_peer_id, percent, duration)
	NetworkManager.sync_damage_redirect_buff.rpc(target_peer_id, my_peer_id, percent, duration)


func flash_paladin_barrier(attacker: Node2D = null) -> void:
	if not (_paladin_barrier_instance and is_instance_valid(_paladin_barrier_instance)):
		return
	var angle: float = 0.0
	if attacker and is_instance_valid(attacker):
		angle = (attacker.global_position - global_position).angle()
	else:
		var closest_enemy: Node2D = null
		var min_dist: float = 99999.0
		for e in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and e.get("is_dead") != true:
				var d: float = global_position.distance_to(e.global_position)
				if d < min_dist:
					min_dist = d
					closest_enemy = e
		if closest_enemy:
			angle = (closest_enemy.global_position - global_position).angle()
		else:
			angle = randf_range(0.0, TAU)
	if _paladin_barrier_instance.has_method("flash_from_angle"):
		_paladin_barrier_instance.flash_from_angle(angle)
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "paladin_barrier_flash", global_position, {
			"angle": angle
		})


func take_paladin_barrier_damage(amount: float, attacker: Node2D = null) -> void:
	if is_dead or not paladin_zone_active:
		return
	if in_limbo:
		if not _paladin_dome_has_active_occupant():
			return
		amount *= Enemy.damage_mult_of(attacker)
		item_shield_hp = max(0.0, item_shield_hp - amount * PALADIN_ULTI_SHIELD_COST_MULT * _meta_barrier_mult())
		item_shield_changed.emit(item_shield_hp, item_shield_max)
		if item_shield_hp <= 0.0:
			_cancel_paladin_ulti_early()
		return
	amount *= Enemy.damage_mult_of(attacker)
	if has_evo("sovalye_r2") and attacker != null and is_instance_valid(attacker) and attacker.get("is_dead") != true \
			and attacker.has_method("take_damage") and attacker.is_in_group("enemies"):
		BalanceLogScript.tag(&"s:sovalye_yansitma")
		attacker.take_damage(item_shield_max * EVO_SOVALYE_R_REFLECT, false, 0.0, false)
		_evo_world_fx(FxEvoReflectSparkScene, attacker.global_position, 0.0, (attacker.global_position - global_position).angle(), "sovalye_reflect", 0.12)
	_shield_combat_timer = SAVAS_COMBAT_WINDOW
	match_damage_taken += amount
	BalanceLogScript.on_taken(amount, attacker)
	_spirit_tank_on_hit(amount, attacker)
	_item_on_hit_taken()
	amount = _pet_shielded_cut(amount, true)
	var shield_damage: float = amount * PALADIN_ULTI_SHIELD_COST_MULT
	BalanceLogScript.on_prevented("s:sovalye_kubbe", amount - shield_damage)
	shield_damage *= _meta_barrier_mult()
	item_shield_hp = max(0.0, item_shield_hp - shield_damage)
	if item_shield_hp <= 0.0:
		_paladin_shield_broke = true
	item_shield_regen_delay = _shield_hit_regen_delay()
	item_shield_changed.emit(item_shield_hp, item_shield_max)
	if item_shield_hp <= 0.0:
		_pet_shield_broke()
	_paladin_barrier_dmg_display_accum += shield_damage
	if _paladin_barrier_dmg_display_accum >= 1.0:
		var shown: int = int(_paladin_barrier_dmg_display_accum)
		_spawn_floating_text("%d" % shown, Color(1.0, 1.0, 1.0))
		_paladin_barrier_dmg_display_accum -= shown
	_play_paladin_barrier_hit_sound()
	flash_paladin_barrier(attacker)


func _paladin_dome_has_active_occupant() -> bool:
	var tree := get_tree()
	if tree == null:
		return false
	for n in tree.get_nodes_in_group("player") + tree.get_nodes_in_group("remote_players"):
		if n == self or not (n is Node2D) or not is_instance_valid(n):
			continue
		if n.get("is_dead") == true or n.get("is_downed") == true or n.get("in_limbo") == true:
			continue
		if PaladinDome.contains(global_position, paladin_zone_radius, (n as Node2D).global_position):
			return true
	return false


const PALADIN_BARRIER_HIT_SOUNDS: Array[AudioStream] = [
	preload("res://assets/audio/sovalye_bariyer_hasar_1.wav"),
	preload("res://assets/audio/sovalye_bariyer_hasar_2.wav"),
	preload("res://assets/audio/sovalye_bariyer_hasar_3.wav"),
	preload("res://assets/audio/sovalye_bariyer_hasar_4.wav"),
	preload("res://assets/audio/sovalye_bariyer_hasar_5.wav"),
]
var _paladin_barrier_hit_player: AudioStreamPlayer2D = null
var _paladin_barrier_hit_last: int = -1


func _play_paladin_barrier_hit_sound() -> void:
	if _paladin_barrier_hit_player == null:
		_paladin_barrier_hit_player = AudioStreamPlayer2D.new()
		_paladin_barrier_hit_player.volume_db = -9.0
		_paladin_barrier_hit_player.max_distance = 1500.0
		add_child(_paladin_barrier_hit_player)
	var idx: int = randi() % PALADIN_BARRIER_HIT_SOUNDS.size()
	if idx == _paladin_barrier_hit_last:
		idx = (idx + 1 + randi() % (PALADIN_BARRIER_HIT_SOUNDS.size() - 1)) % PALADIN_BARRIER_HIT_SOUNDS.size()
	_paladin_barrier_hit_last = idx
	_paladin_barrier_hit_player.stream = PALADIN_BARRIER_HIT_SOUNDS[idx]
	_paladin_barrier_hit_player.pitch_scale = randf_range(0.95, 1.05)
	_paladin_barrier_hit_player.play()


func _process_paladin_ulti(_delta: float) -> void:
	if not paladin_zone_active:
		return
	if is_instance_valid(anim) and not anim.is_playing() and velocity.length() < 5.0:
		_play_cast_animation()
	if item_shield_hp <= 0.0 or _paladin_shield_broke:
		_cancel_active_skill3_early()


func _paladin_barrier_break() -> void:
	if FxPaladinShatterScene:
		var fx := FxPaladinShatterScene.instantiate() as Node2D
		fx.global_position = global_position
		get_tree().current_scene.add_child(fx)
		if NetworkManager.net_active(self):
			NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "hitscan_impact", global_position, {
				"scene_path": "res://scenes/fx_paladin_shatter.tscn"
			})

	const REPEL_RADIUS := 180.0
	const REPEL_FORCE := 240.0
	var far_push: bool = has_evo("sovalye_r1")
	var repel_radius: float = EVO_SOVALYE_R_PUSH_RADIUS if far_push else REPEL_RADIUS
	if far_push:
		_evo_world_fx(FxEvoShockwaveScene, global_position, repel_radius)
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e.get("is_dead") != true:
			var d := global_position.distance_to(e.global_position)
			if d <= repel_radius:
				var dir: Vector2 = (e.global_position - global_position).normalized()
				if d < 0.1:
					dir = Vector2.UP
				if far_push and e.has_method("apply_skill_push"):
					e.apply_skill_push(dir, EVO_SOVALYE_R_PUSH_DISTANCE, true)
				elif e.has_method("apply_knockback_force"):
					e.apply_knockback_force(dir, REPEL_FORCE)
				else:
					e.global_position += dir * REPEL_FORCE


func _skill_paladin_taunt() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if global_position.distance_to(e.global_position) <= PALADIN_TAUNT_RADIUS:
			if e.has_method("apply_taunt"):
				e.apply_taunt(PALADIN_TAUNT_DURATION, self)
			if has_evo("sovalye_q1") and e.has_method("apply_element"):
				e.apply_element("vuln", {"pct": EVO_SOVALYE_TAUNT_VULN, "dur": PALADIN_TAUNT_DURATION})


func _skill_sovalye_taunt() -> void:
	is_kalkan_yenileme_active = true
	var taunt: bool = has_evo("sovalye_q1")
	if taunt:
		_skill_paladin_taunt()
		_play_skill_sfx("sovalye_taunt")
	else:
		_play_skill_sfx("sovalye_barrier", 1.15)
	_play_and_broadcast_skill_fx(FxSovalyeTauntScene, {"duration": float(_skill_timing_for(45).get("duration", 6.0)), "taunt": taunt})
	if has_evo("sovalye_qf") and item_shield_max > 0.0:
		heal_shield(item_shield_max * EVO_SOVALYE_Q_INSTANT_SHIELD, true, true, &"s:sovalye_kiskirtma")
		_play_and_broadcast_skill_fx(FxEvoShieldRefillScene)


const ELARA_PASSIVE_ATK_SPEED_PER_LEVEL := 0.01
const ELARA_PASSIVE_ATK_SPEED_CAP := 0.4

var elara_double_fire_active: bool = false

var elara_true_damage_active: bool = false


func _elara_passive_fire_rate_mult() -> float:
	if GameManager.selected_char_id != 8:
		return 1.0
	return 1.0 / (1.0 + min(level * ELARA_PASSIVE_ATK_SPEED_PER_LEVEL, ELARA_PASSIVE_ATK_SPEED_CAP))


func _skill_elara_double_fire() -> void:
	elara_double_fire_active = true
	ElaraFx.ensure_driver(self)
	_play_networked_sound("res://assets/audio/yay_fire_2.mp3", randf_range(0.95, 1.05))
	if has_evo("elara_r2"):
		_evo_elara_r_ap_bonus = damage_bonus * EVO_ELARA_R_AP_BONUS
		damage_bonus += _evo_elara_r_ap_bonus
		_apply_weapon_bonuses()
	if has_evo("elara_rf") and item_shield_max > 0.0:
		heal_shield(item_shield_max - item_shield_hp, true, true, &"s:elara_cift_tetik")
		_play_and_broadcast_skill_fx(FxEvoShieldRefillScene)
	_elara_ready_weapons()


func _elara_ready_weapons() -> void:
	for w in owned_weapon_nodes:
		if not is_instance_valid(w):
			continue
		if w.has_method("refill_magazine"):
			w.call("refill_magazine")
		if w.has_method("reset_attack_cooldown"):
			w.call("reset_attack_cooldown")


func _end_elara_double_fire() -> void:
	elara_double_fire_active = false
	if _evo_elara_r_ap_bonus != 0.0:
		damage_bonus -= _evo_elara_r_ap_bonus
		_evo_elara_r_ap_bonus = 0.0
		_apply_weapon_bonuses()


func _skill_elara_true_damage() -> void:
	elara_true_damage_active = true
	ElaraFx.ensure_driver(self)
	_play_networked_sound("res://assets/audio/yay_fire_1.mp3", randf_range(1.05, 1.18))
	_elara_ready_weapons()


const ELARA_EVASION_DURATION := 3.0
const ELARA_EVASION_SPEED_PERCENT := 0.3
const EVO_ELARA_EVASION_FAST_SPEED_PERCENT := 0.6
const ELARA_EVASION_DODGE_PERCENT := 0.50
var _elara_evasion_timer: float = 0.0
var _elara_evasion_duration: float = 0.0


func _skill_elara_evasion() -> void:
	_elara_evasion_timer = ELARA_EVASION_DURATION
	_elara_evasion_duration = ELARA_EVASION_DURATION
	var speed_pct: float = EVO_ELARA_EVASION_FAST_SPEED_PERCENT if has_evo("elara_e2") else ELARA_EVASION_SPEED_PERCENT
	apply_temp_speed_boost(speed_pct, ELARA_EVASION_DURATION, false)
	ElaraFx.ensure_driver(self)
	_play_skill_sfx("elara_evasion")
	if has_evo("elara_e4"):
		_elara_evo_dash()
	if has_evo("elara_ef"):
		_evo_elara_invis_timer = EVO_ELARA_INVIS_TIME
		is_invisible = true
		modulate.a = 0.35
		_play_and_broadcast_skill_fx(FxEvoVanishScene)


func _current_elara_evasion_dodge() -> float:
	if _elara_evasion_timer <= 0.0 or not has_evo("elara_e1"):
		return 0.0
	return ELARA_EVASION_DODGE_PERCENT


func _process_elara_evasion(delta: float) -> void:
	if _elara_evasion_timer <= 0.0:
		return
	_elara_evasion_timer = max(0.0, _elara_evasion_timer - delta)


func _skill_invisibility() -> void:
	is_invisible = true
	modulate.a = SKILL_INVIS_ALPHA

	if FxAssasinStealthScene:
		var fx := FxAssasinStealthScene.instantiate() as Node2D
		add_child(fx)
		if NetworkManager.net_active(self):
			NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "skill_scene", global_position, {
				"scene_path": "res://scenes/fx_assasin_stealth.tscn",
				"position": Vector2.ZERO
			})


const SKILL_INVIS_ALPHA := 0.35
const ASSASIN_INVIS_SOUND := "res://assets/audio/skills/assasin_gorunmezlik.wav"
const ASSASIN_INVIS_SOUND_DB := -5.3
const ASSASIN_STEP_SPEED := 0.30
const ASSASIN_STEP_CUT_RATIO := 1.5
const ASSASIN_STEP_CUT_RADIUS := 40.0
const ASSASIN_STEP_CUT_REPEAT := 1.5
const ASSASIN_STEP_CUT_TICK := 0.1
const ASSASIN_STEP_FX_PER_TICK := 4
const ASSASIN_AMBUSH_TIME := 4.0
var _assasin_ambush_timer: float = 0.0
var _assasin_step_clock: float = 0.0
var _assasin_step_tick: float = 0.0
var _assasin_step_from: Vector2 = Vector2.ZERO
var _assasin_step_next: Dictionary = {}


func _skill_assasin_invisibility_r() -> void:
	_play_networked_sound(ASSASIN_INVIS_SOUND, 1.0, ASSASIN_INVIS_SOUND_DB)
	_assasin_step_clock = 0.0
	_assasin_step_tick = 0.0
	_assasin_step_from = global_position
	_assasin_step_next.clear()
	_skill_invisibility()
	if has_evo("assasin_qf"):
		_assasin_place_clone()


func _end_assasin_invisibility_r() -> void:
	_assasin_step_next.clear()
	_assasin_remove_clone()
	if is_dead or is_downed:
		return
	_assasin_ambush_timer = EVO_ASSASIN_Q_AMBUSH_TIME if has_evo("assasin_q2") else ASSASIN_AMBUSH_TIME
	_assasin_echo_fx(_assasin_ambush_timer)


func _process_assasin_step(delta: float) -> void:
	if _assasin_ambush_timer > 0.0:
		_assasin_ambush_timer = maxf(0.0, _assasin_ambush_timer - delta)
	if not _assasin_invis_active():
		return
	_assasin_step_clock += delta
	_assasin_step_tick -= delta
	if _assasin_step_tick > 0.0:
		return
	_assasin_step_tick = ASSASIN_STEP_CUT_TICK
	var from: Vector2 = _assasin_step_from
	_assasin_step_from = global_position
	_assasin_step_cut_line(from, global_position, false)


func _assasin_step_cut_line(from: Vector2, to: Vector2, always: bool) -> void:
	var caught: Array = []
	for e: Variant in EnemyQueryScript.candidates(get_tree(), (from + to) * 0.5, from.distance_to(to) * 0.5 + ASSASIN_STEP_CUT_RADIUS):
		if not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true or not e.has_method("take_damage"):
			continue
		if not always and _assasin_step_clock < float(_assasin_step_next.get(e.get_instance_id(), 0.0)):
			continue
		var pos: Vector2 = (e as Node2D).global_position
		if pos.distance_to(Geometry2D.get_closest_point_to_segment(pos, from, to)) <= ASSASIN_STEP_CUT_RADIUS:
			caught.append(e)
	var dir: Vector2 = to - from if from.distance_to(to) > 0.5 else _facing_to_vector(facing)
	var ratio: float = EVO_ASSASIN_Q_CUT_RATIO if has_evo("assasin_q3") else ASSASIN_STEP_CUT_RATIO
	var shown: int = 0
	for e: Variant in caught:
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		_assasin_step_next[e.get_instance_id()] = _assasin_step_clock + ASSASIN_STEP_CUT_REPEAT
		var pos: Vector2 = (e as Node2D).global_position
		var is_crit: bool = _roll_ability_crit()
		BalanceLogScript.tag(&"s:assasin_gorunmez")
		e.call("take_damage", _apply_ability_crit(maxf(1.0, damage_bonus * ratio), is_crit), is_crit, 0.0, true)
		if shown < ASSASIN_STEP_FX_PER_TICK:
			shown += 1
			_spawn_assasin_dash_hit_fx(pos, dir)


const ASSASIN_DASH_HIT_SOUNDS: Array[String] = [
	"res://assets/audio/assasin_swing1.mp3",
	"res://assets/audio/assasin_swing2.mp3",
	"res://assets/audio/assasin_swing3.mp3",
]


const ASSASIN_DASH2_MAX_CHARGES := 2
const ASSASIN_DASH2_RECHARGE_TIME := 8.0
const ASSASIN_DASH2_DISTANCE := 124.8
const ASSASIN_DASH2_HIT_WIDTH := 48.0
const ASSASIN_DASH2_DASH_TIME := 0.24
const ASSASIN_DASH2_DAMAGE_MULT := 2.2
const ASSASIN_DASH2_KILL_REFUND := 1.0
const ASSASIN_DASH2_KILL_FLAG_TIME := 0.6
var assasin_dash2_charges: int = ASSASIN_DASH2_MAX_CHARGES
var _assasin_dash2_recharge_timer: float = 0.0
var _assasin_dash2_refund_left: float = 0.0
var _assasin_dash2_heals_left: int = 0
var _assasin_dash2_fx: Node2D = null
var _assasin_dash2_moving_until_msec: int = 0


func _assasin_dash2_recharge_time() -> float:
	return maxf(0.05, ASSASIN_DASH2_RECHARGE_TIME * (1.0 - get_cooldown_reduction()))


func get_assasin_dash2_max_charges() -> int:
	return EVO_ASSASIN_E_MAX_CHARGES if has_evo("assasin_e1") else ASSASIN_DASH2_MAX_CHARGES


func _assasin_echo_fx(duration: float) -> void:
	AssasinUltFxScript.trigger_passive(self, duration)
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "assasin_passive", global_position, {"t": duration, "cap": false})


func assasin_ambush_active() -> bool:
	return _assasin_ambush_timer > 0.0


func assasin_ambush_crit_bonus() -> float:
	return 1.0 if assasin_ambush_active() else 0.0


func _process_assasin_dash2_charges(delta: float) -> void:
	if _assasin_decoy_cd > 0.0:
		_assasin_decoy_cd = maxf(0.0, _assasin_decoy_cd - delta)
	if GameManager.selected_char_id != 5:
		return
	var max_charges: int = get_assasin_dash2_max_charges()
	if assasin_dash2_charges < max_charges:
		_assasin_dash2_recharge_timer -= delta * _skill_cd_rate()
		if _assasin_dash2_recharge_timer <= 0.0:
			assasin_dash2_charges += 1
			_assasin_dash2_recharge_timer = _assasin_dash2_recharge_time() if assasin_dash2_charges < max_charges else 0.0


const AssasinDecoyScene: PackedScene = preload("res://scenes/assasin_decoy.tscn")
const AssasinDecoyScript := preload("res://scripts/assasin_decoy.gd")
const ASSASIN_DECOY_HP_THRESHOLD := 0.30
const ASSASIN_DECOY_COOLDOWN := 60.0
const ASSASIN_DECOY_VANISH_TIME := 1.0
const ASSASIN_DECOY_BLADE_COUNT := 18
const ASSASIN_DECOY_BLADE_RADIUS := 180.0
const ASSASIN_DECOY_BLADE_SPEED := 460.0
const ASSASIN_DECOY_BLADE_DAMAGE := 3.0
const ASSASIN_DECOY_FEAR_TIME := 3.0
var _assasin_decoy_cd: float = 0.0
var _assasin_vanish_timer: float = 0.0
var _assasin_decoy: Variant = null


func assasin_vanish_active() -> bool:
	return _assasin_vanish_timer > 0.0


func assasin_decoy_alive() -> bool:
	return is_instance_valid(_assasin_decoy) and _assasin_decoy.get("is_dead") != true


func get_assasin_decoy_cooldown() -> Array:
	return [1.0 - _assasin_decoy_cd / ASSASIN_DECOY_COOLDOWN, _assasin_decoy_cd]


func _assasin_decoy_check() -> void:
	if GameManager.selected_char_id != 5 or _assasin_decoy_cd > 0.0 or is_dead or is_downed or not is_inside_tree():
		return
	if health <= 0.0 or health >= max_health * ASSASIN_DECOY_HP_THRESHOLD:
		return
	_assasin_decoy_cd = ASSASIN_DECOY_COOLDOWN
	_assasin_vanish_timer = ASSASIN_DECOY_VANISH_TIME
	modulate.a = SKILL_INVIS_ALPHA
	BalanceLogScript.on_util("s:assasin_pasif", "uses")
	_spawn_assasin_dash_blink_fx(global_position, true)
	_spawn_assasin_decoy()


func _spawn_assasin_decoy() -> void:
	var scene: Node = get_tree().current_scene
	if scene == null:
		return
	var d: Node2D = AssasinDecoyScene.instantiate() as Node2D
	scene.add_child(d)
	d.global_position = global_position
	d.setup_from_owner(self)
	_assasin_decoy = d
	_broadcast_necro_pet_spawn(d, AssasinDecoyScene.resource_path)


func _process_assasin_vanish(delta: float) -> void:
	if _assasin_vanish_timer <= 0.0:
		return
	_assasin_vanish_timer = maxf(0.0, _assasin_vanish_timer - delta)
	if _assasin_vanish_timer > 0.0:
		modulate.a = SKILL_INVIS_ALPHA
	elif not is_invisible:
		modulate.a = 1.0


func assasin_decoy_take_forwarded(amount: float) -> void:
	if assasin_decoy_alive():
		_assasin_decoy.take_forwarded(amount)


func assasin_decoy_burst(pos: Vector2) -> void:
	_assasin_decoy = null
	if not is_inside_tree():
		return
	EvoAreaScript.spawn(get_tree(), "assasin_blades", pos, {
		"count": ASSASIN_DECOY_BLADE_COUNT,
		"speed": ASSASIN_DECOY_BLADE_SPEED,
		"range": ASSASIN_DECOY_BLADE_RADIUS,
		"dmg": maxf(1.0, damage_bonus * ASSASIN_DECOY_BLADE_DAMAGE),
		"peer": multiplayer.get_unique_id() if NetworkManager.net_active(self) else 0,
	}, true, self)


func get_assasin_dash_charge_state() -> Dictionary:
	if GameManager.selected_char_id != 5:
		return {}
	var max_charges: int = get_assasin_dash2_max_charges()
	return {
		"charges": assasin_dash2_charges,
		"max": max_charges,
		"fraction": get_assasin_dash2_charge_fraction(),
		"remaining": 0.0 if assasin_dash2_charges >= max_charges else maxf(0.0, _assasin_dash2_recharge_timer),
	}


func get_assasin_dash2_charge_fraction() -> float:
	if assasin_dash2_charges >= get_assasin_dash2_max_charges():
		return 1.0
	return clamp(1.0 - (_assasin_dash2_recharge_timer / _assasin_dash2_recharge_time()), 0.0, 1.0)


func _try_assasin_dash2() -> void:
	if is_dead or is_downed:
		return
	if assasin_dash2_charges <= 0:
		_spawn_floating_text("HAMLE YOK", Color(1.0, 0.4, 0.4))
		return
	assasin_dash2_charges -= 1
	if _assasin_dash2_recharge_timer <= 0.0:
		_assasin_dash2_recharge_timer = _assasin_dash2_recharge_time()
	_assasin_dash2_refund_left = _assasin_dash2_recharge_time()
	_assasin_dash2_heals_left = EVO_ASSASIN_E_HEAL_KILLS
	_assasin_dash2_execute()


func _facing_to_vector(f: String) -> Vector2:
	match f:
		"up": return Vector2.UP
		"down": return Vector2.DOWN
		"left": return Vector2.LEFT
		"right": return Vector2.RIGHT
	return Vector2.DOWN


func _assasin_dash2_execute() -> void:
	var input_dir: Vector2 = _in_move()
	var raw_dir: Vector2 = input_dir if input_dir.length() > 0.1 else _facing_to_vector(facing)
	var snapped_angle: float = round(raw_dir.angle() / (PI / 4.0)) * (PI / 4.0)
	var dash_dir: Vector2 = Vector2(cos(snapped_angle), sin(snapped_angle))

	var start_pos: Vector2 = global_position
	var end_pos: Vector2 = IslandSafety.safe_dash_end(start_pos, start_pos + dash_dir * ASSASIN_DASH2_DISTANCE)

	var total_damage: float = 0.0
	for w: Node in owned_weapon_nodes:
		if is_instance_valid(w) and "damage" in w:
			total_damage += float(w.get("damage"))
	if total_damage <= 0.0:
		total_damage = 10.0
	var hit_damage: float = total_damage * ASSASIN_DASH2_DAMAGE_MULT
	if has_evo("assasin_e3"):
		hit_damage *= EVO_ASSASIN_E_DAMAGE_MULT
	if has_evo("assasin_e4"):
		_evo_assasin_evade_until_msec = Time.get_ticks_msec() + int((ASSASIN_DASH2_DASH_TIME + EVO_ASSASIN_EVADE_TIME) * 1000.0)
		_play_and_broadcast_skill_fx(FxEvoAssasinEvadeScene)

	var hit_enemies: Array = []
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if not (e is Node2D):
			continue
		var epos: Vector2 = (e as Node2D).global_position
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(epos, start_pos, end_pos)
		if epos.distance_to(closest) <= ASSASIN_DASH2_HIT_WIDTH:
			hit_enemies.append(e)

	if _assasin_dash2_fx and is_instance_valid(_assasin_dash2_fx) and _assasin_dash2_fx.has_method("stop"):
		_stop_and_broadcast_skill_fx(_assasin_dash2_fx)
	_assasin_dash2_fx = _play_and_broadcast_skill_fx(preload("res://scenes/fx_assasin_dash.tscn"), {"from": start_pos, "to": end_pos})

	var dash_tween := create_tween()
	dash_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	dash_tween.tween_method(func(p: Vector2): global_position = p, start_pos, end_pos, ASSASIN_DASH2_DASH_TIME)
	_assasin_dash2_moving_until_msec = Time.get_ticks_msec() + int(ASSASIN_DASH2_DASH_TIME * 1000.0) + 20
	_assasin_dash_pose_dir = CharAnim.dir_from_vector(dash_dir)
	_play_dash_pose(_assasin_dash_pose_dir)
	await dash_tween.finished

	if _assasin_dash2_fx and is_instance_valid(_assasin_dash2_fx) and _assasin_dash2_fx.has_method("stop"):
		_stop_and_broadcast_skill_fx(_assasin_dash2_fx)
	_assasin_dash2_fx = null

	for e in hit_enemies:
		if not is_instance_valid(e) or e.get("is_dead") == true or not is_inside_tree():
			continue
		if e.has_method("take_damage"):
			_assasin_mark_dash_kill(e)
			var is_crit: bool = _roll_ability_crit()
			BalanceLogScript.tag(&"s:assasin_dash2")
			e.call("take_damage", _apply_ability_crit(hit_damage, is_crit), is_crit, 0.0, true)
			_spawn_assasin_dash_hit_fx((e as Node2D).global_position, dash_dir)
	if has_evo("assasin_ef") and is_inside_tree() and not is_dead:
		_assasin_throw_kunai(dash_dir)


func _spawn_assasin_dash_hit_fx(pos: Vector2, dir: Vector2) -> void:
	var facing_dir: Vector2 = dir.normalized() if dir.length() > 0.1 else Vector2.DOWN
	var sound_path: String = ASSASIN_DASH_HIT_SOUNDS[randi() % ASSASIN_DASH_HIT_SOUNDS.size()]
	var slash_scene: PackedScene = preload("res://scenes/fx_assasin_shadow_hit.tscn")
	if slash_scene and get_tree().current_scene:
		var slash: Node2D = slash_scene.instantiate() as Node2D
		if slash:
			get_tree().current_scene.add_child(slash)
			slash.global_position = pos
			slash.rotation = facing_dir.angle()
	if ResourceLoader.exists(sound_path):
		var stream: AudioStream = load(sound_path) as AudioStream
		if stream:
			var asp := AudioStreamPlayer2D.new()
			get_tree().current_scene.add_child(asp)
			asp.global_position = pos
			asp.stream = stream
			asp.pitch_scale = randf_range(0.92, 1.1)
			asp.max_distance = 1200.0
			asp.finished.connect(asp.queue_free)
			asp.play()
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "melee_hit", pos, {
			"scene_path": "res://scenes/fx_assasin_shadow_hit.tscn",
			"rotation": facing_dir.angle(),
			"sound_path": sound_path,
		})


var _assasin_dash_pose_dir: String = "down"


var _talon_dash_pose_dir: String = "down"


func _play_dash_pose(dir: String) -> bool:
	var pose: String = CharAnim.DASH_POSE_PREFIX + dir
	if anim.sprite_frames == null or not anim.sprite_frames.has_animation(pose):
		return false
	if anim.animation != pose:
		anim.play(pose)
	anim.speed_scale = 1.0
	return true


func _spawn_assasin_dash_blink_fx(pos: Vector2, vanish: bool) -> void:
	AssasinUltFxScript.spawn_blink(get_tree().current_scene, pos, vanish)
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "assasin_blink", pos, {"vanish": vanish})


var _assasin_knot: Node2D = null


func assasin_knot_active() -> bool:
	return skill3_state == "active" and get_skill3_id() == AssasinKnotMath.SKILL_ID


func assasin_passes_bodies() -> bool:
	return assasin_knot_active()


func assasin_knot_blocked() -> bool:
	return is_dead or is_downed or in_limbo or is_indoors or is_in_merchant_zone or HouseSiege.sheltered(self)


func assasin_knot_abort() -> void:
	if assasin_knot_active():
		_cancel_active_skill3_early()


func assasin_knot_burns() -> bool:
	return has_evo("assasin_rf")


func assasin_knot_chain_mult(previous_manual: int) -> float:
	return AssasinKnotMath.chain_mult(previous_manual) if has_evo("assasin_r1") else 1.0


func _assasin_knot_dodge() -> float:
	return AssasinKnotMath.DODGE if assasin_knot_active() else 0.0


func _assasin_knot_move_mult() -> float:
	return AssasinKnotMath.MOVE_MULT if assasin_knot_active() else 1.0


func _skill_assasin_knot() -> void:
	_spawn_assasin_dash_blink_fx(global_position, true)
	_assasin_knot = AssasinKnotScript.spawn(self, true)
	if _assasin_knot == null:
		return
	_assasin_knot.connect("loop_closed", _on_assasin_knot_loop)
	_assasin_knot.call("start")
	_send_assasin_knot("start", {})


func _end_assasin_knot() -> void:
	var k: Node2D = _assasin_knot if is_instance_valid(_assasin_knot) else null
	_assasin_knot = null
	if k == null:
		return
	var join: bool = not assasin_knot_blocked()
	if join:
		k.call("finish", true)
	else:
		k.call("cancel")
	_send_assasin_knot("end", {"j": join})


func _on_assasin_knot_loop(polygon: PackedVector2Array, auto: bool, ids: PackedInt32Array, rope: PackedVector2Array) -> void:
	_send_assasin_knot("loop", {"p": polygon, "a": auto, "e": ids, "r": rope})


func _send_assasin_knot(op: String, data: Dictionary) -> void:
	if not NetworkManager.net_active(self):
		return
	data["op"] = op
	NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "assasin_knot", global_position, data)


func assasin_knot_hit(e: Node, auto: bool, final_hit: bool, mult: float) -> void:
	if not is_instance_valid(e) or not e.has_method("take_damage"):
		return
	var share: float = AssasinKnotMath.hit_share(final_hit) * mult
	var tough: bool = e.get("is_boss") == true or e.get("is_elite") == true
	var max_hp: float = float(e.get("max_health")) if e.get("max_health") != null else 0.0
	var is_crit: bool = _roll_ability_crit()
	var dmg: float = _apply_ability_crit(damage_bonus * AssasinKnotMath.power_ratio(auto) * share, is_crit)
	dmg += max_hp * AssasinKnotMath.hp_ratio(auto, tough) * share
	BalanceLogScript.tag(&"s:assasin_dash")
	e.call("take_damage", maxf(1.0, dmg), is_crit, 0.0, true)


func assasin_knot_touch(e: Node) -> void:
	if not is_instance_valid(e) or not e.has_method("take_damage"):
		return
	var is_crit: bool = _roll_ability_crit()
	BalanceLogScript.tag(&"s:evo_assasin_trail")
	e.call("take_damage", _apply_ability_crit(damage_bonus * AssasinKnotMath.ROPE_TOUCH_RATIO, is_crit), is_crit, 0.0, true)


func _skill_haste() -> void:
	skill_speed_multiplier = 1.7
	modulate = Color(0.6, 0.9, 1.0, 1.0)
	_spawn_burst(Color(0.4, 0.9, 1.0))

	if FxBuyucuFastfireScene:
		var fx := FxBuyucuFastfireScene.instantiate() as Node2D
		add_child(fx)
	_broadcast_skill_scene("res://scenes/fx_buyucu_fastfire.tscn")


const OAKLEY_HEAL_INSTANT_PERCENT := 0.15
const OAKLEY_HEAL_TAIL_PERCENT := 0.05
const OAKLEY_HEAL_RANGE := 300.0


func _skill_heal_aura() -> void:
	var heal_amount: float = _apply_ability_crit(max_health * OAKLEY_HEAL_INSTANT_PERCENT, _roll_ability_crit())
	health = min(max_health, health + heal_amount)
	health_changed.emit(health, max_health)
	_spawn_floating_text("%d" % int(round(heal_amount)), Color(0.4, 0.9, 0.45), true)
	heal_regen_bonus = max_health * OAKLEY_HEAL_TAIL_PERCENT

	var ally: Node2D = _nearest_ally_in_range(OAKLEY_HEAL_RANGE)
	if ally and is_instance_valid(ally) and "max_health" in ally:
		var ally_heal: float = _apply_ability_crit(ally.max_health * OAKLEY_HEAL_INSTANT_PERCENT, _roll_ability_crit())
		_apply_heal_to_ally(ally, ally_heal)
		if ally.has_method("set_temp_heal_regen"):
			ally.set_temp_heal_regen(ally.max_health * OAKLEY_HEAL_TAIL_PERCENT, _skill_duration, self, OAKLEY_HEAL_RANGE)

	_spawn_burst(Color(0.3, 1.0, 0.5))

	if FxOykuHealScene:
		var fx := FxOykuHealScene.instantiate() as Node2D
		add_child(fx)
	_broadcast_skill_scene("res://scenes/fx_oyku_heal.tscn")


const OAKLEY_VINES_COUNT := 3
const OAKLEY_VINE_FAN_STEP := 0.55
const OAKLEY_HOLD_MIN := 1.0
const OAKLEY_HOLD_DRAIN_PERCENT := 0.02
const OAKLEY_HOLD_DRAIN_FLAT := 15.0
const OAKLEY_VINE_DELAY := 0.16
const OAKLEY_VINE_STAGGER := 0.07
const VineScript := preload("res://scripts/oakley_vine.gd")
const OakleyHandIvy := preload("res://scripts/fx_oakley_hand_ivy.gd")
const FxOakleyHandIvyScene := preload("res://scenes/fx_oakley_hand_ivy.tscn")
var _oakley_vine_id_counter: int = 0
var _oakley_holding: bool = false
var _oakley_hold_t: float = 0.0
var _oakley_vine_damaged: Dictionary = {}


func oakley_channeling() -> bool:
	return _oakley_holding and not is_dead and not is_downed


func _skill_oakley_vines() -> void:
	var vine_count: int = OAKLEY_VINES_COUNT
	var vine_evo: Dictionary = {}
	if not skill_evolutions.is_empty():
		if has_evo("oakley_e3"):
			vine_count = EVO_OAKLEY_E_VINE_COUNT
		if has_evo("oakley_e2"):
			vine_evo["damage_ratio"] = EVO_OAKLEY_E_DAMAGE_RATIO
		if has_evo("oakley_e4"):
			vine_evo["root_duration"] = EVO_OAKLEY_E_ROOT_DURATION
			vine_evo["boss_slow"] = EVO_OAKLEY_E_BOSS_SLOW
		if has_evo("oakley_ef"):
			vine_evo["vuln"] = EVO_OAKLEY_E_VULN
	var aim: Vector2 = _cadi_facing_vector()
	var aim_enemy: Node2D = _find_closest_enemy_in_range(global_position, VineScript.RETARGET_SEARCH_RADIUS)
	if aim_enemy and aim_enemy.global_position.distance_to(global_position) > 1.0:
		aim = (aim_enemy.global_position - global_position).normalized()
	facing = CharAnim.facing_of(aim)
	velocity = Vector2.ZERO
	_oakley_holding = true
	_oakley_hold_t = 0.0
	_oakley_vine_damaged = {}
	_update_animation(false)
	_play_and_broadcast_skill_fx(FxOakleyHandIvyScene)
	for i in range(vine_count):
		var vine := Node2D.new()
		vine.set_script(VineScript)
		LimboScript.own(vine, LimboScript.local_peer())
		var dir: Vector2 = aim.rotated((float(i) - float(vine_count - 1) * 0.5) * OAKLEY_VINE_FAN_STEP * 2.0 / float(maxi(1, vine_count - 1)))
		var from: Vector2 = anim.to_global(OakleyHandIvy.hand_local(anim, facing, i)) if is_instance_valid(anim) else global_position
		var toward: Vector2 = from + dir * 40.0
		var delay: float = OAKLEY_VINE_DELAY + OAKLEY_VINE_STAGGER * float(i)
		vine.call("set_start", from, toward, delay, self)
		get_tree().current_scene.add_child(vine)
		vine.call("setup", damage_bonus, vine_evo, _oakley_vine_damaged)
		if NetworkManager.net_active(self):
			_oakley_vine_id_counter += 1
			var vine_id: String = "%d_%d" % [multiplayer.get_unique_id(), _oakley_vine_id_counter]
			vine.network_instance_id = vine_id
			NetworkManager.broadcast_oakley_vine_spawn.rpc(multiplayer.get_unique_id(), vine_id, from, toward, delay)
			vine.tree_exiting.connect(func() -> void:
				if NetworkManager.net_active(self):
					NetworkManager.broadcast_oakley_vine_despawn.rpc(multiplayer.get_unique_id(), str(vine.get("network_instance_id")))
			)
	hold_bar_show(1.0)
	_play_skill_sfx("oakley_vines")


func _oakley_hold_interrupted() -> bool:
	return is_dead or is_downed or is_stunned or _cc_flung or is_chat_typing or in_limbo or is_in_merchant_zone or _menu_input_locked or GameManager.run_surrendered


func _process_oakley_hold(delta: float) -> void:
	if not _oakley_holding:
		return
	_oakley_hold_t += delta
	if _oakley_hold_interrupted() or (_oakley_hold_t >= OAKLEY_HOLD_MIN and not _in_held("skill2")):
		_oakley_end_hold()
		return
	var drain: float = (item_shield_max * OAKLEY_HOLD_DRAIN_PERCENT + OAKLEY_HOLD_DRAIN_FLAT) * (1.0 - item_skill_shield_cost_reduction) * delta
	if not _has_enough_ability_shield(drain):
		_spawn_floating_text("MANA YETERSİZ", Color(0.4, 0.7, 1.0))
		_oakley_end_hold()
		return
	_spend_ability_shield_cost(drain)
	hold_bar_show(get_skill2_active_fraction())


func _oakley_renew_hold() -> bool:
	if not oakley_channeling() or _oakley_hold_interrupted() or not _in_held("skill2"):
		return false
	item_shield_ability_slow_timer = ABILITY_SLOW_DURATION
	skill2_timer += _skill2_duration
	skill2_total_elapsed = maxf(0.0, skill2_total_elapsed - _skill2_duration)
	_oakley_vine_damaged.clear()
	return true


func _oakley_end_hold() -> void:
	if not _oakley_holding:
		return
	_oakley_holding = false
	hold_bar_release()
	if skill2_state == "active" and get_skill2_id() == 10:
		_end_skill2_effects()
		skill2_state = "cooldown"
		skill2_timer = _skill2_cooldown
		skill2_total_elapsed = _skill2_duration


const FxOakleyBeeGuardScene := preload("res://scenes/fx_oakley_bee_guard.tscn")

func _skill_oakley_bee_swarm() -> void:
	for c in get_children():
		if c is OakleyBeeGuard and not c.is_queued_for_deletion():
			c.queue_free()
	var props: Dictionary = {}
	if not skill_evolutions.is_empty():
		props = {
			"duration": float(_skill_timing_for(33).get("duration", OakleyBeeGuard.DURATION)),
			"range_mult": EVO_OAKLEY_Q_RANGE_MULT if has_evo("oakley_q3") else 1.0,
			"sting_interval": EVO_OAKLEY_Q_STING_INTERVAL if has_evo("oakley_q2") else OakleyBeeGuard.STING_INTERVAL,
			"flower_dust": has_evo("oakley_q4"),
			"plague": has_evo("oakley_qf"),
		}
	_play_and_broadcast_skill_fx(FxOakleyBeeGuardScene, props)


const OAKLEY_TREE_PLANT_OFFSET := {
	"right": Vector2(34.0, -14.0), "left": Vector2(-34.0, -14.0), "up": Vector2(0.0, -36.0), "down": Vector2(34.0, -14.0),
}

const OAKLEY_TREE_ROOT_TIME := 0.5


func _skill_oakley_tree() -> void:
	var feet: Vector2 = global_position + Vector2(0.0, OakleyTree.PLAYER_FEET_OFFSET)
	var plant: Vector2 = feet + Vector2(OAKLEY_TREE_PLANT_OFFSET.get(facing, Vector2(34.0, -14.0)))
	if GameManager.is_position_blocked_by_walls(plant):
		plant = feet
	var tree_evo: Dictionary = {}
	var tree_vfx: Dictionary = {}
	if not skill_evolutions.is_empty():
		tree_evo["dur"] = float(_skill3_timing_for(39).get("duration", OakleyTree.DURATION))
		if has_evo("oakley_r1"):
			tree_evo["zone"] = EVO_OAKLEY_R_ZONE_MULT
		if has_evo("oakley_r2"):
			tree_evo["fruit"] = EVO_OAKLEY_R_FRUIT_MULT
			tree_evo["flowers"] = EVO_OAKLEY_R_FLOWER_COUNT
		if has_evo("oakley_rf"):
			tree_evo["revive"] = true
		tree_vfx = {"dur": tree_evo["dur"], "zone": float(tree_evo.get("zone", 1.0))}
	OakleyTree.spawn(get_tree().current_scene, plant, self, tree_evo)
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "oakley_tree", plant, tree_vfx)
	_begin_cast_root(OAKLEY_TREE_ROOT_TIME, Vector2.ZERO, "pickup_")
	_play_skill_sfx("oakley_bond")


func oakley_tree_revive_ally(ally: Node2D) -> bool:
	if not NetworkManager.net_active(self) or not is_instance_valid(ally) or ally.get("is_downed") != true:
		return false
	var pid: int = int(ally.get("peer_id"))
	if pid <= 0:
		return false
	NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "oakley_revive", ally.global_position, {"target": pid})
	return true


func receive_oakley_revive() -> void:
	if is_downed:
		_complete_revive()


func _spawn_oakley_flower_at(drop_pos: Vector2, bond_from: Vector2) -> void:
	_oakley_flower_id_counter += 1
	var flower_id: String = "%d_%d" % [multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0, _oakley_flower_id_counter]
	var flower := Node2D.new()
	flower.set_script(preload("res://scripts/oakley_flower.gd"))
	LimboScript.own(flower, LimboScript.local_peer())
	get_tree().current_scene.add_child(flower)
	flower.global_position = drop_pos
	flower.call("setup", damage_bonus, flower_id, heal_power_mult())
	flower.call("delay_birth")
	var from_body: bool = bond_from.is_equal_approx(global_position)
	var bond := Node2D.new()
	bond.set_script(OakleyFlowerBond)
	get_tree().current_scene.add_child(bond)
	bond.call("setup", bond_from, drop_pos, self if from_body else null)
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "oakley_flower_spawn", drop_pos, {
			"caster_damage_bonus": damage_bonus,
			"caster_heal_mult": heal_power_mult(),
			"flower_id": flower_id
		})
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "oakley_flower_bond", bond_from, {
			"end_pos": drop_pos,
			"from_body": from_body
		})


const OAKLEY_BOND_RANGE := 400.0
const OAKLEY_BOND_DURATION := 10.0
const OAKLEY_BOND_HEAL_RATIO := 0.20
const OAKLEY_BOND_SHIELD_RATIO := 0.10
const OAKLEY_BOND_DAMAGE_REDUCTION := 0.20

var oakley_bond_active: bool = false
var oakley_bond_heal_per_hit: float = 0.0
var oakley_bond_shield_per_hit: float = 0.0
var oakley_bond_damage_reduction: float = 0.0
var oakley_bond_timer: float = 0.0


func _skill_oakley_bond() -> void:
	var target: Node2D = _oakley_lowest_hp_bond_target(OAKLEY_BOND_RANGE)
	if not target:
		return
	var heal_per_hit: float = damage_bonus * OAKLEY_BOND_HEAL_RATIO
	var shield_per_hit: float = damage_bonus * OAKLEY_BOND_SHIELD_RATIO
	_apply_oakley_bond_to_target(target, heal_per_hit, shield_per_hit, OAKLEY_BOND_DAMAGE_REDUCTION, OAKLEY_BOND_DURATION)
	_play_and_broadcast_skill_fx(FxOakleyWardCastScene)
	_play_skill_sfx("oakley_bond")


func _oakley_lowest_hp_bond_target(max_range: float) -> Node2D:
	var best: Node2D = null
	var best_ratio: float = INF
	if not is_dead and not is_downed and max_health > 0.0:
		best = self
		best_ratio = health / max_health
	for ally in get_tree().get_nodes_in_group("player_ally"):
		if not is_instance_valid(ally) or not ("max_health" in ally) or not ("health" in ally):
			continue
		if not ("peer_id" in ally):
			continue
		if ally.get("is_dead") == true or ally.get("is_downed") == true:
			continue
		if float(ally.get("max_health")) <= 0.0:
			continue
		if global_position.distance_to(ally.global_position) > max_range:
			continue
		var ratio: float = float(ally.get("health")) / float(ally.get("max_health"))
		if ratio < best_ratio:
			best = ally
			best_ratio = ratio
	return best


func _apply_oakley_bond_to_target(target: Node2D, heal_per_hit: float, shield_per_hit: float, reduction: float, duration: float) -> void:
	if target == self:
		oakley_bond_active = true
		oakley_bond_heal_per_hit = heal_per_hit
		oakley_bond_shield_per_hit = shield_per_hit
		oakley_bond_damage_reduction = reduction
		oakley_bond_timer = duration
		ensure_oakley_leaf_barrier()
		return
	if not is_instance_valid(target) or not ("peer_id" in target):
		return
	var target_peer_id: int = int(target.get("peer_id"))
	if target_peer_id <= 0 or not NetworkManager.net_active(self):
		return
	NetworkManager.sync_oakley_bond_buff.rpc(target_peer_id, heal_per_hit, shield_per_hit, reduction, duration)
	NetworkManager.report_support(target_peer_id, duration)


var _oakley_leaf_fx: Node = null

func ensure_oakley_leaf_barrier() -> void:
	if is_instance_valid(_oakley_leaf_fx):
		return
	_oakley_leaf_fx = FxOakleyLeafBarrierScene.instantiate()
	add_child(_oakley_leaf_fx)


func _process_oakley_bond(delta: float) -> void:
	if not oakley_bond_active:
		return
	oakley_bond_timer -= delta
	if oakley_bond_timer <= 0.0:
		oakley_bond_active = false
		oakley_bond_heal_per_hit = 0.0
		oakley_bond_shield_per_hit = 0.0
		oakley_bond_damage_reduction = 0.0


var _temp_speed_boost_percent: float = 0.0
var _temp_speed_boost_timer: float = 0.0
var _temp_speed_boost_initial_duration: float = 0.0
var _temp_speed_boost_decays: bool = true

func apply_temp_speed_boost(percent: float, duration: float, decays: bool = true) -> void:
	_temp_speed_boost_percent = percent
	_temp_speed_boost_timer = duration
	_temp_speed_boost_initial_duration = duration
	_temp_speed_boost_decays = decays


func _current_temp_speed_boost() -> float:
	if _temp_speed_boost_timer <= 0.0 or _temp_speed_boost_initial_duration <= 0.0:
		return spirit_speed_bonus + hucum_speed_bonus + pixie_speed_bonus
	if not _temp_speed_boost_decays:
		return spirit_speed_bonus + hucum_speed_bonus + pixie_speed_bonus + _temp_speed_boost_percent
	return spirit_speed_bonus + hucum_speed_bonus + pixie_speed_bonus + _temp_speed_boost_percent * (_temp_speed_boost_timer / _temp_speed_boost_initial_duration)


func _process_temp_speed_boost(delta: float) -> void:
	if _temp_speed_boost_timer > 0.0:
		_temp_speed_boost_timer = max(0.0, _temp_speed_boost_timer - delta)


func _skill_kalkan_yenileme() -> void:
	if GameManager.selected_char_id == 2:
		_skill_oakley_vines()
		return
	is_kalkan_yenileme_active = true
	_oakley_e_tick_timer = 0.0
	_oakley_e_ally_target = _lowest_shield_ally_in_range(OAKLEY_E_RANGE * (EVO_MELEK_RANGE_MULT if has_evo("melek_e4") else 1.0))
	_melek_shield_ally_aura_on = false
	var bond_codes: PackedInt32Array = _melek_begin_bond_cast([_oakley_e_ally_target])
	if _oakley_e_ally_target and is_instance_valid(_oakley_e_ally_target):
		_set_ally_aura(_oakley_e_ally_target, "shield", true, bond_codes[0])
		_melek_shield_ally_aura_on = true
	if GameManager.selected_char_id == 10:
		stop_self_aura_fx("shield")
		_ally_aura_fx["shield"] = _play_and_broadcast_skill_fx(FxMelekHaloScene, {"aura_type": "shield", "cast_codes": bond_codes})
		return
	_spawn_burst(Color(0.3, 0.6, 1.0))
	if FxKalkanYenilemeScene:
		var fx := FxKalkanYenilemeScene.instantiate() as Node2D
		add_child(fx)
	_broadcast_skill_scene("res://scenes/fx_kalkan_yenileme.tscn")


const MATTHEW_HASTE_ATTACK_SPEED_MULT := 1.4
const MATTHEW_HASTE_MOVE_SPEED_MULT := 1.15


func matthew_haste_bonus(kind: String, for_fox: bool = false) -> float:
	var fast: bool = has_evo("matthew_e1")
	var bonus: float
	if kind == "move":
		bonus = EVO_MATTHEW_HASTE_MOVE if fast else MATTHEW_HASTE_MOVE_SPEED_MULT - 1.0
	else:
		bonus = EVO_MATTHEW_HASTE_ATTACK if fast else MATTHEW_HASTE_ATTACK_SPEED_MULT - 1.0
	if for_fox and has_evo("matthew_e3"):
		bonus *= 2.0
	return bonus


func matthew_fox_stun_time() -> float:
	if has_evo("matthew_e4") and is_skill2_active() and get_skill2_id() == 21:
		return EVO_MATTHEW_FOX_STUN_TIME
	return 0.0

func _skill_matthew_haste() -> void:
	skill2_speed_multiplier = 1.0 + matthew_haste_bonus("move")
	for w in owned_weapon_nodes:
		if not is_instance_valid(w):
			continue
		if "fire_rate_multiplier" in w:
			w.fire_rate_multiplier = 1.0 / (1.0 + matthew_haste_bonus("attack"))
	_spawn_burst(Color(1.0, 0.75, 0.15))
	_play_networked_sound("res://assets/audio/matthew_haste.wav", randf_range(0.97, 1.05), -6.0)


const MATTHEW_FOX_STRIKE_DAMAGE_RATIO := 1.10
const MATTHEW_FOX_STRIKE_RADIUS := 150.0
const MATTHEW_FOX_STRIKE_MAX_TARGETS := 6
const MATTHEW_FOX_STRIKE_PUSH_DISTANCE := 120.0
const MATTHEW_FOX_HIT_PAUSE := 0.07
const PlayerPetScript := preload("res://scripts/player_pet.gd")
const FxMatthewFoxStrikeScene := preload("res://scenes/fx_matthew_fox_strike.tscn")
const FxMatthewClawSlashScene := preload("res://scenes/fx_matthew_claw_slash.tscn")


func _skill_matthew_fox_strike() -> void:
	if not (_matthew_pet_alive and _matthew_pet and is_instance_valid(_matthew_pet)):
		return
	_play_and_broadcast_skill_fx(FxMatthewFoxStrikeScene)
	_matthew_fox_dash_sequence()


func _matthew_fox_target_ok(e: Node) -> bool:
	if not is_instance_valid(e) or e.get("is_dead") == true or not (e is Node2D) or not e.has_method("take_damage"):
		return false
	if not VisionFogScript.can_target(e):
		return false
	var ep: Vector2 = (e as Node2D).global_position
	if VisionFogScript.normalized_distance(ep - global_position, VisionFogScript.current_radius(get_tree()), VisionFogScript.VISION_WIDTH_SCALE) <= 1.0:
		return true
	return is_instance_valid(_matthew_pet) and _matthew_pet.global_position.distance_to(ep) <= MATTHEW_FOX_STRIKE_RADIUS


func _matthew_fox_next_target(already_hit: Dictionary) -> Node2D:
	var from: Vector2 = global_position
	var best: Node2D = null
	var best_d: float = INF
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if already_hit.has(e.get_instance_id()) or not _matthew_fox_target_ok(e):
			continue
		var d: float = from.distance_squared_to((e as Node2D).global_position)
		if d < best_d:
			best_d = d
			best = e as Node2D
	return best


func _matthew_fox_dash_sequence() -> void:
	if not _matthew_fox_can_dash():
		return
	_matthew_pet.call("begin_dash_strike")
	var hit_damage: float = damage_bonus * MATTHEW_FOX_STRIKE_DAMAGE_RATIO * (EVO_MATTHEW_Q_DAMAGE_MULT if has_evo("matthew_q3") else 1.0)
	var max_targets: int = EVO_MATTHEW_Q_TARGETS if has_evo("matthew_qf") else MATTHEW_FOX_STRIKE_MAX_TARGETS
	var already_hit: Dictionary = {}
	var hits: int = 0
	var attempts: int = 0
	while hits < max_targets and attempts < max_targets * 3:
		attempts += 1
		if not _matthew_fox_can_dash():
			_matthew_fox_end_dash()
			return
		var e: Node2D = _matthew_fox_next_target(already_hit)
		if e == null:
			break
		already_hit[e.get_instance_id()] = true
		var approach_dir: Vector2 = _matthew_pet.global_position - e.global_position
		if approach_dir.length() < 1.0:
			approach_dir = -_facing_to_vector(facing)
		approach_dir = approach_dir.normalized()
		_matthew_pet.call("dash_to", e.global_position + approach_dir * 26.0)
		await get_tree().create_timer(PlayerPetScript.DASH_HOP_TIME).timeout
		if not _matthew_fox_can_dash():
			_matthew_fox_end_dash()
			return
		if not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("take_damage"):
			continue
		var is_crit: bool = _roll_ability_crit()
		BalanceLogScript.tag(&"s:matthew_tilki_hucumu")
		e.call("take_damage", _apply_ability_crit(hit_damage, is_crit), is_crit, 0.0, true)
		hits += 1
		if has_evo("matthew_q1") and e.has_method("apply_skill_push"):
			var away_dir: Vector2 = e.global_position - global_position
			if away_dir.length() < 1.0:
				away_dir = -approach_dir if approach_dir != Vector2.ZERO else _facing_to_vector(facing)
			e.call("apply_skill_push", away_dir.normalized(), MATTHEW_FOX_STRIKE_PUSH_DISTANCE)
		var fox_stun: float = matthew_fox_stun_time()
		if fox_stun > 0.0 and e.has_method("apply_stun"):
			e.call("apply_stun", fox_stun)
		_spawn_matthew_claw_hit_fx(e.global_position, -approach_dir)
		_play_networked_sound("res://assets/audio/matthew_fox_impact.wav", randf_range(0.92, 1.12), -3.0)
		await get_tree().create_timer(MATTHEW_FOX_HIT_PAUSE).timeout
	if not _matthew_fox_can_dash():
		_matthew_fox_end_dash()
		return
	_matthew_pet.call("dash_to", global_position + _facing_to_vector(facing) * 26.0)
	await get_tree().create_timer(PlayerPetScript.DASH_HOP_TIME).timeout
	_matthew_fox_end_dash()


func _matthew_fox_can_dash() -> bool:
	return _matthew_pet_alive and _matthew_pet != null and is_instance_valid(_matthew_pet) \
		and _matthew_pet.get("_matthew_shield_form") != true and _matthew_pet.get("is_dead") != true


func _matthew_fox_end_dash() -> void:
	if _matthew_pet and is_instance_valid(_matthew_pet) and _matthew_pet.has_method("end_dash_strike"):
		_matthew_pet.call("end_dash_strike")


func _spawn_matthew_claw_hit_fx(pos: Vector2, dir: Vector2) -> void:
	var fx: Node2D = FxMatthewClawSlashScene.instantiate() as Node2D
	get_tree().current_scene.add_child(fx)
	fx.global_position = pos
	fx.rotation = dir.angle()
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "muzzle_flash", pos, {
			"scene_path": FxMatthewClawSlashScene.resource_path,
			"rotation": fx.rotation,
		})


const FxMatthewBoltScene := preload("res://scenes/fx_matthew_bolt.tscn")
const FxMatthewSparkScene := preload("res://scenes/fx_matthew_spark.tscn")
const FxMatthewSparkRingScene := preload("res://scenes/fx_matthew_spark_ring.tscn")
const FxMatthewFormBurstScene := preload("res://scenes/fx_matthew_form_burst.tscn")
const FxMatthewShieldCastScene := preload("res://scenes/fx_matthew_shield_cast.tscn")
const FxMatthewNovaScene := preload("res://scenes/fx_matthew_nova.tscn")
const MatthewUltSparksScript := preload("res://scripts/fx_matthew_ult_sparks.gd")
const FxStunStarsScene := preload("res://scenes/fx_stun_stars.tscn")
const FxMatthewBallScene := preload("res://scenes/fx_matthew_ball.tscn")
const MatthewTrailScript := preload("res://scripts/fx_matthew_trail.gd")
const MATTHEW_HIT_SOUND := "res://assets/audio/matthew_fox_impact.wav"
const MATTHEW_Q_TRAIL_SOUNDS := ["res://assets/audio/matthew/q_citirti_1.wav", "res://assets/audio/matthew/q_citirti_2.wav"]
const MATTHEW_Q_TRAIL_DB := -10.0
const MATTHEW_Q_HIT_SOUND := "res://assets/audio/matthew/q_vurus.wav"
const MATTHEW_Q_HIT_DB := -2.0
const MATTHEW_Q_SWING_SOUND := "res://assets/audio/matthew/q_savurma.wav"
const MATTHEW_Q_SWING_DB := -6.0

var _matthew_momentum: float = 0.0
var _matthew_move_percent: int = 0
var _matthew_trail: Node = null
var _matthew_trail_scan_timer: float = 0.0
var _matthew_ball_active: bool = false
var _matthew_ball_fx: Node2D = null
var _matthew_ball_cooldowns: Dictionary = {}
var _matthew_ball_speed_stacks: Array = []
var _matthew_hit_sfx_msec: int = 0
var _matthew_ult_sparks: Node2D = null
var _matthew_daze_left: float = 0.0
var _matthew_burst_until_msec: int = 0
var _matthew_ult_charge: float = 0.0
var _matthew_ult_time: float = 0.0
var _matthew_ult_last_pos: Vector2 = Vector2.ZERO


func _is_matthew() -> bool:
	return GameManager.selected_char_id == MatthewLightning.CHAR_ID


func _matthew_momentum_fire_mult() -> float:
	return MatthewLightning.fire_interval_mult(_matthew_move_percent)


func get_move_speed_bonus_percent() -> float:
	return maxf(0.0, (get_effective_move_speed() / maxf(speed, 1.0) - 1.0) * 100.0)


func _matthew_refresh_move_percent() -> void:
	var pct: int = int(floor(get_move_speed_bonus_percent() + 0.0001))
	if pct == _matthew_move_percent:
		return
	_matthew_move_percent = pct
	_apply_weapon_bonuses()


func _matthew_enemy_ok(e: Node) -> bool:
	return is_instance_valid(e) and e is Node2D and e.get("is_dead") != true and e.has_method("take_damage") and VisionFogScript.can_target(e)


func _matthew_enemy_radius(e: Node) -> float:
	return float(e._body_radius) if "_body_radius" in e else 20.0


func _matthew_hit_sound(pitch: float, volume_db: float) -> void:
	var now: int = Time.get_ticks_msec()
	if now - _matthew_hit_sfx_msec < 70:
		return
	_matthew_hit_sfx_msec = now
	_play_networked_sound(MATTHEW_HIT_SOUND, pitch, volume_db)


func _process_matthew_form(delta: float) -> void:
	if not _is_matthew():
		return
	if is_dead or is_downed:
		if _matthew_ball_active:
			if skill2_state == "active" and get_skill2_id() == MatthewLightning.E_SKILL_ID:
				_end_skill2_effects()
				skill2_state = "cooldown"
				skill2_timer = _skill2_cooldown
				skill2_total_elapsed = _skill2_duration
			else:
				_end_matthew_ball()
		_matthew_momentum = MatthewLightning.step_momentum(_matthew_momentum, false, delta)
		_matthew_refresh_move_percent()
		if is_instance_valid(_matthew_trail):
			_matthew_trail.set("level", 0)
		_matthew_update_glow()
	_process_vampir_weapon_pull(delta)


func _process_matthew_lightning(delta: float) -> void:
	var moving: bool = velocity.length() > MatthewLightning.MOVING_SPEED or _matthew_q_dashing
	_matthew_momentum = MatthewLightning.step_momentum(_matthew_momentum, moving, delta)
	if matthew_dome_active:
		_matthew_ult_time += delta
		if cadi_ride_host_peer == 0 and not _matthew_q_dashing:
			_matthew_ult_charge += MatthewLightning.charge_gain(global_position.distance_to(_matthew_ult_last_pos), has_evo("matthew_r1"))
	_matthew_ult_last_pos = global_position
	_matthew_sync_ult_sparks()
	if is_instance_valid(_matthew_ball_fx):
		_matthew_ball_fx.set("hot", matthew_dome_active)
	if _matthew_daze_left > 0.0:
		_matthew_daze_left = 0.0 if is_dead or is_downed else maxf(0.0, _matthew_daze_left - delta)
	_matthew_refresh_move_percent()
	if not is_instance_valid(_matthew_trail):
		_matthew_trail = Node2D.new()
		_matthew_trail.set_script(MatthewTrailScript)
		add_child(_matthew_trail)
	_matthew_trail.set("level", MatthewLightning.trail_level(_matthew_momentum, moving))
	_matthew_trail.set("intensity", _matthew_momentum / MatthewLightning.MOMENTUM_MAX)
	_matthew_trail_scan(delta)
	_process_matthew_ball(delta)
	_matthew_update_glow()


func _matthew_trail_scan(delta: float) -> void:
	_matthew_trail_scan_timer -= delta
	if _matthew_trail_scan_timer > 0.0 or not is_instance_valid(_matthew_trail):
		return
	_matthew_trail_scan_timer = MatthewLightning.TRAIL_SCAN_INTERVAL
	var pts: PackedVector2Array = _matthew_trail.call("live_points")
	if pts.is_empty():
		return
	var lo: Vector2 = pts[0]
	var hi: Vector2 = pts[0]
	for p: Vector2 in pts:
		lo = lo.min(p)
		hi = hi.max(p)
	var center: Vector2 = (lo + hi) * 0.5
	for e: Node in EnemyQueryScript.candidates(get_tree(), center, center.distance_to(hi) + MatthewLightning.TRAIL_HIT_RADIUS + 48.0):
		if not _matthew_enemy_ok(e):
			continue
		var ep: Vector2 = (e as Node2D).global_position
		var reach: float = _matthew_enemy_radius(e) + MatthewLightning.TRAIL_HIT_RADIUS
		var touching: bool = false
		for p: Vector2 in pts:
			if p.distance_squared_to(ep) <= reach * reach:
				touching = true
				break
		if not touching or not _evo_hit_ready(e, "mtrail", MatthewLightning.TRAIL_HIT_INTERVAL):
			continue
		var is_crit: bool = _roll_ability_crit()
		BalanceLogScript.tag(&"s:matthew_yildirim_izi")
		e.call("take_damage", _apply_ability_crit(damage_bonus * MatthewLightning.TRAIL_DAMAGE_RATIO, is_crit), is_crit, 0.0, true)
		if e.has_method("apply_stun"):
			BalanceLogScript.on_cc("s:matthew_yildirim_izi", "stun", e, MatthewLightning.TRAIL_STUN)
			e.call("apply_stun", MatthewLightning.TRAIL_STUN)
		_evo_world_fx(FxMatthewSparkScene, ep + Vector2(0.0, -8.0), 0.0, 0.0, "mt_trail_fx", 0.08)
		_matthew_hit_sound(randf_range(1.3, 1.5), -9.0)


var _matthew_q_dashing: bool = false
var _matthew_q_trail_idx: int = 0
var _matthew_q_pose: String = ""
var _matthew_q_cam: Array = []
var _matthew_q_glow_end_msec: int = 0


func _skill_matthew_lightning_strike() -> void:
	if _matthew_q_dashing:
		return
	_matthew_dash_sequence()


func is_matthew_q_dashing() -> bool:
	return _matthew_q_dashing


func _matthew_q_next_target(origin: Vector2, already_hit: Dictionary) -> Node2D:
	var r: float = VisionFogScript.current_radius(get_tree())
	var best: Node2D = null
	var best_d: float = INF
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if already_hit.has(e.get_instance_id()) or not _matthew_enemy_ok(e):
			continue
		var ep: Vector2 = (e as Node2D).global_position
		if VisionFogScript.normalized_distance(ep - origin, r, VisionFogScript.VISION_WIDTH_SCALE) > 1.0:
			continue
		if not _matthew_q_path_clear(global_position, _matthew_q_stop_point(e as Node2D)):
			continue
		var d: float = origin.distance_squared_to(ep)
		if d < best_d:
			best_d = d
			best = e as Node2D
	return best


func _matthew_q_alive() -> bool:
	return is_inside_tree() and not is_dead and not is_downed


func _matthew_dash_sequence() -> void:
	var hit_damage: float = damage_bonus * MATTHEW_FOX_STRIKE_DAMAGE_RATIO * (EVO_MATTHEW_Q_DAMAGE_MULT if has_evo("matthew_q3") else 1.0)
	var max_targets: int = EVO_MATTHEW_Q_TARGETS if has_evo("matthew_qf") else MATTHEW_FOX_STRIKE_MAX_TARGETS
	var origin: Vector2 = global_position
	var already_hit: Dictionary = {}
	var e: Node2D = _matthew_q_next_target(origin, already_hit)
	if e == null:
		_spawn_floating_text("HEDEF YOK", Color(1.0, 0.9, 0.4))
		return
	_matthew_q_begin()
	var hits: int = 0
	var trail: Array[Vector2] = [origin]
	while e != null and hits < max_targets and _matthew_q_alive():
		already_hit[e.get_instance_id()] = true
		_play_networked_sound(MATTHEW_Q_SWING_SOUND, randf_range(0.95, 1.08), MATTHEW_Q_SWING_DB)
		await _matthew_q_move_to(_matthew_q_stop_point(e))
		trail.append(global_position)
		if not _matthew_q_alive():
			break
		if is_instance_valid(e) and e.get("is_dead") != true:
			_matthew_q_strike(e, hit_damage)
			hits += 1
			await get_tree().create_timer(MatthewLightning.Q_STRIKE_TIME).timeout
			if not _matthew_q_alive():
				break
		e = _matthew_q_next_target(origin, already_hit) if hits < max_targets else null
	if _matthew_q_alive() and global_position.distance_to(origin) > 1.0:
		if _matthew_q_path_clear(global_position, origin):
			await _matthew_q_move_to(origin)
		else:
			for i in range(trail.size() - 2, -1, -1):
				if not _matthew_q_alive():
					break
				await _matthew_q_move_to(trail[i])
				if i > 0 and _matthew_q_path_clear(global_position, origin):
					await _matthew_q_move_to(origin)
					break
	_matthew_q_end()


func _matthew_q_begin() -> void:
	_matthew_q_dashing = true
	_matthew_update_glow()
	_matthew_q_pose = ""
	_matthew_q_cam = []
	if death_camera and is_instance_valid(death_camera):
		_matthew_q_cam = [death_camera.position_smoothing_enabled, death_camera.position_smoothing_speed]
		death_camera.position_smoothing_enabled = true
		death_camera.position_smoothing_speed = 10.0


func _matthew_q_end() -> void:
	_matthew_q_dashing = false
	_matthew_q_pose = ""
	_matthew_q_glow_end_msec = Time.get_ticks_msec() + MatthewLightning.Q_GLOW_FADE_MSEC
	if is_instance_valid(anim):
		anim.speed_scale = 1.0
	if _matthew_q_cam.size() == 2 and death_camera and is_instance_valid(death_camera):
		death_camera.position_smoothing_enabled = bool(_matthew_q_cam[0])
		death_camera.position_smoothing_speed = float(_matthew_q_cam[1])
	_matthew_q_cam = []


func _matthew_q_stop_point(e: Node2D) -> Vector2:
	var to_e: Vector2 = e.global_position - global_position
	var keep: float = _matthew_enemy_radius(e) + MatthewLightning.Q_STOP_GAP
	if to_e.length() <= keep:
		return global_position
	return e.global_position - to_e.normalized() * keep


func _matthew_q_path_clear(from: Vector2, to: Vector2) -> bool:
	return _matthew_q_clip(from, to) == to


func _matthew_q_clip(from: Vector2, to: Vector2) -> Vector2:
	var dist: float = from.distance_to(to)
	var steps: int = int(ceilf(dist / 6.0))
	for i in range(1, steps + 1):
		var p: Vector2 = from.lerp(to, float(i) / float(steps))
		if GameManager.is_position_blocked_by_walls(p):
			var back: float = maxf(0.0, from.distance_to(p) - MatthewLightning.Q_WALL_CLEARANCE)
			return from.move_toward(p, back)
	return to


func _matthew_q_move_to(target: Vector2) -> void:
	_matthew_q_trail_idx = (_matthew_q_trail_idx + 1) % MATTHEW_Q_TRAIL_SOUNDS.size()
	_play_networked_sound(MATTHEW_Q_TRAIL_SOUNDS[_matthew_q_trail_idx], randf_range(0.94, 1.08), MATTHEW_Q_TRAIL_DB)
	var from: Vector2 = global_position
	var to: Vector2 = _matthew_q_clip(from, target)
	var dist: float = from.distance_to(to)
	if dist < 1.0:
		return
	if matthew_dome_active and cadi_ride_host_peer == 0:
		_matthew_ult_charge += MatthewLightning.path_charge(dist, has_evo("matthew_r1"))
	var dir_name: String = CharAnim.dir_from_vector(to - from)
	facing = dir_name
	_matthew_q_pose = "run_" + dir_name
	var t: float = clampf(dist / MatthewLightning.Q_DASH_SPEED, MatthewLightning.Q_DASH_MIN_TIME, MatthewLightning.Q_DASH_MAX_TIME)
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.set_trans(Tween.TRANS_QUAD)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_method(func(p: Vector2) -> void:
		if is_instance_valid(self):
			global_position = p
	, from, to, t)
	await tw.finished


func _matthew_q_strike(e: Node2D, hit_damage: float) -> void:
	var to_e: Vector2 = e.global_position - global_position
	var dir_name: String = CharAnim.dir_from_vector(to_e) if to_e.length() > 0.5 else facing
	facing = dir_name
	_matthew_q_pose = "punch_" + dir_name
	if is_instance_valid(anim) and anim.sprite_frames != null and anim.sprite_frames.has_animation(_matthew_q_pose):
		anim.play(_matthew_q_pose)
		anim.frame = 0
		anim.speed_scale = MatthewLightning.Q_STRIKE_ANIM_SPEED
	var is_crit: bool = _roll_ability_crit()
	BalanceLogScript.tag(&"s:matthew_simsek_hucumu")
	e.call("take_damage", _apply_ability_crit(hit_damage, is_crit), is_crit, 0.0, true)
	if has_evo("matthew_q1") and e.has_method("apply_skill_push"):
		e.call("apply_skill_push", to_e.normalized() if to_e.length() > 1.0 else _facing_to_vector(facing), MATTHEW_FOX_STRIKE_PUSH_DISTANCE)
	_evo_world_fx(FxMatthewSparkScene, e.global_position + Vector2(0.0, -8.0))
	_play_networked_sound(MATTHEW_Q_HIT_SOUND, randf_range(0.95, 1.07), MATTHEW_Q_HIT_DB)


func _play_matthew_q_pose() -> bool:
	if not _matthew_q_dashing or _matthew_q_pose == "" or anim.sprite_frames == null or not anim.sprite_frames.has_animation(_matthew_q_pose):
		return false
	var striking: bool = _matthew_q_pose.begins_with("punch_")
	if anim.animation != _matthew_q_pose:
		anim.play(_matthew_q_pose)
	anim.speed_scale = MatthewLightning.Q_STRIKE_ANIM_SPEED if striking else 2.0
	return true


func _skill_matthew_ball() -> void:
	_matthew_ball_active = true
	_matthew_ball_speed_stacks.clear()
	skill2_speed_multiplier = MatthewLightning.ball_speed_mult(0)
	_matthew_ball_cooldowns.clear()
	_vampir_capture_weapon_offsets()
	_vampir_set_weapons_processing(false)
	if is_instance_valid(anim):
		anim.visible = false
	if is_instance_valid(_matthew_ball_fx):
		_matthew_ball_fx.queue_free()
	_matthew_ball_fx = FxMatthewBallScene.instantiate() as Node2D
	_matthew_ball_fx.set("big", has_evo("matthew_ef"))
	_matthew_ball_fx.set("hot", matthew_dome_active)
	add_child(_matthew_ball_fx)
	_play_and_broadcast_skill_fx(FxMatthewFormBurstScene, {"position": MatthewLightning.BODY_CENTER})


func _end_matthew_ball() -> void:
	if not _matthew_ball_active:
		return
	_matthew_ball_active = false
	skill2_speed_multiplier = 1.0
	_matthew_ball_speed_stacks.clear()
	_matthew_ball_cooldowns.clear()
	if is_instance_valid(_matthew_ball_fx):
		_matthew_ball_fx.queue_free()
	_matthew_ball_fx = null
	if is_instance_valid(anim):
		anim.visible = true
	if not is_dead and is_inside_tree():
		_play_and_broadcast_skill_fx(FxMatthewFormBurstScene, {"position": MatthewLightning.BODY_CENTER})


func _matthew_body_center() -> Vector2:
	return global_position + MatthewLightning.BODY_CENTER * global_scale


func _matthew_ball_radius() -> float:
	return MatthewLightning.BALL_REACH * (MatthewLightning.BALL_BIG_MULT if has_evo("matthew_ef") else 1.0)


func _process_matthew_ball(delta: float) -> void:
	if not _matthew_ball_active:
		return
	for id: int in _matthew_ball_cooldowns.keys():
		_matthew_ball_cooldowns[id] -= delta
		if _matthew_ball_cooldowns[id] <= 0.0:
			_matthew_ball_cooldowns.erase(id)
	MatthewLightning.step_ball_speed_stacks(_matthew_ball_speed_stacks, delta)
	skill2_speed_multiplier = MatthewLightning.ball_speed_mult(_matthew_ball_speed_stacks.size())
	if is_in_merchant_zone:
		return
	var center: Vector2 = _matthew_body_center()
	var ball_r: float = _matthew_ball_radius()
	var near: Array = EnemyQueryScript.candidates(get_tree(), center, ball_r + MatthewLightning.BALL_FLING_DISTANCE + 80.0)
	for e: Node in near:
		if not _matthew_enemy_ok(e):
			continue
		var reach: float = _matthew_enemy_radius(e) + ball_r
		if center.distance_squared_to((e as Node2D).global_position) > reach * reach:
			continue
		var id: int = e.get_instance_id()
		if _matthew_ball_cooldowns.has(id):
			continue
		_matthew_ball_cooldowns[id] = MatthewLightning.BALL_REHIT_INTERVAL
		_matthew_ball_hit(e as Node2D, near, center, ball_r)


func _matthew_ball_damage(e: Node) -> void:
	var is_crit: bool = _roll_ability_crit()
	var dmg: float = _apply_ability_crit(damage_bonus * MatthewLightning.BALL_DAMAGE_RATIO
			* MatthewLightning.ball_damage_mult(get_effective_move_speed(), has_evo("matthew_e1")), is_crit)
	BalanceLogScript.tag(&"s:matthew_elektrik_topu")
	e.call("take_damage", dmg, is_crit, 0.0, true)
	if has_evo("matthew_e3"):
		heal(dmg * MatthewLightning.EVO_BALL_HEAL_RATIO, true, &"s:matthew_elektrik_topu")
	if _matthew_ball_active:
		MatthewLightning.add_ball_speed_stack(_matthew_ball_speed_stacks,
				MatthewLightning.EVO_BALL_HIT_SPEED_MAX_STACKS if has_evo("matthew_e4") else MatthewLightning.BALL_HIT_SPEED_MAX_STACKS)
		skill2_speed_multiplier = MatthewLightning.ball_speed_mult(_matthew_ball_speed_stacks.size())


func _matthew_ball_hit(en: Node2D, near: Array, center: Vector2, ball_r: float) -> void:
	_matthew_ball_damage(en)
	var to_e: Vector2 = en.global_position - center
	var out_dir: Vector2 = to_e.normalized() if to_e.length() > 0.1 else _facing_to_vector(facing)
	var dir: Vector2 = out_dir
	if velocity.length() > MatthewLightning.MOVING_SPEED:
		dir = (velocity.normalized() * 0.65 + out_dir * 0.35).normalized()
	_evo_world_fx(FxMatthewSparkRingScene, center + out_dir * ball_r, 0.0, 0.0, "mt_ball_fx", 0.05)
	_matthew_hit_sound(randf_range(0.8, 0.95), -4.0)
	if not en.has_method("apply_skill_push"):
		return
	var fling: float = MatthewLightning.BALL_FLING_DISTANCE * (0.4 if en.get("is_boss") == true else 1.0)
	var others: Array = []
	for o: Node in near:
		if o != en and _matthew_enemy_ok(o):
			others.append([(o as Node2D).global_position, _matthew_enemy_radius(o), o])
	var found: Array = MatthewLightning.first_on_path(en.global_position, dir, fling, _matthew_enemy_radius(en), others)
	en.call("apply_skill_push", dir, MatthewLightning.BALL_FLING_DISTANCE)
	if not found.is_empty():
		_matthew_ball_chain_hit(found[0] as Node2D, dir, MatthewLightning.push_travel_time(fling, float(found[1])))


func _matthew_ball_chain_hit(victim: Node2D, dir: Vector2, delay: float) -> void:
	if delay > 0.02:
		await get_tree().create_timer(delay).timeout
	if not is_inside_tree() or not is_instance_valid(victim) or victim.get("is_dead") == true:
		return
	if not _matthew_ball_cooldowns.has(victim.get_instance_id()):
		_matthew_ball_cooldowns[victim.get_instance_id()] = MatthewLightning.BALL_REHIT_INTERVAL
	_matthew_ball_damage(victim)
	if victim.has_method("apply_skill_push"):
		victim.call("apply_skill_push", dir, MatthewLightning.BALL_CHAIN_PUSH)
	_evo_world_fx(FxMatthewSparkRingScene, victim.global_position + Vector2(0.0, -8.0), 0.0, 0.0, "mt_ball_fx2", 0.05)
	_matthew_hit_sound(randf_range(0.95, 1.1), -5.0)


func _matthew_update_glow() -> void:
	MatthewLightning.apply_glow(anim, _matthew_glow_level(), MatthewLightning.ult_visual(_matthew_ult_charge) if matthew_dome_active else -1.0)


func _matthew_glow_level() -> float:
	var level: float = 0.0
	if _matthew_q_dashing:
		level = maxf(level, MatthewLightning.Q_GLOW_LEVEL)
	elif _matthew_q_glow_end_msec > 0:
		var q_left: int = _matthew_q_glow_end_msec - Time.get_ticks_msec()
		if q_left <= 0:
			_matthew_q_glow_end_msec = 0
		else:
			level = maxf(level, MatthewLightning.Q_GLOW_LEVEL * float(q_left) / float(MatthewLightning.Q_GLOW_FADE_MSEC))
	if _matthew_burst_until_msec > 0:
		var left: int = _matthew_burst_until_msec - Time.get_ticks_msec()
		if left <= 0:
			_matthew_burst_until_msec = 0
		else:
			level = maxf(level, MatthewLightning.burst_glow_level(left))
	return level


func matthew_net_state() -> Array:
	var ball: int = 0
	if _matthew_ball_active:
		ball = 2 if has_evo("matthew_ef") else 1
	var glow: int = MatthewLightning.glow_step(_matthew_glow_level())
	var ult: int = MatthewLightning.ult_step(matthew_dome_active, MatthewLightning.ult_visual(_matthew_ult_charge))
	return MatthewLightning.pack_state(ball, MatthewLightning.is_empowered(_matthew_momentum) and not is_dead and not is_downed and not is_safe_zone_frozen(), glow, ult)


func _process_matthew_speed_lines(delta: float) -> void:
	if not (is_skill2_active() and get_skill2_id() == 21):
		return
	if velocity.length() <= 20.0:
		return
	_matthew_speed_line_timer -= delta
	if _matthew_speed_line_timer <= 0.0:
		_matthew_speed_line_timer = 0.05
		_spawn_matthew_speed_line(velocity)


func _spawn_matthew_speed_line(dir: Vector2) -> void:
	_spawn_speed_line(dir, Color(1.0, 0.75, 0.15, 0.75))


func _spawn_speed_line(dir: Vector2, color: Color) -> void:
	if not FxSpeedLineScene:
		return
	var fx := FxSpeedLineScene.instantiate() as Node2D
	get_tree().current_scene.add_child(fx)
	var offset := Vector2(randf_range(-4.0, 4.0), randf_range(-6.0, 6.0))
	var spawn_pos: Vector2 = global_position + offset
	fx.global_position = spawn_pos
	fx.setup(dir, color)
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "speed_line", spawn_pos, {
			"scene_path": "res://scenes/fx_speed_line.tscn",
			"direction": dir,
			"color": color,
		})


const TALON_SLAM_STUN_DURATION := 3.0
const TALON_SLAM_RADIUS := 260.0

const TALON_DEVASA_STAT_BONUS_PERCENT := 0.30
const TALON_DEVASA_SCALE_MULT := 2.0
const TALON_DEVASA_AOE_MULT := 2.0
var _talon_devasa_health_bonus: float = 0.0
var _talon_ulti_active: bool = false


func _skill_talon_devasa() -> void:
	_talon_ulti_active = true
	anim.scale = char_base_anim_scale * TALON_DEVASA_SCALE_MULT * _pet_size_mult
	for w in owned_weapon_nodes:
		if not is_instance_valid(w):
			continue
		if "aoe_radius_multiplier" in w:
			w.aoe_radius_multiplier = TALON_DEVASA_AOE_MULT
	_talon_devasa_health_bonus = max_health * TALON_DEVASA_STAT_BONUS_PERCENT
	max_health += _talon_devasa_health_bonus
	health += _talon_devasa_health_bonus
	health_changed.emit(health, max_health)

	anim.modulate = Color(1.0, 0.4, 0.4, 1.0)

	_spawn_burst(Color(1.0, 0.2, 0.2))
	if FxTalhaRageScene:
		var devasa_fx := FxTalhaRageScene.instantiate() as Node2D
		add_child(devasa_fx)
	_broadcast_skill_scene("res://scenes/fx_talha_rage.tscn")


func _talon_iconed_weapons() -> Array:
	var iconed: Array = []
	for w in owned_weapon_nodes:
		if is_instance_valid(w) and w.has_method("set_icon_offset"):
			iconed.append(w)
	return iconed


func talon_counter_copies() -> int:
	return _talon_mirror_copies.size() if _talon_mirror_form_active and has_evo("talon_r1") else 0


func _talon_set_weapons_circular(radius: float, angle_offset: float, face_outward: bool = true) -> void:
	var iconed: Array = _talon_iconed_weapons()
	if iconed.is_empty():
		return
	var count: int = iconed.size()
	var counter: int = talon_counter_copies() if _talon_weapon_salvo_active else 0
	for i in range(count):
		var w = iconed[i]
		var slot: Dictionary = TalonFormationMath.salvo_slot(i, count, counter, angle_offset) if counter > 0 \
				else TalonFormationMath.compute_slot(i, count, radius, angle_offset)
		w.set_icon_offset(slot["offset"])
		if not face_outward:
			if "icon_faces_target" in w:
				w.icon_faces_target = true
			continue
		if "icon_faces_target" in w:
			w.icon_faces_target = false
		if w.icon_sprite:
			var mirrors: bool = "mirror_icon_when_aiming_left" in w and bool(w.mirror_icon_when_aiming_left)
			var pose: Dictionary = TalonFormationMath.compute_icon_pose(slot["angle"], deg_to_rad(float(w.sprite_forward_angle_deg)), mirrors)
			w.icon_sprite.rotation = float(pose["rotation"])
			if mirrors:
				w.icon_sprite.flip_h = pose["flip_h"]
				w._icon_flipped = pose["flip_h"]


func _talon_restore_weapon_aim() -> void:
	for w in owned_weapon_nodes:
		if is_instance_valid(w) and "icon_faces_target" in w:
			w.icon_faces_target = true


const TALON_SALVO_DURATION := TalonFormationMath.SALVO_DURATION
const TALON_SALVO_ROTATIONS := TalonFormationMath.SALVO_ROTATIONS
const TALON_SALVO_RADIUS := TalonFormationMath.SALVO_RADIUS
const TALON_SALVO_FIRE_RATE_MULT := 1.0 / (1.0 + TalonFormationMath.SALVO_FIRE_BONUS)
const EVO_TALON_SALVO_FIRE_RATE_MULT := 1.0 / (1.0 + TalonFormationMath.EVO_SALVO_FIRE_BONUS)
const TALON_SALVO_DAMAGE_PENALTY := TalonFormationMath.SALVO_DAMAGE_PENALTY
var _talon_weapon_salvo_active: bool = false
var talon_salvo_damage_penalty: float = 0.0
var _talon_salvo_elapsed: float = 0.0
var _talon_salvo_angle_offset: float = 0.0
var talon_dome_spin: bool = false


func _skill_talon_weapon_salvo() -> void:
	_talon_weapon_salvo_active = true
	talon_salvo_damage_penalty = TALON_SALVO_DAMAGE_PENALTY
	_talon_salvo_elapsed = 0.0
	_talon_salvo_angle_offset = 0.0
	_evo_talon_spin_hit_cd.clear()
	var in_dome: bool = PaladinDome.WEAPONS_ON_RIM and PaladinDome.owner_containing(get_tree(), global_position) != null
	talon_dome_spin = in_dome
	if has_evo("talon_q4"):
		skill2_speed_multiplier = 1.0 + (EVO_TALON_SALVO_MOVE_MULT - 1.0) * (TalonFormationMath.DOME_SPIN_ADVANTAGE if in_dome else 1.0)
	if has_evo("talon_qf"):
		_evo_talon_ward_fx = _play_and_broadcast_skill_fx(FxEvoTalonWardScene)
	for w in owned_weapon_nodes:
		if not is_instance_valid(w):
			continue
		if "fire_rate_multiplier" in w:
			w.fire_rate_multiplier = _talon_salvo_fire_mult()
		if "fire_in_facing_direction" in w:
			w.fire_in_facing_direction = true
		if w.has_method("cancel_melee_swing"):
			w.call("cancel_melee_swing")
		if w.has_method("reset_attack_cooldown"):
			w.call("reset_attack_cooldown")
	if not in_dome:
		_talon_set_weapons_circular(TALON_SALVO_RADIUS, 0.0)
	_play_skill_sfx("talon_salvo")


func _process_talon_weapon_salvo(delta: float) -> void:
	if not _talon_weapon_salvo_active:
		return
	_talon_salvo_elapsed += delta
	_talon_salvo_angle_offset = TalonFormationMath.advance_salvo_angle(_talon_salvo_angle_offset, delta, _talon_salvo_spin_mult())
	for w in owned_weapon_nodes:
		if not is_instance_valid(w):
			continue
		if "fire_rate_multiplier" in w:
			w.fire_rate_multiplier = _talon_salvo_fire_mult()
		if "fire_in_facing_direction" in w:
			w.fire_in_facing_direction = true
	if not talon_dome_spin:
		_talon_set_weapons_circular(TALON_SALVO_RADIUS, _talon_salvo_angle_offset)
	if has_evo("talon_q3"):
		_process_talon_spin_hits(delta)


func _talon_salvo_fire_mult() -> float:
	return TalonFormationMath.salvo_fire_mult(has_evo("talon_q1"),
			TalonFormationMath.DOME_SPIN_ADVANTAGE if talon_dome_spin else 1.0)


func is_talon_salvo() -> bool:
	return _talon_weapon_salvo_active and not is_dead


func _talon_salvo_spin_mult() -> float:
	return TalonFormationMath.EVO_SALVO_SPIN_MULT if has_evo("talon_q2") else 1.0


func _end_talon_weapon_salvo() -> void:
	_talon_weapon_salvo_active = false
	talon_dome_spin = false
	talon_salvo_damage_penalty = 0.0
	if has_evo("talon_q4"):
		skill2_speed_multiplier = 1.0
	if _evo_talon_ward_fx != null and is_instance_valid(_evo_talon_ward_fx):
		_stop_and_broadcast_skill_fx(_evo_talon_ward_fx)
	_evo_talon_ward_fx = null
	for w in owned_weapon_nodes:
		if not is_instance_valid(w):
			continue
		if "fire_rate_multiplier" in w:
			w.fire_rate_multiplier = 1.0
		if "fire_in_facing_direction" in w:
			w.fire_in_facing_direction = false
	_talon_restore_weapon_aim()
	_reposition_weapon_icons()


const TALON_DASH_DISTANCE := 128.0
const TALON_DASH_TIME := TalonFormationMath.DASH_TIME
const TALON_DASH_HIT_WIDTH := 48.0
const TALON_DASH_BURST_SHOTS := 3
const TALON_DASH_BURST_GAP := 0.07
const TALON_DASH_DAMAGE_MULT := 0.6
const TALON_DASH_SHIELD_REFILL_PERCENT := 0.05
var _talon_dashing: bool = false


func _skill_talon_dash() -> void:
	var input_dir: Vector2 = _in_move()
	var raw_dir: Vector2 = input_dir if input_dir.length() > 0.1 else _facing_to_vector(facing)
	var snapped_angle: float = round(raw_dir.angle() / (PI / 4.0)) * (PI / 4.0)
	var dash_dir: Vector2 = Vector2(cos(snapped_angle), sin(snapped_angle))
	var start_pos: Vector2 = global_position
	var end_pos: Vector2 = IslandSafety.safe_dash_end(start_pos, start_pos + dash_dir * TALON_DASH_DISTANCE)
	var path_length: float = maxf(1.0, start_pos.distance_to(end_pos))

	var total_damage: float = 0.0
	for w: Node in owned_weapon_nodes:
		if is_instance_valid(w) and "damage" in w:
			total_damage += float(w.get("damage"))
	if total_damage <= 0.0:
		total_damage = 10.0
	var hit_damage: float = total_damage * TALON_DASH_DAMAGE_MULT

	var pending: Array = []
	var hit_width: float = TALON_DASH_HIT_WIDTH * (EVO_TALON_E_AREA_MULT if has_evo("talon_e4") else 1.0)
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.get("is_dead") == true or not (e is Node2D):
			continue
		var epos: Vector2 = (e as Node2D).global_position
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(epos, start_pos, end_pos)
		if epos.distance_to(closest) <= hit_width:
			pending.append([e, clampf((closest - start_pos).length() / path_length, 0.0, 1.0)])

	_talon_dashing = true
	_talon_dash_pose_dir = CharAnim.dir_from_vector(dash_dir)
	_play_dash_pose(_talon_dash_pose_dir)
	if has_evo("talon_e3"):
		_evo_talon_absorb_until_msec = Time.get_ticks_msec() + int((TalonFormationMath.DASH_TIME + EVO_TALON_E_ABSORB_TIME) * 1000.0)
		_damage_flash_timer = maxf(_damage_flash_timer, TalonFormationMath.DASH_TIME + EVO_TALON_E_ABSORB_TIME)
	if has_evo("talon_ef"):
		_evo_talon_ghost_dash = true
		anim.modulate.a = EVO_TALON_GHOST_ALPHA
	_play_and_broadcast_skill_fx(FxTalonDashScene)
	_play_skill_sfx("talon_dash")
	var dash_tween := create_tween()
	dash_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	dash_tween.set_trans(Tween.TRANS_QUART)
	dash_tween.set_ease(Tween.EASE_OUT)
	dash_tween.tween_method(func(f: float) -> void:
		if not is_instance_valid(self):
			return
		global_position = start_pos.lerp(end_pos, f)
		_talon_dash_apply_hits(pending, f, hit_damage)
	, 0.0, 1.0, TALON_DASH_TIME)
	await dash_tween.finished
	_talon_dashing = false
	if _evo_talon_ghost_dash:
		_evo_talon_ghost_dash = false
		if is_instance_valid(anim):
			anim.modulate.a = 1.0
	if not is_instance_valid(self) or is_dead:
		return
	_talon_dash_apply_hits(pending, 1.01, hit_damage)
	for w: Node in owned_weapon_nodes:
		if is_instance_valid(w) and w.has_method("fire_burst"):
			w.call("fire_burst", TALON_DASH_BURST_SHOTS, TALON_DASH_BURST_GAP)


func _talon_dash_apply_hits(pending: Array, path_fraction: float, hit_damage: float) -> void:
	var i: int = pending.size() - 1
	while i >= 0:
		if float(pending[i][1]) <= path_fraction:
			var e: Variant = pending[i][0]
			pending.remove_at(i)
			if is_instance_valid(e) and e.get("is_dead") != true and e.has_method("take_damage") and is_inside_tree():
				var is_crit: bool = _roll_ability_crit()
				BalanceLogScript.tag(&"s:talon_dash")
				e.call("take_damage", _apply_ability_crit(hit_damage, is_crit), is_crit, 0.0, true)
				if has_evo("talon_e1") and item_shield_max > 0.0:
					heal_shield((item_shield_max - item_shield_hp) * TALON_DASH_SHIELD_REFILL_PERCENT, true, true, &"s:talon_dash")
				if has_evo("talon_e4") and e.has_method("apply_stun"):
					BalanceLogScript.on_cc("s:talon_dash", "stun", e, EVO_TALON_E_STUN_TIME)
					e.call("apply_stun", EVO_TALON_E_STUN_TIME)
		i -= 1


const TALON_MIRROR_RADIUS := TalonFormationMath.MIRROR_RADIUS
const TALON_MIRROR_DMG_PENALTY_PER_COPY := 0.04
var _talon_mirror_form_active: bool = false
var _talon_mirror_copies: Array = []
var _talon_blood_kills: int = 0
var _talon_blood_added: float = 0.0


func _skill_talon_mirror_form() -> void:
	_talon_mirror_form_active = true
	_talon_blood_kills = 0
	_talon_blood_added = 0.0
	_talon_mirror_copies.clear()
	var originals: Array = owned_weapon_nodes.duplicate()
	for w in originals:
		if not is_instance_valid(w):
			continue
		var key: String = w.get_meta("shop_key", "")
		if key == "":
			continue
		var copy: Node = _spawn_weapon_node(key, 1, owned_weapon_nodes.size(), w)
		if copy != null:
			_talon_mirror_copies.append(copy)
	if has_evo("talon_r1"):
		if _talon_weapon_salvo_active and skill_state == "active":
			_skill_cooldown = EVO_TALON_Q_READY_GAP
		else:
			_evo_reset_cooldown("skill")
	_talon_recompute_damage_bonus()
	_talon_set_weapons_circular(TALON_MIRROR_RADIUS, 0.0, _talon_weapon_salvo_active)
	_talon_form_apply_scale(true)
	_play_and_broadcast_skill_fx(FxTalonFormScene)
	_play_skill_sfx("talon_mirror")


func _process_talon_mirror_form(_delta: float) -> void:
	if not _talon_mirror_form_active:
		return
	for w in owned_weapon_nodes:
		if is_instance_valid(w) and "form_scale_mult" in w:
			w.form_scale_mult = TalonFormationMath.FORM_SCALE_MULT
	if _talon_weapon_salvo_active:
		return
	_talon_set_weapons_circular(TALON_MIRROR_RADIUS, 0.0, false)


func _talon_shatter_copies() -> void:
	if is_dead or is_downed or in_limbo or is_indoors or is_in_merchant_zone or not is_inside_tree():
		return
	var shards: Array = []
	var taken: Array = []
	for w in _talon_mirror_copies:
		if not is_instance_valid(w):
			continue
		var icon: Node2D = w.get("icon_sprite") as Node2D
		if icon == null:
			continue
		var from: Vector2 = icon.global_position
		var to: Vector2 = _talon_shard_target(from, taken)
		taken.append(to)
		shards.append([str(w.get_meta("shop_key", "")), from, to, icon.global_rotation, absf(icon.global_scale.y), bool(icon.get("flip_h"))])
	if shards.is_empty():
		return
	FxTalonShatterScript.spawn(get_tree(), shards, _talon_shard_land)
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "talon_shatter", global_position, {"s": shards})


func _talon_shard_target(from: Vector2, taken: Array) -> Vector2:
	var best: Vector2 = Vector2.INF
	var best_d: float = INF
	for e in Enemy.get_enemies_near(get_tree(), global_position, EVO_TALON_SHARD_RANGE):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		var p: Vector2 = (e as Node2D).global_position
		var d: float = from.distance_squared_to(p)
		for t: Vector2 in taken:
			if t.distance_squared_to(p) < EVO_TALON_SHARD_RADIUS * EVO_TALON_SHARD_RADIUS:
				d += EVO_TALON_SHARD_RANGE * EVO_TALON_SHARD_RANGE * 4.0
		if d < best_d:
			best_d = d
			best = p
	if best == Vector2.INF:
		best = from + (from - global_position).normalized() * EVO_TALON_SHARD_FREE_DISTANCE
	var steps: int = maxi(1, ceili(from.distance_to(best) / 12.0))
	var open: Vector2 = from
	for i in range(1, steps + 1):
		var q: Vector2 = from.lerp(best, float(i) / float(steps))
		if GameManager.is_position_blocked_by_forest(q):
			break
		open = q
	return open


func _talon_shard_land(pos: Vector2) -> void:
	if not is_inside_tree():
		return
	for e in Enemy.get_enemies_near(get_tree(), pos, EVO_TALON_SHARD_RADIUS):
		if not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("take_damage"):
			continue
		var is_crit: bool = _roll_ability_crit()
		BalanceLogScript.tag(&"s:talon_ayna")
		e.take_damage(_apply_ability_crit(damage_bonus * EVO_TALON_SHARD_DAMAGE_RATIO, is_crit), is_crit, 0.0, true)


func _talon_blood_on_kill() -> void:
	if not _talon_mirror_form_active or is_dead or is_downed or skill3_state != "active" or not has_evo("talon_rf"):
		return
	if _talon_blood_added >= EVO_TALON_BLOOD_MAX_ADDED:
		return
	_talon_blood_kills += 1
	if _talon_blood_kills < EVO_TALON_BLOOD_KILLS:
		return
	_talon_blood_kills = 0
	_talon_blood_added += EVO_TALON_BLOOD_ADD
	skill3_timer += EVO_TALON_BLOOD_ADD
	_skill3_duration += EVO_TALON_BLOOD_ADD
	_spawn_floating_text("+" + tr("%d sn") % int(EVO_TALON_BLOOD_ADD), EVO_TALON_BLOOD_TEXT)


func _end_talon_mirror_form() -> void:
	if _talon_mirror_form_active and has_evo("talon_r2"):
		_talon_shatter_copies()
	_talon_mirror_form_active = false
	for w in _talon_mirror_copies:
		var idx: int = owned_weapon_nodes.find(w)
		if idx >= 0:
			owned_weapon_nodes.remove_at(idx)
		if is_instance_valid(w):
			w.queue_free()
	_talon_mirror_copies.clear()
	_talon_recompute_damage_bonus()
	_talon_restore_weapon_aim()
	_reposition_weapon_icons()
	_talon_form_apply_scale(false)
	modulate = Color(1, 1, 1, 1)
var _talon_form_orig_scale: Vector2 = Vector2.ZERO


func _talon_form_apply_scale(on: bool) -> void:
	if on:
		if _talon_form_orig_scale == Vector2.ZERO:
			_talon_form_orig_scale = char_base_anim_scale
		char_base_anim_scale = _talon_form_orig_scale * TalonFormationMath.FORM_SCALE_MULT
		if is_instance_valid(anim):
			anim.scale = char_base_anim_scale * _pet_size_mult
	else:
		if _talon_form_orig_scale != Vector2.ZERO:
			char_base_anim_scale = _talon_form_orig_scale
			_talon_form_orig_scale = Vector2.ZERO
			if is_instance_valid(anim):
				anim.scale = char_base_anim_scale * _pet_size_mult
		for w in owned_weapon_nodes:
			if is_instance_valid(w) and "form_scale_mult" in w:
				w.form_scale_mult = 1.0


func _skill_berserk() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if global_position.distance_to(e.global_position) <= TALON_SLAM_RADIUS:
			if e.has_method("apply_stun"):
				e.apply_stun(TALON_SLAM_STUN_DURATION)
	_spawn_burst(Color(1.0, 0.55, 0.15))

	if FxTalhaRageScene:
		var fx := FxTalhaRageScene.instantiate() as Node2D
		add_child(fx)
	_broadcast_skill_scene("res://scenes/fx_talha_rage.tscn")


func _skill_shield_dome() -> void:
	_matthew_ult_charge = 0.0
	_matthew_ult_time = 0.0
	_matthew_ult_last_pos = global_position
	matthew_dome_active = true
	_toggle_mark_opened("skill3")
	_matthew_update_glow()
	_matthew_sync_ult_sparks()
	_play_and_broadcast_skill_fx(FxMatthewShieldCastScene, {"position": MatthewLightning.HEAD_TOP})


func _pop_matthew_dome(exploded: bool, from_skill_end: bool = false) -> void:
	matthew_dome_active = false
	if exploded:
		_matthew_dome_explosion()
		_matthew_start_daze()
		if not from_skill_end and get_skill3_id() == MatthewLightning.R_SKILL_ID:
			_cancel_active_skill3_early()
	_matthew_ult_charge = 0.0
	_matthew_ult_time = 0.0
	_matthew_update_glow()
	_matthew_sync_ult_sparks()


func _matthew_burst_stun(targets: Array) -> void:
	for t: Variant in targets:
		if is_instance_valid(t) and (t as Node).get("is_dead") != true and (t as Node).has_method("apply_stun"):
			(t as Node).call("apply_stun", MatthewLightning.BURST_STUN_TIME)


func _matthew_start_daze() -> void:
	if is_dead or is_downed:
		return
	_matthew_daze_left = MatthewLightning.SELF_DAZE_TIME
	velocity = Vector2.ZERO
	_play_and_broadcast_skill_fx(FxStunStarsScene, {"_active_timer": MatthewLightning.SELF_DAZE_TIME, "position": MatthewLightning.DAZE_STARS_POS, "scale": MatthewLightning.DAZE_STARS_SCALE})


func is_matthew_dazed() -> bool:
	return _matthew_daze_left > 0.0


func _play_matthew_daze_anim() -> bool:
	if _matthew_daze_left <= 0.0 or _matthew_ball_active or not is_instance_valid(anim) or anim.sprite_frames == null:
		return false
	var clip: String = CharAnim.pick(anim.sprite_frames, ["hurt_" + facing])
	if clip == "":
		return false
	if String(anim.animation) != clip:
		anim.play(clip)
		anim.frame = 0
	anim.speed_scale = MatthewLightning.DAZE_ANIM_SPEED
	return true


func _matthew_sync_ult_sparks() -> void:
	var on: bool = matthew_dome_active and not is_dead
	if not on and not is_instance_valid(_matthew_ult_sparks):
		return
	if not is_instance_valid(_matthew_ult_sparks):
		_matthew_ult_sparks = Node2D.new()
		_matthew_ult_sparks.set_script(MatthewUltSparksScript)
		add_child(_matthew_ult_sparks)
	_matthew_ult_sparks.set("active", on)
	if on:
		_matthew_ult_sparks.set("power", MatthewLightning.ult_visual(_matthew_ult_charge))


func _matthew_dome_explosion() -> void:
	var is_crit: bool = _roll_ability_crit()
	var dmg: float = MatthewLightning.burst_damage(damage_bonus, _apply_ability_crit(1.0, is_crit), _matthew_ult_charge)
	_matthew_ult_charge = 0.0
	var body: Vector2 = _matthew_body_center()
	var struck: Array = []
	for e in EnemyQueryScript.candidates(get_tree(), global_position, MatthewLightning.BURST_RADIUS):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		var d: float = global_position.distance_to(e.global_position)
		if d > MatthewLightning.BURST_RADIUS:
			continue
		if e.has_method("take_damage"):
			BalanceLogScript.tag(&"s:matthew_kubbe")
			e.take_damage(dmg, is_crit, 0.0, true)
		struck.append([d, e])
		if d > 0.1:
			var dir: Vector2 = (e.global_position - global_position).normalized()
			if e.has_method("apply_knockback_force"):
				e.apply_knockback_force(dir, MatthewLightning.BURST_KNOCKBACK)
			else:
				e.global_position += dir * MatthewLightning.BURST_KNOCKBACK
	_evo_world_fx(FxMatthewNovaScene, body)
	var to_stun: Array = []
	for s: Array in struck:
		to_stun.append(s[1])
	get_tree().create_timer(MatthewLightning.BURST_STUN_DELAY).timeout.connect(_matthew_burst_stun.bind(to_stun))
	struck.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for i in range(mini(struck.size(), MatthewLightning.BURST_MAX_BOLTS)):
		var t_v: Variant = struck[i][1]
		if not is_instance_valid(t_v):
			continue
		var t: Node2D = t_v as Node2D
		var target_pos: Vector2 = t.global_position + Vector2(0.0, -8.0)
		var from: Vector2 = body + (target_pos - body).limit_length(5.0)
		var span: Vector2 = target_pos - from
		if span.length() < 12.0:
			continue
		_evo_world_fx(FxMatthewBoltScene, from, span.length(), span.angle())
	_matthew_burst_until_msec = Time.get_ticks_msec() + int(MatthewLightning.BURST_GLOW_TIME * 1000.0)
	_matthew_update_glow()


func _broadcast_skill_scene(scene_path: String) -> void:
	if not NetworkManager.net_active(self):
		return
	NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "skill_scene", global_position, {
		"scene_path": scene_path,
		"position": Vector2.ZERO
	})


func _play_local_fx(scene: PackedScene, props: Dictionary = {}) -> void:
	if not scene:
		return
	var fx: Node = scene.instantiate()
	for key in props:
		fx.set(key, props[key])
	add_child(fx)


func _play_and_broadcast_skill_fx(scene: PackedScene, props: Dictionary = {}) -> Node:
	if not scene:
		return null
	var fx: Node = scene.instantiate()
	for key in props:
		fx.set(key, props[key])
	add_child(fx)
	if NetworkManager.net_active(self) and not scene.resource_path.is_empty():
		var fx_local_position: Vector2 = Vector2.ZERO
		if fx is Node2D:
			fx_local_position = (fx as Node2D).position
		var data: Dictionary = {
			"scene_path": scene.resource_path,
			"position": fx_local_position
		}
		if not props.is_empty():
			data["props"] = props
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "skill_scene", global_position, data)
	return fx


func _stop_and_broadcast_skill_fx(fx: Node) -> void:
	if fx == null or not is_instance_valid(fx):
		return
	if fx.has_method("stop"):
		fx.call("stop")
	if NetworkManager.net_active(self) and not fx.scene_file_path.is_empty():
		NetworkManager.broadcast_player_fx_stop.rpc(multiplayer.get_unique_id(), fx.scene_file_path)


func _spawn_burst(color: Color) -> void:
	var p := CPUParticles2D.new()
	get_tree().current_scene.add_child(p)
	p.global_position = global_position
	p.amount = 28
	p.lifetime = 0.7
	p.one_shot = true
	p.emitting = true
	p.explosiveness = 0.9
	p.direction = Vector2.UP
	p.spread = 180.0
	p.initial_velocity_min = 70.0
	p.initial_velocity_max = 170.0
	p.gravity = Vector2(0, 40)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 5.0
	p.color = color
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "skill_burst", global_position, {
			"radius": 100.0,
			"color": color
		})

	_spawn_ring(color)
	_spawn_ring(color.lightened(0.3))


func _spawn_ring(color: Color) -> void:
	var ring := Node2D.new()
	ring.set_script(load("res://scripts/fx_ring.gd"))
	get_tree().current_scene.add_child(ring)
	ring.global_position = global_position
	ring.color = color
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "skill_ring", global_position, {
			"radius": 120.0,
			"color": color
		})


func _spawn_floating_text(text: String, color: Color, big: bool = false, y_offset: float = -30.0) -> void:
	var ft = FloatingText.instantiate()
	get_tree().current_scene.add_child(ft)
	ft.follow_target = self
	ft.follow_offset = Vector2(0, y_offset)
	ft.global_position = global_position + Vector2(0, y_offset)
	ft.setup(text, color, big)


const VAMPIR_SKILL_COST_PERCENT := 0.04
const VAMPIR_LIFESTEAL_RATIO := 0.01
const VAMPIR_HEALTH_PER_ATTACK_POWER := 1.0
const VAMPIR_Q_TARGET_COUNT := 4
const VAMPIR_Q_RADIUS := 320.0
const VAMPIR_Q_DAMAGE_RATIO := 2.2
const VAMPIR_Q_MAX_HEALTH_GAIN := 1.0
const VAMPIR_BAT_SPEED_MULT := 1.3
const EVO_VAMPIR_BAT_FAST_SPEED_MULT := 1.6
const EVO_VAMPIR_BAT_DAMAGE_TAKEN_MULT := 0.3
const EVO_VAMPIR_Q_HEAL_RATIO := 0.03
const EVO_VAMPIR_Q_SHIELD_RATIO := 0.06
const EVO_VAMPIR_Q_EXTRA_TARGETS := 2
const EVO_VAMPIR_Q_FINAL_EXTRA_TARGETS := 1
const EVO_VAMPIR_BAT_KNOCK_DISTANCE := 95.0
const EVO_VAMPIR_R_EXTRA_BATS := 4
const EVO_VAMPIR_R_SPEED_MULT := 1.4
const EVO_VAMPIR_R_BURST_RATIO := 0.1
const EVO_VAMPIR_R_BURST_RADIUS := 55.0
const VAMPIR_BAT_CONTACT_DAMAGE_RATIO := 1.4
const VAMPIR_BAT_CONTACT_INTERVAL := 0.6
const VAMPIR_BAT_CONTACT_REACH := 38.0
const VAMPIR_R_DAMAGE_RATIO := 0.5
const VAMPIR_R_FINAL_DAMAGE_RATIO := 1.5
const VAMPIR_R_HEAL_RATIO := 0.02
const VAMPIR_R_FINAL_HEAL_RATIO := 0.04
const VAMPIR_R_ENDING_WARN := 2.0
const VAMPIR_R_OPEN_PUSH_RADIUS := 75.0
const VAMPIR_R_OPEN_PUSH := 45.0
const VAMPIR_R_FINAL_PUSH_RADIUS := 95.0
const VAMPIR_R_FINAL_PUSH := 60.0
const VAMPIR_R_RADIUS := 260.0
const VAMPIR_R_BASE_BAT_SPEED := 152.0
const VAMPIR_HEAL_TEXT_INTERVAL := 0.5

var _vampir_bat_form_active: bool = false
var _vampir_bats_active: bool = false
var _vampir_pull: float = 0.0
var _vampir_swarm: Node2D = null
var _vampir_contact_cooldowns: Dictionary = {}
var _vampir_ap_health_applied: float = 0.0
var _vampir_heal_display_accum: float = 0.0
var _vampir_heal_text_timer: float = 0.0
var _vampir_weapon_rest_offsets: Dictionary = {}


func _is_vampir() -> bool:
	return GameManager.selected_char_id == VampirMath.CHAR_ID


func is_ghost_now() -> bool:
	return _vampir_bat_form_active or _elara_evasion_timer > 0.0 or _hadime_q_active or _shaman_golem_jumping or _korsan_airborne or _matthew_ball_active \
		or has_passive("ninjanin_el_kitabi") or _ghost_cover_timer > 0.0 \
		or assasin_passes_bodies() or _assasin_vanish_timer > 0.0


func vampir_can_target(e: Node) -> bool:
	return VisionFogScript.can_target(e)


func _vampir_skill_health_cost(percent: float) -> float:
	return max_health * percent * maxf(0.0, 1.0 - item_skill_shield_cost_reduction)


func _vampir_try_pay_health(cost: float, show_text: bool) -> bool:
	if cost <= 0.0:
		return true
	if health <= cost:
		_spawn_floating_text("CAN YETERSİZ", Color(1.0, 0.35, 0.35))
		return false
	health -= cost
	health_changed.emit(health, max_health)
	if show_text:
		_spawn_floating_text("-%d" % int(round(cost)), Color(0.85, 0.15, 0.2))
	return true


func _vampir_add_heal(amount: float, src: StringName = &"s:vampir_pasif") -> void:
	if is_dead or is_downed or amount <= 0.0 or health >= max_health:
		return
	var before: float = health
	health = minf(max_health, health + amount)
	health_changed.emit(health, max_health)
	BalanceLogScript.on_gain(String(src), health - before, 0.0)
	_vampir_heal_display_accum += health - before


func on_dealer_hit(amount: float, is_area: bool = false) -> void:
	on_damage_dealt(amount, is_area)
	if amount > 0.0 and skill2_state == "cooldown" and has_evo("elara_e3"):
		var now_ms: int = Time.get_ticks_msec()
		if now_ms - _elara_q_refund_last_msec >= CD_REFUND_MIN_GAP_MSEC:
			_elara_q_refund_last_msec = now_ms
			skill2_timer *= 1.0 - EVO_ELARA_E_CD_PER_HIT
	if not _is_vampir():
		return
	var scale_mult: float = GameManager.LIFESTEAL_EFFECTIVENESS if is_area else 1.0
	_vampir_add_heal(amount * VAMPIR_LIFESTEAL_RATIO * scale_mult)


func _sync_vampir_attack_power_health() -> void:
	var want: float = floorf(damage_bonus * VAMPIR_HEALTH_PER_ATTACK_POWER)
	var delta: float = want - _vampir_ap_health_applied
	if absf(delta) < 0.5:
		return
	_vampir_ap_health_applied = want
	max_health = maxf(1.0, max_health + delta)
	if delta > 0.0:
		health += delta
	health = clampf(health, 0.0, max_health)
	health_changed.emit(health, max_health)


func _process_vampir(delta: float) -> void:
	if not _is_vampir():
		return
	if is_dead or is_downed:
		if _vampir_bat_form_active:
			_end_vampir_bat_form()
			skill2_state = "cooldown"
			skill2_timer = _skill2_cooldown
		if _vampir_bats_active:
			_vampir_end_ulti()
	elif _vampir_bats_active and (is_in_merchant_zone or is_indoors or HouseSiege.sheltered(self)):
		_vampir_end_ulti()
	_process_vampir_weapon_pull(delta)
	if is_dead:
		return
	_sync_vampir_attack_power_health()
	if _vampir_bat_form_active:
		_vampir_process_contact(delta)
	if _vampir_bats_active:
		_vampir_process_bats(delta)
	_vampir_heal_text_timer -= delta
	if _vampir_heal_text_timer <= 0.0:
		_vampir_heal_text_timer = VAMPIR_HEAL_TEXT_INTERVAL
		if _vampir_heal_display_accum >= 1.0:
			var shown: int = int(_vampir_heal_display_accum)
			_vampir_heal_display_accum -= float(shown)
			_spawn_floating_text("+%d" % shown, Color(0.4, 0.9, 0.45), true)


func _vampir_q_targets() -> Array:
	var cands: Array = []
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if not VisionFogScript.can_target(e):
			continue
		var d: float = global_position.distance_to(e.global_position)
		if d <= VAMPIR_Q_RADIUS:
			cands.append([d, e])
	cands.sort_custom(func(a, b): return a[0] < b[0])
	var out: Array = []
	var target_count: int = VAMPIR_Q_TARGET_COUNT
	if has_evo("vampir_q1"):
		target_count += EVO_VAMPIR_Q_EXTRA_TARGETS
	if has_evo("vampir_qf"):
		target_count += EVO_VAMPIR_Q_FINAL_EXTRA_TARGETS
	for i in range(mini(cands.size(), target_count)):
		out.append(cands[i][1])
	return out


func is_vampir_draining() -> bool:
	return _cast_root_left > 0.0 and is_instance_valid(anim) and VampirMath.is_drain_anim(String(anim.animation))


func _skill_vampir_blood_drain() -> void:
	var points := PackedVector2Array()
	var ids := PackedInt32Array()
	var targets: Array = _vampir_q_targets()
	var total_dealt: float = 0.0
	var mid: Vector2 = Vector2.ZERO
	for t in targets:
		points.append(EnemyAimScript.point(t))
		mid += t.global_position
		ids.append(int(t.get_meta("network_enemy_id", 0)))
		var is_crit: bool = _roll_ability_crit()
		var dmg: float = _apply_ability_crit(damage_bonus * VAMPIR_Q_DAMAGE_RATIO, is_crit)
		if t.has_method("take_damage"):
			BalanceLogScript.tag(&"s:vampir_kan_emme")
			t.take_damage(dmg, is_crit, 0.0, true)
			total_dealt += dmg
	if points.is_empty():
		return
	var face: String = ""
	if not _vampir_bat_form_active:
		_begin_cast_root(VampirMath.DRAIN_TIME, mid / float(points.size()) - global_position, VampirMath.DRAIN_PREFIX)
		face = facing
	max_health += VAMPIR_Q_MAX_HEALTH_GAIN
	health = minf(max_health, health + VAMPIR_Q_MAX_HEALTH_GAIN)
	health_changed.emit(health, max_health)
	var gain_text: String = Loc.t("+%d Maks. Can") % int(VAMPIR_Q_MAX_HEALTH_GAIN)
	_spawn_floating_text(gain_text, Color(0.95, 0.25, 0.35), true, -62.0)
	if has_evo("vampir_q3"):
		_vampir_add_heal(total_dealt * EVO_VAMPIR_Q_HEAL_RATIO, &"s:vampir_kan_emme")
	if has_evo("vampir_q4") and item_shield_max > 0.0:
		heal_shield(total_dealt * EVO_VAMPIR_Q_SHIELD_RATIO, true, true, &"s:vampir_kan_emme")
	VampirMath.spawn_fx(get_tree().current_scene, "drain", global_position, {"points": points, "targets": targets, "face": face, "sink": self})
	_vampir_broadcast_fx("drain", global_position, points, gain_text, ids, face)
	if has_evo("vampir_q4"):
		_play_and_broadcast_skill_fx(FxEvoBloodShieldScene)
	_play_skill_sfx("vampir_drain")


func _skill_vampir_bat_form() -> void:
	_vampir_bat_form_active = true
	_toggle_mark_opened("skill2")
	skill2_speed_multiplier = EVO_VAMPIR_BAT_FAST_SPEED_MULT if has_evo("vampir_e2") else VAMPIR_BAT_SPEED_MULT
	_vampir_contact_cooldowns.clear()
	if _vampir_weapons_absorbed():
		_vampir_capture_weapon_offsets()
		_vampir_set_weapons_processing(false)
	_vampir_puff(true)
	_play_skill_sfx("vampir_bat_form")


func _vampir_weapons_absorbed() -> bool:
	return (_vampir_bat_form_active and not has_evo("vampir_ef")) or _shaman_golem_active or _golem_unform_left > 0.0 or _matthew_ball_active


func dome_rim_blocked() -> bool:
	return is_dead or is_downed or _vampir_weapons_absorbed()


func _end_vampir_bat_form() -> void:
	_vampir_bat_form_active = false
	skill2_speed_multiplier = 1.0
	_vampir_contact_cooldowns.clear()
	if is_instance_valid(anim):
		anim.scale = char_base_anim_scale * _pet_size_mult
	_vampir_puff(false)


func _vampir_cancel_bat_form() -> void:
	if not _vampir_bat_form_active or skill2_state != "active":
		return
	_end_skill2_effects()
	skill2_state = "cooldown"
	skill2_timer = _skill2_cooldown
	skill2_total_elapsed = _skill2_duration


func _vampir_puff(entering: bool) -> void:
	var fx_kind: String = "bat_in" if entering else "bat_out"
	var pos: Vector2 = global_position + VampirMath.BODY_CENTER
	VampirMath.spawn_fx(get_tree().current_scene, fx_kind, pos, {"follow": self})
	_vampir_broadcast_fx(fx_kind, pos)


func _vampir_hit_fx(pos: Vector2) -> void:
	VampirMath.spawn_fx(get_tree().current_scene, "hit", pos)
	if not NetworkManager.should_throttle("vampir_hit", 0.06):
		_vampir_broadcast_fx("hit", pos)


func _vampir_broadcast_fx(kind: String, pos: Vector2, points: PackedVector2Array = PackedVector2Array(), text: String = "", ids: PackedInt32Array = PackedInt32Array(), face: String = "") -> void:
	if not NetworkManager.net_active(self):
		return
	NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "vampir_fx", pos, {
		"kind": kind,
		"points": points,
		"text": text,
		"ids": ids,
		"face": face,
	})


func _vampir_process_contact(delta: float) -> void:
	for id in _vampir_contact_cooldowns.keys():
		_vampir_contact_cooldowns[id] -= delta
		if _vampir_contact_cooldowns[id] <= 0.0:
			_vampir_contact_cooldowns.erase(id)
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		var reach: float = (float(e._body_radius) if "_body_radius" in e else 20.0) + VAMPIR_BAT_CONTACT_REACH
		if global_position.distance_squared_to(e.global_position) > reach * reach:
			continue
		if not VisionFogScript.can_target(e):
			continue
		var id: int = e.get_instance_id()
		if _vampir_contact_cooldowns.has(id):
			continue
		_vampir_contact_cooldowns[id] = VAMPIR_BAT_CONTACT_INTERVAL
		var is_crit: bool = _roll_ability_crit()
		var dmg: float = _apply_ability_crit(damage_bonus * VAMPIR_BAT_CONTACT_DAMAGE_RATIO, is_crit)
		if e.has_method("take_damage"):
			BalanceLogScript.tag(&"s:vampir_yarasa_temas")
			e.take_damage(dmg, is_crit, 0.0, true)
		_vampir_hit_fx(e.global_position)
		if has_evo("vampir_e4") and e.has_method("apply_skill_push"):
			var to_e: Vector2 = e.global_position - global_position
			var push_dir: Vector2 = to_e.normalized() if to_e.length() > 0.1 else Vector2.UP
			if velocity.length() > 20.0:
				var side: Vector2 = velocity.normalized().orthogonal()
				push_dir = (side if side.dot(to_e) >= 0.0 else -side) * 0.8 + velocity.normalized() * 0.35
			e.apply_skill_push(push_dir.normalized(), EVO_VAMPIR_BAT_KNOCK_DISTANCE)
			_evo_world_fx(FxEvoBatSwoopScene, e.global_position, 0.0, push_dir.angle())


func _vampir_iconed_weapons() -> Array:
	var out: Array = []
	for w in owned_weapon_nodes:
		if is_instance_valid(w) and w.has_method("set_icon_offset") and "icon_sprite" in w and w.icon_sprite != null:
			out.append(w)
	return out


func _vampir_set_weapons_processing(enabled: bool) -> void:
	var mode: ProcessMode = Node.PROCESS_MODE_INHERIT if enabled else Node.PROCESS_MODE_DISABLED
	for w in owned_weapon_nodes:
		if not is_instance_valid(w):
			continue
		w.process_mode = mode
		if not enabled and w.get("continuous_beam") == true and w.has_method("_end_beam"):
			w._end_beam()


func _vampir_capture_weapon_offsets() -> void:
	_vampir_weapon_rest_offsets.clear()
	var inv_scale: float = 1.0 / maxf(scale.x, 0.001)
	for w in _vampir_iconed_weapons():
		_vampir_weapon_rest_offsets[w.get_instance_id()] = (w.global_position - global_position) * inv_scale


func _vampir_slot_for(_w: Node, index: int) -> Vector2:
	return WEAPON_ICON_SLOTS[mini(index, WEAPON_ICON_SLOTS.size() - 1)]


func _process_vampir_weapon_pull(delta: float) -> void:
	var prev: float = _vampir_pull
	_vampir_pull = VampirMath.step_pull(_vampir_pull, _vampir_weapons_absorbed(), delta)
	if _vampir_pull <= 0.0:
		if prev > 0.0:
			_vampir_set_weapons_processing(true)
			for w in owned_weapon_nodes:
				if not is_instance_valid(w):
					continue
				w.modulate.a = 1.0
				if w.get("shadow_sprite") != null:
					w.shadow_sprite.modulate.a = 0.4
				if "_floaty_global_pos" in w:
					w._floaty_global_pos = Vector2.ZERO
			_reposition_weapon_icons()
			_vampir_weapon_rest_offsets.clear()
		return
	var alpha: float = VampirMath.icon_alpha(_vampir_pull)
	var iconed: Array = _vampir_iconed_weapons()
	for i in range(iconed.size()):
		var w: Node2D = iconed[i]
		var back: Variant = w.get("_wf_back")
		if is_instance_valid(back) and back is CanvasItem:
			(back as CanvasItem).visible = false
		w.global_position = global_position + VampirMath.icon_offset(_vampir_slot_for(w, i), _vampir_pull) * scale
		w.modulate.a = alpha
		var sh: Variant = w.get("shadow_sprite")
		if sh != null and is_instance_valid(sh):
			sh.modulate.a = 0.4 * alpha
			if w.has_method("_update_icon_shadow"):
				w._update_icon_shadow()


func _vampir_start_bats() -> void:
	_vampir_bats_active = true
	_toggle_mark_opened("skill3")
	_play_skill_sfx("vampir_bats")
	if not _vampir_bat_form_active:
		_begin_cast_root(VampirMath.ULT_CAST_TIME, Vector2.ZERO, "pickup_")
	_vampir_ulti_fx("r_open", global_position)
	_vampir_push_around(VAMPIR_R_OPEN_PUSH_RADIUS, VAMPIR_R_OPEN_PUSH)
	if is_instance_valid(_vampir_swarm):
		_vampir_swarm.queue_free()
	var swarm := Node2D.new()
	swarm.set_script(VampirBatSwarmScript)
	swarm.set("authoritative", true)
	swarm.set("caster", self)
	swarm.set("launch_radius", VAMPIR_R_RADIUS)
	swarm.set("bat_count", _vampir_bat_count())
	swarm.set("bat_cap", VampirMath.BAT_CAP + _vampir_bat_count() - VampirMath.BAT_COUNT)
	add_child(swarm)
	_vampir_swarm = swarm


func _vampir_ulti_fx(kind: String, pos: Vector2) -> void:
	VampirMath.spawn_fx(get_tree().current_scene, kind, pos, {"follow": self})
	_vampir_broadcast_fx(kind, pos)


func _vampir_push_around(radius: float, distance: float) -> void:
	for e in EnemyQueryScript.candidates(get_tree(), global_position, radius):
		if not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("apply_skill_push"):
			continue
		var off: Vector2 = e.global_position - global_position
		if off.length() <= radius:
			e.apply_skill_push(off if off.length() > 1.0 else Vector2.RIGHT.rotated(randf() * TAU), distance)


func _vampir_swarm_on_kill(pos: Vector2) -> void:
	if not _vampir_bats_active or not is_instance_valid(_vampir_swarm):
		return
	if _vampir_swarm.register_kill(pos):
		_vampir_ulti_fx("r_birth", pos)


func _vampir_release_finale() -> void:
	if not _vampir_bat_form_active:
		_begin_cast_root(VampirMath.GATHER_TIME, Vector2.ZERO, "pickup_")
	_vampir_end_ulti()


func vampir_finale_launch() -> void:
	_play_skill_sfx("vampir_bats")
	_vampir_ulti_fx("r_final", global_position)
	_vampir_push_around(VAMPIR_R_FINAL_PUSH_RADIUS, VAMPIR_R_FINAL_PUSH)


func _vampir_bat_count() -> int:
	return VampirMath.BAT_COUNT + (EVO_VAMPIR_R_EXTRA_BATS if has_evo("vampir_r1") else 0)


func _vampir_stop_bats() -> void:
	_vampir_bats_active = false
	if not is_instance_valid(_vampir_swarm):
		return
	if is_dead or is_downed or is_in_merchant_zone or is_indoors or HouseSiege.sheltered(self):
		_vampir_swarm.retire()
	else:
		_vampir_swarm.begin_finale()


func _vampir_end_ulti() -> void:
	if skill3_state == "active" and get_skill3_id() == 42:
		_cancel_active_skill3_early()
		skill3_total_elapsed = _skill3_duration
	elif _vampir_bats_active:
		_vampir_stop_bats()


func _vampir_attack_speed_mult() -> float:
	return clampf(1.0 / maxf(0.1, get_attack_interval_mult()), 0.5, 4.0)


func _vampir_process_bats(_delta: float) -> void:
	if is_instance_valid(_vampir_swarm):
		var evo_speed: float = EVO_VAMPIR_R_SPEED_MULT if has_evo("vampir_r2") else 1.0
		_vampir_swarm.set("bat_speed", VAMPIR_R_BASE_BAT_SPEED * _vampir_attack_speed_mult() * evo_speed)
		_vampir_swarm.set("ending", skill3_state == "active" and skill3_timer <= VAMPIR_R_ENDING_WARN)


func vampir_bat_hit(target: Node, pos: Vector2, finale: bool = false) -> void:
	if not is_instance_valid(target) or target.get("is_dead") == true:
		return
	var is_crit: bool = _roll_ability_crit()
	var dmg: float = _apply_ability_crit(damage_bonus * (VAMPIR_R_FINAL_DAMAGE_RATIO if finale else VAMPIR_R_DAMAGE_RATIO), is_crit)
	var burst_center: Vector2 = target.global_position
	if target.has_method("take_damage"):
		BalanceLogScript.tag(&"s:vampir_yarasa_r")
		target.take_damage(dmg, is_crit)
	_vampir_bite_fx(pos, finale)
	if has_evo("vampir_rf"):
		var burst_crit: bool = _roll_ability_crit()
		var burst_dmg: float = _apply_ability_crit(damage_bonus * EVO_VAMPIR_R_BURST_RATIO, burst_crit)
		for e in Enemy.get_enemies_near(get_tree(), burst_center, EVO_VAMPIR_R_BURST_RADIUS):
			if is_instance_valid(e) and e.get("is_dead") != true and e.has_method("take_damage"):
				BalanceLogScript.tag(&"s:vampir_r_patlama")
				e.take_damage(burst_dmg, burst_crit, 0.0, true)
		_evo_world_fx(FxEvoBloodBurstScene, burst_center, EVO_VAMPIR_R_BURST_RADIUS)


func _vampir_bite_fx(pos: Vector2, finale: bool) -> void:
	var kind: String = "r_bite_big" if finale else "r_bite"
	VampirMath.spawn_fx(get_tree().current_scene, kind, pos)
	if finale or not NetworkManager.should_throttle("vampir_hit", 0.06):
		_vampir_broadcast_fx(kind, pos)


func vampir_bat_returned(_pos: Vector2, finale: bool = false) -> void:
	if is_dead or is_downed:
		return
	_vampir_add_heal(damage_bonus * (VAMPIR_R_FINAL_HEAL_RATIO if finale else VAMPIR_R_HEAL_RATIO), &"s:vampir_yarasa_r")


func get_vampir_swarm_net_positions() -> PackedVector2Array:
	if is_instance_valid(_vampir_swarm) and _vampir_swarm.has_method("get_net_positions"):
		return _vampir_swarm.get_net_positions()
	return PackedVector2Array()


func get_vampir_swarm_net_flags() -> int:
	return _vampir_swarm.get_net_flags() if is_instance_valid(_vampir_swarm) else 0


const SpiritualSkillsScript: GDScript = preload("res://scripts/spiritual_skills.gd")
const FxSpiritCanScene := preload("res://scenes/fx_spirit_can.tscn")
const FxSpiritAdcScene := preload("res://scenes/fx_spirit_adc.tscn")
const FxSpiritTankScene := preload("res://scenes/fx_spirit_tank.tscn")
const FxSpiritTaktikScene := preload("res://scenes/fx_spirit_taktik.tscn")
const FxSpiritBlinkScript: GDScript = preload("res://scripts/fx_spirit_blink.gd")
const FxSpiritHucumScript: GDScript = preload("res://scripts/fx_spirit_hucum.gd")
const FxSpiritHucumScene := preload("res://scenes/fx_spirit_hucum.tscn")
const FxSpiritZamanScript: GDScript = preload("res://scripts/fx_spirit_zaman.gd")
const FxSpiritZamanScene := preload("res://scenes/fx_spirit_zaman.tscn")
const EnemyTimeScript := preload("res://scripts/enemy_time.gd")
const SPIRIT_SOUND_TELEPORT := "res://assets/audio/spiritual/spirit_teleport.wav"
const ToplayiciScript := preload("res://scripts/toplayici.gd")
const SPIRIT_SOUND_TANK_REFLECT := "res://assets/audio/spiritual/spirit_tank_reflect.wav"

var spirit_state: String = "ready"
var spirit_timer: float = 0.0
var _spirit_active_total: float = 0.0
var _spirit_cooldown_total: float = 0.0
var _spirit_para_timer: float = SpiritualSkillsScript.PARA_INTERVAL
var _toplayici_timer: float = -1.0
var _spirit_invuln_timer: float = 0.0
var spirit_attack_speed: float = 0.0
var pet_attack_speed: float = 0.0
var spirit_ap_percent: float = 0.0
var spirit_lifesteal: float = 0.0
var spirit_speed_bonus: float = 0.0
var hucum_attack_speed: float = 0.0
var hucum_speed_bonus: float = 0.0
var _hucum_timer: float = 0.0
var _spirit_tank_on: bool = false
var _spirit_tank_fx: Node = null
var _spirit_sound_cache: Dictionary = {}
var _spirit_last_reflect_msec: int = 0


func get_spirit_id() -> String:
	var id: String = str(input_override.call("spirit_id")) if input_override else GameManager.selected_spiritual
	return id if SpiritualSkillsScript.is_valid(id) else ""


func get_spirit_progress() -> float:
	if not SpiritualSkillsScript.is_active_skill(get_spirit_id()):
		return 1.0
	match spirit_state:
		"ready":
			return 1.0
		"active":
			return 0.0
	return clampf(1.0 - spirit_timer / maxf(_spirit_cooldown_total, 0.001), 0.0, 1.0)


func is_spirit_active() -> bool:
	return spirit_state == "active"


func get_spirit_active_fraction() -> float:
	if spirit_state != "active" or _spirit_active_total <= 0.0:
		return 0.0
	return clampf(spirit_timer / _spirit_active_total, 0.0, 1.0)


func get_spirit_cooldown_remaining() -> float:
	return spirit_timer if spirit_state == "cooldown" else 0.0


func _spirit_play_sound(path: String, volume_db: float = -4.0) -> AudioStreamPlayer:
	var stream: AudioStream = _spirit_sound_cache.get(path)
	if stream == null:
		stream = load(path) as AudioStream if path != "" and ResourceLoader.exists(path) else null
		_spirit_sound_cache[path] = stream
	if stream == null:
		return null
	var sfx := AudioStreamPlayer.new()
	sfx.stream = stream
	sfx.volume_db = volume_db
	add_child(sfx)
	sfx.finished.connect(sfx.queue_free)
	sfx.play()
	return sfx


func _spirit_cd_rate() -> float:
	return (1.0 / maxf(0.2, 1.0 - Items.frac("yuva_feneri", "cdr")) if has_passive("yuva_feneri") else 1.0) * pet_cd_rate()


func _process_spirit(delta: float) -> void:
	var id: String = get_spirit_id()
	if _spirit_invuln_timer > 0.0:
		_spirit_invuln_timer = maxf(0.0, _spirit_invuln_timer - delta)
	_process_hucum(delta)
	_process_kalkan_bagi(delta)
	if is_dead or is_downed:
		if spirit_state == "active":
			_spirit_end_active()
		elif spirit_state == "cooldown":
			spirit_timer -= _rdelta(delta) * _spirit_cd_rate()
			if spirit_timer <= 0.0:
				spirit_state = "ready"
				spirit_timer = 0.0
		return
	if id == SpiritualSkillsScript.PARA:
		_spirit_para_timer -= _rdelta(delta)
		if _spirit_para_timer <= 0.0:
			_spirit_para_timer += SpiritualSkillsScript.PARA_INTERVAL
			BalanceLogScript.on_util("s:ruhani_para", "gold", SpiritualSkillsScript.PARA_GOLD)
			BalanceLogScript.on_util("s:ruhani_para", "profit", SpiritualSkillsScript.PARA_GOLD)
			GoldRewardFx.give(get_tree(), SpiritualSkillsScript.PARA_GOLD, global_position)
	if id == SpiritualSkillsScript.TOPLAYICI:
		_process_toplayici(delta)
		return
	if spirit_state == "ready":
		return
	if spirit_state == "active":
		if id == SpiritualSkillsScript.KALKAN_BAGI and not _kalkan_bagi_active:
			_kalkan_bagi_enter_cooldown("")
			return
		spirit_timer -= delta
		if spirit_timer <= 0.0:
			_spirit_end_active()
	elif spirit_state == "cooldown":
		spirit_timer -= _rdelta(delta) * _spirit_cd_rate()
		if spirit_timer <= 0.0:
			spirit_state = "ready"
			spirit_timer = 0.0


func _process_toplayici(delta: float) -> void:
	if _toplayici_timer < 0.0:
		_toplayici_timer = SpiritualSkillsScript.TOPLAYICI_PULL_INTERVAL
	if spirit_state == "cooldown":
		spirit_timer -= _rdelta(delta) * _spirit_cd_rate()
		if spirit_timer <= 0.0:
			spirit_state = "ready"
			spirit_timer = 0.0
	_toplayici_timer -= _rdelta(delta)
	if _toplayici_timer > 0.0:
		return
	if not ToplayiciScript.any_visible(get_tree(), global_position):
		_toplayici_timer = 1.0
		return
	_toplayici_do_pull()


func _toplayici_do_pull() -> void:
	_toplayici_timer = SpiritualSkillsScript.TOPLAYICI_PULL_INTERVAL
	var cd: float = SpiritualSkillsScript.TOPLAYICI_COOLDOWN
	spirit_state = "cooldown"
	spirit_timer = cd
	_spirit_cooldown_total = cd
	_spirit_active_total = 0.0
	BalanceLogScript.on_util("s:ruhani_toplayici", "uses", 1)
	NetworkManager.toplayici_pull_local(self)


func get_toplayici_time_left() -> float:
	return maxf(0.0, _toplayici_timer)


func _try_spirit_skill() -> void:
	if is_dead or is_downed:
		return
	var id: String = get_spirit_id()
	if not SpiritualSkillsScript.is_active_skill(id):
		return
	if id == SpiritualSkillsScript.KALKAN_BAGI and spirit_state == "active":
		if _toggle_close_allowed("spirit"):
			_end_kalkan_bagi("KAPATILDI")
		return
	if spirit_state != "ready":
		return
	if not ward_allows("spirit"):
		_ward_warn()
		return
	match id:
		SpiritualSkillsScript.PARA:
			_spirit_cast_para()
		SpiritualSkillsScript.CAN:
			_spirit_cast_can()
		SpiritualSkillsScript.ADC:
			_spirit_cast_adc()
		SpiritualSkillsScript.TANK:
			_spirit_cast_tank()
		SpiritualSkillsScript.TAKTIK:
			_spirit_cast_taktik()
		SpiritualSkillsScript.KALKAN_BAGI:
			_spirit_cast_kalkan_bagi()
		SpiritualSkillsScript.HUCUM:
			_spirit_cast_hucum()
		SpiritualSkillsScript.ZAMAN:
			_spirit_cast_zaman()
		SpiritualSkillsScript.TOPLAYICI:
			if ToplayiciScript.any_visible(get_tree(), global_position):
				_toplayici_do_pull()
				_spirit_play_sound(str(SpiritualSkillsScript.get_def(SpiritualSkillsScript.TOPLAYICI).get("sound", "")))


func try_spirit_click() -> void:
	if not _skill_keys_blocked() and not is_in_merchant_zone:
		_try_spirit_skill()


func _spirit_cast_para() -> void:
	var main_node: Node = get_tree().current_scene
	if main_node == null or not main_node.has_method("request_spirit_shop") or not bool(main_node.call("request_spirit_shop")):
		return
	spirit_state = "cooldown"
	spirit_timer = SpiritualSkillsScript.PARA_COOLDOWN
	_spirit_cooldown_total = SpiritualSkillsScript.PARA_COOLDOWN
	_spirit_active_total = 0.0
	BalanceLogScript.on_util("s:ruhani_para", "uses", 1)
	_spirit_play_sound(str(SpiritualSkillsScript.get_def(SpiritualSkillsScript.PARA).get("sound", "")))


func _spirit_begin_active(active_time: float, cooldown: float) -> void:
	_toggle_mark_opened("spirit")
	spirit_state = "active"
	spirit_timer = active_time
	_spirit_active_total = active_time
	_spirit_cooldown_total = cooldown


func _spirit_end_active() -> void:
	var id: String = get_spirit_id()
	if id == SpiritualSkillsScript.ADC:
		spirit_attack_speed = 0.0
		spirit_ap_percent = 0.0
		spirit_lifesteal = 0.0
		_apply_weapon_bonuses()
	elif id == SpiritualSkillsScript.TANK:
		_spirit_tank_on = false
	elif id == SpiritualSkillsScript.TAKTIK:
		spirit_speed_bonus = 0.0
	elif id == SpiritualSkillsScript.KALKAN_BAGI:
		_clear_kalkan_bagi_bond()
	spirit_state = "cooldown"
	spirit_timer = _spirit_cooldown_total


func _spirit_cast_can() -> void:
	_spirit_begin_active(SpiritualSkillsScript.CAN_INVULN_TIME, SpiritualSkillsScript.CAN_COOLDOWN)
	BalanceLogScript.on_util("s:ruhani_can", "uses")
	if NetworkManager.net_active(self):
		NetworkManager._rpc_spirit_team_buff.rpc(multiplayer.get_unique_id())
	else:
		apply_spirit_can_buff()


func apply_spirit_can_buff() -> void:
	if is_dead or is_downed:
		return
	heal(max_health * SpiritualSkillsScript.CAN_HEAL_PERCENT, true, &"s:ruhani_can")
	if item_shield_max > 0.0:
		var shield_gain: float = item_shield_max * SpiritualSkillsScript.CAN_SHIELD_PERCENT
		heal_shield(shield_gain, true, true, &"s:ruhani_can")
		_spawn_floating_text(Loc.t("+%d mana kalkanı") % int(round(shield_gain)), Color(0.4, 0.7, 1.0), false, -46.0)
	_spirit_invuln_timer = maxf(_spirit_invuln_timer, SpiritualSkillsScript.CAN_INVULN_TIME)
	add_child(FxSpiritCanScene.instantiate())
	_spirit_play_sound(str(SpiritualSkillsScript.get_def(SpiritualSkillsScript.CAN)["sound"]))


func _spirit_cast_hucum() -> void:
	_spirit_begin_active(SpiritualSkillsScript.HUCUM_DURATION, SpiritualSkillsScript.HUCUM_COOLDOWN)
	BalanceLogScript.on_util("s:ruhani_hucum", "uses")
	if NetworkManager.net_active(self):
		NetworkManager._rpc_spirit_team_haste.rpc(multiplayer.get_unique_id())
	else:
		apply_spirit_hucum_buff(true)


func _spirit_cast_zaman() -> void:
	_spirit_begin_active(SpiritualSkillsScript.ZAMAN_DURATION, SpiritualSkillsScript.ZAMAN_COOLDOWN)
	BalanceLogScript.on_util("s:ruhani_zaman", "uses")
	var slowed: int = get_tree().get_nodes_in_group("enemies").filter(func(e: Node) -> bool: return e.get("is_dead") != true).size()
	if slowed > 0:
		BalanceLogScript.on_util("s:ruhani_zaman", "slow", float(slowed))
	if NetworkManager.net_active(self):
		NetworkManager._rpc_spirit_time_break.rpc(multiplayer.get_unique_id())
	else:
		start_time_break(self)
	_spirit_play_sound(str(SpiritualSkillsScript.get_def(SpiritualSkillsScript.ZAMAN)["sound"]))


static func start_time_break(caster: Node) -> void:
	EnemyTimeScript.begin(caster.get_tree(), SpiritualSkillsScript.ZAMAN_DURATION, 1.0 - SpiritualSkillsScript.ZAMAN_SLOW)
	FxSpiritZamanScript.apply_to(caster)


func apply_spirit_hucum_buff(is_caller: bool = false) -> void:
	if is_dead or is_downed:
		return
	_hucum_timer = SpiritualSkillsScript.HUCUM_DURATION
	hucum_attack_speed = SpiritualSkillsScript.HUCUM_ATTACK_SPEED
	hucum_speed_bonus = SpiritualSkillsScript.HUCUM_MOVE_SPEED
	_apply_weapon_bonuses()
	FxSpiritHucumScript.apply_to(self, is_caller)
	_spirit_play_sound(str(SpiritualSkillsScript.get_def(SpiritualSkillsScript.HUCUM)["sound"]))


func _process_hucum(delta: float) -> void:
	if _hucum_timer <= 0.0:
		return
	_hucum_timer = 0.0 if is_dead or is_downed else maxf(0.0, _hucum_timer - delta)
	if _hucum_timer > 0.0:
		return
	hucum_attack_speed = 0.0
	hucum_speed_bonus = 0.0
	_apply_weapon_bonuses()


func _spirit_cast_adc() -> void:
	_spirit_begin_active(SpiritualSkillsScript.ADC_DURATION, SpiritualSkillsScript.ADC_COOLDOWN)
	spirit_attack_speed = SpiritualSkillsScript.ADC_ATTACK_SPEED
	spirit_ap_percent = SpiritualSkillsScript.ADC_AP_PERCENT
	spirit_lifesteal = SpiritualSkillsScript.ADC_LIFESTEAL
	BalanceLogScript.on_util("s:ruhani_adc", "uses")
	_apply_weapon_bonuses()
	_play_and_broadcast_skill_fx(FxSpiritAdcScene)
	_spirit_play_sound(str(SpiritualSkillsScript.get_def(SpiritualSkillsScript.ADC)["sound"]))


func _spirit_cast_tank() -> void:
	_spirit_begin_active(SpiritualSkillsScript.TANK_DURATION, SpiritualSkillsScript.TANK_COOLDOWN)
	_spirit_tank_on = true
	BalanceLogScript.on_util("s:ruhani_tank", "uses")
	_spirit_tank_fx = _play_and_broadcast_skill_fx(FxSpiritTankScene)
	_spirit_play_sound(str(SpiritualSkillsScript.get_def(SpiritualSkillsScript.TANK)["sound"]))


func _spirit_tank_on_hit(incoming: float, source: Node2D) -> void:
	if not _spirit_tank_on:
		return
	if item_shield_max > 0.0 and item_shield_hp < item_shield_max:
		heal_shield((item_shield_max - item_shield_hp) * SpiritualSkillsScript.TANK_SHIELD_REGEN, true, true, &"s:ruhani_tank")
	if source and is_instance_valid(source) and source.has_method("take_damage") and incoming > 0.0:
		BalanceLogScript.tag(&"s:ruhani_tank")
		source.take_damage(incoming * SpiritualSkillsScript.TANK_REFLECT)
		var now_msec: int = Time.get_ticks_msec()
		if now_msec - _spirit_last_reflect_msec > 120:
			_spirit_last_reflect_msec = now_msec
			if is_instance_valid(_spirit_tank_fx) and _spirit_tank_fx.has_method("zap"):
				_spirit_tank_fx.zap(source.global_position)
			if NetworkManager.net_active(self):
				NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "spirit_tank_zap", source.global_position, {})
			_spirit_play_sound(SPIRIT_SOUND_TANK_REFLECT, -8.0)


func _spirit_cast_taktik() -> void:
	if is_indoors:
		_spawn_floating_text("BURADA KULLANILAMAZ", Color(1.0, 0.7, 0.3))
		return
	var input_dir: Vector2 = _in_move()
	var raw_dir: Vector2 = input_dir if input_dir.length() > 0.1 else _facing_to_vector(facing)
	var snapped_angle: float = round(raw_dir.angle() / (PI / 4.0)) * (PI / 4.0)
	var dir: Vector2 = Vector2(cos(snapped_angle), sin(snapped_angle))
	var start_pos: Vector2 = global_position
	var target: Vector2 = _spirit_blink_through(start_pos, dir, SpiritualSkillsScript.TAKTIK_DISTANCE)
	if start_pos.distance_to(target) < 24.0:
		_spawn_floating_text("YOL KAPALI", Color(1.0, 0.7, 0.3))
		return
	_spirit_begin_active(SpiritualSkillsScript.TAKTIK_SPEED_TIME, SpiritualSkillsScript.TAKTIK_COOLDOWN)
	spirit_speed_bonus = SpiritualSkillsScript.TAKTIK_SPEED_BONUS
	BalanceLogScript.on_util("s:ruhani_taktik", "uses")
	_spirit_teleport_to(target)
	_spirit_blink_fx("streak", start_pos, target)
	_play_and_broadcast_skill_fx(FxSpiritTaktikScene)
	_spirit_play_sound(str(SpiritualSkillsScript.get_def(SpiritualSkillsScript.TAKTIK)["sound"]))


func _spirit_blink_through(from: Vector2, dir: Vector2, dist: float) -> Vector2:
	var map_rect: Rect2 = play_bounds()
	var step: float = 8.0
	var walked: float = dist
	while walked >= step:
		var p: Vector2 = from + dir * walked
		var in_map: bool = map_rect.size == Vector2.ZERO or map_rect.grow(-MAP_EDGE_INSET).has_point(p)
		if in_map and not GameManager.is_position_blocked_by_walls(p) and _blink_spot_has_room(p) and IslandSafety.can_land(p):
			return p
		walked -= step
	return from


func _blink_spot_has_room(p: Vector2) -> bool:
	for off: Vector2 in [Vector2(12, 0), Vector2(-12, 0), Vector2(0, 12), Vector2(0, -12)]:
		if GameManager.is_position_blocked_by_walls(p + off):
			return false
	return true


func _spirit_walk_clear(from: Vector2, dir: Vector2, dist: float) -> Vector2:
	var map_rect: Rect2 = play_bounds()
	var best: Vector2 = from
	var step: float = 8.0
	var walked: float = step
	while walked <= dist + 0.01:
		var p: Vector2 = from + dir * walked
		if GameManager.is_position_blocked_by_walls(p):
			break
		if map_rect.size != Vector2.ZERO and not map_rect.has_point(p):
			break
		best = p
		walked += step
	return best


const MAP_EDGE_INSET := 16.0


func _item_attack_interval_mult() -> float:
	return 1.0 / maxf(0.1, 1.0 + item_fire_rate_percent + spirit_attack_speed + hucum_attack_speed + pixie_attack_speed + pet_attack_speed)


func _attack_interval_mult_uncapped() -> float:
	var safe_item_mult: float = _item_attack_interval_mult()
	return fire_rate_mult * _elara_passive_fire_rate_mult() * _matthew_momentum_fire_mult() * safe_item_mult


func get_attack_interval_mult() -> float:
	return maxf(_attack_interval_mult_uncapped(), 1.0 / (1.0 + GameManager.ATTACK_SPEED_CAP_PERCENT / 100.0))


func _attack_speed_bonus_percent_uncapped() -> float:
	return (1.0 / maxf(0.01, _attack_interval_mult_uncapped()) - 1.0) * 100.0


func get_attack_speed_bonus_percent() -> float:
	return minf(_attack_speed_bonus_percent_uncapped(), GameManager.ATTACK_SPEED_CAP_PERCENT)


func get_attack_speed_overflow_percent() -> float:
	var no_passive: float = fire_rate_mult * _item_attack_interval_mult()
	var total_pct: float = minf(_attack_speed_bonus_percent_uncapped(), (1.0 / maxf(0.01, no_passive) - 1.0) * 100.0)
	return maxf(0.0, total_pct - GameManager.ATTACK_SPEED_CAP_PERCENT)


func attack_speed_overflow_ap() -> float:
	return get_attack_speed_overflow_percent() * GameManager.ATTACK_SPEED_OVERFLOW_AP_PER_PERCENT


var _attack_speed_overflow_ap_applied: float = 0.0


func _sync_attack_speed_overflow_ap() -> void:
	var want: float = attack_speed_overflow_ap()
	if not is_equal_approx(want, _attack_speed_overflow_ap_applied):
		damage_bonus += want - _attack_speed_overflow_ap_applied
		_attack_speed_overflow_ap_applied = want
		_apply_weapon_bonuses()


func get_base_move_speed() -> float:
	return speed * (1.0 + item_speed_percent + speed_card_percent)


func get_effective_move_speed() -> float:
	return speed * skill_speed_multiplier * skill2_speed_multiplier * _hadime_move_mult() * _dmc_move_mult() * _ark_move_mult() * _melek_glide_mult() * _evo_move_mult() * _matthew_ult_move_mult() * _wade_move_mult() * _kis_cold_move_mult() * _kum_move_mult() * _move_slow_mult() * _assasin_knot_move_mult()		* (1.0 + item_speed_percent + speed_card_percent + _current_temp_speed_boost() + _evo_move_bonus() + _item_flow_bonus() + _item_urkek_bonus())


func _clamp_to_map_bounds() -> void:
	if is_indoors:
		return
	var map_rect: Rect2 = play_bounds()
	if map_rect.size == Vector2.ZERO:
		return
	var inner: Rect2 = map_rect.grow(-MAP_EDGE_INSET)
	var clamped := Vector2(
		clampf(global_position.x, inner.position.x, inner.end.x),
		clampf(global_position.y, inner.position.y, inner.end.y))
	if clamped != global_position:
		global_position = clamped


const ISLAND_RESCUE_DELAY := 0.4
const ISLAND_RESCUE_SPEED := 220.0
var _island_stranded_time: float = 0.0
var _island_rescue_target: Vector2 = Vector2.INF


func _process_island_rescue(delta: float) -> void:
	var busy: bool = is_dead or in_limbo or is_indoors or in_dungeon != "" or cadi_ride_host_peer != 0 or passes_walls() \
			or _talon_dashing or _matthew_q_dashing or _evo_dash_lock or _shaman_golem_jumping or _korsan_leaping \
			or Time.get_ticks_msec() < _assasin_dash2_moving_until_msec
	if not busy:
		var bounds: Rect2 = play_bounds()
		busy = bounds.size != Vector2.ZERO and not bounds.has_point(global_position)
	if busy:
		_island_stranded_time = 0.0
		_island_rescue_target = Vector2.INF
		return
	if _island_rescue_target == Vector2.INF:
		if not IslandSafety.is_stranded(global_position):
			_island_stranded_time = 0.0
			return
		_island_stranded_time += delta
		if _island_stranded_time < ISLAND_RESCUE_DELAY:
			return
		_island_rescue_target = IslandSafety.nearest_landing(global_position)
		if _island_rescue_target == Vector2.INF:
			return
	global_position = global_position.move_toward(_island_rescue_target, ISLAND_RESCUE_SPEED * delta)
	if global_position.is_equal_approx(_island_rescue_target):
		_island_stranded_time = 0.0
		_island_rescue_target = Vector2.INF


func _spirit_teleport_to(pos: Vector2) -> void:
	global_position = pos
	reset_physics_interpolation()
	_knockback_velocity = Vector2.ZERO


func _spirit_blink_fx(kind: String, from: Vector2, to: Vector2) -> void:
	var fx := Node2D.new()
	fx.set_script(FxSpiritBlinkScript)
	get_tree().current_scene.add_child(fx)
	fx.call("setup", kind, from, to, self)
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "spirit_blink", from, {"kind": kind, "to": to})


var _kalkan_bagi_active: bool = false
var _kalkan_bagi_partner_peer_id: int = 0
var _kalkan_bagi_link_fx: Node2D = null

func _spirit_cast_kalkan_bagi() -> void:
	if _kalkan_bagi_active:
		return
	var target: Node2D = _kalkan_bagi_nearest_ally(SpiritualSkillsScript.KALKAN_BAGI_RANGE)
	if not target or not ("peer_id" in target):
		_spawn_floating_text("ARKADAŞ YOK", Color(1.0, 0.4, 0.4))
		return
	var target_peer_id: int = int(target.get("peer_id"))
	if target_peer_id <= 0 or not NetworkManager.net_active(self):
		_spawn_floating_text("ARKADAŞ YOK", Color(1.0, 0.4, 0.4))
		return
	_spirit_begin_active(SpiritualSkillsScript.KALKAN_BAGI_ACTIVE_CAP, SpiritualSkillsScript.KALKAN_BAGI_COOLDOWN)
	_kalkan_bagi_active = true
	_kalkan_bagi_partner_peer_id = target_peer_id
	_ensure_kalkan_bagi_link_fx()
	NetworkManager.sync_kalkan_bagi_bond.rpc(target_peer_id, multiplayer.get_unique_id(), true)
	NetworkManager.report_support(target_peer_id, SpiritualSkillsScript.KALKAN_BAGI_ACTIVE_CAP)
	_spawn_burst(Color(0.4, 0.75, 1.0))
	_spirit_play_sound(str(SpiritualSkillsScript.get_def(SpiritualSkillsScript.KALKAN_BAGI).get("sound", "")))


func _kalkan_bagi_nearest_ally(max_range: float) -> Node2D:
	var best: Node2D = null
	var best_dist: float = INF
	for ally in get_tree().get_nodes_in_group("player_ally"):
		if not is_instance_valid(ally) or not ("peer_id" in ally):
			continue
		if ally.get("is_dead") == true:
			continue
		var d: float = global_position.distance_to(ally.global_position)
		if d <= max_range and d < best_dist:
			best = ally
			best_dist = d
	return best


func receive_kalkan_bagi_bond(source_peer_id: int, active: bool) -> void:
	if active:
		_kalkan_bagi_active = true
		_kalkan_bagi_partner_peer_id = source_peer_id
		_ensure_kalkan_bagi_link_fx()
	else:
		if _kalkan_bagi_active and source_peer_id != _kalkan_bagi_partner_peer_id:
			return
		var was_active: bool = _kalkan_bagi_active
		_kalkan_bagi_active = false
		_kalkan_bagi_partner_peer_id = 0
		_remove_kalkan_bagi_link_fx()
		if was_active:
			_kalkan_bagi_enter_cooldown("KALKAN BAĞI KOPTU")


func _clear_kalkan_bagi_bond() -> void:
	if not _kalkan_bagi_active:
		return
	var partner_id: int = _kalkan_bagi_partner_peer_id
	_kalkan_bagi_active = false
	_kalkan_bagi_partner_peer_id = 0
	_remove_kalkan_bagi_link_fx()
	if NetworkManager.net_active(self) and partner_id > 0:
		NetworkManager.sync_kalkan_bagi_bond.rpc(partner_id, multiplayer.get_unique_id(), false)


func _end_kalkan_bagi(reason: String) -> void:
	if not _kalkan_bagi_active:
		return
	_clear_kalkan_bagi_bond()
	_kalkan_bagi_enter_cooldown(reason)


func _kalkan_bagi_enter_cooldown(reason: String) -> void:
	if not reason.is_empty():
		_spawn_floating_text(reason, Color(0.5, 0.8, 1.0))
	if spirit_state == "active" and get_spirit_id() == SpiritualSkillsScript.KALKAN_BAGI:
		spirit_state = "cooldown"
		_spirit_cooldown_total = SpiritualSkillsScript.KALKAN_BAGI_COOLDOWN
		spirit_timer = _spirit_cooldown_total


func _process_kalkan_bagi(delta: float) -> void:
	if not _kalkan_bagi_active:
		return
	if item_shield_max > 0.0:
		heal_shield(item_shield_max * SpiritualSkillsScript.KALKAN_BAGI_REGEN_PERCENT_PER_SEC * delta, false, true, &"s:ruhani_kalkan_bagi")
	var partner: Node2D = null
	for rp in get_tree().get_nodes_in_group("remote_players"):
		if is_instance_valid(rp) and "peer_id" in rp and int(rp.peer_id) == _kalkan_bagi_partner_peer_id:
			partner = rp
			break
	if partner == null or global_position.distance_to(partner.global_position) > SpiritualSkillsScript.KALKAN_BAGI_RANGE:
		_end_kalkan_bagi("KALKAN BAĞI KOPTU")


func _kalkan_bagi_mirror(delta_amount: float) -> void:
	if not _kalkan_bagi_active or delta_amount == 0.0 or not NetworkManager.net_active(self):
		return
	var ratio: float = SpiritualSkillsScript.KALKAN_BAGI_MIRROR_RATIO
	var partner: Node2D = _kalkan_bagi_partner()
	if delta_amount > 0.0 and partner != null and float(partner.get("item_shield_hp")) < item_shield_hp:
		ratio = SpiritualSkillsScript.KALKAN_BAGI_WEAKER_GAIN_RATIO
	var mirrored: float = delta_amount * ratio
	if _kalkan_bagi_partner_peer_id > 0:
		NetworkManager.sync_kalkan_bagi_shield_delta.rpc(_kalkan_bagi_partner_peer_id, mirrored)
		NetworkManager.kalkan_bagi_pulse_visual(multiplayer.get_unique_id(), _kalkan_bagi_partner_peer_id, mirrored)


func _kalkan_bagi_partner() -> Node2D:
	if _kalkan_bagi_partner_peer_id <= 0:
		return null
	for rp in get_tree().get_nodes_in_group("remote_players"):
		if is_instance_valid(rp) and "peer_id" in rp and int(rp.peer_id) == _kalkan_bagi_partner_peer_id:
			return rp as Node2D
	return null


func _kalkan_bagi_borrow_absorb(amount: float, protection: float) -> float:
	if not _kalkan_bagi_active or not NetworkManager.net_active(self) or amount <= 0.0:
		return 0.0
	var partner: Node2D = _kalkan_bagi_partner()
	if partner == null:
		return 0.0
	var partner_shield: float = float(partner.get("item_shield_hp"))
	if partner_shield <= 0.0:
		return 0.0
	var prot: float = protection if protection > 0.0 else SpiritualSkillsScript.KALKAN_BAGI_BORROW_PROTECTION
	var absorbed: float = minf(partner_shield, amount * prot)
	if absorbed <= 0.0:
		return 0.0
	partner.set("item_shield_hp", partner_shield - absorbed)
	NetworkManager.sync_kalkan_bagi_shield_delta.rpc(_kalkan_bagi_partner_peer_id, -absorbed)
	NetworkManager.kalkan_bagi_pulse_visual(multiplayer.get_unique_id(), _kalkan_bagi_partner_peer_id, -absorbed)
	return absorbed


func _kalkan_bagi_borrowable_shield() -> float:
	if not _kalkan_bagi_active or not NetworkManager.net_active(self):
		return 0.0
	var partner: Node2D = _kalkan_bagi_partner()
	if partner == null:
		return 0.0
	return maxf(0.0, float(partner.get("item_shield_hp")))


func _kalkan_bagi_borrow_cost(amount: float) -> void:
	var partner: Node2D = _kalkan_bagi_partner()
	if amount <= 0.0 or partner == null or not _kalkan_bagi_active:
		return
	var partner_shield: float = float(partner.get("item_shield_hp"))
	var taken: float = minf(partner_shield, amount)
	if taken <= 0.0:
		return
	partner.set("item_shield_hp", partner_shield - taken)
	NetworkManager.sync_kalkan_bagi_shield_delta.rpc(_kalkan_bagi_partner_peer_id, -taken)
	NetworkManager.kalkan_bagi_pulse_visual(multiplayer.get_unique_id(), _kalkan_bagi_partner_peer_id, -taken)


func receive_kalkan_bagi_shield_delta(delta_amount: float) -> void:
	if not _kalkan_bagi_active or item_shield_max <= 0.0:
		return
	if delta_amount > 0.0:
		show_received_shield_number(delta_amount)
		heal_shield(delta_amount, false, false)
	elif delta_amount < 0.0:
		item_shield_hp = max(0.0, item_shield_hp + delta_amount)
		item_shield_changed.emit(item_shield_hp, item_shield_max)


func _ensure_kalkan_bagi_link_fx() -> void:
	if is_instance_valid(_kalkan_bagi_link_fx):
		return
	_kalkan_bagi_link_fx = Node2D.new()
	_kalkan_bagi_link_fx.set_script(load("res://scripts/fx_kalkan_bagi_link.gd"))
	add_child(_kalkan_bagi_link_fx)
	_kalkan_bagi_link_fx.call("setup", self)


func _remove_kalkan_bagi_link_fx() -> void:
	if is_instance_valid(_kalkan_bagi_link_fx):
		_kalkan_bagi_link_fx.queue_free()
	_kalkan_bagi_link_fx = null


const FxHadimeNightmareBurstScene := preload("res://scenes/fx_hadime_nightmare_burst.tscn")

var _hadime_q_active: bool = false
var _hadime_q_time: float = 0.0
var _hadime_q_cost_timer: float = 0.0
var _hadime_q_curse_timer: float = 0.0
var _hadime_curse_last: Dictionary = {}
var _hadime_nightmare_active: bool = false
var _hadime_r_tick_timer: float = 0.0
var _hadime_r_fear_timer: float = 0.0
var _hadime_r_feared: Dictionary = {}
var _hadime_nightmare_orig_scale: Vector2 = Vector2.ZERO
var _hadime_ritual_t: float = -1.0
var _hadime_pit_pos: Vector2 = Vector2.ZERO
var _hadime_aura_on: bool = false
var _hadime_levitate_on: bool = false
var _hadime_ghost_active: bool = false
var _hadime_ghost_time: float = 0.0
var _hadime_corpse_pos: Vector2 = Vector2.ZERO
var _hadime_corpse_clip: String = ""
var _hadime_saved_collision_layer: int = -1
var _hadime_base_offset: Vector2 = Vector2(0, -1.8)


func _is_hadime() -> bool:
	return GameManager.selected_char_id == HadimeMath.CHAR_ID


func is_hadime_ghost() -> bool:
	return _hadime_ghost_active


func _hadime_damage_mult() -> float:
	return HadimeMath.GHOST_DAMAGE_MULT if _hadime_ghost_active else 1.0


const WADE_MOVE_MULT := 0.75
var wade_slow_active: bool = false


func _wade_move_mult() -> float:
	return (WADE_MOVE_MULT if wade_slow_active else 1.0) * BataklikTehlike.sink_mult(_sink_pull)


const BataklikTehlike := preload("res://scripts/bataklik_tehlike.gd")
var _sink_still: float = 0.0
var _sink_pull: float = 0.0
var _sink_last_pos := Vector2.INF
var wade_sink_px: int = 0
var _swamp_hazards: int = -1


func _process_wade_sink(delta: float) -> void:
	if _swamp_hazards < 0:
		_swamp_hazards = 1 if BataklikTehlike.enabled() else 0
	if _swamp_hazards == 0:
		return
	var moved: float = 0.0 if _sink_last_pos == Vector2.INF else global_position.distance_to(_sink_last_pos)
	_sink_last_pos = global_position
	if not wade_slow_active or is_dead or is_downed or in_limbo:
		_sink_still = 0.0
		_sink_pull = 0.0
	else:
		var wants: bool = false
		if not _menu_input_locked and not is_chat_typing:
			wants = _in_move().length() > BataklikTehlike.MOVE_INPUT_MIN
		var s: Vector2 = BataklikTehlike.sink_step(_sink_still, _sink_pull, delta, wants, moved)
		_sink_still = s.x
		_sink_pull = s.y
	wade_sink_px = BataklikTehlike.sink_px(_sink_still, _sink_pull)


const KisSogukScript := preload("res://scripts/kis_soguk.gd")
var kis_cold: float = 0.0
var _kis_cold_mult: float = 1.0


func set_kis_cold(c: float) -> void:
	if c == kis_cold:
		return
	kis_cold = c
	_kis_cold_mult = KisSogukScript.move_mult(c)
	KisSogukScript.apply_tint(self, anim, c)
	KisSogukScript.apply_bar(overhead_bar, c)


func _kis_cold_move_mult() -> float:
	return _kis_cold_mult


const KumFirtinasiScript := preload("res://scripts/kum_firtinasi.gd")
const KarFirtinasiScript := preload("res://scripts/kar_firtinasi.gd")
var kum_firtinasi: float = 0.0
var _kum_wind_dir: Vector2 = Vector2.RIGHT
var kar_firtinasi: float = 0.0


func set_kum_firtinasi(k: float, wind_angle: float = 0.0) -> void:
	kum_firtinasi = k
	_kum_wind_dir = Vector2.from_angle(wind_angle)


func set_kar_firtinasi(k: float) -> void:
	kar_firtinasi = k


func _kum_move_mult() -> float:
	if kum_firtinasi <= 0.0:
		return 1.0
	return KumFirtinasiScript.move_mult(kum_firtinasi, KumFirtinasiScript.wind_dot(velocity, _kum_wind_dir))


func _hadime_move_mult() -> float:
	if not _hadime_q_active:
		return 1.0
	return HadimeMath.EVO_Q_FAST_MOVE_MULT if has_evo("hadime_q2") else HadimeMath.Q_MOVE_MULT


func _process_hadime(delta: float) -> void:
	if not _is_hadime():
		return
	_process_hadime_ritual(delta)
	_process_hadime_q(delta)
	_process_hadime_nightmare(delta)


func _hadime_q_cost() -> float:
	if _evo_skill_free("skill"):
		return 0.0
	var evo_mult: float = HadimeMath.EVO_Q_COST_MULT if has_evo("hadime_q3") else 1.0
	return (item_shield_max * SKILL2_SHIELD_COST_PERCENT_OF_MAX + SKILL2_SHIELD_COST_FLAT) * HadimeMath.Q_COST_RATIO \
		* (1.0 - item_skill_shield_cost_reduction) * evo_mult


func _hadime_toggle_q() -> void:
	if _hadime_q_active:
		if _toggle_close_allowed("skill"):
			_hadime_end_q()
	elif skill_state == "ready":
		_hadime_try_start_q()


func _hadime_try_start_q() -> void:
	if _hadime_q_active or skill_state != "ready":
		return
	var cost: float = _hadime_q_cost()
	if not _has_enough_ability_shield(cost):
		_spawn_floating_text("MANA YETERSİZ", Color(0.4, 0.7, 1.0))
		return
	_spend_ability_shield_cost(cost)
	var timing: Dictionary = _skill_timing_for(HadimeMath.Q_SKILL_ID)
	_skill_duration = timing["duration"]
	_skill_cooldown = timing["cooldown"] * (1.0 - get_cooldown_reduction())
	skill_state = "active"
	skill_timer = _skill_duration
	skill_total_elapsed = 0.0
	_hadime_q_active = true
	_toggle_mark_opened("skill")
	_hadime_q_time = 0.0
	_hadime_q_cost_timer = 1.0
	_hadime_q_curse_timer = HadimeMath.Q_FIRST_CURSE_DELAY
	_notify_enchants_skill_used()
	_play_hadime_read_anim()
	_play_skill_sfx("hadime_q_spell")


func _process_hadime_q(delta: float) -> void:
	if not _hadime_q_active:
		return
	if is_in_merchant_zone or is_indoors or HouseSiege.sheltered(self):
		_hadime_end_q()
		return
	_hadime_q_time += delta
	_hadime_q_cost_timer -= delta
	if _hadime_q_cost_timer <= 0.0:
		_hadime_q_cost_timer += 1.0
		var cost: float = _hadime_q_cost()
		if not _has_enough_ability_shield(cost):
			_spawn_floating_text("MANA YETERSİZ", Color(0.4, 0.7, 1.0))
			_hadime_end_q()
			return
		_spend_ability_shield_cost(cost)
	_hadime_q_curse_timer -= delta
	if _hadime_q_curse_timer <= 0.0 and not is_hadime_ritual():
		if _hadime_launch_curse():
			var volley: int = HadimeMath.Q_CURSES_PER_VOLLEY * (HadimeMath.EVO_CURSE_VOLLEY_MULT if has_evo("hadime_qf") else 1)
			for _i in range(volley - 1):
				_hadime_launch_curse()
			_hadime_q_curse_timer = maxf(0.0, _hadime_q_curse_timer + _hadime_curse_interval())
		else:
			_hadime_q_curse_timer = 0.2
	if has_evo("hadime_q2") and velocity.length() > 20.0:
		_hadime_speed_line_timer -= delta
		if _hadime_speed_line_timer <= 0.0:
			_hadime_speed_line_timer = 0.06
			_spawn_speed_line(velocity, EVO_HADIME_SPEED_LINE_COLOR)


func _hadime_curse_interval() -> float:
	if has_evo("hadime_q4"):
		return maxf(HadimeMath.EVO_CURSE_MIN_INTERVAL, HadimeMath.Q_CURSE_INTERVAL * get_attack_interval_mult())
	return HadimeMath.Q_CURSE_INTERVAL


func _hadime_end_q() -> void:
	if not _hadime_q_active:
		return
	_hadime_q_active = false
	skill_state = "cooldown"
	_skill_duration = 0.0
	_skill_cooldown = float(_skill_timing_for(HadimeMath.Q_SKILL_ID)["cooldown"]) * (1.0 - get_cooldown_reduction())
	skill_timer = _skill_cooldown
	skill_total_elapsed = 0.0


func _play_hadime_read_anim() -> bool:
	if not is_instance_valid(anim) or anim.sprite_frames == null:
		return false
	var read_name: String = "read_" + facing
	if not anim.sprite_frames.has_animation(read_name):
		return false
	if anim.animation != read_name or not anim.is_playing():
		anim.play(read_name)
	anim.speed_scale = 1.0
	return true


func _hadime_pick_curse_target() -> Node2D:
	if _hadime_curse_last.size() > 256:
		_hadime_curse_last.clear()
	var best: Node2D = null
	var best_last: int = 0
	var best_d: float = INF
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true:
			continue
		var d: float = global_position.distance_to((e as Node2D).global_position)
		if d > HadimeMath.Q_TARGET_RADIUS or not VisionFogScript.can_target(e):
			continue
		var last: int = int(_hadime_curse_last.get(e.get_instance_id(), -1000000000))
		if best == null or last < best_last or (last == best_last and d < best_d):
			best = e as Node2D
			best_last = last
			best_d = d
	return best


func _hadime_launch_curse() -> bool:
	var target: Node2D = _hadime_pick_curse_target()
	if target == null:
		return false
	_hadime_curse_last[target.get_instance_id()] = Time.get_ticks_msec()
	var from: Vector2 = to_global(HadimeMath.book_offset(facing, HadimeMath.channel_lift(_hadime_q_time)))
	var to: Vector2 = HadimeMath.enemy_hit_point(target)
	HadimeMath.spawn_fx(get_tree().current_scene, "curse", {"from": from, "to": to, "target": target, "on_land": _on_hadime_curse_land})
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "hadime_fx", from, {
			"kind": "curse",
			"to": to,
			"net_id": int(target.get_meta("network_enemy_id", 0)),
		})
	return true


func _on_hadime_curse_land(target, _pos: Vector2) -> void:
	if target == null or not is_instance_valid(target) or target.get("is_dead") == true:
		return
	var is_crit: bool = _roll_ability_crit()
	var dmg: float = _apply_ability_crit(damage_bonus * HadimeMath.Q_DAMAGE_RATIO * _hadime_damage_mult(), is_crit)
	var land_pos: Vector2 = HadimeMath.enemy_hit_point(target)
	if target.has_method("take_damage"):
		BalanceLogScript.tag(&"s:hadime_lanet")
		target.take_damage(dmg, is_crit, 0.0, false)
	if has_evo("hadime_q1"):
		for e in Enemy.get_enemies_near(get_tree(), land_pos, HadimeMath.EVO_CURSE_BURST_RADIUS):
			if e == target or not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("take_damage"):
				continue
			BalanceLogScript.tag(&"s:hadime_lanet_patlama")
			e.take_damage(dmg * HadimeMath.EVO_CURSE_BURST_RATIO, is_crit, 0.0, true)
		_evo_world_fx(FxEvoHadimeCurseBurstScene, land_pos, HadimeMath.EVO_CURSE_BURST_RADIUS)
	_play_skill_sfx("hadime_curse", randf_range(0.92, 1.08))


const HADIME_HOLE_SOUND := "res://assets/audio/skills/hadime_kara_delik.wav"
const HADIME_HOLE_SOUND_DB := 1.5
func is_hadime_ritual() -> bool:
	return _hadime_ritual_t >= 0.0


func _hadime_pit_size() -> float:
	return HadimeMath.EVO_HOLE_SIZE_MULT if has_evo("hadime_e1") else 1.0


func _hadime_pick_pit_pos() -> Vector2:
	var feet: Vector2 = to_global(HadimeMath.HOLE_FEET_LOCAL)
	var ahead: Vector2 = Vector2(HadimeMath.PIT_OFFSETS.get(facing, Vector2.ZERO)) * _hadime_pit_size()
	for k: float in [1.0, 0.7, 0.4]:
		if not GameManager.is_position_blocked_by_walls(feet + ahead * k):
			return feet + ahead * k
	return feet


func _skill_hadime_black_hole() -> void:
	if _cadi_broom_active or cadi_ride_host_peer != 0:
		_hadime_open_pit(to_global(HadimeMath.HOLE_FEET_LOCAL))
		return
	_hadime_pit_pos = _hadime_pick_pit_pos()
	_hadime_ritual_t = 0.0
	_begin_cast_root(HadimeMath.RITUAL_TIME)
	var clip: String = CharAnim.pick(anim.sprite_frames, [HadimeMath.RITUAL_PREFIX + facing]) if is_instance_valid(anim) else ""
	if clip != "":
		_play_action_anim(clip)
		anim.set_frame_and_progress(0, 0.0)
	HadimeMath.spawn_ritual(self, facing, _hadime_pit_pos, _hadime_pit_size())
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "hadime_fx", _hadime_pit_pos, {"kind": "ritual", "f": facing, "r": _hadime_pit_size()})
	_play_skill_sfx("hadime_q_spell", 0.8)


func _process_hadime_ritual(delta: float) -> void:
	if _hadime_ritual_t < 0.0:
		return
	var before: float = _hadime_ritual_t
	_hadime_ritual_t += delta
	if before < HadimeMath.RITUAL_OPEN and _hadime_ritual_t >= HadimeMath.RITUAL_OPEN:
		_hadime_open_pit(_hadime_pit_pos)
	if _hadime_ritual_t >= HadimeMath.RITUAL_TIME:
		_hadime_ritual_t = -1.0


func _hadime_cancel_ritual() -> void:
	if _hadime_ritual_t < 0.0:
		return
	if _hadime_ritual_t < HadimeMath.RITUAL_OPEN and skill2_state == "active":
		skill2_state = "ready"
		skill2_timer = 0.0
	_hadime_ritual_t = -1.0


func _hadime_open_pit(pos: Vector2) -> void:
	var pull_here: bool = not NetworkManager.net_active(self) or NetworkManager.is_host
	var size_mult: float = _hadime_pit_size()
	var moving: bool = has_evo("hadime_e2")
	var front_low: bool = pos.y < to_global(HadimeMath.HOLE_FEET_LOCAL).y - 4.0
	var my_peer: int = multiplayer.get_unique_id() if NetworkManager.net_active(self) else 0
	HadimeMath.spawn_black_hole(get_tree().current_scene, pos, true, pull_here, _on_hadime_hole_tick, {
		"radius_mult": size_mult,
		"moving": moving,
		"front_low": front_low,
		"owner_peer": my_peer,
		"on_end": _on_hadime_hole_end if has_evo("hadime_ef") else Callable(),
	})
	if NetworkManager.net_active(self):
		NetworkManager.broadcast_hadime_black_hole.rpc(my_peer, pos, {"r": size_mult, "mv": moving, "fl": front_low})
	_play_networked_sound(HADIME_HOLE_SOUND, 1.0, HADIME_HOLE_SOUND_DB)


func _on_hadime_hole_tick(center: Vector2, radius: float = HadimeMath.HOLE_RADIUS) -> void:
	var is_crit: bool = _roll_ability_crit()
	var dmg: float = _apply_ability_crit(damage_bonus * HadimeMath.HOLE_DAMAGE_RATIO * _hadime_damage_mult(), is_crit)
	var dealt: float = 0.0
	var r2: float = radius * radius
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true:
			continue
		if center.distance_squared_to((e as Node2D).global_position) > r2:
			continue
		if e.has_method("take_damage"):
			BalanceLogScript.tag(&"s:hadime_kuyu")
			e.take_damage(dmg, is_crit, 0.0, true)
			dealt += dmg
	if has_evo("hadime_e3"):
		_hadime_gain_shield(dealt * HadimeMath.HOLE_SHIELD_RATIO)


func _on_hadime_hole_end(center: Vector2, radius: float) -> void:
	var is_crit: bool = _roll_ability_crit()
	var dmg: float = _apply_ability_crit(damage_bonus * HadimeMath.EVO_HOLE_BURST_RATIO * _hadime_damage_mult(), is_crit)
	for e in Enemy.get_enemies_near(get_tree(), center, radius):
		if is_instance_valid(e) and e.get("is_dead") != true and e.has_method("take_damage"):
			BalanceLogScript.tag(&"s:hadime_kuyu")
			e.take_damage(dmg, is_crit, 0.0, true)
	_evo_world_fx(FxEvoHadimeHoleBurstScene, center, radius)
	_play_skill_sfx("hadime_blackhole", 0.7)


func _hadime_gain_shield(amount: float) -> void:
	if amount <= 0.0 or item_shield_max <= 0.0:
		return
	var before: float = item_shield_hp
	if before >= item_shield_max:
		return
	item_shield_hp = minf(item_shield_max, item_shield_hp + amount)
	var gained: float = item_shield_hp - before
	if gained <= 0.0:
		return
	BalanceLogScript.on_gain("s:hadime_kuyu", 0.0, gained)
	item_shield_changed.emit(item_shield_hp, item_shield_max)
	_kalkan_bagi_mirror(gained)
	_spawn_floating_text("+%d" % int(round(gained)), Color(0.4, 0.7, 1.0), true, -46.0)


func _skill_hadime_nightmare() -> void:
	_hadime_nightmare_active = true
	_hadime_r_tick_timer = 0.5
	_hadime_r_fear_timer = 0.0
	_hadime_r_feared.clear()
	if _hadime_nightmare_orig_scale == Vector2.ZERO:
		_hadime_nightmare_orig_scale = char_base_anim_scale
	char_base_anim_scale = _hadime_nightmare_orig_scale * HadimeMath.R_SCALE_MULT
	if is_instance_valid(anim):
		anim.scale = char_base_anim_scale * _pet_size_mult
	_play_and_broadcast_skill_fx(FxHadimeNightmareBurstScene)
	_play_skill_sfx("hadime_nightmare")


func _end_hadime_nightmare() -> void:
	_hadime_nightmare_active = false
	_hadime_r_feared.clear()
	if _hadime_nightmare_orig_scale != Vector2.ZERO:
		char_base_anim_scale = _hadime_nightmare_orig_scale
		_hadime_nightmare_orig_scale = Vector2.ZERO
		if is_instance_valid(anim):
			anim.scale = char_base_anim_scale * _pet_size_mult


func _process_hadime_nightmare(delta: float) -> void:
	if not _hadime_nightmare_active:
		return
	_hadime_r_fear_timer -= delta
	if _hadime_r_fear_timer <= 0.0:
		_hadime_r_fear_timer = HadimeMath.R_FEAR_SCAN
		var now: int = Time.get_ticks_msec()
		var fear_ms: int = int(HadimeMath.R_FEAR_TIME * 1000.0)
		if _hadime_r_feared.size() > 256:
			_hadime_r_feared.clear()
		for e in get_tree().get_nodes_in_group("enemies"):
			if not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true or e.get("is_boss") == true:
				continue
			if global_position.distance_to((e as Node2D).global_position) > HadimeMath.R_RADIUS:
				continue
			var id: int = e.get_instance_id()
			if now - int(_hadime_r_feared.get(id, -1000000)) < fear_ms:
				continue
			_hadime_r_feared[id] = now
			if e.has_method("apply_fear"):
				BalanceLogScript.on_cc("s:hadime_kabus", "fear", e, HadimeMath.R_FEAR_TIME)
				e.apply_fear(global_position, HadimeMath.R_FEAR_TIME)
	_hadime_r_tick_timer -= delta
	if _hadime_r_tick_timer <= 0.0:
		_hadime_r_tick_timer += HadimeMath.R_TICK
		var is_crit: bool = _roll_ability_crit()
		var dmg: float = _apply_ability_crit(damage_bonus * HadimeMath.R_DAMAGE_RATIO * _hadime_damage_mult(), is_crit)
		for e in get_tree().get_nodes_in_group("enemies"):
			if not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true:
				continue
			if global_position.distance_to((e as Node2D).global_position) > HadimeMath.R_RADIUS:
				continue
			if e.has_method("take_damage"):
				BalanceLogScript.tag(&"s:hadime_kabus")
				e.take_damage(dmg, is_crit, 0.0, true)


func _hadime_on_go_down() -> void:
	if not _is_hadime():
		return
	_hadime_cancel_ritual()
	_hadime_end_q()
	if _hadime_nightmare_active:
		if skill3_state == "active":
			_cancel_active_skill3_early()
		else:
			_end_hadime_nightmare()
	_hadime_ghost_active = false


func _hadime_rise_ghost() -> void:
	_hadime_ghost_active = true
	_hadime_ghost_time = 0.0
	BalanceLogScript.on_util("s:hadime_pasif", "uses")
	if item_shield_max > 0.0:
		item_shield_hp = item_shield_max
		_shield_regen_tick_pending = 0.0
		item_shield_changed.emit(item_shield_hp, item_shield_max)
	_hadime_corpse_pos = global_position
	var clip: String = String(anim.animation) if is_instance_valid(anim) else ""
	if not clip.begins_with("death") and is_instance_valid(anim):
		clip = CharAnim.pick(anim.sprite_frames, ["death_" + facing, "death"])
	_hadime_corpse_clip = clip
	var corpse: Node2D = HadimeMath.spawn_corpse(self, anim, clip, _hadime_corpse_pos)
	for fx in [_death_status_fx, _revive_rewind_fx]:
		if fx != null and is_instance_valid(fx):
			fx.reparent(corpse, false)
	_hadime_saved_collision_layer = collision_layer
	collision_layer = 0
	_hadime_set_weapons_visible(false)
	facing = CharAnim.dir_of(clip)
	var rise: String = CharAnim.pick(anim.sprite_frames, [HadimeMath.GHOST_RISE_PREFIX + facing])
	if rise != "":
		_play_action_anim(rise)
	_play_skill_sfx("hadime_ghost")
	_spawn_floating_text("RUH GÖÇÜ", Color(0.8, 1.0, 0.9))


func _process_hadime_ghost(delta: float) -> void:
	_hadime_ghost_time += delta
	var input_direction := Vector2.ZERO
	var rising: bool = _hadime_ghost_time < HadimeMath.GHOST_RISE_LOCK
	if not rising and not is_hadime_ritual() and not _menu_input_locked and not is_chat_typing:
		input_direction = _reading_filter_input(_in_move())
	velocity = input_direction * get_effective_move_speed()
	_block_movement_into_terrain()
	move_and_slide()
	_clamp_to_map_bounds()
	_update_facing(input_direction)
	_update_animation(input_direction.length() > 0.1)
	_process_skill(_cd_delta(skill_state, delta))
	_process_skill2(_cd_delta(skill2_state, delta))
	_process_skill3(_cd_delta(skill3_state, delta))
	_process_item_shield(_rdelta(delta))
	_process_shield_regen_tick(_rdelta(delta))
	_process_hadime(delta)
	if rising or _skill_keys_blocked():
		return
	if _in_just("mana_shield") and not _menu_input_locked:
		toggle_mana_shield()
	if is_in_merchant_zone:
		return
	if _in_just("skill") and _skill_slot_unlocked_or_warn("skill"):
		_hadime_toggle_q()
	if _in_just("skill2") and skill2_state == "ready" and _skill_slot_unlocked_or_warn("skill2"):
		_activate_skill2()
	if _in_just("skill3") and skill3_state == "ready" and _skill_slot_unlocked_or_warn("skill3"):
		_activate_skill3()


func _hadime_end_ghost(final_death: bool) -> void:
	if not _hadime_ghost_active:
		return
	_hadime_ghost_active = false
	_hadime_cancel_ritual()
	_hadime_end_q()
	if _hadime_nightmare_active:
		if skill3_state == "active":
			_cancel_active_skill3_early()
		else:
			_end_hadime_nightmare()
	global_position = _hadime_corpse_pos
	velocity = Vector2.ZERO
	reset_physics_interpolation()
	HadimeMath.remove_corpse(self)
	if _hadime_saved_collision_layer >= 0:
		collision_layer = _hadime_saved_collision_layer
		_hadime_saved_collision_layer = -1
	_hadime_set_weapons_visible(true)
	facing = CharAnim.dir_of(_hadime_corpse_clip)
	if final_death and is_instance_valid(anim) and anim.sprite_frames and anim.sprite_frames.has_animation(_hadime_corpse_clip):
		anim.play(_hadime_corpse_clip)
		anim.frame = anim.sprite_frames.get_frame_count(_hadime_corpse_clip) - 1
		anim.pause()


func _hadime_set_weapons_visible(v: bool) -> void:
	for w in owned_weapon_nodes:
		if not is_instance_valid(w):
			continue
		w.visible = v
		var sh: Variant = w.get("shadow_sprite")
		if sh != null and is_instance_valid(sh):
			(sh as CanvasItem).visible = v


func _revive_anchor_position() -> Vector2:
	return _hadime_corpse_pos if _hadime_ghost_active else global_position


func _death_fx_parent() -> Node:
	if _hadime_ghost_active:
		var corpse: Node2D = HadimeMath.get_corpse(self)
		if corpse != null:
			return corpse
	return self


func _hadime_sp_revive_allowed() -> bool:
	if not _is_hadime():
		return true
	return _downed_time >= HadimeMath.GHOST_RISE_DELAY + HadimeMath.GHOST_SP_TIME - REVIVE_CHANNEL_TIME


func _process_hadime_visuals(_delta: float) -> void:
	if not _is_hadime() or not is_instance_valid(anim):
		return
	var lift: float = HadimeMath.channel_lift(_hadime_q_time) if _hadime_q_active and not is_hadime_ritual() else 0.0
	anim.offset = _hadime_base_offset + Vector2(0, -lift)
	HadimeMath.apply_form(anim, _hadime_nightmare_active, _hadime_ghost_active)
	if _hadime_aura_on != _hadime_nightmare_active:
		_hadime_aura_on = _hadime_nightmare_active
		HadimeMath.set_nightmare_aura(self, _hadime_aura_on)
	if _hadime_levitate_on != _hadime_q_active:
		_hadime_levitate_on = _hadime_q_active
		HadimeMath.set_levitate_fx(self, _hadime_levitate_on)
	if shadow:
		shadow.modulate.a = HadimeMath.GHOST_ALPHA if _hadime_ghost_active else 1.0


func get_hadime_net_state() -> Dictionary:
	if not _is_hadime():
		return {}
	var st: Dictionary = {"q": _hadime_q_active, "nm": _hadime_nightmare_active, "gh": _hadime_ghost_active}
	if _hadime_ghost_active:
		st["cp"] = _hadime_corpse_pos
		st["cc"] = _hadime_corpse_clip
	return st


var _cadi_passive_luck: float = 0.0
var _cadi_q_active: bool = false
var _cadi_q_cost_timer: float = 0.0
var _cadi_since_smoke: float = 0.0
var _cadi_last_smoke_pos: Vector2 = Vector2.INF
var _cadi_back_dir: Vector2 = Vector2.ZERO
var _cadi_potion_on: bool = false
var _cadi_smoke_scan: float = 0.0
var _cadi_smoke_next_hit: Dictionary = {}
var _cadi_smoke_next_slow: Dictionary = {}
var _cadi_broom_active: bool = false
var _cadi_broom_time: float = 0.0
var _cadi_broom_visual_on: bool = false
var _cadi_regen_timer: float = 0.0
var _cadi_knock_bonus: float = 0.0
var _cadi_contact_cooldowns: Dictionary = {}
var cadi_r_charges: int = CadiMath.R_MAX_CHARGES
var _cadi_r_recharge_timer: float = 0.0
var _cadi_r_recharge_total: float = 0.0
var _cadi_r_lock: float = 0.0
var _cadi_next_potion: int = -1
var _cadi_last_potion: int = -1
var cadi_base_offset: Vector2 = Vector2(0, -1.8)
var cadi_ride_host_peer: int = 0
var _cadi_ride_time: float = 0.0
var _cadi_remount_lock: float = 0.0
var _cadi_dismount_hold: float = 0.0
var _cadi_autorun_dir: Vector2 = Vector2.ZERO
var _cadi_autorun_left: float = 0.0
var _cadi_lift_applied: bool = false


func _is_cadi() -> bool:
	return CadiMath.is_cadi(GameManager.selected_char_id)


func is_cadi_broom_active() -> bool:
	return _cadi_broom_active


func cadi_broom_time() -> float:
	return _cadi_broom_time


func cadi_peer() -> int:
	return CadiMath.local_peer(get_tree())


func get_cadi_net_state() -> Array:
	return [1 if _cadi_q_active else 0, 1 if _cadi_broom_active else 0]


func _cadi_facing_vector() -> Vector2:
	match facing:
		"left":
			return Vector2.LEFT
		"right":
			return Vector2.RIGHT
		"up":
			return Vector2.UP
	return Vector2.DOWN


func _cadi_feet() -> Vector2:
	return global_position + CadiMath.FEET_LOCAL * 0.5


func _process_cadi_visuals(delta: float) -> void:
	if is_dead or is_downed:
		if cadi_ride_host_peer != 0:
			_cadi_dismount()
		if _cadi_broom_active:
			_cadi_cancel_broom()
		if _cadi_q_active:
			_cadi_end_q()
	if _cadi_broom_active:
		_cadi_broom_time += delta
	var riding: bool = _cadi_broom_active or cadi_ride_host_peer != 0
	if is_instance_valid(anim):
		if riding:
			var t: float = _cadi_broom_time
			if not _cadi_broom_active:
				var host: Node = CadiMath.player_node(get_tree(), cadi_ride_host_peer)
				t = float(host.call("cadi_broom_time")) if host != null and host.has_method("cadi_broom_time") else _cadi_ride_time
			anim.offset = cadi_base_offset + Vector2(0, -CadiMath.rider_lift(t))
			_cadi_lift_applied = true
		elif _cadi_lift_applied:
			anim.offset = cadi_base_offset
			_cadi_lift_applied = false
	if not _is_cadi():
		return
	if _cadi_potion_on != _cadi_q_active:
		_cadi_potion_on = _cadi_q_active
		CadiMath.set_potion_visual(self, _cadi_potion_on)
	if _cadi_broom_visual_on != _cadi_broom_active:
		_cadi_broom_visual_on = _cadi_broom_active
		CadiMath.set_broom_visual(self, _cadi_broom_visual_on)


func _process_cadi(delta: float) -> void:
	if not _is_cadi():
		return
	_process_cadi_passive()
	_process_cadi_q(delta)
	_process_cadi_smoke(delta)
	_process_cadi_broom(delta)
	_process_cadi_r(delta)


func _process_cadi_passive() -> void:
	var want: float = 0.0
	if not is_dead and max_health > 0.0:
		var missing: float = clampf(1.0 - health / max_health, 0.0, 1.0)
		want = floorf(missing / CadiMath.PASSIVE_HP_STEP + 0.001) * CadiMath.PASSIVE_LUCK_PER_STEP
	if not is_equal_approx(want, _cadi_passive_luck):
		luck += want - _cadi_passive_luck
		_cadi_passive_luck = want


func get_cadi_passive_luck() -> int:
	return int(_cadi_passive_luck)


func _cadi_q_cost() -> float:
	if _evo_skill_free("skill"):
		return 0.0
	var evo_mult: float = CadiMath.EVO_Q_COST_MULT if has_evo("cadi_q3") else 1.0
	return (item_shield_max * CadiMath.Q_COST_PERCENT_OF_MAX + CadiMath.Q_COST_FLAT) \
		* (1.0 - item_skill_shield_cost_reduction) * evo_mult


func _cadi_toggle_q() -> void:
	if _cadi_q_active:
		if _toggle_close_allowed("skill"):
			_cadi_end_q()
	elif skill_state == "ready":
		_cadi_try_start_q()


func _cadi_try_start_q() -> void:
	if _cadi_q_active or skill_state != "ready":
		return
	var cost: float = _cadi_q_cost()
	if not _has_enough_ability_shield(cost):
		_spawn_floating_text("MANA YETERSİZ", Color(0.4, 0.7, 1.0))
		return
	_spend_ability_shield_cost(cost)
	var timing: Dictionary = _skill_timing_for(CadiMath.Q_SKILL_ID)
	_skill_duration = timing["duration"]
	_skill_cooldown = timing["cooldown"] * (1.0 - get_cooldown_reduction())
	skill_state = "active"
	skill_timer = _skill_duration
	skill_total_elapsed = 0.0
	_cadi_q_active = true
	_toggle_mark_opened("skill")
	_cadi_q_cost_timer = 1.0
	_cadi_since_smoke = CadiMath.SMOKE_IDLE_INTERVAL
	_cadi_back_dir = Vector2.ZERO
	_play_cast_animation()
	_play_skill_sfx("hadime_q")


func _cadi_end_q() -> void:
	if not _cadi_q_active:
		return
	_cadi_q_active = false
	skill_state = "cooldown"
	_skill_duration = 0.0
	_skill_cooldown = float(_skill_timing_for(CadiMath.Q_SKILL_ID)["cooldown"]) * (1.0 - get_cooldown_reduction())
	skill_timer = _skill_cooldown
	skill_total_elapsed = 0.0


func _process_cadi_q(delta: float) -> void:
	if not _cadi_q_active:
		return
	if is_in_merchant_zone or is_indoors or HouseSiege.sheltered(self):
		_cadi_end_q()
		return
	_cadi_q_cost_timer -= delta
	if _cadi_q_cost_timer <= 0.0:
		_cadi_q_cost_timer += 1.0
		var cost: float = _cadi_q_cost()
		if not _has_enough_ability_shield(cost):
			_spawn_floating_text("MANA YETERSİZ", Color(0.4, 0.7, 1.0))
			_cadi_end_q()
			return
		_spend_ability_shield_cost(cost)
	_cadi_since_smoke += delta
	var riders: int = CadiMath.broom_riders(self)
	var land: Vector2
	if riders >= 0:
		land = global_position + CadiMath.smoke_land_offset(facing, riders)
	else:
		if _cadi_back_dir == Vector2.ZERO:
			_cadi_back_dir = CadiMath.back_of_facing(facing)
		if velocity.length() > 8.0:
			_cadi_back_dir = _cadi_back_dir.lerp(-velocity.normalized(), minf(1.0, delta * 10.0))
			if _cadi_back_dir.length() < 0.05:
				_cadi_back_dir = -velocity.normalized()
		land = global_position + CadiMath.smoke_behind_offset(_cadi_back_dir)
	var gap: float = INF if _cadi_last_smoke_pos == Vector2.INF else land.distance_to(_cadi_last_smoke_pos)
	var moved: bool = gap >= CadiMath.SMOKE_MIN_STEP
	var gap_open: bool = gap >= CadiMath.SMOKE_MAX_GAP and _cadi_since_smoke >= CadiMath.SMOKE_MIN_DROP_TIME
	if (moved and _cadi_since_smoke >= CadiMath.SMOKE_V_DROP_INTERVAL) or gap_open or _cadi_since_smoke >= CadiMath.SMOKE_IDLE_INTERVAL:
		_cadi_drop_smoke(land, CadiMath.smoke_is_vertical(facing))


func _cadi_drop_smoke(pos: Vector2, vert: bool = false) -> void:
	_cadi_since_smoke = 0.0
	_cadi_last_smoke_pos = pos
	var life: float = CadiMath.SMOKE_LIFE + (CadiMath.EVO_SMOKE_LIFE_BONUS if has_evo("cadi_q2") else 0.0)
	var size: float = CadiMath.EVO_SMOKE_SIZE_MULT if has_evo("cadi_q4") else 1.0
	var my_peer: int = cadi_peer()
	CadiMath.spawn_smoke(get_tree().current_scene, pos, true, {"life": life, "size": size, "owner_peer": my_peer, "vert": vert})
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(my_peer, "cadi_fx", pos, {"kind": "smoke", "life": life, "size": size, "vert": vert})


func _process_cadi_smoke(delta: float) -> void:
	_cadi_smoke_scan -= delta
	if _cadi_smoke_scan > 0.0:
		return
	_cadi_smoke_scan = maxf(_cadi_smoke_scan, -CadiMath.Q_SCAN_INTERVAL) + CadiMath.Q_SCAN_INTERVAL
	var clouds: Array = []
	for s in get_tree().get_nodes_in_group("cadi_smokes"):
		if is_instance_valid(s) and s.get("authoritative") == true and s.is_active():
			clouds.append(s)
	var now: int = Time.get_ticks_msec()
	if clouds.is_empty():
		if _cadi_smoke_next_hit.size() > 0:
			_cadi_smoke_next_hit.clear()
		if _cadi_smoke_next_slow.size() > 0:
			_cadi_smoke_next_slow.clear()
		return
	if _cadi_smoke_next_hit.size() > 512:
		_cadi_smoke_next_hit.clear()
	if _cadi_smoke_next_slow.size() > 512:
		_cadi_smoke_next_slow.clear()
	var tick_ratio: float = CadiMath.Q_DAMAGE_RATIO * CadiMath.Q_HIT_INTERVAL
	var slow: bool = has_evo("cadi_q1")
	var leech: bool = has_evo("cadi_qf")
	var seen: Dictionary = {}
	for s in clouds:
		var reach: float = CadiMath.SMOKE_RX * float(s.size_mult) + 30.0
		for e in EnemyQueryScript.candidates(get_tree(), s.global_position, reach):
			if not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true:
				continue
			var id: int = e.get_instance_id()
			if seen.has(id):
				continue
			var body: float = float(e._body_radius) if "_body_radius" in e else 20.0
			if not s.contains((e as Node2D).global_position, body * 0.5):
				continue
			seen[id] = true
			if now < int(_cadi_smoke_next_hit.get(id, 0)):
				continue
			_cadi_smoke_next_hit[id] = now + int(CadiMath.Q_HIT_MIN_GAP * 1000.0)
			var is_crit: bool = _roll_ability_crit()
			var dmg: float = _apply_ability_crit(damage_bonus * tick_ratio, is_crit)
			if e.has_method("take_damage"):
				lifesteal_tick_mult = CadiMath.Q_HIT_INTERVAL
				BalanceLogScript.tag(&"s:cadi_duman")
				e.take_damage(dmg, is_crit, 0.0, true)
				lifesteal_tick_mult = 1.0
			if slow and e.has_method("apply_slow") and now >= int(_cadi_smoke_next_slow.get(id, 0)):
				_cadi_smoke_next_slow[id] = now + int(CadiMath.Q_SLOW_REFRESH * 1000.0)
				BalanceLogScript.on_cc("s:cadi_duman", "slow", e, CadiMath.Q_SLOW_REFRESH + CadiMath.EVO_SMOKE_SLOW_TIME)
				e.apply_slow(CadiMath.EVO_SMOKE_SLOW, CadiMath.Q_SLOW_REFRESH + CadiMath.EVO_SMOKE_SLOW_TIME)
			if leech and not is_dead and health < max_health and randf() < CadiMath.EVO_SMOKE_LIFESTEAL * GameManager.LIFESTEAL_EFFECTIVENESS * CadiMath.Q_HIT_INTERVAL:
				health = min(max_health, health + GameManager.LIFESTEAL_HEAL * heal_power_mult())
				health_changed.emit(health, max_health)


func _skill_cadi_broom() -> void:
	_cadi_broom_active = true
	_cadi_broom_time = 0.0
	_cadi_regen_timer = CadiMath.E_REGEN_TICK
	_cadi_contact_cooldowns.clear()
	skill2_speed_multiplier = CadiMath.EVO_E_SPEED_MULT if has_evo("cadi_e3") else CadiMath.E_SPEED_MULT
	if has_evo("cadi_e4"):
		_cadi_knock_bonus = CadiMath.EVO_E_KNOCKBACK
		knockback_force += _cadi_knock_bonus
	_notify_enchants_skill_used()
	_cadi_poof()
	_play_skill_sfx("vampir_bat_form")


func _end_cadi_broom() -> void:
	if not _cadi_broom_active:
		return
	_cadi_broom_active = false
	skill2_speed_multiplier = 1.0
	if _cadi_knock_bonus != 0.0:
		knockback_force -= _cadi_knock_bonus
		_cadi_knock_bonus = 0.0
	_cadi_contact_cooldowns.clear()
	_cadi_poof()


func _cadi_cancel_broom() -> void:
	if not _cadi_broom_active:
		return
	if skill2_state != "active":
		_end_cadi_broom()
		return
	_end_skill2_effects()
	skill2_state = "cooldown"
	skill2_timer = _skill2_cooldown
	skill2_total_elapsed = _skill2_duration


func _cadi_poof() -> void:
	var pos: Vector2 = global_position + Vector2(0, 4)
	CadiMath.spawn_poof(get_tree().current_scene, pos)
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(cadi_peer(), "cadi_fx", pos, {"kind": "poof"})


func _process_cadi_broom(delta: float) -> void:
	if not _cadi_broom_active:
		return
	_cadi_regen_timer -= delta
	if _cadi_regen_timer <= 0.0:
		_cadi_regen_timer += CadiMath.E_REGEN_TICK
		var amount: float = damage_bonus * CadiMath.E_REGEN_RATIO
		heal(amount, true, &"s:cadi_supurge")
		heal_shield(amount, true, true, &"s:cadi_supurge")
		for peer in CadiMath.riders_of(get_tree(), cadi_peer()):
			var rider: Node2D = CadiMath.player_node(get_tree(), int(peer))
			if rider != null:
				BalanceLogScript.on_cc("s:cadi_supurge", "passenger", rider, CadiMath.E_DURATION)
				_apply_heal_to_ally(rider, amount, &"s:cadi_supurge")
				_apply_shield_heal_to_ally(rider, amount, &"s:cadi_supurge")
	if has_evo("cadi_ef"):
		_cadi_process_contact(delta)


func _cadi_process_contact(delta: float) -> void:
	for id in _cadi_contact_cooldowns.keys():
		_cadi_contact_cooldowns[id] -= delta
		if _cadi_contact_cooldowns[id] <= 0.0:
			_cadi_contact_cooldowns.erase(id)
	for e in EnemyQueryScript.candidates(get_tree(), global_position, 90.0):
		if not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true:
			continue
		var reach: float = (float(e._body_radius) if "_body_radius" in e else 20.0) + CadiMath.EVO_E_CONTACT_REACH
		if global_position.distance_squared_to((e as Node2D).global_position) > reach * reach:
			continue
		var id: int = e.get_instance_id()
		if _cadi_contact_cooldowns.has(id):
			continue
		_cadi_contact_cooldowns[id] = CadiMath.EVO_E_CONTACT_INTERVAL
		var is_crit: bool = _roll_ability_crit()
		var dmg: float = _apply_ability_crit(damage_bonus * CadiMath.EVO_E_CONTACT_DAMAGE, is_crit)
		if e.has_method("take_damage"):
			BalanceLogScript.tag(&"s:cadi_supurge_temas")
			e.take_damage(dmg, is_crit, 0.0, true)
		if e.has_method("apply_root"):
			BalanceLogScript.on_cc("s:cadi_supurge", "root", e, CadiMath.EVO_E_CONTACT_ROOT)
			e.apply_root(CadiMath.EVO_E_CONTACT_ROOT)


func _cadi_ride_dodge() -> float:
	if _cadi_broom_active:
		return CadiMath.EVO_E_DODGE if has_evo("cadi_e2") else 0.0
	if cadi_ride_host_peer != 0:
		var host: Node = CadiMath.player_node(get_tree(), cadi_ride_host_peer)
		if host != null and host.has_method("has_evo") and bool(host.call("has_evo", "cadi_e2")):
			return CadiMath.EVO_E_DODGE
	return 0.0


func _cadi_passenger_follow(input_dir: Vector2, delta: float) -> bool:
	if _cadi_remount_lock > 0.0:
		_cadi_remount_lock -= delta
	if cadi_ride_host_peer == 0:
		_cadi_try_mount()
		if cadi_ride_host_peer == 0:
			return false
	var host: Node2D = CadiMath.player_node(get_tree(), cadi_ride_host_peer)
	if not CadiMath.can_ride(host) or is_indoors or global_position.distance_to(host.global_position) > CadiMath.RIDE_BREAK_DIST:
		_cadi_dismount()
		return false
	_cadi_ride_time += delta
	_cadi_dismount_hold = _cadi_dismount_hold + delta if input_dir.length() > 0.2 else 0.0
	if _cadi_ride_time >= CadiMath.DISMOUNT_LOCK and _cadi_dismount_hold >= CadiMath.DISMOUNT_HOLD:
		_cadi_dismount(input_dir)
		return false
	var host_facing: String = CadiMath.facing_of(host)
	var seat: int = CadiMath.seat_index(get_tree(), cadi_ride_host_peer, cadi_peer())
	global_position = host.global_position + CadiMath.seat_offset(seat, host_facing)
	facing = host_facing
	return true


func _cadi_try_mount() -> void:
	if not NetworkManager.net_active(self) or _cadi_remount_lock > 0.0 or _cadi_broom_active or is_indoors or is_in_merchant_zone:
		return
	if _vampir_bat_form_active or _shaman_golem_active or _golem_unform_left > 0.0 or _matthew_ball_active or _hadime_ghost_active or _paladin_movement_locked \
			or _talon_dashing or _matthew_q_dashing or is_buyucu_channeling or is_buyucu_hand_casting() or _buyucu_nova_focus_timer > 0.0:
		return
	for rp in get_tree().get_nodes_in_group("remote_allies"):
		if not CadiMath.is_broom_rider(rp):
			continue
		if global_position.distance_to((rp as Node2D).global_position) > CadiMath.MOUNT_RADIUS:
			continue
		if CadiMath.riders_of(get_tree(), int(rp.peer_id)).size() >= CadiMath.MAX_PASSENGERS:
			continue
		cadi_ride_host_peer = int(rp.peer_id)
		_cadi_ride_time = 0.0
		_cadi_poof()
		return


func _cadi_dismount(run_dir: Vector2 = Vector2.ZERO) -> void:
	if cadi_ride_host_peer == 0:
		return
	var host: Node = CadiMath.player_node(get_tree(), cadi_ride_host_peer)
	cadi_ride_host_peer = 0
	_cadi_ride_time = 0.0
	_cadi_dismount_hold = 0.0
	_cadi_remount_lock = CadiMath.REMOUNT_LOCK
	if not is_dead and not is_downed:
		_cadi_poof()
		if run_dir.length() > 0.2:
			return
		if host != null and is_instance_valid(host):
			match CadiMath.facing_of(host):
				"left": _cadi_autorun_dir = Vector2.LEFT
				"right": _cadi_autorun_dir = Vector2.RIGHT
				"up": _cadi_autorun_dir = Vector2.UP
				_: _cadi_autorun_dir = Vector2.DOWN
			_cadi_autorun_left = CadiMath.DISMOUNT_AUTORUN


func _cadi_r_recharge_time() -> float:
	var base: float = CadiMath.R_RECHARGE / (CadiMath.EVO_R_RECHARGE_DIV if has_evo("cadi_r2") else 1.0)
	return maxf(0.05, base * (1.0 - get_cooldown_reduction()) * get_pet_ult_cd_mult())


func _cadi_start_r_recharge() -> void:
	_cadi_r_recharge_total = _cadi_r_recharge_time()
	_cadi_r_recharge_timer = _cadi_r_recharge_total


func _process_cadi_r(delta: float) -> void:
	if _cadi_next_potion < 0:
		_cadi_next_potion = CadiMath.roll_potion(_cadi_last_potion)
	if _cadi_r_lock > 0.0:
		_cadi_r_lock -= delta
	_tick_cadi_r_recharge(_rdelta(delta))


func _tick_cadi_r_recharge(delta: float) -> void:
	if cadi_r_charges >= CadiMath.R_MAX_CHARGES:
		return
	_cadi_r_recharge_timer -= delta * _skill_cd_rate()
	if _cadi_r_recharge_timer <= 0.0:
		cadi_r_charges += 1
		_cadi_r_recharge_timer = 0.0
		if cadi_r_charges < CadiMath.R_MAX_CHARGES:
			_cadi_start_r_recharge()


func _cadi_r_cost() -> float:
	if _evo_skill_free("skill3"):
		return 0.0
	return (item_shield_max * SKILL_SHIELD_COST_PERCENT_OF_MAX + SKILL_SHIELD_COST_FLAT) * CadiMath.R_COST_SHARE * (1.0 - item_skill_shield_cost_reduction)


func _cadi_try_throw() -> void:
	if _cadi_r_lock > 0.0:
		return
	if cadi_r_charges <= 0:
		_spawn_floating_text("YÜK YOK", Color(1.0, 0.55, 0.25))
		return
	var cost: float = _cadi_r_cost()
	if not _has_enough_ability_shield(cost):
		_spawn_floating_text("MANA YETERSİZ", Color(0.4, 0.7, 1.0))
		return
	_spend_ability_shield_cost(cost)
	item_shield_ability_slow_timer = ABILITY_SLOW_DURATION
	if _cadi_next_potion < 0:
		_cadi_next_potion = CadiMath.roll_potion(_cadi_last_potion)
	var potion: int = _cadi_next_potion
	_cadi_last_potion = potion
	_cadi_next_potion = CadiMath.roll_potion(potion)
	cadi_r_charges -= 1
	if _cadi_r_recharge_timer <= 0.0:
		_cadi_start_r_recharge()
	_cadi_r_lock = CadiMath.R_THROW_LOCK
	_notify_enchants_skill_used()
	var opts: Dictionary = {
		"duration": CadiMath.ZONE_DURATION + (CadiMath.EVO_ZONE_DURATION_BONUS if has_evo("cadi_r1") else 0.0),
		"size": CadiMath.EVO_ZONE_SIZE_MULT if has_evo("cadi_rf") else 1.0,
		"owner_peer": LimboScript.local_peer(),
	}
	var to: Vector2 = _cadi_pick_throw_target(potion, float(opts["size"]))
	if _cadi_broom_active or cadi_ride_host_peer != 0:
		_cadi_release_bottle(potion, to, opts, global_position + Vector2(0, -14))
	else:
		_begin_cast_root(CAST_ROOT_TIME, to - global_position, "throw_")
		var release: float = float(CADI_THROW_RELEASE_FRAME.get(facing, 2)) / CADI_THROW_FPS
		get_tree().create_timer(release).timeout.connect(_cadi_release_bottle.bind(potion, to, opts, Vector2.INF))
	_pet_on_ult_used()


const CADI_THROW_FPS := 10.0
const CADI_THROW_RELEASE_FRAME := {"down": 2, "left": 2, "right": 3, "up": 2}
const CADI_THROW_HAND_PX := {
	"down": [Vector2(12.0, 22.0), Vector2(35.0, 22.0)],
	"up": [Vector2(12.0, 20.0), Vector2(35.0, 20.0)],
	"left": [Vector2(15.0, 24.0)],
	"right": [Vector2(31.0, 27.0)],
}


func _cadi_release_bottle(potion: int, to: Vector2, opts: Dictionary, from: Vector2 = Vector2.INF) -> void:
	if not is_inside_tree():
		return
	if from == Vector2.INF:
		from = _cast_hand_pos(to, CADI_THROW_HAND_PX)
	CadiMath.spawn_bottle(get_tree().current_scene, potion, from, to, _on_cadi_bottle_land.bind(opts), opts)
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(cadi_peer(), "cadi_throw", from, {"to": to, "potion": potion, "duration": opts["duration"], "size": opts["size"]})
	_play_skill_sfx("korsan_bomb_place")


func _cadi_pick_throw_target(potion: int, size_mult: float) -> Vector2:
	var feet: Vector2 = _cadi_feet()
	if potion == CadiMath.POTION_SHIELD:
		var best_s: Node2D = null
		var best_s_ratio: float = item_shield_hp / item_shield_max if item_shield_max > 0.0 else 1.0
		for rp in get_tree().get_nodes_in_group("remote_allies"):
			if not is_instance_valid(rp) or _ally_is_down(rp):
				continue
			if global_position.distance_to((rp as Node2D).global_position) > CadiMath.R_RANGE:
				continue
			var s_max: float = float(rp.get("item_shield_max"))
			if s_max <= 0.0:
				continue
			var s_ratio: float = float(rp.get("item_shield_hp")) / s_max
			if s_ratio < best_s_ratio - 0.001:
				best_s_ratio = s_ratio
				best_s = rp as Node2D
		return _cadi_support_point(best_s, size_mult)
	if potion == CadiMath.POTION_HEAL:
		var best: Node2D = null
		var best_ratio: float = health / maxf(1.0, max_health)
		for rp in get_tree().get_nodes_in_group("remote_allies"):
			if not is_instance_valid(rp) or _ally_is_down(rp):
				continue
			if global_position.distance_to((rp as Node2D).global_position) > CadiMath.R_RANGE:
				continue
			var ratio: float = float(rp.get("health")) / maxf(1.0, float(rp.get("max_health")))
			if ratio < best_ratio - 0.001:
				best_ratio = ratio
				best = rp as Node2D
		return _cadi_support_point(best, size_mult)
	var cands: Array = []
	for e in EnemyQueryScript.candidates(get_tree(), global_position, CadiMath.R_RANGE + 1.0):
		if not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true:
			continue
		if global_position.distance_to((e as Node2D).global_position) > CadiMath.R_RANGE or not VisionFogScript.can_target(e):
			continue
		cands.append((e as Node2D).global_position)
		if cands.size() >= 80:
			break
	if cands.is_empty():
		return feet + _cadi_facing_vector() * CadiMath.R_FALLBACK_DISTANCE
	var r: Vector2 = CadiMath.zone_radius(size_mult)
	var best_pos: Vector2 = cands[0]
	var best_n: int = -1
	var best_d: float = INF
	for p in cands:
		var n: int = 0
		for q in cands:
			if CadiMath.in_ellipse(q, p, r.x, r.y):
				n += 1
		var d: float = global_position.distance_squared_to(p)
		if n > best_n or (n == best_n and d < best_d):
			best_n = n
			best_d = d
			best_pos = p
	return best_pos


func _cadi_support_point(ally: Node2D, size_mult: float) -> Vector2:
	var riding: bool = _cadi_broom_active or cadi_ride_host_peer != 0
	var flight: float = CadiMath.R_FLIGHT_TIME
	if not riding:
		flight += float(CADI_THROW_RELEASE_FRAME.get(facing, 2)) / CADI_THROW_FPS
	if ally == null:
		return CadiMath.lead_support_target(_cadi_feet(), velocity if _cadi_broom_active else Vector2.ZERO, flight, size_mult)
	var vel: Vector2 = ally.call("predicted_velocity") if ally.has_method("predicted_velocity") else Vector2.ZERO
	return CadiMath.lead_support_target(ally.global_position + CadiMath.FEET_LOCAL * 0.5, vel, flight + CadiMath.LEAD_NET_LAG, size_mult)


func _on_cadi_bottle_land(potion: int, pos: Vector2, opts: Dictionary) -> void:
	if not is_inside_tree():
		return
	var size: float = float(opts.get("size", 1.0))
	if potion == CadiMath.POTION_BOOM:
		CadiMath.spawn_boom(get_tree().current_scene, pos, size)
		var radius: float = CadiMath.BOOM_RADIUS * size
		for e in EnemyQueryScript.candidates(get_tree(), pos, radius + 30.0):
			if not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true or not e.has_method("take_damage"):
				continue
			var body: float = float(e._body_radius) if "_body_radius" in e else 20.0
			if pos.distance_to((e as Node2D).global_position) > radius + body * 0.5:
				continue
			var is_crit: bool = _roll_ability_crit()
			BalanceLogScript.tag(&"s:cadi_patlama")
			e.take_damage(_apply_ability_crit(damage_bonus * CadiMath.BOOM_DAMAGE_RATIO, is_crit), is_crit, 0.0, true)
		return
	CadiMath.spawn_zone(get_tree().current_scene, potion, pos, true, _on_cadi_zone_scan, opts)


func _on_cadi_zone_scan(zone: Node2D, dt: float) -> void:
	if not is_instance_valid(zone) or not is_inside_tree():
		return
	var potion: int = int(zone.get("potion"))
	if potion == CadiMath.POTION_HEAL:
		zone.heal_timer -= dt
		if zone.heal_timer > 0.0:
			return
		zone.heal_timer += CadiMath.HEAL_TICK
		var amount: float = damage_bonus * CadiMath.HEAL_RATIO
		if not is_dead and not is_downed and zone.contains(_cadi_feet()):
			heal(amount, true, &"s:cadi_iksir")
		for rp in get_tree().get_nodes_in_group("remote_allies") + get_tree().get_nodes_in_group(&"healable_npc"):
			if is_instance_valid(rp) and zone.contains((rp as Node2D).global_position + CadiMath.FEET_LOCAL * 0.5):
				_apply_heal_to_ally(rp as Node2D, amount, &"s:cadi_iksir")
		return
	if potion == CadiMath.POTION_SHIELD:
		zone.heal_timer -= dt
		if zone.heal_timer > 0.0:
			return
		zone.heal_timer += CadiMath.HEAL_TICK
		var shield_amount: float = damage_bonus * CadiMath.SHIELD_RATIO
		if not is_dead and not is_downed and item_shield_max > 0.0 and zone.contains(_cadi_feet()):
			heal_shield(shield_amount, true, true, &"s:cadi_kalkan")
		for rp in get_tree().get_nodes_in_group("remote_allies"):
			if not is_instance_valid(rp) or not zone.contains((rp as Node2D).global_position + CadiMath.FEET_LOCAL * 0.5):
				continue
			var ally_max: float = float(rp.get("item_shield_max"))
			if ally_max > 0.0 and float(rp.get("item_shield_hp")) < ally_max:
				_apply_shield_heal_to_ally(rp as Node2D, shield_amount, &"s:cadi_kalkan")
		return
	var hits: Dictionary = zone.hit_ids
	var now: int = Time.get_ticks_msec()
	var r: Vector2 = zone.radius()
	for e in EnemyQueryScript.candidates(get_tree(), zone.global_position, r.x + 30.0):
		if not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true:
			continue
		var body: float = float(e._body_radius) if "_body_radius" in e else 20.0
		if not zone.contains((e as Node2D).global_position, body * 0.5):
			continue
		var id: int = e.get_instance_id()
		match potion:
			CadiMath.POTION_MAD:
				if e.get("is_boss") == true or e.get("is_elite") == true or not e.has_method("apply_madness"):
					continue
				if now - int(hits.get(id, -1000000)) < int(CadiMath.MAD_REAPPLY * 1000.0):
					continue
				hits[id] = now
				BalanceLogScript.on_cc("s:cadi_iksir", "mad", e, CadiMath.MAD_DURATION)
				e.apply_madness(CadiMath.MAD_DURATION)
			CadiMath.POTION_ICE:
				if hits.has(id):
					continue
				hits[id] = now
				if e.has_method("apply_freeze_full"):
					BalanceLogScript.on_cc("s:cadi_iksir", "freeze", e, CadiMath.ICE_FREEZE_TIME)
					e.apply_freeze_full(CadiMath.ICE_FREEZE_TIME)
				_cadi_zone_damage(e, CadiMath.ICE_DAMAGE_RATIO, &"s:cadi_don")
			CadiMath.POTION_FEAR:
				if hits.has(id):
					continue
				hits[id] = now
				if e.has_method("apply_fear"):
					BalanceLogScript.on_cc("s:cadi_iksir", "fear", e, CadiMath.FEAR_TIME)
					e.apply_fear(zone.global_position, CadiMath.FEAR_TIME)
				_cadi_zone_damage(e, CadiMath.FEAR_DAMAGE_RATIO, &"s:cadi_korku")


func _cadi_zone_damage(e: Node, ratio: float, tag: StringName) -> void:
	if not e.has_method("take_damage"):
		return
	var is_crit: bool = _roll_ability_crit()
	BalanceLogScript.tag(tag)
	e.take_damage(_apply_ability_crit(damage_bonus * ratio, is_crit), is_crit, 0.0, true)


func get_cadi_r_hud_state() -> Dictionary:
	if not _is_cadi():
		return {}
	var full: bool = cadi_r_charges >= CadiMath.R_MAX_CHARGES
	var fraction: float = 1.0 if full or _cadi_r_recharge_total <= 0.0 \
		else clampf(1.0 - _cadi_r_recharge_timer / _cadi_r_recharge_total, 0.0, 1.0)
	var p: int = clampi(_cadi_next_potion, 0, CadiMath.POTION_COUNT - 1)
	return {
		"charges": cadi_r_charges,
		"max": CadiMath.R_MAX_CHARGES,
		"fraction": fraction,
		"remaining": 0.0 if full else _cadi_r_recharge_timer,
		"icon": CadiMath.R_ICONS[p],
		"name": Loc.t("%s - sıradaki: %s") % [str(Characters.get_def(CadiMath.CHAR_ID).get("skill3_name", "")), str(CadiMath.POTION_NAMES[p])],
		"desc": "SIRADAKİ - %s: %s

%s" % [str(CadiMath.POTION_NAMES[p]), str(CadiMath.POTION_DESCS[p]), str(Characters.get_def(CadiMath.CHAR_ID).get("skill3_desc", ""))],
		"short_desc": "SIRADAKİ - %s: %s\n\n%s" % [str(CadiMath.POTION_NAMES[p]), str(CadiMath.POTION_DESCS[p]), Characters.short_desc(Characters.get_def(CadiMath.CHAR_ID), "skill3")],
	}


const SkillEvolutionsScript := preload("res://scripts/skill_evolutions.gd")
const EvoAreaScript := preload("res://scripts/evo_area.gd")

const EVO_BUFF_REFRESH_TIME := 1.6
const EVO_KNOCK_INTERVAL := 0.35
const EVO_HADIME_HOLE_CD_MULT := 0.7
const EVO_HADIME_R_EXTRA_DURATION := 5.0
const EVO_HADIME_R_CD_MULT := 0.75
const EVO_HADIME_SPEED_LINE_COLOR := Color(0.55, 0.32, 0.75, 0.7)
const EVO_VAMPIR_Q_CD_MULT := 0.5
const EVO_VAMPIR_E_CD_MULT := 0.75
const EVO_MELEK_KNOCK_DISTANCE := 34.0
const EVO_MELEK_Q_CD_MULT := 0.75
const EVO_MELEK_RANGE_MULT := 1.5
const EVO_MELEK_HEAL_MULT := 1.2
const EVO_MELEK_SECOND_TARGET_RATIO := 0.5
const EVO_MELEK_E_ABSORB := 0.10
const EVO_MELEK_E_DAMAGE_REDUCTION := 0.15
const EVO_MELEK_E_CD_MULT := 0.75
const EVO_MELEK_SHIELD_MULT := 1.25
const EVO_MELEK_E_SPEED := 0.25
const EVO_MELEK_R_CD_MULT := 0.85
const EVO_MELEK_HEAL_SHIELD_POWER := 0.15
const EVO_MELEK_SPEED_LINE_COLOR := Color(0.75, 0.9, 1.0, 0.7)
const EVO_TALON_E_CD_MULT := 0.7
const EVO_TALON_E_ABSORB := 0.15
const EVO_TALON_E_ABSORB_TIME := 3.0
const EVO_TALON_E_STUN_TIME := 2.0
const EVO_TALON_E_AREA_MULT := 1.3
const EVO_TALON_GHOST_ALPHA := 0.45
const EVO_TALON_Q_EXTRA_DURATION := 2.0
const EVO_TALON_SPIN_DAMAGE_RATIO := 0.5
const EVO_TALON_SPIN_HIT_RADIUS := 22.0
const EVO_TALON_SPIN_HIT_INTERVAL := 0.5
const EVO_TALON_SALVO_MOVE_MULT := 1.2
const EVO_TALON_Q_READY_GAP := 0.05
const EVO_TALON_SHARD_RADIUS := FxTalonShatterScript.BOOM_RADIUS
const EVO_TALON_SHARD_RANGE := 260.0
const EVO_TALON_SHARD_FREE_DISTANCE := 90.0
const EVO_TALON_SHARD_DAMAGE_RATIO := 1.5
const EVO_TALON_BLOOD_KILLS := 8
const EVO_TALON_BLOOD_ADD := 1.0
const EVO_TALON_BLOOD_MAX_ADDED := 10.0
const EVO_TALON_BLOOD_TEXT := Color(0.93, 0.56, 0.56)
const FxTalonShatterScript := preload("res://scripts/fx_talon_shatter.gd")
const EVO_TALON_COPY_LIFESTEAL := 0.2
const EVO_ELARA_E_CD_PER_HIT := 0.02
const EVO_ELARA_DASH_DISTANCE := 110.0
const EVO_ELARA_DASH_TIME := 0.18
const EVO_ELARA_INVIS_TIME := 1.5
const EVO_ELARA_TRUE_DAMAGE_RATIO := 0.15
const EVO_ELARA_LIFESTEAL := 0.15
const EVO_ELARA_Q_KNOCK_DISTANCE := 34.0
const EVO_ELARA_Q_EXTRA_DURATION := 2.0
const EVO_ELARA_R_CD_MULT := 0.8
const EVO_ELARA_R_AP_BONUS := 0.2
const KORSAN_MAX_BOMBS_ON_GROUND := 6
const EVO_KORSAN_BOMB_RADIUS_MULT := 1.3
const EVO_KORSAN_BOMB_STUN_TIME := 1.0
const EVO_KORSAN_MAX_BOMB_CHARGES := 5
const EVO_KORSAN_RECHARGE_SPEED_MULT := 1.25
const EVO_KORSAN_MINE_COUNT := 3
const EVO_KORSAN_MINE_DAMAGE_RATIO := 0.3
const EVO_KORSAN_MINE_SLOW := 0.3
const EVO_KORSAN_MINE_LIFETIME := 20.0
const EVO_KORSAN_SHIP_WIDE_MULT := 1.3
const EVO_KORSAN_SHIP_SLOW := 0.5
const EVO_KORSAN_SHIP_SLOW_TIME := 4.0
const EVO_SOVALYE_TAUNT_VULN := 0.10
const EVO_SOVALYE_Q_ABSORB := 0.20
const EVO_SOVALYE_Q_REGEN_MULT := 1.25
const EVO_SOVALYE_Q_EXTRA_DURATION := 2.0
const EVO_SOVALYE_Q_INSTANT_SHIELD := 0.15
const EVO_SOVALYE_E_CD_MULT := 0.75
const EVO_SOVALYE_E_REDIRECT := 0.5
const EVO_SOVALYE_E_DAMAGE_BONUS := 0.20
const EVO_SOVALYE_E_MOVE_MULT := 1.2
const EVO_SOVALYE_RETRIBUTION_RADIUS := 200.0
const EVO_SOVALYE_R_PUSH_RADIUS := 240.0
const EVO_SOVALYE_R_PUSH_DISTANCE := 230.0
const EVO_SOVALYE_R_REFLECT := 0.10
const EVO_SOVALYE_R_WALK_MULT := 0.3
const EVO_MATTHEW_Q_DAMAGE_MULT := 1.3
const EVO_MATTHEW_Q_CD_MULT := 0.7
const EVO_MATTHEW_Q_TARGETS := 10
const EVO_MATTHEW_HASTE_MOVE := 0.3
const EVO_MATTHEW_HASTE_ATTACK := 0.5
const EVO_MATTHEW_E_EXTRA_DURATION := 4.0
const EVO_MATTHEW_FOX_STUN_TIME := 1.0
const EVO_MATTHEW_PATIENCE_TIME := 3.0
const EVO_MATTHEW_PATIENCE_SPEED := 0.15
const EVO_MATTHEW_R_CD_MULT := 0.75
const EVO_MATTHEW_R_SLOW := 0.3
const EVO_MATTHEW_R_SLOW_TIME := 1.5
const EVO_MATTHEW_SPEED_LINE_COLOR := Color(1.0, 0.82, 0.4, 0.55)
const EVO_SHAMAN_Q_CD_MULT := 0.8
const EVO_SHAMAN_Q_LIFESTEAL := 0.05
const EVO_ASSASIN_Q_EXTRA_DURATION := 2.0
const EVO_ASSASIN_Q_AMBUSH_TIME := 7.0
const EVO_ASSASIN_Q_CUT_RATIO := 2.25
const EVO_ASSASIN_Q_SPEED := 0.20
const EVO_ASSASIN_SPEED_LINE_COLOR := Color(0.5, 0.25, 0.8, 0.55)
const EVO_ASSASIN_CLONE_TINT := Color(0.24, 0.1, 0.4, 0.78)
const EVO_ASSASIN_TELEPORT_SOUND := "res://assets/audio/arcane_attack.mp3"
const EVO_ASSASIN_E_MAX_CHARGES := 3
const EVO_ASSASIN_E_KILL_HEAL := 0.02
const EVO_ASSASIN_E_HEAL_KILLS := 5
const EVO_ASSASIN_E_DAMAGE_MULT := 1.3
const EVO_ASSASIN_EVADE_TIME := 0.75
const EVO_ASSASIN_KUNAI_COUNT := 6
const EVO_ASSASIN_KUNAI_DAMAGE_RATIO := 1.0
const EVO_ASSASIN_KUNAI_SPEED := 520.0
const EVO_ASSASIN_KUNAI_RANGE := 250.0
const EVO_ASSASIN_KUNAI_HIT_RADIUS := 16.0
const EVO_ASSASIN_KUNAI_SOUND := "res://assets/audio/assasin_swing2.mp3"
const EVO_ASSASIN_R_CD_MULT := 0.75
const EVO_BUYUCU_Q1_SHIELD_RATIO := 0.10
const EVO_BUYUCU_Q1_COOLDOWN := 10.0
const EVO_BUYUCU_Q2_SPEED := 0.20
const EVO_BUYUCU_Q2_TIME := 2.0
const EVO_BUYUCU_SPEED_LINE_COLOR := Color(0.72, 0.45, 1.0, 0.6)
const EVO_BUYUCU_ALL_CD_MULT := 0.85
const EVO_BUYUCU_COST_MULT := 0.75
const EVO_BUYUCU_ENCHANT_EVERY := 5
const EVO_BUYUCU_ENCHANT_POWER := 1.25
const EVO_BUYUCU_ARCANE_BLAST_RATIO := 0.75
const EVO_BUYUCU_ARCANE_BLAST_RADIUS := 52.5
const EVO_BUYUCU_TORNADO_VULN := 0.20
const EVO_BUYUCU_TORNADO_VULN_TIME := 2.0
const EVO_BUYUCU_E_CD_MULT := 0.8
const EVO_BUYUCU_E_RATIO_MULT := 1.3
const EVO_BUYUCU_ARCANE_PUSH := 45.0
const EVO_BUYUCU_TORNADO_STUN := 1.0
const EVO_BUYUCU_ARCANE_BOUNCES := 7
const EVO_BUYUCU_TORNADO_COUNT := 5
const EVO_BUYUCU_NOVA_PUSH_MARGIN := 24.0
const EVO_BUYUCU_NOVA_PUSH_MIN := 50.0
const EVO_BUYUCU_METEOR_RATE_MULT := 1.3
const EVO_BUYUCU_CRATER_TIME := 5.0
const EVO_BUYUCU_CRATER_DPS_RATIO := 0.30
const EVO_BUYUCU_CRATER_BURN_TIME := 3.0
const EVO_BUYUCU_CRATER_RADIUS_RATIO := 0.8
const EVO_BUYUCU_NOVA_FREEZE_TIME := 3.0
const EVO_BUYUCU_NOVA_FREEZE_MAX_DELAY := 0.75

static var _evo_scene_cache: Dictionary = {}

static func _evo_scene(path: String) -> PackedScene:
	if not _evo_scene_cache.has(path):
		_evo_scene_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _evo_scene_cache[path]

var FxEvoGainScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_gain.tscn")
var FxEvoHadimeCurseBurstScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_curse_burst.tscn")
var FxEvoHadimeHoleBurstScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_hole_burst.tscn")
var FxEvoBloodShieldScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_blood_shield.tscn")
var FxEvoBatSwoopScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_bat_swoop.tscn")
var FxEvoBloodBurstScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_blood_burst.tscn")
var FxEvoHealPulseScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_heal_pulse.tscn")
var FxEvoCooldownResetScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_cooldown_reset.tscn")
var FxEvoTalonWardScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_talon_ward.tscn")
var FxEvoSpinSparkScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_spin_spark.tscn")
var FxEvoVanishScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_vanish.tscn")
var FxEvoShieldRefillScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_shield_refill.tscn")
var FxEvoReflectSparkScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_reflect_spark.tscn")
var FxEvoShockwaveScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_shockwave.tscn")
var FxEvoRetributionScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_retribution.tscn")
var FxEvoShadowPuffScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_shadow_puff.tscn")
var FxEvoAssasinEvadeScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_assasin_evade.tscn")
var FxEvoKunaiHitScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_kunai_hit.tscn")
var FxBuyucuSurgeWaveScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_buyucu_surge_wave.tscn")
var FxEvoBuyucuEnchantScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_buyucu_enchant.tscn")

var skill_evolutions: Dictionary = {}
var elara_focus_total: bool:
	get:
		return has_evo("elara_qf")
var _evo_buffs: Dictionary = {}
var _evo_hit_cd: Dictionary = {}
var _evo_speed_line_timer: float = 0.0
var _hadime_speed_line_timer: float = 0.0
var _melek_q_ally_target2: Node2D = null
var _melek_heal_ally2_aura_on: bool = false
var _evo_talon_absorb_until_msec: int = 0
var _evo_talon_ghost_dash: bool = false
var _evo_talon_spin_hit_cd: Dictionary = {}
var _evo_talon_ward_fx: Node = null
var _evo_elara_invis_timer: float = 0.0
var _evo_elara_r_ap_bonus: float = 0.0
var _evo_dash_lock: bool = false
var _sovalye_retribution_active: bool = false
var _sovalye_retribution_accum: float = 0.0
var _assasin_clone: Variant = null
const EVO_OAKLEY_Q_CD_MULT := 0.75
const EVO_OAKLEY_Q_STING_INTERVAL := 0.7
const EVO_OAKLEY_Q_RANGE_MULT := 1.3
const EVO_OAKLEY_Q_EXTRA_DURATION := 3.0
const EVO_OAKLEY_E_CD_MULT := 0.75
const EVO_OAKLEY_E_DAMAGE_RATIO := 0.50
const EVO_OAKLEY_E_VINE_COUNT := 5
const EVO_OAKLEY_E_ROOT_DURATION := 3.5
const EVO_OAKLEY_E_BOSS_SLOW := 0.50
const EVO_OAKLEY_E_VULN := 0.25
const EVO_OAKLEY_R_EXTRA_DURATION := 4.0
const EVO_OAKLEY_R_ZONE_MULT := 1.25
const EVO_OAKLEY_R_FRUIT_MULT := 1.4
const EVO_OAKLEY_R_FLOWER_COUNT := 6
var _evo_assasin_evade_until_msec: int = 0
var _evo_buyucu_q1_ready_msec: int = 0
var _evo_buyucu_speed_until_msec: int = 0
var _buyucu_enchant_counter: int = 0
var _buyucu_enchanted: Dictionary = {}
var _buyucu_cast_power: float = 1.0


func has_evo(evo_id: String) -> bool:
	return skill_evolutions.has(evo_id)


func get_skill_evolution_ids() -> Array:
	var ids: Array = skill_evolutions.keys()
	ids.sort()
	return ids


func get_evolution_progress(slot: String) -> Vector2i:
	var total: int = SkillEvolutionsScript.slot_list(GameManager.selected_char_id, slot, not NetworkManager.net_active(self)).size()
	return Vector2i(SkillEvolutionsScript.owned_count(GameManager.selected_char_id, slot, skill_evolutions), total)


var evo_points: int = 0
signal evo_points_changed(points: int)


func add_evo_point(n: int = 1) -> void:
	evo_points = maxi(0, evo_points + n)
	evo_points_changed.emit(evo_points)


func next_evolution(slot: String) -> Dictionary:
	return SkillEvolutionsScript.next_in_slot(GameManager.selected_char_id, slot, skill_evolutions, GameManager.team_level, not NetworkManager.net_active(self))


func can_upgrade_evolution(slot: String) -> bool:
	return evo_points > 0 and not is_dead and not next_evolution(slot).is_empty()


func upgrade_evolution(slot: String) -> bool:
	if not can_upgrade_evolution(slot):
		return false
	var nxt: Dictionary = next_evolution(slot)
	evo_points -= 1
	apply_skill_evolution(str(nxt["id"]))
	evo_points_changed.emit(evo_points)
	return true


func any_evolution_upgradable() -> bool:
	for slot in SkillEvolutionsScript.SLOTS:
		if can_upgrade_evolution(slot):
			return true
	return false


static func evo_ctrl_held() -> bool:
	return not MobileUIScript.enabled and Input.is_key_pressed(KEY_CTRL)


func apply_skill_evolution(evo_id: String, quiet: bool = false) -> void:
	if evo_id == "" or skill_evolutions.has(evo_id):
		return
	var def: Dictionary = SkillEvolutionsScript.find(evo_id)
	if def.is_empty():
		return
	skill_evolutions[evo_id] = true
	match evo_id:
		"korsan_e1":
			if korsan_bomb_charges < get_korsan_max_bomb_charges() and _korsan_bomb_recharge_timer <= 0.0:
				_korsan_bomb_recharge_timer = _korsan_bomb_recharge_time()
		"korsan_q2":
			korsan_leap_charges = mini(korsan_leap_charges + 1, get_korsan_leap_max_charges())
		"vampir_r1":
			if is_instance_valid(_vampir_swarm) and _vampir_swarm.has_method("set_bat_count"):
				_vampir_swarm.set_bat_count(_vampir_bat_count())
		"assasin_e1":
			if assasin_dash2_charges < get_assasin_dash2_max_charges() and _assasin_dash2_recharge_timer <= 0.0:
				_assasin_dash2_recharge_timer = _assasin_dash2_recharge_time()
	if quiet:
		return
	var final_tag: String = " (FİNAL)" if bool(def.get("final", false)) else ""
	_spawn_floating_text(Loc.t("EVRİM: %s%s") % [str(def.get("name", "")), final_tag], Color(0.86, 0.62, 1.0), true, -58.0)
	_play_local_fx(FxEvoGainScene)


func _evo_timing(skill_id: int, base: Dictionary) -> Dictionary:
	if skill_evolutions.is_empty():
		return base
	var cd_mult: float = 1.0
	var dur_add: float = 0.0
	match GameManager.selected_char_id:
		14:
			if skill_id == 47 and has_evo("hadime_e4"):
				cd_mult *= EVO_HADIME_HOLE_CD_MULT
			elif skill_id == 48:
				if has_evo("hadime_r1"):
					dur_add += EVO_HADIME_R_EXTRA_DURATION
				if has_evo("hadime_r2"):
					cd_mult *= EVO_HADIME_R_CD_MULT
		13:
			if skill_id == 40 and has_evo("vampir_q2"):
				cd_mult *= EVO_VAMPIR_Q_CD_MULT
			elif skill_id == 41 and has_evo("vampir_e3"):
				cd_mult *= EVO_VAMPIR_E_CD_MULT
		10:
			if skill_id == 1 and has_evo("melek_q2"):
				cd_mult *= EVO_MELEK_Q_CD_MULT
			elif skill_id == 10 and has_evo("melek_e2"):
				cd_mult *= EVO_MELEK_E_CD_MULT
			elif skill_id == 32 and has_evo("melek_r1"):
				cd_mult *= EVO_MELEK_R_CD_MULT
		2:
			if skill_id == 33:
				if has_evo("oakley_q1"):
					cd_mult *= EVO_OAKLEY_Q_CD_MULT
				if has_evo("oakley_q3"):
					dur_add += EVO_OAKLEY_Q_EXTRA_DURATION
			elif skill_id == 10 and has_evo("oakley_e1"):
				cd_mult *= EVO_OAKLEY_E_CD_MULT
			elif skill_id == 39 and has_evo("oakley_r1"):
				dur_add += EVO_OAKLEY_R_EXTRA_DURATION
		1:
			if skill_id == 38 and has_evo("talon_e2"):
				cd_mult *= EVO_TALON_E_CD_MULT
			elif skill_id == 36 and has_evo("talon_q2"):
				dur_add += EVO_TALON_Q_EXTRA_DURATION
		8:
			if skill_id == 11 and has_evo("elara_q4"):
				dur_add += EVO_ELARA_Q_EXTRA_DURATION
			elif skill_id == 31 and has_evo("elara_r1"):
				cd_mult *= EVO_ELARA_R_CD_MULT
		7:
			if skill_id == 45 and has_evo("sovalye_q4"):
				dur_add += EVO_SOVALYE_Q_EXTRA_DURATION
			elif skill_id == 29 and has_evo("sovalye_e1"):
				cd_mult *= EVO_SOVALYE_E_CD_MULT
		3:
			if skill_id == 43 and has_evo("matthew_q4"):
				cd_mult *= EVO_MATTHEW_Q_CD_MULT
			elif skill_id == MatthewLightning.E_SKILL_ID and has_evo("matthew_e2"):
				dur_add += MatthewLightning.EVO_BALL_EXTRA_DURATION
			elif skill_id == 9 and has_evo("matthew_r2"):
				cd_mult *= EVO_MATTHEW_R_CD_MULT
		16:
			if skill_id == 56 and has_evo("pembe_r2"):
				cd_mult *= PembeMath.EVO_R_CD_MULT
		17:
			if skill_id == DemirciMath.Q_SKILL_ID and has_evo("demirci_q4"):
				cd_mult *= DemirciMath.EVO_Q4_COOLDOWN / DemirciMath.Q_COOLDOWN
			elif skill_id == DemirciMath.E_SKILL_ID:
				if has_evo("demirci_e2"):
					dur_add += DemirciMath.EVO_E2_DURATION - DemirciMath.E_DURATION
				if has_evo("demirci_e4"):
					cd_mult *= DemirciMath.EVO_E4_COOLDOWN / DemirciMath.E_COOLDOWN
		18:
			if skill_id == ArashiMath.Q_SKILL_ID and has_evo("arashi_q3"):
				cd_mult *= ArashiMath.EVO_Q3_COOLDOWN / ArashiMath.Q_COOLDOWN
			elif skill_id == ArashiMath.E_SKILL_ID and has_evo("arashi_e2"):
				cd_mult *= ArashiMath.EVO_E2_COOLDOWN / ArashiMath.E_COOLDOWN
			elif skill_id == ArashiMath.R_SKILL_ID and has_evo("arashi_r1"):
				dur_add += ArashiMath.EVO_R1_DURATION - ArashiMath.R_DURATION
		20:
			if skill_id == NinjaMath.Q_SKILL_ID:
				if has_evo("ninja_q3"):
					cd_mult *= NinjaMath.EVO_Q3_COOLDOWN / NinjaMath.Q_COOLDOWN
				if has_evo("ninja_q4"):
					dur_add += NinjaMath.EVO_Q4_GAS_TIME - NinjaMath.Q_GAS_TIME
			elif skill_id == NinjaMath.E_SKILL_ID and has_evo("ninja_e3"):
				cd_mult *= NinjaMath.EVO_E3_COOLDOWN / NinjaMath.E_COOLDOWN
			elif skill_id == NinjaMath.R_SKILL_ID and has_evo("ninja_r2"):
				cd_mult *= NinjaMath.EVO_R2_COOLDOWN / NinjaMath.R_COOLDOWN
		9:
			if skill_id == KorsanLeap.SKILL_ID and has_evo("korsan_q4"):
				cd_mult *= KorsanLeap.EVO_COOLDOWN_MULT
		12:
			if skill_id == 27 and has_evo("shaman_q3"):
				cd_mult *= EVO_SHAMAN_Q_CD_MULT
		5:
			if skill_id == 30 and has_evo("assasin_q1"):
				dur_add += EVO_ASSASIN_Q_EXTRA_DURATION
			elif skill_id == 16 and has_evo("assasin_r2"):
				cd_mult *= EVO_ASSASIN_R_CD_MULT
		4:
			if (skill_id == 3 or (skill_id >= 22 and skill_id <= 25)) and has_evo("buyucu_q3"):
				cd_mult *= EVO_BUYUCU_ALL_CD_MULT
			if (skill_id == 22 or skill_id == 24) and has_evo("buyucu_e2"):
				cd_mult *= EVO_BUYUCU_E_CD_MULT
	if cd_mult == 1.0 and dur_add == 0.0:
		return base
	var t: Dictionary = base.duplicate()
	if cd_mult != 1.0:
		t["cooldown"] = float(t.get("cooldown", 0.0)) * cd_mult
	if dur_add != 0.0:
		t["duration"] = float(t.get("duration", 0.0)) + dur_add
	return t


func _evo_skill_free(slot: String) -> bool:
	if skill_evolutions.is_empty():
		return false
	match GameManager.selected_char_id:
		14:
			return _hadime_nightmare_active and has_evo("hadime_rf")
		3:
			return slot == "skill" and has_evo("matthew_q2")
		8:
			return slot == "skill3" and has_evo("elara_rf")
		10:
			return slot == "skill3" and has_evo("melek_r1")
	return false


func _evo_damage_taken_mult() -> float:
	var m: float = 1.0
	if paladin_guard_active:
		m *= 1.0 - PALADIN_BARRIER_DAMAGE_REDUCTION
	var red: float = _evo_buff("dmg_red")
	if red > 0.0:
		m *= 1.0 - red
	return m


func _evo_absorb_bonus() -> float:
	var b: float = _evo_buff("absorb")
	if Time.get_ticks_msec() < _evo_talon_absorb_until_msec:
		b += EVO_TALON_E_ABSORB
	return b


func _evo_absorb_over_cap() -> float:
	if skill_state == "active" and get_skill_character_id() == 45 and has_evo("sovalye_q2"):
		return EVO_SOVALYE_Q_ABSORB
	return 0.0


func _evo_move_mult() -> float:
	if paladin_zone_active and has_evo("sovalye_rf"):
		return EVO_SOVALYE_R_WALK_MULT
	return 1.0


func _matthew_ult_move_mult() -> float:
	return MatthewLightning.ult_speed_mult(_matthew_ult_time) if matthew_dome_active else 1.0


func _evo_move_bonus() -> float:
	var b: float = _evo_buff("speed")
	b += _matthew_momentum
	if _assasin_invis_active():
		b += ASSASIN_STEP_SPEED + (EVO_ASSASIN_Q_SPEED if has_evo("assasin_q4") else 0.0)
	if Time.get_ticks_msec() < _evo_buyucu_speed_until_msec:
		b += EVO_BUYUCU_Q2_SPEED
	return b


var evo_hit_lifesteal: float = 0.0


func get_shaman_totem_lifesteal() -> float:
	return EVO_SHAMAN_Q_LIFESTEAL if has_evo("shaman_q4") else 0.0


func _evo_lifesteal_bonus() -> float:
	if elara_true_damage_active and has_evo("elara_q2"):
		return EVO_ELARA_LIFESTEAL
	return 0.0


func apply_evo_buff(key: String, value: float, duration: float) -> void:
	if is_dead or value <= 0.0 or duration <= 0.0:
		return
	_evo_buffs[key] = [value, Time.get_ticks_msec() + int(duration * 1000.0)]


func _evo_buff(key: String) -> float:
	var b: Variant = _evo_buffs.get(key)
	if b == null:
		return 0.0
	if Time.get_ticks_msec() > int(b[1]):
		_evo_buffs.erase(key)
		return 0.0
	return float(b[0])


func _evo_give_buff(target: Variant, key: String, value: float, duration: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	if target == self:
		apply_evo_buff(key, value, duration)
		return
	if not ("peer_id" in target) or not NetworkManager.net_active(self):
		return
	var peer: int = int(target.get("peer_id"))
	if peer > 0:
		NetworkManager.sync_evo_buff.rpc(peer, key, value, duration)
		NetworkManager.report_support(peer, duration)


const MELEK_SELF_SHARE_WITH_ALLY := 0.5
func _melek_self_amount_mult(ally_receives: bool) -> float:
	if GameManager.selected_char_id != 10:
		return 1.0
	return MELEK_SELF_SHARE_WITH_ALLY if ally_receives else 1.0


func _ally_has_missing_health(target: Variant) -> bool:
	if target == null or not is_instance_valid(target) or _ally_is_down(target):
		return false
	if not ("health" in target) or not ("max_health" in target):
		return false
	return float(target.health) < float(target.max_health)


func _melek_bond_holds(target: Variant, base_range: float, unbreakable_evo: String) -> bool:
	if target == null or not is_instance_valid(target) or _ally_is_down(target):
		return false
	if has_evo(unbreakable_evo):
		return true
	return global_position.distance_to((target as Node2D).global_position) <= base_range


func _melek_refresh_q_buffs() -> void:
	if not has_evo("melek_q1") or skill_state != "active":
		return
	apply_evo_buff("knock", EVO_MELEK_KNOCK_DISTANCE, EVO_BUFF_REFRESH_TIME)
	for ally in [_oakley_q_ally_target, _melek_q_ally_target2]:
		if _melek_bond_holds(ally, OAKLEY_Q_RANGE, "melek_q3"):
			_evo_give_buff(ally, "knock", EVO_MELEK_KNOCK_DISTANCE, EVO_BUFF_REFRESH_TIME)


func _melek_refresh_e_buffs(ally_bonded: bool) -> void:
	var armor: bool = has_evo("melek_e1")
	var speed_buff: bool = has_evo("melek_ef")
	if not armor and not speed_buff:
		return
	var targets: Array = [self]
	if ally_bonded:
		targets.append(_oakley_e_ally_target)
	for t in targets:
		if armor:
			_evo_give_buff(t, "absorb", EVO_MELEK_E_ABSORB, EVO_BUFF_REFRESH_TIME)
			_evo_give_buff(t, "dmg_red", EVO_MELEK_E_DAMAGE_REDUCTION, EVO_BUFF_REFRESH_TIME)
		if speed_buff:
			_evo_give_buff(t, "speed", EVO_MELEK_E_SPEED, EVO_BUFF_REFRESH_TIME)


func _evo_reset_cooldown(slot: String) -> void:
	match slot:
		"skill":
			if skill_state == "cooldown":
				skill_timer = 0.0
		"skill2":
			if skill2_state == "cooldown":
				skill2_timer = 0.0
		"skill3":
			if skill3_state == "cooldown":
				skill3_timer = 0.0


func evo_weapon_hit(weapon: Node, target: Node2D, dmg: float, dir: Vector2) -> void:
	_kelebek_on_weapon_hit(weapon, target)
	if skill_evolutions.is_empty() and _evo_buffs.is_empty():
		return
	if not is_instance_valid(target) or target.get("is_dead") == true:
		return
	var push_dir: Vector2 = dir if dir.length() > 0.01 else (target.global_position - global_position)
	var knock: float = _evo_buff("knock")
	if elara_true_damage_active and has_evo("elara_q3"):
		knock = maxf(knock, EVO_ELARA_Q_KNOCK_DISTANCE)
	if knock > 0.0 and target.has_method("apply_skill_push") and _evo_hit_ready(target, "knock", EVO_KNOCK_INTERVAL):
		target.apply_skill_push(push_dir.normalized(), knock)
	if elara_true_damage_active and has_evo("elara_q1") and dmg > 0.0 and target.has_method("take_damage"):
		BalanceLogScript.tag(&"s:elara_gercek_hasar")
		target.take_damage(dmg * EVO_ELARA_TRUE_DAMAGE_RATIO, false, 1.0)
	if matthew_dome_active and has_evo("matthew_rf") and target.has_method("apply_slow") and _evo_hit_ready(target, "slow", 0.5):
		BalanceLogScript.on_cc("s:matthew_kubbe", "slow", target, EVO_MATTHEW_R_SLOW_TIME)
		target.apply_slow(EVO_MATTHEW_R_SLOW, EVO_MATTHEW_R_SLOW_TIME)
	if _talon_mirror_form_active and has_evo("talon_rf") and _talon_mirror_copies.has(weapon) \
			and health < max_health and randf() < EVO_TALON_COPY_LIFESTEAL:
		health = minf(max_health, health + 1.0)
		health_changed.emit(health, max_health)


func _evo_hit_ready(target: Node, kind: String, interval: float) -> bool:
	var key: String = "%d:%s" % [target.get_instance_id(), kind]
	var now: int = Time.get_ticks_msec()
	if now < int(_evo_hit_cd.get(key, 0)):
		return false
	if _evo_hit_cd.size() > 512:
		_evo_hit_cd.clear()
	_evo_hit_cd[key] = now + int(interval * 1000.0)
	return true


func _evo_world_fx(scene: PackedScene, pos: Vector2, radius: float = 0.0, rot: float = 0.0, throttle_key: String = "", throttle: float = 0.0) -> void:
	if scene == null or not is_inside_tree() or get_tree().current_scene == null:
		return
	var fx: Node2D = scene.instantiate() as Node2D
	if fx == null:
		return
	fx.rotation = rot
	get_tree().current_scene.add_child(fx)
	fx.global_position = pos
	if radius > 0.0 and fx.has_method("setup"):
		fx.call("setup", radius, Color.WHITE)
	if not NetworkManager.net_active(self):
		return
	if throttle_key != "" and NetworkManager.should_throttle(throttle_key, throttle):
		return
	var data: Dictionary = {"scene_path": scene.resource_path, "rotation": rot}
	if radius > 0.0:
		data["radius"] = radius
	NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "hitscan_impact", pos, data)


func get_talon_ward_radius() -> float:
	if _talon_weapon_salvo_active and has_evo("talon_qf") and not is_dead:
		return maxf(TalonFormationMath.SALVO_WARD_RADIUS * absf(global_scale.x), get_enchant_ward_radius())
	return get_enchant_ward_radius()


var _enchant_ward_radius: float = 0.0
var _enchant_ward_until_msec: int = 0


func set_enchant_ward(radius: float, dur: float) -> void:
	var now: int = Time.get_ticks_msec()
	if now < _enchant_ward_until_msec:
		radius = maxf(radius, _enchant_ward_radius)
	_enchant_ward_radius = radius
	_enchant_ward_until_msec = now + int(dur * 1000.0)


func get_enchant_ward_radius() -> float:
	if is_dead or Time.get_ticks_msec() >= _enchant_ward_until_msec:
		return 0.0
	return _enchant_ward_radius


func _process_talon_spin_hits(_delta: float) -> void:
	var icons: Array = _talon_iconed_weapons()
	if icons.is_empty():
		return
	var now: int = Time.get_ticks_msec()
	if _evo_talon_spin_hit_cd.size() > 512:
		_evo_talon_spin_hit_cd.clear()
	for w in icons:
		var wp: Vector2 = (w as Node2D).global_position
		for e in Enemy.get_enemies_near(get_tree(), wp, EVO_TALON_SPIN_HIT_RADIUS):
			if not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("take_damage"):
				continue
			var key: String = "%d:%d" % [e.get_instance_id(), w.get_instance_id()]
			if now < int(_evo_talon_spin_hit_cd.get(key, 0)):
				continue
			_evo_talon_spin_hit_cd[key] = now + int(EVO_TALON_SPIN_HIT_INTERVAL * 1000.0)
			var is_crit: bool = _roll_ability_crit()
			var spin_ratio: float = EVO_TALON_SPIN_DAMAGE_RATIO * (TalonFormationMath.DOME_SPIN_ADVANTAGE if talon_dome_spin else 1.0)
			BalanceLogScript.tag(&"s:talon_spin")
			e.take_damage(_apply_ability_crit(damage_bonus * spin_ratio, is_crit), is_crit, 0.0, true)
			_evo_world_fx(FxEvoSpinSparkScene, e.global_position, 0.0, (e.global_position - global_position).angle(), "talon_spin_spark", 0.1)


func _elara_evo_dash() -> void:
	var input_dir: Vector2 = _in_move()
	var dir: Vector2 = input_dir if input_dir.length() > 0.1 else _facing_to_vector(facing)
	dir = dir.normalized()
	var start_pos: Vector2 = global_position
	var end_pos: Vector2 = start_pos
	for i in range(1, 9):
		var p: Vector2 = start_pos + dir * EVO_ELARA_DASH_DISTANCE * (float(i) / 8.0)
		if GameManager.is_position_blocked_by_walls(p):
			break
		end_pos = p
	end_pos = IslandSafety.safe_dash_end(start_pos, end_pos)
	if end_pos.distance_to(start_pos) < 4.0:
		return
	_evo_dash_lock = true
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.set_trans(Tween.TRANS_QUART)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_method(func(f: float) -> void:
		if is_instance_valid(self):
			global_position = start_pos.lerp(end_pos, f)
	, 0.0, 1.0, EVO_ELARA_DASH_TIME)
	await tw.finished
	if is_instance_valid(self):
		_evo_dash_lock = false


func _korsan_on_bomb_exploded(pos: Vector2, radius: float) -> void:
	var my_peer: int = multiplayer.get_unique_id() if NetworkManager.net_active(self) else 0
	if has_evo("korsan_ef"):
		var base_ang: float = randf() * TAU
		for i in range(EVO_KORSAN_MINE_COUNT):
			var ang: float = base_ang + TAU * float(i) / float(EVO_KORSAN_MINE_COUNT) + randf_range(-0.35, 0.35)
			var d: float = randf_range(radius * 0.35, radius * 0.7)
			var mine_pos: Vector2 = pos + Vector2(cos(ang), sin(ang) * 0.8) * d
			if GameManager.is_position_blocked_by_forest(mine_pos):
				mine_pos = pos
			EvoAreaScript.spawn(get_tree(), "korsan_mine", mine_pos, {
				"dmg": damage_bonus * EVO_KORSAN_MINE_DAMAGE_RATIO,
				"slow": EVO_KORSAN_MINE_SLOW,
				"duration": EVO_KORSAN_MINE_LIFETIME,
				"peer": my_peer,
			}, true)


func _sovalye_retribution_explode() -> void:
	var total: float = _sovalye_retribution_accum
	_sovalye_retribution_accum = 0.0
	if total < 1.0 or is_dead or not is_inside_tree():
		return
	for e in Enemy.get_enemies_near(get_tree(), global_position, EVO_SOVALYE_RETRIBUTION_RADIUS):
		if is_instance_valid(e) and e.get("is_dead") != true and e.has_method("take_damage"):
			BalanceLogScript.tag(&"s:sovalye_misilleme")
			e.take_damage(total, false, 0.0, true)
	_evo_world_fx(FxEvoRetributionScene, global_position, EVO_SOVALYE_RETRIBUTION_RADIUS)
	_spawn_floating_text(Loc.t("İNTİKAM %d") % int(round(total)), Color(1.0, 0.82, 0.35), true, -58.0)
	_play_skill_sfx("sovalye_taunt", 0.75)


const EVO_ASSASIN_FEET_LOCAL_Y := 30.0


func _assasin_invis_active() -> bool:
	return is_invisible and skill_state == "active" and get_skill_character_id() == 30


func _assasin_place_clone() -> void:
	_assasin_remove_clone()
	if not is_inside_tree() or not is_instance_valid(anim) or anim.sprite_frames == null or anim.sprite_frames.resource_path.is_empty():
		return
	var clip: String = "idle_" + facing
	if not anim.sprite_frames.has_animation(clip):
		clip = String(anim.animation)
	var my_peer: int = multiplayer.get_unique_id() if NetworkManager.net_active(self) else 0
	_assasin_clone = EvoAreaScript.spawn(get_tree(), "assasin_clone", global_position, {
		"frames": anim.sprite_frames.resource_path,
		"anim": clip,
		"flip": anim.flip_h,
		"scale": anim.global_scale,
		"offset": anim.offset,
		"rel": anim.global_position - global_position,
		"ground": to_global(Vector2(0.0, EVO_ASSASIN_FEET_LOCAL_Y)) - global_position,
		"tint": EVO_ASSASIN_CLONE_TINT,
		"duration": _skill_duration + 1.0,
		"peer": my_peer,
	}, true)
	if is_instance_valid(_assasin_clone):
		(_assasin_clone as Node).set_meta("indoors", is_indoors)
	_toggle_mark_opened("skill")


func _assasin_remove_clone() -> void:
	var c: Variant = _assasin_clone
	_assasin_clone = null
	if not is_instance_valid(c):
		return
	var area_id: int = int(c.get("area_id"))
	if NetworkManager.net_active(self) and area_id != 0:
		NetworkManager.broadcast_evo_area_end.rpc(area_id, (c as Node2D).global_position)
	c.call("_pop")


func _assasin_clone_ready() -> bool:
	return has_evo("assasin_qf") and is_instance_valid(_assasin_clone) and not is_dead and not is_downed \
		and Time.get_ticks_msec() >= _assasin_dash2_moving_until_msec \
		and bool((_assasin_clone as Node).get_meta("indoors", false)) == is_indoors


func _assasin_teleport_to_clone() -> void:
	var c: Variant = _assasin_clone
	if not is_instance_valid(c):
		return
	var from: Vector2 = global_position
	var to: Vector2 = (c as Node2D).global_position
	_assasin_remove_clone()
	_evo_world_fx(FxEvoShadowPuffScene, from)
	global_position = to
	reset_physics_interpolation()
	_knockback_velocity = Vector2.ZERO
	_assasin_step_from = to
	_assasin_step_cut_line(from, to, true)
	_play_networked_sound(EVO_ASSASIN_TELEPORT_SOUND, 1.35, -6.0)
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "teleport_snap", to, {})


func _assasin_evade_dodge() -> float:
	return 1.0 if Time.get_ticks_msec() < _evo_assasin_evade_until_msec else 0.0


func _assasin_mark_dash_kill(e: Node) -> void:
	if e.has_method("apply_element"):
		e.apply_element("evo_kill", {"dur": ASSASIN_DASH2_KILL_FLAG_TIME, "event": "assasin_dash_kill"})


func _assasin_dash2_on_kill() -> void:
	if has_evo("assasin_e2") and _assasin_dash2_heals_left > 0:
		_assasin_dash2_heals_left -= 1
		heal(max_health * EVO_ASSASIN_E_KILL_HEAL, true, &"s:assasin_dash2")
	if _assasin_dash2_refund_left <= 0.0 or assasin_dash2_charges >= get_assasin_dash2_max_charges():
		return
	var refund: float = minf(ASSASIN_DASH2_KILL_REFUND, _assasin_dash2_refund_left)
	_assasin_dash2_refund_left -= refund
	_assasin_dash2_recharge_timer = maxf(0.001, _assasin_dash2_recharge_timer - refund)


func _assasin_throw_kunai(dir: Vector2) -> void:
	var my_peer: int = multiplayer.get_unique_id() if NetworkManager.net_active(self) else 0
	EvoAreaScript.spawn(get_tree(), "assasin_kunai", global_position, {
		"count": EVO_ASSASIN_KUNAI_COUNT,
		"angle": dir.angle(),
		"speed": EVO_ASSASIN_KUNAI_SPEED,
		"range": EVO_ASSASIN_KUNAI_RANGE,
		"dmg": damage_bonus * EVO_ASSASIN_KUNAI_DAMAGE_RATIO,
		"hit_radius": EVO_ASSASIN_KUNAI_HIT_RADIUS,
		"peer": my_peer,
	}, true, self)
	_play_networked_sound(EVO_ASSASIN_KUNAI_SOUND, 1.45, -5.0)


func evo_area_hit(e: Node, dmg: float, kind: String, dir: Vector2) -> void:
	if not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("take_damage"):
		return
	if kind == "assasin_kunai":
		_assasin_mark_dash_kill(e)
	var is_crit: bool = _roll_ability_crit()
	BalanceLogScript.tag(&"s:assasin_pasif" if kind == "assasin_blades" else StringName("s:evo_" + kind))
	e.take_damage(_apply_ability_crit(dmg, is_crit), is_crit, 0.0, true)
	if e is Node2D:
		var rot: float = dir.angle() if dir.length() > 0.01 else randf() * TAU
		_evo_world_fx(FxEvoKunaiHitScene, (e as Node2D).global_position, 0.0, rot, "assasin_evo_hit", 0.06)
		if kind == "assasin_blades" and e.get("is_dead") != true and e.has_method("apply_fear"):
			BalanceLogScript.on_cc("s:assasin_pasif", "fear", e, ASSASIN_DECOY_FEAR_TIME)
			e.apply_fear((e as Node2D).global_position - dir.normalized() * 100.0, ASSASIN_DECOY_FEAR_TIME)


func get_rejoin_snapshot() -> Dictionary:
	return {
		"gm": GameManager.capture_run_state(), "level": level, "upgrades": upgrade_log.duplicate(true),
		"evos": skill_evolutions.keys(), "evo_pts": evo_points, "hp": health, "max_hp": max_health, "shield": item_shield_hp,
		"pos": global_position, "indoors": is_indoors, "char": GameManager.selected_char_id,
		"dmg_dealt": match_damage_dealt, "dmg_taken": match_damage_taken, "boons": team_boons.duplicate(true),
	}


func restore_from_rejoin_snapshot(snap: Dictionary, team_level: int) -> int:
	var snap_level: int = int(snap.get("level", 1))
	match_damage_dealt = maxf(match_damage_dealt, float(snap.get("dmg_dealt", 0.0)))
	match_damage_taken = maxf(match_damage_taken, float(snap.get("dmg_taken", 0.0)))
	for lvl in range(2, team_level + 1):
		on_team_leveled_up(lvl)
	level = maxi(level, team_level)
	var log_copy: Array = (snap.get("upgrades", []) as Array).duplicate(true)
	upgrade_log.clear()
	upgrade_counts.clear()
	for entry in log_copy:
		apply_upgrade(str((entry as Array)[0]), int((entry as Array)[1]))
	team_boons = (snap.get("boons", {}) as Dictionary).duplicate(true)
	for evo_id in (snap.get("evos", []) as Array):
		apply_skill_evolution(str(evo_id), true)
	evo_points = maxi(evo_points, int(snap.get("evo_pts", 0)))
	_rebuild_item_counts()
	for e in GameManager.owned_items:
		_apply_item_stats(str((e as Dictionary).get("key", "")), 1.0)
	_item_after_inventory_change()
	refresh_shield_stats()
	var missed: int = 0
	var cards_pool: Array = ((load("res://scripts/level_up_screen.gd") as GDScript).get_script_constant_map().get("UPGRADES", []) as Array)
	for lvl in range(snap_level + 1, team_level + 1):
		missed += 1
		GameManager.gold += GameManager.LEVEL_UP_GOLD_REWARD
		var picked_evo: bool = false
		if SkillEvolutionsScript.has_evolutions(GameManager.selected_char_id) and SkillEvolutionsScript.is_evolution_level(lvl):
			var offer: Array = SkillEvolutionsScript.available(GameManager.selected_char_id, skill_evolutions, lvl, not NetworkManager.net_active(self))
			if not offer.is_empty():
				apply_skill_evolution(str((offer[randi() % offer.size()] as Dictionary)["id"]), true)
				picked_evo = true
		if not picked_evo and not cards_pool.is_empty():
			var card: Dictionary = cards_pool[BuildAffinityScript.pick_index(cards_pool.map(func(u: Dictionary) -> float: return LevelSpecialCardsScript.rarity_weight(str(u["id"]))))]
			apply_upgrade(str(card["id"]), TierSystem.roll(luck))
	_apply_weapon_bonuses()
	var frac: float = clampf(float(snap.get("hp", max_health)) / maxf(1.0, float(snap.get("max_hp", max_health))), 0.35, 1.0)
	health = max_health * frac
	health_changed.emit(health, max_health)
	if item_shield_max > 0.0:
		item_shield_hp = minf(item_shield_max, maxf(float(snap.get("shield", item_shield_max)), item_shield_max * 0.35))
		item_shield_changed.emit(item_shield_hp, item_shield_max)
	return missed


const REJOIN_DOWNED_EXTRA_GRACE := 30.0


func restore_life_state(state: String) -> void:
	if state == "downed":
		_go_down()
		_no_rescuer_time = -REJOIN_DOWNED_EXTRA_GRACE
	elif state == "dead":
		if overhead_bar:
			overhead_bar.visible = false
		_finalize_death()
	else:
		return
	health_changed.emit(health, max_health)


func _buyucu_arcane_bounce_count() -> int:
	return EVO_BUYUCU_ARCANE_BOUNCES if has_evo("buyucu_ef") else BUYUCU_ARCANE_BOUNCE_COUNT


func _buyucu_tornado_count() -> int:
	return EVO_BUYUCU_TORNADO_COUNT if has_evo("buyucu_ef") else BUYUCU_TORNADO_COUNT


func _buyucu_arcane_ratio() -> float:
	return BUYUCU_ARCANE_BOUNCE_RATIO * (EVO_BUYUCU_E_RATIO_MULT if has_evo("buyucu_e3") else 1.0)


func _buyucu_tornado_ratio() -> float:
	return BUYUCU_TORNADO_HIT_RATIO * (EVO_BUYUCU_E_RATIO_MULT if has_evo("buyucu_e3") else 1.0)


func _buyucu_shield_cost_mult(variation: int) -> float:
	if variation == 1 and has_evo("buyucu_r2"):
		return 0.0
	return EVO_BUYUCU_COST_MULT if has_evo("buyucu_q4") else 1.0


func _buyucu_cast_variation(variation: int, slot: String) -> void:
	var enchanted: bool = _buyucu_enchanted.has(variation)
	_buyucu_cast_power = EVO_BUYUCU_ENCHANT_POWER if enchanted else 1.0
	var cast_ok: bool = true
	match variation:
		0: cast_ok = _skill_buyucu_arcane_curse()
		1: _skill_buyucu_frost_nova()
		2: _skill_buyucu_tornado()
		3: _skill_buyucu_meteor()
	_buyucu_cast_power = 1.0
	if enchanted and cast_ok:
		_buyucu_enchanted.erase(variation)
		_spawn_floating_text("EFSUNLU!", Color(1.0, 0.82, 0.45), false, -58.0)
		_play_and_broadcast_skill_fx(FxEvoBuyucuEnchantScene)
	_buyucu_on_skill_used(slot, variation)


func _buyucu_on_skill_used(slot: String, _variation: int) -> void:
	if slot != "skill2":
		_play_and_broadcast_skill_fx(FxBuyucuSurgeWaveScene)
	for w in owned_weapon_nodes:
		if is_instance_valid(w) and w.has_method("arcane_surge"):
			w.arcane_surge(BUYUCU_PASSIVE_SHOT_MULT)
	if has_evo("buyucu_q2"):
		_evo_buyucu_speed_until_msec = Time.get_ticks_msec() + int(EVO_BUYUCU_Q2_TIME * 1000.0)
	if slot != "skill" and has_evo("buyucu_qf"):
		_buyucu_enchant_counter += 1
		if _buyucu_enchant_counter >= EVO_BUYUCU_ENCHANT_EVERY:
			_buyucu_enchant_counter = 0
			_buyucu_grant_enchant()


func _buyucu_grant_enchant() -> void:
	var pool: Array = []
	for v in range(BUYUCU_VARIATION_COUNT):
		if _buyucu_enchanted.has(v):
			continue
		if not is_skill_slot_unlocked("skill2" if BUYUCU_SET_E_VARIATIONS.has(v) else "skill3"):
			continue
		pool.append(v)
	if pool.is_empty():
		return
	var pick: int = pool[randi() % pool.size()]
	_buyucu_enchanted[pick] = true
	_spawn_floating_text(Loc.t("EFSUN: %s") % BUYUCU_VARIATION_NAMES[pick], Color(1.0, 0.82, 0.45), false, -58.0)


func is_buyucu_variation_enchanted(variation: int) -> bool:
	return _buyucu_enchanted.has(variation)


func is_buyucu_slot_enchanted(slot: String) -> bool:
	if GameManager.selected_char_id != 4 or _buyucu_enchanted.is_empty():
		return false
	var e_now: int = BUYUCU_SET_E_VARIATIONS[buyucu_variation_set]
	var r_now: int = BUYUCU_SET_R_VARIATIONS[buyucu_variation_set]
	match slot:
		"skill2":
			return _buyucu_enchanted.has(e_now)
		"skill3":
			return _buyucu_enchanted.has(r_now)
		"skill":
			for v in _buyucu_enchanted:
				if int(v) != e_now and int(v) != r_now:
					return true
	return false


func _buyucu_arcane_explode(pos: Vector2, dmg: float, is_crit: bool, exclude: Node, power: float = 1.0) -> void:
	var r: float = EVO_BUYUCU_ARCANE_BLAST_RADIUS * power
	for e in Enemy.get_enemies_near(get_tree(), pos, r):
		if e == exclude or not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("take_damage"):
			continue
		if pos.distance_to((e as Node2D).global_position) > r:
			continue
		BalanceLogScript.tag(&"s:buyucu_arcane_patlama")
		e.take_damage(dmg, is_crit, 0.0, true)
	_spawn_world_explosion_fx(pos, r / FxArcaneBlast.DRAWN_RADIUS)


func buyucu_tornado_touch(e: Node) -> void:
	if not is_instance_valid(e):
		return
	if has_evo("buyucu_e1") and e.has_method("apply_element"):
		e.apply_element("vuln", {"pct": EVO_BUYUCU_TORNADO_VULN, "dur": EVO_BUYUCU_TORNADO_VULN_TIME})
	if has_evo("buyucu_e4") and e.has_method("apply_stun") and not _buyucu_tornado_stunned.has(e.get_instance_id()):
		_buyucu_tornado_stunned[e.get_instance_id()] = true
		BalanceLogScript.on_cc("s:buyucu_kasirga", "stun", e, EVO_BUYUCU_TORNADO_STUN)
		e.apply_stun(EVO_BUYUCU_TORNADO_STUN)


func is_buyucu_airborne() -> bool:
	return _buyucu_meteor_channel_active and has_evo("buyucu_r1") and not is_dead and not is_downed


func _process_evo(delta: float) -> void:
	if _evo_elara_invis_timer > 0.0:
		_evo_elara_invis_timer -= delta
		if _evo_elara_invis_timer <= 0.0:
			_evo_elara_invis_timer = 0.0
			is_invisible = false
			modulate.a = 1.0
	if skill_evolutions.is_empty() and _evo_buffs.is_empty():
		return
	var line_color: Color = Color(0, 0, 0, 0)
	if _evo_buff("speed") > 0.0:
		line_color = EVO_MELEK_SPEED_LINE_COLOR
	elif _assasin_invis_active() and has_evo("assasin_q4"):
		line_color = EVO_ASSASIN_SPEED_LINE_COLOR
	elif Time.get_ticks_msec() < _evo_buyucu_speed_until_msec:
		line_color = EVO_BUYUCU_SPEED_LINE_COLOR
	if line_color.a > 0.0 and velocity.length() > 20.0:
		_evo_speed_line_timer -= delta
		if _evo_speed_line_timer <= 0.0:
			_evo_speed_line_timer = 0.09
			_spawn_speed_line(velocity, line_color)


var _shaman_golem_active: bool = false
var _shaman_golem_jumping: bool = false
var _golem_auto_timer: float = 0.0
var _golem_forming_left: float = 0.0
var _golem_form_clip: String = ""
var _golem_unform_left: float = 0.0
var _golem_q_cd: float = 0.0
var _golem_e_cd: float = 0.0
var _golem_pending_kind: String = ""
var _golem_pending_timer: float = 0.0
var _golem_slam_alt: bool = false
var _golem_jump_tween: Tween = null
var _golem_fx_cache: Dictionary = {}


func _is_shaman() -> bool:
	return GameManager.selected_char_id == ShamanGolemMath.CHAR_ID


func is_golem_transforming() -> bool:
	return _golem_forming_left > 0.0 or _golem_unform_left > 0.0


func _skill_shaman_golem() -> void:
	_shaman_golem_active = true
	_golem_unform_left = 0.0
	_golem_pending_kind = ""
	_vampir_capture_weapon_offsets()
	_vampir_set_weapons_processing(false)
	_play_skill_sfx("shaman_golem_form")
	var clip: String = ShamanGolemMath.FORM + facing
	if not (is_instance_valid(anim) and anim.sprite_frames and anim.sprite_frames.has_animation(clip)):
		_shaman_golem_form_done()
		return
	_golem_form_clip = clip
	_golem_forming_left = ShamanGolemMath.FORM_TIME
	if skill3_state == "active" and get_skill3_id() == ShamanGolemMath.R_SKILL_ID:
		skill3_timer += ShamanGolemMath.FORM_TIME
		_skill3_duration += ShamanGolemMath.FORM_TIME
	anim.speed_scale = 1.0
	anim.play(clip)
	ShamanFormFx.start(self, anim, facing, has_evo("shaman_rf"))


func _shaman_golem_form_done() -> void:
	_golem_forming_left = 0.0
	_golem_form_clip = ""
	_golem_auto_timer = ShamanGolemMath.FIRST_SLAM_DELAY
	_golem_evo_apply(true)
	if is_instance_valid(anim) and anim.sprite_frames and anim.sprite_frames.has_animation(ShamanGolemMath.IDLE + facing):
		anim.speed_scale = 1.0
		anim.play(ShamanGolemMath.IDLE + facing)


func _end_shaman_golem() -> void:
	if not _shaman_golem_active:
		return
	var was_golem: bool = _golem_forming_left <= 0.0
	_shaman_golem_active = false
	_golem_forming_left = 0.0
	_golem_form_clip = ""
	_golem_evo_apply(false)
	_golem_pending_kind = ""
	_shaman_golem_stop_jump()
	var clip: String = ShamanGolemMath.UNFORM + facing
	if was_golem and not is_dead and not is_downed and is_instance_valid(anim) and anim.sprite_frames and anim.sprite_frames.has_animation(clip):
		_golem_form_clip = clip
		_golem_unform_left = ShamanGolemMath.UNFORM_TIME
		anim.speed_scale = 1.0
		anim.play(clip)
		ShamanFormFx.start_exit(self, anim, facing, has_evo("shaman_rf"))
		_play_skill_sfx("shaman_golem_form", 1.15)
		return
	ShamanGolemMath.apply_overhead_lift(self, false)
	if is_instance_valid(anim):
		anim.speed_scale = 1.0
		if (ShamanGolemMath.is_golem_anim(String(anim.animation)) or ShamanGolemMath.is_form_anim(String(anim.animation))) and not is_dead:
			anim.play("idle_" + facing)
	if was_golem and not is_dead:
		ShamanFormFx.start_exit(self, anim, "down", has_evo("shaman_rf"), true)
		_play_skill_sfx("shaman_golem_form", 1.15)


func _shaman_golem_unform_done() -> void:
	_golem_unform_left = 0.0
	_golem_form_clip = ""
	ShamanGolemMath.apply_overhead_lift(self, false)
	if is_instance_valid(anim) and ShamanGolemMath.is_unform_anim(String(anim.animation)):
		anim.speed_scale = 1.0
		anim.play("idle_" + facing)


func _shaman_golem_on_go_down() -> void:
	if not _shaman_golem_active:
		return
	if skill3_state == "active" and get_skill3_id() == ShamanGolemMath.R_SKILL_ID:
		_cancel_active_skill3_early()
	else:
		_end_shaman_golem()


func _process_shaman_golem(delta: float) -> void:
	if not _is_shaman():
		return
	if _shaman_golem_active and (is_dead or is_downed):
		_shaman_golem_on_go_down()
	_process_vampir_weapon_pull(delta)
	if _golem_unform_left > 0.0:
		_golem_unform_left -= delta
		if _golem_unform_left <= 0.0 or is_dead or is_downed:
			_shaman_golem_unform_done()
	ShamanGolemMath.apply_overhead_lift(self, (_shaman_golem_active or _golem_unform_left > 0.0) and is_instance_valid(anim) and ShamanGolemMath.form_lifted(String(anim.animation), anim.frame), ShamanGolemMath.EVO_BIG_SCALE_MULT if has_evo("shaman_rf") else 1.0)
	var golem_cd_delta: float = _rdelta(delta) * _skill_cd_rate()
	_golem_q_cd = maxf(0.0, _golem_q_cd - golem_cd_delta)
	_golem_e_cd = maxf(0.0, _golem_e_cd - golem_cd_delta)
	if not _shaman_golem_active or is_dead or is_downed:
		return
	if _golem_forming_left > 0.0:
		_golem_forming_left -= delta
		if _golem_forming_left <= 0.0:
			_shaman_golem_form_done()
		return
	if _golem_pending_kind != "":
		_golem_pending_timer -= delta
		if _golem_pending_timer <= 0.0:
			var kind: String = _golem_pending_kind
			_golem_pending_kind = ""
			if kind == "quake":
				_shaman_golem_quake_hit()
			else:
				_shaman_golem_auto_hit()
	_golem_auto_timer = maxf(0.0, _golem_auto_timer - delta)
	if _golem_auto_timer > 0.0 or _golem_pending_kind != "" or _shaman_golem_jumping or is_in_merchant_zone or HouseSiege.sheltered(self):
		return
	if not _golem_enemy_near(ShamanGolemMath.AUTO_RADIUS * _golem_area_mult()):
		return
	var interval: float = _golem_auto_interval()
	_golem_auto_timer = interval
	_shaman_golem_start_slam("auto", clampf(ShamanGolemMath.slam_total_time() / (interval * 0.95), 1.0, 3.0))


func _golem_auto_interval() -> float:
	return maxf(ShamanGolemMath.AUTO_MIN_INTERVAL, ShamanGolemMath.AUTO_BASE_INTERVAL * get_attack_interval_mult())


var _golem_big_orig_scale: Vector2 = Vector2.ZERO
var _golem_big_ap_added: float = 0.0


func _golem_area_mult() -> float:
	return ShamanGolemMath.EVO_BIG_AREA_MULT if _shaman_golem_active and has_evo("shaman_rf") else 1.0


func _golem_evo_apply(on: bool) -> void:
	if on:
		var big: bool = has_evo("shaman_rf")
		if _golem_big_orig_scale == Vector2.ZERO:
			_golem_big_orig_scale = char_base_anim_scale
		char_base_anim_scale = _golem_big_orig_scale * ShamanGolemMath.form_sprite_scale(big)
		if is_instance_valid(anim):
			anim.scale = char_base_anim_scale * _pet_size_mult
		if not big:
			return
		_golem_big_ap_added = damage_bonus * ShamanGolemMath.EVO_BIG_AP_BONUS
		damage_bonus += _golem_big_ap_added
		_apply_weapon_bonuses()
	else:
		if _golem_big_orig_scale != Vector2.ZERO:
			char_base_anim_scale = _golem_big_orig_scale
			_golem_big_orig_scale = Vector2.ZERO
			if is_instance_valid(anim):
				anim.scale = char_base_anim_scale * _pet_size_mult
		if _golem_big_ap_added != 0.0:
			damage_bonus -= _golem_big_ap_added
			_golem_big_ap_added = 0.0
			_apply_weapon_bonuses()


func _shaman_golem_on_kill() -> void:
	if not _shaman_golem_active or is_dead or is_downed or not has_evo("shaman_r2"):
		return
	var missing: float = max_health - health
	if missing > 0.0:
		heal(missing * ShamanGolemMath.EVO_HEAL_MISSING_PER_KILL)


func _golem_cd(base: float) -> float:
	return base * (1.0 - get_cooldown_reduction())


func _golem_enemy_near(radius: float) -> bool:
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e is Node2D and e.get("is_dead") != true \
				and global_position.distance_to((e as Node2D).global_position) <= radius:
			return true
	return false


func _golem_ground_pos() -> Vector2:
	return to_global(Vector2(0.0, ShamanGolemMath.FEET_LOCAL_Y))


func _shaman_golem_start_slam(kind: String, speed: float) -> void:
	_golem_pending_kind = kind
	_golem_pending_timer = ShamanGolemMath.slam_impact_time() / speed
	_golem_slam_alt = not _golem_slam_alt
	var clip: String = (ShamanGolemMath.SLAM_ALT if _golem_slam_alt else ShamanGolemMath.SLAM) + facing
	if is_instance_valid(anim) and anim.sprite_frames and anim.sprite_frames.has_animation(clip):
		anim.play(clip)
		anim.speed_scale = speed


func _shaman_golem_auto_hit() -> void:
	_golem_area_damage(global_position, ShamanGolemMath.AUTO_RADIUS * _golem_area_mult(), ShamanGolemMath.AUTO_DAMAGE_RATIO, 0.0)
	_shaman_golem_world_fx("slam", _golem_ground_pos())
	_play_skill_sfx("shaman_golem_oto")


func _shaman_golem_quake_hit() -> void:
	_golem_area_damage(global_position, ShamanGolemMath.Q_RADIUS * _golem_area_mult(), ShamanGolemMath.Q_DAMAGE_RATIO, ShamanGolemMath.Q_STUN_TIME)
	_shaman_golem_world_fx("quake", _golem_ground_pos())
	_play_skill_sfx("shaman_golem_q")


func _golem_area_damage(center: Vector2, radius: float, ratio: float, stun: float, pull_keep: float = -1.0) -> int:
	var base: float = damage_bonus * ratio
	var hits: int = 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true:
			continue
		var epos: Vector2 = (e as Node2D).global_position
		var d: float = center.distance_to(epos)
		if d > radius:
			continue
		if pull_keep >= 0.0 and d > pull_keep and e.has_method("apply_skill_push"):
			e.apply_skill_push(center - epos, d - pull_keep, true)
		if stun > 0.0 and e.has_method("apply_stun"):
			BalanceLogScript.on_cc("s:shaman_golem_alan", "stun", e, stun)
			e.apply_stun(stun)
		if e.has_method("take_damage"):
			var is_crit: bool = _roll_ability_crit()
			BalanceLogScript.tag(&"s:shaman_golem_alan")
			e.take_damage(_apply_ability_crit(base, is_crit), is_crit, 0.0, true)
		hits += 1
	return hits


func _shaman_golem_try_q() -> void:
	if _golem_forming_left > 0.0 or _shaman_golem_jumping or _golem_pending_kind == "quake" or _golem_q_cd > 0.0:
		return
	_golem_q_cd = _golem_cd(ShamanGolemMath.Q_COOLDOWN)
	_notify_enchants_skill_used()
	_shaman_golem_start_slam("quake", 1.0)


func _shaman_golem_try_e() -> void:
	if _golem_forming_left > 0.0 or _shaman_golem_jumping or _golem_e_cd > 0.0 or _golem_pending_kind == "quake":
		return
	_golem_e_cd = _golem_cd(ShamanGolemMath.E_COOLDOWN)
	_notify_enchants_skill_used()
	_golem_pending_kind = ""
	var input_dir: Vector2 = _in_move()
	var raw_dir: Vector2 = input_dir if input_dir.length() > 0.1 else _facing_to_vector(facing)
	var snapped_angle: float = round(raw_dir.angle() / (PI / 4.0)) * (PI / 4.0)
	var dir: Vector2 = Vector2(cos(snapped_angle), sin(snapped_angle))
	var start: Vector2 = global_position
	var end: Vector2 = _golem_safe_jump_end(start, dir)
	_shaman_golem_jumping = true
	var clip: String = ShamanGolemMath.JUMP + facing
	if is_instance_valid(anim) and anim.sprite_frames and anim.sprite_frames.has_animation(clip):
		anim.speed_scale = 1.0
		anim.play(clip)
	var takeoff: float = ShamanGolemMath.jump_time_to_frame(ShamanGolemMath.JUMP_TAKEOFF_FRAME)
	var land: float = ShamanGolemMath.jump_time_to_frame(ShamanGolemMath.JUMP_LAND_FRAME)
	var total: float = ShamanGolemMath.jump_total_time()
	var tw: Tween = create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_interval(takeoff)
	tw.tween_method(_golem_jump_step.bind(start, end), 0.0, 1.0, land - takeoff) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(_shaman_golem_land)
	tw.tween_interval(maxf(0.01, total - land))
	tw.tween_callback(_shaman_golem_jump_done)
	_golem_jump_tween = tw


func _golem_jump_step(f: float, start: Vector2, end: Vector2) -> void:
	if _shaman_golem_jumping and is_instance_valid(self):
		global_position = start.lerp(end, f)


func _golem_safe_jump_end(start: Vector2, dir: Vector2) -> Vector2:
	var steps: int = 12
	var last: Vector2 = start
	for i in range(1, steps + 1):
		var p: Vector2 = start + dir * ShamanGolemMath.E_DISTANCE * float(i) / float(steps)
		if GameManager.is_position_blocked_by_walls(p):
			break
		last = p
	return last


func _shaman_golem_land() -> void:
	if not _shaman_golem_active or is_dead:
		return
	_golem_area_damage(global_position, ShamanGolemMath.E_RADIUS * _golem_area_mult(), ShamanGolemMath.E_DAMAGE_RATIO, 0.0, ShamanGolemMath.E_PULL_KEEP)
	_shaman_golem_world_fx("land", _golem_ground_pos())
	_play_skill_sfx("shaman_golem_e")


func _shaman_golem_jump_done() -> void:
	_shaman_golem_jumping = false
	_golem_jump_tween = null


func _shaman_golem_stop_jump() -> void:
	if _golem_jump_tween != null and _golem_jump_tween.is_valid():
		_golem_jump_tween.kill()
	_golem_jump_tween = null
	_shaman_golem_jumping = false


func _update_shaman_golem_animation(is_moving: bool) -> bool:
	if not (is_instance_valid(anim) and anim.sprite_frames):
		return false
	var cur: String = String(anim.animation)
	if is_golem_transforming():
		if cur != _golem_form_clip:
			anim.play(_golem_form_clip)
		anim.speed_scale = 1.0
		return true
	if ShamanGolemMath.is_golem_action_anim(cur) and anim.is_playing():
		return true
	var clip: String = (ShamanGolemMath.WALK if is_moving else ShamanGolemMath.IDLE) + facing
	if not anim.sprite_frames.has_animation(clip):
		return false
	if cur != clip:
		anim.play(clip)
	anim.speed_scale = clampf(get_effective_move_speed() / _anim_base_speed, WALK_ANIM_SPEED_SCALE_MIN, WALK_ANIM_SPEED_SCALE_MAX) \
		if is_moving else 1.0
	return true


func _shaman_golem_world_fx(kind: String, pos: Vector2) -> void:
	var path: String = "res://scenes/fx_shaman_golem_%s.tscn" % kind
	var scene: PackedScene = _golem_fx_cache.get(path) as PackedScene
	if scene == null:
		if not ResourceLoader.exists(path):
			return
		scene = load(path) as PackedScene
		if scene == null:
			return
		_golem_fx_cache[path] = scene
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	var fx: Node2D = scene.instantiate() as Node2D
	if fx == null:
		return
	var fx_scale: float = _golem_area_mult()
	fx.scale *= fx_scale
	get_tree().current_scene.add_child(fx)
	fx.global_position = pos
	if NetworkManager.net_active(self):
		var payload: Dictionary = {"scene_path": path}
		if not is_equal_approx(fx_scale, 1.0):
			payload["fx_scale"] = fx.scale.x
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "hitscan_impact", pos, payload)


func get_necro_squad_charge_state(slot: String) -> Dictionary:
	if GameManager.selected_char_id != 11 or not (slot == "skill" or slot == "skill2"):
		return {}
	var kind: String = "warrior" if slot == "skill" else "archer"
	var alive: int = necro_unit_count(kind)
	if alive <= 0:
		return {}
	return {"charges": alive, "max": necro_unit_cap(kind), "fraction": 0.0}


func _necro_hud_override(slot: String) -> Dictionary:
	if get_necro_squad_charge_state(slot).is_empty():
		return {}
	var def: Dictionary = Characters.get_def(GameManager.selected_char_id)
	var key: String = "order_" + slot
	return {
		"name": str(def[key + "_name"]),
		"desc": str(def[key + "_desc"]),
		"short_desc": Characters.short_desc(def, key),
		"icon": str(def[key + "_icon"]),
		"cooldown": NecroArmyMath.ORDER_COOLDOWN,
		"remaining": skill_timer if slot == "skill" else skill2_timer,
		"progress": get_skill_progress() if slot == "skill" else get_skill2_progress(),
	}


func _shaman_recall_hud() -> Dictionary:
	var def: Dictionary = Characters.get_def(GameManager.selected_char_id)
	return {
		"name": str(def["skill_name"]),
		"desc": str(def["skill_desc"]),
		"short_desc": Characters.short_desc(def, "skill"),
		"icon": str(def["skill_icon"]),
		"cooldown": float(_skill_timing_for(SHAMAN_BOULDER_ID)["cooldown"]),
		"remaining": 0.0,
		"progress": 1.0,
	}


func get_hud_skill_override(slot: String) -> Dictionary:
	if GameManager.selected_char_id == 11:
		return _necro_hud_override(slot)
	if slot == "skill" and not _shaman_golem_active and _is_shaman() and _shaman_boulder_out() and _shaman_boulder.can_recall():
		return _shaman_recall_hud()
	if not _shaman_golem_active or not _is_shaman() or (slot != "skill" and slot != "skill2"):
		return {}
	var def: Dictionary = Characters.get_def(GameManager.selected_char_id)
	var key: String = "golem_" + slot
	if not def.has(key + "_name"):
		return {}
	var base_cd: float = ShamanGolemMath.Q_COOLDOWN if slot == "skill" else ShamanGolemMath.E_COOLDOWN
	var total: float = _golem_cd(base_cd)
	var remaining: float = _golem_q_cd if slot == "skill" else _golem_e_cd
	return {
		"name": str(def[key + "_name"]),
		"desc": str(def.get(key + "_desc", "")),
		"short_desc": Characters.short_desc(def, key),
		"icon": str(def.get(key + "_icon", "")),
		"cooldown": base_cd,
		"remaining": remaining,
		"progress": 1.0 if total <= 0.0 else clampf(1.0 - remaining / total, 0.0, 1.0),
	}


var heal_shield_power: float = 0.0
var item_shield_regen_flat: float = 0.0
var item_health_regen: float = 0.0
var item_crit_damage_bonus: float = 0.0

const ITEM_VITAMIN_WINDOW := 6.0
const ITEM_PASSIVE_COOLDOWN := 120.0
const ITEM_KIRILMAZ_SHIELD := 2.0
const ITEM_OLUM_ESIGI_HP := 0.30
const ITEM_OLUM_ESIGI_SHIELD := 0.20
const ITEM_RUH_EMICI_KILLS := 10
const ITEM_KIZIL_CHANCE := 0.10
const ITEM_KIZIL_MISSING := 0.01
const ITEM_LIGHT_GUARD_SEND_GAP := 1.0

var _owned_item_counts: Dictionary = {}
var _item_olum_cd: float = 0.0
var _item_gunes_cd: float = 0.0
var _item_zaman_cd: float = 0.0
var _item_anka_revive_cd: float = 0.0
var item_ap_percent: float = 0.0
var item_extra_lifesteal: float = 0.0
var item_melee_mult_bonus: float = 0.0
var item_ranged_mult_bonus: float = 0.0
var _ap_pct_applied: float = 0.0
var _bastion_last_max_hp: float = -1.0


func _refresh_item_ap_percent() -> void:
	var base: float = damage_bonus - _ap_pct_applied
	var want: float = base * (item_ap_percent + pet_ap_percent + spirit_ap_percent)
	if absf(want - _ap_pct_applied) > 0.01:
		damage_bonus = base + want
		_ap_pct_applied = want
		_apply_weapon_bonuses()
	if has_passive("ahenk_bastiyonu") and not is_equal_approx(max_health, _bastion_last_max_hp):
		_bastion_last_max_hp = max_health
		refresh_shield_stats()


func dodge_cap() -> float:
	return Items.frac("ruzgar_yuruyen_cizmeleri", "cap") if has_passive("ruzgar_yuruyen_cizmeleri") else DODGE_CHANCE_CAP
var _item_invuln_timer: float = 0.0
var _item_gunes_heal_left: float = 0.0
var _item_gunes_heal_rate: float = 0.0
var _item_ruh_kills: int = 0
var _item_kadeh_count: int = 0
var _item_flow_orbs: Array = []
var _item_son_sans_ap: float = 0.0

const ITEM_KEMIK_CHARGES := 6
const ITEM_KEMIK_AP_RATIO := 0.05
const ITEM_KEMIK_FLAT := 10.0
const ITEM_KEMIK_COOLDOWN := 10.0
const ITEM_VAMPIR_HEAL_CHANCE := 0.10
const ITEM_VAMPIR_HEAL := 5.0
const ITEM_URKEK_HP := 0.25
const ITEM_URKEK_SPEED := 50.0
const ITEM_URKEK_TIME := 6.0
const ITEM_URKEK_COOLDOWN := 60.0
const ITEM_KAN_DAMLASI_HP := 0.5
const ITEM_KAN_DAMLASI_LIFESTEAL := 0.002
const ITEM_KACKIN_SPEED := 0.05
const ITEM_KACKIN_DODGE := 0.03
const ITEM_HAYDUT_KESE_KILLS := 10
const ITEM_HAYDUT_KESE_GOLD := 5
var _item_kemik_charges: int = 0
var _item_kemik_cd: float = 0.0
var _item_urkek_timer: float = 0.0
var _item_urkek_cd: float = 0.0
var _item_kese_kills: int = 0
var _item_kackin_speed_applied: float = 0.0
var _item_kackin_dodge_applied: float = 0.0
var _item_kackin_check: float = 0.0
var _item_prev_skill_ready: Array = [true, true, true]


func _item_watch_skill_use(rd: float) -> void:
	var now_ready: Array = [skill_state == "ready", skill2_state == "ready", str(get("skill3_state")) == "ready"]
	if has_passive("kemik_kolye") and _item_kemik_cd <= 0.0:
		for i in 3:
			if bool(_item_prev_skill_ready[i]) and not bool(now_ready[i]):
				_item_kemik_charges = ITEM_KEMIK_CHARGES
				_item_kemik_cd = ITEM_KEMIK_COOLDOWN
				_item_fx("bone_fangs")
				break
	_item_prev_skill_ready = now_ready
	if _item_kemik_cd > 0.0:
		_item_kemik_cd = maxf(0.0, _item_kemik_cd - rd)


func item_kemik_take_bonus() -> float:
	if _item_kemik_charges <= 0 or not has_passive("kemik_kolye"):
		return 0.0
	_item_kemik_charges -= 1
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "kemik_charges", global_position, {"n": _item_kemik_charges})
	return ITEM_KEMIK_FLAT + maxf(0.0, damage_bonus) * ITEM_KEMIK_AP_RATIO


func item_on_crit(crit_damage: float) -> void:
	if is_dead or is_safe_zone_frozen():
		return
	if has_passive("vampir_disleri") and randf() < ITEM_VAMPIR_HEAL_CHANCE:
		heal(ITEM_VAMPIR_HEAL, true, &"s:vampir_disleri")
	if has_passive("kan_kapani") and randf() < Items.frac("kan_kapani", "chance"):
		heal(maxf(0.0, crit_damage) * Items.frac("kan_kapani", "ratio"), true, &"s:kan_kapani")


func _item_urkek_bonus() -> float:
	if _item_urkek_timer <= 0.0 or speed <= 0.0:
		return 0.0
	return (ITEM_URKEK_SPEED / speed) * (_item_urkek_timer / ITEM_URKEK_TIME)


func _item_urkek_check() -> void:
	if has_passive("urkek_yurek") and _item_urkek_cd <= 0.0 and health < max_health * ITEM_URKEK_HP:
		_item_urkek_cd = ITEM_URKEK_COOLDOWN
		_item_urkek_timer = ITEM_URKEK_TIME
		_item_fx("fear_heart")


func _item_kan_damlasi_lifesteal() -> float:
	if has_passive("kan_damlasi_kolyesi") and health < max_health * ITEM_KAN_DAMLASI_HP:
		return ITEM_KAN_DAMLASI_LIFESTEAL
	return 0.0


func _item_kackin_sync(delta: float) -> void:
	_item_kackin_check -= delta
	if _item_kackin_check > 0.0:
		return
	_item_kackin_check = 0.5
	var want: bool = false
	if has_passive("kackinin_cizmeleri"):
		for b in get_tree().get_nodes_in_group("boss"):
			if is_instance_valid(b) and b.get("is_dead") != true:
				want = true
				break
	var spd: float = ITEM_KACKIN_SPEED if want else 0.0
	var dod: float = ITEM_KACKIN_DODGE if want else 0.0
	var changed: bool = false
	if not is_equal_approx(spd, _item_kackin_speed_applied):
		item_speed_percent += spd - _item_kackin_speed_applied
		_item_kackin_speed_applied = spd
		changed = true
	if not is_equal_approx(dod, _item_kackin_dodge_applied):
		dodge_chance = clampf(dodge_chance + dod - _item_kackin_dodge_applied, 0.0, 1.0)
		_item_kackin_dodge_applied = dod
		changed = true
	if changed:
		stats_changed.emit()


func _item_gold(amount: int) -> void:
	GameManager.gold += amount
	BalanceLogScript.on_util("s:haydut_esya", "gold", float(amount))

var _item_aegis_fx_cd: float = 0.0
var _item_anka_fx_cd: float = 0.0
var _item_blood_fx_cd: float = 0.0
var _light_guard_timer: float = 0.0
var _light_guard_sent: Dictionary = {}
var _item_signals_ready: bool = false


func has_item(key: String) -> bool:
	return int(_owned_item_counts.get(key, 0)) > 0


func passive_count(id: String) -> int:
	var n: int = 0
	for key: String in _owned_item_counts:
		if Items.passives(key).has(id):
			n += int(_owned_item_counts[key])
	return n


func has_passive(id: String) -> bool:
	return passive_count(id) > 0


func _rebuild_item_counts() -> void:
	_owned_item_counts.clear()
	for e in GameManager.owned_items:
		var k: String = str((e as Dictionary).get("key", ""))
		_owned_item_counts[k] = int(_owned_item_counts.get(k, 0)) + 1


func acquire_item(key: String, plan: Dictionary = {}, paid: int = 0) -> bool:
	if not Items.DEFS.has(key):
		return false
	if plan.is_empty():
		plan = {"cost": paid, "consume": [], "full": Items.cost(key)}
	if Items.purchase_block_reason(key, GameManager.owned_items, get_max_item_slots(), plan) != "":
		return false
	var consume: Array = (plan.get("consume", []) as Array).duplicate()
	consume.sort()
	consume.reverse()
	for idx in consume:
		var i: int = int(idx)
		if i >= 0 and i < GameManager.owned_items.size():
			remove_owned_item(i)
			GameManager.owned_items.remove_at(i)
	_apply_item_stats(key, 1.0)
	GameManager.owned_items.append({"key": key, "spent": paid})
	_rebuild_item_counts()
	_item_after_inventory_change()
	return true


func buy_item(key: String, _power_mult: float = 1.0) -> bool:
	return acquire_item(key, {}, 0)


func sell_owned_item(index: int) -> int:
	if index < 0 or index >= GameManager.owned_items.size():
		return 0
	var key: String = str((GameManager.owned_items[index] as Dictionary).get("key", ""))
	remove_owned_item(index)
	GameManager.owned_items.remove_at(index)
	_rebuild_item_counts()
	_item_after_inventory_change()
	var refund: int = Items.sell_refund(key)
	GameManager.gold += refund
	return refund


func _item_after_inventory_change() -> void:
	_sync_son_sans_ap()
	_sync_dev_kani_ap()
	_sync_revive_item_rate(0.0)


var _revive_rate_sent: float = 1.0
var _revive_rate_resend: float = 0.0


func _sync_revive_item_rate(delta: float) -> void:
	var want: float = _spirit_cd_rate()
	_revive_rate_resend -= delta
	if is_equal_approx(want, _revive_rate_sent) and (is_equal_approx(want, 1.0) or _revive_rate_resend > 0.0):
		return
	_revive_rate_sent = want
	_revive_rate_resend = 20.0
	GameManager.set_local_revive_item_rate(want)


func _ensure_item_signals() -> void:
	if _item_signals_ready:
		return
	_item_signals_ready = true
	if not GameManager.enemy_died.is_connected(_item_on_enemy_died_near):
		GameManager.enemy_died.connect(_item_on_enemy_died_near)
	_rebuild_item_counts()


const LAST_STAND_HP_FRAC := 0.10
const LAST_STAND_ABSORB := 0.25
const LAST_STAND_TIME := 3.0
var _last_stand_timer: float = 0.0
var _last_stand_armed: bool = true


func _last_stand_protection(amount: float, base_prot: float, boosted_prot: float) -> float:
	if max_health <= 0.0 or amount <= 0.0:
		return base_prot
	if _last_stand_timer > 0.0:
		_last_stand_open_shield()
		return boosted_prot
	if not _last_stand_armed:
		return base_prot
	var budget: float = health - max_health * LAST_STAND_HP_FRAC
	if budget <= 0.0:
		_last_stand_start()
		return boosted_prot if mana_shield_on else base_prot
	var shield_up: bool = mana_shield_on and item_shield_hp > 0.0 and base_prot > 0.0
	var absorbed0: float = 0.0
	if shield_up:
		absorbed0 = minf(item_shield_hp / _shield_loss_mult(), amount * base_prot)
	var d0: float = _meta_hit_cap(maxf(amount - absorbed0, 1.0) * damage_taken_mult * _talon_passive_damage_taken_mult())
	if d0 <= budget:
		return base_prot
	var pre_share: float = budget / d0
	_last_stand_start()
	if not mana_shield_on:
		return base_prot
	var pre_prot: float = base_prot if shield_up else 0.0
	return pre_share * pre_prot + (1.0 - pre_share) * boosted_prot


func _last_stand_start() -> void:
	_last_stand_armed = false
	_last_stand_timer = LAST_STAND_TIME
	_last_stand_open_shield()
	_spawn_floating_text("SON KALKAN", Color(0.4, 0.7, 1.0))


func _last_stand_open_shield() -> void:
	if not mana_shield_on:
		set_mana_shield(true)


func _process_last_stand(delta: float) -> void:
	if is_dead or is_downed:
		_last_stand_timer = 0.0
		return
	if _last_stand_timer > 0.0:
		_last_stand_timer = maxf(0.0, _last_stand_timer - delta)
		_last_stand_open_shield()
	if max_health <= 0.0:
		return
	var frac: float = health / max_health
	if frac >= LAST_STAND_HP_FRAC:
		_last_stand_armed = true
	elif _last_stand_armed and health > 0.0:
		_last_stand_start()


func _process_new_item_passives(delta: float) -> void:
	_process_last_stand(delta)
	_ensure_item_signals()
	var rd: float = _rdelta(delta)
	for cd_name in ["_item_olum_cd", "_item_gunes_cd", "_item_zaman_cd", "_item_anka_revive_cd"]:
		var cdv: float = float(get(cd_name))
		if cdv > 0.0:
			set(cd_name, maxf(0.0, cdv - rd))
	for cd_name in ["_item_urkek_cd"]:
		if float(get(cd_name)) > 0.0:
			set(cd_name, maxf(0.0, float(get(cd_name)) - rd))
	if _item_urkek_timer > 0.0:
		_item_urkek_timer = maxf(0.0, _item_urkek_timer - delta)
	_item_watch_skill_use(rd)
	_item_kackin_sync(delta)
	for cd_name in ["_item_invuln_timer", "_item_aegis_fx_cd", "_item_anka_fx_cd", "_item_blood_fx_cd"]:
		var v: float = float(get(cd_name))
		if v > 0.0:
			set(cd_name, maxf(0.0, v - delta))
	if _item_gunes_heal_left > 0.0 and not is_dead:
		var step: float = minf(_item_gunes_heal_left, _item_gunes_heal_rate * rd)
		_item_gunes_heal_left -= step
		if health < max_health:
			health = minf(max_health, health + step)
			health_changed.emit(health, max_health)
	if not _item_flow_orbs.is_empty():
		_item_flow_tick(delta)
	if _light_guard_timer > 0.0:
		_light_guard_timer -= delta
		if _light_guard_timer <= 0.0:
			_end_light_guard_buff()
	if _breeze_timer > 0.0:
		_breeze_timer -= delta
		if _breeze_timer <= 0.0:
			_end_breeze_buff()
	_sync_son_sans_ap()
	_sync_dev_kani_ap()
	_process_item_auras(rd)
	_sync_revive_item_rate(rd)
	_sync_attack_speed_overflow_ap()
	if has_passive("aegisin_muhafizi") and not is_dead and item_shield_max > 0.0 and item_shield_hp < item_shield_max * Items.frac("aegisin_muhafizi", "threshold"):
		_shield_regen_tick_pending += item_shield_max * Items.frac("aegisin_muhafizi", "per_sec") * heal_power_mult() * rd
		if _item_aegis_fx_cd <= 0.0 and rd > 0.0:
			_item_aegis_fx_cd = 1.2
			_item_fx("aegis")
	if has_passive("anka_kusunun_kalbi") and not is_dead and health < max_health * Items.frac("anka_kusunun_kalbi", "hp") and _item_anka_fx_cd <= 0.0:
		_item_anka_fx_cd = 1.6
		_item_fx("phoenix")


func _item_flow_bonus() -> float:
	if _item_flow_orbs.is_empty():
		return 0.0
	var total: float = 0.0
	for e in _item_flow_orbs:
		total += float(e[0]) * (float(e[1]) / Items.val("ruhlarin_akisi", "time"))
	return total * Items.frac("ruhlarin_akisi", "speed")


func _item_flow_tick(delta: float) -> void:
	var keep: Array = []
	for e in _item_flow_orbs:
		var left: float = float(e[1]) - delta
		if left > 0.0:
			e[1] = left
			keep.append(e)
	_item_flow_orbs = keep


func _item_on_xp_orb() -> void:
	if not has_passive("ruhlarin_akisi"):
		return
	if not _item_flow_orbs.is_empty():
		var last: Array = _item_flow_orbs[_item_flow_orbs.size() - 1]
		if float(last[1]) >= Items.val("ruhlarin_akisi", "time") - 0.0001:
			last[0] = float(last[0]) + 1.0
			return
	_item_flow_orbs.append([1.0, Items.val("ruhlarin_akisi", "time")])


func _sync_son_sans_ap() -> void:
	var want: float = floorf(maxf(0.0, luck)) * Items.val("son_sans", "power") if has_passive("son_sans") else 0.0
	if not is_equal_approx(want, _item_son_sans_ap):
		damage_bonus += want - _item_son_sans_ap
		_item_son_sans_ap = want
		_apply_weapon_bonuses()


func _item_on_hit_taken() -> void:
	if has_passive("kirilmaz_irade") and item_shield_max > 0.0:
		heal_shield(ITEM_KIRILMAZ_SHIELD * float(passive_count("kirilmaz_irade")))


func _item_after_health_damage() -> void:
	if has_passive("yenilenme_ozutu"):
		item_vitamin_regen_timer = ITEM_VITAMIN_WINDOW
	_item_urkek_check()
	if has_passive("zaman_kiran") and _item_zaman_cd <= 0.0 and health < Items.val("zaman_kiran", "hp"):
		_item_zaman_cd = Items.val("zaman_kiran", "cooldown")
		health = maxf(health, 1.0)
		health_changed.emit(health, max_health)
		_item_invuln_timer = Items.val("zaman_kiran", "invuln")
		_item_freeze_vision_enemies()
		_item_fx("time_freeze")
	if health <= 0.0 and has_passive("anka_muhru") and _item_anka_revive_cd <= 0.0:
		_item_anka_revive_cd = Items.val("anka_muhru", "cooldown")
		health = max_health
		health_changed.emit(health, max_health)
		if item_shield_max > 0.0:
			item_shield_hp = item_shield_max
			item_shield_changed.emit(item_shield_hp, item_shield_max)
		_item_invuln_timer = 1.0
		_play_and_broadcast_skill_fx(FxReviveHeartScene)
		_spawn_floating_text("ANKA MÜHRÜ!", Color(1.0, 0.55, 0.25))
		CameraShakeScript.add(0.25)
	if health <= 0.0:
		return
	_assasin_decoy_check()
	if _pet_kind == "hayalet" and not is_safe_zone_frozen():
		var ghost: Node = get_node_or_null("Hayalet")
		if ghost and ghost.has_method("check_low_health"):
			ghost.check_low_health()
	if has_passive("olum_esigi") and _item_olum_cd <= 0.0 and health < max_health * ITEM_OLUM_ESIGI_HP and item_shield_max > 0.0:
		_item_olum_cd = ITEM_PASSIVE_COOLDOWN
		heal_shield(item_shield_max * ITEM_OLUM_ESIGI_SHIELD)
		_item_fx("death_threshold")
	if has_passive("gunesin_iradesi") and _item_gunes_cd <= 0.0 and health < max_health * Items.frac("gunesin_iradesi", "hp"):
		_item_gunes_cd = Items.val("gunesin_iradesi", "cooldown")
		if item_shield_max > 0.0:
			heal_shield(maxf(0.0, damage_bonus) * Items.frac("gunesin_iradesi", "shield_ap"))
		_item_gunes_heal_left = max_health * Items.frac("gunesin_iradesi", "heal") * heal_power_mult()
		_item_gunes_heal_rate = _item_gunes_heal_left / Items.val("gunesin_iradesi", "time")
		_item_fx("sun_will")


func _item_freeze_vision_enemies() -> void:
	var r: float = VisionFogScript.current_radius(get_tree())
	if r <= 0.0:
		r = 520.0
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("apply_freeze_full"):
			continue
		var d: Vector2 = (e as Node2D).global_position - global_position
		if VisionFogScript.normalized_distance(d, r, VisionFogScript.VISION_WIDTH_SCALE) <= 1.0:
			e.apply_freeze_full(Items.val("zaman_kiran", "freeze"), true)


func _item_on_kill() -> void:
	if is_safe_zone_frozen():
		return
	if has_passive("haydut_kralinin_taci"):
		_item_gold(int(Items.val("haydut_kralinin_taci", "gold")))
	if has_passive("haydut_kesesi"):
		_item_kese_kills += 1
		if _item_kese_kills >= ITEM_HAYDUT_KESE_KILLS:
			_item_kese_kills = 0
			_item_gold(ITEM_HAYDUT_KESE_GOLD)
	if has_passive("ruh_emici"):
		_item_ruh_kills += 1
		if _item_ruh_kills >= ITEM_RUH_EMICI_KILLS:
			_item_ruh_kills = 0
			heal(1.0)
	if has_passive("kizil_hasat") and health < max_health and randf() < ITEM_KIZIL_CHANCE:
		heal(maxf(1.0, (max_health - health) * ITEM_KIZIL_MISSING))
		_item_fx("crimson_harvest")


func _item_on_enemy_died_near(death_pos: Vector2) -> void:
	if not has_passive("kralin_kadehi") or is_dead:
		return
	if death_pos.distance_to(global_position) > Items.val("kralin_kadehi", "radius"):
		return
	_item_kadeh_count += 1
	if _item_kadeh_count >= int(Items.val("kralin_kadehi", "kills")):
		_item_kadeh_count = 0
		var gain: float = Items.val("kralin_kadehi", "hp")
		max_health += gain
		health = minf(max_health, health + gain)
		health_changed.emit(health, max_health)
		_spawn_floating_text("+%d MAKS CAN" % int(gain), Color(1.0, 0.45, 0.45))
		_item_fx("kings_chalice")


func _item_lifesteal_overflow(amount: float) -> bool:
	if not has_passive("kan_aglayan") or health < max_health or item_shield_max <= 0.0:
		return false
	heal_shield(amount, true, false)
	if _item_blood_fx_cd <= 0.0:
		_item_blood_fx_cd = 0.8
		_item_fx("blood_shield")
	return true


const CD_REFUND_MIN_GAP_MSEC := 250
var _zamanbuken_last_msec: int = -1000
var _elara_q_refund_last_msec: int = -1000


func item_on_weapon_attack() -> void:
	if not has_passive("zamanbukenin_eldiveni"):
		return
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _zamanbuken_last_msec < int(1000.0 / Items.val("zamanbukenin_eldiveni", "per_sec")):
		return
	_zamanbuken_last_msec = now_ms
	if skill_state == "cooldown" and skill_timer > 0.0:
		skill_timer *= (1.0 - Items.frac("zamanbukenin_eldiveni", "cdr"))
	if skill2_state == "cooldown" and skill2_timer > 0.0:
		skill2_timer *= (1.0 - Items.frac("zamanbukenin_eldiveni", "cdr"))


func item_first_hit(target: Node) -> bool:
	if not has_passive("azrailin_gozu") or target == null or not is_instance_valid(target) or not target.is_in_group("enemies"):
		return false
	if target.has_meta("azrail_marked"):
		return false
	target.set_meta("azrail_marked", true)
	return true


func heal_power_mult() -> float:
	return 1.0 + maxf(0.0, get_heal_shield_power())


func get_heal_shield_power() -> float:
	var p: float = heal_shield_power
	if has_passive("sifa_feneri"):
		p += Items.frac("sifa_feneri", "heal_power")
	if GameManager.selected_char_id == 10 and has_evo("melek_r2"):
		p += EVO_MELEK_HEAL_SHIELD_POWER
	return p


func _item_light_guard_on_support(ally: Node) -> void:
	_item_breeze_on_support(ally)
	if not has_passive("isigin_muhafizi") or ally == null or not is_instance_valid(ally) or not ("peer_id" in ally):
		return
	var pid: int = int(ally.peer_id)
	if pid <= 0 or not NetworkManager.net_active(self):
		return
	var now: int = Time.get_ticks_msec()
	if now - int(_light_guard_sent.get(pid, -100000)) < int(ITEM_LIGHT_GUARD_SEND_GAP * 1000.0):
		return
	_light_guard_sent[pid] = now
	NetworkManager.grant_light_guard_buff.rpc_id(pid, Items.val("isigin_muhafizi", "time"))


func apply_light_guard_buff(duration: float) -> void:
	if is_dead:
		return
	if _light_guard_timer <= 0.0:
		damage_bonus += Items.val("isigin_muhafizi", "power")
		item_fire_rate_percent += Items.frac("isigin_muhafizi", "attack_speed")
		_apply_weapon_bonuses()
		_item_fx("light_guard")
	_light_guard_timer = maxf(_light_guard_timer, duration)


func _end_light_guard_buff() -> void:
	_light_guard_timer = 0.0
	damage_bonus -= Items.val("isigin_muhafizi", "power")
	item_fire_rate_percent -= Items.frac("isigin_muhafizi", "attack_speed")
	_apply_weapon_bonuses()


var _breeze_timer: float = 0.0
var _breeze_dodge_applied: float = 0.0
var _breeze_speed_applied: float = 0.0
var _breeze_sent: Dictionary = {}


func _item_breeze_on_support(ally: Node) -> void:
	if not has_passive("esintinin_lutfu") or ally == null or not is_instance_valid(ally) or not ("peer_id" in ally):
		return
	var pid: int = int(ally.peer_id)
	if pid <= 0 or not NetworkManager.net_active(self):
		return
	var now: int = Time.get_ticks_msec()
	if now - int(_breeze_sent.get(pid, -100000)) < int(ITEM_LIGHT_GUARD_SEND_GAP * 1000.0):
		return
	_breeze_sent[pid] = now
	BalanceLogScript.on_util("s:esya_esintinin_lutfu", "uses")
	NetworkManager.grant_breeze_buff.rpc_id(pid, Items.val("esintinin_lutfu", "time"))


func apply_breeze_buff(duration: float) -> void:
	if is_dead or duration <= 0.0:
		return
	if _breeze_timer <= 0.0:
		_breeze_dodge_applied = Items.frac("esintinin_lutfu", "dodge")
		_breeze_speed_applied = Items.frac("esintinin_lutfu", "speed")
		dodge_chance = clampf(dodge_chance + _breeze_dodge_applied, 0.0, 1.0)
		item_speed_percent += _breeze_speed_applied
		stats_changed.emit()
		_item_fx("breeze")
	_breeze_timer = maxf(_breeze_timer, duration)


func _end_breeze_buff() -> void:
	_breeze_timer = 0.0
	dodge_chance = clampf(dodge_chance - _breeze_dodge_applied, 0.0, 1.0)
	item_speed_percent -= _breeze_speed_applied
	_breeze_dodge_applied = 0.0
	_breeze_speed_applied = 0.0
	stats_changed.emit()


var _item_kor_timer: float = 1.0
var _item_hale_timer: float = 0.0
var _item_dev_kani_ap: float = 0.0
const ItemAuraFxScene: PackedScene = preload("res://scenes/fx_item_aura.tscn")
const ItemHalePullFxScene: PackedScene = preload("res://scenes/fx_item_hale_pull.tscn")


func _sync_dev_kani_ap() -> void:
	var want: float = floorf(max_health * Items.frac("dev_kani_muskasi", "percent")) if has_passive("dev_kani_muskasi") else 0.0
	if not is_equal_approx(want, _item_dev_kani_ap):
		damage_bonus += want - _item_dev_kani_ap
		_item_dev_kani_ap = want
		_apply_weapon_bonuses()
		stats_changed.emit()


func _process_item_auras(rd: float) -> void:
	if is_dead or rd <= 0.0 or is_safe_zone_frozen():
		return
	if has_passive("kor_kuresi"):
		_item_kor_timer -= rd
		if _item_kor_timer <= 0.0:
			_item_kor_timer = 1.0
			_item_kor_pulse()
	if has_passive("soguran_hale"):
		_item_hale_timer -= rd
		if _item_hale_timer <= 0.0:
			_item_hale_timer = maxf(0.5, Items.val("soguran_hale", "interval"))
			_item_hale_pulse()


func _item_kor_pulse() -> void:
	var r: float = Items.val("kor_kuresi", "radius")
	var dmg: float = max_health * Items.frac("kor_kuresi", "percent")
	if dmg > 0.0:
		for e in EnemyQueryScript.candidates(get_tree(), global_position, r):
			if not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("take_damage"):
				continue
			if global_position.distance_to((e as Node2D).global_position) > r:
				continue
			BalanceLogScript.tag(&"s:esya_kor_kuresi")
			e.take_damage(dmg, false, 0.0, true)
	_play_and_broadcast_skill_fx(ItemAuraFxScene, {"kind": "kor", "hold": 1.0, "radius": r})


func _item_hale_pulse() -> void:
	var r: float = Items.val("soguran_hale", "radius")
	var gained: float = 0.0
	var targets: Array = []
	for e in EnemyQueryScript.candidates(get_tree(), global_position, r):
		if not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("drain_item_shield"):
			continue
		if global_position.distance_to((e as Node2D).global_position) > r:
			continue
		var strong: bool = e.get("is_boss") == true or e.get("is_elite") == true
		var got: float = float(e.drain_item_shield(Items.frac("soguran_hale", "elite" if strong else "percent")))
		gained += got
		if got > 0.0 and targets.size() < 8:
			targets.append((e as Node2D).global_position + Vector2(0.0, -12.0) - global_position)
	if gained > 0.0 and item_shield_max > 0.0:
		var before: float = item_shield_hp
		heal_shield(gained, true, false)
		BalanceLogScript.on_gain("s:esya_soguran_hale", 0.0, item_shield_hp - before)
	if not targets.is_empty():
		_play_and_broadcast_skill_fx(ItemHalePullFxScene, {"targets": targets})


func _item_fx(fx_name: String) -> void:
	var path: String = "res://scenes/fx_item_%s.tscn" % fx_name
	if not ResourceLoader.exists(path):
		return
	var scene: PackedScene = load(path) as PackedScene
	if scene:
		_play_and_broadcast_skill_fx(scene)


var pembe_q_charges: int = PembeMath.Q_MAX_CHARGES
var _pembe_q_recharge_timer: float = 0.0
var _pembe_q_recharge_total: float = 0.0
var _pembe_wall_seq: int = 0
var _pembe_e_active: bool = false
var _pembe_push_seen: int = 0
var _pembe_push_end_msec: int = 0
var _pembe_push_restart: bool = false
var _pembe_r_active: bool = false
var _pembe_r_t: float = 0.0
var _pembe_r_angle: float = 0.0
var _pembe_r_next_tick: float = 0.0
var _pembe_move_dir: Vector2 = Vector2.ZERO
var _pembe_move_msec: int = -100000
var _pembe_driver: Node = null
var _pembe_charging: bool = false
var _pembe_charge_t: float = 0.0
var _pembe_charge_dir: Vector2 = Vector2.DOWN
var _pembe_wall_reach: float = PembeMath.WALL_D1
var _pembe_aim_next: Vector2 = Vector2.ZERO
var _pembe_aim_t: float = 0.0
var _pembe_mana_warned: bool = false
var _pembe_armor: float = 0.0
var _pembe_armor_max: float = 0.0
var _pembe_armor_timer: float = 0.0
var _pembe_armor_fx: Node = null


func _is_pembe() -> bool:
	return PembeMath.is_pembe(GameManager.selected_char_id)


func _process_pembe_armor(delta: float) -> void:
	if _pembe_armor_fx == null or not is_instance_valid(_pembe_armor_fx):
		_pembe_armor_fx = PembeArmorFxScript.ensure(self)
	_pembe_armor_timer -= delta
	if _pembe_armor_timer > 0.0:
		return
	_pembe_armor_timer = PembeMath.P_INTERVAL
	_pembe_armor_max = maxf(1.0, damage_bonus * PembeMath.P_ARMOR_RATIO)
	_pembe_armor = _pembe_armor_max
	_pembe_armor_changed()


func _pembe_armor_take(amount: float) -> float:
	var res: Vector2 = PembeMath.armor_absorb(_pembe_armor, amount)
	BalanceLogScript.on_prevented("s:pembe_zirh", amount - res.y)
	_spawn_floating_text("%d" % int(round(_pembe_armor - res.x)), HudThemeScript.ARMOR_BAR.lightened(0.3))
	_pembe_armor = res.x
	_pembe_armor_changed()
	return res.y


func _pembe_clear_armor() -> void:
	if _pembe_armor <= 0.0 and _pembe_armor_max <= 0.0:
		return
	_pembe_armor = 0.0
	_pembe_armor_max = 0.0
	_pembe_armor_changed()


func _pembe_armor_changed() -> void:
	if overhead_bar != null:
		overhead_bar.set_armor(_pembe_armor)
	item_shield_changed.emit(item_shield_hp, item_shield_max)


func pembe_armor_values() -> Vector2:
	return Vector2(_pembe_armor, _pembe_armor_max)


func _pembe_facing_vector() -> Vector2:
	match facing:
		"left":
			return Vector2.LEFT
		"right":
			return Vector2.RIGHT
		"up":
			return Vector2.UP
	return Vector2.DOWN


func _process_pembe(delta: float) -> void:
	if not _is_pembe():
		return
	if _pembe_driver == null or not is_instance_valid(_pembe_driver):
		_pembe_driver = PembeFxScript.ensure_driver(self)
	if is_dead or is_downed:
		_pembe_cancel_charge()
		if _pembe_e_active:
			_pembe_cancel_flight()
		if _pembe_r_active:
			_pembe_cancel_beam()
		_pembe_clear_armor()
		return
	_process_pembe_armor(delta)
	_process_pembe_focus(delta)
	if _pembe_r_active:
		_pembe_r_t += delta
		if _pembe_r_t >= PembeMath.R_RIN_TIME:
			CameraShakeScript.hold(PembeMath.R_SHAKE)
		var beam_end: float = PembeMath.R_DURATION - PembeMath.R_RIN_TIME + 0.001
		var guard: int = 0
		while _pembe_r_t >= _pembe_r_next_tick and _pembe_r_next_tick <= beam_end and guard < 4:
			guard += 1
			_pembe_beam_tick()
			_pembe_r_next_tick += PembeMath.R_TICK


func get_pembe_net_state() -> Array:
	return [1 if _pembe_e_active else 0, 1 if _pembe_r_active else 0, snappedf(_pembe_r_angle, 0.001), 1 if _pembe_charging else 0,
		int(ceil(_pembe_armor)), int(ceil(_pembe_armor_max))]


func pembe_fx_state() -> Array:
	return [_pembe_e_active, _pembe_r_active, _pembe_r_angle, _pembe_charging]


func _pembe_steer(input_direction: Vector2, delta: float) -> void:
	if input_direction.length() > 0.1:
		_pembe_move_dir = input_direction.normalized()
		_pembe_move_msec = Time.get_ticks_msec()
	if _pembe_charging and not _pembe_r_active:
		_pembe_aim_charge(input_direction, delta)
	if not _pembe_r_active:
		return
	if input_direction.length() > 0.1:
		_pembe_r_angle = rotate_toward(_pembe_r_angle, input_direction.angle(), PembeMath.R_TURN_RATE * delta)
	facing = PembeMath.facing_of_angle(_pembe_r_angle)


func _pembe_anim_clip() -> String:
	if _pembe_r_active:
		var left: float = skill3_timer if skill3_state == "active" else 0.0
		if left <= PembeMath.R_RIN_TIME:
			return PembeMath.ROUT_PREFIX + facing
		if _pembe_r_t < PembeMath.R_RIN_TIME:
			return PembeMath.RIN_PREFIX + facing
		return PembeMath.RFORM_PREFIX + facing
	return PembeMath.fly_clip(facing, Time.get_ticks_msec() < _pembe_push_end_msec)


func _pembe_aim_charge(input_direction: Vector2, delta: float) -> void:
	if input_direction.length() <= 0.1:
		_pembe_aim_next = Vector2.ZERO
		return
	var d := Vector2.from_angle(snappedf(input_direction.angle(), PI / 4.0))
	if not d.is_equal_approx(_pembe_aim_next):
		_pembe_aim_next = d
		_pembe_aim_t = 0.0
	_pembe_aim_t += delta
	if _pembe_aim_t >= PembeMath.WALL_AIM_SETTLE:
		_pembe_charge_dir = d
		facing = CharAnim.facing_of(d)


func _skill2_base_cost() -> float:
	return (item_shield_max * SKILL2_SHIELD_COST_PERCENT_OF_MAX + SKILL2_SHIELD_COST_FLAT) * (1.0 - item_skill_shield_cost_reduction)


func _pembe_wall_base_cost() -> float:
	return _skill2_base_cost()


func _pembe_affordable_reach() -> float:
	var base: float = _pembe_wall_base_cost()
	if base <= 0.0:
		return PembeMath.WALL_REACH_MAX
	return PembeMath.wall_reach_for_cost_mult((item_shield_hp + _kalkan_bagi_borrowable_shield()) / base - 0.001)


const HoldBarScript := preload("res://scripts/hold_bar.gd")
var _hold_bar: Node2D = null


func hold_bar_show(ratio: float) -> void:
	if _hold_bar == null:
		_hold_bar = HoldBarScript.new()
		add_child(_hold_bar)
	_hold_bar.show_progress(ratio)


func hold_bar_release() -> void:
	if _hold_bar != null:
		_hold_bar.release()


func hold_bar_cancel() -> void:
	if _hold_bar != null:
		_hold_bar.cancel()


func _pembe_begin_charge() -> void:
	if _pembe_charging or _paladin_movement_locked or _menu_input_locked:
		return
	if pembe_q_charges <= 0:
		_spawn_floating_text("YÜK YOK", Color(1.0, 0.55, 0.25))
		return
	if not _has_enough_ability_shield(_pembe_wall_base_cost()):
		_spawn_floating_text("MANA YETERSİZ", Color(0.4, 0.7, 1.0))
		return
	_pembe_charge_dir = _pembe_wall_dir()
	_pembe_charging = true
	_pembe_charge_t = 0.0
	_pembe_wall_reach = PembeMath.WALL_D1
	_pembe_aim_next = Vector2.ZERO
	_pembe_mana_warned = false
	velocity = Vector2.ZERO
	if not _pembe_r_active:
		facing = CharAnim.facing_of(_pembe_charge_dir)
	hold_bar_show(0.0)


func _pembe_cancel_charge() -> void:
	_pembe_charging = false
	_pembe_charge_t = 0.0
	_pembe_wall_reach = PembeMath.WALL_D1


func _pembe_charge_interrupted() -> bool:
	return is_dead or is_downed or is_stunned or is_chat_typing or in_limbo or is_in_merchant_zone or _menu_input_locked \
			or GameManager.run_surrendered or Time.get_ticks_msec() < _ui_skill_block_until_msec or get_skill2_id() != PembeMath.WALL_SKILL_ID


func _process_pembe_charge(delta: float) -> void:
	if not _pembe_charging:
		return
	if _pembe_charge_interrupted():
		_pembe_cancel_charge()
		hold_bar_cancel()
		return
	if not _in_held("skill2"):
		_pembe_release_charge()
		hold_bar_release()
		return
	_pembe_charge_t = minf(_pembe_charge_t + delta, PembeMath.WALL_CHARGE_TIME)
	_pembe_update_reach()
	hold_bar_show(_pembe_charge_t / PembeMath.WALL_CHARGE_TIME)


func _pembe_update_reach() -> void:
	var want: float = PembeMath.wall_reach_at(_pembe_charge_t)
	var afford: float = _pembe_affordable_reach()
	if want > afford and not _pembe_mana_warned:
		_pembe_mana_warned = true
		_spawn_floating_text("MANA YETERSİZ", Color(0.4, 0.7, 1.0))
	_pembe_wall_reach = PembeMath.wall_open_reach(to_global(PembeMath.FEET_LOCAL), _pembe_charge_dir, minf(want, afford))


func _pembe_release_charge() -> void:
	_pembe_update_reach()
	_pembe_charging = false
	_pembe_try_wall(_pembe_charge_dir)
	_pembe_cancel_charge()


func pembe_wall_aim() -> Array:
	return [_pembe_charge_dir, _pembe_wall_reach] if _pembe_charging else []


func _pembe_try_wall(dir: Vector2 = Vector2.ZERO) -> void:
	if pembe_q_charges <= 0:
		_spawn_floating_text("YÜK YOK", Color(1.0, 0.55, 0.25))
		return
	_pembe_charge_dir = dir if dir != Vector2.ZERO else _pembe_wall_dir()
	_activate_skill2()


func _pembe_wall_dir() -> Vector2:
	var d: Vector2 = _pembe_facing_vector()
	if Time.get_ticks_msec() - _pembe_move_msec < 150 and _pembe_move_dir.length_squared() > 0.5:
		d = _pembe_move_dir
	return Vector2.from_angle(snappedf(d.angle(), PI / 4.0))


func _skill_pembe_wall() -> void:
	pembe_q_charges -= 1
	if _pembe_q_recharge_timer <= 0.0:
		_pembe_start_q_recharge()
	skill2_state = "ready"
	skill2_timer = 0.0
	var dir: Vector2 = _pembe_charge_dir
	_begin_cast_root(CAST_ROOT_TIME, dir, "push_")
	var my_peer: int = multiplayer.get_unique_id() if NetworkManager.net_active(self) else 0
	_pembe_wall_seq += 1
	var feet: Vector2 = to_global(PembeMath.FEET_LOCAL)
	var hp_max: float = PembeMath.wall_hp(damage_bonus, has_evo("pembe_e1"))
	var explode: bool = has_evo("pembe_ef")
	var amp: bool = has_evo("pembe_e4")
	var host_here: bool = not NetworkManager.net_active(self) or NetworkManager.is_host
	NetworkManager.spawn_pembe_wall(get_tree().current_scene, my_peer, _pembe_wall_seq, dir, feet, hp_max, true, host_here, _pembe_on_wall_sweep,
		explode, _pembe_on_wall_end, amp, _pembe_wall_reach)
	if NetworkManager.net_active(self):
		NetworkManager.broadcast_pembe_wall.rpc(my_peer, _pembe_wall_seq, dir, feet, hp_max, explode, amp, _pembe_wall_reach)


func _pembe_on_wall_sweep(e: Node2D) -> void:
	if not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("take_damage"):
		return
	var is_crit: bool = _roll_ability_crit()
	var ratio: float = PembeMath.EVO_Q_DAMAGE_RATIO if has_evo("pembe_e2") else PembeMath.WALL_DAMAGE_RATIO
	BalanceLogScript.tag(&"s:pembe_cam")
	e.take_damage(_apply_ability_crit(damage_bonus * ratio, is_crit), is_crit, 0.0, true)
	if has_evo("pembe_e3") and is_instance_valid(e) and e.get("is_dead") != true and e.has_method("apply_stun"):
		e.apply_stun(PembeMath.EVO_Q_SWEEP_STUN)


func _pembe_on_wall_end(_wall: Node, center: Vector2, radius: float) -> void:
	if is_dead:
		return
	CameraShakeScript.add_at(center, 0.22)
	for e in EnemyQueryScript.candidates(get_tree(), center, radius + 30.0):
		if not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("take_damage"):
			continue
		var br: float = float(e.get("_body_radius")) if e.get("_body_radius") != null else 12.0
		if (e as Node2D).global_position.distance_to(center) > radius + br * 0.5:
			continue
		var is_crit: bool = _roll_ability_crit()
		BalanceLogScript.tag(&"s:pembe_cam_patlama")
		e.take_damage(_apply_ability_crit(damage_bonus * PembeMath.EVO_Q_BLAST_RATIO, is_crit), is_crit, 0.0, true)
		if is_instance_valid(e) and e.get("is_dead") != true and e.has_method("apply_stun"):
			e.apply_stun(PembeMath.EVO_Q_BLAST_STUN)


func _pembe_q_recharge_time() -> float:
	return float(_skill2_timing_for(PembeMath.WALL_SKILL_ID).get("cooldown", PembeMath.Q_RECHARGE)) * (1.0 - get_cooldown_reduction())


func _pembe_start_q_recharge() -> void:
	_pembe_q_recharge_total = maxf(0.01, _pembe_q_recharge_time())
	_pembe_q_recharge_timer = _pembe_q_recharge_total


func _process_pembe_q_charges(delta: float) -> void:
	if get_skill2_id() != PembeMath.WALL_SKILL_ID or pembe_q_charges >= PembeMath.Q_MAX_CHARGES:
		return
	_pembe_q_recharge_timer -= delta * _skill_cd_rate()
	if _pembe_q_recharge_timer <= 0.0:
		pembe_q_charges += 1
		_pembe_q_recharge_timer = 0.0
		if pembe_q_charges < PembeMath.Q_MAX_CHARGES:
			_pembe_start_q_recharge()


func get_pembe_wall_charge_state() -> Dictionary:
	if get_skill2_id() != PembeMath.WALL_SKILL_ID:
		return {}
	var full: bool = pembe_q_charges >= PembeMath.Q_MAX_CHARGES
	var fraction: float = 1.0 if full or _pembe_q_recharge_total <= 0.0 \
		else clampf(1.0 - _pembe_q_recharge_timer / _pembe_q_recharge_total, 0.0, 1.0)
	return {
		"charges": pembe_q_charges,
		"max": PembeMath.Q_MAX_CHARGES,
		"fraction": fraction,
		"remaining": 0.0 if full else _pembe_q_recharge_timer,
	}


func _skill_pembe_flight() -> void:
	_pembe_e_active = true
	_pembe_prisoned.clear()
	_pembe_kill_heal = 0.0
	skill_speed_multiplier = 1.0 + PembeMath.E_SPEED_BONUS
	_notify_enchants_skill_used()


func _end_pembe_flight() -> void:
	_pembe_e_active = false
	skill_speed_multiplier = 1.0


func _pembe_cancel_flight() -> void:
	if skill_state != "active":
		_end_pembe_flight()
		return
	_end_skill_effects()
	skill_state = "cooldown"
	skill_timer = _skill_cooldown
	skill_total_elapsed = _skill_duration


func pembe_salvo_interval() -> float:
	return PembeMath.salvo_interval(1.0 / (1.0 + maxf(0.0, get_attack_speed_bonus_percent()) / 100.0))


func _pembe_face_aim() -> void:
	if not _pembe_e_active or _pembe_r_active or is_dead:
		_pembe_push_end_msec = 0
		return
	if _pembe_driver == null or not is_instance_valid(_pembe_driver) or not _pembe_driver.has_method("aim_dir"):
		return
	var seq: int = int(_pembe_driver.get("push_seq"))
	if seq != _pembe_push_seen:
		_pembe_push_seen = seq
		_pembe_push_restart = true
		_pembe_push_end_msec = Time.get_ticks_msec() + int(PembeMath.push_time(pembe_salvo_interval()) * 1000.0)
	var v: Vector2 = _pembe_driver.call("aim_dir")
	if v != Vector2.ZERO and not _pembe_charging:
		facing = PembeMath.aim_facing(v, facing)


func _pembe_on_blade_hit(e: Node2D, amp: float = 1.0) -> void:
	if is_dead or not is_instance_valid(e) or not e.is_inside_tree() or e.get("is_dead") == true or not e.has_method("take_damage"):
		return
	var is_crit: bool = _roll_ability_crit()
	var dmg: float = _apply_ability_crit(damage_bonus * PembeMath.E_BLADE_RATIO, is_crit) * amp
	if e == _pembe_focus_target:
		_pembe_focus_dmg += dmg
	BalanceLogScript.tag(&"s:pembe_diken")
	CrowdGuardScript.strike(e, true, dmg, is_crit)
	if has_evo("pembe_q3") and (not is_instance_valid(e) or e.get("is_dead") == true):
		var amt: float = minf(max_health * PembeMath.EVO_E_KILL_HEAL, max_health * PembeMath.EVO_E_HEAL_CAP - _pembe_kill_heal)
		if amt > 0.0:
			_pembe_kill_heal += amt
			heal(amt, true, &"s:pembe_kalp")


var _pembe_focus_target: Node2D = null
var _pembe_focus_t: float = 0.0
var _pembe_focus_dmg: float = 0.0
var _pembe_prisoned: Dictionary = {}
var _pembe_kill_heal: float = 0.0


func _process_pembe_focus(delta: float) -> void:
	var tg: Variant = _pembe_driver.get("aim_target") if _pembe_e_active and has_evo("pembe_q1") and _pembe_driver != null and is_instance_valid(_pembe_driver) else null
	if not PembeMath.is_priority_target(tg) or (tg as Node2D).get("is_dead") == true:
		_pembe_focus_target = null
		_pembe_focus_t = 0.0
		_pembe_focus_dmg = 0.0
		return
	if tg != _pembe_focus_target:
		_pembe_focus_target = tg
		_pembe_focus_t = 0.0
		_pembe_focus_dmg = 0.0
	_pembe_focus_t += delta
	var id: int = (tg as Object).get_instance_id()
	if _pembe_focus_t >= PembeMath.E_FOCUS_TIME and _pembe_focus_dmg > 0.0 and not _pembe_prisoned.has(id) and (tg as Node).has_method("apply_pembe_prison"):
		_pembe_prisoned[id] = true
		(tg as Node).call("apply_pembe_prison", PembeMath.E_PRISON_TIME, _pembe_focus_dmg)


func pembe_weapon_glow() -> bool:
	return _is_pembe() and _pembe_e_active and has_evo("pembe_qf") and not is_dead


func pembe_weapon_true_ratio() -> float:
	return PembeMath.EVO_E_WEAPON_TRUE if pembe_weapon_glow() else 0.0


func _skill_pembe_beam() -> void:
	_pembe_r_active = true
	_pembe_r_t = 0.0
	_pembe_r_next_tick = PembeMath.R_FIRST_TICK
	_pembe_r_angle = _pembe_facing_vector().angle()
	velocity = Vector2.ZERO
	_notify_enchants_skill_used()
	if has_evo("pembe_r3"):
		if NetworkManager.net_active(self) and not NetworkManager.is_host:
			NetworkManager.request_pembe_mass_fear.rpc_id(NetworkManager._host_peer_id(), global_position, PembeMath.EVO_R_FEAR_TIME)
		else:
			NetworkManager.pembe_mass_fear(global_position, PembeMath.EVO_R_FEAR_TIME)


func _end_pembe_beam() -> void:
	_pembe_r_active = false


func _pembe_cancel_beam() -> void:
	if skill3_state != "active":
		_end_pembe_beam()
		return
	_end_skill3_effects()
	skill3_state = "cooldown"
	skill3_timer = _skill3_cooldown
	skill3_total_elapsed = _skill3_duration


func _pembe_beam_tick() -> void:
	var origin: Vector2 = global_position + PembeMath.chest_offset(PembeMath.facing_of_angle(_pembe_r_angle))
	var half_w: float = PembeMath.R_BEAM_W * 0.5 * PembeMath.WORLD_TEXEL
	for e in PembeMath.beam_targets(get_tree(), origin, _pembe_r_angle, half_w):
		if not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("take_damage"):
			continue
		var is_crit: bool = _roll_ability_crit()
		BalanceLogScript.tag(&"s:pembe_isin")
		e.take_damage(_apply_ability_crit(damage_bonus * PembeMath.R_DAMAGE_RATIO, is_crit), is_crit, 1.0 if has_evo("pembe_rf") else 0.0, true)
		if has_evo("pembe_r1") and is_instance_valid(e) and e.has_method("apply_skill_push"):
			e.call("apply_skill_push", Vector2.from_angle(_pembe_r_angle), PembeMath.EVO_R_PUSH, true)


var _dmc_passive_timer: float = 0.0
var _dmc_q_active: bool = false
var _dmc_q_stored: float = 0.0
var _dmc_q_taunt_timer: float = 0.0
var _dmc_q_taunted: Dictionary = {}
var _dmc_e_active: bool = false
var _dmc_bull: Dictionary = {"a": 0.0, "w": 0.0, "v": Vector2.ZERO}
var _dmc_bull_phase: int = 0
var _dmc_bull_time: float = 0.0
var _dmc_bull_after: float = 0.0
const DMC_RUN_ANIM_SPEED := 1.05
var _dmc_r_active: bool = false
var _dmc_r_tick_timer: float = 0.0
var _dmc_r_hp_add: float = 0.0
var _dmc_fx_ready: bool = false


func _is_demirci() -> bool:
	return DemirciMath.is_demirci(GameManager.selected_char_id)


func demirci_fx_state() -> Array:
	if is_dead:
		return [false, false, false, 0.0]
	return [_dmc_q_active, _dmc_e_active, _dmc_r_active, _dmc_q_ratio()]


func get_demirci_net_state() -> Array:
	return [1 if _dmc_q_active else 0, _dmc_bull_phase, 1 if _dmc_r_active else 0, snappedf(_dmc_q_ratio(), 0.01), snappedf(float(_dmc_bull["a"]), 0.01)]


func demirci_q_stored() -> float:
	return _dmc_q_stored


func _dmc_q_ratio() -> float:
	if not _dmc_q_active or max_health <= 0.0:
		return 0.0
	return clampf(_dmc_q_stored / max_health, 0.0, 1.0)


func _dmc_cc_immune() -> bool:
	return is_golem_transforming() or (_dmc_r_active and has_evo("demirci_r2"))


func _dmc_move_mult() -> float:
	return 1.0 + DemirciMath.EVO_R2_MOVE_BONUS if _dmc_cc_immune() else 1.0


func _dmc_reduce_taken(amount: float) -> float:
	var m: float = 1.0
	if _dmc_q_active and has_evo("demirci_q3"):
		m *= DemirciMath.EVO_Q3_DAMAGE_TAKEN_MULT
	if _dmc_r_active and has_evo("demirci_r1"):
		m *= DemirciMath.EVO_R1_DAMAGE_TAKEN_MULT
	if m >= 1.0:
		return amount
	BalanceLogScript.on_prevented("s:demirci_sert_deri" if _dmc_q_active and has_evo("demirci_q3") else "s:demirci_sertlesmis", amount * (1.0 - m))
	return amount * m


func _process_demirci(delta: float) -> void:
	if not _is_demirci():
		return
	if not _dmc_fx_ready:
		_dmc_fx_ready = true
		DemirciFxScript.ensure(self)
	if is_dead or is_downed:
		if _dmc_e_active:
			_dmc_end_e()
		return
	_dmc_tick_passive(delta)
	_dmc_tick_q(delta)
	_dmc_tick_e(delta)
	_dmc_tick_r(delta)


func _dmc_tick_passive(delta: float) -> void:
	_dmc_passive_timer += delta
	if _dmc_passive_timer < DemirciMath.PASSIVE_TICK:
		return
	_dmc_passive_timer -= DemirciMath.PASSIVE_TICK
	if health >= max_health:
		return
	heal(DemirciMath.passive_heal(health, max_health), true, &"s:demirci_pasif", true)


func _skill_demirci_q() -> void:
	_dmc_q_active = true
	_dmc_q_stored = 0.0
	_dmc_q_taunted.clear()
	_toggle_mark_opened("skill")
	_begin_cast_root(DemirciMath.ROAR_ROOT_TIME, Vector2.ZERO, DemirciMath.ACTION_ROAR)
	_dmc_taunt_wave()
	_dmc_q_taunt_timer = DemirciMath.Q_RETAUNT_INTERVAL
	_play_skill_sfx("sovalye_taunt")


func _dmc_taunt_wave() -> void:
	if not is_inside_tree():
		return
	var left: float = maxf(0.2, skill_timer)
	for e in Enemy.get_enemies_near(get_tree(), global_position, DemirciMath.q_taunt_radius(has_evo("demirci_q1"))):
		if not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("apply_taunt"):
			continue
		var key: int = e.get_instance_id()
		if _dmc_q_taunted.has(key):
			continue
		_dmc_q_taunted[key] = true
		e.apply_taunt(left, self)


func _dmc_tick_q(delta: float) -> void:
	if not _dmc_q_active:
		return
	if skill_state != "active":
		_dmc_q_burst()
		return
	_dmc_q_taunt_timer -= delta
	if _dmc_q_taunt_timer <= 0.0:
		_dmc_q_taunt_timer += DemirciMath.Q_RETAUNT_INTERVAL
		_dmc_taunt_wave()


func _dmc_q_burst() -> void:
	if not _dmc_q_active:
		return
	_dmc_q_active = false
	var stored: float = _dmc_q_stored
	_dmc_q_stored = 0.0
	_dmc_q_taunted.clear()
	if is_dead or not is_inside_tree():
		return
	_evo_world_fx(FxDemirciBurstScene, global_position + DemirciMath.FEET_LOCAL * absf(global_scale.y), DemirciMath.Q_BURST_RADIUS)
	_play_skill_sfx("sovalye_taunt", 0.7)
	if stored < 1.0:
		return
	var dmg: float = DemirciMath.q_burst_damage(stored, level, has_evo("demirci_q2"))
	var stun: bool = has_evo("demirci_qf")
	for e in Enemy.get_enemies_near(get_tree(), global_position, DemirciMath.Q_BURST_RADIUS):
		if not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("take_damage"):
			continue
		BalanceLogScript.tag(&"s:demirci_ors")
		e.take_damage(dmg, false, 0.0, true)
		if stun and is_instance_valid(e) and e.has_method("apply_stun"):
			e.apply_stun(DemirciMath.EVO_QF_STUN)
	if stun:
		heal(stored * DemirciMath.EVO_QF_HEAL_OF_STORED, true, &"s:demirci_sarsici")
	_spawn_floating_text(Loc.t("ÖFKE %d") % int(round(dmg)), Color(1.0, 0.55, 0.25), true, -58.0)


func _dmc_toggle_e() -> void:
	if _dmc_e_active:
		if _dmc_bull_time >= DemirciMath.BULL_STOP_GUARD:
			_dmc_bull_finish(false)
	elif skill2_state == "ready":
		_dmc_start_e()


func _dmc_bull_blocked() -> bool:
	return is_in_merchant_zone or is_indoors or cadi_ride_host_peer != 0 or HouseSiege.sheltered(self)


func _dmc_start_e() -> void:
	if _dmc_e_active or skill2_state != "ready" or is_dead or is_downed or is_stunned or _dmc_bull_blocked():
		return
	if not _vampir_try_pay_health(_vampir_skill_health_cost(DemirciMath.E_HEALTH_COST), true):
		return
	var timing: Dictionary = _skill2_timing_for(DemirciMath.E_SKILL_ID)
	_skill2_duration = float(timing["duration"])
	_skill2_cooldown = float(timing["cooldown"])
	skill2_state = "active"
	skill2_timer = _skill2_duration
	skill2_total_elapsed = 0.0
	_dmc_e_active = true
	_dmc_bull_phase = 1
	_dmc_bull_time = 0.0
	_cast_root_left = 0.0
	var dir: Vector2 = _in_move()
	if dir.length() < 0.2:
		dir = _facing_to_vector(facing)
	_dmc_bull = {"a": dir.angle(), "w": 0.0, "v": dir.normalized() * DemirciMath.BULL_START_SPEED}
	var pile: Node2D = BuldozerPile.of(self)
	pile.set("capacity", DemirciMath.bull_capacity(has_evo("demirci_e1")))
	pile.set("sling", has_evo("demirci_e3"))
	pile.set("on_hit", _dmc_bull_hit)
	pile.set("on_blocked", _dmc_bull_finish.bind(true))
	pile.call("begin", dir.angle())
	_notify_enchants_skill_used()
	_play_skill_sfx("shaman_golem_e", 0.85)


func _dmc_bull_drive(input_direction: Vector2, delta: float) -> Vector2:
	_dmc_bull_time += delta
	_ice_vel = Vector2.ZERO
	_ice_active = false
	var steer: Vector2 = Vector2.ZERO if _menu_input_locked or is_chat_typing else input_direction
	var k: float = clampf(get_effective_move_speed() / maxf(1.0, speed), DemirciMath.BULL_MULT_MIN, DemirciMath.BULL_MULT_MAX)
	DemirciMath.bull_steer(_dmc_bull, steer, int(BuldozerPile.of(self).call("weight")), k, delta)
	velocity = _dmc_bull["v"]
	return Vector2.from_angle(float(_dmc_bull["a"]))


func _dmc_bull_moved(from: Vector2, delta: float) -> void:
	var real: Vector2 = (global_position - from) / maxf(0.0001, delta)
	var want: float = (_dmc_bull["v"] as Vector2).length()
	if real.length() < want * 0.98:
		_dmc_bull["v"] = real
	if real.length() < want * DemirciMath.BULL_WALL_LOSS and _dmc_bull_time > DemirciMath.BULL_WALL_GRACE:
		_dmc_bull_finish(true)
		return
	var pile: Node2D = BuldozerPile.of(self)
	pile.set("angle", float(_dmc_bull["a"]))
	pile.set("vel", real)


func _dmc_bull_finish(wall: bool) -> void:
	if not _dmc_e_active:
		return
	var hard: bool = wall or has_evo("demirci_ef")
	_dmc_close_e()
	_dmc_bull_phase = 3 if hard else 2
	_dmc_bull_after = DemirciMath.SLAM_ROOT_TIME
	BuldozerPile.of(self).call("slam", hard)
	velocity = Vector2.ZERO
	_begin_cast_root(DemirciMath.SLAM_ROOT_TIME, Vector2.from_angle(float(_dmc_bull["a"])), DemirciMath.ACTION_SLAM)


func _dmc_end_e() -> void:
	if _dmc_bull_phase == 0:
		return
	if _dmc_e_active:
		_dmc_close_e()
	_dmc_bull_phase = 0
	BuldozerPile.of(self).call("release")


func _dmc_close_e() -> void:
	_dmc_e_active = false
	if skill2_state == "active":
		skill2_state = "cooldown"
		_skill2_duration = 0.0
		_skill2_cooldown = float(_skill2_timing_for(DemirciMath.E_SKILL_ID)["cooldown"])
		skill2_timer = _skill2_cooldown
		skill2_total_elapsed = 0.0


func _dmc_tick_e(delta: float) -> void:
	if _dmc_e_active:
		if is_stunned or _dmc_bull_blocked():
			_dmc_end_e()
		return
	if _dmc_bull_phase > 0:
		_dmc_bull_after -= delta
		if _dmc_bull_after <= 0.0:
			_dmc_bull_phase = 0


func _dmc_bull_hit(e: Node, kind: StringName, weight: float, wall: bool) -> void:
	if not is_instance_valid(e) or not e.has_method("take_damage"):
		return
	var dmg: float = DemirciMath.bull_damage(kind, damage_bonus, max_health, item_shield_max, weight, wall, has_evo("demirci_e3"))
	var is_crit: bool = _roll_ability_crit()
	BalanceLogScript.tag(&"s:demirci_buldozer")
	e.take_damage(_apply_ability_crit(dmg, is_crit), is_crit, 0.0, true)


func _on_bull_slammed(n: int) -> void:
	_play_skill_sfx("shaman_golem_q", 0.9)
	if n > 0 and has_evo("demirci_ef"):
		heal(max_health * DemirciMath.EVO_EF_HEAL_PER * float(n), true, &"s:demirci_yikim")


func _skill_demirci_r() -> void:
	_dmc_r_active = true
	_dmc_r_tick_timer = DemirciMath.R_TICK
	if _dmc_r_hp_add <= 0.0:
		_dmc_r_hp_add = max_health * DemirciMath.R_MAX_HP_BONUS
		max_health += _dmc_r_hp_add
		health = minf(max_health, health + _dmc_r_hp_add)
	health_changed.emit(health, max_health)
	if has_evo("demirci_rf"):
		heal(max_health * DemirciMath.EVO_RF_INSTANT_HEAL, true, &"s:demirci_kizil_tav")
	if _dmc_cc_immune():
		is_stunned = false
		_stun_left = 0.0
		_move_slow_left = 0.0
		_knockback_velocity = Vector2.ZERO
	_begin_cast_root(DemirciMath.POWER_ROOT_TIME, Vector2.ZERO, DemirciMath.ACTION_POWER)
	_play_skill_sfx("shaman_golem_form")


func _dmc_tick_r(delta: float) -> void:
	if not _dmc_r_active:
		return
	_dmc_r_tick_timer -= delta
	if _dmc_r_tick_timer > 0.0:
		return
	_dmc_r_tick_timer += DemirciMath.R_TICK
	if health < max_health:
		heal(DemirciMath.r_regen(max_health), true, &"s:demirci_tav", true)


func _dmc_end_r() -> void:
	if not _dmc_r_active:
		return
	_dmc_r_active = false
	if _dmc_r_hp_add > 0.0:
		max_health = maxf(1.0, max_health - _dmc_r_hp_add)
		health = minf(health, max_health)
		_dmc_r_hp_add = 0.0
		health_changed.emit(health, max_health)


const ARK_HIT_SOUND := "res://assets/audio/pets/dovuscu/kedi_yumruk_1.wav"
var _ark_step: int = 0
var _ark_since_first: float = 0.0
var _ark_full_cooldown: float = ArashiMath.Q_COOLDOWN
var _ark_q_queued: bool = false
var _ark_e_queued: bool = false
var _ark_busy: bool = false
var _ark_air: bool = false
var _ark_air_q: bool = false
var _ark_late_left: float = 0.0
var _ark_e_buffer: float = 0.0
var _ark_q_after_e: bool = false
var _ark_aloft: bool = false
var _ark_killed: bool = false
var _ark_pose: String = ""
var _ark_r_active: bool = false
var _ark_shield_owed: float = 0.0


func _is_arashi() -> bool:
	return ArashiMath.is_arashi(GameManager.selected_char_id)


func arashi_net_state() -> int:
	if not _ark_r_active:
		return 0
	return ArashiMath.NET_R_ON | (ArashiMath.NET_R_WIDE if has_evo("arashi_r2") else 0) | (ArashiMath.NET_R_PULL if has_evo("arashi_rf") else 0)


func get_arashi_combo_state() -> Dictionary:
	if not _is_arashi() or skill_state == "cooldown":
		return {}
	return {"charges": ArashiMath.Q_PRESSES - _ark_step, "max": ArashiMath.Q_PRESSES, "fraction": 1.0}


func _ark_move_mult() -> float:
	return 1.0 + ArashiMath.R_MOVE_BONUS if _ark_r_active else 1.0


func _ark_alive() -> bool:
	return is_inside_tree() and not is_dead and not is_downed


func _ark_blocked() -> bool:
	return is_in_merchant_zone or is_indoors or cadi_ride_host_peer != 0 or HouseSiege.sheltered(self)


func _ark_dodging() -> bool:
	return _ark_aloft and has_evo("arashi_e3")


func _ark_kick_mult() -> float:
	return ArashiMath.EVO_E1_DAMAGE_MULT if has_evo("arashi_e1") else 1.0


func _ark_punch_mult() -> float:
	return ArashiMath.EVO_Q2_DAMAGE_MULT if has_evo("arashi_q2") else 1.0


func _ark_end_all() -> void:
	_ark_aloft = false
	_ark_q_queued = false
	_ark_e_queued = false
	_ark_e_buffer = 0.0
	_ark_q_after_e = false
	_ark_air_q = false
	_ark_late_left = 0.0
	_ark_pose = ""
	if _ark_r_active:
		_cancel_active_skill3_early()


func _process_arashi(delta: float) -> void:
	if not _is_arashi():
		return
	if _ark_step > 0:
		_ark_since_first += delta
	if _ark_shield_owed > 0.0:
		heal_shield(_ark_shield_owed, true, true, &"s:arashi_pasif")
		_ark_shield_owed = 0.0
	_ark_late_left = maxf(0.0, _ark_late_left - delta)
	if _ark_q_queued and not _ark_busy:
		_ark_q_queued = false
		if skill_state == "active" and _ark_step < ArashiMath.Q_PRESSES:
			_ark_punch()
	_ark_process_leap_input(delta)
	if _ark_r_active and _ark_blocked():
		_cancel_active_skill3_early()


func _ark_process_leap_input(delta: float) -> void:
	if _ark_e_buffer > 0.0:
		_ark_e_buffer = maxf(0.0, _ark_e_buffer - delta)
		if skill2_state == "ready":
			_ark_e_buffer = 0.0
			_ark_e_queued = true
	if _ark_e_queued and not _ark_busy:
		_ark_e_queued = false
		if not _skill_keys_blocked() and not is_in_merchant_zone:
			_ark_try_leap()
	if _ark_q_after_e and not _ark_leap_pending():
		_ark_q_after_e = false
		_ark_q_queued = true


func _ark_leap_pending() -> bool:
	return _ark_e_queued or _ark_e_buffer > 0.0


func _ark_refund_coming() -> bool:
	return _ark_air and _ark_air_q and skill_state == "active" and _ark_step < ArashiMath.Q_PRESSES


func _ark_ready_leap() -> void:
	if skill2_state == "cooldown":
		skill2_state = "ready"
		skill2_timer = 0.0


func _ark_passive_cast() -> void:
	heal_shield(item_shield_max * ArashiMath.PASSIVE_CAST_SHIELD, true, true, &"s:arashi_pasif")


func _ark_hit(e: Node, ratio: float, src: StringName) -> bool:
	if not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("take_damage"):
		return false
	var is_crit: bool = _roll_ability_crit()
	var dmg: float = _apply_ability_crit(damage_bonus * ratio, is_crit)
	var hp: Variant = e.get("health")
	var real: float = dmg * CrowdGuardScript.taken(e)
	BalanceLogScript.tag(src)
	e.call("take_damage", dmg, is_crit, 0.0, true)
	if not is_instance_valid(e) or e.get("is_dead") == true or (hp != null and NetworkManager.net_active(self) and not NetworkManager.is_host and float(hp) <= real):
		_ark_killed = true
	_ark_shield_owed += (minf(real, maxf(0.0, float(hp))) if hp != null else real) * ArashiMath.PASSIVE_DAMAGE_SHIELD
	return true


func _ark_foes_near(at: Vector2, radius: float) -> Array:
	var out: Array = []
	for e in Enemy.get_enemies_near(get_tree(), at, radius + 40.0):
		if _matthew_enemy_ok(e) and (e as Node2D).global_position.distance_to(at) <= radius + minf(_matthew_enemy_radius(e), 40.0) * 0.5:
			out.append(e)
	return out


func _ark_dir() -> Vector2:
	var v: Vector2 = _in_move()
	return ArashiMath.snap8(v if v.length() > 0.1 else _facing_to_vector(facing))


func _ark_dash_end(from: Vector2, to: Vector2) -> Vector2:
	return IslandSafety.safe_dash_end(from, _matthew_q_clip(from, to))


func _ark_set_pose(prefix: String, dir: Vector2) -> void:
	if dir.length_squared() > 0.0001:
		facing = CharAnim.facing_of(dir)
	_ark_pose = prefix + facing
	if is_instance_valid(anim) and anim.sprite_frames != null and anim.sprite_frames.has_animation(_ark_pose):
		anim.play(_ark_pose)
		anim.frame = 0
		anim.speed_scale = 1.0


func _play_arashi_pose() -> bool:
	if not is_instance_valid(anim) or anim.sprite_frames == null:
		return false
	var clip: String = _ark_pose if _ark_busy else (ArashiMath.SPIN_CLIP if _ark_r_active else "")
	if clip == "" or not anim.sprite_frames.has_animation(clip):
		return false
	if anim.animation != clip:
		anim.play(clip)
	anim.speed_scale = 1.0
	return true


func _ark_sfx(key: StringName) -> void:
	_play_networked_sound(ArashiMath.sound_path(key), randf_range(0.97, 1.03), ArashiMath.sound_db(key))


func _ark_lock(on: bool) -> void:
	_ark_busy = on
	_evo_dash_lock = on
	if not on:
		_ark_pose = ""


func _skill_arashi_punch() -> void:
	_ark_step = 0
	_ark_since_first = 0.0
	_ark_full_cooldown = _skill_cooldown
	_ark_start_strike()


func _ark_start_strike() -> void:
	if _ark_air and (not _ark_air_q or not _ark_leap_pending()):
		_ark_air_q = true
	elif _ark_leap_pending():
		_ark_q_after_e = true
	elif _ark_busy:
		_ark_q_queued = true
	elif _ark_late_left > 0.0:
		_ark_late_strike()
	else:
		_ark_punch()


func _ark_press_q() -> void:
	if _ark_step <= 0 or _ark_step >= ArashiMath.Q_PRESSES:
		return
	_ark_start_strike()


func _ark_close_combo() -> void:
	_skill_cooldown = ArashiMath.q_remaining_cooldown(_ark_full_cooldown, _ark_since_first)
	_skill_duration = maxf(0.01, _ark_since_first)
	skill_total_elapsed = _ark_since_first
	_ark_step = 0
	_ark_q_queued = false
	_ark_q_after_e = false


func _ark_punch() -> void:
	if _ark_busy or not _ark_alive():
		return
	_ark_step += 1
	var step: int = _ark_step
	skill_timer = ArashiMath.Q_WINDOW
	_ark_ready_leap()
	_ark_passive_cast()
	var dir: Vector2 = _ark_dir()
	_ark_lock(true)
	_ark_set_pose(ArashiMath.ACTION_CLAP if step >= ArashiMath.Q_PRESSES else (ArashiMath.ACTION_PUNCH_RIGHT if step == 1 else ArashiMath.ACTION_PUNCH_LEFT), dir)
	_ark_sfx(&"q3" if step >= ArashiMath.Q_PRESSES else (&"q1" if step == 1 else &"q2"))
	if step >= ArashiMath.Q_PRESSES:
		var at: Vector2 = global_position + dir * ArashiMath.Q_CLAP_FORWARD
		_evo_world_fx(FxArashiClapWideScene if has_evo("arashi_q4") else FxArashiClapScene, at, 0.0, dir.angle())
		await get_tree().create_timer(ArashiMath.Q_CLAP_DELAY, false).timeout
		if _ark_alive():
			_ark_clap_burst(at)
			await get_tree().create_timer(ArashiMath.Q_CLAP_RECOVER, false).timeout
		_ark_lock(false)
		if skill_state == "active" and _ark_step > 0:
			_cancel_active_skill_early()
		return
	await get_tree().create_timer(ArashiMath.Q_HIT_DELAY, false).timeout
	if not _ark_alive():
		_ark_lock(false)
		return
	_ark_fist_hit(dir, step == 2)
	await get_tree().create_timer(ArashiMath.Q_RECOVER, false).timeout
	_ark_lock(false)


func _ark_fist_hit(dir: Vector2, left: bool) -> void:
	var from: Vector2 = global_position
	var wide: bool = has_evo("arashi_q1")
	if wide:
		_evo_world_fx(FxArashiFistLeftWideScene if left else FxArashiFistRightWideScene, from, 0.0, dir.angle())
	else:
		_evo_world_fx(FxArashiFistLeftScene if left else FxArashiFistRightScene, from, 0.0, dir.angle())
	var n: int = 0
	for e in Enemy.get_enemies_near(get_tree(), from + dir * ArashiMath.Q_FIST_REACH * 0.5, ArashiMath.Q_FIST_REACH):
		if not _matthew_enemy_ok(e) or not ArashiMath.in_fist((e as Node2D).global_position, from, dir, minf(_matthew_enemy_radius(e), 40.0) * 0.5, wide):
			continue
		if _ark_hit(e, ArashiMath.Q_FIST_AP * _ark_punch_mult(), &"s:arashi_yumruk"):
			n += 1
			if e.has_method("apply_skill_push"):
				e.call("apply_skill_push", dir, ArashiMath.Q_FIST_PUSH)
	if n > 0:
		_ark_sfx(&"q2_hit" if left else &"q1_hit")


func _ark_final_stun() -> float:
	return ArashiMath.EVO_QF_STUN if has_evo("arashi_qf") else 0.0


func _ark_clap_burst(at: Vector2) -> void:
	_ark_area_hit(at, ArashiMath.burst_radius(ArashiMath.Q_CLAP_RADIUS, has_evo("arashi_q4")), ArashiMath.Q_CLAP_AP * _ark_punch_mult(), ArashiMath.Q_CLAP_PUSH, &"s:arashi_alkis", _ark_final_stun())


func _ark_try_leap() -> void:
	if not _ark_alive() or is_stunned or cadi_ride_host_peer != 0:
		return
	if skill2_state != "ready":
		if _ark_refund_coming():
			_ark_e_queued = true
		elif skill2_state == "cooldown" and skill2_timer <= ArashiMath.E_BUFFER:
			_ark_e_buffer = skill2_timer + 0.1
		return
	if _ark_busy:
		_ark_e_queued = true
		return
	_ark_e_queued = false
	_ark_e_buffer = 0.0
	_skill2_duration = 0.0
	_skill2_cooldown = float(_skill2_timing_for(ArashiMath.E_SKILL_ID)["cooldown"]) * (1.0 - get_cooldown_reduction())
	skill2_state = "cooldown"
	skill2_timer = _skill2_cooldown
	skill2_total_elapsed = 0.0
	_notify_enchants_skill_used()
	_ark_passive_cast()
	_ark_leap()


func _ark_fly(to: Vector2, duration: float, dir: Vector2, width: float, reach: float, ratio: float, push: float, src: StringName, can_break: bool = false, hit_sfx: StringName = &"") -> int:
	var from: Vector2 = global_position
	var seen: Dictionary = {}
	var hits: int = 0
	var t: float = 0.0
	while t < duration:
		await get_tree().physics_frame
		if not _ark_alive():
			return hits
		if get_tree().paused:
			continue
		t += get_physics_process_delta_time()
		var k: float = clampf(t / duration, 0.0, 1.0)
		global_position = from.lerp(to, 1.0 - (1.0 - k) * (1.0 - k))
		for e in (_ark_foes_near(global_position + dir * reach, width) if ratio > 0.0 else []):
			var id: int = (e as Node).get_instance_id()
			if seen.has(id):
				continue
			seen[id] = true
			if _ark_hit(e, ratio, src):
				hits += 1
				if hits == 1 and hit_sfx != &"":
					_ark_sfx(hit_sfx)
				if push > 0.0 and e.has_method("apply_skill_push"):
					e.call("apply_skill_push", dir, push)
		if can_break and _ark_air_q and t >= ArashiMath.E_CANCEL_AFTER:
			return hits
	return hits


func _ark_leap() -> void:
	var dir: Vector2 = _ark_dir()
	_ark_lock(true)
	_ark_air = true
	_ark_aloft = true
	_ark_air_q = _ark_q_after_e
	_ark_q_after_e = false
	_ark_set_pose(ArashiMath.ACTION_FLIP, dir)
	_ark_sfx(&"flip")
	_evo_world_fx(FxArashiGustScene, global_position + ArashiMath.FEET)
	var to: Vector2 = _ark_dash_end(global_position, global_position + dir * ArashiMath.E_DISTANCE * (ArashiMath.EVO_E4_DISTANCE_MULT if has_evo("arashi_e4") else 1.0))
	var hits: int = await _ark_fly(to, ArashiMath.E_TIME, dir, ArashiMath.E_WIDTH, 0.0, ArashiMath.E_AP, 0.0, &"s:arashi_takla", true)
	_ark_air = false
	if hits > 0:
		_play_networked_sound(ARK_HIT_SOUND, randf_range(1.0, 1.12), -5.0)
	if _ark_alive() and _ark_air_q:
		await _ark_air_strike()
	elif _ark_alive():
		_evo_world_fx(FxArashiGustScene, global_position + ArashiMath.FEET)
		_ark_late_left = ArashiMath.E_LATE_WINDOW
	_ark_air_q = false
	_ark_aloft = false
	_ark_lock(false)


func _ark_late_strike() -> void:
	_ark_late_left = 0.0
	_ark_lock(true)
	_ark_aloft = true
	await _ark_air_strike()
	_ark_aloft = false
	_ark_lock(false)


func _ark_air_strike() -> void:
	_ark_air_q = false
	if skill_state != "active" or _ark_step >= ArashiMath.Q_PRESSES:
		return
	_ark_step += 1
	var step: int = _ark_step
	skill_timer = ArashiMath.Q_WINDOW
	_ark_ready_leap()
	_ark_passive_cast()
	_ark_killed = false
	var dir: Vector2 = _ark_dir()
	match step:
		1:
			await _ark_flying_kick(dir)
		2:
			await _ark_spin_kick(dir)
		_:
			await _ark_slam(dir)
			if skill_state == "active" and _ark_step > 0:
				_cancel_active_skill_early()
	if _ark_killed and has_evo("arashi_ef") and skill2_state == "cooldown":
		skill2_timer = 0.0


func _ark_flying_kick(dir: Vector2) -> void:
	_ark_set_pose(ArashiMath.ACTION_KICK, dir)
	_ark_sfx(&"kick")
	_evo_world_fx(FxArashiKickScene, global_position + ArashiMath.AIR_FX_LIFT, 0.0, dir.angle())
	var to: Vector2 = _ark_dash_end(global_position, global_position + dir * ArashiMath.KICK_DISTANCE)
	await _ark_fly(to, ArashiMath.KICK_TIME, dir, ArashiMath.KICK_WIDTH, ArashiMath.KICK_REACH, ArashiMath.KICK_AP * _ark_kick_mult(), ArashiMath.KICK_PUSH, &"s:arashi_tekme", false, &"kick_hit")
	if _ark_alive():
		await get_tree().create_timer(ArashiMath.KICK_RECOVER, false).timeout


func _ark_spin_kick(dir: Vector2) -> void:
	_ark_set_pose(ArashiMath.ACTION_KICK_SPIN, dir)
	_ark_sfx(&"spin")
	var to: Vector2 = _ark_dash_end(global_position, global_position + dir * ArashiMath.SPIN_DISTANCE)
	_evo_world_fx(FxArashiSpinScene, global_position.lerp(to, 0.6) + ArashiMath.AIR_FX_LIFT * 0.6)
	await _ark_fly(to, ArashiMath.SPIN_HIT_AT, dir, 0.0, 0.0, 0.0, 0.0, &"s:arashi_donen")
	if not _ark_alive():
		return
	if _ark_area_hit(global_position, ArashiMath.SPIN_RADIUS, ArashiMath.SPIN_AP * _ark_kick_mult(), ArashiMath.SPIN_PUSH, &"s:arashi_donen") > 0:
		_ark_sfx(&"spin_hit")
	await get_tree().create_timer(ArashiMath.SPIN_TIME - ArashiMath.SPIN_HIT_AT, false).timeout


func _ark_slam(dir: Vector2) -> void:
	_ark_set_pose(ArashiMath.ACTION_SLAM, dir)
	_ark_sfx(&"slam")
	var to: Vector2 = _ark_dash_end(global_position, global_position + dir * ArashiMath.SLAM_DISTANCE)
	await _ark_fly(to, ArashiMath.SLAM_TIME, dir, 0.0, 0.0, 0.0, 0.0, &"s:arashi_carpma")
	if not _ark_alive():
		return
	_evo_world_fx(FxArashiSlamWideScene if has_evo("arashi_q4") else FxArashiSlamScene, global_position + ArashiMath.FEET)
	_ark_aloft = false
	_ark_area_hit(global_position, ArashiMath.burst_radius(ArashiMath.SLAM_RADIUS, has_evo("arashi_q4")), ArashiMath.SLAM_AP * _ark_kick_mult(), ArashiMath.SLAM_PUSH, &"s:arashi_carpma", _ark_final_stun())
	await get_tree().create_timer(ArashiMath.SLAM_RECOVER, false).timeout


func _ark_area_hit(at: Vector2, radius: float, ratio: float, push: float, src: StringName, stun: float = 0.0) -> int:
	var n: int = 0
	for e in _ark_foes_near(at, radius):
		if not _ark_hit(e, ratio, src):
			continue
		n += 1
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if stun > 0.0 and e.has_method("apply_stun"):
			e.call("apply_stun", stun)
		if e.has_method("apply_skill_push"):
			var away: Vector2 = (e as Node2D).global_position - at
			e.call("apply_skill_push", away.normalized() if away.length() > 1.0 else Vector2.DOWN, push)
	return n


func _ark_drop_pending() -> void:
	_ark_q_queued = false
	_ark_e_queued = false
	_ark_e_buffer = 0.0
	_ark_q_after_e = false
	_ark_air_q = false
	_ark_late_left = 0.0
	if skill_state != "active":
		return
	if _ark_step > 0:
		_cancel_active_skill_early()
	else:
		skill_state = "ready"
		skill_timer = 0.0


func _skill_arashi_tornado() -> void:
	_ark_drop_pending()
	_ark_r_active = true
	var t: Node2D = ArashiTornado.of(self)
	t.set("on_tick", _ark_tornado_tick)
	t.set("on_land", _ark_tornado_land)
	t.set("wide", has_evo("arashi_r2"))
	t.set("pull", has_evo("arashi_rf"))
	t.call("begin")
	_ark_passive_cast()


func _ark_end_r() -> void:
	if not _ark_r_active:
		return
	_ark_r_active = false
	ArashiTornado.of(self).call("finish")


func _ark_tornado_tick(e: Node) -> void:
	_ark_hit(e, ArashiMath.R_BOSS_TICK_AP if e.get("is_boss") == true else ArashiMath.R_TICK_AP, &"s:arashi_hortum")


func _ark_tornado_land(e: Node) -> void:
	_ark_hit(e, ArashiMath.R_LAND_AP, &"s:arashi_hortum")


var pixie_attack_speed: float = 0.0
var pixie_hit_bonus: float = 0.0
var pixie_speed_bonus: float = 0.0
var pixie_damage_bonus: float = 0.0
var pixie_buffed: bool = false
var pixie_form: float = 0.0
var _pixie_form_power: float = 0.0
var _pixie_form_hp: float = 0.0
var _pixie_left: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _pixie_full: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.0]
var _pixie_own: Array[bool] = [false, false, false, false, false]
var _pixie_heal_power: float = 0.0
var _pixie_heal_ticks: int = 0
var _pixie_heal_t: float = 0.0
var _pixie_heal_allies: Array = []
var _pixie_wish_left: float = 0.0
var _pixie_wish: int = PixieMath.WISH_POWER
var _pixie_demo_pick: int = PixieMath.WISH_POWER
var _pixie_joy_left: float = 0.0
var _pixie_joy_allies: int = 0
var _pixie_joy_power: float = 0.0
var pixie_hover: float = 0.0
var _pixie_air: Vector2 = Vector2.ZERO


func _is_pixie() -> bool:
	return PixieMath.is_pixie(GameManager.selected_char_id)


func pixie_free_skills() -> bool:
	return _pixie_left[PixieMath.WISH_POWER] > 0.0


func pixie_boost_hit(e: Node2D, src: String, amount: float) -> Array:
	var from_glow: float = pixie_hit_bonus if src.begins_with("w:") else 0.0
	if from_glow > 0.0:
		var fx: Node = get_node_or_null(PixieFxScript.NODE_NAME)
		if fx != null:
			fx.call("note_hit", e.global_position)
	return [from_glow * (1.0 + pixie_damage_bonus), amount * pixie_damage_bonus]


func pixie_source(kind: int) -> String:
	return PixieMath.SELF_SOURCES[kind] if _pixie_own[kind] else PixieMath.ALLY_SOURCE


func _pixie_allies() -> Array:
	var out: Array = []
	for rp: Node in get_tree().get_nodes_in_group("remote_allies"):
		if is_instance_valid(rp) and rp != self and rp.get("is_dead") != true and rp.get("is_downed") != true and PixieMath.in_range(global_position, (rp as Node2D).global_position):
			out.append(rp)
	return out


func _skill_pixie_glow() -> void:
	_skill_duration *= _pixie_solo_mult()
	skill_timer = _skill_duration
	_pixie_cast(PixieMath.Q, _skill_duration, damage_bonus)
	_pixie_pose()


func _skill_pixie_wings() -> void:
	_skill2_duration *= _pixie_solo_mult()
	skill2_timer = _skill2_duration
	_pixie_cast(PixieMath.E, _skill2_duration, damage_bonus * heal_power_mult())


func _skill_pixie_wish() -> void:
	if _pixie_wish == PixieMath.WISH_FORM:
		_skill3_duration = PixieMath.FORM_DURATION
		skill3_timer = _skill3_duration
		_pixie_cast(PixieMath.WISH_FORM, _skill3_duration, damage_bonus - _pixie_joy_power)
		_pixie_pose()
		return
	_skill3_duration *= _pixie_solo_mult()
	skill3_timer = _skill3_duration
	_pixie_cast(_pixie_wish, _skill3_duration, damage_bonus * (heal_power_mult() if _pixie_wish == PixieMath.WISH_HEAL else 1.0))
	_pixie_pose()


func _pixie_solo_mult() -> float:
	return PixieMath.PASSIVE_SOLO_DURATION if _pixie_allies().is_empty() else 1.0


func _pixie_pose() -> void:
	var clip: String = PixieMath.CAST_PREFIX + facing
	if is_instance_valid(anim) and anim.sprite_frames != null and anim.sprite_frames.has_animation(clip):
		_play_action_anim(clip)


func _pixie_cast(kind: int, duration: float, power: float) -> void:
	var allies: Array = _pixie_allies()
	BalanceLogScript.on_util(PixieMath.SELF_SOURCES[kind], "uses")
	if kind == PixieMath.WISH_HEAL:
		_pixie_heal_allies = allies
	if NetworkManager.net_active(self):
		var peers := PackedInt32Array()
		for ally: Node in allies:
			peers.append(int(ally.get("peer_id")))
		NetworkManager._rpc_pixie_buff.rpc(kind, power, duration, peers)
	else:
		apply_pixie_buff(kind, power, duration, true)
		if kind == PixieMath.WISH_FORM:
			return
		for ally: Node in allies:
			PixieFxScript.show_buff(self, ally, kind, duration)
	if kind == PixieMath.WISH_FORM:
		return
	if kind == PixieMath.E:
		_pixie_support(allies, 0.0, power * PixieMath.E_SHIELD_AP, kind)
	_pixie_joy(allies.size())


func _pixie_support(allies: Array, heal_amount: float, shield_amount: float, kind: int) -> void:
	var net: bool = NetworkManager.net_active(self)
	for ally: Node in allies:
		var room_hp: float = maxf(0.0, float(ally.get("max_health")) - float(ally.get("health")))
		var room_shield: float = maxf(0.0, float(ally.get("item_shield_max")) - float(ally.get("item_shield_hp")))
		BalanceLogScript.on_gain(PixieMath.SELF_SOURCES[kind], minf(heal_amount, room_hp), minf(shield_amount, room_shield))
		if ally.has_method("show_support_number"):
			ally.call("show_support_number", heal_amount, false)
			ally.call("show_support_number", shield_amount, true)
		if net:
			NetworkManager.report_support(int(ally.get("peer_id")))
			continue
		if heal_amount > 0.0:
			ally.call("heal", heal_amount)
		ally.call("heal_shield", shield_amount)


func apply_pixie_buff(kind: int, power: float, duration: float, own: bool) -> void:
	if is_dead or is_downed or duration <= 0.0:
		return
	var fresh: bool = _pixie_left[kind] <= 0.0
	_pixie_own[kind] = own or (not fresh and _pixie_own[kind])
	_pixie_left[kind] = maxf(_pixie_left[kind], duration)
	_pixie_full[kind] = _pixie_left[kind]
	pixie_buffed = true
	match kind:
		PixieMath.Q:
			pixie_attack_speed = maxf(pixie_attack_speed, PixieMath.attack_speed(power))
			pixie_hit_bonus = maxf(pixie_hit_bonus, PixieMath.hit_bonus(power))
			_apply_weapon_bonuses()
		PixieMath.E:
			_pixie_refresh_speed()
			item_shield_regen_delay = 0.0
			var gain: float = power * PixieMath.E_SHIELD_AP
			show_received_shield_number(gain)
			heal_shield(gain, true, false, StringName(pixie_source(kind)))
		PixieMath.WISH_POWER:
			pixie_damage_bonus = maxf(pixie_damage_bonus, PixieMath.team_damage(power))
		PixieMath.WISH_HEAL:
			_pixie_heal_power = power if fresh else maxf(_pixie_heal_power, power)
			_pixie_heal_ticks = maxi(_pixie_heal_ticks, int(round(duration / PixieMath.RE_TICK)))
			if fresh:
				_pixie_heal_t = 0.0
		PixieMath.WISH_FORM:
			if fresh:
				_pixie_set_form(PixieMath.form_stats(power), maxf(0.0, power))
	if own:
		PixieFxScript.show_buff(self, self, kind, duration)
	_spirit_play_sound(PixieMath.SOUNDS[kind], PixieMath.SOUND_DB[kind])


func _pixie_end_buff(kind: int) -> void:
	_pixie_left[kind] = 0.0
	match kind:
		PixieMath.Q:
			pixie_attack_speed = 0.0
			pixie_hit_bonus = 0.0
			_apply_weapon_bonuses()
		PixieMath.E:
			_pixie_refresh_speed()
		PixieMath.WISH_POWER:
			pixie_damage_bonus = 0.0
		PixieMath.WISH_HEAL:
			_pixie_heal_ticks = 0
		PixieMath.WISH_FORM:
			_pixie_set_form(0.0, 0.0)
	pixie_buffed = pixie_hit_bonus > 0.0 or pixie_damage_bonus > 0.0


func _pixie_refresh_speed() -> void:
	pixie_speed_bonus = (PixieMath.E_MOVE if _pixie_left[PixieMath.E] > 0.0 else 0.0) + (PixieMath.FORM_MOVE if pixie_form > 0.0 else 0.0)


func _pixie_set_form(amount: float, power: float) -> void:
	var hp_ratio: float = health / maxf(1.0, max_health)
	var shield_ratio: float = item_shield_hp / item_shield_max if item_shield_max > 0.0 else 0.0
	pixie_form = amount
	damage_bonus += power * amount - _pixie_form_power
	_pixie_form_power = power * amount
	max_health = maxf(1.0, max_health - _pixie_form_hp)
	_pixie_form_hp = max_health * amount
	max_health += _pixie_form_hp
	if health > 0.0:
		health = maxf(1.0, max_health * hp_ratio)
	health_changed.emit(health, max_health)
	refresh_shield_stats()
	if item_shield_max > 0.0:
		item_shield_hp = item_shield_max * shield_ratio
		item_shield_changed.emit(item_shield_hp, item_shield_max)
	_pixie_refresh_speed()
	_pixie_set_joy(_pixie_joy_allies)


func get_pixie_form_power() -> float:
	return _pixie_form_power


func _process_pixie(delta: float) -> void:
	var gone: bool = is_dead or is_downed
	if _pixie_left[PixieMath.WISH_HEAL] > 0.0 and not gone:
		_pixie_heal_t += delta
		while _pixie_heal_t >= PixieMath.RE_TICK - 0.001 and _pixie_heal_ticks > 0:
			_pixie_heal_t -= PixieMath.RE_TICK
			_pixie_heal_ticks -= 1
			_pixie_heal_tick()
	for k in PixieMath.KINDS:
		if _pixie_left[k] <= 0.0:
			continue
		_pixie_left[k] = 0.0 if gone else maxf(0.0, _pixie_left[k] - delta)
		if _pixie_left[k] <= 0.0:
			_pixie_end_buff(k)
	if _pixie_joy_left > 0.0:
		_pixie_joy_left = 0.0 if gone else maxf(0.0, _pixie_joy_left - delta)
		if _pixie_joy_left <= 0.0:
			_pixie_set_joy(0)
	if _pixie_wish_left > 0.0:
		_pixie_wish_left -= delta
		if gone or is_in_merchant_zone or _pixie_wish_left <= 0.0:
			_pixie_close_wish()
		elif input_override != null and _pixie_wish_left < PixieMath.R_CHOICE_TIME - PixieMath.R_DEMO_PICK:
			_pixie_demo_pick = PixieMath.WISH_POWER if _pixie_demo_pick == PixieMath.WISH_FORM else _pixie_demo_pick + 1
			_pixie_pick_wish(_pixie_demo_pick)


func _pixie_heal_tick() -> void:
	var src := StringName(pixie_source(PixieMath.WISH_HEAL))
	var hp: float = _pixie_heal_power * PixieMath.RE_HEAL_AP
	var shield: float = _pixie_heal_power * PixieMath.RE_SHIELD_AP
	heal(hp, false, src)
	show_received_shield_number(shield)
	heal_shield(shield, true, false, src)
	if _pixie_own[PixieMath.WISH_HEAL]:
		var healed: Array = _pixie_heal_allies.filter(func(a: Variant) -> bool: return is_instance_valid(a) and a.get("is_dead") != true and a.get("is_downed") != true)
		_pixie_support(healed, hp, shield, PixieMath.WISH_HEAL)


func _pixie_joy(allies: int) -> void:
	if allies <= 0:
		return
	_pixie_joy_left = PixieMath.PASSIVE_TIME
	_pixie_set_joy(allies)


func _pixie_set_joy(allies: int) -> void:
	damage_bonus -= _pixie_joy_power
	_pixie_joy_allies = allies
	_pixie_joy_power = damage_bonus * PixieMath.PASSIVE_POWER * allies
	damage_bonus += _pixie_joy_power
	_apply_weapon_bonuses()


func get_pixie_joy_power() -> float:
	return _pixie_joy_power


func _pixie_toggle_wish() -> void:
	if _pixie_wish_left > 0.0:
		_pixie_pick_wish(PixieMath.WISH_FORM)
		return
	if skill3_state != "ready":
		return
	_pixie_wish_left = PixieMath.R_CHOICE_TIME
	_play_networked_sound(PixieMath.WISH_SOUND, randf_range(0.97, 1.03), PixieMath.WISH_SOUND_DB)
	var clip: String = "shrug_" + facing
	if is_instance_valid(anim) and anim.sprite_frames != null and anim.sprite_frames.has_animation(clip):
		_play_action_anim(clip)
	PixieFxScript.of(self).call("open_wish", [GameManager.get_action_hint_label("skill"), GameManager.get_action_hint_label("skill2"), GameManager.get_action_hint_label("skill3")])
	if NetworkManager.net_active(self):
		NetworkManager._rpc_pixie_wish.rpc(true)


func _pixie_close_wish() -> void:
	_pixie_wish_left = 0.0
	PixieFxScript.of(self).call("close_wish")
	if NetworkManager.net_active(self):
		NetworkManager._rpc_pixie_wish.rpc(false)


func _pixie_pick_wish(kind: int) -> void:
	_pixie_wish_left = 0.0
	_pixie_wish = kind
	_activate_skill3()
	if skill3_state != "active":
		_pixie_close_wish()


func _process_pixie_hover(delta: float) -> void:
	if not _is_pixie() or not is_instance_valid(anim):
		return
	_pixie_air = PixieMath.apply_hover(self, anim, cadi_base_offset, _pixie_air, cadi_ride_host_peer != 0, delta)


func _play_pixie_fly() -> bool:
	var form_left: float = _pixie_left[PixieMath.WISH_FORM]
	if form_left > 0.0 and _pixie_full[PixieMath.WISH_FORM] - form_left < PixieMath.FORM_CAST_TIME:
		return false
	if not _is_pixie() or (skill2_state != "active" and form_left <= 0.0) or is_dead or is_downed or not is_instance_valid(anim) or anim.sprite_frames == null:
		return false
	var clip: String = PixieMath.FLY_PREFIX + facing
	if not anim.sprite_frames.has_animation(clip):
		return false
	if anim.animation != clip:
		anim.play(clip)
	anim.speed_scale = 1.0
	return true


var _ninja_busy: bool = false
var _ninja_dashing: bool = false
var _ninja_queued: String = ""
var _ninja_queued_left: float = 0.0
var _ninja_hidden: bool = false
var _ninja_hide_left: float = 0.0
var _ninja_fading: bool = false
var _ninja_gas: Node2D = null
var _ninja_scan: float = 0.0
var _ninja_poisoned: Dictionary = {}
var _ninja_ring: Node2D = null
var _ninja_shadow: Node2D = null
var _ninja_shadow_at: Vector2 = Vector2.INF
var _ninja_kills: int = 0
var _ninja_seek: float = 0.0
var _ninja_hit_msec: int = 0


func _is_ninja() -> bool:
	return NinjaMath.is_ninja(GameManager.selected_char_id)


func get_ninja_kills() -> int:
	return _ninja_kills


func _ninja_send(op: String, pos: Vector2, data: Dictionary = {}) -> void:
	if not NetworkManager.net_active(self):
		return
	data["op"] = op
	NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "ninja", pos, data)


func _ninja_sfx(key: StringName) -> void:
	_play_networked_sound(NinjaMath.sound_path(key), randf_range(0.96, 1.04) * float(NinjaMath.SOUND_PITCH.get(key, 1.0)), NinjaMath.sound_db(key))


func _ninja_blocked() -> bool:
	return is_in_merchant_zone or is_indoors or in_limbo or cadi_ride_host_peer != 0 or HouseSiege.sheltered(self)


func _ninja_lock(on: bool) -> void:
	_ninja_busy = on
	_evo_dash_lock = on
	if on:
		velocity = Vector2.ZERO


func _ninja_press(slot: String) -> void:
	if not _ark_alive() or is_stunned or cadi_ride_host_peer != 0:
		return
	if _ninja_busy:
		_ninja_queued = slot
		_ninja_queued_left = NinjaMath.Q_SLAM_TIME + 0.1
		return
	match slot:
		"skill":
			if skill_state == "ready":
				_activate_skill()
		"skill2":
			if skill2_state == "ready":
				_activate_skill2()
			elif skill2_state == "active" and _toggle_close_allowed("skill2"):
				_ninja_return()
		"skill3":
			if skill3_state == "ready":
				_activate_skill3()
			elif skill3_state == "active" and _toggle_close_allowed("skill3"):
				_cancel_active_skill3_early()


func _process_ninja(delta: float) -> void:
	if not _is_ninja():
		return
	if _ninja_queued != "":
		_ninja_queued_left -= delta
		var slot: String = _ninja_queued
		if not _ninja_busy or _ninja_queued_left <= 0.0:
			_ninja_queued = ""
		if not _ninja_busy and _ninja_queued_left > 0.0:
			_ninja_press(slot)
	_ninja_update_hide(delta)
	_ninja_update_poison(delta)
	if skill2_state == "active" and _ninja_shadow_at != Vector2.INF and (_ninja_blocked() or global_position.distance_to(_ninja_shadow_at) > NinjaMath.E_SHADOW_LEASH):
		_ninja_close_e()
	if is_instance_valid(_ninja_ring) and _ninja_blocked() and skill3_state == "active":
		_cancel_active_skill3_early()
	if _ninja_kills >= NinjaMath.PASSIVE_KILLS:
		_ninja_seek -= delta
		if _ninja_seek <= 0.0:
			_ninja_seek = 0.15
			_ninja_try_stray()


func _ninja_update_hide(delta: float) -> void:
	var inside: bool = is_instance_valid(_ninja_gas) and not _ninja_blocked() and _ark_alive() and bool(_ninja_gas.call("covers", global_position))
	if inside:
		_ninja_hide_left = NinjaMath.EVO_QF_LINGER if has_evo("ninja_qf") else NinjaMath.Q_HIDE_LINGER
	else:
		_ninja_hide_left = maxf(0.0, _ninja_hide_left - delta) if _ark_alive() and not _ninja_blocked() else 0.0
	if _ninja_hide_left > 0.0:
		_ninja_hidden = true
		_ninja_fading = true
		is_invisible = true
		modulate.a = move_toward(modulate.a, NinjaMath.HIDE_ALPHA, NinjaMath.HIDE_FADE * delta)
		return
	if _ninja_hidden:
		_ninja_hidden = false
		is_invisible = false
	if _ninja_fading:
		modulate.a = move_toward(modulate.a, 1.0, NinjaMath.HIDE_FADE * delta)
		_ninja_fading = modulate.a < 1.0


func _ninja_update_poison(delta: float) -> void:
	if is_instance_valid(_ninja_gas) and _ark_alive() and not is_safe_zone_frozen():
		_ninja_scan -= delta
		if _ninja_scan <= 0.0:
			_ninja_scan = NinjaMath.Q_SCAN
			for e in _ninja_gas.call("creatures_inside"):
				var id: int = (e as Node).get_instance_id()
				if not _ninja_poisoned.has(id) and _matthew_enemy_ok(e):
					_ninja_poisoned[id] = [e, NinjaMath.Q_POISON_TICKS, randf() * NinjaMath.Q_POISON_TIME / NinjaMath.Q_POISON_TICKS]
	if _ninja_poisoned.is_empty():
		return
	if not _ark_alive():
		_ninja_poisoned.clear()
		return
	var open: bool = is_instance_valid(_ninja_gas)
	var gap: float = NinjaMath.Q_POISON_TIME / NinjaMath.Q_POISON_TICKS
	var part: float = (NinjaMath.EVO_Q1_AP if has_evo("ninja_q1") else NinjaMath.Q_POISON_AP) / NinjaMath.Q_POISON_TICKS
	for id: int in _ninja_poisoned.keys():
		var row: Array = _ninja_poisoned[id]
		if int(row[1]) <= 0:
			if not open:
				_ninja_poisoned.erase(id)
			continue
		if not is_instance_valid(row[0]) or row[0].get("is_dead") == true:
			_ninja_poisoned.erase(id)
			continue
		row[2] = float(row[2]) - delta
		if float(row[2]) > 0.0:
			continue
		row[2] = float(row[2]) + gap
		row[1] = int(row[1]) - 1
		lifesteal_tick_mult = gap
		_ninja_hit(row[0], part, &"s:ninja_zehir", false)
		lifesteal_tick_mult = 1.0


func _ninja_hit(e: Node, ratio: float, src: StringName, always_crit: bool) -> bool:
	if not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("take_damage"):
		return false
	var is_crit: bool = always_crit or _roll_ability_crit()
	var dmg: float = _apply_ability_crit(damage_bonus * ratio, is_crit)
	BalanceLogScript.tag(src)
	e.call("take_damage", dmg, is_crit, 0.0, true)
	return true


func _ninja_hit_sound() -> void:
	var now: int = Time.get_ticks_msec()
	if now - _ninja_hit_msec < 90:
		return
	_ninja_hit_msec = now
	_ninja_sfx(&"hit")


func _ninja_show_cuts(points: PackedVector2Array) -> void:
	if points.is_empty():
		return
	if points.size() > NinjaMath.NET_MAX_CUTS:
		points.resize(NinjaMath.NET_MAX_CUTS)
	NinjaFx.cuts(self, points)
	_ninja_send("cuts", global_position, {"p": points})


func _skill_ninja_bomb() -> void:
	var dir: Vector2 = _ark_dir()
	facing = CharAnim.facing_of(dir)
	var face: String = facing
	_ninja_lock(true)
	_play_action_anim(NinjaMath.BOMB_PREFIX + face)
	NinjaFx.hand_bomb(self, face)
	_ninja_send("slam", global_position, {"f": face})
	await get_tree().create_timer(NinjaMath.Q_SLAM_TIME, false).timeout
	_ninja_lock(false)
	if not _ark_alive() or skill_state != "active" or _ninja_blocked():
		return
	_ninja_sfx(&"slam")
	_ninja_sfx(&"gas")
	var at: Vector2 = NinjaFx.slam_point(self, face)
	var sd: int = randi() & 0xFFFFFF
	var size: float = NinjaMath.EVO_Q2_SIZE if has_evo("ninja_q2") else 1.0
	var life: float = NinjaMath.EVO_Q4_GAS_TIME if has_evo("ninja_q4") else NinjaMath.Q_GAS_TIME
	_ninja_poisoned.clear()
	_ninja_scan = 0.0
	_ninja_gas = NinjaGas.spawn(self, at, dir, sd, size, life)
	_ninja_send("gas", at, {"d": dir, "s": sd, "z": size, "l": life})


func _ninja_slash_mult() -> float:
	return NinjaMath.EVO_E4_WIDTH_MULT if has_evo("ninja_e4") else 1.0


func _ninja_slash_ratio() -> float:
	return NinjaMath.E_AP * (NinjaMath.EVO_E2_DAMAGE_MULT if has_evo("ninja_e2") else 1.0)


func _ninja_cut_around(at: Vector2, radius: float, seen: Dictionary) -> void:
	var points := PackedVector2Array()
	for e in _ark_foes_near(at, radius):
		var id: int = (e as Node).get_instance_id()
		if seen.has(id):
			continue
		seen[id] = true
		points.append((e as Node2D).global_position)
		_ninja_hit(e, _ninja_slash_ratio(), &"s:ninja_golge", true)
	if not points.is_empty():
		_ninja_hit_sound()
	_ninja_show_cuts(points)


func _skill_ninja_dash() -> void:
	_toggle_mark_opened("skill2")
	var dir: Vector2 = _ark_dir()
	facing = CharAnim.facing_of(dir)
	var from: Vector2 = global_position
	var to: Vector2 = _ark_dash_end(from, from + dir * NinjaMath.E_DISTANCE * (NinjaMath.EVO_E1_DISTANCE_MULT if has_evo("ninja_e1") else 1.0))
	var wide: float = _ninja_slash_mult()
	_ninja_shadow_at = from
	_ninja_shadow = NinjaFx.dash(self, from, to, dir, wide)
	_ninja_send("dash", from, {"t": to, "d": dir, "w": wide})
	_ninja_sfx(&"dash")
	_ninja_lock(true)
	_ninja_dashing = true
	_play_dash_pose(facing)
	var seen: Dictionary = {}
	var t: float = 0.0
	while t < NinjaMath.E_TIME:
		await get_tree().physics_frame
		if not _ark_alive():
			break
		if get_tree().paused:
			continue
		t += get_physics_process_delta_time()
		var k: float = clampf(t / NinjaMath.E_TIME, 0.0, 1.0)
		global_position = from.lerp(to, 1.0 - (1.0 - k) * (1.0 - k))
		_ninja_cut_around(global_position, NinjaMath.E_WIDTH * wide, seen)
	_ninja_dashing = false
	_ninja_lock(false)
	if not _ark_alive():
		return
	_ninja_sfx(&"slash")
	_play_action_anim(NinjaMath.SLASH_PREFIX + facing)
	_ninja_cut_around(global_position + dir * 12.0, NinjaMath.E_END_RADIUS * wide, seen)


func _ninja_return() -> void:
	if _ninja_shadow_at == Vector2.INF or _ninja_blocked():
		return
	var from: Vector2 = global_position
	var to: Vector2 = _ninja_shadow_at
	var cut: bool = has_evo("ninja_ef")
	NinjaFx.shade(self, 0.0, 0.6)
	global_position = to
	reset_physics_interpolation()
	velocity = Vector2.ZERO
	_knockback_velocity = Vector2.ZERO
	if NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "teleport_snap", to, {})
	if is_instance_valid(_ninja_shadow):
		_ninja_shadow.queue_free()
	_ninja_shadow = null
	_ninja_shadow_at = Vector2.INF
	NinjaFx.back(self, from, to, cut, _ninja_slash_mult())
	_ninja_send("back", to, {"f": from, "c": cut, "w": _ninja_slash_mult()})
	_ninja_sfx(&"back")
	if cut:
		_ninja_sfx(&"slash")
		_play_action_anim(NinjaMath.SLASH_PREFIX + facing)
		_ninja_cut_around(to, NinjaMath.E_END_RADIUS * _ninja_slash_mult(), {})
	_ninja_close_e()


func _ninja_close_e() -> void:
	if skill2_state != "active":
		return
	_end_skill2_effects()
	skill2_state = "cooldown"
	skill2_timer = _skill2_cooldown


func _ninja_end_e() -> void:
	if is_instance_valid(_ninja_shadow):
		_ninja_shadow.call("drop")
	if _ninja_shadow_at != Vector2.INF:
		_ninja_send("gone", global_position)
	_ninja_shadow = null
	_ninja_shadow_at = Vector2.INF
	if skill2_state == "active":
		_skill2_cooldown = NinjaMath.dash_cooldown_left(_skill2_cooldown, skill2_total_elapsed)
		_skill2_duration = maxf(0.01, skill2_total_elapsed)


func _skill_ninja_ring() -> void:
	_toggle_mark_opened("skill3")
	_play_action_anim(NinjaMath.POWER_PREFIX + facing)
	_ninja_sfx(&"throw")
	if is_instance_valid(_ninja_ring):
		_ninja_ring.call("cancel")
	var n: int = NinjaMath.EVO_R1_COUNT if has_evo("ninja_r1") else NinjaMath.R_COUNT
	var orbit: bool = has_evo("ninja_rf")
	_ninja_ring = NinjaRing.spawn(self, global_position, true, n, orbit)
	if _ninja_ring != null:
		_ninja_ring.set("on_hit", _ninja_ring_hit)
	_ninja_send("ring", global_position, {"n": n, "o": orbit})


func _ninja_ring_hit(e: Node, ratio: float) -> void:
	if not _ark_alive() or not _matthew_enemy_ok(e):
		return
	var at: Vector2 = (e as Node2D).global_position
	if _ninja_hit(e, ratio, &"s:ninja_shuriken", false):
		_ninja_hit_sound()
		_ninja_show_cuts(PackedVector2Array([at]))


func _ninja_end_r() -> void:
	if not is_instance_valid(_ninja_ring):
		return
	if not _ark_alive() or _ninja_blocked():
		_ninja_ring.call("cancel")
		_ninja_send("ring_off", global_position)
	else:
		_ninja_ring.call("recall")
		_ninja_send("ring_back", global_position)
		_ninja_sfx(&"recall")
		if not _ninja_busy:
			_play_action_anim(NinjaMath.POWER_PREFIX + facing)
	_ninja_ring = null


func _ninja_on_kill() -> void:
	if _is_ninja() and _ninja_kills < NinjaMath.PASSIVE_KILLS:
		_ninja_kills += 1


func _ninja_try_stray() -> void:
	if not _ark_alive() or _ninja_blocked() or is_safe_zone_frozen():
		return
	if is_instance_valid(_ninja_ring) and bool(_ninja_ring.call("add_stray", global_position)):
		_ninja_send("ring_add", global_position)
	else:
		var foe: Node2D = NinjaFx.nearest(get_tree(), global_position, _matthew_enemy_ok)
		if foe == null:
			return
		var dir: Vector2 = (foe.global_position - global_position).normalized()
		if dir == Vector2.ZERO:
			dir = Vector2.RIGHT
		NinjaFx.stray(self, global_position, dir, _ninja_stray_hit)
		_ninja_send("stray", global_position, {"d": dir})
	_ninja_kills = 0
	_ninja_sfx(&"stray")


func _ninja_stray_hit(e: Node) -> void:
	if not _matthew_enemy_ok(e):
		return
	var at: Vector2 = (e as Node2D).global_position
	if _ninja_hit(e, NinjaMath.PASSIVE_AP, &"s:ninja_pasif", false):
		_ninja_show_cuts(PackedVector2Array([at]))


func _ninja_end_all() -> void:
	if not _is_ninja():
		return
	_ninja_queued = ""
	_ninja_poisoned.clear()
	_ninja_hide_left = 0.0
	if _ninja_hidden:
		_ninja_hidden = false
		is_invisible = false
	modulate.a = 1.0
	_ninja_fading = false
	if skill2_state == "active":
		_ninja_close_e()
	if is_instance_valid(_ninja_ring):
		_ninja_ring.call("cancel")
		_ninja_send("ring_off", global_position)
		_ninja_ring = null
