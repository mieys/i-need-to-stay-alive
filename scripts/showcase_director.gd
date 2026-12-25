extends Node

const ScenesScript := preload("res://scripts/showcase_scenes.gd")
const KorsanLeapScript := preload("res://scripts/korsan_leap.gd")
const CadiMathScript := preload("res://scripts/cadi_math.gd")
const EnemyAim := preload("res://scripts/enemy_aim.gd")
const PembeMathScript := preload("res://scripts/pembe_math.gd")
const SpiritualSkillsScript := preload("res://scripts/spiritual_skills.gd")
const EnemyTimeScript := preload("res://scripts/enemy_time.gd")
const FxSpiritHucumScript := preload("res://scripts/fx_spirit_hucum.gd")
const FxSpiritCanScene := preload("res://scenes/fx_spirit_can.tscn")
const XpOrbScene := preload("res://scenes/xp_orb.tscn")
const FloatingTextScene := preload("res://scenes/floating_text.tscn")
const KillGoldScript := preload("res://scripts/kill_gold.gd")
const ChestArtScript := preload("res://scripts/chest_art.gd")
const BushScript := preload("res://scripts/ayi_bush.gd")

enum Mode { CHAR, WEAPON, PET, SPIRIT, IDLE }

const START_WAIT := 0.7
const FACE_TIME := 0.08
const HOME_TOLERANCE := 4.0
const HOME_SOFT := 24.0
const FORWARD_STOP := 30.0
const HOME_MAX_TIME := 1.6
const TRIGGER_MAX := 5.0
const ACTIVE_MIN := 1.4
const ACTIVE_MAX := 4.5
const AFTER_SKILL := 0.6
const LOOP_PAUSE := 1.2
const HOLD_SEC := 0.9
const SPIRIT_EVERY := 4.0
const SAFE_HP := 0.3
const SAFE_REFILL := 0.7
const CIRCLE_R := 36.0
const CIRCLE_LEAD := 0.9
const STEP_BACK_SEC := 0.45
const PATH_REACH := 34.0
const STORY_FLOOR := 0.3
const STORY_HOLD := 999.0
const STORY_PROP := &"gosteri_dekor"
const XP_SHOWN := 0.01
const ULT_WAIT := 0.5
const POUNCE_WAIT := 0.9
const CHEST_SIDE := Vector2(30.0, 8.0)
const CHEST_RISE := 14.0
const CHEST_FLY := 0.45
const SEVK_COLOR := Color(1.0, 0.75, 0.4)

var mode: int = Mode.CHAR
var slots: Array = ["skill", "skill2", "skill3"]
var char_id: int = 0
var set_idx: int = 0
var player: Node2D = null
var foes: Node = null
var ally: Node2D = null
var dummies: Array = []
var home: Vector2 = Vector2.ZERO
var face_dir: Vector2 = Vector2.RIGHT
var spirit: String = ""
var pet: String = ""
var weapon_entry: Dictionary = {}
var story: Dictionary = {}

var _move: Vector2 = Vector2.ZERO
var _press_frame: Dictionary = {}
var _held_until: Dictionary = {}
var _step: int = 0
var _slot_i: int = 0
var _t: float = 0.0
var _pressed_again: bool = false
var _cfg: Dictionary = {}
var _face: Vector2 = Vector2.RIGHT
var _presses_left: int = 0
var _chain_i: int = 0
var _path_i: int = 0
var _next_press_t: float = 0.0
var _shield_set: bool = false
var _aim_vec: Vector2 = Vector2.ZERO
var _aim_frame: int = -1
var _scene_done: bool = false
var _story_i: int = -1
var _story_go: Vector2 = Vector2.ZERO
var _story_circle: bool = false
var _story_boosted: bool = false
var _story_checks: Array = []
var _story_bush: Node2D = null
var _bond_on: bool = false
var _bond_me: float = 0.0
var _bond_ally: float = 0.0


func move_vector() -> Vector2:
	if (mode == Mode.CHAR or not story.is_empty()) and Engine.get_physics_frames() == _aim_frame:
		return _aim_vec
	return _move


func just_pressed(action: StringName) -> bool:
	return int(_press_frame.get(String(action), -1)) == Engine.get_physics_frames()


func held(action: StringName) -> bool:
	return Time.get_ticks_msec() < int(_held_until.get(String(action), 0))


func spirit_id() -> String:
	return spirit


func pet_kind() -> String:
	return pet


func _ready() -> void:
	process_physics_priority = -10


func _press(action: String, hold: float = HOLD_SEC, aim: Vector2 = Vector2.ZERO) -> void:
	if is_instance_valid(player) and story.is_empty():
		player.set("item_shield_hp", player.get("item_shield_max"))
	_press_frame[action] = Engine.get_physics_frames() + 1
	_aim_vec = _aim_dir() if aim == Vector2.ZERO else aim
	_aim_frame = Engine.get_physics_frames() + 1
	_held_until[action] = Time.get_ticks_msec() + int(hold * 1000.0)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		_move = Vector2.ZERO
		return
	_keep_alive()
	_t += delta
	if not story.is_empty():
		_tick_story()
		return
	match mode:
		Mode.CHAR:
			_tick_char()
		Mode.SPIRIT:
			_tick_spirit()
		_:
			_tick_idle()


func _keep_alive() -> void:
	var mh: float = float(player.get("max_health"))
	if not story.is_empty():
		var low: float = mh * float(story.get("taban", STORY_FLOOR))
		if float(player.get("health")) < low:
			_set_health(low / maxf(mh, 1.0))
		return
	if mh > 0.0 and float(player.get("health")) < mh * SAFE_HP:
		player.set("health", mh * SAFE_REFILL)


func _tick_idle() -> void:
	_move = _toward_home()
	if _move == Vector2.ZERO and str(player.get("facing")) != _facing_name(face_dir):
		_move = face_dir * 0.2


func _tick_spirit() -> void:
	_tick_idle()
	if _t < SPIRIT_EVERY and _step > 0:
		return
	_step = 1
	_t = 0.0
	if str(player.get("spirit_state")) == "cooldown":
		player.set("spirit_timer", 0.0)
	_press("skill4")


func _tick_story() -> void:
	if _story_i < 0:
		_story_begin()
	var steps: Array = story.get("adimlar", [])
	while _story_i < steps.size() and _t >= float(steps[_story_i][0]):
		_story_do(steps[_story_i])
		_story_i += 1
	for k in range(_story_checks.size() - 1, -1, -1):
		if _t >= float(_story_checks[k][0]):
			var then: Callable = _story_checks[k][1]
			_story_checks.remove_at(k)
			then.call()
	if _bond_on:
		_tick_bond()
	if _story_circle:
		_move = _circle_dir()
	else:
		_move = _toward_home()
		if _move == Vector2.ZERO and str(player.get("facing")) != _facing_name(face_dir):
			_move = face_dir * 0.2
	if _t >= float(story.get("sure", 8.0)):
		_story_i = -1


func _story_begin() -> void:
	_story_i = 0
	_t = 0.0
	_story_go = story.get("yer", Vector2.ZERO)
	_story_circle = false
	if player.global_position.distance_to(home + _story_go) > HOME_SOFT:
		player.global_position = home + _story_go
		player.call("reset_physics_interpolation")
	_story_checks.clear()
	_reset_spirit()
	if not _story_boosted:
		_story_boosted = true
		player.set("damage_bonus", float(player.get("damage_bonus")) + float(story.get("guc", 0.0)))
		player.set("crit_chance_bonus", float(player.get("crit_chance_bonus")) + float(story.get("kritik", 0.0)))
		player.call("_apply_weapon_bonuses")
		if foes != null and is_instance_valid(foes):
			foes.connect("fell", _on_foe_fell)
	_set_health(float(story.get("can", 1.0)))
	_set_shield(float(story.get("kalkan", 1.0)))
	player.set("_mana_show_timer", 0.0)
	for orb: Node in get_tree().get_nodes_in_group("xp_orbs"):
		orb.queue_free()
	if is_instance_valid(_story_bush):
		_story_bush.call("leave")
	_story_bush = null
	if is_instance_valid(ally):
		ally.set("guarded", false)
		ally.set("health", float(ally.get("max_health")))
		ally.call("wound", float(story.get("m_can", 1.0)), float(story.get("m_kalkan", 1.0)))
	if foes != null and is_instance_valid(foes):
		foes.call("restage", story.get("yaratik", []), home, float(story.get("yaratik_can", 1.0)),
				float(story.get("yaratik_hasar", 1.0)))
	if story.has("sevk"):
		player.set("_savas_sevki_stacks", int(story["sevk"]))
		player.set("_savas_sevki_conversions", 0)
	_pet_wait(STORY_HOLD)


func _story_do(step: Array) -> void:
	match str(step[1]):
		"bas":
			_reset_spirit()
			_press("skill4", HOLD_SEC, step[2] if step.size() > 2 else Vector2.ZERO)
			_share_with_ally()
		"can":
			_set_health(float(step[2]))
		"kalkan":
			_set_shield(float(step[2]))
		"kalkan_ver":
			player.call("heal_shield", float(player.get("item_shield_max")) * float(step[2]))
		"git":
			_story_circle = false
			_story_go = step[2]
		"dolas":
			_story_circle = true
		"evcil":
			_pet_wait(0.0)
		"evcil_can":
			var bear: Variant = player.get("ayi_pet")
			if is_instance_valid(bear):
				(bear as Node).set("health", float((bear as Node).get("max_health")) * float(step[2]))
				(bear as Node).call("_scare")
		"ulti":
			_ready_slot("skill3")
			_press("skill3")
			_story_checks.append([_t + ULT_WAIT, _ult_fallback])
		"yetenek":
			_ready_slot(str(step[2]))
			_press(str(step[2]))
			_story_checks.append([_t + POUNCE_WAIT, _pounce_fallback])
		"xp":
			for off: Vector2 in step[2]:
				_drop_orb(home + off)
		"altin":
			_gold_income()
		"sandik":
			_chest_gift()
		"cali":
			_story_bush = BushScript.new()
			_story_bush.add_to_group(STORY_PROP)
			get_parent().add_child(_story_bush)
			_story_bush.global_position = home + (step[2] as Vector2)
		"topla":
			var act: Object = _pet_act()
			if act != null:
				act.set("_spot", home + (step[2] as Vector2))
				act.call("_enter", 1)
		"sepet":
			var rabbit: Object = _pet_act()
			if rabbit != null:
				rabbit.set("basket", [str(step[2])])
				rabbit.set("_gift_cd", 0.0)
		"bag":
			_open_bond()


func _circle_dir() -> Vector2:
	var rel: Vector2 = player.global_position - home
	var a: float = rel.angle() if rel.length() > 1.0 else 0.0
	var d: Vector2 = home + Vector2.from_angle(a + CIRCLE_LEAD) * CIRCLE_R - player.global_position
	return d.normalized() if d.length() > 0.5 else Vector2.ZERO


func _set_health(ratio: float) -> void:
	player.set("health", float(player.get("max_health")) * ratio)
	player.emit_signal("health_changed", player.get("health"), player.get("max_health"))


func _set_shield(ratio: float) -> void:
	player.set("item_shield_hp", float(player.get("item_shield_max")) * ratio)
	player.emit_signal("item_shield_changed", player.get("item_shield_hp"), player.get("item_shield_max"))


func _reset_spirit() -> void:
	_bond_on = false
	if str(player.get("spirit_state")) == "active":
		player.call("_spirit_end_active")
	player.set("spirit_state", "ready")
	player.set("spirit_timer", 0.0)
	player.set("_toplayici_timer", STORY_HOLD)
	player.set("_spirit_para_timer", STORY_HOLD)
	EnemyTimeScript.stop()


func _share_with_ally() -> void:
	if not is_instance_valid(ally):
		return
	match spirit:
		SpiritualSkillsScript.CAN:
			ally.call("heal", float(ally.get("max_health")) * SpiritualSkillsScript.CAN_HEAL_PERCENT)
			ally.call("heal_shield", float(ally.get("item_shield_max")) * SpiritualSkillsScript.CAN_SHIELD_PERCENT)
			ally.add_child(FxSpiritCanScene.instantiate())
			ally.set("guarded", true)
			_story_checks.append([_t + SpiritualSkillsScript.CAN_INVULN_TIME, func() -> void: ally.set("guarded", false)])
		SpiritualSkillsScript.HUCUM:
			FxSpiritHucumScript.apply_to(ally, false)


func _pet_act() -> Object:
	var sp: Node = player.get_node_or_null("BasitEvcil")
	return sp.get("act") if sp != null else null


func _pet_wait(sec: float) -> void:
	var act: Object = _pet_act()
	if act != null:
		if "timer" in act:
			act.set("timer", sec)
		if sec <= 0.0 and "_wait" in act:
			act.set("_wait", STORY_HOLD)
		if "cooldown" in act:
			act.set("cooldown", sec)
	for path: String in ["Peri", "Slime", "Hayalet"]:
		var n: Node = player.get_node_or_null(path)
		if n != null:
			n.set("_cooldown", sec)
	var bear: Variant = player.get("ayi_pet")
	if sec <= 0.0 and is_instance_valid(bear):
		(bear as Node).set("_cooldown", 0.0)


func _ult_fallback() -> void:
	var witch: Node = player.get_node_or_null("Slime")
	if witch != null and not bool(witch.call("is_casting")):
		witch.call("on_owner_ult")


func _pounce_fallback() -> void:
	var cat: Variant = player.get("dovuscu_pet")
	if not is_instance_valid(cat) or not bool((cat as Node).call("is_armed", "q")):
		return
	var far: Node2D = null
	for d: Variant in dummies:
		if is_instance_valid(d) and (far == null or (d as Node2D).position.x > far.position.x):
			far = d
	if far != null:
		(cat as Node).call("on_skill_hit", far, "q")


func _drop_orb(at: Vector2) -> void:
	var orb: Node2D = XpOrbScene.instantiate()
	orb.set("xp_value", XP_SHOWN)
	orb.set("xp_tier", 1 + randi() % 3)
	orb.position = at
	get_parent().add_child(orb)


func _gold_income() -> void:
	GameManager.gold += SpiritualSkillsScript.PARA_GOLD
	var text: String = "+%d" % SpiritualSkillsScript.PARA_GOLD
	var ft: Node = FloatingTextScene.instantiate()
	get_parent().add_child(ft)
	ft.set("follow_target", player)
	ft.set("follow_offset", Vector2(0.0, -34.0))
	ft.call("setup", text, KillGoldScript.TEXT_COLOR)
	KillGoldScript._add_coin_icon(ft, text)
	KillGoldScript.play_sound_at(get_tree(), player.global_position)


func _chest_gift() -> void:
	var genie: Node2D = player.get_node_or_null("BasitEvcil") as Node2D
	if genie == null:
		return
	var box := Sprite2D.new()
	box.add_to_group(STORY_PROP)
	box.texture = ChestArtScript.sheet(false)
	box.hframes = ChestArtScript.FRAME_COUNT
	box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	box.scale = Vector2.ZERO
	box.z_index = 6
	get_parent().add_child(box)
	var beside: Vector2 = genie.global_position + CHEST_SIDE
	box.global_position = beside
	var tw: Tween = box.create_tween()
	tw.tween_property(box, "scale", Vector2.ONE * ChestArtScript.TEXEL, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(box, "global_position", beside + Vector2(0.0, -CHEST_RISE), 0.3).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.7)
	tw.tween_property(box, "global_position", player.global_position + Vector2(0.0, -14.0), CHEST_FLY).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(box, "scale", Vector2.ONE * ChestArtScript.TEXEL * 0.4, CHEST_FLY)
	tw.tween_callback(box.queue_free)


func _on_foe_fell(_pos: Vector2) -> void:
	if not story.has("sevk") or not is_instance_valid(player):
		return
	var need: int = SpiritualSkillsScript.savas_sevki_threshold(int(player.get("_savas_sevki_conversions")))
	var have: int = int(player.get("_savas_sevki_stacks")) + SpiritualSkillsScript.SAVAS_SEVKI_KILL_STACK
	player.call("_spawn_floating_text", "%d/%d" % [have, need], SEVK_COLOR, false, -44.0)
	player.call("_savas_sevki_add", SpiritualSkillsScript.SAVAS_SEVKI_KILL_STACK)


func _open_bond() -> void:
	if not is_instance_valid(ally):
		return
	player.call("_spirit_begin_active", SpiritualSkillsScript.KALKAN_BAGI_ACTIVE_CAP, SpiritualSkillsScript.KALKAN_BAGI_COOLDOWN)
	player.call("receive_kalkan_bagi_bond", int(ally.get("peer_id")), true)
	player.call("_spawn_burst", Color(0.4, 0.75, 1.0))
	player.call("_spirit_play_sound", str(SpiritualSkillsScript.get_def(SpiritualSkillsScript.KALKAN_BAGI).get("sound", "")))
	_bond_on = true
	_bond_me = float(player.get("item_shield_hp"))
	_bond_ally = float(ally.get("item_shield_hp"))


func _tick_bond() -> void:
	var me: float = float(player.get("item_shield_hp"))
	var other: float = float(ally.get("item_shield_hp"))
	var from_me: float = _bond_part(me - _bond_me, other < me)
	var from_ally: float = _bond_part(other - _bond_ally, me < other)
	if from_me != 0.0:
		ally.set("item_shield_hp", clampf(other + from_me, 0.0, float(ally.get("item_shield_max"))))
		_bond_pulse(true)
	if from_ally != 0.0:
		_set_shield(clampf(me + from_ally, 0.0, float(player.get("item_shield_max"))) / maxf(1.0, float(player.get("item_shield_max"))))
		_bond_pulse(false)
	_bond_me = float(player.get("item_shield_hp"))
	_bond_ally = float(ally.get("item_shield_hp"))


static func _bond_part(change: float, partner_weaker: bool) -> float:
	if absf(change) < 1.0:
		return 0.0
	return change * (SpiritualSkillsScript.KALKAN_BAGI_WEAKER_GAIN_RATIO if change > 0.0 and partner_weaker else SpiritualSkillsScript.KALKAN_BAGI_MIRROR_RATIO)


func _bond_pulse(from_me: bool) -> void:
	var fx: Variant = player.get("_kalkan_bagi_link_fx")
	if is_instance_valid(fx):
		(fx as Node).call("pulse_from", int((fx as Node).call("_owner_peer_id")) if from_me else int(ally.get("peer_id")))


func _tick_char() -> void:
	if is_instance_valid(ally):
		ally.set("guarded", not (ScenesScript.needs_ally(_cfg) and (_step == 4 or (_step == 3 and _t >= FACE_TIME))))
	match _step:
		0:
			_move = Vector2.ZERO
			if _t >= START_WAIT:
				_next(1)
		1:
			if not _slot_available(slots[_slot_i]):
				_advance_slot()
				return
			_cfg = ScenesScript.for_slot(char_id, slots[_slot_i], set_idx)
			_apply_scene()
			_sync_weapon(slots[_slot_i])
			_move = _toward_home()
			if _move == Vector2.ZERO or _t >= HOME_MAX_TIME:
				_move = Vector2.ZERO
				_prepare()
				_next(2)
		2:
			_move = Vector2.ZERO
			if _triggered() or _t >= TRIGGER_MAX:
				_path_i = 0
				_face = _path_dir() if _cfg.has("yol") else _aim_dir()
				_next(3)
		3:
			_move = _face
			if _t >= FACE_TIME:
				_move = Vector2.ZERO
				_ready_slot(slots[_slot_i])
				_press(slots[_slot_i], float(_cfg.get("tut", HOLD_SEC)))
				_path_i = 0
				if _cfg.has("yol"):
					_aim_vec = _path_dir()
				_presses_left = int(_cfg.get("tekrar", 1)) - 1
				_next_press_t = float(_cfg.get("sure", 1.5)) / float(maxi(1, int(_cfg.get("tekrar", 1))))
				_pressed_again = false
				_chain_i = 0
				_shield_set = false
				_next(4)
		4:
			_tick_active()
		5:
			_move = Vector2.ZERO if str(_cfg.get("hareket", "")) == "cekil" else _toward_home()
			if _t >= AFTER_SKILL:
				_advance_slot()
		6:
			_move = _toward_home()
			if _t >= LOOP_PAUSE:
				_slot_i = 0
				_scene_done = false
				_reset_forms()
				_next(1)


func _tick_active() -> void:
	var slot: String = slots[_slot_i]
	var sure: float = float(_cfg.get("sure", 0.0))
	_move = _pattern(str(_cfg.get("hareket", "dur")), sure)
	if not _shield_set and _cfg.has("kalkan") and _t >= 0.1:
		_shield_set = true
		player.set("item_shield_hp", float(player.get("item_shield_max")) * float(_cfg["kalkan"]))
	if _presses_left > 0 and _t >= _next_press_t:
		_presses_left -= 1
		_next_press_t += float(_cfg.get("sure", 1.5)) / float(maxi(1, int(_cfg.get("tekrar", 1))))
		_ready_slot(slot)
		_press(slot)
	var chain: Array = _cfg.get("dizi", [])
	while _chain_i < chain.size() and _t >= float(chain[_chain_i][0]):
		var link: Array = chain[_chain_i]
		_chain_i += 1
		_ready_slot(str(link[1]))
		_press(str(link[1]))
		if link.size() > 2:
			_aim_vec = link[2]
	var st: String = _slot_state(slot)
	var again: bool = bool(_cfg.get("ikinci", false)) and not _pressed_again
	if sure > 0.0:
		if _t >= maxf(sure, ACTIVE_MIN) or _path_done():
			if again:
				_pressed_again = true
				_press(slot)
			_end_active()
	elif (_t >= ACTIVE_MIN and st != "active") or _t >= ACTIVE_MAX:
		if again and st == "active":
			_pressed_again = true
			_press(slot)
		_end_active()


func _reset_forms() -> void:
	if bool(player.get("_shaman_golem_active")):
		player.call("_cancel_active_skill3_early")


func _end_active() -> void:
	_move = Vector2.ZERO
	_next(5)


func _pattern(kind: String, sure: float) -> Vector2:
	var span: float = sure if sure > 0.0 else 2.0
	match kind:
		"ileri":
			if _t >= span * 0.6:
				return _toward_home()
			var e: Node2D = _nearest_target()
			if e == null:
				return face_dir
			var to: Vector2 = e.global_position - player.global_position
			if to.length() <= FORWARD_STOP or to.dot(_face) <= 0.0:
				return Vector2.ZERO
			return to.normalized()
		"geri":
			return Vector2(-1.0, 0.25).normalized() if _t < span else Vector2.ZERO
		"dolas":
			if _t >= span:
				return _toward_home()
			var rel: Vector2 = player.global_position - home
			var a: float = rel.angle() if rel.length() > 1.0 else 0.0
			var target: Vector2 = home + Vector2.from_angle(a + CIRCLE_LEAD) * CIRCLE_R
			var d: Vector2 = target - player.global_position
			return d.normalized() if d.length() > 0.5 else Vector2.ZERO
		"yol":
			return _path_dir()
		"hedef":
			return _aim_dir() if _t < span else Vector2.ZERO
		"cekil":
			return -face_dir if _t < STEP_BACK_SEC else Vector2.ZERO
	return Vector2.ZERO


func _path_dir() -> Vector2:
	var path: Array = _cfg.get("yol", [])
	while _path_i < path.size():
		var d: Vector2 = home + (path[_path_i] as Vector2) - player.global_position
		if d.length() > PATH_REACH:
			return d.normalized()
		_path_i += 1
	return Vector2.ZERO


func _path_done() -> bool:
	return _cfg.has("yol") and _path_i >= (_cfg["yol"] as Array).size()


func _prepare() -> void:
	var mh: float = float(player.get("max_health"))
	if _cfg.has("yara") and mh > 0.0:
		player.set("health", mh * float(_cfg["yara"]))
	if bool(_cfg.get("tazele", false)) and is_instance_valid(foes):
		foes.call("refill")
	if is_instance_valid(ally) and ally.has_method("wound"):
		ally.call("wound", float(_cfg.get("m_yara", 1.0)), 1.0 if not _cfg.has("m_yara") else 0.5)
	if _cfg.has("ruh") and "necro_souls" in player:
		player.set("necro_souls", maxi(int(player.get("necro_souls")), int(_cfg["ruh"])))


func _apply_scene() -> void:
	if _scene_done:
		return
	_scene_done = true
	var plan: Dictionary = ScenesScript.scene_of(_cfg)
	var host: Node = get_parent()
	for d: Variant in dummies:
		if not is_instance_valid(d):
			continue
		var inside: bool = (d as Node).get_parent() != null
		if bool(plan["kukla"]) and not inside and host != null:
			host.add_child(d as Node)
		elif not bool(plan["kukla"]) and inside:
			(d as Node).get_parent().remove_child(d as Node)
	if is_instance_valid(ally) and ally.has_method("appear"):
		ally.call("appear", ScenesScript.needs_ally(_cfg))
	if foes != null and is_instance_valid(foes):
		foes.call("set_scene", plan["foes"], float(plan["hp"]))


func _exit_tree() -> void:
	for d: Variant in dummies:
		if is_instance_valid(d) and (d as Node).get_parent() == null:
			(d as Node).free()


func _triggered() -> bool:
	var r: float = float(_cfg.get("yakin", 0.0))
	if r <= 0.0 or foes == null or not is_instance_valid(foes):
		return true
	var focus: Vector2 = player.global_position
	if ScenesScript.needs_ally(_cfg) and is_instance_valid(ally):
		focus = ally.global_position
	return float(foes.call("nearest_dist", focus)) <= r


func _aim_dir() -> Vector2:
	var e: Node2D = _nearest_target()
	if e == null:
		return face_dir
	var d: Vector2 = EnemyAim.point(e) - player.global_position
	return d.normalized() if d.length() > 1.0 else face_dir


func _nearest_foe() -> Node2D:
	if foes == null or not is_instance_valid(foes):
		return null
	return foes.call("nearest", player.global_position) as Node2D


func _nearest_target() -> Node2D:
	var e: Node2D = _nearest_foe()
	if e != null or not is_instance_valid(player):
		return e
	var best_d: float = INF
	for d: Variant in dummies:
		if is_instance_valid(d) and (d as Node2D).is_inside_tree():
			var dd: float = player.global_position.distance_squared_to((d as Node2D).global_position)
			if dd < best_d:
				best_d = dd
				e = d
	return e


func _next(step: int) -> void:
	_step = step
	_t = 0.0


func _advance_slot() -> void:
	_scene_done = false
	_slot_i += 1
	if _slot_i >= slots.size():
		_slot_i = 0
		_next(6)
	else:
		_next(1)


func _slot_available(slot: String) -> bool:
	if slot == "skill3" and int(player.call("get_skill3_id")) == 0:
		return false
	if slot == "skill2" and int(player.call("get_skill2_id")) == 0:
		return false
	return bool(player.call("is_skill_slot_unlocked", slot))


func _slot_state(slot: String) -> String:
	return str(player.get({"skill": "skill_state", "skill2": "skill2_state", "skill3": "skill3_state"}[slot]))


func _ready_slot(slot: String) -> void:
	player.call("_evo_reset_cooldown", slot)
	if "_buyucu_variation_cooldowns" in player:
		var cds: Array = player.get("_buyucu_variation_cooldowns")
		for i in range(cds.size()):
			cds[i] = 0.0
		player.set("_buyucu_variation_cooldowns", cds)
	for v: String in _charge_caps():
		if v in player:
			player.set(v, maxi(int(player.get(v)), int(_charge_caps()[v])))


func _charge_caps() -> Dictionary:
	return {
		"korsan_bomb_charges": 3,
		"korsan_leap_charges": KorsanLeapScript.MAX_CHARGES,
		"assasin_dash2_charges": 2,
		"cadi_r_charges": CadiMathScript.R_MAX_CHARGES,
		"pembe_q_charges": PembeMathScript.Q_MAX_CHARGES,
	}


func _sync_weapon(slot: String) -> void:
	if weapon_entry.is_empty() or player == null or not is_instance_valid(player):
		return
	var want: bool = ScenesScript.wants_weapon(char_id, slot)
	var has: bool = not GameManager.owned_weapons.is_empty()
	if want and not has:
		player.call("return_weapon_from_stand", weapon_entry.duplicate(true))
	elif has and not want:
		player.call("take_weapon_for_stand", 0)


func _toward_home() -> Vector2:
	var spot: Vector2 = home
	if not story.is_empty():
		spot += _story_go
	elif mode == Mode.CHAR:
		spot += _cfg.get("yer", Vector2.ZERO) as Vector2
	var d: Vector2 = spot - player.global_position
	var dist: float = d.length()
	if dist <= HOME_TOLERANCE:
		return Vector2.ZERO
	if dist < HOME_SOFT:
		return d / HOME_SOFT
	return d / dist


func _facing_name(v: Vector2) -> String:
	if absf(v.x) >= absf(v.y):
		return "right" if v.x > 0.0 else "left"
	return "down" if v.y > 0.0 else "up"
