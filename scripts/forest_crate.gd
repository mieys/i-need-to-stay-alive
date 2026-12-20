extends "res://scripts/mission_target.gd"


const EnemyScript := preload("res://scripts/enemy.gd")
const KillGoldScript := preload("res://scripts/kill_gold.gd")
const GoldDropScene: PackedScene = preload("res://scenes/gold_drop.tscn")
const GoldDropScript := preload("res://scripts/gold_drop.gd")
const ShardDropScript := preload("res://scripts/weapon_shard_drop.gd")
const ChestDropScene: PackedScene = preload("res://scenes/chest_drop.tscn")
const TEX_SMALL: Texture2D = preload("res://assets/orman_kutusu/kutu_kucuk.png")
const TEX_BIG: Texture2D = preload("res://assets/orman_kutusu/kutu_buyuk.png")

const MISSION_ID := 900002
const COINS := [[5, 7], [9, 12]]
const GOLD := [[20, 30], [45, 65]]
const CHEST_CHANCE := [0.10, 0.25]
const SHARD_CHANCE := [0.15, 0.35]
const SCATTER_MIN := 18.0
const SCATTER_MAX := [40.0, 58.0]
const WOOD_TINT := Color(0.85, 0.6, 0.35)
const SHADOW_PAD := 3

var big: bool = false
var _spr: Sprite2D = null
var _shown_health: float = -1.0


func _init() -> void:
	_body_radius = 9.0
	block_radius = 8.0
	bar_offset = -34.0
	dmg_spawn_offset = Vector2(0, -20)


func _ready() -> void:
	super._ready()
	add_to_group("forest_crates")
	_refresh_bar()


func _build_visual() -> void:
	var tex: Texture2D = TEX_BIG if big else TEX_SMALL
	_spr = Sprite2D.new()
	_spr.texture = tex
	_spr.centered = false
	_spr.offset = Vector2(-tex.get_width() / 2, -tex.get_height() + SHADOW_PAD)
	_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_spr)


func _refresh_bar() -> void:
	super._refresh_bar()
	if _overhead_bar:
		_overhead_bar.visible = health < max_health
	if _shown_health >= 0.0 and health < _shown_health - 0.01 and _spr != null:
		_wobble()
	_shown_health = health


func _wobble() -> void:
	var tw := _spr.create_tween()
	tw.tween_property(_spr, "position", Vector2(1.5, 0), 0.04)
	tw.tween_property(_spr, "position", Vector2(-1.5, 0), 0.06)
	tw.tween_property(_spr, "position", Vector2.ZERO, 0.04)


func _die() -> void:
	if is_dead:
		return
	super._die()
	if _is_host_simulated:
		_drop_loot()


func _on_death_fx() -> void:
	spawn_burst(get_tree(), global_position + Vector2(0, -8), WOOD_TINT, 1.4 if big else 0.9)
	GoldDropScript.note_burst(global_position)


func _current_tier() -> int:
	var spawner: Node = get_tree().get_first_node_in_group("enemy_spawner")
	if spawner != null and spawner.has_method("_current_tier"):
		return int(spawner.call("_current_tier"))
	return 1


static func coin_split(total: int, count: int) -> Array[int]:
	var out: Array[int] = []
	var left: int = maxi(total, count)
	for i in range(count):
		var share: int = floori(float(left) / float(count - i))
		out.append(share)
		left -= share
	return out


func _drop_loot() -> void:
	if GameManager.debug_no_drops:
		return
	var tree: SceneTree = get_tree()
	var root: Node = tree.current_scene if tree != null else null
	if root == null:
		return
	var k: int = 1 if big else 0
	var coins: int = randi_range(COINS[k][0], COINS[k][1])
	var amounts: Array[int] = coin_split(KillGoldScript.scale_amount(randi_range(GOLD[k][0], GOLD[k][1])), coins)
	var turn: float = randf() * TAU
	for i in range(coins):
		var dir: Vector2 = Vector2.from_angle(turn + TAU * float(i) / float(coins) + randf_range(-0.25, 0.25))
		var spot: Vector2 = global_position + dir * randf_range(SCATTER_MIN, SCATTER_MAX[k]) * Vector2(1.0, 0.8)
		if GameManager.is_position_blocked_by_walls(spot) or GameManager.is_position_blocked_by_terrain(spot):
			spot = global_position + dir * 8.0
		_spawn_drop(root, GoldDropScene, "gold", "amount", amounts[i], spot)
	if randf() < CHEST_CHANCE[k]:
		_spawn_drop(root, ChestDropScene, "chest", "chest_tier", EnemyScript.chest_tier_for_enemy_tier(_current_tier()),
				global_position + Vector2(randf_range(-8.0, 8.0), 6.0))
	if randf() < SHARD_CHANCE[k]:
		ShardDropScript.spawn(tree, global_position + Vector2(randf_range(-14.0, 14.0), -10.0), 1)


func _spawn_drop(root: Node, scene: PackedScene, kind: String, field: String, value: int, pos: Vector2) -> void:
	var drop: Node2D = scene.instantiate()
	drop.set(field, value)
	drop.global_position = pos
	if NetworkManager.net_active(self):
		var drop_id: int = NetworkManager._gen_drop_id()
		drop.set_meta("drop_network_id", drop_id)
		NetworkManager.broadcast_drop.rpc(kind, pos, value, drop_id)
	root.call_deferred("add_child", drop)
