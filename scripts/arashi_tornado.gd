extends Node2D


const ArashiMath := preload("res://scripts/arashi_math.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const BackFrames: SpriteFrames = preload("res://assets/fx/arashi/hortum_arka_frames.tres")
const FrontFrames: SpriteFrames = preload("res://assets/fx/arashi/hortum_on_frames.tres")
const HortumSfx: GDScript = preload("res://scripts/hortum_sfx.gd")
const AudioBuses := preload("res://scripts/audio_buses.gd")

const NODE_NAME := "ArashiHortum"
const BACK_NAME := "ArashiHortumArka"
const SHEET_OFFSET := Vector2(0.0, -60.0)
const FUNNEL_HEIGHT := 112.0
const ORBIT_SQUASH := 0.30
const GRAB_EVERY := 0.1
const RISE_TIME := 0.55
const Z_MIN := 14.0
const Z_MAX := 90.0
const SPIN_SPEED := 5.2
const TUMBLE_SPEED := 3.4
const BODY_STEP := 3
const CARRY_HOLD := 0.3
const GROW_TIME := 0.35
const FADE_TIME := 0.55
const LAND_NEAR := 34.0
const LAND_FAR := 92.0
const SFX_FREE_TIME := 0.8
const TICK_SPREAD := 24

var body: Node2D = null
var on_tick: Callable = Callable()
var on_land: Callable = Callable()
var running: bool = false
var remote: bool = false
var wide: bool = false
var pull: bool = false

var _held: Dictionary = {}
var _boss_tick: Dictionary = {}
var _grab_t: float = 0.0
var _step: int = 0
var _size: float = 0.0
var _fade: float = 0.0
var _back: AnimatedSprite2D = null
var _front: AnimatedSprite2D = null
var _sfx: AudioStreamPlayer2D = null
var _land_heard: bool = true


static func of(host: Node2D) -> Node2D:
	var cur: Node = host.get_node_or_null(NODE_NAME)
	if cur != null:
		return cur as Node2D
	var n: Node2D = (load("res://scripts/arashi_tornado.gd") as GDScript).new()
	n.name = NODE_NAME
	n.set("body", host)
	host.add_child(n)
	n.call("_build")
	return n


func _build() -> void:
	_back = _layer(BackFrames)
	_back.name = BACK_NAME
	_back.show_behind_parent = true
	body.add_child(_back)
	_front = _layer(FrontFrames)
	_front.z_index = 1
	add_child(_front)


func _layer(frames: SpriteFrames) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = frames
	s.offset = SHEET_OFFSET
	s.visible = false
	return s


func _sound(on: bool) -> void:
	if _sfx != null and is_instance_valid(_sfx):
		_sfx.call("fade_out")
		get_tree().create_timer(SFX_FREE_TIME).timeout.connect(_sfx.queue_free)
	_sfx = null
	if on:
		_sfx = HortumSfx.new()
		_sfx.set("remote", remote)
		_sfx.set("source", load(ArashiMath.sound_path(&"r_loop")))
		_sfx.set("base_db", ArashiMath.sound_db(&"r_loop"))
		add_child(_sfx)


func _one_shot(key: StringName) -> void:
	var asp := AudioStreamPlayer2D.new()
	asp.stream = load(ArashiMath.sound_path(key)) as AudioStream
	asp.pitch_scale = randf_range(0.97, 1.03)
	asp.volume_db = ArashiMath.sound_db(key) + (AudioBuses.remote_weapon_db() if remote else 0.0)
	asp.max_distance = 900.0 if remote else 1500.0
	asp.attenuation = 1.6 if remote else 1.0
	asp.finished.connect(asp.queue_free)
	add_child(asp)
	asp.play()


func _exit_tree() -> void:
	_drop_all()


func begin() -> void:
	_drop_all()
	running = true
	_grab_t = 0.0
	_size = 0.0
	_fade = 1.0
	for s: AnimatedSprite2D in [_back, _front]:
		s.visible = true
		s.play("play")
	_front.frame = _back.frame
	_land_heard = true
	_sound(true)
	_one_shot(&"r_start")


func finish() -> void:
	if not running:
		return
	running = false
	_sound(false)
	_one_shot(&"r_end")
	_land_heard = false
	_boss_tick.clear()
	for id: int in _held:
		var c: Dictionary = _held[id]
		c["fall"] = 0.0
		c["z0"] = float(c["z"])
		c["r0"] = float(c["r"])
		c["land"] = _roll(c["e"], 7, LAND_NEAR, LAND_FAR)
		c["dur"] = ArashiMath.R_FALL_TIME * _roll(c["e"], 9, 0.75, 1.0)


func cancel() -> void:
	if running:
		_sound(false)
	running = false
	_boss_tick.clear()
	_drop_all()


func count() -> int:
	return _held.size()


func is_holding(e: Node) -> bool:
	return is_instance_valid(e) and _held.has(e.get_instance_id())


func _drop_all() -> void:
	for id: int in _held:
		_reset_sprite(_held[id])
	_held.clear()


func _puppet() -> bool:
	return NetworkManager.net_active(self) and not NetworkManager.is_host


func _alive(e: Variant) -> bool:
	return is_instance_valid(e) and e is Node2D and (e as Node).is_inside_tree() and e.get("is_dead") != true


func _usable(e: Variant) -> bool:
	return _alive(e) and e.has_method("carry_to") and e.get("is_ability_invisible") != true and e.get("is_retreating") != true


func _immovable(e: Node) -> bool:
	return e.get("is_boss") == true or e.get("anchored") == true


func _roll(e: Variant, salt: int, lo: float, hi: float) -> float:
	if not is_instance_valid(e):
		return lo
	var id: int = int((e as Node).get_meta("network_enemy_id", 0))
	return lerpf(lo, hi, float(absi(hash(Vector2i(id if id > 0 else int((e as Node).get_instance_id()), salt))) % 1000) / 999.0)


static func funnel_radius(z: float) -> float:
	return 14.0 + 47.0 * pow(clampf(z / FUNNEL_HEIGHT, 0.0, 1.0), 1.2)


func _center() -> Vector2:
	return body.global_position + ArashiMath.FEET


func _physics_process(delta: float) -> void:
	if body == null or not is_instance_valid(body):
		queue_free()
		return
	if running:
		_grab_t -= delta
		if _grab_t <= 0.0:
			_grab_t += GRAB_EVERY
			_grab()
		_tick_bosses(delta)
	if not _held.is_empty():
		_step += 1
		_carry(delta)


func _grab() -> void:
	var at: Vector2 = body.global_position
	var reach: float = ArashiMath.tornado_radius(wide)
	var pull_reach: float = ArashiMath.EVO_RF_PULL_RADIUS if pull else reach
	for e in EnemyQueryScript.candidates(get_tree(), at, pull_reach):
		if not _usable(e):
			continue
		var gap: float = (e as Node2D).global_position.distance_to(at)
		if gap > _reach_for(e):
			if pull and gap <= pull_reach:
				_pull_in(e, at, gap)
			continue
		var id: int = (e as Object).get_instance_id()
		if _held.has(id):
			continue
		if _immovable(e):
			if not _boss_tick.has(id):
				_boss_tick[id] = [e, 0.0]
			continue
		if _held.size() >= ArashiMath.R_CAPACITY:
			if not _puppet() and e.get("is_stunned") != true:
				e.call("apply_stun", GRAB_EVERY * 4.0)
			if not _boss_tick.has(id):
				_boss_tick[id] = [e, _stagger(_boss_tick.size())]
			continue
		_boss_tick.erase(id)
		var rel: Vector2 = (e as Node2D).global_position - _center()
		_held[id] = {"e": e, "a": atan2(rel.y / ORBIT_SQUASH, rel.x), "r": rel.length(), "r_in": rel.length(), "z": 0.0, "k": 0.0,
			"top": _roll(e, 1, Z_MIN, Z_MAX), "w": SPIN_SPEED * _roll(e, 2, 0.8, 1.2), "rot": 0.0, "tw": TUMBLE_SPEED * _roll(e, 3, 0.6, 1.4),
			"tick": 0.35 + _stagger(_held.size()), "i": _held.size(), "fall": -1.0, "sp": e.get("frame_sprite")}
	for b in get_tree().get_nodes_in_group("boss"):
		if not _usable(b) or b.get("is_boss") != true or _boss_tick.has(b.get_instance_id()):
			continue
		if (b as Node2D).global_position.distance_to(at) <= _reach_for(b):
			_boss_tick[b.get_instance_id()] = [b, 0.0]


func _reach_for(e: Node) -> float:
	var reach: float = ArashiMath.tornado_radius(wide)
	if e.get("is_boss") != true:
		return reach
	return reach + ArashiMath.R_BOSS_REACH + (float(e.get("_body_radius")) if "_body_radius" in e else 0.0)


static func _stagger(i: int) -> float:
	return float(i % TICK_SPREAD) / 60.0


func _pull_in(e: Node2D, at: Vector2, gap: float) -> void:
	if _puppet() or _immovable(e) or _held.has(e.get_instance_id()):
		return
	e.call("apply_skill_push", (at - e.global_position) / maxf(1.0, gap), ArashiMath.EVO_RF_PULL_STEP)


func _tick_bosses(delta: float) -> void:
	for id: int in _boss_tick.keys():
		var b: Array = _boss_tick[id]
		if not _alive(b[0]):
			_boss_tick.erase(id)
			continue
		b[1] = float(b[1]) - delta
		if float(b[1]) > 0.0:
			continue
		if (b[0] as Node2D).global_position.distance_to(body.global_position) > _reach_for(b[0]) + 20.0:
			b[1] = 0.0
			continue
		b[1] = float(b[1]) + ArashiMath.R_TICK
		if on_tick.is_valid():
			on_tick.call(b[0])


func _carry(delta: float) -> void:
	var c0: Vector2 = _center()
	for id: int in _held.keys():
		var c: Dictionary = _held[id]
		if not _usable(c["e"]):
			_reset_sprite(c)
			_held.erase(id)
			continue
		var e: Node2D = c["e"]
		c["a"] = wrapf(float(c["a"]) + float(c["w"]) * delta * (1.0 if float(c["fall"]) < 0.0 else 0.35), -PI, PI)
		c["rot"] = float(c["rot"]) + float(c["tw"]) * delta
		if float(c["fall"]) < 0.0:
			c["k"] = minf(1.0, float(c["k"]) + delta / RISE_TIME)
			var k: float = smoothstep(0.0, 1.0, float(c["k"]))
			c["z"] = float(c["top"]) * k
			c["r"] = lerpf(float(c["r_in"]), funnel_radius(float(c["z"])) + 5.0, k)
			c["tick"] = float(c["tick"]) - delta
			if float(c["tick"]) <= 0.0:
				c["tick"] = float(c["tick"]) + ArashiMath.R_TICK
				if on_tick.is_valid():
					on_tick.call(e)
				if not _usable(e):
					continue
			c["c"] = c0
		else:
			c["fall"] = float(c["fall"]) + delta
			var f: float = clampf(float(c["fall"]) / float(c["dur"]), 0.0, 1.0)
			c["z"] = float(c["z0"]) * (1.0 - f * f * (2.0 - f))
			c["r"] = lerpf(float(c["r0"]), float(c["land"]), 1.0 - (1.0 - f) * (1.0 - f))
			if f >= 1.0:
				_land(id, c)
				continue
		var off := Vector2(cos(float(c["a"])), sin(float(c["a"])) * lerpf(ORBIT_SQUASH, 0.7, 1.0 if float(c["fall"]) >= 0.0 else 0.0)) * float(c["r"])
		var ground: Vector2 = (c["c"] as Vector2) + off - ArashiMath.FEET
		if (_step + int(c["i"])) % BODY_STEP == 0:
			e.call("carry_to", _open_spot(ground, c["c"]), CARRY_HOLD)
		_lift(c, ground - Vector2(0.0, float(c["z"])))


func _open_spot(want: Vector2, center: Vector2) -> Vector2:
	if not GameManager.is_position_blocked_by_walls(want):
		return want
	var home: Vector2 = center - ArashiMath.FEET
	var half: Vector2 = want.lerp(home, 0.5)
	return home if GameManager.is_position_blocked_by_walls(half) else half


func _land(id: int, c: Dictionary) -> void:
	_reset_sprite(c)
	_held.erase(id)
	var e: Node2D = c["e"]
	if not _land_heard:
		_land_heard = true
		_one_shot(&"r_land")
	if not _puppet():
		e.call("apply_stun", ArashiMath.R_LAND_STUN)
	if on_land.is_valid():
		on_land.call(e)


func _lift(c: Dictionary, visual: Vector2) -> void:
	var sp: Variant = c.get("sp")
	if not is_instance_valid(sp) or not (sp is Node2D):
		return
	var s: Node2D = sp as Node2D
	if not c.has("base"):
		c["base"] = s.position
	var host: Node2D = s.get_parent() as Node2D
	var k: float = maxf(0.01, absf(host.global_scale.y)) if host != null else 1.0
	s.position = (c["base"] as Vector2) + (visual - (c["e"] as Node2D).global_position) / k
	s.rotation = snappedf(float(c["rot"]) if float(c["z"]) > 6.0 else 0.0, PI * 0.25)


func _reset_sprite(c: Dictionary) -> void:
	var sp: Variant = c.get("sp")
	if c.has("base") and is_instance_valid(sp) and sp is Node2D:
		(sp as Node2D).position = c["base"]
		(sp as Node2D).rotation = 0.0
	c.erase("base")


func _process(delta: float) -> void:
	if body == null or not is_instance_valid(body):
		return
	if running:
		_size = minf(1.0, _size + delta / GROW_TIME)
	elif _fade > 0.0:
		_fade = maxf(0.0, _fade - delta / FADE_TIME)
	if _back == null or not _back.visible:
		return
	if _fade <= 0.0:
		_back.visible = false
		_front.visible = false
		return
	var g: Vector2 = body.global_scale.abs()
	var grown: float = 0.3 + 0.7 * smoothstep(0.0, 1.0, _size)
	var wide: float = grown * (1.0 + 0.25 * (1.0 - _fade))
	for s: AnimatedSprite2D in [_back, _front]:
		s.position = ArashiMath.FEET / g.y
		s.scale = Vector2(wide / g.x, grown / g.y)
		s.modulate.a = _fade
