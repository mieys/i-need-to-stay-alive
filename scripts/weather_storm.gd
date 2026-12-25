extends Node


const CameraShakeScript: GDScript = preload("res://scripts/camera_shake.gd")
const StrikeScene := preload("res://scenes/fx_storm_strike.tscn")
const DropAttraction := preload("res://scripts/drop_attraction.gd")
const DISTANT_SOUNDS := ["res://assets/audio/storm/thunder_distant_1.wav", "res://assets/audio/storm/thunder_distant_2.wav"]

const STRIKE_RADIUS := 56.0
const STRIKE_Y_RATIO := 34.0 / 56.0
const WARN_TIME := 1.3
const STRIKE_MIN_INTERVAL := 3.5
const STRIKE_MAX_INTERVAL := 8.0
const STRIKE_MIN_STORM := 0.7
const STRIKE_MAX_OFFSET := 460.0
const ENEMY_DAMAGE_RATIO := 0.40
const BOSS_DAMAGE_RATIO := 0.06
const ENEMY_SHIELD_PEN := 0.5
const PLAYER_DAMAGE_RATIO := 0.12
const FLASH_RANGE := 1100.0
const FLASH_PEAK := 0.35
const FLASH_DECAY := 1.4
const DISTANT_MIN_INTERVAL := 6.0
const DISTANT_MAX_INTERVAL := 14.0

var storm: float = 0.0
var indoors: bool = false
var flash: float = 0.0

var _strike_timer: float = 4.0
var _strike_hold: float = 0.0
var _distant_timer: float = 5.0
var _flash_queue: Array = []
var _distant_players: Array[AudioStreamPlayer] = []


func _ready() -> void:
	NetworkManager.lightning_strike_received.connect(_on_strike_received)
	for i in 2:
		var dp := AudioStreamPlayer.new()
		dp.process_mode = Node.PROCESS_MODE_ALWAYS
		dp.bus = preload("res://scripts/audio_buses.gd").ambient_bus()
		add_child(dp)
		_distant_players.append(dp)


func set_storm(value: float, p_indoors: bool) -> void:
	storm = value
	indoors = p_indoors


func hold_strikes(seconds: float) -> void:
	_strike_hold = seconds


func is_authority() -> bool:
	return not NetworkManager.net_active(self) or NetworkManager.is_host


func _process(delta: float) -> void:
	_update_flash(delta)
	_strike_hold = maxf(0.0, _strike_hold - delta)
	if storm <= 0.01:
		return
	if is_authority() and storm >= STRIKE_MIN_STORM and _strike_hold <= 0.0 and not GameManager.story_active:
		_strike_timer -= delta
		if _strike_timer <= 0.0:
			_strike_timer = randf_range(STRIKE_MIN_INTERVAL, STRIKE_MAX_INTERVAL)
			var pos: Variant = _pick_strike_position()
			if pos != null:
				_announce_strike(pos as Vector2)
	if not indoors:
		_distant_timer -= delta
		if _distant_timer <= 0.0:
			_distant_timer = randf_range(DISTANT_MIN_INTERVAL, DISTANT_MAX_INTERVAL)
			_distant_thunder()


func _announce_strike(pos: Vector2) -> void:
	if NetworkManager.net_active(self):
		NetworkManager.broadcast_lightning_strike.rpc(pos)
	else:
		_on_strike_received(pos)


func debug_force_strike() -> bool:
	if not is_authority():
		return false
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p == null:
		return false
	_announce_strike(p.global_position + Vector2.from_angle(randf() * TAU) * randf_range(40.0, 120.0))
	return true


func _pick_strike_position() -> Variant:
	var anchors: Array[Node2D] = []
	for n: Node in [get_tree().get_first_node_in_group("player")] + get_tree().get_nodes_in_group("remote_players"):
		var p := n as Node2D
		if p == null or not is_instance_valid(p) or p.get("is_dead") == true:
			continue
		if p.has_method("is_indoors_now") and bool(p.call("is_indoors_now")):
			continue
		if p.get("is_indoors") == true:
			continue
		if str(p.get("in_dungeon") if p.get("in_dungeon") != null else "") != "":
			continue
		anchors.append(p)
	if anchors.is_empty():
		return null
	var a: Node2D = anchors[randi() % anchors.size()]
	return a.global_position + Vector2.from_angle(randf() * TAU) * STRIKE_MAX_OFFSET * sqrt(randf())


func _on_strike_received(pos: Vector2) -> void:
	var scene_root: Node = get_tree().current_scene
	if scene_root == null:
		return
	var fx: Node2D = StrikeScene.instantiate()
	fx.set("warn_time", WARN_TIME)
	fx.set("on_strike", _on_strike_landed)
	fx.set("play_sounds", not indoors)
	scene_root.add_child(fx)
	fx.global_position = pos
	DropAttraction.place_on_ground(fx)


func _on_strike_landed(pos: Vector2) -> void:
	_apply_damage(pos)
	if indoors:
		return
	CameraShakeScript.add_at(pos, 0.5, 1400.0)
	var cam := get_viewport().get_camera_2d()
	if cam and cam.get_screen_center_position().distance_to(pos) <= FLASH_RANGE:
		flash = maxf(flash, FLASH_PEAK)


static func in_strike_area(point: Vector2, center: Vector2) -> bool:
	var d: Vector2 = point - center
	return (d.x / STRIKE_RADIUS) ** 2 + (d.y / (STRIKE_RADIUS * STRIKE_Y_RATIO)) ** 2 <= 1.0


func _apply_damage(pos: Vector2) -> void:
	if is_authority():
		for n: Node in get_tree().get_nodes_in_group("enemies"):
			var e := n as Node2D
			if e == null or not is_instance_valid(e) or e.get("is_dead") == true:
				continue
			if not in_strike_area(e.global_position, pos) or not e.has_method("take_damage_host"):
				continue
			var ratio: float = BOSS_DAMAGE_RATIO if e.get("is_boss") == true else ENEMY_DAMAGE_RATIO
			e.call("take_damage_host", float(e.get("max_health")) * ratio, false, ENEMY_SHIELD_PEN, 0)
	var lp := get_tree().get_first_node_in_group("player") as Node2D
	if lp == null or lp.get("is_dead") == true or lp.get("is_downed") == true:
		return
	if in_strike_area(lp.global_position, pos) and lp.has_method("take_special_damage"):
		lp.call("take_special_damage", float(lp.get("max_health")) * PLAYER_DAMAGE_RATIO, null, "lightning")


func _update_flash(delta: float) -> void:
	if not _flash_queue.is_empty():
		var q: Array = _flash_queue[0]
		q[0] = float(q[0]) - delta
		if float(q[0]) <= 0.0:
			flash = maxf(flash, float(q[1]))
			_flash_queue.pop_front()
	if flash > 0.0:
		flash = maxf(0.0, flash - delta * FLASH_DECAY)


func _distant_thunder() -> void:
	flash = maxf(flash, randf_range(0.08, 0.14))
	var path: String = DISTANT_SOUNDS[randi() % DISTANT_SOUNDS.size()]
	var player: AudioStreamPlayer = null
	for dp in _distant_players:
		if not dp.playing and not dp.has_meta(&"reserved"):
			player = dp
			break
	if not ResourceLoader.exists(path) or player == null:
		return
	player.set_meta(&"reserved", true)
	player.stream = load(path)
	player.volume_db = -16.0 + 4.0 * (storm - 1.0)
	player.pitch_scale = randf_range(0.85, 1.05)
	get_tree().create_timer(randf_range(0.3, 0.9), false).timeout.connect(func() -> void:
		if is_instance_valid(player):
			player.remove_meta(&"reserved")
			if not indoors:
				player.play())
