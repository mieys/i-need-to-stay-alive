extends SceneTree
## Yaratık parçalanmasını ÇEVRİMDIŞI pişirir (docs/yaratik_parcalanma/PLAN.md + FAZ2.md, madde 1410/1413).
##   Godot --headless --path . -s res://tools/bake_creature_gibs.gd                 (tüm profiller)
##   Godot --headless --path . -s res://tools/bake_creature_gibs.gd -- goblin1 @jole (yalnız verilen kimlik / profil adı)
## Malzeme profili: scripts/creature_gib_profiles.gd (insan / kemik / jöle / taş / bitki / mantar / kabak / ruh / küçük / solucan / göz / canavar).
## PlayerGibs'i el ile sürer (auto_run=false) ya da ruh için ektoplazma simülasyonunu koşar; her 1/30 sn'de durumu GibRaster ile CPU'da Image'a çizer,
## birbirinin aynısı olan kareleri atar, her kareyi kendi kullanılan alanına kırpıp SIKI PAKETLİ atlasa yerleştirir.
## Çıktı: assets/fx/creature_gibs/<id>/<yon>_<cesit>.png (atlas) + <id>/frames.res (kare tablosu, meta "s") + scripts/creature_gib_meta.gd.
## Yön = yaratığın ÖLÜRKEN baktığı yön (on = aşağı, arka = yukarı, yan = sağ; sol = çalışma zamanında flip_h). Parçalar bakışın TERSİNE uçar.
## Kare tablosu: strip başına düz int dizisi, 7'li gruplar: [başlangıç_adımı(1/30 sn), x, y, w, h, pivot_x, pivot_y].

const Profiles := preload("res://scripts/creature_gib_profiles.gd")
const CreatureBlood := preload("res://scripts/creature_blood.gd")
const GibRaster := preload("res://scripts/gib_raster.gd")
const DIRS := ["on", "arka", "yan"]
const ROWS := [0, 1, 3]
const HIT_DIRS: Array[Vector2] = [Vector2(0.15, -1.0), Vector2(-0.15, 1.0), Vector2(-1.0, 0.2)]
const OUT_DIR := "res://assets/fx/creature_gibs/"
const META_PATH := "res://scripts/creature_gib_meta.gd"
const VARIANTS_A: Array[int] = [PlayerGibs.V_KLASIK, PlayerGibs.V_KAFA, PlayerGibs.V_BEL]
const VARIANTS_B: Array[int] = [PlayerGibs.V_DIKEY, PlayerGibs.V_KIYMA, PlayerGibs.V_KAFA_PATLAR, PlayerGibs.V_KAFA]
const FPS := 30
const STEP := 1.0 / 30.0
const MAX_STEPS := 90
const GHOST_STEPS := 44
const STABLE_STEPS := 6
## Hareket bitince (hiçbir parça/damla uçmuyor; yalnız gölcük büyüyor) örnekleme 10 fps'e düşer (VRAM)
const TAIL_EVERY := 3
const TILE := 8


func _init() -> void:
	var ids: Array[String] = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("@"):
			ids.append_array(Profiles.ids_of(a.substr(1)))
		else:
			ids.append(a)
	if ids.is_empty():
		ids = Profiles.all_ids()
	var existing: Dictionary = ((load("res://scripts/creature_gib_meta.gd") as GDScript).get_script_constant_map()["META"] as Dictionary).duplicate(true)
	var vram := 0
	var png_bytes := 0
	var baked := 0
	for id in ids:
		var t0 := Time.get_ticks_msec()
		var m: Dictionary = _bake(id)
		if m.is_empty():
			print("ATLANDI ", id)
			continue
		existing[id] = {"p": m["p"], "cell": m["cell"], "ry": m["ry"], "hold": m["hold"], "vr": int(m["vram"]) / 1024}
		vram += int(m["vram"])
		png_bytes += int(m["png_bytes"])
		baked += 1
		print("%s [%s]: kare %s  atlas %s  PNG %.1f KB  VRAM %.1f KB  (%.1f sn)" % [id, m["p"], str(m["nframes"]), str(m["atlas"]),
			float(m["png_bytes"]) / 1024.0, float(m["vram"]) / 1024.0, float(Time.get_ticks_msec() - t0) / 1000.0])
	_write_meta(existing)
	print("TOPLAM bu kosu: %d yaratik, PNG %.1f KB, acilmis VRAM %.2f MB" % [baked, float(png_bytes) / 1024.0, float(vram) / 1048576.0])
	quit()


func _bake(id: String) -> Dictionary:
	var prof_name: String = Profiles.profile_of(id)
	if prof_name == "":
		return {}
	var prof: Dictionary = Profiles.PROFILES[prof_name]
	var packed := load("res://scenes/creatures/enemy_%s.tscn" % id) as PackedScene
	if packed == null:
		return {}
	var st: SceneState = packed.get_state()
	var root_props := {}
	for i in st.get_node_property_count(0):
		root_props[st.get_node_property_name(0, i)] = st.get_node_property_value(0, i)
	var tex := root_props.get("hurt_texture", root_props.get("walk_texture", null)) as Texture2D
	var cell := int(root_props.get("cell_size", 64))
	if tex == null or not tex.resource_path.begins_with("res://"):
		return {}
	var sheet := Image.load_from_file(ProjectSettings.globalize_path(tex.resource_path))
	if sheet == null or sheet.is_empty():
		return {}
	sheet.convert(Image.FORMAT_RGBA8)
	var hf: int = maxi(sheet.get_width() / cell, 1)
	if sheet.get_height() < cell * 4:
		return {}
	var col: int = mini(1, hf - 1)
	var tint: Color = CreatureBlood.BY_ID.get(id, Color.WHITE)
	var hsh: int = id.hash() & 0x7fffffff
	var frames_d: Array[Image] = []
	var rys: Array = []
	var maxw := 0
	var maxh := 0
	for d in 3:
		var frame := sheet.get_region(Rect2i(col * cell, ROWS[d] * cell, cell, cell))
		_strip_shadow(frame)
		var used: Rect2i = frame.get_used_rect()
		if used.size.x <= 0:
			return {}
		frames_d.append(frame)
		rys.append(used.end.y)
		maxw = maxi(maxw, used.size.x)
		maxh = maxi(maxh, used.size.y)
	var org := Vector2i(maxi(120, maxw + 70), maxi(150, maxh + 40))
	var canvas := Vector2i(org.x * 2, org.y + 70)
	var strips: Array = []
	var dir_abs := ProjectSettings.globalize_path(OUT_DIR + id)
	DirAccess.make_dir_recursive_absolute(dir_abs)
	var hold: float = float(prof.get("hold", 6.0))
	var nframes: Array = []
	for d in 3:
		var frame: Image = frames_d[d]
		var used: Rect2i = frame.get_used_rect()
		var ref := Vector2(floorf(cell * 0.5), float(used.end.y))
		var k: float = clampf(float(used.size.y) / 36.0, 0.45, 1.5)
		for c in 2:
			var seed_v: int = hsh * 7 + d * 13 + c * 101 + 5
			var fr: Array
			if prof["mode"] == "ghost":
				fr = _ghost(frame.duplicate(), ref, seed_v, tint, canvas, org)
			else:
				var v: int
				var opts := {"k": k, "ks": minf(k, 1.0) * 0.85}
				if prof["mode"] == "chunk":
					v = PlayerGibs.V_KIYMA
					var area: float = float(used.size.x * used.size.y)
					opts["g"] = clampi(roundi(sqrt(area / float(prof.get("target", 8)))), 2, 40)
					opts["ks"] = maxf(float(opts["ks"]), 0.45)
				else:
					v = VARIANTS_A[(hsh + d) % VARIANTS_A.size()] if c == 0 else VARIANTS_B[(hsh / 3 + d) % VARIANTS_B.size()]
				opts["variant"] = v
				for key: String in ["organs", "ropes", "drops", "pool"]:
					if prof.has(key):
						opts[key] = prof[key]
				fr = _sim(frame.duplicate(), ref, seed_v, HIT_DIRS[d], opts, tint, canvas, org)
			strips.append(fr)
			nframes.append(fr.size())
	var pk: Dictionary = _pack_tiles(strips, org)
	var atlas: Image = pk["img"]
	var path: String = dir_abs + "/atlas.png"
	atlas.save_png(path)
	var png_bytes: int = FileAccess.get_file_as_bytes(path).size()
	var vram: int = atlas.get_width() * atlas.get_height() * 4
	var res := Resource.new()
	res.set_meta("s", pk["seqs"])
	res.set_meta("cols", pk["cols"])
	res.set_meta("tile", TILE)
	res.set_meta("org", org)
	var rp: String = ProjectSettings.globalize_path(OUT_DIR + id + "/frames.res")
	var err: int = ResourceSaver.save(res, rp)
	if err != OK:
		push_error("frames.res yazilamadi: " + id)
		return {}
	var tabs := 0
	for q: PackedInt32Array in pk["seqs"]:
		tabs += q.size() * 4
	return {"p": prof_name, "cell": cell, "ry": rys, "hold": hold, "png_bytes": png_bytes, "vram": vram, "nframes": nframes,
		"atlas": "%dx%d (%d karo, %d basvuru, tablo %.1f KB)" % [atlas.get_width(), atlas.get_height(), pk["tiles"], pk["refs"], float(tabs) / 1024.0]}


static func _strip_shadow(img: Image) -> void:
	for y in img.get_height():
		for x in img.get_width():
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.0 and c.a < 0.95:
				img.set_pixel(x, y, Color(0, 0, 0, 0))


## Her adımda (1/30 sn) çizer; öncekinin aynısı olan kareyi atar. Dönüş true = artık değişmiyor (durulabilir). Kare: {s, img(tuval)}.
func _push(out: Array, s: int, img: Image, state: Dictionary) -> bool:
	var bytes: PackedByteArray = img.get_data()
	if not out.is_empty() and bytes == state["bytes"]:
		state["same"] += 1
		return int(state["same"]) >= STABLE_STEPS
	state["same"] = 0
	state["bytes"] = bytes
	out.append({"s": s, "img": img})
	return false


func _sim(frame: Image, ref: Vector2, seed_v: int, hit_dir: Vector2, opts: Dictionary, tint: Color, canvas: Vector2i, org: Vector2i) -> Array:
	var g := PlayerGibs.new()
	g.keep_images = true
	g.start(frame, ref, seed_v, PlayerGibs.Mode.HIT, hit_dir, opts)
	var out: Array = []
	var state := {"same": 0, "bytes": PackedByteArray()}
	for s in MAX_STEPS + 1:
		if s > 0:
			g.advance(STEP)
		var moving: bool = not g._drops.is_empty()
		for b: Dictionary in g._bodies:
			if not b["rest"]:
				moving = true
		if not moving and s % TAIL_EVERY != 0:
			continue
		var r := GibRaster.new(canvas, org, tint)
		r.render(g)
		if _push(out, s, r.img, state) and not moving:
			break
	g.free()
	return out


## Ruh: sprite'ın pikselleri yukarı süzülüp dağılan ektoplazma noktalarına döner (beden parçası yok). Son kare boş.
func _ghost(frame: Image, ref: Vector2, seed_v: int, tint: Color, canvas: Vector2i, org: Vector2i) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var used: Rect2i = frame.get_used_rect()
	var cxm: float = float(used.position.x) + float(used.size.x) * 0.5
	var ecto := Color(minf(tint.r * 0.6 + 0.4, 1.0), minf(tint.g * 0.6 + 0.4, 1.0), minf(tint.b * 0.6 + 0.4, 1.0))
	var parts: Array = []
	for y in range(used.position.y, used.end.y):
		for x in range(used.position.x, used.end.x):
			var c: Color = frame.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var dx: float = (float(x) - cxm) / maxf(float(used.size.x), 1.0)
			parts.append({"p": Vector2(float(x) - ref.x, float(y) - ref.y), "c": c, "d": rng.randf_range(0.0, 0.3) + (1.0 - float(y - used.position.y) / float(used.size.y)) * 0.12,
				"life": rng.randf_range(0.55, 0.95), "vx": dx * 16.0 + rng.randf_range(-5.0, 5.0), "vy": -rng.randf_range(14.0, 46.0), "ph": rng.randf() * TAU})
	var out: Array = []
	var state := {"same": 0, "bytes": PackedByteArray()}
	for s in GHOST_STEPS + 1:
		var t: float = float(s) * STEP
		var r := GibRaster.new(canvas, org, tint)
		for q: Dictionary in parts:
			var tt: float = t - float(q["d"])
			var pos: Vector2 = q["p"]
			if tt <= 0.0:
				r.put(int(pos.x), int(pos.y), q["c"])
				continue
			var life: float = float(q["life"])
			if tt >= life:
				continue
			var k: float = tt / life
			var px: float = pos.x + float(q["vx"]) * tt + sin(tt * 7.0 + float(q["ph"])) * 0.8
			var py: float = pos.y + float(q["vy"]) * tt
			var col: Color = (q["c"] as Color).lerp(ecto, minf(k * 2.0, 1.0))
			col.a = (1.0 - k) * (1.0 - k) * 0.95
			r.put(roundi(px), roundi(py), col)
		if _push(out, s, r.img, state):
			break
	return out


## Karolu atlas: her kare TILE x TILE karolara bölünür, boş karolar atılır, birbirinin aynısı olan karolar (tüm kareler/yönler/çeşitler boyunca)
## tek kez saklanır. Kare tablosu: [başlangıç_adımı, n, n adet (ty<<24 | tx<<16 | karo_no)] gruplarının strip başına düz dizisi.
## Konum = karo (tx*TILE, ty*TILE) - ORIGIN (ORIGIN = yaratığın ayak noktası, tüm karelerde aynı).
func _pack_tiles(strips: Array, org: Vector2i) -> Dictionary:
	var uniq := {}
	var tiles: Array[Image] = []
	var seqs: Array = []
	var total_refs := 0
	for fr: Array in strips:
		var seq := PackedInt32Array()
		for f: Dictionary in fr:
			var img: Image = f["img"]
			var u: Rect2i = img.get_used_rect()
			var entries := PackedInt32Array()
			if u.size.x > 0:
				for ty in range(u.position.y / TILE, (u.end.y - 1) / TILE + 1):
					for tx in range(u.position.x / TILE, (u.end.x - 1) / TILE + 1):
						var t: Image = img.get_region(Rect2i(tx * TILE, ty * TILE, TILE, TILE))
						if t.get_used_rect().size.x <= 0:
							continue
						var key: PackedByteArray = t.get_data()
						var no: int
						if uniq.has(key):
							no = uniq[key]
						else:
							no = tiles.size()
							uniq[key] = no
							tiles.append(t)
						entries.append((ty << 24) | (tx << 16) | no)
			total_refs += entries.size()
			seq.append(int(f["s"]))
			seq.append(entries.size())
			seq.append_array(entries)
		seqs.append(seq)
	var n: int = maxi(tiles.size(), 1)
	var cols: int = maxi(ceili(sqrt(float(n))), 1)
	var rows: int = ceili(float(n) / float(cols))
	var atlas := Image.create(cols * TILE, rows * TILE, false, Image.FORMAT_RGBA8)
	for i in tiles.size():
		atlas.blit_rect(tiles[i], Rect2i(0, 0, TILE, TILE), Vector2i((i % cols) * TILE, (i / cols) * TILE))
	return {"img": atlas, "seqs": seqs, "cols": cols, "tiles": tiles.size(), "refs": total_refs}


func _write_meta(meta: Dictionary) -> void:
	var keys: Array = meta.keys()
	keys.sort()
	var s := "# OTOMATİK ÜRETİLDİ: tools/bake_creature_gibs.gd (elle düzenleme)\n"
	s += "# p = malzeme profili, cell = kaynak hücre, ry = yön başına (on, arka, yan) kaynak karedeki ayak y'si, hold = son kareyi tutma süresi (sn), vr = açılmış atlas VRAM'i (KB).\n"
	s += "# Kare tablosu + atlaslar: assets/fx/creature_gibs/<id>/frames.res ve <yon>_<cesit>.png\n"
	s += "const META := {\n"
	for id in keys:
		var m: Dictionary = meta[id]
		if not m.has("p"):
			continue
		s += "\t\"%s\": {\"p\": \"%s\", \"cell\": %d, \"ry\": %s, \"hold\": %s, \"vr\": %d},\n" % [id, m["p"], m["cell"], str(m["ry"]), str(float(m["hold"])), int(m.get("vr", 0))]
	s += "}\n"
	var f := FileAccess.open(ProjectSettings.globalize_path(META_PATH), FileAccess.WRITE)
	f.store_string(s)
	f.close()
