extends Sprite2D

const GLOW_ENABLED := true
const MIN_TIER := 2
const TIER_COLORS: Array[Color] = [
	Color8(120, 232, 90),
	Color8(80, 160, 255),
	Color8(186, 124, 255),
	Color8(255, 84, 72),
]
const OUTLINE_PX := 1.2
const GLOW_INTENSITY := 0.55
const PAD_WORLD_PX := 9.0

const GLOW_SHADER := """
shader_type canvas_item;
uniform vec4 glow_color : source_color = vec4(1.0);
uniform float strength = 1.0;
uniform float phase = 0.0;
uniform float thick = 1.2;
const vec2 DIRS[8] = vec2[8](vec2(1.0, 0.0), vec2(0.7071, 0.7071), vec2(0.0, 1.0), vec2(-0.7071, 0.7071),
		vec2(-1.0, 0.0), vec2(-0.7071, -0.7071), vec2(0.0, -1.0), vec2(0.7071, -0.7071));

float cov(sampler2D tex, vec2 uv, float lod) {
	vec2 inside = step(vec2(0.0), uv) * step(uv, vec2(1.0));
	return inside.x * inside.y * textureLod(tex, uv, lod).a;
}

// Ekranda r piksel çevrede (8 yön) silüet var mı: 0..1
float ring(sampler2D tex, vec2 uv, vec2 ux, vec2 uy, float lod, float r) {
	float m = 0.0;
	for (int i = 0; i < 8; i++) {
		vec2 o = DIRS[i] * r;
		m = max(m, smoothstep(0.3, 0.7, cov(tex, uv + ux * o.x + uy * o.y, lod)));
	}
	return m;
}

void fragment() {
	// ux/uy: ekranda +1 piksel sağa/aşağı giderken doku koordinatındaki değişim (döndürme/aynalama dahil)
	vec2 ux = dFdx(UV);
	vec2 uy = dFdy(UV);
	vec2 tsz = vec2(textureSize(TEXTURE, 0));
	float texels = max(length(ux * tsz), length(uy * tsz));
	float lod = max(0.0, log2(max(texels, 0.0001)) - 0.25);
	float raw = cov(TEXTURE, UV, lod);
	if (raw >= 0.97) { discard; } // tam içeri: ikonla kaplı, 17+ komşu örneklemesine gerek yok
	float own = smoothstep(0.3, 0.7, raw);
	// iç halka: silüetin kendisi (kenar pikselleri ikonun altında boşluk bırakmasın) + OUTLINE_PX çevresi; tam içerisi ikonla kaplı
	float a1 = max(own, max(ring(TEXTURE, UV, ux, uy, lod, thick * 0.5), ring(TEXTURE, UV, ux, uy, lod, thick)));
	a1 *= 1.0 - smoothstep(0.75, 0.97, raw);
	if (a1 <= 0.002) { discard; }
	// Madde 711 (2026-11-15, göz yorgunluğu): sürekli nefes (0,82-1,0, 2,3 rad/sn) kaldırıldı - kontur karakterle sürekli dolaşıyor,
	// sabit dursun. Değer eski nabzın ortalaması.
	float pulse = 0.91;
	COLOR = vec4(glow_color.rgb, clamp(a1 * pulse * strength, 0.0, 1.0));
}
"""

static var _shader: Shader = null
static var _cache: Dictionary = {}

var tier: int = MIN_TIER
var _icon: Node2D = null
var _src_tex: Texture2D = null


static func attach(icon: Node2D, new_tier: int) -> Node:
	if icon == null:
		return null
	var existing: Node = icon.get_node_or_null("EnchantGlow")
	if not GLOW_ENABLED or new_tier < MIN_TIER:
		if existing:
			existing.queue_free()
		return null
	if existing:
		existing.set("tier", clampi(new_tier, MIN_TIER, 5))
		existing.call("_apply_tier")
		return existing
	var g: Sprite2D = (load("res://scripts/enchant_weapon_glow.gd") as GDScript).new()
	g.name = "EnchantGlow"
	g.tier = clampi(new_tier, MIN_TIER, 5)
	icon.add_child(g)
	return g


func _ready() -> void:
	_icon = get_parent() as Node2D
	show_behind_parent = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if _shader == null:
		_shader = Shader.new()
		_shader.code = GLOW_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("phase", randf() * 10.0)
	material = mat
	_apply_tier()
	_rebuild()


func _apply_tier() -> void:
	var mat := material as ShaderMaterial
	if mat == null:
		return
	mat.set_shader_parameter("glow_color", TIER_COLORS[clampi(tier, MIN_TIER, 5) - MIN_TIER])
	mat.set_shader_parameter("strength", GLOW_INTENSITY)
	mat.set_shader_parameter("thick", OUTLINE_PX)


func _rebuild() -> void:
	var tex: Texture2D = _icon_texture()
	if tex == null:
		texture = null
		_src_tex = null
		return
	_src_tex = tex
	var gs: Vector2 = _icon.get_global_transform().get_scale().abs()
	var px: int = int(ceilf(PAD_WORLD_PX / maxf(gs.x, 0.02))) + 1
	var py: int = int(ceilf(PAD_WORLD_PX / maxf(gs.y, 0.02))) + 1
	var key: String = "%s|%d|%d" % [_src_tex.get_rid(), px, py]
	if not _cache.has(key):
		_cache[key] = _build_coverage(_src_tex, px, py)
	texture = _cache[key]
	scale = Vector2.ONE
	centered = bool(_icon.get("centered"))
	var icon_offset: Vector2 = _icon.get("offset") as Vector2
	offset = icon_offset if centered else icon_offset - Vector2(px, py)


static func _build_coverage(src: Texture2D, px: int, py: int) -> ImageTexture:
	var img: Image = src.get_image()
	if img == null:
		return null
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var out := Image.create(img.get_width() + px * 2, img.get_height() + py * 2, false, Image.FORMAT_RGBA8)
	out.blit_rect(img, Rect2i(0, 0, img.get_width(), img.get_height()), Vector2i(px, py))
	out.generate_mipmaps()
	return ImageTexture.create_from_image(out)


func _process(_delta: float) -> void:
	if _icon == null:
		return
	if _icon_texture() != _src_tex:
		_rebuild()
	flip_h = bool(_icon.get("flip_h"))
	flip_v = bool(_icon.get("flip_v"))


func _icon_texture() -> Texture2D:
	if _icon is Sprite2D:
		return (_icon as Sprite2D).texture
	if _icon is AnimatedSprite2D:
		var a := _icon as AnimatedSprite2D
		if a.sprite_frames and a.sprite_frames.has_animation(a.animation):
			return a.sprite_frames.get_frame_texture(a.animation, a.frame)
	return null


static func tier_for(ench: Dictionary) -> int:
	if ench.is_empty() or str(ench.get("id", "")).is_empty():
		return 0
	if ench.has("groups"):
		return [1, 3, 4, 5][clampi((ench["groups"] as Array).size(), 0, 3)]
	if bool(ench.get("final", false)):
		return 5
	return mini(4, 1 + (ench.get("ups", []) as Array).size())
