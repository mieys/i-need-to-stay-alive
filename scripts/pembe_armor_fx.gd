extends Sprite2D


const SCRIPT_PATH := "res://scripts/pembe_armor_fx.gd"
const ZirhShader: Shader = preload("res://shaders/pembe_zirh.gdshader")
const FxPixelGlow := preload("res://scripts/fx_pixel_glow.gd")
const FxGlowAuto := preload("res://scripts/fx_glow_auto.gd")
const PembeMath := preload("res://scripts/pembe_math.gd")
const NODE_NAME := "PembeArmorFx"
const SHEETS := {
	"chop": preload("res://assets/characters/pembe/armor/chop.png"),
	"eat": preload("res://assets/characters/pembe/armor/eat.png"),
	"fly": preload("res://assets/characters/pembe/armor/fly.png"),
	"flyh": preload("res://assets/characters/pembe/armor/flyh.png"),
	"hurt": preload("res://assets/characters/pembe/armor/hurt.png"),
	"idle": preload("res://assets/characters/pembe/armor/idle.png"),
	"odak": preload("res://assets/characters/pembe/armor/odak.png"),
	"pickup": preload("res://assets/characters/pembe/armor/pickup.png"),
	"push": preload("res://assets/characters/pembe/armor/push.png"),
	"read": preload("res://assets/characters/pembe/armor/read.png"),
	"run": preload("res://assets/characters/pembe/armor/run.png"),
	"shrug": preload("res://assets/characters/pembe/armor/shrug.png"),
	"sit": preload("res://assets/characters/pembe/armor/sit.png"),
	"strike": preload("res://assets/characters/pembe/armor/strike.png"),
	"walk": preload("res://assets/characters/pembe/armor/walk.png"),
}
const FORM_TIME := 0.5
const FLASH_T := 0.15
const SHINE_START := 0.6
const SHINE_PERIOD := 1.6
const SHINE_SWEEP := 0.7
const SHARD_COUNT := 22
const SHARD_LIFE := 0.55
const SHARD_GRAVITY := 160.0
const SHARD_ZONES: Array[Rect2] = [Rect2(-12, -18, 6, 8), Rect2(6, -18, 6, 8), Rect2(-5, -12, 10, 2), Rect2(-4, 2, 8, 5), Rect2(-7, 3, 3, 4),
	Rect2(4, 3, 3, 4), Rect2(-4, 10, 8, 5)]

var host: Node = null
var _mat: ShaderMaterial = null
var _shard_node: Node2D = null
var _prev: float = 0.0
var _form_t: float = 10.0
var _flash: float = 0.0
var _shards: Array = []


static func ensure(owner: Node) -> Node:
	if owner == null:
		return null
	var a: AnimatedSprite2D = owner.get("anim") as AnimatedSprite2D
	if a == null or not is_instance_valid(a):
		return null
	var n: Node = a.get_node_or_null(NODE_NAME)
	if n == null:
		n = Sprite2D.new()
		n.set_script(load(SCRIPT_PATH))
		n.name = NODE_NAME
		n.set("host", owner)
		a.add_child(n)
	return n


static func crack_level(armor: float, armor_max: float) -> int:
	var r: float = armor / armor_max if armor_max > 0.0 else 0.0
	return 0 if r > 0.5 else (1 if r > 0.25 else 2)


static func armor_sheet(sheet: Texture2D) -> Texture2D:
	return SHEETS.get(sheet.resource_path.get_file().get_basename()) if sheet != null else null


func _ready() -> void:
	if host == null:
		host = get_parent().get_parent()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_mat = ShaderMaterial.new()
	_mat.shader = ZirhShader
	_mat.set_shader_parameter("glow", FxPixelGlow.GLOW if FxGlowAuto.enabled else 0.0)
	_mat.set_shader_parameter("glow_core", FxPixelGlow.CORE)
	_mat.set_shader_parameter("breath_speed", FxPixelGlow.BREATH)
	material = _mat
	region_enabled = true
	visible = false
	_shard_node = Node2D.new()
	_shard_node.name = "Shards"
	_shard_node.draw.connect(_draw_shards)
	add_child(_shard_node)


func _host_values() -> Vector2:
	if host == null or not is_instance_valid(host) or not host.has_method("pembe_armor_values"):
		return Vector2.ZERO
	if host.get("is_dead") == true or host.get("is_downed") == true:
		return Vector2.ZERO
	return host.call("pembe_armor_values")


func _process(delta: float) -> void:
	var v: Vector2 = _host_values()
	if v.x > 0.0 and _prev <= 0.0:
		_form_t = 0.0
	elif v.x > 0.0 and v.x < _prev - 0.01:
		_flash = 1.0
	elif v.x <= 0.0 and _prev > 0.0:
		_spawn_shards()
	_prev = v.x
	_form_t += delta
	_flash = maxf(0.0, _flash - delta / FLASH_T)
	_update_shards(delta)
	var a := get_parent() as AnimatedSprite2D
	var on: bool = v.x > 0.0 and a != null and a.visible and a.sprite_frames != null and _sync_frame(a)
	self_modulate.a = 1.0 if on else 0.0
	visible = on or not _shards.is_empty()
	if not on:
		return
	_mat.set_shader_parameter("form_t", _form_t)
	_mat.set_shader_parameter("crack", crack_level(v.x, v.y))
	_mat.set_shader_parameter("flash", _flash)
	var ph: float = fmod(_form_t - SHINE_START, SHINE_PERIOD)
	_mat.set_shader_parameter("shine", 18.0 + ph / SHINE_SWEEP * (region_rect.size.y + 16.0) if _form_t > SHINE_START and ph < SHINE_SWEEP else -100.0)


func light_strength() -> float:
	return clampf(_form_t / FORM_TIME, 0.0, 1.0) * (1.0 + 0.4 * _flash) if _prev > 0.0 else 0.0


func _sync_frame(a: AnimatedSprite2D) -> bool:
	if not a.sprite_frames.has_animation(a.animation):
		return false
	var tex := a.sprite_frames.get_frame_texture(a.animation, a.frame) as AtlasTexture
	if tex == null:
		return false
	var sheet: Texture2D = armor_sheet(tex.atlas)
	if sheet == null:
		return false
	if texture != sheet or region_rect != tex.region:
		texture = sheet
		region_rect = tex.region
		_mat.set_shader_parameter("region_pos", tex.region.position)
		_mat.set_shader_parameter("cell", tex.region.size)
	centered = a.centered
	offset = a.offset
	flip_h = a.flip_h
	flip_v = a.flip_v
	return true


func _spawn_shards() -> void:
	var a := get_parent() as AnimatedSprite2D
	if a == null or not a.visible:
		return
	for k in SHARD_COUNT:
		var z: Rect2 = SHARD_ZONES[k % SHARD_ZONES.size()]
		var p: Vector2 = z.position + Vector2(randf() * z.size.x, randf() * z.size.y)
		var v: Vector2 = Vector2(p.x, p.y + 4.0).normalized() * randf_range(24.0, 52.0) + Vector2(0, -25.0)
		_shards.append({"p": a.offset + p, "v": v, "c": PembeMath.RAMP[k % PembeMath.RAMP.size()], "age": 0.0})
	_shard_node.queue_redraw()


func _update_shards(delta: float) -> void:
	if _shards.is_empty():
		return
	for sh: Dictionary in _shards:
		sh["age"] = float(sh["age"]) + delta
		sh["v"] = (sh["v"] as Vector2) + Vector2(0, SHARD_GRAVITY * delta)
		sh["p"] = (sh["p"] as Vector2) + (sh["v"] as Vector2) * delta
	_shards = _shards.filter(func(sh: Dictionary) -> bool: return float(sh["age"]) < SHARD_LIFE)
	_shard_node.queue_redraw()


func _draw_shards() -> void:
	for sh: Dictionary in _shards:
		var c: Color = sh["c"]
		c.a = clampf(1.6 * (1.0 - float(sh["age"]) / SHARD_LIFE), 0.0, 1.0)
		var p: Vector2 = (sh["p"] as Vector2).floor()
		_shard_node.draw_rect(Rect2(p, Vector2(1, 2)), c)
		_shard_node.draw_rect(Rect2(p + Vector2(1, 0), Vector2(1, 1)), c.lightened(0.3))
