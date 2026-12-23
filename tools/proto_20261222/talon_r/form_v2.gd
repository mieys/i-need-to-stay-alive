extends Node2D

const D := "res://tools/proto_20261222/talon_r/"
const LOOK := {
	1: {"rim": Color(1.0, 0.55, 0.26), "inner": 0.55, "outer": 0.5, "tint": Color(0.62, 0.42, 0.30), "tint_k": 0.12, "dim": 0.94, "eye": Color(1.0, 0.72, 0.30),
		"glass": Color(1.0, 0.58, 0.30), "halo": Color(0.86, 0.34, 0.14), "halo_a": 0.26, "stand": 0.0, "hand": [Color(0.62, 0.30, 0.12), Color(0.95, 0.62, 0.32), Color(1.0, 0.90, 0.72)]},
	2: {"rim": Color(0.70, 0.22, 0.28), "inner": 0.5, "outer": 0.75, "tint": Color(0.50, 0.26, 0.30), "tint_k": 0.35, "dim": 0.82, "eye": Color(1.0, 0.45, 0.42),
		"glass": Color(0.84, 0.36, 0.42), "halo": Color(0.36, 0.08, 0.14), "halo_a": 0.42, "stand": 0.0, "hand": [Color(0.34, 0.11, 0.17), Color(0.62, 0.27, 0.32), Color(0.90, 0.66, 0.66)]},
	3: {"rim": Color(0.80, 0.90, 1.0), "inner": 0.5, "outer": 0.4, "tint": Color(0.62, 0.70, 0.84), "tint_k": 0.18, "dim": 1.0, "eye": Color(0.72, 0.92, 1.0),
		"glass": Color(0.74, 0.85, 1.0), "halo": Color(0.80, 0.90, 1.0), "halo_a": 0.0, "stand": 0.46, "hand": [Color(0.40, 0.50, 0.68), Color(0.74, 0.84, 0.96), Color(0.97, 0.99, 1.0)]},
}

var variant: int = 1
var _p: Node2D
var _anim: AnimatedSprite2D
var _t: float = 0.0
var _body: ShaderMaterial
var _halo: Sprite2D
var _ghosts: Array[Sprite2D] = []
var _hand_tex: Array = []


func _ready() -> void:
	show_behind_parent = true
	_p = get_parent()
	_anim = _p.get_node("AnimatedSprite2D")
	var L: Dictionary = LOOK[variant]
	_body = ShaderMaterial.new()
	_body.shader = load(D + "govde.gdshader")
	for k in [["rim", "rim"], ["inner_a", "inner"], ["outer_a", "outer"], ["tint", "tint"], ["tint_k", "tint_k"], ["dim", "dim"], ["eye", "eye"]]:
		_body.set_shader_parameter(k[0], L[k[1]])
	_anim.material = _body
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
	var hc: Color = L["halo"]
	g.colors = PackedColorArray([Color(hc, 1.0), Color(hc, 0.55), Color(hc, 0.14), Color(hc, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 128
	gt.height = 128
	_halo = Sprite2D.new()
	_halo.texture = gt
	_halo.position = Vector2(0, 2)
	add_child(_halo)
	for i in 2:
		var s := Sprite2D.new()
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var m := ShaderMaterial.new()
		m.shader = load(D + "duz.gdshader")
		m.set_shader_parameter("color", L["rim"])
		m.set_shader_parameter("keep", 0.3)
		s.material = m
		add_child(s)
		_ghosts.append(s)
	for n in ["yumruk", "avuc", "acik"]:
		var im: Image = (load("res://assets/fx/ruh_eli/%s.png" % n) as Texture2D).get_image().duplicate()
		if im.is_compressed():
			im.decompress()
		im.convert(Image.FORMAT_RGBA8)
		for y in im.get_height():
			for x in im.get_width():
				var c: Color = im.get_pixel(x, y)
				if c.a > 0.0:
					im.set_pixel(x, y, _ramp(c.get_luminance(), L["hand"], c.a))
		_hand_tex.append(ImageTexture.create_from_image(im))


static func _ramp(l: float, h: Array, a: float) -> Color:
	var c: Color
	if l < 0.4:
		c = (h[0] as Color).darkened(0.55).lerp(h[0], l / 0.4)
	elif l < 0.7:
		c = (h[0] as Color).lerp(h[1], (l - 0.4) / 0.3)
	else:
		c = (h[1] as Color).lerp(h[2], (l - 0.7) / 0.3)
	return Color(c, a)


func _process(delta: float) -> void:
	_t += delta
	var L: Dictionary = LOOK[variant]
	var k: float = clampf(_t / 0.3, 0.0, 1.0)
	_body.set_shader_parameter("amount", k)
	_halo.modulate.a = float(L["halo_a"]) * k * (0.86 + 0.14 * sin(_t * 2.4))
	_halo.scale = Vector2(0.74, 0.96) * (1.0 + 0.03 * sin(_t * 2.4))
	var tex: Texture2D = _anim.sprite_frames.get_frame_texture(_anim.animation, _anim.frame)
	var e: float = 1.0 - pow(1.0 - clampf(_t / 0.5, 0.0, 1.0), 3.0)
	for i in 2:
		var s: Sprite2D = _ghosts[i]
		var dir: float = -1.0 if i == 0 else 1.0
		s.texture = tex
		s.scale = _anim.scale
		s.flip_h = _anim.flip_h != (i == 1)
		s.offset = _anim.offset
		var stand: float = float(L["stand"])
		var out: float = 46.0 * sin(clampf(_t / 0.55, 0.0, 1.0) * PI)
		var rest: float = 26.0 + 3.0 * sin(_t * 1.8 + i)
		s.position = _anim.position + Vector2(dir * (lerpf(0.0, rest, e) + (out if stand <= 0.0 else 0.0)), 0.0)
		s.modulate.a = stand * e if stand > 0.0 else 0.6 * (1.0 - clampf(_t / 0.55, 0.0, 1.0))
	var copies: Array = _p.get("_talon_mirror_copies")
	for i in copies.size():
		var ic: CanvasItem = copies[i].icon_sprite
		if ic.material == null or not ic.has_meta("v2"):
			var m := ShaderMaterial.new()
			m.shader = load(D + "cam.gdshader")
			m.set_shader_parameter("tint", L["glass"])
			m.set_shader_parameter("phase", i * 0.33)
			ic.material = m
			ic.set_meta("v2", true)
	for sh: Node in _p.get_tree().current_scene.find_children("SpiritHand*", "Node2D", true, false):
		if sh.get("body") != _p or int(sh.get("_cid")) == -1:
			continue
		sh.set("_tex", _hand_tex)
		for mn in ["_mat", "_spin_mat"]:
			var m: ShaderMaterial = sh.get(mn)
			if m != null:
				m.set_shader_parameter("deep", L["hand"][0])
				m.set_shader_parameter("mid", L["hand"][1])
				m.set_shader_parameter("core", L["hand"][2])


func off() -> void:
	_anim.material = null
	queue_free()
