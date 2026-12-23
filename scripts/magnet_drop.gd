extends Area2D


const DropAttractionScript := preload("res://scripts/drop_attraction.gd")
const DropShadowScript := preload("res://scripts/drop_shadow.gd")

var bob_time: float = 0.0
var _last_bob_offset: float = 0.0
const BOB_AMP := 1.5
const BOB_SPEED := 2.5


const EXPIRE_SECONDS := 300.0


func _ready() -> void:
	add_to_group("magnet_drops")
	bob_time = randf() * TAU
	body_entered.connect(_on_body_entered)
	DropShadowScript.attach(self, get_node_or_null("AnimatedSprite2D") as Node2D, true)
	get_tree().create_timer(EXPIRE_SECONDS).timeout.connect(_on_expire)
	_place_on_ground.call_deferred()


func _place_on_ground() -> void:
	DropAttractionScript.place_on_ground(self)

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


func _process(delta: float) -> void:
	bob_time += delta
	var bob_offset: float = sin(bob_time * BOB_SPEED) * BOB_AMP
	position.y += bob_offset - _last_bob_offset
	_last_bob_offset = bob_offset


func _on_body_entered(body: Node) -> void:
	if not (body.is_in_group("player") or body.is_in_group("remote_players")):
		return

	if NetworkManager.net_active(self) and get_meta("network_spawned", false):
		if not body.is_in_group("player"):
			return
		var drop_id: int = int(get_meta("drop_network_id", 0))
		if drop_id > 0:
			NetworkManager.request_drop_pickup.rpc_id(NetworkManager._host_peer_id(), drop_id, "magnet")
			NetworkManager.discard_visual_drop(drop_id)
		queue_free()
		return

	if get_meta("claimed", false):
		return
	set_meta("claimed", true)
	var target_peer_id: int = -1
	if NetworkManager.net_active(self):
		if body.is_in_group("player"):
			target_peer_id = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
		elif "peer_id" in body:
			target_peer_id = body.peer_id

	get_tree().call_group("xp_orbs", "attract_to_player", target_peer_id)
	get_tree().call_group("gold_drops", "attract_to_player", target_peer_id)
	var ft_scene: PackedScene = load("res://scenes/floating_text.tscn") as PackedScene
	if ft_scene != null:
		var ft: Node = ft_scene.instantiate()
		get_tree().current_scene.add_child(ft)
		ft.global_position = body.global_position + Vector2(14, -34)
		ft.setup("MIKNATIS!", Color(0.85, 0.35, 0.95))
	if NetworkManager.net_active(self):
		NetworkManager.sync_magnet_pickup.rpc(target_peer_id)
		var drop_id: int = int(get_meta("drop_network_id", 0))
		if drop_id > 0:
			NetworkManager.queue_remove_drop(drop_id)
	_play_pickup_sound()
	queue_free()


func _play_pickup_sound() -> void:
	var sfx: AudioStreamPlayer2D = get_node_or_null("PickupSound")
	if not sfx:
		return
	var world_pos: Vector2 = sfx.global_position
	remove_child(sfx)
	get_tree().current_scene.add_child(sfx)
	sfx.global_position = world_pos
	sfx.finished.connect(sfx.queue_free)
	sfx.play()
