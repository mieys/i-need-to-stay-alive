extends Area2D

const DropAttraction := preload("res://scripts/drop_attraction.gd")
const DropMerge := preload("res://scripts/drop_merge.gd")
const DropShadowScript := preload("res://scripts/drop_shadow.gd")

const KillGold := preload("res://scripts/kill_gold.gd")

const ATTRACT_ACCEL := 720.0
const MAX_ATTRACT_SPEED := 496.0
const BOB_AMP := 1.5
const BOB_SPEED := 2.5
const SPIN_PAUSE_MIN := 2.5
const SPIN_PAUSE_MAX := 5.0

const BURST_RADIUS := 80.0
const BURST_WINDOW_MSEC := 1200
const POP_TIME := 0.45
const POP_HEIGHT := 34.0
static var _bursts: Array = []

var amount: int = 1
var visual_asleep: bool = false
var is_boss_gold: bool = false
var bob_time: float = 0.0
var _last_bob_offset: float = 0.0
var _spin_wait: float = 0.0
var is_magnetized: bool = false
var attract_speed: float = 0.0
var magnet_target_peer_id: int = -1
var _collected: bool = false


const EXPIRE_SECONDS := 300.0


static func note_burst(pos: Vector2) -> void:
	_bursts = _bursts.filter(func(b: Array) -> bool: return int(b[1]) > Time.get_ticks_msec())
	_bursts.append([pos, Time.get_ticks_msec() + BURST_WINDOW_MSEC])


static func burst_origin(pos: Vector2) -> Vector2:
	for b: Array in _bursts:
		if int(b[1]) > Time.get_ticks_msec() and (b[0] as Vector2).distance_to(pos) <= BURST_RADIUS:
			return b[0]
	return Vector2.INF


func _enter_tree() -> void:
	if not get_meta("network_spawned", false):
		DropMerge.register(DropMerge.KIND_GOLD, self)


func _exit_tree() -> void:
	DropMerge.unregister(self)


func can_merge(_tier: int, max_merged: int) -> bool:
	return not is_boss_gold and not _collected and not is_magnetized and not is_queued_for_deletion() and not get_meta("claimed", false) and not get_meta("network_spawned", false) and int(get_meta("merged_n", 1)) < max_merged


func merge_in(add_amount: int) -> void:
	amount += add_amount
	set_meta("merged_n", int(get_meta("merged_n", 1)) + 1)


func _ready() -> void:
	add_to_group("gold_drops")
	body_entered.connect(_on_body_entered)
	DropShadowScript.attach(self, get_node_or_null("AnimatedSprite2D") as Node2D, true)
	bob_time = randf() * TAU
	var spr: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if spr != null:
		spr.animation_looped.connect(_on_spin_looped.bind(spr))
		_on_spin_looped(spr)
		_spin_wait = randf_range(0.2, SPIN_PAUSE_MAX)
	get_tree().create_timer(EXPIRE_SECONDS).timeout.connect(_on_expire)
	_place_on_ground.call_deferred()


func _place_on_ground() -> void:
	DropAttraction.place_on_ground(self)
	var from: Vector2 = burst_origin(global_position)
	var spr: Node2D = get_node_or_null("AnimatedSprite2D") as Node2D
	if from == Vector2.INF or spr == null:
		return
	var off: Vector2 = to_local(from) - to_local(global_position)
	spr.visible = false
	var tw: Tween = spr.create_tween()
	tw.tween_method(_set_pop.bind(spr, off), 0.0, 1.0, POP_TIME)


static func _set_pop(k: float, spr: Node2D, off: Vector2) -> void:
	spr.visible = true
	spr.position = off * (1.0 - k) - Vector2(0.0, POP_HEIGHT * 4.0 * k * (1.0 - k))


func _on_expire() -> void:
	if not is_instance_valid(self) or get_meta("network_spawned", false):
		return
	if NetworkManager.net_active(self):
		if not NetworkManager.is_host:
			return
		var drop_id: int = int(get_meta("drop_network_id", 0))
		if drop_id > 0:
			NetworkManager.queue_remove_drop(drop_id)
	queue_free()


func _on_spin_looped(spr: AnimatedSprite2D) -> void:
	spr.pause()
	spr.frame = 0
	_spin_wait = randf_range(SPIN_PAUSE_MIN, SPIN_PAUSE_MAX)


func _process(delta: float) -> void:
	if _spin_wait > 0.0:
		_spin_wait -= delta
		if _spin_wait <= 0.0:
			var spr: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
			if spr != null:
				spr.play()
	bob_time += delta
	var bob_offset: float = sin(bob_time * BOB_SPEED) * BOB_AMP
	position.y += bob_offset - _last_bob_offset
	_last_bob_offset = bob_offset


func attract_to_player(target_peer_id: int = -1) -> void:
	is_magnetized = true
	magnet_target_peer_id = target_peer_id
	DropAttraction.wake(self)


func _physics_process(delta: float) -> void:
	var player: Node2D = DropAttraction.attraction_target(self, is_magnetized, magnet_target_peer_id)
	if player == null:
		if DropAttraction.last_query_far:
			DropAttraction.put_to_sleep(self)
		return
	attract_speed = min(attract_speed + ATTRACT_ACCEL * delta, MAX_ATTRACT_SPEED)
	global_position = global_position.move_toward(player.global_position, attract_speed * delta)


func _on_body_entered(body: Node) -> void:
	if not is_instance_valid(body):
		return
	if not (body.is_in_group("player") or body.is_in_group("remote_players")):
		return
	if _collected or is_queued_for_deletion():
		return
	if NetworkManager.net_active(self) and get_meta("network_spawned", false) and not body.is_in_group("player"):
		return
	_collected = true

	if NetworkManager.net_active(self) and get_meta("network_spawned", false):
		var drop_id: int = int(get_meta("drop_network_id", 0))
		if drop_id > 0:
			NetworkManager.request_drop_pickup.rpc_id(NetworkManager._host_peer_id(), drop_id, "gold")
			NetworkManager.discard_visual_drop(drop_id)
		queue_free()
		return

	var shared: bool = is_boss_gold and NetworkManager.net_active(self) and NetworkManager.host_share_boss_gold(amount, global_position, body)
	var played_sound: bool = false
	var keep: int = amount
	if not shared and not is_boss_gold and NetworkManager.net_active(self):
		keep = NetworkManager.host_split_creature_gold(amount, global_position, body)
	if shared:
		pass
	elif body.is_in_group("player"):
		KillGold.credit(get_tree(), keep, body.global_position)
		played_sound = keep > 0
	elif body.has_method("collect_gold") and keep > 0:
		body.collect_gold(keep)

	if NetworkManager.net_active(self):
		var drop_id: int = int(get_meta("drop_network_id", 0))
		if drop_id > 0:
			NetworkManager.queue_remove_drop(drop_id)
	if not played_sound:
		_play_pickup_sound()
	queue_free()


func _play_pickup_sound() -> void:
	var sfx: AudioStreamPlayer2D = get_node_or_null("PickupSound")
	if sfx == null or get_tree().current_scene == null:
		return
	var world_pos: Vector2 = sfx.global_position
	remove_child(sfx)
	get_tree().current_scene.add_child(sfx)
	sfx.global_position = world_pos
	sfx.finished.connect(sfx.queue_free)
	sfx.play()
