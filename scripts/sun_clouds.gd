extends CanvasLayer


const ShaderRes: Shader = preload("res://shaders/gunes_bulut.gdshader")
const AtmosphereMathRef: GDScript = preload("res://scripts/atmosphere_math.gd")

const SUN_STRENGTH := 0.1615
const SUN_RAYS_ENABLED := false
const ShadowsFlag := preload("res://scripts/shadows_flag.gd")
const SKY_LIGHT_ENABLED := true
const SkyShaderRes: Shader = preload("res://shaders/gok_isigi.gdshader")
const SKY_LIGHT_PERDE := true
const PerdeShaderRes: Shader = preload("res://shaders/gunes_perde.gdshader")


static func any_enabled() -> bool:
	return SUN_RAYS_ENABLED or ShadowsFlag.clouds or SKY_LIGHT_ENABLED
const CLOUD_STRENGTH_CLEAR := 0.095
const CLOUD_STRENGTH_RAIN := 0.05
const CLOUD_COVER_CLEAR := 0.4
const CLOUD_COVER_WINDY := 0.45
const CLOUD_COVER_RAIN := 0.62
const DRIFT_BASE := 5.0
const DRIFT_WIND := 22.0
const FADE_RATE := 0.5
const BAKE_MAX_PIXEL_RATIO := 0.6

var _rect: ColorRect = null
var _mat: ShaderMaterial = null
var light_layer: CanvasLayer = null
var _light_rect: ColorRect = null
var _light_mat: ShaderMaterial = null
var bake_enabled: bool = true
var _bake: SubViewport = null
var _bake_rect: ColorRect = null
var _bake_mat: ShaderMaterial = null
var _atmosphere: Node = null
var _drift: Vector2 = Vector2.ZERO
var _time: float = 0.0
var _sun_k: float = 0.0
var _cloud_k: float = 0.0
var _cover: float = CLOUD_COVER_CLEAR
var _sky_rect: ColorRect = null
var _sky_mat: ShaderMaterial = null
var _sky_k: float = 0.0
var _water_tries: int = 0
var _sky_env_off: bool = OS.get_environment("GOK_ISIGI") == "0"


func _ready() -> void:
	layer = 1
	process_priority = 998
	_mat = ShaderMaterial.new()
	_mat.shader = ShaderRes
	_rect = ColorRect.new()
	_rect.name = "GunesBulut"
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.material = _mat
	add_child(_rect)
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mat.set_shader_parameter("gecis", 0)
	light_layer = CanvasLayer.new()
	light_layer.name = "SunLight"
	light_layer.layer = 1
	_light_mat = ShaderMaterial.new()
	_light_mat.shader = ShaderRes
	_light_mat.set_shader_parameter("gecis", 1)
	_light_rect = ColorRect.new()
	_light_rect.name = "GunesIsigi"
	_light_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_light_rect.material = _light_mat
	light_layer.add_child(_light_rect)
	_light_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = PerdeShaderRes if SKY_LIGHT_PERDE else SkyShaderRes
	_sky_rect = ColorRect.new()
	_sky_rect.name = "GokIsigi"
	_sky_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky_rect.material = _sky_mat
	_sky_rect.visible = false
	light_layer.add_child(_sky_rect)
	_sky_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bake_mat = ShaderMaterial.new()
	_bake_mat.shader = ShaderRes
	_bake_mat.set_shader_parameter("gecis", 2)
	_bake = SubViewport.new()
	_bake.name = "GunesBulutPisirme"
	_bake.disable_3d = true
	_bake.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_bake_rect = ColorRect.new()
	_bake_rect.material = _bake_mat
	_bake.add_child(_bake_rect)
	add_child(_bake)
	for m: ShaderMaterial in [_mat, _light_mat]:
		m.set_shader_parameter("pisik", _bake.get_texture())
	_drift = Vector2(randf_range(-5000.0, 5000.0), randf_range(-5000.0, 5000.0))


func _process(delta: float) -> void:
	if _atmosphere == null or not is_instance_valid(_atmosphere):
		_atmosphere = get_tree().get_first_node_in_group(&"atmosphere")
	var darkness: float = 0.0
	var rain: float = 0.0
	var storm: float = 0.0
	var wind: float = 0.0
	var wind_angle: float = 0.0
	var sand: float = 0.0
	if _atmosphere:
		darkness = AtmosphereMathRef.darkness(float(_atmosphere.get("cycle_time")))
		rain = float(_atmosphere.get("rain_intensity"))
		storm = float(_atmosphere.get("storm_intensity"))
		wind = float(_atmosphere.get("wind_intensity"))
		wind_angle = float(_atmosphere.get("wind_angle"))
		sand = float(_atmosphere.get("sand_intensity"))
	var indoors: bool = _local_player_indoors()
	var wet: float = clampf(maxf(rain, storm), 0.0, 1.0)
	var day: float = 1.0 - darkness
	var sun_target: float = 0.0 if indoors or not SUN_RAYS_ENABLED else day * day * (1.0 - maxf(wet, sand))
	var cloud_target: float = 0.0 if indoors or not ShadowsFlag.clouds else day * lerpf(CLOUD_STRENGTH_CLEAR, CLOUD_STRENGTH_RAIN, wet) / CLOUD_STRENGTH_CLEAR
	var cover_target: float = lerpf(lerpf(CLOUD_COVER_CLEAR, CLOUD_COVER_WINDY, wind), CLOUD_COVER_RAIN, wet)
	var step: float = FADE_RATE * delta
	_sun_k = move_toward(_sun_k, sun_target, step)
	_cloud_k = move_toward(_cloud_k, cloud_target, step)
	if indoors or not SKY_LIGHT_ENABLED or _sky_env_off:
		_sky_k = 0.0
	else:
		var sky_day: float = day * day if SKY_LIGHT_PERDE else 1.0
		_sky_k = move_toward(_sky_k, sky_day * (1.0 - maxf(wet, sand)), step)
	if not UISound.gfx_sun_clouds:
		_sun_k = 0.0
		_cloud_k = 0.0
		_sky_k = 0.0
	_cover = move_toward(_cover, cover_target, step * 0.2)
	_rect.visible = _cloud_k > 0.002
	_light_rect.visible = _sun_k > 0.002
	_sky_rect.visible = _sky_k > 0.002
	if not _rect.visible and not _light_rect.visible and not _sky_rect.visible:
		_bake.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	_time += delta
	_drift -= Vector2.from_angle(wind_angle) * (DRIFT_BASE + DRIFT_WIND * wind) * delta

	var vp: Viewport = get_viewport()
	var inv: Transform2D = vp.get_canvas_transform().affine_inverse()
	var size: Vector2 = vp.get_visible_rect().size
	var tl: Vector2 = inv * Vector2.ZERO
	var br: Vector2 = inv * size
	if _sky_rect.visible:
		if not SKY_LIGHT_PERDE and _water_tries >= 0 and _water_tries < 300:
			_bind_water()
		_sky_mat.set_shader_parameter("dunya_sol_ust", tl)
		_sky_mat.set_shader_parameter("dunya_boyut", br - tl)
		_sky_mat.set_shader_parameter("kamera", (tl + br) * 0.5)
		_sky_mat.set_shader_parameter("zaman", _time)
		_sky_mat.set_shader_parameter("karanlik", darkness)
		_sky_mat.set_shader_parameter("guc", _sky_k)
	if not _rect.visible and not _light_rect.visible:
		_bake.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	var koken: Vector2 = tl.floor() - Vector2.ONE
	var bake_size := Vector2i(ceili(br.x - koken.x) + 2, ceili(br.y - koken.y) + 2)
	var baked: bool = bake_enabled and float(bake_size.x * bake_size.y) <= size.x * size.y * BAKE_MAX_PIXEL_RATIO
	_bake.render_target_update_mode = SubViewport.UPDATE_ALWAYS if baked else SubViewport.UPDATE_DISABLED
	if baked:
		if _bake.size != bake_size:
			_bake.size = bake_size
			_bake_rect.size = Vector2(bake_size)
		_bake_mat.set_shader_parameter("pisik_koken", koken)
		_bake_mat.set_shader_parameter("pisik_boyut", Vector2(bake_size))
		_bake_mat.set_shader_parameter("gunes_hesapla", _light_rect.visible)
	for m: ShaderMaterial in [_mat, _light_mat]:
		m.set_shader_parameter("pisik_kullan", baked)
		m.set_shader_parameter("pisik_koken", koken)
	for m: ShaderMaterial in [_mat, _light_mat, _bake_mat]:
		m.set_shader_parameter("dunya_sol_ust", tl)
		m.set_shader_parameter("dunya_boyut", br - tl)
		m.set_shader_parameter("kamera", (tl + br) * 0.5)
		m.set_shader_parameter("zaman", _time)
		m.set_shader_parameter("bulut_ofset", _drift)
		m.set_shader_parameter("bulut_guc", CLOUD_STRENGTH_CLEAR * _cloud_k)
		m.set_shader_parameter("bulut_kaplama", _cover)
		m.set_shader_parameter("gunes_guc", SUN_STRENGTH * _sun_k)


func _bind_water() -> void:
	_water_tries += 1
	var scene: Node = get_tree().current_scene
	var fx: Node = scene.get_node_or_null("Harita/SuEfekti") if scene != null else null
	var mat: ShaderMaterial = fx.get("_mat") as ShaderMaterial if fx != null else null
	if mat == null or mat.get_shader_parameter("su_mesafe") == null:
		return
	_sky_mat.set_shader_parameter("su_mesafe", mat.get_shader_parameter("su_mesafe"))
	_sky_mat.set_shader_parameter("doku_origin", mat.get_shader_parameter("doku_origin"))
	_sky_mat.set_shader_parameter("doku_size", mat.get_shader_parameter("doku_size"))
	_water_tries = -1


func _local_player_indoors() -> bool:
	var p: Node = get_tree().get_first_node_in_group("player")
	if p != null and (p.get("is_dead") == true or p.get("is_downed") == true):
		var cam: Camera2D = get_viewport().get_camera_2d()
		if cam != null:
			return CameraMapLimits.off_surface(cam.global_position)
	return p != null and ((p.has_method("is_indoors_now") and bool(p.call("is_indoors_now")))
			or (p.has_method("is_underground_now") and bool(p.call("is_underground_now"))))
