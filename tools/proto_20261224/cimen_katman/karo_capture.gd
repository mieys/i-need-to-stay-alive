extends SceneTree

const POINTS := [["ev", Vector2i(71, 53), 2.0], ["genel", Vector2i(74, 52), 1.0]]
## toprak: [merkez, yaricap] acikliklar + [nokta listesi, yari genislik] patikalar (hucre)
const ACIKLIK := [[Vector2(71.0, 48.6), Vector2(4.6, 2.3)], [Vector2(75.6, 48.0), Vector2(2.6, 1.7)], [Vector2(80.0, 55.2), Vector2(2.2, 1.3)], [Vector2(82.2, 56.6), Vector2(2.8, 1.5)], [Vector2(84.6, 57.4), Vector2(1.8, 1.0)],
	[Vector2(70.5, 46.0), Vector2(2.6, 1.6)]]
const PATIKA := [
	[[Vector2(77, 48.2), Vector2(80, 46), Vector2(80.8, 41), Vector2(79.4, 37), Vector2(81.3, 33.5), Vector2(84.5, 31), Vector2(87, 30)], 0.72],
	[[Vector2(88, 30.4), Vector2(92, 31.6), Vector2(96.5, 33), Vector2(101, 31.6), Vector2(106, 31.5)], 0.72],
	[[Vector2(67, 49.2), Vector2(62.5, 48.8), Vector2(58, 50.8), Vector2(53, 51.6)], 0.72],
	[[Vector2(49, 51), Vector2(45, 49.2), Vector2(42.4, 46)], 0.72],
	[[Vector2(73, 50.0), Vector2(74.6, 53), Vector2(78.5, 54.4), Vector2(81, 56)], 0.72],
]
const ADACIK := [Rect2i(39, 41, 2, 2), Rect2i(51, 51, 2, 2)]
const ESKI_SIL := Rect2i(76, 53, 12, 8)
const DUZ := {"TL": [247], "T": [248, 288, 289], "TR": [249], "L": [266], "fill": [267], "R": [268], "BL": [285], "B": [286, 290, 291], "BR": [287],
	"iSE": [250], "iSW": [251], "iNE": [269], "iNW": [270]}
const SACAK := {"TL": [0], "T": [1, 26, 27], "TR": [2], "L": [19], "fill": [20], "R": [21], "BL": [38], "B": [39, 45, 46], "BR": [40],
	"iSE": [22], "iSW": [23], "iNE": [41], "iNW": [42]}
## ad -> [karo takimi, malzemenin MEVCUT cim_renk_donus degeri (ton, doygunluk, parlaklik)]
const VARYANT := {
	"B": [SACAK, Vector3(6.0, 1.0, 0.78)],
	"B1": [SACAK, Vector3(3.0, 1.0, 0.86)],
	"B2": [SACAK, Vector3(2.0, 0.98, 0.90)],
	"B3": [SACAK, Vector3(1.0, 0.97, 0.94)],
}
const KENAR := Color8(72, 125, 78)
const DOLU := [134, 20]
const ENGEL := ["Su/Su ayrıntılar 2", "Orman parçaları/Orman parçaları", "Orman parçaları/Orman parçaları 2", "ev/Ev", "ev/Ev ayrıntı"]

var _out: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame



func _id(l: TileMapLayer, c: Vector2i) -> int:
	if l.get_cell_source_id(c) == -1:
		return -1
	var a: Vector2i = l.get_cell_atlas_coords(c)
	return a.y * 19 + a.x


func _maske(harita: Node, cim: TileMapLayer) -> Dictionary:
	var uygun: Dictionary = {}
	for c: Vector2i in cim.get_used_cells():
		if DOLU.has(_id(cim, c)):
			uygun[c] = true
	for path: String in ENGEL:
		var l := harita.get_node_or_null(path) as TileMapLayer
		if l != null:
			for c: Vector2i in l.get_used_cells():
				uygun.erase(c)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var m: Dictionary = {}
	var r: Rect2i = cim.get_used_rect()
	var H: int = 11
	for gy in range(r.position.y / H - 1, r.end.y / H + 1):
		for gx in range(r.position.x / H - 1, r.end.x / H + 1):
			if rng.randf() > 0.85:
				continue
			var o := Vector2(gx * H + rng.randf_range(2, H - 2), gy * H + rng.randf_range(2, H - 2))
			for k in range(rng.randi_range(2, 4)):
				var yc := Vector2(rng.randf_range(2.0, 4.2), rng.randf_range(1.6, 3.0))
				for y in range(-5, 6):
					for x in range(-5, 6):
						if (Vector2(x, y) / yc).length() <= 1.0:
							var c := Vector2i(o.round()) + Vector2i(x, y)
							if uygun.has(c):
								m[c] = true
				o += Vector2(rng.randf_range(-4.0, 4.0), rng.randf_range(-2.6, 2.6))
	var degisti: bool = true
	while degisti:
		degisti = false
		for c: Vector2i in m.keys():
			if not _olur(m, c):
				m.erase(c)
				degisti = true
	return m


func _olur(m: Dictionary, c: Vector2i) -> bool:
	var n: bool = m.has(c + Vector2i.UP)
	var s: bool = m.has(c + Vector2i.DOWN)
	var w: bool = m.has(c + Vector2i.LEFT)
	var e: bool = m.has(c + Vector2i.RIGHT)
	if (not n and not s) or (not w and not e):
		return false
	var bos: int = 0
	for d: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
		if not m.has(c + d) and m.has(c + Vector2i(d.x, 0)) and m.has(c + Vector2i(0, d.y)):
			bos += 1
	return bos <= (1 if n and s and w and e else 0)


func _tur(m: Dictionary, c: Vector2i) -> String:
	var n: bool = m.has(c + Vector2i.UP)
	var s: bool = m.has(c + Vector2i.DOWN)
	var w: bool = m.has(c + Vector2i.LEFT)
	var e: bool = m.has(c + Vector2i.RIGHT)
	if not n:
		return "TL" if not w else ("TR" if not e else "T")
	if not s:
		return "BL" if not w else ("BR" if not e else "B")
	if not w:
		return "L"
	if not e:
		return "R"
	if not m.has(c + Vector2i(-1, -1)):
		return "iNW"
	if not m.has(c + Vector2i(1, -1)):
		return "iNE"
	if not m.has(c + Vector2i(1, 1)):
		return "iSE"
	if not m.has(c + Vector2i(-1, 1)):
		return "iSW"
	return "fill"


func _seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	var t: float = clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
	return p.distance_to(a + (b - a) * t)


func _yumusat(pts: Array) -> Array:
	var o: Array = pts
	for k in range(2):
		var y: Array = [o[0]]
		for i in range(o.size() - 1):
			y.append((o[i] as Vector2).lerp(o[i + 1], 0.25))
			y.append((o[i] as Vector2).lerp(o[i + 1], 0.75))
		y.append(o[-1])
		o = y
	return o


## Toprak + patika: cim katmanini yerinde yeniden doser. Kenar = cizgisiz (yumusak) sacak takimi.
func _toprak(harita: Node, cim: TileMapLayer) -> void:
	var sid: int = -1
	var kilit: Dictionary = {}
	for c: Vector2i in cim.get_used_cells():
		if _id(cim, c) == 134:
			sid = cim.get_cell_source_id(c)
			break
	for path: String in ["Su/Su ayrıntılar 2", "Orman parçaları/Orman parçaları", "Orman parçaları/Orman parçaları 2"]:
		for c: Vector2i in (harita.get_node(path) as TileMapLayer).get_used_cells():
			kilit[c] = true
	var alan := Rect2i(34, 20, 78, 50)
	var kara: Dictionary = {}
	for c: Vector2i in cim.get_used_cells():
		kara[c] = true
	var su := harita.get_node("Su/Su") as TileMapLayer
	var toprak := harita.get_node("Yer/Zemin Toprak") as TileMapLayer
	var d: Dictionary = {}
	var n := FastNoiseLite.new()
	n.seed = 5
	n.frequency = 0.16
	for y in range(alan.position.y, alan.end.y):
		for x in range(alan.position.x, alan.end.x):
			var c := Vector2i(x, y)
			if kilit.has(c):
				continue
			var eski: bool = not kara.has(c) and toprak.get_cell_source_id(c) != -1 and su.get_cell_source_id(c) == -1
			if not eski and not kara.has(c):
				continue
			var v := Vector2(c)
			var g: float = n.get_noise_2d(x, y)
			var ic: bool = eski and (not ESKI_SIL.has_point(c)) and (x >= 98 or g > -0.12)
			for a: Array in ACIKLIK:
				ic = ic or ((v - (a[0] as Vector2)) / (a[1] as Vector2)).length() < 1.0 + g * 0.45
			for q: Array in PATIKA:
				var pts: Array = _yumusat(q[0])
				for i in range(pts.size() - 1):
					ic = ic or _seg(v, pts[i], pts[i + 1]) < float(q[1]) + g * 0.5
			for ad: Rect2i in ADACIK:
				ic = ic and not ad.has_point(c)
			if ic:
				d[c] = true
				kara[c] = true
			elif eski:
				kara[c] = true
	for tur in range(20):
		var cimen: Dictionary = {}
		for c: Vector2i in kara:
			if not d.has(c):
				cimen[c] = true
		for c: Vector2i in kilit:
			cimen[c] = true
		var kotu: Array = []
		for c: Vector2i in d:
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var k: Vector2i = c + Vector2i(dx, dy)
					if cimen.has(k) and not kilit.has(k) and not _olur(cimen, k):
						kotu.append(k)
		if kotu.is_empty():
			break
		for k: Vector2i in kotu:
			d[k] = true
	var cm: Dictionary = {}
	for c: Vector2i in kara:
		if not d.has(c):
			cm[c] = true
	for c: Vector2i in kilit:
		cm[c] = true
	for c: Vector2i in d:
		cim.erase_cell(c)
	for y in range(alan.position.y, alan.end.y):
		for x in range(alan.position.x, alan.end.x):
			var c := Vector2i(x, y)
			if not kara.has(c) or d.has(c) or kilit.has(c):
				continue
			var yakin: bool = false
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					yakin = yakin or d.has(c + Vector2i(dx, dy))
			var id: int = 134
			if yakin:
				var sec: Array = SACAK[_tur(cm, c)]
				id = sec[absi(hash(c)) % sec.size()]
			elif _id(cim, c) == 134:
				continue
			cim.set_cell(c, sid, Vector2i(id % 19, id / 19))
	var silinen: int = 0
	for path: String in ["Orman parçaları/Orman parçaları 3", "Shader Eklenecek/Çiçekler 1", "Shader Eklenecek/Çalılar", "Shader Eklenecek/Animasyonsuz çalılar"]:
		var l := harita.get_node_or_null(path) as TileMapLayer
		if l == null:
			print("CAP yok ", path)
			continue
		var yigin: Array = []
		for c: Vector2i in d:
			if l.get_cell_source_id(c) != -1:
				yigin.append(c)
		while not yigin.is_empty():
			var c: Vector2i = yigin.pop_back()
			if l.get_cell_source_id(c) == -1:
				continue
			l.erase_cell(c)
			silinen += 1
			for u: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				yigin.append(c + u)
	print("CAP toprak %d silinen sus %d" % [d.size(), silinen])


func _dok(once: Dictionary, cim: TileMapLayer, ust: TileMapLayer) -> void:
	var fark: Array = []
	var hepsi: Dictionary = once.duplicate()
	for c: Vector2i in cim.get_used_cells():
		hepsi[c] = true
	for c: Vector2i in hepsi:
		var yeni: int = _id(cim, c)
		if yeni != int(once.get(c, -1)):
			fark.append([c.x, c.y, int(once.get(c, -1)), yeni])
	var u: Array = []
	for c: Vector2i in ust.get_used_cells():
		u.append([c.x, c.y, _id(ust, c)])
	fark.sort()
	u.sort()
	var f := FileAccess.open("res://tools/dort_kose/cimen_patika.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"cimen": fark, "ust": u}))
	f.close()
	print("CAP dokum cimen %d ust %d" % [fark.size(), u.size()])
	if OS.get_environment("AC_DOKUM") == "1":
		quit(0)


func _katman(cim: TileMapLayer, m: Dictionary, v: String) -> TileMapLayer:
	var l := TileMapLayer.new()
	l.name = "Zemin Çimen 2 " + v
	l.tile_set = cim.tile_set.duplicate(true)
	l.collision_enabled = false
	l.z_index = cim.z_index
	l.z_as_relative = cim.z_as_relative
	l.position = cim.position
	l.texture_filter = cim.texture_filter
	var mat := cim.material.duplicate() as ShaderMaterial
	mat.set_shader_parameter("cim_renk_donus", VARYANT[v][1])
	if v == "A":
		mat.set_shader_parameter("cim_taban", Color8(100, 155, 81))
	l.material = mat
	var sid: int = -1
	for c: Vector2i in cim.get_used_cells():
		if _id(cim, c) == 134:
			sid = cim.get_cell_source_id(c)
			break
	var src := l.tile_set.get_source(sid) as TileSetAtlasSource
	var img: Image = src.texture.get_image()
	img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	for y in range(48):
		for x in range(144):
			var px: Color = img.get_pixel(x, y)
			if px.a > 0.0 and px.r > px.g:
				img.set_pixel(x, y, KENAR)
	src.texture = ImageTexture.create_from_image(img)
	var takim: Dictionary = VARYANT[v][0]
	var yok: Dictionary = {}
	for c: Vector2i in m:
		var sec: Array = takim[_tur(m, c)]
		var id: int = sec[absi(hash(c)) % sec.size()]
		var a := Vector2i(id % 19, id / 19)
		if not src.has_tile(a):
			yok[id] = true
			src.create_tile(a)
		l.set_cell(c, sid, a)
	print("CAP %s kaynak %s karo %d eksik %s" % [v, str(sid), m.size(), str(yok.keys())])
	l.visible = false
	cim.get_parent().add_child(l)
	cim.get_parent().move_child(l, cim.get_index() + 1)
	return l


func _run() -> void:
	_out = ProjectSettings.globalize_path("res://tools/proto_20261224/cimen_katman/out")
	DirAccess.make_dir_recursive_absolute(_out)
	var nm: Node = root.get_node("NetworkManager")
	var gm: Node = root.get_node("GameManager")
	nm.call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 1)
	gm.set("selected_start_weapon", "sword")
	gm.set("debug_immortal", true)
	gm.set("debug_mode_unlocked", true)
	gm.set("run_kills", 1) ## ev açılışı (koltukta oturma + iç mekan ışığı) başlamasın: house_interior.gd _intro_wanted
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await _wait(3.0)
	var p0: Node = main.get_node("Player")
	var hi: Node = main.get_node_or_null("HouseInterior")
	if hi != null and bool(p0.get("is_indoors")):
		hi.call("_do_exit_house")
	if "intro_seat_face" in p0:
		p0.set("intro_seat_face", "")
	print("CAP iceride=%s" % str(p0.get("is_indoors")))
	await _wait(5.0)
	var atmo: Node = main.get_node_or_null("Atmosphere")
	if atmo:
		atmo.set("cycle_time", 150.0) ## öğle: gün ışığı rengi nötr
	var harita: Node = main.get_node("Harita")
	var cim := harita.get_node("Yer/Zemin Çimen") as TileMapLayer
	var p: Node2D = main.get_node("Player")
	var spawner: Node = main.get_node_or_null("EnemySpawner")
	if spawner:
		spawner.process_mode = Node.PROCESS_MODE_DISABLED
	for cl: Node in root.find_children("*", "CanvasLayer", true, false):
		if cl.name != "Atmosphere" and (cl as CanvasLayer).layer > 0:
			(cl as CanvasLayer).visible = false
	var kat: Dictionary = {}
	for asama: String in ["su_an", "yeni"]:
		if asama == "yeni":
			var once: Dictionary = {}
			for c: Vector2i in cim.get_used_cells():
				once[c] = _id(cim, c)
			_toprak(harita, cim)
			var m: Dictionary = _maske(harita, cim)
			for v: String in VARYANT:
				kat[v] = _katman(cim, m, v)
			_dok(once, cim, kat["B2"])
		for pt: Array in POINTS:
			p.global_position = Vector2(pt[1]) * 16.0 + Vector2(8, 8)
			p.reset_physics_interpolation()
			for e in get_nodes_in_group("enemies"):
				(e as Node).queue_free()
			if main.get_node_or_null("Atmosphere"):
				main.get_node("Atmosphere").set("cycle_time", 150.0)
			var kam: Camera2D = root.get_viewport().get_camera_2d()
			kam.zoom = Vector2.ONE * float(pt[2])
			await _wait(1.5)
			for v: String in (["su_an"] if asama == "su_an" else VARYANT.keys()):
				for k: String in kat:
					(kat[k] as TileMapLayer).visible = k == v
				await _wait(0.3)
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(_out.path_join("%s_%s.png" % [pt[0], v]))
	print("CAP tamam")
	quit(0)
