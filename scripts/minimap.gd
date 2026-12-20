extends Control
class_name Minimap


const VisionFogScript := preload("res://scripts/vision_fog.gd")
const EnemyWorldBridgeScript := preload("res://scripts/enemy_world/enemy_world_bridge.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")

const RADIUS: float = 80.0
const RING_TEXTURE := preload("res://assets/ui/kit/hud_minimap_ring.png")
const RING_HALF: float = 92.0

const MAP_TEXTURE_PATH := "res://assets/ui/minimap_map.png"
const MAP_TEXEL_WORLD: float = 32.0
const MAP_PAD_TEXELS: int = 32
const VIEW_WORLD_PER_PX: float = 16.0
const CIRCLE_SEGMENTS: int = 64

const COLOR_BG: Color = Color("#c8a878")
const COLOR_BORDER: Color = Color(0.8, 0.75, 0.5, 0.9)
const COLOR_PLAYER: Color = Color("#ffe07a")
const COLOR_REMOTE_PLAYER: Color = Color("#2a58a8")
const COLOR_ENEMY: Color = Color("#b8321e")
const COLOR_BOSS: Color = Color("#d8661a")
const COLOR_MERCHANT: Color = Color("#d6a23a")
const COLOR_SMITH: Color = Color("#8e98a8")
const COLOR_SMITH_DARK: Color = Color("#2a2d33")
const COLOR_ALLY_RING: Color = Color("#5fe0ff")
const COLOR_OUTLINE: Color = Color("#1a120a")
const COLOR_DEAD: Color = Color("#a01818")
const COLOR_DEAD_X: Color = Color("#ff4a3a")
const DEAD_PORTRAIT_TINT: Color = Color(0.5, 0.5, 0.55, 1.0)

var _merchant_marker_active: bool = false
var _merchant_marker_pos: Vector2 = Vector2.ZERO

func set_merchant_marker(pos: Vector2, active: bool) -> void:
	_merchant_marker_pos = pos
	_merchant_marker_active = active
	queue_redraw()

var _mission_markers: Dictionary = {}

func set_mission_marker(id: int, pos: Vector2, color: Color, symbol: String) -> void:
	_mission_markers[id] = {"pos": pos, "color": color, "symbol": symbol}
	queue_redraw()

func clear_mission_marker(id: int) -> void:
	_mission_markers.erase(id)
	queue_redraw()

var _collect_dots: Dictionary = {}
const COLOR_COLLECT := Color("#2f9a8e")

func set_collect_dots(mission_id: int, positions: PackedVector2Array) -> void:
	var d: Dictionary = {}
	for i in range(positions.size()):
		d[i] = positions[i]
	_collect_dots[mission_id] = d
	queue_redraw()

func remove_collect_dot(mission_id: int, index: int) -> void:
	if _collect_dots.has(mission_id):
		(_collect_dots[mission_id] as Dictionary).erase(index)
		queue_redraw()

func clear_collect_dots(mission_id: int) -> void:
	_collect_dots.erase(mission_id)
	queue_redraw()

var _player: Node = null
var _enemy_refresh_timer: float = 0.0
const ENEMY_REFRESH_INTERVAL: float = 0.2

var _alpha: float = 1.0
var square: bool = false


func _outside(off: Vector2, inset: float) -> bool:
	if square:
		return maxf(absf(off.x), absf(off.y)) > RADIUS - inset
	return off.length() > RADIUS - inset


func _clamp_edge(off: Vector2, inset: float) -> Vector2:
	if square:
		var m: float = maxf(absf(off.x), absf(off.y))
		return off * ((RADIUS - inset) / m) if m > 0.001 else off
	return off.normalized() * (RADIUS - inset)

var _enemy_dots: Array = []
var _ew_dots_world: Object = null
var _map_texture: Texture2D = null
var _map_origin: Vector2 = Vector2.ZERO
var _map_world_size: Vector2 = Vector2.ZERO
var _view_center: Vector2 = Vector2(2048.0, 2048.0)
var _player_dots: Array = []
var _has_any_player: bool = false

var _portrait_cache: Dictionary = {}

func _ready() -> void:
	set_process(true)
	custom_minimum_size = Vector2(RADIUS * 2.0 + 4.0, RADIUS * 2.0 + 4.0)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var dogus: Vector2 = MapProfilesScript.spawn_position()
	if dogus.is_finite():
		_view_center = dogus
	var map_tex: Texture2D = MapProfilesScript.minimap_texture()
	if map_tex != null:
		_map_texture = map_tex
		_map_origin = Vector2.ZERO
		_map_world_size = Vector2(map_tex.get_size()) * 16.0
		return
	if ResourceLoader.exists(MAP_TEXTURE_PATH):
		_map_texture = load(MAP_TEXTURE_PATH) as Texture2D


func _ensure_map_mapping() -> void:
	if _map_world_size != Vector2.ZERO or _map_texture == null:
		return
	var rect: Rect2 = GameManager.get_map_world_rect()
	if rect.size == Vector2.ZERO:
		return
	var pad: float = float(MAP_PAD_TEXELS) * MAP_TEXEL_WORLD
	_map_origin = rect.position - Vector2(pad, pad)
	_map_world_size = Vector2(_map_texture.get_size()) * MAP_TEXEL_WORLD

var _ow_texture: Texture2D = null
var _ow_origin: Vector2 = Vector2.ZERO
var _ow_size: Vector2 = Vector2.ZERO
var _dungeon_map: String = ""


func _sync_dungeon_map() -> void:
	var v: Variant = _player.get("in_dungeon") if _player != null and is_instance_valid(_player) else null
	var did: String = str(v) if v != null else ""
	if did == _dungeon_map:
		return
	var dm: Node = get_tree().get_first_node_in_group(&"dungeon_manager")
	if did != "" and (dm == null or not dm.has_method("minimap_info")):
		return
	if _dungeon_map == "":
		_ow_texture = _map_texture
		_ow_origin = _map_origin
		_ow_size = _map_world_size
	_dungeon_map = did
	if did == "":
		_map_texture = _ow_texture
		_map_origin = _ow_origin
		_map_world_size = _ow_size
		return
	var info: Dictionary = dm.call("minimap_info", did)
	if info.is_empty():
		return
	_map_texture = info["texture"]
	_map_origin = info["origin"]
	_map_world_size = info["size"]


func _process(delta: float) -> void:
	if not _player or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
	_ensure_map_mapping()
	_sync_dungeon_map()
	if _player and is_instance_valid(_player) and not (_player.has_method("is_indoors_now") and _player.is_indoors_now()):
		_view_center = (_player as Node2D).global_position
	queue_redraw()

	var alive_dots: Array = []
	var dead_dots: Array = []
	var local_id: int = 0
	if multiplayer.has_multiplayer_peer():
		local_id = multiplayer.get_unique_id()
	for p: Node in get_tree().get_nodes_in_group("player"):
		if not is_instance_valid(p) or not ("global_position" in p):
			continue
		var is_local: bool = (p == _player)
		var local_dead: bool = p.get("is_dead") == true
		(dead_dots if local_dead else alive_dots).append({"pos": p.global_position, "is_local": is_local, "char_id": GameManager.selected_char_id, "dead": local_dead})
	for rp: Node in get_tree().get_nodes_in_group("remote_players"):
		if not is_instance_valid(rp) or not ("global_position" in rp):
			continue
		if rp.has_meta(&"pvp_fog_hidden") or rp.has_meta(VisionFogScript.PLAYER_HIDDEN_META):
			continue
		var remote_dead: bool = rp.get("is_dead") == true or rp.get("is_downed") == true
		var remote_char_id: int = 1
		if "char_id" in rp:
			remote_char_id = rp.char_id
		(dead_dots if remote_dead else alive_dots).append({"pos": rp.global_position, "is_local": false, "char_id": remote_char_id, "dead": remote_dead})
	_player_dots = dead_dots + alive_dots
	_has_any_player = not _player_dots.is_empty()

	_enemy_refresh_timer += delta
	if _enemy_refresh_timer >= ENEMY_REFRESH_INTERVAL:
		_enemy_refresh_timer = 0.0
		var player_indoors: bool = _player != null and is_instance_valid(_player) and _player.has_method("is_indoors_now") and _player.is_indoors_now()
		if player_indoors:
			_enemy_dots = _collect_boss_dots()
			_ew_dots_world = null
		else:
			var dots: Array = []
			var scan: Array = get_tree().get_nodes_in_group("enemies")
			_ew_dots_world = EnemyWorldBridgeScript.fog_world(get_tree())
			if _ew_dots_world != null:
				scan = get_tree().get_nodes_in_group("boss") + get_tree().get_nodes_in_group("mission_copies")
			for enemy: Node in scan:
				if not is_instance_valid(enemy) or not ("global_position" in enemy):
					continue
				if enemy.get("is_dead") == true or enemy.is_in_group(&"forest_crates"):
					continue
				if enemy.get("is_ability_invisible") == true:
					continue
				if enemy.has_meta(&"hide_on_minimap"):
					continue
				var is_boss: bool = enemy.is_in_group("boss") or ("is_boss" in enemy and bool(enemy.is_boss))
				if not is_boss and VisionFogScript.fog_visibility_of(enemy) < VisionFogScript.SIDE_ELEMENT_MIN_VISIBILITY:
					continue
				dots.append({"node": enemy, "is_boss": is_boss})
			_enemy_dots = dots


func _collect_boss_dots() -> Array:
	var out: Array = []
	for boss: Node in get_tree().get_nodes_in_group("boss"):
		if not is_instance_valid(boss) or not ("global_position" in boss):
			continue
		if boss.get("is_dead") == true or boss.has_meta(&"hide_on_minimap"):
			continue
		out.append({"node": boss, "is_boss": true})
	return out

func _draw() -> void:
	var center: Vector2 = Vector2(RADIUS + 2.0, RADIUS + 2.0)

	if square:
		draw_rect(Rect2(center - Vector2(RADIUS, RADIUS), Vector2(RADIUS, RADIUS) * 2.0), COLOR_BG)
	else:
		draw_circle(center, RADIUS, COLOR_BG)
	if _map_texture and _map_world_size != Vector2.ZERO:
		var snapped_center: Vector2 = _map_origin + ((_view_center - _map_origin) / VIEW_WORLD_PER_PX).round() * VIEW_WORLD_PER_PX
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		var corners: Array = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
		for i in (4 if square else CIRCLE_SEGMENTS):
			var o: Vector2
			if square:
				o = (corners[i] as Vector2) * RADIUS
			else:
				var a: float = TAU * float(i) / float(CIRCLE_SEGMENTS)
				o = Vector2(cos(a), sin(a)) * RADIUS
			pts.append(center + o)
			uvs.append((snapped_center + o * VIEW_WORLD_PER_PX - _map_origin) / _map_world_size)
		draw_polygon(pts, PackedColorArray([Color.WHITE]), uvs, _map_texture)

	if _ew_dots_world != null and is_instance_valid(_ew_dots_world):
		var pts: PackedVector2Array = _ew_dots_world.call("minimap_points", _view_center, VIEW_WORLD_PER_PX,
				(RADIUS * 1.415 if square else RADIUS) - 4.0, VisionFogScript.SIDE_ELEMENT_MIN_VISIBILITY)
		for off: Vector2 in pts:
			if square and _outside(off, 4.0):
				continue
			var epos2: Vector2 = center + off
			draw_rect(Rect2(epos2 - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), Color("#3a2213"))
			draw_rect(Rect2(epos2 - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), COLOR_ENEMY)
	for dot: Dictionary in _enemy_dots:
		var enode_ref: Variant = dot["node"]
		if not is_instance_valid(enode_ref):
			continue
		var enode: Node2D = enode_ref as Node2D
		var is_boss: bool = dot["is_boss"] as bool
		var epos: Vector2 = _world_to_map(enode.global_position)
		var offset: Vector2 = epos - center
		if _outside(offset, 4.0):
			if not is_boss:
				continue
			offset = _clamp_edge(offset, 4.0)
			epos = center + offset

		var ecol: Color = COLOR_BOSS if is_boss else COLOR_ENEMY
		var esize: float = 5.0 if is_boss else 3.0
		var half: float = float(int(esize))
		draw_rect(Rect2((epos - Vector2(half, half)).round(), Vector2(half * 2.0, half * 2.0)), Color("#3a2213"))
		draw_rect(Rect2((epos - Vector2(half - 1.0, half - 1.0)).round(), Vector2((half - 1.0) * 2.0, (half - 1.0) * 2.0)), ecol)

	var runes: Node = get_tree().get_first_node_in_group(&"rune_pads_mgr") if is_inside_tree() else null
	if runes != null:
		for mark: Array in runes.call("marks"):
			var rpos: Vector2 = _world_to_map(mark[0]).round()
			if _outside(rpos - center, 4.0):
				continue
			draw_rect(Rect2(rpos - Vector2(4, 4), Vector2(8, 8)), COLOR_OUTLINE)
			draw_rect(Rect2(rpos - Vector2(3, 3), Vector2(6, 6)), mark[1])

	for dot: Dictionary in _player_dots:
		var ppos: Vector2 = _world_to_map(dot["pos"] as Vector2)
		var offset: Vector2 = ppos - center
		var clamped: bool = _outside(offset, 5.0)
		if clamped:
			offset = _clamp_edge(offset, 5.0)
			ppos = center + offset
		var is_local: bool = dot["is_local"] as bool
		var is_dead_dot: bool = bool(dot.get("dead", false))
		var pcol: Color = COLOR_DEAD if is_dead_dot else (COLOR_PLAYER if is_local else COLOR_ALLY_RING)
		var psize: float = 5.0 if is_local else 6.0
		if not is_local and not is_dead_dot and clamped:
			var dir: Vector2 = (ppos - center).normalized()
			var tip: Vector2 = ppos + dir * 9.0
			var side: Vector2 = dir.orthogonal() * 5.0
			draw_colored_polygon(PackedVector2Array([tip + dir * 1.5, ppos + dir * 2.0 + side * 1.3, ppos + dir * 2.0 - side * 1.3]), COLOR_OUTLINE)
			draw_colored_polygon(PackedVector2Array([tip, ppos + dir * 3.0 + side, ppos + dir * 3.0 - side]), COLOR_ALLY_RING)
		var portrait: Texture2D = _get_portrait(int(dot.get("char_id", 1)))
		if portrait:
			var icon_radius: float = psize + 2.0
			var icon_size: float = icon_radius * 2.0
			var rect: Rect2 = Rect2(ppos - Vector2(icon_radius, icon_radius), Vector2(icon_size, icon_size))
			draw_circle(ppos, icon_radius + 2.5, COLOR_OUTLINE)
			draw_texture_rect(portrait, rect, false, DEAD_PORTRAIT_TINT if is_dead_dot else Color.WHITE)
			draw_circle(ppos, icon_radius + 1.0, pcol, false, 2.0)
		else:
			draw_circle(ppos, psize, pcol)
			draw_circle(ppos, psize + 1.0, Color(0.1, 0.1, 0.1, 0.5), false, 1.0)
		if is_dead_dot:
			var xr: float = psize + 1.0
			for sgn in [1.0, -1.0]:
				draw_line(ppos + Vector2(-xr, -xr * sgn), ppos + Vector2(xr, xr * sgn), Color("#2a0a0a"), 4.0)
			for sgn2 in [1.0, -1.0]:
				draw_line(ppos + Vector2(-xr, -xr * sgn2), ppos + Vector2(xr, xr * sgn2), COLOR_DEAD_X, 2.0)
			var pulse: float = fposmod(float(Time.get_ticks_msec()) / 1000.0, 1.4) / 1.4
			draw_circle(ppos, psize + 2.0 + pulse * 6.0, Color(COLOR_DEAD.r, COLOR_DEAD.g, COLOR_DEAD.b, 0.75 * (1.0 - pulse)), false, 1.5)

	var smith: Vector2 = _smith_pos()
	if smith != Vector2.ZERO:
		var spos: Vector2 = _world_to_map(smith)
		var soff: Vector2 = spos - center
		if _outside(soff, 7.0):
			spos = center + _clamp_edge(soff, 7.0)
		spos = spos.round()
		draw_circle(spos, 7.0, COLOR_OUTLINE)
		draw_circle(spos, 6.0, Color("#d8c39a"))
		draw_rect(Rect2(spos + Vector2(-4, -3), Vector2(8, 2)), COLOR_SMITH_DARK)
		draw_rect(Rect2(spos + Vector2(-5, -3), Vector2(2, 1)), COLOR_SMITH_DARK)
		draw_rect(Rect2(spos + Vector2(-1, -1), Vector2(3, 2)), COLOR_SMITH_DARK)
		draw_rect(Rect2(spos + Vector2(-3, 1), Vector2(7, 2)), COLOR_SMITH_DARK)
		draw_rect(Rect2(spos + Vector2(-3, -3), Vector2(6, 1)), COLOR_SMITH)

	if _merchant_marker_active:
		var mpos: Vector2 = _world_to_map(_merchant_marker_pos)
		var moffset: Vector2 = mpos - center
		if _outside(moffset, 5.0):
			moffset = _clamp_edge(moffset, 5.0)
			mpos = center + moffset
		draw_circle(mpos, 6.0, COLOR_MERCHANT)
		draw_circle(mpos, 6.0, Color(0.1, 0.1, 0.1, 0.6), false, 1.5)
		draw_string(ThemeDB.fallback_font, mpos + Vector2(-3.0, 3.0), "$",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.15, 0.1, 0.0, 1.0))

	for mid in _collect_dots.keys():
		for idx in (_collect_dots[mid] as Dictionary).keys():
			var cpos: Vector2 = _world_to_map((_collect_dots[mid] as Dictionary)[idx]).round()
			if _outside(cpos - center, 3.0):
				continue
			draw_rect(Rect2(cpos - Vector2(2, 2), Vector2(4, 4)), Color("#3a2213"))
			draw_rect(Rect2(cpos - Vector2(1, 1), Vector2(2, 2)), COLOR_COLLECT)

	for id in _mission_markers.keys():
		var m: Dictionary = _mission_markers[id]
		var wpos: Vector2 = _world_to_map(m["pos"])
		var woffset: Vector2 = wpos - center
		if _outside(woffset, 5.0):
			woffset = _clamp_edge(woffset, 5.0)
			wpos = center + woffset
		draw_circle(wpos, 6.0, m["color"])
		draw_circle(wpos, 6.0, Color(0.1, 0.1, 0.1, 0.6), false, 1.5)
		draw_string(ThemeDB.fallback_font, wpos + Vector2(-3.0, 3.0), String(m["symbol"]),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.1, 0.05, 0.0, 1.0))

	if not square:
		draw_texture(RING_TEXTURE, center - Vector2(RING_HALF, RING_HALF))

var _smith_node: Node = null
func _smith_pos() -> Vector2:
	if _smith_node == null or not is_instance_valid(_smith_node):
		var scene: Node = get_tree().current_scene if is_inside_tree() else null
		_smith_node = scene.get_node_or_null("WeaponShop") if scene != null else null
		if _smith_node == null or not _smith_node.has_method("get_exterior_anchor_pos"):
			_smith_node = null
			return Vector2.ZERO
	return _smith_node.call("get_exterior_anchor_pos")


func _world_to_map(world: Vector2) -> Vector2:
	var center: Vector2 = Vector2(RADIUS + 2.0, RADIUS + 2.0)
	return center + (world - _view_center) / VIEW_WORLD_PER_PX

func _get_portrait(char_id: int) -> Texture2D:
	if _portrait_cache.has(char_id):
		return _portrait_cache[char_id]
	var tex: Texture2D = null
	var def: Dictionary = Characters.get_def(char_id)
	var path: String = def.get("portrait", "")
	if path != "" and ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res is Texture2D:
			tex = res
	_portrait_cache[char_id] = tex
	return tex


func _draw_player_arrow(pos: Vector2, color: Color) -> void:
	var tip: Vector2 = pos + Vector2(0.0, -6.0)
	var left: Vector2 = pos + Vector2(-4.0, 4.0)
	var right: Vector2 = pos + Vector2(4.0, 4.0)
	var tri: PackedVector2Array = PackedVector2Array([tip, left, right])
	draw_colored_polygon(tri, color)
	var tip2: Vector2 = pos + Vector2(0.0, -3.5)
	var l2: Vector2 = pos + Vector2(-2.0, 2.5)
	var r2: Vector2 = pos + Vector2(2.0, 2.5)
	draw_colored_polygon(PackedVector2Array([tip2, l2, r2]), Color.WHITE)
