extends Area2D


const ChestArt := preload("res://scripts/chest_art.gd")
const DropShadowScript := preload("res://scripts/drop_shadow.gd")
const SHADOW_Y := 8.0
const SPRITE_Y := SHADOW_Y - (ChestArt.CHEST_ANCHOR_PX.y - ChestArt.FRAME_PX * 0.5) * ChestArt.TEXEL
const SHAKE_OFFSETS := [-1.0, 1.0, -1.0, 1.0, 0.0]
const SHAKE_STEP_TIME := 0.05
const OPEN_HOLD := 0.25

@export var chest_tier: int = 0:
	set(val):
		chest_tier = val
		if is_inside_tree():
			_update_visual()
@export var is_elite: bool = false:
	set(val):
		is_elite = val
		if is_inside_tree():
			_update_visual()

var night_glow_color: Color:
	get:
		return Color(0.86, 0.64, 1.0) if is_elite else Color(1.0, 0.8, 0.45)
var bob_time: float = 0.0
var sprite: Sprite2D = null
const BOB_SPEED := 4.0
const BOB_AMP := 3.0
var _last_bob_offset: float = 0.0

func _ready() -> void:
	add_to_group("chest_drops")
	body_entered.connect(_on_body_entered)
	if not sprite:
		sprite = get_node_or_null("Sprite2D")
	bob_time = randf() * TAU
	_update_visual()
	DropShadowScript.attach(self, sprite, true, 3, Rect2(), true)
	_watch_shore.call_deferred()


func _watch_shore() -> void:
	preload("res://scripts/drop_shore_drift.gd").watch(self)


func _process(delta: float) -> void:
	bob_time += delta
	var bob_offset: float = sin(bob_time * BOB_SPEED) * BOB_AMP
	position.y += bob_offset - _last_bob_offset
	_last_bob_offset = bob_offset


func _update_visual() -> void:
	var s: Sprite2D = sprite if sprite else get_node_or_null("Sprite2D") as Sprite2D
	if s == null:
		return
	s.texture = ChestArt.sheet(is_elite)
	s.hframes = ChestArt.FRAME_COUNT
	s.vframes = 1
	s.frame = ChestArt.FRAME_CLOSED
	s.scale = Vector2.ONE * ChestArt.TEXEL
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.position = Vector2(0.0, SPRITE_Y)


var _is_opening: bool = false
var _awarded: bool = false

func _on_body_entered(body: Node) -> void:
	if _is_opening or _awarded or not is_instance_valid(body):
		return
	if not (body.is_in_group("player") or body.is_in_group("remote_players")):
		return

	if NetworkManager.is_multiplayer_active and get_meta("network_spawned", false):
		if not body.is_in_group("player"):
			return
		var drop_id: int = int(get_meta("drop_network_id", 0))
		if drop_id > 0:
			NetworkManager.request_drop_pickup.rpc_id(NetworkManager._host_peer_id(), drop_id, "chest")
			NetworkManager.discard_visual_drop(drop_id)
		queue_free()
		return

	_is_opening = true

	if body_entered.is_connected(_on_body_entered):
		body_entered.disconnect(_on_body_entered)

	if body.is_in_group("remote_players") or NetworkManager.is_multiplayer_active:
		_open_for_player(body)
	else:
		_award_chest_gold([])
		_open_chest_for(body)


func _open_chest_for(_body: Node, award_to_local: bool = true) -> void:
	_is_opening = true
	var sfx: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
	sfx.stream = load("res://Sound FX Starter Pack Vol. 1/Motions and Impacts/Impact Redwood.wav") as AudioStream
	sfx.pitch_scale = 0.6
	sfx.volume_db = 2.0
	add_child(sfx)
	sfx.play()
	sfx.finished.connect(sfx.queue_free)

	if sprite:
		sprite.position.y = SPRITE_Y
	var tw: Tween = create_tween()
	for dx: float in SHAKE_OFFSETS:
		tw.tween_callback(func() -> void:
			if sprite:
				sprite.position.x = dx * ChestArt.TEXEL
		).set_delay(SHAKE_STEP_TIME)
	tw.tween_callback(func() -> void:
		if sprite:
			sprite.frame = ChestArt.FRAME_OPEN
	)
	tw.tween_interval(OPEN_HOLD)
	tw.tween_property(self, "modulate:a", 0.0, 0.18)

	tw.tween_callback(func() -> void:
		if award_to_local:
			if is_elite:
				GameManager.add_pending_elite_chest()
			else:
				GameManager.add_pending_chest(chest_tier)
		if NetworkManager.is_multiplayer_active:
			var drop_id: int = int(get_meta("drop_network_id", 0))
			if drop_id > 0:
				NetworkManager.remove_drop.rpc(drop_id)
		queue_free()
	)


const CHEST_GOLD_MIN := 90
const CHEST_GOLD_MAX := 150
const CHEST_GOLD_CUT_PER_PLAYER := 0.10


static func chest_gold_share(amount: int, players: int) -> int:
	return maxi(1, int(round(float(amount) * maxf(0.1, 1.0 - CHEST_GOLD_CUT_PER_PLAYER * float(maxi(1, players) - 1)))))


func _award_chest_gold(chest_receivers: Array) -> void:
	if is_elite or get_meta("gold_awarded", false):
		return
	set_meta("gold_awarded", true)
	var amount: int = randi_range(CHEST_GOLD_MIN, CHEST_GOLD_MAX)
	if not NetworkManager.is_multiplayer_active:
		GameManager.add_pending_chest_gold(is_elite, chest_gold_share(amount, 1))
		return
	var participants: Array = NetworkManager.get_reward_participants(int(chest_receivers[0]) if not chest_receivers.is_empty() else 0, true)
	if participants.is_empty():
		return
	var share: int = chest_gold_share(amount, participants.size())
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
	var fx_shares: Dictionary = {}
	for p: Dictionary in participants:
		var pid: int = int(p["peer_id"])
		if chest_receivers.has(pid):
			if pid == local_id:
				GameManager.add_pending_chest_gold(is_elite, share)
			else:
				NetworkManager.queue_chest_gold.rpc_id(pid, is_elite, share)
			continue
		if pid == local_id:
			NetworkManager.grant_personal_gold(share)
		else:
			NetworkManager.grant_personal_gold.rpc_id(pid, share)
		fx_shares[pid] = share
	if not fx_shares.is_empty():
		NetworkManager._rpc_gold_share_fx.rpc(global_position, fx_shares)


func _open_for_player(player_node: Node) -> void:
	if _awarded:
		return
	_awarded = true
	set_meta("claimed", true)
	if not NetworkManager.is_multiplayer_active:
		if player_node and is_instance_valid(player_node) and player_node.is_in_group("player"):
			_open_chest_for(player_node)
			return
		queue_free()
		return
	var picker_id: int = 0
	var picker_is_local: bool = player_node != null and is_instance_valid(player_node) and player_node.is_in_group("player")
	if player_node and is_instance_valid(player_node):
		if picker_is_local:
			picker_id = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
		elif "peer_id" in player_node:
			picker_id = int(player_node.peer_id)
	if is_elite:
		if NetworkManager.host_award_elite_chest(picker_id) == 0 and picker_is_local:
			GameManager.add_pending_elite_chest()
	else:
		var winner_id: int = NetworkManager.host_award_chest(chest_tier, picker_id)
		if winner_id == 0 and picker_is_local:
			GameManager.add_pending_chest(chest_tier)
		_award_chest_gold([winner_id])
	if picker_is_local:
		_open_chest_for(player_node, false)
		return
	var drop_id2: int = int(get_meta("drop_network_id", 0))
	if drop_id2 > 0:
		NetworkManager.remove_drop.rpc(drop_id2)
	queue_free()
