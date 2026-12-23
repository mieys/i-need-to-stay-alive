extends RefCounted


const EnemyTime := preload("res://scripts/enemy_time.gd")
const PaladinDome := preload("res://scripts/paladin_dome.gd")
const GroundSlotScript := preload("res://scripts/ground_slot.gd")
const FxScript := preload("res://scripts/fx_enemy_ability.gd")
const MinotaurChargeScript := preload("res://scripts/minotaur_charge.gd")
const PumpkinBossScript := preload("res://scripts/pumpkin_boss.gd")
const WendigoBossScript := preload("res://scripts/wendigo_boss.gd")
const BansheeBossScript := preload("res://scripts/banshee_boss.gd")
const DemonBossScript := preload("res://scripts/demon_boss.gd")
const PumpkinMinionsScript := preload("res://scripts/pumpkin_minions.gd")
const GoncaBossScript := preload("res://scripts/gonca_boss.gd")
const GoncaFilizScript := preload("res://scripts/gonca_filiz.gd")
const MedusaBossScript := preload("res://scripts/medusa_boss.gd")
const KardesBossScript := preload("res://scripts/kardes_boss.gd")
const VisionFogScript := preload("res://scripts/vision_fog.gd")
const GHOST_FRAMES := preload("res://assets/fx/enemy_abilities/ghost_frames.tres")
const VAMPIRE_FRAMES := preload("res://assets/fx/enemy_abilities/vampire_frames.tres")

const GHOST_INVIS_MIN := 3.0
const GHOST_INVIS_MAX := 4.0
const GHOST_COOLDOWN_MIN := 6.0
const GHOST_COOLDOWN_MAX := 7.0
const GHOST_TRIGGER_CHANCE_PER_SEC := 0.45
const GHOST_ACTIVE_RANGE := 700.0
const GHOST_REVEAL_ATTACK_DELAY := 0.35

const VAMPIRE_COOLDOWN := 15.0
const VAMPIRE_DELAY_MIN := 1.0
const VAMPIRE_DELAY_MAX := 6.0
const VAMPIRE_BLINK_DISTANCE := 46.0
const DOME_BLINK_MARGIN := 30.0
const DOME_BLOCKED_FX_KINDS := ["thorns", "acid", "wendigo_vine", "wendigo_rock", "pumpkin_blast"]
const VAMPIRE_VISION_CHECK_INTERVAL := 0.25

const LASER_COOLDOWN_MIN := 6.0
const LASER_COOLDOWN_MAX := 9.0
const LASER_TRIGGER_RANGE := 380.0
const LASER_LENGTH := 440.0
const LASER_WARN_TIME := 0.9
const LASER_FIRE_TIME := 0.3
const LASER_DAMAGE_MULT := 1.0

const FIREBALL_COOLDOWN_MIN := 5.0
const FIREBALL_COOLDOWN_MAX := 8.0
const FIREBALL_RANGE := 420.0
const FIREBALL_SPEED := 230.0
const FIREBALL_DAMAGE_MULT := 1.0
const EMBER := {"cd_min": 6.0, "cd_max": 9.0, "range": 380.0, "min": 50.0, "flight": 0.8, "radius": 40.0, "mult": 1.1, "lock": 0.45}
const ORBS := {"cd_min": 7.0, "cd_max": 10.0, "range": FIREBALL_RANGE, "windup": 0.9, "count": 3, "gap": 0.2, "mult": 0.55}

const THORNS_COOLDOWN := 10.0
const THORNS_COOLDOWN_RANDOM_EXTRA := 3.0
const THORNS_RANGE := 420.0
const THORNS_WARN_TIME := 1.0
const THORNS_RADIUS := 42.0

const ACID_DURATION := 2.5
const ACID_ALPHA := 0.5
const ACID_DAMAGE_MULT := 0.5

const BONE_COOLDOWN_MIN := 5.0
const BONE_COOLDOWN_MAX := 8.0
const BONE_EARLY_CD_MULT := 1.3
const BONE_RANGE := 300.0
const BONE_MIN_RANGE := 70.0
const BONE_SPEED := 190.0
const BONE_DAMAGE_MULT := 0.6
const BONE_LOCK := 0.3
const ZOMBIE_LUNGE := {"cd_min": 8.0, "cd_max": 11.0, "range_min": 70.0, "range_max": 260.0, "windup": 0.5, "force": 400.0, "thrust": 0.16, "alert": true}
const SLIME_HOP := {"cd_min": 3.5, "cd_max": 6.0, "range_min": 40.0, "range_max": 220.0, "windup": 0.28, "force": 400.0, "thrust": 0.06, "alert": false}
const NO_ABILITY_IDS := ["slime1", "iskelet1", "goblin1", "gnoll1", "kertenkele1", "rat1", "mantar2"]

const GOBLIN_LUNGE := {"cd_min": 6.0, "cd_max": 9.0, "range_min": 60.0, "range_max": 200.0, "windup": 0.4, "force": 400.0, "thrust": 0.12, "alert": true}
const GNOLL_POUNCE := {"cd_min": 7.0, "cd_max": 10.0, "range_min": 80.0, "range_max": 300.0, "windup": 0.45, "force": 400.0, "thrust": 0.22, "alert": true}
const SPEAR := {"cd_min": 5.5, "cd_max": 8.5, "range": 340.0, "min": 80.0, "speed": 270.0, "mult": 0.8, "lock": 0.35}
const SPIT := {"cd_min": 6.0, "cd_max": 9.0, "range": 300.0, "min": 60.0, "speed": 210.0, "mult": 0.5, "lock": 0.4, "acid": 0.35}
const HOWL_COOLDOWN_MIN := 12.0
const HOWL_COOLDOWN_MAX := 16.0
const HOWL_RANGE := 320.0
const HOWL_RADIUS := 280.0
const HOWL_LOCK := 0.6
const SCYTHE := {"cd_min": 7.0, "cd_max": 10.0, "trigger": 95.0, "warn": 0.6, "radius": 80.0, "mult": 1.4}
const FIRE_NOVA := {"cd_min": 6.0, "cd_max": 9.0, "trigger": 85.0, "warn": 0.7, "radius": 68.0, "mult": 1.2}
const BOMB_TRIGGER := 54.0
const BOMB_FUSE := 0.8
const BOMB_RADIUS := 66.0
const BOMB_MULT := 2.5
const BOMB_CLIP_LEAD := 0.26
const CRYSTAL := {"cd_min": 6.0, "cd_max": 9.0, "range": 240.0, "windup": 0.35, "count": 6, "speed": 200.0, "mult": 0.6}
const BITKI := {"cd_min": 2.9, "cd_max": 3.6, "first_min": 0.5, "first_max": 2.5, "trigger": 70.0, "warn": 0.6, "fire": 0.36, "rec": 2.5,
	"range": 96.0, "half_deg": 26.0, "mult": 1.0, "hit_frame": 4.0, "clip_lead": 0.4, "mouth_push": 4.5}
const BITKI_MOUTH := {
	1: [Vector2(32, 31), Vector2(32, 26), Vector2(25, 25), Vector2(38, 25)],
	2: [Vector2(32, 33), Vector2(31, 27), Vector2(27, 29), Vector2(36, 29)],
	3: [Vector2(31, 30), Vector2(32, 26), Vector2(27, 30), Vector2(36, 30)],
}
const BITKI_FEET_ART := 47.0
const BITKI_CELL := 64.0
const BITKI_DEFAULT_SCALE := 1.40625 * 0.8075
const BITKI_DEFAULT_OFFSET := Vector2(0.0, -7.2)


const ORK_CHARGE_GLOBAL_GAP_MS := 4000
const ORK_CHARGE_RETRY_MIN := 1.5
const ORK_CHARGE_RETRY_MAX := 3.5
static var _ork_charge_last_ms: int = -100000
const ORK_CHARGE := {"cd_min": 20.0, "cd_max": 28.0, "range_min": 70.0, "range_max": 210.0, "windup": 0.6, "force": 400.0, "over": 36.0,
	"t_min": 0.16, "t_max": 0.42, "mult": 1.3, "width": 26.0}
const CHARGE_CRUISE := 390.0
const CHARGE_COAST := 57.0
const WAR_CRY := {"cd_min": 13.0, "cd_max": 17.0, "first_min": 2.0, "first_max": 5.0, "range": 320.0, "radius": 240.0, "windup": 0.55,
	"dur": 4.0, "mult": 1.35, "cap": 40, "ring_speed": 520.0}
const GOLEM_SLAM := {"cd_min": 7.0, "cd_max": 10.0, "trigger": 92.0, "warn": 0.85, "radius": 78.0, "mult": 1.25, "slow": 0.35, "slow_t": 1.4}
const BOULDER := {"cd_min": 8.0, "cd_max": 11.0, "range": 360.0, "min": 110.0, "windup": 0.45, "flight": 0.95, "radius": 44.0, "mult": 1.3, "lock": 0.75}
const SPORE_SHOT := {"cd_min": 6.0, "cd_max": 9.0, "range": 300.0, "min": 60.0, "speed": 150.0, "mult": 0.6, "lock": 0.4}
const SPORE_BURST := {"warn": 0.5, "radius": 46.0, "mult": 0.5, "cap": 6}
const SPROUT := {"cd_min": 14.0, "cd_max": 18.0, "first_min": 2.0, "first_max": 4.0, "range": 380.0, "count": 3, "max_alive": 6, "warn": 0.9,
	"ring_min": 30.0, "ring_max": 46.0, "id": "mantar2", "reward": 0.3}
const PACK_SPRINT := {"cd_min": 8.0, "cd_max": 12.0, "range": 320.0, "near": 110.0, "min_pack": 3, "windup": 0.32, "dur": 1.3, "mult": 1.7, "cap": 10}
const BURST_ON_DEATH_IDS := ["mantar2"]
const GROUND_FX_KINDS := ["acid", "charge_lane", "creature_nova", "kardes_zone", "bitki_spit", "creature_charge", "creature_slam",
	"creature_boulder", "creature_spores", "creature_sprout", "creature_warcry", "siege_mark", "siege_lane"]
const SPORE_BURST_GROUP := &"spore_bursts"

const TARGET_BODY_RADIUS := 12.0
const ENTRY_DELAY_MIN := 0.3
const ENTRY_DELAY_MAX := 3.5

var e: Node2D = null
var family: String = ""
var _cd: float = 0.0
var _timer: float = 0.0
var _pending: float = -1.0
var _vision_check: float = 0.0
var _lunge_dir: Vector2 = Vector2.RIGHT
var _thrust_left: float = -1.0
var _entry_delay: float = -1.0
var _minotaur = null
var _boss_kit = null
var _lvl: int = 1
var _orbs_left: int = 0
var _orb_fx: WeakRef = null
var _orb_dir: Vector2 = Vector2.RIGHT
var _cd2: float = INF
var _pending2: float = -1.0
var _charge_time: float = 0.0
var _boulder_at: Vector2 = Vector2.ZERO
var _sprout_spots: PackedVector2Array = PackedVector2Array()
var _minions: Array = []
var _pack: Array = []


func setup(owner_enemy: Node2D, fam: String) -> void:
	e = owner_enemy
	family = fam
	var cid: String = str(e.get_meta("creature_id", "")) if e != null else ""
	_lvl = int(cid.substr(fam.length())) if cid.length() > fam.length() else 1
	match family:
		"hayalet":
			_cd = randf_range(1.5, 5.0)
		"vampire":
			_cd = 0.0
		"rontgen":
			_cd = randf_range(2.0, 5.0)
		"iblis":
			_cd = randf_range(2.0, 5.0)
		"agac":
			_cd = randf_range(3.0, 8.0)
		"iskelet":
			_cd = randf_range(2.0, BONE_COOLDOWN_MAX)
		"zombie":
			_cd = randf_range(3.0, float(ZOMBIE_LUNGE["cd_max"]))
		"slime":
			_cd = randf_range(1.5, float(SLIME_HOP["cd_max"]))
		"minotaur":
			_minotaur = MinotaurChargeScript.new()
			_minotaur.setup(e)
		"balkabagi":
			_boss_kit = PumpkinBossScript.new()
			_boss_kit.setup(e)
		"wendigo":
			_boss_kit = WendigoBossScript.new()
			_boss_kit.setup(e)
		"banshee":
			_boss_kit = BansheeBossScript.new()
			_boss_kit.setup(e)
		"ucansetan":
			_boss_kit = DemonBossScript.new()
			_boss_kit.setup(e)
		"kabak", "yarasa":
			_boss_kit = PumpkinMinionsScript.new()
			_boss_kit.setup(e, family)
		"gonca":
			_boss_kit = GoncaBossScript.new()
			_boss_kit.setup(e)
		"filiz":
			_boss_kit = GoncaFilizScript.new()
			_boss_kit.setup(e)
		"medusa":
			_boss_kit = MedusaBossScript.new()
			_boss_kit.setup(e)
		"kardes_kilic", "kardes_ok", "kardes_buyu":
			_boss_kit = KardesBossScript.new()
			_boss_kit.setup(e, family)
		"goblin", "gnoll", "kertenkele":
			_cd = randf_range(2.0, 6.0)
		"pelte":
			_cd = 0.0 if _lvl == 1 else randf_range(2.0, 6.0)
		"bitki":
			_cd = randf_range(float(BITKI["first_min"]), float(BITKI["first_max"]))
		"ork":
			_cd = randf_range(2.5, 7.0)
			if _lvl >= 3:
				_cd2 = randf_range(float(WAR_CRY["first_min"]), float(WAR_CRY["first_max"]))
		"golem":
			_cd = randf_range(2.0, 6.0)
			if _lvl >= 3:
				_cd2 = randf_range(3.0, 7.0)
		"mantar":
			_cd = randf_range(float(SPROUT["first_min"]), float(SPROUT["first_max"])) if _lvl == 1 else randf_range(2.0, 6.0)
		"rat":
			_cd = randf_range(2.0, 6.0)


static func id_is_without_ability(creature_id: String) -> bool:
	return NO_ABILITY_IDS.has(creature_id)


static func bursts_on_death(creature_id: String) -> bool:
	return BURST_ON_DEATH_IDS.has(creature_id)


static func family_has_ability(fam: String) -> bool:
	return fam in ["hayalet", "vampire", "rontgen", "iblis", "agac", "iskelet", "zombie", "slime", "minotaur", "balkabagi", "kabak", "yarasa", "wendigo", "banshee", "ucansetan",
			"goblin", "gnoll", "kertenkele", "pelte", "gonca", "filiz", "medusa", "kardes_kilic", "kardes_ok", "kardes_buyu", "bitki",
			"ork", "golem", "mantar", "rat"]


func melee_blocked() -> bool:
	if family == "bitki":
		return true
	if family == "pelte" and _lvl == 1:
		return true
	if _boss_kit != null and _boss_kit.has_method("blocks_melee") and _boss_kit.blocks_melee():
		return true
	return _minotaur != null and _minotaur.blocks_melee()


func on_boss_event(data: Dictionary) -> void:
	if _boss_kit != null and _boss_kit.has_method("on_boss_event"):
		_boss_kit.on_boss_event(data)


func lair_calm() -> bool:
	return _boss_kit != null and _boss_kit.has_method("lair_calm") and bool(_boss_kit.lair_calm())


func on_owner_died() -> void:
	if _boss_kit != null and _boss_kit.has_method("on_owner_died"):
		_boss_kit.on_owner_died()


func handle_melee_hit(target: Node) -> bool:
	return _boss_kit != null and _boss_kit.has_method("handle_melee_hit") and _boss_kit.handle_melee_hit(target)


func process(delta: float, player: Node2D, dist: float) -> void:
	match family:
		"hayalet":
			_process_ghost(delta, player, dist)
		"vampire":
			_process_vampire(delta)
		"rontgen":
			_process_laser(delta, player, dist)
		"iblis":
			match _lvl:
				2:
					_process_ember(delta, player, dist)
				3:
					_process_orbs(delta, player, dist)
				_:
					_process_fireball(delta, player, dist)
		"agac":
			_process_thorns(delta, player, dist)
		"iskelet":
			_process_bone(delta, player, dist)
		"zombie":
			_process_lunge(delta, player, dist, ZOMBIE_LUNGE)
		"slime":
			_process_lunge(delta, player, dist, SLIME_HOP)
		"minotaur":
			_minotaur.process(delta, player, dist)
		"balkabagi", "kabak", "yarasa", "wendigo", "banshee", "ucansetan", "gonca", "filiz", "medusa", "kardes_kilic", "kardes_ok", "kardes_buyu":
			_boss_kit.process(delta, player, dist)
		"goblin":
			if _lvl == 2:
				_process_lunge(delta, player, dist, GOBLIN_LUNGE)
			else:
				_process_shot(delta, player, dist, SPEAR, "spear")
		"gnoll":
			if _lvl == 2:
				_process_lunge(delta, player, dist, GNOLL_POUNCE)
			else:
				_process_howl(delta, player, dist)
		"kertenkele":
			if _lvl == 2:
				_process_shot(delta, player, dist, SPIT, "spit")
			else:
				_process_nova(delta, player, dist, SCYTHE, "scythe")
		"pelte":
			match _lvl:
				1:
					_process_bomb(delta, player, dist)
				2:
					_process_nova(delta, player, dist, FIRE_NOVA, "fire")
				_:
					_process_crystal(delta, player, dist)
		"bitki":
			_process_bitki(delta, player, dist)
		"ork":
			if _lvl >= 3 and _process_war_cry(delta, player, dist):
				return
			_process_charge(delta, player, dist)
		"golem":
			if _lvl >= 3 and _process_boulder(delta, player, dist):
				return
			_process_slam(delta, player, dist)
		"mantar":
			if _lvl == 1:
				_process_sprout(delta, player, dist)
			else:
				_process_shot(delta, player, dist, SPORE_SHOT, "spore")
		"rat":
			_process_sprint(delta, player, dist)


func process_fast(delta: float) -> bool:
	match family:
		"hayalet":
			if e.get("is_ability_invisible") == true:
				if _timer - delta > 0.0:
					_timer -= delta
					return true
				return false
			if _cd - delta > 0.0:
				_cd -= delta
				return true
		"vampire":
			if _cd > 0.0:
				_cd -= delta
				return true
			if _pending < 0.0:
				if _vision_check - delta > 0.0:
					_vision_check -= delta
					return true
				return false
			if _pending - delta > 0.0:
				_pending -= delta
				return true
		"rontgen", "agac", "iskelet":
			if _cd - delta > 0.0:
				_cd -= delta
				return true
		"zombie", "slime", "goblin", "gnoll", "kertenkele", "pelte", "iblis", "bitki", "mantar", "rat":
			if _pending >= 0.0 or _thrust_left > 0.0:
				return false
			if _cd - delta > 0.0:
				_cd -= delta
				return true
		"ork", "golem":
			if _pending >= 0.0 or _pending2 >= 0.0 or _thrust_left > 0.0:
				return false
			if minf(_cd, _cd2) - delta > 0.0:
				_cd -= delta
				_cd2 -= delta
				return true
	return false


func quiet_remaining() -> float:
	match family:
		"hayalet":
			return _timer if e.get("is_ability_invisible") == true else _cd
		"vampire":
			if _cd > 0.0:
				return _cd
			return _vision_check if _pending < 0.0 else _pending
		"rontgen", "agac", "iskelet":
			return _cd
		"zombie", "slime", "goblin", "gnoll", "kertenkele", "pelte", "iblis", "bitki", "mantar", "rat":
			return -1.0 if (_pending >= 0.0 or _thrust_left > 0.0) else _cd
		"ork", "golem":
			return -1.0 if (_pending >= 0.0 or _pending2 >= 0.0 or _thrust_left > 0.0) else minf(_cd, _cd2)
	return -1.0


func fast_forward(dt: float) -> void:
	match family:
		"hayalet":
			if e.get("is_ability_invisible") == true:
				_timer -= dt
			else:
				_cd -= dt
		"vampire":
			if _cd > 0.0:
				_cd -= dt
			elif _pending < 0.0:
				_vision_check -= dt
			else:
				_pending -= dt
		"rontgen", "iblis", "agac", "iskelet", "zombie", "slime", "goblin", "gnoll", "kertenkele", "pelte", "bitki", "mantar", "rat":
			_cd -= dt
		"ork", "golem":
			_cd -= dt
			_cd2 -= dt


func _valid_target(player: Node2D) -> bool:
	return player != null and is_instance_valid(player) and player.get("is_dead") != true


func _process_ghost(delta: float, player: Node2D, dist: float) -> void:
	if e.get("is_ability_invisible") == true:
		_timer -= delta
		if _timer <= 0.0:
			ghost_reveal(false)
		return
	_cd -= delta
	if _cd > 0.0 or not _valid_target(player) or dist > GHOST_ACTIVE_RANGE:
		return
	if randf() < GHOST_TRIGGER_CHANCE_PER_SEC * delta:
		_ghost_vanish()


func _ghost_vanish() -> void:
	_timer = randf_range(GHOST_INVIS_MIN, GHOST_INVIS_MAX)
	e.call("set_ability_invisible", true)
	FxScript.spawn(e.get_tree().current_scene, e.global_position, GHOST_FRAMES, &"vanish", 2)
	_broadcast_enemy_vfx("ghost_vanish", {})


func ghost_reveal(for_attack: bool) -> void:
	if e.get("is_ability_invisible") != true:
		return
	e.call("set_ability_invisible", false)
	_cd = randf_range(GHOST_COOLDOWN_MIN, GHOST_COOLDOWN_MAX)
	if for_attack:
		e.set("_contact_timer", GHOST_REVEAL_ATTACK_DELAY)
	if e.is_inside_tree():
		FxScript.spawn(e.get_tree().current_scene, e.global_position, GHOST_FRAMES, &"appear", 2)
	_broadcast_enemy_vfx("ghost_reveal", {})


func _process_vampire(delta: float) -> void:
	if _cd > 0.0:
		_cd -= delta
		return
	if _pending < 0.0:
		_vision_check -= delta
		if _vision_check > 0.0:
			return
		_vision_check = VAMPIRE_VISION_CHECK_INTERVAL
		if VisionFogScript.can_target(e):
			_pending = randf_range(VAMPIRE_DELAY_MIN, VAMPIRE_DELAY_MAX)
		return
	_pending -= delta
	if _pending > 0.0:
		return
	_pending = -1.0
	if _vampire_blink():
		_cd = VAMPIRE_COOLDOWN


func _vampire_blink() -> bool:
	var target: Node2D = e.call("_find_closest_target_player") as Node2D
	if not _valid_target(target):
		return false
	var from: Vector2 = e.global_position
	var to: Vector2 = Vector2.ZERO
	var found: bool = false
	var base_angle: float = randf() * TAU
	for i in range(8):
		var cand: Vector2 = target.global_position + Vector2.from_angle(base_angle + i * TAU / 8.0) * VAMPIRE_BLINK_DISTANCE
		if GameManager.is_position_blocked_by_terrain(cand):
			continue
		if GameManager.merchant_zone_active and cand.distance_to(GameManager.merchant_zone_pos) <= GameManager.MERCHANT_ZONE_RADIUS:
			continue
		if dome_owner_at(e.get_tree(), cand, DOME_BLINK_MARGIN) != null:
			continue
		to = cand
		found = true
		break
	if not found:
		return false
	e.global_position = to
	e.set("_contact_timer", 0.0)
	e.set("_ai_has_decision", false)
	var scene_root: Node = e.get_tree().current_scene
	FxScript.spawn(scene_root, from, VAMPIRE_FRAMES, &"blink", 2)
	FxScript.spawn(scene_root, to, VAMPIRE_FRAMES, &"blink", 2)
	_broadcast_enemy_vfx("vampire_blink", {"from": from, "to": to})
	return true


func _process_laser(delta: float, player: Node2D, dist: float) -> void:
	_cd -= delta
	if _cd > 0.0:
		return
	if not _valid_target(player) or dist > LASER_TRIGGER_RANGE:
		_entry_delay = -1.0
		return
	if not _entry_gate(delta):
		return
	if not bool(e.call("_has_line_of_sight", player)):
		_cd = 0.5
		return
	var to_p: Vector2 = player.global_position - e.global_position
	var dir: Vector2 = to_p.normalized() if to_p.length() > 0.1 else Vector2.RIGHT
	var length: float = clip_ray_to_domes(e.get_tree(), e.global_position, dir, clip_ray_to_walls(e.global_position, dir, LASER_LENGTH))
	var dmg: float = float(e.get("contact_damage")) * LASER_DAMAGE_MULT
	e.set("ability_move_lock", LASER_WARN_TIME + LASER_FIRE_TIME)
	e.set("_ranged_timer", maxf(float(e.get("_ranged_timer")), LASER_WARN_TIME + LASER_FIRE_TIME + 0.2))
	e.call("_update_facing", dir)
	e.call("_play_ability_attack_anim")
	var data: Dictionary = {"dir": dir, "length": length, "warn": LASER_WARN_TIME, "fire": LASER_FIRE_TIME, "src": _net_id()}
	spawn_world_fx(e.get_tree(), "laser", e.global_position, data, true, e, dmg)
	_broadcast_world_fx("laser", e.global_position, data)
	_cd = randf_range(LASER_COOLDOWN_MIN, LASER_COOLDOWN_MAX)
	_entry_delay = -1.0


func _process_fireball(delta: float, player: Node2D, dist: float) -> void:
	_cd -= delta
	if _cd > 0.0:
		return
	if not _valid_target(player) or dist > FIREBALL_RANGE:
		_entry_delay = -1.0
		return
	if not _entry_gate(delta):
		return
	if not bool(e.call("_has_line_of_sight", player)):
		_cd = 0.5
		return
	var to_p: Vector2 = player.global_position - e.global_position
	var dir: Vector2 = to_p.normalized() if to_p.length() > 0.1 else Vector2.RIGHT
	var dmg: float = float(e.get("contact_damage")) * FIREBALL_DAMAGE_MULT
	e.call("_play_ability_attack_anim")
	var pos: Vector2 = e.global_position + dir * 14.0
	var data: Dictionary = {"dir": dir, "speed": FIREBALL_SPEED}
	spawn_world_fx(e.get_tree(), "fireball", pos, data, true, e, dmg)
	_broadcast_world_fx("fireball", pos, data)
	_cd = randf_range(FIREBALL_COOLDOWN_MIN, FIREBALL_COOLDOWN_MAX)
	_entry_delay = -1.0


func _process_ember(delta: float, player: Node2D, dist: float) -> void:
	_cd -= delta
	if _cd > 0.0:
		return
	if not _valid_target(player) or dist > float(EMBER["range"]) or dist < float(EMBER["min"]):
		_entry_delay = -1.0
		_cd = 0.3
		return
	if not _entry_gate(delta):
		return
	if not bool(e.call("_has_line_of_sight", player)):
		_cd = 0.5
		return
	var land: Vector2 = player.global_position
	var to_p: Vector2 = land - e.global_position
	e.set("ability_move_lock", float(EMBER["lock"]))
	if to_p.length() > 0.1:
		e.call("_update_facing", to_p.normalized())
	e.call("_play_ability_attack_anim")
	var launch: Vector2 = e.global_position + Vector2(0.0, -10.0)
	var data: Dictionary = {"style": "ember", "warn": float(EMBER["flight"]), "radius": float(EMBER["radius"]), "from": launch - land}
	spawn_world_fx(e.get_tree(), "creature_nova", land, data, true, e, float(e.get("contact_damage")) * float(EMBER["mult"]))
	_broadcast_world_fx("creature_nova", land, data)
	_cd = randf_range(float(EMBER["cd_min"]), float(EMBER["cd_max"]))
	_entry_delay = -1.0


func _process_orbs(delta: float, player: Node2D, dist: float) -> void:
	if _pending >= 0.0:
		_pending -= delta
		if _pending > 0.0:
			return
		if e.get("is_dead") == true or (e.has_method("is_incapacitated_now") and bool(e.call("is_incapacitated_now"))) \
				or (_orb_fx != null and _orb_fx.get_ref() == null):
			_orbs_left = 0
			_pending = -1.0
			_orb_fx = null
			return
		if _valid_target(player):
			var to_p: Vector2 = player.global_position - e.global_position
			if to_p.length() > 0.1:
				_orb_dir = to_p.normalized()
		e.call("_update_facing", _orb_dir)
		if _orbs_left == int(ORBS["count"]):
			e.call("_play_ability_attack_anim")
		var pos: Vector2 = e.global_position + _orb_dir * 14.0
		var fdata: Dictionary = {"dir": _orb_dir, "speed": FIREBALL_SPEED}
		spawn_world_fx(e.get_tree(), "fireball", pos, fdata, true, e, float(e.get("contact_damage")) * float(ORBS["mult"]))
		_broadcast_world_fx("fireball", pos, fdata)
		_orbs_left -= 1
		if _orbs_left > 0:
			_pending = float(ORBS["gap"])
		else:
			_pending = -1.0
			_orb_fx = null
		return
	_cd -= delta
	if _cd > 0.0:
		return
	if not _valid_target(player) or dist > float(ORBS["range"]):
		_entry_delay = -1.0
		_cd = 0.3
		return
	if not _entry_gate(delta):
		return
	if not bool(e.call("_has_line_of_sight", player)):
		_cd = 0.5
		return
	var to_t: Vector2 = player.global_position - e.global_position
	_orb_dir = to_t.normalized() if to_t.length() > 0.1 else Vector2.RIGHT
	var n: int = int(ORBS["count"])
	var windup: float = float(ORBS["windup"])
	var gap: float = float(ORBS["gap"])
	_orbs_left = n
	_pending = windup
	e.set("ability_move_lock", windup + gap * float(n - 1) + 0.2)
	e.call("_update_facing", _orb_dir)
	var data: Dictionary = {"style": "orbs", "warn": windup + gap * float(n - 1), "first": windup, "gap": gap, "count": n, "src": _net_id()}
	var fx: Node2D = spawn_world_fx(e.get_tree(), "creature_nova", e.global_position, data, true, e, 0.0)
	_orb_fx = weakref(fx) if fx != null else null
	_broadcast_world_fx("creature_nova", e.global_position, data)
	_cd = randf_range(float(ORBS["cd_min"]), float(ORBS["cd_max"]))
	_entry_delay = -1.0


func _process_thorns(delta: float, player: Node2D, dist: float) -> void:
	_cd -= delta
	if _cd > 0.0:
		return
	if not _valid_target(player) or dist > THORNS_RANGE:
		_entry_delay = -1.0
		return
	if not _entry_gate(delta):
		return
	if not bool(e.call("_has_line_of_sight", player)):
		_cd = 0.5
		return
	var pos: Vector2 = player.global_position
	var dmg: float = float(e.get("contact_damage"))
	e.call("_play_ability_attack_anim")
	var data: Dictionary = {"warn": THORNS_WARN_TIME, "radius": THORNS_RADIUS, "src": _net_id()}
	spawn_world_fx(e.get_tree(), "thorns", pos, data, true, e, dmg)
	_broadcast_world_fx("thorns", pos, data)
	_cd = THORNS_COOLDOWN + randf() * THORNS_COOLDOWN_RANDOM_EXTRA
	_entry_delay = -1.0


func _process_bone(delta: float, player: Node2D, dist: float) -> void:
	_cd -= delta
	if _cd > 0.0:
		return
	if not _valid_target(player) or dist > BONE_RANGE or dist < BONE_MIN_RANGE:
		_entry_delay = -1.0
		_cd = 0.3
		return
	if not _entry_gate(delta):
		return
	if not bool(e.call("_has_line_of_sight", player)):
		_cd = 0.5
		return
	var to_p: Vector2 = player.global_position - e.global_position
	var dir: Vector2 = to_p.normalized() if to_p.length() > 0.1 else Vector2.RIGHT
	var dmg: float = float(e.get("contact_damage")) * BONE_DAMAGE_MULT
	e.set("ability_move_lock", BONE_LOCK)
	e.call("_update_facing", dir)
	e.call("_play_ability_attack_anim")
	var pos: Vector2 = e.global_position + dir * 12.0
	var data: Dictionary = {"dir": dir, "speed": BONE_SPEED}
	spawn_world_fx(e.get_tree(), "bone", pos, data, true, e, dmg)
	_broadcast_world_fx("bone", pos, data)
	_cd = randf_range(BONE_COOLDOWN_MIN, BONE_COOLDOWN_MAX) * (BONE_EARLY_CD_MULT if _lvl <= 2 else 1.0)
	_entry_delay = -1.0


func _process_lunge(delta: float, player: Node2D, dist: float, params: Dictionary) -> void:
	if _thrust_left > 0.0:
		_thrust_left -= delta
		e.call("apply_knockback_force", _lunge_dir, float(params["force"]))
		return
	if _pending >= 0.0:
		_pending -= delta
		if _pending <= 0.0:
			_pending = -1.0
			_lunge_fire(params)
		return
	_cd -= delta
	if _cd > 0.0:
		return
	if not _valid_target(player) or dist > float(params["range_max"]) or dist < float(params["range_min"]):
		_cd = 0.3
		return
	if not bool(e.call("_has_line_of_sight", player)):
		_cd = 0.5
		return
	var to_p: Vector2 = player.global_position - e.global_position
	_lunge_dir = to_p.normalized() if to_p.length() > 0.1 else Vector2.RIGHT
	_pending = float(params["windup"])
	e.set("ability_move_lock", _pending - 0.02)
	e.call("_update_facing", _lunge_dir)
	if bool(params["alert"]):
		e.call("show_brush_alert")


func _lunge_fire(params: Dictionary) -> void:
	_cd = randf_range(float(params["cd_min"]), float(params["cd_max"]))
	if e == null or not is_instance_valid(e) or e.get("is_dead") == true:
		return
	if e.has_method("is_incapacitated_now") and bool(e.call("is_incapacitated_now")):
		return
	e.set("ability_move_lock", 0.0)
	e.call("apply_knockback_force", _lunge_dir, float(params["force"]))
	_thrust_left = float(params["thrust"])


func _process_shot(delta: float, player: Node2D, dist: float, params: Dictionary, style: String) -> void:
	_cd -= delta
	if _cd > 0.0:
		return
	if not _valid_target(player) or dist > float(params["range"]) or dist < float(params["min"]):
		_entry_delay = -1.0
		_cd = 0.3
		return
	if not _entry_gate(delta):
		return
	if not bool(e.call("_has_line_of_sight", player)):
		_cd = 0.5
		return
	var to_p: Vector2 = player.global_position - e.global_position
	var dir: Vector2 = to_p.normalized() if to_p.length() > 0.1 else Vector2.RIGHT
	var contact: float = float(e.get("contact_damage"))
	e.set("ability_move_lock", float(params["lock"]))
	e.call("_update_facing", dir)
	e.call("_play_ability_attack_anim")
	var pos: Vector2 = e.global_position + dir * 14.0
	var data: Dictionary = {"style": style, "dir": dir, "speed": float(params["speed"])}
	if style == "spit":
		data["dist"] = maxf(to_p.length() - 14.0, 20.0)
		data["acid"] = contact * float(params["acid"])
	spawn_world_fx(e.get_tree(), "creature_shot", pos, data, true, e, contact * float(params["mult"]))
	_broadcast_world_fx("creature_shot", pos, data)
	_cd = randf_range(float(params["cd_min"]), float(params["cd_max"]))
	_entry_delay = -1.0


func _process_howl(delta: float, player: Node2D, dist: float) -> void:
	_cd -= delta
	if _cd > 0.0:
		return
	if not _valid_target(player) or dist > HOWL_RANGE:
		_entry_delay = -1.0
		_cd = 0.3
		return
	if not _entry_gate(delta):
		return
	e.set("ability_move_lock", HOWL_LOCK)
	e.call("_play_ability_attack_anim")
	e.call("show_brush_alert")
	var pos: Vector2 = e.global_position
	var data: Dictionary = {"style": "howl", "radius": HOWL_RADIUS * 0.5, "src": _net_id()}
	spawn_world_fx(e.get_tree(), "creature_nova", pos, data, true, e, 0.0)
	_broadcast_world_fx("creature_nova", pos, data)
	var query: GDScript = load("res://scripts/enemy_world/enemy_query.gd")
	for other in query.candidates(e.get_tree(), pos, HOWL_RADIUS):
		var o := other as Node2D
		if o == null or not is_instance_valid(o) or o.get("is_dead") == true or o.get("is_raging") == true:
			continue
		if not o.has_method("creature_family") or str(o.call("creature_family")) != "gnoll":
			continue
		if o.global_position.distance_to(pos) <= HOWL_RADIUS:
			o.call("_enter_rage_mode")
	_cd = randf_range(HOWL_COOLDOWN_MIN, HOWL_COOLDOWN_MAX)
	_entry_delay = -1.0


func _process_nova(delta: float, player: Node2D, dist: float, params: Dictionary, style: String) -> void:
	if _pending >= 0.0:
		_pending -= delta
		if _pending <= 0.0:
			_pending = -1.0
			if e.get("is_dead") != true and not (e.has_method("is_incapacitated_now") and bool(e.call("is_incapacitated_now"))):
				e.call("_play_ability_attack_anim")
		return
	_cd -= delta
	if _cd > 0.0:
		return
	if not _valid_target(player) or dist > float(params["trigger"]):
		_entry_delay = -1.0
		_cd = 0.25
		return
	var warn: float = float(params["warn"])
	_pending = warn
	e.set("ability_move_lock", warn + 0.3)
	var pos: Vector2 = e.global_position
	var data: Dictionary = {"style": style, "warn": warn, "radius": float(params["radius"]), "src": _net_id()}
	spawn_world_fx(e.get_tree(), "creature_nova", pos, data, true, e, float(e.get("contact_damage")) * float(params["mult"]))
	_broadcast_world_fx("creature_nova", pos, data)
	_cd = randf_range(float(params["cd_min"]), float(params["cd_max"]))


func _process_bomb(delta: float, player: Node2D, dist: float) -> void:
	if _pending >= 0.0:
		var before: float = _pending
		_pending -= delta
		e.set("ability_move_lock", maxf(float(e.get("ability_move_lock")), 0.2))
		if before > BOMB_CLIP_LEAD and _pending <= BOMB_CLIP_LEAD:
			e.call("_play_ability_attack_anim")
		if _pending <= 0.0:
			_pending = -1.0
			_bomb_explode()
		return
	_cd -= delta
	if _cd > 0.0:
		return
	_cd = 0.12
	if not _valid_target(player) or dist > BOMB_TRIGGER:
		return
	_pending = BOMB_FUSE
	e.set("ability_move_lock", BOMB_FUSE + 0.2)
	var to_p: Vector2 = player.global_position - e.global_position
	if to_p.length() > 0.1:
		e.call("_update_facing", to_p.normalized())
	var pos: Vector2 = e.global_position
	var data: Dictionary = {"style": "fuse", "warn": BOMB_FUSE, "radius": BOMB_RADIUS, "src": _net_id()}
	spawn_world_fx(e.get_tree(), "creature_nova", pos, data, true, e, 0.0)
	_broadcast_world_fx("creature_nova", pos, data)


func _bomb_explode() -> void:
	if e == null or not is_instance_valid(e) or e.get("is_dead") == true:
		return
	if e.has_method("is_incapacitated_now") and bool(e.call("is_incapacitated_now")):
		_cd = 0.5
		return
	var pos: Vector2 = e.global_position
	var data: Dictionary = {"style": "blast", "warn": 0.0, "radius": BOMB_RADIUS}
	spawn_world_fx(e.get_tree(), "creature_nova", pos, data, true, e, float(e.get("contact_damage")) * BOMB_MULT)
	_broadcast_world_fx("creature_nova", pos, data)
	e.call("emit_ability_vfx", "boss_event", {"k": "pop"})


func _process_crystal(delta: float, player: Node2D, dist: float) -> void:
	if _pending >= 0.0:
		_pending -= delta
		if _pending <= 0.0:
			_pending = -1.0
			if e.get("is_dead") == true or (e.has_method("is_incapacitated_now") and bool(e.call("is_incapacitated_now"))):
				return
			var n: int = int(CRYSTAL["count"])
			var dmg: float = float(e.get("contact_damage")) * float(CRYSTAL["mult"])
			for i in range(n):
				var dir: Vector2 = _lunge_dir.rotated(float(i) / float(n) * TAU)
				var pos: Vector2 = e.global_position + dir * 10.0
				var data: Dictionary = {"style": "crystal", "dir": dir, "speed": float(CRYSTAL["speed"])}
				spawn_world_fx(e.get_tree(), "creature_shot", pos, data, true, e, dmg)
				_broadcast_world_fx("creature_shot", pos, data)
		return
	_cd -= delta
	if _cd > 0.0:
		return
	if not _valid_target(player) or dist > float(CRYSTAL["range"]):
		_entry_delay = -1.0
		_cd = 0.3
		return
	if not _entry_gate(delta):
		return
	var to_p: Vector2 = player.global_position - e.global_position
	_lunge_dir = to_p.normalized() if to_p.length() > 0.1 else Vector2.RIGHT
	_pending = float(CRYSTAL["windup"])
	e.set("ability_move_lock", _pending + 0.25)
	e.call("_update_facing", _lunge_dir)
	e.call("_play_ability_attack_anim")
	_cd = randf_range(float(CRYSTAL["cd_min"]), float(CRYSTAL["cd_max"]))
	_entry_delay = -1.0


func _incapacitated() -> bool:
	return e == null or not is_instance_valid(e) or e.get("is_dead") == true \
			or (e.has_method("is_incapacitated_now") and bool(e.call("is_incapacitated_now")))


static func charge_time_for(dist: float) -> float:
	var travel: float = dist + float(ORK_CHARGE["over"]) - CHARGE_COAST
	return clampf(travel / CHARGE_CRUISE, float(ORK_CHARGE["t_min"]), float(ORK_CHARGE["t_max"]))


static func charge_length(time: float) -> float:
	return CHARGE_CRUISE * time + CHARGE_COAST


func _process_charge(delta: float, player: Node2D, dist: float) -> void:
	if _thrust_left > 0.0:
		_thrust_left -= delta
		e.call("apply_knockback_force", _lunge_dir, float(ORK_CHARGE["force"]))
		return
	if _pending >= 0.0:
		_pending -= delta
		if _pending <= 0.0:
			_pending = -1.0
			_charge_fire()
		return
	_cd -= delta
	if _cd > 0.0:
		return
	if not _valid_target(player) or dist > float(ORK_CHARGE["range_max"]) or dist < float(ORK_CHARGE["range_min"]):
		_entry_delay = -1.0
		_cd = 0.3
		return
	if not _entry_gate(delta):
		return
	if not bool(e.call("_has_line_of_sight", player)):
		_cd = 0.5
		return
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _ork_charge_last_ms < ORK_CHARGE_GLOBAL_GAP_MS:
		_cd = randf_range(ORK_CHARGE_RETRY_MIN, ORK_CHARGE_RETRY_MAX)
		_entry_delay = -1.0
		return
	_ork_charge_last_ms = now_ms
	var to_p: Vector2 = player.global_position - e.global_position
	_lunge_dir = to_p.normalized() if to_p.length() > 0.1 else Vector2.RIGHT
	_charge_time = charge_time_for(to_p.length())
	var windup: float = float(ORK_CHARGE["windup"])
	_pending = windup
	e.set("ability_move_lock", windup - 0.02)
	e.call("_update_facing", _lunge_dir)
	var data: Dictionary = {"dir": _lunge_dir, "warn": windup, "len": charge_length(_charge_time), "run": _charge_time + 0.3,
		"width": float(ORK_CHARGE["width"]), "lvl": _lvl, "src": _net_id()}
	spawn_world_fx(e.get_tree(), "creature_charge", e.global_position, data, true, e, float(e.get("contact_damage")) * float(ORK_CHARGE["mult"]))
	_broadcast_world_fx("creature_charge", e.global_position, data)
	_cd = randf_range(float(ORK_CHARGE["cd_min"]), float(ORK_CHARGE["cd_max"]))
	_entry_delay = -1.0


func _charge_fire() -> void:
	if _incapacitated():
		return
	e.set("ability_move_lock", 0.0)
	e.call("apply_knockback_force", _lunge_dir, float(ORK_CHARGE["force"]))
	_thrust_left = _charge_time
	e.call("_play_ability_attack_anim")


func _process_war_cry(delta: float, player: Node2D, dist: float) -> bool:
	if _pending2 >= 0.0:
		_pending2 -= delta
		if _pending2 <= 0.0:
			_pending2 = -1.0
			_war_cry_fire()
		return true
	_cd2 -= delta
	if _cd2 > 0.0 or _pending >= 0.0 or _thrust_left > 0.0:
		return false
	if not _valid_target(player) or dist > float(WAR_CRY["range"]):
		_cd2 = 0.4
		return false
	var windup: float = float(WAR_CRY["windup"])
	_pending2 = windup
	e.set("ability_move_lock", windup + 0.35)
	e.call("_play_ability_attack_anim")
	var data: Dictionary = {"warn": windup, "radius": float(WAR_CRY["radius"]), "speed": float(WAR_CRY["ring_speed"]), "src": _net_id()}
	spawn_world_fx(e.get_tree(), "creature_warcry", e.global_position, data, true, e, 0.0)
	_broadcast_world_fx("creature_warcry", e.global_position, data)
	_cd2 = randf_range(float(WAR_CRY["cd_min"]), float(WAR_CRY["cd_max"]))
	return true


func _war_cry_fire() -> void:
	if _incapacitated():
		return
	var pos: Vector2 = e.global_position
	var radius: float = float(WAR_CRY["radius"])
	var ring_speed: float = float(WAR_CRY["ring_speed"])
	var dur: float = float(WAR_CRY["dur"])
	var mult: float = float(WAR_CRY["mult"])
	if e.has_method("start_surge"):
		e.call("start_surge", "cry", dur, mult)
	var query: GDScript = load("res://scripts/enemy_world/enemy_query.gd")
	var picked: Array = []
	for other in query.candidates(e.get_tree(), pos, radius):
		var o := other as Node2D
		if o == null or o == e or not is_instance_valid(o) or o.get("is_dead") == true or o.get("is_boss") == true:
			continue
		if not o.has_method("start_surge"):
			continue
		var d: float = o.global_position.distance_to(pos)
		if d > radius:
			continue
		picked.append([d, o])
	picked.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var tree: SceneTree = e.get_tree()
	for i in range(mini(picked.size(), int(WAR_CRY["cap"]))):
		var o: Node2D = picked[i][1]
		var delay: float = float(picked[i][0]) / ring_speed
		if delay <= 0.02:
			o.call("start_surge", "cry", dur, mult)
			continue
		var ref: WeakRef = weakref(o)
		EnemyTime.wait(tree, delay).timeout.connect(func() -> void:
			var n: Node = ref.get_ref()
			if n != null and is_instance_valid(n) and n.get("is_dead") != true:
				n.call("start_surge", "cry", dur, mult))


func _process_slam(delta: float, player: Node2D, dist: float) -> void:
	if _pending >= 0.0:
		var before: float = _pending
		_pending -= delta
		var lead: float = clampf(float(e.get("_melee_hit_delay")) if e.get("_melee_hit_delay") != null else 0.3, 0.05, float(GOLEM_SLAM["warn"]) - 0.05)
		if before > lead and _pending <= lead and not _incapacitated():
			e.call("_play_ability_attack_anim")
		if _pending <= 0.0:
			_pending = -1.0
		return
	_cd -= delta
	if _cd > 0.0:
		return
	if not _valid_target(player) or dist > float(GOLEM_SLAM["trigger"]):
		_entry_delay = -1.0
		_cd = 0.25
		return
	var warn: float = float(GOLEM_SLAM["warn"])
	_pending = warn
	e.set("ability_move_lock", warn + 0.35)
	var to_p: Vector2 = player.global_position - e.global_position
	if to_p.length() > 0.1:
		e.call("_update_facing", to_p.normalized())
	var data: Dictionary = {"warn": warn, "radius": float(GOLEM_SLAM["radius"]), "lvl": _lvl, "src": _net_id()}
	spawn_world_fx(e.get_tree(), "creature_slam", e.global_position, data, true, e, float(e.get("contact_damage")) * float(GOLEM_SLAM["mult"]))
	_broadcast_world_fx("creature_slam", e.global_position, data)
	_cd = randf_range(float(GOLEM_SLAM["cd_min"]), float(GOLEM_SLAM["cd_max"]))


func _process_boulder(delta: float, player: Node2D, dist: float) -> bool:
	if _pending2 >= 0.0:
		_pending2 -= delta
		if _pending2 <= 0.0:
			_pending2 = -1.0
			_boulder_fire()
		return true
	_cd2 -= delta
	if _cd2 > 0.0 or _pending >= 0.0:
		return false
	if not _valid_target(player) or dist > float(BOULDER["range"]) or dist < float(BOULDER["min"]):
		_cd2 = 0.4
		return false
	if not bool(e.call("_has_line_of_sight", player)):
		_cd2 = 0.5
		return false
	_boulder_at = player.global_position
	var to_p: Vector2 = _boulder_at - e.global_position
	if to_p.length() > 0.1:
		e.call("_update_facing", to_p.normalized())
	_pending2 = float(BOULDER["windup"])
	e.set("ability_move_lock", float(BOULDER["lock"]))
	e.call("_play_ability_attack_anim")
	_cd2 = randf_range(float(BOULDER["cd_min"]), float(BOULDER["cd_max"]))
	return true


func _boulder_fire() -> void:
	if _incapacitated():
		return
	var hand: Vector2 = e.global_position + Vector2(0.0, -34.0)
	var data: Dictionary = {"from": hand - _boulder_at, "warn": float(BOULDER["flight"]), "radius": float(BOULDER["radius"]), "lvl": _lvl}
	spawn_world_fx(e.get_tree(), "creature_boulder", _boulder_at, data, true, e, float(e.get("contact_damage")) * float(BOULDER["mult"]))
	_broadcast_world_fx("creature_boulder", _boulder_at, data)


func _process_sprout(delta: float, player: Node2D, dist: float) -> void:
	if _pending >= 0.0:
		_pending -= delta
		if _pending <= 0.0:
			_pending = -1.0
			_sprout_fire()
		return
	_cd -= delta
	if _cd > 0.0:
		return
	if not _valid_target(player) or dist > float(SPROUT["range"]):
		_cd = 0.5
		return
	_minions = _minions.filter(func(r: WeakRef) -> bool:
		var n: Node = r.get_ref()
		return n != null and is_instance_valid(n) and n.get("is_dead") != true)
	var room: int = int(SPROUT["max_alive"]) - _minions.size()
	if room <= 0:
		_cd = 2.0
		return
	var n: int = mini(int(SPROUT["count"]), room)
	_sprout_spots = PackedVector2Array()
	var base: float = randf() * TAU
	for i in range(n):
		var ang: float = base + float(i) / float(n) * TAU + randf_range(-0.25, 0.25)
		var p: Vector2 = e.global_position + Vector2.from_angle(ang) * Vector2(1.0, 0.8) * randf_range(float(SPROUT["ring_min"]), float(SPROUT["ring_max"]))
		if GameManager.is_position_blocked_by_walls(p) or GameManager.is_position_blocked_by_terrain(p):
			continue
		_sprout_spots.append(p)
	if _sprout_spots.is_empty():
		_cd = 1.0
		return
	var warn: float = float(SPROUT["warn"])
	_pending = warn
	e.set("ability_move_lock", warn + 0.3)
	e.call("_play_ability_attack_anim")
	for p: Vector2 in _sprout_spots:
		var data: Dictionary = {"warn": warn, "from": e.global_position - p}
		spawn_world_fx(e.get_tree(), "creature_sprout", p, data, true, e, 0.0)
		_broadcast_world_fx("creature_sprout", p, data)
	_cd = randf_range(float(SPROUT["cd_min"]), float(SPROUT["cd_max"]))


func _sprout_fire() -> void:
	if _incapacitated():
		return
	var scene: Node = e.get_tree().current_scene
	var spawner: Node = scene.get_node_or_null("EnemySpawner") if scene != null else null
	if spawner == null or not spawner.has_method("spawn_minion"):
		return
	for p: Vector2 in _sprout_spots:
		var m: Node = spawner.call("spawn_minion", str(SPROUT["id"]), p, e, float(SPROUT["reward"]))
		if m != null:
			_minions.append(weakref(m))
	_sprout_spots = PackedVector2Array()


func _process_sprint(delta: float, player: Node2D, dist: float) -> void:
	if _pending >= 0.0:
		_pending -= delta
		if _pending <= 0.0:
			_pending = -1.0
			_sprint_fire()
		return
	_cd -= delta
	if _cd > 0.0:
		return
	if not _valid_target(player) or dist > float(PACK_SPRINT["range"]):
		_cd = 0.4
		return
	if e.has_method("surge_active") and bool(e.call("surge_active")):
		_cd = 0.5
		return
	var query: GDScript = load("res://scripts/enemy_world/enemy_query.gd")
	var near: float = float(PACK_SPRINT["near"])
	_pack = [weakref(e)]
	for other in query.candidates(e.get_tree(), e.global_position, near):
		var o := other as Node2D
		if o == null or o == e or not is_instance_valid(o) or o.get("is_dead") == true:
			continue
		if not o.has_method("creature_family") or str(o.call("creature_family")) != "rat" or o.global_position.distance_to(e.global_position) > near:
			continue
		if o.has_method("surge_active") and bool(o.call("surge_active")):
			continue
		_pack.append(weakref(o))
		if _pack.size() >= int(PACK_SPRINT["cap"]):
			break
	if _pack.size() < int(PACK_SPRINT["min_pack"]):
		_pack = []
		_cd = randf_range(1.0, 2.0)
		return
	var windup: float = float(PACK_SPRINT["windup"])
	_pending = windup
	for r: WeakRef in _pack:
		var o: Node = r.get_ref()
		if o == null:
			continue
		if o.has_method("_ew_wake"):
			o.call("_ew_wake")
		o.set("ability_move_lock", maxf(float(o.get("ability_move_lock")), windup))
		var oa = o.get("_abilities")
		if oa != null and oa != self:
			oa._cd = maxf(oa._cd, randf_range(float(PACK_SPRINT["cd_min"]), float(PACK_SPRINT["cd_max"])))
	_cd = randf_range(float(PACK_SPRINT["cd_min"]), float(PACK_SPRINT["cd_max"]))


func _sprint_fire() -> void:
	var dur: float = float(PACK_SPRINT["dur"])
	var mult: float = float(PACK_SPRINT["mult"])
	for r: WeakRef in _pack:
		var o: Node = r.get_ref()
		if o == null or not is_instance_valid(o) or o.get("is_dead") == true:
			continue
		if o.has_method("is_incapacitated_now") and bool(o.call("is_incapacitated_now")):
			continue
		o.call("start_surge", "sprint", dur, mult)
	_pack = []


static func spawn_spore_burst(tree: SceneTree, pos: Vector2, contact: float, source: Node2D) -> void:
	if tree == null or tree.get_nodes_in_group(SPORE_BURST_GROUP).size() >= int(SPORE_BURST["cap"]):
		return
	var data: Dictionary = {"warn": float(SPORE_BURST["warn"]), "radius": float(SPORE_BURST["radius"])}
	spawn_world_fx(tree, "creature_spores", pos, data, true, source, contact * float(SPORE_BURST["mult"]))
	_broadcast_world_fx("creature_spores", pos, data)


func _process_bitki(delta: float, player: Node2D, dist: float) -> void:
	if _pending >= 0.0:
		var before: float = _pending
		_pending -= delta
		var lead: float = _bitki_clip_lead()
		var able: bool = e.get("is_dead") != true and not (e.has_method("is_incapacitated_now") and bool(e.call("is_incapacitated_now")))
		if before > lead and _pending <= lead and able:
			e.call("_update_facing", _lunge_dir)
			e.call("_play_ability_attack_anim")
		if _pending <= 0.0:
			_pending = -1.0
			_cd = randf_range(float(BITKI["cd_min"]), float(BITKI["cd_max"]))
		return
	_cd -= delta
	if _cd > 0.0:
		return
	if not _valid_target(player) or dist > float(BITKI["trigger"]):
		_cd = 0.25
		return
	if not bool(e.call("_has_line_of_sight", player)):
		_cd = 0.5
		return
	var to_p: Vector2 = player.global_position - e.global_position
	_lunge_dir = to_p.normalized() if to_p.length() > 0.1 else Vector2.DOWN
	var warn: float = float(BITKI["warn"])
	_pending = warn
	e.set("ability_move_lock", warn + float(BITKI["fire"]) + float(BITKI["rec"]))
	e.call("_update_facing", _lunge_dir)
	var pos: Vector2 = e.global_position
	var data: Dictionary = {"dir": _lunge_dir, "warn": warn, "range": float(BITKI["range"]), "half": deg_to_rad(float(BITKI["half_deg"])),
			"mouth": bitki_mouth(e, _lvl, _lunge_dir), "feet": bitki_feet(e), "src": _net_id()}
	spawn_world_fx(e.get_tree(), "bitki_spit", pos, data, true, e, float(e.get("contact_damage")) * float(BITKI["mult"]))
	_broadcast_world_fx("bitki_spit", pos, data)


func _bitki_clip_lead() -> float:
	var fps_v: Variant = e.get("sprite_fps")
	var mult_v: Variant = e.get("_attack_anim_mult")
	var fps: float = float(fps_v) if fps_v != null else 0.0
	if fps <= 0.0:
		return float(BITKI["clip_lead"])
	var mult: float = maxf(float(mult_v) if mult_v != null else 1.0, 0.01)
	return minf(float(BITKI["hit_frame"]) / (fps * mult), float(BITKI["warn"]))


static func bitki_row(dir: Vector2) -> int:
	if absf(dir.x) > absf(dir.y):
		return 3 if dir.x > 0.0 else 2
	return 0 if dir.y > 0.0 else 1


static func _bitki_art_to_local(owner: Node2D, art: Vector2) -> Vector2:
	var spr: Sprite2D = (owner.get("frame_sprite") as Sprite2D) if owner != null else null
	var rel: Vector2 = art + Vector2(0.5, 0.5) - Vector2(BITKI_CELL, BITKI_CELL) * 0.5
	if spr == null or not is_instance_valid(spr):
		return (rel + BITKI_DEFAULT_OFFSET) * BITKI_DEFAULT_SCALE
	return spr.position + (rel + spr.offset) * Vector2(absf(spr.scale.x), absf(spr.scale.y))


static func bitki_mouth(owner: Node2D, lvl: int, dir: Vector2) -> Vector2:
	var table: Array = BITKI_MOUTH.get(clampi(lvl, 1, 3), BITKI_MOUTH[2])
	return _bitki_art_to_local(owner, table[bitki_row(dir)]) + dir.normalized() * float(BITKI["mouth_push"])


static func bitki_feet(owner: Node2D) -> float:
	return _bitki_art_to_local(owner, Vector2(BITKI_CELL * 0.5, BITKI_FEET_ART)).y


func _entry_gate(delta: float) -> bool:
	if _entry_delay < 0.0:
		_entry_delay = randf_range(ENTRY_DELAY_MIN, ENTRY_DELAY_MAX)
	_entry_delay -= delta
	return _entry_delay <= 0.0


func _broadcast_enemy_vfx(kind: String, data: Dictionary) -> void:
	if not (NetworkManager.net_active(e) and NetworkManager.is_host):
		return
	var net_id: int = int(e.get_meta("network_enemy_id", 0))
	if net_id > 0:
		NetworkManager.broadcast_enemy_vfx.rpc(net_id, kind, data)


func _net_id() -> int:
	return int(e.get_meta("network_enemy_id", 0))


static func caster_disabled(source, data: Dictionary) -> bool:
	var c: Variant = source if is_instance_valid(source) else null
	if c == null and NetworkManager.net_active((Engine.get_main_loop() as SceneTree).current_scene) and not NetworkManager.is_host:
		var id: int = int(data.get("src", 0))
		if id > 0:
			c = NetworkManager.find_enemy_by_net_id(id)
	return c != null and is_instance_valid(c) and c.has_method("is_incapacitated_now") and c.is_incapacitated_now()


static func _broadcast_world_fx(kind: String, pos: Vector2, data: Dictionary) -> void:
	if DOME_BLOCKED_FX_KINDS.has(kind) and dome_owner_at(Engine.get_main_loop() as SceneTree, pos) != null:
		return
	if NetworkManager.net_active((Engine.get_main_loop() as SceneTree).current_scene) and NetworkManager.is_host:
		NetworkManager.broadcast_enemy_ability_fx.rpc(kind, pos, data)


static func spawn_synced_world_fx(tree: SceneTree, kind: String, pos: Vector2, data: Dictionary, source: Node2D = null) -> void:
	spawn_world_fx(tree, kind, pos, data, true, source, 0.0)
	_broadcast_world_fx(kind, pos, data)


static func spawn_zombie_acid(tree: SceneTree, pos: Vector2, damage: float, source: Node2D) -> void:
	var data: Dictionary = {"duration": ACID_DURATION, "alpha": ACID_ALPHA}
	spawn_world_fx(tree, "acid", pos, data, true, source, damage * ACID_DAMAGE_MULT)
	_broadcast_world_fx("acid", pos, data)


static func spawn_world_fx(tree: SceneTree, kind: String, pos: Vector2, data: Dictionary, authoritative: bool,
		source: Node2D = null, damage: float = 0.0) -> Node2D:
	if tree == null or tree.current_scene == null:
		return null
	if authoritative and DOME_BLOCKED_FX_KINDS.has(kind) and dome_owner_at(tree, pos) != null:
		return null
	var script_path: String = ""
	match kind:
		"laser":
			script_path = "res://scripts/enemy_laser.gd"
		"thorns":
			script_path = "res://scripts/enemy_thorns.gd"
		"acid":
			script_path = "res://scripts/enemy_acid_pool.gd"
		"fireball":
			script_path = "res://scripts/enemy_fireball.gd"
		"bone":
			script_path = "res://scripts/enemy_bone.gd"
		"charge_lane":
			script_path = "res://scripts/enemy_charge_lane.gd"
		"worm_acid":
			script_path = "res://scripts/worm_acid.gd"
		"boss_spell":
			script_path = "res://scripts/boss_spell.gd"
		"pumpkin_blast":
			script_path = "res://scripts/pumpkin_blast.gd"
		"banshee_wave":
			script_path = "res://scripts/banshee_wave.gd"
		"demon_fire":
			script_path = "res://scripts/demon_fireball.gd"
		"cosmic_beam":
			script_path = "res://scripts/cosmic_beam.gd"
		"wendigo_vine":
			script_path = "res://scripts/wendigo_vine.gd"
		"wendigo_rock":
			script_path = "res://scripts/wendigo_rock.gd"
		"creature_shot":
			script_path = "res://scripts/creature_shot.gd"
		"creature_nova":
			script_path = "res://scripts/creature_nova.gd"
		"gonca_seed":
			script_path = "res://scripts/gonca_seed.gd"
		"gonca_ring":
			script_path = "res://scripts/gonca_ring.gd"
		"gonca_drain":
			script_path = "res://scripts/gonca_drain.gd"
		"medusa_gaze":
			script_path = "res://scripts/medusa_gaze.gd"
		"kardes_shot":
			script_path = "res://scripts/kardes_shot.gd"
		"kardes_zone":
			script_path = "res://scripts/kardes_zone.gd"
		"bitki_spit":
			script_path = "res://scripts/bitki_spit.gd"
		"creature_charge":
			script_path = "res://scripts/creature_charge.gd"
		"creature_warcry":
			script_path = "res://scripts/creature_warcry.gd"
		"creature_slam":
			script_path = "res://scripts/creature_slam.gd"
		"creature_boulder":
			script_path = "res://scripts/creature_boulder.gd"
		"creature_spores":
			script_path = "res://scripts/creature_spores.gd"
		"creature_sprout":
			script_path = "res://scripts/creature_sprout.gd"
		"siege_mark":
			script_path = "res://scripts/siege_mark.gd"
		"siege_lane":
			script_path = "res://scripts/siege_lane.gd"
		_:
			return null
	var node := Node2D.new()
	node.set_script(load(script_path))
	node.set("data", data)
	node.set("authoritative", authoritative)
	node.set("source", source)
	node.set("damage", damage)
	node.position = pos
	tree.current_scene.add_child(node)
	node.global_position = pos
	if GROUND_FX_KINDS.has(kind):
		place_on_ground(tree, node)
	return node


static func place_on_ground(_tree: SceneTree, node: Node) -> void:
	GroundSlotScript.move_after_map(node)


static func damageable_players(tree: SceneTree) -> Array:
	var out: Array = []
	var local_p: Node = tree.get_first_node_in_group("player")
	if local_p != null and is_instance_valid(local_p) and local_p.get("is_dead") != true:
		out.append(local_p)
	for rp in tree.get_nodes_in_group("remote_players"):
		if is_instance_valid(rp) and rp.get("is_dead") != true:
			out.append(rp)
	return out


static func shot_targets(tree: SceneTree) -> Array:
	var out: Array = damageable_players(tree)
	for d in tree.get_nodes_in_group(&"player_decoys"):
		if is_instance_valid(d) and d.get("is_dead") != true:
			out.append(d)
	return out


static func deal_special_damage(target: Node, amount: float, source, kind: String, melee: bool = false) -> void:
	if target == null or not is_instance_valid(target) or amount <= 0.0:
		return
	if target is Node2D and HouseSiege.guards(target as Node2D, source):
		if is_instance_valid(source) and source is Node2D:
			HouseSiege.absorb_hit((source as Node2D).global_position, amount)
		else:
			HouseSiege.absorb_shot((target as Node2D).global_position + Vector2(0.0, HouseSiege.PLAYER_FEET), amount)
		return
	if target is Node2D and target.is_inside_tree():
		var dome: Node2D = dome_owner_at(target.get_tree(), (target as Node2D).global_position)
		if dome != null:
			if melee and dome == target:
				PaladinDome.absorb_ranged_hit(dome, PaladinDome.boss_melee_amount(amount, source), source)
			return
	var src: Node2D = (source as Node2D) if is_instance_valid(source) else null
	if target.has_method("take_special_damage"):
		target.call("take_special_damage", amount, src, kind)
	elif target.has_method("take_damage"):
		target.call("take_damage", amount, src)


static func dome_owner_at(tree: SceneTree, pos: Vector2, margin: float = 0.0) -> Node2D:
	if tree == null:
		return null
	for p in damageable_players(tree):
		var pn := p as Node2D
		if pn == null or pn.get("paladin_zone_active") != true:
			continue
		if PaladinDome.contains(pn.global_position, float(pn.get("paladin_zone_radius")), pos, margin):
			return pn
	return null


static func clip_ray_to_domes(tree: SceneTree, origin: Vector2, dir: Vector2, max_len: float) -> float:
	if tree == null:
		return max_len
	var domes: Array = []
	for p in damageable_players(tree):
		var pn := p as Node2D
		if pn != null and pn.get("paladin_zone_active") == true:
			domes.append([pn.global_position, float(pn.get("paladin_zone_radius"))])
	var ward: bool = HouseSiege.live != null and is_instance_valid(HouseSiege.live) and HouseSiege.live.ward_up() and not HouseSiege.ward_catches(origin)
	if domes.is_empty() and not ward:
		return max_len
	var step: float = 8.0
	var d: float = step
	while d < max_len:
		var pt: Vector2 = origin + dir * d
		if ward and HouseSiege.ward_catches(pt):
			return maxf(d - step * 0.5, step)
		for dome: Array in domes:
			if PaladinDome.contains(dome[0], float(dome[1]), pt):
				return maxf(d - step * 0.5, step)
		d += step
	return max_len


static func clip_ray_to_walls(origin: Vector2, dir: Vector2, max_len: float) -> float:
	var step: float = 8.0
	var d: float = step
	while d < max_len:
		if GameManager.is_position_blocked_by_forest(origin + dir * d):
			return maxf(d - step * 0.5, step)
		d += step
	return max_len
