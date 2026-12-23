extends Area2D

const DropAttractionScript := preload("res://scripts/drop_attraction.gd")
const DropShadowScript := preload("res://scripts/drop_shadow.gd")
const PetCatalog := preload("res://scripts/pet_catalog.gd")

const FOOD_TIER_TEXTURES: Dictionary = {
	1: "res://assets/food/apple.png",
	2: "res://assets/food/drumstick.png",
	3: "res://assets/food/bread.png",
	4: "res://assets/food/soup.png",
	5: "res://assets/food/platter.png",
}

const FOOD_TIER_HEAL_PERCENT: Dictionary = {
	1: 0.08,
	2: 0.16,
	3: 0.24,
	4: 0.32,
	5: 0.40,
}

const DEFAULT_TIER := 1

const TARGET_PIXEL_SIZE := 32.0

@export var tier: int = DEFAULT_TIER:
	set(val):
		tier = val
		_update_visual()

var bob_time: float = 0.0
var _last_bob_offset: float = 0.0
const BOB_AMP := 1.5
const BOB_SPEED := 2.5
var sprite: Sprite2D = null


func get_heal_percent() -> float:
	return FOOD_TIER_HEAL_PERCENT.get(tier, FOOD_TIER_HEAL_PERCENT[DEFAULT_TIER])


func get_heal_amount(eater_max_health: float = 100.0) -> float:
	return get_heal_percent() * eater_max_health


const EXPIRE_SECONDS := 300.0


func _ready() -> void:
	add_to_group("food_drops")
	bob_time = randf() * TAU
	body_entered.connect(_on_body_entered)
	if not sprite:
		sprite = get_node_or_null("Sprite2D")
	_update_visual()
	DropShadowScript.attach(self, sprite, true)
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


func _update_visual() -> void:
	var s: Sprite2D = sprite if sprite else get_node_or_null("Sprite2D") as Sprite2D
	if not s:
		return
	var path: String = FOOD_TIER_TEXTURES.get(tier, FOOD_TIER_TEXTURES[DEFAULT_TIER]) as String
	var tex: Texture2D = load(path) as Texture2D
	if not tex:
		var img: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
		if img:
			tex = ImageTexture.create_from_image(img)
	if tex:
		s.texture = tex
		var longest: float = max(tex.get_width(), tex.get_height())
		if longest > 0.0:
			s.scale = Vector2.ONE * (TARGET_PIXEL_SIZE / longest)


var _zone_blocked_body: Node = null


func _process(delta: float) -> void:
	bob_time += delta
	var bob_offset: float = sin(bob_time * BOB_SPEED) * BOB_AMP
	position.y += bob_offset - _last_bob_offset
	_last_bob_offset = bob_offset
	if _zone_blocked_body != null:
		var b: Node = _zone_blocked_body
		if not is_instance_valid(b) or not overlaps_body(b as PhysicsBody2D):
			_zone_blocked_body = null
		elif b.get("is_in_merchant_zone") != true:
			_zone_blocked_body = null
			_on_body_entered(b)


func _on_body_entered(body: Node) -> void:
	if not is_instance_valid(body):
		return
	if body.get("is_in_merchant_zone") == true:
		_zone_blocked_body = body
		return

	if NetworkManager.net_active(self) and get_meta("network_spawned", false):
		if not body.is_in_group("player"):
			return
		if body.has_method("on_food_picked_up"):
			body.on_food_picked_up()
		var drop_id: int = int(get_meta("drop_network_id", 0))
		if drop_id > 0:
			NetworkManager.request_drop_pickup.rpc_id(NetworkManager._host_peer_id(), drop_id, "food")
			NetworkManager.discard_visual_drop(drop_id)
		queue_free()
		return

	if get_meta("claimed", false):
		return
	if body.is_in_group("player"):
		if body.has_method("on_food_picked_up"):
			body.on_food_picked_up()
		if body.has_method("take_damage"):
			var healed: float = min(get_heal_amount(body.max_health) * PetCatalog.consumable_mult(body), body.max_health - body.health)
			if healed > 0:
				body.health += healed
				body.health_changed.emit(body.health, body.max_health)
				var ft_scene: PackedScene = load("res://scenes/floating_text.tscn") as PackedScene
				if ft_scene != null:
					var ft: Node = ft_scene.instantiate()
					get_tree().current_scene.add_child(ft)
					ft.follow_target = body
					ft.follow_offset = Vector2(0, -30)
					ft.global_position = body.global_position + Vector2(0, -30)
					ft.setup("%d" % int(healed), Color(0.4, 0.9, 0.45), true)
				if NetworkManager.net_active(self):
					var target_peer: int = body.get("peer_id") if "peer_id" in body else 0
					if target_peer > 0:
						NetworkManager.sync_food_heal.rpc(healed, target_peer)
	elif body.is_in_group("remote_players"):
		if body.has_method("heal"):
			body.heal(get_heal_amount(float(body.max_health) if "max_health" in body else 100.0) * PetCatalog.consumable_mult(body))
	else:
		return

	set_meta("claimed", true)
	if NetworkManager.net_active(self):
		var drop_id: int = int(get_meta("drop_network_id", 0))
		if drop_id > 0:
			NetworkManager.queue_remove_drop(drop_id)
	queue_free()
