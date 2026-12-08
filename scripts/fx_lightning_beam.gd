extends Node2D


const CreatureDepthScript := preload("res://scripts/creature_depth.gd")
const LightningStrip := preload("res://scripts/lightning_strip.gd")
const ImpactFrames := preload("res://assets/fx/lightning_staff/impact_frames.tres")
const OrbFrames := preload("res://assets/fx/lightning_staff/orb_frames.tres")
const FLICKER_INTERVAL := 0.05
const AudioBusesScript := preload("res://scripts/audio_buses.gd")
const BEAM_SFX_DB := -7.5
var _remote_db: float = 0.0

const HIT_STREAMS := [
	preload("res://assets/audio/lightning/vurus_1.wav"),
	preload("res://assets/audio/lightning/vurus_2.wav"),
	preload("res://assets/audio/lightning/vurus_3.wav"),
	preload("res://assets/audio/lightning/vurus_4.wav"),
]
const CRIT_STREAM: AudioStream = preload("res://assets/audio/lightning/kritik.wav")
const STRIKE_STREAM: AudioStream = preload("res://assets/audio/lightning/ilk_cakis.wav")
const HIT_DB := -2.0
const CRIT_DB := -2.3
const STRIKE_DB := 0.3
const STRIKE_MIN_GAP_MS := 500
const HIT_REF_INTERVAL := 0.5
const DUCK_DB := -4.0
const DUCK_SEC := 0.12
static var _last_hit_idx: int = -1
static var _last_strike_ms: Dictionary = {}
var _hum_db: float = BEAM_SFX_DB
var _duck_left: float = 0.0

@onready var sfx: AudioStreamPlayer2D = get_node_or_null("Sfx")

var _origin: Node2D = null
var _target: Node2D = null

const BeamNetSmooth := preload("res://scripts/beam_net_smooth.gd")
var _net_smooth = BeamNetSmooth.new()
var _use_network_target: bool = false
var _network_target_pos: Vector2 = Vector2.ZERO
var _network_origin_pos: Vector2 = Vector2.ZERO

var _from_local: Vector2 = Vector2.ZERO
var _tiles := PackedInt32Array()
var _flicker_timer: float = 0.0
var _impact: AnimatedSprite2D = null
var _orb: AnimatedSprite2D = null
const StaffTipFxScript := preload("res://scripts/staff_tip_fx.gd")
var _hit_fx: Node2D = null


func _ready() -> void:
	top_level = true
	z_as_relative = false
	z_index = CreatureDepthScript.ABOVE_CREATURES_Z
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for old_name in ["Bolt", "Spark"]:
		var old: CanvasItem = get_node_or_null(old_name) as CanvasItem
		if old:
			old.visible = false
	_impact = _make_sprite(ImpactFrames)
	_orb = _make_sprite(OrbFrames)
	_hit_fx = StaffTipFxScript.make_hit_emitter(self)
	if sfx:
		sfx.volume_db = BEAM_SFX_DB
		sfx.finished.connect(sfx.play)
		sfx.play()


func _make_sprite(frames: SpriteFrames) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = frames
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(s)
	s.play("loop")
	s.frame = randi() % frames.get_frame_count("loop")
	return s


func setup(origin: Node2D, target: Node2D) -> void:
	_origin = origin
	_target = target
	_use_network_target = false


func setup_network(target_pos: Vector2, extra_data: Dictionary) -> void:
	_origin = null
	_target = null
	_remote_db = AudioBusesScript.remote_weapon_db()
	_hum_db = BEAM_SFX_DB + _remote_db
	if sfx:
		sfx.volume_db = _hum_db
	_use_network_target = true
	_network_target_pos = target_pos
	var fallback_origin: Vector2 = get_parent().global_position if get_parent() is Node2D else target_pos
	_network_origin_pos = Vector2(extra_data.get("from_pos", fallback_origin))
	_net_smooth.push(_network_origin_pos, _network_target_pos)


var _net_origin_node: Node2D = null


func set_net_origin(node: Node2D) -> void:
	_net_origin_node = node


func beam_to() -> Vector2:
	return _net_smooth.to_pos()


func update_target(target_pos: Vector2, origin_pos: Vector2 = Vector2.ZERO) -> void:
	_network_target_pos = target_pos
	if origin_pos != Vector2.ZERO:
		_network_origin_pos = origin_pos
	_net_smooth.push(_network_origin_pos, _network_target_pos)


func _process(delta: float) -> void:
	_net_smooth.step(delta)
	var from: Vector2 = global_position
	if _use_network_target:
		from = _net_smooth.from_pos()
		if _net_origin_node != null and is_instance_valid(_net_origin_node) and _net_origin_node.is_inside_tree():
			from = _net_origin_node.global_position
	elif _origin and is_instance_valid(_origin):
		from = _origin.global_position
	var to: Vector2 = global_position
	if _use_network_target:
		to = _net_smooth.to_pos()
	elif _target and is_instance_valid(_target):
		to = _target.global_position
	global_position = to
	if _hit_fx != null and is_instance_valid(_hit_fx):
		_hit_fx.emit_hit(to, delta)
	_from_local = from - to
	_orb.position = _from_local
	_flicker_timer -= delta
	if _flicker_timer <= 0.0 or _tiles.size() < LightningStrip.tile_count(from, to):
		_flicker_timer = FLICKER_INTERVAL
		_tiles = LightningStrip.reroll(LightningStrip.tile_count(from, to))
	if sfx and sfx.playing:
		sfx.pitch_scale = lerp(sfx.pitch_scale, randf_range(0.94, 1.08), 0.4)
		_hum_db = lerp(_hum_db, BEAM_SFX_DB + _remote_db + randf_range(-1.5, 1.5), 0.4)
		var duck_db: float = 0.0
		if _duck_left > 0.0:
			_duck_left = maxf(0.0, _duck_left - delta)
			duck_db = DUCK_DB * pow(_duck_left / DUCK_SEC, 2.0)
		sfx.volume_db = _hum_db + duck_db
	queue_redraw()


func play_tick_sfx(pos: Vector2, crit: bool, interval: float) -> Dictionary:
	var idx: int = randi() % HIT_STREAMS.size()
	if idx == _last_hit_idx:
		idx = (idx + 1) % HIT_STREAMS.size()
	_last_hit_idx = idx
	var data := {"crit": crit, "i": idx, "p": randf_range(0.94, 1.06), "r": rate_db(interval)}
	play_hit_at(get_tree(), pos, data, _remote_db, _use_network_target)
	duck()
	return data


func play_strike_sfx(pos: Vector2, owner_key: int) -> void:
	var now: int = Time.get_ticks_msec()
	if now - int(_last_strike_ms.get(owner_key, -100000)) < STRIKE_MIN_GAP_MS:
		return
	_last_strike_ms[owner_key] = now
	_one_shot(get_tree(), pos, STRIKE_STREAM, STRIKE_DB + _remote_db, randf_range(0.97, 1.03), _use_network_target)


func duck() -> void:
	_duck_left = DUCK_SEC


static func rate_db(interval: float) -> float:
	return 10.0 * log(clampf(interval / HIT_REF_INTERVAL, 0.05, 1.0)) / log(10.0)


static func play_hit_at(tree: SceneTree, pos: Vector2, data: Dictionary, extra_db: float, remote: bool) -> void:
	var crit: bool = bool(data.get("crit", false))
	var stream: AudioStream = CRIT_STREAM if crit else HIT_STREAMS[clampi(int(data.get("i", 0)), 0, HIT_STREAMS.size() - 1)]
	var db: float = (CRIT_DB if crit else HIT_DB) + float(data.get("r", 0.0)) + extra_db
	_one_shot(tree, pos, stream, db, float(data.get("p", 1.0)), remote)


static func _one_shot(tree: SceneTree, pos: Vector2, stream: AudioStream, db: float, pitch: float, remote: bool) -> void:
	if tree == null:
		return
	var parent: Node = tree.current_scene if tree.current_scene else tree.root
	var asp := AudioStreamPlayer2D.new()
	asp.stream = stream
	asp.volume_db = db
	asp.pitch_scale = pitch
	asp.max_distance = 900.0 if remote else 1500.0
	asp.attenuation = 1.6 if remote else 1.0
	parent.add_child(asp)
	asp.global_position = pos
	asp.finished.connect(asp.queue_free)
	asp.play()


func _draw() -> void:
	LightningStrip.draw(self, _from_local, Vector2.ZERO, _tiles)


func get_glow_segment() -> Array:
	return [to_global(_from_local), global_position]


func _exit_tree() -> void:
	if _hit_fx != null and is_instance_valid(_hit_fx):
		_hit_fx.release()
		_hit_fx = null
