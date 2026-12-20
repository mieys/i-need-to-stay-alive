extends Node


const DepthScript := preload("res://scripts/depth_occluders.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const PaladinDome := preload("res://scripts/paladin_dome.gd")
const ForestCanopyScript := preload("res://scripts/forest_canopy.gd")
const EnemyWorldBridgeScript := preload("res://scripts/enemy_world/enemy_world_bridge.gd")

const FRONT_Z := 2
const DOME_FRONT_Z := PaladinDome.SHELL_Z + 1
const DOME_FRONT_CHAR_Z := PaladinDome.SHELL_Z + 2
const ABOVE_CREATURES_Z := DOME_FRONT_Z + FRONT_Z + 1
const SCAN_RADIUS := 130.0
const HYSTERESIS := 2.0
const FALLBACK_HEIGHT := 48.0
const FALLBACK_HALF_WIDTH := 24.0
const CLOSURE_PAD := 240.0
const ABOVE_SKIP := 130.0
const CACHE_SWEEP_EVERY := 300
const ALLY_DEPTH_GROUPS: Array[String] = ["player_allies", "player_ally", "ysort_pets"]

static var _cpp_on: bool = OS.get_environment("ENEMY_CPP_DEPTH") != "0"

var _raised: Dictionary = {}
var _was_front: Dictionary = {}
var _was_dome: Dictionary = {}
var _raised_chars: Dictionary = {}

class DepthInfo:
	var vis: Node2D
	var foot_local: float
	var half_w: float
	var height: float

var _info: Dictionary = {}
var _calls: int = 0

var _p_nodes: Array = []
var _p_foot := PackedFloat64Array()
var _p_key := PackedFloat64Array()
var _ew: Object = null
var _p_x := PackedFloat64Array()
var _p_hw := PackedFloat64Array()
var _p_h := PackedFloat64Array()
var _p_idx: Dictionary = {}


static func should_cover(foot_y: float, height: float, dx: float, feet_y: float, raised: bool) -> bool:
	var margin: float = -HYSTERESIS if raised else HYSTERESIS
	if foot_y <= feet_y + margin:
		return false
	if foot_y - height >= feet_y:
		return false
	return absf(dx) <= DepthScript.BODY_HALF_WIDTH + maxf(height * 0.5, 20.0)


func _process(_delta: float) -> void:
	if Engine.get_process_frames() % 2 != 0:
		return
	update_now()


static func close_over(want: Dictionary, pool: Dictionary) -> int:
	if want.is_empty() or pool.size() <= want.size():
		return 0
	var nodes: Array = pool.keys()
	var foot := PackedFloat64Array()
	var xs := PackedFloat64Array()
	var hws := PackedFloat64Array()
	var hs := PackedFloat64Array()
	for n in nodes:
		var info: Array = pool[n]
		foot.append(float(info[0]))
		xs.append(float(info[1]))
		hws.append(float(info[2]))
		hs.append(float(info[3]))
	return _close_core(want, nodes, foot, xs, hws, hs)


static func _close_core(want: Dictionary, nodes: Array, foot: PackedFloat64Array, xs: PackedFloat64Array, hws: PackedFloat64Array, hs: PackedFloat64Array) -> int:
	var n_all: int = nodes.size()
	if want.is_empty() or n_all <= want.size():
		return 0
	var keys: Array = []
	keys.resize(n_all)
	for i in range(n_all):
		keys[i] = Vector2(foot[i], float(i))
	keys.sort()
	var r_foot := PackedFloat64Array()
	var r_x := PackedFloat64Array()
	var r_hw := PackedFloat64Array()
	var added: int = 0
	for k: Vector2 in keys:
		var i: int = int(k.y)
		var f: float = foot[i]
		var node: Variant = nodes[i]
		if want.has(node):
			r_foot.append(f)
			r_x.append(xs[i])
			r_hw.append(hws[i])
			continue
		var hi: float = f - 0.5
		var j: int = r_foot.bsearch(f - hs[i], false)
		var rn: int = r_foot.size()
		var joined: bool = false
		while j < rn and r_foot[j] < hi:
			if absf(r_x[j] - xs[i]) < r_hw[j] + hws[i]:
				joined = true
				break
			j += 1
		if joined:
			want[node] = true
			r_foot.append(f)
			r_x.append(xs[i])
			r_hw.append(hws[i])
			added += 1
	return added


func update_now() -> void:
	_update_depth()
	_apply_corpse_z(get_tree())


const CORPSE_Z := PlayerGibs.CORPSE_Z
const META_CORPSE_BASE_Z := "_corpse_base_z"
var _corpses: Dictionary = {}


static func base_z_of(n: Node2D) -> int:
	return int(n.get_meta(META_CORPSE_BASE_Z)) if n.has_meta(META_CORPSE_BASE_Z) else n.z_index


func _apply_corpse_z(tree: SceneTree) -> void:
	var dead: Dictionary = {}
	for g: String in ["player", "remote_players"]:
		for n in tree.get_nodes_in_group(g):
			if not (n is Node2D) or not is_instance_valid(n) or n.get("is_dead") != true or n.has_meta(ForestCanopyScript.META_BASE_Z):
				continue
			var nd := n as Node2D
			dead[nd] = true
			if not nd.has_meta(META_CORPSE_BASE_Z):
				nd.set_meta(META_CORPSE_BASE_Z, nd.z_index)
			_corpses[nd] = true
			nd.z_index = CORPSE_Z
	for n in _corpses.keys():
		if dead.has(n):
			continue
		_corpses.erase(n)
		if is_instance_valid(n):
			_restore_corpse(n as Node2D)


func _restore_corpse(nd: Node2D) -> void:
	if nd.has_meta(META_CORPSE_BASE_Z):
		nd.z_index = int(nd.get_meta(META_CORPSE_BASE_Z))
		nd.remove_meta(META_CORPSE_BASE_Z)


func _update_depth() -> void:
	var tree := get_tree()
	_ew = EnemyWorldBridgeScript.fog_world(tree)
	var ew: Object = _ew if _cpp_on else null
	if ew != null:
		if PaladinDome.active_domes(tree).is_empty():
			_update_cpp(tree, ew)
			return
		_update_legacy(tree)
		var ids := PackedInt64Array()
		for n in _was_front:
			ids.append((n as Node2D).get_instance_id())
		ew.call("depth_seed", ids)
		return
	_update_legacy(tree)


func _update_cpp(tree: SceneTree, ew: Object) -> void:
	_calls += 1
	if _calls % CACHE_SWEEP_EVERY == 0:
		_sweep_info()
	var chars: Array[Vector4] = DepthScript.collect_characters(tree)
	var cxy := PackedFloat64Array()
	for c in chars:
		cxy.append(c.x)
		cxy.append(c.y)
	var ex_nodes: Array = []
	var ex_data := PackedFloat64Array()
	var ex_want := PackedByteArray()
	if not chars.is_empty():
		var extra: Array = []
		for e in tree.get_nodes_in_group("mission_copies"):
			if is_instance_valid(e) and e.is_in_group("enemies"):
				extra.append(e)
		extra.append_array(_ally_candidates(tree))
		if not extra.is_empty():
			_collect_extras(extra, chars, ex_nodes, ex_data, ex_want)
	var params := PackedFloat64Array([SCAN_RADIUS, CLOSURE_PAD, ABOVE_SKIP, HYSTERESIS, DepthScript.BODY_HALF_WIDTH, EnemyQueryScript.MOVE_SLACK])
	var res: Array = ew.call("depth_scan", cxy, ex_nodes, ex_data, ex_want, params, false)
	var need: Array = ew.call("depth_pending")
	if not need.is_empty():
		for e in need:
			var n := e as Enemy
			if n == null:
				continue
			var rec: DepthInfo = _info_of(n)
			ew.call("depth_set", n._ew_slot, rec.vis, rec.foot_local, rec.half_w, rec.height, _info.has(n.get_instance_id()))
		res = ew.call("depth_scan", cxy, ex_nodes, ex_data, ex_want, params, true)
	var want: Dictionary = {}
	for n in res:
		want[n] = true
	_apply_creature_z(want, {})
	_apply_char_z({})


static func _ally_candidates(tree: SceneTree) -> Array:
	var out: Array = []
	var seen: Dictionary = {}
	for g in ALLY_DEPTH_GROUPS:
		for n in tree.get_nodes_in_group(g):
			if seen.has(n) or not (n is Node2D) or n is RemotePlayer or n.is_in_group("remote_players") or n.is_in_group("player") \
					or n.is_in_group("enemies"):
				continue
			seen[n] = true
			out.append(n)
	return out


func _collect_extras(copies: Array, chars: Array[Vector4], ex_nodes: Array, ex_data: PackedFloat64Array, ex_want: PackedByteArray) -> void:
	var reach: float = SCAN_RADIUS + CLOSURE_PAD
	var r2: float = (reach + EnemyQueryScript.MOVE_SLACK) * (reach + EnemyQueryScript.MOVE_SLACK)
	var index: Dictionary = {}
	var foots := PackedFloat64Array()
	var heights := PackedFloat64Array()
	for c in chars:
		var cpos := Vector2(c.x, c.y)
		for e in copies:
			if not is_instance_valid(e) or e.get("is_dead") == true or cpos.distance_squared_to((e as Node2D).global_position) > r2:
				continue
			var n := e as Node2D
			if n == null or not n.visible:
				continue
			var en := e as Enemy
			if (en.is_dead if en != null else n.get("is_dead") == true):
				continue
			var gp: Vector2 = n.global_position
			var adx: float = absf(gp.x - c.x)
			var ady: float = absf(gp.y - c.y)
			if adx > reach or ady > reach or gp.y < c.y - ABOVE_SKIP:
				continue
			var pi: int = index.get(n, -1)
			if pi < 0:
				var info: DepthInfo = _info_of(n)
				pi = ex_nodes.size()
				index[n] = pi
				ex_nodes.append(n)
				var foot: float = gp.y if info.vis == null else info.vis.global_position.y + info.foot_local * absf(info.vis.global_scale.y)
				ex_data.append(gp.x)
				ex_data.append(foot)
				ex_data.append(info.half_w)
				ex_data.append(info.height)
				ex_want.append(0)
				foots.append(foot)
				heights.append(info.height)
			if adx <= SCAN_RADIUS and ady <= SCAN_RADIUS and ex_want[pi] == 0:
				if should_cover(foots[pi], heights[pi], gp.x - c.x, c.y, _was_front.has(n)):
					ex_want[pi] = 1


func _update_legacy(tree: SceneTree) -> void:
	var want: Dictionary = {}
	_pool_clear()
	_calls += 1
	if _calls % CACHE_SWEEP_EVERY == 0:
		_sweep_info()
	var char_nodes: Array[Node2D] = DepthScript.character_nodes(tree)
	var chars: Array[Vector4] = DepthScript.collect_characters(tree)
	var reach: float = SCAN_RADIUS + CLOSURE_PAD
	var allies: Array = _ally_candidates(tree) if not chars.is_empty() else []
	for c in chars:
		for e in EnemyQueryScript.candidates(tree, Vector2(c.x, c.y), reach) + allies:
			if not is_instance_valid(e):
				continue
			var n := e as Node2D
			if n == null or not n.visible:
				continue
			var en := e as Enemy
			if (en.is_dead if en != null else n.get("is_dead") == true):
				continue
			var gp: Vector2 = n.global_position
			var adx: float = absf(gp.x - c.x)
			var ady: float = absf(gp.y - c.y)
			if adx > reach or ady > reach or gp.y < c.y - ABOVE_SKIP:
				continue
			var pi: int = _pool_index(n, gp)
			if adx <= SCAN_RADIUS and ady <= SCAN_RADIUS and not want.has(n):
				if should_cover(_p_foot[pi], _p_h[pi], gp.x - c.x, c.y, _was_front.has(n)):
					want[n] = true
	_close_core(want, _p_nodes, _p_key, _p_x, _p_hw, _p_h)
	var dome_want: Dictionary = {}
	var front_chars: Dictionary = {}
	var domes: Array[Vector3] = PaladinDome.active_domes(tree)
	if not domes.is_empty():
		for d: Vector3 in domes:
			var center := Vector2(d.x, d.y)
			for e in EnemyQueryScript.candidates(tree, center, d.z + CLOSURE_PAD):
				var n := e as Node2D
				if n == null or not is_instance_valid(n) or not n.visible or n.get("is_dead") == true or n.global_position.y < center.y - ABOVE_SKIP:
					continue
				var pi: int = _pool_index(n, n.global_position)
				if not dome_want.has(n) and PaladinDome.in_front_of_shell(center, d.z, _p_x[pi], _p_foot[pi], _p_hw[pi], _p_h[pi],
						-HYSTERESIS if _was_dome.has(n) else HYSTERESIS):
					dome_want[n] = true
			for i in range(mini(char_nodes.size(), chars.size())):
				var cn: Node2D = char_nodes[i]
				var c: Vector4 = chars[i]
				if not front_chars.has(cn) and (cn.is_in_group("player") or cn.is_in_group("remote_players")) \
						and PaladinDome.in_front_of_shell(center, d.z, c.x, c.y, c.z, c.w, -HYSTERESIS if _raised_chars.has(cn) else HYSTERESIS):
					front_chars[cn] = c
		for cn: Node2D in front_chars:
			var c: Vector4 = front_chars[cn]
			for pi in range(_p_nodes.size()):
				var n: Node2D = _p_nodes[pi]
				if not dome_want.has(n) and should_cover(_p_foot[pi], _p_h[pi], _p_x[pi] - c.x, c.y, _was_dome.has(n)):
					dome_want[n] = true
		_close_core(dome_want, _p_nodes, _p_key, _p_x, _p_hw, _p_h)
	_apply_creature_z(want, dome_want)
	_apply_char_z(front_chars)
	_pool_clear()


func _pool_clear() -> void:
	_p_nodes.clear()
	_p_idx.clear()
	_p_foot.clear()
	_p_key.clear()
	_p_x.clear()
	_p_hw.clear()
	_p_h.clear()


func _pool_index(n: Node2D, gp: Vector2) -> int:
	var idx: int = _p_idx.get(n, -1)
	if idx >= 0:
		return idx
	var info: DepthInfo = _info_of(n)
	idx = _p_nodes.size()
	_p_idx[n] = idx
	_p_nodes.append(n)
	if info.vis == null:
		_p_foot.append(gp.y)
	else:
		_p_foot.append(info.vis.global_position.y + info.foot_local * absf(info.vis.global_scale.y))
	var slot: Variant = n.get("_ew_slot")
	_p_key.append(float(_ew.call("sticky_foot", int(slot), _p_foot[idx])) if _ew != null and slot != null and int(slot) >= 0 else _p_foot[idx])
	_p_hw.append(info.half_w)
	_p_h.append(info.height)
	_p_x.append(gp.x)
	return idx


func _info_of(n: Node2D) -> DepthInfo:
	var id: int = n.get_instance_id()
	var cached: DepthInfo = _info.get(id)
	if cached != null and is_instance_valid(cached.vis):
		return cached
	_foot_y(n)
	var ext: Vector2 = _extent(n)
	var rec := DepthInfo.new()
	rec.half_w = ext.x
	rec.height = ext.y
	var vis_v: Variant = n.get_meta("_foot_visual") if n.has_meta("_foot_visual") else null
	if is_instance_valid(vis_v) and n.has_meta("_foot_local"):
		rec.vis = vis_v
		rec.foot_local = float(n.get_meta("_foot_local"))
		if n.has_meta("_depth_extent"):
			_info[id] = rec
	return rec


func _sweep_info() -> void:
	for id in _info.keys():
		var rec: DepthInfo = _info[id]
		if not is_instance_valid(rec.vis):
			_info.erase(id)


func _apply_creature_z(want: Dictionary, dome_want: Dictionary) -> void:
	for n: Node2D in want.keys() + dome_want.keys():
		if not _raised.has(n):
			_raised[n] = n.z_index
		n.z_index = (DOME_FRONT_Z if dome_want.has(n) else 0) + (FRONT_Z if want.has(n) else 0)
	for n in _raised.keys():
		if want.has(n) or dome_want.has(n):
			continue
		if is_instance_valid(n):
			(n as Node2D).z_index = int(_raised[n])
		_raised.erase(n)
	_was_front = want
	_was_dome = dome_want


func _apply_char_z(front_chars: Dictionary) -> void:
	for cn: Node2D in front_chars:
		if cn.has_meta(ForestCanopyScript.META_BASE_Z):
			continue
		if not _raised_chars.has(cn):
			_raised_chars[cn] = cn.z_index
		cn.z_index = DOME_FRONT_CHAR_Z
	for cn in _raised_chars.keys():
		if not is_instance_valid(cn):
			_raised_chars.erase(cn)
			continue
		var node := cn as Node2D
		if node.has_meta(ForestCanopyScript.META_BASE_Z):
			node.set_meta(ForestCanopyScript.META_BASE_Z, int(_raised_chars[cn]))
			_raised_chars.erase(cn)
		elif not front_chars.has(cn):
			node.z_index = int(_raised_chars[cn])
			_raised_chars.erase(cn)


func _foot_y(n: Node2D) -> float:
	var main: Node = get_parent()
	if main != null and main.has_method("_creature_foot_y"):
		return float(main.call("_creature_foot_y", n))
	return n.global_position.y


func _extent(n: Node2D) -> Vector2:
	if n.has_meta("_depth_extent"):
		return n.get_meta("_depth_extent")
	var vis: Node2D = null
	var vis_v: Variant = n.get_meta("_depth_vis") if n.has_meta("_depth_vis") else null
	if is_instance_valid(vis_v):
		vis = vis_v
	else:
		for child_name in ["Sprite2D", "AnimatedSprite2D"]:
			var c: Node = n.get_node_or_null(child_name)
			if c is Sprite2D or c is AnimatedSprite2D:
				vis = c as Node2D
				n.set_meta("_depth_vis", vis)
				break
	if vis == null:
		return Vector2(FALLBACK_HALF_WIDTH, FALLBACK_HEIGHT)
	var size := Vector2.ZERO
	if vis is Sprite2D:
		var s := vis as Sprite2D
		if s.texture != null:
			size = s.texture.get_size() / Vector2(maxi(s.hframes, 1), maxi(s.vframes, 1))
	else:
		var a := vis as AnimatedSprite2D
		if a.sprite_frames != null and a.sprite_frames.has_animation(a.animation) and a.sprite_frames.get_frame_count(a.animation) > 0:
			var t: Texture2D = a.sprite_frames.get_frame_texture(a.animation, 0)
			if t != null:
				size = t.get_size()
	if size.y <= 0.0:
		return Vector2(FALLBACK_HALF_WIDTH, FALLBACK_HEIGHT)
	var sc: Vector2 = vis.global_scale.abs()
	var ext := Vector2(size.x * sc.x * 0.5, size.y * sc.y)
	n.set_meta("_depth_extent", ext)
	return ext


func _exit_tree() -> void:
	for n in _raised.keys():
		if is_instance_valid(n):
			(n as Node2D).z_index = int(_raised[n])
	_raised.clear()
	for n in _corpses.keys():
		if is_instance_valid(n):
			_restore_corpse(n as Node2D)
	_corpses.clear()
	_was_front.clear()
	_was_dome.clear()
	_info.clear()
	_pool_clear()
	_apply_char_z({})
