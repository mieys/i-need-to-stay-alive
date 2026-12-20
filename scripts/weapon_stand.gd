extends Node2D


const TEX: Texture2D = preload("res://assets/silah_standi/kaide.png")
const AnchorScript := preload("res://scripts/weapon_stand_anchor.gd")
const RemotePlayerScene: PackedScene = preload("res://scenes/remote_player.tscn")
const SPRITE_OFFSET := Vector2(-16, -27)
const DEPTH_HEIGHT := 30.0
const DEPTH_HALF_WIDTH := 18.0
const BODY_RADIUS := 13.0
const OWNER_ROOT_SCALE := 0.5
const HAND_SLOT_Y := preload("res://scripts/weapon_follow_math.gd").SLOT_TOP_Y
const STAND_WEAPON_Y := -96.0

var stand_id: int = 0
var weapon_owner: int = 0
var weapon_key: String = ""
var block_radius: float = BODY_RADIUS
var anchor: Node2D = null
var real_weapon: Node = null
var mounted: bool = false
var weapon_y: float = STAND_WEAPON_Y * OWNER_ROOT_SCALE
var power: float = 1.0

var _spr: Sprite2D = null
var _puppet: Node2D = null


func setup(id: int) -> void:
	stand_id = id
	name = "SilahStandi_%d" % id


func _ready() -> void:
	if not mounted:
		add_to_group("move_blockers")
		add_to_group("weapon_stands")
		_spr = Sprite2D.new()
		_spr.texture = TEX
		_spr.centered = false
		_spr.offset = SPRITE_OFFSET
		_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_spr)
	anchor = AnchorScript.new()
	anchor.name = "Anchor"
	anchor.scale = Vector2.ONE * OWNER_ROOT_SCALE
	anchor.set("net_vfx_id", -stand_id)
	add_child(anchor)


func block_center() -> Vector2:
	return global_position + Vector2(0, -6)


func has_weapon() -> bool:
	return not weapon_key.is_empty()


func set_mount(y: float, p_power: float) -> void:
	weapon_y = y
	power = p_power
	_fit_weapon()


func _fit_weapon() -> void:
	if is_instance_valid(real_weapon):
		if mounted and real_weapon.has_method("set_icon_offset"):
			real_weapon.call("set_icon_offset", Vector2(0.0, weapon_y / OWNER_ROOT_SCALE))
		if real_weapon.has_method("set_mount_power"):
			real_weapon.call("set_mount_power", power)
	if is_instance_valid(_puppet):
		_puppet.position = Vector2(0.0, weapon_y - HAND_SLOT_Y * OWNER_ROOT_SCALE)


func set_weapon_view(key: String, w_owner: int, tier: int, local_weapon: Node) -> void:
	weapon_key = key
	weapon_owner = w_owner
	_clear_puppet()
	real_weapon = local_weapon
	_fit_weapon()
	if key.is_empty() or is_instance_valid(local_weapon):
		return
	_build_puppet(key, tier)


func _clear_puppet() -> void:
	if is_instance_valid(_puppet):
		_puppet.queue_free()
	_puppet = null


func _build_puppet(key: String, tier: int) -> void:
	var rp: CharacterBody2D = RemotePlayerScene.instantiate() as CharacterBody2D
	rp.set("copy_mode", true)
	rp.set("stand_mode", true)
	rp.name = "StandPuppet"
	add_child(rp)
	for g: StringName in [&"player_ally", &"remote_players", &"remote_allies", &"pvp_rivals"]:
		rp.remove_from_group(g)
	rp.collision_layer = 0
	rp.collision_mask = 0
	rp.position = Vector2(0.0, weapon_y - HAND_SLOT_Y * OWNER_ROOT_SCALE)
	for prop: String in ["anim", "name_label", "overhead_bar", "shield_visual"]:
		var n: Variant = rp.get(prop)
		if n is CanvasItem:
			(n as CanvasItem).visible = false
	for path: String in ["Shadow", "ShieldVisual"]:
		var c: Node = rp.get_node_or_null(path)
		if c is CanvasItem:
			(c as CanvasItem).visible = false
	rp.call("update_weapon_visuals", [key], {key: tier})
	_puppet = rp


func _raise_weapon() -> void:
	if is_instance_valid(real_weapon) and real_weapon is CanvasItem:
		var z: int = int(get_parent().get("z_index")) + 1
		if (real_weapon as CanvasItem).z_index != z:
			(real_weapon as CanvasItem).z_index = z


func puppet() -> Node:
	return _puppet if is_instance_valid(_puppet) else null


func _process(_delta: float) -> void:
	if mounted:
		_raise_weapon()
		return
	var behind: bool = false
	for group_name in ["player", "remote_players"]:
		for p: Node in get_tree().get_nodes_in_group(group_name):
			if not (p is Node2D) or not is_instance_valid(p):
				continue
			var feet: Vector2 = (p as Node2D).global_position + Vector2(0.0, 12.75)
			if feet.y < global_position.y and feet.y > global_position.y - DEPTH_HEIGHT and absf(feet.x - global_position.x) < DEPTH_HALF_WIDTH:
				behind = true
	z_index = 2 if behind else 0
