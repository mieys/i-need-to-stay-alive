extends Node2D

const D := "res://tools/proto_20261223/evcil_ari/"
const TX := 0.8075
const SURE := 8.0
const OMUZ := Vector2(-20, -21)
const TOPUK := Vector2(-28, -2)

var oyuncu: Node2D
var govde: AnimatedSprite2D
var tur: String
var ari: Sprite2D
var golge: Node2D
var damla: Sprite2D
var on: Sprite2D
var ar: Sprite2D
var petek: Sprite2D
var ust: AnimatedSprite2D
var mat: ShaderMaterial
var tip := 0
var arka: Sprite2D
var tepe := -22.0
var dip := 16.0


func kur(p: Node2D, b: AnimatedSprite2D, k: String) -> void:
	oyuncu = p
	govde = b
	tur = "B" if k in ["P", "R", "S"] else k
	tip = maxi(0, ["P", "R", "S"].find(k))
	var pk: float = TX / p.global_scale.x
	petek = _spr("petek.png", 16, 16)
	ar = _spr("serit%d_arka.png" % tip, 8, 6)
	on = _spr("serit%d_on.png" % tip, 8, 6)
	for s: Sprite2D in [petek, ar, on]:
		s.scale = Vector2.ONE * pk
		s.visible = false
		p.add_child(s)
	petek.position = Vector2(0, 15.0) * p.global_scale.x ** -1.0
	var gol: Node = p.get_node_or_null("Shadow")
	print("EVCIL golge ", gol, " ", gol.get_index() if gol else -1, " arkada ", (gol as CanvasItem).show_behind_parent if gol else false, " z ", (gol as CanvasItem).z_index if gol else 0)
	petek.show_behind_parent = gol == null or (gol as CanvasItem).show_behind_parent
	p.move_child(petek, gol.get_index() + 1 if gol else 0)
	var tx: Texture2D = b.sprite_frames.get_frame_texture(b.animation, 0)
	var kutu: Rect2i = tx.get_image().get_used_rect()
	tepe = (b.to_global(b.offset + Vector2(0, float(kutu.position.y) - tx.get_height() * 0.5)) - p.global_position).y
	dip = (b.to_global(b.offset + Vector2(0, float(kutu.end.y) - tx.get_height() * 0.5)) - p.global_position).y
	ar.offset = Vector2(0, -4)
	on.offset = Vector2(0, -4)
	ar.show_behind_parent = true
	p.move_child(ar, 1)
	on.z_index = 2
	if tip > 0:
		var pm := CanvasItemMaterial.new()
		pm.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
		on.material = pm
		ar.material = pm
	arka = _spr("ari_sheet.png", 3, 4)
	arka.scale = Vector2.ONE * pk
	arka.offset = Vector2(0, -2)
	arka.show_behind_parent = true
	arka.visible = false
	p.add_child(arka)
	p.move_child(arka, 2)
	ust = AnimatedSprite2D.new()
	ust.sprite_frames = b.sprite_frames
	ust.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mat = ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = FileAccess.get_file_as_string(D + "bal.gdshader")
	ust.material = mat
	p.add_child(ust)
	ust.z_index = 1
	golge = (load("res://scripts/ground_shadow.gd") as GDScript).new()
	golge.set("radius", Vector2(6.0, 2.2))
	add_child(golge)
	golge.scale = Vector2.ONE * TX
	damla = _spr("damla.png", 3, 1)
	damla.scale = Vector2.ONE * TX
	damla.z_index = 3
	add_child(damla)
	ari = _spr("ari_sheet.png", 3, 4)
	ari.scale = Vector2.ONE * TX
	ari.offset = Vector2(0, -2)
	add_child(ari)
	tree_exiting.connect(func() -> void:
		for n: Node in [petek, ar, on, ust, arka]:
			if is_instance_valid(n):
				n.queue_free())


func _spr(ad: String, h: int, v: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = ImageTexture.create_from_image(Image.load_from_file(D + ad))
	s.hframes = h
	s.vframes = v
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return s


static func yol(u: float) -> Vector3:
	var a: float = deg_to_rad(150.0) + u * TAU * 1.55
	var r := 1.0
	var k: float = minf(1.0, u / 0.8)
	if u > 0.8:
		var q: float = (u - 0.8) / 0.2
		r = 1.0 - q * q * (3.0 - 2.0 * q)
	return Vector3(23.0 * r * cos(a), 14.0 - 13.0 * k + 8.5 * r * sin(a), sin(a))


func goster(t: float) -> void:
	var g: Vector2 = oyuncu.global_position
	var bob := Vector2(0, roundf(sin(t * 5.0 + 1.0) * 1.4))
	var yer: Vector2 = TOPUK + bob
	var yon := 2
	var z := 3
	var tut := Vector2(1, 11)
	damla.visible = false
	var bal0 := 0.70
	if tur == "B":
		bal0 = 1.12
		if t > -0.25 and t <= 0.0:
			yer = TOPUK.lerp(Vector2(yol(0.0).x, yol(0.0).y) + Vector2(0, -3), smoothstep(-0.25, 0.0, t)) + bob
		elif t > 0.0 and t < 0.8:
			var u: float = pow(t, 0.9)
			var q: Vector3 = yol(u)
			var q2: Vector3 = yol(u + 0.01)
			yer = Vector2(q.x, q.y - 3.0)
			z = 3 if q.z >= 0.0 else -1
			var v := Vector2(q2.x - q.x, q2.y - q.y)
			yon = (2 if v.x > 0.0 else 1) if absf(v.x) > absf(v.y) else (0 if v.y > 0.0 else 3)
		elif t >= 0.8:
			var son: Vector3 = yol(pow(0.8, 0.9))
			yer = Vector2(son.x, son.y - 3.0).lerp(TOPUK, smoothstep(0.8, 1.5, t)) + Vector2(0, -8.0 * sin(PI * smoothstep(0.8, 1.5, t))) + bob * smoothstep(0.8, 1.5, t)
			yon = 1 if t < 1.35 else 2
			z = 3
		var f: int = int(t * 30.0)
		on.visible = t >= 0.0 and f < 48
		ar.visible = on.visible
		on.frame = clampi(f, 0, 47)
		ar.frame = on.frame
	else:
		var gel: float = smoothstep(-0.3, 0.15, t) * (1.0 - smoothstep(0.75, 1.25, t))
		yer = TOPUK.lerp(OMUZ, gel) + bob
		if t > 0.75 and t < 1.15:
			yon = 1
		if t > -0.2 and t < 0.42:
			damla.visible = true
			damla.frame = 0 if t < 0.05 else 1
			damla.global_position = g + (yer + tut + Vector2(3, 1)).round() * TX
		elif t >= 0.42 and t < 0.70:
			var q: float = (t - 0.42) / 0.28
			damla.visible = true
			damla.frame = 1 if q < 0.2 else 2
			var a: Vector2 = OMUZ + tut + Vector2(3, 1)
			var b := Vector2(-1, tepe / TX + 1.0)
			damla.global_position = g + (a.lerp(b, q) + Vector2(0, -4.0 * 4.0 * q * (1.0 - q))).round() * TX
	ari.global_position = g + yer.round() * TX
	ari.z_index = 3
	ari.visible = z >= 0 or tip == 0
	if tip == 0:
		ari.z_index = z
	arka.visible = not ari.visible
	arka.global_position = ari.global_position
	ari.frame = yon * 3 + [0, 1, 2, 1][posmod(int(t * 24.0), 4)]
	arka.frame = ari.frame
	golge.global_position = g + Vector2(yer.x, 19.0 if yer.y > -30.0 else 19.0) * TX
	petek.visible = tur == "C" and t >= bal0 + 0.42 and t < bal0 + SURE
	petek.frame = clampi(int((t - bal0 - 0.42) * 30.0), 0, 240)
	ust.animation = govde.animation
	ust.frame = govde.frame
	ust.flip_h = govde.flip_h
	ust.offset = govde.offset
	ust.centered = govde.centered
	ust.transform = govde.transform
	var s: float = t - bal0
	ust.visible = s > -0.05 and s < SURE + 0.4
	var birim: float = govde.global_scale.y
	mat.set_shader_parameter("k", birim / TX)
	mat.set_shader_parameter("bas", ust.to_local(g + Vector2(0, tepe)).y)
	mat.set_shader_parameter("boy", (dip - tepe) / birim)
	mat.set_shader_parameter("ortadan", 1.0 if tur == "B" else 0.0)
	mat.set_shader_parameter("akis", s / 0.5 if tur == "B" else s / 0.62 * 1.4)
	mat.set_shader_parameter("guc", 1.0 if tip == 0 else 0.0)
	mat.set_shader_parameter("acik", [1.0, 1.55, 1.7][tip])
	mat.set_shader_parameter("kalan", (smoothstep(0.35, 0.8, s) if tip == 0 else smoothstep(0.0, 0.1, s)) * (1.0 - smoothstep(SURE - 0.35, SURE, s)))
	var c: float = fmod(s - 1.2, 2.0)
	mat.set_shader_parameter("parilti", lerpf(-45.0, 45.0, c / 0.8) if s > 1.2 and c < 0.8 else -999.0)
