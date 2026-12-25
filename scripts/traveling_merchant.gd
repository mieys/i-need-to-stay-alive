extends Node2D
class_name TravelingMerchant
const Loc := preload("res://scripts/localization.gd")


const VISIT_DURATION := 180.0
const COOLDOWN_MIN := 120.0
const COOLDOWN_MAX := 120.0
const INITIAL_DELAY_MIN := 60.0
const INITIAL_DELAY_MAX := 180.0
const VISIT_MAX_DISTANCE_FROM_PLAYERS := 1600.0

const BUSH_LAYER_PATHS := [
	"Shader Eklenecek/Çalılar",
	"Shader Eklenecek/Çalılar1",
	"Shader Eklenecek/Animasyonsuz çalılar",
]
const SPAWN_CLEARANCE_RADIUS := 90.0
const SPAWN_CANDIDATE_ATTEMPTS := 30

const ROW_ITEMS := 4
const STOCK_SIZE := 12
const ITEM_STOCK := 12
const ITEM_TIER_WEIGHTS := [0.5, 0.35, 0.15]

const INTERACT_RADIUS := 80.0

var _active: bool = false
var _visit_timer: float = 0.0
var _visit_ends_msec: int = 0
var _cooldown_timer: float = 0.0
var _visual: Node2D = null
var _current_stock: Array = []
var _rerolls_this_visit: int = 0
var _visit_started: bool = false

var _is_first_visit: bool = true
var _home_position: Vector2 = Vector2.ZERO

var _interact_area: Area2D = null
var _prompt_layer: CanvasLayer = null
var _prompt_label: Label = null
var _prompt_text: String = ""
var _player_near: bool = false
var _shop_screen: CanvasLayer = null

const MerchantShopScreenScript := preload("res://scripts/merchant_shop_screen.gd")
const HitchLogScript := preload("res://scripts/hitch_log.gd")
const ProtectionBubbleScript := preload("res://scripts/fx_merchant_bubble.gd")
const MerchantNpcScript := preload("res://scripts/merchant_npc.gd")


func _ready() -> void:
	NetworkManager.merchant_spawned.connect(_on_merchant_spawned)
	NetworkManager.merchant_departed.connect(_on_merchant_departed)
	NetworkManager.peer_needs_game_catchup.connect(_on_peer_needs_game_catchup)
	_cooldown_timer = randf_range(INITIAL_DELAY_MIN, INITIAL_DELAY_MAX)
	var player: Node = get_tree().get_first_node_in_group("player")
	if player and is_instance_valid(player):
		_home_position = player.global_position


func _on_peer_needs_game_catchup(peer_id: int) -> void:
	if not NetworkManager.is_host:
		return
	if not _active:
		return
	NetworkManager.broadcast_merchant_spawned.rpc_id(peer_id, GameManager.merchant_zone_pos, _current_stock)


func _process(delta: float) -> void:
	_process_interaction()
	if GameManager.is_game_over or GameManager.story_active:
		return
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		return
	if _active:
		_visit_timer -= delta
		if _visit_timer <= 0.0:
			_broadcast_departed()
		return
	_cooldown_timer -= delta
	if _cooldown_timer <= 0.0:
		var pos: Vector2 = _pick_spawn_position()
		if pos == Vector2.ZERO:
			_cooldown_timer = 15.0
			return
		_broadcast_spawned(pos, _generate_stock())
		_is_first_visit = false


func _broadcast_spawned(pos: Vector2, stock: Array) -> void:
	if NetworkManager.net_active(self):
		NetworkManager.broadcast_merchant_spawned.rpc(pos, stock)
	else:
		NetworkManager.merchant_spawned.emit(pos, stock)


func _broadcast_departed() -> void:
	if NetworkManager.net_active(self):
		NetworkManager.broadcast_merchant_departed.rpc()
	else:
		NetworkManager.merchant_departed.emit()


func _on_merchant_spawned(_pos: Vector2, _stock: Array) -> void:
	HitchLogScript.mark("merchant_spawned")
	_active = true
	_visit_timer = VISIT_DURATION
	_visit_ends_msec = Time.get_ticks_msec() + int(VISIT_DURATION * 1000.0)
	_current_stock = _generate_stock()
	if not _visit_started:
		_visit_started = true
		_rerolls_this_visit = 0
	GameManager.merchant_zone_active = true
	GameManager.merchant_zone_pos = _pos
	_spawn_visual(_pos)
	_create_interaction(_pos)


func _on_merchant_departed() -> void:
	_active = false
	_cooldown_timer = randf_range(COOLDOWN_MIN, COOLDOWN_MAX)
	GameManager.merchant_zone_active = false
	_current_stock = []
	_visit_started = false
	_free_visual()
	_free_interaction()
	if _shop_screen and is_instance_valid(_shop_screen):
		_shop_screen.queue_free()
	_shop_screen = null


func get_visit_time_left() -> float:
	if not _active:
		return 0.0
	return maxf(0.0, float(_visit_ends_msec - Time.get_ticks_msec()) / 1000.0)


func get_visit_duration() -> float:
	return VISIT_DURATION


func get_reroll_cost() -> int:
	return MerchantShopScreenScript.reroll_cost(_rerolls_this_visit)


func try_reroll_stock() -> Variant:
	var cost: int = get_reroll_cost()
	if GameManager.gold < cost:
		return null
	GameManager.spend_shop_gold(cost)
	_rerolls_this_visit += 1
	_current_stock = _generate_stock()
	return _current_stock


func _local_player_luck() -> float:
	var p: Node = get_tree().get_first_node_in_group("player")
	return float(p.luck) if (p != null and "luck" in p) else 0.0


func _generate_stock() -> Array:
	var stock: Array = []
	var candidates: Array = []
	for k in Items.KEYS:
		if Items.kademe(k) >= Items.KADEME_EPIK and Items.owns(GameManager.owned_items, k):
			continue
		if not Items.is_available(k, GameManager.selected_char_id):
			continue
		candidates.append(k)
	var picked: Array = []
	for kd in [Items.KADEME_PARCA, Items.KADEME_EPIK, Items.KADEME_EFSANEVI]:
		var pool: Array = candidates.filter(func(k: String) -> bool: return Items.kademe(k) == kd)
		pool.shuffle()
		for i in range(mini(ROW_ITEMS, pool.size())):
			picked.append(pool[i])
	for k in picked:
		stock.append({"type": "item", "key": k})
	return stock


func _pick_spawn_position() -> Vector2:
	var harita: Node = get_tree().current_scene.get_node_or_null("Harita")
	if not harita:
		return Vector2.ZERO
	var candidates: Array = []
	for path in BUSH_LAYER_PATHS:
		var layer := harita.get_node_or_null(path) as TileMapLayer
		if not layer:
			continue
		for cell in layer.get_used_cells():
			candidates.append(layer.to_global(layer.map_to_local(cell)))
	if candidates.is_empty():
		return Vector2.ZERO
	var off_corner: Array = candidates.filter(func(c: Vector2) -> bool: return not GameManager.is_spawn_blocked_by_early_corner(c))
	if not off_corner.is_empty():
		candidates = off_corner
	var anchors: Array[Vector2] = _players_anchor_positions()
	if _is_first_visit and not anchors.is_empty():
		var home: Vector2 = anchors[0]
		candidates.sort_custom(func(a: Vector2, b: Vector2) -> bool:
			return a.distance_squared_to(home) < b.distance_squared_to(home))
	else:
		candidates.shuffle()
		if not anchors.is_empty():
			var near: Array = candidates.filter(func(c: Vector2) -> bool:
				for a in anchors:
					if c.distance_to(a) <= VISIT_MAX_DISTANCE_FROM_PLAYERS:
						return true
				return false)
			if not near.is_empty():
				candidates = near
	var found: Vector2 = _first_valid_candidate(candidates, min(SPAWN_CANDIDATE_ATTEMPTS, candidates.size()))
	if found != Vector2.ZERO:
		return found
	if _is_first_visit and candidates.size() > SPAWN_CANDIDATE_ATTEMPTS:
		var rest: Array = candidates.slice(SPAWN_CANDIDATE_ATTEMPTS)
		rest.shuffle()
		return _first_valid_candidate(rest, min(SPAWN_CANDIDATE_ATTEMPTS, rest.size()))
	return Vector2.ZERO


func _players_anchor_positions() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var house: Node = get_tree().current_scene.get_node_or_null("HouseInterior")
	var smithy: Node = get_tree().current_scene.get_node_or_null("WeaponShop")
	for group_name in ["player", "remote_players"]:
		for p in get_tree().get_nodes_in_group(group_name):
			if not is_instance_valid(p) or p.get("is_dead") == true:
				continue
			if p.get("is_indoors") == true:
				if smithy and smithy.has_method("is_interior_position") and smithy.call("is_interior_position", (p as Node2D).global_position):
					out.append(smithy.call("get_exterior_anchor_pos"))
				elif house and house.get("_exterior_return_pos") is Vector2 and house.get("_exterior_return_pos") != Vector2.ZERO:
					out.append(house.get("_exterior_return_pos"))
				continue
			var rect: Rect2 = GameManager.get_map_world_rect()
			if rect.size != Vector2.ZERO and not rect.has_point((p as Node2D).global_position):
				continue
			out.append((p as Node2D).global_position)
	if out.is_empty() and _home_position != Vector2.ZERO:
		var rect2: Rect2 = GameManager.get_map_world_rect()
		if rect2.size == Vector2.ZERO or rect2.has_point(_home_position):
			out.append(_home_position)
	return out


func _first_valid_candidate(candidates: Array, attempts: int) -> Vector2:
	for i in range(attempts):
		var pos: Vector2 = candidates[i]
		if GameManager.is_position_blocked_by_terrain(pos):
			continue
		if _position_clear_of_entities(pos):
			return pos
	return Vector2.ZERO


func _create_protection_bubble() -> Node2D:
	var bubble := Node2D.new()
	bubble.name = "ProtectionBubble"
	bubble.set_script(ProtectionBubbleScript)
	bubble.radius = GameManager.MERCHANT_ZONE_RADIUS
	bubble.active = true
	return bubble


func _position_clear_of_entities(pos: Vector2) -> bool:
	for group_name in ["player", "remote_players", "enemies"]:
		for n in get_tree().get_nodes_in_group(group_name):
			if is_instance_valid(n) and pos.distance_to(n.global_position) < SPAWN_CLEARANCE_RADIUS:
				return false
	return true


const BakedMerchantScene := preload("res://scenes/seyyar_satici_baked.tscn")

func _spawn_visual(pos: Vector2) -> void:
	_free_visual()
	_visual = _load_baked_visual(pos)
	if not _visual:
		_visual = _create_placeholder_visual(pos)
	get_tree().current_scene.add_child(_visual)
	_visual.add_child(_create_protection_bubble())
	var npc: Node2D = MerchantNpcScript.new()
	_visual.add_child(npc)
	npc.call("configure")


func _free_visual() -> void:
	if _visual and is_instance_valid(_visual):
		_visual.queue_free()
	_visual = null


func _load_baked_visual(pos: Vector2) -> Node2D:
	var root: Node2D = BakedMerchantScene.instantiate() as Node2D
	if not root:
		return null
	var layers: Array = []
	for child in root.get_children():
		if child is TileMapLayer and not (child as TileMapLayer).get_used_cells().is_empty():
			layers.append(child)
	if layers.is_empty():
		root.free()
		return null
	var min_local: Vector2 = Vector2.ZERO
	var max_local: Vector2 = Vector2.ZERO
	var first: bool = true
	for layer: TileMapLayer in layers:
		for cell in layer.get_used_cells():
			var p: Vector2 = layer.map_to_local(cell)
			if first:
				min_local = p
				max_local = p
				first = false
			else:
				min_local.x = min(min_local.x, p.x)
				min_local.y = min(min_local.y, p.y)
				max_local.x = max(max_local.x, p.x)
				max_local.y = max(max_local.y, p.y)
	var center_offset: Vector2 = (min_local + max_local) * 0.5
	for layer: TileMapLayer in layers:
		layer.position -= center_offset
	root.global_position = pos
	return root


func _create_placeholder_visual(pos: Vector2) -> Node2D:
	var root := Node2D.new()
	root.name = "MerchantPlaceholder"
	root.global_position = pos
	var roof := Polygon2D.new()
	roof.polygon = PackedVector2Array([Vector2(-46, -20), Vector2(46, -20), Vector2(0, -50)])
	roof.color = Color(0.75, 0.15, 0.15, 1.0)
	root.add_child(roof)
	var body := Polygon2D.new()
	body.polygon = PackedVector2Array([Vector2(-40, -20), Vector2(40, -20), Vector2(48, 20), Vector2(-48, 20)])
	body.color = Color(0.55, 0.35, 0.15, 1.0)
	root.add_child(body)
	var label := Label.new()
	label.text = "Seyyar Satıcı"
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6, 1.0))
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 1.0))
	label.add_theme_constant_override("outline_size", 3)
	label.position = Vector2(-60, -80)
	label.size = Vector2(120, 20)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(label)
	return root


func _create_interaction(pos: Vector2) -> void:
	_free_interaction()
	_interact_area = Area2D.new()
	_interact_area.name = "MerchantInteractTrigger"
	_interact_area.collision_layer = 0
	_interact_area.collision_mask = 2
	_interact_area.position = pos
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = INTERACT_RADIUS
	shape.shape = circle
	_interact_area.add_child(shape)
	get_tree().current_scene.add_child(_interact_area)
	_interact_area.body_entered.connect(_on_interact_body_entered)
	_interact_area.body_exited.connect(_on_interact_body_exited)

	_prompt_layer = CanvasLayer.new()
	_prompt_layer.name = "MerchantPromptLayer"
	_prompt_layer.layer = 50
	UiHideScript.mark_layer(_prompt_layer)
	_prompt_label = Label.new()
	_prompt_text = Loc.t("Seyyar Satıcı ile konuşmak için %s tuşuna bas") % GameManager.get_action_key_label("interact")
	_prompt_label.text = _prompt_text
	_prompt_label.add_to_group(&"interact_prompt")
	_prompt_label.add_theme_font_size_override("font_size", 24)
	_prompt_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_label.offset_left = -220.0
	_prompt_label.offset_right = 220.0
	_prompt_label.offset_top = -262.0
	_prompt_label.offset_bottom = -222.0
	_prompt_label.visible = false
	preload("res://scripts/menu_dark_kit.gd").style_interact_prompt(_prompt_label)
	_prompt_layer.add_child(_prompt_label)
	add_child(_prompt_layer)


const UiHideScript := preload("res://scripts/ui_hide.gd")


func _free_interaction() -> void:
	if _interact_area and is_instance_valid(_interact_area):
		_interact_area.queue_free()
	_interact_area = null
	if _prompt_layer and is_instance_valid(_prompt_layer):
		_prompt_layer.queue_free()
	_prompt_layer = null
	_prompt_label = null
	_player_near = false


func _on_interact_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_player_near = true


func _on_interact_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		_player_near = false


func _process_interaction() -> void:
	if not _player_near or not _prompt_label:
		_hide_prompt()
		return
	var player: Node = get_tree().get_first_node_in_group("player")
	if not is_instance_valid(player):
		_hide_prompt()
		return
	if player.get("is_dead") == true:
		_hide_prompt()
		return
	if _shop_screen and is_instance_valid(_shop_screen):
		_hide_prompt()
		return
	_prompt_label.text = Loc.t("Seyyar Satıcı ile konuşmak için %s tuşuna bas") % GameManager.get_action_hint_label("interact")
	_prompt_label.visible = true
	var f_just_pressed: bool = Input.is_action_just_pressed("interact") and not bool(player.get("is_chat_typing"))
	if f_just_pressed:
		_open_shop_screen(player)


func _hide_prompt() -> void:
	if _prompt_label:
		_prompt_label.visible = false


func _open_shop_screen(player: Node) -> void:
	if _shop_screen and is_instance_valid(_shop_screen):
		return
	HitchLogScript.mark("shop_open")
	var t0: int = Time.get_ticks_usec()
	_shop_screen = MerchantShopScreenScript.new()
	get_tree().current_scene.add_child(_shop_screen)
	_shop_screen.setup(player, _current_stock, self)
	HitchLogScript.mark(Loc.t("shop_setup %.0f ms") % (float(Time.get_ticks_usec() - t0) / 1000.0))
	_shop_screen.closed.connect(func():
		HitchLogScript.mark("shop_close")
		_shop_screen = null
	)
