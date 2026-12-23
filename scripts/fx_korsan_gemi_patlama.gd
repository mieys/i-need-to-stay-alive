extends Node2D


const BLAST := preload("res://assets/fx/korsan/gemi_patlama_sheet.png")
const PIECES := preload("res://assets/fx/korsan/gemi_parca.png")
const SOUND: AudioStream = preload("res://assets/audio/fire_staff_explosion.mp3")
const CameraShakeScript: GDScript = preload("res://scripts/camera_shake.gd")

const CELL := 98.0
const CELL_RADIUS := 52.0
const FRAMES := 6
const FPS := 12.0
const BLOB_RATIO := 0.35
const RINGS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(36, 6), Vector2i(66, 10), Vector2i(80, 9)]
const EDGE := 1.03
const WAVE_SPEED := 850.0
const PIECE_GRID := Vector2i(6, 4)
const PIECE_TEXEL := 0.903
const PIECE_LIFE := 0.95
const PIECE_CENTER := Vector2(85.0, 78.0)

var blast_radius: float = 240.0

var _t: float = 0.0
var _blobs: Array = []
var _bits: Array = []


func setup(radius: float, _color: Color = Color.WHITE) -> void:
	blast_radius = clampf(radius, 60.0, 420.0)
	_build()


func _ready() -> void:
	CameraShakeScript.mark_fx_origin(self)
	z_index = 12
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _blobs.is_empty():
		_build()
	var sound := AudioStreamPlayer2D.new()
	sound.stream = SOUND
	sound.pitch_scale = randf_range(0.68, 0.74)
	sound.volume_db = 3.0
	sound.max_distance = 1800.0
	add_child(sound)
	sound.play()
	_shake.call_deferred()


func _shake() -> void:
	CameraShakeScript.add_at_fx(self, global_position, 0.6, 1300.0)


func _build() -> void:
	_blobs.clear()
	_bits.clear()
	for ring: Vector2i in RINGS:
		var spin: float = randf() * TAU
		for i in range(ring.y):
			var size: float = 1.15 if ring.x == 0 else randf_range(0.62, 1.05)
			var d: float = blast_radius * float(ring.x) / 100.0 * randf_range(0.82, 1.08)
			d = minf(d, blast_radius * (EDGE - BLOB_RATIO * size))
			var ang: float = spin + TAU * (float(i) + randf_range(-0.3, 0.3)) / float(ring.y)
			_blobs.append({
				"p": Vector2.from_angle(ang) * d,
				"d": d / WAVE_SPEED + (randf_range(0.0, 0.14) if ring.x > 0 else 0.0),
				"r": PI * 0.5 * float(randi() % 4),
				"s": blast_radius * BLOB_RATIO / CELL_RADIUS * size,
				"f": -1.0 if randi() % 2 == 0 else 1.0,
			})
	var cell := Vector2(PIECES.get_size()) / Vector2(PIECE_GRID)
	for x in range(PIECE_GRID.x):
		for y in range(PIECE_GRID.y):
			var c: Vector2 = Vector2((float(x) + 0.5) * cell.x, (float(y) + 0.5) * cell.y)
			var out: Vector2 = c - PIECE_CENTER
			_bits.append({
				"rect": Rect2(c - cell * 0.5, cell),
				"p": out * PIECE_TEXEL,
				"v": Vector2.from_angle(out.angle() + randf_range(-0.35, 0.35)) * randf_range(0.35, 0.8) * blast_radius,
				"h": randf_range(24.0, 60.0),
				"w": randf_range(-7.0, 7.0),
			})


func _process(delta: float) -> void:
	_t += delta
	if _t > 2.4:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	for b: Dictionary in _blobs:
		var f: int = int((_t - float(b["d"])) * FPS)
		if _t < float(b["d"]) or f >= FRAMES:
			continue
		draw_set_transform(b["p"], float(b["r"]), Vector2(float(b["f"]), 1.0) * float(b["s"]))
		draw_texture_rect_region(BLAST, Rect2(-CELL * 0.5, -CELL * 0.5, CELL, CELL), Rect2(CELL * float(f), 0.0, CELL, CELL))
	var u: float = _t / PIECE_LIFE
	if u < 1.0:
		var ease_u: float = 1.0 - (1.0 - u) * (1.0 - u)
		var a: float = snappedf(clampf((1.0 - u) * 2.5, 0.0, 1.0), 0.2)
		for b: Dictionary in _bits:
			var r: Rect2 = b["rect"]
			var p: Vector2 = Vector2(b["p"]) + Vector2(b["v"]) * ease_u + Vector2(0.0, -float(b["h"]) * 4.0 * u * (1.0 - u))
			draw_set_transform(p, snappedf(float(b["w"]) * u, PI / 8.0), Vector2.ONE * PIECE_TEXEL)
			draw_texture_rect_region(PIECES, Rect2(-r.size * 0.5, r.size), r, Color(1.0, 1.0, 1.0, a))
	draw_set_transform(Vector2.ZERO)
