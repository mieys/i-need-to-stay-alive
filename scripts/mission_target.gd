extends CharacterBody2D


signal died(target: Node)

const BalanceLogScript := preload("res://scripts/balance_log.gd")
const DamageNumbersScript := preload("res://scripts/damage_numbers.gd")
const OverheadBarScript := preload("res://scripts/overhead_bar.gd")

const STATE_INTERVAL := 0.15
const STATE_HEARTBEAT := 1.0
const ELEMENT_DOT_TICK := 1.0
const BLEED_FOREVER := 9999.0
const DMG_MAX_LIVE := 5
const SHIELD_ABSORB_RATIO := 0.8
const NET_SMOOTHING := 12.0
const NET_SNAP_DISTANCE := 200.0
const CROWD_HEALTH := 0.75
const STRUCTURE_HIT_SHARE := 0.015

var mission_id: int = 0
var target_index: int = 0
var is_dead: bool = false
var locked: bool = false
var is_boss: bool = false
var percent_hit_capped: bool = true
var hit_cap_share: float = 0.0
var _hit_room: float = 0.0
var health: float = 100.0
var max_health: float = 100.0
var shield: float = 0.0
var max_shield: float = 0.0
var damage_bonus: float = 0.0
var block_radius: float = 0.0
var bar_offset: float = -30.0
var dmg_spawn_offset: Vector2 = Vector2(0, -36)
var _body_radius: float = 16.0
var _is_host_simulated: bool = true
var _overhead_bar: CanvasItem = null
var _state_acc: float = 0.0
var _heartbeat_acc: float = 0.0
var _state_dirty: bool = true
var _moving: bool = false
var _net_pos: Vector2 = Vector2.ZERO
var _has_net_pos: bool = false
var _dmg_ids: Array[int] = []
var _dots: Dictionary = {}
var _dot_timer: float = ELEMENT_DOT_TICK
var _stun_until_msec: int = 0
var _frozen_until_msec: int = 0
var _refreeze_ready_msec: int = 0
var _slow_pct: float = 0.0
var _slow_until_msec: int = 0
var mark_stacks: int = 0
var _mark_until_msec: int = 0


func setup(mid: int, idx: int, p_max_health: float, p_max_shield: float, simulated: bool) -> void:
	mission_id = mid
	target_index = idx
	_is_host_simulated = simulated
	max_health = maxf(1.0, p_max_health)
	health = max_health
	max_shield = maxf(0.0, p_max_shield)
	shield = max_shield
	_hit_room = _hit_room_max()
	_refresh_bar()


func _hit_room_max() -> float:
	return (max_health + max_shield) * hit_cap_share


func _clip_hit(amount: float) -> float:
	return amount if hit_cap_share <= 0.0 else minf(amount, _hit_room)


func _refill_hit_room(delta: float) -> void:
	if hit_cap_share > 0.0:
		_hit_room = minf(_hit_room_max(), _hit_room + _hit_room_max() * delta)


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("mission_copies")
	add_to_group("mission_targets")
	collision_layer = 4
	collision_mask = 0
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = _body_radius
	shape.shape = circle
	add_child(shape)
	_build_visual()
	_overhead_bar = _make_bar()
	add_child(_overhead_bar)
	_overhead_bar.visible = true
	_place_bar()
	_refresh_bar()
	if block_radius > 0.0:
		add_to_group("move_blockers")
	NetworkManager.world_event_target_state.connect(_on_net_state)
	NetworkManager.world_event_target_dead.connect(_on_net_dead)
	NetworkManager.world_event_target_damage_requested.connect(_on_remote_damage)


func _make_bar() -> CanvasItem:
	var bar := Node2D.new()
	bar.set_script(OverheadBarScript)
	return bar


func _place_bar() -> void:
	_overhead_bar.call("set_offset", bar_offset)


func _shield_share() -> float:
	return SHIELD_ABSORB_RATIO


func _build_visual() -> void:
	pass


func _host_tick(_delta: float) -> void:
	pass


func _on_death_fx() -> void:
	pass


func set_locked(on: bool) -> void:
	if locked == on or is_dead:
		return
	locked = on
	for g: StringName in [&"enemies", &"mission_copies"]:
		if on:
			remove_from_group(g)
		else:
			add_to_group(g)
	collision_layer = 0 if on else 4
	if _overhead_bar != null:
		_overhead_bar.visible = not on


func set_ratio(ratio: float) -> void:
	health = max_health * clampf(ratio, 0.01, 1.0)
	_state_dirty = true
	_refresh_bar()


static func crowd_mult(players: int) -> float:
	return 1.0 + CROWD_HEALTH * float(maxi(players, 1) - 1)


static func crowd() -> int:
	return maxi(1, NetworkManager.lobby_players.size()) if NetworkManager.net_active_scene() else 1


func is_host_simulated() -> bool:
	return _is_host_simulated


func block_center() -> Vector2:
	return global_position


func get_overhead_bar_offset() -> float:
	return bar_offset


func _refresh_bar() -> void:
	if _overhead_bar:
		_overhead_bar.call("set_health", health, max_health)
		_overhead_bar.call("set_shield", shield, max_shield)


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	_refill_hit_room(delta)
	_process_dots(delta)
	if not _is_host_simulated:
		if _moving and _has_net_pos:
			if global_position.distance_to(_net_pos) > NET_SNAP_DISTANCE:
				global_position = _net_pos
			else:
				global_position = global_position.lerp(_net_pos, 1.0 - exp(-NET_SMOOTHING * delta))
		return
	_host_tick(delta)
	if is_dead:
		return
	_sync_state(delta)


func _sync_state(delta: float) -> void:
	if not NetworkManager.net_active(self):
		return
	_state_acc += delta
	_heartbeat_acc += delta
	var due: bool = (_state_dirty or _moving) and _state_acc >= STATE_INTERVAL
	if not due and _heartbeat_acc < STATE_HEARTBEAT:
		return
	_state_acc = 0.0
	_heartbeat_acc = 0.0
	_state_dirty = false
	NetworkManager.broadcast_world_event_target_state.rpc(mission_id, target_index, global_position,
			health / maxf(max_health, 1.0), (shield / max_shield) if max_shield > 0.0 else 0.0)


func take_damage(amount: float, is_crit: bool = false, _shield_pen_percent: float = 0.0, is_area: bool = false) -> void:
	var bl_src: String = BalanceLogScript.take_src()
	if is_dead or locked or amount <= 0.0 or not is_inside_tree():
		return
	var landed: float = _clip_hit(amount)
	_credit_local_dealer(landed, is_crit, is_area, bl_src)
	if not _is_host_simulated:
		if hit_cap_share > 0.0:
			_hit_room -= landed
		if landed > 0.0 and NetworkManager.net_active(self):
			NetworkManager.request_world_event_target_damage.rpc_id(NetworkManager._host_peer_id(), mission_id, target_index, landed)
		return
	_apply_hit(landed if landed > 0.0 else amount)


func take_damage_host(amount: float, _is_crit: bool = false, _shield_pen_percent: float = 0.0, _attacker_id: int = 0) -> void:
	if _is_host_simulated:
		_apply_hit(amount)


func _apply_hit(amount: float) -> void:
	if is_dead or locked or amount <= 0.0:
		return
	var dmg: float = _clip_hit(amount)
	if dmg <= 0.0:
		_on_hit_host(amount)
		return
	if hit_cap_share > 0.0:
		_hit_room -= dmg
	if shield > 0.0:
		var absorbed: float = minf(shield, dmg * _shield_share())
		shield -= absorbed
		dmg -= absorbed
	health = maxf(0.0, health - dmg)
	_state_dirty = true
	_refresh_bar()
	_on_hit_host(amount)
	if health <= 0.0:
		_die()


func _on_hit_host(_amount: float) -> void:
	pass


func _die() -> void:
	if is_dead:
		return
	is_dead = true
	if _is_host_simulated and NetworkManager.net_active(self):
		NetworkManager.broadcast_world_event_target_dead.rpc(mission_id, target_index, false)
	died.emit(self)
	_on_death_fx()
	queue_free()


func vanish() -> void:
	if is_dead:
		return
	if _is_host_simulated and NetworkManager.net_active(self):
		NetworkManager.broadcast_world_event_target_dead.rpc(mission_id, target_index, true)
	is_dead = true
	_on_vanish_fx()
	queue_free()


func _on_vanish_fx() -> void:
	pass


static func calibrate_hp(tree: SceneTree) -> float:
	if tree == null:
		return 0.0
	var hp_sum: float = 0.0
	var n: int = 0
	for e: Node in tree.get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.get("is_dead") == true or e.get("is_boss") == true or e.is_in_group("summons") \
				or e.is_in_group("guards") or e.is_in_group("mission_copies"):
			continue
		var mh: float = float(e.get("max_health")) if e.get("max_health") != null else 0.0
		if mh <= 0.0:
			continue
		hp_sum += mh
		n += 1
		if n >= 60:
			break
	return hp_sum / float(n) if n > 0 else 0.0


const BURST_FRAMES := preload("res://assets/fx/enchant/crystal_burst_frames.tres")


static func spawn_burst(tree: SceneTree, pos: Vector2, tint: Color, scale_k: float = 1.0) -> void:
	if tree == null or tree.current_scene == null:
		return
	var a := AnimatedSprite2D.new()
	a.sprite_frames = BURST_FRAMES
	a.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	a.modulate = tint
	a.scale = Vector2.ONE * scale_k
	a.z_index = 5
	a.position = pos
	tree.current_scene.add_child(a)
	a.animation_finished.connect(a.queue_free)
	a.play(&"play")


static func spawn_fading_sprite(tree: SceneTree, pos: Vector2, tex: Texture2D, hframes: int, frame: int, offset: Vector2, hold: float, fade: float) -> void:
	if tree == null or tree.current_scene == null or tex == null:
		return
	var s := Sprite2D.new()
	s.texture = tex
	s.hframes = hframes
	s.frame = frame
	s.offset = offset
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.position = pos
	tree.current_scene.add_child(s)
	var tw := s.create_tween()
	tw.tween_interval(hold)
	tw.tween_property(s, "modulate:a", 0.0, fade)
	tw.tween_callback(s.queue_free)


func _credit_local_dealer(shown: float, is_crit: bool, is_area: bool, bl_src: String) -> void:
	if shown <= 0.0:
		return
	var dealer: Node = get_tree().get_first_node_in_group("player")
	if dealer:
		if "match_damage_dealt" in dealer:
			dealer.match_damage_dealt += shown
			BalanceLogScript.on_hit(bl_src, shown, is_crit)
		if dealer.has_method("on_dealer_hit"):
			dealer.on_dealer_hit(shown, is_area)
	if not UISound.damage_number_allowed(is_crit):
		return
	var dn = DamageNumbersScript.get_instance(get_tree())
	if dn == null:
		return
	var kind: int = DamageNumbersScript.KIND_CRIT if is_crit else DamageNumbersScript.KIND_HIT
	dn.spawn_hit(self, global_position + dmg_spawn_offset, int(round(shown)), kind, _dmg_ids, DMG_MAX_LIVE, max_health)


func _on_remote_damage(mid: int, idx: int, amount: float) -> void:
	if not _is_host_simulated or mid != mission_id or idx != target_index:
		return
	_apply_hit(amount)


func _on_net_state(mid: int, idx: int, pos: Vector2, health_ratio: float, shield_ratio: float) -> void:
	if _is_host_simulated or is_dead or mid != mission_id or idx != target_index:
		return
	if not _has_net_pos or (not _moving and global_position.distance_to(pos) > 0.5):
		global_position = pos
	_net_pos = pos
	_has_net_pos = true
	health = max_health * clampf(health_ratio, 0.0, 1.0)
	shield = max_shield * clampf(shield_ratio, 0.0, 1.0)
	_refresh_bar()


func _on_net_dead(mid: int, idx: int, vanished: bool) -> void:
	if _is_host_simulated or is_dead or mid != mission_id or idx != target_index:
		return
	if vanished:
		vanish()
		return
	is_dead = true
	died.emit(self)
	_on_death_fx()
	queue_free()


func apply_element(kind: String, p: Dictionary) -> void:
	if is_dead:
		return
	var now: int = Time.get_ticks_msec()
	match kind:
		"burn":
			_add_dot("burn", float(p.get("tick", 1.0)), 1, maxi(1, int(p.get("max_stacks", 1))), float(p.get("dur", 3.0)), now)
		"poison":
			_add_dot("poison", float(p.get("dps", 1.0)), clampi(int(p.get("stacks", 1)), 1, 50), 50, float(p.get("dur", 10.0)), now)
		"bleed":
			_add_dot("bleed", float(p.get("tick", 1.0)), maxi(1, int(p.get("stacks", 1))), maxi(1, int(p.get("cap", 10))), BLEED_FOREVER, now)
		"freeze":
			var lockout: float = float(p.get("lockout", 0.0))
			if lockout <= 0.0 or now >= _refreeze_ready_msec:
				_frozen_until_msec = maxi(_frozen_until_msec, now + int(float(p.get("dur", 1.5)) * 1000.0))
				if lockout > 0.0:
					_refreeze_ready_msec = _frozen_until_msec + int(lockout * 1000.0)
		"stun":
			_stun_until_msec = maxi(_stun_until_msec, now + int(float(p.get("dur", 0.5)) * 1000.0))
		"slow":
			_slow_pct = clampf(float(p.get("pct", 0.3)), 0.0, 0.9)
			_slow_until_msec = now + int(float(p.get("dur", 1.5)) * 1000.0)


func _add_dot(kind: String, per: float, add: int, cap: int, dur: float, now: int) -> void:
	var d: Dictionary = _dots.get(kind, {"per": per, "stacks": 0, "until": 0})
	if int(d["until"]) < now:
		d["stacks"] = 0
	d["per"] = maxf(float(d["per"]), per)
	d["stacks"] = mini(cap, int(d["stacks"]) + add)
	d["until"] = maxi(int(d["until"]), now + int(dur * 1000.0))
	_dots[kind] = d


func _process_dots(delta: float) -> void:
	if _dots.is_empty():
		return
	_dot_timer -= delta
	if _dot_timer > 0.0:
		return
	_dot_timer = ELEMENT_DOT_TICK
	var now: int = Time.get_ticks_msec()
	var total: float = 0.0
	for kind in _dots.keys():
		var d: Dictionary = _dots[kind]
		if int(d["until"]) < now:
			_dots.erase(kind)
			continue
		total += float(d["per"]) * int(d["stacks"])
	if total > 0.0:
		take_damage(total, false, 0.0, true)


func is_disabled_now() -> bool:
	var now: int = Time.get_ticks_msec()
	return now < _stun_until_msec or now < _frozen_until_msec


func slow_factor() -> float:
	return (1.0 - _slow_pct) if Time.get_ticks_msec() < _slow_until_msec else 1.0


func is_burning() -> bool:
	return _dots.has("burn") and int(_dots["burn"]["until"]) >= Time.get_ticks_msec()


func is_poisoned() -> bool:
	return _dots.has("poison") and int(_dots["poison"]["until"]) >= Time.get_ticks_msec()


func is_frozen_now() -> bool:
	return Time.get_ticks_msec() < _frozen_until_msec


func is_shocked() -> bool:
	return false


func apply_burn(tick_damage: float, duration: float) -> void:
	apply_element("burn", {"tick": tick_damage, "dur": duration})


func apply_poison(dps_per_stack: float, _max_stacks: float, duration: float) -> void:
	apply_element("poison", {"dps": dps_per_stack, "dur": duration, "stacks": 1})


func apply_bee_poison(tick_damage_per_stack: float, _plague: bool = false) -> void:  ## enemy.gd ile aynı imza (Oakley arı muhafızı 2 argümanla çağırır, madde 1305)
	apply_element("poison", {"dps": tick_damage_per_stack, "dur": 5.0, "stacks": 1})


func apply_bleed(tick_damage_per_stack: float, stacks_to_add: int, max_stacks: int) -> void:
	apply_element("bleed", {"tick": tick_damage_per_stack, "stacks": stacks_to_add, "cap": max_stacks})


func apply_slow(percent: float, duration: float, _allow_boss: bool = false) -> void:
	apply_element("slow", {"pct": minf(percent, 0.8), "dur": duration})


func apply_frost_slow(percent: float, duration: float) -> void:
	apply_element("slow", {"pct": minf(percent, 0.8), "dur": duration})


func apply_chill(_stacks_to_add: int) -> void:
	apply_element("slow", {"pct": 0.15, "dur": Enemy.CHILL_DURATION})


func apply_stun(duration: float) -> void:
	apply_element("stun", {"dur": duration})


func apply_freeze_full(duration: float, _allow_boss: bool = false) -> void:
	apply_element("freeze", {"dur": duration})


func apply_madness(_duration: float) -> void:
	pass


func apply_root(duration: float, _style: int = 0) -> void:
	apply_element("slow", {"pct": 0.9, "dur": duration})


func apply_skill_push(_dir: Vector2, _distance: float, _ult: bool = false) -> void:
	pass


func apply_knockback_distance(_dir: Vector2, _distance: float) -> void:
	pass


func apply_knockback_force(_dir: Vector2, _force: float) -> void:
	pass


func apply_element_host(kind: String, p: Dictionary, _attacker_peer: int) -> void:
	apply_element(kind, p)


func apply_fear(_source_pos: Vector2, _duration: float = 0.0) -> void:
	pass


func apply_fear_wander(_duration: float, _affect_boss: bool = false) -> void:
	pass


func apply_taunt(_duration: float, _taunter: Node2D = null) -> void:
	pass


func set_ability_invisible(_on: bool) -> void:
	pass


func apply_mark_stack(max_stacks: int) -> void:
	if is_dead:
		return
	if Time.get_ticks_msec() > _mark_until_msec:
		mark_stacks = 0
	mark_stacks = mini(mark_stacks + Enemy.MARK_STACKS_PER_HIT, max_stacks)
	_mark_until_msec = Time.get_ticks_msec() + int(Enemy.MARK_DURATION * 1000.0)


func get_mark_damage_mult() -> float:
	if Time.get_ticks_msec() > _mark_until_msec:
		mark_stacks = 0
	return 1.0 + mark_stacks * Enemy.MARK_PERCENT_PER_STACK


func try_shaman_weapon_burn() -> bool:
	if not is_inside_tree():
		return false
	var dealer: Node = get_tree().get_first_node_in_group("player")
	if not (dealer and "damage_bonus" in dealer and dealer is Node2D):
		return false
	for totem in get_tree().get_nodes_in_group("shaman_totems"):
		if not is_instance_valid(totem) or not (totem is Node2D):
			continue
		var totem_r: float = float(totem.get("totem_radius")) if "totem_radius" in totem else 0.0
		if totem_r > 0.0 and (totem as Node2D).global_position.distance_to((dealer as Node2D).global_position) <= totem_r:
			apply_burn(float(dealer.damage_bonus) * 0.10, 3.0)
			return true
	return false
