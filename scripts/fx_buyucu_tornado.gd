extends Node2D
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")

const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")

const VisionFogScript: GDScript = preload("res://scripts/vision_fog.gd")
const BuyucuFxScript := preload("res://scripts/buyucu_fx.gd")
const CastScript := preload("res://scripts/buyucu_cast.gd")
const GroundSlotScript := preload("res://scripts/ground_slot.gd")
const HitFxScene := preload("res://scenes/fx_buyucu_tornado_hit.tscn")
const HortumSfxScript := preload("res://scripts/hortum_sfx.gd")
const SHEET_FPS := 15.0
const SHEET_OFFSET := Vector2(0.0, -28.0)
signal ending


var owner_player: Node2D = null
var origin: Vector2 = Vector2.ZERO
var wander_radius: float = 380.0
var damage_amount: float = 0.0
var hit_interval: float = 1.0
var touch_radius: float = 46.0
var lifetime: float = 15.0

var _elapsed: float = 0.0
var _target_pos: Vector2 = Vector2.ZERO
var _speed: float = 102.0
var _hit_timers: Dictionary = {}
var size_mult: float = 1.0
const BASE_VISUAL_SCALE := 1.0

var network_instance_id: String = ""
var _is_network_visual: bool = false
var _network_target_position: Vector2 = Vector2.ZERO
var _network_state_received: bool = false
var _sheet: Node = null
var _sfx: AudioStreamPlayer2D = null
var _ending: bool = false
var _launch_t: float = -1.0
var _launch_from: Vector2 = Vector2.ZERO
var _launch_to: Vector2 = Vector2.ZERO
var _launch_h: float = 0.0


func mark_as_network_visual() -> void:
	_is_network_visual = true
	if _sfx != null:
		_sfx.remote = true


func _ready() -> void:
	scale = Vector2.ONE * BASE_VISUAL_SCALE * size_mult
	_sheet = BuyucuFxScript.Sheet.new()
	_sheet.centered = true
	_sheet.offset = SHEET_OFFSET
	_sheet.scale = Vector2.ONE * BuyucuFxScript.PX
	add_child(_sheet)
	_sheet.setup([["hortum_in", false], ["hortum_loop", true]], SHEET_FPS, 0, float(randi() % 6) / SHEET_FPS)
	_sfx = HortumSfxScript.new()
	_sfx.remote = _is_network_visual
	add_child(_sfx)


func setup(p_owner: Node2D, p_origin: Vector2, p_radius: float, p_damage: float,
		p_hit_interval: float, p_lifetime: float, p_touch_radius: float) -> void:
	owner_player = p_owner
	origin = p_origin
	wander_radius = p_radius
	damage_amount = p_damage
	hit_interval = p_hit_interval
	lifetime = p_lifetime
	touch_radius = p_touch_radius
	global_position = origin + Vector2(randf_range(-60.0, 60.0), randf_range(-60.0, 60.0))
	_pick_new_target()
	set_process(true)


func launch(hand: Vector2, feet: Vector2, out: Vector2) -> void:
	_launch_t = 0.0
	_launch_from = Vector2(hand.x, feet.y)
	_launch_to = _launch_from + out
	_launch_h = maxf(0.0, feet.y - hand.y)
	_sheet.set_process(false)
	_sheet.texture = BuyucuFxScript.tex("hortum_dogus")
	_sheet.frame = 0
	_sheet.hframes = int(BuyucuFxScript.SHEETS["hortum_dogus"])
	_sheet.visible = true
	_step_launch(0.0)


func setup_from_remote(rp: Node, instance_id: String) -> void:
	var at: int = instance_id.rfind("_e")
	var anim: AnimatedSprite2D = rp.get("anim") as AnimatedSprite2D
	if at < 0 or anim == null or not String(anim.animation).begins_with(CastScript.WIND_PREFIX):
		return
	var i: int = int(instance_id.substr(at + 2))
	launch(CastScript.art_to_global(anim, CastScript.wind_palm(String(anim.animation), anim.frame, i % 2)), CastScript.feet(anim), CastScript.wind_out(i))


func is_launching() -> bool:
	return _launch_t >= 0.0


func _step_launch(delta: float) -> void:
	_launch_t += delta
	var k: float = clampf(_launch_t / CastScript.WIND_FLIGHT, 0.0, 1.0)
	global_position = _launch_from.lerp(_launch_to, k)
	var h: float = _launch_h * (1.0 - k * k) + CastScript.WIND_ARC * sin(PI * k)
	_sheet.offset = SHEET_OFFSET - Vector2(0.0, h / (BuyucuFxScript.PX * maxf(scale.y, 0.01)))
	_sheet.frame = mini(int(k * float(_sheet.hframes)), _sheet.hframes - 1)
	if k < 1.0:
		return
	_end_launch()
	_sheet.setup([["hortum_loop", true]], SHEET_FPS)
	GroundSlotScript.place(BuyucuFxScript.spawn_world(get_tree(), "hortum_inis", global_position, 0, SHEET_FPS, size_mult))
	if not _is_network_visual:
		_pick_new_target()


func _end_launch() -> void:
	_launch_t = -1.0
	_sheet.offset = SHEET_OFFSET
	_sheet.set_process(true)


func set_size_mult(mult: float) -> void:
	size_mult = maxf(0.1, mult)
	scale = Vector2.ONE * BASE_VISUAL_SCALE * size_mult


func _pick_new_target() -> void:
	var candidates: Array = []
	for e: Node in EnemyQueryScript.candidates(get_tree(), origin, wander_radius + 1.0):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if not VisionFogScript.can_target(e):
			continue
		if origin.distance_to(e.global_position) <= wander_radius:
			candidates.append(e)
	if candidates.size() > 0:
		var pick: Node2D = candidates[randi_range(0, candidates.size() - 1)]
		_target_pos = pick.global_position
	else:
		var angle: float = randf() * TAU
		var dist: float = randf_range(40.0, wander_radius)
		_target_pos = origin + Vector2(cos(angle), sin(angle)) * dist


func _process(delta: float) -> void:
	if _ending:
		return
	if is_launching():
		_step_launch(delta)
		if not _is_network_visual:
			_broadcast_network_state()
		return
	if _is_network_visual:
		_process_network_visual(delta)
		return
	_elapsed += delta
	if _elapsed >= lifetime:
		begin_out()
		return

	var to_target: Vector2 = _target_pos - global_position
	if to_target.length() < 24.0:
		_pick_new_target()
	else:
		global_position += to_target.normalized() * _speed * delta
	if global_position.distance_to(origin) > wander_radius:
		_pick_new_target()

	for key in _hit_timers.keys():
		_hit_timers[key] = max(0.0, (_hit_timers[key] as float) - delta)

	for e: Node in EnemyQueryScript.candidates(get_tree(), global_position, touch_radius + 1.0):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if global_position.distance_to(e.global_position) > touch_radius:
			continue
		var id: int = e.get_instance_id()
		if _hit_timers.get(id, 0.0) > 0.0:
			continue
		_hit_timers[id] = hit_interval
		if owner_player and is_instance_valid(owner_player) and owner_player.has_method("buyucu_tornado_touch"):
			owner_player.buyucu_tornado_touch(e)
		if e.has_method("take_damage"):
			var dmg: float = damage_amount
			var is_crit: bool = false
			if owner_player and is_instance_valid(owner_player) and owner_player.has_method("_roll_ability_crit"):
				is_crit = owner_player._roll_ability_crit()
				dmg = owner_player._apply_ability_crit(dmg, is_crit)
			BalanceLogScript.tag(&"s:buyucu_kasirga")
			e.take_damage(dmg, is_crit, 0.0, true)
			_spawn_hit_fx((e as Node2D).global_position)

	_broadcast_network_state()


func begin_out() -> void:
	if _ending:
		return
	_ending = true
	ending.emit()
	if _sfx != null:
		_sfx.fade_out()
	if is_instance_valid(_sheet):
		if is_launching():
			_end_launch()
		_sheet.tree_exited.connect(queue_free)
		_sheet.call("finish", "hortum_out")
	else:
		queue_free()


func _spawn_hit_fx(pos: Vector2) -> void:
	if get_tree() == null or get_tree().current_scene == null:
		return
	var fx: Node2D = HitFxScene.instantiate() as Node2D
	get_tree().current_scene.add_child(fx)
	fx.global_position = pos
	if NetworkManager.net_active(self) and not NetworkManager.should_throttle("tornado_hit_%s" % network_instance_id, 0.1):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "hitscan_impact", pos, {"scene_path": HitFxScene.resource_path})


func _broadcast_network_state() -> void:
	if not NetworkManager.net_active(self) or network_instance_id.is_empty():
		return
	if NetworkManager.should_throttle("petpos_%s" % network_instance_id, 0.2):
		return
	NetworkManager.broadcast_pet_state.rpc(multiplayer.get_unique_id(), network_instance_id, global_position, false,
		-1.0, -1.0, int(round(size_mult * 100.0)))


func update_network_pet_state(pos: Vector2, _is_attacking: bool, sprite_row: int = -1) -> void:
	_network_target_position = pos
	_network_state_received = true
	if sprite_row > 0 and absf(float(sprite_row) / 100.0 - size_mult) > 0.001:
		set_size_mult(float(sprite_row) / 100.0)


func _process_network_visual(delta: float) -> void:
	if _network_state_received:
		global_position = global_position.lerp(_network_target_position, min(1.0, delta * 10.0))
