extends Node2D


const BuyucuFxScript := preload("res://scripts/buyucu_fx.gd")
const Cast := preload("res://scripts/buyucu_cast.gd")
const PREFIXES := {"lanet": Cast.CURSE_PREFIX, "hortum": Cast.WIND_PREFIX, "buz": Cast.NOVA_PREFIX}
const CLIP_GRACE := 0.2
const FADE := 0.08
const BURST_FPS := 20.0
const PALM_FPS := 18.0
const WIND_OFFSET := Vector2(0.0, -17.5)
const PALM_OFFSET := Vector2(-14.0, 0.0)

@export_enum("lanet", "hortum", "buz") var kind: String = "lanet"

var face: String = "down"
var aim: float = 0.0
var count: int = 3
var size: float = 1.0

var _hands: Node2D = null
var _t: float = 0.0
var _parts: Array[Sprite2D] = []
var _released: bool = false
var _broken: bool = false


func _ready() -> void:
	var p: Node = get_parent()
	_hands = Node2D.new()
	_hands.name = "Hands"
	if kind == "buz" and face == "up":
		show_behind_parent = true
	else:
		_hands.z_index = 2
	var anim: Node2D = p.get("anim") as Node2D if p != null else null
	if anim != null:
		_hands.position = anim.position
		_hands.scale = BuyucuFxScript._base_scale(p, anim)
	add_child(_hands)
	match kind:
		"lanet":
			_part("lanet_el")
			_part("lanet_eye").frame = posmod(int(round(aim / (TAU / 16.0))), 16)
		"hortum":
			for side in 2:
				var s: Sprite2D = _part("hortum_el")
				s.offset = WIND_OFFSET
				s.flip_h = side == 1
				s.scale = Vector2.ONE * size
		"buz":
			_part("buz_el")
	_update(0.0)


func _part(sheet: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.texture = BuyucuFxScript.tex(sheet)
	s.hframes = int(BuyucuFxScript.SHEETS[sheet])
	_hands.add_child(s)
	_parts.append(s)
	return s


func _process(delta: float) -> void:
	_t += delta
	_update(delta)


func _update(delta: float) -> void:
	var p: Node = get_parent()
	var anim: AnimatedSprite2D = p.get("anim") as AnimatedSprite2D if p != null else null
	if anim == null or p.get("is_dead") == true or p.get("is_downed") == true:
		queue_free()
		return
	var prefix: String = PREFIXES[kind]
	var clip: String = String(anim.animation)
	var frame: int = anim.frame
	if not clip.begins_with(prefix):
		_broken = _broken or _t > CLIP_GRACE
		clip = prefix + face
		frame = 0
	if _broken and not _released:
		_hands.modulate.a = move_toward(_hands.modulate.a, 0.0, delta / FADE)
		if _hands.modulate.a <= 0.0:
			queue_free()
		return
	var base: Vector2 = anim.offset - Vector2(Cast.FRAME, Cast.FRAME) * 0.5
	match kind:
		"lanet":
			_update_curse(base + Cast.curse_hand(clip, frame))
		"hortum":
			_update_wind(base, clip, frame)
		"buz":
			_update_nova(base, clip, frame)


func _update_curse(at: Vector2) -> void:
	if _t >= Cast.CURSE_RELEASE:
		queue_free()
		return
	var open: bool = _t >= Cast.CURSE_EYE_AT
	_parts[0].visible = not open
	_parts[1].visible = open
	_parts[0].frame = mini(int(_t / Cast.CURSE_EYE_AT * float(_parts[0].hframes)), _parts[0].hframes - 1)
	for s in _parts:
		s.position = at


func _update_wind(base: Vector2, clip: String, frame: int) -> void:
	if _t >= Cast.WIND_LAST:
		queue_free()
		return
	for side in 2:
		var s: Sprite2D = _parts[side]
		var g: float = Cast.wind_growth(side, _t, count)
		s.visible = g >= 0.0
		if g >= 0.0:
			s.frame = mini(int(g * float(s.hframes)), s.hframes - 1)
		s.position = base + Cast.wind_palm(clip, frame, side)


func _update_nova(base: Vector2, clip: String, frame: int) -> void:
	var orb: Sprite2D = _parts[0]
	if _released:
		if _hands.get_child_count() <= 1:
			queue_free()
		return
	orb.position = base + Cast.nova_orb(clip, frame)
	orb.frame = mini(int(_t / Cast.NOVA_FOCUS * float(orb.hframes)), orb.hframes - 1)
	if _t < Cast.NOVA_FOCUS:
		return
	_released = true
	orb.visible = false
	_burst("buz_salma", orb.position, Vector2.ZERO, false, BURST_FPS)
	for side in 2:
		_burst("buz_avuc", base + Cast.nova_palm(clip, frame, side), PALM_OFFSET if side == 0 else -PALM_OFFSET, side == 1, PALM_FPS)


func _burst(sheet: String, at: Vector2, off: Vector2, flip: bool, fps: float) -> void:
	var s := BuyucuFxScript.Sheet.new()
	s.centered = true
	s.position = at
	s.offset = off
	s.flip_h = flip
	_hands.add_child(s)
	s.setup([[sheet, false]], fps)
