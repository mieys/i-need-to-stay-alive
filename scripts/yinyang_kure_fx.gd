extends Node2D
## Elde tutulan Mavi Küre'nin parıltısı (madde 1136). Boştayken prototip D: küre yavaşça nefes alır gibi aydınlanır,
## arkasında yumuşak mavi ışık, ara ara bir taç yaprağı süzülür. Atışta prototip B: zerreler küreye toplanır, küre parlar.
## staff_tip_fx.attach("yinyang") kurar (yerel weapon.gd + uzak remote_player.gd); atışı her istemcide yinyang_light bildirir.

const YT := preload("res://scripts/yildiz_tozu_fx.gd")
const _DUST_WARM := preload("res://scripts/yildiz_tozu_dust.gd") ## YT.dust() load()'u ilk atışta derlemesin (madde 267)
const StaffGemFx := preload("res://scripts/staff_gem_fx.gd")
const GROUP := &"yinyang_kure_fx"
const ORB_TEXEL := Vector2(0.0, -2.0)
const BREATH := 0.1
const BREATH_AMP := 0.08
const BREATH_W := 2.4
const GLOW_R := 10.0
const GLOW_A := 0.32
const GLOW_AMP := 0.06
const FLASH_GLOW_R := 5.0
const FLASH_GLOW_A := 0.3
const FLASH_DECAY := 5.0
const PETAL_EVERY := 1.3
const SHOT_RADIUS := 40.0
const GATHER := 6
const GATHER_R := 15.0
const GATHER_T := 0.24

static var _mask_cache: Dictionary = {}

var source: Sprite2D = null
var _t: float = 0.0
var _flash: float = 0.0
var _petal_acc: float = 0.0
var _dim: float = 1.0
var _overlay: Sprite2D = null
var _glow: Sprite2D = null


static func create(icon: Sprite2D) -> Node2D:
	var fx := Node2D.new()
	fx.set_script(load("res://scripts/yinyang_kure_fx.gd"))
	fx.set("source", icon)
	return fx


## Bir atış (yerel ya da uzak) `at` noktasından çıktı: en yakın kürenin parlaması.
static func notify_shot(tree: SceneTree, at: Vector2) -> void:
	if tree == null:
		return
	var best: Node = null
	var bd: float = SHOT_RADIUS
	for n in tree.get_nodes_in_group(GROUP):
		if not n.has_method("orb_global"):
			continue
		var d: float = (n.call("orb_global") as Vector2).distance_to(at)
		if d < bd:
			bd = d
			best = n
	if best != null:
		best.call("flash")


## Gövde maskesi: mavi gövde pikselleri beyaz, alfa = 0,45 + 0,55 * parlaklık (yapraklar ve kontur hariç).
static func body_mask(tex: Texture2D) -> ImageTexture:
	if tex == null:
		return null
	var key: String = tex.resource_path if tex.resource_path != "" else str(tex.get_rid())
	if _mask_cache.has(key):
		return _mask_cache[key]
	var src: Image = tex.get_image()
	if src == null:
		return null
	if src.is_compressed():
		src.decompress()
	var img := Image.create(src.get_width(), src.get_height(), false, Image.FORMAT_RGBA8)
	for y in range(src.get_height()):
		for x in range(src.get_width()):
			var c: Color = src.get_pixel(x, y)
			if c.a > 0.0 and c.v > 0.3 and c.b > c.r and c.b > c.g * 1.05:
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, 0.45 + 0.55 * c.v))
	var out := ImageTexture.create_from_image(img)
	_mask_cache[key] = out
	return out


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 1
	add_to_group(GROUP)
	_dim = clampf(modulate.a, 0.0, 1.0)
	if not is_instance_valid(source):
		queue_free()
		return
	_overlay = Sprite2D.new()
	_overlay.texture = body_mask(source.texture)
	_overlay.centered = source.centered
	_overlay.offset = source.offset
	_overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	source.add_child(_overlay)
	_glow = Sprite2D.new()
	_glow.texture = YT.glow_texture()
	_glow.material = YT.add_material()
	_glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_glow.show_behind_parent = true
	source.add_child(_glow)
	_petal_acc = randf() * PETAL_EVERY


func _exit_tree() -> void:
	for n in [_overlay, _glow]:
		if n != null and is_instance_valid(n):
			n.queue_free()


func orb_global() -> Vector2:
	if not is_instance_valid(source):
		return Vector2.INF
	return source.global_transform * (ORB_TEXEL + source.offset)


func flash() -> void:
	_flash = 1.0
	if not is_instance_valid(source) or not StaffGemFx.icon_shown(source) or randf() > _dim:
		return
	var o: Vector2 = orb_global()
	for i in range(GATHER):
		var a: float = float(i) / float(GATHER) * TAU + randf_range(-0.3, 0.3)
		var off := Vector2.from_angle(a) * GATHER_R
		YT.emit(get_tree(), {"pos": o + off, "vel": -off / GATHER_T, "life": GATHER_T, "kind": YT.MOTE})


func _process(delta: float) -> void:
	if not is_instance_valid(source):
		queue_free()
		return
	_t += delta
	_flash = maxf(0.0, _flash - delta * FLASH_DECAY)
	var shown: bool = StaffGemFx.icon_shown(source)
	_overlay.visible = shown
	_glow.visible = shown
	if not shown:
		return
	var s: float = sin(_t * BREATH_W)
	var k: float = clampf(BREATH + BREATH_AMP * s + _flash * 0.45, 0.0, 1.0)
	_overlay.modulate = Color(YT.C1.lerp(YT.C0, _flash), k * _dim)
	var isc: float = maxf(0.001, absf(source.global_scale.x))
	var r: float = GLOW_R + _flash * FLASH_GLOW_R
	_glow.position = ORB_TEXEL + source.offset
	_glow.scale = Vector2.ONE * (r / float(YT.GLOW_CELLS)) / isc
	_glow.modulate = Color(YT.C3.r, YT.C3.g, YT.C3.b, (GLOW_A + GLOW_AMP * s + _flash * FLASH_GLOW_A) * _dim)
	_petal_acc += delta
	if _petal_acc >= PETAL_EVERY:
		_petal_acc = 0.0
		if randf() <= _dim:
			var o: Vector2 = orb_global()
			YT.emit(get_tree(), {"pos": o + Vector2(randf_range(-5.0, 5.0), 6.0), "vel": Vector2(0.0, 9.0), "sway": 14.0,
				"vr": randf_range(-3.0, 3.0), "life": 1.6, "kind": YT.PETAL, "big": true})
