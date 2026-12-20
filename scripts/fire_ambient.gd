extends AudioStreamPlayer


const AudioBuses := preload("res://scripts/audio_buses.gd")
const STREAM_PATH := "res://assets/audio/ocak_atesi_loop.ogg"
const CAMP_STREAM_PATH := "res://assets/audio/kamp_atesi_loop.ogg"
const GROUP := &"ates_sesi"
const MENU_GROUP := &"ates_sesi_menu"
const MAX_DB := -21.0
const CAMP_DB := -1.5
const MENU_DB := -7.5
const CAMP_NEAR := 30.0
const CAMP_FALLOFF_POWER := 2.5
const NEAR_CUTOFF_HZ := 11000.0
const FAR_CUTOFF_HZ := 900.0
const HEARTH_NEAR := 24.0
const HEARTH_FALLOFF_POWER := 1.6
const HEARTH_NEAR_CUTOFF_HZ := 5500.0
const HEARTH_FAR_CUTOFF_HZ := 700.0
const MENU_CUTOFF_HZ := 3500.0
const VIEW_HALF_WIDTH := 480.0
const PAN_MAX := 0.6
const SMOOTH_RATE := 4.0
const QUERY_INTERVAL := 0.2
const STOP_BELOW := 0.012
const REACH := {
	"demirci_ocagi": 380.0,
	"somine": 340.0,
	"soba": 340.0,
	"kazan_ocak": 300.0,
	"buyuk_mangal": 260.0,
	"kamp_atesi": 300.0,
	"mangal": 180.0,
	"mesale": 150.0,
	"kucuk_mesale": 120.0,
}
const CAMP_KINDS: Array[String] = ["kamp_atesi", "mesale", "kucuk_mesale"]
const GAIN := {
	"mesale": 0.55,
	"kucuk_mesale": 0.45,
}

var menu: bool = false
var _query_t: float = 0.0
var _target: float = 0.0
var _amount: float = 0.0
var _camp: bool = false
var _want_camp: bool = false
var _hearth_stream: AudioStream = null
var _camp_stream: AudioStream = null
var _want_cutoff: float = NEAR_CUTOFF_HZ
var _want_pan: float = 0.0
var _cutoff: float = NEAR_CUTOFF_HZ
var _pan: float = 0.0
var _want_far: float = 0.0
var _far: float = 0.0


static func mark(node: Node2D, kind: String) -> void:
	if not REACH.has(kind):
		return
	node.set_meta("ates_menzil", REACH[kind])
	node.set_meta("ates_kamp", CAMP_KINDS.has(kind))
	node.set_meta("ates_guc", GAIN.get(kind, 1.0))
	node.add_to_group(GROUP)


static func hearth_falloff(dist: float, reach: float) -> float:
	return pow(1.0 - hearth_far(dist, reach), HEARTH_FALLOFF_POWER)


static func hearth_far(dist: float, reach: float) -> float:
	return clampf((dist - HEARTH_NEAR) / maxf(reach - HEARTH_NEAR, 1.0), 0.0, 1.0)


static func hearth_cutoff(dist: float, reach: float) -> float:
	return HEARTH_NEAR_CUTOFF_HZ * pow(HEARTH_FAR_CUTOFF_HZ / HEARTH_NEAR_CUTOFF_HZ, hearth_far(dist, reach))


static func camp_falloff(dist: float, reach: float) -> float:
	return pow(1.0 - _camp_ratio(dist, reach), CAMP_FALLOFF_POWER)


static func camp_cutoff(dist: float, reach: float) -> float:
	return NEAR_CUTOFF_HZ * pow(FAR_CUTOFF_HZ / NEAR_CUTOFF_HZ, _camp_ratio(dist, reach))


static func _camp_ratio(dist: float, reach: float) -> float:
	return clampf((dist - CAMP_NEAR) / maxf(reach - CAMP_NEAR, 1.0), 0.0, 1.0)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	volume_db = -80.0
	if menu:
		add_to_group(MENU_GROUP)
	_hearth_stream = _load_loop(STREAM_PATH)
	_camp_stream = _load_loop(CAMP_STREAM_PATH)
	_camp = menu
	_want_camp = menu
	_use_loop()


func _use_loop() -> void:
	stream = _camp_stream if _camp else _hearth_stream
	bus = AudioBuses.fire_bus() if _camp else AudioBuses.hearth_bus()


static func _load_loop(path: String) -> AudioStream:
	if not ResourceLoader.exists(path):
		return null
	var s: AudioStream = load(path) as AudioStream
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	return s


func _process(delta: float) -> void:
	_query_t -= delta
	if _query_t <= 0.0:
		_query_t = QUERY_INTERVAL
		_target = _target_amount()
	var swap: bool = _want_camp != _camp
	var goal: float = 0.0 if swap else _target
	_amount += (goal - _amount) * (1.0 - exp(-SMOOTH_RATE * delta))
	if _amount < STOP_BELOW and goal < STOP_BELOW:
		if playing:
			stop()
		if swap:
			_camp = _want_camp
			_use_loop()
			_cutoff = _want_cutoff
			_pan = _want_pan
			_far = _want_far
		return
	if stream == null:
		return
	var base_db: float = MENU_DB if menu else (CAMP_DB if _camp else MAX_DB)
	volume_db = base_db + linear_to_db(clampf(_amount, STOP_BELOW, 1.0))
	if not swap:
		var blend: float = 1.0 - exp(-SMOOTH_RATE * delta) if playing else 1.0
		_cutoff = lerpf(_cutoff, _want_cutoff, blend)
		_pan = lerpf(_pan, _want_pan, blend)
		_far = lerpf(_far, _want_far, blend)
		if _camp:
			AudioBuses.set_fire_space(_cutoff, _pan)
		else:
			AudioBuses.set_hearth_space(_cutoff, _pan, _far)
	if not playing:
		play(randf() * maxf(stream.get_length() - 0.1, 0.0))


func _target_amount() -> float:
	if menu:
		_want_cutoff = MENU_CUTOFF_HZ
		_want_pan = 0.0
		return 1.0 if _is_front_menu_player() else 0.0
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return 0.0
	var p: Vector2 = player.global_position
	var view_scale: float = _view_scale()
	var best: float = 0.0
	for n: Node in get_tree().get_nodes_in_group(GROUP):
		var src := n as Node2D
		if src == null or not src.is_visible_in_tree():
			continue
		var camp: bool = bool(src.get_meta("ates_kamp", false))
		var reach: float = float(src.get_meta("ates_menzil", 0.0))
		var offset: Vector2 = src.global_position - p
		var dist: float = offset.length() * view_scale
		var amount: float = camp_falloff(dist, reach) if camp else hearth_falloff(dist, reach)
		amount *= float(src.get_meta("ates_guc", 1.0))
		if amount > best:
			best = amount
			_want_camp = camp
			_want_cutoff = camp_cutoff(dist, reach) if camp else hearth_cutoff(dist, reach)
			_want_far = 0.0 if camp else hearth_far(dist, reach)
			_want_pan = clampf(offset.x * view_scale / VIEW_HALF_WIDTH, -1.0, 1.0) * PAN_MAX
	return best


func _view_scale() -> float:
	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera == null or camera.zoom.x <= 0.0:
		return 1.0
	var half_width: float = get_viewport().get_visible_rect().size.x * 0.5 / camera.zoom.x
	return VIEW_HALF_WIDTH / maxf(half_width, 1.0)


func _is_front_menu_player() -> bool:
	var front: Node = null
	for n: Node in get_tree().get_nodes_in_group(MENU_GROUP):
		var host := n.get_parent() as CanvasItem
		if host != null and host.is_visible_in_tree() and not n.is_queued_for_deletion():
			front = n
	return front == self
