extends Node2D

const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")


const VampirMath := preload("res://scripts/vampir_math.gd")

enum BatState { HOME, OUT, BACK }
enum Phase { SWARM, GATHER, DIVE }

const HIDDEN := Vector2(-99999.0, -99999.0)
const HIT_DISTANCE := 20.0
const RELAUNCH_DELAY := 0.35
const HOME_FOLLOW_RATE := 11.0
const NET_FOLLOW_RATE := 22.0
const PX := VampirMath.BAT_PX
const BATS: Array[Texture2D] = [
	preload("res://assets/characters/vampir/mini_bat_1.png"),
	preload("res://assets/characters/vampir/mini_bat_2.png"),
	preload("res://assets/characters/vampir/mini_bat_3.png"),
]
const FLASH_SHEET: Texture2D = preload("res://assets/fx/vampir_ulti/dogum.png")
const BAT_CELL := Vector2(16, 16)
const FRAME_SEQUENCE := [0, 1, 2, 1]
const PATH_STRETCH := 1.15
const DIVE_SPEED := 330.0
const DIVE_MIN_TIME := 0.18
const FLASH_TIME := 0.25
const ABSORB_TIME := 0.2
const TRAIL_LENGTH := 30.0
const TRAIL_POINTS := 11
const TRAIL_STEP := PX * 1.3
const PULSE_DECAY := 3.2
const HALO_IN := 0.3
const FLAG_ENDING := 1 << 40
const FLAG_FINALE := 1 << 41
const HALO_DIRS: Array[Vector2] = [
	Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1),
	Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2),
]
const HALO_CODE := "shader_type canvas_item; uniform vec4 c : source_color = vec4(0.0); void fragment() { COLOR = vec4(c.rgb, step(0.5, texture(TEXTURE, UV).a) * c.a); }"

static var _halo_shader: Shader = null

var authoritative: bool = false
var caster: Node2D = null
var launch_radius: float = 260.0
var bat_speed: float = 152.0
var bat_count: int = VampirMath.BAT_COUNT
var bat_cap: int = VampirMath.BAT_CAP
var retiring: bool = false
var ending: bool = false
var phase: int = Phase.SWARM

var _pos: PackedVector2Array = PackedVector2Array()
var _state: PackedInt32Array = PackedInt32Array()
var _delay: PackedFloat32Array = PackedFloat32Array()
var _from: PackedVector2Array = PackedVector2Array()
var _aim: PackedVector2Array = PackedVector2Array()
var _u: PackedFloat32Array = PackedFloat32Array()
var _len: PackedFloat32Array = PackedFloat32Array()
var _side: PackedFloat32Array = PackedFloat32Array()
var _flash: PackedFloat32Array = PackedFloat32Array()
var _blood: Array = []
var _active: Array = []
var _targets: Array = []
var _trails: Array = []
var _net_pos: PackedVector2Array = PackedVector2Array()
var _births: Array = []
var _absorbs: Array = []
var _time: float = 0.0
var _phase_time: float = 0.0
var _pulse: float = 0.0
var _halo_on: float = 0.0
var _kills: int = 0
var _back: Node2D = null
var _front: Node2D = null
var _halo: Array[Sprite2D] = []
var _halo_mats: Array[ShaderMaterial] = []


func _ready() -> void:
	top_level = true
	global_position = Vector2.ZERO
	_back = _make_layer(4)
	_front = _make_layer(12)
	_back.draw.connect(_draw_bats.bind(_back, true))
	_front.draw.connect(_draw_front)
	_make_halo()
	set_bat_count(bat_count)


func _exit_tree() -> void:
	for s in _halo:
		if is_instance_valid(s):
			s.queue_free()
	_halo.clear()


func _make_layer(z: int) -> Node2D:
	var layer := Node2D.new()
	layer.z_index = z
	layer.z_as_relative = false
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(layer)
	return layer


func _caster_anim() -> AnimatedSprite2D:
	return caster.get("anim") as AnimatedSprite2D if is_instance_valid(caster) else null


func _make_halo() -> void:
	var a: AnimatedSprite2D = _caster_anim()
	if a == null:
		return
	if _halo_shader == null:
		_halo_shader = Shader.new()
		_halo_shader.code = HALO_CODE
	for i in range(2):
		var mat := ShaderMaterial.new()
		mat.shader = _halo_shader
		_halo_mats.append(mat)
	for i in range(HALO_DIRS.size()):
		var s := Sprite2D.new()
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.show_behind_parent = true
		s.material = _halo_mats[0 if i < 4 else 1]
		s.position = HALO_DIRS[i]
		a.add_child(s)
		_halo.append(s)


func _append_bat(at: Vector2, delay: float, active: bool) -> void:
	_pos.append(at)
	_state.append(BatState.HOME)
	_delay.append(delay)
	_from.append(at)
	_aim.append(at)
	_u.append(0.0)
	_len.append(1.0)
	_side.append(1.0)
	_flash.append(0.0)
	_blood.append(false)
	_active.append(active)
	_targets.append(null)
	_trails.append(PackedVector2Array())
	_net_pos.append(at)


func set_bat_count(n: int) -> void:
	bat_count = maxi(n, _pos.size())
	var start: Vector2 = _chest()
	while _pos.size() < bat_count:
		_append_bat(start, VampirMath.ULT_CAST_TIME + 0.1 * float(_pos.size()), true)


func register_kill(at: Vector2) -> bool:
	if phase != Phase.SWARM or retiring:
		return false
	_kills += 1
	if _kills < VampirMath.KILLS_PER_BAT:
		return false
	_kills = 0
	if _pos.size() + _births.size() >= bat_cap:
		return false
	_births.append([at, 0.0])
	return true


func is_finale() -> bool:
	return phase != Phase.SWARM


func begin_finale() -> void:
	if retiring or phase != Phase.SWARM:
		return
	phase = Phase.GATHER
	_phase_time = 0.0
	ending = false
	for b in _births:
		_hatch(b[0])
	_births.clear()


func retire() -> void:
	retiring = true
	_births.clear()


func get_net_positions() -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(_pos.size()):
		out.append(_pos[i] if _active[i] else HIDDEN)
	return out


func get_net_flags() -> int:
	var out: int = 0
	for i in range(mini(_blood.size(), 40)):
		if _blood[i] and _active[i]:
			out |= 1 << i
	if ending:
		out |= FLAG_ENDING
	if phase != Phase.SWARM:
		out |= FLAG_FINALE
	return out


func apply_net_positions(arr: PackedVector2Array, flags: int = 0) -> void:
	while _pos.size() < arr.size():
		var p: Vector2 = arr[_pos.size()]
		_append_bat(p if p.x > -90000.0 else _chest(), 0.0, false)
	bat_count = _pos.size()
	for i in range(mini(arr.size(), _net_pos.size())):
		_net_pos[i] = arr[i]
		var blood: bool = i < 40 and (flags & (1 << i)) != 0
		if _blood[i] and not blood:
			_absorb(_pos[i])
		_blood[i] = blood
	ending = (flags & FLAG_ENDING) != 0
	phase = Phase.DIVE if (flags & FLAG_FINALE) != 0 else Phase.SWARM


func _physics_process(delta: float) -> void:
	if not is_instance_valid(caster):
		queue_free()
		return
	_time += delta
	_phase_time += delta
	_pulse = maxf(0.0, _pulse - delta * PULSE_DECAY)
	if authoritative:
		_simulate(delta)
	else:
		_follow_net(delta)
	_step_visuals(delta)
	_back.queue_redraw()
	_front.queue_redraw()


func _follow_net(delta: float) -> void:
	var k: float = 1.0 - exp(-NET_FOLLOW_RATE * delta)
	for i in range(_pos.size()):
		var goal: Vector2 = _net_pos[i]
		if goal.x < -90000.0:
			_active[i] = false
			continue
		if not _active[i]:
			_active[i] = true
			_pos[i] = goal
			_trails[i] = PackedVector2Array()
			if i >= VampirMath.BAT_COUNT:
				_flash[i] = FLASH_TIME
		_pos[i] = _pos[i].lerp(goal, k)


func _chest() -> Vector2:
	return caster.global_position + VampirMath.CHEST if is_instance_valid(caster) else Vector2.ZERO


func _goal(i: int) -> Vector2:
	if phase == Phase.SWARM:
		return _chest() + VampirMath.bat_home_offset(i, _pos.size(), _time)
	if phase == Phase.DIVE:
		return _chest()
	var q: float = clampf(_phase_time / VampirMath.GATHER_TIME, 0.0, 1.0)
	return _chest() + VampirMath.bat_gather_offset(i, _pos.size(), _time, q)


func _hatch(at: Vector2) -> void:
	_append_bat(at + VampirMath.BIRTH_RISE, 0.5, true)
	_flash[_flash.size() - 1] = FLASH_TIME
	bat_count = _pos.size()


func _send(i: int, target: Node2D, speed: float, side: float) -> void:
	_targets[i] = target
	_state[i] = BatState.OUT
	_from[i] = _pos[i]
	_aim[i] = target.global_position
	_u[i] = 0.0
	_side[i] = side
	_len[i] = maxf(DIVE_MIN_TIME, _pos[i].distance_to(_aim[i]) * PATH_STRETCH / maxf(speed, 1.0))


func _turn_back(i: int, side: float) -> void:
	_state[i] = BatState.BACK
	_from[i] = _pos[i]
	_u[i] = 0.0
	_side[i] = side
	_len[i] = maxf(DIVE_MIN_TIME, _pos[i].distance_to(_goal(i)) * PATH_STRETCH / maxf(DIVE_SPEED if phase == Phase.DIVE else bat_speed, 1.0))


func _launch_dive() -> void:
	phase = Phase.DIVE
	_phase_time = 0.0
	if caster.has_method("vampir_finale_launch"):
		caster.vampir_finale_launch()
	var found: Array = _targets_in_range()
	var n: int = _pos.size()
	var step: int = maxi(1, found.size() / maxi(n, 1))
	for i in range(n):
		if not _active[i]:
			continue
		_blood[i] = false
		if found.is_empty():
			_turn_back(i, 1.0)
		else:
			_send(i, found[(i * step) % found.size()], DIVE_SPEED, 1.0)


func _simulate(delta: float) -> void:
	if phase == Phase.SWARM and not retiring:
		for b in _births:
			b[1] += delta
			if b[1] >= VampirMath.BIRTH_TIME:
				_hatch(b[0])
		_births = _births.filter(func(b: Array) -> bool: return b[1] < VampirMath.BIRTH_TIME)
	elif phase == Phase.GATHER and _phase_time >= VampirMath.GATHER_TIME and not retiring:
		_launch_dive()
	var found: Array = []
	var searched: bool = false
	for i in range(_pos.size()):
		if not _active[i]:
			continue
		match _state[i]:
			BatState.HOME:
				_pos[i] = _pos[i].lerp(_goal(i), 1.0 - exp(-HOME_FOLLOW_RATE * delta))
				if retiring:
					_active[i] = false
					continue
				_delay[i] -= delta
				if phase == Phase.SWARM and _delay[i] <= 0.0:
					if not searched:
						searched = true
						found = _targets_in_range()
					var t: Node2D = _pick_target(found, i)
					if t != null:
						_send(i, t, bat_speed, 1.0 if randf() < 0.5 else -1.0)
					else:
						_delay[i] = 0.2
			BatState.OUT:
				var tgt: Variant = _targets[i]
				if not is_instance_valid(tgt) or tgt.get("is_dead") == true:
					_turn_back(i, _side[i])
					continue
				_aim[i] = tgt.global_position
				_u[i] = minf(1.0, _u[i] + delta / _len[i])
				_pos[i] = VampirMath.bat_curve(_from[i], _aim[i], _side[i], pow(_u[i], 1.35))
				if _u[i] >= 1.0:
					if caster.has_method("vampir_bat_hit"):
						caster.vampir_bat_hit(tgt, _pos[i], phase == Phase.DIVE)
					_blood[i] = true
					_turn_back(i, 1.0 if phase == Phase.DIVE else -_side[i])
			BatState.BACK:
				_u[i] = minf(1.0, _u[i] + delta / _len[i])
				_pos[i] = VampirMath.bat_curve(_from[i], _goal(i), _side[i], _u[i])
				if _u[i] >= 1.0:
					_arrive(i)
	if phase == Phase.DIVE or retiring:
		if not _active.has(true) and _absorbs.is_empty():
			queue_free()


func _arrive(i: int) -> void:
	_state[i] = BatState.HOME
	_delay[i] = RELAUNCH_DELAY
	if _blood[i]:
		_blood[i] = false
		_absorb(_pos[i])
		if caster.has_method("vampir_bat_returned"):
			caster.vampir_bat_returned(_pos[i], phase == Phase.DIVE)
	if phase == Phase.DIVE:
		_active[i] = false


func _absorb(at: Vector2) -> void:
	_absorbs.append([at, 0.0])


func _targets_in_range() -> Array:
	var center: Vector2 = caster.global_position
	var out: Array = []
	for e in EnemyQueryScript.candidates(get_tree(), center, launch_radius + 1.0):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if caster.has_method("vampir_can_target") and not caster.vampir_can_target(e):
			continue
		var d: float = center.distance_squared_to(e.global_position)
		if d <= launch_radius * launch_radius:
			out.append([d, e])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return out.map(func(a: Array) -> Node2D: return a[1])


func _pick_target(found: Array, self_index: int) -> Node2D:
	if found.is_empty():
		return null
	var claimed: Dictionary = {}
	for j in range(_targets.size()):
		if j != self_index and _state[j] == BatState.OUT and is_instance_valid(_targets[j]):
			claimed[_targets[j]] = true
	for e in found:
		if not claimed.has(e):
			return e
	return found[self_index % found.size()]


func _step_visuals(delta: float) -> void:
	for i in range(_pos.size()):
		_flash[i] = maxf(0.0, _flash[i] - delta)
		if not _active[i]:
			continue
		var tr: PackedVector2Array = _trails[i]
		tr.insert(0, _pos[i])
		var length: float = 0.0
		for k in range(1, tr.size()):
			length += tr[k].distance_to(tr[k - 1])
			if length > TRAIL_LENGTH or k >= TRAIL_POINTS:
				tr.resize(k)
				break
		_trails[i] = tr
	for a in _absorbs:
		a[1] += delta / ABSORB_TIME
		if a[1] >= 1.0:
			_pulse = minf(1.4, _pulse + 0.45)
	_absorbs = _absorbs.filter(func(a: Array) -> bool: return a[1] < 1.0)
	_step_halo(delta)


func _step_halo(delta: float) -> void:
	var a: AnimatedSprite2D = _caster_anim()
	if a == null or _halo.is_empty() or a.sprite_frames == null:
		return
	var want: float = 0.0 if retiring else 1.0
	_halo_on = move_toward(_halo_on, want, delta / HALO_IN)
	var on: float = _halo_on
	if ending:
		on *= 0.45 + 0.55 * absf(sin(_time * 9.0))
	var tex: Texture2D = a.sprite_frames.get_frame_texture(a.animation, a.frame)
	var p: float = clampf(_pulse, 0.0, 1.0)
	var c: Color = VampirMath.BLOOD_RAMP[2].lerp(VampirMath.BLOOD_RAMP[0], p * 0.8)
	var breath: float = sin(_time * 4.0)
	_halo_mats[0].set_shader_parameter("c", Color(c, on * (0.75 + 0.2 * breath)))
	_halo_mats[1].set_shader_parameter("c", Color(c, clampf(on * (0.16 + 0.1 * breath) + p * 0.3, 0.0, 1.0)))
	for s in _halo:
		s.texture = tex
		s.offset = a.offset
		s.centered = a.centered
		s.flip_h = a.flip_h


func _draw_px(layer: Node2D, at: Vector2, size: int, c: Color) -> void:
	var half: float = floorf(float(size) * 0.5)
	layer.draw_rect(Rect2(((at / PX).round() - Vector2(half, half)) * PX, Vector2(size, size) * PX), c)


func _draw_trail(layer: Node2D, tr: PackedVector2Array, blood: bool) -> void:
	if tr.size() < 3:
		return
	var total: float = 0.0
	for k in range(1, tr.size()):
		total += tr[k].distance_to(tr[k - 1])
	if total < 6.0:
		return
	var steps: int = int(total / TRAIL_STEP)
	var seg: int = tr.size() - 1
	var seg_len: float = tr[seg].distance_to(tr[seg - 1])
	var left: float = 0.0
	for s in range(steps):
		while left > seg_len and seg > 1:
			left -= seg_len
			seg -= 1
			seg_len = tr[seg].distance_to(tr[seg - 1])
		var at: Vector2 = tr[seg].lerp(tr[seg - 1], left / maxf(seg_len, 0.001))
		left += TRAIL_STEP
		var u: float = float(s) / float(steps)
		if u > 0.88:
			break
		var tone: int = clampi(4 - int(u * 3.6), 1 if blood else 2, 4)
		_draw_px(layer, at, 2 if u > 0.45 else 1, VampirMath.BLOOD_RAMP[tone])


func _draw_bats(layer: Node2D, back: bool) -> void:
	if _time < VampirMath.ULT_OPEN_AT:
		return
	var frame_idx: int = int(_time * 14.0)
	var chest_y: float = _chest().y - 2.0
	for i in range(_pos.size()):
		if not _active[i]:
			continue
		var p: Vector2 = _pos[i]
		var flying: bool = _state[i] != BatState.HOME or phase != Phase.SWARM or not authoritative
		var behind: bool = p.y < chest_y and p.distance_squared_to(_chest()) < 4900.0 and not _blood[i]
		if behind != back:
			continue
		if flying:
			_draw_trail(layer, _trails[i], _blood[i])
		var frame: int = FRAME_SEQUENCE[(frame_idx + i) % FRAME_SEQUENCE.size()]
		var box := Rect2((p / PX).round() * PX - BAT_CELL * PX * 0.5, BAT_CELL * PX)
		if _flash[i] > 0.0:
			layer.draw_texture_rect_region(FLASH_SHEET, box, Rect2(Vector2(frame * 16, 0), BAT_CELL))
		else:
			layer.draw_texture_rect(BATS[frame], box, false)
		if _blood[i]:
			_draw_px(layer, p + Vector2(0, 7.5), 4, VampirMath.BLOOD_RAMP[3])
			_draw_px(layer, p + Vector2(0, 7.5), 3, VampirMath.BLOOD_RAMP[1])
			_draw_px(layer, p + Vector2(-0.6, 6.6), 1, VampirMath.BLOOD_RAMP[0])


func _draw_front() -> void:
	_draw_bats(_front, false)
	for a in _absorbs:
		var k: float = clampf(a[1], 0.0, 1.0)
		var p: Vector2 = VampirMath.bat_curve(a[0], _chest(), 1.0, k * k)
		_draw_px(_front, p, 3, VampirMath.BLOOD_RAMP[2])
		_draw_px(_front, p, 2, VampirMath.BLOOD_RAMP[1])
