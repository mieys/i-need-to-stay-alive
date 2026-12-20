extends TotemBase
class_name ShamanBoulder


const PembeWall := preload("res://scripts/pembe_wall.gd")
const QuakeScene := preload("res://scenes/fx_shaman_golem_quake.tscn")

const DAMAGE_RATIO := 1.5
const BASE_DIAMETER := 24.0
const BIG_MULT := 1.3
const CRUSH_PER_TIER := 5
const TIER_MAX := 4
const TIER_STEP := 0.10
const HIT_SLACK := 14.0
const ROLL_DISTANCE := 320.0
const ROLL_SPEED := 340.0
const RETURN_SPEED := 380.0
const RETURN_ACCEL := 420.0
const RETURN_SPEED_MAX := 760.0
const RETURN_MAX_TIME := 6.0
const CATCH_DISTANCE := 20.0
const RISE_TIME := 0.28
const REST_TIME := 20.0
const PUSH_SIDE := 46.0
const HOP_HEIGHT := 16.0
const WALL_STEP := 6.0
const WALL_SKIN := 10.0
const EVO_BURN_RATIO := 0.10
const EVO_BURN_TIME := 3.0
const QUAKE_RADIUS := 140.0
const QUAKE_RATIO := 1.5
const QUAKE_PUSH := 40.0

const FEET := 12.0
const FRAMES := 16
const SIZES: Array[int] = [24, 26, 28, 31, 34, 37, 40, 44]
const CHIP_STEP := 22.0
const CHIP_LIFE := 0.42
const CHIP_COLORS: Array[Color] = [Color("6e5b4b"), Color("8b7458"), Color("a48c66")]

const SFX_THROW := "res://assets/audio/skills/shaman_golem_leap.wav"
const SFX_STOP := "res://assets/audio/skills/shaman_golem_slam.wav"
const SFX_QUAKE := "res://assets/audio/skills/shaman_golem_quake.wav"

enum Phase { RISE, ROLL, REST, RETURN, DONE }

var on_event: Callable = Callable()
var phase: Phase = Phase.RISE
var tier: int = 0
var big: bool = false
var dir: Vector2 = Vector2.RIGHT
var roll_left: float = ROLL_DISTANCE
var _crushed: int = 0
var _pass_hit: Dictionary = {}
var _origin: Vector2 = Vector2.ZERO
var _phase_t: float = 0.0
var _speed: float = ROLL_SPEED
var _angle: float = 0.0
var _lift: float = 0.0
var _chip_acc: float = 0.0
var _chips: Array = []
var _size_i: int = -1


func _init() -> void:
	totem_kind = "boulder"
	totem_color = Color(0.76, 0.68, 0.45)
	totem_radius = 260.0
	duration = 60.0


func _ready() -> void:
	super()
	set_meta("_foot_local", FEET)
	_refresh_sprite()


func _play_plant_animation() -> void:
	_spawn_dust_child(PlantDustScene)


func _play_plant_sound() -> void:
	if is_inside_tree():
		ShamanSfx.play_at(get_tree().current_scene, SFX_THROW, global_position, -8.0)


static func free_distance(from: Vector2, d: Vector2, want: float) -> float:
	var walked: float = 0.0
	while walked < want:
		var next: float = minf(walked + WALL_STEP, want)
		if GameManager.is_position_blocked_by_walls(from + d * (next + WALL_SKIN)):
			return walked
		walked = next
	return want


func launch(p_caster: Node, from: Vector2, p_dir: Vector2, distance: float, is_big: bool) -> void:
	caster = p_caster
	global_position = from
	_origin = from
	dir = p_dir.normalized() if p_dir.length() > 0.001 else Vector2.RIGHT
	roll_left = distance
	big = is_big
	_refresh_sprite()


func is_out() -> bool:
	return phase == Phase.RISE or phase == Phase.ROLL or phase == Phase.REST


func can_recall() -> bool:
	return phase == Phase.ROLL or phase == Phase.REST


func recall() -> void:
	if phase == Phase.RETURN or phase == Phase.DONE:
		return
	phase = Phase.RETURN
	_phase_t = 0.0
	_speed = RETURN_SPEED
	_origin = global_position
	_pass_hit.clear()
	_emit("return", {"t": tier})
	ShamanSfx.play_at(get_tree().current_scene, SFX_THROW, global_position, -10.0)


func growth() -> float:
	return 1.0 + TIER_STEP * float(tier)


func diameter() -> float:
	return BASE_DIAMETER * growth() * (BIG_MULT if big else 1.0)


func hit_radius() -> float:
	return diameter() * 0.5 + HIT_SLACK


func set_tier(t: int) -> void:
	var n: int = clampi(t, 0, TIER_MAX)
	if n == tier:
		return
	tier = n
	_refresh_sprite()


func _emit(op: String, data: Dictionary = {}) -> void:
	if on_event.is_valid():
		on_event.call(op, global_position, data)


func _process(delta: float) -> void:
	if (Engine.get_process_frames() + get_instance_id()) % DEPTH_EVERY == 0:
		_update_depth()
	_phase_t += delta
	match phase:
		Phase.RISE:
			if _phase_t >= RISE_TIME:
				phase = Phase.ROLL
				_phase_t = 0.0
		Phase.ROLL:
			_advance_roll(delta)
		Phase.REST:
			if _phase_t >= REST_TIME or not is_instance_valid(caster):
				_finish(false)
				return
		Phase.RETURN:
			_advance_return(delta)
	if phase == Phase.DONE:
		return
	_tick_chips(delta)
	_refresh_sprite()


func _advance_roll(delta: float) -> void:
	var left: float = minf(ROLL_SPEED * delta, roll_left)
	while left > 0.0:
		var step: float = minf(left, 12.0)
		_move(dir * step)
		roll_left -= step
		left -= step
	if roll_left <= 0.01:
		phase = Phase.REST
		_phase_t = 0.0
		_impact()


func _advance_return(delta: float) -> void:
	if not is_instance_valid(caster) or not (caster is Node2D) or _phase_t > RETURN_MAX_TIME:
		_finish(false)
		return
	_speed = minf(_speed + RETURN_ACCEL * delta, RETURN_SPEED_MAX)
	var left: float = _speed * delta
	while left > 0.0:
		var to: Vector2 = (caster as Node2D).global_position - global_position
		if to.length() <= CATCH_DISTANCE:
			_finish(true)
			return
		dir = to.normalized()
		var step: float = minf(left, 12.0)
		_move(dir * step)
		left -= step
	var want: float = HOP_HEIGHT if GameManager.is_position_blocked_by_walls(global_position) else 0.0
	_lift = move_toward(_lift, want, 130.0 * delta)


func _move(step: Vector2) -> void:
	global_position += step
	var dist: float = step.length()
	_angle += dist / maxf(1.0, diameter() * 0.5)
	_chip_acc += dist
	if _chip_acc >= CHIP_STEP:
		_chip_acc = 0.0
		_add_chips(2, -dir * 36.0)
	_crush()


func _impact() -> void:
	_add_chips(7, Vector2.ZERO)
	if _has_quake():
		_quake()
	else:
		ShamanSfx.play_at(get_tree().current_scene, SFX_STOP, global_position, -10.0)


func _has_quake() -> bool:
	return _caster_has_evo("shaman_qf")


func _finish(caught: bool) -> void:
	if phase == Phase.DONE:
		return
	phase = Phase.DONE
	if caught and _has_quake():
		_quake()
	_emit("gone")
	died.emit()
	_spawn_dust_sibling(CollapseDustScene)
	ShamanSfx.play_at(get_tree().current_scene, SFX_STOP, global_position, -14.0)
	queue_free()


func _on_expire() -> void:
	_finish(false)


func begin_out() -> void:
	_finish(false)


func _can_damage() -> bool:
	return not _is_network_visual and is_instance_valid(caster) and "damage_bonus" in caster \
			and not _caster_in_safe_zone() and not HouseSiege.muted(caster, self)


func _crush() -> void:
	if not _can_damage():
		return
	var r: float = hit_radius()
	for e in EnemyQueryScript.candidates(get_tree(), global_position, r + 1.0):
		if not _hittable(e) or _pass_hit.has(e.get_instance_id()):
			continue
		var epos: Vector2 = (e as Node2D).global_position
		if global_position.distance_to(epos) > r:
			continue
		_pass_hit[e.get_instance_id()] = true
		var side: Vector2 = dir.orthogonal()
		if side.dot(epos - global_position) < 0.0:
			side = -side
		if e.has_method("apply_skill_push"):
			e.call("apply_skill_push", side + dir * 0.5, PUSH_SIDE)
		_damage(e as Node2D, DAMAGE_RATIO * growth())
		_crushed += 1
	var t: int = mini(_crushed / CRUSH_PER_TIER, TIER_MAX)
	if t != tier:
		set_tier(t)
		_emit("size", {"t": t})


func _hittable(e: Variant) -> bool:
	return is_instance_valid(e) and e is Node2D and e.get("is_dead") != true and e.has_method("take_damage")


func _damage(e: Node2D, ratio: float) -> void:
	var is_crit: bool = caster.has_method("_roll_ability_crit") and bool(caster.call("_roll_ability_crit"))
	var dmg: float = float(caster.damage_bonus) * ratio
	if caster.has_method("_apply_ability_crit"):
		dmg = caster._apply_ability_crit(dmg, is_crit)
	dmg *= PembeWall.skill_amp(get_tree(), _origin, e.global_position)
	var ls: float = float(caster.call("get_shaman_totem_lifesteal")) if caster.has_method("get_shaman_totem_lifesteal") else 0.0
	if ls > 0.0 and "evo_hit_lifesteal" in caster:
		caster.set("evo_hit_lifesteal", ls)
	BalanceLogScript.tag(&"s:shaman_kaya")
	e.call("take_damage", dmg, is_crit, 0.0, true)
	if ls > 0.0 and "evo_hit_lifesteal" in caster:
		caster.set("evo_hit_lifesteal", 0.0)
	if _caster_has_evo("shaman_q2") and _hittable(e) and e.has_method("apply_burn"):
		e.call("apply_burn", float(caster.damage_bonus) * EVO_BURN_RATIO, EVO_BURN_TIME)


func _quake() -> void:
	var scene: Node = get_tree().current_scene
	if scene != null:
		var fx: Node2D = QuakeScene.instantiate()
		scene.add_child(fx)
		fx.global_position = global_position + Vector2(0.0, FEET)
		ShamanSfx.play_at(scene, SFX_QUAKE, global_position, -8.0)
	if not _can_damage():
		return
	for e in EnemyQueryScript.candidates(get_tree(), global_position, QUAKE_RADIUS + 1.0):
		if not _hittable(e):
			continue
		var off: Vector2 = (e as Node2D).global_position - global_position
		if off.length() > QUAKE_RADIUS:
			continue
		if e.has_method("apply_skill_push"):
			e.call("apply_skill_push", off, QUAKE_PUSH)
		_damage(e as Node2D, QUAKE_RATIO)


func _add_chips(count: int, drift: Vector2) -> void:
	for i in count:
		var side: float = randf_range(-1.0, 1.0)
		_chips.append({
			"p": global_position + Vector2(side * diameter() * 0.4, FEET - 1.0),
			"v": drift + Vector2(side * 42.0, randf_range(-58.0, -26.0)),
			"g": global_position.y + FEET + randf_range(-1.0, 3.0),
			"t": 0.0,
			"s": float(randi_range(1, 2)),
			"c": randi() % CHIP_COLORS.size(),
		})


func _tick_chips(delta: float) -> void:
	if _chips.is_empty():
		return
	for i in range(_chips.size() - 1, -1, -1):
		var c: Dictionary = _chips[i]
		c["t"] = float(c["t"]) + delta
		if float(c["t"]) >= CHIP_LIFE:
			_chips.remove_at(i)
			continue
		c["v"] = (c["v"] as Vector2) + Vector2(0.0, 260.0 * delta)
		c["p"] = (c["p"] as Vector2) + (c["v"] as Vector2) * delta
		if (c["p"] as Vector2).y > float(c["g"]):
			c["p"] = Vector2((c["p"] as Vector2).x, float(c["g"]))
			c["v"] = Vector2.ZERO
	queue_redraw()


func _draw() -> void:
	for c: Dictionary in _chips:
		var p: Vector2 = ((c["p"] as Vector2) - global_position).round()
		draw_rect(Rect2(p, Vector2.ONE * float(c["s"])), CHIP_COLORS[int(c["c"])])


static func size_index(d: float) -> int:
	var best: int = 0
	for i in SIZES.size():
		if absf(float(SIZES[i]) - d) < absf(float(SIZES[best]) - d):
			best = i
	return best


static func roll_cell(d: Vector2, angle: float) -> Vector2i:
	var oct: int = posmod(roundi(d.angle() / (PI / 4.0)), 8)
	var f: int = posmod(int(angle / TAU * float(FRAMES)), FRAMES)
	if oct >= 4:
		return Vector2i(posmod(-f, FRAMES), oct - 4)
	return Vector2i(f, oct)


static func sheet_rect(size_i: int, cell: Vector2i) -> Rect2:
	var y: int = 0
	for i in size_i:
		y += (SIZES[i] + 4) * 4
	var c: int = SIZES[size_i] + 4
	return Rect2(cell.x * c, y + cell.y * c, c, c)


func _refresh_sprite() -> void:
	var spr: Sprite2D = _totem_sprite as Sprite2D
	if spr == null:
		return
	var si: int = size_index(diameter())
	var rect: Rect2 = sheet_rect(si, roll_cell(dir, _angle))
	var d: float = float(SIZES[si])
	var up: float = clampf(_phase_t / RISE_TIME, 0.0, 1.0) if phase == Phase.RISE else 1.0
	var shown: float = maxf(1.0, roundf(rect.size.y * up))
	rect.size.y = shown
	spr.region_rect = rect
	spr.position = Vector2(0.0, roundf(FEET + 5.0 - shown * 0.5 - _lift))
	if si != _size_i:
		_size_i = si
		if is_instance_valid(_ground_shadow):
			_ground_shadow.queue_free()
		_ground_shadow = DropShadowScript.attach(self, spr, false, 3, Rect2(-d * 0.5, FEET - d, d, d), true)


func _update_depth() -> void:
	var base_y: float = global_position.y + FEET
	var half: float = diameter() * 0.5
	var behind: bool = false
	for c: Vector4 in DepthOccluders.collect_characters(get_tree()):
		if c.y < base_y and c.y > base_y - diameter() and absf(c.x - global_position.x) < half + c.z:
			behind = true
			break
	z_index = DEPTH_FRONT_Z if behind else DEPTH_Z
