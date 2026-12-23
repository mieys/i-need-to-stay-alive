extends Node


const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const TerrainCollisionScript := preload("res://scripts/terrain_collision.gd")
const EnemyPathingScript := preload("res://scripts/enemy_pathing.gd")
const EnemyWorldBridgeScript := preload("res://scripts/enemy_world/enemy_world_bridge.gd")
const PixelDrawScript := preload("res://scripts/pixel_draw.gd")
const HudTheme := preload("res://scripts/hud_theme.gd")

const GROUP := "forest_trees_mgr"
const TREE_LAYER := "Shader Eklenecek/Ağaç 0"
const CHOP_SECONDS := 2.5
const REACH := 34.0
const STILL_SPEED := 6.0
const FEET := Vector2(0.0, 12.75)
const GC_ASSIGN := 30.0
const GC_FEET_SHIFT := 16.0
const RESPAWN := 240.0
const RESPAWN_CLEAR := 40.0
const HEARTBEAT := 5.0
const FX_NEAR := 700.0
const BAR_W := 24.0
const BAR_H := 3.0
const BAR_UP := 58.0
const KaleKampiScript := preload("res://scripts/kale_kampi.gd")
const CharAnim := preload("res://scripts/char_anim.gd")
const KaleSesScript := preload("res://scripts/kale_ses.gd")
const TreeFallScript := preload("res://scripts/tree_fall_fx.gd")
const COLLECT_REACH := 90.0
const COLLECT_AT := Vector2(0, -14)

var trees: Array = []
var forest_override: TileMapLayer = null
var _layer: TileMapLayer = null
var _chop_idx: int = -1
var _chop_t: float = 0.0
var _hit_frames: Dictionary = {}
var _since_sync: float = 0.0
var _bar: Node2D = null


static func spawn_for_map(tree: SceneTree) -> Node:
	if tree == null or tree.current_scene == null or tree.get_first_node_in_group(GROUP) != null:
		return null
	var list: Array = MapProfilesScript.current().get("orman_agaclari", [])
	if list.is_empty() or MapProfilesScript.single_road():
		return null
	var m: Node = (load("res://scripts/forest_trees.gd") as GDScript).new()
	m.name = "OrmanAgaclari"
	m.set("trees", _defs(list))
	tree.current_scene.add_child(m)
	return m


static func _defs(list: Array) -> Array:
	var out: Array = []
	for i in list.size():
		var e: Array = list[i]
		out.append({"index": i, "trunk": e[0], "cells": e[1], "tiles": [], "gcs": [], "broken": false, "respawn_left": 0.0, "saved": {}})
	return out


static func is_host_side() -> bool:
	return not NetworkManager.net_active_scene() or NetworkManager.is_host


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	var forest: TileMapLayer = forest_override if forest_override != null else GameManager.get_forest_layer()
	var harita: Node = TerrainCollisionScript._find_harita(forest) if forest != null else null
	_layer = harita.get_node_or_null(TREE_LAYER) as TileMapLayer if harita != null else null
	if _layer == null:
		set_process(false)
		return
	for t: Dictionary in trees:
		for c: Vector2i in t["cells"]:
			if _layer.get_cell_source_id(c) == -1:
				continue
			(t["tiles"] as Array).append({"layer": _layer, "cell": c, "sid": _layer.get_cell_source_id(c),
				"atlas": _layer.get_cell_atlas_coords(c), "alt": _layer.get_cell_alternative_tile(c)})
	TerrainCollisionScript.ensure(forest)
	for gc: Vector2i in TerrainCollisionScript.by_category.get("trees", []):
		var p: Vector2 = TerrainCollisionScript.cell_center(gc) + Vector2(0.0, GC_FEET_SHIFT)
		var best: int = -1
		var best_d: float = GC_ASSIGN
		for t: Dictionary in trees:
			var d: float = p.distance_to(t["trunk"])
			if d < best_d:
				best_d = d
				best = int(t["index"])
		if best >= 0:
			(trees[best]["gcs"] as Array).append(gc)
	NetworkManager.tree_state_received.connect(_apply_state)
	NetworkManager.tree_chop_requested.connect(_apply_chop)


func _exit_tree() -> void:
	for t: Dictionary in trees:
		var fall: Node = t.get("fall") as Node
		if fall != null and is_instance_valid(fall):
			fall.queue_free()
		t.erase("fall")
	if NetworkManager.tree_state_received.is_connected(_apply_state):
		NetworkManager.tree_state_received.disconnect(_apply_state)
	if NetworkManager.tree_chop_requested.is_connected(_apply_chop):
		NetworkManager.tree_chop_requested.disconnect(_apply_chop)


func nearest(feet: Vector2) -> int:
	var best: int = -1
	var best_d: float = REACH
	for t: Dictionary in trees:
		if bool(t["broken"]):
			continue
		var d: float = feet.distance_to(t["trunk"])
		if d < best_d:
			best_d = d
			best = int(t["index"])
	return best


func broken_indices() -> Array:
	var out: Array = []
	for t: Dictionary in trees:
		if bool(t["broken"]):
			out.append(int(t["index"]))
	return out


func register_chop(idx: int) -> void:
	if is_host_side():
		_apply_chop(idx)
	elif NetworkManager.net_active(self):
		NetworkManager.request_tree_chop.rpc_id(NetworkManager._host_peer_id(), idx)


func _apply_chop(idx: int) -> void:
	if not is_host_side() or idx < 0 or idx >= trees.size() or bool(trees[idx]["broken"]):
		return
	trees[idx]["respawn_left"] = RESPAWN
	set_broken(idx, true)
	var camp: Node = KaleKampiScript.get_mgr(get_tree())
	if camp != null:
		camp.call("add_resource", KaleKampiScript.TREE_GAIN)
	_publish()


func _publish() -> void:
	_since_sync = 0.0
	if NetworkManager.net_active(self) and NetworkManager.is_host:
		NetworkManager.sync_tree_state.rpc(broken_indices())


func _apply_state(broken: Array) -> void:
	var want: Dictionary = {}
	for v: Variant in broken:
		want[int(v)] = true
	for t: Dictionary in trees:
		set_broken(int(t["index"]), want.has(int(t["index"])))


func set_broken(idx: int, broken: bool) -> void:
	if idx < 0 or idx >= trees.size():
		return
	var t: Dictionary = trees[idx]
	if bool(t["broken"]) == broken:
		return
	t["broken"] = broken
	var tiles: Array = t["tiles"]
	for d: Dictionary in tiles:
		if broken:
			_layer.erase_cell(d["cell"])
		else:
			_layer.set_cell(d["cell"], int(d["sid"]), d["atlas"], int(d["alt"]))
	for occ: Node in get_tree().get_nodes_in_group("depth_occluders"):
		if occ.has_method("set_object_tiles"):
			occ.call("set_object_tiles", _layer, tiles, not broken, t["saved"])
	var gcs: Array = t["gcs"]
	TerrainCollisionScript.set_category_cells_blocked("trees", gcs, not broken)
	EnemyPathingScript.sync_cells(gcs)
	var bridge: Object = EnemyWorldBridgeScript._instance
	if bridge != null and is_instance_valid(bridge) and bridge.has_method("reload_grid"):
		bridge.call("reload_grid")
	if idx == _chop_idx and broken:
		_reset_chop()
	_fx(t, broken)


func _fx(t: Dictionary, broken: bool) -> void:
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var trunk: Vector2 = t["trunk"]
	var near: bool = _near_local(trunk)
	var fall: Node2D = t.get("fall") as Node2D
	if not broken:
		if fall != null and is_instance_valid(fall):
			fall.queue_free()
		t.erase("fall")
		if near:
			PixelDrawScript.spawn_burst(root, trunk + Vector2(0.0, -30.0), "leaf", 12, 60.0, 0.6)
		return
	fall = TreeFallScript.make(root, TerrainCollisionScript._find_harita(_layer), _layer, t["tiles"])
	if fall == null:
		if near:
			_show_gain(trunk)
		return
	t["fall"] = fall
	var chopper: Node2D = _chopper_near(trunk)
	var side: int = 1 if chopper == null or chopper.global_position.x <= trunk.x else -1
	if not near:
		fall.call("fell", side, null, Vector2.ZERO, TreeFallScript.END)
		return
	fall.connect("collected", _show_gain.bind(trunk))
	fall.call("fell", side, chopper, COLLECT_AT)
	KaleSesScript.fall(get_tree(), trunk)


func _chopper_near(trunk: Vector2) -> Node2D:
	var best: Node2D = null
	var best_d: float = COLLECT_REACH
	for n: Node in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("remote_players"):
		if n is Node2D and is_instance_valid(n):
			var d: float = (n as Node2D).global_position.distance_to(trunk)
			if d < best_d:
				best_d = d
				best = n
	return best


func _show_gain(trunk: Vector2) -> void:
	var camp: Node = KaleKampiScript.get_mgr(get_tree())
	if camp != null:
		camp.call("show_gain", trunk + Vector2(0.0, -30.0), KaleKampiScript.TREE_GAIN)


func _near_local(p: Vector2) -> bool:
	for n: Node in get_tree().get_nodes_in_group("player"):
		if n is Node2D and (n as Node2D).global_position.distance_to(p) < FX_NEAR:
			return true
	return false


func _local_player() -> CharacterBody2D:
	return get_tree().get_first_node_in_group("player") as CharacterBody2D


func _can_chop(p: CharacterBody2D) -> bool:
	if p == null or not is_instance_valid(p):
		return false
	if p.get("is_dead") == true or p.get("is_downed") == true or p.get("is_indoors") == true:
		return false
	return p.velocity.length() <= STILL_SPEED


func _process(delta: float) -> void:
	_tick_host(delta)
	_tick_remote_chops()
	var p: CharacterBody2D = _local_player()
	var idx: int = nearest(p.global_position + FEET) if _can_chop(p) else -1
	if idx < 0:
		_reset_chop()
		return
	if idx != _chop_idx:
		_reset_chop()
		_chop_idx = idx
	_chop_t += delta
	var trunk: Vector2 = trees[idx]["trunk"]
	if _axe_landed(p):
		PixelDrawScript.spawn_burst(get_tree().current_scene, trunk + Vector2(randf_range(-6.0, 6.0), -8.0), "wood", 5, 50.0, 0.35)
		PixelDrawScript.spawn_burst(get_tree().current_scene, trunk + Vector2(randf_range(-14.0, 14.0), -44.0), "leaf", 4, 40.0, 0.5)
		KaleSesScript.chop(get_tree(), trunk)
	_set_chop_face(CharAnim.facing_of(trunk - p.global_position - FEET))
	_show_bar(trunk, _chop_t / CHOP_SECONDS)
	if _chop_t >= CHOP_SECONDS:
		_reset_chop()
		register_chop(idx)


func _tick_host(delta: float) -> void:
	if not is_host_side():
		return
	var changed: bool = false
	for t: Dictionary in trees:
		if not bool(t["broken"]):
			continue
		t["respawn_left"] = float(t["respawn_left"]) - delta
		if float(t["respawn_left"]) <= 0.0 and not _someone_at(t["trunk"]):
			set_broken(int(t["index"]), false)
			changed = true
	if changed:
		_publish()
	elif NetworkManager.net_active(self):
		_since_sync += delta
		if _since_sync >= HEARTBEAT:
			_publish()


func _someone_at(p: Vector2) -> bool:
	var all: Array = get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("remote_players")
	for n: Node in all:
		if n is Node2D and is_instance_valid(n) and ((n as Node2D).global_position + FEET).distance_to(p) < RESPAWN_CLEAR:
			return true
	return false


func _tick_remote_chops() -> void:
	for n: Node in get_tree().get_nodes_in_group("remote_players"):
		if _axe_landed(n):
			KaleSesScript.chop(get_tree(), (n as Node2D).global_position)


func _axe_landed(who: Node) -> bool:
	var sprite: AnimatedSprite2D = who.get("anim") as AnimatedSprite2D
	var id: int = who.get_instance_id()
	var hit: bool = KaleSesScript.is_hit_frame(sprite) and sprite.is_playing()
	var was: bool = bool(_hit_frames.get(id, false))
	_hit_frames[id] = hit
	return hit and not was


func _reset_chop() -> void:
	if _chop_idx >= 0:
		_set_chop_face("")
	_chop_idx = -1
	_chop_t = 0.0
	if _bar != null and is_instance_valid(_bar):
		_bar.visible = false


func _set_chop_face(face: String) -> void:
	var p: CharacterBody2D = _local_player()
	if p != null and is_instance_valid(p) and "chop_face" in p:
		p.set("chop_face", face)


func _show_bar(trunk: Vector2, ratio: float) -> void:
	if _bar == null or not is_instance_valid(_bar):
		_bar = ChopBar.new()
		_bar.z_index = 50
		get_tree().current_scene.add_child(_bar)
	_bar.visible = true
	_bar.global_position = trunk + Vector2(0.0, -BAR_UP)
	_bar.set("ratio", clampf(ratio, 0.0, 1.0))
	_bar.queue_redraw()


class ChopBar extends Node2D:
	var ratio: float = 0.0

	func _draw() -> void:
		var w: float = BAR_W
		var r := Rect2(-w * 0.5 - 1.0, -1.0, w + 2.0, BAR_H + 2.0)
		draw_rect(r, HudTheme.OUTLINE)
		draw_rect(Rect2(-w * 0.5, 0.0, w, BAR_H), HudTheme.INSET)
		draw_rect(Rect2(-w * 0.5, 0.0, roundf(w * ratio), BAR_H), HudTheme.PRICE)
