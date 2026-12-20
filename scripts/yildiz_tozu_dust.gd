extends Node2D
## Mavi Küre ortak toz düğümü (sahnede tek, `YildizTozu.dust(tree)`): yıldız izi tozu, ışıltılar, taç yaprakları, toplanan zerreler.

const YT := preload("res://scripts/yildiz_tozu_fx.gd")
const DOT := YT.DOT
const TWINKLE := YT.TWINKLE
const PETAL := YT.PETAL
const MOTE := YT.MOTE

var _p: Array[Dictionary] = []


func _ready() -> void:
	z_index = YT.Z
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_process(not _p.is_empty())


func add(p: Dictionary) -> void:
	var q: Dictionary = {"pos": Vector2.ZERO, "vel": Vector2.ZERO, "age": 0.0, "life": 0.4, "kind": DOT, "big": false,
		"drag": 0.0, "sway": 0.0, "ph": randf() * TAU, "rot": randf() * TAU, "vr": 0.0}
	q.merge(p, true)
	_p.append(q)
	set_process(true)


func _process(delta: float) -> void:
	var keep: Array[Dictionary] = []
	for q in _p:
		q["age"] = float(q["age"]) + delta
		if float(q["age"]) >= float(q["life"]):
			continue
		var v: Vector2 = q["vel"]
		v *= exp(-delta * float(q["drag"]))
		q["vel"] = v
		var pos: Vector2 = q["pos"] + v * delta
		if float(q["sway"]) != 0.0:
			pos.x += sin(float(q["age"]) * 4.0 + float(q["ph"])) * float(q["sway"]) * delta
		q["pos"] = pos
		q["rot"] = float(q["rot"]) + float(q["vr"]) * delta
		keep.append(q)
	_p = keep
	queue_redraw()
	if _p.is_empty():
		set_process(false)


func _draw() -> void:
	draw_set_transform_matrix(get_global_transform().affine_inverse())
	for q in _p:
		var u: float = float(q["age"]) / float(q["life"])
		var a: float = 1.0 if u < 0.65 else 1.0 - (u - 0.65) / 0.35
		var g: Vector2i = YT.grid(q["pos"])
		match int(q["kind"]):
			DOT:
				var cols: Array[Color] = [YT.W, YT.C0, YT.C1, YT.C2]
				YT.cell(self, g.x, g.y, cols[mini(3, int(u * 4.0))], a)
			MOTE:
				var mc: Array[Color] = [YT.C1, YT.C0, YT.W]
				YT.cell(self, g.x, g.y, mc[mini(2, int(u * 3.0))], 1.0)
			TWINKLE:
				YT.twinkle(self, q["pos"], u, bool(q["big"]), a)
			PETAL:
				var c: int = roundi(cos(float(q["rot"])))
				var s: int = roundi(sin(float(q["rot"])))
				YT.cell(self, g.x, g.y, YT.C1 if u < 0.67 else YT.C2, a)
				YT.cell(self, g.x + c, g.y + s, YT.C2, a)
				if bool(q["big"]):
					YT.cell(self, g.x - c, g.y - s, YT.C0, a * 0.9)
