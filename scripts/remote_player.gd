extends CharacterBody2D
class_name RemotePlayer

const PhysicsInterp := preload("res://scripts/physics_interp.gd")
const PaladinDome := preload("res://scripts/paladin_dome.gd")
const HideBrushScript := preload("res://scripts/hide_brush.gd")
const BackMountScript := preload("res://scripts/weapon_back_mount.gd")
const LimboFxScript := preload("res://scripts/limbo_fx.gd")
const DeathBlood := preload("res://scripts/death_blood.gd")
const LowHpWounds := preload("res://scripts/low_hp_wounds.gd")
const EventSfx := preload("res://scripts/event_sfx.gd")
const KorsanLeap := preload("res://scripts/korsan_leap.gd")
const KorsanFxMath := preload("res://scripts/korsan_fx_math.gd")
const ManaShieldFxScript := preload("res://scripts/mana_shield_fx.gd")
const KelebekRuhuScript := preload("res://scripts/kelebek_ruhu.gd")
const LightningBeamFxScript := preload("res://scripts/fx_lightning_beam.gd")
const PeriPetScript := preload("res://scripts/peri_pet.gd")
const SlimePetScript := preload("res://scripts/slime_pet.gd")
const HayaletPetScript := preload("res://scripts/hayalet_pet.gd")
const SimplePetScript := preload("res://scripts/simple_pet.gd")
const AyiPetScript := preload("res://scripts/ayi_pet.gd")
const DovuscuPetScript := preload("res://scripts/dovuscu_kedi_pet.gd")
const PetCatalogScript := preload("res://scripts/pet_catalog.gd")
const KORSAN_CHAR_ID := 9
const WeaponTargetPriorityScript := preload("res://scripts/weapon_target_priority.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const OakleyLeafBarrierScene: PackedScene = preload("res://scenes/fx_oakley_leaf_barrier.tscn")


@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var shield_visual: Node2D = $ShieldVisual
var mana_fx: Node2D = null
@onready var overhead_bar = $OverheadBar
@onready var downed_timer_label = $DownedTimerLabel
@onready var name_label: Label = $NameLabel

var peer_id: int = 0
var char_id: int = 1
var player_name: String = "Oyuncu"
var _chat_bubble: Node2D = null

var health: float = 100.0
var max_health: float = 100.0
var synced_move_speed: float = 0.0
var synced_base_move_speed: float = 0.0
var damage_bonus: float = 10.0
var synced_attack_interval_mult: float = 1.0
var crit_chance_bonus: float = 0.0
var crit_damage_bonus: float = 0.0
var item_shield_hp: float = 0.0
var mana_shield_on: bool = false
var item_shield_max: float = 0.0
var is_dead: bool = false
var is_downed: bool = false
var castle_respawning: bool = false
const FxDeathScene := preload("res://scenes/fx_death.tscn")
const TuftufTargetingScript: GDScript = preload("res://scripts/tuftuf_targeting.gd")
const VampirMath := preload("res://scripts/vampir_math.gd")
const VampirBatSwarmScript: GDScript = preload("res://scripts/vampir_bat_swarm.gd")
const HadimeMath := preload("res://scripts/hadime_math.gd")
const CadiMath := preload("res://scripts/cadi_math.gd")
const PembeMath := preload("res://scripts/pembe_math.gd")
const PembeFxScript := preload("res://scripts/pembe_fx.gd")
const PembeArmorFxScript := preload("res://scripts/pembe_armor_fx.gd")
const DemirciMath := preload("res://scripts/demirci_math.gd")
const DemirciFxScript := preload("res://scripts/demirci_fx.gd")
const BuldozerPile := preload("res://scripts/buldozer_pile.gd")
const ArashiMath := preload("res://scripts/arashi_math.gd")
const PixieMath := preload("res://scripts/pixie_math.gd")
const MelekGlide := preload("res://scripts/melek_glide.gd")
const ArashiTornado := preload("res://scripts/arashi_tornado.gd")
const ShamanGolemMath := preload("res://scripts/shaman_golem_math.gd")
const ShamanFormFx := preload("res://scripts/fx_shaman_donusum.gd")
const MatthewLightning := preload("res://scripts/matthew_lightning.gd")
const MatthewTrailScript := preload("res://scripts/fx_matthew_trail.gd")
const MatthewUltSparksScript := preload("res://scripts/fx_matthew_ult_sparks.gd")
const CharAnim := preload("res://scripts/char_anim.gd")
const VAMPIR_BATS_TIMEOUT := 1.0
const FxReviveRewindScene := preload("res://scenes/fx_revive_rewind.tscn")
const FxReviveHeartScene := preload("res://scenes/fx_revive_heart.tscn")
const WeaponCatalogScript := preload("res://scripts/weapon_catalog.gd")
const REMOTE_HEART_Y := -142.0
var _death_status_fx: Node = null
var _revive_rewind_fx: Node = null
var _was_downed_for_heart_fx: bool = false
var _net_state_seen: bool = false

const MelekBondScript := preload("res://scripts/melek_bond_fx.gd")
const FxMelekHolyScene := preload("res://scenes/fx_melek_holy.tscn")
var _ally_aura_fx: Dictionary = {}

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


func _apply_mana_shield_state(on: bool) -> void:
	if on == mana_shield_on:
		return
	mana_shield_on = on
	if overhead_bar != null:
		overhead_bar.set_mana_guard(on)
	if shield_visual == null or is_dead:
		return
	if on:
		shield_visual.open_mana(false)
	elif not paladin_zone_active:
		if mana_fx:
			mana_fx.hide_all()
		shield_visual.close(false)


var _synced_bubble_visible: bool = false
var _bond_bubble_prev: bool = false


func refresh_bond_bubble() -> void:
	_apply_bubble_visibility()


func _melek_bond_holds_bubble() -> bool:
	var b: Variant = _ally_aura_fx.get("shield")
	if b == null or not is_instance_valid(b) or not (b as Object).has_method("holds_bubble"):
		return false
	return bool((b as Object).call("holds_bubble"))


func _apply_bubble_visibility() -> void:
	if not shield_visual:
		return
	if shield_visual.has_method("is_closing") and shield_visual.call("is_closing"):
		return
	if shield_visual.is_shelled() and not is_dead:
		return
	var bond_on: bool = mana_shield_on and not is_dead and _melek_bond_holds_bubble()
	var want: bool = _synced_bubble_visible or bond_on
	var tw: Variant = shield_visual.get("_fade_tween")
	var fading: bool = tw != null and (tw as Tween).is_valid() and (tw as Tween).is_running()
	if want:
		if not shield_visual.visible:
			if bond_on and shield_visual.has_method("appear"):
				shield_visual.call("appear")
			else:
				shield_visual.visible = true
		elif fading and shield_visual.has_method("show_instant"):
			shield_visual.call("show_instant")
	elif shield_visual.visible and not fading:
		if _bond_bubble_prev and shield_visual.has_method("hide_instant"):
			shield_visual.call("hide_instant")
		else:
			shield_visual.visible = false
	_bond_bubble_prev = bond_on
var is_indoors: bool = false
var is_in_merchant_zone: bool = false
var in_dungeon: String = ""
const DungeonDefsScript := preload("res://scripts/dungeon/dungeon_defs.gd")
var is_invisible: bool = false
var _net_untouchable: bool = false
var buyucu_airborne: bool = false
const BuyucuLevitateScript := preload("res://scripts/buyucu_levitate.gd")


func is_buyucu_airborne() -> bool:
	return buyucu_airborne and not is_dead
var match_damage_dealt: float = 0.0
var match_damage_taken: float = 0.0
var paladin_zone_active: bool = false
var paladin_guard_active: bool = false
var paladin_zone_radius: float = 126.0

var _base_anim_scale: Vector2 = Vector2(1.27575, 1.27575)
var _talon_giant_active: bool = false
var _talon_formation: String = ""
var _talon_salvo_angle: float = 0.0
var _talon_form_active: bool = false
var _talon_copies: int = 0
var _talon_form_scale_applied: float = 1.0
var _oakley_bond_on: bool = false
var _oakley_bond_fx: Node = null

var _vampir_bat_form: bool = false
var _shaman_golem_form: bool = false
var _shaman_golem_forming: bool = false
var _shaman_golem_jumping: bool = false
var _elara_evasion: bool = false
var _elara_focus: bool = false
var _item_ninja: bool = false
var _asa_ghost: bool = false
var has_savas_sevki: bool = false
var luck: float = 0.0
var item_extra_gold_chance: float = 0.0
var exp_gain_percent: float = 0.0
var _vampir_pull: float = 0.0
var _vampir_rest_positions: Array = []
var _matthew_has_mt: bool = false
var _matthew_ball: int = 0
var _matthew_ball_fx: Node2D = null
var _matthew_empowered: bool = false
var _matthew_glow_step: int = 0
var _matthew_trail: Node = null
var _matthew_trail_prev: Vector2 = Vector2.ZERO
var _matthew_move_grace: float = 0.0
var _matthew_ult: int = -1
var _matthew_ult_sparks: Node2D = null
var hadime_ghost_active: bool = false
var _hadime_q: bool = false
var _hadime_q_time: float = 0.0
var _hadime_nm: bool = false
var _hadime_aura_on: bool = false
var _hadime_levitate_on: bool = false
var _hadime_corpse_pos: Vector2 = Vector2.ZERO
var _hadime_corpse_clip: String = ""
var _hadime_base_offset: Vector2 = Vector2.ZERO
var _base_collision_layer: int = 2
var _vampir_swarm: Node2D = null
var _vampir_bats_last_msec: int = 0

var _target_position: Vector2 = Vector2.ZERO
var _network_velocity: Vector2 = Vector2.ZERO
var _network_time_since_update: float = 0.0
var _position_received: bool = false
const NETWORK_MAX_EXTRAPOLATE_SPEED := 600.0
var _weapon_keys: Array = []
var _weapon_icons: Array[Node2D] = []
var _weapon_shadows: Array[Node2D] = []
var _heal_display_accum: float = 0.0

var _weapon_forward_angle_deg: Array = []
var _weapon_mirror_aim: Array = []
var _weapon_icon_flipped: Array = []
var _weapon_attack_range: Array = []
var _weapon_target_highest_health: Array = []
var _weapon_target_prefer_unfrozen: Array = []
const AIM_EASE_RATE := 12.0

var _weapon_is_sword: Array = []
const SwordSwingMath := preload("res://scripts/sword_swing_math.gd")
const KatanaSwing := preload("res://scripts/katana_swing.gd")
const DaggerStabMath := preload("res://scripts/dagger_stab_math.gd")
const TopuzSlamMath := preload("res://scripts/topuz_slam_math.gd")
const TirpanReapMath := preload("res://scripts/tirpan_reap_math.gd")
const EnemyAim := preload("res://scripts/enemy_aim.gd")
const MizrakThrustMath := preload("res://scripts/mizrak_thrust_math.gd")
const KalkanBashMath := preload("res://scripts/kalkan_bash_math.gd")
const KalkanGuard := preload("res://scripts/kalkan_guard.gd")
var _kalkan_threat: Vector2 = Vector2.ZERO
const GunReloadFx := preload("res://scripts/gun_reload_fx.gd")
const ShellCasingFx := preload("res://scripts/shell_casing_fx.gd")
const GunMagMath := preload("res://scripts/gun_mag_math.gd")

var _weapon_rest_rotation_deg: Array = []
var _weapon_slash_fx_offset: Array = []
var _weapon_slash_fx_above_offset: Array = []
var _weapon_recoil_distance: Array = []
var _weapon_hit_segments: Array = []

const WEAPON_ICON_SLOTS: Array[Vector2] = preload("res://scripts/weapon_follow_math.gd").SLOTS
const SpiritHandScript := preload("res://scripts/spirit_hand.gd")

const MAX_WEAPON_ICONS := 10

const WEAPON_SCENES := {
	"dagger": preload("res://scenes/weapon_dagger.tscn"),
	"fire_staff": preload("res://scenes/weapon_fire.tscn"),
	"lightning_staff": preload("res://scenes/weapon_lightning.tscn"),
	"tabanca": preload("res://scenes/weapon_tabanca.tscn"),
	"tuftuf": preload("res://scenes/weapon_tuftuf.tscn"),
	"tufek": preload("res://scenes/weapon_tufek.tscn"),
	"arcane": preload("res://scenes/weapon_arcane.tscn"),
	"yay": preload("res://scenes/weapon_yay.tscn"),
	"crossbow": preload("res://scenes/weapon_crossbow.tscn"),
	"boomerang": preload("res://scenes/weapon_boomerang.tscn"),
	"buz_asasi": preload("res://scenes/weapon_buz_asasi.tscn"),
	"fisek": preload("res://scenes/weapon_fisek.tscn"),
	"pence": preload("res://scenes/weapon_pence.tscn"),
	"topuz": preload("res://scenes/weapon_topuz.tscn"),
	"uzunkilic": preload("res://scenes/weapon_uzunkilic.tscn"),
	"mizrak": preload("res://scenes/weapon_mizrak.tscn"),
	"katana": preload("res://scenes/weapon_katana.tscn"),
	"mincika": preload("res://scenes/weapon_mincika.tscn"),
	"kalkan": preload("res://scenes/weapon_kalkan.tscn"),
	"yinyang": preload("res://scenes/weapon_yinyang.tscn"),
	"pompali": preload("res://scenes/weapon_pompali.tscn"),
	"makineli": preload("res://scenes/weapon_makineli.tscn"),
	"civi": preload("res://scenes/weapon_civi.tscn"),
	"gokkusagi": preload("res://scenes/weapon_gokkusagi.tscn"),
}


func _ready() -> void:
	PhysicsInterp.opt_in(self)
	add_to_group("player_ally")
	add_to_group("remote_players")
	add_to_group("remote_allies")
	_base_collision_layer = collision_layer

	_load_character_frames()
	EntityScale.shrink_collision(get_node_or_null("CollisionShape2D"))
	var bubble: Node2D = get_node_or_null("ShieldVisual/BubbleSprite")
	if bubble:
		bubble.scale *= EntityScale.ATTACHED_SIZE
	mana_fx = ManaShieldFxScript.attach(self, false)
	mana_fx.hit_only = true
	_target_position = global_position

	if overhead_bar:
		overhead_bar.set_offset(overhead_bar.CHARACTER_Y_OFFSET)
		overhead_bar.set_health(health, max_health)
		overhead_bar.set_shield(item_shield_hp, item_shield_max)

	_chat_bubble = Node2D.new()
	_chat_bubble.set_script(preload("res://scripts/chat_bubble.gd"))
	add_child(_chat_bubble)


func show_chat_bubble(text: String) -> void:
	if _chat_bubble and _chat_bubble.has_method("show_message"):
		_chat_bubble.show_message(text)


func setup(p_peer_id: int, p_char_id: int, p_name: String) -> void:
	peer_id = p_peer_id
	char_id = p_char_id
	player_name = p_name
	name = "remote_player_%d" % peer_id
	if name_label:
		name_label.text = player_name
		name_label.visible = UISound.show_player_names
		UISound.player_names_changed.connect(func() -> void:
			if is_instance_valid(name_label):
				name_label.visible = UISound.show_player_names)
	_load_character_frames()


func _load_character_frames() -> void:
	if not is_instance_valid(anim):
		return
	var def: Dictionary = Characters.get_def(char_id)
	_base_anim_scale = def.get("scale", Vector2(1.27575, 1.27575)) * EntityScale.SIZE
	## Görünen ayak için taban ölçek (depth_occluders.feet_offset; büyüyen sprite'ın ayağı aşağı iner).
	set_meta(&"depth_base_anim_scale_y", absf(_base_anim_scale.y))
	anim.scale = _base_anim_scale * _pet_size_mult
	anim.offset = def.get("offset", Vector2(0, -5))
	_hadime_base_offset = anim.offset
	cadi_base_offset = anim.offset
	GroundShadow.apply_to(get_node_or_null("Shadow") as Node2D, def)
	var frames_path: String = def.get("frames", "")
	if ResourceLoader.exists(frames_path):
		var res = load(frames_path)
		if res is SpriteFrames:
			anim.sprite_frames = res
	anim.play("idle_down")


func kelebek_ruhu_event(target: Vector2, shot: bool) -> void:
	var kelebek: Node = get_node_or_null("KelebekRuhu")
	if kelebek == null and anim != null:
		var puppet: Node2D = KelebekRuhuScript.new()
		add_child(puppet)
		puppet.setup(self, anim, true)
		kelebek = puppet
	if shot and kelebek and kelebek.has_method("fire_visual"):
		kelebek.fire_visual(target)


func peri_event(cast: bool) -> void:
	var peri: Node = get_node_or_null("Peri")
	if peri == null and anim != null:
		var puppet: Node2D = PeriPetScript.new()
		add_child(puppet)
		puppet.setup(self, anim, true)
		peri = puppet
	if cast and peri and peri.has_method("play_cast_visual"):
		peri.play_cast_visual()


func pet_perch_event(kind: String, perch: bool) -> void:
	var pet: Node = null
	if kind == "kelebek":
		kelebek_ruhu_event(Vector2.ZERO, false)
		pet = get_node_or_null("KelebekRuhu")
	elif kind == "peri":
		peri_event(false)
		pet = get_node_or_null("Peri")
	if pet and pet.has_method("set_perch_remote"):
		pet.set_perch_remote(perch)


func slime_event(cast: bool) -> void:
	var slime: Node = get_node_or_null("Slime")
	if slime == null and anim != null:
		var puppet: Node2D = SlimePetScript.new()
		add_child(puppet)
		puppet.setup(self, anim, true)
		slime = puppet
	if cast and slime and slime.has_method("play_cast_visual"):
		slime.play_cast_visual()


func simple_pet_act(kind: String, code: int, pos: Vector2, val: float) -> void:
	simple_pet_event(kind)
	var sp: Node = get_node_or_null(SimplePetScript.NODE_NAME)
	if sp != null and str(sp.get("kind")) == kind and sp.has_method("remote_act"):
		sp.remote_act(code, pos, val)


func simple_pet_event(kind: String) -> void:
	if not PetCatalogScript.is_simple(kind) or anim == null:
		return
	var sp: Node = get_node_or_null(SimplePetScript.NODE_NAME)
	if sp != null and str(sp.get("kind")) == kind:
		return
	if sp != null:
		remove_child(sp)
		sp.queue_free()
	var puppet: Node2D = SimplePetScript.new()
	add_child(puppet)
	puppet.setup(self, kind, true)


var ayi_pet: Node2D = null


func ensure_ayi_pet() -> Node2D:
	if is_instance_valid(ayi_pet):
		return ayi_pet
	if not is_inside_tree() or get_parent() == null:
		return null
	ayi_pet = AyiPetScript.new()
	get_parent().add_child(ayi_pet)
	ayi_pet.setup(self, true)
	return ayi_pet


var dovuscu_pet: Node2D = null


func ensure_dovuscu_pet() -> Node2D:
	if is_instance_valid(dovuscu_pet):
		return dovuscu_pet
	if not is_inside_tree() or get_parent() == null:
		return null
	dovuscu_pet = DovuscuPetScript.new()
	get_parent().add_child(dovuscu_pet)
	dovuscu_pet.setup(self, true)
	return dovuscu_pet


func hayalet_event(cover: bool) -> void:
	var ghost: Node = get_node_or_null("Hayalet")
	if ghost == null and anim != null:
		var puppet: Node2D = HayaletPetScript.new()
		add_child(puppet)
		puppet.setup(self, anim, true)
		ghost = puppet
	if ghost and ghost.has_method("apply_remote_state"):
		ghost.apply_remote_state(cover)


var _pet_size_mult: float = 1.0
var _pet_size_own: float = 1.0
var pixie_size: float = 1.0


func _apply_pet_size(m: float) -> void:
	_pet_size_own = clampf(m, 0.5, 2.0)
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


var _interp_prev_pos: Vector2 = Vector2.ZERO
var _interp_prev_frame: int = -1


func is_safe_zone_frozen() -> bool:
	return in_limbo or is_in_merchant_zone or HouseSiege.in_smithy(self)


var in_limbo: bool = false
var _limbo_prev_pm: int = Node.PROCESS_MODE_INHERIT
var _limbo_prev_anim_pm: int = Node.PROCESS_MODE_INHERIT
var _limbo_icon_vis: Dictionary = {}


func set_limbo(on: bool) -> void:
	if on == in_limbo:
		return
	in_limbo = on
	if on:
		_limbo_prev_pm = int(process_mode)
		process_mode = Node.PROCESS_MODE_DISABLED
		_limbo_icon_vis.clear()
		for icon in _weapon_icons:
			if is_instance_valid(icon):
				_limbo_icon_vis[icon.get_instance_id()] = icon.visible
				icon.visible = false
		if _beam_fx and is_instance_valid(_beam_fx):
			_stop_beam_vfx()
		if _rbeam_fx and is_instance_valid(_rbeam_fx):
			_stop_rbeam_vfx()
		_expire_mirror_beams(true)
		if is_instance_valid(anim):
			_limbo_prev_anim_pm = int(anim.process_mode)
			anim.process_mode = Node.PROCESS_MODE_ALWAYS
			LimboFxScript.attach(self, anim)
		return
	process_mode = _limbo_prev_pm as Node.ProcessMode
	LimboFxScript.detach(self)
	for icon in _weapon_icons:
		if is_instance_valid(icon):
			icon.visible = bool(_limbo_icon_vis.get(icon.get_instance_id(), true))
	_limbo_icon_vis.clear()
	if is_instance_valid(anim):
		anim.process_mode = _limbo_prev_anim_pm as Node.ProcessMode


var _safe_zone_icon_on: bool = false


func _sync_safe_zone_icon() -> void:
	var frozen: bool = is_safe_zone_frozen()
	if frozen == _safe_zone_icon_on:
		return
	_safe_zone_icon_on = frozen
	if overhead_bar != null:
		overhead_bar.set_time_frozen(frozen)


func _physics_process(delta: float) -> void:
	_dmc_bull_tick(delta)
	_interp_prev_pos = global_position
	_interp_prev_frame = Engine.get_physics_frames()
	_sync_safe_zone_icon()
	_refresh_remote_weapon_shadows()
	_process_vampir_remote(delta)
	_process_hadime_remote(delta)
	_process_matthew_remote(delta)
	_process_cadi_remote(delta)
	_process_korsan_leap_remote()
	_process_pixie_hover_remote(delta)
	_process_melek_glide_remote(delta)
	_process_paladin_levitate_remote(delta)
	if _beam_fx and is_instance_valid(_beam_fx) and (is_dead or Time.get_ticks_msec() - _beam_last_net_msec > BEAM_NET_TIMEOUT_MSEC):
		_stop_beam_vfx()
	if _rbeam_fx and is_instance_valid(_rbeam_fx) and (is_dead or Time.get_ticks_msec() - _rbeam_last_net_msec > BEAM_NET_TIMEOUT_MSEC):
		_stop_rbeam_vfx()
	if not _mirror_beams.is_empty():
		_expire_mirror_beams(is_dead)
	_update_beam_tremor()
	if is_dead:
		_wf_update_all(delta)
		return
	_network_time_since_update += delta
	var extrap_time: float = min(_network_time_since_update, 0.4)
	var predicted_target: Vector2 = _target_position + _network_velocity * extrap_time
	if not copy_mode:
		global_position = global_position.lerp(predicted_target, 18.0 * delta)
	if cadi_ride_host_peer != 0:
		_cadi_snap_to_seat()
	if _vampir_pull > 0.0:
		pass
	elif _dome_rim_owns_icons():
		_update_dome_rim(delta)
	elif _talon_formation != "":
		_update_talon_formation(delta)
	else:
		_update_local_weapon_aim(delta)
	_wf_update_all(delta)


var copy_mode: bool = false
var stand_mode: bool = false
var copy_aim_target: Node2D = null

var _weapon_tiers: Dictionary = {}
var _weapon_melee: Array = []
var _weapon_base_scales: Array = []
var _weapon_fire_tweens: Array = []

func _measure_remote_icon_pixel_size(icon: Node2D) -> Vector2:
	var tex: Texture2D = null
	if icon is Sprite2D and icon.texture:
		tex = icon.texture
	elif icon is AnimatedSprite2D and icon.sprite_frames:
		var anim_name: StringName = icon.animation
		if anim_name != &"" and icon.sprite_frames.has_animation(anim_name):
			tex = icon.sprite_frames.get_frame_texture(anim_name, icon.frame)
	if not tex:
		return Vector2(64.0, 64.0)
	var img: Image = tex.get_image()
	if img:
		var used: Rect2i = img.get_used_rect()
		if used.size.x > 0 and used.size.y > 0:
			return Vector2(used.size)
	return tex.get_size()


func update_weapon_visuals(new_weapon_keys: Array, weapon_tiers: Dictionary = {}) -> void:
	if new_weapon_keys == _weapon_keys and weapon_tiers == _weapon_tiers:
		return
	_weapon_keys = new_weapon_keys.duplicate()
	_weapon_tiers = weapon_tiers.duplicate()
	for icon: Node2D in _weapon_icons:
		if is_instance_valid(icon):
			icon.queue_free()
	for sh: Node2D in _weapon_shadows:
		if is_instance_valid(sh):
			sh.queue_free()
	_wf_clear()
	for tw: Variant in _weapon_fire_tweens:
		if tw and (tw as Tween).is_valid():
			(tw as Tween).kill()
	_weapon_icons.clear()
	_weapon_shadows.clear()
	_weapon_melee.clear()
	_weapon_base_scales.clear()
	_weapon_fire_tweens.clear()
	_weapon_forward_angle_deg.clear()
	_weapon_mirror_aim.clear()
	_weapon_icon_flipped.clear()
	_weapon_attack_range.clear()
	_weapon_target_highest_health.clear()
	_weapon_target_prefer_unfrozen.clear()
	_weapon_rest_rotation_deg.clear()
	_weapon_slash_fx_offset.clear()
	_weapon_slash_fx_above_offset.clear()
	_weapon_recoil_distance.clear()
	_weapon_hit_segments.clear()
	_weapon_is_sword.clear()
	for i in range(min(_weapon_keys.size(), MAX_WEAPON_ICONS)):
		var key: String = str(_weapon_keys[i])
		var weapon_scene: PackedScene = WEAPON_SCENES.get(key)
		if weapon_scene == null:
			continue
		var weapon_root: Node = weapon_scene.instantiate()
		add_child(weapon_root)
		var icon: Node2D = weapon_root.get_node_or_null("Icon") as Node2D
		if icon == null:
			weapon_root.queue_free()
			continue
		_weapon_melee.append(bool(weapon_root.get("melee")) if "melee" in weapon_root else false)
		weapon_root.remove_child(icon)
		icon.name = "RemoteWeaponIcon_%d" % i
		icon.position = WEAPON_ICON_SLOTS[min(i, WEAPON_ICON_SLOTS.size() - 1)]
		const REMOTE_WAND_SCALE_MULT := 0.3
		if key.containsn("arcane") or weapon_root.name.containsn("arcane"):
			if icon is Sprite2D:
				icon.texture = load("res://assets/weapons/arcane/icon_v3.png")
			icon.scale = Vector2(0.99, 0.99) * REMOTE_WAND_SCALE_MULT
		elif key.containsn("fire") or weapon_root.name.containsn("fire"):
			if icon is Sprite2D:
				icon.texture = load("res://assets/weapons/fire/firestaff_icon_v3.png")
			icon.scale = Vector2(0.99, 0.99) * REMOTE_WAND_SCALE_MULT
		elif key.containsn("lightning") or weapon_root.name.containsn("lightning"):
			if icon is Sprite2D:
				icon.texture = load("res://assets/weapons/lightning/icon_v3.png")
			icon.scale = Vector2(0.99, 0.99) * REMOTE_WAND_SCALE_MULT
		elif key.containsn("buz") or weapon_root.name.containsn("buz"):
			if icon is Sprite2D:
				icon.texture = load("res://assets/weapons/buz_asasi/icon_v3.png")
			icon.scale = Vector2(0.99, 0.99) * REMOTE_WAND_SCALE_MULT
		else:
			icon.scale *= 0.9
		icon.scale *= WeaponOrbitMath.ICON_SIZE_MULT

		var tier: int = int(weapon_tiers.get(key, 1))
		if tier > 1 and "tier_icon_textures" in weapon_root:
			var tier_textures: Array = weapon_root.tier_icon_textures
			if tier - 1 < tier_textures.size():
				var tier_tex: Texture2D = tier_textures[tier - 1]
				if tier_tex and icon is Sprite2D:
					icon.texture = tier_tex
		if WeaponTierArt.has_art(key) and WeaponTierArt.set_art(icon, key):
			icon.scale = Vector2.ONE * WeaponTierArt.PUPPET_ICON_SCALE * WeaponTierArt.size_mult(key)
			icon.set_meta("tier_art", 1)
		if key == "kalkan":
			icon.set_meta("kalkan", true)
		elif key == "mincika" or key == "yinyang" or key == "civi":
			icon.set_meta("upright", true)
		var shadow := Sprite2D.new()
		shadow.set_script(preload("res://scripts/shadow_blob.gd"))
		const SHADOW_TRANSPARENCY := 0.6
		shadow.modulate = Color(1, 1, 1, 1.0 - SHADOW_TRANSPARENCY)
		var icon_px_size: Vector2 = _measure_remote_icon_pixel_size(icon)
		var half_w: float = max(3.5, icon_px_size.x * icon.scale.x * 0.30 * 0.8)
		var half_h: float = max(2.5, icon_px_size.y * icon.scale.y * 0.30 * 0.55 * 0.8)
		shadow.scale = Vector2(half_w, half_h)
		shadow.position = icon.position + Vector2(0, WeaponOrbitMath.hover_shadow_gap(icon.position.y))
		shadow.visible = WeaponFollowMath.WEAPON_SHADOWS
		add_child(shadow)
		var foot_shadow: Node = get_node_or_null("Shadow")
		if foot_shadow != null:
			move_child(shadow, foot_shadow.get_index() + 1)
		_weapon_shadows.append(shadow)

		var pivot := Node2D.new()
		pivot.name = "WeaponPivot_%d" % i
		add_child(pivot)
		pivot.add_child(icon)
		_wf_add_icon(icon, shadow)
		if not stand_mode:
			var spirit: Node2D = SpiritHandScript.attach(pivot, icon, key, self, _wf_vis.back(), AllyFxDensity.tip_alpha(self))
			if spirit != null:
				spirit.set("kind", WeaponFollowMath.slot_kind(icon.position))
		if key == "katana":
			KatanaTassel.attach(pivot, icon)
		if key == "mincika":
			var mk_rig: Node2D = MincikaRig.attach(pivot, icon, self, icon.position, _mincika_external, AllyFxDensity.tip_alpha(self))
			if mk_rig != null and not stand_mode:
				mk_rig.call("add_sound", true, Callable(), _dome_rim_owns_icons)
		_weapon_icons.append(icon)
		_weapon_base_scales.append(icon.scale)
		if icon is Sprite2D:
			var tip_a: float = AllyFxDensity.tip_alpha(self)
			if tip_a > 0.0:
				var tip_fx: Node2D = StaffTipFxScript.attach(icon as Sprite2D, String(key))
				if tip_fx != null and tip_a < 1.0:
					tip_fx.modulate.a *= tip_a
			else:
				StaffTipFxScript.detach(icon as Sprite2D)
		_talon_form_scale_applied = 1.0
		_weapon_fire_tweens.append(null)
		if WeaponTierArt.has_art(key):
			_weapon_forward_angle_deg.append(float(WeaponTierArt.FORWARD[key]))
		else:
			_weapon_forward_angle_deg.append(float(weapon_root.get("sprite_forward_angle_deg")) if "sprite_forward_angle_deg" in weapon_root else 0.0)
		_weapon_mirror_aim.append(bool(weapon_root.get("mirror_icon_when_aiming_left")) if "mirror_icon_when_aiming_left" in weapon_root else false)
		_weapon_icon_flipped.append(false)
		_weapon_attack_range.append(float(weapon_root.get("attack_range")) if "attack_range" in weapon_root else 0.0)
		_weapon_target_highest_health.append(bool(weapon_root.get("target_highest_health")) if "target_highest_health" in weapon_root else false)
		_weapon_target_prefer_unfrozen.append(bool(weapon_root.get("target_prefer_unfrozen")) if "target_prefer_unfrozen" in weapon_root else false)
		if WeaponTierArt.REST.has(key):
			_weapon_rest_rotation_deg.append(float(WeaponTierArt.REST[key]))
		else:
			_weapon_rest_rotation_deg.append(float(weapon_root.get("melee_icon_rest_rotation_deg")) if "melee_icon_rest_rotation_deg" in weapon_root else 0.0)
		_weapon_slash_fx_offset.append(float(weapon_root.get("melee_slash_fx_offset")) if "melee_slash_fx_offset" in weapon_root else 95.0)
		_weapon_slash_fx_above_offset.append(float(weapon_root.get("melee_slash_fx_above_offset")) if "melee_slash_fx_above_offset" in weapon_root else 0.0)
		_weapon_recoil_distance.append(float(weapon_root.get("recoil_distance")) if "recoil_distance" in weapon_root else 10.0)
		_weapon_hit_segments.append(int(weapon_root.get("melee_hit_segments")) if "melee_hit_segments" in weapon_root else 1)
		_weapon_is_sword.append(key == "katana" or (bool(weapon_root.get("_is_uzunkilic")) if "_is_uzunkilic" in weapon_root else false))
		weapon_root.queue_free()


const KatanaTassel := preload("res://scripts/katana_tassel.gd")
const MincikaRig := preload("res://scripts/mincika_rig.gd")
const MincikaMath := preload("res://scripts/mincika_math.gd")
var _mincika_combo: int = 0


func _mincika_external() -> bool:
	return _talon_formation != "" or _vampir_pull > 0.0 or _dome_rim_owns_icons()


func _play_mincika(icon: Node2D, dir: Vector2, data: Dictionary) -> void:
	var rig: Node2D = MincikaRig.of(icon)
	if rig == null:
		return
	var k: int = clampi(int(data.get("mk", _mincika_combo % 3)), 0, 2)
	_mincika_combo = k + 1
	var speed: float = clampf(float(data.get("mk_speed", 1.0)), 0.2, 5.0)
	var aim := Vector2(float(data.get("target_pos_x", 0.0)), float(data.get("target_pos_y", 0.0)))
	var plan: Dictionary = MincikaMath.make_plan(k, 1.0, global_position, aim, dir, float(data.get("mk_size", 1.0)), bool(data.get("mk_dragon", false)))
	rig.call("play", plan, speed, clampf(float(data.get("chain_hold", 0.0)), 0.0, 1.0))
	var on_hit := func(e: Variant, window: int, order: int) -> void:
		rig_impact(rig, bool(plan["big"]), window)
		if order < MincikaMath.HIT_FX_MAX and is_instance_valid(e) and e is Node2D:
			MincikaMath.spawn_hit_fx(get_tree().current_scene, e as Node2D, plan)
	MincikaMath.schedule(self, plan, speed, null, on_hit)


static func rig_impact(rig: Variant, big: bool, window: int) -> void:
	if is_instance_valid(rig):
		(rig as Node).call("impact", big, window)


func weapon_icon_for_key(key: String) -> Node2D:
	var slot: int = _weapon_keys.find(key)
	var info: Array = get_weapon_icon_info(slot) if slot >= 0 else []
	return info[0] as Node2D if not info.is_empty() else null


func get_weapon_icon_info(slot: int) -> Array:
	if slot < 0 or slot >= _weapon_keys.size() or slot >= MAX_WEAPON_ICONS:
		return []
	var idx: int = 0
	for i in range(slot):
		if WEAPON_SCENES.get(str(_weapon_keys[i])) != null:
			idx += 1
	if WEAPON_SCENES.get(str(_weapon_keys[slot])) == null or idx >= _weapon_icons.size():
		return []
	var icon_v: Variant = _weapon_icons[idx]
	if not is_instance_valid(icon_v):
		return []
	return [icon_v as Sprite2D, float(_weapon_forward_angle_deg[idx]) if idx < _weapon_forward_angle_deg.size() else 0.0]


const AIM_RETARGET_INTERVAL := 0.15
var _aim_retarget_timer: float = 0.0
var _cached_aim_targets: Array = []

func _update_local_weapon_aim(delta: float) -> void:
	if _weapon_icons.is_empty():
		return
	_aim_retarget_timer -= delta
	var should_retarget: bool = _aim_retarget_timer <= 0.0
	if should_retarget:
		_aim_retarget_timer = AIM_RETARGET_INTERVAL
		_cached_aim_targets.resize(_weapon_icons.size())
	var follow_facing: bool = _talon_formation == "" and not _dome_rim_owns_icons()
	for i in range(_weapon_icons.size()):
		if i < _weapon_melee.size() and _weapon_melee[i]:
			if follow_facing and is_instance_valid(_weapon_icons[i]):
				_wf_melee_facing(i, _weapon_icons[i], delta)
			continue
		var icon: Node2D = _weapon_icons[i]
		if not is_instance_valid(icon):
			continue
		if icon.has_meta(GunReloadFx.META):
			continue
		if follow_facing:
			var beam_node: Node2D = null
			if _rbeam_fx != null and is_instance_valid(_rbeam_fx) and icon == _rainbow_icon():
				beam_node = _rbeam_fx
			elif _beam_fx != null and is_instance_valid(_beam_fx) and icon == _staff_icon("lightning_staff"):
				beam_node = _beam_fx
			if beam_node != null and beam_node.has_method("beam_to"):
				var bdir: Vector2 = (beam_node.beam_to() as Vector2) - icon.global_position
				if bdir.length_squared() > 1.0:
					_wf_face(i, icon, bdir.normalized(), 1.0)
				continue
		var target: Node2D
		if should_retarget:
			var aim_origin: Vector2 = WeaponTargetPriorityScript.range_center(global_position, icon.global_position)
			if _dome_rim_icon_on_rim(i):
				aim_origin = _dome_rim_aim[i] if i < _dome_rim_aim.size() else icon.global_position
			target = _get_target_for_weapon(i, aim_origin)
			_cached_aim_targets[i] = target
		else:
			var cached_target: Variant = _cached_aim_targets[i] if i < _cached_aim_targets.size() else null
			target = cached_target if is_instance_valid(cached_target) else null
		if not target or not is_instance_valid(target):
			if follow_facing:
				var idle_dir: Vector2 = _wf_idle_dir(icon)
				if idle_dir != Vector2.ZERO:
					_wf_face(i, icon, idle_dir, clampf(delta * WeaponFollowMath.TURN_RATE, 0.0, 1.0))
			continue
		var dir: Vector2 = (EnemyAim.point(target) - icon.global_position).normalized()
		var max_step: float = deg_to_rad(WeaponFollowMath.AIM_MAX_TURN_DEG) * delta if follow_facing else 0.0
		_wf_face(i, icon, dir, clamp(delta * AIM_EASE_RATE, 0.0, 1.0), max_step)


func _wf_face(i: int, icon: Node2D, dir: Vector2, t: float, max_step: float = 0.0) -> void:
	if icon.has_meta("upright"):
		return
	if icon.has_meta("kalkan"):
		if not _wf_fire_tween_running(i):
			KalkanBashMath.face(icon, int(icon.get_meta("tier_art", 1)), _kalkan_threat if _kalkan_threat != Vector2.ZERO else dir)
		return
	var forward: float = deg_to_rad(_weapon_forward_angle_deg[i] if i < _weapon_forward_angle_deg.size() else 0.0)
	var mirror: bool = _weapon_mirror_aim[i] if i < _weapon_mirror_aim.size() else false
	var r: Array = WeaponFollowMath.face_rotation(dir, forward, mirror)
	if not mirror:
		icon.rotation = WeaponFollowMath.turn_angle(icon.rotation, float(r[0]), t, max_step)
		return
	var flip: bool = r[1]
	var was_flipped: bool = _weapon_icon_flipped[i] if i < _weapon_icon_flipped.size() else false
	if max_step > 0.0:
		var cur: float = WeaponFollowMath.current_aim(icon.rotation, was_flipped, forward)
		var next_aim: float = WeaponFollowMath.turn_angle(cur, dir.angle(), t, max_step)
		var nr: Array = WeaponFollowMath.face_rotation(Vector2.from_angle(next_aim), forward, true)
		if bool(nr[1]) != was_flipped:
			icon.set("flip_h", nr[1])
			if i < _weapon_icon_flipped.size():
				_weapon_icon_flipped[i] = nr[1]
		icon.rotation = float(nr[0])
		return
	if flip != was_flipped:
		icon.rotation = float(r[0])
		icon.set("flip_h", flip)
		if i < _weapon_icon_flipped.size():
			_weapon_icon_flipped[i] = flip
	else:
		icon.rotation = lerp_angle(icon.rotation, float(r[0]), t)


var _wf_pivots: Array = []
var _wf_w: Array = []
var _wf_v: Array = []
var _wf_vis: Array = []
var _wf_reveal_glinted: Array = []
var _wf_glint_cd: Array = []
var _wf_shadow_base: Array = []
var _wf_bob_phase: Array = []
var _wf_backs: Array = []
var _wf_icon_base: Array = []
var _wf_prev_pos: Vector2 = Vector2.INF
var _wf_vel: Vector2 = Vector2.ZERO
var _wf_prev_speed: float = 0.0
var _wf_bob_t: float = 0.0


func _wf_add_icon(icon: Node2D, shadow: Node2D) -> void:
	_wf_pivots.append(icon.get_parent())
	_wf_w.append(Vector2.ZERO)
	_wf_v.append(Vector2.ZERO)
	_wf_vis.append({})
	_wf_reveal_glinted.append(false)
	_wf_glint_cd.append(0.0)
	_wf_shadow_base.append(shadow.scale if is_instance_valid(shadow) else Vector2.ONE)
	_wf_bob_phase.append(randf_range(0.0, TAU))
	_wf_backs.append(null)
	_wf_icon_base.append(icon.scale)


func _wf_clear() -> void:
	for pv in _wf_pivots:
		if is_instance_valid(pv):
			(pv as Node).queue_free()
	_wf_pivots.clear()
	_wf_w.clear()
	_wf_v.clear()
	_wf_vis.clear()
	_wf_reveal_glinted.clear()
	_wf_glint_cd.clear()
	_wf_shadow_base.clear()
	_wf_bob_phase.clear()
	for b in _wf_backs:
		if b != null and is_instance_valid(b):
			(b as Node).queue_free()
	_wf_backs.clear()
	_wf_icon_base.clear()


func play_weapon_ascend(slot: int, tier: int) -> void:
	for i in mini(_weapon_icons.size(), _wf_vis.size()):
		var icon: Variant = _weapon_icons[i]
		if is_instance_valid(icon) and str((icon as Node).name) == "RemoteWeaponIcon_%d" % slot:
			WeaponFollowMath.queue_ascend(_wf_vis[i], tier)
			return


func _wf_identity(i: int) -> void:
	var pv_v: Variant = _wf_pivots[i] if i < _wf_pivots.size() else null
	if pv_v != null and is_instance_valid(pv_v):
		var pv: Node2D = pv_v as Node2D
		pv.transform = Transform2D.IDENTITY
		pv.modulate = Color.WHITE
	if i < _weapon_shadows.size() and is_instance_valid(_weapon_shadows[i]):
		_weapon_shadows[i].modulate.a = 0.4
		if i < _wf_shadow_base.size():
			_weapon_shadows[i].scale = _wf_shadow_base[i]
	if i < _wf_vis.size():
		(_wf_vis[i] as Dictionary)["s"] = WeaponFollowMath.SHOWN
	if i < _wf_backs.size() and _wf_backs[i] != null and is_instance_valid(_wf_backs[i]):
		(_wf_backs[i] as Sprite2D).visible = false


func _wf_fire_tween_running(i: int) -> bool:
	if i >= _weapon_fire_tweens.size() or not (_weapon_fire_tweens[i] is Tween):
		return false
	var tw: Tween = _weapon_fire_tweens[i]
	return tw.is_valid() and tw.is_running()


func _wf_idle_dir(icon: Node2D) -> Vector2:
	var sc: Dictionary = WeaponFollowMath.scan(self)
	var focus_dir: Vector2 = ((sc["focus"] as Vector2) - icon.global_position) if sc["seen"] else Vector2.ZERO
	return WeaponFollowMath.idle_facing_dir(_wf_vel, focus_dir)


var _kalkan_react_cb: Callable = Callable()
var _kalkan_recoil_tween: Tween = null
var _kalkan_release_msec: int = 0
var _kalkan_react_msec: int = -100000


func _wf_kalkan_threat_break_bash(i: int, icon: Node2D) -> void:
	if not _wf_fire_tween_running(i) or Time.get_ticks_msec() < _kalkan_release_msec:
		return
	(_weapon_fire_tweens[i] as Tween).kill()
	if _kalkan_recoil_tween and _kalkan_recoil_tween.is_valid():
		_kalkan_recoil_tween.kill()
	var rest_scale: Vector2 = _weapon_base_scales[i] if i < _weapon_base_scales.size() else icon.scale
	_kalkan_recoil_tween = create_tween()
	_kalkan_recoil_tween.tween_property(icon, "position", _wf_kalkan_rest_pos(i, icon), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_kalkan_recoil_tween.parallel().tween_property(icon, "scale", rest_scale, 0.12)


func _wf_kalkan_rest_pos(i: int, icon: Node2D) -> Vector2:
	return WEAPON_ICON_SLOTS[i] if i < WEAPON_ICON_SLOTS.size() else icon.position


var _kalkan_cover: Dictionary = {}
var _kalkan_guard_red: float = KalkanGuard.DAMAGE_REDUCTION


func _wf_kalkan_cover_home(i: int, home: Vector2, pv: Node2D, delta: float) -> Vector2:
	if not _wf_fire_tween_running(i):
		KalkanGuard.cover_step(_kalkan_cover, _kalkan_threat, delta)
	var e: float = KalkanGuard.cover_blend(_kalkan_cover)
	var parent := pv.get_parent() as Node2D
	if e <= 0.0 or parent == null:
		return home
	var local: Vector2 = parent.global_transform.affine_inverse().basis_xform(KalkanGuard.cover_world(_kalkan_cover))
	return home.lerp(local, e)


func kalkan_block_react(to_shot: Vector2) -> void:
	_kalkan_react_msec = Time.get_ticks_msec()
	KalkanGuard.cover_hit(_kalkan_cover, to_shot)
	if _talon_formation != "" or _vampir_pull > 0.0 or _dome_rim_owns_icons():
		return
	for i in range(_weapon_icons.size()):
		var icon: Node2D = _weapon_icons[i]
		if not is_instance_valid(icon) or not icon.has_meta("kalkan"):
			continue
		if _wf_fire_tween_running(i):
			if Time.get_ticks_msec() < _kalkan_release_msec:
				return
			_wf_kalkan_threat_break_bash(i, icon)
		if _kalkan_recoil_tween and _kalkan_recoil_tween.is_valid():
			_kalkan_recoil_tween.kill()
		var rest_scale: Vector2 = _weapon_base_scales[i] if i < _weapon_base_scales.size() else icon.scale
		_kalkan_recoil_tween = KalkanGuard.recoil(self, icon, to_shot, _wf_kalkan_rest_pos(i, icon), rest_scale)
		return


func kalkan_block_remote(pos: Vector2, to_shot: Vector2) -> void:
	if Time.get_ticks_msec() - _kalkan_react_msec < 250:
		return
	KalkanGuard.play_block_fx(get_tree(), pos)
	kalkan_block_react(to_shot)


func _wf_melee_facing(i: int, icon: Node2D, delta: float) -> void:
	if _kalkan_threat != Vector2.ZERO and icon.has_meta("kalkan"):
		_wf_kalkan_threat_break_bash(i, icon)
	if _wf_fire_tween_running(i) or not icon.visible:
		return
	var t: float = clampf(delta * WeaponFollowMath.TURN_RATE, 0.0, 1.0)
	var sc: Dictionary = WeaponFollowMath.scan(self)
	var rng: float = float(_weapon_attack_range[i]) if i < _weapon_attack_range.size() else 0.0
	if sc["seen"] and rng > 0.0:
		var origin: Vector2 = WeaponTargetPriorityScript.range_center(global_position, icon.global_position)
		if origin.distance_to(sc["focus"] as Vector2) <= rng:
			if icon.has_meta("kalkan"):
				_wf_face(i, icon, (sc["focus"] as Vector2) - icon.global_position, t)
				return
			var mirror: bool = _weapon_mirror_aim[i] if i < _weapon_mirror_aim.size() else false
			var rp: Array = TirpanReapMath.rest_pose(deg_to_rad(_weapon_rest_rotation_deg[i] if i < _weapon_rest_rotation_deg.size() else 0.0),
				mirror, (sc["focus"] as Vector2).x < icon.global_position.x)
			var was: bool = _weapon_icon_flipped[i] if i < _weapon_icon_flipped.size() else false
			if bool(rp[1]) != was:
				icon.set("flip_h", bool(rp[1]))
				if i < _weapon_icon_flipped.size():
					_weapon_icon_flipped[i] = bool(rp[1])
				icon.rotation = float(rp[0])
			icon.rotation = lerp_angle(icon.rotation, float(rp[0]), t)
			return
	if icon.has_meta("kalkan") and _kalkan_threat != Vector2.ZERO:
		_wf_face(i, icon, _kalkan_threat, t)
		return
	var dir: Vector2 = _wf_idle_dir(icon)
	if dir != Vector2.ZERO:
		_wf_face(i, icon, dir, t)


func _wf_update_all(delta: float) -> void:
	if _weapon_icons.is_empty():
		return
	var now: float = Time.get_ticks_msec() / 1000.0
	var gp: Vector2 = global_position
	if _wf_prev_pos == Vector2.INF or delta <= 0.0 or gp.distance_to(_wf_prev_pos) > 200.0:
		_wf_vel = Vector2.ZERO
	else:
		_wf_vel = (gp - _wf_prev_pos) / delta
	_wf_prev_pos = gp
	_wf_bob_t += delta
	var speed: float = _wf_vel.length()
	var gone: bool = is_dead or is_downed
	var owned_elsewhere: bool = not gone and (_vampir_pull > 0.0 or _dome_rim_owns_icons() or _talon_formation != "")
	var sc: Dictionary = WeaponFollowMath.scan(self)
	var any_target: bool = false
	for tg: Variant in _cached_aim_targets:
		if is_instance_valid(tg):
			any_target = true
			break
	var has_kalkan: bool = false
	for ic: Variant in _weapon_icons:
		if is_instance_valid(ic) and (ic as Node).has_meta("kalkan"):
			has_kalkan = true
			break
	_kalkan_threat = KalkanGuard.threat_dir(self) if has_kalkan and not gone else Vector2.ZERO
	var warded: bool = HouseSiege.sheltered(self)
	var want: bool = (bool(sc["seen"]) or any_target or _kalkan_threat != Vector2.ZERO) and not gone and not warded and brush_state != HideBrushScript.STATE_HIDDEN
	var face_dir: String = BackMountScript.face_of(self)
	for i in mini(_weapon_icons.size(), _wf_pivots.size()):
		var icon: Node2D = _weapon_icons[i]
		var pv_v: Variant = _wf_pivots[i]
		if not is_instance_valid(icon) or not is_instance_valid(pv_v):
			continue
		var pv: Node2D = pv_v as Node2D
		if owned_elsewhere:
			_wf_identity(i)
			continue
		var slot: Vector2 = WEAPON_ICON_SLOTS[mini(i, WEAPON_ICON_SLOTS.size() - 1)]
		var kind: int = WeaponFollowMath.slot_kind(slot)
		var r: Array = WeaponFollowMath.spring_step(_wf_w[i], _wf_v[i], WeaponFollowMath.move_target(_wf_vel),
				WeaponFollowMath.spring_w(kind), WeaponFollowMath.SPRING_ZETA, delta)
		_wf_w[i] = r[0]
		_wf_v[i] = r[1]
		var w: Vector2 = r[0]
		var bob: float = sin(_wf_bob_t * WeaponFollowMath.BOB_SPEED + float(_wf_bob_phase[i])) * WeaponFollowMath.BOB_AMPLITUDE
		bob *= WeaponFollowMath.bob_scale(w)
		var home: Vector2 = slot + WeaponFollowMath.charge_offset(kind, w) + Vector2(0.0, bob)
		if icon.has_meta("kalkan"):
			home = _wf_kalkan_cover_home(i, home, pv, delta)
		var vis: Dictionary = _wf_vis[i]
		if gone or warded:
			WeaponFollowMath.cancel_ascend(vis)
		var want_i: bool = want or ((icon.has_meta(MincikaRig.META_RIG) or WeaponFollowMath.is_ascending(vis)) and not gone and not warded and brush_state != HideBrushScript.STATE_HIDDEN)
		WeaponFollowMath.step_visibility(vis, want_i, stand_mode and not gone, now, kind, gone or warded)
		var key: String = str(_weapon_keys[i]) if i < _weapon_keys.size() else ""
		var fwd_rad: float = deg_to_rad(_weapon_forward_angle_deg[i] if i < _weapon_forward_angle_deg.size() else 0.0)
		var mount: Dictionary = {}
		if not gone and not stand_mode:
			mount = BackMountScript.pose(kind, face_dir, _wf_vel, now, key)
		var p: Dictionary = WeaponFollowMath.pose(vis, now, kind, home, mount)
		var st: int = int(vis["s"])
		if icon.has_meta("kalkan"):
			var k_sector: int = int(icon.get_meta(KalkanBashMath.META_SECTOR, -1))
			if gone or st == WeaponFollowMath.HIDDEN or st == WeaponFollowMath.RETRACT:
				KalkanGuard.clear(self)
			elif k_sector >= 0:
				if not _kalkan_react_cb.is_valid():
					_kalkan_react_cb = Callable(self, "kalkan_block_react")
				KalkanGuard.publish(self, KalkanGuard.sector_dir(k_sector), _kalkan_react_cb, _kalkan_guard_red)
		var u: float = float(p["u"])
		var asc: Dictionary = WeaponFollowMath.step_ascend(vis, now, kind)
		var sc_pose: float = float(p["scale"]) * float(asc["scale"])
		var spin: float = float(p["spin"])
		if float(p["blend"]) > 0.0:
			spin = lerp_angle(spin, BackMountScript.root_rotation(mount, icon, fwd_rad), float(p["blend"]))
		var melee_busy: bool = i < _weapon_melee.size() and _weapon_melee[i] and _wf_fire_tween_running(i)
		if not melee_busy:
			pv.rotation = spin
			pv.scale = Vector2(sc_pose, sc_pose)
			pv.position = (p["pos"] as Vector2) + Vector2(0.0, leap_lift + float(asc["lift"])) - slot.rotated(spin) * sc_pose
		var flash: float = 0.0
		if st == WeaponFollowMath.REVEAL and u >= WeaponFollowMath.GLINT_REVEAL_AT:
			flash = 0.6 * clampf(1.0 - (u - WeaponFollowMath.GLINT_REVEAL_AT) / 0.12, 0.0, 1.0)
		var alpha: float = float(p["alpha"])
		var lc: Color = BackMountScript.dim_color(float(p.get("dim", 0.0))) * (1.0 + flash)
		pv.modulate = WeaponFollowMath.ascend_color(Color(lc.r, lc.g, lc.b, alpha), float(asc["flash"]))
		if bool(asc["glint"]):
			WeaponFollowFx.spawn_glint(self, icon, _weapon_forward_angle_deg[i] if i < _weapon_forward_angle_deg.size() else 0.0)
		if i < _weapon_shadows.size() and is_instance_valid(_weapon_shadows[i]):
			var sh: Node2D = _weapon_shadows[i]
			var icon_local: Vector2 = pv.transform * icon.position
			sh.position = icon_local + Vector2(0.0, WeaponOrbitMath.hover_shadow_gap((p["pos"] as Vector2).y - bob) - (0.0 if melee_busy else leap_lift))
			sh.modulate.a = 0.4 * float(p["shadow"])
			if i < _wf_shadow_base.size():
				sh.scale = (_wf_shadow_base[i] as Vector2) * sc_pose
		var on_back: bool = not mount.is_empty() and alpha < 0.01 and icon.visible and leap_lift == 0.0
		if i < _wf_backs.size() and (on_back or _wf_backs[i] != null):
			_wf_backs[i] = BackMountScript.ensure_sprite(self, _wf_backs[i])
			var base: Vector2 = _wf_icon_base[i] if i < _wf_icon_base.size() else icon.scale
			BackMountScript.place(_wf_backs[i], self, icon, mount, base, fwd_rad, on_back)
		_wf_glint_cd[i] = maxf(0.0, float(_wf_glint_cd[i]) - delta)
		if WeaponFollowMath.has_glint(int(icon.get_meta("ench_tier", 1))):
			var fwd: float = _weapon_forward_angle_deg[i] if i < _weapon_forward_angle_deg.size() else 0.0
			if st == WeaponFollowMath.REVEAL and not _wf_reveal_glinted[i] and u >= WeaponFollowMath.GLINT_REVEAL_AT:
				_wf_reveal_glinted[i] = true
				_wf_glint_cd[i] = WeaponFollowMath.GLINT_STOP_COOLDOWN
				WeaponFollowFx.spawn_glint(self, icon, fwd)
			elif st == WeaponFollowMath.SHOWN and float(_wf_glint_cd[i]) <= 0.0 and WeaponFollowMath.just_stopped(_wf_prev_speed, speed):
				_wf_glint_cd[i] = WeaponFollowMath.GLINT_STOP_COOLDOWN
				WeaponFollowFx.spawn_glint(self, icon, fwd)
		if st != WeaponFollowMath.REVEAL:
			_wf_reveal_glinted[i] = false
	_wf_prev_speed = speed

var _dome_rim_targets: Array = []
var _dome_rim_spin: Array = []
var _dome_rim_aim: Array = []
var _dome_rim_world: Array = []
var _dome_rim_blend: Array = []
var _dome_rim_z_on: Array = []
const DOME_RIM_Z_INDEX := 21
const DOME_RIM_BACK_Z_INDEX := 19
var _dome_rim_front: Array = []


func set_dome_rim_targets(targets: Array, spin_angles: Array = [], aims: Array = [], fronts: Array = []) -> void:
	_dome_rim_targets = targets
	_dome_rim_spin = spin_angles
	_dome_rim_aim = aims
	_dome_rim_front = fronts
	if targets.is_empty() and (is_dead or is_downed):
		_dome_rim_blend.clear()


func _dome_rim_owns_icons() -> bool:
	if not _dome_rim_targets.is_empty():
		return true
	for i in range(mini(_dome_rim_blend.size(), _weapon_icons.size())):
		if float(_dome_rim_blend[i]) > 0.0:
			return true
	return false


func _dome_rim_icon_on_rim(i: int) -> bool:
	return i < _dome_rim_targets.size() and i < _dome_rim_blend.size() and float(_dome_rim_blend[i]) >= 0.5


func _set_dome_rim_icon_z(i: int, on: bool) -> void:
	var front: bool = bool(_dome_rim_front[i]) if i < _dome_rim_front.size() else true
	var z: int = (DOME_RIM_Z_INDEX if front else DOME_RIM_BACK_Z_INDEX) if on else 0
	if i >= _dome_rim_z_on.size() or int(_dome_rim_z_on[i]) == z or not is_instance_valid(_weapon_icons[i]):
		return
	_dome_rim_z_on[i] = z
	var icon: Node2D = _weapon_icons[i]
	icon.z_as_relative = not on
	icon.z_index = z


func _update_dome_rim(delta: float) -> void:
	var count: int = _weapon_icons.size()
	while _dome_rim_blend.size() < count:
		_dome_rim_blend.append(0.0)
	while _dome_rim_world.size() < count:
		_dome_rim_world.append(Vector2.ZERO)
	while _dome_rim_z_on.size() < count:
		_dome_rim_z_on.append(0)
	_dome_rim_blend.resize(count)
	_dome_rim_world.resize(count)
	for i in range(count):
		var icon: Node2D = _weapon_icons[i]
		if not is_instance_valid(icon):
			_dome_rim_blend[i] = 0.0
			continue
		if is_dead or is_downed:
			_dome_rim_blend[i] = 0.0
			_set_dome_rim_icon_z(i, false)
			continue
		var active: bool = i < _dome_rim_targets.size()
		if active:
			_dome_rim_world[i] = _dome_rim_targets[i]
		var blend: float = move_toward(float(_dome_rim_blend[i]), 1.0 if active else 0.0, delta / DOME_RIM_BLEND_TIME)
		_dome_rim_blend[i] = blend
		var slot: Vector2 = WEAPON_ICON_SLOTS[mini(i, WEAPON_ICON_SLOTS.size() - 1)]
		icon.position = slot.lerp(to_local(_dome_rim_world[i]), smoothstep(0.0, 1.0, blend)) + _formation_kick_offset(i)
		_set_dome_rim_icon_z(i, blend >= 0.5)
		if i < _weapon_shadows.size() and is_instance_valid(_weapon_shadows[i]):
			_weapon_shadows[i].modulate.a = 0.4
	_update_local_weapon_aim(delta)
	for i in range(mini(count, _dome_rim_spin.size())):
		var icon: Node2D = _weapon_icons[i]
		if not is_instance_valid(icon) or _dome_rim_spin[i] == null or not _dome_rim_icon_on_rim(i):
			continue
		var forward: float = deg_to_rad(_weapon_forward_angle_deg[i] if i < _weapon_forward_angle_deg.size() else 0.0)
		var mirrors: bool = _weapon_mirror_aim[i] if i < _weapon_mirror_aim.size() else false
		var pose: Dictionary = TalonFormationMath.compute_icon_pose(float(_dome_rim_spin[i]), forward, mirrors)
		icon.rotation = pose["rotation"]
		if mirrors:
			icon.set("flip_h", pose["flip_h"])
			if i < _weapon_icon_flipped.size():
				_weapon_icon_flipped[i] = pose["flip_h"]


func _update_talon_formation(delta: float) -> void:
	var count: int = _weapon_icons.size()
	if count == 0:
		return
	var radius: float
	if _talon_formation == "salvo":
		radius = TalonFormationMath.SALVO_RADIUS
		var spin_mult: float = TalonFormationMath.EVO_SALVO_SPIN_MULT if has_evo("talon_q2") else 1.0
		_talon_salvo_angle = TalonFormationMath.advance_salvo_angle(_talon_salvo_angle, delta, spin_mult)
	else:
		radius = TalonFormationMath.MIRROR_RADIUS
	var counter: int = mini(_talon_copies, count - 1) if _talon_formation == "salvo" and has_evo("talon_r1") else 0
	for i in range(count):
		var icon: Node2D = _weapon_icons[i]
		if not is_instance_valid(icon):
			continue
		var slot: Dictionary = TalonFormationMath.salvo_slot(i, count, counter, _talon_salvo_angle) if counter > 0 \
				else TalonFormationMath.compute_slot(i, count, radius, _talon_salvo_angle)
		icon.position = slot["offset"] + _formation_kick_offset(i)
		if _talon_formation != "salvo":
			if not icon.visible:
				icon.visible = true
			continue
		var forward: float = deg_to_rad(_weapon_forward_angle_deg[i] if i < _weapon_forward_angle_deg.size() else 0.0)
		var mirrors: bool = _weapon_mirror_aim[i] if i < _weapon_mirror_aim.size() else false
		var pose: Dictionary = TalonFormationMath.compute_icon_pose(slot["angle"], forward, mirrors)
		icon.rotation = float(pose["rotation"])
		if mirrors:
			icon.set("flip_h", pose["flip_h"])
			if i < _weapon_icon_flipped.size():
				_weapon_icon_flipped[i] = pose["flip_h"]
		if not icon.visible:
			icon.visible = true
	if _talon_formation != "salvo":
		_update_local_weapon_aim(delta)


func _restore_formation_icons() -> void:
	_formation_kick.clear()
	for i in range(_weapon_icons.size()):
		var icon: Node2D = _weapon_icons[i]
		if not is_instance_valid(icon):
			continue
		if i < _weapon_fire_tweens.size() and _weapon_fire_tweens[i] is Tween and (_weapon_fire_tweens[i] as Tween).is_valid():
			(_weapon_fire_tweens[i] as Tween).kill()
		icon.position = WEAPON_ICON_SLOTS[mini(i, WEAPON_ICON_SLOTS.size() - 1)]
		if i < _weapon_melee.size() and _weapon_melee[i]:
			var mirror: bool = _weapon_mirror_aim[i] if i < _weapon_mirror_aim.size() else false
			var was_left: bool = _weapon_icon_flipped[i] if i < _weapon_icon_flipped.size() else false
			var rp: Array = TirpanReapMath.rest_pose(deg_to_rad(_weapon_rest_rotation_deg[i] if i < _weapon_rest_rotation_deg.size() else 0.0),
				mirror, was_left)
			icon.rotation = float(rp[0])
			icon.set("flip_h", bool(rp[1]))
			if i < _weapon_icon_flipped.size():
				_weapon_icon_flipped[i] = bool(rp[1])
		if not icon.visible and not icon.has_meta(GunReloadFx.META):
			icon.visible = true
		_refresh_remote_weapon_shadow(i)


func _process_vampir_remote(delta: float) -> void:
	var prev: float = _vampir_pull
	var absorbed: bool = (_vampir_bat_form and not has_evo("vampir_ef")) or _shaman_golem_form or _shaman_golem_forming or _matthew_ball > 0
	_vampir_pull = VampirMath.step_pull(_vampir_pull, absorbed and not is_dead, delta)
	if _vampir_pull > 0.0:
		if prev <= 0.0:
			_vampir_rest_positions.clear()
			for icon: Node2D in _weapon_icons:
				_vampir_rest_positions.append(icon.position if is_instance_valid(icon) else Vector2.ZERO)
		var alpha: float = VampirMath.icon_alpha(_vampir_pull)
		for i in range(_weapon_icons.size()):
			var icon: Node2D = _weapon_icons[i]
			if not is_instance_valid(icon):
				continue
			var rest: Vector2 = _vampir_rest_positions[i] if i < _vampir_rest_positions.size() else icon.position
			icon.position = VampirMath.icon_offset(rest, _vampir_pull)
			icon.modulate.a = alpha
			if i < _weapon_shadows.size() and is_instance_valid(_weapon_shadows[i]):
				_weapon_shadows[i].modulate.a = 0.4 * alpha
				_refresh_remote_weapon_shadow(i)
	elif prev > 0.0:
		for i in range(_weapon_icons.size()):
			var icon: Node2D = _weapon_icons[i]
			if not is_instance_valid(icon):
				continue
			if i < _vampir_rest_positions.size():
				icon.position = _vampir_rest_positions[i]
			icon.modulate.a = 1.0
			if i < _weapon_shadows.size() and is_instance_valid(_weapon_shadows[i]):
				_weapon_shadows[i].modulate.a = 0.4
				_refresh_remote_weapon_shadow(i)
		_vampir_rest_positions.clear()
	if _vampir_swarm != null and is_instance_valid(_vampir_swarm):
		if is_dead or Time.get_ticks_msec() - _vampir_bats_last_msec > int(VAMPIR_BATS_TIMEOUT * 1000.0):
			_vampir_swarm.queue_free()
			_vampir_swarm = null


func update_vampir_bats_from_net(positions: PackedVector2Array, flags: int = 0) -> void:
	if positions.is_empty():
		if _vampir_swarm != null and is_instance_valid(_vampir_swarm):
			_vampir_swarm.queue_free()
		_vampir_swarm = null
		return
	_vampir_bats_last_msec = Time.get_ticks_msec()
	if _vampir_swarm == null or not is_instance_valid(_vampir_swarm):
		var swarm := Node2D.new()
		swarm.set_script(VampirBatSwarmScript)
		swarm.set("authoritative", false)
		swarm.set("caster", self)
		swarm.set("bat_count", 0)
		add_child(swarm)
		_vampir_swarm = swarm
	_vampir_swarm.apply_net_positions(positions, flags)


func _get_target_for_weapon(i: int, origin: Vector2) -> Node2D:
	var max_range: float = _weapon_attack_range[i] if i < _weapon_attack_range.size() else 0.0
	if copy_mode:
		if copy_aim_target == null or not is_instance_valid(copy_aim_target):
			return null
		if max_range > 0.0 and origin.distance_to(copy_aim_target.global_position) > max_range:
			return null
		return copy_aim_target
	var priority: Node2D = WeaponTargetPriorityScript.nearest_priority_target(get_tree(), origin, max_range)
	if priority != null:
		return priority
	if i < _weapon_target_highest_health.size() and _weapon_target_highest_health[i]:
		return _get_highest_health_enemy_from(origin, max_range)
	if i < _weapon_target_prefer_unfrozen.size() and _weapon_target_prefer_unfrozen[i]:
		return _get_nearest_unfrozen_enemy_from(origin, max_range)
	return _get_nearest_enemy_from(origin, max_range)


func _get_nearest_enemy_from(origin: Vector2, max_range: float) -> Node2D:
	var enemies: Array = EnemyQueryScript.candidates(get_tree(), origin, max_range + 1.0 if max_range > 0.0 else INF)
	if enemies.is_empty():
		return null
	var nearest: Node2D = null
	var nearest_dist: float = INF
	for e in enemies:
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		var d: float = origin.distance_to(e.global_position)
		if d < nearest_dist:
			nearest_dist = d
			nearest = e
	if nearest == null:
		return null
	if max_range > 0.0 and nearest_dist > max_range:
		return null
	return nearest


func _get_nearest_unfrozen_enemy_from(origin: Vector2, max_range: float) -> Node2D:
	var enemies: Array = EnemyQueryScript.candidates(get_tree(), origin, max_range + 1.0 if max_range > 0.0 else INF)
	if enemies.is_empty():
		return null
	var nearest: Node2D = null
	var nearest_dist: float = INF
	for e in enemies:
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if e.get("is_frozen") == true:
			continue
		var d: float = origin.distance_to(e.global_position)
		if d < nearest_dist:
			nearest_dist = d
			nearest = e
	if nearest == null:
		return _get_nearest_enemy_from(origin, max_range)
	if max_range > 0.0 and nearest_dist > max_range:
		return _get_nearest_enemy_from(origin, max_range)
	return nearest


func _get_highest_health_enemy_from(origin: Vector2, max_range: float) -> Node2D:
	var enemies: Array = EnemyQueryScript.candidates(get_tree(), origin, max_range + 1.0 if max_range > 0.0 else INF)
	if enemies.is_empty():
		return null
	return TuftufTargetingScript.pick(enemies, origin, max_range)


func snap_to_network_position(pos: Vector2) -> void:
	global_position = pos
	_target_position = pos
	_network_velocity = Vector2.ZERO
	_network_time_since_update = 0.0
	_interp_prev_pos = pos
	reset_physics_interpolation()


func predicted_velocity() -> Vector2:
	if is_dead or _network_time_since_update > 0.25:
		return Vector2.ZERO
	return _network_velocity.limit_length(get_effective_move_speed())


func update_position_and_anim_from_net(pos: Vector2, cur_anim: String) -> void:
	if _position_received and _network_time_since_update > 0.02:
		var raw_velocity: Vector2 = (pos - _target_position) / _network_time_since_update
		if raw_velocity.length() > NETWORK_MAX_EXTRAPOLATE_SPEED:
			raw_velocity = raw_velocity.normalized() * NETWORK_MAX_EXTRAPOLATE_SPEED
		_network_velocity = raw_velocity
	else:
		_network_velocity = Vector2.ZERO
	_network_time_since_update = 0.0
	_position_received = true
	_target_position = pos
	_vampir_bat_form = VampirMath.is_bat_anim(cur_anim)
	_apply_vampir_bat_scale()
	var was_golem: bool = _shaman_golem_form
	_shaman_golem_form = ShamanGolemMath.is_golem_anim(cur_anim)
	_shaman_golem_jumping = ShamanGolemMath.is_jump_anim(cur_anim)
	_shaman_golem_forming = ShamanGolemMath.is_form_anim(cur_anim) or ShamanGolemMath.is_unform_anim(cur_anim)
	_korsan_airborne = KorsanLeap.is_air_anim(cur_anim)
	_apply_shaman_golem_scale()
	ShamanGolemMath.apply_overhead_lift(self, not is_dead and ShamanGolemMath.form_lifted(cur_anim, anim.frame if anim and String(anim.animation) == cur_anim else 0), ShamanGolemMath.EVO_BIG_SCALE_MULT if has_evo("shaman_rf") else 1.0)
	if anim and anim.sprite_frames and anim.sprite_frames.has_animation(cur_anim) and not _cadi_ride_anim_driven:
		if anim.animation != cur_anim:
			MelekGlide.play(anim, cur_anim)
			if ShamanGolemMath.is_form_anim(cur_anim):
				ShamanFormFx.start(self, anim, cur_anim.trim_prefix(ShamanGolemMath.FORM), has_evo("shaman_rf"))
			elif ShamanGolemMath.is_unform_anim(cur_anim):
				ShamanFormFx.start_exit(self, anim, cur_anim.trim_prefix(ShamanGolemMath.UNFORM), has_evo("shaman_rf"))
			elif was_golem and not _shaman_golem_form and not is_dead:
				ShamanFormFx.start_exit(self, anim, "down", has_evo("shaman_rf"), true)
		if cur_anim.begins_with("walk_") or cur_anim.begins_with(CharAnim.METEOR_WALK_PREFIX):
			anim.speed_scale = clampf(_network_velocity.length() / Characters.BASE_MOVE_SPEED, 0.7, 1.25)
		elif cur_anim.begins_with(CharAnim.CHOP_PREFIX):
			anim.speed_scale = CharAnim.CHOP_SPEED
			if not anim.is_playing():
				anim.play(cur_anim)
		elif CharAnim.is_mine_anim(cur_anim):
			anim.speed_scale = CharAnim.MINE_ANIM_SPEED
			if not anim.is_playing():
				anim.play(cur_anim)
		else:
			anim.speed_scale = 1.0
		if CharAnim.is_cast_anim(cur_anim) and not anim.is_playing():
			anim.play(cur_anim)


func _update_death_status_fx() -> void:
	DeathBlood.sync(self, is_dead or is_downed)
	if _death_status_fx and is_instance_valid(_death_status_fx):
		_death_status_fx.queue_free()
		_death_status_fx = null


func _update_revive_rewind_fx() -> void:
	var ratio: float = (health / max_health) if (is_downed and max_health > 0.0) else 0.0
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
		(heart as Node2D).position.y = REMOTE_HEART_Y
		add_child(heart)
	_was_downed_for_heart_fx = is_downed or is_dead


func _apply_talon_form_scale() -> void:
	var want: float = TalonFormationMath.FORM_SCALE_MULT if _talon_form_active else 1.0
	if is_equal_approx(want, _talon_form_scale_applied):
		return
	var ratio: float = want / _talon_form_scale_applied
	_talon_form_scale_applied = want
	if anim and is_instance_valid(anim):
		anim.scale = _base_anim_scale * want * _pet_size_mult
	for i in range(_weapon_icons.size()):
		var icon: Node2D = _weapon_icons[i]
		if is_instance_valid(icon):
			icon.scale *= ratio
		if i < _weapon_base_scales.size():
			_weapon_base_scales[i] = _weapon_base_scales[i] * ratio


func _apply_shaman_golem_scale() -> void:
	if char_id != ShamanGolemMath.CHAR_ID or not (anim and is_instance_valid(anim)):
		return
	anim.scale = _base_anim_scale * (ShamanGolemMath.form_sprite_scale(has_evo("shaman_rf")) if _shaman_golem_form else 1.0) * _pet_size_mult


func _apply_vampir_bat_scale() -> void:
	if char_id != VampirMath.CHAR_ID:
		return
	if not (anim and is_instance_valid(anim)):
		return
	anim.scale = _base_anim_scale * (VampirMath.BAT_FORM_SCALE_MULT if _vampir_bat_form else 1.0) * _pet_size_mult


var _evolutions: Dictionary = {}


func has_evo(evo_id: String) -> bool:
	return _evolutions.has(evo_id)


const KORSAN_BOMB_SCENE_PATH := "res://scenes/korsan_bomb.tscn"
const KORSAN_BOMB_COPY_MAX := 12
var _korsan_airborne: bool = false
var leap_lift: float = 0.0
var pixie_hover: float = 0.0
var _pixie_air: Vector2 = Vector2.ZERO
var _korsan_bomb_copies: Dictionary = {}


func is_untouchable_now() -> bool:
	return _net_untouchable


func is_leap_untargetable() -> bool:
	return _korsan_airborne and has_evo("korsan_q3")


func _process_pixie_hover_remote(delta: float) -> void:
	if not PixieMath.is_pixie(char_id) or not is_instance_valid(anim):
		return
	_pixie_air = PixieMath.apply_hover(self, anim, cadi_base_offset, _pixie_air, cadi_ride_host_peer != 0, delta)


var _melek_air: float = 0.0


func _process_melek_glide_remote(delta: float) -> void:
	if char_id != MelekGlide.CHAR_ID or not is_instance_valid(anim):
		return
	_melek_air = MelekGlide.apply_lift(self, anim, cadi_base_offset, _melek_air, cadi_ride_host_peer != 0, delta)


func drop_melek_glide() -> void:
	_melek_air = 0.0
	if is_instance_valid(anim):
		MelekGlide.place(self, anim, cadi_base_offset, 0.0)


func _process_korsan_leap_remote() -> void:
	if ArashiMath.is_arashi(char_id) and is_instance_valid(anim):
		leap_lift = ArashiMath.apply_lift(self, anim, leap_lift)
		return
	if char_id != KORSAN_CHAR_ID or not is_instance_valid(anim):
		return
	leap_lift = KorsanLeap.apply_lift(self, anim, cadi_base_offset, leap_lift)


func korsan_bomb_event(op: String, id: int, pos: Vector2, facing_index: int = 0) -> void:
	var bomb_facing: String = KorsanFxMath.place_facing(facing_index)
	if op == "seat":
		KorsanLeap.spawn_seat(get_tree().current_scene, pos, bomb_facing)
		return
	var old: Variant = _korsan_bomb_copies.get(id)
	var bomb: Node2D = old as Node2D if is_instance_valid(old) else null
	match op:
		"add":
			if bomb != null or _korsan_bomb_copies.size() >= KORSAN_BOMB_COPY_MAX:
				return
			bomb = (load(KORSAN_BOMB_SCENE_PATH) as PackedScene).instantiate() as Node2D
			get_tree().current_scene.add_child(bomb)
			bomb.global_position = pos
			bomb.call("carry_from", self, bomb_facing)
			_korsan_bomb_copies[id] = bomb
		"lit":
			if bomb != null:
				bomb.call("show_lit")
		"gone":
			_korsan_bomb_copies.erase(id)
			if bomb != null:
				bomb.queue_free()


const KORSAN_SHIP_SCENE_PATH := "res://scenes/korsan_ghost_ship.tscn"
const KORSAN_SHIP_BLAST_PATH := "res://scenes/fx_korsan_gemi_patlama.tscn"
const KORSAN_SHIP_COPY_MAX := 6
var _korsan_ship_copies: Dictionary = {}


func korsan_ship_event(op: String, id: int, pos: Vector2, data: Dictionary) -> void:
	var old: Variant = _korsan_ship_copies.get(id)
	var ship: KorsanGhostShip = old as KorsanGhostShip if is_instance_valid(old) else null
	match op:
		"go":
			if ship != null or _korsan_ship_copies.size() >= KORSAN_SHIP_COPY_MAX:
				return
			ship = (load(KORSAN_SHIP_SCENE_PATH) as PackedScene).instantiate() as KorsanGhostShip
			ship.network_visual = true
			get_tree().current_scene.add_child(ship)
			var d: Variant = data.get("d", Vector2.RIGHT)
			ship.launch(pos, d if d is Vector2 else Vector2.RIGHT, KorsanGhostShip.BLAST_RADIUS)
			_korsan_ship_copies[id] = ship
			ship.tree_exited.connect(func() -> void: _korsan_ship_copies.erase(id))
		"boom":
			if ship != null:
				ship.finish()
			var fx: Node2D = (load(KORSAN_SHIP_BLAST_PATH) as PackedScene).instantiate() as Node2D
			fx.set_meta(&"cs_remote_copy", true)
			get_tree().current_scene.add_child(fx)
			fx.global_position = pos
			fx.call("setup", float(data.get("r", KorsanGhostShip.BLAST_RADIUS)))


const AssasinKnotScript: GDScript = preload("res://scripts/assasin_knot.gd")
const ASSASIN_KNOT_MAX_IDS := 600
const ASSASIN_KNOT_MAX_POINTS := 96
var _assasin_knot: Node2D = null


func assasin_knot_event(op: String, data: Dictionary) -> void:
	if not is_instance_valid(_assasin_knot) or op == "start":
		if is_instance_valid(_assasin_knot):
			_assasin_knot.call("cancel")
		_assasin_knot = AssasinKnotScript.spawn(self, false) if op != "end" else null
		if _assasin_knot != null and op == "start":
			_assasin_knot.call("start")
	if _assasin_knot == null:
		return
	match op:
		"loop":
			var poly := PackedVector2Array(data.get("p", PackedVector2Array()))
			var ids := PackedInt32Array(data.get("e", PackedInt32Array()))
			var rope := PackedVector2Array(data.get("r", PackedVector2Array()))
			if poly.size() > ASSASIN_KNOT_MAX_POINTS or rope.size() > ASSASIN_KNOT_MAX_POINTS or ids.size() > ASSASIN_KNOT_MAX_IDS:
				return
			_assasin_knot.call("add_remote_loop", poly, bool(data.get("a", false)), ids, rope)
		"end":
			if bool(data.get("j", false)):
				_assasin_knot.call("finish", false)
			else:
				_assasin_knot.call("cancel")


const SHAMAN_BOULDER_SCENE_PATH := "res://scenes/shaman_boulder.tscn"
const SHAMAN_BOULDER_COPY_MAX := 4
var _shaman_boulder_copies: Dictionary = {}


func shaman_boulder_event(op: String, id: int, pos: Vector2, data: Dictionary) -> void:
	var old: Variant = _shaman_boulder_copies.get(id)
	var boulder: ShamanBoulder = old as ShamanBoulder if is_instance_valid(old) else null
	if op == "add":
		if boulder != null or _shaman_boulder_copies.size() >= SHAMAN_BOULDER_COPY_MAX:
			return
		boulder = (load(SHAMAN_BOULDER_SCENE_PATH) as PackedScene).instantiate() as ShamanBoulder
		boulder.mark_as_network_visual()
		boulder.set_meta("network_spawned", true)
		boulder.set_meta(&"ally_owner", self)
		get_tree().current_scene.add_child(boulder)
		var d: Variant = data.get("d", Vector2.RIGHT)
		boulder.launch(self, pos, d if d is Vector2 else Vector2.RIGHT,
				clampf(float(data.get("l", 0.0)), 0.0, ShamanBoulder.ROLL_DISTANCE), bool(data.get("b", false)))
		_shaman_boulder_copies[id] = boulder
		boulder.died.connect(func() -> void: _shaman_boulder_copies.erase(id))
		return
	if boulder == null:
		return
	match op:
		"size":
			boulder.set_tier(int(data.get("t", 0)))
		"return":
			boulder.global_position = pos
			boulder.set_tier(int(data.get("t", 0)))
			boulder.recall()
		"gone":
			boulder.global_position = pos
			boulder.begin_out()


func _clear_shaman_boulder_copies() -> void:
	for b: Variant in _shaman_boulder_copies.values():
		if is_instance_valid(b):
			(b as Node).queue_free()
	_shaman_boulder_copies.clear()


func _exit_tree() -> void:
	_clear_korsan_bomb_copies()
	_clear_shaman_boulder_copies()
	_clear_vine_copies()


func _clear_vine_copies() -> void:
	for vine: Variant in _vine_visuals.values():
		if is_instance_valid(vine):
			vine.queue_free()
	_vine_visuals.clear()


func _clear_korsan_bomb_copies() -> void:
	for b: Variant in _korsan_bomb_copies.values():
		if is_instance_valid(b):
			(b as Node).queue_free()
	_korsan_bomb_copies.clear()


func passes_walls() -> bool:
	return not is_dead and ((_vampir_bat_form and has_evo("vampir_e2")) or (_cadi_broom and has_evo("cadi_e1")))


func get_talon_ward_radius() -> float:
	if _talon_formation == "salvo" and has_evo("talon_qf") and not is_dead:
		return maxf(TalonFormationMath.SALVO_WARD_RADIUS * absf(global_scale.x), _enchant_ward)
	return 0.0 if is_dead else _enchant_ward


var _enchant_ward: float = 0.0


var brush_state: int = 0


func set_brush_state(state: int) -> void:
	brush_state = state
	_apply_body_alpha()
	if overhead_bar != null:
		overhead_bar.set_brush_state(state)


var _pet_cover_fade: float = 1.0


func set_pet_cover_fade(f: float) -> void:
	_pet_cover_fade = clampf(f, 0.0, 1.0)
	_apply_body_alpha()


func get_pet_cover_fade() -> float:
	return _pet_cover_fade


func _apply_body_alpha() -> void:
	if anim != null:
		anim.self_modulate.a = HideBrushScript.alpha_for(brush_state) * _pet_cover_fade


func is_ghost_now() -> bool:
	return _vampir_bat_form or _elara_evasion or _hadime_q or _shaman_golem_jumping or _korsan_airborne or _item_ninja or _matthew_ball > 0 or _asa_ghost


func get_attack_interval_mult() -> float:
	return synced_attack_interval_mult


func get_base_move_speed() -> float:
	if synced_base_move_speed > 0.0:
		return synced_base_move_speed
	return Characters.BASE_MOVE_SPEED


func get_effective_move_speed() -> float:
	if synced_move_speed > 0.0:
		return synced_move_speed
	var local_p: Node = get_tree().get_first_node_in_group("player")
	if local_p and local_p.has_method("get_effective_move_speed"):
		return float(local_p.call("get_effective_move_speed"))
	return Characters.BASE_MOVE_SPEED


const EnchantGlowScript := preload("res://scripts/enchant_weapon_glow.gd")
const WeaponTierArt := preload("res://scripts/weapon_tier_art.gd")
const StaffTipFxScript := preload("res://scripts/staff_tip_fx.gd")
const AllyFxDensity := preload("res://scripts/ally_fx_density.gd")


func is_in_form() -> bool:
	return _shaman_golem_form or _shaman_golem_forming or _matthew_ball > 0 or _vampir_bat_form or _talon_form_active or _cadi_broom \
		or _hadime_q or _elara_evasion or _item_ninja


func _apply_enchant_glows(tiers: Array) -> void:
	for icon: Node2D in _weapon_icons:
		if not is_instance_valid(icon):
			continue
		var idx: int = int(str(icon.name).get_slice("_", 1))
		var t: int = int(tiers[idx]) if idx >= 0 and idx < tiers.size() else 0
		icon.set_meta("ench_tier", WeaponTierArt.clamp_tier(t))
		var cur: Node = icon.get_node_or_null("EnchantGlow")
		if t <= 0 and cur == null:
			continue
		if cur != null and int(cur.get("tier")) == t:
			continue
		EnchantGlowScript.attach(icon, t)


const KisSogukScript := preload("res://scripts/kis_soguk.gd")
var kis_cold: float = 0.0
var wade_sink_px: int = 0


func set_kis_cold(c: float) -> void:
	if c == kis_cold:
		return
	kis_cold = c
	KisSogukScript.apply_tint(self, anim, c)
	KisSogukScript.apply_bar(overhead_bar, c)


func update_extra_state_from_net(hp: float, max_hp: float, s_hp: float, s_max: float, p_zone: bool, dead: bool, weapon_keys: Array, extra: Dictionary = {}) -> void:
	_enchant_ward = float(extra.get("ench_ward", 0.0))
	_kalkan_guard_red = float(extra.get("kguard", KalkanGuard.DAMAGE_REDUCTION))
	if extra.has("evo"):
		_evolutions.clear()
		for evo_id in extra["evo"]:
			_evolutions[str(evo_id)] = true
	update_weapon_visuals(weapon_keys, extra.get("weapon_tiers", {}))
	_apply_enchant_glows(extra.get("ench_tiers", []))
	synced_move_speed = float(extra.get("move_speed", synced_move_speed))
	synced_base_move_speed = float(extra.get("base_speed", synced_base_move_speed))
	damage_bonus = float(extra.get("dmg", damage_bonus))
	synced_attack_interval_mult = float(extra.get("atk_iv", synced_attack_interval_mult))
	crit_chance_bonus = float(extra.get("cc", crit_chance_bonus))
	crit_damage_bonus = float(extra.get("cd", crit_damage_bonus))
	health = hp
	max_health = max_hp
	item_shield_hp = s_hp
	item_shield_max = s_max
	paladin_zone_active = p_zone

	var was_down: bool = is_dead or is_downed
	if dead and not is_dead:
		_play_death_animation()
		if _net_state_seen:
			EventSfx.play(get_tree(), &"ally_down")
	is_dead = dead
	_net_state_seen = true
	if overhead_bar:
		overhead_bar.visible = not is_dead and not bool(extra.get("is_downed", false))
	var col: CollisionShape2D = get_node_or_null("CollisionShape2D")
	if col:
		col.set_deferred("disabled", is_dead)
	is_downed = extra.get("is_downed", false)
	castle_respawning = is_downed and bool(extra.get("castle_respawn", false))
	if _gibbed and was_down and not dead and not is_downed:
		_gibbed = false
		PlayerGibs.restore_body(self, anim)
		if is_instance_valid(_gib_node):
			_gib_node.release()
		_gib_node = null
	_apply_hadime_net_state(extra.get("hadime", {}))
	_update_death_status_fx()
	_update_revive_rewind_fx()
	LowHpWounds.sync(self)
	is_indoors = extra.get("is_indoors", false)
	is_in_merchant_zone = extra.get("is_in_merchant_zone", false)
	var dng: int = int(extra.get("dng", 0))
	in_dungeon = str(DungeonDefsScript.DUNGEONS[dng - 1]["id"]) if dng >= 1 and dng <= DungeonDefsScript.DUNGEONS.size() else ""
	buyucu_airborne = bool(extra.get("byc_fly", false))
	is_invisible = bool(extra.get("is_invisible", false)) or buyucu_airborne
	_net_untouchable = bool(extra.get("dkz", false))
	if buyucu_airborne and anim and is_instance_valid(anim):
		BuyucuLevitateScript.ensure(self, anim, get_node_or_null("Shadow") as Node2D)
	set_kis_cold(float(extra.get("kc", 0.0)))
	wade_sink_px = int(extra.get("wsk", 0))
	_elara_evasion = extra.get("elara_evasion", false)
	_item_ninja = extra.get("ninja", false)
	_asa_ghost = bool(extra.get("asa_gh", false))
	has_savas_sevki = extra.get("has_savas_sevki", false)
	luck = float(extra.get("luck", 0.0))
	item_extra_gold_chance = float(extra.get("extra_gold", 0.0))
	exp_gain_percent = float(extra.get("exp_gain", 0.0))
	match_damage_dealt = extra.get("dmg_dealt", 0.0)
	match_damage_taken = extra.get("dmg_taken", 0.0)
	if downed_timer_label:
		downed_timer_label.set_remaining_seconds(extra.get("downed_remaining", 0.0) if is_downed else 0.0)

	if extra.has("modulate"):
		modulate = Color(extra["modulate"])
	elif extra.get("is_invisible", false):
		modulate = Color(1.0, 1.0, 1.0, 0.35)
	else:
		modulate = Color.WHITE

	if extra.get("is_shielded", false) or paladin_zone_active:
		_ensure_barrier_visual()
	else:
		_remove_barrier_visual()

	_elara_double = bool(extra.get("elara_double", false))
	_elara_focus = bool(extra.get("elara_focus", false))
	if _elara_evasion or _elara_focus or _elara_double:
		ElaraFx.ensure_driver(self)
	_apply_matthew_net_state(extra.get("mt", null))
	_apply_cadi_net_state(extra.get("cadi", null), int(extra.get("cride", 0)))
	_apply_pembe_net_state(extra.get("pembe", null))
	_apply_demirci_net_state(extra.get("dmc", null))
	_apply_arashi_net_state(int(extra.get("ark", 0)))


	if extra.get("talon_giant", false):
		if not _talon_giant_active:
			_talon_giant_active = true
			if anim and is_instance_valid(anim):
				anim.scale = _base_anim_scale * 2.0 * _pet_size_mult
	elif _talon_giant_active:
		_talon_giant_active = false
		if anim and is_instance_valid(anim):
			anim.scale = _base_anim_scale * _pet_size_mult

	var new_talon_formation: String = extra.get("talon_formation", "")
	if new_talon_formation != "" and _talon_formation != new_talon_formation:
		_talon_salvo_angle = 0.0
	if new_talon_formation == "" and _talon_formation != "":
		_restore_formation_icons()
	_talon_formation = new_talon_formation
	_talon_form_active = bool(extra.get("talon_form", false))
	_talon_copies = int(extra.get("talon_cp", 0))
	_apply_talon_form_scale()
	_apply_pet_size(float(extra.get("psz", 1.0)))
	_oakley_bond_on = bool(extra.get("oakley_bond", false))
	if _oakley_bond_on and not is_instance_valid(_oakley_bond_fx):
		_oakley_bond_fx = OakleyLeafBarrierScene.instantiate()
		add_child(_oakley_bond_fx)

	if overhead_bar:
		overhead_bar.set_health(health, max_health)
		overhead_bar.set_shield(item_shield_hp, item_shield_max)

	if shield_visual:
		shield_visual.set_shield_type(extra.get("shield_type", ""))
	if mana_fx:
		mana_fx.set_shield_type(str(extra.get("shield_type", "")))
		mana_fx.set_suppressed(is_dead)
	_apply_mana_shield_state(bool(extra.get("mana_shield_on", mana_shield_on)))
	if shield_visual:
		_synced_bubble_visible = not is_dead and extra.get("shield_bubble_visible", item_shield_hp > 0.0 or paladin_zone_active)
		_apply_bubble_visibility()
	_refresh_barrier_link_visual(extra.get("barrier_link_active", false))
	paladin_guard_active = bool(extra.get("paladin_guard", false)) and not is_dead
	_refresh_paladin_guard_visual(paladin_guard_active)
	_kalkan_bagi_partner_peer_id = int(extra.get("kalkan_bagi_partner_peer_id", 0))
	_refresh_kalkan_bagi_link_visual(_kalkan_bagi_partner_peer_id > 0)


var _gibbed: bool = false
var _gib_node: PlayerGibs = null


func apply_gib(anim_name: StringName, frame: int, seed_v: int, dir: Vector2) -> void:
	if _gibbed or not is_instance_valid(anim) or not is_inside_tree():
		return
	var gib := PlayerGibs.spawn(anim, anim_name, frame, seed_v, dir, PlayerGibs.opts_of(char_id), PlayerGibs.world_parent(self))
	if gib == null:
		return
	gib.hold_for(self)
	_gib_node = gib
	_gibbed = true
	PlayerGibs.hide_body(self, anim)


func _play_death_animation() -> void:
	if not (anim and anim.sprite_frames):
		return
	var anim_name: String = CharAnim.pick(anim.sprite_frames, ["death_" + CharAnim.dir_of(String(anim.animation)), "death", "hurt"])
	if anim_name != "" and anim.animation != StringName(anim_name):
		anim.play(anim_name)


func _apply_matthew_net_state(st: Variant) -> void:
	if not (st is Array) or (st as Array).size() < 3:
		return
	var arr: Array = st
	_matthew_has_mt = true
	var ball: int = int(arr[0])
	if ball != _matthew_ball:
		_set_matthew_ball(ball)
	_matthew_empowered = int(arr[1]) != 0
	_matthew_glow_step = int(arr[2])
	var ult: int = int(arr[3]) if arr.size() >= 4 else -1
	_matthew_ult = ult
	MatthewLightning.apply_glow(anim, float(_matthew_glow_step) / 10.0, float(ult) / 10.0 if ult >= 0 else -1.0)


func _set_matthew_ball(ball: int) -> void:
	_matthew_ball = ball
	if is_instance_valid(_matthew_ball_fx):
		_matthew_ball_fx.queue_free()
	_matthew_ball_fx = null
	if anim and is_instance_valid(anim):
		anim.visible = ball == 0 and not _gibbed
	if ball <= 0:
		return
	var scene: PackedScene = load("res://scenes/fx_matthew_ball.tscn") as PackedScene
	if scene == null:
		return
	_matthew_ball_fx = scene.instantiate() as Node2D
	_matthew_ball_fx.set("big", ball >= 2)
	_matthew_ball_fx.set("hot", _matthew_ult >= 0)
	add_child(_matthew_ball_fx)


func _process_matthew_remote(delta: float) -> void:
	if not _matthew_has_mt:
		return
	if is_dead and _matthew_ball > 0:
		_set_matthew_ball(0)
	if not is_instance_valid(_matthew_trail):
		_matthew_trail = Node2D.new()
		_matthew_trail.set_script(MatthewTrailScript)
		add_child(_matthew_trail)
		_matthew_trail_prev = global_position
	var step_speed: float = global_position.distance_to(_matthew_trail_prev) / maxf(delta, 0.0001)
	_matthew_trail_prev = global_position
	if step_speed > MatthewLightning.MOVING_SPEED:
		_matthew_move_grace = 0.15
	else:
		_matthew_move_grace = maxf(0.0, _matthew_move_grace - delta)
	if cadi_ride_host_peer != 0:
		_matthew_move_grace = 0.0
	var moving: bool = _matthew_move_grace > 0.0 and not is_dead and not is_downed
	_matthew_trail.set("level", 0 if not moving else (2 if _matthew_empowered else 1))
	_matthew_trail.set("intensity", 1.0 if _matthew_empowered else 0.5)
	_sync_matthew_ult_sparks()
	if is_instance_valid(_matthew_ball_fx):
		_matthew_ball_fx.set("hot", _matthew_ult >= 0)


func _sync_matthew_ult_sparks() -> void:
	var on: bool = _matthew_ult >= 0 and not is_dead
	if not on and not is_instance_valid(_matthew_ult_sparks):
		return
	if not is_instance_valid(_matthew_ult_sparks):
		_matthew_ult_sparks = Node2D.new()
		_matthew_ult_sparks.set_script(MatthewUltSparksScript)
		add_child(_matthew_ult_sparks)
	_matthew_ult_sparks.set("active", on)
	if on:
		_matthew_ult_sparks.set("power", float(_matthew_ult) / 10.0)


var _barrier_visual: Node2D = null

func _ensure_barrier_visual() -> void:
	if _barrier_visual and is_instance_valid(_barrier_visual):
		return
	_barrier_visual = Node2D.new()
	_barrier_visual.set_script(load("res://scripts/fx_paladin_barrier.gd"))
	add_child(_barrier_visual)

func _remove_barrier_visual() -> void:
	if _barrier_visual and is_instance_valid(_barrier_visual):
		_barrier_visual.queue_free()
		_barrier_visual = null


var _barrier_link_fx: Node2D = null
const FxSovalyeGuardScene: PackedScene = preload("res://scenes/fx_sovalye_guard.tscn")
var _paladin_guard_fx: Node = null


func _refresh_paladin_guard_visual(active: bool) -> void:
	if active:
		if _paladin_guard_fx == null or not is_instance_valid(_paladin_guard_fx):
			_paladin_guard_fx = FxSovalyeGuardScene.instantiate()
			add_child(_paladin_guard_fx)
	elif _paladin_guard_fx != null and is_instance_valid(_paladin_guard_fx):
		_paladin_guard_fx.queue_free()
		_paladin_guard_fx = null

func _refresh_barrier_link_visual(active: bool) -> void:
	if active:
		if not _barrier_link_fx or not is_instance_valid(_barrier_link_fx):
			_barrier_link_fx = Node2D.new()
			_barrier_link_fx.set_script(load("res://scripts/fx_paladin_barrier_link.gd"))
			add_child(_barrier_link_fx)
	elif _barrier_link_fx and is_instance_valid(_barrier_link_fx):
		_barrier_link_fx.call("dismiss")
		_barrier_link_fx = null


var _kalkan_bagi_partner_peer_id: int = 0
var _kalkan_bagi_link_fx: Node2D = null

func _refresh_kalkan_bagi_link_visual(active: bool) -> void:
	if active:
		if not _kalkan_bagi_link_fx or not is_instance_valid(_kalkan_bagi_link_fx):
			_kalkan_bagi_link_fx = Node2D.new()
			_kalkan_bagi_link_fx.set_script(load("res://scripts/fx_kalkan_bagi_link.gd"))
			add_child(_kalkan_bagi_link_fx)
			_kalkan_bagi_link_fx.call("setup", self)
	elif _kalkan_bagi_link_fx and is_instance_valid(_kalkan_bagi_link_fx):
		_kalkan_bagi_link_fx.queue_free()
		_kalkan_bagi_link_fx = null


func _spawn_burst_vfx(radius: float, col: Color) -> void:
	var burst: Node2D = load("res://scenes/fx_skill_burst.tscn").instantiate() as Node2D
	add_child(burst)
	if burst.has_method("setup"):
		burst.setup(radius, col)

func _spawn_ring_vfx(radius: float, col: Color) -> void:
	var ring: Node2D = load("res://scenes/fx_skill_ring.tscn").instantiate() as Node2D
	add_child(ring)
	if ring.has_method("setup"):
		ring.setup(radius, col)

var _beam_fx: Node2D = null
const RainbowBeamScene: PackedScene = preload("res://scenes/fx_rainbow_beam.tscn")
const WeaponTipScript := preload("res://scripts/weapon_tip.gd")
var _rbeam_fx: Node2D = null
var _rbeam_last_net_msec: int = 0


func _start_rbeam_vfx(end_pos: Vector2, extra: Dictionary) -> void:
	_stop_rbeam_vfx()
	_rbeam_fx = RainbowBeamScene.instantiate() as Node2D
	add_child(_rbeam_fx)
	_rbeam_last_net_msec = Time.get_ticks_msec()
	_rbeam_fx.setup_network(end_pos, extra)
	_attach_rbeam_origin()


func _rainbow_icon() -> Sprite2D:
	return _staff_icon("gokkusagi")


func _staff_icon(key: String) -> Sprite2D:
	for slot in range(_weapon_keys.size()):
		if str(_weapon_keys[slot]) != key:
			continue
		var info: Array = get_weapon_icon_info(slot)
		if not info.is_empty() and info[0] is Sprite2D and is_instance_valid(info[0]):
			return info[0] as Sprite2D
	return null


func _attach_rbeam_origin() -> void:
	_attach_beam_origin(_rbeam_fx, "gokkusagi")


func _attach_beam_origin(fx: Node2D, key: String) -> void:
	_attach_beam_to_icon(fx, _staff_icon(key))


func _attach_beam_to_icon(fx: Node2D, icon: Sprite2D) -> void:
	if fx == null or not is_instance_valid(fx) or not fx.has_method("set_net_origin"):
		return
	if icon == null:
		return
	var marker: Node2D = icon.get_node_or_null("BeamMuzzle") as Node2D
	if marker == null:
		marker = Node2D.new()
		marker.name = "BeamMuzzle"
		icon.add_child(marker)
	var idx: int = _weapon_icons.find(icon)
	var fwd: float = float(_weapon_forward_angle_deg[idx]) if idx >= 0 and idx < _weapon_forward_angle_deg.size() else 0.0
	marker.position = WeaponTipScript.tip_in_icon(icon, fwd)
	fx.set_net_origin(marker)


func _update_rbeam_vfx(end_pos: Vector2, extra: Dictionary) -> void:
	_rbeam_last_net_msec = Time.get_ticks_msec()
	if _rbeam_fx and is_instance_valid(_rbeam_fx):
		_rbeam_fx.update_target(end_pos, Vector2(extra.get("from_pos", Vector2.ZERO)), extra)


func _rbeam_hit(extra: Dictionary) -> void:
	if _rbeam_fx and is_instance_valid(_rbeam_fx):
		_rbeam_fx.play_tick(extra.get("ps", []) as Array)


func _stop_rbeam_vfx(soft: bool = false) -> void:
	if _rbeam_fx and is_instance_valid(_rbeam_fx):
		if soft and _rbeam_fx.has_method("release"):
			_rbeam_fx.release()
		else:
			_rbeam_fx.queue_free()
	_rbeam_fx = null


const BEAM_NET_TIMEOUT_MSEC := 500
var _beam_last_net_msec: int = 0

func _start_beam_vfx(_beam_type: String, target_pos: Vector2, extra_data: Dictionary) -> void:
	if _beam_fx and is_instance_valid(_beam_fx):
		_beam_fx.queue_free()
		_beam_fx = null
	var beam_scene: PackedScene = load("res://scenes/fx_lightning_beam.tscn") as PackedScene
	if beam_scene:
		_beam_fx = beam_scene.instantiate() as Node2D
		add_child(_beam_fx)
		_beam_last_net_msec = Time.get_ticks_msec()
		if _beam_fx.has_method("setup_network"):
			_beam_fx.setup_network(target_pos, extra_data)
			_attach_beam_origin(_beam_fx, "lightning_staff")
		if _beam_fx.has_method("play_strike_sfx"):
			_beam_fx.play_strike_sfx(target_pos, get_instance_id())


func _beam_hit_sfx(pos: Vector2, data: Dictionary) -> void:
	LightningBeamFxScript.play_hit_at(get_tree(), pos, data, LightningBeamFxScript.AudioBusesScript.remote_weapon_db(), true)
	if _beam_fx and is_instance_valid(_beam_fx) and _beam_fx.has_method("duck"):
		_beam_fx.duck()

var _beam_tremor_on: bool = false


var _mirror_beams: Dictionary = {}


func _mirror_beam_vfx(kind: String, pos: Vector2, data: Dictionary) -> void:
	var id: int = int(data.get("mc", 0))
	if kind == "beam_hit":
		_beam_hit_sfx(pos, data)
		return
	if kind.ends_with("_stop"):
		_stop_mirror_beam(id, kind == "rbeam_stop")
		return
	if kind.ends_with("_start"):
		_stop_mirror_beam(id)
		var scene: PackedScene = RainbowBeamScene if kind == "rbeam_start" else load("res://scenes/fx_lightning_beam.tscn") as PackedScene
		var made: Node2D = scene.instantiate() as Node2D
		add_child(made)
		made.setup_network(pos, data)
		var info: Array = get_weapon_icon_info(int(data.get("ws", -1)))
		if not info.is_empty():
			_attach_beam_to_icon(made, info[0] as Sprite2D)
		if kind == "beam_start" and made.has_method("play_strike_sfx"):
			made.play_strike_sfx(pos, get_instance_id())
		_mirror_beams[id] = {"fx": made, "msec": Time.get_ticks_msec()}
		return
	if not _mirror_beams.has(id):
		return
	var rec: Dictionary = _mirror_beams[id]
	if not is_instance_valid(rec["fx"]):
		_mirror_beams.erase(id)
		return
	var beam: Node2D = rec["fx"]
	rec["msec"] = Time.get_ticks_msec()
	match kind:
		"beam_update":
			beam.update_target(pos, Vector2(data.get("from_pos", Vector2.ZERO)))
		"rbeam_update":
			beam.update_target(pos, Vector2(data.get("from_pos", Vector2.ZERO)), data)
		"rbeam_hit":
			beam.play_tick(data.get("ps", []) as Array)


func _stop_mirror_beam(id: int, soft: bool = false) -> void:
	if not _mirror_beams.has(id):
		return
	var fx: Variant = _mirror_beams[id]["fx"]
	_mirror_beams.erase(id)
	if not is_instance_valid(fx):
		return
	if soft and fx.has_method("release"):
		fx.release()
	else:
		fx.queue_free()


func _expire_mirror_beams(all: bool = false) -> void:
	for id in _mirror_beams.keys():
		if all or Time.get_ticks_msec() - int(_mirror_beams[id]["msec"]) > BEAM_NET_TIMEOUT_MSEC:
			_stop_mirror_beam(id)


var _elara_double: bool = false


func _update_beam_tremor() -> void:
	var beam_on: bool = _beam_fx != null and is_instance_valid(_beam_fx) and not is_dead
	var all_on: bool = _elara_double and not is_dead
	var active: bool = beam_on or all_on
	if not active and not _beam_tremor_on:
		return
	_beam_tremor_on = active
	if _talon_formation != "" or _vampir_pull > 0.0:
		return
	for slot in range(_weapon_keys.size()):
		var slot_on: bool = (all_on and not WeaponCatalogScript.MELEE_KEYS.has(str(_weapon_keys[slot]))) or (beam_on and str(_weapon_keys[slot]) == "lightning_staff")
		if not slot_on and not all_on and str(_weapon_keys[slot]) != "lightning_staff":
			continue
		var info: Array = get_weapon_icon_info(slot)
		if info.is_empty():
			continue
		var icon: Node2D = info[0] as Node2D
		var idx: int = _weapon_icons.find(icon)
		if idx < 0 or idx >= WEAPON_ICON_SLOTS.size():
			continue
		if is_dead or is_downed:
			continue
		if idx < _weapon_fire_tweens.size() and _weapon_fire_tweens[idx] is Tween and (_weapon_fire_tweens[idx] as Tween).is_valid():
			continue
		var base_pos: Vector2 = WEAPON_ICON_SLOTS[idx]
		icon.position = base_pos + (WeaponJuice.tremor_offset(Time.get_ticks_msec() / 1000.0 + float(slot) * 0.37) if slot_on else Vector2.ZERO)


func _stop_beam_vfx() -> void:
	if _beam_fx and is_instance_valid(_beam_fx):
		_beam_fx.queue_free()
		_beam_fx = null

func _update_beam_vfx(target_pos: Vector2, origin_pos: Vector2 = Vector2.ZERO) -> void:
	_beam_last_net_msec = Time.get_ticks_msec()
	if _beam_fx and is_instance_valid(_beam_fx) and _beam_fx.has_method("update_target"):
		_beam_fx.update_target(target_pos, origin_pos)


var _pet_visuals: Dictionary = {}

func _spawn_pet_visual(pet_scene_path: String, instance_id: String = "") -> void:
	if instance_id.is_empty():
		instance_id = "_default"
	_despawn_pet_visual(instance_id)
	if pet_scene_path.is_empty() or not ResourceLoader.exists(pet_scene_path):
		return
	var pet_scene: PackedScene = load(pet_scene_path) as PackedScene
	if not pet_scene:
		return
	var pet_visual: Node2D = pet_scene.instantiate() as Node2D
	get_tree().current_scene.add_child(pet_visual)
	pet_visual.global_position = global_position
	pet_visual.set_meta("network_spawned", true)
	pet_visual.set_meta(&"ally_owner", self)
	if pet_visual is Area2D:
		pet_visual.set_deferred("monitoring", false)
	if pet_visual is TotemBase:
		pet_visual.setup_from_player(self)
	if pet_visual.has_method("mark_as_network_visual"):
		pet_visual.mark_as_network_visual()
	if pet_visual.has_method("apply_necro_evos"):
		pet_visual.apply_necro_evos(self)
	if pet_visual.has_method("setup_from_remote"):
		pet_visual.setup_from_remote(self, instance_id)
	_pet_visuals[instance_id] = pet_visual
	pet_visual.tree_exiting.connect(func() -> void:
		if _pet_visuals.get(instance_id) == pet_visual:
			_pet_visuals.erase(instance_id)
	)


const NecroFxScript := preload("res://scripts/necro_fx.gd")
var _necro_command_fx: Node2D = null
var _necro_raise_fx: Node2D = null


func necro_order_visual(data: Dictionary) -> void:
	var step: String = str(data.get("s", ""))
	var dir: Vector2 = data.get("d", Vector2.RIGHT)
	var ids: Array = data.get("ids", [])
	var ends: Array = data.get("to", [])
	var units: Array = []
	var tos: Array = []
	for i in ids.size():
		var v: Variant = _pet_visuals.get(str(ids[i]))
		if not is_instance_valid(v) or not v.has_method("begin_hold"):
			continue
		if step == "charge" and i >= ends.size():
			continue
		units.append(v)
		if step == "charge":
			tos.append(Vector2(ends[i]))
	if step == "raise":
		_necro_raise_visuals(ids, ends, data.get("c", []))
		if bool(data.get("h", false)):
			if is_instance_valid(_necro_raise_fx):
				_necro_raise_fx.queue_free()
			_necro_raise_fx = NecroFxScript.begin_raise(get_tree(), self)
	elif step == "hold":
		_necro_command_fx = NecroFxScript.begin_command(get_tree(), self, units, dir)
	elif step == "charge" or step == "barrage":
		NecroFxScript.release_command(_necro_command_fx, "warrior" if step == "charge" else "archer", units, dir, tos)


func _necro_raise_visuals(ids: Array, spots: Array, codes: Array) -> void:
	for i in mini(ids.size(), mini(spots.size(), codes.size())):
		var v: Variant = _pet_visuals.get(str(ids[i]))
		if is_instance_valid(v) and v.has_method("begin_hold"):
			v.update_network_pet_state(Vector2(spots[i]), false, int(codes[i]))


func get_newest_golem_visual() -> Node2D:
	var best: Node2D = null
	for key in _pet_visuals.keys():
		var v: Variant = _pet_visuals[key]
		if is_instance_valid(v) and v.has_method("apply_size_evo"):
			best = v
	return best


func _despawn_pet_visual(instance_id: String = "") -> void:
	if instance_id.is_empty():
		for key in _pet_visuals.keys():
			var p = _pet_visuals[key]
			if is_instance_valid(p):
				p.queue_free()
		_pet_visuals.clear()
		return
	if _pet_visuals.has(instance_id):
		var p = _pet_visuals[instance_id]
		if is_instance_valid(p):
			if p.has_method("begin_out"):
				p.begin_out()
			else:
				p.queue_free()
		_pet_visuals.erase(instance_id)


func _update_pet_visual_state(instance_id: String, pos: Vector2, is_attacking: bool, health_ratio: float = -1.0, shield_ratio: float = -1.0, sprite_row: int = -1, teleport: bool = false) -> void:
	if not _pet_visuals.has(instance_id):
		return
	var p = _pet_visuals[instance_id]
	if not is_instance_valid(p):
		return
	if health_ratio >= 0.0 and p.has_method("update_network_golem_state"):
		p.update_network_golem_state(pos, is_attacking, health_ratio, shield_ratio, sprite_row)
	elif p.has_method("update_network_pet_state"):
		var argc: int = p.get_method_argument_count("update_network_pet_state")
		if argc >= 4:
			p.update_network_pet_state(pos, is_attacking, sprite_row, teleport)
		elif argc == 3:
			p.update_network_pet_state(pos, is_attacking, sprite_row)
		else:
			p.update_network_pet_state(pos, is_attacking)


var _vine_visuals: Dictionary = {}

func _spawn_vine_visual(instance_id: String, from_pos: Vector2, toward: Vector2, delay: float) -> void:
	_despawn_vine_visual(instance_id)
	var vine := Node2D.new()
	vine.set_script(preload("res://scripts/oakley_vine.gd"))
	vine.call("mark_as_network_visual")
	vine.call("set_start", from_pos, toward, delay)
	vine.set_meta(&"limbo_peer", peer_id)
	get_tree().current_scene.add_child(vine)
	_vine_visuals[instance_id] = vine
	vine.tree_exiting.connect(func() -> void:
		if _vine_visuals.get(instance_id) == vine:
			_vine_visuals.erase(instance_id)
	)


func _despawn_vine_visual(instance_id: String) -> void:
	if not _vine_visuals.has(instance_id):
		return
	var v = _vine_visuals[instance_id]
	if is_instance_valid(v):
		if v.has_method("despawn"):
			v.despawn()
		else:
			v.queue_free()
	_vine_visuals.erase(instance_id)


func _update_vine_visual_state(instance_id: String, pos: Vector2) -> void:
	if not _vine_visuals.has(instance_id):
		return
	var v = _vine_visuals[instance_id]
	if not is_instance_valid(v) or not v.has_method("update_network_vine_state"):
		return
	v.update_network_vine_state(pos)


func _refresh_remote_weapon_shadows() -> void:
	for i in range(_weapon_icons.size()):
		if is_instance_valid(_weapon_icons[i]):
			_refresh_remote_weapon_shadow(i)


func _refresh_remote_weapon_shadow(i: int) -> void:
	if i >= _weapon_shadows.size() or not is_instance_valid(_weapon_shadows[i]):
		return
	if stand_mode or not WeaponFollowMath.WEAPON_SHADOWS:
		_weapon_shadows[i].visible = false
		return
	var gap: float = WeaponOrbitMath.hover_shadow_gap(_weapon_icons[i].position.y)
	_weapon_shadows[i].position = _weapon_icons[i].position + Vector2(0, gap)


func _set_weapon_icon_visible(slot_index: int, is_visible: bool) -> void:
	if slot_index < 0 or slot_index >= _weapon_icons.size():
		return
	var icon: Node2D = _weapon_icons[slot_index]
	if is_instance_valid(icon):
		icon.set_meta(SpiritHandScript.META_THROWN, not is_visible)
		icon.visible = is_visible
	if slot_index < _weapon_shadows.size():
		var shadow: Node2D = _weapon_shadows[slot_index]
		if is_instance_valid(shadow):
			shadow.visible = is_visible and WeaponFollowMath.WEAPON_SHADOWS


func _start_weapon_reload(slot_index: int, dur: float, shells: int = -1) -> void:
	if slot_index < 0 or slot_index >= _weapon_icons.size():
		return
	var icon: Node2D = _weapon_icons[slot_index]
	if not is_instance_valid(icon):
		return
	if dur <= 0.0:
		var cur: Variant = icon.get_meta(GunReloadFx.META) if icon.has_meta(GunReloadFx.META) else null
		if cur is Node and is_instance_valid(cur):
			(cur as Node).call("abort")
		return
	var wkey: String = str(_weapon_keys[slot_index]) if slot_index < _weapon_keys.size() else ""
	if not GunMagMath.has_mag(wkey) or _talon_formation != "" or _vampir_pull > 0.0 or _dome_rim_owns_icons():
		return
	var base_pos: Vector2 = WEAPON_ICON_SLOTS[slot_index] if slot_index < WEAPON_ICON_SLOTS.size() else icon.position
	var base_scale: Vector2 = _weapon_base_scales[slot_index] if slot_index < _weapon_base_scales.size() else icon.scale
	var fwd: float = float(_weapon_forward_angle_deg[slot_index]) if slot_index < _weapon_forward_angle_deg.size() else 0.0
	var kill := func() -> void:
		if slot_index < _weapon_fire_tweens.size() and _weapon_fire_tweens[slot_index] is Tween and (_weapon_fire_tweens[slot_index] as Tween).is_valid():
			(_weapon_fire_tweens[slot_index] as Tween).kill()
		if is_instance_valid(icon) and icon.has_meta("punch_tween"):
			var pt: Variant = icon.get_meta("punch_tween")
			if pt is Tween and (pt as Tween).is_valid():
				(pt as Tween).kill()
	GunReloadFx.begin(self, icon, wkey, dur, self, {"base_pos": base_pos, "base_scale": base_scale, "forward_deg": fwd,
		"external": false, "kill_tweens": kill, "shells": shells})


var _formation_kick: Array = []
const FORMATION_KICK_MAX := 6.0
const FORMATION_KICK_TIME := 0.12
const DOME_RIM_BLEND_TIME := 0.45


func _formation_kick_offset(i: int) -> Vector2:
	return _formation_kick[i] if i < _formation_kick.size() else Vector2.ZERO


func dome_rim_blocked() -> bool:
	return is_dead or is_downed or _vampir_pull > 0.0


func is_talon_salvo() -> bool:
	return _talon_formation == "salvo" and not is_dead


func _kick_formation_icon(slot_index: int, fire_dir: Vector2, recoil_dist: float) -> void:
	if is_talon_salvo():
		return
	while _formation_kick.size() <= slot_index:
		_formation_kick.append(Vector2.ZERO)
	var start: Vector2 = -fire_dir.normalized() * minf(recoil_dist, FORMATION_KICK_MAX) if fire_dir.length() > 0.001 else Vector2.ZERO
	if slot_index < _weapon_fire_tweens.size() and _weapon_fire_tweens[slot_index] and (_weapon_fire_tweens[slot_index] as Tween).is_valid():
		(_weapon_fire_tweens[slot_index] as Tween).kill()
	var tw := create_tween()
	tw.tween_method(func(v: Vector2) -> void:
		if slot_index < _formation_kick.size():
			_formation_kick[slot_index] = v
	, start, Vector2.ZERO, FORMATION_KICK_TIME)
	if slot_index < _weapon_fire_tweens.size():
		_weapon_fire_tweens[slot_index] = tw


func _animate_weapon_recoil(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= _weapon_icons.size():
		return
	var icon: Node2D = _weapon_icons[slot_index]
	if not is_instance_valid(icon):
		return
	var recoil_dist: float = _weapon_recoil_distance[slot_index] if slot_index < _weapon_recoil_distance.size() else 10.0
	if _talon_formation != "" or _vampir_pull > 0.0 or _dome_rim_owns_icons():
		_kick_formation_icon(slot_index, Vector2.UP, recoil_dist)
		return
	if slot_index < _weapon_keys.size() and WeaponJuice.has_ranged_recoil(str(_weapon_keys[slot_index])):
		return
	var base_pos: Vector2 = WEAPON_ICON_SLOTS[slot_index] if slot_index < WEAPON_ICON_SLOTS.size() else icon.position
	var tw := create_tween()
	tw.tween_property(icon, "position", base_pos + Vector2(0, recoil_dist), 0.04)
	tw.tween_property(icon, "position", base_pos, 0.08).set_delay(0.02)


func _animate_weapon_fire_full(data: Dictionary) -> void:
	var slot_index: int = int(data.get("slot_index", 0))
	if slot_index < 0 or slot_index >= _weapon_icons.size():
		return
	var icon: Node2D = _weapon_icons[slot_index]
	if not is_instance_valid(icon):
		return
	var base_pos: Vector2 = WEAPON_ICON_SLOTS[slot_index] if slot_index < WEAPON_ICON_SLOTS.size() else icon.position
	var is_melee: bool = _weapon_melee[slot_index] if slot_index < _weapon_melee.size() else bool(data.get("is_melee", false))
	var dir := Vector2(float(data.get("direction_x", 0.0)), float(data.get("direction_y", -1.0)))
	if dir.is_zero_approx():
		dir = Vector2.UP
	else:
		dir = dir.normalized()
	var formation_owns_position: bool = _talon_formation != "" or _vampir_pull > 0.0 or _dome_rim_owns_icons()
	var is_crit: bool = bool(data.get("crit", false))
	var wkey: String = str(_weapon_keys[slot_index]) if slot_index < _weapon_keys.size() else ""
	var base_scale_all: Vector2 = _weapon_base_scales[slot_index] if slot_index < _weapon_base_scales.size() else icon.scale

	if is_melee and formation_owns_position:
		pass
	elif is_melee and slot_index < _weapon_is_sword.size() and _weapon_is_sword[slot_index] and data.has("sword_side"):
		var s_target := Vector2(float(data.get("target_pos_x", 0.0)), float(data.get("target_pos_y", 0.0)))
		var s_forward: float = deg_to_rad(_weapon_forward_angle_deg[slot_index] if slot_index < _weapon_forward_angle_deg.size() else 0.0)
		var s_rest_rot: float = deg_to_rad(_weapon_rest_rotation_deg[slot_index] if slot_index < _weapon_rest_rotation_deg.size() else 0.0)
		if slot_index < _weapon_fire_tweens.size() and _weapon_fire_tweens[slot_index] and (_weapon_fire_tweens[slot_index] as Tween).is_valid():
			(_weapon_fire_tweens[slot_index] as Tween).kill()
		var s_tw: Tween
		var s_hold: float = float(data.get("chain_hold", 0.0))
		if wkey == "katana":
			var k_plan: Dictionary = KatanaSwing.make_plan(dir, s_target, float(data.get("sword_side", 1.0)),
				float(data.get("sword_size", 1.0)), scale.x, is_crit)
			s_tw = KatanaSwing.play(self, icon, k_plan, s_forward, base_pos, s_rest_rot,
				float(data.get("sword_speed", 1.0)), get_tree().current_scene, s_hold, true)
		elif is_crit:
			var stab: Dictionary = SwordSwingMath.make_stab_plan(dir, s_target, float(data.get("sword_size", 1.0)), scale.x)
			s_tw = SwordSwingMath.play_stab(self, icon, stab, s_forward, base_pos, s_rest_rot, float(data.get("sword_speed", 1.0)), s_hold)
		else:
			var s_plan: Dictionary = SwordSwingMath.make_plan(dir, s_target, float(data.get("sword_side", 1.0)),
				float(data.get("sword_size", 1.0)), scale.x)
			s_tw = SwordSwingMath.play(self, icon, s_plan, s_forward, base_pos, s_rest_rot,
				float(data.get("sword_speed", 1.0)), get_tree().current_scene, s_hold)
		if slot_index < _weapon_fire_tweens.size():
			_weapon_fire_tweens[slot_index] = s_tw
	elif is_melee and wkey == "dagger" and data.has("dagger_speed"):
		var d_target := Vector2(float(data.get("target_pos_x", 0.0)), float(data.get("target_pos_y", 0.0)))
		var d_forward: float = deg_to_rad(_weapon_forward_angle_deg[slot_index] if slot_index < _weapon_forward_angle_deg.size() else 0.0)
		var d_rest_rot: float = deg_to_rad(_weapon_rest_rotation_deg[slot_index] if slot_index < _weapon_rest_rotation_deg.size() else 0.0)
		if slot_index < _weapon_fire_tweens.size() and _weapon_fire_tweens[slot_index] and (_weapon_fire_tweens[slot_index] as Tween).is_valid():
			(_weapon_fire_tweens[slot_index] as Tween).kill()
		var d_plan: Dictionary = DaggerStabMath.make_plan(dir, d_target, float(data.get("dagger_size", 1.0)), scale.x)
		var d_tw: Tween = DaggerStabMath.play(self, icon, d_plan, d_forward, base_pos, d_rest_rot, base_scale_all,
			float(data.get("dagger_speed", 1.0)), is_crit, get_tree().current_scene, float(data.get("chain_hold", 0.0)))
		if slot_index < _weapon_fire_tweens.size():
			_weapon_fire_tweens[slot_index] = d_tw
	elif is_melee and wkey == "topuz" and data.has("topuz_speed"):
		var t_target := Vector2(float(data.get("target_pos_x", 0.0)), float(data.get("target_pos_y", 0.0)))
		var t_forward: float = deg_to_rad(_weapon_forward_angle_deg[slot_index] if slot_index < _weapon_forward_angle_deg.size() else 0.0)
		var t_rest_rot: float = deg_to_rad(_weapon_rest_rotation_deg[slot_index] if slot_index < _weapon_rest_rotation_deg.size() else 0.0)
		if slot_index < _weapon_fire_tweens.size() and _weapon_fire_tweens[slot_index] and (_weapon_fire_tweens[slot_index] as Tween).is_valid():
			(_weapon_fire_tweens[slot_index] as Tween).kill()
		var t_plan: Dictionary = TopuzSlamMath.make_plan(dir, t_target, float(data.get("topuz_size", 1.0)), scale.x)
		var t_tw: Tween = TopuzSlamMath.play(self, icon, t_plan, t_forward, base_pos, t_rest_rot, base_scale_all,
			float(data.get("topuz_speed", 1.0)), is_crit, get_tree().current_scene, float(data.get("chain_hold", 0.0)))
		if slot_index < _weapon_fire_tweens.size():
			_weapon_fire_tweens[slot_index] = t_tw
	elif is_melee and wkey == "pence" and data.has("pence_speed"):
		var p_target := Vector2(float(data.get("target_pos_x", 0.0)), float(data.get("target_pos_y", 0.0)))
		var p_forward: float = deg_to_rad(_weapon_forward_angle_deg[slot_index] if slot_index < _weapon_forward_angle_deg.size() else 0.0)
		var p_rest_rot: float = deg_to_rad(_weapon_rest_rotation_deg[slot_index] if slot_index < _weapon_rest_rotation_deg.size() else 0.0)
		if slot_index < _weapon_fire_tweens.size() and _weapon_fire_tweens[slot_index] and (_weapon_fire_tweens[slot_index] as Tween).is_valid():
			(_weapon_fire_tweens[slot_index] as Tween).kill()
		var p_plan: Dictionary = TirpanReapMath.make_plan(dir, p_target, float(data.get("pence_size", 1.0)), scale.x)
		var p_tw: Tween = TirpanReapMath.play(self, icon, p_plan, p_forward, base_pos, p_rest_rot, base_scale_all,
			float(data.get("pence_speed", 1.0)), is_crit, get_tree().current_scene, float(data.get("chain_hold", 0.0)))
		if slot_index < _weapon_icon_flipped.size():
			_weapon_icon_flipped[slot_index] = float(p_plan["side"]) < 0.0
		if slot_index < _weapon_fire_tweens.size():
			_weapon_fire_tweens[slot_index] = p_tw
	elif is_melee and wkey == "mizrak" and data.has("mizrak_speed"):
		var m_target := Vector2(float(data.get("target_pos_x", 0.0)), float(data.get("target_pos_y", 0.0)))
		var m_forward: float = deg_to_rad(_weapon_forward_angle_deg[slot_index] if slot_index < _weapon_forward_angle_deg.size() else 0.0)
		var m_rest_rot: float = deg_to_rad(_weapon_rest_rotation_deg[slot_index] if slot_index < _weapon_rest_rotation_deg.size() else 0.0)
		if slot_index < _weapon_fire_tweens.size() and _weapon_fire_tweens[slot_index] and (_weapon_fire_tweens[slot_index] as Tween).is_valid():
			(_weapon_fire_tweens[slot_index] as Tween).kill()
		var m_speed: float = float(data.get("mizrak_speed", 1.0))
		var m_throw: Dictionary = {}
		if data.has("mizrak_travel"):
			m_throw = {"speed": float(data.get("mizrak_fly", MizrakThrustMath.CIRIT_SPEED))}
		var m_plan: Dictionary = MizrakThrustMath.make_plan(dir, m_target, float(data.get("mizrak_size", 1.0)), scale.x, m_throw)
		var m_scene: Node = get_tree().current_scene
		var m_release: Callable = Callable()
		if bool(m_plan["throw"]):
			m_plan["travel"] = float(data.get("mizrak_travel", 0.0))
			m_release = func() -> void:
				MizrakThrustMath.schedule_hit_stars(self, m_plan, MizrakThrustMath.throw_victims(get_tree(), m_plan), 0.0, m_scene, 1.0)
		else:
			get_tree().create_timer(MizrakThrustMath.contact_delay(m_speed), false).timeout.connect(func() -> void:
				if is_inside_tree():
					MizrakThrustMath.schedule_hit_stars(self, m_plan, MizrakThrustMath.line_victims(get_tree(), m_plan), 0.0, m_scene, m_speed))
		var m_tw: Tween = MizrakThrustMath.play(self, icon, EnemyAim.lifted_plan(m_plan, float(data.get("aim_lift", 0.0))), m_forward, base_pos, m_rest_rot, base_scale_all, m_speed, is_crit,
			m_scene, m_release, float(data.get("chain_hold", 0.0)))
		if slot_index < _weapon_fire_tweens.size():
			_weapon_fire_tweens[slot_index] = m_tw
	elif is_melee and wkey == "mincika":
		_play_mincika(icon, dir, data)
	elif is_melee and wkey == "kalkan" and data.has("kalkan_speed"):
		var k_target := Vector2(float(data.get("target_pos_x", 0.0)), float(data.get("target_pos_y", 0.0)))
		if slot_index < _weapon_fire_tweens.size() and _weapon_fire_tweens[slot_index] and (_weapon_fire_tweens[slot_index] as Tween).is_valid():
			(_weapon_fire_tweens[slot_index] as Tween).kill()
		var k_speed: float = float(data.get("kalkan_speed", 1.0))
		var k_plan: Dictionary = KalkanBashMath.make_plan(dir, k_target, float(data.get("kalkan_size", 1.0)), scale.x,
			bool(data.get("kalkan_wall", false)), global_position)
		var k_scene: Node = get_tree().current_scene
		get_tree().create_timer(KalkanBashMath.contact_delay(k_speed), false).timeout.connect(func() -> void:
			if is_inside_tree():
				k_plan["owner"] = global_position
				KalkanBashMath.spawn_rings(k_scene, KalkanBashMath.victims(get_tree(), k_plan), k_plan))
		if _kalkan_recoil_tween and _kalkan_recoil_tween.is_valid():
			_kalkan_recoil_tween.kill()
		_kalkan_release_msec = Time.get_ticks_msec() + int(KalkanBashMath.settle_delay(k_speed) * 1000.0)
		var k_tw: Tween = KalkanBashMath.play(self, icon, EnemyAim.lifted_plan(k_plan, float(data.get("aim_lift", 0.0))), int(data.get("kalkan_tier", icon.get_meta("tier_art", 1))), base_pos,
			base_scale_all, k_speed, is_crit, k_scene, float(data.get("chain_hold", 0.0)))
		if slot_index < _weapon_fire_tweens.size():
			_weapon_fire_tweens[slot_index] = k_tw
	elif is_melee:
		var target_pos := Vector2(float(data.get("target_pos_x", 0.0)), float(data.get("target_pos_y", 0.0)))
		var reps: int = _weapon_hit_segments[slot_index] if slot_index < _weapon_hit_segments.size() else 3
		var forward: float = deg_to_rad(_weapon_forward_angle_deg[slot_index] if slot_index < _weapon_forward_angle_deg.size() else 0.0)
		var rest_rot: float = deg_to_rad(_weapon_rest_rotation_deg[slot_index] if slot_index < _weapon_rest_rotation_deg.size() else 0.0)
		var slash_offset: float = _weapon_slash_fx_offset[slot_index] if slot_index < _weapon_slash_fx_offset.size() else 18.0
		var slash_above: float = _weapon_slash_fx_above_offset[slot_index] if slot_index < _weapon_slash_fx_above_offset.size() else 0.0
		var hold_duration: float = float(data.get("hold_duration", 0.0))

		var dist: float = global_position.distance_to(target_pos)
		var strike_center: Vector2 = base_pos + dir * max(0.0, dist - slash_offset) + Vector2(0.0, -slash_above)
		if is_crit and WeaponCritAnim.is_melee_kind(wkey):
			if slot_index < _weapon_fire_tweens.size() and _weapon_fire_tweens[slot_index] and (_weapon_fire_tweens[slot_index] as Tween).is_valid():
				(_weapon_fire_tweens[slot_index] as Tween).kill()
			var c_tw: Tween = WeaponCritAnim.play_melee(self, icon, wkey, dir, base_pos, strike_center, forward, rest_rot,
				base_scale_all, hold_duration)
			if slot_index < _weapon_fire_tweens.size():
				_weapon_fire_tweens[slot_index] = c_tw
			return
		var perp := Vector2(-dir.y, dir.x)
		var points: Array[Vector2] = []
		for i in range(reps):
			var side: float = 1.0 if i % 2 == 0 else -1.0
			points.append(strike_center + perp * 24.0 * side)

		var tw := create_tween()
		var prev_p: Vector2 = base_pos
		for i in range(points.size()):
			var p: Vector2 = points[i]
			var seg_dir: Vector2 = p - prev_p
			var seg_rot: float = (seg_dir.angle() - forward) if seg_dir.length() > 1.0 else (dir.angle() - forward)
			var dur: float = 0.12 if i == 0 else 0.09
			tw.tween_property(icon, "position", p, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(icon, "rotation", seg_rot, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			prev_p = p

		if hold_duration > 0.0:
			tw.tween_interval(hold_duration)

		tw.tween_property(icon, "position", base_pos, 0.26).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.parallel().tween_property(icon, "rotation", rest_rot, 0.26).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		if GunMagMath.has_mag(wkey) and AllyFxDensity.casing_allowed(self):
			GunReloadFx.on_shot(icon, wkey, dir, self)
		var recoil_dist: float = _weapon_recoil_distance[slot_index] if slot_index < _weapon_recoil_distance.size() else 8.0
		var kick: Vector2 = -dir * recoil_dist
		var base_scale: Vector2 = _weapon_base_scales[slot_index] if slot_index < _weapon_base_scales.size() else icon.scale

		if icon is AnimatedSprite2D and icon.sprite_frames and icon.sprite_frames.has_animation("draw"):
			var held_arrow: Node2D = icon.get_node_or_null("HeldArrow") as Node2D
			if held_arrow:
				held_arrow.visible = false
			icon.stop()
			icon.frame = 0

			var bow: WeakRef = weakref(icon)
			var arrow: WeakRef = weakref(held_arrow)
			get_tree().create_timer(0.1).timeout.connect(func():
				var live_bow: AnimatedSprite2D = bow.get_ref() as AnimatedSprite2D
				if live_bow == null:
					return
				var live_arrow: Node2D = (arrow.get_ref() if arrow != null else null) as Node2D
				if live_arrow != null:
					live_arrow.visible = true
					live_arrow.position.x = 0.0
				live_bow.play("draw")
			)

		if formation_owns_position:
			_kick_formation_icon(slot_index, dir, recoil_dist)
			return
		if slot_index < _weapon_fire_tweens.size() and _weapon_fire_tweens[slot_index] and (_weapon_fire_tweens[slot_index] as Tween).is_valid():
			(_weapon_fire_tweens[slot_index] as Tween).kill()

		if is_crit and WeaponCritAnim.kind_of(wkey) != "":
			var old_crit_punch: Variant = icon.get_meta("punch_tween") if icon.has_meta("punch_tween") else null
			if old_crit_punch is Tween and (old_crit_punch as Tween).is_valid():
				(old_crit_punch as Tween).kill()
			var r_tw: Tween = WeaponCritAnim.play_ranged(self, icon, wkey, dir, base_pos, base_scale, recoil_dist)
			if slot_index < _weapon_fire_tweens.size():
				_weapon_fire_tweens[slot_index] = r_tw
			return

		if WeaponJuice.has_ranged_recoil(wkey):
			var old_rr_punch: Variant = icon.get_meta("punch_tween") if icon.has_meta("punch_tween") else null
			if old_rr_punch is Tween and (old_rr_punch as Tween).is_valid():
				(old_rr_punch as Tween).kill()
			var rr_tw: Tween = WeaponJuice.ranged_recoil(self, icon, wkey, dir, base_pos, base_scale, recoil_dist)
			if slot_index < _weapon_fire_tweens.size():
				_weapon_fire_tweens[slot_index] = rr_tw
			return

		var tw := create_tween()
		if slot_index < _weapon_fire_tweens.size():
			_weapon_fire_tweens[slot_index] = tw
		tw.tween_property(icon, "position", base_pos + kick, 0.04)
		tw.tween_property(icon, "position", base_pos, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		var old_punch: Variant = icon.get_meta("punch_tween") if icon.has_meta("punch_tween") else null
		if old_punch is Tween and (old_punch as Tween).is_valid():
			(old_punch as Tween).kill()
		var punch: Tween = WeaponJuice.fire_punch(self, icon, base_scale)
		icon.set_meta("punch_tween", punch)


func _animate_weapon_fire(slot_index: int, fire_direction: Vector2, is_melee: bool, atk_range: float) -> void:
	_animate_weapon_fire_full({
		"slot_index": slot_index,
		"direction_x": fire_direction.x,
		"direction_y": fire_direction.y,
		"is_melee": is_melee,
		"attack_range": atk_range,
	})


func heal(amount: float) -> void:
	if is_dead or is_downed or amount <= 0.0:
		return
	health = min(max_health, health + amount)
	if overhead_bar:
		overhead_bar.set_health(health, max_health)


func heal_shield(amount: float) -> void:
	if is_dead or is_downed or amount <= 0.0 or item_shield_max <= 0.0:
		return
	item_shield_hp = min(item_shield_max, item_shield_hp + amount)
	if overhead_bar:
		overhead_bar.set_shield(item_shield_hp, item_shield_max)


var _shield_display_accum: float = 0.0

func show_support_number(amount: float, is_shield: bool) -> void:
	if is_dead or is_downed or amount <= 0.0:
		return
	if is_shield:
		if item_shield_max <= 0.0 or item_shield_hp >= item_shield_max:
			return
		_shield_display_accum += amount
		if _shield_display_accum >= 1.0:
			var shown_shield: int = int(_shield_display_accum)
			_shield_display_accum -= shown_shield
			_spawn_floating_text("%d" % shown_shield, Color(0.4, 0.7, 1.0), true, -61.0)
		return
	if health >= max_health:
		return
	_heal_display_accum += amount
	if _heal_display_accum >= 1.0:
		var shown: int = int(_heal_display_accum)
		_heal_display_accum -= shown
		_spawn_floating_text("%d" % shown, Color(0.4, 0.9, 0.45), true)


func _spawn_floating_text(text: String, color: Color, is_heal: bool = false, y_offset: float = -45.0) -> void:
	var scene: PackedScene = load("res://scenes/floating_text.tscn")
	if scene:
		var ft = scene.instantiate()
		get_tree().current_scene.add_child(ft)
		var off := Vector2(randf_range(-15, 15), y_offset)
		ft.follow_target = self
		ft.follow_offset = off
		ft.global_position = global_position + off
		if ft.has_method("setup"):
			ft.setup(text, color, is_heal)


func add_xp(amount: float) -> void:
	if NetworkManager.is_host:
		NetworkManager.host_collect_xp(amount * (1.0 + GameManager.effective_exp_gain(exp_gain_percent)), peer_id)


func collect_gold(amount: int) -> void:
	if NetworkManager.net_active(self) and peer_id > 0:
		NetworkManager.grant_personal_gold.rpc_id(peer_id, amount)


func take_special_damage(amount: float, source: Node2D, kind: String) -> void:
	if is_dead or peer_id <= 0:
		return
	var enemy_net_id: int = 0
	if source and is_instance_valid(source):
		enemy_net_id = int(source.get_meta("network_enemy_id", 0))
	NetworkManager.forward_special_damage_to_peer.rpc_id(peer_id, amount * Enemy.damage_mult_of(source), enemy_net_id, kind)


func take_damage(amount: float, source: Node2D = null) -> void:
	if is_dead or peer_id <= 0:
		return
	var enemy_net_id: int = 0
	if source and is_instance_valid(source):
		enemy_net_id = int(source.get_meta("network_enemy_id", 0))
	NetworkManager.forward_damage_to_peer.rpc_id(peer_id, amount * Enemy.damage_mult_of(source), enemy_net_id, false)


func take_paladin_barrier_damage(amount: float, attacker: Node2D = null) -> void:
	if is_dead or peer_id <= 0:
		return
	var enemy_net_id: int = 0
	if attacker and is_instance_valid(attacker):
		enemy_net_id = int(attacker.get_meta("network_enemy_id", 0))
	NetworkManager.forward_damage_to_peer.rpc_id(peer_id, amount * Enemy.damage_mult_of(attacker), enemy_net_id, true)


var _pembe_state: Array = [false, false, 0.0, false]
var _pembe_armor_net: Vector2 = Vector2.ZERO


func _apply_pembe_net_state(st: Variant) -> void:
	if not PembeMath.is_pembe(char_id):
		return
	if st is Array and (st as Array).size() >= 3:
		_pembe_state = [int(st[0]) != 0, int(st[1]) != 0, float(st[2]), (st as Array).size() > 3 and int(st[3]) != 0]
	else:
		_pembe_state = [false, false, 0.0, false]
	var armor := Vector2.ZERO
	if st is Array and (st as Array).size() >= 6:
		armor = Vector2(float(st[4]), float(st[5]))
	if armor != _pembe_armor_net:
		_pembe_armor_net = armor
		if overhead_bar:
			overhead_bar.set_armor(armor.x)
	PembeFxScript.ensure_driver(self)
	PembeArmorFxScript.ensure(self)


func pembe_armor_values() -> Vector2:
	return Vector2.ZERO if is_dead else _pembe_armor_net


func pembe_weapon_glow() -> bool:
	return PembeMath.is_pembe(char_id) and not is_dead and bool(_pembe_state[0]) and has_evo("pembe_qf")


var _dmc_state: Array = [false, false, false, 0.0]


func _apply_demirci_net_state(st: Variant) -> void:
	if not DemirciMath.is_demirci(char_id):
		return
	if st is Array and (st as Array).size() >= 4:
		_dmc_state = [int(st[0]) != 0, int(st[1]) == 1, int(st[2]) != 0, float(st[3])]
		_dmc_bull_net(int(st[1]), float(st[4]) if (st as Array).size() > 4 else 0.0)
	else:
		_dmc_state = [false, false, false, 0.0]
		_dmc_bull_net(0, 0.0)
	DemirciFxScript.ensure(self)


func demirci_fx_state() -> Array:
	return [false, false, false, 0.0] if is_dead else _dmc_state


var _ark_r_on: bool = false


func _apply_arashi_net_state(phase: int) -> void:
	if not ArashiMath.is_arashi(char_id):
		return
	var on: bool = phase & ArashiMath.NET_R_ON != 0 and not is_dead
	if on == _ark_r_on:
		return
	_ark_r_on = on
	var t: Node2D = ArashiTornado.of(self)
	t.set("remote", true)
	if on:
		t.set("wide", phase & ArashiMath.NET_R_WIDE != 0)
		t.set("pull", phase & ArashiMath.NET_R_PULL != 0)
	t.call("begin" if on else "finish")


var _dmc_bull_phase: int = 0
var _dmc_bull_angle: float = 0.0
var _dmc_bull_prev: Vector2 = Vector2.ZERO


func _dmc_bull_net(phase: int, a: float) -> void:
	_dmc_bull_angle = a
	var was: int = _dmc_bull_phase
	_dmc_bull_phase = phase
	if phase == was:
		return
	var pile: Node2D = BuldozerPile.of(self)
	if phase == 1:
		_dmc_bull_prev = global_position
		pile.set("capacity", DemirciMath.bull_capacity(has_evo("demirci_e1")))
		pile.set("sling", has_evo("demirci_e3"))
		pile.call("begin", a)
	elif phase >= 2 and was == 1:
		pile.set("angle", a)
		pile.call("slam", phase == 3)
	elif phase == 0 and was == 1:
		pile.call("release")


func _dmc_bull_tick(delta: float) -> void:
	if _dmc_bull_phase != 1:
		return
	var pile: Node2D = BuldozerPile.of(self)
	if is_dead:
		_dmc_bull_phase = 0
		pile.call("release")
		return
	pile.set("angle", lerp_angle(float(pile.get("angle")), _dmc_bull_angle, 1.0 - exp(-20.0 * delta)))
	pile.set("vel", (global_position - _dmc_bull_prev) / maxf(0.0001, delta))
	_dmc_bull_prev = global_position


func pembe_fx_state() -> Array:
	if is_dead:
		return [false, false, 0.0, false]
	return _pembe_state


var cadi_ride_host_peer: int = 0
var cadi_base_offset: Vector2 = Vector2.ZERO
var _cadi_q: bool = false
var _cadi_broom: bool = false
var _cadi_broom_time: float = 0.0
var _cadi_ride_time: float = 0.0
var _cadi_potion_on: bool = false
var _cadi_broom_visual_on: bool = false
var _cadi_lift_applied: bool = false
var _cadi_ride_anim_driven: bool = false


func is_cadi_broom_active() -> bool:
	return _cadi_broom and not is_dead


func cadi_broom_time() -> float:
	return _cadi_broom_time


func cadi_peer() -> int:
	return peer_id


func _apply_cadi_net_state(st: Variant, ride_host: int) -> void:
	cadi_ride_host_peer = ride_host
	if not CadiMath.is_cadi(char_id) or not (st is Array) or (st as Array).size() < 2:
		_cadi_q = false
		_cadi_broom = false
		return
	_cadi_q = int(st[0]) != 0
	var broom: bool = int(st[1]) != 0
	if broom and not _cadi_broom:
		_cadi_broom_time = 0.0
	_cadi_broom = broom


func _process_cadi_remote(delta: float) -> void:
	if _cadi_broom:
		_cadi_broom_time += delta
	_cadi_ride_time = _cadi_ride_time + delta if cadi_ride_host_peer != 0 else 0.0
	var riding: bool = (_cadi_broom or cadi_ride_host_peer != 0) and not is_dead
	_cadi_ride_anim_driven = false
	if cadi_ride_host_peer != 0 and not is_dead and anim and is_instance_valid(anim) and anim.sprite_frames:
		var ride_host: Node = CadiMath.player_node(get_tree(), cadi_ride_host_peer)
		if CadiMath.can_ride(ride_host):
			var ride_face: String = CadiMath.facing_of(ride_host)
			var ride_clip: String = CharAnim.pick(anim.sprite_frames, [CadiMath.RIDE_ANIM_PREFIX + ride_face, "idle_" + ride_face])
			if ride_clip != "":
				_cadi_ride_anim_driven = true
				if anim.animation != ride_clip:
					anim.play(ride_clip)
				anim.speed_scale = 1.0
	if anim and is_instance_valid(anim):
		if riding:
			var t: float = _cadi_broom_time
			if not _cadi_broom:
				var host: Node = CadiMath.player_node(get_tree(), cadi_ride_host_peer)
				t = float(host.call("cadi_broom_time")) if host != null and host.has_method("cadi_broom_time") else _cadi_ride_time
			anim.offset = cadi_base_offset + Vector2(0, -CadiMath.rider_lift(t))
			_cadi_lift_applied = true
		elif _cadi_lift_applied:
			anim.offset = cadi_base_offset
			_cadi_lift_applied = false
	if not CadiMath.is_cadi(char_id):
		return
	var q_on: bool = _cadi_q and not is_dead
	if _cadi_potion_on != q_on:
		_cadi_potion_on = q_on
		CadiMath.set_potion_visual(self, q_on)
	var broom_on: bool = _cadi_broom and not is_dead
	if _cadi_broom_visual_on != broom_on:
		_cadi_broom_visual_on = broom_on
		CadiMath.set_broom_visual(self, broom_on)


func _cadi_snap_to_seat() -> void:
	var host: Node2D = CadiMath.player_node(get_tree(), cadi_ride_host_peer)
	if not CadiMath.can_ride(host) or global_position.distance_to(host.global_position) > CadiMath.RIDE_BREAK_DIST:
		return
	global_position = host.global_position + CadiMath.seat_offset(CadiMath.seat_index(get_tree(), cadi_ride_host_peer, peer_id), CadiMath.facing_of(host))


func _apply_hadime_net_state(st: Dictionary) -> void:
	if not HadimeMath.is_hadime(char_id):
		return
	var was_ghost: bool = hadime_ghost_active
	var was_q: bool = _hadime_q
	_hadime_q = bool(st.get("q", false))
	_hadime_nm = bool(st.get("nm", false))
	hadime_ghost_active = bool(st.get("gh", false))
	if _hadime_q and not was_q:
		_hadime_q_time = 0.0
	if hadime_ghost_active and not was_ghost:
		_hadime_corpse_pos = Vector2(st.get("cp", global_position))
		_hadime_corpse_clip = str(st.get("cc", ""))
		if anim and is_instance_valid(anim):
			anim.scale = _base_anim_scale
			anim.offset = _hadime_base_offset
		var corpse: Node2D = HadimeMath.spawn_corpse(self, anim, _hadime_corpse_clip, _hadime_corpse_pos)
		for fx in [_death_status_fx, _revive_rewind_fx]:
			if fx != null and is_instance_valid(fx):
				fx.reparent(corpse, false)
		collision_layer = 0
		_hadime_set_weapons_visible(false)
	elif was_ghost and not hadime_ghost_active:
		global_position = _hadime_corpse_pos
		_target_position = _hadime_corpse_pos
		_network_velocity = Vector2.ZERO
		reset_physics_interpolation()
		HadimeMath.remove_corpse(self)
		collision_layer = _base_collision_layer
		_hadime_set_weapons_visible(true)
		if is_dead and anim and anim.sprite_frames and anim.sprite_frames.has_animation(_hadime_corpse_clip):
			anim.play(_hadime_corpse_clip)
			anim.frame = anim.sprite_frames.get_frame_count(_hadime_corpse_clip) - 1
			anim.pause()


var _paladin_lev_on: bool = false
var _paladin_lev_t: float = 0.0


func _process_paladin_levitate_remote(delta: float) -> void:
	if not (anim and is_instance_valid(anim)):
		return
	if PaladinDome.is_anim(String(anim.animation)) and not is_dead:
		if not _paladin_lev_on:
			_paladin_lev_on = true
			_paladin_lev_t = 0.0
		_paladin_lev_t += delta
		anim.offset = cadi_base_offset + PaladinDome.levitate_offset(_paladin_lev_t)
	elif _paladin_lev_on:
		_paladin_lev_on = false
		anim.offset = cadi_base_offset


func _process_hadime_remote(delta: float) -> void:
	if not HadimeMath.is_hadime(char_id) or not (anim and is_instance_valid(anim)):
		return
	if _hadime_q:
		_hadime_q_time += delta
	var lift: float = HadimeMath.channel_lift(_hadime_q_time) if _hadime_q and not HadimeMath.is_ritual_anim(String(anim.animation)) else 0.0
	anim.offset = _hadime_base_offset + Vector2(0, -lift)
	anim.scale = _base_anim_scale * (HadimeMath.R_SCALE_MULT if _hadime_nm else 1.0)
	HadimeMath.apply_form(anim, _hadime_nm, hadime_ghost_active)
	if _hadime_aura_on != _hadime_nm:
		_hadime_aura_on = _hadime_nm
		HadimeMath.set_nightmare_aura(self, _hadime_aura_on)
	if _hadime_levitate_on != _hadime_q:
		_hadime_levitate_on = _hadime_q
		HadimeMath.set_levitate_fx(self, _hadime_levitate_on)
	var sh: Node2D = get_node_or_null("Shadow") as Node2D
	if sh:
		sh.modulate.a = HadimeMath.GHOST_ALPHA if hadime_ghost_active else 1.0


func _hadime_set_weapons_visible(v: bool) -> void:
	for icon in _weapon_icons:
		if is_instance_valid(icon):
			icon.visible = v
	for sh in _weapon_shadows:
		if is_instance_valid(sh):
			sh.visible = v and WeaponFollowMath.WEAPON_SHADOWS


func is_hadime_ghost() -> bool:
	return hadime_ghost_active


func _death_fx_parent() -> Node:
	if hadime_ghost_active:
		var corpse: Node2D = HadimeMath.get_corpse(self)
		if corpse != null:
			return corpse
	return self
