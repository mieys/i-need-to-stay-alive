extends Node2D


const U := preload("res://scripts/spirit_fx_util.gd")
const PetCatalog := preload("res://scripts/pet_catalog.gd")
const TEX_FRONT := preload("res://assets/fx/ari/kurdele_on.png")
const TEX_BACK := preload("res://assets/fx/ari/kurdele_arka.png")
const RIBBON := preload("res://scripts/ari_bal_kurdele.gdshader")
const RIM := preload("res://scripts/ari_bal_kenar.gdshader")

const NODE_NAME := "AriBalFx"
const TEXEL := EntityScale.SIZE
const FPS := 30.0
const FRAMES := 48
const COLS := 8
const BEE_END := 0.8
const ABSORB := 1.12
const SHEEN_FIRST := 1.2
const SHEEN_EVERY := 2.0
const SHEEN_TIME := 0.8

var t: float = 0.0
var alpha: float = 1.0
var _host: Node2D = null
var _front: Sprite2D = null
var _back: Sprite2D = null
var _rim: AnimatedSprite2D = null
var _rim_mat: ShaderMaterial = null


static func play(host: Node2D, a: float = 1.0) -> Node2D:
	var old: Node = host.get_node_or_null(NODE_NAME)
	if old != null:
		old.name = NODE_NAME + "Eski"
		old.queue_free()
	var fx: Node2D = (load("res://scripts/ari_bal_fx.gd") as GDScript).new()
	fx.name = NODE_NAME
	fx.alpha = a
	host.add_child(fx)
	return fx


static func bee_path(u: float) -> Vector3:
	var a: float = deg_to_rad(150.0) + u * TAU * 1.55
	var r: float = 1.0
	if u > 0.8:
		var q: float = (u - 0.8) / 0.2
		r = 1.0 - q * q * (3.0 - 2.0 * q)
	return Vector3(23.0 * r * cos(a), 14.0 - 13.0 * minf(1.0, u / 0.8) + 8.5 * r * sin(a), sin(a) * r)


static func bee_at(time: float) -> Vector3:
	return bee_path(pow(clampf(time, 0.0, BEE_END), 0.9))


func _ready() -> void:
	_host = get_parent() as Node2D
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_priority = 900
	var s: Vector2 = _host.global_scale.abs()
	scale = Vector2(TEXEL / maxf(0.05, s.x), TEXEL / maxf(0.05, s.y))
	var mat := ShaderMaterial.new()
	mat.shader = RIBBON
	mat.set_shader_parameter("guc", alpha)
	_back = _sheet(TEX_BACK, mat)
	_back.show_behind_parent = true
	_front = _sheet(TEX_FRONT, mat)
	_split_back()
	_sync()


func _sheet(tex: Texture2D, mat: ShaderMaterial) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.hframes = COLS
	s.vframes = FRAMES / COLS
	s.offset = Vector2(0.0, -4.0)
	s.material = mat
	add_child(s)
	return s


func _split_back() -> void:
	remove_child(_back)
	_back.scale = scale
	_host.add_child(_back)
	_host.move_child(_back, 0)


func _exit_tree() -> void:
	for n: Node in [_back, _rim]:
		if is_instance_valid(n):
			n.queue_free()


func _process(delta: float) -> void:
	t += delta
	if t >= ABSORB + PetCatalog.ARI_HONEY_TIME or not is_instance_valid(_host) or _host.get("is_dead") == true or _host.get("is_downed") == true:
		queue_free()
		return
	_sync()


func _sync() -> void:
	var f: int = int(t * FPS)
	_front.visible = f < FRAMES
	_back.visible = _front.visible
	if _front.visible:
		_front.frame = f
		_back.frame = f
	if t >= ABSORB:
		_sync_rim(t - ABSORB)


func _sync_rim(s: float) -> void:
	var body: AnimatedSprite2D = U.host_sprite(_host)
	if body == null or body.sprite_frames == null:
		return
	if _rim == null:
		_rim = AnimatedSprite2D.new()
		_rim.name = "AriBalKenar"
		_rim_mat = ShaderMaterial.new()
		_rim_mat.shader = RIM
		_rim.material = _rim_mat
		_rim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		body.get_parent().add_child(_rim)
		body.get_parent().move_child(_rim, body.get_index() + 1)
	_rim.visible = body.visible
	if not _rim.visible:
		return
	if _rim.sprite_frames != body.sprite_frames:
		_rim.sprite_frames = body.sprite_frames
	_rim.animation = body.animation
	_rim.frame = body.frame
	_rim.flip_h = body.flip_h
	_rim.flip_v = body.flip_v
	_rim.centered = body.centered
	_rim.offset = body.offset
	_rim.transform = body.transform
	_rim.z_index = body.z_index
	var left: float = PetCatalog.ARI_HONEY_TIME - s
	var body_a: float = body.modulate.a * body.self_modulate.a
	_rim_mat.set_shader_parameter("guc", smoothstep(0.0, 0.1, s) * smoothstep(0.0, 0.35, left) * alpha * body_a)
	_rim_mat.set_shader_parameter("yayilma", s / 0.5)
	_rim_mat.set_shader_parameter("gobek", body.to_local(_host.global_position).y)
	_rim_mat.set_shader_parameter("boy", 38.0 / maxf(0.05, absf(body.global_scale.y)))
	var c: float = fmod(s - SHEEN_FIRST, SHEEN_EVERY)
	_rim_mat.set_shader_parameter("parilti", lerpf(-45.0, 45.0, c / SHEEN_TIME) if s > SHEEN_FIRST and c < SHEEN_TIME else -999.0)
