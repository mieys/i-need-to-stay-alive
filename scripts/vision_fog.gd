extends CanvasLayer

const ENABLED := true
const GAME_TEMP_DISABLED := true
var in_game: bool = false

const VISION_RADIUS := 250.0

const VISION_WIDTH_SCALE := 1.4

const EDGE_SOFTNESS := 0.14

## Görüşü duvarlar kesmez (madde 1291) - bayrak vision_occluders.gd'de (bridge de okur).
const WALLS_BLOCK_VISION: bool = preload("res://scripts/vision_occluders.gd").WALLS_BLOCK_VISION

const FADE_IN_TIME := 0.3

const FADE_OUT_TIME := 1.2

const FOG_TINT := Color(0.02, 0.05, 0.12, 1.0)
const FOG_DARKNESS := 0.32
const FOG_DESATURATION := 0.3

const HIDE_BELOW := 0.02
const SIDE_ELEMENT_MIN_VISIBILITY := 0.5
const TARGETABLE_MIN_VISIBILITY := 0.5

const MASK_BLUR_WORLD := 22.0

const MASK_DOWNSCALE := 4
const MAX_STEP := 0.1
const MAX_SOURCES := 8

const TeamsScript := preload("res://scripts/pvp/teams.gd")
const FOG_GROUP := "vision_fog"
const SOURCE_GROUPS: Array[String] = ["player", "remote_players"]
const HIDEABLE_GROUPS: Array[String] = ["enemies", "enemy_projectiles", "xp_orbs", "gold_drops", "food_drops", "chest_drops", "magnet_drops", "shield_orb_drops"]

const HIDDEN_META := &"vision_fog_hidden"
const ALPHA_META := &"vision_fog_alpha"
const VIS_META := &"vision_fog_vis"

const FogShader: Shader = preload("res://shaders/vision_fog.gdshader")
const MaskShader: Shader = preload("res://shaders/vision_fog_mask.gdshader")
const VisionOccludersScript: GDScript = preload("res://scripts/vision_occluders.gd")
const EnemyWorldBridgeScript := preload("res://scripts/enemy_world/enemy_world_bridge.gd")
const DungeonWorldScript := preload("res://scripts/dungeon/dungeon_world.gd")
const KumFirtinasi: GDScript = preload("res://scripts/kum_firtinasi.gd")
const AtmosphereMathScript: GDScript = preload("res://scripts/atmosphere_math.gd")
const PLAYER_HIDDEN_META := &"storm_fog_hidden"
const FX_GROUP := &"vision_fx"
const FX_HIDDEN_META := &"vision_fog_fx_hidden"

var _occluders: RefCounted = null
var _occluders_searched: bool = false

var _rect: ColorRect = null
var _material: ShaderMaterial = null
var _mask_viewport: SubViewport = null
var _mask_material: ShaderMaterial = null

var _half_extent: Vector2 = Vector2.ZERO
var _world_sources: PackedVector2Array = PackedVector2Array()
var _uv_sources: PackedVector2Array = PackedVector2Array()
var _cell_sources: PackedVector2Array = PackedVector2Array()
var _source_count: int = 0
var _active: bool = false
var _has_managed: bool = false

var _needs_reset: bool = true
var _prev_origin: Vector2 = Vector2.ZERO
var _prev_zoom: Vector2 = Vector2.ONE

var _vision_radius: float = VISION_RADIUS
var _atmosphere: Node = null
var _screen_copy: BackBufferCopy = null
var _storm_mode: bool = false
var _players_hidden: bool = false
var _fx_managed: bool = false


func _ready() -> void:
	add_to_group(FOG_GROUP)
	layer = 1
	process_priority = 1000
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not ENABLED:
		set_process(false)
		return
	if GAME_TEMP_DISABLED and in_game:
		_storm_mode = true
		get_tree().node_added.connect(_on_node_added_fx)

	_uv_sources.resize(MAX_SOURCES)
	_cell_sources.resize(MAX_SOURCES)

	_mask_viewport = SubViewport.new()
	_mask_viewport.name = "MaskViewport"
	_mask_viewport.disable_3d = true
	_mask_viewport.transparent_bg = false
	_mask_viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
	_mask_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_fit_mask_to_viewport(get_viewport().get_visible_rect().size)
	add_child(_mask_viewport)

	_mask_material = ShaderMaterial.new()
	_mask_material.shader = MaskShader
	_mask_material.set_shader_parameter("edge_softness", EDGE_SOFTNESS)
	_mask_material.set_shader_parameter("sources", _uv_sources)
	_mask_material.set_shader_parameter("source_count", 0)
	_mask_material.set_shader_parameter("source_cells", _cell_sources)
	_mask_material.set_shader_parameter("min_wall_crossing", VisionOccludersScript.MIN_WALL_CROSSING)

	var mask_rect := ColorRect.new()
	mask_rect.name = "MaskRect"
	mask_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask_rect.material = _mask_material
	_mask_viewport.add_child(mask_rect)
	mask_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_material = ShaderMaterial.new()
	_material.shader = FogShader
	_material.set_shader_parameter("fog_mask", _mask_viewport.get_texture())
	_material.set_shader_parameter("fog_tint", FOG_TINT)
	_material.set_shader_parameter("fog_darkness", FOG_DARKNESS)
	_material.set_shader_parameter("fog_desaturation", FOG_DESATURATION)

	_screen_copy = BackBufferCopy.new()
	_screen_copy.name = "ScreenCopy"
	_screen_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_screen_copy.visible = false
	add_child(_screen_copy)

	_rect = ColorRect.new()
	_rect.name = "Fog"
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.material = _material
	_rect.visible = false
	add_child(_rect)
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _exit_tree() -> void:
	if is_inside_tree():
		_apply_enemy_visibility(false, 0.0)
		_apply_player_visibility(false)


func _process(_delta: float) -> void:
	update_fog()


func is_active() -> bool:
	return _active


func get_source_count() -> int:
	return _source_count


static func fog_visibility_of(node: Node) -> float:
	return float(node.get_meta(VIS_META, 1.0))


static func normalized_distance(offset: Vector2, radius: float, width_scale: float) -> float:
	return Vector2(offset.x / (radius * maxf(width_scale, 0.05)), offset.y / radius).length()


static func visibility_from_distance(normalized: float, softness: float) -> float:
	var half_band: float = maxf(softness, 0.01) * 0.5
	return 1.0 - smoothstep(1.0 - half_band, 1.0 + half_band, normalized)


func is_world_pos_visible(world_pos: Vector2) -> bool:
	if not _active:
		return true
	return _target_visibility(world_pos) >= TARGETABLE_MIN_VISIBILITY


static func can_target(node: Node) -> bool:
	if node.has_meta(&"untargetable"):
		return false
	if node.has_meta(VIS_META):
		return float(node.get_meta(VIS_META)) >= TARGETABLE_MIN_VISIBILITY
	if not node.is_inside_tree() or not (node is Node2D):
		return true
	var fog: Node = node.get_tree().get_first_node_in_group(FOG_GROUP)
	if fog == null or not fog.has_method("is_world_pos_visible"):
		return true
	return fog.is_world_pos_visible((node as Node2D).global_position)


func update_fog(delta: float = -1.0) -> void:
	if _material == null:
		return
	if get_tree().paused:
		_mask_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	if delta < 0.0:
		delta = get_process_delta_time()
	delta = minf(delta, MAX_STEP)
	_ensure_occluders()

	var world_sources: PackedVector2Array = _collect_source_positions()
	_active = not world_sources.is_empty() and not _local_player_indoors()
	_vision_radius = VISION_RADIUS * _atmosphere_vision_multiplier()
	if _storm_mode:
		var sand_k: float = _sandstorm_k()
		var dark_k: float = night_k(_darkness())
		var storm_k: float = maxf(sand_k, dark_k)
		if KumFirtinasi.fog_on(storm_k):
			_vision_radius = VISION_RADIUS * KumFirtinasi.vision_radius_mult(storm_k)
			_material.set_shader_parameter("fog_tint", fog_tint_for(sand_k, dark_k))
		else:
			_active = false
			_vision_radius = VISION_RADIUS
	if _active:
		_world_sources = world_sources
		_source_count = world_sources.size()
		_update_half_extent()
		for i: int in range(MAX_SOURCES):
			_uv_sources[i] = _world_to_uv(world_sources[i]) if i < _source_count else Vector2.ZERO
		_push_mask_uniforms(delta)
		_mask_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	else:
		_world_sources = PackedVector2Array()
		_source_count = 0
		_needs_reset = true
		_mask_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_rect.visible = _active
	_screen_copy.visible = _active
	_apply_enemy_visibility(_active, delta)
	_apply_player_visibility(_active)
	_apply_fx_visibility(_active and _storm_mode)


func is_storm_mode() -> bool:
	return _storm_mode


## Gece de kum fırtınası gibi görüşü daraltır (madde 1290): karanlık öğleden sonra
## kararmasının (AFTERNOON_DARKNESS) üstünden 0..1'e yayılır, alacakaranlıkta başlar.
static func night_k(darkness: float) -> float:
	return clampf(inverse_lerp(AtmosphereMathScript.AFTERNOON_DARKNESS, 1.0, darkness), 0.0, 1.0)


static func fog_tint_for(sand_k: float, dark_k: float) -> Color:
	var total: float = sand_k + dark_k
	if total <= 0.0:
		return FOG_TINT
	return FOG_TINT.lerp(KumFirtinasi.FOG_TINT, sand_k / total)


func _darkness() -> float:
	if _atmosphere == null or not is_instance_valid(_atmosphere):
		_atmosphere = get_tree().get_first_node_in_group("atmosphere")
		if _atmosphere == null:
			return 0.0
	if not _atmosphere.has_method("get_darkness"):
		return 0.0
	return float(_atmosphere.call("get_darkness"))


func _sandstorm_k() -> float:
	if _atmosphere == null or not is_instance_valid(_atmosphere):
		_atmosphere = get_tree().get_first_node_in_group("atmosphere")
		if _atmosphere == null:
			return 0.0
	if not _atmosphere.has_method("get_sandstorm"):
		return 0.0
	return float(_atmosphere.call("get_sandstorm"))


func _apply_player_visibility(enable: bool) -> void:
	if not _storm_mode or (not enable and not _players_hidden):
		return
	var any_hidden: bool = false
	for node: Node in get_tree().get_nodes_in_group("remote_players"):
		var rp: Node2D = node as Node2D
		if rp == null:
			continue
		var seen: bool = not enable or _target_visibility(rp.global_position) > HIDE_BELOW
		if not seen:
			any_hidden = true
			if not rp.has_meta(PLAYER_HIDDEN_META):
				rp.set_meta(PLAYER_HIDDEN_META, true)
				rp.visible = false
		elif rp.has_meta(PLAYER_HIDDEN_META):
			rp.remove_meta(PLAYER_HIDDEN_META)
			rp.visible = true
	_players_hidden = any_hidden


func _atmosphere_vision_multiplier() -> float:
	if _atmosphere == null or not is_instance_valid(_atmosphere):
		_atmosphere = get_tree().get_first_node_in_group("atmosphere")
		if _atmosphere == null:
			return 1.0
	return float(_atmosphere.call("get_vision_multiplier"))


static func current_radius(tree: SceneTree) -> float:
	var fog: Node = tree.get_first_node_in_group(FOG_GROUP) if tree else null
	if fog == null:
		return VISION_RADIUS
	return minf(float(fog.get("_vision_radius")), VISION_RADIUS)


static func own_vision_contains(tree: SceneTree, source: Vector2, world_pos: Vector2) -> bool:
	var fog: Node = tree.get_first_node_in_group(FOG_GROUP) if tree else null
	var radius: float = current_radius(tree)
	if normalized_distance(world_pos - source, radius, VISION_WIDTH_SCALE) > 1.0:
		return false
	if fog != null:
		var occ: Variant = fog.get("_occluders")
		if occ != null and (occ as RefCounted).call("is_ray_blocked", source, world_pos):
			return false
	return true


func _push_mask_uniforms(delta: float) -> void:
	var viewport: Viewport = get_viewport()
	var size: Vector2 = viewport.get_visible_rect().size
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var xform: Transform2D = viewport.get_canvas_transform()
	var origin: Vector2 = xform.origin
	var zoom: Vector2 = xform.get_scale()

	var shift_px: Vector2 = _prev_origin - origin
	var resized: bool = _fit_mask_to_viewport(size)

	var jumped: bool = absf(shift_px.x) > size.x * 0.5 or absf(shift_px.y) > size.y * 0.5 \
			or not zoom.is_equal_approx(_prev_zoom)
	var keep: float = 0.0 if (_needs_reset or resized or jumped) else 1.0
	_needs_reset = false
	_prev_origin = origin
	_prev_zoom = zoom

	_mask_material.set_shader_parameter("sources", _uv_sources)
	_mask_material.set_shader_parameter("source_count", _source_count)
	_mask_material.set_shader_parameter("half_extent", _half_extent)
	_push_occluder_uniforms(size, origin, zoom)
	_mask_material.set_shader_parameter("shift_uv", shift_px / size)
	_mask_material.set_shader_parameter("history_keep", keep)
	_mask_material.set_shader_parameter("up_step", delta / maxf(FADE_IN_TIME, 0.01))
	_mask_material.set_shader_parameter("down_step", delta / maxf(FADE_OUT_TIME, 0.01))


func _push_occluder_uniforms(size: Vector2, origin: Vector2, zoom: Vector2) -> void:
	var enabled: bool = _occluders != null and not _occluders.is_empty()
	_mask_material.set_shader_parameter("occluder_enabled", enabled)
	var blur_uv := Vector2.ZERO
	if enabled and MASK_BLUR_WORLD > 0.0:
		blur_uv = Vector2(MASK_BLUR_WORLD * absf(zoom.x) / size.x, MASK_BLUR_WORLD * absf(zoom.y) / size.y)
	_material.set_shader_parameter("mask_blur_uv", blur_uv)
	if not enabled:
		return
	var cell_size: float = _occluders.get_cell_size()
	var world_origin: Vector2 = _occluders.get_world_origin()
	_mask_material.set_shader_parameter("occluder_grid_origin", Vector2(_occluders.get_grid_origin()))
	_mask_material.set_shader_parameter("occluder_grid_size", Vector2(_occluders.get_grid_size()))
	_mask_material.set_shader_parameter("uv_to_cell_scale", size / (zoom * cell_size))
	_mask_material.set_shader_parameter("uv_to_cell_offset", (-origin / zoom - world_origin) / cell_size)
	for i: int in range(MAX_SOURCES):
		_cell_sources[i] = _occluders.world_to_cell_f(_world_sources[i]) if i < _source_count else Vector2.ZERO
	_mask_material.set_shader_parameter("source_cells", _cell_sources)


func _ensure_occluders() -> void:
	if _occluders_searched:
		return
	if not WALLS_BLOCK_VISION:
		_occluders_searched = true
		return
	var layer: TileMapLayer = GameManager.get_forest_layer()
	if layer == null:
		return
	_occluders_searched = true
	var built: RefCounted = VisionOccludersScript.new()
	built.build(layer, GameManager.get_vision_tree_layers(), DungeonWorldScript.wall_cells())
	set_occluders(built)


func set_occluders(occluders: RefCounted) -> void:
	if not WALLS_BLOCK_VISION:
		occluders = null
	_occluders = occluders
	_occluders_searched = true
	if _mask_material == null:
		return
	var texture: ImageTexture = null
	if occluders != null:
		texture = occluders.make_texture()
	_mask_material.set_shader_parameter("occluders", texture)


func _fit_mask_to_viewport(size: Vector2) -> bool:
	var wanted := Vector2i(
		maxi(1, ceili(size.x / float(MASK_DOWNSCALE))),
		maxi(1, ceili(size.y / float(MASK_DOWNSCALE))))
	if _mask_viewport.size == wanted:
		return false
	_mask_viewport.size = wanted
	return true


func _collect_source_positions() -> PackedVector2Array:
	var result: PackedVector2Array = PackedVector2Array()
	var spectate: Node = get_tree().get_first_node_in_group(&"downed_spectate")
	if spectate != null:
		var watched: Node2D = spectate.call("watched_target") as Node2D
		if watched != null and _gives_vision(watched):
			result.append(watched.global_position)
	for group_name: String in SOURCE_GROUPS:
		for node: Node in get_tree().get_nodes_in_group(group_name):
			var body: Node2D = node as Node2D
			if body == null or not _gives_vision(body):
				continue
			if group_name == "remote_players" and (_storm_mode or (body.get("peer_id") != null and TeamsScript.is_enemy(TeamsScript.local_peer(), int(body.get("peer_id"))))):
				continue
			result.append(body.global_position)
			if result.size() >= MAX_SOURCES:
				return result
	return result


func _gives_vision(body: Node2D) -> bool:
	if body.get("is_indoors") == true:
		return false
	var dead: bool = body.get("is_dead") == true
	var downed: bool = body.get("is_downed") == true
	return (not dead) or downed


func _local_player_indoors() -> bool:
	var local_player: Node = get_tree().get_first_node_in_group("player")
	return local_player != null and local_player.has_method("is_indoors_now") and local_player.is_indoors_now()


func _update_half_extent() -> void:
	var viewport: Viewport = get_viewport()
	var size: Vector2 = viewport.get_visible_rect().size
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var zoom: Vector2 = viewport.get_canvas_transform().get_scale()
	var half_width_world: float = _vision_radius * maxf(VISION_WIDTH_SCALE, 0.05)
	_half_extent = Vector2(half_width_world * absf(zoom.x) / size.x, _vision_radius * absf(zoom.y) / size.y)


func _world_to_uv(world_pos: Vector2) -> Vector2:
	var viewport: Viewport = get_viewport()
	var size: Vector2 = viewport.get_visible_rect().size
	if size.x <= 0.0 or size.y <= 0.0:
		return Vector2.ZERO
	return (viewport.get_canvas_transform() * world_pos) / size


func _target_visibility(world_pos: Vector2) -> float:
	var best: float = 0.0
	for source: Vector2 in _world_sources:
		var vis: float = visibility_from_distance(
				normalized_distance(world_pos - source, _vision_radius, VISION_WIDTH_SCALE), EDGE_SOFTNESS)
		if vis <= best:
			continue
		if _occluders != null and _occluders.is_ray_blocked(source, world_pos):
			continue
		best = vis
	return best


const MANAGE_INTERVAL_FRAMES := 3

func _apply_enemy_visibility(enable: bool, delta: float) -> void:
	if not enable and not _has_managed:
		return
	var any_managed: bool = false
	var frame: int = Engine.get_process_frames()
	var ew: Object = EnemyWorldBridgeScript.fog_world(get_tree())
	if ew != null:
		if enable:
			ew.call("fog_update", _world_sources, _vision_radius, VISION_WIDTH_SCALE, EDGE_SOFTNESS, HIDE_BELOW,
					MANAGE_INTERVAL_FRAMES, frame)
			any_managed = true
		else:
			ew.call("fog_reset")
	for group_name: String in HIDEABLE_GROUPS:
		var members: Array = get_tree().get_nodes_in_group(group_name)
		if ew != null and enable and group_name == "enemies":
			members = EnemyWorldBridgeScript.fog_extra_enemies(get_tree())
		for node: Node in members:
			var item: Node2D = node as Node2D
			if item == null:
				continue
			if enable:
				any_managed = true
				if not item.has_meta(VIS_META):
					_manage_item(item, delta)
				elif (frame + item.get_instance_id()) % MANAGE_INTERVAL_FRAMES == 0:
					_manage_item(item, delta * MANAGE_INTERVAL_FRAMES)
			else:
				_release_item(item)
	_has_managed = any_managed


func _manage_item(item: Node2D, _delta: float) -> void:
	var target: float = _target_visibility(item.global_position)
	if target <= 0.0 and not item.visible:
		return
	item.set_meta(VIS_META, target)
	if target > HIDE_BELOW:
		if item.has_meta(HIDDEN_META):
			item.remove_meta(HIDDEN_META)
			item.visible = true
	elif item.visible:
		item.visible = false
		item.set_meta(HIDDEN_META, true)


static func is_fx_node(item: Node2D) -> bool:
	var scene_path: String = item.scene_file_path
	if not scene_path.is_empty():
		return scene_path.get_file().begins_with("fx_")
	var script: Script = item.get_script() as Script
	return script != null and script.resource_path.get_file().begins_with("fx_")


func _on_node_added_fx(node: Node) -> void:
	var item: Node2D = node as Node2D
	if item == null or not is_fx_node(item):
		return
	var parent: Node = item.get_parent()
	if parent != null and parent.is_in_group(FX_GROUP):
		return
	item.add_to_group(FX_GROUP)
	if _active:
		_manage_fx.call_deferred(item)


func _manage_fx(item: Variant) -> void:
	if not is_instance_valid(item) or item.is_queued_for_deletion() or not item.is_inside_tree():
		return
	if item.get_canvas_layer_node() != null:
		item.remove_from_group(FX_GROUP)
		return
	if _target_visibility(item.global_position) > HIDE_BELOW:
		if item.has_meta(FX_HIDDEN_META):
			item.remove_meta(FX_HIDDEN_META)
			item.visible = true
	elif item.visible:
		item.visible = false
		item.set_meta(FX_HIDDEN_META, true)


func _apply_fx_visibility(enable: bool) -> void:
	if not enable and not _fx_managed:
		return
	for node: Node in get_tree().get_nodes_in_group(FX_GROUP):
		var item: Node2D = node as Node2D
		if item == null:
			continue
		if enable:
			_manage_fx(item)
		elif item.has_meta(FX_HIDDEN_META):
			item.remove_meta(FX_HIDDEN_META)
			item.visible = true
	_fx_managed = enable


func _release_item(item: Node2D) -> void:
	if item.has_meta(HIDDEN_META):
		item.remove_meta(HIDDEN_META)
		item.visible = true
	if item.has_meta(ALPHA_META):
		item.remove_meta(ALPHA_META)
		var color: Color = item.modulate
		color.a = 1.0
		item.modulate = color
	if item.has_meta(VIS_META):
		item.remove_meta(VIS_META)
