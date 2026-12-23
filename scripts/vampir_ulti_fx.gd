extends Node2D

const VampirMath := preload("res://scripts/vampir_math.gd")
const PhysicsInterp := preload("res://scripts/physics_interp.gd")
const BITE_FRAMES: SpriteFrames = preload("res://assets/fx/enchant/kb_kan_frames.tres")
const WINGS: Texture2D = preload("res://assets/fx/vampir_ulti/kanat.png")
const BATS: Array[Texture2D] = [
	preload("res://assets/characters/vampir/mini_bat_1.png"),
	preload("res://assets/characters/vampir/mini_bat_2.png"),
	preload("res://assets/characters/vampir/mini_bat_3.png"),
]

const PX := VampirMath.BAT_PX
const WING_CELL := Vector2(96, 112)
const WING_FRAMES := 4
const WING_FRAME_TIME := 0.06
const WING_LIFE := 0.75
const DECO_COUNT := 14
const MOTE_COUNT := 16
const BITE_TIME := 0.075
const BITE_BIG_TIME := 0.1
const GRAVITY := 230.0

var kind: String = "r_bite"
var points: PackedVector2Array = PackedVector2Array()
var targets: Array = []
var face: String = ""
var sink: Node2D = null
var follow: Node2D = null

var _t: float = 0.0
var _life: float = 0.5
var _wing_at: float = 0.0
var _bits: Array = []
var _motes: Array = []
var _deco: Array = []
var _bite: Sprite2D = null
var _bite_time: float = BITE_TIME
var _back: Node2D = null
var _seed: float = 0.0


func _ready() -> void:
	top_level = true
	z_as_relative = false
	z_index = 12
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_seed = randf() * TAU
	match kind:
		"r_open":
			_wing_at = VampirMath.ULT_OPEN_AT
			_life = _wing_at + 1.2
			_make_wings_layer()
			for i in range(MOTE_COUNT):
				var a: float = randf() * TAU
				_motes.append([Vector2(cos(a) * 46.0, sin(a) * 30.0), randf() * _wing_at * 0.6])
			for i in range(DECO_COUNT):
				_deco.append({"a": TAU * float(i) / DECO_COUNT + randf() * 0.2, "h": randf() * 6.0, "v": randf_range(60.0, 105.0), "life": randf_range(0.75, 1.15), "s": 1.0 if i % 2 == 0 else -1.0, "off": i})
		"r_final":
			_life = WING_LIFE
			_make_wings_layer()
		"r_birth":
			_life = VampirMath.BIRTH_TIME
		"r_bite", "r_bite_big":
			var big: bool = kind == "r_bite_big"
			_life = 0.45
			_bite_time = BITE_BIG_TIME if big else BITE_TIME
			_bite = Sprite2D.new()
			_bite.scale = Vector2(PX, PX)
			_bite.rotation = PI * 0.5 * float(randi() % 4)
			_bite.texture = BITE_FRAMES.get_frame_texture(BITE_FRAMES.get_animation_names()[0], 0)
			add_child(_bite)
			for i in range(9 if big else 6):
				var a: float = randf() * TAU
				_bits.append([Vector2(cos(a), sin(a) * 0.7) * randf_range(30.0, 85.0) + Vector2(0, -35), randf_range(0.28, 0.45), 1 + randi() % 3, 1 + randi() % 2])
	_follow_owner()
	queue_redraw()


func _make_wings_layer() -> void:
	_back = Node2D.new()
	_back.z_as_relative = false
	_back.z_index = 4
	_back.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_back.draw.connect(_draw_back)
	add_child(_back)


func _follow_owner() -> void:
	if follow != null and is_instance_valid(follow) and (kind == "r_open" or kind == "r_final"):
		global_position = PhysicsInterp.visual_position(follow) + VampirMath.CHEST


func _process(delta: float) -> void:
	_t += delta
	if _t >= _life:
		queue_free()
		return
	_follow_owner()
	if _bite != null:
		_bite.visible = _t < _bite_time
		if kind == "r_bite_big" and _t > _bite_time * 0.5:
			_bite.texture = BITE_FRAMES.get_frame_texture(BITE_FRAMES.get_animation_names()[0], 1)
	if _back != null:
		_back.queue_redraw()
	queue_redraw()


func _px(layer: Node2D, at: Vector2, size: int, c: Color) -> void:
	var half: float = floorf(float(size) * 0.5)
	layer.draw_rect(Rect2(((at / PX).round() - Vector2(half, half)) * PX, Vector2(size, size) * PX), c)


func _deco_pos(d: Dictionary, t: float) -> Vector2:
	var a: float = float(d["a"]) + float(d["s"]) * 4.6 * t
	var r: float = 16.0 + float(d["v"]) * t
	return Vector2(cos(a) * r, sin(a) * r * 0.55 - float(d["h"]) - 34.0 * t)


func _draw_deco(layer: Node2D, back: bool) -> void:
	var t: float = _t - _wing_at
	if t < 0.0:
		return
	for d in _deco:
		if t >= float(d["life"]) or (sin(float(d["a"]) + float(d["s"]) * 4.6 * t) < 0.0) != back:
			continue
		for k in range(14, 1, -1):
			var tt: float = t - 0.009 * float(k)
			if tt > 0.0:
				_px(layer, _deco_pos(d, tt), 1 if k > 7 else 2, VampirMath.BLOOD_RAMP[4 if k > 9 else (3 if k > 5 else 2)])
		var tex: Texture2D = BATS[[0, 1, 2, 1][(int(_t * 14.0) + int(d["off"])) % 4]]
		var size: Vector2 = tex.get_size() * PX
		var alpha: float = clampf((float(d["life"]) - t) / 0.2, 0.0, 1.0)
		layer.draw_texture_rect(tex, Rect2((_deco_pos(d, t) / PX).round() * PX - size * 0.5, size), false, Color(1, 1, 1, alpha))


func _draw_back() -> void:
	var t: float = _t - _wing_at
	if t >= 0.0 and t < WING_LIFE:
		var cell := Rect2(Vector2(float(mini(int(t / WING_FRAME_TIME), WING_FRAMES - 1)) * WING_CELL.x, 0.0), WING_CELL)
		var size: Vector2 = WING_CELL * PX
		var alpha: float = 1.0 if t < 0.45 else (0.66 if t < 0.6 else 0.33)
		_back.draw_texture_rect_region(WINGS, Rect2(Vector2(0, -6) - size * 0.5, size), cell, Color(1, 1, 1, alpha))
	_draw_deco(_back, true)


func _draw() -> void:
	match kind:
		"r_open":
			for m in _motes:
				var k: float = clampf((_t - float(m[1])) / maxf(_wing_at - float(m[1]), 0.01), 0.0, 1.0)
				if k > 0.0 and k < 1.0:
					_px(self, (m[0] as Vector2).lerp(Vector2.ZERO, k * k), 2, VampirMath.BLOOD_RAMP[1])
			_draw_deco(self, false)
		"r_birth":
			var k: float = clampf(_t / _life, 0.0, 1.0)
			var c: Vector2 = VampirMath.BIRTH_RISE * k
			for j in range(9):
				var a: float = _seed + TAU * float(j) / 9.0 + k * 3.0
				_px(self, c + Vector2(cos(a), sin(a) * 0.6) * 15.0 * (1.0 - k), 2, VampirMath.BLOOD_RAMP[1 + j % 3])
			var r: int = int(round(lerpf(2.0, 7.0, k)))
			_px(self, c, r + 1, VampirMath.BLOOD_RAMP[4])
			_px(self, c, r, VampirMath.BLOOD_RAMP[2])
			_px(self, c - Vector2(1, 1), maxi(1, r / 3), VampirMath.BLOOD_RAMP[0])
		"r_bite", "r_bite_big":
			for b in _bits:
				if _t < float(b[1]):
					_px(self, (b[0] as Vector2) * _t + Vector2(0, 0.5 * GRAVITY * _t * _t), int(b[3]), VampirMath.BLOOD_RAMP[int(b[2])])
