extends RefCounted


const HaloTable := preload("res://scripts/melek_halo_table.gd")
const CharAnim := preload("res://scripts/char_anim.gd")

const TEXEL_W := 2.2368375 * EntityScale.SIZE * 0.5
const PROTO_FPS := 15.0
const HEAD_TIME := 7.0 / PROTO_FPS
const WAVE_SPEED := 13.0 * PROTO_FPS
const DISSOLVE_TIME := 7.0 / PROTO_FPS
const BRIGHT_TIME := 2.0 / PROTO_FPS
const LIFT := 5.0
const SAMPLE_STEP := 3.0
const STRIP_HALF := 7.5
const RING_RX := 9.5

const CAST_PREFIX := "bond_"
const CAST_TIME := 0.8
const CAST_SEND := 0.12
const CAST_FLIGHT := 0.3
const CAST_RISE := 0.44
const CAST_LAND := 0.7
const CAST_BREAK_TIME := 0.12
const CAST_SWING := Vector2(5.0, -1.0)
const CAST_HAND := {
	"down": [Vector2(13.5, 23.5), Vector2(11.5, 20.5), Vector2(12.5, 10.5)],
	"left": [Vector2(13.5, 21.5), Vector2(11.5, 21.5), Vector2(13.5, 10.5)],
	"right": [Vector2(13.5, 21.5), Vector2(11.5, 21.5), Vector2(13.5, 10.5)],
	"up": [Vector2(14.5, 10.5), Vector2(12.5, 10.5), Vector2(12.5, 7.5)],
}

const LIFE := [Color8(22, 64, 30), Color8(46, 142, 60), Color8(96, 208, 98), Color8(178, 248, 160), Color8(242, 255, 230)]
const MANA := [Color8(18, 34, 88), Color8(40, 88, 186), Color8(86, 148, 242), Color8(166, 208, 255), Color8(238, 248, 255)]
const HOLY := [Color8(92, 58, 18), Color8(186, 130, 36), Color8(240, 194, 72), Color8(255, 230, 140), Color8(255, 252, 222)]
const CREAM := Color8(255, 250, 228)


static func palette(kind: String) -> Array:
	return MANA if kind == "shield" else LIFE


static func hot_palette(kind: String) -> Array:
	return [MANA[0], MANA[1], MANA[3], MANA[4], CREAM] if kind == "shield" else [LIFE[0], LIFE[1], HOLY[2], HOLY[3], CREAM]


static func head_s(t: float, total: float, head_time: float = HEAD_TIME) -> float:
	if t >= head_time:
		return total + 1.0
	var u: float = clampf(t / head_time, 0.0, 1.0)
	return total * (1.0 - (1.0 - u) * (1.0 - u))


static func bezier_length(p1: Vector2) -> float:
	var ctrl: Vector2 = p1 * 0.5 + Vector2(0.0, -2.0 * LIFT)
	var acc: float = 0.0
	var prev := Vector2.ZERO
	for i in range(1, 25):
		var u: float = i / 24.0
		var b: Vector2 = 2.0 * (1.0 - u) * u * ctrl + u * u * p1
		acc += b.distance_to(prev)
		prev = b
	return acc


static func dissolve_keep(s: float, total: float, dis: float) -> float:
	if dis <= 0.0:
		return 1.0
	var u: float = s / maxf(total, 1.0)
	var pat: float = 0.55 * sin(u * 23.0 + 1.7) + 0.45 * sin(u * 9.0 + 1.7 * 2.3)
	var mid: float = 1.0 - absf(u - 0.5) * 2.0
	var thr: float = 1.0 - 2.2 * dis - 0.6 * mid * dis
	return pow(clampf((thr - pat) / 0.5, 0.0, 1.0), 0.7)


static func ribbon_samples(p1: Vector2, t: float, packets: Array, head: float, dis: float) -> Dictionary:
	var n: int = maxi(8, int(p1.length() / SAMPLE_STEP) + 2)
	var ctrl: Vector2 = p1 * 0.5 + Vector2(0.0, -2.0 * LIFT)
	var c2: Vector2 = 2.0 * ctrl
	var d2: Vector2 = 2.0 * (p1 - 2.0 * ctrl)
	var base := PackedVector2Array()
	var nrm := PackedVector2Array()
	var sv := PackedFloat32Array()
	base.resize(n + 1)
	nrm.resize(n + 1)
	sv.resize(n + 1)
	var s_acc: float = 0.0
	var prev := Vector2.ZERO
	for i in range(n + 1):
		var u: float = float(i) / n
		var b: Vector2 = (c2 * (1.0 - u) + p1 * u) * u
		var tan: Vector2 = c2 + d2 * u
		if i > 0:
			s_acc += b.distance_to(prev)
		prev = b
		base[i] = b
		var tl: float = tan.length()
		nrm[i] = Vector2(tan.y, -tan.x) / tl if tl > 1e-6 else Vector2.UP
		sv[i] = s_acc
	var total: float = s_acc
	var disp := PackedFloat32Array()
	var hw := PackedFloat32Array()
	var hot := PackedByteArray()
	disp.resize(n + 1)
	hw.resize(n + 1)
	hot.resize(n + 1)
	var np: int = packets.size()
	var ph: float = 0.9 * t
	for i in range(n + 1):
		var s: float = sv[i]
		var edge: float = minf(s, total - s)
		var taper: float = 1.0 if edge >= 10.0 else pow(clampf(edge / 10.0, 0.0, 1.0), 0.6)
		var g: float = 0.0
		var osc: float = 0.0
		for k in range(np):
			var pk: Vector2 = packets[k]
			var q: float = s - pk.x
			if q > -30.0 and q < 30.0:
				var qa: float = q * 0.1
				var qb: float = q / 9.0
				g = maxf(g, pk.y * exp(-qa * qa))
				osc += pk.y * exp(-qb * qb) * sin(TAU * q / 19.0)
		disp[i] = (sin(TAU * (s / 30.0 - ph)) + 3.0 * osc) * taper
		var w: float = (0.9 + 0.9 * g) * (0.55 + 0.45 * taper)
		if dis > 0.0:
			w *= dissolve_keep(s, total, dis)
		if s > head:
			w = 0.0
		elif head < total:
			w *= clampf((head - s) / 6.0 + 0.35, 0.0, 1.0)
		hw[i] = w
		hot[i] = 1 if g > 0.35 else 0
	return {"base": base, "nrm": nrm, "s": sv, "disp": disp, "hw": hw, "hot": hot, "total": total}


static func halo_point(caster: Node2D, toward: Vector2) -> Array:
	var s: AnimatedSprite2D = null
	if caster != null and is_instance_valid(caster):
		s = caster.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if s == null or s.sprite_frames == null or not s.sprite_frames.has_animation(s.animation):
		var p: Vector2 = caster.global_position if caster != null and is_instance_valid(caster) else Vector2.ZERO
		return [p + Vector2(0.0, -32.0), p, TEXEL_W]
	var tex: Texture2D = s.sprite_frames.get_frame_texture(s.animation, s.frame)
	var size := Vector2(48.0, 48.0)
	var px := Vector2(24.0, 4.5)
	if tex is AtlasTexture:
		var at := tex as AtlasTexture
		size = at.region.size
		var sheet: String = at.atlas.resource_path.get_file().get_basename() if at.atlas != null else ""
		var by_sheet: Dictionary = HaloTable.POINTS.get(sheet, {})
		var pts: Variant = by_sheet.get(Vector2i(at.region.position), null)
		if pts != null:
			var left: Vector2 = pts[0]
			var right: Vector2 = pts[1]
			if s.flip_h:
				left = Vector2(size.x - left.x, left.y)
				right = Vector2(size.x - right.x, right.y)
			var a: Vector2 = s.to_global(s.offset + left - size * 0.5)
			var b: Vector2 = s.to_global(s.offset + right - size * 0.5)
			px = left if absf(toward.x - a.x) < absf(toward.x - b.x) else right
	return [s.to_global(s.offset + px - size * 0.5), s.to_global(s.offset - size * 0.5), absf(s.global_scale.x)]


static func is_cast_anim(anim_name: String) -> bool:
	return anim_name.begins_with(CAST_PREFIX)


static func cast_code(face: String, right: bool) -> int:
	return 1 + maxi(CharAnim.DIRECTIONS.find(face), 0) * 2 + (1 if right else 0)


static func is_cast_code(code: int) -> bool:
	return code >= 1 and code <= CharAnim.DIRECTIONS.size() * 2


static func cast_face(code: int) -> String:
	return CharAnim.DIRECTIONS[(code - 1) / 2]


static func cast_side(code: int) -> float:
	return 1.0 if (code - 1) % 2 == 1 else -1.0


static func cast_plan(dirs: PackedVector2Array) -> Dictionary:
	var sum := Vector2.ZERO
	var left: bool = false
	var right: bool = false
	for d: Vector2 in dirs:
		sum += d
		left = left or d.x < 0.0
		right = right or d.x >= 0.0
	var face: String = CharAnim.facing_of(sum)
	if left and right:
		face = "up" if sum.y < 0.0 else "down"
	var codes := PackedInt32Array()
	for d: Vector2 in dirs:
		codes.append(cast_code(face, d.x >= 0.0 if face == "up" or face == "down" else face == "right"))
	return {"face": face, "codes": codes}


static func cast_hand(caster: Node2D, code: int, col: int, extra: Vector2 = Vector2.ZERO) -> Vector2:
	var art: Vector2 = CAST_HAND[cast_face(code)][col] + Vector2(-extra.x, extra.y)
	if cast_side(code) > 0.0:
		art.x = 48.0 - art.x
	var s: AnimatedSprite2D = caster.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if s == null:
		return caster.global_position + (art - Vector2(24.0, 24.0)) * TEXEL_W
	return s.to_global(s.offset + art - Vector2(24.0, 24.0))


static func cast_root(caster: Node2D, code: int, t: float, rise_t: float, land_t: float, halo: Vector2) -> Vector2:
	if caster == null or not is_instance_valid(caster):
		return halo
	if t < rise_t:
		return cast_hand(caster, code, 0 if t < CAST_SEND else 1)
	var u: float = smoothstep(0.0, 1.0, clampf((t - rise_t) / maxf(land_t - rise_t, 0.001), 0.0, 1.0))
	var a: Vector2 = cast_hand(caster, code, 1)
	var b: Vector2 = cast_hand(caster, code, 2, CAST_SWING)
	return a.lerp(b, u).lerp(b.lerp(halo, u), u)


static func glyph_frame(kind: String, k: int) -> int:
	match kind:
		"plus_big":
			return 0 if k < 5 else 2
		"plus":
			return 1 if k < 5 else 2
		"crystal":
			return 3 if k < 5 else 4
		"star":
			return 5 + clampi(k, 0, 3)
	return 2
