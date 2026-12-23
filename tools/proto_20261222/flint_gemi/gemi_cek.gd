extends SceneTree


const K := 0.903
const FW := 160
const FH := 112
const HULL := Vector2(85.0, 82.0)
const FRONT_X: Array[float] = [74.0, 106.0]
const BACK_X: Array[float] = [70.0, 106.0]
const DT := 1.0 / 30.0
const SPEED := 112.0
const RELOAD := 1.15
const BLAST := 50.0

var _dir: String = OS.get_environment("GE_DIR")
var _v: String = OS.get_environment("GE_VAR")
var _tex: Dictionary = {}
var _scene: Node2D
var _ship: Node2D
var _layers: Dictionary = {}
var _cannons: Array = []
var _balls: Array = []
var _wakes: Array = []
var _t: float = 0.0
var _load: float = 0.7
var _wake: float = 0.0
var _face: float = 1.0
var _kills: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _t2d(nm: String) -> Texture2D:
	var f: String = nm + ("_h" if _v == "C" else "")
	if not _tex.has(f):
		_tex[f] = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://tools/proto_20261222/flint_gemi/parca/%s.png" % f)))
	return _tex[f]


func _spr(parent: Node, nm: String, frames: int, z: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _t2d(nm)
	s.hframes = frames
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.z_index = z
	parent.add_child(s)
	return s


func _build(at: Vector2) -> void:
	_ship = Node2D.new()
	_ship.z_index = 5
	_ship.scale = Vector2(K, K)
	_scene.add_child(_ship)
	_ship.global_position = at
	var mid := Vector2(FW, FH) * 0.5 - HULL
	for d: Array in [["su", 0], ["govde", 1], ["on", 4]]:
		var s: Sprite2D = _spr(_ship, d[0], 12, d[1])
		s.position = mid
		_layers[d[0]] = s
	var su: Sprite2D = _layers["su"]
	if _v == "A":
		su.modulate = Color(0.12, 0.1, 0.16, 0.42)
	else:
		var su2: Sprite2D = _spr(_ship, "su", 12, 0)
		su2.position = mid + Vector2(0.0, 2.0)
		_layers["su2"] = su2
		var su3: Sprite2D = _spr(_ship, "su", 12, 0)
		su3.position = mid + Vector2(-1.0, -1.0)
		su3.scale = Vector2(1.06, 1.12)
		_layers["su3"] = su3
	for i in 2:
		var u: Sprite2D = _spr(_ship, "top_yukari", 12, 2)
		u.position = Vector2(BACK_X[i], 62.0) - HULL
		_cannons.append({"s": u, "up": true, "t": -1.0, "d": 0.08 * i, "shot": true})
		var f: Sprite2D = _spr(_ship, "top_asagi", 12, 5)
		f.position = Vector2(FRONT_X[i], 83.0) - HULL
		_cannons.append({"s": f, "up": false, "t": -1.0, "d": 0.08 * i + 0.04, "shot": true})
	var a := AnimatedSprite2D.new()
	a.sprite_frames = load("res://assets/characters/korsan_frames.tres")
	a.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	a.z_index = 3
	_ship.add_child(a)
	a.play("idle_right")
	var im: Image = a.sprite_frames.get_frame_texture("idle_right", 0).get_image()
	var ur: Rect2i = im.get_used_rect()
	a.position = Vector2(53.0, 82.0) - HULL - Vector2(ur.position.x + ur.size.x * 0.5 - im.get_width() * 0.5, ur.end.y - im.get_height() * 0.5)
	print("SHOT flint ", ur)


func _boom(p: Vector2) -> void:
	var fx: Node2D = (load("res://scenes/fx_korsan_explosion.tscn") as PackedScene).instantiate()
	_scene.add_child(fx)
	fx.global_position = p
	fx.call("setup", BLAST)
	_hit(p, Vector2(BLAST, BLAST))


func _hit(p: Vector2, r: Vector2) -> void:
	for e: Node in get_nodes_in_group("enemies"):
		if e.get("is_dead") == true:
			continue
		if (((e as Node2D).global_position - p) / r).length() <= 1.0:
			_kills += 1
			e.call("take_damage", ceilf(float(e.get("health"))) + 5.0)


func _step(vel: Vector2) -> void:
	_t += DT
	_ship.global_position += vel * DT
	if absf(vel.x) > 1.0:
		_face = signf(vel.x)
	_ship.scale = Vector2(K * _face, K)
	var fr: int = int(_t * 11.0) % 12
	for s: Sprite2D in _layers.values():
		s.frame = fr
	_hit(_ship.global_position + Vector2(0, -6), Vector2(58, 24))
	_load -= DT
	if _load <= 0.0:
		_load = RELOAD
		for c: Dictionary in _cannons:
			c["t"] = -float(c["d"])
			c["shot"] = false
	for c: Dictionary in _cannons:
		var cs: Sprite2D = c["s"]
		if c["shot"] and float(c["t"]) > 0.8:
			cs.frame = 0
			continue
		c["t"] = float(c["t"]) + DT
		cs.frame = clampi(int(float(c["t"]) * 15.0), 0, 11)
		if not c["shot"] and cs.frame >= 3:
			c["shot"] = true
			var b: Sprite2D = _spr(_scene, "gulle", 1, 11)
			b.scale = Vector2(K, K)
			var dy: float = -1.0 if c["up"] else 1.0
			var from: Vector2 = cs.global_position + Vector2(0, 12.0 * dy)
			var puff: Node2D = (load("res://scenes/fx_korsan_puff_smoke.tscn") as PackedScene).instantiate()
			_scene.add_child(puff)
			puff.global_position = from
			puff.scale *= 0.6
			_balls.append({"s": b, "a": from, "b": from + Vector2(randf_range(-14, 14), dy * randf_range(95.0, 125.0)), "t": 0.0})
	for b: Dictionary in _balls.duplicate():
		b["t"] = float(b["t"]) + DT / 0.36
		var u: float = minf(1.0, float(b["t"]))
		(b["s"] as Sprite2D).global_position = (b["a"] as Vector2).lerp(b["b"], u) + Vector2(0, -26.0 * 4.0 * u * (1.0 - u))
		if u >= 1.0:
			(b["s"] as Sprite2D).queue_free()
			_balls.erase(b)
			_boom(b["b"])
	_wake -= DT
	if _wake <= 0.0 and vel.length() > 5.0:
		_wake = 0.13
		var stern: Vector2 = _ship.global_position + Vector2(-46.0 * _face, 2.0)
		if _v == "A":
			var d: Node2D = (load("res://scenes/fx_korsan_puff_dust.tscn") as PackedScene).instantiate()
			_scene.add_child(d)
			d.global_position = stern + Vector2(randf_range(-6, 6), randf_range(-4, 6))
			d.z_index = 4
		else:
			var w: Sprite2D = _spr(_scene, "iz%d" % (randi() % 2), 1, 3)
			w.scale = Vector2(K * _face, K)
			w.global_position = stern + Vector2(-14.0 * _face, randf_range(-8, 8))
			_wakes.append({"s": w, "t": 0.0})
	for w: Dictionary in _wakes.duplicate():
		w["t"] = float(w["t"]) + DT
		(w["s"] as Sprite2D).modulate.a = snappedf(1.0 - float(w["t"]) / 1.1, 0.2)
		if float(w["t"]) > 1.1:
			(w["s"] as Sprite2D).queue_free()
			_wakes.erase(w)


func _run() -> void:
	await process_frame
	seed(7)
	physics_interpolation = false
	DirAccess.make_dir_recursive_absolute(_dir)
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").set("is_multiplayer_active", false)
	root.get_node("UISound").set("show_fps", false)
	gm.set("selected_char_id", 9)
	gm.set("selected_character", 18)
	gm.set("debug_immortal", true)
	_scene = Node2D.new()
	root.add_child(_scene)
	current_scene = _scene
	var map: Node2D = (load("res://scenes/dort_kose_baked.tscn") as PackedScene).instantiate()
	_scene.add_child(map)
	var c: Vector2 = (load("res://scripts/map_profiles.gd") as GDScript).call("spawn_position")
	var p: Node2D = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	p.scale = Vector2(0.5, 0.5)
	_scene.add_child(p)
	p.global_position = c + Vector2(-210, 40)
	p.set_physics_process(false)
	p.visible = false
	for i in 3:
		await process_frame
	for cc: Node in root.find_children("*", "Camera2D", true, false):
		(cc as Camera2D).enabled = false
	var cam := Camera2D.new()
	cam.zoom = Vector2(2, 2)
	_scene.add_child(cam)
	cam.make_current()
	cam.global_position = c + Vector2(20, 60)
	_build(p.global_position)
	for i in 64:
		var e: Node2D = (load("res://scenes/creatures/enemy_%s.tscn" % ["goblin1", "slime1", "gnoll1"][i % 3]) as PackedScene).instantiate()
		_scene.add_child(e)
		e.global_position = c + Vector2(randf_range(-130, 290), randf_range(10, 190))
	for i in 25:
		await process_frame
	var n: int = 0
	for f in 190:
		var vel := Vector2(SPEED, 0.0)
		if f > 95:
			vel = Vector2(-0.8, 0.6) * SPEED
		if f > 135:
			vel = Vector2(-SPEED, 0.0)
		_step(vel)
		p.global_position = _ship.global_position
		await process_frame
		if f % 2 == 0:
			await RenderingServer.frame_post_draw
			var img: Image = root.get_texture().get_image()
			var s: Vector2i = img.get_size()
			img = img.get_region(Rect2i(s.x / 2 - s.x / 4, s.y / 2 - s.y * 3 / 10, s.x / 2, s.y * 3 / 5))
			img.save_png(_dir + "/%s_%03d.png" % [_v, n])
			if n == 0:
				print("SHOT boyut ", s, " -> ", img.get_size())
			n += 1
	print("SHOT oldurme=", _kills)
	print("BITTI")
	quit()
